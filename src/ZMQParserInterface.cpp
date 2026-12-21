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

#ifndef HAVE_NEDGE

#define VLAN_HASH_KEY "ntopng.vlan.%d.cache"
#define DESCRIPTION_HASH_KEY "ntopng.zmq_fields.%d.description"
#define LABEL_HASH_KEY "ntopng.zmq_fields.%d.labels"
/* Min interval (sec) between two traces of the same message content warning */
#define CONTENT_WARNING_INTERVAL 60

/* Limits for the template mappings received via ZMQ (see addMapping) */
#define MAX_NUM_ZMQ_TEMPLATE_FIELDS 16384
#define MAX_ZMQ_TEMPLATE_LABEL_LEN 128
#define MAX_ZMQ_TEMPLATE_DESCR_LEN 511 /* See descr_buf in the destructor */

/* **************************************************** */

/* IMPORTANT: keep it in sync with flow_fields_description part of
 * flow_utils.lua */
ZMQParserInterface::ZMQParserInterface(const char* endpoint,
                                       const char* custom_interface_type)
    : ParserInterface(endpoint, custom_interface_type) {
  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[new] %s", __FILE__);
  next_msg_time = 0;
  memset(&cumulative_remote_stats, 0, sizeof(cumulative_remote_stats));
  memset(&last_cumulative_remote_stats_update, 0,
         sizeof(last_cumulative_remote_stats_update));

  remote_lifetime_timeout = remote_idle_timeout = 0;
  once = false, is_sampled_traffic = false;
  flow_max_idle = ntop->getPrefs()->get_pkt_ifaces_flow_max_idle();
#ifdef NTOPNG_PRO
  custom_app_maps = NULL;
#endif
  polling_start_time = 0;
  updateFlowMaxIdle();
  memset(&recvStats, 0, sizeof(recvStats));
  memset(&recvStatsCheckpoint, 0, sizeof(recvStatsCheckpoint));

  /*
    Populate defaults for @NTOPNG@ nProbe templates. No need to populate
    all the fields as nProbe will sent them periodically.

    This minimum set is required for backward compatibility.
  */
  addMapping("IN_SRC_MAC", IN_SRC_MAC);
  addMapping("OUT_SRC_MAC", OUT_SRC_MAC);
  addMapping("IN_DST_MAC", IN_DST_MAC);
  addMapping("OUT_DST_MAC", OUT_DST_MAC);
  addMapping("SRC_VLAN", SRC_VLAN);
  addMapping("DST_VLAN", DST_VLAN);
  addMapping("DOT1Q_SRC_VLAN", DOT1Q_SRC_VLAN);
  addMapping("DOT1Q_DST_VLAN", DOT1Q_DST_VLAN);
  addMapping("INPUT_SNMP", INPUT_SNMP);
  addMapping("OUTPUT_SNMP", OUTPUT_SNMP);
  addMapping("IPV4_SRC_ADDR", IPV4_SRC_ADDR);
  addMapping("IPV4_DST_ADDR", IPV4_DST_ADDR);
  addMapping("SRC_TOS", SRC_TOS);
  addMapping("DST_TOS", DST_TOS);
  addMapping("L4_SRC_PORT", L4_SRC_PORT);
  addMapping("L4_DST_PORT", L4_DST_PORT);
  addMapping("IPV6_SRC_ADDR", IPV6_SRC_ADDR);
  addMapping("IPV6_DST_ADDR", IPV6_DST_ADDR);
  addMapping("IP_PROTOCOL_VERSION", IP_PROTOCOL_VERSION);
  addMapping("PROTOCOL", PROTOCOL);
  addMapping("IN_BYTES", IN_BYTES);
  addMapping("IN_PKTS", IN_PKTS);
  addMapping("OUT_BYTES", OUT_BYTES);
  addMapping("OUT_PKTS", OUT_PKTS);
  addMapping("FIRST_SWITCHED", FIRST_SWITCHED);
  addMapping("LAST_SWITCHED", LAST_SWITCHED);
  addMapping("EXPORTER_IPV4_ADDRESS", EXPORTER_IPV4_ADDRESS);
  addMapping("EXPORTER_IPV6_ADDRESS", EXPORTER_IPV6_ADDRESS);
  addMapping("TOTAL_FLOWS_EXP", TOTAL_FLOWS_EXP);
  addMapping("TCP_FLAGS", TCP_FLAGS);
  addMapping("INITIATOR_PKTS", INITIATOR_PKTS);
  addMapping("INITIATOR_OCTETS", INITIATOR_OCTETS);
  addMapping("RESPONDER_PKTS", RESPONDER_PKTS);
  addMapping("RESPONDER_OCTETS", RESPONDER_OCTETS);
  addMapping("SAMPLING_INTERVAL", SAMPLING_INTERVAL);
  addMapping("DIRECTION", DIRECTION);
  addMapping("POST_NAT_SRC_IPV4_ADDR", POST_NAT_SRC_IPV4_ADDR);
  addMapping("POST_NAT_DST_IPV4_ADDR", POST_NAT_DST_IPV4_ADDR);
  addMapping("POST_NAPT_SRC_TRANSPORT_PORT", POST_NAT_SRC_TRANSPORT_PORT);
  addMapping("POST_NAPT_DST_TRANSPORT_PORT", POST_NAT_DST_TRANSPORT_PORT);
  addMapping("OBSERVATION_POINT_ID", OBSERVATION_POINT_ID);
  addMapping("INGRESS_VRFID", INGRESS_VRFID);
  addMapping("IPV4_SRC_MASK", IPV4_SRC_MASK);
  addMapping("IPV4_DST_MASK", IPV4_DST_MASK);
  addMapping("IPV4_NEXT_HOP", IPV4_NEXT_HOP);
  addMapping("IPV6_NEXT_HOP", IPV6_NEXT_HOP);
  addMapping("SRC_AS", SRC_AS);
  addMapping("DST_AS", DST_AS);
  addMapping("BGP_NEXT_ADJACENT_ASN", BGP_NEXT_ADJACENT_ASN);
  addMapping("BGP_PREV_ADJACENT_ASN", BGP_PREV_ADJACENT_ASN);
  addMapping("FLOW_END_REASON", FLOW_END_REASON);
  addMapping("WLAN_SSID", WLAN_SSID);
  addMapping("WTP_MAC_ADDRESS", WTP_MAC_ADDRESS);
  addMapping("L7_RISK_SCORE", L7_RISK_SCORE);
  addMapping("CLIENT_TCP_FLAGS", CLIENT_TCP_FLAGS);
  addMapping("SERVER_TCP_FLAGS", SERVER_TCP_FLAGS);

  /* ntop IEs */
  addMapping("L7_PROTO", L7_PROTO, NTOP_PEN);
  addMapping("L7_PROTO_NAME", L7_PROTO_NAME, NTOP_PEN);
  addMapping("L7_INFO", L7_INFO, NTOP_PEN);
  addMapping("L7_CONFIDENCE", L7_CONFIDENCE, NTOP_PEN);
  addMapping("L7_ERROR_CODE", L7_ERROR_CODE, NTOP_PEN);
  addMapping("NPROBE_IPV4_ADDRESS", NPROBE_IPV4_ADDRESS, NTOP_PEN);
  addMapping("NPROBE_IPV6_ADDRESS", NPROBE_IPV6_ADDRESS, NTOP_PEN);
  addMapping("NPROBE_INSTANCE_NAME", NPROBE_INSTANCE_NAME, NTOP_PEN);
  addMapping("OOORDER_IN_PKTS", OOORDER_IN_PKTS, NTOP_PEN);
  addMapping("OOORDER_OUT_PKTS", OOORDER_OUT_PKTS, NTOP_PEN);
  addMapping("RETRANSMITTED_IN_PKTS", RETRANSMITTED_IN_PKTS, NTOP_PEN);
  addMapping("RETRANSMITTED_OUT_PKTS", RETRANSMITTED_OUT_PKTS, NTOP_PEN);
  addMapping("DNS_QUERY", DNS_QUERY, NTOP_PEN);
  addMapping("DNS_QUERY_TYPE", DNS_QUERY_TYPE, NTOP_PEN);
  addMapping("DNS_RET_CODE", DNS_RET_CODE, NTOP_PEN);
  addMapping("HTTP_URL", HTTP_URL, NTOP_PEN);
  addMapping("HTTP_SITE", HTTP_SITE, NTOP_PEN);
  addMapping("HTTP_RET_CODE", HTTP_RET_CODE, NTOP_PEN);
  addMapping("HTTP_METHOD", HTTP_METHOD, NTOP_PEN);
  addMapping("HTTP_USER_AGENT", HTTP_USER_AGENT, NTOP_PEN);
  addMapping("TLS_SERVER_NAME", TLS_SERVER_NAME, NTOP_PEN);
  addMapping("TLS_CIPHER", TLS_CIPHER, NTOP_PEN);
  addMapping("SSL_UNSAFE_CIPHER", SSL_UNSAFE_CIPHER, NTOP_PEN);
  addMapping("JA4C_HASH", JA4C_HASH, NTOP_PEN);
  addMapping("BITTORRENT_HASH", BITTORRENT_HASH, NTOP_PEN);
  addMapping("SRC_FRAGMENTS", SRC_FRAGMENTS, NTOP_PEN);
  addMapping("DST_FRAGMENTS", DST_FRAGMENTS, NTOP_PEN);
  addMapping("CLIENT_NW_LATENCY_MS", CLIENT_NW_LATENCY_MS, NTOP_PEN);
  addMapping("SERVER_NW_LATENCY_MS", SERVER_NW_LATENCY_MS, NTOP_PEN);
  addMapping("APPL_LATENCY_MS", APPL_LATENCY_MS, NTOP_PEN);
  addMapping("L7_PROTO_RISK", L7_PROTO_RISK, NTOP_PEN);
  addMapping("L7_PROTO_RISK_NAME", L7_PROTO_RISK_NAME, NTOP_PEN);
  addMapping("FLOW_VERDICT", FLOW_VERDICT, NTOP_PEN);
  addMapping("L7_RISK_INFO", L7_RISK_INFO, NTOP_PEN);
  addMapping("FLOW_SOURCE", FLOW_SOURCE, NTOP_PEN);
  addMapping("SMTP_MAIL_FROM", SMTP_MAIL_FROM, NTOP_PEN);
  addMapping("SMTP_RCPT_TO", SMTP_RCPT_TO, NTOP_PEN);
  addMapping("UNIQUE_SOURCE_ID", UNIQUE_SOURCE_ID, NTOP_PEN);
  addMapping("NPROBE_SOURCE_ID", NPROBE_SOURCE_ID, NTOP_PEN);
  addMapping("TCP_FINGERPRINT", TCP_FINGERPRINT, NTOP_PEN);
  addMapping("TCP_STATS_SRC_TO_DST", TCP_STATS_SRC_TO_DST, NTOP_PEN);
  addMapping("TCP_STATS_DST_TO_SRC", TCP_STATS_DST_TO_SRC, NTOP_PEN);
  addMapping("OT_INFO", OT_INFO, NTOP_PEN);
  addMapping("MODBUS_INFO", MODBUS_INFO, NTOP_PEN);
  addMapping("PROFINET_INFO", PROFINET_INFO, NTOP_PEN);
  addMapping("S7_INFO", S7_INFO, NTOP_PEN);
  addMapping("SRC_BGP_INFO", SRC_BGP_INFO, NTOP_PEN);
  addMapping("DST_BGP_INFO", DST_BGP_INFO, NTOP_PEN);
  addMapping("HR_SRC_TO_DST_BYTES", HR_SRC_TO_DST_BYTES, NTOP_PEN);
  addMapping("HR_DST_TO_SRC_BYTES", HR_DST_TO_SRC_BYTES, NTOP_PEN);

  /* eBPF / Process */
  addMapping("SRC_PROC_PID", SRC_PROC_PID, NTOP_PEN);
  addMapping("SRC_PROC_NAME", SRC_PROC_NAME, NTOP_PEN);
  addMapping("SRC_PROC_UID", SRC_PROC_UID, NTOP_PEN);
  addMapping("SRC_PROC_USER_NAME", SRC_PROC_USER_NAME, NTOP_PEN);
  addMapping("SRC_FATHER_PROC_PID", SRC_FATHER_PROC_PID, NTOP_PEN);
  addMapping("SRC_FATHER_PROC_NAME", SRC_FATHER_PROC_NAME, NTOP_PEN);
  addMapping("SRC_FATHER_PROC_PKG_NAME", SRC_FATHER_PROC_PKG_NAME, NTOP_PEN);
  addMapping("SRC_FATHER_PROC_UID", SRC_FATHER_PROC_UID, NTOP_PEN);
  addMapping("SRC_FATHER_PROC_USER_NAME", SRC_FATHER_PROC_USER_NAME, NTOP_PEN);
  addMapping("SRC_PROC_ACTUAL_MEMORY", SRC_PROC_ACTUAL_MEMORY, NTOP_PEN);
  addMapping("SRC_PROC_PEAK_MEMORY", SRC_PROC_PEAK_MEMORY, NTOP_PEN);
  addMapping("SRC_PROC_AVERAGE_CPU_LOAD", SRC_PROC_AVERAGE_CPU_LOAD, NTOP_PEN);
  addMapping("SRC_PROC_NUM_PAGE_FAULTS", SRC_PROC_NUM_PAGE_FAULTS, NTOP_PEN);
  addMapping("SRC_PROC_PCTG_IOWAIT", SRC_PROC_PCTG_IOWAIT, NTOP_PEN);
  addMapping("SRC_PROC_PKG_NAME", SRC_PROC_PKG_NAME, NTOP_PEN);
  addMapping("SRC_PROC_CMDLINE", SRC_PROC_CMDLINE, NTOP_PEN);
  addMapping("SRC_PROC_CONTAINER_ID", SRC_PROC_CONTAINER_ID, NTOP_PEN);

  addMapping("DST_PROC_PID", DST_PROC_PID, NTOP_PEN);
  addMapping("DST_PROC_NAME", DST_PROC_NAME, NTOP_PEN);
  addMapping("DST_PROC_UID", DST_PROC_UID, NTOP_PEN);
  addMapping("DST_PROC_USER_NAME", DST_PROC_USER_NAME, NTOP_PEN);
  addMapping("DST_FATHER_PROC_PID", DST_FATHER_PROC_PID, NTOP_PEN);
  addMapping("DST_FATHER_PROC_NAME", DST_FATHER_PROC_NAME, NTOP_PEN);
  addMapping("DST_FATHER_PROC_PKG_NAME", DST_FATHER_PROC_PKG_NAME, NTOP_PEN);
  addMapping("DST_FATHER_PROC_UID", DST_FATHER_PROC_UID, NTOP_PEN);
  addMapping("DST_FATHER_PROC_USER_NAME", DST_FATHER_PROC_USER_NAME, NTOP_PEN);
  addMapping("DST_PROC_ACTUAL_MEMORY", DST_PROC_ACTUAL_MEMORY, NTOP_PEN);
  addMapping("DST_PROC_PEAK_MEMORY", DST_PROC_PEAK_MEMORY, NTOP_PEN);
  addMapping("DST_PROC_AVERAGE_CPU_LOAD", DST_PROC_AVERAGE_CPU_LOAD, NTOP_PEN);
  addMapping("DST_PROC_NUM_PAGE_FAULTS", DST_PROC_NUM_PAGE_FAULTS, NTOP_PEN);
  addMapping("DST_PROC_PCTG_IOWAIT", DST_PROC_PCTG_IOWAIT, NTOP_PEN);
  addMapping("DST_PROC_PKG_NAME", DST_PROC_PKG_NAME, NTOP_PEN);
  addMapping("DST_PROC_CMDLINE", DST_PROC_CMDLINE, NTOP_PEN);
  addMapping("DST_PROC_CONTAINER_ID", DST_PROC_CONTAINER_ID, NTOP_PEN);

  /* sFlow Counter Fields */
  addCounterMapping("deviceIP", SFLOW_DEVICE_IP);
  addCounterMapping("samplesGenerated", SFLOW_SAMPLES_GENERATED);
  addCounterMapping("ifIndex", SFLOW_IF_INDEX);
  addCounterMapping("ifName", SFLOW_IF_NAME);
  addCounterMapping("ifType", SFLOW_IF_TYPE);
  addCounterMapping("ifSpeed", SFLOW_IF_SPEED);
  addCounterMapping("ifDirection", SFLOW_IF_DIRECTION);
  addCounterMapping("ifAdminStatus", SFLOW_IF_ADMIN_STATUS);
  addCounterMapping("ifOperStatus", SFLOW_IF_OPER_STATUS);
  addCounterMapping("ifInOctets", SFLOW_IF_IN_OCTETS);
  addCounterMapping("ifInPackets", SFLOW_IF_IN_PACKETS);
  addCounterMapping("ifInErrors", SFLOW_IF_IN_ERRORS);
  addCounterMapping("ifOutOctets", SFLOW_IF_OUT_OCTETS);
  addCounterMapping("ifOutPackets", SFLOW_IF_OUT_PACKETS);
  addCounterMapping("ifOutErrors", SFLOW_IF_OUT_ERRORS);
  addCounterMapping("ifPromiscuousMode", SFLOW_IF_PROMISCUOUS_MODE);

  /* The mappings above are the ones the flow parsers rely on: from now on
     they cannot be changed by the templates received from the probes, nor by
     what past templates have left in Redis */
  for (labels_map_t::iterator it = labels_map.begin(); it != labels_map.end();
       ++it)
    native_labels.insert(it->first);

  addMappingFromRedis();
  countRedisMappings();
}

/* **************************************************** */

/*
  The interface tables (snmp-ifaces) and the maps (option) sent by nprobe are
  saved in redis with no expiration, so what is already there counts for the
  limits on what can be saved
*/
void ZMQParserInterface::countRedisMappings() {
  char pattern[CONST_MAX_LEN_REDIS_KEY], **keys = NULL;
  int rc;

  num_snmp_exporters = num_option_maps = 0;

  /* Error */
  if (!ntop->getRedis()) {
    return;
  }

  rc = ntop->getRedis()->keys("cachedexporters.*", &keys);
  if (rc > 0) {
    for (int i = 0; i < rc; i++) {
      if (keys[i]) free(keys[i]);
    }

    num_snmp_exporters = rc;
  }

  if (keys) free(keys);
  keys = NULL;

  /* Both CONST_FIELD_MAP_CACHE_KEY and CONST_FIELD_VALUE_MAP_CACHE_KEY */
  snprintf(pattern, sizeof(pattern),
           NTOPNG_CACHE_PREFIX ".ifid_%d.field_*map.pen_*", get_id());

  rc = ntop->getRedis()->keys(pattern, &keys);
  if (rc > 0) {
    for (int i = 0; i < rc; i++) {
      if (keys[i]) {
        /* No need to go on counting when the limit has been reached */
        if (num_option_maps < MAX_NUM_ZMQ_OPTION_MAPS) {
          char** fields = NULL;
          int num_fields = ntop->getRedis()->hashKeys(keys[i], &fields);

          if (fields) {
            for (int j = 0; j < num_fields; j++) {
              if (fields[j]) free(fields[j]);
            }

            free(fields);
            num_option_maps += num_fields;
          }
        }

        free(keys[i]);
      }
    }
  }

  if (keys) free(keys);
}

/* **************************************************** */

void ZMQParserInterface::addMappingFromRedis() {
  char **keys = NULL, **values = NULL, descr_buf[64], labels_buf[64];
  int rc;

  /* Error */
  if (!ntop->getRedis()) {
    return;
  }

  snprintf(descr_buf, sizeof(descr_buf), DESCRIPTION_HASH_KEY, get_id());
  snprintf(labels_buf, sizeof(labels_buf), LABEL_HASH_KEY, get_id());

  rc = ntop->getRedis()->hashGetAll(
      labels_buf, &keys,
      &values); /* Labels are alwais there, descriptions not */
  if (rc > 0) {
    for (int i = 0; i < rc; i++) {
      u_int32_t pen_num[2];
      string descr, label;

      /* Field Name */
      if (values[i]) {
        label = string(values[i]);
        free(values[i]);
      }

      /* Pen Field */
      if (keys[i]) {
        char* description = NULL;
        u_int json_len = ntop->getRedis()->hstrlen(descr_buf, keys[i]);

        if (json_len > 0) {
          json_len += 8; /* Little overhead */
          description = (char*)malloc(json_len);
        }

        /* Check if malloc failed */
        if (description) {
          /* Pen field is used as a key for description too */
          ntop->getRedis()->hashGet(descr_buf, keys[i], description,
                                    json_len - 1);
          descr = string(description);
          free(description);
        }

        char* pen_buf = strtok(keys[i], ".");
        u_int8_t j = 0;

        while (pen_buf != NULL) {
          pen_num[j] = atoi(pen_buf);
          pen_buf = strtok(NULL, ".");
          j++;
        }

        free(keys[i]);
      }
#ifdef NTOPNG_DEBUG
      ntop->getTrace()->traceEvent(
          TRACE_NORMAL,
          "Adding zmq field [label: %s] [pen num: %d.%d] [descr: %s]",
          label.c_str(), pen_num[1], pen_num[0], descr.c_str());
#endif
      /* Had to invert the pen_num because the addMapping function inverts those
       */
      addMapping(label.c_str(), pen_num[1], pen_num[0],
                 descr.empty() ? NULL : descr.c_str());
    }
  }

  if (keys) free(keys);
  if (values) free(values);
}

/* **************************************************** */

ZMQParserInterface::~ZMQParserInterface() {
  map<u_int32_t, nProbeStats*>::iterator it;

#ifdef NTOPNG_PRO
  if (custom_app_maps) delete (custom_app_maps);
#endif

  if (!descriptions_map.empty()) {
    char buf[64];
    descriptions_map_t::iterator it;

    snprintf(buf, sizeof(buf), DESCRIPTION_HASH_KEY, get_id());
    ntop->getRedis()->del(buf); /* Only the current mappings */

    for (it = descriptions_map.begin(); it != descriptions_map.end(); it++) {
      char pen_buf[32], descr_buf[512];

      snprintf(pen_buf, sizeof(pen_buf), "%d.%d", it->first.first,
               it->first.second);
      snprintf(descr_buf, sizeof(descr_buf), "%s", it->second.first.c_str());
      ntop->getRedis()->hashSet(buf, pen_buf, descr_buf);
    }
  }

  if (!labels_map.empty()) {
    char buf[64];
    labels_map_t::iterator it;

    snprintf(buf, sizeof(buf), LABEL_HASH_KEY, get_id());
    ntop->getRedis()->del(buf); /* Only the current mappings */

    for (it = labels_map.begin(); it != labels_map.end(); it++) {
      char pen_buf[32];

      snprintf(pen_buf, sizeof(pen_buf), "%d.%d", it->second.first,
               it->second.second);
      ntop->getRedis()->hashSet(buf, pen_buf, it->first.c_str());
    }
  }
}

/* **************************************************** */

/*
  these mappings are sent by nprobe via zmq at startup and collected via
  zmqparserinterface::parsetemplate()
*/
void ZMQParserInterface::addMapping(const char* sym, u_int32_t num,
                                    u_int32_t pen, const char* descr) {
  string label(sym);
  labels_map_t::iterator it;
  pen_value_t cur_pair = make_pair(pen, num);
  bool native_value = false;

  /* Templates are received from the network and saved in redis: bound both the
     number of mappings and their length (the lock is not needed here as this is
     the only thread that writes the maps) */
  if ((label.size() > MAX_ZMQ_TEMPLATE_LABEL_LEN) ||
      ((labels_map.size() >= MAX_NUM_ZMQ_TEMPLATE_FIELDS) &&
       (labels_map.find(label) == labels_map.end()))) {
    static bool limit_warning_sent = false;

    if (!limit_warning_sent) {
      ntop->getTrace()->traceEvent(
          TRACE_WARNING,
          "Too many (or too long) ZMQ template fields: ignoring field "
          "[PEN: %u][field: %u][label len: %u]",
          pen, num, (u_int)label.size());
      limit_warning_sent = true;
    }

    return;
  }

  maps_lock.wrlock(__FILE__, __LINE__);

  if ((it = labels_map.find(label)) == labels_map.end())
    labels_map.insert(make_pair(label, cur_pair));
  else {
    /* Do not let a template redefine a field known to ntopng */
    if (native_labels.find(label) == native_labels.end())
      it->second.first = pen, it->second.second = num;
    native_value = true;
  }

  if (descr && (descriptions_map.size() < MAX_NUM_ZMQ_TEMPLATE_FIELDS)) {
    descriptions_map_t::iterator dit;
    description_value_t descr_pair =
        make_pair(string(descr, strnlen(descr, MAX_ZMQ_TEMPLATE_DESCR_LEN)),
                  native_value);

    if ((dit = descriptions_map.find(cur_pair)) == descriptions_map.end()) {
      descriptions_map.insert(make_pair(cur_pair, descr_pair));
    }
  }

  maps_lock.unlock(__FILE__, __LINE__);
}

/* **************************************************** */

/* Leading decimal digits of [p, end), saturated as strtoul does: returns the
   first character after them */
static const char* parseDecimal(const char* p, const char* end,
                                u_int64_t* value) {
  u_int64_t v = 0;

  for (; (p < end) && isdigit(*p); p++) {
    u_int8_t d = *p - '0';

    v = (v > (UINT64_MAX - d) / 10) ? UINT64_MAX : v * 10 + d;
  }

  *value = v;
  return (p);
}

bool ZMQParserInterface::getKeyId(char* sym, u_int32_t sym_len,
                                  u_int32_t* const pen,
                                  u_int32_t* const key_id) const {
  u_int32_t cur_pen = UNKNOWN_PEN, cur_key_id = UNKNOWN_FLOW_ELEMENT;
  labels_map_t::const_iterator it;
  const char *end = sym + sym_len, *dot, *id_end, *rest;
  u_int64_t pen_num, id_num;
  bool ret = false;

  /* "<pen>.<id>" or "<id>" in one pass (called for each key of each
     collected flow): same results as Utils::isNumber + strtoul */
  dot = parseDecimal(sym, end, &pen_num);
  id_end = (dot < end && *dot == '.') ? parseDecimal(dot + 1, end, &id_num) : dot;

  /* Only digits and dots (Utils::isNumber) */
  for (rest = id_end; (rest < end) && (isdigit(*rest) || *rest == '.'); rest++)
    ;

  if ((rest == end) && (dot < end)) {
    /* Dotted: a number on both sides of the first dot */
    if ((dot != sym) && (id_end != dot + 1)) {
      cur_pen = (u_int32_t)pen_num, cur_key_id = (u_int32_t)id_num;
      ret = true;
    }
  } else if (rest == end) {
    cur_pen = 0, cur_key_id = atoi(sym);
    ret = true;
  } else {
    string label(sym, sym_len);

    if ((it = labels_map.find(label)) != labels_map.end()) {
      cur_pen = it->second.first, cur_key_id = it->second.second;
      ret = true;
    } else {
      ret = false;
    }
  }

  if (!ret) cur_pen = UNKNOWN_PEN, cur_key_id = UNKNOWN_FLOW_ELEMENT;

  *pen = cur_pen, *key_id = cur_key_id;

  return ret;
}

/* **************************************************** */

void ZMQParserInterface::addCounterMapping(const char* sym, u_int32_t id) {
  string label(sym);
  counters_map_t::iterator it;

  if ((it = counters_map.find(label)) == counters_map.end())
    counters_map.insert(make_pair(label, id));
}

/* **************************************************** */

bool ZMQParserInterface::getCounterId(char* sym, u_int32_t sym_len,
                                      u_int32_t* id) const {
  string label(sym);
  counters_map_t::const_iterator it;
  bool is_num, is_dotted;

  is_num = Utils::isNumber(sym, sym_len, &is_dotted);

  if (is_num) {
    *id = atoi(sym);
  } else if ((it = counters_map.find(label)) != counters_map.end()) {
    *id = it->second;
  } else {
    return false;
  }

  return true;
}

/* **************************************************** */

const char* ZMQParserInterface::getKeyDescription(u_int32_t pen,
                                                  u_int32_t field) const {
  descriptions_map_t::const_iterator it;

  if ((it = descriptions_map.find(make_pair(pen, field))) !=
      descriptions_map.end())
    return it->second.first.c_str();

  return NULL;
}

/* **************************************************** */

/* Called by the web threads, concurrently with addMapping() */
void ZMQParserInterface::luaGetKeyDescription(lua_State* vm, char* key) {
  u_int32_t pen, field;
  const char* descr;

  maps_lock.rdlock(__FILE__, __LINE__);

  if (getKeyId(key, strlen(key), &pen, &field) &&
      (descr = getKeyDescription(pen, field)))
    lua_pushstring(vm, descr);

  maps_lock.unlock(__FILE__, __LINE__);
}

/* **************************************************** */

void ZMQParserInterface::luaGetAllKeyDescription(lua_State* vm) {
  descriptions_map_t::iterator it;

  lua_newtable(vm);

  maps_lock.rdlock(__FILE__, __LINE__); /* Concurrent with addMapping() */

  for (it = descriptions_map.begin(); it != descriptions_map.end(); ++it) {
    char pen_field[128];
    snprintf(pen_field, sizeof(pen_field), "%u.%u", it->first.first,
             it->first.second);

    lua_newtable(vm);

    lua_push_str_table_entry(vm, "description", it->second.first.c_str());
    lua_push_bool_table_entry(vm, "is_native_field", it->second.second);

    lua_pushstring(vm, pen_field);
    lua_insert(vm, -2);
    lua_settable(vm, -3);
  }

  maps_lock.unlock(__FILE__, __LINE__);
}

/* **************************************************** */

u_int8_t ZMQParserInterface::parseEvent(const char* payload, int payload_size,
                                        bool check_clock_drift, void* data) {
  json_object* o;
  enum json_tokener_error jerr = json_tokener_success;
  nProbeStats
      zrs; /* Do not instantiate, automatically cleaned outside of the scope */
  const u_int32_t max_timeout = 600, min_timeout = 60;
  // u_int32_t nprobe_ip = 0;

  if (polling_start_time == 0) polling_start_time = (u_int32_t)time(NULL);

  ntop->getTrace()->traceEvent(TRACE_INFO, "[ZMQ][stats][%s] %s", get_name(), payload);

  o = json_tokener_parse_verbose(payload, &jerr);

  if (o) {
    json_object *w, *z;

    zrs.last_update = time(NULL);

    if (json_object_object_get_ex(o, "bytes", &w))
      zrs.remote_bytes = (u_int64_t)json_object_get_int64(w);
    if (json_object_object_get_ex(o, "packets", &w))
      zrs.remote_pkts = (u_int64_t)json_object_get_int64(w);
    if (json_object_object_get_ex(o, "active_flows", &w))
      zrs.remote_active_flows = (u_int64_t)json_object_get_int64(w);
    if (json_object_object_get_ex(o, "packet_drops", &w))
      zrs.remote_pkt_drops = (u_int64_t)json_object_get_int64(w);

    if (json_object_object_get_ex(o, "iface", &w)) {
      if (json_object_object_get_ex(w, "name", &z))
        snprintf(zrs.remote_ifname, sizeof(zrs.remote_ifname), "%s",
                 json_object_get_string(z));
      if (json_object_object_get_ex(w, "speed", &z))
        zrs.remote_ifspeed = (u_int32_t)json_object_get_int64(z);
      if (json_object_object_get_ex(w, "ip", &z))
        snprintf(zrs.remote_ifaddress, sizeof(zrs.remote_ifaddress), "%s",
                 json_object_get_string(z));
    }

    if (json_object_object_get_ex(o, "collector", &w)) {
      if (json_object_object_get_ex(w, "port", &z))
        zrs.remote_collector_port = (u_int16_t)json_object_get_int(z);
      if (json_object_object_get_ex(w, "ip", &z))
        snprintf(zrs.remote_collector_address,
                 sizeof(zrs.remote_collector_address), "%s",
                 json_object_get_string(z));
    }

    if (json_object_object_get_ex(o, "mode", &w))
      snprintf(zrs.mode, sizeof(zrs.mode), "%s", json_object_get_string(w));

    if (json_object_object_get_ex(o, "probe", &w)) {
      if (json_object_object_get_ex(w, "public_ip", &z)) {
        const char* ip = json_object_get_string(z);
        snprintf(zrs.nprobe_public_address,
                 sizeof(zrs.nprobe_public_address), "%s", ip);
        // nprobe_ip = ntohl(inet_addr(ip));
      }

      /* nprobe.unique_source_id is an ID (number) actually used to identify
       * a probe in ntopng (also named probe_uuid somewhere in the code).
       * Do note confuse it with unique_source_id in the code, identifying nProbe+exporter.
       * Note: all the below refer to the nprobe_source_id:
       * - uuid_num (old)
       * - unique_source_id (new) */
      if (json_object_object_get_ex(w, "uuid_num", &z) ||
          json_object_object_get_ex(w, "unique_source_id", &z))
        zrs.nprobe_source_id = (u_int32_t)json_object_get_int64(z);

      if (json_object_object_get_ex(w, "instance_name", &z))
        snprintf(zrs.nprobe_instance_name,
                 sizeof(zrs.nprobe_instance_name), "%s",
                 json_object_get_string(z));

      /* This is a UUID (string) - printed on the probes table only
       * Do not confuse this with the probe source_id (aka uuid_num) */
      if (json_object_object_get_ex(w, "uuid", &z))
        snprintf(zrs.uuid, sizeof(zrs.uuid), "%s", json_object_get_string(z));

      if (json_object_object_get_ex(w, "ip", &z)) {
        const char* ip = json_object_get_string(z);
        snprintf(zrs.nprobe_address, sizeof(zrs.nprobe_address),
                 "%s", ip);
        // nprobe_ip = ntohl(inet_addr(zrs.nprobe_address));
      }
      if (json_object_object_get_ex(w, "version", &z))
        snprintf(zrs.nprobe_version, sizeof(zrs.nprobe_version),
                 "%s", json_object_get_string(z));
      if (json_object_object_get_ex(w, "osname", &z))
        snprintf(zrs.nprobe_os, sizeof(zrs.nprobe_os), "%s",
                 json_object_get_string(z));
      if (json_object_object_get_ex(w, "license", &z))
        snprintf(zrs.nprobe_license, sizeof(zrs.nprobe_license),
                 "%s", json_object_get_string(z));
      if (json_object_object_get_ex(w, "edition", &z))
        snprintf(zrs.nprobe_edition, sizeof(zrs.nprobe_edition),
                 "%s", json_object_get_string(z));
      if (json_object_object_get_ex(w, "maintenance", &z))
        snprintf(zrs.nprobe_maintenance,
                 sizeof(zrs.nprobe_maintenance), "%s",
                 json_object_get_string(z));
    }

    if (json_object_object_get_ex(o, "time", &w)) {
      int32_t time_delta;

      zrs.local_time = (u_int32_t)time(NULL);
      zrs.remote_time =
          (u_int32_t)json_object_get_int64(w); /* nProbe remote time */

      time_delta = (int32_t)zrs.local_time - zrs.remote_time;

      /*
        Skip the check for the first few seconds
        as we might receive old messages from the probe
      */
      if (check_clock_drift /* Skip message with drops to avoid miscalculations
                             */
          && ((zrs.local_time - polling_start_time) > 5)) {
        if (abs(time_delta) >= 10) {
          u_int32_t now = (u_int32_t)time(NULL);

          if (next_msg_time < now) {
            next_msg_time = now + 10 /* silence alaert fo 10+ sec */;

            ntop->getTrace()->traceEvent(TRACE_NORMAL,
                                         "Remote probe clock drift %u sec "
                                         "detected (local: %u remote: %u [%s])",
                                         abs(time_delta), zrs.local_time,
                                         zrs.remote_time,
                                         zrs.nprobe_address);
          }
        }
      } else
        zrs.remote_time = zrs.local_time; /* Avoid clock drift messages during
                                             the grace period */
    }

    if (json_object_object_get_ex(o, "stats_interval", &w))
      zrs.stats_interval = (u_int32_t)json_object_get_int64(w);

    if (json_object_object_get_ex(o, "avg", &w)) {
      if (json_object_object_get_ex(w, "bps", &z))
        zrs.avg_bps = (u_int32_t)json_object_get_int64(z);
      if (json_object_object_get_ex(w, "pps", &z))
        zrs.avg_pps = (u_int32_t)json_object_get_int64(z);
    }

    if (json_object_object_get_ex(o, "timeout", &w)) {
      if (json_object_object_get_ex(w, "lifetime", &z)) {
        zrs.remote_lifetime_timeout = (u_int32_t)json_object_get_int64(z);

        if (zrs.remote_lifetime_timeout > max_timeout)
          zrs.remote_lifetime_timeout = max_timeout;
      }

      if (json_object_object_get_ex(w, "idle", &z)) {
        zrs.remote_idle_timeout = (u_int32_t)json_object_get_int64(z);
        zrs.remote_idle_timeout *= 2; /* Double the idle timeout for NetFlow */
        if (zrs.remote_idle_timeout > max_timeout)
          zrs.remote_idle_timeout = max_timeout;
        if (zrs.remote_idle_timeout < min_timeout)
          zrs.remote_idle_timeout = min_timeout;
      }

      if (json_object_object_get_ex(w, "collected_lifetime", &z))
        zrs.remote_collected_lifetime_timeout =
            (u_int32_t)json_object_get_int64(z);
    }

    if (json_object_object_get_ex(o, "drops", &w)) {
      if (json_object_object_get_ex(w, "export_queue_too_long", &z) ||
          json_object_object_get_ex(w, "export_queue_full", &z) /* Old name */)
        zrs.export_queue_full = (u_int32_t)json_object_get_int64(z);

      if (json_object_object_get_ex(w, "too_many_flows", &z))
        zrs.too_many_flows = (u_int32_t)json_object_get_int64(z);

      if (json_object_object_get_ex(w, "elk_flow_drops", &z))
        zrs.elk_flow_drops = (u_int32_t)json_object_get_int64(z);

      if (json_object_object_get_ex(w, "sflow_pkt_sample_drops", &z))
        zrs.sflow_pkt_sample_drops = (u_int32_t)json_object_get_int64(z);

      if (json_object_object_get_ex(w, "flow_collection_drops", &z))
        zrs.flow_collection_drops = (u_int32_t)json_object_get_int64(z);

      if (json_object_object_get_ex(w, "flow_collection_udp_socket_drops", &z))
        zrs.flow_collection_udp_socket_drops =
            (u_int32_t)json_object_get_int64(z);
    }

    if (json_object_object_get_ex(o, "flow_collection", &w)) {
      if (json_object_object_get_ex(w, "nf_ipfix_flows", &z))
        zrs.flow_collection.nf_ipfix_flows =
            (u_int64_t)json_object_get_int64(z);

      if (json_object_object_get_ex(w, "collection_port", &z))
        zrs.flow_collection.collection_port =
            (u_int64_t)json_object_get_int64(z);

      if (json_object_object_get_ex(w, "sflow_samples", &z))
        zrs.flow_collection.sflow_samples = (u_int64_t)json_object_get_int64(z);

      if (json_object_object_get_ex(w, "exporters", &z) &&
          json_object_is_type(z, json_type_object)) {
        json_object_object_foreach(z, key, val) {
          // ntop->getTrace()->traceEvent(TRACE_NORMAL, "Exporter: %s", key);
          struct ndpi_in6_addr exporter_device_ip;
          ExporterStats exp_stats;
          json_object* x;

          if (!Utils::parseIPv4v6Address(key, &exporter_device_ip)) {
            /* Invalid exporter address */
            memset(&exporter_device_ip, 0, sizeof(struct ndpi_in6_addr));
          }

          memset(&exp_stats, 0, sizeof(exp_stats));

          if (json_object_object_get_ex(val, "time_last_flow", &x))
            exp_stats.time_last_used = (u_int32_t)json_object_get_int64(x);

          if (json_object_object_get_ex(val, "num_sflow_flows", &x))
            exp_stats.num_sflow_flows = (u_int32_t)json_object_get_int64(x);

          if (json_object_object_get_ex(val, "num_netflow_ipfix_flows", &x))
            exp_stats.num_netflow_flows = (u_int32_t)json_object_get_int64(x);

          if (json_object_object_get_ex(val, "num_drops", &x))
            exp_stats.num_drops = (u_int32_t)json_object_get_int64(x);

          /* Exporter unique_source_id is an ID (number) used to identify
           * a nprobe+exporter in ntopng */
          if (json_object_object_get_ex(val, "unique_source_id", &x))
            exp_stats.unique_source_id = (u_int32_t)json_object_get_int64(x);

#ifdef NTOPNG_PRO
          // if (!flow_devices_stats->checkExporter(exp_stats.unique_source_id,
          // exporter_device_ip, zrs.nprobe_source_id, nprobe_ip))
          //   exportersLimitReached();
#endif

          zrs.exportersStats[exporter_device_ip] = exp_stats;
        }
      }
    }

    if (json_object_object_get_ex(o, "zmq", &w)) {
      if (json_object_object_get_ex(w, "num_flow_exports", &z))
        zrs.num_flow_exports = (u_int64_t)json_object_get_int64(z);

      if (json_object_object_get_ex(w, "num_zmq_exporters", &z))
        zrs.num_exporters = (u_int8_t)json_object_get_int(z);
    }

    if (json_object_object_get_ex(o, "system", &w)) {
      zrs.system.available = true;

      if (json_object_object_get_ex(w, "cpu", &z)) {
        json_object* x;

        if (json_object_object_get_ex(z, "num_cores", &x)) zrs.system.cpu.num_cores = (u_int16_t)json_object_get_int(x);
        if (json_object_object_get_ex(z, "load", &x)) zrs.system.cpu.load = (float)json_object_get_double(x);

        if (json_object_object_get_ex(z, "cores_load", &x) && json_object_is_type(x, json_type_array)) {
          size_t num_cores = json_object_array_length(x);
          for (size_t i = 0; i < num_cores; i++)
            zrs.system.cpu.cores_load.push_back((float) json_object_get_double(json_object_array_get_idx(x, i)));
        }

        if (json_object_object_get_ex(z, "capture_core", &x)) zrs.system.cpu.capture_core = (int32_t) json_object_get_int(x);
        if (json_object_object_get_ex(z, "export_core", &x)) zrs.system.cpu.export_core = (int32_t) json_object_get_int(x);
        if (json_object_object_get_ex(z, "capture_core_load", &x)) zrs.system.cpu.capture_core_load = (float) json_object_get_double(x);
        if (json_object_object_get_ex(z, "export_core_load", &x)) zrs.system.cpu.export_core_load = (float) json_object_get_double(x);
      }

      if (json_object_object_get_ex(w, "memory", &z)) {
        json_object* x;
        if (json_object_object_get_ex(z, "total", &x)) zrs.system.memory.total = (u_int64_t)json_object_get_int64(x);
        if (json_object_object_get_ex(z, "used", &x))  zrs.system.memory.used = (u_int64_t)json_object_get_int64(x);
        if (json_object_object_get_ex(z, "free", &x))  zrs.system.memory.free = (u_int64_t)json_object_get_int64(x);
        if (json_object_object_get_ex(z, "available", &x)) zrs.system.memory.available = (u_int64_t)json_object_get_int64(x);
        if (json_object_object_get_ex(z, "buffers", &x)) zrs.system.memory.buffers = (u_int64_t)json_object_get_int64(x);
        if (json_object_object_get_ex(z, "cached", &x)) zrs.system.memory.cached = (u_int64_t)json_object_get_int64(x);
        if (json_object_object_get_ex(z, "swap_total", &x)) zrs.system.memory.swap_total = (u_int64_t)json_object_get_int64(x);
        if (json_object_object_get_ex(z, "swap_used", &x)) zrs.system.memory.swap_used = (u_int64_t)json_object_get_int64(x);
      }
    }

#ifdef ZMQ_EVENT_DEBUG
    ntop->getTrace()->traceEvent(
        TRACE_NORMAL,
        "Event parsed "
        "[iface: {name: %s, speed: %u, ip: %s}]"
        "[collector: {port: %u, ip: %s}]"
        "[probe:{public_ip: %s, ip: %s, version: %s, os: %s, license: %s, "
        "edition: %s, maintenance: %s}]"
        "[avg: {bps: %u, pps: %u}]"
        "[remote: {time: %u, bytes: %u, packets: %u, drops: %u, idle_timeout: "
        "%u, "
        "lifetime_timeout: %u,"
        " collected_lifetime_timeout: %u }]"
        "[zmq: {num_exporters: %u, num_flow_exports: %u}]",
        zrs.remote_ifname, zrs.remote_ifspeed, zrs.remote_ifaddress,
        zrs.remote_collector_port, zrs.remote_collector_address,
        zrs.nprobe_version, zrs.nprobe_os, zrs.nprobe_license,
        zrs.nprobe_edition, zrs.nprobe_maintenance,
        zrs.nprobe_public_address, zrs.nprobe_address, zrs.avg_bps,
        zrs.avg_pps, zrs.remote_time, (u_int32_t)zrs.remote_bytes,
        (u_int32_t)zrs.remote_pkts, (u_int32_t)zrs.remote_pkt_drops,
        zrs.remote_idle_timeout, zrs.remote_lifetime_timeout,
        zrs.remote_collected_lifetime_timeout, zrs.num_exporters,
        zrs.num_flow_exports);
#endif

    remote_lifetime_timeout = zrs.remote_lifetime_timeout;
    remote_idle_timeout = zrs.remote_idle_timeout;

    /* Set stats */
    setRemoteStats(&zrs);

    /* Set stats to sub interfaces */
    for (std::map<u_int64_t, NetworkInterface*>::iterator it =
             flowHashing.begin();
         it != flowHashing.end(); ++it) {
      ZMQParserInterface* z = (ZMQParserInterface*)it->second;

      z->setRemoteStats(&zrs);
    }

    /* Dispose memory */
    json_object_put(o);
  } else {
    // if o != NULL
    if (!once) {
      ntop->getTrace()->traceEvent(TRACE_WARNING,
                                   "Invalid message received: "
                                   "your nProbe sender is outdated, data "
                                   "encrypted, invalid JSON, or oom?");
      ntop->getTrace()->traceEvent(
          TRACE_WARNING, "JSON Parse error [%s] payload size: %u payload: %s",
          json_tokener_error_desc(jerr), payload_size, payload);
    }

    once = true;
    if (o) json_object_put(o);

    return -1;
  }

  return 0;
}

/* **************************************************** */

/*
  Untrusted input: the warnings about the content of a message are triggered
  by its sender, possibly for every field or record of the message, and each
  trace is expensive (log write, Redis) and delays the collection. Trace each
  of them at most once every CONTENT_WARNING_INTERVAL seconds: last_trace is
  the (static) time of the last trace of the call site.
*/
static bool canTraceContentWarning(std::atomic<time_t>* last_trace) {
  time_t now = time(NULL), last = last_trace->load();

  if ((now >= last) && ((now - last) < CONTENT_WARNING_INTERVAL))
    return (false);

  last_trace->store(now);
  return (true);
}

/* **************************************************** */

bool ZMQParserInterface::parsePENZeroField(ParsedFlow* const flow,
                                           u_int32_t field,
                                           ParsedValue* value) {
  IpAddress ip_aux; /* used to check empty IPs */

  // ntop->getTrace()->traceEvent(TRACE_WARNING, "Field: %u", field);

  switch (field) {
  case IN_SRC_MAC:
  case OUT_SRC_MAC:
    /* Format 00:00:00:00:00:00 */
    Utils::parseMac(flow->src_mac, value->string);
    break;
  case IN_DST_MAC:
  case OUT_DST_MAC:
    Utils::parseMac(flow->dst_mac, value->string);
    break;
  case SRC_TOS:
    flow->src_tos = value->int_num;
    break;
  case DST_TOS:
    flow->dst_tos = value->int_num;
    break;
  case IPV4_SRC_ADDR:
  case IPV6_SRC_ADDR:
    /*
      The following check prevents an empty ip address (e.g., ::) to
      to overwrite another valid ip address already set.
      This can happen for example when nProbe is configured (-T) to export
      both %IPV4_SRC_ADDR and the %IPV6_SRC_ADDR. In that cases nProbe can
      export a valid ipv4 and an empty ipv6. Without the check, the empty
      v6 address may overwrite the non empty v4.
    */
    if (flow->src_ip.isEmpty()) {
      if (value->string)
	flow->src_ip.set((char*)value->string);
      else
	flow->src_ip.set(ntohl(value->int_num));
    } else {
      ip_aux.set((char*)value->string);

      if (!ip_aux.isEmpty() &&
	  !ntop->getPrefs()->do_override_src_with_post_nat_src()) {
	static std::atomic<time_t> last_trace(0);

	/* tried to overwrite a non-empty IP with another non-empty IP */
	if (canTraceContentWarning(&last_trace))
	  ntop->getTrace()->traceEvent(
				     TRACE_WARNING,
				     "Attempt to set source ip multiple times. "
				     "Check exported fields");
      }
    }
    break;
  case IP_PROTOCOL_VERSION:
    flow->version = value->int_num;
    break;

  case IPV4_DST_ADDR:
  case IPV6_DST_ADDR:
    if (flow->dst_ip.isEmpty()) {
      if (value->string)
	flow->dst_ip.set((char*)value->string);
      else
	flow->dst_ip.set(ntohl(value->int_num));
    } else {
      ip_aux.set((char*)value->string);

      if (!ip_aux.isEmpty() &&
	  !ntop->getPrefs()->do_override_dst_with_post_nat_dst()) {
	static std::atomic<time_t> last_trace(0);

	if (canTraceContentWarning(&last_trace))
	  ntop->getTrace()->traceEvent(
				     TRACE_WARNING,
				     "Attempt to set destination ip multiple times. "
				     "Check exported fields");
      }
    }
    break;
  case L4_SRC_PORT:
    if (!flow->src_port) {
      if (value->string)
	flow->src_port = atoi(value->string);
      else
	flow->src_port = ntohs((u_int32_t)value->int_num);
#ifdef DEBUG
      ntop->getTrace()->traceEvent(TRACE_NORMAL, "L4_SRC_PORT %u",
				   htons(flow->src_port));
#endif
    }
    break;
  case L4_DST_PORT:
    if (!flow->dst_port) {
      if (value->string)
	flow->dst_port = atoi(value->string);
      else
	flow->dst_port = ntohs((u_int32_t)value->int_num);

#ifdef DEBUG
      ntop->getTrace()->traceEvent(TRACE_NORMAL, "L4_DST_PORT %u",
				   htons(flow->dst_port));
#endif
    }
    break;
  case SRC_VLAN:
  case DST_VLAN:
    if ((flow->vlan_id = value->int_num) > 4095) /* Sanity check */
      flow->vlan_id = 0;
    break;
  case DOT1Q_SRC_VLAN:
  case DOT1Q_DST_VLAN:
    if (flow->vlan_id == 0) {
      /* as those fields are the outer vlans in q-in-q
	 we set the vlan_id only if there is no inner vlan
	 value set
      */
      if ((flow->vlan_id = value->int_num) > 4095) /* Sanity check */
	flow->vlan_id = 0;
    }
    break;
  case PROTOCOL:
    if (value->string)
      flow->l4_proto = atoi(value->string);
    else
      flow->l4_proto = value->int_num;
    break;
  case TCP_FLAGS:
    flow->tcp.tcp_flags = value->int_num;
    break;
  case INITIATOR_PKTS:
    flow->absolute_packet_octet_counters = true;
    /* Don't break */
  case IN_PKTS:
    if (value->string != NULL)
      flow->in_pkts = atol(value->string);
    else
      flow->in_pkts = value->int_num;
    break;
  case INITIATOR_OCTETS:
    flow->absolute_packet_octet_counters = true;
    /* Don't break */
  case IN_BYTES: /* Byte sent */
    if (value->string != NULL)
      flow->in_bytes = atol(value->string);
    else
      flow->in_bytes = value->int_num;

#ifdef DEBUG
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "IN_BYTES (sent) %u",
				 flow->in_bytes);
#endif
    break;
  case RESPONDER_PKTS:
    flow->absolute_packet_octet_counters = true;
    /* Don't break */
  case OUT_PKTS:
    if (value->string != NULL)
      flow->out_pkts = atol(value->string);
    else
      flow->out_pkts = value->int_num;
    break;
  case RESPONDER_OCTETS:
    flow->absolute_packet_octet_counters = true;
    /* Don't break */
  case OUT_BYTES: /* Bytes received */
    if (value->string != NULL)
      flow->out_bytes = atol(value->string);
    else
      flow->out_bytes = value->int_num;

#ifdef DEBUG
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "OUT_BYTES (rcvd) %u",
				 flow->out_bytes);
#endif
    break;
  case FIRST_SWITCHED:
    if (value->string != NULL)
      flow->first_switched = atoi(value->string);
    else
      flow->first_switched = value->int_num;
    break;
  case LAST_SWITCHED:
    if (value->string != NULL)
      flow->last_switched = atoi(value->string);
    else
      flow->last_switched = value->int_num;
    break;
  case SAMPLING_INTERVAL:
#if 0
    /* Ignore it as nProbe as already implemented upscale */
    flow->pkt_sampling_rate = value->int_num;
#endif
    break;
  case DIRECTION:
    if (value->string != NULL) {
      if (strcmp(value->string, "L2R") == 0)
	flow->direction = 1 /* TX */;
      else if (strcmp(value->string, "R2L") == 0)
	flow->direction = 0 /* RX */;
      else if ((strcmp(value->string, "L2L") == 0) ||
	       (strcmp(value->string, "R2R") == 0))
	flow->direction = UNKNOWN_FLOW_DIRECTION;
      else
	flow->direction = atoi(value->string);
    } else
      flow->direction = value->int_num;
    break;
  case ICMP_TYPE:
    if (value->string != NULL)
      flow->icmp_type_code = atoi(value->string);
    else
      flow->icmp_type_code = value->int_num;
    break;
  case EXPORTER_IPV4_ADDRESS: {
    u_int32_t ip;

    if (value->int_num != 0)
      ip = value->int_num;
    else if (value->string != NULL) {
      /* Format: a.b.c.d, possibly overrides NPROBE_IPV4_ADDRESS */
      if (!Utils::parseDecimalIPv4(value->string, &ip)) ip = inet_addr(value->string);
    } else
      ip = 0;

    if(ip != 0) {
      /* ntop->getTrace()->traceEvent(TRACE_NORMAL, "*** IP: %u", ip); */
      Utils::setIPv4Address(&flow->exporter_device_ip, ip);
    }
  } break;
  case EXPORTER_IPV6_ADDRESS:
    if (value->string != NULL && strlen(value->string) > 0) {
      struct in6_addr *v6 = (struct in6_addr*)&flow->exporter_device_ip;

      if (IN6_IS_ADDR_UNSPECIFIED(
#ifdef WIN32
          (const IN6_ADDR *)
#endif
          v6) ||
          strncmp(value->string, "::1", 3)) {
	inet_pton(AF_INET6, value->string, &flow->exporter_device_ip);
      }
    }
    break;
  case FLOW_END_REASON:
    if (value->string) flow->setEndReason(value->string);
    break;
  case TOTAL_FLOWS_EXP:
    /*
      if(value->string != NULL)
      total_flows_exp = atol(value->string);
      else
      total_flows_exp = value->int_num;
      ntop->getTrace()->traceEvent(TRACE_INFO, "Total Exported Flows %u",
      total_flows_exp);
    */
    break;
  case INPUT_SNMP:
    flow->inIndex = value->int_num;
    break;
  case OUTPUT_SNMP:
    flow->outIndex = value->int_num;
    break;
  case OBSERVATION_POINT_ID:
    flow->observationPointId = value->int_num;
    break;
  case POST_NAT_SRC_IPV4_ADDR:
    /* Alwais set src_ip_addr_post_nat, however switch the src_ip only if
     * preference is set*/
    if (value->string) {
      IpAddress tmp;
      tmp.set(value->string);
      if (!tmp.isEmpty()) {
	flow->setPostNATSrcIp(tmp.get_ipv4());
      }
      if (ntop->getPrefs()->do_override_src_with_post_nat_src()) {
	if (!tmp.isEmpty()) {
	  flow->src_ip.set((char*)value->string);
	}
      }
    } else if (value->int_num) {
      if (ntop->getPrefs()->do_override_src_with_post_nat_src()) {
	flow->src_ip.set(ntohl(value->int_num));
      }
      flow->setPostNATSrcIp(ntohl(value->int_num));
    }
    break;
  case POST_NAT_DST_IPV4_ADDR:
    /* Alwais set dst_ip_addr_post_nat, however switch the dst_ip only if
     * preference is set*/
    if (value->string) {
      IpAddress tmp;
      tmp.set(value->string);
      if (!tmp.isEmpty()) {
	flow->setPostNATDstIp(tmp.get_ipv4());
      }
      if (ntop->getPrefs()->do_override_dst_with_post_nat_dst()) {
	if (!tmp.isEmpty()) {
	  flow->dst_ip.set((char*)value->string);
	}
      }
    } else if (value->int_num) {
      if (ntop->getPrefs()->do_override_dst_with_post_nat_dst()) {
	flow->dst_ip.set(ntohl(value->int_num));
      }
      flow->setPostNATDstIp(ntohl(value->int_num));
    }
    break;
  case POST_NAT_SRC_TRANSPORT_PORT:
    if (ntop->getPrefs()->do_override_src_with_post_nat_src() &&
	(value->int_num != 0))
      flow->src_port = htons((u_int16_t)value->int_num);
    if (value->int_num != 0)
      flow->setPostNATSrcPort(htons((u_int16_t)value->int_num));
    break;
  case POST_NAT_DST_TRANSPORT_PORT:
    if (ntop->getPrefs()->do_override_dst_with_post_nat_dst() &&
	(value->int_num != 0))
      flow->dst_port = htons((u_int16_t)value->int_num);
    if (value->int_num != 0)
      flow->setPostNATDstPort(htons((u_int16_t)value->int_num));
    break;
  case INGRESS_VRFID:
    flow->vrfId = value->int_num;
    break;
  case IPV4_SRC_MASK:
  case IPV4_DST_MASK:
    if (value->int_num != 0) return false;
    break;
  case IPV4_NEXT_HOP:
  case IPV6_NEXT_HOP:
    if (Utils::isNullAddress(flow->getNextHop())) {
	struct ndpi_in6_addr a;

      if (value->string) {
	if (!Utils::parseIPv4v6Address((char*)value->string, &a))
	  break; /* Invalid next hop address (a has not been set) */
      } else /* IPv4 */
	Utils::setIPv4Address(&a, ntohl(value->int_num));

      flow->setNextHop(&a);
    }
    break;
  case SRC_AS:
    flow->src_as = value->int_num;
    break;
  case DST_AS:
    flow->dst_as = value->int_num;
    break;
  case BGP_NEXT_ADJACENT_ASN:
    flow->next_adjacent_as = value->int_num;
    break;
  case BGP_PREV_ADJACENT_ASN:
    flow->prev_adjacent_as = value->int_num;
    break;
  case WLAN_SSID:
    if (value->string) flow->setWLANSSID(value->string);
    break;
  case WTP_MAC_ADDRESS:
    if (value->string) flow->setWTPMACAddress(value->string);
    break;
  case L7_DETAILS:
    if (value->string) flow->setL7JSON(value->string);
    break;
  default:
    ntop->getTrace()->traceEvent(TRACE_INFO,
				 "Skipping no-PEN flow fieldId %u", field);
    return false;
  }

  return true;
}

/* **************************************************** */

/* Nothing prevents a field from appearing more than once in a record: release
   the value of a previous occurrence, as the ParsedFlow setters do */
static void replaceString(char** dst, const char* src) {
  if (*dst != NULL) free(*dst);
  *dst = src ? strdup(src) : NULL;
}

/* **************************************************** */

bool ZMQParserInterface::parsePENNtopField(ParsedFlow* const flow,
                                           u_int32_t field,
                                           ParsedValue* value) {
  /* Check for backward compatibility to handle cases like field = 123
   * (CLIENT_NW_LATENCY_MS) instead of field = 57595 (NTOP_BASE_ID + 123) */
  if (field < NTOP_BASE_ID) field += NTOP_BASE_ID;

#if 0
  if(value->string)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[field %u.%d][%s]", NTOP_BASE_ID, field-NTOP_BASE_ID, value->string ? value->string : "");
  else
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[field %u.%d][%u]", NTOP_BASE_ID, field-NTOP_BASE_ID, value->int_num);
#endif

  switch (field) {
  case L7_PROTO:
    if (value->string) {
      if (!strchr(value->string, '.')) {
	/* Old behaviour, only the app protocol */
	flow->l7_proto.proto.app_protocol = atoi(value->string);
      } else {
	char* proto_dot;

	flow->l7_proto.proto.master_protocol =
	  (u_int16_t)strtoll(value->string, &proto_dot, 10);
	flow->l7_proto.proto.app_protocol =
	  (u_int16_t)strtoll(proto_dot + 1, NULL, 10);
      }
    } else {
      flow->l7_proto.proto.app_protocol = value->int_num;
    }

#if 0
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[value: %s][master: %u][app: %u]",
				 value->string ? value->string : "(int)",
				 flow->l7_proto.proto.master_protocol,
				 flow->l7_proto.proto.app_protocol);
#endif
    break;

  case NPROBE_INSTANCE_NAME:
    /* TODO */
    break;

  case SRC_BGP_INFO:
    if (value->string && (value->string[0] != '\0')) {
      // ntop->getTrace()->traceEvent(TRACE_NORMAL, "** %s", value->string);
      flow->setClientBGPInfo(value->string);
    }
    break;

  case DST_BGP_INFO:
    if (value->string && (value->string[0] != '\0')) {
      // ntop->getTrace()->traceEvent(TRACE_NORMAL, "** %s", value->string);
      flow->setServerBGPInfo(value->string);
    }
    break;

  case L7_PROTO_NAME:
    break;

  case L7_INFO:
    if (value->string && value->string[0] && value->string[0] != '\n') {
      flow->setL7Info(value->string);
    }
    break;

  case L7_CONFIDENCE:
    flow->setConfidence(
			(ndpi_confidence_t)((value->int_num < NDPI_CONFIDENCE_MAX)
					    ? value->int_num
					    : NDPI_CONFIDENCE_UNKNOWN));
    break;

  case L7_ERROR_CODE:
    flow->setL7ErrorCode(value->int_num);
    break;

  case OOORDER_IN_PKTS:
    flow->tcp.ooo_in_pkts = value->int_num;
    break;

  case OOORDER_OUT_PKTS:
    flow->tcp.ooo_out_pkts = value->int_num;
    break;

  case RETRANSMITTED_IN_PKTS:
    flow->tcp.retr_in_pkts = value->int_num;
    break;

  case RETRANSMITTED_OUT_PKTS:
    flow->tcp.retr_out_pkts = value->int_num;
    break;

    /* TODO add lost in/out to nProbe and here */
  case CLIENT_NW_LATENCY_MS: {
    float client_nw_latency;

    client_nw_latency = value->double_num;
    flow->tcp.clientNwLatency.tv_sec = client_nw_latency / 1e3;
    flow->tcp.clientNwLatency.tv_usec =
      1e3 * (client_nw_latency - flow->tcp.clientNwLatency.tv_sec * 1e3);
  } break;

  case SERVER_NW_LATENCY_MS: {
    float server_nw_latency;

    server_nw_latency = value->double_num;
    flow->tcp.serverNwLatency.tv_sec = server_nw_latency / 1e3;
    flow->tcp.serverNwLatency.tv_usec =
      1e3 * (server_nw_latency - flow->tcp.serverNwLatency.tv_sec * 1e3);
  } break;

  case CLIENT_TCP_FLAGS:
    flow->tcp.client_tcp_flags = value->int_num;
    flow->tcp.tcp_flags |= flow->tcp.client_tcp_flags;
    break;

  case SERVER_TCP_FLAGS:
    flow->tcp.server_tcp_flags = value->int_num;
    flow->tcp.tcp_flags |= flow->tcp.server_tcp_flags;
    break;

  case APPL_LATENCY_MS:
    flow->tcp.applLatencyMsec = value->double_num;
    break;

  case TCP_WIN_MAX_IN:
    flow->tcp.in_window = value->int_num;
    break;

  case TCP_WIN_MAX_OUT:
    flow->tcp.out_window = value->int_num;
    break;

  case DNS_QUERY:
    if (value->string && value->string[0] && value->string[0] != '\n')
      flow->setDNSQuery(value->string);
    break;

  case DNS_QUERY_TYPE:
    flow->setDNSQueryType(value->string ? atoi(value->string)
			  : value->int_num);
    break;

  case DNS_RET_CODE:
    flow->setDNSRetCode(value->string ? atoi(value->string) : value->int_num);
    break;

  case HTTP_URL:
    if (value->string && value->string[0] && value->string[0] != '\n')
      flow->setHTTPurl(value->string);
    break;

  case HTTP_USER_AGENT:
    if (value->string && value->string[0] && value->string[0] != '\n')
      flow->setHTTPuserAgent(value->string);
    break;

  case HTTP_SITE:
    if (value->string && value->string[0] && value->string[0] != '\n')
      flow->setHTTPsite(value->string);
    break;

  case HTTP_RET_CODE:
    flow->setHTTPRetCode(value->string ? atoi(value->string)
			 : value->int_num);
    break;

  case HTTP_METHOD:
    if (value->string && value->string[0] && value->string[0] != '\n')
      flow->setHTTPMethod(
			  ndpi_http_str2method(value->string, strlen(value->string)));
    break;

  case TLS_SERVER_NAME:
    if (value->string && value->string[0] && value->string[0] != '\n')
      flow->setTLSserverName(value->string);
    break;

  case JA4C_HASH:
    if (value->string && value->string[0]) flow->setJA4cHash(value->string);
    break;

  case TCP_FINGERPRINT:
    if (value->string && value->string[0])
      flow->setTCPFingerprint(value->string);
    break;

  case TCP_STATS_SRC_TO_DST:
    flow->setTCPStats(value->int_num, true);
    break;

  case TCP_STATS_DST_TO_SRC:
    flow->setTCPStats(value->int_num, false);
    break;

  case TLS_CIPHER:
    flow->setTLSCipher(value->int_num);
    break;

  case SSL_UNSAFE_CIPHER:
    flow->setTLSUnsafeCipher(value->int_num);
    break;

  case L7_PROTO_RISK:
    /* Keep only the risks known to nDPI (NDPI_MAX_RISK <= 63): the other
     * bits come from the exporter and have no meaning */
    flow->setRisk((ndpi_risk)value->int_num &
                  ((((ndpi_risk)1) << NDPI_MAX_RISK) - 1));
    break;

  case L7_PROTO_RISK_NAME:
    flow->setRiskName(value->string);
    break;

  case FLOW_VERDICT:
    flow->setFlowVerdict(value->int_num);
    break;

  case L7_RISK_INFO:
    if (value->string && value->string[0]) flow->setRiskInfo(value->string);
    break;

  case S7_INFO:
  case PROFINET_INFO:
  case MODBUS_INFO:
    /* Set protocol-specific info, with priority over generic OT info */
    if (value->string && value->string[0]) flow->setOTInfo(value->string);
    break;

  case OT_INFO:
    /* Set OT info, when no protocol-specific data is received for the flow */
    if (value->string && value->string[0] && !flow->getOTInfo())
      flow->setOTInfo(value->string);
    break;

  case FLOW_SOURCE: {
    FlowSource s;

    if ((value->int_num < packet_to_flow) ||
	(value->int_num > collected_sflow))
      s = packet_to_flow; /* Default value */
    else
      s = static_cast<FlowSource>(value->int_num);

    flow->setFlowSource(s);
  } break;

  case BITTORRENT_HASH:
    if (value->string && value->string[0] && value->string[0] != '\n')
      flow->setBittorrentHash(value->string);
    break;

  case NPROBE_IPV4_ADDRESS:
  case NPROBE_IPV6_ADDRESS:
    if (value->string) {
      /* ntop->getTrace()->traceEvent(TRACE_NORMAL, "*** NPROBE_IP (%u): %s", field, value->string); */
      
      Utils::parseIPv4v6Address(value->string, &flow->nprobe_ip);

      if (Utils::isNullAddress(&flow->exporter_device_ip)) {
	memcpy(&flow->exporter_device_ip, &flow->nprobe_ip, sizeof(struct ndpi_in6_addr));

	if (Utils::isNullAddress(&flow->exporter_device_ip))
	  return(false);
      }
    }
    break;

  case UNIQUE_SOURCE_ID:
    flow->unique_source_id = value->int_num;
    break;

  case NPROBE_SOURCE_ID:
    flow->nprobe_source_id = value->int_num;
    break;

  case SRC_FRAGMENTS:
    flow->in_fragments = value->int_num;
    break;

  case DST_FRAGMENTS:
    flow->out_fragments = value->int_num;
    break;

  case SRC_PROC_PID:
    flow->src_process_info.pid = value->int_num;
    break;

  case SRC_FATHER_PROC_PID:
    flow->src_process_info.father_pid = value->int_num;
    break;

  case SRC_PROC_NAME:
    if (value->string && value->string[0]) {
      flow->setParsedProcessInfo();
      replaceString(&flow->src_process_info.process_name, value->string);
    }
    break;

  case SRC_FATHER_PROC_NAME:
    if (value->string && value->string[0]) {
      flow->setParsedProcessInfo();
      replaceString(&flow->src_process_info.father_process_name, value->string);
    }
    break;

  case SRC_PROC_PKG_NAME:
    if (value->string && value->string[0])
      replaceString(&flow->src_process_info.pkg_name, value->string);
    break;

  case SRC_FATHER_PROC_PKG_NAME:
    if (value->string && value->string[0])
      replaceString(&flow->src_process_info.father_pkg_name, value->string);
    break;

  case SRC_PROC_CMDLINE:
    if (value->string && value->string[0])
      replaceString(&flow->src_process_info.cmd_line, value->string);
    break;

  case SRC_PROC_UID:
    flow->src_process_info.uid = value->int_num;
    break;

  case SRC_FATHER_PROC_UID:
    flow->src_process_info.father_uid = value->int_num;
    break;

  case SRC_PROC_USER_NAME:
    if (value->string && value->string[0])
      replaceString(&flow->src_process_info.uid_name, value->string);
    break;

  case SRC_FATHER_PROC_USER_NAME:
    if (value->string && value->string[0])
      replaceString(&flow->src_process_info.father_uid_name, value->string);
    break;

  case SRC_PROC_CONTAINER_ID:
    if (value->string && value->string[0]) {
      flow->setParsedContainerInfo();
      replaceString(&flow->src_container_info.id, value->string);
    }
    break;

  case DST_PROC_PID:
    flow->dst_process_info.pid = value->int_num;
    break;

  case DST_FATHER_PROC_PID:
    flow->dst_process_info.father_pid = value->int_num;
    break;

  case DST_PROC_NAME:
    if (value->string && value->string[0]) {
      flow->setParsedProcessInfo();
      replaceString(&flow->dst_process_info.process_name, value->string);
    }
    break;

  case DST_FATHER_PROC_NAME:
    if (value->string && value->string[0]) {
      flow->setParsedProcessInfo();
      replaceString(&flow->dst_process_info.father_process_name, value->string);
    }
    break;

  case DST_PROC_PKG_NAME:
    if (value->string && value->string[0])
      replaceString(&flow->dst_process_info.pkg_name, value->string);
    break;

  case DST_FATHER_PROC_PKG_NAME:
    if (value->string && value->string[0])
      replaceString(&flow->dst_process_info.father_pkg_name, value->string);
    break;

  case DST_PROC_CMDLINE:
    if (value->string && value->string[0])
      replaceString(&flow->dst_process_info.cmd_line, value->string);
    break;

  case DST_PROC_UID:
    flow->dst_process_info.uid = value->int_num;
    break;

  case DST_FATHER_PROC_UID:
    flow->dst_process_info.father_uid = value->int_num;
    break;

  case DST_PROC_USER_NAME:
    if (value->string && value->string[0])
      replaceString(&flow->dst_process_info.uid_name, value->string);
    break;

  case DST_FATHER_PROC_USER_NAME:
    if (value->string && value->string[0])
      replaceString(&flow->dst_process_info.father_uid_name, value->string);
    break;

  case DST_PROC_CONTAINER_ID:
    if (value->string && value->string[0]) {
      flow->setParsedContainerInfo();
      replaceString(&flow->dst_container_info.id, value->string);
    }
    break;

  case SMTP_RCPT_TO:
    if (value->string && value->string[0]) flow->setSMTPRcptTo(value->string);
    break;

  case SMTP_MAIL_FROM:
    if (value->string && value->string[0])
      flow->setSMTPMailFrom(value->string);
    break;

  case DHCP_CLIENT_NAME:
    if (value->string && value->string[0])
      flow->setDHCPClientName(value->string);
    break;

  case SIP_CALL_ID:
    if (value->string && value->string[0]) flow->setSIPCallId(value->string);
    break;

  case QOE_SRC_TO_DST:
    flow->setQoESrc2Dst(value->int_num);
    break;

  case QOE_DST_TO_SRC:
    flow->setQoEDst2Src(value->int_num);
    break;

  case L7_OS_HINT:
    flow->setOSHint((ndpi_os)value->int_num);
    ;
    break;

  case HR_SRC_TO_DST_BYTES:
    if (value->string && value->string[0])
      flow->setHRSrcToDstBytes(value->string);
    break;

  case HR_DST_TO_SRC_BYTES:
    if (value->string && value->string[0])
      flow->setHRDstToSrcBytes(value->string);
    break;

  default:
    return false;
  }

  return true;
}

/* **************************************************** */

bool ZMQParserInterface::matchPENZeroField(ParsedFlow* const flow,
                                           u_int32_t field,
                                           ParsedValue* value) {
  IpAddress ip_aux; /* used to check empty IPs */

  switch (field) {
    case IN_SRC_MAC:
    case OUT_SRC_MAC: {
      u_int8_t mac[6];
      Utils::parseMac(mac, value->string);
      return (memcmp(flow->src_mac, mac, sizeof(mac)) == 0);
    }

    case IN_DST_MAC:
    case OUT_DST_MAC: {
      u_int8_t mac[6];
      Utils::parseMac(mac, value->string);
      return (memcmp(flow->dst_mac, mac, sizeof(mac)) == 0);
    }

    case SRC_TOS:
      if (value->string)
        return (flow->src_tos == atoi(value->string));
      else
        return (flow->src_tos == value->int_num);

    case DST_TOS:
      if (value->string)
        return (flow->dst_tos == atoi(value->string));
      else
        return (flow->dst_tos == value->int_num);

    case IPV4_SRC_ADDR:
    case IPV6_SRC_ADDR: {
      IpAddress ip;
      if (value->string)
        ip.set((char*)value->string);
      else
        ip.set(ntohl(value->int_num));
      return (flow->src_ip.compare(&ip) == 0);
    }

    case IP_PROTOCOL_VERSION:
      if (value->string)
        return (flow->version == atoi(value->string));
      else
        return (flow->version == value->int_num);

    case IPV4_DST_ADDR:
    case IPV6_DST_ADDR: {
      IpAddress ip;
      if (value->string)
        ip.set((char*)value->string);
      else
        ip.set(ntohl(value->int_num));
      return (flow->dst_ip.compare(&ip) == 0);
    }

    case L4_SRC_PORT:
      if (value->string)
        return (flow->src_port == htons((u_int32_t)atoi(value->string)));
      else
        return (flow->src_port == htons((u_int32_t)value->int_num));

    case L4_DST_PORT:
      if (value->string)
        return (flow->dst_port == htons((u_int32_t)atoi(value->string)));
      else
        return (flow->dst_port == htons((u_int32_t)value->int_num));

    case SRC_VLAN:
    case DST_VLAN:
    case DOT1Q_SRC_VLAN:
    case DOT1Q_DST_VLAN:
      if (value->string)
        return (flow->vlan_id == atoi(value->string));
      else
        return (flow->vlan_id == value->int_num);

    case PROTOCOL:
      if (value->string)
        return (flow->l4_proto == atoi(value->string));
      else
        return (flow->l4_proto == value->int_num);

    case DIRECTION:
      if (value->string)
        return (flow->direction == atoi(value->string));
      else
        return (flow->direction == value->int_num);

    case FLOW_END_REASON:
      if (value->string) {
        if (flow->getEndReason())
          return (!strcmp(value->string, flow->getEndReason()));
      }
      return false;

    case EXPORTER_IPV4_ADDRESS:
    case EXPORTER_IPV6_ADDRESS: {
      struct ndpi_in6_addr exporter_ip;

      if (!Utils::parseIPv4v6Address(value->string, &exporter_ip)) return false;
      return (memcmp(&flow->exporter_device_ip, &exporter_ip, sizeof(exporter_ip)) == 0);
    }

    case INPUT_SNMP:
      if (value->string)
        return (flow->inIndex == (u_int32_t)atoi(value->string));
      else
        return (flow->inIndex == value->int_num);

    case OUTPUT_SNMP:
      if (value->string)
        return (flow->outIndex == (u_int32_t)atoi(value->string));
      else
        return (flow->outIndex == value->int_num);

    case OBSERVATION_POINT_ID:
      if (value->string)
        return (flow->observationPointId == atoi(value->string));
      else
        return (flow->observationPointId == value->int_num);

    case INGRESS_VRFID:
      if (value->string)
        return (flow->vrfId == (u_int)atoi(value->string));
      else
        return (flow->vrfId == value->int_num);

    case SRC_AS:
      if (value->string)
        return (flow->src_as == (u_int32_t)atoi(value->string));
      else
        return (flow->src_as == value->int_num);

    case DST_AS:
      if (value->string)
        return (flow->dst_as == (u_int32_t)atoi(value->string));
      else
        return (flow->dst_as == value->int_num);

    case BGP_NEXT_ADJACENT_ASN:
      if (value->string)
        return (flow->next_adjacent_as == (u_int32_t)atoi(value->string));
      else
        return (flow->next_adjacent_as == value->int_num);

    case BGP_PREV_ADJACENT_ASN:
      if (value->string)
        return (flow->prev_adjacent_as == (u_int32_t)atoi(value->string));
      else
        return (flow->prev_adjacent_as == value->int_num);

    case WLAN_SSID:
      if (value->string) {
        if (flow->getWLANSSID())
          return (!strcmp(value->string, flow->getWLANSSID()));
      }

    case WTP_MAC_ADDRESS: {
      u_int8_t mac[6];
      Utils::parseMac(mac, value->string);
      return (memcmp(flow->getWTPMACAddress(), mac, sizeof(mac)) == 0);
    }

    default:
      ntop->getTrace()->traceEvent(TRACE_INFO,
                                   "Skipping no-PEN flow fieldId %u", field);
      break;
  }

  return false;
}

/* **************************************************** */

bool ZMQParserInterface::matchPENNtopField(ParsedFlow* const flow,
                                           u_int32_t field,
                                           ParsedValue* value) {
  /* Check for backward compatibility to handle cases like field = 123
   * (CLIENT_NW_LATENCY_MS) instead of field = 57595 (NTOP_BASE_ID + 123) */
  if (field < NTOP_BASE_ID) field += NTOP_BASE_ID;

  switch (field) {
    case L7_PROTO: {
      ndpi_proto l7_proto;
      ;

      memset(&l7_proto, 0, sizeof(l7_proto));

      if (value->string) {
        if (!strchr(value->string, '.')) {
          /* Old behaviour, only the app protocol */
          l7_proto.proto.app_protocol = atoi(value->string);
        } else {
          char* proto_dot;
          l7_proto.proto.master_protocol =
              (u_int16_t)strtoll(value->string, &proto_dot, 10);
          l7_proto.proto.app_protocol =
              (u_int16_t)strtoll(proto_dot + 1, NULL, 10);
        }
      } else {
        l7_proto.proto.app_protocol = value->int_num;
      }
      return (flow->l7_proto.proto.app_protocol == l7_proto.proto.app_protocol);
    }

    case L7_PROTO_NAME:
      if (value->string) {
        /* This lookup should be optimized */
        u_int16_t app_protocol =
            ndpi_get_proto_by_name(get_ndpi_struct(), value->string);
        return (flow->l7_proto.proto.app_protocol == app_protocol);
      } else
        return false;

    case L7_INFO:
      if (value->string && flow->getL7Info())
        return (strcmp(flow->getL7Info(), value->string) == 0);
      else
        return false;

    case L7_ERROR_CODE:
      return (flow->getL7ErrorCode() == value->int_num);

    case DNS_QUERY:
      if (value->string && flow->getDNSQuery())
        return (strcmp(flow->getDNSQuery(), value->string) == 0);
      else
        return false;

    case DNS_QUERY_TYPE:
      if (value->string)
        return (flow->getDNSQueryType() == atoi(value->string));
      else
        return (flow->getDNSQueryType() == value->int_num);

    case HTTP_URL:
      if (value->string && flow->getHTTPurl())
        return (strcmp(flow->getHTTPurl(), value->string) == 0);
      else
        return false;

    case HTTP_USER_AGENT:
      if (value->string && flow->getHTTPuserAgent())
        return (strcmp(flow->getHTTPuserAgent(), value->string) == 0);
      else
        return false;

    case HTTP_SITE:
      if (value->string && flow->getHTTPsite())
        return (strcmp(flow->getHTTPsite(), value->string) == 0);
      else
        return false;

    case TLS_SERVER_NAME:
      if (value->string && flow->getTLSserverName())
        return (strcmp(flow->getTLSserverName(), value->string) == 0);
      else
        return false;

    case NPROBE_IPV4_ADDRESS:
    case NPROBE_IPV6_ADDRESS:
      Utils::parseIPv4v6Address(value->string, &flow->nprobe_ip);
      return(Utils::isNullAddress(&flow->nprobe_ip) ? false : true);

    case UNIQUE_SOURCE_ID:
      return (flow->unique_source_id == value->int_num);

    case NPROBE_SOURCE_ID:
      return (flow->nprobe_source_id == value->int_num);

    case SMTP_MAIL_FROM:
      if (value->string && flow->getSMTPMailFrom())
        return (strcmp(flow->getSMTPMailFrom(), value->string) == 0);
      else
        return false;

    case SMTP_RCPT_TO:
      if (value->string && flow->getSMTPRcptTo())
        return (strcmp(flow->getSMTPRcptTo(), value->string) == 0);
      else
        return false;

    default:
      break;
  }

  ntop->getTrace()->traceEvent(
      TRACE_WARNING, "Field %u not supported by flow filtering", field);

  return false;
}

/* **************************************************** */

bool ZMQParserInterface::matchField(ParsedFlow* const flow, const char* key,
                                    ParsedValue* value) {
  u_int32_t pen, key_id;
  bool res;

  if (!getKeyId((char*)key, strlen(key), &pen, &key_id)) {
    ntop->getTrace()->traceEvent(
        TRACE_WARNING, "Field %s not supported by flow filtering", key);
    return false;
  }

  switch (pen) {
    case 0: /* No PEN */
      res = matchPENZeroField(flow, key_id, value);
      break;
    case NTOP_PEN:
      res = matchPENNtopField(flow, key_id, value);
      break;
    case UNKNOWN_PEN:
    default:
      ntop->getTrace()->traceEvent(
          TRACE_WARNING, "Field %s not supported by flow filtering", key);
      res = false;
      break;
  }

  return res;
}

/* **************************************************** */

bool ZMQParserInterface::parseNProbeAgentField(ParsedFlow* const flow,
                                               const char* key,
                                               ParsedValue* value,
                                               json_object* const jvalue) {
  bool ret = false;
  json_object* obj;
  const size_t key_len = strlen(key);

  if (!strncmp(key, "timestamp", 9)) {
    u_int32_t seconds, nanoseconds /* nanoseconds not currently used */;
    if (sscanf(value->string, "%u.%u", &seconds, &nanoseconds) == 2) {
      flow->first_switched = flow->last_switched = seconds;
      ret = true;
    }
  } else if (!strncmp(key, "IPV4_LOCAL_ADDR", 15) ||
             !strncmp(key, "IPV6_LOCAL_ADDR", 15)) {
    flow->src_ip.set(
        value->string); /* FIX: do not always assume Local == Client */
    ret = true;
  } else if (!strncmp(key, "IPV4_REMOTE_ADDR", 16) ||
             !strncmp(key, "IPV6_REMOTE_ADDR", 16)) {
    flow->dst_ip.set(
        value->string); /* FIX: do not always assume Remote == Server */
    ret = true;
  } else if (!strncmp(key, "L4_LOCAL_PORT", 13)) {
    flow->src_port = htons((u_int32_t)value->int_num);
    ret = true;
  } else if (!strncmp(key, "L4_REMOTE_PORT", 14)) {
    flow->dst_port = htons((u_int32_t)value->int_num);
    ret = true;
  } else if (!strncmp(key, "INTERFACE_NAME", 7) && key_len == 14) {
    replaceString(&flow->ifname, json_object_get_string(jvalue));
    ret = true;
  } else if (key_len >= 14 &&
             !strncmp(&key[key_len - 14], "FATHER_PROCESS", 14)) {
    if (json_object_object_get_ex(jvalue, "PID", &obj))
      flow->src_process_info.father_pid = (u_int32_t)json_object_get_int64(obj);
    if (json_object_object_get_ex(jvalue, "UID", &obj))
      flow->src_process_info.father_uid = (u_int32_t)json_object_get_int64(obj);
    if (json_object_object_get_ex(jvalue, "UID_NAME", &obj))
      replaceString(&flow->src_process_info.father_uid_name,
                    json_object_get_string(obj));
    if (json_object_object_get_ex(jvalue, "GID", &obj))
      flow->src_process_info.father_gid = (u_int32_t)json_object_get_int64(obj);
    if (json_object_object_get_ex(jvalue, "VM_SIZE", &obj))
      flow->src_process_info.actual_memory =
          (u_int32_t)json_object_get_int64(obj);
    if (json_object_object_get_ex(jvalue, "VM_PEAK", &obj))
      flow->src_process_info.peak_memory =
          (u_int32_t)json_object_get_int64(obj);
    if (json_object_object_get_ex(jvalue, "PROCESS_PATH", &obj))
      replaceString(&flow->src_process_info.father_process_name,
                    json_object_get_string(obj));
    if (!flow->process_info_set) flow->process_info_set = true;
    ret = true;

    // ntop->getTrace()->traceEvent(TRACE_NORMAL, "Father Process [pid: %u][uid:
    // %u][gid: %u][path: %s]",
    //					 flow->src_process_info.father_pid,
    // flow->src_process_info.father_uid,
    // flow->src_process_info.father_gid,
    //				 flow->src_process_info.father_process_name);
  } else if (key_len >= 7 &&
             !strncmp(&key[key_len - 7], "PROCESS", 7)) {
    if (json_object_object_get_ex(jvalue, "PID", &obj))
      flow->src_process_info.pid = (u_int32_t)json_object_get_int64(obj);
    if (json_object_object_get_ex(jvalue, "UID", &obj))
      flow->src_process_info.uid = (u_int32_t)json_object_get_int64(obj);
    if (json_object_object_get_ex(jvalue, "UID_NAME", &obj))
      replaceString(&flow->src_process_info.uid_name,
                    json_object_get_string(obj));
    if (json_object_object_get_ex(jvalue, "GID", &obj))
      flow->src_process_info.gid = (u_int32_t)json_object_get_int64(obj);
    if (json_object_object_get_ex(jvalue, "VM_SIZE", &obj))
      flow->src_process_info.actual_memory =
          (u_int32_t)json_object_get_int64(obj);
    if (json_object_object_get_ex(jvalue, "VM_PEAK", &obj))
      flow->src_process_info.peak_memory =
          (u_int32_t)json_object_get_int64(obj);
    if (json_object_object_get_ex(jvalue, "PROCESS_PATH", &obj))
      replaceString(&flow->src_process_info.process_name,
                    json_object_get_string(obj));
    if (!flow->process_info_set) flow->process_info_set = true;
    ret = true;

    // ntop->getTrace()->traceEvent(TRACE_NORMAL, "Process [pid: %u][uid:
    // %u][gid: %u][size/peak vm: %u/%u][path: %s]",
    //				 flow->src_process_info.pid,
    // flow->src_process_info.uid, flow->src_process_info.gid,
    // flow->src_process_info.actual_memory, flow->src_process_info.peak_memory,
    // flow->src_process_info.process_name);
  } else if (key_len >= 9 &&
             !strncmp(&key[key_len - 9], "CONTAINER", 9)) {
    if ((ret = parseContainerInfo(jvalue, &flow->src_container_info)))
      flow->container_info_set = true;
  } else if (!strncmp(key, "TCP", 3) && key_len == 3) {
    if (json_object_object_get_ex(jvalue, "CONN_STATE", &obj))
      flow->src_tcp_info.conn_state =
          Utils::tcpStateStr2State(json_object_get_string(obj));

    if (json_object_object_get_ex(jvalue, "SEGS_IN", &obj))
      flow->src_tcp_info.in_segs = (u_int32_t)json_object_get_int64(obj);
    if (json_object_object_get_ex(jvalue, "SEGS_OUT", &obj))
      flow->src_tcp_info.out_segs = (u_int32_t)json_object_get_int64(obj);
    if (json_object_object_get_ex(jvalue, "UNACK_SEGMENTS", &obj))
      flow->src_tcp_info.unacked_segs = (u_int32_t)json_object_get_int64(obj);
    if (json_object_object_get_ex(jvalue, "RETRAN_PKTS", &obj))
      flow->src_tcp_info.retx_pkts = (u_int32_t)json_object_get_int64(obj);
    if (json_object_object_get_ex(jvalue, "LOST_PKTS", &obj))
      flow->src_tcp_info.lost_pkts = (u_int32_t)json_object_get_int64(obj);

    if (json_object_object_get_ex(jvalue, "RTT", &obj))
      flow->src_tcp_info.rtt = json_object_get_double(obj);
    if (json_object_object_get_ex(jvalue, "RTT_VARIANCE", &obj))
      flow->src_tcp_info.rtt_var = json_object_get_double(obj);

    if (json_object_object_get_ex(jvalue, "BYTES_RCVD", &obj))
      flow->out_bytes = flow->src_tcp_info.rcvd_bytes =
          (u_int64_t)json_object_get_int64(obj);

    if (json_object_object_get_ex(jvalue, "BYTES_ACKED", &obj))
      flow->in_bytes = flow->src_tcp_info.sent_bytes =
          (u_int64_t)json_object_get_int64(obj);

    if (!flow->tcp_info_set) flow->tcp_info_set = true;
    flow->absolute_packet_octet_counters = true;
    ret = true;

    // ntop->getTrace()->traceEvent(TRACE_NORMAL, "TCP INFO [conn state:
    // %s][rcvd_bytes: %u][retx_pkts: %u][lost_pkts: %u]"
    //				 "[in_segs: %u][out_segs: %u][unacked_segs: %u]"
    //				 "[rtt: %f][rtt_var: %f]",
    //				 Utils::tcpState2StateStr(flow->src_tcp_info.conn_state),
    //				 flow->src_tcp_info.rcvd_bytes,
    //				 flow->src_tcp_info.retx_pkts,
    //				 flow->src_tcp_info.lost_pkts,
    //				 flow->src_tcp_info.in_segs,
    //				 flow->src_tcp_info.out_segs,
    //				 flow->src_tcp_info.unacked_segs,
    //				 flow->src_tcp_info.rtt,
    //				 flow->src_tcp_info.rtt_var);
  } else if (key_len == 14 &&
             (!strncmp(key, "TCP_EVENT_TYPE", 14) ||
              !strncmp(key, "UDP_EVENT_TYPE", 14))) {
    flow->event_type = Utils::eBPFEventStr2Event(value->string);

    // ntop->getTrace()->traceEvent(TRACE_NORMAL, "Event Type [type: %s]",
    // Utils::eBPFEvent2EventStr(flow->event_type));
  }

  return ret;
}

/* **************************************************** */

/*
  Whether a collected flow has been exported with the server as source (1),
  with the client as source (0), or nothing can be told (-1), by the default
  ports of the detected protocol: the server is the peer using a default port
  of the protocol, when the other one does not (e.g. a DNS reply whose request
  has not been seen, exported as 8.8.8.8:53 -> client:56696). Same rule as
  Flow::getDirectionByProtocol() for the flows of the packet interfaces:
  UDP only when the protocol has been detected with DPI. Nothing can be told
  when both or no ports are default ports (e.g. DNS 53 <-> 53).
*/
static int isServerFirstByDefaultPort(
    struct ndpi_detection_module_struct* ndpi_struct, ParsedFlow* flow) {
  u_int16_t protos[2] = {flow->l7_proto.proto.master_protocol,
                         flow->l7_proto.proto.app_protocol};
  bool tcp = (flow->l4_proto == IPPROTO_TCP);

  if ((!tcp) && (flow->getConfidence() != NDPI_CONFIDENCE_DPI)) return (-1);

  for (int i = 0; i < 2; i++) {
    bool src_default = Utils::isDefaultPort(ndpi_struct, protos[i],
                                            ntohs(flow->src_port), tcp);
    bool dst_default = Utils::isDefaultPort(ndpi_struct, protos[i],
                                            ntohs(flow->dst_port), tcp);

    if (src_default != dst_default) return (src_default ? 1 : 0);
  }

  return (-1);
}

/* **************************************************** */

/*
  Whether the client and the server of a UDP protocol are decided by the
  payload on the packet interfaces (requests and replies, see
  Flow::getDirectionByPayload()) rather than by its detection: the exported
  records carry no payload, so the first packet tells nothing about them
  (e.g. a DHCP reply to unicast, whose request has been sent to broadcast).
*/
static bool isDirectionByPayloadProtocol(ParsedFlow* flow) {
  switch (ndpi_get_lower_proto(flow->l7_proto.proto)) {
    case NDPI_PROTOCOL_DNS:
    case NDPI_PROTOCOL_NTP:
    case NDPI_PROTOCOL_DHCP:
    case NDPI_PROTOCOL_DHCPV6:
    case NDPI_PROTOCOL_SNMP:
      return (true);

    default:
      return (false);
  }
}

/* **************************************************** */

/*
  Whether a collected TCP flow has been exported with the server as source (1),
  with the client as source (0), or nothing can be told (-1), by the TCP flags
  sent by each peer (in OR): the peer that sent a SYN and never an ACK has
  only sent the SYN of the three-way handshake, so it is the client. A SYN
  with an ACK cannot be told apart from a SYN followed by other packets (e.g.
  a client whose packets in the other direction have not been seen) or from
  a SYN-ACK (e.g. a server whose client SYN has not been seen).
*/
static int isTCPServerFirstByFlags(ParsedFlow* flow) {
  u_int8_t src_flags = flow->tcp.client_tcp_flags,
           dst_flags = flow->tcp.server_tcp_flags;
  bool src_syn_only = ((src_flags & (TH_SYN | TH_ACK)) == TH_SYN),
       dst_syn_only = ((dst_flags & (TH_SYN | TH_ACK)) == TH_SYN);

  if (src_syn_only != dst_syn_only) return (dst_syn_only ? 1 : 0);

  return (-1);
}

/* **************************************************** */

/*
  Whether a collected record carries one direction only: the NetFlow/IPFIX and
  sFlow records exported with no reverse traffic (e.g. NetFlow v9, one record
  per direction). The order of their peers tells nothing about the client and
  the server: the exporter copies it from the packets, and the record of each
  direction of a connection may come first (e.g. a DNS reply before its
  request).
*/
static bool isOneWayCollectedRecord(ParsedFlow* flow) {
  FlowSource source = flow->getFlowSource();

  return (((source == collected_netflow_ipfix) ||
           (source == collected_sflow)) &&
          (flow->out_bytes == 0) && (flow->out_pkts == 0));
}

/* **************************************************** */

/*
  Whether a collected record has been exported with the server as source (1),
  with the client as source (0), or nothing can be told (-1, same ports), by
  the order of the ports: the server is the peer using the lower port. Both
  the records of a connection get the same client and server, whatever their
  order of arrival.
*/
static int isServerFirstByLowerPort(ParsedFlow* flow) {
  u_int16_t src_port = ntohs(flow->src_port), dst_port = ntohs(flow->dst_port);

  if (src_port == dst_port) return (-1);

  return ((src_port < dst_port) ? 1 : 0);
}

/* **************************************************** */

bool ZMQParserInterface::preprocessFlow(ParsedFlow* flow) {
  bool invalid_flow = false;
  bool rc = false;

  if (flow->vlan_id && ntop->getPrefs()->do_ignore_vlans()) flow->vlan_id = 0;

  /*
    Some flow exporters write in host ports the ICMP type/code.
    hence we need to make sure such fields are zeroed in order
    to avoid odd values in the web GUI
  */
  if ((flow->l4_proto == IPPROTO_ICMP) || (flow->l4_proto == IPPROTO_ICMPV6))
    flow->src_port = flow->dst_port = 0;

  /* Handle zero IPv4/IPv6 discrepancies */
  if (!flow->hasParsedeBPF()) {
    if (flow->src_ip.getVersion() != flow->dst_ip.getVersion()) {
      if (flow->dst_ip.isIPv4() && flow->src_ip.isIPv6() &&
          flow->src_ip.isEmpty())
        flow->src_ip.setVersion(4);
      else if (flow->src_ip.isIPv4() && flow->dst_ip.isIPv6() &&
               flow->dst_ip.isEmpty())
        flow->dst_ip.setVersion(4);
      else if (flow->dst_ip.isIPv6() && flow->src_ip.isIPv4() &&
               flow->src_ip.isEmpty())
        flow->src_ip.setVersion(6);
      else if (flow->src_ip.isIPv6() && flow->dst_ip.isIPv4() &&
               flow->dst_ip.isEmpty())
        flow->dst_ip.setVersion(6);
      else {
        static std::atomic<time_t> last_trace(0);
        char buf_src[64], buf_dst[64];
        invalid_flow = true;

        if (canTraceContentWarning(&last_trace))
          ntop->getTrace()->traceEvent(
              TRACE_WARNING,
              "IP version mismatch: client: %s (%d) server: %s (%d) - flow "
              "will be ignored",
              flow->src_ip.print(buf_src, sizeof(buf_src)),
              flow->src_ip.getVersion(),
              flow->dst_ip.print(buf_dst, sizeof(buf_dst)),
              flow->dst_ip.getVersion());
      }
    }
  }

  if (!invalid_flow) {
    if (flow->hasParsedeBPF()) {
      /* Direction already reliable when the event is an accept or a connect.
         Heuristic is only used in the other cases. */
#if 0
      /* Disabled as Flow::setParsedeBPFInfo() now supports directions */
      if(flow->event_type != ebpf_event_type_tcp_accept
	 && flow->event_type != ebpf_event_type_tcp_connect
	 && ntohs(flow->src_port) < ntohs(flow->dst_port))
	flow->swap();
#endif
    } else {
      /* NOTE: same rules as the flows of the packet interfaces (see
       * Flow::checkDirection()), as far as the exported fields allow */

      if (flow->src_ip.isBroadMulticastAddress() ||
          flow->dst_ip.isBroadMulticastAddress())
        ; /* Ignore non-unicast IP addresses */
      else {
        u_int16_t cli_port = ntohs(flow->src_port),
                  srv_port = ntohs(flow->dst_port);
        int server_first = -1;
        bool decided = false /* By reliable evidence, see below */,
             by_lower_port = false /* Guessed by the lower port */;

        if (isOneWayCollectedRecord(flow) &&
            ((flow->l4_proto == IPPROTO_TCP) ||
             (flow->l4_proto == IPPROTO_UDP))) {
          /* One-way NetFlow/IPFIX and sFlow records: no payload, no reverse
           * traffic, the TCP flags of one direction only and a protocol (and
           * confidence) guessed by the exporter. A SYN with no ACK still tells
           * the client; otherwise the server is guessed by the lower port.
           * Neither the default ports of the protocol (guessed by the ports
           * themselves) nor the TCP rule below (a SYN from the source, also
           * sent by the server in its SYN-ACK) apply. Same ports: kept as
           * exported */
          if (flow->l4_proto == IPPROTO_TCP)
            server_first = isTCPServerFirstByFlags(flow);

          decided = (server_first >= 0);

          if (server_first < 0) {
            server_first = isServerFirstByLowerPort(flow);
            by_lower_port = (server_first >= 0);
          }

          if (server_first < 0) server_first = 0;
        } else if (flow->l4_proto == IPPROTO_TCP) {
          /* The handshake, then the default ports of the protocol */
          server_first = isTCPServerFirstByFlags(flow);

          if (server_first < 0)
            server_first = isServerFirstByDefaultPort(get_ndpi_struct(), flow);

          decided = (server_first >= 0);

          if (server_first < 0) {
            /*
              The server uses the lower port. Don't swap if the client has
              sent a SYN. Unfortunately as TCP flags are in OR we cannot see
              if this is a initiator or a responder so better to be
              conservative rather than swapping wrongly

              See also https://github.com/ntop/ntopng/issues/1978
            */
            server_first =
                ((cli_port < srv_port) &&
                 ((flow->tcp.client_tcp_flags & TH_SYN) != TH_SYN))
                    ? 1
                    : 0;
          }
        } else if (flow->l4_proto == IPPROTO_UDP) {
          /* The swap by the ports might be wrong, in particular for probing
           * attempts: only the default ports of the protocol detected with
           * DPI */
          server_first = isServerFirstByDefaultPort(get_ndpi_struct(), flow);
          /* As on the packet interfaces (see Flow::getDirectionByProtocol()):
           * final when the protocol is detected by DPI, also when the default
           * ports tell nothing (the client is the sender of the first packet,
           * as exported), but for the protocols decided there by the payload:
           * kept as exported, not final (see Flow::isDHCPServerClient()) */
          decided = (flow->getConfidence() == NDPI_CONFIDENCE_DPI) &&
                    ((server_first >= 0) || !isDirectionByPayloadProtocol(flow));
        } else
          server_first = (cli_port < srv_port) ? 1 : 0;

        if (server_first == 1) flow->swap();

        /* Decided by the handshake, by the default ports or (UDP) by DPI,
         * otherwise guessed by the port order or kept as exported: see
         * Flow::setCollectedDirection(). A reversed record is not swapped
         * when the flow swap heuristic is disabled */
        flow->setDirection(decided, (server_first == 1) && !flow->isSwapped(),
                           by_lower_port);
      }
    }

    if (flow->pkt_sampling_rate == 0) flow->pkt_sampling_rate = 1;

    if (Utils::isNullAddress(&flow->nprobe_ip))
      memcpy(&flow->nprobe_ip, &flow->exporter_device_ip, sizeof(struct ndpi_in6_addr));

    if (flow->unique_source_id == 0) {
      if (flow->nprobe_source_id) /* use nProbe ID */
        flow->unique_source_id = flow->nprobe_source_id;
      else /* Last resort: use exporter and nProbe IPs */
        flow->unique_source_id = getExporterUniqueSourceID(&flow->exporter_device_ip, &flow->nprobe_ip);
    }

    if (flow->nprobe_source_id == 0)
      flow->nprobe_source_id = flow->unique_source_id;

#ifdef NTOPNG_PRO
    if (flow_devices_stats->isProbeSupported(flow->nprobe_source_id))
#endif
    {
      /* Process Flow */
      INTERFACE_PROFILING_SECTION_ENTER("processFlow", 30);

      rc = processFlow(flow);

      INTERFACE_PROFILING_SECTION_EXIT(30);
    }
  }

  if (!rc) recvStats.num_dropped_flows++;

  return rc;
}

/* **************************************************** */

/*
  Untrusted input: the strings and the additional fields of a record are kept
  in memory until the flow is purged, and the limit on the number of flows
  bounds the memory only as long as a flow has a bounded size. Every record
  has a budget of MAX_ZMQ_FLOW_RECORD_LEN bytes of keys and values: returns
  false for the items that exceed it, that the caller has to skip.
*/
static bool accountFlowRecordItem(u_int32_t* record_len, u_int32_t item_len) {
  /* The values are kept with the flow, that merges the fields of all its
     records: also limit each of them */
  if ((item_len > MAX_ZMQ_FLOW_FIELD_LEN) ||
      (item_len > (MAX_ZMQ_FLOW_RECORD_LEN - *record_len))) {
    static bool warning_shown = false;

    if (!warning_shown) {
      ntop->getTrace()->traceEvent(TRACE_WARNING,
                                   "Flow record longer than %u bytes or "
                                   "field longer than %u bytes: discarded",
                                   MAX_ZMQ_FLOW_RECORD_LEN,
                                   MAX_ZMQ_FLOW_FIELD_LEN);
      warning_shown = true;
    }

    return (false);
  }

  *record_len += item_len;

  return (true);
}

/* **************************************************** */

int ZMQParserInterface::parseSingleJSONFlow(json_object* o) {
  ParsedFlow flow;
  struct json_object_iterator it, itEnd;
  int ret = 0;
  u_int32_t record_len = 0;

  /* A flow must be a JSON object: anything else (e.g. an array element
     that is a number or a string) cannot be iterated with json_object_iter_* */
  if (!json_object_is_type(o, json_type_object)) return -1;

  it = json_object_iter_begin(o);
  itEnd = json_object_iter_end(o);

  flow.direction = UNKNOWN_FLOW_DIRECTION;

  /* Iterate through all key-value pairs in the JSON flow object */
  while (!json_object_iter_equal(&it, &itEnd)) {
    const char* key = json_object_iter_peek_name(&it);
    json_object* jvalue = json_object_iter_peek_value(&it);
    json_object* additional_o = NULL;
    enum json_type type = json_object_get_type(jvalue);
    ParsedValue value = {0};
    u_int32_t item_len = strlen(key);
    const char* jstr;

    /* Untrusted input: see accountFlowRecordItem() */
    switch (type) {
      case json_type_string:
        item_len += json_object_get_string_len(jvalue);
        break;
      case json_type_object:
      case json_type_array:
        if ((jstr = json_object_to_json_string(jvalue)) != NULL)
          item_len += strlen(jstr);
        break;
      default:
        item_len += sizeof(u_int64_t);
        break;
    }

    if (!accountFlowRecordItem(&record_len, item_len)) {
      json_object_iter_next(&it);
      continue;
    }

    /* Extract the value based on its JSON type */
    switch (type) {
      case json_type_int:
        value.int_num = json_object_get_int64(jvalue);
        value.double_num = value.int_num;
        break;
      case json_type_double:
        value.double_num = json_object_get_double(jvalue);
        break;
      case json_type_boolean:
        value.boolean = json_object_get_boolean(jvalue);
        break;
      case json_type_string:
        value.string = json_object_get_string(jvalue);
        /* Special case: "json" key contains embedded JSON with additional
         * fields */
        if (strcmp(key, "json") == 0)
          additional_o = json_tokener_parse(value.string);
        break;
      case json_type_object:
        /* Complex objects are handled by parseNProbeAgentField or stored as
         * additional fields */
        break;
      case json_type_array:
        /* Arrays are handled by parseNProbeAgentField or stored as additional
         * fields */
        break;
      default: {
        static std::atomic<time_t> last_trace(0);

        if (canTraceContentWarning(&last_trace))
          ntop->getTrace()->traceEvent(
              TRACE_WARNING, "JSON type %u not supported [key: %s]\n", type,
              key);
        break;
      }
    }

    if ((key != NULL) && (jvalue != NULL)) {
      u_int32_t pen, key_id;
      bool res;

      /*
       * Convert field name/number to PEN and field ID
       * - "123"       -> pen = 0     key_id = 123
       * - "35632.100" -> pen = 35632 key_id = 100
       * - Non-numeric string -> looked up in the labels map
       * - Unknown key -> pen = UNKNOWN_PEN (-1) key_id = UNKNOWN_FLOW_ELEMENT
       * (-1)
       */
      getKeyId((char*)key, strlen(key), &pen, &key_id);

      /*
       * Try to parse the field based on its PEN
       * parsePENZeroField/parsePENNtopField return
       * res = true if field was recognized and value was stored in flow
       * res = false if field ID not recognized
       */
      switch (pen) {
        case 0: /* No PEN (standard fields) */
          res = parsePENZeroField(&flow, key_id, &value);
          if (res) break; /* Successfully parsed */
                          /*
                           * Fall through for backward compatibility:
                           * Some fields may have been exported without PEN but are actually
                           * ntop proprietary fields, so attempt to parse as NTOP_PEN.
                           */
        case NTOP_PEN:
          res = parsePENNtopField(&flow, key_id, &value);
          break;
        case UNKNOWN_PEN:
        default:
          res = false;
          break;
      }

      /* If the field was not handled by PEN, try alternative parsing */
      if (!res) {
        switch (key_id) {
          case 0:
            /* Handle embedded "json" object containing additional fields
             * (skip it unless it is actually a JSON object) */
            if ((additional_o != NULL) &&
                json_object_is_type(additional_o, json_type_object)) {
              struct json_object_iterator additional_it =
                  json_object_iter_begin(additional_o);
              struct json_object_iterator additional_itEnd =
                  json_object_iter_end(additional_o);

              while (
                  !json_object_iter_equal(&additional_it, &additional_itEnd)) {
                const char* additional_key =
                    json_object_iter_peek_name(&additional_it);
                json_object* additional_v =
                    json_object_iter_peek_value(&additional_it);
                const char* additional_value =
                    json_object_get_string(additional_v);

                if ((additional_key != NULL) && (additional_value != NULL)) {
                  flow.addAdditionalField(
                      additional_key, json_object_new_string(additional_value));
                }
                json_object_iter_next(&additional_it);
              }
            }
            break;
          case UNKNOWN_FLOW_ELEMENT:
            /* Attempt to parse as nProbe Agent/eBPF field (uses string key
             * matching) */
            if (parseNProbeAgentField(&flow, key, &value, jvalue)) {
              /* Mark flow as having eBPF data for special handling */
              if (!flow.hasParsedeBPF()) {
                flow.setParsedeBPF();
                flow.absolute_packet_octet_counters = true;
              }
              break;
            }
            /* fallthrough - field not recognized, store as additional */
          default:
#ifdef NTOPNG_PRO
            /* Check if this is a custom application field */
            if (custom_app_maps ||
                (custom_app_maps = new (std::nothrow) CustomAppMaps()))
              custom_app_maps->checkCustomApp(pen, key_id, &value, &flow);
#endif
            ntop->getTrace()->traceEvent(
                TRACE_DEBUG, "Not handled ZMQ field %u/%s", key_id, key);
            /* Store unrecognized fields as additional fields for potential
             * later use */
            flow.addAdditionalField(key, json_object_get(jvalue));
            break;
        } /* switch */
      }

      /* Free the parsed embedded JSON object if any */
      if (additional_o) json_object_put(additional_o);
    } /* if */

    /* Move to the next element */
    json_object_iter_next(&it);
  } /* while json_object_iter_equal */

  if (preprocessFlow(&flow)) ret = 1;

  return ret;
}

/* **************************************************** */

int ZMQParserInterface::parseSingleTLVFlow(ndpi_deserializer* deserializer,
                                           u_int32_t record_id) {
  ndpi_deserialized_item item;
  ParsedFlow flow;
  int ret = 0, rc, item_rc;
  bool recordFound = false;
  u_int32_t record_len = 0;

  /* Reset data */
  flow.direction = UNKNOWN_FLOW_DIRECTION;

  INTERFACE_PROFILING_SECTION_ENTER("Decode TLV", 9);

  // ntop->getTrace()->traceEvent(TRACE_NORMAL, "Processing TLV record");
  /* One pass for each item, key and value (the get_item_type/key/value/next
     calls of nDPI decode the types and sizes of the item again each time) */
  while ((item_rc = ndpi_deserialize_get_item(deserializer, &item)) != -1) {
    ParsedValue value = {0};
    u_int32_t pen = 0, key_id = 0;
    ndpi_string key = {0}, vs = {0};
    char key_str[64];
    u_int8_t vbkp = 0;
    bool key_is_string = false, value_is_string = false;

    /* Untrusted input: a truncated item (e.g. a string whose length goes past
       the end of the message): drop the rest of the message */
    if (item_rc < 0) {
      ntop->getTrace()->traceEvent(TRACE_WARNING,
                                   "Invalid TLV item (record #%u)", record_id);
      ret = -1;
      goto error;
    }

    // ntop->getTrace()->traceEvent(TRACE_NORMAL, "TLV key type = %u value type
    // = %u", item.key_type, item.value_type);

    if (item.value_type == ndpi_serialization_end_of_record) {
      /* Untrusted input: the type byte may announce a key that is not in
         the message, in which case nDPI does not move past the item.
         Returning 0 would make parseTLVFlows() loop on it forever */
      if (ndpi_deserialize_next_item(deserializer, &item) < 0) {
        ntop->getTrace()->traceEvent(TRACE_WARNING,
                                     "Invalid TLV item (record #%u)", record_id);
        ret = -1;
        goto error;
      }
      goto end_of_record;
    }

    recordFound = true;

    switch (item.key_type) {
      case ndpi_serialization_uint32:
        key_id = item.key_id;
        break;
      case ndpi_serialization_string:
        key = item.key_str;
        key_is_string = true;
        break;
      default:
        ntop->getTrace()->traceEvent(TRACE_WARNING,
                                     "Unsupported TLV key type %u (record "
                                     "#%u): please update both ntopng and "
                                     "nprobe to the same version",
                                     item.key_type, record_id);
        ret = -1;
        goto error;
    }

    switch (item.value_type) {
      case ndpi_serialization_uint32:
        value.double_num = value.int_num = item.value.uint32_value;
        break;

      case ndpi_serialization_uint64:
        value.double_num = value.int_num = item.value.uint64_value;
        break;

      case ndpi_serialization_int32:
        value.double_num = value.int_num = item.value.int32_value;
        break;

      case ndpi_serialization_int64:
        value.double_num = value.int_num = item.value.int64_value;
        break;

      case ndpi_serialization_float:
        value.double_num = item.value.float_value;
        break;

      case ndpi_serialization_string:
        vs = item.value.string_value;
        value.string = vs.str;
        value_is_string = true;
        break;

      default:
        ntop->getTrace()->traceEvent(TRACE_WARNING, "Unsupported TLV type %u\n",
                                     item.value_type);
        ret = -1;
        goto error;
    }

    /* Untrusted input: strings are NUL-terminated in place below, a string
       that nDPI could not bound (str = NULL) drops the rest of the message */
    if ((key_is_string && (key.str == NULL)) ||
        (value_is_string && (vs.str == NULL))) {
      ntop->getTrace()->traceEvent(TRACE_WARNING,
                                   "Invalid TLV item (record #%u)", record_id);
      ret = -1;
      goto error;
    }

    /* Untrusted input: see accountFlowRecordItem() */
    if (!accountFlowRecordItem(
            &record_len,
            (key_is_string ? key.str_len : sizeof(u_int32_t)) +
                (value_is_string ? vs.str_len : sizeof(u_int64_t))))
      goto next_item;

    if (key_is_string) {
      u_int8_t kbkp = key.str[key.str_len];
      key.str[key.str_len] = '\0';
      getKeyId(key.str, key.str_len, &pen, &key_id);
      key.str[key.str_len] = kbkp;
    }

    if (value_is_string) {
      /* Adding '\0' to the end of the string, backing up the character */
      vbkp = vs.str[vs.str_len];
      vs.str[vs.str_len] = '\0';
    }

    switch (pen) {
      case 0: /* No PEN */
        rc = parsePENZeroField(&flow, key_id, &value);
        if (rc) break;
        /* Dont'break when rc == false for backward compatibility: attempt to
         * parse Zero-PEN as Ntop-PEN */
      case NTOP_PEN:
        rc = parsePENNtopField(&flow, key_id, &value);
        break;
      case UNKNOWN_PEN:
      default:
        rc = false;
        break;
    }

#if 0
    if(ntop->getTrace()->get_trace_level() >= TRACE_LEVEL_DEBUG) {
      switch(item.value_type) {
      case ndpi_serialization_uint32:
      case ndpi_serialization_uint64:
      case ndpi_serialization_int32:
      case ndpi_serialization_int64:
        ntop->getTrace()->traceEvent(TRACE_NORMAL, "Key: %s Key-ID: %u PEN: %u Value: %lld", key_str, key_id, pen, value.int_num);
        break;
      case ndpi_serialization_float:
        ntop->getTrace()->traceEvent(TRACE_NORMAL, "Key: %s Key-ID: %u PEN: %u Value: %.3f", key_str, key_id, pen, value.double_num);
        break;
      case ndpi_serialization_string:
        ntop->getTrace()->traceEvent(TRACE_NORMAL, "Key: %s Key-ID: %u PEN: %u Value: %s", key_str, key_id, pen, value.string);
        break;
      default:
        ntop->getTrace()->traceEvent(TRACE_NORMAL, "Key: %s Key-ID: %u PEN: %u Value: -", key_str, key_id, pen);
        break;
      }
    }
#endif

    if (!rc) { /* Not handled */
      if (key_is_string) {
        u_int8_t kbkp = key.str[key.str_len];
        key.str[key.str_len] = '\0';
        snprintf(key_str, sizeof(key_str), "%s", key.str);
        key.str[key.str_len] = kbkp;
      } else if (pen) {
        snprintf(key_str, sizeof(key_str), "%u.%u", pen, key_id);
      } else {
        snprintf(key_str, sizeof(key_str), "%u", key_id);
      }

      switch (key_id) {
        case 0:  // json additional object added by Flow::serialize()
          if (strcmp(key_str, "json") == 0 && value_is_string) {
            json_object* additional_o = json_tokener_parse(vs.str);

            /* Only iterate it if it is actually a JSON object */
            if ((additional_o != NULL) &&
                json_object_is_type(additional_o, json_type_object)) {
              struct json_object_iterator additional_it =
                  json_object_iter_begin(additional_o);
              struct json_object_iterator additional_itEnd =
                  json_object_iter_end(additional_o);

              while (
                  !json_object_iter_equal(&additional_it, &additional_itEnd)) {
                const char* additional_key =
                    json_object_iter_peek_name(&additional_it);
                json_object* additional_v =
                    json_object_iter_peek_value(&additional_it);
                const char* additional_value =
                    json_object_get_string(additional_v);

                if ((additional_key != NULL) && (additional_value != NULL)) {
                  // ntop->getTrace()->traceEvent(TRACE_NORMAL, "Additional
                  // field: %s", additional_key);
                  flow.addAdditionalField(
                      additional_key, json_object_new_string(additional_value));
                }

                json_object_iter_next(&additional_it);
              }
            }

            if (additional_o) json_object_put(additional_o);
          }
          break;
        case UNKNOWN_FLOW_ELEMENT:
#if 0  // TODO
	/* Attempt to parse it as an nProbe mini field */
	if(parseNProbeAgentField(&flow, key_str, &value)) {
	  if(!flow.hasParsedeBPF()) {
	    flow->setParsedeBPF();
	    flow.absolute_packet_octet_counters = true;
	  }
	  break;
	}
#endif
        default:
#ifdef NTOPNG_PRO
          if (custom_app_maps ||
              (custom_app_maps = new (std::nothrow) CustomAppMaps()))
            custom_app_maps->checkCustomApp(pen, key_id, &value, &flow);
#endif

          ntop->getTrace()->traceEvent(
              TRACE_DEBUG, "Not handled ZMQ field %u.%u", pen, key_id);
          // ntop->getTrace()->traceEvent(TRACE_NORMAL, "Additional field: %s
          // (Key-ID: %u PEN: %u)", key_str, key_id, pen);

          flow.addAdditionalField(deserializer);

          break;
      } /* switch */
    }

    /* Restoring backed up character at the end of the string in place of '\0'
     */
    if (value_is_string) vs.str[vs.str_len] = vbkp;

  next_item:
    /* Move to the next element (size computed by ndpi_deserialize_get_item) */
    if (ndpi_deserialize_next_item(deserializer, &item) < 0) {
      ntop->getTrace()->traceEvent(TRACE_WARNING,
                                   "Invalid TLV item (record #%u)", record_id);
      ret = -1;
      goto error;
    }

  } /* while */

end_of_record:
  if (recordFound) {
    INTERFACE_PROFILING_SECTION_EXIT(9); /* Closes Decode TLV */
    INTERFACE_PROFILING_SECTION_ENTER("processFlow", 10);

    if (preprocessFlow(&flow)) ret = 1;

    INTERFACE_PROFILING_SECTION_EXIT(10);
  }

error:
  return ret;
}

/* **************************************************** */

u_int8_t ZMQParserInterface::parseJSONFlows(const char* payload,
                                            int payload_size) {
  json_object* f = NULL;
  enum json_tokener_error jerr = json_tokener_success;

#ifndef NTOPNG_PRO
  /*
    nProbe exports flows in TLV so this code will be removed in the future
    Leaving here for old nProbes that will be discontinued soon
  */
  return (0);
#endif

#if 0
  ntop->getTrace()->traceEvent(TRACE_NORMAL, "JSON: '%s' [len=%d][strlen=%lu]",
                               payload, payload_size, strlen(payload));
  printf("\n\n%s\n\n", payload);
#endif

  if (payload) f = json_tokener_parse_verbose(payload, &jerr);

  if (f != NULL) {
    int n = 0, rc;
    enum json_type t = json_object_get_type(f);

    if (t == json_type_array) {
      /* Flow array */
      int id, num_elements = json_object_array_length(f);

      for (id = 0; id < num_elements; id++) {
        rc = parseSingleJSONFlow(json_object_array_get_idx(f, id));

        if (rc > 0) n++;
      }
    } else {
      if (t == json_type_string) {
        json_object* obj = json_tokener_parse(json_object_get_string(f));

        if (obj != NULL) {
          rc = parseSingleJSONFlow(obj);
          json_object_put(obj);
        } else
          rc = -1;
      } else
        rc = parseSingleJSONFlow(f);

      if (rc > 0) n++;
    }

    json_object_put(f);
    return n;
  } else {
    // if o != NULL
    if (!once) {
      ntop->getTrace()->traceEvent(
          TRACE_WARNING,
          "Invalid message received: your nProbe sender is outdated, data "
          "encrypted or invalid JSON?");
      ntop->getTrace()->traceEvent(
          TRACE_WARNING, "JSON Parse error [%s] payload size: %u payload: %s",
          json_tokener_error_desc(jerr), payload_size, payload);
    }

    once = true;
    return 0;
  }

  return 0;
}

/* **************************************************** */

u_int32_t ZMQParserInterface::parseTLVFlows(const char* payload,
                                            int payload_size, void* data) {
  ndpi_deserializer deserializer;
  ndpi_serialization_type kt;
  u_int32_t n = 0;
  int rc;

  rc = ndpi_init_deserializer_buf(&deserializer, (u_int8_t*)payload,
                                  payload_size);

  if (rc == -1) return 0;

  if (ndpi_deserialize_get_format(&deserializer) !=
      ndpi_serialization_format_tlv) {
    if (!once) {
      ntop->getTrace()->traceEvent(
          TRACE_WARNING,
          "Invalid TLV message: the TLV generated by your probe does not match "
          "the version supported "
          "by ntopng, please update both the probe and ntopng to the latest "
          "version available");
      once = true;
    }

    return 0;
  }

  while (ndpi_deserialize_get_item_type(&deserializer, &kt) !=
         ndpi_serialization_unknown) {
    rc = parseSingleTLVFlow(&deserializer, n);

    if (rc < 0)
      break;
    else if (rc > 0)
      n++;
  }

  return n;
}

/* **************************************************** */

bool ZMQParserInterface::parseContainerInfo(
    json_object* jo, ContainerInfo* const container_info) {
  json_object *obj, *obj2;

  /* Keep in sync with ZMQParserInterface::freeContainerInfo and
   * ParsedeBPF::~ParsedeBPF */

  /* Release what a previous occurrence of the container info has set */
  freeContainerInfo(container_info);
  memset(container_info, 0, sizeof(*container_info));

  if (json_object_object_get_ex(jo, "ID", &obj))
    replaceString(&container_info->id, json_object_get_string(obj));

  if (json_object_object_get_ex(jo, "K8S", &obj)) {
    if (json_object_object_get_ex(obj, "POD", &obj2))
      replaceString(&container_info->data.k8s.pod, json_object_get_string(obj2));
    if (json_object_object_get_ex(obj, "NS", &obj2))
      replaceString(&container_info->data.k8s.ns, json_object_get_string(obj2));
    container_info->data_type = container_info_data_type_k8s;
  } else if (json_object_object_get_ex(jo, "DOCKER", &obj)) {
    container_info->data_type = container_info_data_type_k8s;
  } else
    container_info->data_type = container_info_data_type_unknown;

  if (obj) {
    if (json_object_object_get_ex(obj, "NAME", &obj2))
      replaceString(&container_info->name, json_object_get_string(obj2));
  }

  return true;
}

/* **************************************************** */

void ZMQParserInterface::freeContainerInfo(
    ContainerInfo* const container_info) {
  if (container_info->id) free(container_info->id);
  if (container_info->name) free(container_info->name);
  if (container_info->data.k8s.pod) free(container_info->data.k8s.pod);
  if (container_info->data.k8s.ns) free(container_info->data.k8s.ns);
}

/* **************************************************** */

u_int8_t ZMQParserInterface::parseJSONCounter(const char* payload,
                                              int payload_size) {
  json_object* o;
  enum json_tokener_error jerr = json_tokener_success;
  sFlowInterfaceStats stats;

  // ntop->getTrace()->traceEvent(TRACE_NORMAL, "%s", payload);

  memset(&stats, 0, sizeof(stats));
  o = json_tokener_parse_verbose(payload, &jerr);

  if ((o != NULL) && !json_object_is_type(o, json_type_object)) {
    /* Valid JSON but not an object: it cannot be iterated */
    json_object_put(o);
    o = NULL;
  }

  if (o != NULL) {
    struct json_object_iterator it = json_object_iter_begin(o);
    struct json_object_iterator itEnd = json_object_iter_end(o);

    /* Reset data */
    memset(&stats, 0, sizeof(stats));

    while (!json_object_iter_equal(&it, &itEnd)) {
      const char* key = json_object_iter_peek_name(&it);
      json_object* v = json_object_iter_peek_value(&it);

      if (key != NULL && v != NULL) {
        u_int32_t counter_id;
        size_t key_len = strlen(key);

        if (getCounterId((char*)key, (u_int32_t)key_len, &counter_id)) {
          switch (counter_id) {
            case SFLOW_DEVICE_IP:
              stats.deviceIP = (u_int32_t)json_object_get_int64(v);
              break;
            case SFLOW_SAMPLES_GENERATED:
              stats.samplesGenerated = (u_int32_t)json_object_get_int64(v);
              break;
            case SFLOW_IF_INDEX:
              stats.ifIndex = (u_int32_t)json_object_get_int64(v);
              break;
            case SFLOW_IF_NAME:
              stats.ifName = (char*)json_object_get_string(v);
              break;
            case SFLOW_IF_TYPE:
              stats.ifType = (u_int32_t)json_object_get_int64(v);
              break;
            case SFLOW_IF_SPEED:
              stats.ifSpeed = (u_int32_t)json_object_get_int64(v);
              break;
            case SFLOW_IF_DIRECTION:
              stats.ifFullDuplex = !strcmp(json_object_get_string(v), "Full");
              break;
            case SFLOW_IF_ADMIN_STATUS:
              stats.ifAdminStatus = !strcmp(json_object_get_string(v), "Up");
              break;
            case SFLOW_IF_OPER_STATUS:
              stats.ifOperStatus = !strcmp(json_object_get_string(v), "Up");
              break;
            case SFLOW_IF_IN_OCTETS:
              stats.ifInOctets = json_object_get_int64(v);
              break;
            case SFLOW_IF_IN_PACKETS:
              stats.ifInPackets = json_object_get_int64(v);
              break;
            case SFLOW_IF_IN_ERRORS:
              stats.ifInErrors = json_object_get_int64(v);
              break;
            case SFLOW_IF_OUT_OCTETS:
              stats.ifOutOctets = json_object_get_int64(v);
              break;
            case SFLOW_IF_OUT_PACKETS:
              stats.ifOutPackets = json_object_get_int64(v);
              break;
            case SFLOW_IF_OUT_ERRORS:
              stats.ifOutErrors = json_object_get_int64(v);
              break;
            case SFLOW_IF_PROMISCUOUS_MODE:
              stats.ifPromiscuousMode = ((u_int32_t)json_object_get_int64(v) == 1);
              break;
          }
        } else if (key_len >= 9 && !strncmp(&key[key_len - 9], "CONTAINER", 9)) {
          if (parseContainerInfo(v, &stats.container_info))
            stats.container_info_set = true;
        }
      }

      /* Move to the next element */
      json_object_iter_next(&it);
    }  // while json_object_iter_equal

    /* Process Flow */
    processInterfaceStats(&stats);

    freeContainerInfo(&stats.container_info);
    json_object_put(o);
  } else {
    // if o != NULL
    if (!once) {
      ntop->getTrace()->traceEvent(
          TRACE_WARNING,
          "Invalid message received: your nProbe sender is outdated, data "
          "encrypted or invalid JSON?");
      ntop->getTrace()->traceEvent(
          TRACE_WARNING, "JSON Parse error [%s] payload size: %u payload: %s",
          json_tokener_error_desc(jerr), payload_size, payload);
    }
    once = true;
    return -1;
  }

  return 0;
}

/* **************************************************** */

u_int8_t ZMQParserInterface::parseTLVCounter(const char* payload,
                                             int payload_size) {
  sFlowInterfaceStats stats;
  ndpi_deserializer deserializer;
  ndpi_serialization_type kt, et;
  int rc, ret = -1;

  memset(&stats, 0, sizeof(stats));

  rc = ndpi_init_deserializer_buf(&deserializer, (u_int8_t*)payload,
                                  payload_size);

  if (rc == -1) {
    goto error;
  }

  if (ndpi_deserialize_get_format(&deserializer) !=
      ndpi_serialization_format_tlv) {
    if (!once) {
      ntop->getTrace()->traceEvent(
          TRACE_WARNING,
          "Invalid TLV message: the TLV generated by your probe does not match "
          "the version supported "
          "by ntopng, please update both the probe and ntopng to the latest "
          "version available");
      once = true;
    }
    goto error;
  }

  while ((et = ndpi_deserialize_get_item_type(&deserializer, &kt)) !=
         ndpi_serialization_unknown) {
    /* Key */

    bool key_is_string = false;
    ndpi_string key;
    u_int32_t key_id = 0;
    int krc = 0, vrc = 0;

    switch (kt) {
      case ndpi_serialization_uint32:
        krc = ndpi_deserialize_key_uint32(&deserializer, &key_id);
        break;
      case ndpi_serialization_string:
        krc = ndpi_deserialize_key_string(&deserializer, &key);
        key_is_string = true;
        break;
      default:
        ntop->getTrace()->traceEvent(
            TRACE_WARNING,
            "Unsupported TLV key type %u: "
            "please update both ntopng and the probe to the same version",
            kt);
        goto error;
    }

    /* Untrusted input: see parseSingleTLVFlow() */
    if ((krc < 0) || (key_is_string && (key.str == NULL))) {
      ntop->getTrace()->traceEvent(TRACE_WARNING, "Invalid TLV counter item");
      goto error;
    }

    if (key_is_string) {
      u_int8_t kbkp = key.str[key.str_len];
      key.str[key.str_len] = '\0';
      bool found = getCounterId(key.str, key.str_len, &key_id);
      if (!found) {
        ntop->getTrace()->traceEvent(TRACE_WARNING, "Unsupported Counter %s\n",
                                     key.str);
        key.str[key.str_len] = kbkp;
        goto error;
      }
      key.str[key.str_len] = kbkp;
    }

    /* Value */

    ParsedValue value = {0};
    bool value_is_string = false;
    ndpi_string vs;
    u_int32_t v32 = 0;
    u_int64_t v64 = 0;

    switch (et) {
      case ndpi_serialization_uint32:
        vrc = ndpi_deserialize_value_uint32(&deserializer, &v32);
        value.int_num = v32;
        break;

      case ndpi_serialization_uint64:
        vrc = ndpi_deserialize_value_uint64(&deserializer, &v64);
        value.int_num = v64;
        break;

      case ndpi_serialization_string:
        vrc = ndpi_deserialize_value_string(&deserializer, &vs);
        value.string = vs.str;
        value_is_string = true;
        break;

      default:
        ntop->getTrace()->traceEvent(TRACE_WARNING, "Unsupported TLV type %u\n",
                                     et);
        goto error;
    }

    if ((vrc < 0) || (value_is_string && (vs.str == NULL))) {
      ntop->getTrace()->traceEvent(TRACE_WARNING, "Invalid TLV counter item");
      goto error;
    }

    u_int8_t vbkp;
    if (value_is_string) {
      /* Adding '\0' to the end of the string, backing up the character */
      vbkp = vs.str[vs.str_len];
      vs.str[vs.str_len] = '\0';
    }

    switch (key_id) {
      case SFLOW_DEVICE_IP:
        if (value_is_string)
          stats.deviceIP = ntohl(inet_addr((char*)value.string));
        else
          stats.deviceIP = (u_int32_t)value.int_num;
        break;
      case SFLOW_SAMPLES_GENERATED:
        stats.samplesGenerated = (u_int32_t)value.int_num;
        break;
      case SFLOW_IF_INDEX:
        stats.ifIndex = (u_int32_t)value.int_num;
        break;
      case SFLOW_IF_NAME:
        /* value.string is NULL when the item carries an integer */
        if (value_is_string) replaceString(&stats.ifName, value.string);
        break;
      case SFLOW_IF_TYPE:
        stats.ifType = (u_int32_t)value.int_num;
        break;
      case SFLOW_IF_SPEED:
        stats.ifSpeed = (u_int32_t)value.int_num;
        break;
      case SFLOW_IF_DIRECTION:
        stats.ifFullDuplex = value_is_string && !strcmp(value.string, "Full");
        break;
      case SFLOW_IF_ADMIN_STATUS:
        stats.ifAdminStatus = value_is_string && !strcmp(value.string, "Up");
        break;
      case SFLOW_IF_OPER_STATUS:
        stats.ifOperStatus = value_is_string && !strcmp(value.string, "Up");
        break;
      case SFLOW_IF_IN_OCTETS:
        stats.ifInOctets = value.int_num;
        break;
      case SFLOW_IF_IN_PACKETS:
        stats.ifInPackets = value.int_num;
        break;
      case SFLOW_IF_IN_ERRORS:
        stats.ifInErrors = value.int_num;
        break;
      case SFLOW_IF_OUT_OCTETS:
        stats.ifOutOctets = value.int_num;
        break;
      case SFLOW_IF_OUT_PACKETS:
        stats.ifOutPackets = value.int_num;
        break;
      case SFLOW_IF_OUT_ERRORS:
        stats.ifOutErrors = value.int_num;
        break;
      case SFLOW_IF_PROMISCUOUS_MODE:
        stats.ifPromiscuousMode = (value.int_num == 1) ? true : false;
        break;
      default: {
        static std::atomic<time_t> last_trace(0);

        if (canTraceContentWarning(&last_trace))
          ntop->getTrace()->traceEvent(TRACE_WARNING,
                                       "Unsupported Counter %u\n", key_id);
        break;
      }
    }

    /* Restoring backed up character at the end of the string in place of '\0'
     */
    if (value_is_string) vs.str[vs.str_len] = vbkp;

    if (ndpi_deserialize_next(&deserializer) < 0) {
      ntop->getTrace()->traceEvent(TRACE_WARNING, "Invalid TLV counter item");
      goto error;
    }
  }

  /* Process Flow */
  processInterfaceStats(&stats);
  ret = 0;

error:
  /* Also on error: SFLOW_IF_NAME may have been parsed already */
  if (stats.ifName) free(stats.ifName);

  return ret;
}

/* **************************************************** */

/*
 * Minimum set of fields expected by ntopng
 * NOTE:
 * - the following fields may or may not appear depending on the traffic:
 *   "IPV4_SRC_ADDR", "IPV4_DST_ADDR", "IPV6_SRC_ADDR", "IPV6_DST_ADDR"
 * - some fields may not appear when nprobe runs with --collector-passthrough
 *   "L7_PROTO"
 */
static std::string mandatory_template_fields[] = {
    "FIRST_SWITCHED",      "LAST_SWITCHED", "L4_SRC_PORT", "L4_DST_PORT",
    "IP_PROTOCOL_VERSION", "PROTOCOL",      "IN_BYTES",    "IN_PKTS",
    "OUT_BYTES",           "OUT_PKTS"};

u_int8_t ZMQParserInterface::parseTemplate(const char* payload,
                                           int payload_size, void* data) {
  /* The format that is currently defined for templates is a JSON as follows:

     [{"12/Apr/2023 23:53:04
     [util.cPEN":0,"field":1,"len":4,"format":"formatted_uint","name":"IN_BYTES","descr":"Incoming
     flow bytes
     (src->dst)"},{"PEN":0,"field":2,"len":4,"format":"formatted_uint","name":"IN_PKTS","descr":"Incoming
     flow packets (src->dst)"},]
  */

  // ntop->getTrace()->traceEvent(TRACE_NORMAL, "%s", payload);

  ZMQ_Template zmq_template;
  json_object *obj, *w, *z;
  enum json_tokener_error jerr = json_tokener_success;

  memset(&zmq_template, 0, sizeof(zmq_template));
  obj = json_tokener_parse_verbose(payload, &jerr);

  if (obj) {
    if (json_object_get_type(obj) == json_type_array) {
      int i, num_elements = json_object_array_length(obj);
      std::set<std::string> mandatory_fields(
          mandatory_template_fields,
          mandatory_template_fields + sizeof(mandatory_template_fields) /
                                          sizeof(mandatory_template_fields[0]));

      for (i = 0; i < num_elements; i++) {
        memset(&zmq_template, 0, sizeof(zmq_template));

        w = json_object_array_get_idx(obj, i);

        if (json_object_object_get_ex(w, "PEN", &z))
          zmq_template.pen = (u_int32_t)json_object_get_int(z);

        if (json_object_object_get_ex(w, "field", &z))
          zmq_template.field = (u_int32_t)json_object_get_int(z);

        if (json_object_object_get_ex(w, "format", &z))
          zmq_template.format = json_object_get_string(z);

        if (json_object_object_get_ex(w, "name", &z))
          zmq_template.name = json_object_get_string(z);

        if (json_object_object_get_ex(w, "descr", &z))
          zmq_template.descr = json_object_get_string(z);

        if (zmq_template.name) {
          addMapping(zmq_template.name, zmq_template.field, zmq_template.pen,
                     zmq_template.descr);

          mandatory_fields.erase(zmq_template.name);
        }

        // ntop->getTrace()->traceEvent(TRACE_NORMAL, "Template [PEN: %u][field:
        // %u][format: %s][name: %s][descr: %s]",
        //			     zmq_template.pen, zmq_template.field,
        // zmq_template.format, zmq_template.name, zmq_template.descr)
        ;
      }

      if (mandatory_fields.size() > 0) {
        static bool template_warning_sent = 0;

        if (!template_warning_sent) {
          std::set<std::string>::iterator it;

          ntop->getTrace()->traceEvent(
              TRACE_WARNING,
              "Some mandatory fields are missing in the ZMQ template:");
          template_warning_sent = true;

          for (it = mandatory_fields.begin(); it != mandatory_fields.end();
               ++it) {
            ntop->getTrace()->traceEvent(TRACE_WARNING, "\t%s", (*it).c_str());
          }
        }
      }
    }
    json_object_put(obj);
  } else {
    // if o != NULL
    if (!once) {
      ntop->getTrace()->traceEvent(
          TRACE_WARNING,
          "Invalid message received: your nProbe sender is outdated, data "
          "encrypted or invalid JSON?");
      ntop->getTrace()->traceEvent(
          TRACE_WARNING, "JSON Parse error [%s] payload size: %u payload: %s",
          json_tokener_error_desc(jerr), payload_size, payload);
    }
    once = true;
    return -1;
  }

  return 0;
}

/* **************************************************** */

/*
  The maps sent by nprobe are saved in redis with no expiration: limit both
  their size and their number. Maps already in redis can still be updated.
*/
void ZMQParserInterface::setOptionMap(const char* hname, const char* key,
                                      const char* map) {
  if ((strlen(map) > MAX_ZMQ_OPTION_MAP_LEN) ||
      ((num_option_maps >= MAX_NUM_ZMQ_OPTION_MAPS) &&
       (ntop->getRedis()->hstrlen(hname, key) == 0 /* New map */))) {
    static bool option_warning_sent = false;

    if (!option_warning_sent) {
      ntop->getTrace()->traceEvent(
          TRACE_WARNING,
          "Ignoring option map received via ZMQ: more than %u bytes or more "
          "than %u maps in redis (%s)",
          MAX_ZMQ_OPTION_MAP_LEN, MAX_NUM_ZMQ_OPTION_MAPS, hname);
      option_warning_sent = true;
    }

    return;
  }

  /* HSET returns the number of fields that have been added */
  if (ntop->getRedis()->hashSet(hname, key, map) > 0) num_option_maps++;
}

/* **************************************************** */

void ZMQParserInterface::setFieldMap(const ZMQ_FieldMap* const field_map) {
  char hname[CONST_MAX_LEN_REDIS_KEY], key[32];
  snprintf(hname, sizeof(hname), CONST_FIELD_MAP_CACHE_KEY, get_id(),
           field_map->pen);
  snprintf(key, sizeof(key), "%u", field_map->field);

  setOptionMap(hname, key, field_map->map);
}

/* **************************************************** */

void ZMQParserInterface::setFieldValueMap(
    const ZMQ_FieldValueMap* const field_value_map) {
  char hname[CONST_MAX_LEN_REDIS_KEY], key[32];
  snprintf(hname, sizeof(hname), CONST_FIELD_VALUE_MAP_CACHE_KEY, get_id(),
           field_value_map->pen, field_value_map->field);
  snprintf(key, sizeof(key), "%u", field_value_map->value);

  setOptionMap(hname, key, field_value_map->map);
}

/* **************************************************** */

u_int8_t ZMQParserInterface::parseOptionFieldMap(json_object* const jo) {
  int arraylen = json_object_array_length(jo);
  json_object *w, *z;
  ZMQ_FieldMap field_map;

  memset(&field_map, 0, sizeof(field_map));

  for (int i = 0; i < arraylen; i++) {
    w = json_object_array_get_idx(jo, i);

    if (json_object_object_get_ex(w, "PEN", &z))
      field_map.pen = (u_int32_t)json_object_get_int(z);

    if (json_object_object_get_ex(w, "field", &z)) {
      field_map.field = (u_int32_t)json_object_get_int(z);

      if (json_object_object_get_ex(w, "map", &z)) {
        field_map.map = json_object_to_json_string(z);

        setFieldMap(&field_map);

#ifdef CUSTOM_APP_DEBUG
        ntop->getTrace()->traceEvent(
            TRACE_NORMAL, "Option FieldMap [PEN: %u][field: %u][map: %s]",
            field_map.pen, field_map.field, field_map.map);
#endif
      }
    }
  }

  return 0;
}

/* **************************************************** */

u_int8_t ZMQParserInterface::parseOptionFieldValueMap(json_object* const w) {
  json_object* z;
  ZMQ_FieldValueMap field_value_map;

  memset(&field_value_map, 0, sizeof(field_value_map));

  if (json_object_object_get_ex(w, "PEN", &z))
    field_value_map.pen = (u_int32_t)json_object_get_int(z);

  if (json_object_object_get_ex(w, "field", &z)) {
    field_value_map.field = (u_int32_t)json_object_get_int(z);

    if (json_object_object_get_ex(w, "value", &z)) {
      field_value_map.value = (u_int32_t)json_object_get_int(z);

      /* The map must be a JSON object (e.g. {"name":"Skype"}) */
      if (json_object_object_get_ex(w, "map", &z) &&
          json_object_is_type(z, json_type_object)) {
        field_value_map.map = json_object_to_json_string(z);

        setFieldValueMap(&field_value_map);

#ifdef CUSTOM_APP_DEBUG
        ntop->getTrace()->traceEvent(
            TRACE_NORMAL,
            "Option FieldValueMap [PEN: %u][field: %u][value: %u][map: %s]",
            field_value_map.pen, field_value_map.field, field_value_map.value,
            field_value_map.map);
#endif
      }
    }
  }

  return 0;
}

/* **************************************************** */

u_int8_t ZMQParserInterface::parseListeningPorts(const char* payload,
                                                 int payload_size, void* data) {
  enum json_tokener_error jerr = json_tokener_success;
  json_object* o = json_tokener_parse_verbose(payload, &jerr);

  if (o != NULL) {
    json_object* z;
    /* Parsed once and shared, not copied, by all the hosts of the message */
    std::shared_ptr<ListeningPorts> pinfo = std::make_shared<ListeningPorts>();
    u_int16_t vlan_id = 0;

    /* Parse port information */
    if (json_object_object_get_ex(o, "listening-ports", &z)) {
      enum json_type o_type = json_object_get_type(z);
      if (o_type == json_type_object) {
        pinfo->parsePorts(z);

        /* Parse list of IP addresses */
        if (json_object_object_get_ex(o, "ip-addresses", &z)) {
          enum json_type o_type = json_object_get_type(z);

          if (o_type == json_type_array) {
            for (u_int i = 0; i < (u_int)json_object_array_length(z); i++) {
              Host* h = NULL;
              json_object* host = json_object_array_get_idx(z, i);
              const char* ip_addr = json_object_get_string(host);
              IpAddress ip;

              // ntop->getTrace()->traceEvent(TRACE_NORMAL, "Received listening
              // ports for %s", ip_addr);
              // ntop->getTrace()->traceEvent(TRACE_NORMAL, "%s", payload);

              /* Only IP addresses are expected here: do not use getHost() as
                 it handles anything else as a symbolic name, searched by
                 walking all the active hosts (too expensive for untrusted
                 input on the collector thread) */
              if (!Utils::isIPAddress(ip_addr)) continue;

              /* Assign list of ports to the host */

              ip.set(ip_addr);
              h = getHostByIP(&ip, vlan_id, 0 /* observationPointId */,
                              true /* inline */);
              if (h) {
                h->setListeningPorts(pinfo);
              } else {
                // ntop->getTrace()->traceEvent(TRACE_INFO, "Unable to find host
                // %s", (char *)ip_addr);
              }
            }
          }
        }
      }
    }

    json_object_put(o); /* Free memory */
  }

  return (0);
}

/* **************************************************** */

u_int8_t ZMQParserInterface::parseSNMPIntefaces(const char* payload,
                                                int payload_size, void* data) {
  enum json_tokener_error jerr = json_tokener_success;
  json_object* f = json_tokener_parse_verbose(payload, &jerr);

  if ((f != NULL) && !json_object_is_type(f, json_type_object)) {
    /* Valid JSON but not an object: it cannot be iterated */
    json_object_put(f);
    f = NULL;
  }

  if (f != NULL) {
    struct json_object_iterator it = json_object_iter_begin(f);
    struct json_object_iterator itEnd = json_object_iter_end(f);

    while (!json_object_iter_equal(&it, &itEnd)) {
      const char* key = json_object_iter_peek_name(&it);
      json_object* value = json_object_iter_peek_value(&it);
      const char* rsp = json_object_to_json_string(value);
      char redis_key[64];
      bool new_exporter = false, save = false;

      /*
        Saving 'short' interface names

        Use lua/modules/snmp_mappings.lua to access them from Lua //
      */
      snprintf(redis_key, sizeof(redis_key), "cachedexporters.%s.ifnames", key);

      /*
        The key is saved with no expiration: it must be the IP address of an
        exporter, and both the size of its interfaces table and the number of
        exporters are limited. Exporters already in redis can still be updated.
      */
      if (Utils::isIPAddress(key) && json_object_is_type(value, json_type_object) &&
          (strlen(rsp) <= MAX_ZMQ_SNMP_IFNAMES_LEN)) {
        new_exporter = (ntop->getRedis()->len(redis_key) == 0);
        save = (!new_exporter) ||
               (num_snmp_exporters < MAX_NUM_ZMQ_SNMP_EXPORTERS);
      }

      if (save) {
        if ((ntop->getRedis()->set(redis_key, rsp) == 0) && new_exporter)
          num_snmp_exporters++;

        ntop->getTrace()->traceEvent(TRACE_INFO, "[JSON] %s = %s", redis_key,
                                     rsp);
      } else {
        static bool snmp_warning_sent = false;

        if (!snmp_warning_sent) {
          ntop->getTrace()->traceEvent(
              TRACE_WARNING,
              "Ignoring SNMP interfaces received via ZMQ: invalid exporter "
              "IP, more than %u bytes or more than %u exporters in redis "
              "(cachedexporters.*)",
              MAX_ZMQ_SNMP_IFNAMES_LEN, MAX_NUM_ZMQ_SNMP_EXPORTERS);
          snmp_warning_sent = true;
        }
      }

      /* Move to the next element */
      json_object_iter_next(&it);
    }  // while json_object_iter_equal

    json_object_put(f); /* Free memory */

    return (0);
  } else
    return (-1);
}

/* **************************************************** */

u_int8_t ZMQParserInterface::parseOption(const char* payload, int payload_size,
                                         void* data) {
  /* The format that is currently defined for options is a JSON as follows:

     char opt[] = "
     "{\"PEN\":8741, \"field\": 22, \"value\":1, \"map\":{\"name\":\"Skype\"}},"
     "{\"PEN\":8741, \"field\": 22, \"value\":3, \"map\":{\"name\":\"Winni\"}}";

  */

  // ntop->getTrace()->traceEvent(TRACE_NORMAL, "%s", payload);

  json_object* o;
  enum json_tokener_error jerr = json_tokener_success;

  o = json_tokener_parse_verbose(payload, &jerr);

  if (o != NULL) {
    parseOptionFieldValueMap(o);
    json_object_put(o);
  } else {
    // if o != NULL
    if (!once) {
      ntop->getTrace()->traceEvent(
          TRACE_WARNING,
          "Invalid message received: your nProbe sender is outdated, "
          "data encrypted or invalid JSON?");
      ntop->getTrace()->traceEvent(
          TRACE_WARNING, "JSON Parse error [%s] payload size: %u payload: %s",
          json_tokener_error_desc(jerr), payload_size, payload);
    }

    once = true;
    return -1;
  }

  return 0;
}

/* **************************************** */

u_int32_t ZMQParserInterface::periodicStatsUpdateFrequency() const {
  u_int32_t update_freq_min = ntop->getPrefs()->get_housekeeping_frequency(); /* (5s) */
  u_int32_t update_freq;

  if (cumulative_remote_stats.stats_interval > 0) {
    update_freq = cumulative_remote_stats.stats_interval; /* sent by nprobe (1s) */
  } else {
    /* Keep the old math for old probes not reporting the interval */
    update_freq = min_val(max_val(cumulative_remote_stats.remote_lifetime_timeout,
                                  cumulative_remote_stats.remote_idle_timeout),
                          cumulative_remote_stats.remote_collected_lifetime_timeout);
  }

  return max_val(update_freq, update_freq_min);
}

/* **************************************** */

void ZMQParserInterface::setRemoteStats(nProbeStats* zrs) {
#ifdef NTOPNG_PRO
  std::map<u_int32_t, nProbeStats*>::iterator it;
  struct timeval now;

  gettimeofday(&now, NULL);

  if (!zrs->nprobe_source_id) {
    ntop->getTrace()->traceEvent(TRACE_WARNING, "nProbe Source ID not defined");
    return;
  }

  /* Store stats for the current probe */
  flow_devices_stats->setProbeStats(zrs->nprobe_source_id, zrs);

  /* Do not update cumulative stats more frequently than once per second. */
  if (Utils::msTimevalDiff(&now, &last_cumulative_remote_stats_update) < 1000)
    return;

  /* Sum stats from all probes */
  CumulativenProbeStats cumulative;
  flow_devices_stats->sumAllProbeStats(&cumulative);

  /* Update cumulative counters
   * Note: make sure this assignment is atomic (concurrency) */
  cumulative_remote_stats = cumulative;

  ifSpeed = cumulative.remote_ifspeed;
  last_pkt_rcvd = 0;
  last_pkt_rcvd_remote = cumulative.remote_time;
  last_remote_pps = cumulative.avg_pps;
  last_remote_bps = cumulative.avg_bps;
  last_remote_update = cumulative.last_update;

  if (cumulative.sflow_samples > 0) is_sampled_traffic = true;

  /* Recalculate the flow max idle according to the timeouts received */
  flow_max_idle = min_val(cumulative.remote_lifetime_timeout,
                          cumulative.remote_collected_lifetime_timeout) +
                  10 /* Safe margin */;
  updateFlowMaxIdle();

  memcpy(&last_cumulative_remote_stats_update, &now, sizeof(now));
#endif
}

/* **************************************************** */

#ifdef NTOPNG_PRO
bool ZMQParserInterface::getCustomAppDetails(u_int32_t remapped_app_id,
                                             u_int32_t* const pen,
                                             u_int32_t* const app_field,
                                             u_int32_t* const app_id) {
  return custom_app_maps && custom_app_maps->getCustomAppDetails(
                                remapped_app_id, pen, app_field, app_id);
}
#endif

/* **************************************************** */

void ZMQParserInterface::probeLuaStats(lua_State* vm) {
  lua_newtable(vm);

#ifdef NTOPNG_PRO
  flow_devices_stats->luaProbesStats(vm);
#endif

  /* Here the Interface ID is added because in case of View Interfaces
   * this field could be the same for different interfaces */
  lua_rawseti(vm, -2, get_id());
}

/* **************************************************** */

void ZMQParserInterface::lua(lua_State* vm, bool fullStats) {
  NetworkInterface::lua(vm, fullStats);
  lua_newtable(vm);
  probeLuaStats(vm);
  lua_pushstring(vm, "probes");
  lua_insert(vm, -2);
  lua_settable(vm, -3);

  /* ****************** */

  lua_newtable(vm);
  lua_push_uint64_table_entry(vm, "flows", recvStats.num_flows);
  lua_push_uint64_table_entry(
      vm, "dropped_flows",
      recvStats.num_dropped_flows); /* Dropped Flows (due to licenses
                                       restrictions, our of memory...) */
  lua_push_uint64_table_entry(vm, "events",
                              recvStats.num_events); /* Interface Updates */
  lua_push_uint64_table_entry(vm, "counters",
                              recvStats.num_counters); /* sFlow Counters */
  lua_push_uint64_table_entry(
      vm, "zmq_msg_rcvd", recvStats.zmq_msg_rcvd); /* Collected ZMQ Messages */
  lua_push_uint64_table_entry(
      vm, "zmq_msg_drops", recvStats.zmq_msg_drops); /* Dropped ZMQ Messages */
  lua_pushstring(vm, "zmqRecvStats");
  lua_insert(vm, -2);
  lua_settable(vm, -3);

  /* ****************** */

  lua_newtable(vm);
  lua_push_uint64_table_entry(
      vm, "flows", recvStats.num_flows - recvStatsCheckpoint.num_flows);
  lua_push_uint64_table_entry(
      vm, "dropped_flows",
      recvStats.num_dropped_flows - recvStatsCheckpoint.num_dropped_flows);
  lua_push_uint64_table_entry(
      vm, "events", recvStats.num_events - recvStatsCheckpoint.num_events);
  lua_push_uint64_table_entry(
      vm, "counters",
      recvStats.num_counters - recvStatsCheckpoint.num_counters);
  lua_push_uint64_table_entry(
      vm, "zmq_msg_rcvd",
      recvStats.zmq_msg_rcvd - recvStatsCheckpoint.zmq_msg_rcvd);
  lua_push_uint64_table_entry(
      vm, "zmq_msg_drops",
      recvStats.zmq_msg_drops - recvStatsCheckpoint.zmq_msg_drops);
  lua_pushstring(vm, "zmqRecvStats_since_reset");
  lua_insert(vm, -2);
  lua_settable(vm, -3);
}

/* **************************************************** */

void ZMQParserInterface::loadVLANMappings() {
  char **keys, **values, buf[64];
  int rc;
  Redis* redis = ntop->getRedis();

  top_vlan_id = 0;

  snprintf(buf, sizeof(buf), VLAN_HASH_KEY, get_id());

  rc = redis->hashGetAll(buf, &keys, &values);

  if (rc > 0) {
    for (int i = 0; i < rc; i++) {
      if (values[i] && keys[i]) {
        u_int16_t v = atoi(values[i]);

        if (v > top_vlan_id) top_vlan_id = v;
        name_to_vlan[keys[i]] = v;
      }

      if (values[i]) free(values[i]);
      if (keys[i]) free(keys[i]);
    }

    free(keys);
    free(values);
  }
}

/* **************************************************** */

u_int16_t ZMQParserInterface::findVLANMapping(std::string name) {
  std::unordered_map<std::string, u_int16_t>::iterator it =
      name_to_vlan.find(name);

  if (it != name_to_vlan.end())
    return (it->second);
  else if (top_vlan_id < 4095) {
    char value[16], buf[64];
    u_int16_t id = ++top_vlan_id;
    Redis* redis = ntop->getRedis();

    if (id >= 4096) return (0 /* too many vlans */);

    snprintf(value, sizeof(value), "%u", id);

    snprintf(buf, sizeof(buf), VLAN_HASH_KEY, get_id());
    redis->hashSet(buf, name.c_str(), value);

    /* Add VLAN mapping */
    redis->hashSet(NTOPNG_VLAN_ALIASES, value, name.c_str());

    name_to_vlan[name] = id;
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "Added %s = %d", name.c_str(),
                                 id);
    return (id);
  } else
    return (0);
}

/* **************************************************** */

u_int8_t ZMQParserInterface::parseJSONCustomIE(const char* payload,
                                               int payload_size) {
  json_object* f;
  enum json_tokener_error jerr = json_tokener_success;
  sFlowInterfaceStats stats;

  // ntop->getTrace()->traceEvent(TRACE_NORMAL, "%s", payload);

  memset(&stats, 0, sizeof(stats));
  f = json_tokener_parse_verbose(payload, &jerr);

  if (f != NULL) {
    if (json_object_get_type(f) == json_type_array) {
      /* IE array */
      int id, num_elements = json_object_array_length(f);

      for (id = 0; id < num_elements; id++) {
        json_object* o = json_object_array_get_idx(f, id);

        if (o != NULL) {
	  if (json_object_get_type(o) == json_type_object) {
	    struct json_object_iterator it = json_object_iter_begin(o);
	    struct json_object_iterator itEnd = json_object_iter_end(o);

	    while (!json_object_iter_equal(&it, &itEnd)) {
	      const char* key = json_object_iter_peek_name(&it);
	      json_object* jvalue = json_object_iter_peek_value(&it);
	      const char* value = json_object_get_string(jvalue);

	      if ((key != NULL) && (value != NULL)) {
		ntop->getTrace()->traceEvent(TRACE_INFO, "%s = %s", key, value);

		/* TODO: handle custom IEs */
	      } /* if */

	      /* Move to the next element */
	      json_object_iter_next(&it);
	    } /* while */
	  } else {
	    static std::atomic<time_t> last_trace(0);
	    enum json_type type = json_object_get_type(o);
	    const char *type_name = json_type_to_name(type);
	    
	    if (canTraceContentWarning(&last_trace))
	      ntop->getTrace()->traceEvent(TRACE_WARNING, "Unexpected type %s found", type_name);
	  }
	}
      } /* for */
    }

    json_object_put(f);
  } else {
    // if o != NULL
    if (!once) {
      ntop->getTrace()->traceEvent(
          TRACE_WARNING,
          "Invalid message received: your nProbe sender is outdated, data "
          "encrypted or invalid JSON?");
      ntop->getTrace()->traceEvent(
          TRACE_WARNING, "JSON Parse error [%s] payload size: %u payload: %s",
          json_tokener_error_desc(jerr), payload_size, payload);
    }

    once = true;
    return -1;
  }

  return 0;
}

/* **************************************************** */

void ZMQParserInterface::checkPointCounters(bool drops_only) {
  if (!drops_only) {
    recvStatsCheckpoint.num_flows = recvStats.num_flows;
    recvStatsCheckpoint.num_events = recvStats.num_events;
    recvStatsCheckpoint.num_counters = recvStats.num_counters;
    recvStatsCheckpoint.num_templates = recvStats.num_templates;
    recvStatsCheckpoint.num_options = recvStats.num_options;
    recvStatsCheckpoint.zmq_msg_rcvd = recvStats.zmq_msg_rcvd;
  }

  recvStatsCheckpoint.num_dropped_flows = recvStats.num_dropped_flows;
  recvStatsCheckpoint.zmq_msg_drops = recvStats.zmq_msg_drops;

  NetworkInterface::checkPointCounters(drops_only);
}

#endif
