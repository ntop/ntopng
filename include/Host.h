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

#ifndef _HOST_H_
#define _HOST_H_

#include "ntop_includes.h"

class HostAlert;
class Flow;

class Host : public GenericHashEntry,
             public Score,
             public HostChecksStatus,
             public HostAlertableEntity /* Eventually move to LocalHost */ {
 protected:
  IpAddress ip;
  Mac* mac;
  char *asname, *blacklist_name;
  int32_t iface_index; /* Interface index on which this host has been first
                          observed */
  RelaxedValue<u_int32_t> host_services_bitmap; /* Read by the alerts thread */
  u_int16_t vlan_id;
  u_int16_t observationPointId;
  /* Rewritten by the pools reload while the packet thread reads them */
  RelaxedValue<u_int16_t> host_pool_id;
  RelaxedValue<u_int8_t> host_pool_id_is_from_mac; /* pool id comes from a MAC match (bool) */
  u_int8_t num_remote_access;
  HostStats* stats; /* Always stats_ref.get() */
  /* The stats are replaced, upon reset, by the thread that updates them (see
     checkStatsReset) while other threads are reading them. stats_ref owns the
     stats in use and is protected by m, stats_shadow keeps the replaced ones
     until the next visit of the host, for those who read a counter through
     the plain pointer. That time is not enough for those who walk the stats
     (e.g. lua): they must hold a reference (see getStatsRef) */
  std::shared_ptr<HostStats> stats_ref, stats_shadow;
  time_t last_stats_reset;
#ifdef NTOPNG_PRO
  QoEStats qoe_stats;
#endif
  std::atomic<u_int32_t> active_alerted_flows;
  u_int8_t view_interface_mac[6];
  bool is_mac_meaningful; /* True if the MAC associated is the one of the host
                             and not of a router */

  /*
    The check below makes sense for TCP as with UDP unidirectional flows
    (e.g. RTP or syslog) could be legitimate. However in general UDP flows
    have to be bidirectional too and thus setting a higher (than TCP) threshold
    should also spot scanners
  */
  struct ndpi_hll outgoing_hosts_tcp_udp_port_with_no_tx_hll,
      incoming_hosts_tcp_udp_port_with_no_tx_hll;

  /* Host data: update Host::deleteHostData when adding new fields */
  struct {
    char *mdns /* name from a MDNS reply of any type */,
        *mdns_txt; /* name from a TXT MDNS reply after "nm=" field (most
                      accurate) */
    char* resolved;    /* The name as resolved by ntopng DNS requests */
    char* netbios;     /* The NetBIOS name */
    time_t mdns_time, mdns_txt_time,
        netbios_time; /* First seen of the flow of the name */
    char* tls;         /* The TLS SNI or the name as dissected from other
                          TLS-transported protocols */
    char* http;        /* The HTTP Host: name */
    time_t tls_time, http_time; /* First seen of the flow of the name */
    char* server_name; /* TLS/HTTP or other protocols requesting the host with a
                          specific server name */
    char* dhcp;        /* name from the latest DHCP flow */
    time_t dhcp_time;  /* First seen of the flow of the DHCP name */
  } names;

  char* ssdpLocation;

  /* END Host data */

  /* 64-bit tag bitmap: bits 0-31 reserved for ntop, bits 32-63 user-defined */
  RelaxedValue<u_int64_t> user_tags_bitmap; /* user-defined */
  u_int64_t computed_tags_bitmap; /* set programmatically */

  /* Counters used by host alerts */
  AttackVictimCounter flow_flood, icmp_flood, dns_flood, snmp_flood, rst_scan;

  struct {
    u_int32_t syn_sent_last_min, synack_recvd_last_min; /* (attacker) */
    u_int32_t syn_recvd_last_min, synack_sent_last_min; /* (victim) */
  } syn_scan;

  struct {
    u_int32_t fin_sent_last_min, finack_recvd_last_min; /* (attacker) */
    u_int32_t fin_recvd_last_min, finack_sent_last_min; /* (victim) */
  } fin_scan;

  /* Need atomic as inc/dec done on different threads */
  std::atomic<u_int32_t> num_active_flows_as_client,
      num_active_flows_as_server; /* All protocols */
  u_int32_t asn;

  struct {
    u_int32_t as_client /* this host contacted a blacklisted host */,
        as_server /* a blacklisted host contacted me */;
    u_int32_t checkpoint_as_client, checkpoint_as_server;
  } num_blacklisted_flows;

  AutonomousSystem* as;
  Country* country;
  VLAN* vlan;
  ObservationPoint* obs_point;
  ndpi_bitmap* tcp_udp_contacted_ports_no_tx; /* Ports of this host that have
                                                 been contacted by peers */
  Mutex tcp_udp_contacted_ports_no_tx_m; /* Protects the bitmap above: it is
                                            updated by Flow destructors that
                                            can run on multiple threads
                                            (e.g. viewed interfaces) */

  /*
    Both OS and device type are duplicated in MAC and host as
    for a device behind a router, the device type must be on the host
    (e.g. a laptop) otherwise the device type would be wrongly set
    to a router
  */
  ndpi_os os_type,
      alt_os_type; /* Operating system type, equivalent to os->get_os_type(),
                      used by operating system setters and getters */
  time_t os_hint_time; /* Time of the flow the OS hint (see setnDPIOS) comes from */
  DeviceType device_type;

  struct {
    u_int32_t numIngressFlows, numEgressFlows;
  } unidirectionalTCPUDPFlows;

  /*
    TCP flows with SYN only, resets or unidirectional UDP flows not sent to
    broad/multicast addresees Counter reset every minute
  */
  u_int32_t num_incomplete_flows;

  struct {
    u_int8_t alertTriggered : 1, hostAlreadyEvaluated : 1,
        checkAlreadyExecutedOnce : 1, _not_used : 7;
    u_int8_t score;
    u_int32_t skip_until_epoch;
    char* msg;
  } customHostAlert;

  /* Protects the host data used by different threads (names, asset_map, ...).
   * NOTE: it is not recursive, so, to avoid deadlocks:
   * - lock it only around operations on the data (copy, assign, free, ...)
   * - never call, with m locked, a method that can lock it itself (e.g.
   *   get_name() and the names getters, print(), addDataToAssets(),
   *   removeDataFromAssets()) or that can lock other mutexes */
  Mutex m;
  u_int32_t mac_last_seen;
  /* Updated by any thread calling get_name(): a lost increment is harmless */
  RelaxedValue<u_int8_t> num_resolve_attempts;
  RelaxedValue<time_t> nextResolveAttempt;
  struct ndpi_in6_addr device_ip; /* IPv4 stored as IPv4-mapped IPv6 */
  u_int32_t device_in_idx, device_out_idx;

#ifdef NTOPNG_PRO
  TrafficShaper** host_traffic_shapers;
  bool has_blocking_quota, has_blocking_shaper;
#endif
  /* Not bitfields: the GUI sets the requests while the packet thread writes the
   * others, and a bitfield write rewrites all of them */
  RelaxedValue<bool> is_in_broadcast_domain, is_dhcp_host,
      is_crawler_bot_scanner, is_rx_only, more_then_one_device,
      stats_reset_requested, name_reset_requested, data_delete_requested,
      prefs_loaded, deferred_init;

  /* Alert exclusion handling */
#ifdef NTOPNG_PRO
  AlertExclusionsInfo alert_exclusions;
#endif
  time_t disabled_alerts_tstamp;

#ifndef HAVE_NEDGE
  /* Shared by all the hosts of the same message. Replaced by the collector
     and read by the web threads: use it with std::atomic_load/store only */
  std::shared_ptr<ListeningPorts> listening_ports;
#endif

  void initialize(Mac* _mac, int32_t _iface_idx, u_int16_t _vlan_id,
                  u_int16_t observation_point_id);
  bool statsResetRequested();
  void checkStatsReset();
#ifdef NTOPNG_PRO
  void get_quota(u_int16_t protocol, u_int64_t* bytes_quota,
                 u_int32_t* secs_quota, u_int32_t* schedule_bitmap,
                 bool* is_category);
#endif
  void lua_get_names(lua_State* const vm, char* const buf, ssize_t buf_size);
  void luaStrTableEntryLocked(lua_State* const vm, const char* entry_name,
                              char* const* entry);
  void freeHostNames();
  void resetHostNames();
  void setNameByTime(char** name, time_t* name_time, char* new_name,
                     time_t when, bool keep_oldest);
  virtual void deleteHostData();
  char* get_mac_based_tskey(Mac* mac, char* buf, size_t bufsize,
                            bool skip_prefix = false);
  bool isValidHostName(const char* name);
  virtual void deferredInitialization();

 public:
  /* Protocol-specific name validators (also used by Mac and NetworkInterface) */
  static bool isReverseLookupName(const char* name);
  static bool isValidDNSHostName(const char* name, bool allow_trailing_dot);
  static bool isValidUTF8DisplayName(const char* name, u_int max_len);
  static bool isValidMDNSName(const char* name);
  static bool isValidMDNSTXTName(const char* name);
  static bool isValidDHCPName(const char* name);
  static bool isValidNetBIOSName(const char* name);
  static bool isValidTLSName(const char* name);
  static bool isValidHTTPName(const char* name);

  Host(NetworkInterface* _iface, int32_t _iface_idx, char* ipAddress,
       u_int16_t _vlan_id, u_int16_t observation_point_id);
  Host(NetworkInterface* _iface, int32_t _iface_idx, Mac* _mac,
       u_int16_t _vlan_id, u_int16_t observation_point_id, IpAddress* _ip);

  virtual ~Host();

  virtual bool isLocalHost() const { return (false); };
  virtual void incResetFlow() const {};
  virtual bool isLocalUnicastHost() const { return (false); };
  virtual bool isSystemHost() const { return (false); };
  inline bool isBroadcastDomainHost() const {
    return (is_in_broadcast_domain ? true : false);
  };
  virtual void incActiveFlowStats(bool isRemotePeer) { ; }
  virtual bool serializeByMac() const { return (false); }
  inline bool isDHCPHost() const { return (is_dhcp_host ? true : false); };
  inline bool isCrawlerBotScannerHost() const {
    return (is_crawler_bot_scanner ? true : false);
  };
  inline void setCrawlerBotScannerHost() { is_crawler_bot_scanner = 1; };
  inline void setBroadcastDomainHost() { is_in_broadcast_domain = 1; };

  inline void setLastDeviceIp(struct ndpi_in6_addr *ip) {
    if (ip && memcmp(ip, &device_ip, sizeof(struct ndpi_in6_addr))) {
      if (!Utils::isNullAddress(&device_ip)) more_then_one_device = true;
      memcpy(&device_ip, ip, sizeof(struct ndpi_in6_addr));
    }
  };
  inline void setLastDeviceInterfaces(u_int32_t _in_idx, u_int32_t _out_idx) {
    device_in_idx = _in_idx, device_out_idx = _out_idx;
  }
  inline struct ndpi_in6_addr* getLastDeviceIp() { return (&device_ip); };
  inline u_int32_t getLastDeviceInInterface() { return (device_in_idx); };
  inline u_int32_t getLastDeviceOutInterface() { return (device_out_idx); };
  void blacklistedStatsResetRequested();
  inline u_int32_t getCheckpointBlacklistedAsCli() const {
    return (num_blacklisted_flows.checkpoint_as_client);
  }
  inline u_int32_t getCheckpointBlacklistedAsSrv() const {
    return (num_blacklisted_flows.checkpoint_as_server);
  }
  inline u_int32_t getNumBlacklistedAsCli() const {
    return (num_blacklisted_flows.as_client);
  }
  inline u_int32_t getNumBlacklistedAsSrv() const {
    return (num_blacklisted_flows.as_server);
  }
  inline u_int32_t getNumBlacklistedAsCliReset() const {
    return getNumBlacklistedAsCli() - getCheckpointBlacklistedAsCli();
  }
  inline u_int32_t getNumBlacklistedAsSrvReset() const {
    return getNumBlacklistedAsSrv() - getCheckpointBlacklistedAsSrv();
  }

  inline bool providesService(HostService service_enum) const {
    return (host_services_bitmap & (1 << service_enum));
  }

  /* f: the flow where the host provides the service (journal of the assets) */
  virtual bool setService(HostService service_enum, Flow* f = NULL);

  inline u_int32_t getServicesMap() { return (host_services_bitmap); }
  /*
    NOTE: update the fucntion below when a new service is added
    Return true if this host is a server for known protocols
  */
  inline bool isProtocolServer() const {
    return (providesService(HOST_SERVICE_DHCP) ||
            providesService(HOST_SERVICE_DNS) ||
            providesService(HOST_SERVICE_SMTP) ||
            providesService(HOST_SERVICE_NTP));
  }
  inline void incrRemoteAccess() {
    if (num_remote_access == 255)
      num_remote_access = 0;
    else
      num_remote_access++;
  };
  inline void decrRemoteAccess() {
    if (num_remote_access == 0)
      num_remote_access = 0;
    else
      num_remote_access--;
  };
  inline u_int8_t getRemoteAccess() { return (num_remote_access); };

  bool isBroadcastHost() const {
    return (ip.isBroadcastAddress() || (mac && mac->isBroadcast()));
  }
  bool isMulticastHost() const { return (ip.isMulticastAddress()); }
  inline bool isUnicastHost() const {
    return (!isBroadcastHost() && !isMulticastHost());
  };

  char* printMask(char* str, u_int str_len) {
    return ip.printMask(str, str_len, isLocalHost());
  };
  inline nDPIStats* get_ndpi_stats() const { return (stats->getnDPIStats()); };

#ifdef HAVE_NEDGE
  inline bool isChildSafe() const {
    return (iface->getHostPools()->isChildrenSafePool(host_pool_id));
  };

  inline bool forgeGlobalDns() {
    return (iface->getHostPools()->forgeGlobalDns(host_pool_id));
  };

  inline bool doBlockBlacklistedFlows() const {
    return (iface->getHostPools()->doBlockBlacklistedFlows(host_pool_id));
  };

  inline u_int32_t getMaxFlowSize() const {
    return (iface->getHostPools()->getMaxFlowSize(host_pool_id));
  };

  TrafficShaper* get_shaper(ndpi_protocol ndpiProtocol);

  inline AddressTree* getDynamicBlacklist() const {
    return (iface->getHostPools()->getDynamicBlacklist(host_pool_id));
  };
#endif

  virtual HostStats* allocateStats() { return (new HostStats(this)); };

  /* Override Score members to perform incs/decs on the host and also on its
   * members, e.g., AS. VLAN, Country. */
  u_int16_t incScoreValue(u_int16_t score_incr, ScoreCategory score_category,
                          bool as_client);
  u_int16_t decScoreValue(u_int16_t score_decr, ScoreCategory score_category,
                          bool as_client);

  inline u_int16_t get_host_pool() const { return (host_pool_id); };
  inline u_int16_t get_raw_vlan_id() const {
    return (vlan_id);
  }; /* u_int16_t + observationPointId */
  inline u_int16_t get_vlan_id() const { return (vlan_id); };
  inline u_int16_t get_observation_point_id() const {
    return (observationPointId);
  };

  inline bool has_name_set() { return (names.server_name ? true : false); }

  char* get_name(char* buf, u_int buf_len, bool force_resolution_if_not_found,
                 bool use_kerberos_name = true);
  char* print(char* buf, u_int buf_len,
              bool force_resolution_if_not_found = false);

  inline void incSentTcp(u_int32_t ooo_pkts, u_int32_t retr_pkts,
                         u_int32_t lost_pkts, u_int32_t keep_alive_pkts) {
    if (ooo_pkts) stats->incOOOSent(ooo_pkts);
    if (retr_pkts) stats->incRetxSent(retr_pkts);
    if (lost_pkts) stats->incLostSent(lost_pkts);
    if (keep_alive_pkts) stats->incKeepAliveSent(keep_alive_pkts);
  }

  inline void incRcvdTcp(u_int32_t ooo_pkts, u_int32_t retr_pkts,
                         u_int32_t lost_pkts, u_int32_t keep_alive_pkts) {
    if (ooo_pkts) stats->incOOORcvd(ooo_pkts);
    if (retr_pkts) stats->incRetxRcvd(retr_pkts);
    if (lost_pkts) stats->incLostRcvd(lost_pkts);
    if (keep_alive_pkts) stats->incKeepAliveRcvd(keep_alive_pkts);
  }

  inline void incSentStats(u_int num_pkts, u_int pkt_len) {
    stats->incSentStats(num_pkts, pkt_len);
  };
  inline void incRecvStats(u_int num_pkts, u_int pkt_len) {
    stats->incRecvStats(num_pkts, pkt_len);
  };

  inline void incDSCPStats(u_int8_t ds, u_int64_t sent_packets,
                           u_int64_t sent_bytes, u_int64_t rcvd_packets,
                           u_int64_t rcvd_bytes) {
    stats->getDSCPStats()->incStats(ds, sent_packets, sent_bytes, rcvd_packets,
                                    rcvd_bytes);
  }

  virtual int32_t get_local_network_id() const = 0;
  virtual HTTPstats* getHTTPstats() { return (NULL); };
  virtual DnsStats* getDNSstats() { return (NULL); };
  virtual ICMPstats* getICMPstats() { return (NULL); };
  inline u_int8_t getConsecutiveHighScore() {
    return (stats->getConsecutiveHighScore());
  };
  inline void resetConsecutiveHighScore() {
    stats->resetConsecutiveHighScore();
  };
  inline void incrConsecutiveHighScore() { stats->incrConsecutiveHighScore(); };
  inline void set_ipv4(u_int32_t _ipv4) { ip.set(_ipv4); };
  inline void set_ipv6(struct ndpi_in6_addr* _ipv6) { ip.set(_ipv6); };
  /* Selects the bucket in the hosts hash, out of what HostHash::get() compares.
     Being keyed (see Utils::keyedHash()) it is not an identifier of the host:
     use get_ip()->key() for that */
  static inline u_int32_t key(const IpAddress* ip, u_int16_t vlan_id,
                              u_int16_t observation_point_id) {
    return (ip->hash((((u_int32_t)observation_point_id) << 16) | vlan_id));
  };
  inline u_int32_t key() { return (key(&ip, vlan_id, observationPointId)); };
  inline IpAddress* get_ip() { return (&ip); };
  inline bool isIPv4() const { return ip.isIPv4(); };
  inline bool isIPv6() const { return ip.isIPv6(); };
  void set_mac(Mac* m);
  inline bool isBlacklisted() const {
    return (((blacklist_name != NULL) && (blacklist_name[0] != '\0')) ||
            (ip.isBlacklistedAddress()));
  };
  void reloadHostBlacklist();
  inline const u_int8_t* const get_mac() const {
    return (mac ? mac->get_mac() : NULL);
  }
  inline Mac* getMac() const { return (mac); }
  virtual void setDeviceType(DeviceType devtype);
  inline DeviceType getDeviceType() const {
    if (device_type != device_unknown)
      return (device_type);
    else {
      Mac* m = mac;

      return (isBroadcastDomainHost() && m ? m->getDeviceType()
                                           : device_unknown);
    }
  }
  char* getResolvedName(char* const buf, ssize_t buf_len);
  char* getServerName(char* const buf, ssize_t buf_len);
  char* getMDNSName(char* const buf, ssize_t buf_len);
  char* getMDNSTXTName(char* const buf, ssize_t buf_len);
  char* getNetbiosName(char* const buf, ssize_t buf_len);
  char* getDHCPName(char* const buf, ssize_t buf_len);
  char* getTLSName(char* const buf, ssize_t buf_len);
  char* getHTTPName(char* const buf, ssize_t buf_len);
#ifdef NTOPNG_PRO
  inline void resetQuotaStats() { stats->resetQuotaStats(); }
  bool checkQuota(ndpi_protocol ndpiProtocol, L7PolicySource_t* quota_source,
                  const struct tm* now);
  inline bool hasBlockedTraffic() {
    return has_blocking_quota || has_blocking_shaper;
  };
  inline void resetBlockedTrafficStatus() {
    has_blocking_quota = has_blocking_shaper = false;
  };
  void luaUsedQuotas(lua_State* vm);

  inline void incQuotaEnforcementStats(u_int32_t when, u_int16_t ndpi_proto,
                                       u_int64_t sent_packets,
                                       u_int64_t sent_bytes,
                                       u_int64_t rcvd_packets,
                                       u_int64_t rcvd_bytes) {
    stats->incQuotaEnforcementStats(when, ndpi_proto, sent_packets, sent_bytes,
                                    rcvd_packets, rcvd_bytes);
  }

  inline void incQuotaEnforcementCategoryStats(
      u_int32_t when, ndpi_protocol_category_t category_id,
      u_int64_t sent_bytes, u_int64_t rcvd_bytes) {
    stats->incQuotaEnforcementCategoryStats(when, category_id, sent_bytes,
                                            rcvd_bytes);
  }
#endif

  inline u_int64_t getNumBytesSent() const {
    return (stats->getNumBytesSent());
  }
  inline u_int64_t getNumBytesRcvd() const {
    return (stats->getNumBytesRcvd());
  }

  inline u_int64_t getNumBytesTCPSent() const {
    return (stats->getL4Stats()->getTCPSent()->getNumBytes());
  }
  inline u_int64_t getNumBytesTCPRcvd() const {
    return (stats->getL4Stats()->getTCPRcvd()->getNumBytes());
  }
  inline u_int64_t getNumBytesUDPSent() const {
    return (stats->getL4Stats()->getUDPSent()->getNumBytes());
  }
  inline u_int64_t getNumBytesUDPRcvd() const {
    return (stats->getL4Stats()->getUDPRcvd()->getNumBytes());
  }

  inline u_int64_t getNumPktsSent() const { return (stats->getNumPktsSent()); }
  inline u_int64_t getNumPktsRcvd() const { return (stats->getNumPktsRcvd()); }
  inline u_int64_t getNumDroppedFlows() {
    return (stats->getNumDroppedFlows());
  }
  inline u_int64_t getNumBytes() { return (stats->getNumBytes()); }
  inline float getBytesThpt() { return (stats->getBytesThpt()); }
  inline float getPacketsThpt() { return (stats->getPacketsThpt()); }
  inline void incNumDroppedFlows() { stats->incNumDroppedFlows(); }

  inline u_int32_t get_asn() const { return (asn); }
  inline char* get_asname() const { return (asname); }
  inline AutonomousSystem* get_as() const { return (as); }

  inline ObservationPoint* get_obs_point() const { return (obs_point); }

  inline bool isPrivateHost() const { return (ip.isPrivateAddress()); }
  bool isLocalInterfaceAddress();
  char* get_visual_name(char* buf, u_int buf_len);
  virtual char* get_string_key(char* buf, u_int buf_len) const {
    return (ip.print(buf, buf_len));
  };
  char* get_hostkey(char* buf, u_int buf_len, bool force_vlan = false);
  char* get_tskey(char* buf, size_t bufsize);

  bool is_hash_entry_state_idle_transition_ready();
  void periodic_stats_update(const struct timeval* tv, bool force_update);
  virtual void custom_periodic_stats_update(const struct timeval* tv,
                                            bool force_update) {
    ;
  }

  virtual void lua(lua_State* vm, AddressTree* ptree, bool host_details,
                   bool verbose, bool veryBasicInfo, bool returnHost,
                   bool asListElement);

  void lua_get_bins(lua_State* vm) const;
  void lua_get_ip(lua_State* vm) const;
  void lua_get_localhost_info(lua_State* vm) const;
  void lua_get_mac(lua_State* vm) const;
  void lua_get_host_pool(lua_State* vm) const;
  void lua_get_as(lua_State* vm) const;
  void lua_get_bytes(lua_State* vm) const;
  void lua_get_app_bytes(lua_State* vm, u_int app_id) const;
  void lua_get_cat_bytes(lua_State* vm,
                         ndpi_protocol_category_t category_id) const;
  void lua_get_packets(lua_State* vm) const;
  void lua_get_time(lua_State* vm) const;
  void lua_get_flow_flood(lua_State* vm) const;
  void lua_get_services(lua_State* vm) const;
  void lua_get_syn_scan(lua_State* vm) const;
  void lua_get_fin_scan(lua_State* vm) const;
  void lua_get_rst_scan(lua_State* vm) const;
  void lua_get_anomalies(lua_State* vm) const;
  void lua_get_num_alerts(lua_State* vm) const;
  void lua_get_num_total_flows(lua_State* vm) const;
  void lua_get_num_flows(lua_State* vm) const;
  void lua_get_min_info(lua_State* vm);
  void lua_get_ndpi_info(lua_State* vm);
  void lua_get_num_contacts(lua_State* vm);
  void lua_get_num_http_hosts(lua_State* vm);
  void lua_get_os(lua_State* vm);
  virtual void lua_get_fingerprints(lua_State* vm) { ; }
  void lua_get_geoloc(lua_State* vm);
  void lua_blacklisted_flows(lua_State* vm) const;
  void lua_unidirectional_tcp_udp_flows(lua_State* vm, bool as_subtable) const;
  void lua_get_listening_ports(lua_State* vm);
  void lua_get_tags(lua_State* vm) const;

  /* f, evidence: the flow the tags come from, and why (journal of the
   * assets), if any */
  void addTags(u_int64_t bitmap, Flow* f = NULL, const char* evidence = NULL);
  /* Tags set because the host is in one of the configured servers lists */
  u_int64_t getConfiguredTags();
  /* Tags observed (set or confirmed) / assigned / removed by the user: used to keep the
   * tags of the assets up to date, see LocalHost.
   * f, evidence: the flow the tags have been observed in, and why (journal of
   * the assets), if any */
  virtual void setTagsRefreshed(u_int64_t bitmap, Flow* f = NULL,
                                const char* evidence = NULL) { ; }
  /* Tag (as a bitmap) of the specified Operating System, 0 if it has no tag */
  static u_int64_t getOSTag(ndpi_os os);
  virtual void setTagsAssigned(u_int64_t bitmap) { ; }
  virtual void setTagsRemoved(u_int64_t bitmap) { ; }

  /* Replace the user-defined tags (by_user: tags set manually by the user) */
  void setUserTags(u_int64_t bitmap, bool by_user = true);
  void addUserTags(u_int64_t bitmap); /* Add to the user-defined tags */
  bool isUserTagSet(u_int tag_idx);
  inline u_int64_t getUserTags() const { return user_tags_bitmap; }

  u_int64_t getTags(bool transferrable_only = false);

  void resolveHostName();
  char* get_host_label(char* const buf, ssize_t buf_size);
  inline int compare(Host* h) { return (ip.compare(&h->ip)); };
  inline bool equal(IpAddress* _ip) { return (_ip && ip.equal(_ip)); };
  void incStats(u_int32_t when, u_int8_t l4_proto, u_int ndpi_proto,
                ndpi_protocol_category_t ndpi_category, custom_app_t custom_app,
                u_int64_t sent_packets, u_int64_t sent_bytes,
                u_int64_t sent_goodput_bytes, u_int64_t rcvd_packets,
                u_int64_t rcvd_bytes, u_int64_t rcvd_goodput_bytes,
                bool peer_is_unicast, bool local_to_local_traffic);
  void checkpoint(lua_State* vm);
  void incHitter(Host* peer, u_int64_t sent_bytes, u_int64_t rcvd_bytes);
  virtual void updateHostTrafficPolicy(char* key) {};
  bool addIfMatching(lua_State* vm, AddressTree* ptree, char* key);
  bool addIfMatching(lua_State* vm, u_int8_t* mac);
  void updateSynAlertsCounter(time_t when, bool syn_sent);
  void updateFinAlertsCounter(time_t when, bool fin_sent);
  void updateRstAlertsCounter(time_t when, bool rst_sent);
  void updateICMPAlertsCounter(time_t when, bool icmp_sent);
  void updateDNSAlertsCounter(time_t when, bool dns_sent);
  void updateSNMPAlertsCounter(time_t when, bool snmp_sent);
  void updateSynAckAlertsCounter(time_t when, bool synack_sent);
  void updateFinAckAlertsCounter(time_t when, bool finack_sent);

  virtual void updateNetworkRTT(u_int32_t rtt_msecs) { return; }
  inline void updateRoundTripTimexo(u_int32_t rtt_msecs) {
    if (as) as->updateRoundTripTime(rtt_msecs);
    updateNetworkRTT(rtt_msecs);
  }

  inline u_int16_t icmp_flood_victim_hits() const {
    return icmp_flood.victim_counter ? icmp_flood.victim_counter->hits() : 0;
  };
  inline u_int16_t icmp_flood_attacker_hits() const {
    return icmp_flood.attacker_counter ? icmp_flood.attacker_counter->hits()
                                       : 0;
  };
  inline void reset_icmp_flood_hits() {
    if (icmp_flood.victim_counter) icmp_flood.victim_counter->reset_hits();
    if (icmp_flood.attacker_counter) icmp_flood.attacker_counter->reset_hits();
  };

  inline u_int16_t dns_flood_victim_hits() const {
    return dns_flood.victim_counter ? dns_flood.victim_counter->hits() : 0;
  };

  inline u_int16_t dns_flood_attacker_hits() const {
    return dns_flood.attacker_counter ? dns_flood.attacker_counter->hits() : 0;
  };

  inline void reset_dns_flood_hits() {
    if (dns_flood.victim_counter) dns_flood.victim_counter->reset_hits();
    if (dns_flood.attacker_counter) dns_flood.attacker_counter->reset_hits();
  };

  inline u_int16_t snmp_flood_victim_hits() const {
    return snmp_flood.victim_counter ? snmp_flood.victim_counter->hits() : 0;
  };

  inline u_int16_t snmp_flood_attacker_hits() const {
    return snmp_flood.attacker_counter ? snmp_flood.attacker_counter->hits()
                                       : 0;
  };

  inline void reset_snmp_flood_hits() {
    if (snmp_flood.victim_counter) snmp_flood.victim_counter->reset_hits();
    if (snmp_flood.attacker_counter) snmp_flood.attacker_counter->reset_hits();
  };

  inline u_int16_t flow_flood_victim_hits() const {
    return flow_flood.victim_counter ? flow_flood.victim_counter->hits() : 0;
  };

  inline u_int16_t flow_flood_attacker_hits() const {
    return flow_flood.attacker_counter ? flow_flood.attacker_counter->hits()
                                       : 0;
  };

  inline void reset_flow_flood_hits() {
    if (flow_flood.victim_counter) flow_flood.victim_counter->reset_hits();
    if (flow_flood.attacker_counter) flow_flood.attacker_counter->reset_hits();
  };

  inline u_int32_t syn_scan_victim_hits() const {
    return syn_scan.syn_recvd_last_min > syn_scan.synack_sent_last_min
               ? syn_scan.syn_recvd_last_min - syn_scan.synack_sent_last_min
               : 0;
  };

  inline u_int32_t syn_scan_attacker_hits() const {
    return syn_scan.syn_sent_last_min > syn_scan.synack_recvd_last_min
               ? syn_scan.syn_sent_last_min - syn_scan.synack_recvd_last_min
               : 0;
  };

  inline void reset_syn_scan_hits() {
    syn_scan.syn_sent_last_min = syn_scan.synack_recvd_last_min =
        syn_scan.syn_recvd_last_min = syn_scan.synack_sent_last_min = 0;
  };

  inline u_int32_t fin_scan_victim_hits() const {
    return fin_scan.fin_recvd_last_min > fin_scan.finack_sent_last_min
               ? fin_scan.fin_recvd_last_min - fin_scan.finack_sent_last_min
               : 0;
  };

  inline u_int32_t fin_scan_attacker_hits() const {
    return fin_scan.fin_sent_last_min > fin_scan.finack_recvd_last_min
               ? fin_scan.fin_sent_last_min - fin_scan.finack_recvd_last_min
               : 0;
  };

  inline void reset_fin_scan_hits() {
    fin_scan.fin_sent_last_min = fin_scan.finack_recvd_last_min =
        fin_scan.fin_recvd_last_min = fin_scan.finack_sent_last_min = 0;
  };

  inline u_int16_t rst_scan_victim_hits() const {
    return rst_scan.victim_counter ? rst_scan.victim_counter->hits() : 0;
  };

  inline u_int16_t rst_scan_attacker_hits() const {
    return rst_scan.attacker_counter ? rst_scan.attacker_counter->hits() : 0;
  };

  inline void reset_rst_scan_hits() {
    if (rst_scan.victim_counter) rst_scan.victim_counter->reset_hits();
    if (rst_scan.attacker_counter) rst_scan.attacker_counter->reset_hits();
  };

  void incNumFlows(time_t t, bool as_client, bool isTCP);
  void decNumFlows(time_t t, bool as_client, bool isTCP, u_int16_t isTwhOver);
  void swapFlowRole(bool now_client);
  void incNumEstablishedTCPFlows(bool as_client);

  inline void incNumAlertedFlows(bool as_client) {
    active_alerted_flows++;
    if (stats) stats->incNumAlertedFlows(as_client);
  }
  inline void decNumAlertedFlows(bool as_client) { active_alerted_flows--; }

  inline u_int32_t getNumAlertedFlows() const { return (active_alerted_flows); }
  inline void incNumUnreachableFlows(bool as_server) {
    if (stats) stats->incNumUnreachableFlows(as_server);
  }
  inline void incNumHostUnreachableFlows(bool as_server) {
    if (stats) stats->incNumHostUnreachableFlows(as_server);
  };
  inline void incnDPIFlows(u_int16_t l7_protocol) {
    if (stats) stats->incnDPIFlows(l7_protocol);
  }
  inline void incFlagStats(bool as_client, u_int8_t flags,
                           bool cumulative_flags) {
    stats->incFlagStats(as_client, flags, cumulative_flags);
  };
  virtual void luaHTTP(lua_State* vm) {};
  virtual void luaDNS(lua_State* vm, bool verbose) {};
  virtual void luaICMP(lua_State* vm, bool isV4, bool verbose) {};
  virtual void luaTCP(lua_State* vm) {};
  virtual u_int16_t getNumActiveContactsAsClient() { return 0; };
  virtual u_int16_t getNumActiveContactsAsServer() { return 0; };
  inline TcpPacketStats* getTcpPacketSentStats() {
    return (stats->getTcpPacketSentStats());
  }
  inline TcpPacketStats* getTcpPacketRcvdStats() {
    return (stats->getTcpPacketRcvdStats());
  }
  virtual void addContactedDomainName(char* domain_name) {};
  virtual u_int32_t getDomainNamesCardinality() { return 0; };
  virtual void resetDomainNamesCardinality() {};
  virtual NetworkStats* getNetworkStats(int32_t networkId) { return (NULL); };
  inline Country* getCountryStats() { return country; };

  bool match(const AddressTree* const tree) const { return ip.match(tree); };
  void updateHostPool(bool isInlineCall, bool firstUpdate = false);
  virtual bool dropAllTraffic() const { return (false); };
  virtual bool setRemoteToRemoteAlerts() { return (false); };
  virtual void incrVisitedWebSite(char* hostname) {};
  inline void incTotalAlerts() { stats->incTotalAlerts(); }
  inline u_int32_t getTotalAlerts() { return (stats->getTotalAlerts()); }
  virtual u_int32_t getActiveHTTPHosts() { return (0); };
  inline u_int32_t getNumOutgoingFlows() const {
    return (num_active_flows_as_client);
  }
  inline u_int32_t getNumIncomingFlows() const {
    return (num_active_flows_as_server);
  }
  inline u_int32_t getNumActiveFlows() const {
    return (getNumOutgoingFlows() + getNumIncomingFlows());
  }
  inline u_int32_t getTotalNumFlowsAsClient() const {
    return (stats->getTotalNumFlowsAsClient());
  };
  inline u_int32_t getTotalNumFlowsAsServer() const {
    return (stats->getTotalNumFlowsAsServer());
  };
  inline u_int32_t getTotalNumAlertedOutgoingFlows() const {
    return stats->getTotalAlertedNumFlowsAsClient();
  };
  inline u_int32_t getTotalNumAlertedIncomingFlows() const {
    return stats->getTotalAlertedNumFlowsAsServer();
  };
  inline u_int32_t getTotalNumUnreachableOutgoingFlows() const {
    return stats->getTotalUnreachableNumFlowsAsClient();
  };
  inline u_int32_t getTotalNumUnreachableIncomingFlows() const {
    return stats->getTotalUnreachableNumFlowsAsServer();
  };
  inline u_int32_t getTotalNumHostUnreachableOutgoingFlows() const {
    return stats->getTotalHostUnreachableNumFlowsAsClient();
  };
  inline u_int32_t getTotalNumHostUnreachableIncomingFlows() const {
    return stats->getTotalHostUnreachableNumFlowsAsServer();
  };
  void splitHostVLAN(const char* at_sign_str, char* buf, int bufsize,
                     u_int16_t* vlan_id);
  char* get_country(char* buf, u_int buf_len);
  char* get_city(char* buf, u_int buf_len);
  void get_geocoordinates(float* latitude, float* longitude);
  void serialize_geocoordinates(ndpi_serializer* s, const char* prefix);
  inline void reloadDhcpHost() {
    is_dhcp_host = iface->isInDhcpRange(get_ip()) ? 1 : 0;
  }
  bool isUnidirectionalTraffic() const;
  bool isBidirectionalTraffic() const;
  virtual void lua_get_timeseries(lua_State* vm) { lua_pushnil(vm); };
  virtual void lua_peers_stats(lua_State* vm) const { lua_pushnil(vm); };
  virtual void lua_contacts_stats(lua_State* vm) const { lua_pushnil(vm); };
  DeviceProtoStatus getDeviceAllowedProtocolStatus(ndpi_protocol proto,
                                                   bool as_client);

  inline void requestStatsReset() { stats_reset_requested = 1; };
  inline void requestNameReset() { name_reset_requested = 1; };
  inline void requestDataReset() {
    data_delete_requested = 1;
    requestStatsReset();
  };
  void checkNameReset();
  void checkDataReset();
  void checkBroadcastDomain();
  /* f: the flow of the viewed interface ipa belongs to (journal of the assets) */
  void updateView(IpAddress* ipa, Flow* f);
  void housekeep(time_t t); /* Virtual method, called in the datapath from
                               GenericHash::purgeIdle */
  virtual void inlineSetOSDetail(const char* detail) {}
  virtual const char* getOSDetail(char* const buf, ssize_t buf_len);
  void offlineSetTLSName(const char* n, time_t when);
  virtual void offlineSetHTTPName(const char* n, time_t when);
  virtual void offlineSetNetbiosName(const char* n, time_t when, Flow* f);
  void offlineSetSSDPLocation(const char* url);
  virtual void offlineSetMDNSName(const char* n, time_t when, Flow* f);
  virtual void offlineSetMDNSTXTName(const char* n, time_t when, Flow* f);
  /* f, evidence: the cause of the name (journal of the assets), if any */
  virtual void offlineSetDHCPName(const char* n, time_t when, Flow* f,
                                  const char* evidence = NULL);
  virtual void setServerName(const char* n);
  /* f (setters below): the flow the value comes from (journal of the
   * assets), if any */
  virtual void offlineSetDhcpFingerprint(const char* fingerprint, Flow* f = NULL) { ; }
  virtual void setResolvedName(const char* resolved_name, Flow* f = NULL);
  virtual Fingerprint* getJA4Fingerprint() { return (NULL); }
  virtual Fingerprint* getHASSHFingerprint() { return (NULL); }

  void setPrefsChanged() { prefs_loaded = 0; }
  virtual void reloadPrefs() {}
  inline void checkReloadPrefs() {
    if (!prefs_loaded) {
      reloadPrefs();
      prefs_loaded = 1;
    }
  }

  void refreshDisabledAlerts();
  bool isHostAlertDisabled(HostAlertType alert_type);
  bool isFlowAlertDisabled(FlowAlertType alert_type);

  /* f: the flow the OS has been learnt from (journal of the assets), if any */
  virtual bool setOS(ndpi_os _os, OSLearningMode mode, Flow* f = NULL);
  ndpi_os getOS() const { return os_type; }
  ndpi_os getAltOS() const { return alt_os_type; }

  void incCliContactedHosts(IpAddress* peer) {
    stats->incCliContactedHosts(peer);
  }
  void incCliContactedPorts(u_int16_t port) {
    stats->incCliContactedPorts(port);
  }
  void incSrvHostContacts(IpAddress* peer) { stats->incSrvHostContacts(peer); }
  void incSrvPortsContacts(u_int16_t port) { stats->incSrvPortsContacts(port); }
  void incContactedService(char* name) { stats->incContactedService(name); }

  virtual void luaHostBehaviour(lua_State* vm) { lua_pushnil(vm); }
  void luaCountriesBehaviour(lua_State* vm) { lua_pushnil(vm); }

  virtual void incCountriesContacts(char* country) { ; }
  virtual void resetCountriesContacts() { ; }
  virtual u_int8_t getCountriesContactsCardinality() { return (0); }

  virtual bool incNTPContactCardinality(Host* h) { return (false); }
  virtual bool incDNSContactCardinality(Host* h) { return (false); }
  virtual bool incSMTPContactCardinality(Host* h) { return (false); }
  virtual bool incIMAPContactCardinality(Host* h) { return (false); }
  virtual bool incPOPContactCardinality(Host* h) { return (false); }

  virtual u_int32_t getNTPContactCardinality() { return (0); }
  virtual u_int32_t getDNSContactCardinality() { return (0); }
  virtual u_int32_t getSMTPContactCardinality() { return (0); }

#ifdef NTOPNG_PRO
  /* Alert Exclusions */
  inline AlertExclusionsInfo* getAlertExclusions() {
    return (&alert_exclusions);
  }
#endif

#ifndef HAVE_NEDGE
  inline void setListeningPorts(const std::shared_ptr<ListeningPorts>& lp) {
    std::atomic_store(&listening_ports, lp);
  }
#endif

  /* Enqueues an alert to all available host recipients. */
  bool enqueueAlertToRecipients(HostAlert* alert, bool released);
  void alert2JSON(HostAlert* alert, bool released, ndpi_serializer* serializer);

  /* Serialize host info to json (used by HostAlert::getSerializedAlert) */
  void serializeAttributes(ndpi_serializer* serializer);

  /* Checks API */
  bool triggerAlert(HostAlert* alert);
  void releaseAlert(HostAlert* alert);
  bool storeAlert(HostAlert* alert);

  void releaseAllEngagedAlerts();

  void visit(std::vector<ActiveHostWalkerInfo>* v, HostWalkMode mode);

  u_int16_t get_country_code();
  inline bool has_flows_anomaly(bool as_client) {
    return (stats->has_flows_anomaly(as_client));
  }
  inline u_int32_t value_flows_anomaly(bool as_client) {
    return (stats->value_flows_anomaly(as_client));
  }
  inline u_int32_t lower_bound_flows_anomaly(bool as_client) {
    return (stats->lower_bound_flows_anomaly(as_client));
  }
  inline u_int32_t upper_bound_flows_anomaly(bool as_client) {
    return (stats->upper_bound_flows_anomaly(as_client));
  }

  inline bool has_score_anomaly(bool as_client) {
    return (stats->has_score_anomaly(as_client));
  }
  inline u_int32_t lower_bound_score_anomaly(bool as_client) {
    return (stats->lower_bound_score_anomaly(as_client));
  }
  inline u_int32_t upper_bound_score_anomaly(bool as_client) {
    return (stats->upper_bound_score_anomaly(as_client));
  }
  inline DESCounter* getScoreAnomalyCounter(bool as_client) {
    return (stats->getScoreAnomalyCounter(as_client));
  }

  inline void inc_num_blacklisted_flows(bool as_client) {
    if (as_client)
      num_blacklisted_flows.as_client++;
    else
      num_blacklisted_flows.as_server++;
  }
  inline void setViewInterfaceMac(u_int8_t* _view_interface_mac) {
    if (_view_interface_mac)
      memcpy(view_interface_mac, _view_interface_mac,
             sizeof(view_interface_mac));
  }

  inline void incIncompleteFlows() { num_incomplete_flows++; }
  inline u_int32_t getAndResetNumIncompleteFlows() {
    u_int32_t _num_incomplete_flows = num_incomplete_flows;

    num_incomplete_flows = 0;
    return (_num_incomplete_flows);
  }

  inline HostStats* getStats() { return (stats); }
  /* To be used in place of the plain pointer by the threads, other than the
     one that updates the stats, that walk them: the stats returned are not
     freed by a reset until the reference is released */
  inline std::shared_ptr<HostStats> getStatsRef() {
    std::shared_ptr<HostStats> s;

    m.lock(__FILE__, __LINE__);
    s = stats_ref;
    m.unlock(__FILE__, __LINE__);

    return (s);
  }
  void setBlacklistName(char* name);
  inline void blacklistHost(char* blacklist_name) {
    setBlacklistName(blacklist_name);
  }
  inline char* getBlacklistName() { return (blacklist_name); }

  virtual void toggleRxOnlyHost(bool rx_only);
  inline bool isRxOnlyHost() { return (is_rx_only && isUnicastHost()); }
  inline void incUnidirectionalIngressTCPUDPFlows() {
    unidirectionalTCPUDPFlows.numIngressFlows++;
  }
  inline void incUnidirectionalEgressTCPUDPFlows() {
    unidirectionalTCPUDPFlows.numEgressFlows++;
  }

  virtual void setServerPort(bool isTCP, u_int16_t port, ndpi_protocol* proto,
                             time_t when, Flow* f = NULL) {
    ;
  };
  virtual void setContactedPort(bool isTCP, u_int16_t port,
                                ndpi_protocol* proto) {
    ;
  };
  virtual void luaUsedPorts(lua_State* vm) { ; }
  virtual std::unordered_map<u_int16_t, ndpi_protocol>* getServerPorts(
      bool isTCP) {
    return (NULL);
  }

  void triggerCustomHostAlert(u_int8_t score, char* msg);
  inline bool isCustomHostAlertTriggered() {
    return (customHostAlert.alertTriggered ? true : false);
  }
  inline bool isCustomHostScriptAlreadyEvaluated(time_t when) {
    return ((customHostAlert.hostAlreadyEvaluated &&
             (customHostAlert.skip_until_epoch < (u_int32_t)when))
                ? true
                : false);
  }
  inline bool isCustomHostScriptFirstRun() {
    return (customHostAlert.checkAlreadyExecutedOnce ? false : true);
  }
  inline void setCustomHostScriptAlreadyEvaluated(bool s,
                                                  u_int32_t skip_until) {
    customHostAlert.hostAlreadyEvaluated = s ? 1 : 0,
    customHostAlert.skip_until_epoch = skip_until;
  }
  inline void setCustomHostScriptAlreadyRun() {
    customHostAlert.checkAlreadyExecutedOnce = 1;
  }
  inline u_int8_t getCustomHostAlertScore() { return (customHostAlert.score); }
  inline char* getCustomHostAlertMessage() { return (customHostAlert.msg); }

  void setUnidirectionalTCPUDPNoTXEgressFlow(IpAddress* ip, u_int16_t port);
  void setUnidirectionalTCPUDPNoTXIngressFlow(IpAddress* ip, u_int16_t port);

  /* Currently used only by LocalHost */
  virtual void setAssetUpdated() { ; }
  bool addDataToAssets(char* field, char* value) { return false; };
  /* Kerberos client (local hosts only, see LocalHost) */
  virtual void setKerberosClient(const char* principal, const char* machine,
                                 Flow* f) {}
  virtual char* getKerberosName(char* const buf, ssize_t buf_len,
                                bool machine_only = false) {
    if (buf && buf_len) buf[0] = '\0';
    return (buf);
  }
  bool removeDataFromAssets(char* field) { return false; };

  u_int32_t getNumContactedPeersAsClientTCPUDPNoTX();
  u_int32_t getNumContactsFromPeersAsServerTCPUDPNoTX();

  inline u_int16_t getNumContactedTCPUDPServerPortsNoTX() {
    u_int16_t ret = 0;

    tcp_udp_contacted_ports_no_tx_m.lock(__FILE__, __LINE__);
    if (tcp_udp_contacted_ports_no_tx)
      ret = (u_int16_t)ndpi_bitmap_cardinality(tcp_udp_contacted_ports_no_tx);
    tcp_udp_contacted_ports_no_tx_m.unlock(__FILE__, __LINE__);

    return (ret);
  }
  inline void setContactedTCPUDPServerPortNoTX(u_int16_t port) {
    tcp_udp_contacted_ports_no_tx_m.lock(__FILE__, __LINE__);
    if (tcp_udp_contacted_ports_no_tx)
      ndpi_bitmap_set(tcp_udp_contacted_ports_no_tx, port);
    tcp_udp_contacted_ports_no_tx_m.unlock(__FILE__, __LINE__);
  }

  void resetHostContacts();
  inline int32_t getInterfaceIndex() { return (iface_index); };

  virtual SPSCQueue<std::pair<u_int16_t, u_int16_t>>*
  getContactedServerPorts() {
    return (NULL);
  };
  virtual char* getSerializationKey(char* buf, u_int bufsize,
                                    bool short_format = false) {
    char ip_buf[64];
    snprintf(buf, bufsize,
             short_format ? HOST_SERIALIZED_SHORT_KEY : HOST_SERIALIZED_KEY,
             iface->get_id(), ip.print(ip_buf, sizeof(ip_buf)), vlan_id);
    return buf;
  };
  virtual void setTCPfingerprint(char* tcp_fingerprint, ndpi_os os, Flow* f = NULL) { ; }
#ifdef NTOPNG_PRO
  void incQoEStats(QoEType qoe_type) { qoe_stats.incQoEStats(qoe_type); };
#endif

  void setnDPIOS(ndpi_os hint, time_t when, Flow* f = NULL);
#ifdef NTOPNG_PRO
  /* Journal of the assets: a flow of the host, to report the flow that has
   * created it (see LocalHost) */
  virtual void setJournalCreatedBy(Flow* f) { ; }
#endif
  virtual void setMACmeaningful() { is_mac_meaningful = true; }
  inline bool isMACmeaningful() {
    return (is_mac_meaningful || isSystemHost());
  }
  virtual bool isVPNActivityDetected() { return false; }
};

#endif /* _HOST_H_ */
