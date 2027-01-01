-- MODEL_TYPE encoding:
--   1 = working-hours bidirectional      2 = non-working-hours bidirectional
--   3 = working-hours unidirectional     4 = non-working-hours unidirectional
-- Working hours = 08:00 <= t < 18:00 (yesterday); non-working = the rest of yesterday.
-- Bidirectional = traffic in both directions AND no server RST (DST2SRC_TCP_FLAGS & 4)
--   AND no alert bit 26 = flow_alert_ndpi_unidirectional_traffic, 56 = flow_alert_tcp_no_data_exchanged,
--   75 = flow_alert_connection_failed, 101 = flow_alert_ndpi_probing_attempt
-- SRC2DST_KB (up: client to server) and DST2SRC_KB (down: server to client) split TOT_KB by direction, to spot
-- uploads. They are summed like TOT_KB only in tables created with this definition (the engine columns of an
-- existing table cannot be changed): insert each (WHEN, key) once.
-- AVG_KB_PER_FLOW / STDDEV_KB_PER_FLOW are plain Float64 (population stddev), computed once per key at insert time.
-- They are NOT summed by SummingMergeTree: insert each (WHEN, key) only once per day.

-- DROP TABLE `traffic_model_daily_v4`;
-- DROP TABLE `traffic_model_daily_v6`;

CREATE TABLE IF NOT EXISTS `traffic_model_daily_v4` (
`WHEN` Date,
`INTERFACE_ID` UInt16,
`IPV4_SRC_ADDR` IPv4,
`IPV4_DST_ADDR` IPv4,
`L7_PROTO` UInt16,
`L7_CATEGORY` UInt16,
`IP_DST_PORT` UInt16,
`PROTOCOL` UInt8,
`MODEL_TYPE` UInt8,
`NUM_FLOWS` UInt64,
`TOT_KB` Float64,
`SRC2DST_KB` Float64,
`DST2SRC_KB` Float64,
`AVG_KB_PER_FLOW` Float64,
`STDDEV_KB_PER_FLOW` Float64
)
ENGINE = SummingMergeTree((NUM_FLOWS, TOT_KB, SRC2DST_KB, DST2SRC_KB))
PARTITION BY toYYYYMMDD(WHEN)
ORDER BY (WHEN, INTERFACE_ID, L7_PROTO, IP_DST_PORT, PROTOCOL, IPV4_SRC_ADDR, IPV4_DST_ADDR, MODEL_TYPE);

@

ALTER TABLE `traffic_model_daily_v4` ADD COLUMN IF NOT EXISTS `L7_CATEGORY` UInt16;

@

ALTER TABLE `traffic_model_daily_v4` ADD COLUMN IF NOT EXISTS `SRC2DST_KB` Float64;

@

ALTER TABLE `traffic_model_daily_v4` ADD COLUMN IF NOT EXISTS `DST2SRC_KB` Float64;

@

CREATE TABLE IF NOT EXISTS `traffic_model_daily_v6` (
`WHEN` Date,
`INTERFACE_ID` UInt16,
`IPV6_SRC_ADDR` IPv6,
`IPV6_DST_ADDR` IPv6,
`L7_PROTO` UInt16,
`L7_CATEGORY` UInt16,
`IP_DST_PORT` UInt16,
`PROTOCOL` UInt8,
`MODEL_TYPE` UInt8,
`NUM_FLOWS` UInt64,
`TOT_KB` Float64,
`SRC2DST_KB` Float64,
`DST2SRC_KB` Float64,
`AVG_KB_PER_FLOW` Float64,
`STDDEV_KB_PER_FLOW` Float64
)
ENGINE = SummingMergeTree((NUM_FLOWS, TOT_KB, SRC2DST_KB, DST2SRC_KB))
PARTITION BY toYYYYMMDD(WHEN)
ORDER BY (WHEN, INTERFACE_ID, L7_PROTO, IP_DST_PORT, PROTOCOL, IPV6_SRC_ADDR, IPV6_DST_ADDR, MODEL_TYPE);

@

ALTER TABLE `traffic_model_daily_v6` ADD COLUMN IF NOT EXISTS `L7_CATEGORY` UInt16;

@

ALTER TABLE `traffic_model_daily_v6` ADD COLUMN IF NOT EXISTS `SRC2DST_KB` Float64;

@

ALTER TABLE `traffic_model_daily_v6` ADD COLUMN IF NOT EXISTS `DST2SRC_KB` Float64;

@

-- Daily server model: which hosts acted as which type of server (see scripts/lua/modules/server_types.lua for the enum)
--
-- MODEL_TYPE encoding (same as traffic_model_daily_*, bidirectional only):
--   1 = working-hours bidirectional      2 = non-working-hours bidirectional
-- SERVER_TYPE: server_types.lua server_type_id (1 DNS, 2 NTP, 3 DHCP, 4 SMTP, 5 FTP, 6 Windows DC, 7 SSH, 8 PowerShell, 9 Gateway, 10 HTTP(S), 11 OT/SCADA)
-- Insert each (WHEN, key) only once per day: the table is a SummingMergeTree.

-- DROP TABLE `server_model_daily_v4`;
-- DROP TABLE `server_model_daily_v6`;

CREATE TABLE IF NOT EXISTS `server_model_daily_v4` (
`WHEN` Date,
`INTERFACE_ID` UInt16,
`IPV4_ADDR` IPv4,
`MODEL_TYPE` UInt8,
`SERVER_TYPE` UInt8,
`NUM_FLOWS` UInt64,
`TOT_KB` Float64
)
ENGINE = SummingMergeTree((NUM_FLOWS, TOT_KB))
PARTITION BY toYYYYMMDD(WHEN)
ORDER BY (WHEN, INTERFACE_ID, SERVER_TYPE, IPV4_ADDR, MODEL_TYPE);

@

CREATE TABLE IF NOT EXISTS `server_model_daily_v6` (
`WHEN` Date,
`INTERFACE_ID` UInt16,
`IPV6_ADDR` IPv6,
`MODEL_TYPE` UInt8,
`SERVER_TYPE` UInt8,
`NUM_FLOWS` UInt64,
`TOT_KB` Float64
)
ENGINE = SummingMergeTree((NUM_FLOWS, TOT_KB))
PARTITION BY toYYYYMMDD(WHEN)
ORDER BY (WHEN, INTERFACE_ID, SERVER_TYPE, IPV6_ADDR, MODEL_TYPE);

@

-- Contacts of a day not seen in the baseline days before it (written by traffic_model_utils.detect_anomalies).
-- IPv4 addresses are stored IPv4-mapped in IPv6. MODEL_TYPE as in traffic_model_daily_* (1-2 bidirectional,
-- 3-4 unidirectional). Only the contacts that are an anomaly are stored, not every new edge: a source with several
-- new destinations that are a relevant part of its usual ones, or a new bidirectional contact on a remote
-- administration protocol (see NEW_CONTACTS_* in traffic_model_utils.lua).
--   SRC_NEW_DSTS    new destinations of the source in the same direction class on the day
--   BASELINE_DSTS   destinations the source already had in the baseline, same class (SRC_NEW_DSTS of BASELINE_DSTS)
--   SRC_DSTS        all the destinations of the source on the day, same class, new and known (SRC_NEW_DSTS of SRC_DSTS)
--   BASELINE_MIN_DSTS, BASELINE_MAX_DSTS  lower and upper bound: fewest and most destinations of the source in one
--                   baseline day, same class. SRC_DSTS above the upper bound is more than on any baseline day.

-- DROP TABLE `traffic_model_anomaly_daily`;

CREATE TABLE IF NOT EXISTS `traffic_model_anomaly_daily` (
`WHEN` Date,
`INTERFACE_ID` UInt16,
`IP_VERSION` UInt8,
`SRC_ADDR` IPv6,
`DST_ADDR` IPv6,
`L7_PROTO` UInt16,
`MODEL_TYPE` UInt8,
`NUM_FLOWS` UInt64,
`TOT_KB` Float64,
`SRC_NEW_DSTS` UInt32,
`SRC_DSTS` UInt32,
`BASELINE_DSTS` UInt32,
`BASELINE_MIN_DSTS` UInt32,
`BASELINE_MAX_DSTS` UInt32
)
ENGINE = MergeTree
PARTITION BY toYYYYMMDD(WHEN)
ORDER BY (WHEN, INTERFACE_ID, SRC_ADDR, DST_ADDR, L7_PROTO, MODEL_TYPE);

@

-- BASELINE_DAYS was removed (it is not used by the detection): drop it from tables created before.
ALTER TABLE `traffic_model_anomaly_daily` DROP COLUMN IF EXISTS `BASELINE_DAYS`;

@

ALTER TABLE `traffic_model_anomaly_daily` ADD COLUMN IF NOT EXISTS `SRC_DSTS` UInt32;

@

ALTER TABLE `traffic_model_anomaly_daily` ADD COLUMN IF NOT EXISTS `BASELINE_MIN_DSTS` UInt32;

@

ALTER TABLE `traffic_model_anomaly_daily` ADD COLUMN IF NOT EXISTS `BASELINE_MAX_DSTS` UInt32;

@

-- Host labels were removed from the result tables: drop them from tables created before.
ALTER TABLE `traffic_model_anomaly_daily`
  DROP COLUMN IF EXISTS `SRC_LABEL`,
  DROP COLUMN IF EXISTS `DST_LABEL`;

@

ALTER TABLE `traffic_model_anomaly_daily` ADD COLUMN IF NOT EXISTS `BASELINE_DSTS` UInt32;

@


-- Edges of the model whose traffic of the day is much higher (KIND 1) or lower (KIND 2, also absent) than the
-- baseline days before it (written by traffic_model_utils.detect_anomalies). UNIDIRECTIONAL: MODEL_TYPE 3-4.
-- TOT_KB/NUM_FLOWS are of the day, BASELINE_* the average over the baseline (days without the edge count as 0),
-- SCORE the distance from the average in (floored) standard deviations, DAYS_SEEN the baseline days with the edge.

-- DROP TABLE `traffic_model_volume_anomaly_daily`;

CREATE TABLE IF NOT EXISTS `traffic_model_volume_anomaly_daily` (
`WHEN` Date,
`INTERFACE_ID` UInt16,
`IP_VERSION` UInt8,
`SRC_ADDR` IPv6,
`DST_ADDR` IPv6,
`L7_PROTO` UInt16,
`UNIDIRECTIONAL` UInt8,
`KIND` UInt8,
`TOT_KB` Float64,
`NUM_FLOWS` UInt64,
`BASELINE_AVG_KB` Float64,
`BASELINE_STDDEV_KB` Float64,
`BASELINE_AVG_FLOWS` Float64,
`SCORE` Float64,
`DAYS_SEEN` UInt16
)
ENGINE = MergeTree
PARTITION BY toYYYYMMDD(WHEN)
ORDER BY (WHEN, INTERFACE_ID, SRC_ADDR, DST_ADDR, L7_PROTO, UNIDIRECTIONAL);

@

-- BASELINE_DAYS was removed (it is not used by the detection): drop it from tables created before.
ALTER TABLE `traffic_model_volume_anomaly_daily` DROP COLUMN IF EXISTS `BASELINE_DAYS`;

@

-- Host labels were removed from the result tables: drop them from tables created before.
ALTER TABLE `traffic_model_volume_anomaly_daily`
  DROP COLUMN IF EXISTS `SRC_LABEL`,
  DROP COLUMN IF EXISTS `DST_LABEL`;

@

-- Yearly days of exception for the anomaly detection (traffic_model_utils.detect_anomalies), filled by hand.
--   MONTH_FROM, DAY_FROM   first day of the exception, every year
--   MONTH_TO, DAY_TO       last day (included): a range across the new year has the end before the start
--   INTERFACE_ID           interface the exception applies to, 65535 = all interfaces (so a country/local
--                          holiday is set on the interfaces of the site)
--   KIND                   1 = HOLIDAY: the day is compared with the weekend days, like a Sunday (Christmas,
--                          local holidays); 2 = IGNORE: the day is not analysed and not used as baseline
--   DESCRIPTION            free text
-- Feb 29 is not supported. Examples:
--   INSERT INTO traffic_model_exception VALUES (12, 25, 12, 26, 65535, 1, 'Christmas');
--   INSERT INTO traffic_model_exception VALUES (1, 1, 1, 1, 65535, 1, 'New Year');
--   INSERT INTO traffic_model_exception VALUES (8, 15, 8, 15, 65535, 1, 'Ferragosto');

-- DROP TABLE `traffic_model_exception`;

CREATE TABLE IF NOT EXISTS `traffic_model_exception` (
`MONTH_FROM` UInt8,
`DAY_FROM` UInt8,
`MONTH_TO` UInt8,
`DAY_TO` UInt8,
`INTERFACE_ID` UInt16,
`KIND` UInt8,
`DESCRIPTION` String
)
ENGINE = MergeTree
ORDER BY (INTERFACE_ID, MONTH_FROM, DAY_FROM);

@

-- Behavior anomalies of the local hosts of a day (written by traffic_model_utils.detect_anomalies), one
-- ANOMALY_TYPE each. Only changes that are unusual for the host and large enough to matter are stored.
--   ANOMALY_TYPE  1 fan-out (distinct destinations of a source)   2 fan-in (distinct sources of a destination)
--                 3 off hours (share of flows in non-working hours)   4 failure ratio (share of unidirectional flows)
--                 5 new server role   6 protocol on an unusual port   7 new category of applications
--                 8 flow size (average KB per flow)   9 attack path (A -> B and B -> C new contacts)
--                 10 peer outlier (a new contact that no peer of the host has)
--                 11 upload (KB sent by the host, SRC2DST_KB)   12 upload ratio (share of the traffic that is upload)
--                 13 unknown traffic above the daily limit   14 protocol above its daily limit (traffic_model_limits.lua)
--   HOST_ADDR     the host the anomaly is about (the pivot B for 9, the server for 6, the host for 10)
--   PEER_ADDR     the other end when there is one (the origin A for 9, the client for 6, the destination for 10), otherwise ::
--   UNIDIRECTIONAL  direction class (MODEL_TYPE 3-4) of types 1-2, 0 otherwise
--   L7_PROTO      protocol of types 6 and 14
--   DETAIL        type 5: server_type_id (server_types.lua), 6: destination port, 7: L7_CATEGORY, 13: 1 sent 2 received,
--                 14: limit in MB, otherwise 0
--   VALUE         the metric of the day (1-4, 8, 11, 12: metric; 5, 6, 7: flows; 9: distinct hosts reached from the pivot; 10: peers of the host; 13, 14: KB of the day)
--   BASELINE_AVG, BASELINE_STDDEV, SCORE, DAYS_SEEN  baseline of the metric and distance in spreads (1-4, 8, 11, 12);
--                 for type 7 BASELINE_AVG is the share of the hosts of the interface that used the category
-- IPv4 addresses are stored IPv4-mapped in IPv6.

-- DROP TABLE `traffic_model_behavior_anomaly_daily`;

CREATE TABLE IF NOT EXISTS `traffic_model_behavior_anomaly_daily` (
`WHEN` Date,
`INTERFACE_ID` UInt16,
`IP_VERSION` UInt8,
`ANOMALY_TYPE` UInt8,
`HOST_ADDR` IPv6,
`PEER_ADDR` IPv6,
`UNIDIRECTIONAL` UInt8,
`L7_PROTO` UInt16,
`DETAIL` UInt32,
`VALUE` Float64,
`BASELINE_AVG` Float64,
`BASELINE_STDDEV` Float64,
`SCORE` Float64,
`DAYS_SEEN` UInt16
)
ENGINE = MergeTree
PARTITION BY toYYYYMMDD(WHEN)
ORDER BY (WHEN, INTERFACE_ID, ANOMALY_TYPE, HOST_ADDR, PEER_ADDR, DETAIL);

@

-- BASELINE_DAYS was removed (it is not used by the detection): drop it from tables created before.
ALTER TABLE `traffic_model_behavior_anomaly_daily` DROP COLUMN IF EXISTS `BASELINE_DAYS`;

@

-- Host labels were removed from the result tables: drop them from tables created before.
ALTER TABLE `traffic_model_behavior_anomaly_daily`
  DROP COLUMN IF EXISTS `HOST_LABEL`,
  DROP COLUMN IF EXISTS `PEER_LABEL`;

@

-- Score of the hosts of a day, from all the anomalies (written by traffic_model_utils.detect_anomalies, see
-- HOST_SCORE_* there): the value to report and to alert on. One row per host with a score of at least 30.
--   SCORE         0-100: points of the different kinds of anomaly of the host (the highest of each) plus a bonus
--                 for every kind after the first, times 1.3 for a server
--                 (a host listed in server_model_daily), IS_SERVER = 1
--   SEVERITY      1 low (30), 2 medium (50), 3 high (70), 4 critical (85)
--   NUM_SIGNALS   number of different kinds of anomaly
--   SIGNALS       (signal, points) strongest first: signal is the ANOMALY_TYPE of
--                 traffic_model_behavior_anomaly_daily (1-19), or 20 new contact, 21 new contact on a remote
--                 administration protocol, 22 more traffic on an edge, 23 less traffic on an edge
-- IPv4 addresses are stored IPv4-mapped in IPv6.

-- DROP TABLE `traffic_model_host_score_daily`;

CREATE TABLE IF NOT EXISTS `traffic_model_host_score_daily` (
`WHEN` Date,
`INTERFACE_ID` UInt16,
`IP_VERSION` UInt8,
`HOST_ADDR` IPv6,
`SCORE` UInt8,
`SEVERITY` UInt8,
`NUM_SIGNALS` UInt8,
`SIGNALS` Array(Tuple(UInt8, UInt8)),
`IS_SERVER` UInt8,
`STATUS` UInt8,
`FINDINGS` Array(UInt64)
)
ENGINE = MergeTree
PARTITION BY toYYYYMMDD(WHEN)
ORDER BY (WHEN, INTERFACE_ID, SEVERITY, HOST_ADDR);

@

ALTER TABLE `traffic_model_host_score_daily` ADD COLUMN IF NOT EXISTS `IS_SERVER` UInt8;

@

ALTER TABLE `traffic_model_host_score_daily` ADD COLUMN IF NOT EXISTS `STATUS` UInt8, ADD COLUMN IF NOT EXISTS `FINDINGS` Array(UInt64);

@

-- Host labels were removed from the result tables: drop them from tables created before.
ALTER TABLE `traffic_model_host_score_daily`
  DROP COLUMN IF EXISTS `HOST_LABEL`;

@

-- Comments of the model tables, for the MCP/LLM agents and the users: what each table is and the meaning and the values
-- of every column (same format of db_schema_clickhouse.sql). Keep them in sync with the table definitions above and with
-- traffic_model_utils.lua. Only ASCII and no quote and no at sign in the texts: the at sign alone on a line separates the statements.

ALTER TABLE `traffic_model_daily_v4` MODIFY COMMENT 'Daily traffic model of the local hosts, IPv4: one row per day, interface, source, destination, application protocol, destination port and traffic class (MODEL_TYPE), built every night from the flows of the previous day. Only traffic between two local hosts is modeled (flows with both client and server local). It is the baseline used to detect anomalies: compare a day with the previous days. Join with the flows table through the addresses. Summed by SummingMergeTree (NUM_FLOWS, TOT_KB); partitioned by day on WHEN.';

@

ALTER TABLE `traffic_model_daily_v4`
  MODIFY COLUMN `WHEN` COMMENT 'Day the traffic was seen (the model is built for the previous day)',
  MODIFY COLUMN `INTERFACE_ID` COMMENT 'ntopng internal interface identifier (same as flows.INTERFACE_ID)',
  MODIFY COLUMN `IPV4_SRC_ADDR` COMMENT 'Source (client) IPv4 address of the traffic',
  MODIFY COLUMN `IPV4_DST_ADDR` COMMENT 'Destination (server) IPv4 address of the traffic',
  MODIFY COLUMN `L7_PROTO` COMMENT 'nDPI layer-7 application protocol identifier (same as flows.L7_PROTO)',
  MODIFY COLUMN `L7_CATEGORY` COMMENT 'nDPI application category identifier (same as flows.L7_CATEGORY)',
  MODIFY COLUMN `IP_DST_PORT` COMMENT 'Destination (server) port number',
  MODIFY COLUMN `PROTOCOL` COMMENT 'IP transport protocol number (6=TCP, 17=UDP, 1=ICMP, etc.)',
  MODIFY COLUMN `MODEL_TYPE` COMMENT 'Traffic class: 1 = bidirectional in working hours (08:00-17:59), 2 = bidirectional in non-working hours, 3 = unidirectional in working hours, 4 = unidirectional in non-working hours. Bidirectional means answered traffic (packets in both directions, no server RST, no unidirectional / no-data / connection-failed / probing alert); unidirectional means unanswered, reset or failed traffic',
  MODIFY COLUMN `NUM_FLOWS` COMMENT 'Number of flows of the day with this key (summed when rows with the same key are merged)',
  MODIFY COLUMN `TOT_KB` COMMENT 'Total kilobytes of the flows of the day in both directions (summed when rows are merged)',
  MODIFY COLUMN `SRC2DST_KB` COMMENT 'Kilobytes sent upstream on the day: from the source (client) to the destination (server). A high value against DST2SRC_KB is an upload, e.g. possible data exfiltration. TOT_KB is the sum of SRC2DST_KB and DST2SRC_KB (summed when rows are merged on tables created with the current definition)',
  MODIFY COLUMN `DST2SRC_KB` COMMENT 'Kilobytes sent downstream on the day: from the destination (server) to the source (client), a download from the point of view of the source',
  MODIFY COLUMN `AVG_KB_PER_FLOW` COMMENT 'Average kilobytes per flow of the day, computed once at insert time and NOT summed on merge: do not average it across rows, use TOT_KB / NUM_FLOWS instead',
  MODIFY COLUMN `STDDEV_KB_PER_FLOW` COMMENT 'Population standard deviation of the kilobytes per flow of the day, computed once at insert time and NOT summed on merge';

@

ALTER TABLE `traffic_model_daily_v6` MODIFY COMMENT 'Daily traffic model of the local hosts, IPv6: one row per day, interface, source, destination, application protocol, destination port and traffic class (MODEL_TYPE), built every night from the flows of the previous day. Only traffic between two local hosts is modeled (flows with both client and server local). It is the baseline used to detect anomalies: compare a day with the previous days. Join with the flows table through the addresses. Summed by SummingMergeTree (NUM_FLOWS, TOT_KB); partitioned by day on WHEN.';

@

ALTER TABLE `traffic_model_daily_v6`
  MODIFY COLUMN `WHEN` COMMENT 'Day the traffic was seen (the model is built for the previous day)',
  MODIFY COLUMN `INTERFACE_ID` COMMENT 'ntopng internal interface identifier (same as flows.INTERFACE_ID)',
  MODIFY COLUMN `IPV6_SRC_ADDR` COMMENT 'Source (client) IPv6 address of the traffic',
  MODIFY COLUMN `IPV6_DST_ADDR` COMMENT 'Destination (server) IPv6 address of the traffic',
  MODIFY COLUMN `L7_PROTO` COMMENT 'nDPI layer-7 application protocol identifier (same as flows.L7_PROTO)',
  MODIFY COLUMN `L7_CATEGORY` COMMENT 'nDPI application category identifier (same as flows.L7_CATEGORY)',
  MODIFY COLUMN `IP_DST_PORT` COMMENT 'Destination (server) port number',
  MODIFY COLUMN `PROTOCOL` COMMENT 'IP transport protocol number (6=TCP, 17=UDP, 1=ICMP, etc.)',
  MODIFY COLUMN `MODEL_TYPE` COMMENT 'Traffic class: 1 = bidirectional in working hours (08:00-17:59), 2 = bidirectional in non-working hours, 3 = unidirectional in working hours, 4 = unidirectional in non-working hours. Bidirectional means answered traffic (packets in both directions, no server RST, no unidirectional / no-data / connection-failed / probing alert); unidirectional means unanswered, reset or failed traffic',
  MODIFY COLUMN `NUM_FLOWS` COMMENT 'Number of flows of the day with this key (summed when rows with the same key are merged)',
  MODIFY COLUMN `TOT_KB` COMMENT 'Total kilobytes of the flows of the day in both directions (summed when rows are merged)',
  MODIFY COLUMN `SRC2DST_KB` COMMENT 'Kilobytes sent upstream on the day: from the source (client) to the destination (server). A high value against DST2SRC_KB is an upload, e.g. possible data exfiltration. TOT_KB is the sum of SRC2DST_KB and DST2SRC_KB (summed when rows are merged on tables created with the current definition)',
  MODIFY COLUMN `DST2SRC_KB` COMMENT 'Kilobytes sent downstream on the day: from the destination (server) to the source (client), a download from the point of view of the source',
  MODIFY COLUMN `AVG_KB_PER_FLOW` COMMENT 'Average kilobytes per flow of the day, computed once at insert time and NOT summed on merge: do not average it across rows, use TOT_KB / NUM_FLOWS instead',
  MODIFY COLUMN `STDDEV_KB_PER_FLOW` COMMENT 'Population standard deviation of the kilobytes per flow of the day, computed once at insert time and NOT summed on merge';

@

ALTER TABLE `server_model_daily_v4` MODIFY COMMENT 'Daily server model of the local hosts, IPv4: which hosts acted as which type of server (DNS, NTP, DHCP, SMTP, FTP, Windows domain controller, SSH, PowerShell, HTTP(S), OT/SCADA) on each day, derived from traffic_model_daily_v4 with answered (bidirectional) traffic only. Used to detect a host that starts to serve a new type of server. One row per day, interface, host, traffic class and server type; partitioned by day on WHEN.';

@

ALTER TABLE `server_model_daily_v4`
  MODIFY COLUMN `WHEN` COMMENT 'Day the host was seen acting as a server',
  MODIFY COLUMN `INTERFACE_ID` COMMENT 'ntopng internal interface identifier',
  MODIFY COLUMN `IPV4_ADDR` COMMENT 'IPv4 address of the host acting as server',
  MODIFY COLUMN `MODEL_TYPE` COMMENT 'Traffic class of the server traffic: 1 = working hours (08:00-17:59), 2 = non-working hours. Only answered (bidirectional) traffic is used, so only 1 and 2 appear',
  MODIFY COLUMN `SERVER_TYPE` COMMENT 'Type of server: 1 DNS, 2 NTP, 3 DHCP, 4 SMTP, 5 FTP, 6 Windows domain controller (Kerberos and LDAP), 7 SSH, 8 PowerShell, 9 gateway, 10 HTTP or HTTPS (ports 80 and 443), 11 OT/SCADA (nDPI category IoT-Scada). Same ids as scripts/lua/modules/server_types.lua',
  MODIFY COLUMN `NUM_FLOWS` COMMENT 'Number of flows of the day served by the host as this server type',
  MODIFY COLUMN `TOT_KB` COMMENT 'Total kilobytes of those flows in both directions';

@

ALTER TABLE `server_model_daily_v6` MODIFY COMMENT 'Daily server model of the local hosts, IPv6: which hosts acted as which type of server (DNS, NTP, DHCP, SMTP, FTP, Windows domain controller, SSH, PowerShell, HTTP(S), OT/SCADA) on each day, derived from traffic_model_daily_v6 with answered (bidirectional) traffic only. Used to detect a host that starts to serve a new type of server. One row per day, interface, host, traffic class and server type; partitioned by day on WHEN.';

@

ALTER TABLE `server_model_daily_v6`
  MODIFY COLUMN `WHEN` COMMENT 'Day the host was seen acting as a server',
  MODIFY COLUMN `INTERFACE_ID` COMMENT 'ntopng internal interface identifier',
  MODIFY COLUMN `IPV6_ADDR` COMMENT 'IPv6 address of the host acting as server',
  MODIFY COLUMN `MODEL_TYPE` COMMENT 'Traffic class of the server traffic: 1 = working hours (08:00-17:59), 2 = non-working hours. Only answered (bidirectional) traffic is used, so only 1 and 2 appear',
  MODIFY COLUMN `SERVER_TYPE` COMMENT 'Type of server: 1 DNS, 2 NTP, 3 DHCP, 4 SMTP, 5 FTP, 6 Windows domain controller (Kerberos and LDAP), 7 SSH, 8 PowerShell, 9 gateway, 10 HTTP or HTTPS (ports 80 and 443), 11 OT/SCADA (nDPI category IoT-Scada). Same ids as scripts/lua/modules/server_types.lua',
  MODIFY COLUMN `NUM_FLOWS` COMMENT 'Number of flows of the day served by the host as this server type',
  MODIFY COLUMN `TOT_KB` COMMENT 'Total kilobytes of those flows in both directions';

@

ALTER TABLE `traffic_model_anomaly_daily` MODIFY COMMENT 'New contacts anomalies of the local hosts: one row per day, source, destination, application protocol and traffic class when a local host contacted destinations it never contacted in the baseline (the previous days, same direction class). Only anomalies are stored: a source with at least 3 new destinations that are at least 20 percent of the ones it already had, or a new bidirectional contact on a remote administration protocol (SSH, PowerShell). Written nightly by traffic_model_utils.detect_anomalies; input of the host score and of the attack path and peer outlier checks. Partitioned by day on WHEN.';

@

ALTER TABLE `traffic_model_anomaly_daily`
  MODIFY COLUMN `WHEN` COMMENT 'Day of the anomaly',
  MODIFY COLUMN `INTERFACE_ID` COMMENT 'ntopng internal interface identifier',
  MODIFY COLUMN `IP_VERSION` COMMENT 'IP version of the addresses: 4 or 6',
  MODIFY COLUMN `SRC_ADDR` COMMENT 'Source host that contacted a new destination. IPv6 address; IPv4 addresses are stored IPv4-mapped (::ffff:a.b.c.d), use IPv6NumToString and strip the ::ffff: prefix to read it',
  MODIFY COLUMN `DST_ADDR` COMMENT 'New destination that the source never contacted in the baseline. IPv6 address; IPv4 addresses are stored IPv4-mapped (::ffff:a.b.c.d), use IPv6NumToString and strip the ::ffff: prefix to read it',
  MODIFY COLUMN `L7_PROTO` COMMENT 'nDPI layer-7 application protocol identifier of the contact',
  MODIFY COLUMN `MODEL_TYPE` COMMENT 'Traffic class: 1 = bidirectional in working hours (08:00-17:59), 2 = bidirectional in non-working hours, 3 = unidirectional in working hours, 4 = unidirectional in non-working hours. Bidirectional means answered traffic (packets in both directions, no server RST, no unidirectional / no-data / connection-failed / probing alert); unidirectional means unanswered, reset or failed traffic. The contact is new relative to the baseline of the same direction class (bidirectional or unidirectional)',
  MODIFY COLUMN `NUM_FLOWS` COMMENT 'Number of flows of the day of this contact',
  MODIFY COLUMN `TOT_KB` COMMENT 'Total kilobytes of this contact on the day',
  MODIFY COLUMN `SRC_NEW_DSTS` COMMENT 'Number of new destinations of this source on the day in the same direction class: rank by this column, a high value means a scan or lateral movement',
  MODIFY COLUMN `SRC_DSTS` COMMENT 'Total number of distinct destinations of this source on the day in the same direction class, new and already known: read as SRC_NEW_DSTS new of SRC_DSTS contacted today, compare with the BASELINE_MIN_DSTS to BASELINE_MAX_DSTS range',
  MODIFY COLUMN `BASELINE_DSTS` COMMENT 'Number of destinations the source already contacted in the baseline in the same direction class: read as SRC_NEW_DSTS new of BASELINE_DSTS known',
  MODIFY COLUMN `BASELINE_MIN_DSTS` COMMENT 'Lower bound: fewest distinct destinations the source contacted in one baseline day in the same direction class (only baseline days where the source had traffic in that class)',
  MODIFY COLUMN `BASELINE_MAX_DSTS` COMMENT 'Upper bound: most distinct destinations the source contacted in one baseline day in the same direction class. SRC_DSTS above this value means the source reached more hosts than on any baseline day';

@

ALTER TABLE `traffic_model_volume_anomaly_daily` MODIFY COMMENT 'Volume anomalies of the local hosts: one row per day and edge (source, destination, application protocol, direction class) whose traffic on the day is much higher or lower than the average of the baseline days of the same class (weekday or weekend, holidays apply). Days without the edge count as zero in the average. Only anomalies are stored: more than 3 standard deviations away, at least 50 percent and 100 KB of change, and at least 10 KB of traffic. Written nightly by traffic_model_utils.detect_anomalies; input of the host score. Partitioned by day on WHEN.';

@

ALTER TABLE `traffic_model_volume_anomaly_daily`
  MODIFY COLUMN `WHEN` COMMENT 'Day of the anomaly',
  MODIFY COLUMN `INTERFACE_ID` COMMENT 'ntopng internal interface identifier',
  MODIFY COLUMN `IP_VERSION` COMMENT 'IP version of the addresses: 4 or 6',
  MODIFY COLUMN `SRC_ADDR` COMMENT 'Source host of the edge. IPv6 address; IPv4 addresses are stored IPv4-mapped (::ffff:a.b.c.d), use IPv6NumToString and strip the ::ffff: prefix to read it',
  MODIFY COLUMN `DST_ADDR` COMMENT 'Destination host of the edge. IPv6 address; IPv4 addresses are stored IPv4-mapped (::ffff:a.b.c.d), use IPv6NumToString and strip the ::ffff: prefix to read it',
  MODIFY COLUMN `L7_PROTO` COMMENT 'nDPI layer-7 application protocol identifier of the edge',
  MODIFY COLUMN `UNIDIRECTIONAL` COMMENT 'Direction class of the edge: 0 = bidirectional (answered traffic, MODEL_TYPE 1-2), 1 = unidirectional (unanswered or failed, MODEL_TYPE 3-4)',
  MODIFY COLUMN `KIND` COMMENT '1 = more traffic than usual, 2 = less traffic than usual (an edge that disappeared has TOT_KB = 0)',
  MODIFY COLUMN `TOT_KB` COMMENT 'Kilobytes of the edge on the day',
  MODIFY COLUMN `NUM_FLOWS` COMMENT 'Number of flows of the edge on the day (stored for reference, it does not trigger the anomaly)',
  MODIFY COLUMN `BASELINE_AVG_KB` COMMENT 'Average daily kilobytes of the edge over the baseline days of the same class (days without the edge count as 0)',
  MODIFY COLUMN `BASELINE_STDDEV_KB` COMMENT 'Population standard deviation of the daily kilobytes over the same days',
  MODIFY COLUMN `BASELINE_AVG_FLOWS` COMMENT 'Average daily number of flows over the same days',
  MODIFY COLUMN `SCORE` COMMENT 'Signed distance of TOT_KB from BASELINE_AVG_KB in spreads, where spread = max(standard deviation, 10 percent of the average): positive for more traffic, negative for less',
  MODIFY COLUMN `DAYS_SEEN` COMMENT 'Number of baseline days of the same class in which the edge was present';

@

ALTER TABLE `traffic_model_exception` MODIFY COMMENT 'User-maintained calendar of exceptions for the traffic model anomaly detection, filled by hand with INSERT. Each row is a yearly range of days (no year: it applies every year) that is either a holiday, analysed against the weekend baseline, or a day to ignore, neither analysed nor used as baseline. Not partitioned and not subject to retention.';

@

ALTER TABLE `traffic_model_exception`
  MODIFY COLUMN `MONTH_FROM` COMMENT 'Month (1-12) of the first day of the exception, every year',
  MODIFY COLUMN `DAY_FROM` COMMENT 'Day of the month of the first day of the exception',
  MODIFY COLUMN `MONTH_TO` COMMENT 'Month (1-12) of the last day of the exception (included). A range across the new year has the end before the start, e.g. from 12/24 to 01/06',
  MODIFY COLUMN `DAY_TO` COMMENT 'Day of the month of the last day of the exception (included)',
  MODIFY COLUMN `INTERFACE_ID` COMMENT 'ntopng interface the exception applies to; 65535 = all interfaces (a country or local holiday is set on the interfaces of that site)',
  MODIFY COLUMN `KIND` COMMENT '1 = HOLIDAY: the day behaves like a weekend day and is compared with the weekend baseline; 2 = IGNORE: the day is not analysed and is excluded from every baseline (outage, migration)',
  MODIFY COLUMN `DESCRIPTION` COMMENT 'Free text description of the exception (e.g. Christmas)';

@

ALTER TABLE `traffic_model_behavior_anomaly_daily` MODIFY COMMENT 'Behavior anomalies of the local hosts: one row per day, host and anomaly type (ANOMALY_TYPE) for checks that compare a host with its own baseline, with its peers or with an absolute daily limit: unknown traffic, protocol volume, fan-out, fan-in, off-hours activity, failure ratio, new server role, protocol on an unusual port, new application category, flow size, attack path peer outlier, upload and upload ratio. Only anomalies are stored: a change unusual for the host and large enough to matter, only increases. Written nightly by traffic_model_utils.detect_anomalies; input of the host score. The meaning of VALUE, DETAIL and PEER_ADDR depends on ANOMALY_TYPE. Partitioned by day on WHEN.';

@

ALTER TABLE `traffic_model_behavior_anomaly_daily`
  MODIFY COLUMN `WHEN` COMMENT 'Day of the anomaly',
  MODIFY COLUMN `INTERFACE_ID` COMMENT 'ntopng internal interface identifier',
  MODIFY COLUMN `IP_VERSION` COMMENT 'IP version of the addresses: 4 or 6',
  MODIFY COLUMN `ANOMALY_TYPE` COMMENT 'Kind of anomaly: 1 fan-out (distinct destinations of a source), 2 fan-in (distinct sources of a destination), 3 off hours (share of flows in non-working hours), 4 failure ratio (share of unidirectional flows), 5 new server role, 6 protocol on an unusual port, 7 new application category, 8 flow size (average KB per flow), 9 attack path (A to B and B to C both new contacts), 10 peer outlier (new contact that none of the peers of the host made), 11 upload (kilobytes sent by the host to local hosts, possible data exfiltration), 12 upload ratio (share of the traffic of the host that is upload), 13 unknown traffic above the daily limit, 14 protocol above its daily limit',
  MODIFY COLUMN `HOST_ADDR` COMMENT 'Host the anomaly is about: the source for types 1, 3, 4, 7, 8 and 10, the destination for type 2, the server for types 5 and 6, the pivot host B for type 9. IPv6 address; IPv4 addresses are stored IPv4-mapped (::ffff:a.b.c.d), use IPv6NumToString and strip the ::ffff: prefix to read it',
  MODIFY COLUMN `PEER_ADDR` COMMENT 'Other end of the anomaly when there is one: the client for type 6, the origin host A for type 9, the new destination for type 10; :: (all zeros) for the other types',
  MODIFY COLUMN `UNIDIRECTIONAL` COMMENT 'Direction class of types 1 and 2: 0 = bidirectional (answered), 1 = unidirectional (unanswered or failed); 0 for the other types',
  MODIFY COLUMN `L7_PROTO` COMMENT 'nDPI layer-7 application protocol identifier: set for types 6, 10 and 14, 0 otherwise',
  MODIFY COLUMN `DETAIL` COMMENT 'Type-specific detail: server type id for type 5 (1 DNS, 3 DHCP, 4 SMTP, 5 FTP, 6 Windows domain controller, 7 SSH, 8 PowerShell, 11 OT/SCADA), destination port for type 6, nDPI application category id for type 7, 1 sent or 2 received for type 13, limit in MB for type 14, 0 otherwise',
  MODIFY COLUMN `VALUE` COMMENT 'Value of the anomaly: the metric of the day for types 1-4, 8, 11 and 12 (distinct hosts for 1-2, a 0-1 share for 3-4, KB per flow for 8, KB sent for 11, a 0-1 share for 12); the number of flows for types 5, 6 and 7; the number of hosts reached from the pivot for type 9; the number of peers of the host for type 10; KB of the day for types 13 and 14',
  MODIFY COLUMN `BASELINE_AVG` COMMENT 'Average of the metric over the baseline days of the same class (types 1-4, 8, 11 and 12); for type 7 the share (0-1) of the hosts of the interface that used the category in the baseline; 0 otherwise',
  MODIFY COLUMN `BASELINE_STDDEV` COMMENT 'Population standard deviation of the metric over the baseline days (types 1-4, 8, 11 and 12), 0 otherwise',
  MODIFY COLUMN `SCORE` COMMENT 'Distance of VALUE from BASELINE_AVG in spreads, where spread = max(standard deviation, 10 percent of the average) (types 1-4, 8, 11 and 12), times the daily limit for types 13 and 14, 0 otherwise',
  MODIFY COLUMN `DAYS_SEEN` COMMENT 'Number of baseline days of the same class in which the host was present (types 1-4, 8, 11 and 12), 0 otherwise';

@

ALTER TABLE `traffic_model_host_score_daily` MODIFY COMMENT 'Anomaly score of the local hosts: one row per day and host with a score of at least 30, combining all the anomalies of the host (new contacts, volume and behavior anomaly tables) into one 0-100 score and a severity. This is the table to read to know which hosts to investigate: order by SCORE descending, the SIGNALS column explains why. Each kind of anomaly counts once per host (its strongest row), plus a bonus for every additional kind. Written nightly by traffic_model_utils.detect_anomalies and also written to the ntopng log. Partitioned by day on WHEN.';

@

ALTER TABLE `traffic_model_host_score_daily`
  MODIFY COLUMN `WHEN` COMMENT 'Day the host was scored',
  MODIFY COLUMN `INTERFACE_ID` COMMENT 'ntopng internal interface identifier',
  MODIFY COLUMN `IP_VERSION` COMMENT 'IP version of the host address: 4 or 6',
  MODIFY COLUMN `HOST_ADDR` COMMENT 'Scored host. IPv6 address; IPv4 addresses are stored IPv4-mapped (::ffff:a.b.c.d), use IPv6NumToString and strip the ::ffff: prefix to read it',
  MODIFY COLUMN `SCORE` COMMENT 'Anomaly score of the host, 0-100: points of the different kinds of anomaly of the host (the highest of each kind) counting only the strongest kind of each family (volume, contacts, server role, applications, hours), plus 10 for every family after the first, multiplied by 1.3 when IS_SERVER = 1, at most 100. Findings shared by many hosts are not counted',
  MODIFY COLUMN `STATUS` COMMENT '1 = new (a finding not seen for this host in the previous 7 days), 2 = worse (score at least 10 points higher), 0 = ongoing. Only new and worse hosts need attention',
  MODIFY COLUMN `FINDINGS` COMMENT 'Hashes of the findings of the host, to tell on the next days if they are new',
  MODIFY COLUMN `SEVERITY` COMMENT 'Severity from the score: 1 = low (30 or more), 2 = medium (50 or more), 3 = high (70 or more), 4 = critical (85 or more)',
  MODIFY COLUMN `NUM_SIGNALS` COMMENT 'Number of different kinds of anomaly of the host',
  MODIFY COLUMN `IS_SERVER` COMMENT '1 = the host is listed in server_model_daily (a server of some type on the day or in the baseline): its score is multiplied by 1.3 because servers matter more than other hosts; 0 otherwise',
  MODIFY COLUMN `SIGNALS` COMMENT 'Array of (signal, points) tuples, the strongest first, explaining the score. Signal is the ANOMALY_TYPE of traffic_model_behavior_anomaly_daily (1-19), or 20 = new contact, 21 = new contact on a remote administration protocol (SSH, PowerShell), 22 = more traffic on an edge, 23 = less traffic on an edge';
@

-- IPv4: one scan of yesterday's flows produces all 4 model types
INSERT INTO traffic_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_SRC_ADDR, IPV4_DST_ADDR, L7_PROTO, L7_CATEGORY, IP_DST_PORT, PROTOCOL, MODEL_TYPE,
 NUM_FLOWS, TOT_KB, SRC2DST_KB, DST2SRC_KB, AVG_KB_PER_FLOW, STDDEV_KB_PER_FLOW)
SELECT
    yesterday() AS WHEN,
    INTERFACE_ID,
    IPV4_SRC_ADDR,
    IPV4_DST_ADDR,
    L7_PROTO,
    L7_CATEGORY,
    IP_DST_PORT,
    PROTOCOL,
    -- MODEL_TYPE is set to (bidirectional ? 0 : 2) + (working hours ? 1 : 2)
    -- A flow is bidirectional when all the below are true:
    -- - packets seen in both directions
    -- - no RST sent by the server
    -- - alerts do not contain:
    --   - flow_alert_ndpi_unidirectional_traffic (26)
    --   - flow_alert_tcp_no_data_exchanged       (56)
    --   - flow_alert_connection_failed           (75)
    --   - flow_alert_ndpi_probing_attempt       (101)
    toUInt8(if(SRC2DST_PACKETS > 0 AND DST2SRC_PACKETS > 0
               AND bitAnd(DST2SRC_TCP_FLAGS, 4) = 0
               AND bitAnd(reinterpretAsUInt128(reverse(unhex(ALERTS_MAP))),
                          bitShiftLeft(toUInt128(1), 26) +
                          bitShiftLeft(toUInt128(1), 56) + bitShiftLeft(toUInt128(1), 75) + bitShiftLeft(toUInt128(1), 101)) = 0, 0, 2)
           + if(toHour(FIRST_SEEN) BETWEEN 8 AND 17, 1, 2)) AS MODEL_TYPE,
    count() AS NUM_FLOWS,
    sum(TOTAL_BYTES) / 1024 AS TOT_KB,
    sum(SRC2DST_BYTES) / 1024 AS SRC2DST_KB,
    sum(DST2SRC_BYTES) / 1024 AS DST2SRC_KB,
    avg(TOTAL_BYTES) / 1024 AS AVG_KB_PER_FLOW,
    stddevPop(TOTAL_BYTES) / 1024 AS STDDEV_KB_PER_FLOW
FROM flows
WHERE SERVER_LOCATION = 1 AND CLIENT_LOCATION = 1
  AND IP_PROTOCOL_VERSION = 4
  AND FIRST_SEEN >= toDateTime(yesterday())
  AND FIRST_SEEN <  toDateTime(today())
  AND (SELECT count() FROM traffic_model_daily_v4 WHERE WHEN = yesterday()) = 0
GROUP BY INTERFACE_ID, IPV4_SRC_ADDR, IPV4_DST_ADDR, L7_PROTO, L7_CATEGORY, IP_DST_PORT, PROTOCOL, MODEL_TYPE;

@

-- IPv6: same, excluding link-local (fe80::/10) on either side
INSERT INTO traffic_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_SRC_ADDR, IPV6_DST_ADDR, L7_PROTO, L7_CATEGORY, IP_DST_PORT, PROTOCOL, MODEL_TYPE,
 NUM_FLOWS, TOT_KB, SRC2DST_KB, DST2SRC_KB, AVG_KB_PER_FLOW, STDDEV_KB_PER_FLOW)
SELECT
    yesterday() AS WHEN,
    INTERFACE_ID,
    IPV6_SRC_ADDR,
    IPV6_DST_ADDR,
    L7_PROTO,
    L7_CATEGORY,
    IP_DST_PORT,
    PROTOCOL,
    toUInt8(if(SRC2DST_PACKETS > 0 AND DST2SRC_PACKETS > 0
               AND bitAnd(DST2SRC_TCP_FLAGS, 4) = 0
               AND bitAnd(reinterpretAsUInt128(reverse(unhex(ALERTS_MAP))),
                          bitShiftLeft(toUInt128(1), 26) +
                          bitShiftLeft(toUInt128(1), 56) + bitShiftLeft(toUInt128(1), 75) + bitShiftLeft(toUInt128(1), 101)) = 0, 0, 2)
           + if(toHour(FIRST_SEEN) BETWEEN 8 AND 17, 1, 2)) AS MODEL_TYPE,
    count() AS NUM_FLOWS,
    sum(TOTAL_BYTES) / 1024 AS TOT_KB,
    sum(SRC2DST_BYTES) / 1024 AS SRC2DST_KB,
    sum(DST2SRC_BYTES) / 1024 AS DST2SRC_KB,
    avg(TOTAL_BYTES) / 1024 AS AVG_KB_PER_FLOW,
    stddevPop(TOTAL_BYTES) / 1024 AS STDDEV_KB_PER_FLOW
FROM flows
WHERE SERVER_LOCATION = 1 AND CLIENT_LOCATION = 1
  AND IP_PROTOCOL_VERSION = 6
  AND FIRST_SEEN >= toDateTime(yesterday())
  AND FIRST_SEEN <  toDateTime(today())
  AND NOT (IPV6_SRC_ADDR BETWEEN toIPv6('fe80::') AND toIPv6('febf:ffff:ffff:ffff:ffff:ffff:ffff:ffff'))
  AND NOT (IPV6_DST_ADDR BETWEEN toIPv6('fe80::') AND toIPv6('febf:ffff:ffff:ffff:ffff:ffff:ffff:ffff'))
  AND (SELECT count() FROM traffic_model_daily_v6 WHERE WHEN = yesterday()) = 0
GROUP BY INTERFACE_ID, IPV6_SRC_ADDR, IPV6_DST_ADDR, L7_PROTO, L7_CATEGORY, IP_DST_PORT, PROTOCOL, MODEL_TYPE;

@

-- Detect server type based on the daily traffic model for IPV4 and IPV6

-- 1 DNS - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
      WHEN,
      INTERFACE_ID,
      IPV4_DST_ADDR AS ADDR,
      MODEL_TYPE,
      toUInt8(1) AS SERVER_TYPE,
      sum(NUM_FLOWS) AS FLOWS,
      sum(TOT_KB) AS KB
  FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (5)
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 1) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 1 DNS - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(1) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (5)
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 1) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 2 NTP - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(2) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (9)
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 2) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 2 NTP - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(2) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (9)
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 2) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 3 DHCP (DHCP, DHCPV6) - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(3) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (18,103)
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 3) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 3 DHCP (DHCP, DHCPV6) - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(3) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (18,103)
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 3) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 4 SMTP (SMTP, SMTPS) - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(4) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (3,29)
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 4) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 4 SMTP (SMTP, SMTPS) - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(4) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (3,29)
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 4) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 5 FTP (control, data) - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(5) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (1,175)
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 5) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 5 FTP (control, data) - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(5) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (1,175)
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 5) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 6 Windows Domain Controller (Kerberos AND LDAP) - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(6) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (111,112)
  AND IPV4_DST_ADDR IN (
      SELECT IPV4_DST_ADDR
      FROM traffic_model_daily_v4
      WHERE WHEN = yesterday()
        AND MODEL_TYPE IN (1, 2)
        AND L7_PROTO IN (111,112)
      GROUP BY IPV4_DST_ADDR
      HAVING uniqExact(L7_PROTO) = 2
  )
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 6) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 6 Windows Domain Controller (Kerberos AND LDAP) - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(6) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (111,112)
  AND IPV6_DST_ADDR IN (
      SELECT IPV6_DST_ADDR
      FROM traffic_model_daily_v6
      WHERE WHEN = yesterday()
        AND MODEL_TYPE IN (1, 2)
        AND L7_PROTO IN (111,112)
      GROUP BY IPV6_DST_ADDR
      HAVING uniqExact(L7_PROTO) = 2
  )
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 6) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 7 SSH - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(7) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (92)
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 7) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 7 SSH - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(7) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (92)
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 7) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 8 PowerShell - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(8) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (496)
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 8) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 8 PowerShell - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(8) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (496)
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 8) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 10 HTTP(s) - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(10) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  -- HTTP only on port 80, HTTPS only on 443, all other options ignored
  AND ((L7_PROTO = 7 AND IP_DST_PORT = 80) OR (L7_PROTO = 91 AND IP_DST_PORT = 443))
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 10) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 10 HTTP(s) - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(10) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  -- HTTP only on port 80, HTTPS only on 443, all other options ignored
  AND ((L7_PROTO = 7 AND IP_DST_PORT = 80) OR (L7_PROTO = 91 AND IP_DST_PORT = 443))
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 10) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 11 nDPI IoT Scada category: id 31 - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(11) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_CATEGORY = 31
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 11) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 11 nDPI IoT Scada category: id 31 - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(11) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_CATEGORY = 31
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 11) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 12 nDPI Remote access category: id 12 - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(12) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_CATEGORY = 12
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 11) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;

@

-- 12 nDPI Remote access category: id 12 - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(12) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_CATEGORY = 12
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 11) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, MODEL_TYPE;
