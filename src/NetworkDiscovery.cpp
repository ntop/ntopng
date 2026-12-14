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

/* ******************************* */

NetworkDiscovery::NetworkDiscovery(NetworkInterface* _iface) {
  char errbuf[PCAP_ERRBUF_SIZE];
  const char* ifname;

  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[new] %s", __FILE__);

  iface = _iface;
  ifname = iface->altDiscoverableName();

  if (ifname == NULL) ifname = iface->get_name();

  mdns_vm = NULL;
  debug_mode = false;

  /* Open pcap socket to capture ARP traffic */

#if !defined(__arm__)
  if ((pd = pcap_open_live(ifname, 128 /* snaplen */, 0 /* no promisc */, 5,
                           errbuf)) == NULL)
#else
  /* pcap_next can really block a lot if we do not activate immediate mode! See
   * https://github.com/mfontanini/libtins/issues/180 */
  if (((pd = pcap_create(ifname, errbuf)) == NULL) ||
      (pcap_set_timeout(pd, 5) != 0) || (pcap_set_snaplen(pd, 128) != 0) ||
      (pcap_set_immediate_mode(pd, 1) != 0) || /* enable immediate mode */
      (pcap_activate(pd) != 0))
#endif
  {
    ntop->getTrace()->traceEvent(TRACE_ERROR,
                                 "Unable to create pcap socket on %s [%d/%s]",
                                 ifname, errno, strerror(errno));
    if (pd) pcap_close(pd);
    pd = NULL;
    udp_sock = -1;
    throw("Unable to start Network Discovery");
  }

  /* Set ARP filter */
  // arp[x:y] - from byte 6 for 2 bytes
  // (arp.opcode == 2 -> reply)
  const char* bpfFilter = "arp && arp[6:2] = 2";

  if (pcap_compile(pd, &fcode, bpfFilter, 1, 0xFFFFFF00) == 0) {
    if (pcap_setfilter(pd, &fcode) != 0) {
      pcap_freecode(&fcode);
      pcap_close(pd);
      pd = NULL;
      throw("Unable to set ARP filter for Network Discovery");
    }
  } else {
    pcap_close(pd);
    pd = NULL;
    throw("Failure compiling ARP filter for Network Discovery");
  }

  /* Open UDP socket */

  if ((udp_sock = Utils::openSocket(AF_INET, SOCK_DGRAM, 0,
                                    "NetworkDiscovery UDP")) != -1) {
    int rc;

    errno = 0;
    rc = Utils::bindSockToDevice(udp_sock, AF_INET, ifname);

    if ((rc < 0) && (errno != 0)) {
      ntop->getTrace()->traceEvent(TRACE_ERROR,
                                   "Unable to bind socket to %s [%d/%s]",
                                   ifname, errno, strerror(errno));
    }
  } else {
    pcap_freecode(&fcode);
    pcap_close(pd);
    pd = NULL;
    throw("Unable to start network discovery");
  }
}

/* ******************************* */

NetworkDiscovery::~NetworkDiscovery() {
  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[delete] %s", __FILE__);

  if (pd) pcap_close(pd);

  Utils::closeSocket(udp_sock);

  pcap_freecode(&fcode);
}

/* ******************************************* */

u_int32_t NetworkDiscovery::wrapsum(u_int32_t sum) {
  sum = ~sum & 0xFFFF;
  return (htons(sum));
}
/* ******************************* */

u_int16_t NetworkDiscovery::in_cksum(u_int8_t* buf, u_int16_t buf_len,
                                     u_int32_t sum) {
  u_int i;

  for (i = 0; i < (buf_len & ~1U); i += 2) {
    sum += (u_int16_t)ntohs(*((u_int16_t*)(buf + i)));
    if (sum > 0xFFFF) sum -= 0xFFFF;
  }

  if (i < buf_len) {
    sum += buf[i] << 8;
    if (sum > 0xFFFF) sum -= 0xFFFF;
  }

  return sum;
}

/* ******************************* */

void NetworkDiscovery::queueMDNSResponse(u_int32_t src_ip_nw_byte_order,
                                         u_char* mdnsreply,
                                         u_int mdnsreply_len) {
  if (mdns_vm) {
    m.lock(__FILE__, __LINE__);

    /*
      Trick to avoid locking all the time whenver there
      is a MDNS response to decode, but we need to recheck
    */
    if (mdns_vm) {
      char outbuf[1024], ipbuf[32];
      char* ip =
          Utils::intoaV4(ntohl(src_ip_nw_byte_order), ipbuf, sizeof(ipbuf));

      dissectMDNS(mdnsreply, mdnsreply_len, outbuf, sizeof(outbuf));

#ifdef MDNS_DEBUG_DISSECT
      ntop->getTrace()->traceEvent(TRACE_NORMAL, "[MDNS] %s [%s]", ip, outbuf);
#endif
      dissectMDNS(mdnsreply, mdnsreply_len, outbuf, sizeof(outbuf));

      if (outbuf[0] != '\0') lua_push_str_table_entry(mdns_vm, ip, outbuf);
    }

    m.unlock(__FILE__, __LINE__);
  }
}

/* ******************************* */

typedef struct {
  NetworkDiscovery* obj;
  int fd;
  int mdns_sock;
  lua_State* vm;
  struct sockaddr_in* mdns_dest;
  ndpi_dns_packet_header* dns_h;
  char* mdnsbuf;
  struct arp_packet* arp;
  u_int dns_query_len;
  const char* ifname;
} arp_data;

/*
  ARP replies are not authenticated and their sender address is actively probed
  (MDNS here, SSH and HTTP in Lua): to avoid SSRF accept only the addresses that
  belong to the (interface) networks being scanned
*/
static bool is_scanned_address(NetworkInterface* iface,
                               u_int32_t ip_nw_byte_order) {
  IpAddress ipa;

  ipa.set(ip_nw_byte_order);

  /* NOTE: lock-free match, as the tree is locked while arpScan() walks it */
  return (ipa.findAddress(iface->getInterfaceNetworks()) != NULL);
}

/* ******************************* */

/* Scan all hosts in a Network */
static void arp_scan_hosts(ndpi_patricia_node_t* node, void* data,
                           void* user_data) {
  u_int32_t netp, maskp;
  arp_data* arp_d = (arp_data*)user_data;
  ndpi_prefix_t* prefix = ndpi_patricia_get_node_prefix(node);

  if (prefix->family == AF_INET) {
    struct in_addr sender_ip;
    u_int32_t bitlen = prefix->bitlen;
    void* data = ndpi_patricia_get_node_data(node);

    /* Do not discover networks larger than /23 */
    if (bitlen < 23) bitlen = 23;

    netp = ntohl(prefix->add.sin.s_addr);
    maskp = (0xFFFFFFFF << (32 - prefix->bitlen)) & 0xFFFFFFFF;

    if (data)
      sender_ip.s_addr = inet_addr((char*)data);
    else
      sender_ip.s_addr = 0;

    arp_d->obj->sendArpNetwork(arp_d, netp, maskp, sender_ip.s_addr);
  }
}

/* ******************************* */

/*
  Code portions courtesy of Andrea Zerbinati <zeran23@gmail.com>
  and Luca Peretti <lucaperetti.lp@gmail.com>
*/
void NetworkDiscovery::sendArpNetwork(void* data, u_int32_t netp,
                                      u_int32_t maskp, u_int32_t sender_ip) {
  u_char mdnsreply[1500];
  u_int32_t first_ip, last_ip, host_ip;
  struct arp_packet* reply;
  struct pcap_pkthdr h;
  char macbuf[32], ipbuf[32];
  arp_data* arp_d = (arp_data*)data;
  int mdns_sock = arp_d->mdns_sock;
  lua_State* vm = arp_d->vm;
  struct sockaddr_in* mdns_dest = arp_d->mdns_dest;
  ndpi_dns_packet_header* dns_h = arp_d->dns_h;
  struct arp_packet* arp = arp_d->arp;

  arp->arph.arp_spa = sender_ip;

  first_ip = netp & maskp, last_ip = netp + (~maskp);
  first_ip++, last_ip--;

  if ((last_ip - first_ip) > MAX_NUM_ARP_SCAN_IPS)
    last_ip = first_ip + MAX_NUM_ARP_SCAN_IPS;

  if (debug_mode) {
    char buf0[32], buf1[32], buf2[32];
    u_int32_t first_ip_nbo = htonl(first_ip);
    u_int32_t last_ip_nbo = htonl(last_ip);

    ntop->getTrace()->traceEvent(
        TRACE_NORMAL, "ARP scan [as %s]: %s-%s\n",
        inet_ntop(AF_INET, &sender_ip, buf0, sizeof(buf0)),
        inet_ntop(AF_INET, &first_ip_nbo, buf1, sizeof(buf1)),
        inet_ntop(AF_INET, &last_ip_nbo, buf2, sizeof(buf2)));
  }

  for (int num_runs = 0; num_runs < 2; num_runs++) {
    for (host_ip = first_ip; host_ip < last_ip; host_ip++) {
      int sel_rc = 0;
      int socks[2];
      int num_socks = 0;

      arp->arph.arp_tpa = ntohl(host_ip);

      if (arp->arph.arp_tpa == arp->arph.arp_spa)
        continue; /* I know myself already */

      // Inject packet
      if (pcap_sendpacket(pd, (const u_char*)arp, sizeof(*arp)) == -1) break;

      if (arp_d->fd != -1) socks[num_socks++] = arp_d->fd;
      if (mdns_sock != -1) socks[num_socks++] = mdns_sock;

      if (num_socks)
        sel_rc =
            Utils::pollSockets(socks, num_socks, 0 /* Don't wait at all */);

      if ((arp_d->fd == -1) || (socks[0] == arp_d->fd /* ready */))
        reply = (struct arp_packet*)pcap_next(pd, &h);
      else
        reply = NULL;

      if (reply && is_scanned_address(iface, reply->arph.arp_spa)) {
        m.lock(__FILE__, __LINE__);
        lua_push_str_table_entry(
            vm, Utils::formatMac(reply->arph.arp_sha, macbuf, sizeof(macbuf)),
            Utils::intoaV4(ntohl(reply->arph.arp_spa), ipbuf, sizeof(ipbuf)));
        m.unlock(__FILE__, __LINE__);

        if (debug_mode) {
          ntop->getTrace()->traceEvent(
              TRACE_NORMAL, "Received ARP reply from %s",
              Utils::intoaV4(ntohl(reply->arph.arp_spa), ipbuf, sizeof(ipbuf)));
        }

        if (mdns_sock != -1) {
          mdns_dest->sin_addr.s_addr = reply->arph.arp_spa, dns_h->tr_id++;
          if (sendto(mdns_sock, arp_d->mdnsbuf, arp_d->dns_query_len, 0,
                     (struct sockaddr*)mdns_dest,
                     sizeof(struct sockaddr_in)) < 0)
            ntop->getTrace()->traceEvent(TRACE_ERROR, "MDNS Send error [%d/%s]",
                                         errno, strerror(errno));
        }
      }

      if ((sel_rc > 0) && (mdns_sock != -1) &&
          (socks[num_socks - 1] == mdns_sock /* ready */)) {
        struct sockaddr_in from;
        socklen_t from_len = sizeof(from);
        int len = recvfrom(mdns_sock, (char*)mdnsreply, sizeof(*mdnsreply), 0,
                           (struct sockaddr*)&from, &from_len);

        if (len > 0) queueMDNSResponse(from.sin_addr.s_addr, mdnsreply, len);
      }

      _usleep(1500); /* Avoid flooding */
    }
  }

  /* Query myself mith MDNS */
  mdns_dest->sin_addr.s_addr = sender_ip, dns_h->tr_id++;
  errno = 0;
  if ((sendto(mdns_sock, arp_d->mdnsbuf, arp_d->dns_query_len, 0,
              (struct sockaddr*)mdns_dest, sizeof(struct sockaddr_in)) < 0) &&
      (errno != 0))
    ntop->getTrace()->traceEvent(TRACE_ERROR, "Send error [%d/%s]", errno,
                                 strerror(errno));
}

/* ******************************* */

void NetworkDiscovery::arpScan(lua_State* vm) {
  char macbuf[32], ipbuf[32], mdnsbuf[256];
  u_char mdnsreply[1500];
  struct arp_packet arp, *reply;
  struct pcap_pkthdr h;
  int mdns_sock;
  ndpi_dns_packet_header* dns_h;
  u_int dns_query_len = 0;
  struct sockaddr_in mdns_dest;
  int fd = -1;
  const char* ifname = iface->altDiscoverableName();
  arp_data arp_d;
  char val[16];

  val[0] = '\0';
  debug_mode =
      (ntop->getRedis()->get((char*)CONST_PREFS_NETWORK_DISCOVERY_DEBUG, val,
                             sizeof(val), true) == 0) &&
      (val[0] == '1');

  if (ifname == NULL) ifname = iface->get_name();

  if (!pd || !iface->getInterfaceNetworks()) return;

#ifndef WIN32
  fd = pcap_get_selectable_fd(pd);
#endif

  lua_newtable(vm);

  setMDNSvm(vm);

  /* Purge existing packets */
  while (!ntop->getGlobals()->isShutdown()) {
    if (Utils::pollSocket(fd, 0) > 0)
      pcap_next(pd, &h);
    else
      break;
  }

  if (ntop->getGlobals()->isShutdown()) return;

  /* Opening MDNS socket */
  if ((mdns_sock = Utils::openSocket(AF_INET, SOCK_DGRAM, 0,
                                     "NetworkDiscovery MDNS")) == -1) {
    ntop->getTrace()->traceEvent(TRACE_ERROR, "Unable to create MDNS socket");

  } else {
    const char* anyservices = "_services._dns-sd._udp.local";
    u_int last_dot = 0;
    char* queries;

    dns_h = (struct ndpi_dns_packet_header*)mdnsbuf;
    dns_h->tr_id = 0;
    dns_h->flags = 0 /* query */;
    dns_h->num_queries = htons(1);
    dns_h->num_answers = 0;
    dns_h->authority_rrs = 0;
    dns_h->additional_rrs = 0;
    queries = &mdnsbuf[sizeof(struct ndpi_dns_packet_header)];

    dns_h->tr_id = htons(0);

    for (dns_query_len = 0; anyservices[dns_query_len] != '\0';
         dns_query_len++) {
      if (anyservices[dns_query_len] == '.') {
        queries[last_dot] = dns_query_len - last_dot;
        last_dot = dns_query_len + 1;
      } else
        queries[dns_query_len + 1] = anyservices[dns_query_len];
    }

    dns_query_len++;
    queries[last_dot] = dns_query_len - last_dot - 1;
    queries[dns_query_len++] = '\0';

    queries[dns_query_len++] = 0x00;
    queries[dns_query_len++] = 0x0C; /* PTR */
    queries[dns_query_len++] = 0x00;
    queries[dns_query_len++] = 0x01; /* IN */
    dns_query_len += sizeof(struct ndpi_dns_packet_header);
  }

  if (ntop->getGlobals()->isShutdown()) {
    setMDNSvm(NULL);
    return;
  }

  /* arp_spa is set later in sendArpNetwork() but is read below */
  memset(&arp, 0, sizeof(arp));
  Utils::readMac(ifname, arp.arph.arp_sha);

  /* Send DHCP discovery */
  discoverDHCP(arp.arph.arp_sha);

  memset(arp.dst_mac, 0xFF, sizeof(arp.dst_mac));
  memcpy(arp.src_mac, arp.arph.arp_sha, sizeof(arp.src_mac));
  arp.proto = htons(0x0806 /* ARP */);
  arp.arph.ar_hrd = htons(1);
  arp.arph.ar_pro = htons(0x0800);
  arp.arph.ar_hln = 6;
  arp.arph.ar_pln = 4;
  arp.arph.ar_op = htons(1 /* ARP Request */);
  /* Overwritten for each scanned network by sendArpNetwork() */
  arp.arph.arp_spa = Utils::readIPv4((char*)ifname);
  memset(arp.arph.arp_tha, 0, sizeof(arp.arph.arp_tha));

  /* Let's add myself */
  m.lock(__FILE__, __LINE__);
  lua_push_str_table_entry(
      vm, Utils::formatMac(arp.arph.arp_sha, macbuf, sizeof(macbuf)),
      Utils::intoaV4(ntohl(arp.arph.arp_spa), ipbuf, sizeof(ipbuf)));
  m.unlock(__FILE__, __LINE__);

  mdns_dest.sin_family = AF_INET, mdns_dest.sin_port = htons(5353);

  /* Start the polling */
  arp_d.obj = this;
  arp_d.fd = fd;
  arp_d.mdns_sock = mdns_sock;
  arp_d.vm = vm;
  arp_d.mdns_dest = &mdns_dest;
  arp_d.dns_h = dns_h;
  arp_d.mdnsbuf = mdnsbuf;
  arp_d.dns_query_len = dns_query_len;
  arp_d.arp = &arp;
  arp_d.ifname = ifname;

  /* Scan all interface networks */
  iface->getInterfaceNetworks()->walk(arp_scan_hosts, &arp_d);

  if (debug_mode) {
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "Collect pending ARP replies");
  }

  /* Collect possibly pending replies */
  while (true) {
    if (fd != -1) {
      if (Utils::pollSocket(fd, 0) <= 0) break;
    }

    reply = (struct arp_packet*)pcap_next(pd, &h);

    if (reply == NULL) break;

    if (!is_scanned_address(iface, reply->arph.arp_spa)) continue;

    m.lock(__FILE__, __LINE__);
    lua_push_str_table_entry(
        vm, Utils::formatMac(reply->arph.arp_sha, macbuf, sizeof(macbuf)),
        Utils::intoaV4(ntohl(reply->arph.arp_spa), ipbuf, sizeof(ipbuf)));
    m.unlock(__FILE__, __LINE__);

    if (debug_mode) {
      ntop->getTrace()->traceEvent(
          TRACE_NORMAL, "Received ARP reply from %s",
          Utils::intoaV4(ntohl(reply->arph.arp_spa), ipbuf, sizeof(ipbuf)));
    }

    mdns_dest.sin_addr.s_addr = reply->arph.arp_spa, dns_h->tr_id++;
    if ((sendto(mdns_sock, mdnsbuf, dns_query_len, 0,
                (struct sockaddr*)&mdns_dest,
                sizeof(struct sockaddr_in)) < 0) &&
        (errno != 0))
      ntop->getTrace()->traceEvent(TRACE_ERROR, "Send error [%d/%s]", errno,
                                   strerror(errno));
  }

  if (debug_mode) {
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "Done reading ARP replies");
  }

  if (mdns_sock != -1) {
    if (debug_mode) {
      ntop->getTrace()->traceEvent(TRACE_NORMAL,
                                   "Collect pending MDNS replies");
    }

    /* Every reply restarts the poll timeout: bound the overall wait too */
    time_t mdns_deadline = time(NULL) + 5 /* sec */;

    while ((!ntop->getGlobals()->isShutdownRequested()) &&
           (!ntop->getGlobals()->isShutdown()) &&
           (time(NULL) < mdns_deadline)) {
      if (Utils::pollSocket(mdns_sock, 1000) > 0) {
        struct sockaddr_in from;
        socklen_t from_len = sizeof(from);
        int len = recvfrom(mdns_sock, (char*)mdnsreply, sizeof(mdnsreply), 0,
                           (struct sockaddr*)&from, &from_len);

        if (len > 0) queueMDNSResponse(from.sin_addr.s_addr, mdnsreply, len);
      } else
        break;
    }

    /* Closing MDNS socket */
    Utils::closeSocket(mdns_sock);

    if (debug_mode) {
      ntop->getTrace()->traceEvent(TRACE_NORMAL, "Done reading MDNS replies");
    }
  }

  setMDNSvm(NULL);
}

/* ******************************* */

u_int16_t NetworkDiscovery::buildMDNSDiscoveryDatagram(const char* query,
                                                       u_int32_t sender_ip,
                                                       u_int8_t* sender_mac,
                                                       char* pbuf,
                                                       u_int pbuf_len) {
  struct ndpi_ethhdr* eth = (struct ndpi_ethhdr*)pbuf;
  struct ndpi_iphdr* iph =
      (struct ndpi_iphdr*)(&pbuf[sizeof(struct ndpi_ethhdr)]);
  struct ndpi_udphdr* udph =
      (struct ndpi_udphdr*)&pbuf[sizeof(struct ndpi_ethhdr) +
                                 sizeof(struct ndpi_iphdr)];
  u_int last_dot = 0, dns_query_len, tot_len;
  struct ndpi_dns_packet_header* dns_h;
  char *queries, *data;
  const u_int8_t multicast_mac[] = {0x01, 0x00, 0x5E, 0x00, 0x00, 0xFB};
  u_int16_t dns_request_id = time(NULL) & 0xFFFF;

  memset(pbuf, 0, pbuf_len);

  memcpy(eth->h_dest, (u_int8_t*)multicast_mac, sizeof(multicast_mac));
  memcpy(eth->h_source, (u_int8_t*)sender_mac, 6);
  eth->h_proto = htons(0x0800);

  data = &pbuf[sizeof(struct ndpi_ethhdr) + sizeof(struct ndpi_iphdr) +
               sizeof(struct ndpi_udphdr)];
  dns_h = (struct ndpi_dns_packet_header*)data;
  dns_h->tr_id = 0;
  dns_h->flags = 0 /* query */;
  dns_h->num_queries = htons(1);
  dns_h->num_answers = 0;
  dns_h->authority_rrs = 0;
  dns_h->additional_rrs = 0;  // htons(1);
  queries = &data[sizeof(struct ndpi_dns_packet_header)];

  dns_h->tr_id = htons(dns_request_id);

  for (dns_query_len = 0; query[dns_query_len] != '\0'; dns_query_len++) {
    if (query[dns_query_len] == '.') {
      queries[last_dot] = dns_query_len - last_dot;
      last_dot = dns_query_len + 1;
    } else
      queries[dns_query_len + 1] = query[dns_query_len];
  }

  dns_query_len++;
  queries[last_dot] = dns_query_len - last_dot - 1;
  queries[dns_query_len++] = '\0';

  queries[dns_query_len++] = 0x00;
  queries[dns_query_len++] = 0x0C; /* PTR */
  queries[dns_query_len++] = 0x00;
  queries[dns_query_len++] = 0x01; /* IN */
  dns_query_len += sizeof(struct ndpi_dns_packet_header);

  // Fill in the IP Header
  iph->ihl = 5;
  iph->version = 4;
  iph->tos = 0;
  iph->tot_len =
      sizeof(struct ndpi_iphdr) + sizeof(struct ndpi_udphdr) + dns_query_len;
  iph->id = htons(dns_request_id);  // Id of this packet
  iph->frag_off = htons(0);
  iph->ttl = 255;
  iph->protocol = IPPROTO_UDP;
  iph->saddr = sender_ip;
  iph->daddr = inet_addr("224.0.0.251");

  // UDP header
  udph->source = htons(5353);
  udph->dest = htons(5353);
  udph->len = htons(8 + dns_query_len);  // tcp header size
  udph->check = 0;  // leave in_cksum 0 now, filled later by pseudo header

  tot_len = iph->tot_len + sizeof(struct ndpi_ethhdr);
  iph->tot_len = htons(iph->tot_len);

  iph->check = wrapsum(in_cksum((u_int8_t*)iph, sizeof(struct ndpi_iphdr), 0));

  udph->check = wrapsum(in_cksum(
      (unsigned char*)udph, sizeof(struct ndpi_udphdr),
      in_cksum((unsigned char*)data, dns_query_len,
               in_cksum((unsigned char*)&iph->saddr, 2 * sizeof(iph->saddr),
                        IPPROTO_UDP + ntohs(udph->len)))));

  return (tot_len);
}

/* ******************************* */

void _dissectMDNS(u_char* buf, u_int buf_len, char* out, u_int out_len) {
  ndpi_dns_packet_header* dns_h = (struct ndpi_dns_packet_header*)buf;
  u_int num_queries, num_answers, i, offset = 13, idx;
  u_char rspbuf[512];
  u_int8_t record_type;
  bool dissected_ptr;

  out[0] = '\0';
  if (buf_len < sizeof(struct ndpi_dns_packet_header)) return;

  num_queries = ntohs(dns_h->num_queries),
  num_answers = ntohs(dns_h->num_answers);

  if (num_answers == 0) return;

  if (num_queries > 0) {
    /* Skip queries */

    for (i = 0; (i < num_queries) && (offset < (u_int)buf_len); i++) {
      for (idx = 0, dissected_ptr = false;
           (offset < buf_len) && (idx < sizeof(rspbuf) - 1); idx++, offset++) {
        if (buf[offset] == 0) {
          if (dissected_ptr) offset--;
          break;
        } else if (buf[offset] < 32) {
          rspbuf[idx] = '.', dissected_ptr = false;
        } else {
          if (buf[offset] == 0xc0) {
            u_int16_t new_offset = (offset + 1 < buf_len) ? buf[offset + 1] : 0;

            offset++, dissected_ptr = true;

            while ((idx < (sizeof(rspbuf) - 1)) && (new_offset < buf_len) &&
                   (buf[new_offset] != 0)) {
              if (buf[new_offset] < 32)
                rspbuf[idx] = '.';
              else if (buf[new_offset] == 0xc0) {
                if ((u_int)(new_offset + 1) >= buf_len) break;
                if (buf[new_offset + 1] <= new_offset) break;
                new_offset = buf[new_offset + 1];
                continue;
              } else
                rspbuf[idx] = buf[new_offset];

              new_offset++, idx++;
            }
          } else
            rspbuf[idx] = buf[offset], dissected_ptr = false;
        }
      }

      idx = idx >= sizeof(rspbuf) - 1 ? sizeof(rspbuf) - 1 : idx;
      rspbuf[idx] = '\0';
#ifdef MDNS_DEBUG_DISSECT
      ntop->getTrace()->traceEvent(TRACE_NORMAL, "MDNS Query %s", rspbuf);
#endif

      offset += 4;
    }
  }

  /* Decode replies */
  for (i = 0; (i < num_answers) && (offset < (u_int)buf_len);) {
    u_int l = 0;
    u_int16_t data_len;

    memset(rspbuf, 0, sizeof(rspbuf));

    for (idx = 0, dissected_ptr = false;
         (offset < buf_len) && (idx < sizeof(rspbuf) - 1); idx++, offset++) {
      if (buf[offset] == 0) {
        if (dissected_ptr) offset--;
        break;
      } else if (buf[offset] < 32) {
        rspbuf[idx] = '.', dissected_ptr = false;
      } else {
        if (buf[offset] == 0xc0) {
          u_int16_t new_offset = (offset + 1 < buf_len) ? buf[offset + 1] : 0;

          offset++, dissected_ptr = true;

          while ((idx < (sizeof(rspbuf) - 1)) && (new_offset < buf_len) &&
                 (buf[new_offset] != 0)) {
            if (buf[new_offset] < 32)
              rspbuf[idx] = '.';
            else if (buf[new_offset] == 0xc0) {
              if ((u_int)(new_offset + 1) >= buf_len) break;
              if (buf[new_offset + 1] <= new_offset) break;
              new_offset = buf[new_offset + 1];
              continue;
            } else
              rspbuf[idx] = buf[new_offset];

            new_offset++, idx++;
          }
        } else
          rspbuf[idx] = buf[offset], dissected_ptr = false;
      }
    }

    idx = idx >= sizeof(rspbuf) - 1 ? sizeof(rspbuf) - 1 : idx;
    rspbuf[idx] = '\0';

#ifdef MDNS_DEBUG_DISSECT
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[%u] %s",
                                 (u_int8_t)buf[offset + 2], rspbuf);
#endif

    if (offset + 9 + 2 >= (u_int)buf_len)
      return;

    switch ((record_type = buf[offset + 2]) /* record_type */) {
      case 16: /* TXT */
      case 12: /* PTR */
        break;

      default:
        return; /* Enough */
    }

    l += snprintf(&out[l], out_len - l, "%s%s", (l > 0) ? ";" : "", rspbuf);
    i++;

    /* We now need to handle the rest of the packet */
    offset += 9;
    data_len = ntohs(*((u_int16_t*)&buf[offset]));
    offset += 2;

    if (data_len > 0) {
      u_int16_t orig_offset = offset;

#ifdef MDNS_DEBUG_DISSECT
      ntop->getTrace()->traceEvent(TRACE_NORMAL, "data_len=%u", data_len);
#endif

      memset(rspbuf, 0, sizeof(rspbuf));

      if (record_type == 12 /* PTR */) {
        offset += 1;

        for (idx = 0, dissected_ptr = false;
             (offset < buf_len) && (idx < sizeof(rspbuf) - 1);
             idx++, offset++) {
          if (buf[offset] == 0) {
            if (dissected_ptr) offset--;
            break;
          } else if (buf[offset] < 32) {
            rspbuf[idx] = '.', dissected_ptr = false;
          } else {
            if (buf[offset] == 0xc0) {
              u_int16_t new_offset = (offset + 1 < buf_len) ? buf[offset + 1] : 0;

              offset++, dissected_ptr = true;

              while ((idx < sizeof(rspbuf) - 1) && (new_offset < buf_len) &&
                     (buf[new_offset] != 0)) {
                if (buf[new_offset] < 32)
                  rspbuf[idx] = '.';
                else if (buf[new_offset] == 0xc0) {
                  if ((u_int)(new_offset + 1) >= buf_len) break;
                  if (buf[new_offset + 1] <= new_offset) break;
                  new_offset = buf[new_offset + 1];
                  continue;
                } else
                  rspbuf[idx] = buf[new_offset];

                new_offset++, idx++;
              }
            } else
              rspbuf[idx] = buf[offset], dissected_ptr = false;
          }
        }

        if (idx >= sizeof(rspbuf)) idx = sizeof(rspbuf) - 1;
        rspbuf[idx] = '\0';
      } else {
        /* TXT */
        u_int16_t len = 0, total_txt_len = 0;

        memset(rspbuf, 0, sizeof(rspbuf));
        idx = 0;

        while ((offset < buf_len) && (data_len > total_txt_len)) {
          u_int8_t txt_len = buf[offset];

#ifdef MDNS_DEBUG_DISSECT
          ntop->getTrace()->traceEvent(TRACE_NORMAL, "txt_len %u", txt_len);
#endif

          if ((offset + txt_len) > buf_len) break;

          offset += 1;

          if (total_txt_len > 0) {
            rspbuf[len] = ';';
            len++;
          }

          if ((len + txt_len) >= sizeof(rspbuf) - 1) break;
          if ((offset + txt_len) >= buf_len) break;

          memcpy(&rspbuf[len], &buf[offset], txt_len);
          len += txt_len;

          offset += txt_len, total_txt_len += txt_len + 1;

#ifdef MDNS_DEBUG_DISSECT
          ntop->getTrace()->traceEvent(TRACE_NORMAL, "%s", rspbuf);
#endif
        }

        rspbuf[len] = '\0';
      } /* while */

#ifdef MDNS_DEBUG_DISSECT
      ntop->getTrace()->traceEvent(TRACE_NORMAL, "%s", rspbuf);
#endif

      l += snprintf(&out[l], out_len - l, "%s%s", (l > 0) ? ";" : "", rspbuf);

      offset = orig_offset + data_len;
    }
  }
}

/* ******************************* */

void NetworkDiscovery::dissectMDNS(u_char* buf, u_int buf_len, char* out,
                                   u_int out_len) {
  _dissectMDNS(buf, buf_len, out, out_len);
}

/* ******************************* */

/*
  Example:
  dig +short @192.168.2.20 -p 5353 -t any _services._dns-sd._udp.local
*/
void NetworkDiscovery::discover(lua_State* vm, u_int timeout) {
  struct sockaddr_in sin;
  char msg[1024];
  u_int16_t ssdp_port = htons(1900);
  const u_int max_num_urls = 1024;
  u_int num_urls = 0;
  time_t deadline;

  const char* ifname = iface->altDiscoverableName();
  if (ifname == NULL) ifname = iface->get_name();

  lua_newtable(vm);

  if (!pd) return;
  if (udp_sock == -1) return;

  if (timeout < 1) timeout = 1;

  /* SSDP */
  sin.sin_addr.s_addr = inet_addr("239.255.255.250"), sin.sin_family = AF_INET,
  sin.sin_port = ssdp_port;

  /*
    ssdp:all : to search all UPnP devices
    upnp:rootdevice: only root devices . Embedded devices will not respond
    uuid:device-uuid: search a device by vendor supplied unique id
    urn:schemas-upnp-org:device:deviceType- version: locates all devices of a
    given type urn:schemas-upnp-org:service:serviceType- version: locate service
    of a given type
  */
  snprintf(msg, sizeof(msg),
           "M-SEARCH * HTTP/1.1\r\n"
           "HOST: 239.255.255.250:1900\r\n"
           "MAN: \"ssdp:discover\"\r\n" /* Discover all devices */
           "ST: upnp:rootdevice\r\n"    /* Search Target */
           "USER-AGENT: ntop %s v.%s\r\n"
           "MX: 3\r\n" /* Maximum wait time (sec) */
           "\r\n",
           PACKAGE_MACHINE, PACKAGE_VERSION);

  if (sendto(udp_sock, msg, strlen(msg), 0, (struct sockaddr*)&sin,
             sizeof(struct sockaddr_in)) < 0)
    ntop->getTrace()->traceEvent(TRACE_ERROR, "Send error [%d/%s]", errno,
                                 strerror(errno));

#ifdef MDNS_MULTICAST_DISCOVERY
  /* MDNS */
  {
    dump_mac_t sender_mac;
    const char* query_list[] = {
        "_sftp-ssh._tcp.local",   "_homekit._tcp.local.",   "_smb._tcp.local",
        "_afpovertcp._tcp.local", "_ssh._tcp.local",        "_nfs._tcp.local",
        "_airplay._tcp.local",    "_googlecast._tcp.local", NULL};
    int i;
    u_int32_t sender_ip = Utils::readIPv4(ifname);

    Utils::readMac(ifname, sender_mac);

    for (i = 0; query_list[i] != NULL; i++) {
      u_int16_t len = buildMDNSDiscoveryDatagram(query_list[i], sender_ip,
                                                 sender_mac, msg, sizeof(msg));

      if (pcap_sendpacket(pd, (const u_char*)&msg, len) == -1)
        ntop->getTrace()->traceEvent(TRACE_ERROR, "Send error [%d/%s]", errno,
                                     strerror(errno));
      else
        ntop->getTrace()->traceEvent(TRACE_NORMAL,
                                     "Sent MDNS request [%s][len: %u]",
                                     query_list[i], len);
    }
  }
#endif /* MDNS_MULTICAST_DISCOVERY */

  /*
    Receive replies. As every datagram received restarts the poll timeout,
    it would be up to the senders to decide when this loop ends: devices
    have to reply within MX seconds, so do not listen past that (nor collect
    URLs with no limit) and honour shutdown requests
  */
  deadline = time(NULL) + 3 /* MX */ + timeout;

  while ((!ntop->getGlobals()->isShutdownRequested()) &&
         (!ntop->getGlobals()->isShutdown()) && (time(NULL) < deadline) &&
         (num_urls < max_num_urls) &&
         (Utils::pollSocket(udp_sock, timeout * 1000) > 0)) {
    struct sockaddr_in from = {0};
    socklen_t s = sizeof(from);
    char ipbuf[32];
    int len = recvfrom(udp_sock, (char*)msg, sizeof(msg) - 1, 0,
                       (sockaddr*)&from, &s);

    if (debug_mode) {
      ntop->getTrace()->traceEvent(
          TRACE_NORMAL, "Received SSDP packet from %s:%u",
          Utils::intoaV4(ntohl(from.sin_addr.s_addr), ipbuf, sizeof(ipbuf)),
          ntohs(from.sin_port));
    }

    if (len > 0) {
      char src[32],
          *host = Utils::intoaV4(ntohl(from.sin_addr.s_addr), src, sizeof(src));
      char *line, *tmp;

      msg[len] = '\0';

      // ntop->getTrace()->traceEvent(TRACE_NORMAL, "[SSDP] %s", msg);

      line = strtok_r(msg, "\n", &tmp); /* HTTP/1.1 200 OK */

      if (line) {
        while ((line = strtok_r(NULL, "\r", &tmp)) != NULL) {
          while ((line[0] == '\n') || (line[0] == '\r')) line++;
          if (strncasecmp(line, "Location:", 9) == 0) {
            /*
              Skip the blanks after the colon (if any) instead of blindly
              using &line[10]: a bare "Location:" header is only 9 chars
              long and &line[10] would point past its terminator
            */
            char* url = &line[9];

            while ((url[0] == ' ') || (url[0] == '\t')) url++;

            if (url[0] != '\0')
              lua_push_str_table_entry(vm, url, host), num_urls++;
          }
        }
      }
    } else
      break;
  }
}

/* ******************************* */

void NetworkDiscovery::discoverDHCP(u_char* mac) {
  u_int32_t now = (u_int32_t)time(NULL);

  u_char dhcp_discover[] = {
      0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0x01, 0x02, 0x03, 0x04, 0x05,
      0x06, /* sender MAC */
      0x08, 0x00,
      /* IPv4 */
      0x45, 0x10, 0x01, 0x1e, 0xff, 0xff, 0x00, 0x00, 0x10, 0x11, 0xa9,
      0xc0, /* IP checksum */
      0x00, 0x00, 0x00, 0x00, 0xff, 0xff, 0xff, 0xff,
      /* UDP */
      0x00, 0x44, 0x00, 0x43, 0x01, 0x0a, 0x00, 0x00,
      /* DHCP */
      0x01, 0x01, 0x06, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x80, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x01, 0x02, 0x03, 0x04, 0x05,
      0x06, /* sender MAC */
      0x06, 0xfb, 0x6e, 0xef, 0xfe, 0x7f, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x63, 0x82,
      0x53, 0x63, 0x35, 0x01, 0x01, 0x32, 0x04, 0x01, 0x02, 0x03,
      0x04, /* Requested IP address (1.2.3.4) */
      0x37, 0x04, 0x01, 0x03, 0x06, 0x0f, 0xff, 0x01, 0x00};

  /* Overwrite transaction Id */
  memcpy(&dhcp_discover[46], &now, 4);

  /* Overwrite MACs */
  memcpy(&dhcp_discover[6], mac, 6), memcpy(&dhcp_discover[70], mac, 6);

  if (pcap_sendpacket(pd, dhcp_discover, sizeof(dhcp_discover)) == -1)
    ntop->getTrace()->traceEvent(TRACE_NORMAL,
                                 "Error while sending DHCP discovery");
}
