/* Keep flows columns definition in sync with: */
/* - httpdocs/misc/db_schema_clickhouse_cluster.sql */
/* - pro/include/FlowsTable.h */
/* - pro/src/ClickHouseDB.cpp -> ClickHouseDB::dumpFlow() */
/* - scripts/lua/modules/tag_utils.lua -> By adding the new tags for filters */
/* - scripts/lua/modules/historical_flow_utils.lua -> Columns mapping */
/* - doc/README.clickhouse_schema.md */

CREATE TABLE IF NOT EXISTS `flows` (
`FLOW_ID` UInt64,
`IP_PROTOCOL_VERSION` UInt8,
`FIRST_SEEN` DateTime,
`LAST_SEEN` DateTime,
`VLAN_ID` UInt16 /* LowCardinality */,
`PACKETS` UInt32,
`TOTAL_BYTES` UInt64,
`SRC2DST_BYTES` UInt64,
`DST2SRC_BYTES` UInt64,
`SRC2DST_DSCP` UInt8,
`DST2SRC_DSCP` UInt8,
`PROTOCOL` UInt8,
`IPV4_SRC_ADDR` UInt32,
`IPV6_SRC_ADDR` IPv6,
`IP_SRC_PORT` UInt16,
`IPV4_DST_ADDR` UInt32,
`IPV6_DST_ADDR` IPv6,
`IP_DST_PORT` UInt16,
`L7_PROTO` UInt16,
`L7_PROTO_MASTER` UInt16,
`L7_CATEGORY` UInt16,
`FLOW_RISK` UInt64,
`INFO` String,
`PROFILE` String,
`NTOPNG_INSTANCE_NAME` String,
`INTERFACE_ID` UInt16,
`STATUS` UInt8,
`SRC_COUNTRY_CODE` UInt16,
`DST_COUNTRY_CODE` UInt16,
`SRC_LABEL` String,
`DST_LABEL` String,
`SRC_MAC` UInt64,
`DST_MAC` UInt64,
`SRC_ASN` UInt32,
`DST_ASN` UInt32,
`PROBE_IP` IPv6,
`EXPORTER_SITE` UInt16,
`NEXT_HOP_IP` IPv6,
`NEXT_HOP_SITE` UInt16,
`INPUT_INTERFACE_ROLE` UInt8,
`OUTPUT_INTERFACE_ROLE` UInt8,
`OBSERVATION_POINT_ID` UInt16,
`SRC2DST_TCP_FLAGS` UInt8,
`DST2SRC_TCP_FLAGS` UInt8,
`SCORE` UInt16,
`QOE_SCORE` UInt8,
`CLIENT_NW_LATENCY_US` UInt32,
`SERVER_NW_LATENCY_US` UInt32,
`APPL_LATENCY_US` UInt32,
`CLIENT_LOCATION` UInt8,
`SERVER_LOCATION` UInt8,
`SRC_NETWORK_ID` UInt32,
`DST_NETWORK_ID` UInt32,
`SRC_SITE_ID` UInt16,
`DST_SITE_ID` UInt16,
`CLIENT_FINGERPRINT` String,
`INPUT_SNMP` UInt32,
`OUTPUT_SNMP` UInt32,
`SRC_HOST_POOL_ID` UInt16,
`DST_HOST_POOL_ID` UInt16,
`SRC_PROC_NAME` String,
`DST_PROC_NAME` String,
`SRC_PROC_USER_NAME` String,
`DST_PROC_USER_NAME` String,
`ALERTS_MAP` String,
`TAGS_MAP` String,
`SRC_TAGS_MAP` String,
`DST_TAGS_MAP` String,
`SEVERITY` UInt8,
`IS_CLI_ATTACKER` UInt8,
`IS_CLI_VICTIM` UInt8,
`IS_CLI_BLACKLISTED` UInt8,
`IS_SRV_ATTACKER` UInt8,
`IS_SRV_VICTIM` UInt8,
`IS_SRV_BLACKLISTED` UInt8,
`ALERT_STATUS` UInt8,
`USER_LABEL` String,
`USER_LABEL_TSTAMP` DateTime,
`PROTOCOL_INFO_JSON` String,
`ALERT_JSON` String,
`IS_ALERT_DELETED` UInt8,
`SRC2DST_PACKETS` UInt32,
`DST2SRC_PACKETS` UInt32,
`ALERT_CATEGORY` UInt8,
`MINOR_CONNECTION_STATE` UInt8,
`MAJOR_CONNECTION_STATE` UInt8,
`POST_NAT_IPV4_SRC_ADDR` UInt32,
`POST_NAT_SRC_PORT` UInt32,
`POST_NAT_IPV4_DST_ADDR` UInt32,
`POST_NAT_DST_PORT` UInt32,
`DOMAIN_NAME` String,
`SRC_PEER_ASN` UInt32,
`DST_PEER_ASN` UInt32,
`REQUIRE_ATTENTION` Boolean,
`HR_SRC2DST_BYTES` Array(UInt64),
`HR_DST2SRC_BYTES` Array(UInt64),
`IS_FIRST_DUMP` Boolean,
`REQUESTED_SERVER_NAME` String,
`VRF_ID` UInt32,
`NEGOTIATED_GROUP` LowCardinality(String),
`L7_TRANSPORT_VERSION` LowCardinality(String),
`PQC_STATE` UInt8,
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(FIRST_SEEN) ORDER BY (FIRST_SEEN, IPV4_SRC_ADDR, IPV4_DST_ADDR);
@
ALTER TABLE `flows`
  ADD COLUMN IF NOT EXISTS `FLOW_ID` UInt64,
  ADD COLUMN IF NOT EXISTS `NTOPNG_INSTANCE_NAME` String,
  ADD COLUMN IF NOT EXISTS `CLIENT_NW_LATENCY_US` UInt32,
  ADD COLUMN IF NOT EXISTS `SERVER_NW_LATENCY_US` UInt32,
  ADD COLUMN IF NOT EXISTS `APPL_LATENCY_US` UInt32,
  ADD COLUMN IF NOT EXISTS `CLIENT_LOCATION` UInt8,
  ADD COLUMN IF NOT EXISTS `SERVER_LOCATION` UInt8,
  ADD COLUMN IF NOT EXISTS `SRC_NETWORK_ID` UInt32,
  ADD COLUMN IF NOT EXISTS `DST_NETWORK_ID` UInt32,
  ADD COLUMN IF NOT EXISTS `CLIENT_FINGERPRINT` String,
  ADD COLUMN IF NOT EXISTS `INPUT_SNMP` UInt32,
  ADD COLUMN IF NOT EXISTS `OUTPUT_SNMP` UInt32,
  ADD COLUMN IF NOT EXISTS `SRC_PROC_NAME` String,
  ADD COLUMN IF NOT EXISTS `DST_PROC_NAME` String,
  ADD COLUMN IF NOT EXISTS `SRC_PROC_USER_NAME` String,
  ADD COLUMN IF NOT EXISTS `DST_PROC_USER_NAME` String,
  ADD COLUMN IF NOT EXISTS `ALERTS_MAP` String,
  ADD COLUMN IF NOT EXISTS `TAGS_MAP` String,
  ADD COLUMN IF NOT EXISTS `SRC_TAGS_MAP` String,
  ADD COLUMN IF NOT EXISTS `DST_TAGS_MAP` String,
  ADD COLUMN IF NOT EXISTS `SEVERITY` UInt8,
  ADD COLUMN IF NOT EXISTS `IS_CLI_ATTACKER` UInt8,
  ADD COLUMN IF NOT EXISTS `IS_CLI_VICTIM` UInt8,
  ADD COLUMN IF NOT EXISTS `IS_CLI_BLACKLISTED` UInt8,
  ADD COLUMN IF NOT EXISTS `IS_SRV_ATTACKER` UInt8,
  ADD COLUMN IF NOT EXISTS `IS_SRV_VICTIM` UInt8,
  ADD COLUMN IF NOT EXISTS `IS_SRV_BLACKLISTED` UInt8,
  ADD COLUMN IF NOT EXISTS `ALERT_STATUS` UInt8,
  ADD COLUMN IF NOT EXISTS `USER_LABEL` String,
  ADD COLUMN IF NOT EXISTS `USER_LABEL_TSTAMP` DateTime,
  ADD COLUMN IF NOT EXISTS `PROTOCOL_INFO_JSON` String,
  ADD COLUMN IF NOT EXISTS `ALERT_JSON` String,
  ADD COLUMN IF NOT EXISTS `IS_ALERT_DELETED` UInt8,
  ADD COLUMN IF NOT EXISTS `SRC2DST_PACKETS` UInt32,
  ADD COLUMN IF NOT EXISTS `DST2SRC_PACKETS` UInt32,
  ADD COLUMN IF NOT EXISTS `ALERT_CATEGORY` UInt8,
  ADD COLUMN IF NOT EXISTS `MINOR_CONNECTION_STATE` UInt8,
  ADD COLUMN IF NOT EXISTS `MAJOR_CONNECTION_STATE` UInt8,
  ADD COLUMN IF NOT EXISTS `POST_NAT_IPV4_SRC_ADDR` UInt32,
  ADD COLUMN IF NOT EXISTS `POST_NAT_SRC_PORT` UInt32,
  ADD COLUMN IF NOT EXISTS `POST_NAT_IPV4_DST_ADDR` UInt32,
  ADD COLUMN IF NOT EXISTS `POST_NAT_DST_PORT` UInt32,
  ADD COLUMN IF NOT EXISTS `DOMAIN_NAME` String,
  ADD COLUMN IF NOT EXISTS `REQUIRE_ATTENTION` Boolean,
  ADD COLUMN IF NOT EXISTS `QOE_SCORE` UInt8,
  ADD COLUMN IF NOT EXISTS `SRC_PEER_ASN` UInt32,
  ADD COLUMN IF NOT EXISTS `DST_PEER_ASN` UInt32,
  ADD COLUMN IF NOT EXISTS `EXPORTER_SITE` UInt16,
  ADD COLUMN IF NOT EXISTS `NEXT_HOP_IP` IPv6,
  ADD COLUMN IF NOT EXISTS `NEXT_HOP_SITE` UInt16,
  ADD COLUMN IF NOT EXISTS `INPUT_INTERFACE_ROLE` UInt8,
  ADD COLUMN IF NOT EXISTS `OUTPUT_INTERFACE_ROLE` UInt8,
  ADD COLUMN IF NOT EXISTS `HR_SRC2DST_BYTES` Array(UInt64),
  ADD COLUMN IF NOT EXISTS `HR_DST2SRC_BYTES` Array(UInt64),
  ADD COLUMN IF NOT EXISTS `IS_FIRST_DUMP` Boolean,
  ADD COLUMN IF NOT EXISTS `SRC_SITE_ID` UInt16,
  ADD COLUMN IF NOT EXISTS `DST_SITE_ID` UInt16,
  ADD COLUMN IF NOT EXISTS `PROBE_IP` IPv6,
  ADD COLUMN IF NOT EXISTS `REQUESTED_SERVER_NAME` String,
  ADD COLUMN IF NOT EXISTS `VRF_ID` UInt32,
  ADD COLUMN IF NOT EXISTS `NEGOTIATED_GROUP` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS `L7_TRANSPORT_VERSION` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS `PQC_STATE` UInt8;
@
ALTER TABLE `flows`
  DROP COLUMN IF EXISTS `PRE_NAT_IPV4_SRC_ADDR`,
  DROP COLUMN IF EXISTS `PRE_NAT_SRC_PORT`,
  DROP COLUMN IF EXISTS `PRE_NAT_IPV4_DST_ADDR`,
  DROP COLUMN IF EXISTS `PRE_NAT_DST_PORT`,
  DROP COLUMN IF EXISTS `COMMUNITY_ID`,
  DROP COLUMN IF EXISTS `TCP_FINGERPRINT`,
  DROP COLUMN IF EXISTS `WLAN_SSID`,
  DROP COLUMN IF EXISTS `WTP_MAC_ADDRESS`,
  DROP COLUMN IF EXISTS `LABELS_MAP`,
  DROP COLUMN IF EXISTS `NEXT_ADJACENT_ASN`
  SETTINGS alter_sync = 0;
@
ALTER TABLE `flows` MODIFY COMMENT 'Per-flow telemetry records captured locally or received via NetFlow/sFlow/IPFIX. Each row represents one bidirectional network flow with 5-tuple (src/dst IP, src/dst port, protocol), byte/packet counters, L7 application identification, flow-risk bitmap, DSCP, NAT addresses, process info, and optional alert metadata. Partitioned by day on FIRST_SEEN.';
@
ALTER TABLE `flows`
  MODIFY COLUMN `FLOW_ID` COMMENT 'Unique identifier assigned by ntopng to the flow',
  MODIFY COLUMN `IP_PROTOCOL_VERSION` COMMENT 'IP version: 4 for IPv4, 6 for IPv6',
  MODIFY COLUMN `FIRST_SEEN` COMMENT 'Timestamp of the first packet of the flow',
  MODIFY COLUMN `LAST_SEEN` COMMENT 'Timestamp of the last packet of the flow',
  MODIFY COLUMN `VLAN_ID` COMMENT '802.1Q VLAN tag (0 if untagged)',
  MODIFY COLUMN `PACKETS` COMMENT 'Total packet count in both directions',
  MODIFY COLUMN `TOTAL_BYTES` COMMENT 'Total bytes transferred in both directions',
  MODIFY COLUMN `SRC2DST_BYTES` COMMENT 'Bytes sent from client (source) to server (destination)',
  MODIFY COLUMN `DST2SRC_BYTES` COMMENT 'Bytes sent from server (destination) to client (source)',
  MODIFY COLUMN `SRC2DST_DSCP` COMMENT 'DSCP value observed in the client-to-server direction',
  MODIFY COLUMN `DST2SRC_DSCP` COMMENT 'DSCP value observed in the server-to-client direction',
  MODIFY COLUMN `PROTOCOL` COMMENT 'IP transport protocol number (6=TCP, 17=UDP, 1=ICMP, etc.)',
  MODIFY COLUMN `IPV4_SRC_ADDR` COMMENT 'Source IPv4 address as a 32-bit integer; 0 for IPv6 flows',
  MODIFY COLUMN `IPV6_SRC_ADDR` COMMENT 'Source IPv6 address; all-zeros for IPv4 flows',
  MODIFY COLUMN `IP_SRC_PORT` COMMENT 'Source (client) port number',
  MODIFY COLUMN `IPV4_DST_ADDR` COMMENT 'Destination IPv4 address as a 32-bit integer; 0 for IPv6 flows',
  MODIFY COLUMN `IPV6_DST_ADDR` COMMENT 'Destination IPv6 address; all-zeros for IPv4 flows',
  MODIFY COLUMN `IP_DST_PORT` COMMENT 'Destination (server) port number',
  MODIFY COLUMN `L7_PROTO` COMMENT 'nDPI layer-7 application protocol identifier',
  MODIFY COLUMN `L7_PROTO_MASTER` COMMENT 'nDPI master/carrier protocol ID (e.g. TLS when L7_PROTO is HTTPS)',
  MODIFY COLUMN `L7_CATEGORY` COMMENT 'nDPI application category identifier',
  MODIFY COLUMN `FLOW_RISK` COMMENT 'Bitmap of nDPI flow risk flags (each bit represents a distinct risk)',
  MODIFY COLUMN `INFO` COMMENT 'Supplementary flow info extracted by nDPI (e.g. HTTP host, DNS query name, TLS SNI)',
  MODIFY COLUMN `PROFILE` COMMENT 'Traffic policy profile name matched by this flow',
  MODIFY COLUMN `NTOPNG_INSTANCE_NAME` COMMENT 'Hostname/name of the ntopng instance that captured this flow',
  MODIFY COLUMN `INTERFACE_ID` COMMENT 'ntopng internal interface identifier',
  MODIFY COLUMN `STATUS` COMMENT 'Flow alert type ID (0 = normal non-alert flow; non-zero = alert type)',
  MODIFY COLUMN `SRC_COUNTRY_CODE` COMMENT 'Source IP geo-country: two ASCII letters packed into a UInt16 (high byte = first letter)',
  MODIFY COLUMN `DST_COUNTRY_CODE` COMMENT 'Destination IP geo-country: two ASCII letters packed into a UInt16 (high byte = first letter)',
  MODIFY COLUMN `SRC_LABEL` COMMENT 'Resolved hostname or user-defined label for the source host',
  MODIFY COLUMN `DST_LABEL` COMMENT 'Resolved hostname or user-defined label for the destination host',
  MODIFY COLUMN `SRC_MAC` COMMENT 'Source MAC address encoded as a 64-bit integer',
  MODIFY COLUMN `DST_MAC` COMMENT 'Destination MAC address encoded as a 64-bit integer',
  MODIFY COLUMN `SRC_ASN` COMMENT 'Autonomous System Number of the source IP',
  MODIFY COLUMN `DST_ASN` COMMENT 'Autonomous System Number of the destination IP',
  MODIFY COLUMN `PROBE_IP` COMMENT 'IPv4 or IPv6 address of the NetFlow/IPFIX exporter (probe); IPv4 addresses are stored as IPv4-mapped IPv6 (::ffff:a.b.c.d)',
  MODIFY COLUMN `EXPORTER_SITE` COMMENT 'Site/location identifier of the flow exporter',
  MODIFY COLUMN `NEXT_HOP_IP` COMMENT 'IPv4 or IPv6 address of the next hop router for this flow; IPv4 addresses are stored as IPv4-mapped IPv6 (::ffff:a.b.c.d)',
  MODIFY COLUMN `NEXT_HOP_SITE` COMMENT 'Site/location identifier of the flow next hop',
  MODIFY COLUMN `INPUT_INTERFACE_ROLE` COMMENT 'Role of the input SMMP interface where 0 = other, 1 = transit, 2 = peering, 3 = internal interface, 4 = internet exchange, 5 = customer, 6 = internet connectivity, 7 = wholesale',
  MODIFY COLUMN `OUTPUT_INTERFACE_ROLE` COMMENT 'Role of the output SMMP interface where 0 = other, 1 = transit, 2 = peering, 3 = internal interface, 4 = internet exchange, 5 = customer, 6 = internet connectivity, 7 = wholesale',
  MODIFY COLUMN `OBSERVATION_POINT_ID` COMMENT 'IPFIX observation point identifier',
  MODIFY COLUMN `SRC2DST_TCP_FLAGS` COMMENT 'Bitwise OR of TCP flags seen in the client-to-server direction',
  MODIFY COLUMN `DST2SRC_TCP_FLAGS` COMMENT 'Bitwise OR of TCP flags seen in the server-to-client direction',
  MODIFY COLUMN `SCORE` COMMENT 'Composite flow risk/security score',
  MODIFY COLUMN `QOE_SCORE` COMMENT 'Quality of Experience score (0=best)',
  MODIFY COLUMN `CLIENT_NW_LATENCY_US` COMMENT 'Estimated client-side network RTT in microseconds',
  MODIFY COLUMN `SERVER_NW_LATENCY_US` COMMENT 'Estimated server-side network RTT in microseconds',
  MODIFY COLUMN `APPL_LATENCY_US` COMMENT 'Application-level latency in microseconds (time between the first client request and the first server response payload)',
  MODIFY COLUMN `CLIENT_LOCATION` COMMENT 'Client host location type (local LAN, remote, etc.)',
  MODIFY COLUMN `SERVER_LOCATION` COMMENT 'Server host location type (local LAN, remote, etc.)',
  MODIFY COLUMN `SRC_NETWORK_ID` COMMENT 'ntopng local-network ID for the source IP (0 if not a known local network)',
  MODIFY COLUMN `DST_NETWORK_ID` COMMENT 'ntopng local-network ID for the destination IP (0 if not a known local network)',
  MODIFY COLUMN `SRC_SITE_ID` COMMENT 'ntopng site ID associated with the source network (0 if none)',
  MODIFY COLUMN `DST_SITE_ID` COMMENT 'ntopng site ID associated with the destination network (0 if none)',
  MODIFY COLUMN `CLIENT_FINGERPRINT` COMMENT 'TLS/QUIC client fingerprint (JA3 or similar)',
  MODIFY COLUMN `INPUT_SNMP` COMMENT 'SNMP input interface index exported via NetFlow/IPFIX',
  MODIFY COLUMN `OUTPUT_SNMP` COMMENT 'SNMP output interface index exported via NetFlow/IPFIX',
  MODIFY COLUMN `SRC_HOST_POOL_ID` COMMENT 'ntopng host-pool ID of the source host',
  MODIFY COLUMN `DST_HOST_POOL_ID` COMMENT 'ntopng host-pool ID of the destination host',
  MODIFY COLUMN `SRC_PROC_NAME` COMMENT 'Name of the OS process that originated the flow (from eBPF/sysdig)',
  MODIFY COLUMN `DST_PROC_NAME` COMMENT 'Name of the OS process that received the flow (from eBPF/sysdig)',
  MODIFY COLUMN `SRC_PROC_USER_NAME` COMMENT 'OS username owning the source process',
  MODIFY COLUMN `DST_PROC_USER_NAME` COMMENT 'OS username owning the destination process',
  MODIFY COLUMN `ALERTS_MAP` COMMENT 'Serialized bitmap of individual alert conditions triggered on this flow',
  MODIFY COLUMN `TAGS_MAP` COMMENT 'Serialized bitmap of tags associated with this flow',
  MODIFY COLUMN `SRC_TAGS_MAP` COMMENT 'Serialized bitmap of tags associated with the source host',
  MODIFY COLUMN `DST_TAGS_MAP` COMMENT 'Serialized bitmap of tags associated with the destination host',
  MODIFY COLUMN `SEVERITY` COMMENT 'Alert severity level; meaningful only when STATUS != 0',
  MODIFY COLUMN `IS_CLI_ATTACKER` COMMENT '1 if the client host is flagged as an attacker, 0 otherwise',
  MODIFY COLUMN `IS_CLI_VICTIM` COMMENT '1 if the client host is flagged as a victim, 0 otherwise',
  MODIFY COLUMN `IS_CLI_BLACKLISTED` COMMENT '1 if the client IP appears on a threat-intel blacklist, 0 otherwise',
  MODIFY COLUMN `IS_SRV_ATTACKER` COMMENT '1 if the server host is flagged as an attacker, 0 otherwise',
  MODIFY COLUMN `IS_SRV_VICTIM` COMMENT '1 if the server host is flagged as a victim, 0 otherwise',
  MODIFY COLUMN `IS_SRV_BLACKLISTED` COMMENT '1 if the server IP appears on a threat-intel blacklist, 0 otherwise',
  MODIFY COLUMN `ALERT_STATUS` COMMENT 'Alert lifecycle status (e.g. acknowledged, in-progress)',
  MODIFY COLUMN `USER_LABEL` COMMENT 'User-defined free-text label applied to this flow',
  MODIFY COLUMN `USER_LABEL_TSTAMP` COMMENT 'Timestamp when USER_LABEL was last modified',
  MODIFY COLUMN `PROTOCOL_INFO_JSON` COMMENT 'Protocol-specific metadata (HTTP URL, DNS answers, TLS cert info, etc.) as JSON',
  MODIFY COLUMN `ALERT_JSON` COMMENT 'Alert-specific context and evidence as a JSON blob',
  MODIFY COLUMN `IS_ALERT_DELETED` COMMENT '1 if the alert on this flow was manually acknowledged/deleted, 0 otherwise',
  MODIFY COLUMN `SRC2DST_PACKETS` COMMENT 'Packet count from client (source) to server (destination)',
  MODIFY COLUMN `DST2SRC_PACKETS` COMMENT 'Packet count from server (destination) to client (source)',
  MODIFY COLUMN `ALERT_CATEGORY` COMMENT 'Alert category identifier (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `MINOR_CONNECTION_STATE` COMMENT 'Fine-grained TCP/flow connection state',
  MODIFY COLUMN `MAJOR_CONNECTION_STATE` COMMENT 'Coarse TCP connection state (e.g. established, closing, closed)',
  MODIFY COLUMN `POST_NAT_IPV4_SRC_ADDR` COMMENT 'Source IPv4 address after NAT translation',
  MODIFY COLUMN `POST_NAT_SRC_PORT` COMMENT 'Source port after NAT translation',
  MODIFY COLUMN `POST_NAT_IPV4_DST_ADDR` COMMENT 'Destination IPv4 address after NAT translation',
  MODIFY COLUMN `POST_NAT_DST_PORT` COMMENT 'Destination port after NAT translation',
  MODIFY COLUMN `DOMAIN_NAME` COMMENT 'Domain name contacted extracted from the flow (from SNI, DNS, or HTTP Host header)',
  MODIFY COLUMN `SRC_PEER_ASN` COMMENT 'BGP peer ASN upstream of the source IP',
  MODIFY COLUMN `DST_PEER_ASN` COMMENT 'BGP peer ASN upstream of the destination IP',
  MODIFY COLUMN `REQUIRE_ATTENTION` COMMENT 'True if this flow/alert has been flagged as requiring manual review',
  MODIFY COLUMN `HR_SRC2DST_BYTES` COMMENT '15-second delta byte counters src->dst from nProbe high-resolution counters',
  MODIFY COLUMN `HR_DST2SRC_BYTES` COMMENT '15-second delta byte counters dst->src from nProbe high-resolution counters',
  MODIFY COLUMN `IS_FIRST_DUMP` COMMENT 'True if this is the first time this flow is dumped to DB (i.e. it is a new flow), or false if this flows has been previously dumped (i.e. it is a continuation)',
  MODIFY COLUMN `REQUESTED_SERVER_NAME` COMMENT 'Requested server name (SNI) as sent by the client',
  MODIFY COLUMN `VRF_ID` COMMENT 'VRF (Virtual Routing Function) used by this flow',
  MODIFY COLUMN `NEGOTIATED_GROUP` COMMENT 'Key exchange negotiated by client and server: TLS/QUIC group (e.g. X25519MLKEM768), SSH key exchange method (e.g. mlkem768x25519-sha256), IKE key exchange methods (e.g. CURVE25519+ML_KEM_768); empty if unknown',
  MODIFY COLUMN `L7_TRANSPORT_VERSION` COMMENT 'Negotiated version of the protocol carrying the key exchange (e.g. TLSv1.3, QUIC V-1, IKEv2); empty if unknown or not applicable',
  MODIFY COLUMN `PQC_STATE` COMMENT 'Post-quantum state of the key exchange (0 = unknown)';
@

CREATE TABLE IF NOT EXISTS `active_monitoring_alerts` (
`rowid` UUID,
`alert_id` UInt32,
`alert_status` UInt8,
`interface_id` UInt16 DEFAULT 65535,
`resolved_ip` String,
`resolved_name` String,
`measurement` String,
`measure_threshold` UInt32 DEFAULT 0,
`measure_value` REAL DEFAULT 0.0,
`tstamp` DateTime,
`tstamp_end` DateTime DEFAULT toDateTime(0),
`severity` UInt8,
`score` UInt16,
`counter` UInt32,
`description` String,
`json` String,
`user_label` String,
`user_label_tstamp` DateTime DEFAULT toDateTime(0),
`alert_category` UInt8,
`require_attention` Boolean,
`ntopng_instance_name` LowCardinality(String),
`issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)'
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(tstamp) ORDER BY (tstamp);
@
ALTER TABLE `active_monitoring_alerts`
  ADD COLUMN IF NOT EXISTS `ntopng_instance_name` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS alert_category UInt8,
  ADD COLUMN IF NOT EXISTS require_attention Boolean;
@
ALTER TABLE `active_monitoring_alerts` ADD COLUMN IF NOT EXISTS `issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)';
@
ALTER TABLE `active_monitoring_alerts` MODIFY COMMENT 'Historical alerts generated by the active monitoring subsystem (ICMP ping, HTTP, TLS checks, etc.). Rows are appended when an engaged alert is archived. See engaged_active_monitoring_alerts for currently-firing alerts and active_monitoring_alerts_view to query both together.';
@
ALTER TABLE `active_monitoring_alerts`
  MODIFY COLUMN `rowid` COMMENT 'Unique identifier for this alert row (UUID v4)',
  MODIFY COLUMN `alert_id` COMMENT 'Alert type identifier (maps to ntopng alert type enum)',
  MODIFY COLUMN `alert_status` COMMENT 'Alert lifecycle status (0=engaged/active, 1=released/archived)',
  MODIFY COLUMN `interface_id` COMMENT 'ntopng interface identifier; 65535 means system/global scope',
  MODIFY COLUMN `resolved_ip` COMMENT 'IP address resolved from the monitored hostname at time of check',
  MODIFY COLUMN `resolved_name` COMMENT 'Hostname or target being monitored (FQDN or IP)',
  MODIFY COLUMN `measurement` COMMENT 'Type of active monitoring check (e.g. icmp, http, https, tls)',
  MODIFY COLUMN `measure_threshold` COMMENT 'Configured threshold value that was exceeded to trigger the alert',
  MODIFY COLUMN `measure_value` COMMENT 'Measured value (e.g. latency in ms, HTTP response code) at alert time',
  MODIFY COLUMN `tstamp` COMMENT 'Timestamp when the alert was first triggered (alert start time)',
  MODIFY COLUMN `tstamp_end` COMMENT 'Timestamp when the alert was resolved (zero/epoch if still active)',
  MODIFY COLUMN `severity` COMMENT 'Alert severity level (maps to ntopng AlertLevel enum)',
  MODIFY COLUMN `score` COMMENT 'Numeric risk/impact score associated with this alert',
  MODIFY COLUMN `counter` COMMENT 'Number of consecutive intervals this alert condition has been detected',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the alert',
  MODIFY COLUMN `json` COMMENT 'Additional alert context and metadata as a JSON blob',
  MODIFY COLUMN `user_label` COMMENT 'User-defined free-text label applied to this alert',
  MODIFY COLUMN `user_label_tstamp` COMMENT 'Timestamp when user_label was last set',
  MODIFY COLUMN `alert_category` COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `require_attention` COMMENT 'True if this alert has been flagged as requiring manual attention',
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this alert';
@

DROP TABLE IF EXISTS `engaged_active_monitoring_alerts`;
@
CREATE TABLE `engaged_active_monitoring_alerts` (
`rowid` UUID,
`alert_id` UInt32,
`alert_status` UInt8,
`interface_id` UInt16 DEFAULT 65535,
`resolved_ip` String,
`resolved_name` String,
`measurement` String,
`measure_threshold` UInt32 DEFAULT 0,
`measure_value` REAL DEFAULT 0.0,
`tstamp` DateTime,
`tstamp_end` DateTime DEFAULT toDateTime(0),
`severity` UInt8,
`score` UInt16,
`counter` UInt32,
`description` String,
`json` String,
`user_label` String,
`user_label_tstamp` DateTime DEFAULT toDateTime(0),
`alert_category` UInt8,
`require_attention` Boolean,
`ntopng_instance_name` LowCardinality(String),
`issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)'
) ENGINE = Memory;
@
ALTER TABLE `engaged_active_monitoring_alerts` MODIFY COMMENT 'In-memory table holding currently active (engaged) active-monitoring alerts. Rows are inserted when an alert fires and removed when resolved. Merged with active_monitoring_alerts in active_monitoring_alerts_view.';
@
ALTER TABLE `engaged_active_monitoring_alerts`
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this alert',
  MODIFY COLUMN `rowid` COMMENT 'Unique identifier for this alert row (UUID v4)',
  MODIFY COLUMN `alert_id` COMMENT 'Alert type identifier (maps to ntopng alert type enum)',
  MODIFY COLUMN `alert_status` COMMENT 'Alert lifecycle status (0=engaged/active, 1=released/archived)',
  MODIFY COLUMN `interface_id` COMMENT 'ntopng interface identifier; 65535 means system/global scope',
  MODIFY COLUMN `resolved_ip` COMMENT 'IP address resolved from the monitored hostname at time of check',
  MODIFY COLUMN `resolved_name` COMMENT 'Hostname or target being monitored (FQDN or IP)',
  MODIFY COLUMN `measurement` COMMENT 'Type of active monitoring check (e.g. icmp, http, https, tls)',
  MODIFY COLUMN `measure_threshold` COMMENT 'Configured threshold value that was exceeded to trigger the alert',
  MODIFY COLUMN `measure_value` COMMENT 'Measured value (e.g. latency in ms, HTTP response code) at alert time',
  MODIFY COLUMN `tstamp` COMMENT 'Timestamp when the alert was first triggered (alert start time)',
  MODIFY COLUMN `tstamp_end` COMMENT 'Timestamp when the alert was resolved (zero/epoch if still active)',
  MODIFY COLUMN `severity` COMMENT 'Alert severity level (maps to ntopng AlertLevel enum)',
  MODIFY COLUMN `score` COMMENT 'Numeric risk/impact score associated with this alert',
  MODIFY COLUMN `counter` COMMENT 'Number of consecutive intervals this alert condition has been detected',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the alert',
  MODIFY COLUMN `json` COMMENT 'Additional alert context and metadata as a JSON blob',
  MODIFY COLUMN `user_label` COMMENT 'User-defined free-text label applied to this alert',
  MODIFY COLUMN `user_label_tstamp` COMMENT 'Timestamp when user_label was last set',
  MODIFY COLUMN `alert_category` COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `require_attention` COMMENT 'True if this alert has been flagged as requiring manual attention';
@

CREATE TABLE IF NOT EXISTS `host_alerts` (
`rowid` UUID,
`alert_id` UInt32,
`alert_status` UInt8,
`interface_id` UInt16 DEFAULT 65535,
`ip_version` UInt8,
`ip` String,
`vlan_id` UInt16,
`name` String,
`is_attacker` UInt8,
`is_victim` UInt8,
`is_client` UInt8,
`is_server` UInt8,
`tstamp` DateTime,
`tstamp_end` DateTime,
`severity` UInt8,
`score` UInt16,
`granularity` UInt8,
`counter` UInt32,
`description` String,
`json` String,
`user_label` String,
`user_label_tstamp` DateTime,
`host_pool_id` UInt16,
`network` UInt16,
`country` String,
`alert_category` UInt8,
`require_attention` Boolean,
`tags_map` String DEFAULT '',
`ntopng_instance_name` LowCardinality(String),
`issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)'
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(tstamp) ORDER BY (tstamp);
@
ALTER TABLE `host_alerts`
  ADD COLUMN IF NOT EXISTS `ntopng_instance_name` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS `host_pool_id` UInt16,
  ADD COLUMN IF NOT EXISTS `network` UInt16,
  ADD COLUMN IF NOT EXISTS `country` String,
  ADD COLUMN IF NOT EXISTS `alert_category` UInt8,
  ADD COLUMN IF NOT EXISTS `require_attention` UInt8,
  ADD COLUMN IF NOT EXISTS `tags_map` String DEFAULT '';
@
ALTER TABLE `host_alerts`
  DROP COLUMN IF EXISTS `labels_map`
  SETTINGS alter_sync = 0;
@
ALTER TABLE `host_alerts` ADD COLUMN IF NOT EXISTS `issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)';
@
ALTER TABLE `host_alerts` MODIFY COMMENT 'Historical alerts associated with individual hosts (identified by IP address and VLAN). Rows are appended when an engaged host alert is archived. See engaged_host_alerts for currently-firing alerts and host_alerts_view to query both together (with MITRE ATT&CK enrichment).';
@
ALTER TABLE `host_alerts`
  MODIFY COLUMN `rowid` COMMENT 'Unique identifier for this alert row (UUID v4)',
  MODIFY COLUMN `alert_id` COMMENT 'Alert type identifier (maps to ntopng alert type enum)',
  MODIFY COLUMN `alert_status` COMMENT 'Alert lifecycle status (0=engaged/active, 1=released/archived)',
  MODIFY COLUMN `interface_id` COMMENT 'ntopng interface identifier; 65535 means system/global scope',
  MODIFY COLUMN `ip_version` COMMENT 'IP version of the host: 4 for IPv4, 6 for IPv6',
  MODIFY COLUMN `ip` COMMENT 'IP address of the host that triggered the alert',
  MODIFY COLUMN `vlan_id` COMMENT 'VLAN on which the host was observed (0 if untagged)',
  MODIFY COLUMN `name` COMMENT 'Resolved hostname or user-defined name for the host',
  MODIFY COLUMN `is_attacker` COMMENT '1 if the host is the attacking party in this alert',
  MODIFY COLUMN `is_victim` COMMENT '1 if the host is the victim party in this alert',
  MODIFY COLUMN `is_client` COMMENT '1 if the host acted as a client in the triggering flow',
  MODIFY COLUMN `is_server` COMMENT '1 if the host acted as a server in the triggering flow',
  MODIFY COLUMN `tstamp` COMMENT 'Timestamp when the alert was first triggered (alert start time)',
  MODIFY COLUMN `tstamp_end` COMMENT 'Timestamp when the alert was resolved (zero/epoch if still active)',
  MODIFY COLUMN `severity` COMMENT 'Alert severity level (maps to ntopng AlertLevel enum)',
  MODIFY COLUMN `score` COMMENT 'Numeric risk/impact score associated with this alert',
  MODIFY COLUMN `granularity` COMMENT 'Periodic check interval that triggered the alert (e.g. 1=1min, 2=5min)',
  MODIFY COLUMN `counter` COMMENT 'Number of consecutive intervals this alert condition has been detected',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the alert',
  MODIFY COLUMN `json` COMMENT 'Additional alert context and metadata as a JSON blob',
  MODIFY COLUMN `user_label` COMMENT 'User-defined free-text label applied to this alert',
  MODIFY COLUMN `user_label_tstamp` COMMENT 'Timestamp when user_label was last set',
  MODIFY COLUMN `host_pool_id` COMMENT 'ntopng host-pool ID the host belongs to',
  MODIFY COLUMN `network` COMMENT 'ntopng local-network ID the host belongs to',
  MODIFY COLUMN `country` COMMENT 'Two-letter ISO 3166-1 country code derived from the host IP',
  MODIFY COLUMN `alert_category` COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `require_attention` COMMENT 'True if this alert has been flagged as requiring manual attention',
  MODIFY COLUMN `tags_map` COMMENT 'HEX-encoded bitmap of host tags set at the time the alert triggered',
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this alert';
@

DROP TABLE IF EXISTS `engaged_host_alerts`;
@
CREATE TABLE `engaged_host_alerts` (
`rowid` UUID,
`alert_id` UInt32,
`alert_status` UInt8,
`interface_id` UInt16 DEFAULT 65535,
`ip_version` UInt8,
`ip` String,
`vlan_id` UInt16,
`name` String,
`is_attacker` UInt8,
`is_victim` UInt8,
`is_client` UInt8,
`is_server` UInt8,
`tstamp` DateTime,
`tstamp_end` DateTime,
`severity` UInt8,
`score` UInt16,
`granularity` UInt8,
`counter` UInt32,
`description` String,
`json` String,
`user_label` String,
`user_label_tstamp` DateTime,
`host_pool_id` UInt16,
`network` UInt16,
`country` String,
`alert_category` UInt8,
`require_attention` Boolean,
`tags_map` String DEFAULT '',
`ntopng_instance_name` LowCardinality(String),
`issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)'
) ENGINE = Memory;
@
ALTER TABLE `engaged_host_alerts` MODIFY COMMENT 'In-memory table holding currently active (engaged) host alerts. Rows are inserted when an alert fires and removed when resolved. Merged with host_alerts in host_alerts_view.';
@
ALTER TABLE `engaged_host_alerts`
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this alert',
  MODIFY COLUMN `rowid` COMMENT 'Unique identifier for this alert row (UUID v4)',
  MODIFY COLUMN `alert_id` COMMENT 'Alert type identifier (maps to ntopng alert type enum)',
  MODIFY COLUMN `alert_status` COMMENT 'Alert lifecycle status (0=engaged/active, 1=released/archived)',
  MODIFY COLUMN `interface_id` COMMENT 'ntopng interface identifier; 65535 means system/global scope',
  MODIFY COLUMN `ip_version` COMMENT 'IP version of the host: 4 for IPv4, 6 for IPv6',
  MODIFY COLUMN `ip` COMMENT 'IP address of the host that triggered the alert',
  MODIFY COLUMN `vlan_id` COMMENT 'VLAN on which the host was observed (0 if untagged)',
  MODIFY COLUMN `name` COMMENT 'Resolved hostname or user-defined name for the host',
  MODIFY COLUMN `is_attacker` COMMENT '1 if the host is the attacking party in this alert',
  MODIFY COLUMN `is_victim` COMMENT '1 if the host is the victim party in this alert',
  MODIFY COLUMN `is_client` COMMENT '1 if the host acted as a client in the triggering flow',
  MODIFY COLUMN `is_server` COMMENT '1 if the host acted as a server in the triggering flow',
  MODIFY COLUMN `tstamp` COMMENT 'Timestamp when the alert was first triggered (alert start time)',
  MODIFY COLUMN `tstamp_end` COMMENT 'Timestamp when the alert was resolved (zero/epoch if still active)',
  MODIFY COLUMN `severity` COMMENT 'Alert severity level (maps to ntopng AlertLevel enum)',
  MODIFY COLUMN `score` COMMENT 'Numeric risk/impact score associated with this alert',
  MODIFY COLUMN `granularity` COMMENT 'Periodic check interval that triggered the alert (e.g. 1=1min, 2=5min)',
  MODIFY COLUMN `counter` COMMENT 'Number of consecutive intervals this alert condition has been detected',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the alert',
  MODIFY COLUMN `json` COMMENT 'Additional alert context and metadata as a JSON blob',
  MODIFY COLUMN `user_label` COMMENT 'User-defined free-text label applied to this alert',
  MODIFY COLUMN `user_label_tstamp` COMMENT 'Timestamp when user_label was last set',
  MODIFY COLUMN `host_pool_id` COMMENT 'ntopng host-pool ID the host belongs to',
  MODIFY COLUMN `network` COMMENT 'ntopng local-network ID the host belongs to',
  MODIFY COLUMN `country` COMMENT 'Two-letter ISO 3166-1 country code derived from the host IP',
  MODIFY COLUMN `alert_category` COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `require_attention` COMMENT 'True if this alert has been flagged as requiring manual attention',
  MODIFY COLUMN `tags_map` COMMENT 'HEX-encoded bitmap of host tags set at the time the alert triggered';
@

CREATE TABLE IF NOT EXISTS `mac_alerts` (
`rowid` UUID,
`alert_id` UInt32,
`alert_status` UInt8,
`interface_id` UInt16 DEFAULT 65535,
`address` String,
`device_type` UInt8 DEFAULT 0,
`name` String,
`is_attacker` UInt8,
`is_victim` UInt8,
`tstamp` DateTime,
`tstamp_end` DateTime,
`severity` UInt8,
`score` UInt16,
`granularity` UInt8,
`counter` UInt32,
`description` String,
`json` String,
`user_label` String,
`user_label_tstamp` DateTime,
`alert_category` UInt8,
`require_attention` Boolean,
`ntopng_instance_name` LowCardinality(String),
`issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)'
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(tstamp) ORDER BY (tstamp);
@
ALTER TABLE `mac_alerts`
  ADD COLUMN IF NOT EXISTS `ntopng_instance_name` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS alert_category UInt8,
  ADD COLUMN IF NOT EXISTS require_attention Boolean;
@
ALTER TABLE `mac_alerts` ADD COLUMN IF NOT EXISTS `issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)';
@
ALTER TABLE `mac_alerts` MODIFY COMMENT 'Historical alerts associated with MAC addresses and layer-2 devices. See engaged_mac_alerts for currently-firing alerts and mac_alerts_view to query both together.';
@
ALTER TABLE `mac_alerts`
  MODIFY COLUMN `rowid` COMMENT 'Unique identifier for this alert row (UUID v4)',
  MODIFY COLUMN `alert_id` COMMENT 'Alert type identifier (maps to ntopng alert type enum)',
  MODIFY COLUMN `alert_status` COMMENT 'Alert lifecycle status (0=engaged/active, 1=released/archived)',
  MODIFY COLUMN `interface_id` COMMENT 'ntopng interface identifier; 65535 means system/global scope',
  MODIFY COLUMN `address` COMMENT 'MAC address of the device that triggered the alert (colon-separated hex)',
  MODIFY COLUMN `device_type` COMMENT 'Device category/type identifier (maps to ntopng DeviceType enum)',
  MODIFY COLUMN `name` COMMENT 'User-defined or discovered name for the device',
  MODIFY COLUMN `is_attacker` COMMENT '1 if the device is the attacking party in this alert',
  MODIFY COLUMN `is_victim` COMMENT '1 if the device is the victim party in this alert',
  MODIFY COLUMN `tstamp` COMMENT 'Timestamp when the alert was first triggered (alert start time)',
  MODIFY COLUMN `tstamp_end` COMMENT 'Timestamp when the alert was resolved (zero/epoch if still active)',
  MODIFY COLUMN `severity` COMMENT 'Alert severity level (maps to ntopng AlertLevel enum)',
  MODIFY COLUMN `score` COMMENT 'Numeric risk/impact score associated with this alert',
  MODIFY COLUMN `granularity` COMMENT 'Periodic check interval that triggered the alert (e.g. 1=1min, 2=5min)',
  MODIFY COLUMN `counter` COMMENT 'Number of consecutive intervals this alert condition has been detected',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the alert',
  MODIFY COLUMN `json` COMMENT 'Additional alert context and metadata as a JSON blob',
  MODIFY COLUMN `user_label` COMMENT 'User-defined free-text label applied to this alert',
  MODIFY COLUMN `user_label_tstamp` COMMENT 'Timestamp when user_label was last set',
  MODIFY COLUMN `alert_category` COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `require_attention` COMMENT 'True if this alert has been flagged as requiring manual attention',
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this alert';
@

DROP TABLE IF EXISTS `engaged_mac_alerts`;
@
CREATE TABLE `engaged_mac_alerts` (
`rowid` UUID,
`alert_id` UInt32,
`alert_status` UInt8,
`interface_id` UInt16 DEFAULT 65535,
`address` String,
`device_type` UInt8 DEFAULT 0,
`name` String,
`is_attacker` UInt8,
`is_victim` UInt8,
`tstamp` DateTime,
`tstamp_end` DateTime,
`severity` UInt8,
`score` UInt16,
`granularity` UInt8,
`counter` UInt32,
`description` String,
`json` String,
`user_label` String,
`user_label_tstamp` DateTime,
`alert_category` UInt8,
`require_attention` Boolean,
`ntopng_instance_name` LowCardinality(String),
`issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)'
) ENGINE = Memory;
@
ALTER TABLE `engaged_mac_alerts` MODIFY COMMENT 'In-memory table holding currently active (engaged) MAC/device alerts. Rows are inserted when an alert fires and removed when resolved. Merged with mac_alerts in mac_alerts_view.';
@
ALTER TABLE `engaged_mac_alerts`
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this alert',
  MODIFY COLUMN `rowid` COMMENT 'Unique identifier for this alert row (UUID v4)',
  MODIFY COLUMN `alert_id` COMMENT 'Alert type identifier (maps to ntopng alert type enum)',
  MODIFY COLUMN `alert_status` COMMENT 'Alert lifecycle status (0=engaged/active, 1=released/archived)',
  MODIFY COLUMN `interface_id` COMMENT 'ntopng interface identifier; 65535 means system/global scope',
  MODIFY COLUMN `address` COMMENT 'MAC address of the device that triggered the alert (colon-separated hex)',
  MODIFY COLUMN `device_type` COMMENT 'Device category/type identifier (maps to ntopng DeviceType enum)',
  MODIFY COLUMN `name` COMMENT 'User-defined or discovered name for the device',
  MODIFY COLUMN `is_attacker` COMMENT '1 if the device is the attacking party in this alert',
  MODIFY COLUMN `is_victim` COMMENT '1 if the device is the victim party in this alert',
  MODIFY COLUMN `tstamp` COMMENT 'Timestamp when the alert was first triggered (alert start time)',
  MODIFY COLUMN `tstamp_end` COMMENT 'Timestamp when the alert was resolved (zero/epoch if still active)',
  MODIFY COLUMN `severity` COMMENT 'Alert severity level (maps to ntopng AlertLevel enum)',
  MODIFY COLUMN `score` COMMENT 'Numeric risk/impact score associated with this alert',
  MODIFY COLUMN `granularity` COMMENT 'Periodic check interval that triggered the alert (e.g. 1=1min, 2=5min)',
  MODIFY COLUMN `counter` COMMENT 'Number of consecutive intervals this alert condition has been detected',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the alert',
  MODIFY COLUMN `json` COMMENT 'Additional alert context and metadata as a JSON blob',
  MODIFY COLUMN `user_label` COMMENT 'User-defined free-text label applied to this alert',
  MODIFY COLUMN `user_label_tstamp` COMMENT 'Timestamp when user_label was last set',
  MODIFY COLUMN `alert_category` COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `require_attention` COMMENT 'True if this alert has been flagged as requiring manual attention';
@

CREATE TABLE IF NOT EXISTS `snmp_alerts` (
`rowid` UUID,
`alert_id` UInt32,
`alert_status` UInt8,
`interface_id` UInt16 DEFAULT 65535,
`ip` String,
`port` UInt32,
`name` String,
`port_name` String,
`tstamp` DateTime,
`tstamp_end` DateTime,
`severity` UInt8,
`score` UInt16,
`granularity` UInt8,
`counter` UInt32,
`description` String,
`json` String,
`user_label` String,
`user_label_tstamp` DateTime,
`alert_category` UInt8,
`require_attention` Boolean,
`ntopng_instance_name` LowCardinality(String),
`issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)'
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(tstamp) ORDER BY (tstamp);
@
ALTER TABLE `snmp_alerts`
  ADD COLUMN IF NOT EXISTS `ntopng_instance_name` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS alert_category UInt8,
  ADD COLUMN IF NOT EXISTS require_attention Boolean;
@
ALTER TABLE `snmp_alerts` ADD COLUMN IF NOT EXISTS `issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)';
@
ALTER TABLE `snmp_alerts` MODIFY COMMENT 'Historical alerts from SNMP-polled network devices and their individual ports. See engaged_snmp_alerts for currently-firing alerts and snmp_alerts_view to query both together.';
@
ALTER TABLE `snmp_alerts`
  MODIFY COLUMN `rowid` COMMENT 'Unique identifier for this alert row (UUID v4)',
  MODIFY COLUMN `alert_id` COMMENT 'Alert type identifier (maps to ntopng alert type enum)',
  MODIFY COLUMN `alert_status` COMMENT 'Alert lifecycle status (0=engaged/active, 1=released/archived)',
  MODIFY COLUMN `interface_id` COMMENT 'ntopng interface identifier; 65535 means system/global scope',
  MODIFY COLUMN `ip` COMMENT 'IP address of the SNMP-polled device that triggered the alert',
  MODIFY COLUMN `port` COMMENT 'SNMP interface index (ifIndex) of the interface that triggered the alert',
  MODIFY COLUMN `name` COMMENT 'SNMP sysName or user-defined name of the device',
  MODIFY COLUMN `port_name` COMMENT 'SNMP ifDescr or user-defined name of the triggering interface',
  MODIFY COLUMN `tstamp` COMMENT 'Timestamp when the alert was first triggered (alert start time)',
  MODIFY COLUMN `tstamp_end` COMMENT 'Timestamp when the alert was resolved (zero/epoch if still active)',
  MODIFY COLUMN `severity` COMMENT 'Alert severity level (maps to ntopng AlertLevel enum)',
  MODIFY COLUMN `score` COMMENT 'Numeric risk/impact score associated with this alert',
  MODIFY COLUMN `granularity` COMMENT 'Periodic check interval that triggered the alert (e.g. 1=1min, 2=5min)',
  MODIFY COLUMN `counter` COMMENT 'Number of consecutive intervals this alert condition has been detected',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the alert',
  MODIFY COLUMN `json` COMMENT 'Additional alert context and metadata as a JSON blob',
  MODIFY COLUMN `user_label` COMMENT 'User-defined free-text label applied to this alert',
  MODIFY COLUMN `user_label_tstamp` COMMENT 'Timestamp when user_label was last set',
  MODIFY COLUMN `alert_category` COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `require_attention` COMMENT 'True if this alert has been flagged as requiring manual attention';
@
ALTER TABLE `snmp_alerts` MODIFY COLUMN `port` UInt32;
@
ALTER TABLE `snmp_alerts` MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this alert';

@

DROP TABLE IF EXISTS `engaged_snmp_alerts`;
@
CREATE TABLE `engaged_snmp_alerts` (
`rowid` UUID,
`alert_id` UInt32,
`alert_status` UInt8,
`interface_id` UInt16 DEFAULT 65535,
`ip` String,
`port` UInt32,
`name` String,
`port_name` String,
`tstamp` DateTime,
`tstamp_end` DateTime,
`severity` UInt8,
`score` UInt16,
`granularity` UInt8,
`counter` UInt32,
`description` String,
`json` String,
`user_label` String,
`user_label_tstamp` DateTime,
`alert_category` UInt8,
`require_attention` Boolean,
`ntopng_instance_name` LowCardinality(String),
`issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)'
) ENGINE = Memory;
@
ALTER TABLE `engaged_snmp_alerts` MODIFY COMMENT 'In-memory table holding currently active (engaged) SNMP alerts. Rows are inserted when an alert fires and removed when resolved. Merged with snmp_alerts in snmp_alerts_view.';
@
ALTER TABLE `engaged_snmp_alerts`
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this alert',
  MODIFY COLUMN `rowid` COMMENT 'Unique identifier for this alert row (UUID v4)',
  MODIFY COLUMN `alert_id` COMMENT 'Alert type identifier (maps to ntopng alert type enum)',
  MODIFY COLUMN `alert_status` COMMENT 'Alert lifecycle status (0=engaged/active, 1=released/archived)',
  MODIFY COLUMN `interface_id` COMMENT 'ntopng interface identifier; 65535 means system/global scope',
  MODIFY COLUMN `ip` COMMENT 'IP address of the SNMP-polled device that triggered the alert',
  MODIFY COLUMN `port` COMMENT 'SNMP interface index (ifIndex) of the interface that triggered the alert',
  MODIFY COLUMN `name` COMMENT 'SNMP sysName or user-defined name of the device',
  MODIFY COLUMN `port_name` COMMENT 'SNMP ifDescr or user-defined name of the triggering interface',
  MODIFY COLUMN `tstamp` COMMENT 'Timestamp when the alert was first triggered (alert start time)',
  MODIFY COLUMN `tstamp_end` COMMENT 'Timestamp when the alert was resolved (zero/epoch if still active)',
  MODIFY COLUMN `severity` COMMENT 'Alert severity level (maps to ntopng AlertLevel enum)',
  MODIFY COLUMN `score` COMMENT 'Numeric risk/impact score associated with this alert',
  MODIFY COLUMN `granularity` COMMENT 'Periodic check interval that triggered the alert (e.g. 1=1min, 2=5min)',
  MODIFY COLUMN `counter` COMMENT 'Number of consecutive intervals this alert condition has been detected',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the alert',
  MODIFY COLUMN `json` COMMENT 'Additional alert context and metadata as a JSON blob',
  MODIFY COLUMN `user_label` COMMENT 'User-defined free-text label applied to this alert',
  MODIFY COLUMN `user_label_tstamp` COMMENT 'Timestamp when user_label was last set',
  MODIFY COLUMN `alert_category` COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `require_attention` COMMENT 'True if this alert has been flagged as requiring manual attention';
@

CREATE TABLE IF NOT EXISTS `network_alerts` (
`rowid` UUID,
`local_network_id` UInt16,
`alert_id` UInt32,
`alert_status` UInt8,
`interface_id` UInt16 DEFAULT 65535,
`name` String,
`alias` String,
`tstamp` DateTime,
`tstamp_end` DateTime,
`severity` UInt8,
`score` UInt16,
`granularity` UInt8,
`counter` UInt32,
`description` String,
`json` String,
`user_label` String,
`user_label_tstamp` DateTime,
`alert_category` UInt8,
`require_attention` Boolean,
`ntopng_instance_name` LowCardinality(String),
`issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)'
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(tstamp) ORDER BY (tstamp);
@
ALTER TABLE `network_alerts`
  ADD COLUMN IF NOT EXISTS `ntopng_instance_name` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS alert_category UInt8,
  ADD COLUMN IF NOT EXISTS require_attention Boolean;
@
ALTER TABLE `network_alerts` ADD COLUMN IF NOT EXISTS `issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)';
@
ALTER TABLE `network_alerts` MODIFY COMMENT 'Historical alerts associated with local network subnets (identified by local_network_id). See engaged_network_alerts for currently-firing alerts and network_alerts_view to query both together.';
@
ALTER TABLE `network_alerts`
  MODIFY COLUMN `rowid` COMMENT 'Unique identifier for this alert row (UUID v4)',
  MODIFY COLUMN `local_network_id` COMMENT 'ntopng internal identifier of the local network subnet',
  MODIFY COLUMN `alert_id` COMMENT 'Alert type identifier (maps to ntopng alert type enum)',
  MODIFY COLUMN `alert_status` COMMENT 'Alert lifecycle status (0=engaged/active, 1=released/archived)',
  MODIFY COLUMN `interface_id` COMMENT 'ntopng interface identifier; 65535 means system/global scope',
  MODIFY COLUMN `name` COMMENT 'CIDR notation or user-defined name of the network (e.g. 192.168.1.0/24)',
  MODIFY COLUMN `alias` COMMENT 'User-defined alias for the network',
  MODIFY COLUMN `tstamp` COMMENT 'Timestamp when the alert was first triggered (alert start time)',
  MODIFY COLUMN `tstamp_end` COMMENT 'Timestamp when the alert was resolved (zero/epoch if still active)',
  MODIFY COLUMN `severity` COMMENT 'Alert severity level (maps to ntopng AlertLevel enum)',
  MODIFY COLUMN `score` COMMENT 'Numeric risk/impact score associated with this alert',
  MODIFY COLUMN `granularity` COMMENT 'Periodic check interval that triggered the alert (e.g. 1=1min, 2=5min)',
  MODIFY COLUMN `counter` COMMENT 'Number of consecutive intervals this alert condition has been detected',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the alert',
  MODIFY COLUMN `json` COMMENT 'Additional alert context and metadata as a JSON blob',
  MODIFY COLUMN `user_label` COMMENT 'User-defined free-text label applied to this alert',
  MODIFY COLUMN `user_label_tstamp` COMMENT 'Timestamp when user_label was last set',
  MODIFY COLUMN `alert_category` COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `require_attention` COMMENT 'True if this alert has been flagged as requiring manual attention',
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this alert';
@

DROP TABLE IF EXISTS `engaged_network_alerts`;
@
CREATE TABLE `engaged_network_alerts` (
`rowid` UUID,
`local_network_id` UInt16,
`alert_id` UInt32,
`alert_status` UInt8,
`interface_id` UInt16 DEFAULT 65535,
`name` String,
`alias` String,
`tstamp` DateTime,
`tstamp_end` DateTime,
`severity` UInt8,
`score` UInt16,
`granularity` UInt8,
`counter` UInt32,
`description` String,
`json` String,
`user_label` String,
`user_label_tstamp` DateTime,
`alert_category` UInt8,
`require_attention` Boolean,
`ntopng_instance_name` LowCardinality(String),
`issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)'
) ENGINE = Memory;
@
ALTER TABLE `engaged_network_alerts` MODIFY COMMENT 'In-memory table holding currently active (engaged) network/subnet alerts. Rows are inserted when an alert fires and removed when resolved. Merged with network_alerts in network_alerts_view.';
@
ALTER TABLE `engaged_network_alerts`
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this alert',
  MODIFY COLUMN `rowid` COMMENT 'Unique identifier for this alert row (UUID v4)',
  MODIFY COLUMN `local_network_id` COMMENT 'ntopng internal identifier of the local network subnet',
  MODIFY COLUMN `alert_id` COMMENT 'Alert type identifier (maps to ntopng alert type enum)',
  MODIFY COLUMN `alert_status` COMMENT 'Alert lifecycle status (0=engaged/active, 1=released/archived)',
  MODIFY COLUMN `interface_id` COMMENT 'ntopng interface identifier; 65535 means system/global scope',
  MODIFY COLUMN `name` COMMENT 'CIDR notation or user-defined name of the network (e.g. 192.168.1.0/24)',
  MODIFY COLUMN `alias` COMMENT 'User-defined alias for the network',
  MODIFY COLUMN `tstamp` COMMENT 'Timestamp when the alert was first triggered (alert start time)',
  MODIFY COLUMN `tstamp_end` COMMENT 'Timestamp when the alert was resolved (zero/epoch if still active)',
  MODIFY COLUMN `severity` COMMENT 'Alert severity level (maps to ntopng AlertLevel enum)',
  MODIFY COLUMN `score` COMMENT 'Numeric risk/impact score associated with this alert',
  MODIFY COLUMN `granularity` COMMENT 'Periodic check interval that triggered the alert (e.g. 1=1min, 2=5min)',
  MODIFY COLUMN `counter` COMMENT 'Number of consecutive intervals this alert condition has been detected',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the alert',
  MODIFY COLUMN `json` COMMENT 'Additional alert context and metadata as a JSON blob',
  MODIFY COLUMN `user_label` COMMENT 'User-defined free-text label applied to this alert',
  MODIFY COLUMN `user_label_tstamp` COMMENT 'Timestamp when user_label was last set',
  MODIFY COLUMN `alert_category` COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `require_attention` COMMENT 'True if this alert has been flagged as requiring manual attention';
@

CREATE TABLE IF NOT EXISTS `as_alerts` (
`rowid` UUID,
`asn` UInt32,
`alert_id` UInt32,
`alert_status` UInt8,
`interface_id` UInt16 DEFAULT 65535,
`name` String,
`alias` String,
`tstamp` DateTime,
`tstamp_end` DateTime,
`severity` UInt8,
`score` UInt16,
`granularity` UInt8,
`counter` UInt32,
`description` String,
`json` String,
`user_label` String,
`user_label_tstamp` DateTime,
`alert_category` UInt8,
`require_attention` Boolean,
`ntopng_instance_name` LowCardinality(String),
`issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)'
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(tstamp) ORDER BY (tstamp);
@
ALTER TABLE `as_alerts` ADD COLUMN IF NOT EXISTS `ntopng_instance_name` LowCardinality(String);
@
ALTER TABLE `as_alerts` ADD COLUMN IF NOT EXISTS `issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)';
@
ALTER TABLE `as_alerts` MODIFY COMMENT 'Historical alerts associated with Autonomous Systems (identified by ASN). See engaged_as_alerts for currently-firing alerts and as_alerts_view to query both together.';
@
ALTER TABLE `as_alerts`
  MODIFY COLUMN `rowid` COMMENT 'Unique identifier for this alert row (UUID v4)',
  MODIFY COLUMN `asn` COMMENT 'Autonomous System Number that triggered the alert',
  MODIFY COLUMN `alert_id` COMMENT 'Alert type identifier (maps to ntopng alert type enum)',
  MODIFY COLUMN `alert_status` COMMENT 'Alert lifecycle status (0=engaged/active, 1=released/archived)',
  MODIFY COLUMN `interface_id` COMMENT 'ntopng interface identifier; 65535 means system/global scope',
  MODIFY COLUMN `name` COMMENT 'AS name/description (from WHOIS or user configuration)',
  MODIFY COLUMN `alias` COMMENT 'User-defined alias for this AS',
  MODIFY COLUMN `tstamp` COMMENT 'Timestamp when the alert was first triggered (alert start time)',
  MODIFY COLUMN `tstamp_end` COMMENT 'Timestamp when the alert was resolved (zero/epoch if still active)',
  MODIFY COLUMN `severity` COMMENT 'Alert severity level (maps to ntopng AlertLevel enum)',
  MODIFY COLUMN `score` COMMENT 'Numeric risk/impact score associated with this alert',
  MODIFY COLUMN `granularity` COMMENT 'Periodic check interval that triggered the alert (e.g. 1=1min, 2=5min)',
  MODIFY COLUMN `counter` COMMENT 'Number of consecutive intervals this alert condition has been detected',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the alert',
  MODIFY COLUMN `json` COMMENT 'Additional alert context and metadata as a JSON blob',
  MODIFY COLUMN `user_label` COMMENT 'User-defined free-text label applied to this alert',
  MODIFY COLUMN `user_label_tstamp` COMMENT 'Timestamp when user_label was last set',
  MODIFY COLUMN `alert_category` COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `require_attention` COMMENT 'True if this alert has been flagged as requiring manual attention',
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this alert';
@

DROP TABLE IF EXISTS `engaged_as_alerts`;
@
CREATE TABLE `engaged_as_alerts` (
`rowid` UUID,
`asn` UInt32,
`alert_id` UInt32,
`alert_status` UInt8,
`interface_id` UInt16 DEFAULT 65535,
`name` String,
`alias` String,
`tstamp` DateTime,
`tstamp_end` DateTime,
`severity` UInt8,
`score` UInt16,
`granularity` UInt8,
`counter` UInt32,
`description` String,
`json` String,
`user_label` String,
`user_label_tstamp` DateTime,
`alert_category` UInt8,
`require_attention` Boolean,
`ntopng_instance_name` LowCardinality(String),
`issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)'
) ENGINE = Memory;
@
ALTER TABLE `engaged_as_alerts` MODIFY COMMENT 'In-memory table holding currently active (engaged) Autonomous System alerts. Rows are inserted when an alert fires and removed when resolved. Merged with as_alerts in as_alerts_view.';
@
ALTER TABLE `engaged_as_alerts`
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this alert',
  MODIFY COLUMN `rowid` COMMENT 'Unique identifier for this alert row (UUID v4)',
  MODIFY COLUMN `asn` COMMENT 'Autonomous System Number that triggered the alert',
  MODIFY COLUMN `alert_id` COMMENT 'Alert type identifier (maps to ntopng alert type enum)',
  MODIFY COLUMN `alert_status` COMMENT 'Alert lifecycle status (0=engaged/active, 1=released/archived)',
  MODIFY COLUMN `interface_id` COMMENT 'ntopng interface identifier; 65535 means system/global scope',
  MODIFY COLUMN `name` COMMENT 'AS name/description (from WHOIS or user configuration)',
  MODIFY COLUMN `alias` COMMENT 'User-defined alias for this AS',
  MODIFY COLUMN `tstamp` COMMENT 'Timestamp when the alert was first triggered (alert start time)',
  MODIFY COLUMN `tstamp_end` COMMENT 'Timestamp when the alert was resolved (zero/epoch if still active)',
  MODIFY COLUMN `severity` COMMENT 'Alert severity level (maps to ntopng AlertLevel enum)',
  MODIFY COLUMN `score` COMMENT 'Numeric risk/impact score associated with this alert',
  MODIFY COLUMN `granularity` COMMENT 'Periodic check interval that triggered the alert (e.g. 1=1min, 2=5min)',
  MODIFY COLUMN `counter` COMMENT 'Number of consecutive intervals this alert condition has been detected',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the alert',
  MODIFY COLUMN `json` COMMENT 'Additional alert context and metadata as a JSON blob',
  MODIFY COLUMN `user_label` COMMENT 'User-defined free-text label applied to this alert',
  MODIFY COLUMN `user_label_tstamp` COMMENT 'Timestamp when user_label was last set',
  MODIFY COLUMN `alert_category` COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `require_attention` COMMENT 'True if this alert has been flagged as requiring manual attention';
@

CREATE TABLE IF NOT EXISTS `interface_alerts` (
`rowid` UUID,
`ifid` UInt8,
`alert_id` UInt32,
`alert_status` UInt8,
`interface_id` UInt16 DEFAULT 65535,
`subtype` String,
`name` String,
`alias` String,
`tstamp` DateTime,
`tstamp_end` DateTime,
`severity` UInt8,
`score` UInt16,
`granularity` UInt8,
`counter` UInt32,
`description` String,
`json` String,
`user_label` String,
`user_label_tstamp` DateTime,
`alert_category` UInt8,
`require_attention` Boolean,
`ntopng_instance_name` LowCardinality(String),
`issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)'
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(tstamp) ORDER BY (tstamp);
@
ALTER TABLE `interface_alerts`
  ADD COLUMN IF NOT EXISTS `ntopng_instance_name` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS alert_category UInt8,
  ADD COLUMN IF NOT EXISTS require_attention Boolean;
@
ALTER TABLE `interface_alerts` ADD COLUMN IF NOT EXISTS `issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)';
@
ALTER TABLE `interface_alerts` MODIFY COMMENT 'Historical alerts associated with monitored network interfaces. See engaged_interface_alerts for currently-firing alerts and interface_alerts_view to query both together.';
@
ALTER TABLE `interface_alerts`
  MODIFY COLUMN `rowid` COMMENT 'Unique identifier for this alert row (UUID v4)',
  MODIFY COLUMN `ifid` COMMENT 'ntopng internal interface index',
  MODIFY COLUMN `alert_id` COMMENT 'Alert type identifier (maps to ntopng alert type enum)',
  MODIFY COLUMN `alert_status` COMMENT 'Alert lifecycle status (0=engaged/active, 1=released/archived)',
  MODIFY COLUMN `interface_id` COMMENT 'ntopng interface identifier; 65535 means system/global scope',
  MODIFY COLUMN `subtype` COMMENT 'Alert sub-type string providing additional context',
  MODIFY COLUMN `name` COMMENT 'Interface name (e.g. eth0, wlan0)',
  MODIFY COLUMN `alias` COMMENT 'User-defined alias for the interface',
  MODIFY COLUMN `tstamp` COMMENT 'Timestamp when the alert was first triggered (alert start time)',
  MODIFY COLUMN `tstamp_end` COMMENT 'Timestamp when the alert was resolved (zero/epoch if still active)',
  MODIFY COLUMN `severity` COMMENT 'Alert severity level (maps to ntopng AlertLevel enum)',
  MODIFY COLUMN `score` COMMENT 'Numeric risk/impact score associated with this alert',
  MODIFY COLUMN `granularity` COMMENT 'Periodic check interval that triggered the alert (e.g. 1=1min, 2=5min)',
  MODIFY COLUMN `counter` COMMENT 'Number of consecutive intervals this alert condition has been detected',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the alert',
  MODIFY COLUMN `json` COMMENT 'Additional alert context and metadata as a JSON blob',
  MODIFY COLUMN `user_label` COMMENT 'User-defined free-text label applied to this alert',
  MODIFY COLUMN `user_label_tstamp` COMMENT 'Timestamp when user_label was last set',
  MODIFY COLUMN `alert_category` COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `require_attention` COMMENT 'True if this alert has been flagged as requiring manual attention',
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this alert';
@

DROP TABLE IF EXISTS `engaged_interface_alerts`;
@
CREATE TABLE `engaged_interface_alerts` (
`rowid` UUID,
`ifid` UInt8,
`alert_id` UInt32,
`alert_status` UInt8,
`interface_id` UInt16 DEFAULT 65535,
`subtype` String,
`name` String,
`alias` String,
`tstamp` DateTime,
`tstamp_end` DateTime,
`severity` UInt8,
`score` UInt16,
`granularity` UInt8,
`counter` UInt32,
`description` String,
`json` String,
`user_label` String,
`user_label_tstamp` DateTime,
`alert_category` UInt8,
`require_attention` Boolean,
`ntopng_instance_name` LowCardinality(String),
`issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)'
) ENGINE = Memory;
@
ALTER TABLE `engaged_interface_alerts` MODIFY COMMENT 'In-memory table holding currently active (engaged) interface alerts. Rows are inserted when an alert fires and removed when resolved. Merged with interface_alerts in interface_alerts_view.';
@
ALTER TABLE `engaged_interface_alerts`
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this alert',
  MODIFY COLUMN `rowid` COMMENT 'Unique identifier for this alert row (UUID v4)',
  MODIFY COLUMN `ifid` COMMENT 'ntopng internal interface index',
  MODIFY COLUMN `alert_id` COMMENT 'Alert type identifier (maps to ntopng alert type enum)',
  MODIFY COLUMN `alert_status` COMMENT 'Alert lifecycle status (0=engaged/active, 1=released/archived)',
  MODIFY COLUMN `interface_id` COMMENT 'ntopng interface identifier; 65535 means system/global scope',
  MODIFY COLUMN `subtype` COMMENT 'Alert sub-type string providing additional context',
  MODIFY COLUMN `name` COMMENT 'Interface name (e.g. eth0, wlan0)',
  MODIFY COLUMN `alias` COMMENT 'User-defined alias for the interface',
  MODIFY COLUMN `tstamp` COMMENT 'Timestamp when the alert was first triggered (alert start time)',
  MODIFY COLUMN `tstamp_end` COMMENT 'Timestamp when the alert was resolved (zero/epoch if still active)',
  MODIFY COLUMN `severity` COMMENT 'Alert severity level (maps to ntopng AlertLevel enum)',
  MODIFY COLUMN `score` COMMENT 'Numeric risk/impact score associated with this alert',
  MODIFY COLUMN `granularity` COMMENT 'Periodic check interval that triggered the alert (e.g. 1=1min, 2=5min)',
  MODIFY COLUMN `counter` COMMENT 'Number of consecutive intervals this alert condition has been detected',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the alert',
  MODIFY COLUMN `json` COMMENT 'Additional alert context and metadata as a JSON blob',
  MODIFY COLUMN `user_label` COMMENT 'User-defined free-text label applied to this alert',
  MODIFY COLUMN `user_label_tstamp` COMMENT 'Timestamp when user_label was last set',
  MODIFY COLUMN `alert_category` COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `require_attention` COMMENT 'True if this alert has been flagged as requiring manual attention';
@

CREATE TABLE IF NOT EXISTS `user_alerts` (
`rowid` UUID,
`alert_id` UInt32,
`alert_status` UInt8,
`interface_id` UInt16 DEFAULT 65535,
`user` String,
`tstamp` DateTime,
`tstamp_end` DateTime,
`severity` UInt8,
`score` UInt16,
`granularity` UInt8,
`counter` UInt32,
`description` String,
`json` String,
`user_label` String,
`user_label_tstamp` DateTime,
`alert_category` UInt8,
`require_attention` Boolean,
`ntopng_instance_name` LowCardinality(String),
`issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)'
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(tstamp) ORDER BY (tstamp);
@
ALTER TABLE `user_alerts`
  ADD COLUMN IF NOT EXISTS `ntopng_instance_name` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS alert_category UInt8,
  ADD COLUMN IF NOT EXISTS require_attention Boolean;
@
ALTER TABLE `user_alerts` ADD COLUMN IF NOT EXISTS `issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)';
@
ALTER TABLE `user_alerts` MODIFY COMMENT 'Historical alerts associated with ntopng-managed users. See engaged_user_alerts for currently-firing alerts and user_alerts_view to query both together.';
@
ALTER TABLE `user_alerts`
  MODIFY COLUMN `rowid` COMMENT 'Unique identifier for this alert row (UUID v4)',
  MODIFY COLUMN `alert_id` COMMENT 'Alert type identifier (maps to ntopng alert type enum)',
  MODIFY COLUMN `alert_status` COMMENT 'Alert lifecycle status (0=engaged/active, 1=released/archived)',
  MODIFY COLUMN `interface_id` COMMENT 'ntopng interface identifier; 65535 means system/global scope',
  MODIFY COLUMN `user` COMMENT 'ntopng username associated with this alert',
  MODIFY COLUMN `tstamp` COMMENT 'Timestamp when the alert was first triggered (alert start time)',
  MODIFY COLUMN `tstamp_end` COMMENT 'Timestamp when the alert was resolved (zero/epoch if still active)',
  MODIFY COLUMN `severity` COMMENT 'Alert severity level (maps to ntopng AlertLevel enum)',
  MODIFY COLUMN `score` COMMENT 'Numeric risk/impact score associated with this alert',
  MODIFY COLUMN `granularity` COMMENT 'Periodic check interval that triggered the alert (e.g. 1=1min, 2=5min)',
  MODIFY COLUMN `counter` COMMENT 'Number of consecutive intervals this alert condition has been detected',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the alert',
  MODIFY COLUMN `json` COMMENT 'Additional alert context and metadata as a JSON blob',
  MODIFY COLUMN `user_label` COMMENT 'User-defined free-text label applied to this alert',
  MODIFY COLUMN `user_label_tstamp` COMMENT 'Timestamp when user_label was last set',
  MODIFY COLUMN `alert_category` COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `require_attention` COMMENT 'True if this alert has been flagged as requiring manual attention',
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this alert';
@

DROP TABLE IF EXISTS `engaged_user_alerts`;
@
CREATE TABLE `engaged_user_alerts` (
`rowid` UUID,
`alert_id` UInt32,
`alert_status` UInt8,
`interface_id` UInt16 DEFAULT 65535,
`user` String,
`tstamp` DateTime,
`tstamp_end` DateTime,
`severity` UInt8,
`score` UInt16,
`granularity` UInt8,
`counter` UInt32,
`description` String,
`json` String,
`user_label` String,
`user_label_tstamp` DateTime,
`alert_category` UInt8,
`require_attention` Boolean,
`ntopng_instance_name` LowCardinality(String),
`issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)'
) ENGINE = Memory;
@
ALTER TABLE `engaged_user_alerts` MODIFY COMMENT 'In-memory table holding currently active (engaged) user alerts. Rows are inserted when an alert fires and removed when resolved. Merged with user_alerts in user_alerts_view.';
@
ALTER TABLE `engaged_user_alerts`
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this alert',
  MODIFY COLUMN `rowid` COMMENT 'Unique identifier for this alert row (UUID v4)',
  MODIFY COLUMN `alert_id` COMMENT 'Alert type identifier (maps to ntopng alert type enum)',
  MODIFY COLUMN `alert_status` COMMENT 'Alert lifecycle status (0=engaged/active, 1=released/archived)',
  MODIFY COLUMN `interface_id` COMMENT 'ntopng interface identifier; 65535 means system/global scope',
  MODIFY COLUMN `user` COMMENT 'ntopng username associated with this alert',
  MODIFY COLUMN `tstamp` COMMENT 'Timestamp when the alert was first triggered (alert start time)',
  MODIFY COLUMN `tstamp_end` COMMENT 'Timestamp when the alert was resolved (zero/epoch if still active)',
  MODIFY COLUMN `severity` COMMENT 'Alert severity level (maps to ntopng AlertLevel enum)',
  MODIFY COLUMN `score` COMMENT 'Numeric risk/impact score associated with this alert',
  MODIFY COLUMN `granularity` COMMENT 'Periodic check interval that triggered the alert (e.g. 1=1min, 2=5min)',
  MODIFY COLUMN `counter` COMMENT 'Number of consecutive intervals this alert condition has been detected',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the alert',
  MODIFY COLUMN `json` COMMENT 'Additional alert context and metadata as a JSON blob',
  MODIFY COLUMN `user_label` COMMENT 'User-defined free-text label applied to this alert',
  MODIFY COLUMN `user_label_tstamp` COMMENT 'Timestamp when user_label was last set',
  MODIFY COLUMN `alert_category` COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `require_attention` COMMENT 'True if this alert has been flagged as requiring manual attention';
@

CREATE TABLE IF NOT EXISTS `system_alerts` (
`rowid` UUID,
`alert_id` UInt32,
`alert_status` UInt8,
`interface_id` UInt16 DEFAULT 65535,
`name` String,
`tstamp` DateTime,
`tstamp_end` DateTime,
`severity` UInt8,
`score` UInt16,
`granularity` UInt8,
`counter` UInt32,
`description` String,
`json` String,
`user_label` String,
`user_label_tstamp` DateTime,
`alert_category` UInt8,
`require_attention` Boolean,
`ntopng_instance_name` LowCardinality(String),
`issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)'
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(tstamp) ORDER BY (tstamp);
@
ALTER TABLE `system_alerts`
  ADD COLUMN IF NOT EXISTS `ntopng_instance_name` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS alert_category UInt8,
  ADD COLUMN IF NOT EXISTS require_attention Boolean;
@
ALTER TABLE `system_alerts` ADD COLUMN IF NOT EXISTS `issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)';
@
ALTER TABLE `system_alerts` MODIFY COMMENT 'Historical system-level alerts (e.g. license issues, connectivity failures, internal subsystem events). See engaged_system_alerts for currently-firing alerts and system_alerts_view to query both together.';
@
ALTER TABLE `system_alerts`
  MODIFY COLUMN `rowid` COMMENT 'Unique identifier for this alert row (UUID v4)',
  MODIFY COLUMN `alert_id` COMMENT 'Alert type identifier (maps to ntopng alert type enum)',
  MODIFY COLUMN `alert_status` COMMENT 'Alert lifecycle status (0=engaged/active, 1=released/archived)',
  MODIFY COLUMN `interface_id` COMMENT 'ntopng interface identifier; 65535 means system/global scope',
  MODIFY COLUMN `name` COMMENT 'Name of the subsystem or component that generated the alert',
  MODIFY COLUMN `tstamp` COMMENT 'Timestamp when the alert was first triggered (alert start time)',
  MODIFY COLUMN `tstamp_end` COMMENT 'Timestamp when the alert was resolved (zero/epoch if still active)',
  MODIFY COLUMN `severity` COMMENT 'Alert severity level (maps to ntopng AlertLevel enum)',
  MODIFY COLUMN `score` COMMENT 'Numeric risk/impact score associated with this alert',
  MODIFY COLUMN `granularity` COMMENT 'Periodic check interval that triggered the alert (e.g. 1=1min, 2=5min)',
  MODIFY COLUMN `counter` COMMENT 'Number of consecutive intervals this alert condition has been detected',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the alert',
  MODIFY COLUMN `json` COMMENT 'Additional alert context and metadata as a JSON blob',
  MODIFY COLUMN `user_label` COMMENT 'User-defined free-text label applied to this alert',
  MODIFY COLUMN `user_label_tstamp` COMMENT 'Timestamp when user_label was last set',
  MODIFY COLUMN `alert_category` COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `require_attention` COMMENT 'True if this alert has been flagged as requiring manual attention',
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this alert';
@

DROP TABLE IF EXISTS `engaged_system_alerts`;
@
CREATE TABLE `engaged_system_alerts` (
`rowid` UUID,
`alert_id` UInt32,
`alert_status` UInt8,
`interface_id` UInt16 DEFAULT 65535,
`name` String,
`tstamp` DateTime,
`tstamp_end` DateTime,
`severity` UInt8,
`score` UInt16,
`granularity` UInt8,
`counter` UInt32,
`description` String,
`json` String,
`user_label` String,
`user_label_tstamp` DateTime,
`alert_category` UInt8,
`require_attention` Boolean,
`ntopng_instance_name` LowCardinality(String),
`issue_id` UInt64 DEFAULT 0 COMMENT 'Identifier of the issue this alert is linked to (0 if none)'
) ENGINE = Memory;
@
ALTER TABLE `engaged_system_alerts` MODIFY COMMENT 'In-memory table holding currently active (engaged) system alerts. Rows are inserted when an alert fires and removed when resolved. Merged with system_alerts in system_alerts_view.';
@
ALTER TABLE `engaged_system_alerts`
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this alert',
  MODIFY COLUMN `rowid` COMMENT 'Unique identifier for this alert row (UUID v4)',
  MODIFY COLUMN `alert_id` COMMENT 'Alert type identifier (maps to ntopng alert type enum)',
  MODIFY COLUMN `alert_status` COMMENT 'Alert lifecycle status (0=engaged/active, 1=released/archived)',
  MODIFY COLUMN `interface_id` COMMENT 'ntopng interface identifier; 65535 means system/global scope',
  MODIFY COLUMN `name` COMMENT 'Name of the subsystem or component that generated the alert',
  MODIFY COLUMN `tstamp` COMMENT 'Timestamp when the alert was first triggered (alert start time)',
  MODIFY COLUMN `tstamp_end` COMMENT 'Timestamp when the alert was resolved (zero/epoch if still active)',
  MODIFY COLUMN `severity` COMMENT 'Alert severity level (maps to ntopng AlertLevel enum)',
  MODIFY COLUMN `score` COMMENT 'Numeric risk/impact score associated with this alert',
  MODIFY COLUMN `granularity` COMMENT 'Periodic check interval that triggered the alert (e.g. 1=1min, 2=5min)',
  MODIFY COLUMN `counter` COMMENT 'Number of consecutive intervals this alert condition has been detected',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the alert',
  MODIFY COLUMN `json` COMMENT 'Additional alert context and metadata as a JSON blob',
  MODIFY COLUMN `user_label` COMMENT 'User-defined free-text label applied to this alert',
  MODIFY COLUMN `user_label_tstamp` COMMENT 'Timestamp when user_label was last set',
  MODIFY COLUMN `alert_category` COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
  MODIFY COLUMN `require_attention` COMMENT 'True if this alert has been flagged as requiring manual attention';
@

/* Remove */
DROP TABLE IF EXISTS `aggregated_flows`;
@
CREATE TABLE IF NOT EXISTS `hourly_flows` (
`FLOW_ID` UInt64,
`IP_PROTOCOL_VERSION` UInt8,
`FIRST_SEEN` DateTime,
`LAST_SEEN` DateTime,
`VLAN_ID` UInt16,
`PACKETS` UInt32,
`TOTAL_BYTES` UInt64,
`SRC2DST_BYTES` UInt64 /* Total */,
`DST2SRC_BYTES` UInt64 /* Total */,
`SCORE` UInt16 /* Total score */,
`PROTOCOL` UInt8,
`IPV4_SRC_ADDR` UInt32,
`IPV6_SRC_ADDR` IPv6,
`IPV4_DST_ADDR` UInt32,
`IPV6_DST_ADDR` IPv6,
`IP_DST_PORT` UInt16,
`L7_PROTO` UInt16,
`L7_PROTO_MASTER` UInt16,
`NUM_FLOWS` UInt32 /* Total number of flows that have been aggregated */,
`FLOW_RISK` UInt64 /* OS of flow risk */,
`SRC_MAC` UInt64,
`DST_MAC` UInt64,
`PROBE_IP` IPv6,
`EXPORTER_SITE` UInt16,
`NEXT_HOP_IP` IPv6,
`NEXT_HOP_SITE` UInt16,
`NTOPNG_INSTANCE_NAME` String,
`SRC_COUNTRY_CODE` UInt16,
`DST_COUNTRY_CODE` UInt16,
`SRC_ASN` UInt32,
`DST_ASN` UInt32,
`INPUT_SNMP` UInt32,
`OUTPUT_SNMP` UInt32,
`SRC_NETWORK_ID` UInt32,
`DST_NETWORK_ID` UInt32,
`SRC_LABEL` String,
`DST_LABEL` String,
`INTERFACE_ID` UInt16,
`CLIENT_LOCATION` UInt8,
`SERVER_LOCATION` UInt8
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(FIRST_SEEN) ORDER BY (FIRST_SEEN, IPV4_SRC_ADDR, IPV4_DST_ADDR);
@
ALTER TABLE `hourly_flows`
  ADD COLUMN IF NOT EXISTS `NTOPNG_INSTANCE_NAME` String,
  ADD COLUMN IF NOT EXISTS SRC_LABEL String,
  ADD COLUMN IF NOT EXISTS DST_LABEL String,
  ADD COLUMN IF NOT EXISTS INTERFACE_ID UInt16,
  ADD COLUMN IF NOT EXISTS CLIENT_LOCATION UInt8,
  ADD COLUMN IF NOT EXISTS SERVER_LOCATION UInt8,
  ADD COLUMN IF NOT EXISTS L7_CATEGORY UInt16,
  ADD COLUMN IF NOT EXISTS `SRC_HOST_POOL_ID` UInt16,
  ADD COLUMN IF NOT EXISTS `DST_HOST_POOL_ID` UInt16,
  ADD COLUMN IF NOT EXISTS `SRC2DST_PACKETS` UInt32,
  ADD COLUMN IF NOT EXISTS `DST2SRC_PACKETS` UInt32,
  ADD COLUMN IF NOT EXISTS `EXPORTER_SITE` UInt16,
  ADD COLUMN IF NOT EXISTS `NEXT_HOP_SITE` UInt16,
  ADD COLUMN IF NOT EXISTS `NEXT_HOP_IP` IPv6,
  ADD COLUMN IF NOT EXISTS `PROBE_IP` IPv6;
@
ALTER TABLE `hourly_flows` MODIFY COMMENT 'Hourly aggregated flow summaries. Multiple raw flows sharing the same 5-tuple are collapsed into one row per hour with summed byte/packet counters and OR-ed risk bitmaps. Used for long-term trend analysis and reduced-resolution historical queries.';
@
ALTER TABLE `hourly_flows`
  MODIFY COLUMN `FLOW_ID` COMMENT 'Unique flow identifier assigned by ntopng',
  MODIFY COLUMN `IP_PROTOCOL_VERSION` COMMENT 'IP version: 4 for IPv4, 6 for IPv6',
  MODIFY COLUMN `FIRST_SEEN` COMMENT 'Timestamp of the first packet of the flow',
  MODIFY COLUMN `LAST_SEEN` COMMENT 'Timestamp of the last packet of the flow',
  MODIFY COLUMN `VLAN_ID` COMMENT '802.1Q VLAN tag (0 if untagged)',
  MODIFY COLUMN `PACKETS` COMMENT 'Total packet count in both directions',
  MODIFY COLUMN `TOTAL_BYTES` COMMENT 'Total bytes transferred in both directions',
  MODIFY COLUMN `SRC2DST_BYTES` COMMENT 'Bytes sent from client (source) to server (destination)',
  MODIFY COLUMN `DST2SRC_BYTES` COMMENT 'Bytes sent from server (destination) to client (source)',
  MODIFY COLUMN `SCORE` COMMENT 'Composite flow risk/security score',
  MODIFY COLUMN `PROTOCOL` COMMENT 'IP transport protocol number (6=TCP, 17=UDP, 1=ICMP, etc.)',
  MODIFY COLUMN `IPV4_SRC_ADDR` COMMENT 'Source IPv4 address as a 32-bit integer; 0 for IPv6 flows',
  MODIFY COLUMN `IPV6_SRC_ADDR` COMMENT 'Source IPv6 address; all-zeros for IPv4 flows',
  MODIFY COLUMN `IPV4_DST_ADDR` COMMENT 'Destination IPv4 address as a 32-bit integer; 0 for IPv6 flows',
  MODIFY COLUMN `IPV6_DST_ADDR` COMMENT 'Destination IPv6 address; all-zeros for IPv4 flows',
  MODIFY COLUMN `IP_DST_PORT` COMMENT 'Destination (server) port number',
  MODIFY COLUMN `L7_PROTO` COMMENT 'nDPI layer-7 application protocol identifier',
  MODIFY COLUMN `L7_PROTO_MASTER` COMMENT 'nDPI master/carrier protocol ID (e.g. TLS when L7_PROTO is HTTPS)',
  MODIFY COLUMN `NUM_FLOWS` COMMENT 'Number of raw flows aggregated into this hourly summary row',
  MODIFY COLUMN `FLOW_RISK` COMMENT 'Bitmap of nDPI flow risk flags (each bit represents a distinct risk)',
  MODIFY COLUMN `SRC_MAC` COMMENT 'Source MAC address encoded as a 64-bit integer',
  MODIFY COLUMN `DST_MAC` COMMENT 'Destination MAC address encoded as a 64-bit integer',
  MODIFY COLUMN `PROBE_IP` COMMENT 'IPv4 or IPv6 address of the NetFlow/IPFIX exporter (probe); IPv4 addresses are stored as IPv4-mapped IPv6 (::ffff:a.b.c.d)',
  MODIFY COLUMN `EXPORTER_SITE` COMMENT 'Site/location identifier of the flow exporter',
  MODIFY COLUMN `NEXT_HOP_IP` COMMENT 'IPv4 or IPv6 address of the next hop router for this flow; IPv4 addresses are stored as IPv4-mapped IPv6 (::ffff:a.b.c.d)',
  MODIFY COLUMN `NEXT_HOP_SITE` COMMENT 'Site/location identifier of the flow next hop',
  MODIFY COLUMN `NTOPNG_INSTANCE_NAME` COMMENT 'Hostname/name of the ntopng instance that captured this flow',
  MODIFY COLUMN `SRC_COUNTRY_CODE` COMMENT 'Source IP geo-country: two ASCII letters packed into a UInt16 (high byte = first letter)',
  MODIFY COLUMN `DST_COUNTRY_CODE` COMMENT 'Destination IP geo-country: two ASCII letters packed into a UInt16 (high byte = first letter)',
  MODIFY COLUMN `SRC_ASN` COMMENT 'Autonomous System Number of the source IP',
  MODIFY COLUMN `DST_ASN` COMMENT 'Autonomous System Number of the destination IP',
  MODIFY COLUMN `INPUT_SNMP` COMMENT 'SNMP input interface index exported via NetFlow/IPFIX',
  MODIFY COLUMN `OUTPUT_SNMP` COMMENT 'SNMP output interface index exported via NetFlow/IPFIX',
  MODIFY COLUMN `SRC_NETWORK_ID` COMMENT 'ntopng local-network ID for the source IP (0 if not a known local network)',
  MODIFY COLUMN `DST_NETWORK_ID` COMMENT 'ntopng local-network ID for the destination IP (0 if not a known local network)',
  MODIFY COLUMN `SRC_LABEL` COMMENT 'Resolved hostname or user-defined label for the source host',
  MODIFY COLUMN `DST_LABEL` COMMENT 'Resolved hostname or user-defined label for the destination host',
  MODIFY COLUMN `INTERFACE_ID` COMMENT 'ntopng internal interface identifier',
  MODIFY COLUMN `CLIENT_LOCATION` COMMENT 'Client host location type (local LAN, remote, etc.)',
  MODIFY COLUMN `SERVER_LOCATION` COMMENT 'Server host location type (local LAN, remote, etc.)',
  MODIFY COLUMN `L7_CATEGORY` COMMENT 'nDPI application category identifier',
  MODIFY COLUMN `SRC_HOST_POOL_ID` COMMENT 'ntopng host-pool ID of the source host',
  MODIFY COLUMN `DST_HOST_POOL_ID` COMMENT 'ntopng host-pool ID of the destination host',
  MODIFY COLUMN `SRC2DST_PACKETS` COMMENT 'Packet count from client (source) to server (destination)',
  MODIFY COLUMN `DST2SRC_PACKETS` COMMENT 'Packet count from server (destination) to client (source)';
@

/* VS */

CREATE TABLE IF NOT EXISTS `vulnerability_scan_data` (
`HOST` String,
`SCAN_TYPE` String,
`LAST_SCAN` DateTime,
`JSON_INFO` String,
`VS_RESULT_FILE` String,
`ntopng_instance_name` LowCardinality(String)
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(LAST_SCAN) ORDER BY (LAST_SCAN, HOST, SCAN_TYPE);
@
ALTER TABLE `vulnerability_scan_data` ADD COLUMN IF NOT EXISTS `ntopng_instance_name` LowCardinality(String);
@
ALTER TABLE `vulnerability_scan_data` MODIFY COMMENT 'Per-host vulnerability scan results produced by the ntopng Vulnerability Scanner (VS) module. Each row stores the latest scan output for a given host and scan type as a JSON blob.';
@
ALTER TABLE `vulnerability_scan_data`
  MODIFY COLUMN `HOST` COMMENT 'IP address or hostname of the scanned target',
  MODIFY COLUMN `SCAN_TYPE` COMMENT 'Type of vulnerability scan performed (e.g. nmap, openvas)',
  MODIFY COLUMN `LAST_SCAN` COMMENT 'Timestamp of when this scan was last performed',
  MODIFY COLUMN `JSON_INFO` COMMENT 'Full scan results as a JSON blob',
  MODIFY COLUMN `VS_RESULT_FILE` COMMENT 'Path to the raw scan result file on disk',
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that performed this scan';
@

CREATE TABLE IF NOT EXISTS `vulnerability_scan_report` (
`REPORT_NAME` String,
`REPORT_DATE` DateTime,
`REPORT_JSON_INFO` String,
`NUM_SCANNED_HOSTS` UInt32,
`NUM_CVES` UInt32,
`NUM_TCP_PORTS` UInt32,
`NUM_UDP_PORTS` UInt32,
`ntopng_instance_name` LowCardinality(String)
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(REPORT_DATE) ORDER BY (REPORT_DATE);
@
ALTER TABLE `vulnerability_scan_report` ADD COLUMN IF NOT EXISTS `ntopng_instance_name` LowCardinality(String);
@
ALTER TABLE `vulnerability_scan_report` MODIFY COMMENT 'Summary reports of completed vulnerability scans. Each row represents one scan report with aggregate counts of scanned hosts, CVEs found, and open TCP/UDP ports.';
@
ALTER TABLE `vulnerability_scan_report`
  MODIFY COLUMN `REPORT_NAME` COMMENT 'User-defined name for this vulnerability scan report',
  MODIFY COLUMN `REPORT_DATE` COMMENT 'Timestamp when the report was generated',
  MODIFY COLUMN `REPORT_JSON_INFO` COMMENT 'Full report metadata and summary as a JSON blob',
  MODIFY COLUMN `NUM_SCANNED_HOSTS` COMMENT 'Number of hosts scanned in this report',
  MODIFY COLUMN `NUM_CVES` COMMENT 'Total number of CVEs identified across all scanned hosts',
  MODIFY COLUMN `NUM_TCP_PORTS` COMMENT 'Total number of open TCP ports found across all scanned hosts',
  MODIFY COLUMN `NUM_UDP_PORTS` COMMENT 'Total number of open UDP ports found across all scanned hosts',
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that generated this report';
@

CREATE TABLE IF NOT EXISTS `mitre_table_info` (
`ALERT_ID` UInt16,
`ENTITY_ID` UInt16,
`TACTIC` UInt16,
`TECHNIQUE` UInt16,
`SUB_TECHNIQUE` UInt16,
`MITRE_ID` String
) ENGINE = ReplacingMergeTree() PRIMARY KEY (ALERT_ID, ENTITY_ID) ORDER BY (ALERT_ID, ENTITY_ID);
@
ALTER TABLE `mitre_table_info` MODIFY COMMENT 'Mapping of ntopng alert IDs and entity types to MITRE ATT&CK tactics, techniques, and sub-techniques. Joined by host_alerts_view and flow_alerts_view to enrich alert rows with ATT&CK context.';
@
ALTER TABLE `mitre_table_info`
  MODIFY COLUMN `ALERT_ID` COMMENT 'ntopng alert type ID that maps to this MITRE entry',
  MODIFY COLUMN `ENTITY_ID` COMMENT 'ntopng entity type ID (e.g. 1=host, 4=flow) for this mapping',
  MODIFY COLUMN `TACTIC` COMMENT 'MITRE ATT&CK tactic identifier',
  MODIFY COLUMN `TECHNIQUE` COMMENT 'MITRE ATT&CK technique identifier',
  MODIFY COLUMN `SUB_TECHNIQUE` COMMENT 'MITRE ATT&CK sub-technique identifier (0 if none)',
  MODIFY COLUMN `MITRE_ID` COMMENT 'MITRE ATT&CK ID string (e.g. T1046, T1595.002)';
@

CREATE TABLE IF NOT EXISTS `l7_protocols` (
`PROTO_ID` UInt16,
`PROTO_NAME` String,
`CATEGORY_ID` UInt16,
`CATEGORY_NAME` String,
`BREED` String
) ENGINE = ReplacingMergeTree() PRIMARY KEY (PROTO_ID) ORDER BY (PROTO_ID);
@
ALTER TABLE `l7_protocols` MODIFY COMMENT 'Lookup table mapping nDPI protocol IDs to their human-readable names, categories, and breeds. Populated at ntopng startup and used to enrich flow queries with application-layer protocol labels.';
@
ALTER TABLE `l7_protocols`
  MODIFY COLUMN `PROTO_ID` COMMENT 'nDPI application protocol identifier, matches L7_PROTO and L7_PROTO_MASTER in the flows table',
  MODIFY COLUMN `PROTO_NAME` COMMENT 'Human-readable nDPI protocol name (e.g. TLS, HTTP, DNS)',
  MODIFY COLUMN `CATEGORY_ID` COMMENT 'nDPI protocol category identifier',
  MODIFY COLUMN `CATEGORY_NAME` COMMENT 'Human-readable nDPI category name (e.g. Web, Streaming, VPN)',
  MODIFY COLUMN `BREED` COMMENT 'nDPI protocol breed indicating trustworthiness (e.g. Safe, Unsafe, Fun, Unrated)';
@

CREATE TABLE IF NOT EXISTS `assets` (
`type` String,
`key` String,
`ifid` UInt8,
`ip` String DEFAULT '',
`mac` String,
`vlan` UInt16 DEFAULT 0,
`network` UInt16 DEFAULT 0,
`name` String DEFAULT '',
`device_type` UInt16 DEFAULT 0,
`manufacturer` String DEFAULT '',
`first_seen` DateTime,
`last_seen` DateTime,
`gateway_mac` String DEFAULT '',
`json_info` String DEFAULT '',
`version` UInt64,
`os_type` String DEFAULT '',
`model` String DEFAULT '',
`ntopng_instance_name` LowCardinality(String),
`vlans` Array(UInt16) DEFAULT []
) ENGINE = ReplacingMergeTree(version) PRIMARY KEY (`type`, `key`) ORDER BY (`type`, `key`);
@
ALTER TABLE `assets`
  ADD COLUMN IF NOT EXISTS `ntopng_instance_name` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS `os_type` String,
  ADD COLUMN IF NOT EXISTS `model` String;
@
ALTER TABLE `assets` ADD COLUMN IF NOT EXISTS `vlans` Array(UInt16) DEFAULT [];
@
ALTER TABLE `assets` MODIFY COLUMN `vlans` COMMENT 'VLANs on which the asset has been observed (the VLAN is not part of the key of a host asset, see vlan for the most recent one)';
@
ALTER TABLE `assets` MODIFY COMMENT 'Network asset inventory: one row per discovered or imported asset (host, MAC address, network device). Uses ReplacingMergeTree on version so that re-discovered assets update existing rows rather than creating duplicates. json_info holds additional metadata as a JSON blob.';
@
ALTER TABLE `assets`
  MODIFY COLUMN `type` COMMENT 'Asset category (e.g. host, mac, network_device)',
  MODIFY COLUMN `key` COMMENT 'Unique asset key within its type (e.g. IP address, MAC address)',
  MODIFY COLUMN `ifid` COMMENT 'ntopng interface on which this asset was observed',
  MODIFY COLUMN `ip` COMMENT 'IP address of the asset (empty if not applicable)',
  MODIFY COLUMN `mac` COMMENT 'MAC address of the asset',
  MODIFY COLUMN `vlan` COMMENT 'VLAN on which the asset has been observed last (0 if untagged), see vlans',
  MODIFY COLUMN `network` COMMENT 'ntopng local-network ID the asset belongs to',
  MODIFY COLUMN `name` COMMENT 'Resolved hostname or user-defined name',
  MODIFY COLUMN `device_type` COMMENT 'Device category/type (maps to ntopng DeviceType enum)',
  MODIFY COLUMN `manufacturer` COMMENT 'Hardware manufacturer derived from MAC OUI lookup',
  MODIFY COLUMN `first_seen` COMMENT 'Timestamp when this asset was first observed by ntopng',
  MODIFY COLUMN `last_seen` COMMENT 'Timestamp of the most recent observation of this asset',
  MODIFY COLUMN `gateway_mac` COMMENT 'MAC address of the gateway used to reach this asset',
  MODIFY COLUMN `json_info` COMMENT 'Additional asset metadata as a JSON blob (OS info, open ports, etc.)',
  MODIFY COLUMN `version` COMMENT 'Monotonically increasing version counter used by ReplacingMergeTree for deduplication',
  MODIFY COLUMN `os_type` COMMENT 'Operating system type detected for this asset',
  MODIFY COLUMN `model` COMMENT 'Hardware model string for this asset',
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that observed this asset';
@

CREATE TABLE IF NOT EXISTS `assets_journal` (
`ifid` UInt8,
`asset_type` LowCardinality(String),
`key` String,
`event_time` DateTime,
`created_time` DateTime,
`who` String,
`action` LowCardinality(String),
`subaction` LowCardinality(String) DEFAULT '',
`message_id` LowCardinality(String),
`message_values` String DEFAULT '',
`message` String DEFAULT '',
`ntopng_instance_name` LowCardinality(String)
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(`created_time`) ORDER BY (`ifid`, `key`, `event_time`);
@
ALTER TABLE `assets_journal` ADD COLUMN IF NOT EXISTS `subaction` LowCardinality(String) DEFAULT '' AFTER `action`;
@
ALTER TABLE `assets_journal` MODIFY COMMENT 'Journal of the assets: one row per event (a change of a field of an asset, an asset created or deleted, a manual note), with the time of the event, who caused it, the action and a message. Entries are deleted when a user deletes their assets, and after the retention days of the journal (preference). See doc/developers/README.assets_journal.md.';
@
ALTER TABLE `assets_journal`
  MODIFY COLUMN `ifid` COMMENT 'ntopng interface of the asset',
  MODIFY COLUMN `asset_type` COMMENT 'Type of the asset (host, mac, snmp, ...)',
  MODIFY COLUMN `key` COMMENT 'Key of the asset (as in the assets table)',
  MODIFY COLUMN `event_time` COMMENT 'Time of the event (seconds)',
  MODIFY COLUMN `created_time` COMMENT 'Time the entry has been written (seconds)',
  MODIFY COLUMN `who` COMMENT 'Who caused the event: ntopng, or the name of the user',
  MODIFY COLUMN `action` COMMENT 'Kind of event: Baseline, New, Update, Delete, Manual',
  MODIFY COLUMN `subaction` COMMENT 'What the event is about: os, tag, the name of a field of the asset (ip, mac, ...), empty for the asset as a whole',
  MODIFY COLUMN `message_id` COMMENT 'Template of the message (i18n key), empty for a plain text message',
  MODIFY COLUMN `message_values` COMMENT 'Values of the template of the message, as JSON',
  MODIFY COLUMN `message` COMMENT 'Plain text message, when there is no template',
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance that wrote the entry';
@

/* ISSUES */

CREATE TABLE IF NOT EXISTS `issues` (
`issue_id` UInt64 COMMENT 'Issue identifier, unique per ntopng instance',
`version` UInt64 COMMENT 'Row version (epoch msec of the last change): the row with the highest version is the current state',
`fingerprint` String COMMENT 'Key used to group alerts (signals) into this issue',
`alert_id` UInt32 COMMENT 'Alert type identifier of the signals (maps to ntopng alert type enum)',
`entity_id` UInt8 COMMENT 'Alert entity of the signals (maps to ntopng AlertEntity enum)',
`entity_val` String COMMENT 'Entity the issue refers to (e.g. host IP and VLAN, interface id, SNMP device)',
`ifids` Array(UInt16) COMMENT 'ntopng interfaces where signals of this issue were seen',
`status` UInt8 COMMENT 'Issue status (0=open, 1=resolved)',
`severity` UInt8 COMMENT 'Highest severity of the signals (maps to ntopng AlertLevel enum)',
`score` UInt16 COMMENT 'Highest score of the signals',
`alert_category` UInt8 COMMENT 'Alert category (maps to ntopng AlertCategory enum)',
`resolve_policy` UInt8 COMMENT 'How the issue is resolved (0=on alert release, 1=after a quiet period, 2=manually)',
`resolution` UInt8 COMMENT 'How the issue was resolved (0=not resolved, 1=alert released, 2=quiet period expired, 3=manually)',
`first_seen` DateTime COMMENT 'Time of the first signal',
`last_seen` DateTime COMMENT 'Time of the last signal',
`resolved_at` DateTime COMMENT 'Time the issue was resolved (zero if open)',
`signal_count` UInt64 COMMENT 'Number of signals (alerts) linked to this issue',
`tags_bitmap` UInt64 DEFAULT 0 COMMENT 'Union of the tags of the alerts of the issue (bit N = tag id N)',
`total_score` UInt64 DEFAULT 0 COMMENT 'Sum of the scores of the signals',
`peers_count` UInt32 COMMENT 'Number of distinct peers seen in the signals (e.g. scanned or contacted hosts)',
`peers_sample` String COMMENT 'JSON array with a sample of the peers',
`reopen_count` UInt16 COMMENT 'Number of times the issue was reopened after being resolved',
`ack_user` String COMMENT 'User who acknowledged the issue (empty if not acknowledged)',
`ack_tstamp` DateTime COMMENT 'Time the issue was acknowledged',
`assignee` String COMMENT 'User the issue is assigned to',
`suppressed_until` DateTime COMMENT 'Notifications for this issue are suppressed until this time',
`description` String COMMENT 'Human-readable description of the last signal',
`json` String COMMENT 'Additional issue context as a JSON blob',
`ntopng_instance_name` LowCardinality(String) COMMENT 'Name of the ntopng instance that owns this issue'
) ENGINE = ReplacingMergeTree(version) PARTITION BY toYYYYMM(first_seen) ORDER BY (ntopng_instance_name, issue_id);
@
ALTER TABLE `issues` MODIFY COMMENT 'Issues (problems) built on top of alerts: alerts with the same fingerprint are grouped into one issue with a status (open/resolved), acknowledgement, assignee and suppression. Every change inserts a new row with a higher version (ReplacingMergeTree): use FINAL or argMax(..., version) to read the current state. Alerts link to their issue through the issue_id column.';
@
ALTER TABLE `issues` ADD COLUMN IF NOT EXISTS `tags_bitmap` UInt64 DEFAULT 0 COMMENT 'Union of the tags of the alerts of the issue (bit N = tag id N)';
@
ALTER TABLE `issues` ADD COLUMN IF NOT EXISTS `total_score` UInt64 DEFAULT 0 COMMENT 'Sum of the scores of the signals';
@

CREATE TABLE IF NOT EXISTS `issue_events` (
`issue_id` UInt64 COMMENT 'Issue identifier (see issues.issue_id)',
`tstamp` DateTime COMMENT 'Time of the event',
`event` UInt8 COMMENT 'Event type (1=open, 2=update, 3=escalate, 4=resolve, 5=reopen, 6=acknowledge, 7=assign, 8=comment, 9=suppress, 10=severity changed by a user)',
`user` String COMMENT 'User who performed the action (empty for automatic events)',
`json` String COMMENT 'Event details as a JSON blob (e.g. comment text, previous and new severity)',
`ntopng_instance_name` LowCardinality(String) COMMENT 'Name of the ntopng instance that owns the issue'
) ENGINE = MergeTree() PARTITION BY toYYYYMM(tstamp) ORDER BY (ntopng_instance_name, issue_id, tstamp);
@
ALTER TABLE `issue_events` MODIFY COMMENT 'Append-only audit log of the issues: status changes and user actions (acknowledge, assign, comment, suppress). Used to build the issue timeline.';
@

CREATE TABLE IF NOT EXISTS `host_vulnerabilities` (
`source` LowCardinality(String) COMMENT 'External security source that reported the vulnerability (e.g. wazuh, see security_sources.lua)',
`synced_at` DateTime COMMENT 'Time of the copy of the source state this row belongs to: the pages read the last complete copy',
`ip` String COMMENT 'IP address of the host',
`agent_id` String COMMENT 'Identifier of the host in the source (e.g. the Wazuh agent ID)',
`host_name` String COMMENT 'Name of the host in the source (e.g. the Wazuh agent name)',
`vuln_id` String COMMENT 'Vulnerability identifier (e.g. CVE-2026-1234)',
`severity` LowCardinality(String) COMMENT 'Severity band: critical, high, medium, low or unknown',
`score` Float32 COMMENT 'CVSS base score (0 when unknown)',
`package_name` String COMMENT 'Vulnerable package',
`package_version` String COMMENT 'Installed version of the package',
`fixed_version` String COMMENT 'First version of the package without the vulnerability (empty when unknown)',
`detected_at` DateTime COMMENT 'When the source detected the vulnerability on the host',
`published_at` DateTime COMMENT 'When the vulnerability was published'
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(synced_at) ORDER BY (source, synced_at, ip, package_name, vuln_id) TTL synced_at + INTERVAL 7 DAY;
@
ALTER TABLE `host_vulnerabilities` MODIFY COMMENT 'Open vulnerabilities of the hosts reported by the external security sources (e.g. Wazuh), one row per host, vulnerability and package. Each sync writes a full copy of the source state with the same synced_at; the copies expire after 7 days.';
@

CREATE TABLE IF NOT EXISTS `host_services` (
`source` LowCardinality(String) COMMENT 'External security source that reported the service (e.g. wazuh, see security_sources.lua)',
`synced_at` DateTime COMMENT 'Time of the copy of the source state this row belongs to: the pages read the last complete copy',
`ip` String COMMENT 'IP address of the host',
`agent_id` String COMMENT 'Identifier of the host in the source (e.g. the Wazuh agent ID)',
`host_name` String COMMENT 'Name of the host in the source (e.g. the Wazuh agent name)',
`l4proto` LowCardinality(String) COMMENT 'tcp or udp',
`port` UInt16 COMMENT 'Port the service listens on',
`ip_version` UInt8 COMMENT '4 or 6',
`bind_address` String COMMENT 'Address the service listens on (0.0.0.0 or :: for all the addresses, 127.0.0.1 or ::1 for the host only)',
`process` String COMMENT 'Process listening on the port',
`pid` UInt32 COMMENT 'Process identifier (0 when unknown)'
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(synced_at) ORDER BY (source, synced_at, ip, l4proto, port) TTL synced_at + INTERVAL 7 DAY;
@
ALTER TABLE `host_services` MODIFY COMMENT 'Listening services of the hosts reported by the external security sources (e.g. Wazuh), one row per host, port, address and process. Each sync writes a full copy of the source state with the same synced_at; the copies expire after 7 days.';
@

/* VIEWS */

DROP VIEW IF EXISTS `active_monitoring_alerts_view`;
@
CREATE VIEW IF NOT EXISTS `active_monitoring_alerts_view` AS
SELECT rowid, alert_id, alert_status, interface_id, resolved_ip, resolved_name, measurement, measure_threshold, measure_value, tstamp, tstamp_end, severity, score, counter, description, json, user_label, user_label_tstamp, alert_category, require_attention, ntopng_instance_name, issue_id FROM `active_monitoring_alerts`
UNION ALL
SELECT rowid, alert_id, alert_status, interface_id, resolved_ip, resolved_name, measurement, measure_threshold, measure_value, tstamp, tstamp_end, severity, score, counter, description, json, user_label, user_label_tstamp, alert_category, require_attention, ntopng_instance_name, issue_id FROM `engaged_active_monitoring_alerts`

@

DROP VIEW IF EXISTS `mac_alerts_view`;
@
CREATE VIEW IF NOT EXISTS `mac_alerts_view` AS
SELECT rowid, alert_id, alert_status, interface_id, address, device_type, name, is_attacker, is_victim, tstamp, tstamp_end, severity, score, granularity, counter, description, json, user_label, user_label_tstamp, alert_category, require_attention, ntopng_instance_name, issue_id FROM `mac_alerts`
UNION ALL
SELECT rowid, alert_id, alert_status, interface_id, address, device_type, name, is_attacker, is_victim, tstamp, tstamp_end, severity, score, granularity, counter, description, json, user_label, user_label_tstamp, alert_category, require_attention, ntopng_instance_name, issue_id FROM `engaged_mac_alerts`

@

DROP VIEW IF EXISTS `snmp_alerts_view`;
@
CREATE VIEW IF NOT EXISTS `snmp_alerts_view` AS
SELECT rowid, alert_id, alert_status, interface_id, ip, port, name, port_name, tstamp, tstamp_end, severity, score, granularity, counter, description, json, user_label, user_label_tstamp, alert_category, require_attention, ntopng_instance_name, issue_id FROM `snmp_alerts`
UNION ALL
SELECT rowid, alert_id, alert_status, interface_id, ip, port, name, port_name, tstamp, tstamp_end, severity, score, granularity, counter, description, json, user_label, user_label_tstamp, alert_category, require_attention, ntopng_instance_name, issue_id FROM `engaged_snmp_alerts`

@

DROP VIEW IF EXISTS `network_alerts_view`;
@
CREATE VIEW IF NOT EXISTS `network_alerts_view` AS
SELECT rowid, local_network_id, alert_id, alert_status, interface_id, name, alias, tstamp, tstamp_end, severity, score, granularity, counter, description, json, user_label, user_label_tstamp, alert_category, require_attention, ntopng_instance_name, issue_id FROM `network_alerts`
UNION ALL
SELECT rowid, local_network_id, alert_id, alert_status, interface_id, name, alias, tstamp, tstamp_end, severity, score, granularity, counter, description, json, user_label, user_label_tstamp, alert_category, require_attention, ntopng_instance_name, issue_id FROM `engaged_network_alerts`

@

DROP VIEW IF EXISTS `as_alerts_view`;
@
CREATE VIEW IF NOT EXISTS `as_alerts_view` AS
SELECT rowid, asn, alert_id, alert_status, interface_id, name, alias, tstamp, tstamp_end, severity, score, granularity, counter, description, json, user_label, user_label_tstamp, alert_category, require_attention, ntopng_instance_name, issue_id FROM `as_alerts`
UNION ALL
SELECT rowid, asn, alert_id, alert_status, interface_id, name, alias, tstamp, tstamp_end, severity, score, granularity, counter, description, json, user_label, user_label_tstamp, alert_category, require_attention, ntopng_instance_name, issue_id FROM `engaged_as_alerts`

@

DROP VIEW IF EXISTS `interface_alerts_view`;
@
CREATE VIEW IF NOT EXISTS `interface_alerts_view` AS
SELECT rowid, ifid, alert_id, alert_status, interface_id, subtype, name, alias, tstamp, tstamp_end, severity, score, granularity, counter, description, json, user_label, user_label_tstamp, alert_category, require_attention, ntopng_instance_name, issue_id FROM `interface_alerts`
UNION ALL
SELECT rowid, ifid, alert_id, alert_status, interface_id, subtype, name, alias, tstamp, tstamp_end, severity, score, granularity, counter, description, json, user_label, user_label_tstamp, alert_category, require_attention, ntopng_instance_name, issue_id FROM `engaged_interface_alerts`

@

DROP VIEW IF EXISTS `user_alerts_view`;
@
CREATE VIEW IF NOT EXISTS `user_alerts_view` AS
SELECT rowid, alert_id, alert_status, interface_id, `user`, tstamp, tstamp_end, severity, score, granularity, counter, description, json, user_label, user_label_tstamp, alert_category, require_attention, ntopng_instance_name, issue_id FROM `user_alerts`
UNION ALL
SELECT rowid, alert_id, alert_status, interface_id, `user`, tstamp, tstamp_end, severity, score, granularity, counter, description, json, user_label, user_label_tstamp, alert_category, require_attention, ntopng_instance_name, issue_id FROM `engaged_user_alerts`

@

DROP VIEW IF EXISTS `system_alerts_view`;
@
CREATE VIEW IF NOT EXISTS `system_alerts_view` AS
SELECT rowid, alert_id, alert_status, interface_id, name, tstamp, tstamp_end, severity, score, granularity, counter, description, json, user_label, user_label_tstamp, alert_category, require_attention, ntopng_instance_name, issue_id FROM `system_alerts`
UNION ALL
SELECT rowid, alert_id, alert_status, interface_id, name, tstamp, tstamp_end, severity, score, granularity, counter, description, json, user_label, user_label_tstamp, alert_category, require_attention, ntopng_instance_name, issue_id FROM `engaged_system_alerts`

@

DROP VIEW IF EXISTS `host_alerts_view`;
@
CREATE VIEW IF NOT EXISTS `host_alerts_view` AS
SELECT
    ha.rowid,
    ha.alert_id,
    ha.alert_status,
    ha.interface_id,
    ha.ip_version,
    ha.ip,
    ha.vlan_id,
    ha.name,
    ha.is_attacker,
    ha.is_victim,
    ha.is_client,
    ha.is_server,
    ha.tstamp,
    ha.tstamp_end,
    ha.severity,
    ha.score,
    ha.granularity,
    ha.counter,
    ha.description,
    ha.json,
    ha.user_label,
    ha.user_label_tstamp,
    ha.host_pool_id,
    ha.network,
    ha.country,
    ha.alert_category,
    ha.require_attention,
    ha.tags_map,
    ha.ntopng_instance_name,
    ha.issue_id,
    mitre.TACTIC AS mitre_tactic,
    mitre.TECHNIQUE AS mitre_technique,
    mitre.SUB_TECHNIQUE AS mitre_subtechnique,
    mitre.MITRE_ID AS mitre_id
FROM
(
    SELECT rowid, alert_id, alert_status, interface_id, ip_version, ip, vlan_id, name, is_attacker, is_victim, is_client, is_server, tstamp, tstamp_end, severity, score, granularity, counter, description, json, user_label, user_label_tstamp, host_pool_id, network, country, alert_category, require_attention, tags_map, ntopng_instance_name, issue_id FROM `host_alerts`
    UNION ALL
    SELECT rowid, alert_id, alert_status, interface_id, ip_version, ip, vlan_id, name, is_attacker, is_victim, is_client, is_server, tstamp, tstamp_end, severity, score, granularity, counter, description, json, user_label, user_label_tstamp, host_pool_id, network, country, alert_category, require_attention, tags_map, ntopng_instance_name, issue_id FROM `engaged_host_alerts`
)
    AS ha
LEFT JOIN
    `mitre_table_info` AS mitre
ON
    (mitre.ENTITY_ID = 1 AND ha.alert_id = mitre.ALERT_ID);

@

DROP TABLE IF EXISTS `flow_alerts`;
@
DROP VIEW IF EXISTS `flow_alerts_view`;
@
CREATE VIEW IF NOT EXISTS `flow_alerts_view` AS
SELECT
    f.FLOW_ID AS rowid,
    f.IP_PROTOCOL_VERSION AS ip_version,
    f.FIRST_SEEN AS tstamp,
    f.FIRST_SEEN AS first_seen,
    f.LAST_SEEN AS tstamp_end,
    f.VLAN_ID AS vlan_id,
    f.PACKETS AS packets,
    f.TOTAL_BYTES AS total_bytes,
    f.SRC2DST_PACKETS AS cli2srv_pkts,
    f.DST2SRC_PACKETS AS srv2cli_pkts,
    f.SRC2DST_BYTES AS cli2srv_bytes,
    f.DST2SRC_BYTES AS srv2cli_bytes,
    f.SRC2DST_DSCP AS src2dst_dscp,
    f.DST2SRC_DSCP AS dst2src_dscp,
    f.PROTOCOL AS proto,
    IF(f.IPV4_SRC_ADDR != 0, IPv4NumToString(f.IPV4_SRC_ADDR), IPv6NumToString(f.IPV6_SRC_ADDR)) AS cli_ip,
    IF(f.IPV4_DST_ADDR != 0, IPv4NumToString(f.IPV4_DST_ADDR), IPv6NumToString(f.IPV6_DST_ADDR)) AS srv_ip,
    f.IP_SRC_PORT AS cli_port,
    f.IP_DST_PORT AS srv_port,
    f.L7_PROTO AS l7_proto,
    f.L7_PROTO_MASTER AS l7_master_proto,
    f.L7_CATEGORY AS l7_cat,
    f.NTOPNG_INSTANCE_NAME AS ntopng_instance_name,
    f.FLOW_RISK AS flow_risk_bitmap,
    f.INTERFACE_ID AS interface_id,
    f.STATUS AS alert_id,
    f.ALERT_STATUS AS alert_status,
    f.USER_LABEL AS user_label,
    f.USER_LABEL_TSTAMP AS user_label_tstamp,
    char(bitShiftRight(f.SRC_COUNTRY_CODE, 8), bitAnd(f.SRC_COUNTRY_CODE, 0xFF)) AS cli_country,
    char(bitShiftRight(f.DST_COUNTRY_CODE, 8), bitAnd(f.DST_COUNTRY_CODE, 0xFF)) AS srv_country,
    f.SRC_LABEL AS cli_name,
    f.DST_LABEL AS srv_name,
    f.SRC_ASN AS src_asn,
    f.DST_ASN AS dst_asn,
    f.SCORE AS score,
    f.SRC_HOST_POOL_ID AS cli_host_pool_id,
    f.DST_HOST_POOL_ID AS srv_host_pool_id,
    f.SRC_NETWORK_ID AS cli_network,
    f.DST_NETWORK_ID AS srv_network,
    f.SEVERITY AS severity,
    f.ALERT_JSON AS json,
    f.IS_CLI_ATTACKER AS is_cli_attacker,
    f.IS_CLI_VICTIM AS is_cli_victim,
    f.IS_SRV_ATTACKER AS is_srv_attacker,
    f.IS_SRV_VICTIM AS is_srv_victim,
    f.IS_CLI_BLACKLISTED AS cli_blacklisted,
    f.IS_SRV_BLACKLISTED AS srv_blacklisted,
    f.CLIENT_LOCATION AS cli_location,
    f.SERVER_LOCATION AS srv_location,
    f.ALERTS_MAP AS alerts_map,
    f.TAGS_MAP AS tags_map,
    f.SRC_TAGS_MAP AS src_tags_map,
    f.DST_TAGS_MAP AS dst_tags_map,
    f.INFO AS info,
    f.PROBE_IP AS probe_ip,
    f.SRC2DST_TCP_FLAGS AS src2dst_tcp_flags,
    f.DST2SRC_TCP_FLAGS AS dst2src_tcp_flags,
    f.INPUT_SNMP AS input_snmp,
    f.OUTPUT_SNMP AS output_snmp,
    f.ALERT_CATEGORY AS alert_category,
    f.MINOR_CONNECTION_STATE AS minor_connection_state,
    f.MAJOR_CONNECTION_STATE AS major_connection_state,
    f.REQUIRE_ATTENTION AS require_attention,
    mitre.TACTIC AS mitre_tactic,
    mitre.TECHNIQUE AS mitre_technique,
    mitre.SUB_TECHNIQUE AS mitre_subtechnique,
    mitre.MITRE_ID AS mitre_id
FROM `flows` AS f
LEFT JOIN `mitre_table_info` AS mitre
    ON (mitre.ENTITY_ID = 4 AND f.STATUS = mitre.ALERT_ID)
WHERE f.STATUS != 0
    AND f.IS_ALERT_DELETED != 1;

@

DROP VIEW IF EXISTS `all_alerts_view`;
@
CREATE VIEW IF NOT EXISTS `all_alerts_view` AS
SELECT 8 entity_id, interface_id, alert_id, alert_status, require_attention, tstamp, tstamp_end, severity, score, alert_category, ntopng_instance_name FROM `active_monitoring_alerts_view`
UNION ALL
SELECT 4 entity_id, INTERFACE_ID AS interface_id, STATUS AS alert_id, ALERT_STATUS AS alert_status, REQUIRE_ATTENTION AS require_attention, FIRST_SEEN AS tstamp, LAST_SEEN AS tstamp_end, SEVERITY AS severity, SCORE AS score, ALERT_CATEGORY AS alert_category, NTOPNG_INSTANCE_NAME AS ntopng_instance_name FROM `flows` WHERE (STATUS != 0 AND IS_ALERT_DELETED != 1)
UNION ALL
SELECT 1 entity_id, interface_id, alert_id, alert_status, require_attention, tstamp, tstamp_end, severity, score, alert_category, ntopng_instance_name FROM `host_alerts_view`
UNION ALL
SELECT 5 entity_id, interface_id, alert_id, alert_status, require_attention, tstamp, tstamp_end, severity, score, alert_category, ntopng_instance_name FROM `mac_alerts_view`
UNION ALL
SELECT 3 entity_id, interface_id, alert_id, alert_status, require_attention, tstamp, tstamp_end, severity, score, alert_category, ntopng_instance_name FROM `snmp_alerts_view`
UNION ALL
SELECT 2 entity_id, interface_id, alert_id, alert_status, require_attention, tstamp, tstamp_end, severity, score, alert_category, ntopng_instance_name FROM `network_alerts_view`
UNION ALL
SELECT 0 entity_id, interface_id, alert_id, alert_status, require_attention, tstamp, tstamp_end, severity, score, alert_category, ntopng_instance_name FROM `interface_alerts_view`
UNION ALL
SELECT 7 entity_id, interface_id, alert_id, alert_status, require_attention, tstamp, tstamp_end, severity, score, alert_category, ntopng_instance_name FROM `user_alerts_view`
UNION ALL
SELECT 9 entity_id, interface_id, alert_id, alert_status, require_attention, tstamp, tstamp_end, severity, score, alert_category, ntopng_instance_name FROM `system_alerts_view`
UNION ALL
SELECT 10 entity_id, interface_id, alert_id, alert_status, require_attention, tstamp, tstamp_end, severity, score, alert_category, ntopng_instance_name FROM `as_alerts_view`
;

@

/* IMPORTANT: keep in sync with db_schema_as_sqlite.sql */
CREATE TABLE IF NOT EXISTS `hourly_asn` (
`ID` UInt64,
`NTOPNG_INSTANCE_NAME` String,
`INTERFACE_ID` UInt16,
`IP_PROTOCOL_VERSION` UInt8,
`FIRST_SEEN` DateTime,
`LAST_SEEN` DateTime,
`SRC2DST_BYTES` UInt64,
`DST2SRC_BYTES` UInt64,
`TOTAL_BYTES` UInt64,
`SRC2DST_PACKETS` UInt32,
`DST2SRC_PACKETS` UInt32,
`SRC_ASN` UInt32,
`DST_ASN` UInt32,
`SRC_PEER_ASN` UInt32,
`DST_PEER_ASN` UInt32,
`PROBE_IP` IPv6,
`INPUT_SNMP` UInt32,
`OUTPUT_SNMP` UInt32,
`SRC_SITE_ID` UInt16,
`DST_SITE_ID` UInt16
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(FIRST_SEEN) ORDER BY (FIRST_SEEN, SRC_ASN, DST_ASN);
@
ALTER TABLE `hourly_asn`
  ADD COLUMN IF NOT EXISTS `NTOPNG_INSTANCE_NAME` String,
  ADD COLUMN IF NOT EXISTS `PROBE_IP` IPv6,
  ADD COLUMN IF NOT EXISTS `SRC_SITE_ID` UInt16,
  ADD COLUMN IF NOT EXISTS `DST_SITE_ID` UInt16;
@
ALTER TABLE `hourly_asn` MODIFY COMMENT 'Hourly aggregated traffic statistics per source/destination ASN pair. Used for autonomous-system level traffic analysis and BGP peer analytics. Partitioned by day on FIRST_SEEN.';
@
ALTER TABLE `hourly_asn`
  MODIFY COLUMN `ID` COMMENT 'Unique row identifier',
  MODIFY COLUMN `NTOPNG_INSTANCE_NAME` COMMENT 'Name of the ntopng instance that generated this record',
  MODIFY COLUMN `INTERFACE_ID` COMMENT 'ntopng interface identifier on which this traffic was observed',
  MODIFY COLUMN `IP_PROTOCOL_VERSION` COMMENT 'IP version: 4 for IPv4, 6 for IPv6',
  MODIFY COLUMN `FIRST_SEEN` COMMENT 'Start of the one-hour aggregation window',
  MODIFY COLUMN `LAST_SEEN` COMMENT 'End of the one-hour aggregation window',
  MODIFY COLUMN `SRC2DST_BYTES` COMMENT 'Bytes from source ASN to destination ASN in this hour',
  MODIFY COLUMN `DST2SRC_BYTES` COMMENT 'Bytes from destination ASN to source ASN in this hour',
  MODIFY COLUMN `TOTAL_BYTES` COMMENT 'Total bytes between the two ASNs in this hour',
  MODIFY COLUMN `SRC2DST_PACKETS` COMMENT 'Packets from source ASN to destination ASN in this hour',
  MODIFY COLUMN `DST2SRC_PACKETS` COMMENT 'Packets from destination ASN to source ASN in this hour',
  MODIFY COLUMN `SRC_ASN` COMMENT 'Autonomous System Number of the source',
  MODIFY COLUMN `DST_ASN` COMMENT 'Autonomous System Number of the destination',
  MODIFY COLUMN `SRC_PEER_ASN` COMMENT 'BGP peer ASN upstream of the source (EXPORTER_IPV4_ADDRESS)',
  MODIFY COLUMN `DST_PEER_ASN` COMMENT 'BGP peer ASN upstream of the destination',
  MODIFY COLUMN `PROBE_IP` COMMENT 'IPv4 or IPv6 address of the NetFlow/IPFIX exporter; IPv4 addresses are stored as IPv4-mapped IPv6 (::ffff:a.b.c.d)',
  MODIFY COLUMN `INPUT_SNMP` COMMENT 'SNMP input interface index from NetFlow/IPFIX',
  MODIFY COLUMN `OUTPUT_SNMP` COMMENT 'SNMP output interface index from NetFlow/IPFIX',
  MODIFY COLUMN `SRC_SITE_ID` COMMENT 'ntopng site ID associated with the source network (0 if none)',
  MODIFY COLUMN `DST_SITE_ID` COMMENT 'ntopng site ID associated with the destination network (0 if none)';
@
ALTER TABLE `hourly_asn` ADD COLUMN IF NOT EXISTS TOTAL_BYTES UInt64;

@

CREATE TABLE IF NOT EXISTS `hourly_pqc_assets` (
`FIRST_SEEN` DateTime,
`INTERFACE_ID` UInt16,
`NTOPNG_INSTANCE_NAME` String,
`IP_PROTOCOL_VERSION` UInt8,
`IPV4_ADDR` UInt32,
`IPV6_ADDR` IPv6,
`ROLE` UInt8,
`L7_PROTO` UInt16,
`L7_TRANSPORT_VERSION` String,
`NEGOTIATED_GROUP` String,
`PQC_STATE` UInt8,
`SERVER_PORT` UInt16,
`PROC_NAME` String,
`LAST_SEEN` DateTime,
`NUM_FLOWS` UInt32,
`BYTES_SENT` UInt64,
`BYTES_RCVD` UInt64,
`PEERS` AggregateFunction(uniq, IPv6),
`SNIS` AggregateFunction(groupUniqArray, String)
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(FIRST_SEEN) ORDER BY (INTERFACE_ID, IPV4_ADDR, IPV6_ADDR, FIRST_SEEN);
@
ALTER TABLE `hourly_pqc_assets` ADD COLUMN IF NOT EXISTS `SNIS` AggregateFunction(groupUniqArray, String);
@
ALTER TABLE `hourly_pqc_assets` MODIFY COMMENT 'Hourly post-quantum posture of the local hosts (assets): one row per local endpoint and role (client or server) of the TLS, QUIC, SSH and IPsec flows with a known post-quantum state, per hour of LAST_SEEN, filled by the hourly flow aggregation. Partitioned by day on FIRST_SEEN.';
@
ALTER TABLE `hourly_pqc_assets`
  MODIFY COLUMN `FIRST_SEEN` COMMENT 'First time a flow of this row was seen',
  MODIFY COLUMN `INTERFACE_ID` COMMENT 'ntopng interface identifier on which the flows were observed',
  MODIFY COLUMN `NTOPNG_INSTANCE_NAME` COMMENT 'Name of the ntopng instance that generated this record',
  MODIFY COLUMN `IP_PROTOCOL_VERSION` COMMENT 'IP version: 4 for IPv4, 6 for IPv6',
  MODIFY COLUMN `IPV4_ADDR` COMMENT 'IPv4 address of the local host (0 for IPv6)',
  MODIFY COLUMN `IPV6_ADDR` COMMENT 'IPv6 address of the local host (:: for IPv4)',
  MODIFY COLUMN `ROLE` COMMENT 'Role of the local host in the flows: 0 client, 1 server',
  MODIFY COLUMN `L7_PROTO` COMMENT 'nDPI protocol of the key exchange (TLS, QUIC, SSH or IPsec): master protocol of the flows, or their application protocol without master',
  MODIFY COLUMN `L7_TRANSPORT_VERSION` COMMENT 'Version of the encrypted protocol of the flows (e.g. TLSv1.3, SSHv2)',
  MODIFY COLUMN `NEGOTIATED_GROUP` COMMENT 'Key exchange group negotiated in the flows (TLS/QUIC group, SSH key exchange method, IKE key exchange methods)',
  MODIFY COLUMN `PQC_STATE` COMMENT 'Post-quantum state of the key exchange of the flows (ndpi-pro enum pqc_state, as flows.PQC_STATE)',
  MODIFY COLUMN `SERVER_PORT` COMMENT 'Port of the local host as server (0 when it is the client)',
  MODIFY COLUMN `PROC_NAME` COMMENT 'Process of the local host owning the flows (empty if unknown)',
  MODIFY COLUMN `LAST_SEEN` COMMENT 'Last time a flow of this row was seen (the rows of the flows that ended in the same hour are aggregated together)',
  MODIFY COLUMN `NUM_FLOWS` COMMENT 'Number of flows aggregated in this row',
  MODIFY COLUMN `BYTES_SENT` COMMENT 'Bytes sent by the local host in these flows',
  MODIFY COLUMN `BYTES_RCVD` COMMENT 'Bytes received by the local host in these flows',
  MODIFY COLUMN `PEERS` COMMENT 'Distinct peers of the local host in these flows (uniqState of their IPv6 or IPv4-mapped address, read with uniqMerge)',
  MODIFY COLUMN `SNIS` COMMENT 'Distinct server names (SNI) of the TLS and QUIC flows of this row (groupUniqArrayState of REQUESTED_SERVER_NAME, read with groupUniqArrayMerge)';
@

CREATE TABLE IF NOT EXISTS ai_chat_history (
    chat_id UUID,
    sequence UInt32,
    created_at DateTime,
    username String,
    message_role UInt8,
    message_content String,
    provider String,
    model String,
    completion_time_sec UInt32,
    tokens_per_second UInt32,
    artifact_json String DEFAULT '',
    evidence_json String DEFAULT '',
    context_summary String DEFAULT '',
    page_context String DEFAULT '',
    pinned UInt8 DEFAULT 0
) ENGINE = MergeTree() PARTITION BY toYYYYMMDD(created_at) ORDER BY (chat_id, sequence);
@
ALTER TABLE `ai_chat_history`
  ADD COLUMN IF NOT EXISTS context_summary String DEFAULT '',
  ADD COLUMN IF NOT EXISTS page_context String DEFAULT '',
  ADD COLUMN IF NOT EXISTS pinned UInt8 DEFAULT 0;
@
ALTER TABLE `ai_chat_history` MODIFY COMMENT 'Chat history table storing user and assistant messages for conversations';
@
ALTER TABLE `ai_chat_history`
  MODIFY COLUMN `chat_id` COMMENT 'Unique identifier for a chat session',
  MODIFY COLUMN `sequence` COMMENT 'Seq number to preserve message order within a chat',
  MODIFY COLUMN `created_at` COMMENT 'Message creation timestamp',
  MODIFY COLUMN `username` COMMENT 'Identifier of the user who created the chat',
  MODIFY COLUMN `message_role` COMMENT 'Role of message sender (user = 1, assistant = 2, summary = 3)',
  MODIFY COLUMN `message_content` COMMENT 'Raw message content (user input or assistant response)',
  MODIFY COLUMN `provider` COMMENT 'LLM provider used (local llm, anthropic, openAI)',
  MODIFY COLUMN `model` COMMENT 'Model name used for generation',
  MODIFY COLUMN `completion_time_sec` COMMENT 'Time taken to generate the assistant response (seconds)',
  MODIFY COLUMN `tokens_per_second` COMMENT 'Generation speed in tokens per second',
  MODIFY COLUMN `artifact_json` COMMENT 'JSON-encoded artifact spec (chart, ping, etc.) for assistant messages; empty for user messages',
  MODIFY COLUMN `evidence_json` COMMENT 'JSON audit trail of how the answer was produced: tool calls with inputs and result metadata',
  MODIFY COLUMN `context_summary` COMMENT 'Rolling incremental summary of the conversation up to this point (set only on summary rows where message_role = 3)',
  MODIFY COLUMN `page_context` COMMENT 'JSON describing the UI page/entity where the chat originated (e.g. {"page":"flow_details","ifid":0,"flow_key":123,"flow_hash_id":456})',
  MODIFY COLUMN `pinned` COMMENT '1 if this chat is pinned by the user, 0 otherwise';
@

CREATE TABLE IF NOT EXISTS ai_token_usage (
    chat_id           UUID,
    call_seq          UInt32,
    chat_title        String DEFAULT '',
    created_at        DateTime,
    username          String,
    call_type         LowCardinality(String),
    provider          LowCardinality(String),
    model             LowCardinality(String),
    prompt_tokens     UInt32,
    completion_tokens UInt32,
    completion_time_ms UInt32,
    tool_name         LowCardinality(String),
    tool_params       String
) ENGINE = MergeTree()
  PARTITION BY toYYYYMMDD(created_at)
  ORDER BY (username, chat_id, call_seq);
@
ALTER TABLE `ai_token_usage`
  ADD COLUMN IF NOT EXISTS `chat_id` UUID,
  ADD COLUMN IF NOT EXISTS `call_seq` UInt32,
  ADD COLUMN IF NOT EXISTS `chat_title` String DEFAULT '',
  ADD COLUMN IF NOT EXISTS `created_at` DateTime,
  ADD COLUMN IF NOT EXISTS `username` String,
  ADD COLUMN IF NOT EXISTS `call_type` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS `provider` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS `model` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS `prompt_tokens` UInt32,
  ADD COLUMN IF NOT EXISTS `completion_tokens` UInt32,
  ADD COLUMN IF NOT EXISTS `completion_time_ms` UInt32,
  ADD COLUMN IF NOT EXISTS `tool_name` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS `tool_params` String;
@
ALTER TABLE `ai_token_usage` MODIFY COMMENT 'Per-LLM-call token accounting for cost and usage analysis';
@
ALTER TABLE `ai_token_usage`
  MODIFY COLUMN `chat_id` COMMENT 'Links to ai_chat_history session',
  MODIFY COLUMN `call_seq` COMMENT 'Iteration index within the agentic loop (1-based)',
  MODIFY COLUMN `chat_title` COMMENT 'Title of the chat (first user message, populated only on call_seq=1 of sequence=1)',
  MODIFY COLUMN `created_at` COMMENT 'Timestamp of this LLM API call',
  MODIFY COLUMN `username` COMMENT 'User who owns the chat',
  MODIFY COLUMN `call_type` COMMENT 'initial_call | tool_followup | final_response | retry',
  MODIFY COLUMN `provider` COMMENT 'LLM provider (llm_local, llm_anthropic, llm_openai)',
  MODIFY COLUMN `model` COMMENT 'Model name used for this call',
  MODIFY COLUMN `prompt_tokens` COMMENT 'Tokens sent to the model (input)',
  MODIFY COLUMN `completion_tokens` COMMENT 'Tokens generated by the model (output)',
  MODIFY COLUMN `completion_time_ms` COMMENT 'Wall time for this LLM call in milliseconds',
  MODIFY COLUMN `tool_name` COMMENT 'Tool dispatched in this call (empty if not a tool call)',
  MODIFY COLUMN `tool_params` COMMENT 'Raw parameters passed to the tool (empty if not a tool call)';
@

CREATE TABLE IF NOT EXISTS ai_audit_log (
    timestamp      DateTime,
    username       String,
    triggered_by   LowCardinality(String),
    tool_name      LowCardinality(String),
    action_label   String,
    content        String,
    result         String,
    success        UInt8,
    chat_id        String DEFAULT ''
) ENGINE = MergeTree()
  PARTITION BY toYYYYMMDD(timestamp)
  ORDER BY (timestamp, username, tool_name);
@
ALTER TABLE `ai_audit_log`
  ADD COLUMN IF NOT EXISTS `timestamp` DateTime,
  ADD COLUMN IF NOT EXISTS `username` String,
  ADD COLUMN IF NOT EXISTS `triggered_by` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS `tool_name` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS `action_label` String,
  ADD COLUMN IF NOT EXISTS `content` String,
  ADD COLUMN IF NOT EXISTS `result` String,
  ADD COLUMN IF NOT EXISTS `success` UInt8,
  ADD COLUMN IF NOT EXISTS `chat_id` String DEFAULT '';
@
ALTER TABLE `ai_audit_log` MODIFY COMMENT 'Append-only audit log of mutating LLM-agent or user actions for accountability, RCA, and alert investigation';
@
ALTER TABLE `ai_audit_log`
  MODIFY COLUMN `timestamp` COMMENT 'When the action was performed',
  MODIFY COLUMN `username` COMMENT 'ntopng user who triggered or approved the action',
  MODIFY COLUMN `triggered_by` COMMENT 'llm = autonomous agent action inside chatbot | user = direct UI action without chatbot',
  MODIFY COLUMN `tool_name` COMMENT 'Logical action key: create_ai_policy | add_host_alert_exclusion | add_domain_alert_exclusion | add_certificate_alert_exclusion | add_active_monitoring_script',
  MODIFY COLUMN `action_label` COMMENT 'Human-readable one-line description of what was done (e.g. "Created policy: 192.168.2.38 >10 DNS/hr")',
  MODIFY COLUMN `content` COMMENT 'JSON-encoded input parameters passed to the action',
  MODIFY COLUMN `result` COMMENT 'JSON-encoded result or error returned by the action',
  MODIFY COLUMN `success` COMMENT '1 if the action succeeded, 0 if it failed',
  MODIFY COLUMN `chat_id` COMMENT 'Chat session that triggered the action (empty for direct user actions)';
@

CREATE TABLE IF NOT EXISTS ai_investigation_runs (
    run_id            String,
    name              LowCardinality(String),
    started_at        DateTime,
    finished_at       DateTime,
    triggered_by LowCardinality(String),
    username          String,
    status            LowCardinality(String),
    report_status     LowCardinality(String),
    result            String,
    error             String,
    iterations        UInt16,
    tool_calls        UInt16,
    prompt_tokens     UInt32,
    completion_tokens UInt32,
    steps_json        String,
    delivery          LowCardinality(String),
    delivery_error    String
) ENGINE = MergeTree()
  PARTITION BY toYYYYMM(started_at)
  ORDER BY (name, started_at)
  TTL started_at + INTERVAL 180 DAY;
@
ALTER TABLE `ai_investigation_runs` ADD COLUMN IF NOT EXISTS `steps_json` String AFTER `completion_tokens`;
@
ALTER TABLE `ai_investigation_runs` DROP COLUMN IF EXISTS `chat_id`;
@
ALTER TABLE `ai_investigation_runs` MODIFY COMMENT 'History of the runs of the nAnalyst investigations (scheduled or started by hand)';
@
ALTER TABLE `ai_investigation_runs`
  MODIFY COLUMN `run_id` COMMENT 'Unique id (UUID) of the run',
  MODIFY COLUMN `steps_json` COMMENT 'The tool calls of the run, in order, as JSON',
  MODIFY COLUMN `name` COMMENT 'Name of the investigation',
  MODIFY COLUMN `triggered_by` COMMENT 'schedule = started by the periodic script | manual = started from the page',
  MODIFY COLUMN `status` COMMENT 'ok = the agent answered | error = the run failed (see error)',
  MODIFY COLUMN `report_status` COMMENT 'FINDINGS = the agent found something to look at | NOTHING = it checked and found nothing',
  MODIFY COLUMN `result` COMMENT 'The report, in Markdown',
  MODIFY COLUMN `delivery` COMMENT 'sent = queued for the recipient | failed = recipient not found | none = not delivered (no recipient, or nothing to report)';
@

CREATE TABLE IF NOT EXISTS ai_model_prices (
    provider          LowCardinality(String),
    model             LowCardinality(String),
    input_price_usd   Float64 DEFAULT 0,
    output_price_usd  Float64 DEFAULT 0,
    updated_at        DateTime DEFAULT now()
) ENGINE = ReplacingMergeTree(updated_at)
  ORDER BY (provider, model);
@
ALTER TABLE `ai_model_prices`
  ADD COLUMN IF NOT EXISTS `provider` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS `model` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS `input_price_usd` Float64 DEFAULT 0,
  ADD COLUMN IF NOT EXISTS `output_price_usd` Float64 DEFAULT 0,
  ADD COLUMN IF NOT EXISTS `updated_at` DateTime DEFAULT now();
@
ALTER TABLE `ai_model_prices` MODIFY COMMENT 'Model pricing configuration for LLM cost calculation';
@
ALTER TABLE `ai_model_prices`
  MODIFY COLUMN `provider` COMMENT 'LLM provider (llm_local, llm_anthropic, llm_openai)',
  MODIFY COLUMN `model` COMMENT 'Model name',
  MODIFY COLUMN `input_price_usd` COMMENT 'Cost per million input/prompt tokens in USD',
  MODIFY COLUMN `output_price_usd` COMMENT 'Cost per million output/completion tokens in USD',
  MODIFY COLUMN `updated_at` COMMENT 'Last update timestamp';
@

DROP TABLE IF EXISTS ntopng_docs

@

CREATE TABLE IF NOT EXISTS `analyst_pipelines` (
`pipeline_id` UUID DEFAULT generateUUIDv4(),
`ifid`        UInt16  NOT NULL DEFAULT 0,
`name`        String  NOT NULL,
`description` String  NOT NULL DEFAULT '',
`definition`  String  NOT NULL,
`created_by`  String  NOT NULL DEFAULT '',
`provider`    String  DEFAULT '',
`llm_model`   String  DEFAULT '',
`created_at`  DateTime NOT NULL DEFAULT now(),
`updated_at`  DateTime NOT NULL DEFAULT now(),
`is_active`   UInt8   NOT NULL DEFAULT 1,
`ntopng_instance_name` LowCardinality(String)
) ENGINE = ReplacingMergeTree(updated_at)
  ORDER BY (pipeline_id)
  PARTITION BY toYYYYMM(created_at)
@
ALTER TABLE `analyst_pipelines`
  ADD COLUMN IF NOT EXISTS `ntopng_instance_name` LowCardinality(String),
  ADD COLUMN IF NOT EXISTS `provider`  String DEFAULT '',
  ADD COLUMN IF NOT EXISTS `llm_model` String DEFAULT '';
@
ALTER TABLE `analyst_pipelines` MODIFY COMMENT 'Analyst investigation playbooks: parameterized multi-stage ClickHouse SQL pipelines generated from natural language. Each row is a reusable playbook. Soft-deleted via is_active=0.';
@
ALTER TABLE `analyst_pipelines`
  MODIFY COLUMN `pipeline_id` COMMENT 'Unique identifier for this playbook',
  MODIFY COLUMN `ifid` COMMENT 'Interface scope',
  MODIFY COLUMN `name` COMMENT 'User-defined playbook name',
  MODIFY COLUMN `description` COMMENT 'Human-readable description of the investigation',
  MODIFY COLUMN `definition` COMMENT 'Full JSON blob: {params, stages, explanation}',
  MODIFY COLUMN `created_by` COMMENT 'Username who created the playbook',
  MODIFY COLUMN `provider` COMMENT 'LLM provider used to generate the playbook (e.g. llm_anthropic, llm_openai, llm_qwen)',
  MODIFY COLUMN `llm_model` COMMENT 'Specific LLM model used (e.g. claude-opus-4-6, gpt-4o)',
  MODIFY COLUMN `created_at` COMMENT 'Creation timestamp',
  MODIFY COLUMN `updated_at` COMMENT 'Last update timestamp (used by ReplacingMergeTree)',
  MODIFY COLUMN `is_active` COMMENT '1 = active playbook, 0 = soft-deleted',
  MODIFY COLUMN `ntopng_instance_name` COMMENT 'Name of the ntopng instance this playbook is scoped to';
@

CREATE TABLE IF NOT EXISTS `alert_id_info` (
  `ALERT_ID`    UInt32,
  `ENTITY_ID`   UInt8,
  `NAME`        LowCardinality(String),
  `LABEL`       String,
  `DESCRIPTION` String
) ENGINE = ReplacingMergeTree()
  PRIMARY KEY (ALERT_ID, ENTITY_ID)
  ORDER BY (ALERT_ID, ENTITY_ID);
@
ALTER TABLE `alert_id_info` ADD COLUMN IF NOT EXISTS `DESCRIPTION` String DEFAULT '';
@
ALTER TABLE `alert_id_info` MODIFY COMMENT 'Startup-populated lookup: maps (ALERT_ID, ENTITY_ID) to human-readable alert name, label and description. JOIN with flows.STATUS or alert tables on ALERT_ID.';
@
ALTER TABLE `alert_id_info`
  MODIFY COLUMN `ALERT_ID` COMMENT 'ntopng alert type identifier (maps to alert_id column in all alert tables)',
  MODIFY COLUMN `ENTITY_ID` COMMENT 'ntopng entity type: 0=interface 1=host 2=network 3=snmp 4=flow 5=mac 7=user 8=am_host 9=system 10=as',
  MODIFY COLUMN `NAME` COMMENT 'Internal Lua module name of the alert definition (e.g. flow_alert_type_blacklisted)',
  MODIFY COLUMN `LABEL` COMMENT 'Human-readable i18n alert label (e.g. "Blacklisted Flow")',
  MODIFY COLUMN `DESCRIPTION` COMMENT 'Human-readable i18n alert description (e.g. "Flow matching a known-bad threat-intel list")';
@

/* L4 / IP transport protocol lookup: flows.PROTOCOL -> protocol name */
CREATE TABLE IF NOT EXISTS `flow_l4_map` (
  `PROTOCOL`    UInt8,
  `NAME`        LowCardinality(String)
) ENGINE = ReplacingMergeTree()
  PRIMARY KEY (PROTOCOL)
  ORDER BY (PROTOCOL);
@
ALTER TABLE `flow_l4_map` MODIFY COMMENT 'Startup-populated lookup: flows.PROTOCOL to L4 protocol name. JOIN: LEFT JOIN flow_l4_map ON flow_l4_map.PROTOCOL = flows.PROTOCOL';
@
ALTER TABLE `flow_l4_map`
  MODIFY COLUMN `PROTOCOL` COMMENT 'IANA IP protocol number (matches flows.PROTOCOL, e.g. 6=TCP 17=UDP 1=ICMP)',
  MODIFY COLUMN `NAME` COMMENT 'Protocol name (e.g. "TCP", "UDP", "ICMP")';
@

/* AS data populated on startup */
CREATE TABLE IF NOT EXISTS `asn_info` (
  `asn`          UInt32,
  `handle`       String,
  `description`  String,
  `country_code` String
) ENGINE = ReplacingMergeTree()
  PRIMARY KEY (asn)
  ORDER BY (asn);
@
ALTER TABLE `asn_info` MODIFY COMMENT 'AS (Autonomous System) data loaded from geoip/as.csv on startup. Maps ASN to handle, description, and ISO 3166-1 country code. Refreshed on every ntopng startup via TRUNCATE + bulk INSERT.';
@
ALTER TABLE `asn_info`
  MODIFY COLUMN `asn` COMMENT 'Autonomous System Number (matches flows.SRC_ASN / DST_ASN)',
  MODIFY COLUMN `handle` COMMENT 'BGP handle / RIR registry object name for this AS (e.g. LVLT-1)',
  MODIFY COLUMN `description` COMMENT 'Human-readable organization name for this AS',
  MODIFY COLUMN `country_code` COMMENT 'ISO 3166-1 alpha-2 country code of the AS registrant';
