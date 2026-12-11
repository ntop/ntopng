/*
 *
 * (C) 2019-26 - ntop.org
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

#ifndef _FLOWS_STATS_H_
#define _FLOWS_STATS_H_

#include "ntop_includes.h"

/* *************************************** */

/* Binary key of an IP address: the distinct clients/servers are counted
 * without formatting a string for every flow */
struct AggregatedIpKey {
  u_int8_t ip_version;
  u_int64_t hi, lo;

  bool operator<(const AggregatedIpKey& o) const {
    if (hi != o.hi) return (hi < o.hi);
    if (lo != o.lo) return (lo < o.lo);
    return (ip_version < o.ip_version);
  }
};

/* *************************************** */

class AggregatedFlowsStats {
 private:
  std::set<AggregatedIpKey> clients, servers;
  u_int32_t num_flows, tot_score;
  u_int64_t tot_sent, tot_rcvd;
  u_int8_t l4_proto;
  FlowsHostInfo* client;
  FlowsHostInfo* server;
  FlowsHostInfo* host;
  u_int16_t vlan_id;
  u_int16_t srv_port;
  char* proto_name;
  char* info_key;
  u_int64_t key;
  u_int64_t proto_key;
  bool is_not_guessed;
  struct ndpi_in6_addr flow_device_ip;
  u_int32_t src_as, dst_as, peer_as;
  Bitmap128 alerts_status;

 public:
  AggregatedFlowsStats(const IpAddress* c, const IpAddress* s,
                       u_int8_t _l4_proto, u_int64_t bytes_sent,
                       u_int64_t bytes_rcvd, u_int32_t score,
                       Bitmap128 flow_alerts);

  ~AggregatedFlowsStats();

  /* Getters */
  inline u_int8_t getL4Protocol() { return (l4_proto); };
  inline u_int16_t getSrvPort() { return (srv_port); };
  inline u_int16_t getVlanId() { return vlan_id; };
  inline u_int16_t getHostVLANId() { return (host ? host->getVLANId() : 0); };
  inline u_int16_t getCliVLANId() {
    return (client ? client->getVLANId() : 0);
  };
  inline u_int16_t getSrvVLANId() {
    return (server ? server->getVLANId() : 0);
  };
  inline u_int32_t getNumClients() { return (clients.size()); };
  inline u_int32_t getNumServers() { return (servers.size()); };
  inline u_int32_t getNumFlows() { return (num_flows); };
  inline u_int32_t getTotalScore() { return (tot_score); };
  inline u_int64_t getKey() { return key; };
  inline u_int64_t getProtoKey() { return proto_key; };
  inline u_int64_t getTotalSent() { return (tot_sent); };
  inline u_int64_t getTotalRcvd() { return (tot_rcvd); };
  inline char* getProtoName() { return (proto_name ? proto_name : (char*)""); };
  inline char* getInfoKey() { return (info_key ? info_key : (char*)""); };

  inline Bitmap128 getAlertsBitmap() { return alerts_status; }

  inline const char* getHostIP(char* buf, u_int len) {
    return (host ? host->getIP(buf, len) : (char*)"");
  };
  inline const char* getCliIP(char* buf, u_int len) {
    return (client ? client->getIP(buf, len) : (char*)"");
  };
  inline const char* getSrvIP(char* buf, u_int len) {
    return (server ? server->getIP(buf, len) : (char*)"");
  };

  inline IpAddress* getClientIPaddr() {
    return (client ? client->getIPaddr() : NULL);
  }
  inline IpAddress* getServerIPaddr() {
    return (server ? server->getIPaddr() : NULL);
  }

  inline const char* getHostName(char* buf, u_int len) {
    return (host ? host->getHostName(buf, len) : (char*)"");
  };
  inline const char* getCliName(char* buf, u_int len) {
    return (client ? client->getHostName(buf, len) : (char*)"");
  };
  inline const char* getSrvName(char* buf, u_int len) {
    return (server ? server->getHostName(buf, len) : (char*)"");
  };
  inline const char* getCliIPHex(char* buf, u_int len) {
    return (client ? client->getIPHex(buf, len) : (char*)"");
  };
  inline const char* getSrvIPHex(char* buf, u_int len) {
    return (server ? server->getIPHex(buf, len) : (char*)"");
  };
  inline const char* getHostIPHex(char* buf, u_int len) {
    return (host ? host->getIPHex(buf, len) : (char*)"");
  };
  inline const char* getFlowDeviceIP(char* buf, u_int len) {
    return ((!Utils::isNullAddress(&flow_device_ip)) ? Utils::intoaV6(flow_device_ip, buf, len)
	    : (char*)"");
  };
  inline bool isNotGuessed()   { return (is_not_guessed); };
  inline u_int32_t getSrcAS()  { return src_as;           };
  inline u_int32_t getDstAS()  { return dst_as;           };
  inline u_int32_t getPeerAS() { return peer_as;          };

  /* Setters */
  inline void setProtoName(char* _proto_name) {
    if (proto_name) {
      free(proto_name);
    }
    proto_name = strdup(_proto_name);
  };
  inline void setInfoKey(const string &_key) {
    if (info_key) {
      free(info_key);
    }
    info_key = strdup(_key.c_str());
  };
  inline void setProtoKey(u_int64_t _key) { proto_key = _key; };
  inline void setKey(u_int64_t _key) { key = _key; };
  inline void setVlanId(u_int16_t _vlan_id) { vlan_id = _vlan_id; };
  inline void setClient(IpAddress* _ip, Host* _host) {
    if (!client) {
      client = new (std::nothrow) FlowsHostInfo(_ip, _host);
    }
  };
  inline void setServer(IpAddress* _ip, Host* _host) {
    if (!server) {
      server = new (std::nothrow) FlowsHostInfo(_ip, _host);
    }
  };
  inline void setSrvPort(u_int16_t _srv_port) { srv_port = _srv_port; };
  inline void setFlowDeviceIP(struct ndpi_in6_addr *_flow_device_ip) {
    memcpy(&flow_device_ip, _flow_device_ip, sizeof(struct ndpi_in6_addr));
  };
  inline void setSrcAS(u_int32_t as)  { src_as = as;  };
  inline void setDstAS(u_int32_t as)  { dst_as = as;  };
  inline void setPeerAS(u_int32_t as) { peer_as = as; };

  void setFlowIPVLANDeviceIP(Flow* f);
  inline void setHost(IpAddress* _ip, Host* _host) {
    if (!host) {
      host = new (std::nothrow) FlowsHostInfo(_ip, _host);
    }
  };

  inline bool isHostInMem() { return (host->isHostInMem()); };
  inline bool isCliInMem() { return (client->isHostInMem()); };
  inline bool isSrvInMem() { return (server->isHostInMem()); };
  inline void setIsNotGuessed(bool isNotGuessed) {
    is_not_guessed = isNotGuessed;
  };

  void incFlowStats(const IpAddress* _client, const IpAddress* _server,
                    u_int64_t bytes_sent, u_int64_t bytes_rcvd, u_int32_t score,
                    Bitmap128 flow_alerts);
};

struct aggregated_stats {
  /* Ordered map on purpose: the keys are built out of the flow addresses,
   * ports and VLAN, hence chosen by whoever generates the traffic, and with
   * the (identity) integer hash of unordered_map they can all be made to fall
   * into the same bucket (quadratic aggregation) */
  std::map<u_int64_t, AggregatedFlowsStats*> count;
  std::unordered_map<string, AggregatedFlowsStats*> info_count;
  IpAddress* ip_addr;
  u_int16_t vlan_id;
  struct ndpi_in6_addr flow_device_ip;
  u_int32_t in_if_index;
  u_int32_t out_if_index;
  u_int32_t if_index;
  u_int32_t alert_status;
  /* Restrictions of the requesting user (NULL = unrestricted) */
  AddressTree* allowed_nets;
  Bitmap4096* allowed_pools;
  /* NO_HOST_LOCALITY / HOST_LOCALITY_LOCAL / HOST_LOCALITY_REMOTE */
  u_int8_t host_locality;
  /* NO_SITE_ID = any site */
  u_int16_t site_id;
  /* 0 = any server port / L4 protocol */
  u_int16_t srv_port;
  u_int8_t l4_proto;
  /* Application as the "M.A" / "X" id of the flows stats (X: master and app
   * equal or one unknown, stored as master) */
  bool l7_filter;
  u_int16_t l7_master, l7_app;
};

#endif /* _FLOWS_STATS_H_ */
