/*
 *
 * (C) 2013-26 - ntop.org
 *
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program; if not, write to the Free Software Foundation,
 * Inc., 59 Temple Place - Suite 330, Boston, MA 02111-1307, USA.
 *
 */

#include "ntop_includes.h"

/* **************************************************** */

/* Parser for high-resolution counters string (JSON like) */
static std::vector<uint64_t> parseHRBytesString(const char *s) {
  std::vector<uint64_t> v;
  const char *p;

  if (s == NULL || s[0] != '[') return v;
  p = s + 1;
  while (*p && *p != ']') {
    char *end;
    uint64_t val = strtoull(p, &end, 10);
    if (end == p) break;
    v.push_back(val);
    p = end;
    if (*p == ',') p++;
  }

  return v;
}

#ifndef HAVE_NEDGE

/* **************************************************** */

ParserInterface::ParserInterface(const char* endpoint,
                                 const char* custom_interface_type)
    : NetworkInterface(endpoint, custom_interface_type) {
  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[new] %s", __FILE__);

  num_companion_interfaces = 0;
  companion_interfaces =
      new (std::nothrow) NetworkInterface*[MAX_NUM_COMPANION_INTERFACES]();

#ifdef NTOPNG_PRO
  flow_devices_stats = new (std::nothrow) FlowDevicesStats();

  if (!flow_devices_stats)
    ntop->getTrace()->traceEvent(TRACE_WARNING, "Memory allocation failure");
#endif
}

/* **************************************************** */

ParserInterface::~ParserInterface() {
  if (companion_interfaces) delete[] companion_interfaces;
}

/* **************************************************** */

bool ParserInterface::processFlow(ParsedFlow* zflow) {
  bool src2dst_direction = true, new_flow = false;
  Flow* flow;
  time_t now;
  bool update_seen = false;
  bpf_timeval now_tv = {0};
  Mac *srcMac = NULL, *dstMac = NULL;
  IpAddress srcIP, dstIP;
  u_int32_t in_pkts, in_bytes, out_pkts, out_bytes;

#ifdef NTOPNG_PRO
  if (!flow_devices_stats) return false;
#endif

  // if(htons(zflow->src_port) == 56573 || htons(zflow->dst_port) == 56573) ; else return(false);

  // ntop->getTrace()->traceEvent(TRACE_WARNING, "%u -> %u", htons(zflow->src_port), htons(zflow->dst_port));

  /* Let's map exporter IPs */
  if(!Utils::isNullAddress(&zflow->exporter_device_ip)) {
    zflow->mapped_exporter_device_ip = ntop->findExporterIPMgmtAddress(zflow->exporter_device_ip);
    zflow->exporter_site_id = Utils::getHostSiteId(this, &zflow->mapped_exporter_device_ip);
  } else
    zflow->exporter_site_id = 0;

  if(!Utils::isNullAddress(&zflow->next_hop)) {
    zflow->mapped_next_hop = ntop->findExporterIPMgmtAddress(zflow->next_hop);
    zflow->next_hop_site_id = Utils::getHostSiteId(this, &zflow->mapped_next_hop);
  } else
    zflow->next_hop_site_id = 0;

#if 0
  char buf[64], buf1[64], buf2[64], buf3[64], *s;

  ntop->getTrace()->traceEvent(TRACE_NORMAL, "exporter_device_ip: %s/%s (%d) - next_hop: %s/%s (%d)",
			       Utils::intoaV6(zflow->exporter_device_ip, buf, sizeof(buf)),
			       Utils::intoaV6(zflow->mapped_exporter_device_ip, buf1, sizeof(buf2)),
			       zflow->exporter_site_id,
			       Utils::intoaV6(zflow->next_hop, buf2, sizeof(buf2)),
			       Utils::intoaV6(zflow->mapped_next_hop, buf3, sizeof(buf3)),
			       zflow->next_hop_site_id);
#endif

  now = time(NULL);
  now_tv.tv_sec = now;

  /*
    Flow timestamps are set by the exporter, whereas idle flows (and their
    hosts) are purged according to the local clock: a flow last seen in the
    future would stay in memory until then, so timestamps are capped to now
  */
  if (zflow->last_switched > (u_int32_t)now) zflow->last_switched = now;
  if (zflow->first_switched > (u_int32_t)now) zflow->first_switched = now;

  // ntop->getTrace()->traceEvent(TRACE_WARNING, "%s()", __FUNCTION__);

  if (unlikely(ntop->getPrefs()->get_num_simulated_ips())) {
    u_int32_t num_sim_ips = ntop->getPrefs()->get_num_simulated_ips();
    u_int32_t base_ip = 167772161; /* 10.0.0.1 */

    zflow->src_ip.set(ntohl(base_ip + rand() % num_sim_ips));
    zflow->dst_ip.set(ntohl(base_ip + rand() % num_sim_ips));
    zflow->vlan_id = 0;
  }

  if (zflow->vlan_id && ntop->getPrefs()->do_ignore_vlans()) zflow->vlan_id = 0;

  if ((zflow->vlan_id == 0) && ntop->getPrefs()->do_simulate_vlans())
    zflow->vlan_id = rand() % SIMULATE_VLANS_MAX_VALUE;

  /*
    Discard flows with invalid IPs before they are delivered to companion
    interfaces and sub-interfaces, which create flows out of them unchecked
  */
  if ((zflow->src_ip.getVersion() == 0) || (zflow->dst_ip.getVersion() == 0))
    return (false); /* Invalid IPs */

  if (!isSubInterface()) {
    bool processed = false;

    /* Deliver eBPF info to companion queues */
    if (zflow->process_info_set || zflow->container_info_set ||
        zflow->tcp_info_set || zflow->getExternalAlert() ||
        zflow->getAdditionalFieldsJSON()) {
      deliverFlowToCompanions(zflow);
    }

#ifdef NTOPNG_PRO
#ifndef HAVE_NEDGE
#ifdef HAVE_NBPF
    /* Custom disaggregation */
    if (sub_interfaces && (sub_interfaces->getNumSubInterfaces() > 0)) {
      processed = sub_interfaces->processFlow(zflow);
      if (processed && (!showDynamicInterfaceTraffic())) return true;
    }
#endif
#endif
#endif

    if (!processed && (flowHashingMode != flowhashing_none)) {
      bool observation_point_id_mode = false; /* TODO: handle this mode */

      if (observation_point_id_mode) {
        /*
          Instead of creating sub-interfaces we set the
          observation point id
        */
        u_int16_t virtual_observation_point_id = zflow->vlan_id;

        switch (flowHashingMode) {
          case flowhashing_exporter_ip:
            virtual_observation_point_id =
                zflow->exporter_device_ip.u6_addr.u6_addr32[3] & 0xFFF /* 4096 */;
            break;

          case flowhashing_iface_idx:
            /* NOTE: we do not duplicate data but use only the egress interface
             */
            virtual_observation_point_id = zflow->outIndex & 0xFFF /* 4096 */;
            break;

          case flowhashing_ingress_iface_idx:
            virtual_observation_point_id = zflow->inIndex & 0xFFF /* 4096 */;
            break;

          case flowhashing_exporter_ip_and_ingress_iface_idx:
            virtual_observation_point_id =
                ((((u_int64_t)zflow->exporter_device_ip.u6_addr.u6_addr32[3]) << 32) +
                 zflow->inIndex) &
                0xFFF /* 4096 */;
            break;

          case flowhashing_vrfid:
            virtual_observation_point_id = zflow->vrfId & 0xFFF /* 4096 */;
            break;

          case flowhashing_vlan:
            /* Nothing to do */
            break;

          default:
            break;
        }

        zflow->observationPointId = virtual_observation_point_id;
      } else {
        NetworkInterface *vIface = NULL, *vIfaceEgress = NULL;
        bool ignored = false; /* Flow of an interface set to be ignored */

        switch (flowHashingMode) {
          case flowhashing_exporter_ip:
            vIface = getDynInterface((u_int64_t)zflow->exporter_device_ip.u6_addr.u6_addr32[3], true);
            break;

          case flowhashing_iface_idx:
            if (flowHashingIgnoredInterfaces.find((u_int64_t)zflow->outIndex) ==
                flowHashingIgnoredInterfaces.end())
              vIfaceEgress = getDynInterface((u_int64_t)zflow->outIndex, true);
            else
              ignored = true;
            /* No break HERE, want to get two interfaces, one for the ingress
               and one for the egress. */

          case flowhashing_ingress_iface_idx:
            if (flowHashingIgnoredInterfaces.find((u_int64_t)zflow->inIndex) ==
                flowHashingIgnoredInterfaces.end())
              vIface = getDynInterface((u_int64_t)zflow->inIndex, true);
            else
              ignored = true;
            break;

          case flowhashing_exporter_ip_and_ingress_iface_idx:
            // ntop->getTrace()->traceEvent(TRACE_NORMAL, "[IP: %u][inIndex:
            // %u]", zflow->exporter_device_ip, zflow->inIndex);
            vIface = getDynInterface(
                (((u_int64_t)zflow->exporter_device_ip.u6_addr.u6_addr32[3]) << 32) + zflow->inIndex,
                true);
            break;

          case flowhashing_vrfid:
            vIface = getDynInterface((u_int64_t)zflow->vrfId, true);
            break;

          case flowhashing_vlan:
            vIface = getDynInterface((u_int64_t)zflow->vlan_id, true);
            break;

          default:
            break;
        }

        if (vIface) {
          ParserInterface* vPIface = dynamic_cast<ParserInterface*>(vIface);

          vPIface->processFlow(zflow);
        }

        if (vIfaceEgress) {
          ParserInterface* vPIface =
              dynamic_cast<ParserInterface*>(vIfaceEgress);

          vPIface->processFlow(zflow);
        }

        /* Without a sub-interface (e.g. too many of them) the flow is kept on
           this interface instead of being lost, as done for packets */
        if (vIface || vIfaceEgress || ignored) processed = true;
      }

      if (processed && (!showDynamicInterfaceTraffic())) return true;
    }
  }

  in_pkts = zflow->pkt_sampling_rate * zflow->in_pkts,
  in_bytes = zflow->pkt_sampling_rate * zflow->in_bytes,
  out_pkts = zflow->pkt_sampling_rate * zflow->out_pkts,
  out_bytes = zflow->pkt_sampling_rate * zflow->out_bytes;

  if (!ntop->getPrefs()->do_ignore_macs()) {
    u_int8_t zero_mac[6] = {0};

    if (memcmp(zflow->src_mac, zero_mac, 6)) {
      srcMac = getMac((u_int8_t*)zflow->src_mac, true /* Create if missing */,
                      true /* Inline call */);
      dstMac = getMac((u_int8_t*)zflow->dst_mac, true /* Create if missing */,
                      true /* Inline call */);
    }
  }

  srcIP.set(&zflow->src_ip), dstIP.set(&zflow->dst_ip);

  INTERFACE_PROFILING_SECTION_ENTER("NetworkInterface::processFlow: getFlow",
                                    0);

  /* Updating Flow */
  flow = getFlow(UNKNOWN_PKT_IFACE_IDX, srcMac, dstMac, zflow->vlan_id,
                 zflow->observationPointId, zflow->get_private_flow_id(),
                 NULL /* ICMPinfo */, &srcIP, &dstIP, zflow->src_port,
                 zflow->dst_port, zflow->l4_proto, &src2dst_direction,
                 zflow->first_switched, zflow->last_switched, 0, &new_flow,
                 true, (u_int8_t*)zflow->src_mac, (u_int8_t*)zflow->dst_mac);

  INTERFACE_PROFILING_SECTION_EXIT(0);

#ifdef DEDUPLICATION_DEBUG
  {
    char exp_buf[64];

    ntop->getTrace()->traceEvent(TRACE_NORMAL, "### %u <-> %u [exporterIP: %s]",
				 in_pkts, out_pkts,
				 Utils::intoaV6(zflow->exporter_device_ip, exp_buf, sizeof(exp_buf)));
  }
#endif

  if (flow) {
    /* Fix interface Id (if zero) */
    SNMPInterfaceRole in_role, out_role;

#if defined(NTOPNG_PRO)
    SNMPInterfaceRole main_role;

    in_role  = ntop->snmpGetInterfaceRole(&zflow->exporter_device_ip, zflow->inIndex);
    out_role = ntop->snmpGetInterfaceRole(&zflow->exporter_device_ip, zflow->outIndex);

    if ((in_role == role_transit) || (in_role == role_peering) || (in_role == role_ix))
      main_role = in_role;
    else
      main_role = out_role;
#else
    in_role = out_role = role_other;
#endif

    if (new_flow) {
      flow->addExporterInfo(&zflow->exporter_device_ip,
			    &zflow->next_hop,
			    &zflow->mapped_exporter_device_ip,
			    &zflow->mapped_next_hop,
			    zflow->exporter_site_id,
			    zflow->next_hop_site_id,
                            zflow->inIndex, zflow->outIndex,
			    in_role, out_role,
                            zflow->getFlowSource(), src2dst_direction);

#if defined(NTOPNG_PRO)
      incRoleBytes(in_pkts + in_bytes, main_role);
#endif
    } else {
      /* Existing flow */
      bool exporter_found = false, duplicated_flow = false;
      /* Compute what is the exporter per direction */
      struct ndpi_in6_addr addr = src2dst_direction ? flow->getOriginalExporterIP(&exporter_found) : flow->getOriginalReverseExporterIP(&exporter_found);

#if defined(NTOPNG_PRO)
      incRoleBytes(in_pkts + in_bytes, main_role);
#endif

      if (ntop->getPrefs()->isFlowDedupEnabled()
	  && exporter_found
/* If this is not the previous per-direction exporter, it is a duplicated flow exporter
   hence this flow is considered as duplicated */
          && (memcmp(&addr, &zflow->exporter_device_ip, sizeof(struct ndpi_in6_addr)) != 0)
	 )
	duplicated_flow = true;

      if(!duplicated_flow) {
#ifdef DEDUPLICATION_DEBUG
        char b1[64], b2[64], buf[256];

        ntop->getTrace()->traceEvent(TRACE_NORMAL, "flow exporter_ip=%s vs exporter_ip=%s",
				     Utils::intoaV6(addr, b1, sizeof(b1)),
				     Utils::intoaV6(zflow->exporter_device_ip, b2, sizeof(b2)));

        ntop->getTrace()->traceEvent(TRACE_NORMAL, "%s",
                                     flow->print(buf, sizeof(buf)));
#endif

        flow->addExporterInfo(&zflow->exporter_device_ip,
			      &zflow->next_hop,
			      &zflow->mapped_exporter_device_ip,
			      &zflow->mapped_next_hop,
			      zflow->exporter_site_id,
			      zflow->next_hop_site_id,
                              zflow->inIndex, zflow->outIndex,
			      in_role, out_role,
                              zflow->getFlowSource(), src2dst_direction);
      } else {
#ifdef NTOPNG_PRO
	if (flow_devices_stats) {
	  /*
	    Even if the flow is duplicated, we need to increment
	    interface statistics
	  */
	  flow_devices_stats->incStats(now, zflow->unique_source_id /* exporter */,
				       zflow->inIndex,
				       flow->getStatsProtocol(), out_pkts, out_bytes,
				       in_pkts, in_bytes, zflow->nprobe_source_id);
	}
#endif

	num_deduplicated_flows++;

#if 0
	ntop->getTrace()->traceEvent(TRACE_NORMAL, "Duplicated flow %u", num_deduplicated_flows);
#endif

	return (true); /* Flow handled albeit discarded */
      }
    }
  } else
    return (false);

#ifdef NTOPNG_PRO
  if (zflow->unique_source_id != 0) {
#if 0
    char buf[64], buf1[64];

    ntop->getTrace()->traceEvent(TRACE_NORMAL, "unique_source_id=%u, inIndex=%u, outIndex=%u, exporter_device_ip=%s, nprobe_ip=%s [%d / %d]",
				 zflow->unique_source_id,
				 flow->getFlowDeviceInIndex(),
				 flow->getOutIndex(),
				 Utils::intoaV6(zflow->exporter_device_ip, buf, sizeof(buf)),
				 Utils::intoaV6(zflow->nprobe_ip, buf1, sizeof(buf1)),
				 flow->getFlowDeviceInIndex(), flow->getOutIndex());
#endif

    if (!flow_devices_stats->checkExporterInterfaces(zflow->unique_source_id, zflow->inIndex,
						     zflow->outIndex, &zflow->exporter_device_ip,
						     zflow->nprobe_source_id, &zflow->nprobe_ip)) {
      exportersLimitReached();
      return (false);
    }
  }
#endif

  if (zflow->absolute_packet_octet_counters) {
    /* Ajdust bytes and packets counters if the zflow update contains absolute
       values.

       As flows may arrive out of sequence, special care is needed to avoid
       counting absolute values multiple times.

       http://www.cisco.com/c/en/us/td/docs/security/asa/special/netflow/guide/asa_netflow.html#pgfId-1331296
       Different events in the life of a flow may be issued in separate NetFlow
       packets and may arrive out-of-order at the collector. For example, the
       packet containing a flow teardown event may reach the collector before
       the packet containing a flow creation event. As a result, it is important
       that collector applications use the Event Time field to correlate events.
    */

    u_int64_t in_cur_pkts = src2dst_direction ? flow->get_packets_cli2srv()
                                              : flow->get_packets_srv2cli(),
              in_cur_bytes = src2dst_direction ? flow->get_bytes_cli2srv()
                                               : flow->get_bytes_srv2cli();
    u_int64_t out_cur_pkts = src2dst_direction ? flow->get_packets_srv2cli()
                                               : flow->get_packets_cli2srv(),
              out_cur_bytes = src2dst_direction ? flow->get_bytes_srv2cli()
                                                : flow->get_bytes_cli2srv();
    bool out_of_sequence = false;

    if (in_pkts) {
      if (in_pkts >= in_cur_pkts)
        in_pkts -= in_cur_pkts;
      else
        in_pkts = 0, out_of_sequence = true;

      update_seen = true;
    }

    if (in_bytes) {
      if (in_bytes >= in_cur_bytes)
        in_bytes -= in_cur_bytes;
      else
        in_bytes = 0, out_of_sequence = true;
    }

    if (out_pkts) {
      if (out_pkts >= out_cur_pkts)
        out_pkts -= out_cur_pkts;
      else
        out_pkts = 0, out_of_sequence = true;

      update_seen = true;
    }

    if (out_bytes) {
      if (out_bytes >= out_cur_bytes)
        out_bytes -= out_cur_bytes;
      else
        out_bytes = 0, out_of_sequence = true;
    }

    if (out_of_sequence) {
#ifdef ABSOLUTE_COUNTERS_DEBUG
      char flowbuf[265];

      ntop->getTrace()->traceEvent(
          TRACE_WARNING,
          "A flow received an update with absolute values smaller than the "
          "current values. "
          "[in_bytes: %u][in_cur_bytes: %u][out_bytes: %u][out_cur_bytes: %u]"
          "[in_pkts: %u][in_cur_pkts: %u][out_pkts: %u][out_cur_pkts: %u]\n"
          "%s",
          in_bytes, in_cur_bytes, out_bytes, out_cur_bytes,
          in_pkts, in_cur_pkts, out_pkts, out_cur_pkts,
          flow->print(flowbuf, sizeof(flowbuf)));
#endif
    }
  }

  if (zflow->tcp.clientNwLatency.tv_sec || zflow->tcp.clientNwLatency.tv_usec) {
    /* As nProbe divides RTT by 2, we need to double it */
    zflow->tcp.clientNwLatency.tv_sec *= 2,
        zflow->tcp.clientNwLatency.tv_usec *= 2;
    flow->setFlowRTT(&zflow->tcp.clientNwLatency, src2dst_direction);
  }

  if (zflow->tcp.serverNwLatency.tv_sec || zflow->tcp.serverNwLatency.tv_usec) {
    /* As nProbe divides RTT by 2, we need to double it */
    zflow->tcp.serverNwLatency.tv_sec *= 2,
        zflow->tcp.serverNwLatency.tv_usec *= 2;
    flow->setFlowRTT(&zflow->tcp.serverNwLatency, !src2dst_direction);
  }

  flow->setEndReason(zflow->getEndReason());
  if (zflow->tcp.in_window)
    flow->setFlowTcpWindow(zflow->tcp.in_window, src2dst_direction);
  if (zflow->tcp.out_window)
    flow->setFlowTcpWindow(zflow->tcp.out_window, !src2dst_direction);

  if (zflow->getFlowVerdict() == 2 /* DROP */)
    flow->setDropVerdict(DROP_REASON_PROBE_VERDICT);

  flow->setRisk(zflow->getRisk());
  flow->setTOS(zflow->src_tos, src2dst_direction), flow->setTOS(zflow->dst_tos, !src2dst_direction);
  flow->setRTT();

  if (zflow->getWLANSSID())
    flow->setWLANInfo(zflow->getWLANSSID(), zflow->getWTPMACAddress());

  if (zflow->getL7JSON()) flow->setL7JSON(zflow->getL7JSON());

  if (zflow->isSwapped()) flow->set_swap_done();

  /* The direction of the record (see preprocessFlow()): the flow is reversed
   * when the record is (not swapped, flow swap heuristic disabled), or when
   * the record goes from the server to the client of the flow, but not both */
  if (zflow->isDirectionSet())
    flow->setCollectedDirection(
        zflow->isDirectionDecided(),
        zflow->isDirectionReversed() != (!src2dst_direction),
        zflow->isDirectionByLowerPort(), &src2dst_direction);

  flow->setFlowSource(zflow->getFlowSource());

  if (src2dst_direction && (zflow->tcp.applLatencyMsec != 0))
    flow->setFlowApplLatency(zflow->tcp.applLatencyMsec);

  /* Update process and container info */
  if (zflow->hasParsedeBPF() && src2dst_direction) {
    bool swap_direction = ((ntohs(zflow->src_port) == flow->get_cli_port()) &&
                           (ntohs(zflow->dst_port) == flow->get_srv_port()))
      ? false : true;

    flow->setParsedeBPFInfo(zflow, swap_direction);

    /* Now refresh the flow last seen so it will stay active as long as we keep
     * receiving updates */
    flow->updateSeen();
  }

#if 0
  char buf[355];

  ntop->getTrace()->traceEvent(TRACE_NORMAL, "%s",
			       Utils::intoaV6(zflow->exporter_device_ip, buf, sizeof(buf)));
#endif

#ifdef MAC_DEBUG
  char bufm1[32], bufm2[32];

  ntop->getTrace()->traceEvent(
      TRACE_NORMAL, "Processing Flow [src mac: %s][dst mac: %s][src2dst: %i]",
      Utils::formatMac(srcMac->get_mac(), bufm1, sizeof(bufm1)),
      Utils::formatMac(dstMac->get_mac(), bufm2, sizeof(bufm2)),
      (src2dst_direction) ? 1 : 0);
#endif

  /* The traffic of the MACs is the traffic of their flows, accounted by
   * Flow::hosts_periodic_stats_update() as for the packet interfaces */
  if (likely(srcMac != NULL)) srcMac->setSourceMac();

  if (zflow->l4_proto == IPPROTO_TCP) {
    if (zflow->tcp.client_tcp_flags || zflow->tcp.server_tcp_flags) {
      /* There's a breadown between client and server TCP flags */
      if (zflow->tcp.client_tcp_flags)
        flow->updateTcpFlags(&now_tv, zflow->tcp.client_tcp_flags,
                             src2dst_direction, new_flow);

      if (zflow->tcp.server_tcp_flags)
        flow->updateTcpFlags(&now_tv, zflow->tcp.server_tcp_flags,
                             !src2dst_direction, new_flow);
    } else if (zflow->tcp.tcp_flags) {
      /* Only the flags of both directions in OR (TCP_FLAGS, e.g. NetFlow
       * exported by a router): the direction of each flag is unknown, they are
       * set as sent by the source of the record */
      flow->updateTcpFlags(&now_tv, zflow->tcp.tcp_flags, src2dst_direction,
                           new_flow);
    }

    if (zflow->tcp.client_tcp_flags && zflow->tcp.server_tcp_flags)
      flow->calculateConnectionState(true);

    flow->updateTcpSeqIssues(zflow);

    flow->incTcpBadStats(true, flow->get_cli_host(), flow->get_srv_host(), this,
                         zflow->tcp.ooo_in_pkts, zflow->tcp.retr_in_pkts,
                         zflow->tcp.lost_in_pkts, 0 /* TODO: add keepalive */);
    flow->incTcpBadStats(false, flow->get_cli_host(), flow->get_srv_host(),
                         this, zflow->tcp.ooo_out_pkts,
                         zflow->tcp.retr_out_pkts, zflow->tcp.lost_out_pkts,
                         0 /* TODO: add keepalive */);
  }

  if (flow->addFlowStats(
          new_flow, src2dst_direction, in_pkts, in_bytes, 0, out_pkts,
          out_bytes, 0, zflow->pkt_sampling_rate * zflow->in_fragments,
          zflow->pkt_sampling_rate * zflow->out_fragments,
          zflow->first_switched, zflow->last_switched) == false) {
    if (update_seen) {
      flow->updateSeen(zflow->last_switched);
      flow->callFlowUpdate(zflow->last_switched);
    }
  }

  if (zflow->getPostNATSrcIp()) {
    flow->addPostNATIPv4(zflow->getPostNATSrcIp(), zflow->getPostNATDstIp());
    flow->addPostNATPort(zflow->getPostNATSrcPort(),
                         zflow->getPostNATDstPort());
  }

  if (!flow->isDetectionCompleted()) {
    ndpi_protocol p = getConstNdpiUnknownProtocol();
    ndpi_protocol guessed_protocol = getConstNdpiUnknownProtocol();

    p.proto.app_protocol = zflow->l7_proto.proto.app_protocol;
    p.proto.master_protocol = zflow->l7_proto.proto.master_protocol;
    p.category = NDPI_PROTOCOL_CATEGORY_UNSPECIFIED;

#if 0
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "L7 Protocol [master: %u][app: %u]",
				 p.proto.master_protocol,
				 p.proto.app_protocol);
#endif

    /*
      First, there's an attempt to guess the protocol so that custom protocols
      defined in ntopng will still be applied to the protocols detected by
      nprobe.
    */
    if (zflow->src_ip.isIPv4()) {
      guessed_protocol = ndpi_guess_undetected_protocol_v4(
          get_ndpi_struct(), flow->get_ndpi_flow(), flow->get_protocol(),
          ntohl(zflow->src_ip.get_ipv4()), ntohs(zflow->src_port),
          ntohl(zflow->dst_ip.get_ipv4()), ntohs(zflow->dst_port));
    } else {
      /* IPv6: use protcol guess only based on ports/protocol */

      guessed_protocol = ndpi_guess_undetected_protocol_v4(
          get_ndpi_struct(), flow->get_ndpi_flow(), flow->get_protocol(), 0,
          ntohs(zflow->src_port), 0, ntohs(zflow->dst_port));
    }

    guessed_protocol.proto.app_protocol = ndpi_map_ndpi_id_to_user_proto_id(
        get_ndpi_struct(), guessed_protocol.proto.app_protocol);
    guessed_protocol.proto.master_protocol = ndpi_map_ndpi_id_to_user_proto_id(
        get_ndpi_struct(), guessed_protocol.proto.master_protocol);
    p.category = guessed_protocol.category;

    flow->setFlowVerdict(zflow->getFlowVerdict());
    flow->setJSONInfo(zflow->getAdditionalFieldsJSON());
    flow->setTLVInfo(zflow->getAdditionalFieldsTLV());

    /* This is now incremented in Flow::hosts_periodic_stats_update
     * by calling iface->incLocalStats
     flow->updateInterfaceLocalStats(src2dst_direction,
     zflow->pkt_sampling_rate*(in_pkts+out_pkts),
     zflow->pkt_sampling_rate*(in_bytes+out_bytes));
    */

#ifdef NTOPNG_PRO
    if (zflow->getCustomApp().pen) {
      flow->setCustomApp(zflow->getCustomApp());

      if (custom_app_stats ||
          (custom_app_stats = new (std::nothrow) CustomAppStats(this))) {
        custom_app_stats->incStats(
            zflow->getCustomApp().remapped_app_id,
            zflow->pkt_sampling_rate * (in_bytes + out_bytes));
      }
    }
#endif

    /*
      Set detected nDPI protocol *before* updating L7 info
      like "flow->updateDNS" as they check the actual protocol
    */

    if (/* If nprobe acts is in collector-passthrough mode L7_PROTO is not
           present, using the protocol guess on the ntopng side is desirable in
           this case */
        ((p.proto.app_protocol == NDPI_PROTOCOL_UNKNOWN) &&
         (p.proto.master_protocol == NDPI_PROTOCOL_UNKNOWN)) ||
        /* If the protocol is greater than NDPI_MAX_SUPPORTED_PROTOCOLS, it
           means it is a custom protocol so the application protocol received
           from nprobe can be overridden */
        isCustomDPIProtocol(guessed_protocol.proto.app_protocol)) {
      p = guessed_protocol;
    }

    if (zflow->hasParsedeBPF()) {
      /* nProbe Agent does not perform nDPI detection */
      p.proto.master_protocol = guessed_protocol.proto.master_protocol;
      p.proto.app_protocol = guessed_protocol.proto.app_protocol;
    }

    /* Now, depending on the q and on the zflow, there's an additional check
       to possibly override the category, according to the rules specified
       in ntopng */
    flow->fillZMQFlowCategory(&p);

#if 0
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "Setting L7 Protocol [master: %u][app: %u]",
				 p.proto.master_protocol,
				 p.proto.app_protocol);
#endif

    /* The confidence before the protocol: the detection completed now relies
     * on it (e.g. the ports learnt from a protocol only guessed, see
     * Flow::updateServerPortsStats) */
    flow->setConfidence(zflow->getConfidence());
    flow->setNdpiConfidence(zflow->getConfidence());

    /* Here everything is setup and it is possible to set the actual protocol to
     * the flow */
    flow->setDetectedProtocol(p, src2dst_direction);

    /*
      Parse flow info into the corresponding element (without overriding
      plugin-generated data:
      - When nProbe has plugins enabled, plugin data is taken
      - When nProbe has no plugins enabled, then nDPI data is taken
    */
    if (zflow->getL7Info() && zflow->getL7Info()[0]) {
      if (flow->isDNS()) {
        if (!zflow->getDNSQuery()) zflow->setDNSQuery(zflow->getL7Info());
      } else if (flow->isHTTP()) {
        if (!zflow->getHTTPsite()) {
          zflow->setHTTPsite(zflow->getL7Info());
          if (flow->get_cli_host())
            flow->get_cli_host()->incrVisitedWebSite(zflow->getHTTPsite());
        }
      } else if (flow->isTLS()) {
        if (!zflow->getTLSserverName()) {
          zflow->setTLSserverName(zflow->getL7Info());
          if (flow->get_cli_host())
            flow->get_cli_host()->incrVisitedWebSite(zflow->getTLSserverName());
        }
      }
    }

    flow->setErrorCode(zflow->getL7ErrorCode());

    if (flow->get_protocol() == IPPROTO_ICMP)
      flow->setICMPTypeCode(zflow->icmp_type_code);

    if (flow->isDNS()) flow->updateDNS(zflow);
    if (flow->isHTTP()) flow->updateHTTP(zflow);

    if (flow->isTLS()) {
      flow->updateTLS(zflow);

      if (zflow->getJA4cHash()) flow->updateJA4C(zflow->getJA4cHash());
    }

#ifdef NTOPNG_PRO
    if (flow->isModbus() || flow->isS7Comm() || flow->isProfinet()) {
      flow->updateOTStats(zflow);
    }
#endif

    if (flow->isSMTP()) {
      if (zflow->getSMTPMailFrom())
        flow->setSMTPMailFrom(zflow->getSMTPMailFrom());
      if (zflow->getSMTPRcptTo()) flow->setSMTPRcptTo(zflow->getSMTPRcptTo());
    }

    if (flow->isDHCP()) {
      if (zflow->getDHCPClientName()) {
        flow->setDHCPHostName(zflow->getDHCPClientName());
      }
    }

    if (flow->isSIP()) {
      if (zflow->getSIPCallId()) flow->setSIPCallId(zflow->getSIPCallId());
    }

    if (zflow->getRiskName()) flow->setFlowRiskName(zflow->getRiskName());

    if (zflow->getBittorrentHash())
      flow->setBTHash(zflow->getBittorrentHash(true));

    if (zflow->vrfId)  flow->setVRFid(zflow->vrfId);

    /* First set ASN as peerAS and validate with GeoIP... */
    if (zflow->prev_adjacent_as)
      flow->setSrcPeerAS(zflow->prev_adjacent_as);
    else {
      if (zflow->src_as)
	flow->setSrcPeerAS(zflow->src_as);
    }

    if (zflow->next_adjacent_as)
      flow->setDstPeerAS(zflow->next_adjacent_as);
    else {
      if (zflow->dst_as)
	flow->setDstPeerAS(zflow->dst_as);
    }

    /* ...then set BGP info if available */
    if (zflow->getClientBGPInfo()) flow->setClientBGPInfo(zflow->getClientBGPInfo());
    if (zflow->getServerBGPInfo()) flow->setServerBGPInfo(zflow->getServerBGPInfo());
    flow->computeASN();

    flow->setQoE(zflow->getQoESrc2Dst(), zflow->getQoEDst2Src());

    flow->setClientOSHint(zflow->getOSHint());

    /* Once per flow, as on the packet interfaces (see Flow::freeDPIMemory):
     * the next updates of the flow carry the same fingerprint (nDPI computes
     * it once per flow), see Flow::setTCPFingerprint */
    if (zflow->getTCPFingerprint() && (flow->getTCPFingerprint() == NULL)) {
      flow->setHostTCPFingerprint(
          zflow->getTCPFingerprint(),
          ndpi_get_os_from_tcp_fingerprint(get_ndpi_struct(),
                                           zflow->getTCPFingerprint()));
    }

    if (zflow->getBittorrentHash())
      flow->setBittorrentHash(zflow->getBittorrentHash(),
                              strlen(zflow->getBittorrentHash()));

    flow->updateTCPStats(zflow->get_tcp_stats(true),
                         zflow->get_tcp_stats(false));

    if (zflow->getRiskInfo()) {
      json_object *o, *obj;
      enum json_tokener_error jerr = json_tokener_success;

      // ntop->getTrace()->traceEvent(TRACE_NORMAL, "[%s]",
      // zflow->flow_risk_info);

      /*
        We use riskInfo to grab some flow attributes
        to enrich the memory flor representation
      */
      if ((o = json_tokener_parse_verbose(zflow->getRiskInfo(), &jerr)) !=
          NULL) {
        /*
          This is text set by the exporter that the flow serializes as is
          (raw) in its JSON and in the one of its alerts, see
          Flow::serializeJSONRiskInfo(): pass it on only if it is a JSON
          object, limited to its { "<risk id>": "<info>" } members, so that
          it cannot alter the JSON it is added to.
        */
        if (json_object_is_type(o, json_type_object)) {
          char unidirectional_key[8];
          const char* unidirectional_info;

          json_object_object_foreach(o, risk_id, risk_info) {
            if (!json_object_is_type(risk_info, json_type_string))
              json_object_object_del(o, risk_id);
          }

          /* See Flow::getUnidirectionalTrafficInfo(): the counters include
           * this record and its direction (see setCollectedDirection()) */
          snprintf(unidirectional_key, sizeof(unidirectional_key), "%u",
                   (unsigned)NDPI_UNIDIRECTIONAL_TRAFFIC);

          if (json_object_object_get_ex(o, unidirectional_key, NULL) &&
              (unidirectional_info = flow->getUnidirectionalTrafficInfo()))
            json_object_object_add(o, unidirectional_key,
                                   json_object_new_string(unidirectional_info));

          flow->setJSONRiskInfo((char*)json_object_to_json_string_ext(
              o, JSON_C_TO_STRING_PLAIN));
        }

        /* NOTE: keep in sync with  FlowRisk::ignoreRisk() */
        if (json_object_object_get_ex(
                o, "6" /* NDPI_TLS_SELFSIGNED_CERTIFICATE */, &obj)) {
          const char* issuerDN = json_object_get_string(obj);

          if (flow->isTLS()) flow->setTLSCertificateIssuerDN((char*)issuerDN);
        } else if (json_object_object_get_ex(
                       o, "16" /* NDPI_SUSPICIOUS_DGA_DOMAIN */, &obj)) {
          const char* dgaDomain = json_object_get_string(obj);

          flow->setDGADomain((char*)dgaDomain);
        }

        json_object_put(o);
      }
    }

    if (zflow->getExternalAlert()) {
      enum json_tokener_error jerr = json_tokener_success;
      json_object* o =
          json_tokener_parse_verbose(zflow->getExternalAlert(), &jerr);

      if (o) flow->setExternalAlert(o);
    }

    flow->updateSuspiciousDGADomain();
  }

#ifdef NTOPNG_PRO
  if (zflow->unique_source_id) {
    if (flow_devices_stats) {
      flow_devices_stats->incStats(
          now, zflow->unique_source_id, zflow->inIndex,
          flow->getStatsProtocol(), out_pkts, out_bytes, in_pkts, in_bytes,
          zflow->nprobe_source_id);

      /* If the SNMP device is actually an host with an SNMP agent, then traffic
         can enter and leave it from the same interface (think to a management
         interface). For this reason it is important to check the outIndex and
         increase its counters only if it is different from inIndex to avoid
         double counting. */

      if (zflow->outIndex != zflow->inIndex)
        flow_devices_stats->incStats(
            now, zflow->unique_source_id, zflow->outIndex,
            flow->getStatsProtocol(), in_pkts, in_bytes, out_pkts, out_bytes,
            zflow->nprobe_source_id);
    }
  }
#endif

  /* Do not put incStats before guessing the flow protocol */
  u_int16_t eth_type = srcIP.isIPv4() ? ETHERTYPE_IP : ETHERTYPE_IPV6;

#if 0
  ntop->getTrace()->traceEvent(TRACE_WARNING, "%s(%d) [in: %u][out: %u]",
			       (zflow->direction == 0 /* RX */) ? "RX" : "TX",
			       zflow->direction,
			       in_bytes, out_bytes);
#endif

  bool unknown_direction = (zflow->direction == UNKNOWN_FLOW_DIRECTION);
  if (unknown_direction) {
    if (flow->isLocalToRemote())
      zflow->direction = 1 /* TX */;
    else
      zflow->direction = 0 /* RX */;
  }

#if 1  // #ifdef DEBUG
  char a[32], b[32];

  ntop->getTrace()->traceEvent(
      TRACE_INFO, "%sFlow Direction: %u (%s) [ntopng: %s][%s -> %s]",
      unknown_direction ? "Computed " : "", zflow->direction,
      zflow->direction ? "L->R" : "R->L",
      flow->isLocalToRemote() ? "L->R" : "R->L",
      flow->get_cli_ip_addr()->print(a, sizeof(a)),
      flow->get_srv_ip_addr()->print(b, sizeof(b)));
#endif

  /* No MACs: their traffic is accounted with the flows (see above) */
  if (zflow->direction == 0 /* RX */) {
    if (in_pkts)
      incStats(true /* Ingress */, now, eth_type, flow->getStatsProtocol(),
               flow->get_protocol_category(), zflow->l4_proto, in_bytes,
               in_pkts, NULL, NULL);
    if (out_pkts)
      incStats(false /* Egress */, now, eth_type, flow->getStatsProtocol(),
               flow->get_protocol_category(), zflow->l4_proto, out_bytes,
               out_pkts, NULL, NULL);
    if (zflow->getHRDstToSrcBytes()) {
      flow->updateHRSrc2DstBytes(parseHRBytesString(zflow->getHRDstToSrcBytes()), zflow->first_switched);
      setHasHRFlows();
    }
    if (zflow->getHRSrcToDstBytes()) {
      flow->updateHRDst2SrcBytes(parseHRBytesString(zflow->getHRSrcToDstBytes()), zflow->first_switched);
      setHasHRFlows();
    }
  } else { /* TX */
    if (out_bytes)
      incStats(true /* Ingress */, now, eth_type, flow->getStatsProtocol(),
               flow->get_protocol_category(), zflow->l4_proto, out_bytes,
               out_pkts, NULL, NULL);
    if (in_pkts)
      incStats(false /* Egress */, now, eth_type, flow->getStatsProtocol(),
               flow->get_protocol_category(), zflow->l4_proto, in_bytes,
               in_pkts, NULL, NULL);
    if (zflow->getHRSrcToDstBytes()) {
      flow->updateHRSrc2DstBytes(parseHRBytesString(zflow->getHRSrcToDstBytes()), zflow->first_switched);
      setHasHRFlows();
    }
    if (zflow->getHRDstToSrcBytes()) {
      flow->updateHRDst2SrcBytes(parseHRBytesString(zflow->getHRDstToSrcBytes()), zflow->first_switched);
      setHasHRFlows();
    }
  }

#ifdef NTOPNG_PRO
  /* DHCP storm detection (note: DHCP message type is not exported) */
  if (flow->getStatsProtocol() == NDPI_PROTOCOL_DHCP)
    checkDHCPStorm(now, in_pkts + out_pkts, zflow->src_mac, &srcIP,
                   zflow->vlan_id, 0 /* Unknown BOOTP op */, NULL);
#endif

#ifdef NTOPNG_PRO
  /* Check if direct flow dump is enabled */
  if (ntop->getPrefs()->do_dump_flows_direct() &&
      (ntop->getPrefs()->is_flows_dump_enabled())) {
    /* Dump flow */
    flow->dump(zflow->last_switched, true /* last dump before free */);
  }
#endif

  /* purge is actually performed at most one time every FLOW_PURGE_FREQUENCY */
  // purgeIdle(zflow->last_switched);

  return (true);
}

/* **************************************************** */

void ParserInterface::reloadCompanions() {
  char key[CONST_MAX_LEN_REDIS_KEY];
  int num_companions;
  char** companions = NULL;
  bool found;

  if (!ntop->getRedis()) return;

  snprintf(key, sizeof(key), CONST_IFACE_COMPANIONS_SET, get_id());
  num_companions = ntop->getRedis()->smembers(key, &companions);

  companions_lock.lock(__FILE__, __LINE__);

  if (num_companion_interfaces > 0) {
    /* Check and possibly remove old companions */
    for (int i = 0; i < MAX_NUM_COMPANION_INTERFACES; i++) {
      if (!companion_interfaces[i]) continue;

      found = false;
      for (int j = 0; j < num_companions; j++) {
        if (companion_interfaces[i]->get_id() == atoi(companions[j])) {
          found = true;
          break;
        }
      }

      if (!found) {
        // ntop->getTrace()->traceEvent(TRACE_NORMAL, "Removed companion
        // interface [interface: %s][companion: %s]", get_name(),
        // companion_interfaces[i]->get_name());
        companion_interfaces[i] = NULL;
        num_companion_interfaces--;
      }
    }
  }

  if (num_companions > 0) {
    /* Check and possibly add new companions */
    for (int i = 0; i < num_companions; i++) {
      found = false;
      for (int j = 0; j < MAX_NUM_COMPANION_INTERFACES; j++) {
        if (companion_interfaces[j] &&
            companion_interfaces[j]->get_id() == atoi(companions[i])) {
          found = true;
          break;
        }
      }

      if (!found) {
        if (num_companion_interfaces < MAX_NUM_COMPANION_INTERFACES) {
          for (int j = 0; j < MAX_NUM_COMPANION_INTERFACES; j++) {
            if (!companion_interfaces[j]) {
              companion_interfaces[j] =
                  ntop->getInterfaceById(atoi(companions[i]));

              if (companion_interfaces[j]) {
                num_companion_interfaces++;
                // ntop->getTrace()->traceEvent(TRACE_NORMAL, "Added new
                // companion interface [interface: %s][companion: %s]",
                // 			     get_name(),
                // companion_interfaces[j]->get_name());
              }

              break;
            }
          }
        } else
          ntop->getTrace()->traceEvent(
              TRACE_ERROR,
              "Too many companion interfaces defined [interface: %s]",
              get_name());
      }

      free(companions[i]);
    }
  }

  companions_lock.unlock(__FILE__, __LINE__);

  if (companions) free(companions);

  // ntop->getTrace()->traceEvent(TRACE_NORMAL, "Companion interface reloaded
  // [interface: %s][companion: %s]", 			       get_name(),
  // companion_interface ? companion_interface->get_name() : "NULL");
}

/* **************************************************** */

void ParserInterface::deliverFlowToCompanions(ParsedFlow* const flow) {
  if (num_companion_interfaces > 0) {
    NetworkInterface* flow_interface =
        flow->ifname ? ntop->getNetworkInterface(flow->ifname) : NULL;

    for (int i = 0; i < MAX_NUM_COMPANION_INTERFACES; i++) {
      NetworkInterface* cur_companion = companion_interfaces[i];

      if (!cur_companion) continue;

      // ntop->getTrace()->traceEvent(TRACE_NORMAL,
      //         "Trying to enqueue flow to companion interface [from: %s][to:
      //         %s]", get_name(), cur_companion->get_name());

      if (cur_companion->isTrafficMirrored() ||
          !cur_companion->isPacketInterface()) {
        cur_companion->enqueueFlowToCompanion(flow,
                                              true /* Skip loopback traffic */);
      } else if (cur_companion == flow_interface) {
        cur_companion->enqueueFlowToCompanion(
            flow, false /* do NOT skip loopback traffic */);
      }
    }
  }
}

/* **************************************************** */

#ifdef NTOPNG_PRO
void ParserInterface::exportersLimitReached() {
  static bool shown = false;

  if (shown) return;

  ntop->getTrace()->traceEvent(
      TRACE_NORMAL, "Flows may be dropped due to license limitations");

  ntop->getTrace()->traceEvent(
      TRACE_NORMAL, "Exporters: %d/%d max | Exporter Interfaces: %d/%d max",
      ntop->getNumFlowExporters(), get_max_num_flow_exporters(),
      ntop->getNumFlowExportersInterfaces(),
      get_max_num_flow_exporters_interfaces());

  ntop->getRedis()->set(EXPORTERS_EXCEEDED_LIMITS_KEY, "1");

  shown = true;
}
#endif

#endif
