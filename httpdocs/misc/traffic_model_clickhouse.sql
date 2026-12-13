-- MODEL_TYPE encoding:
--   1 = working-hours bidirectional      2 = non-working-hours bidirectional
--   3 = working-hours unidirectional     4 = non-working-hours unidirectional
-- Working hours = 09:00 <= t < 18:00 (yesterday); non-working = the rest of yesterday.
-- Bidirectional = traffic in both directions AND no server RST (DST2SRC_TCP_FLAGS & 4)
--   AND no alert bit 26 = flow_alert_ndpi_unidirectional_traffic, 56 = flow_alert_tcp_no_data_exchanged,
--   75 = flow_alert_connection_failed, 101 = flow_alert_ndpi_probing_attempt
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
`AVG_KB_PER_FLOW` Float64,
`STDDEV_KB_PER_FLOW` Float64
)
ENGINE = SummingMergeTree((NUM_FLOWS, TOT_KB))
PARTITION BY toYYYYMMDD(WHEN)
ORDER BY (WHEN, INTERFACE_ID, L7_PROTO, IP_DST_PORT, PROTOCOL, IPV4_SRC_ADDR, IPV4_DST_ADDR, MODEL_TYPE);

@

ALTER TABLE `traffic_model_daily_v4` ADD COLUMN IF NOT EXISTS `SRC_LABEL` String;

@

ALTER TABLE `traffic_model_daily_v4` ADD COLUMN IF NOT EXISTS `DST_LABEL` String;

@

ALTER TABLE `traffic_model_daily_v4` ADD COLUMN IF NOT EXISTS `L7_CATEGORY` UInt16;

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
`AVG_KB_PER_FLOW` Float64,
`STDDEV_KB_PER_FLOW` Float64
)
ENGINE = SummingMergeTree((NUM_FLOWS, TOT_KB))
PARTITION BY toYYYYMMDD(WHEN)
ORDER BY (WHEN, INTERFACE_ID, L7_PROTO, IP_DST_PORT, PROTOCOL, IPV6_SRC_ADDR, IPV6_DST_ADDR, MODEL_TYPE);

@

ALTER TABLE `traffic_model_daily_v6` ADD COLUMN IF NOT EXISTS `SRC_LABEL` String;

@

ALTER TABLE `traffic_model_daily_v6` ADD COLUMN IF NOT EXISTS `DST_LABEL` String;

@

ALTER TABLE `traffic_model_daily_v6` ADD COLUMN IF NOT EXISTS `L7_CATEGORY` UInt16;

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

ALTER TABLE `server_model_daily_v4` ADD COLUMN IF NOT EXISTS `HOST_LABEL` String;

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

ALTER TABLE `server_model_daily_v6` ADD COLUMN IF NOT EXISTS `HOST_LABEL` String;

@

-- Contacts of a day not seen in the baseline days before it (written by traffic_model_utils.detect_anomalies).
-- IPv4 addresses are stored IPv4-mapped in IPv6. MODEL_TYPE as in traffic_model_daily_* (1-2 bidirectional,
-- 3-4 unidirectional). Only the contacts that are an anomaly are stored, not every new edge: a source with several
-- new destinations that are a relevant part of its usual ones, or a new bidirectional contact on a remote
-- administration protocol (see NEW_CONTACTS_* in traffic_model_utils.lua).
--   SRC_NEW_DSTS    new destinations of the source in the same direction class on the day
--   BASELINE_DSTS   destinations the source already had in the baseline, same class (SRC_NEW_DSTS of BASELINE_DSTS)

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
`BASELINE_DSTS` UInt32,
`BASELINE_DAYS` UInt16,
`SRC_LABEL` String,
`DST_LABEL` String
)
ENGINE = MergeTree
PARTITION BY toYYYYMMDD(WHEN)
ORDER BY (WHEN, INTERFACE_ID, SRC_ADDR, DST_ADDR, L7_PROTO, MODEL_TYPE);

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
`DAYS_SEEN` UInt16,
`BASELINE_DAYS` UInt16,
`SRC_LABEL` String,
`DST_LABEL` String
)
ENGINE = MergeTree
PARTITION BY toYYYYMMDD(WHEN)
ORDER BY (WHEN, INTERFACE_ID, SRC_ADDR, DST_ADDR, L7_PROTO, UNIDIRECTIONAL);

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
--   HOST_ADDR     the host the anomaly is about (the pivot B for 9, the server for 6, the host for 10)
--   PEER_ADDR     the other end when there is one (the origin A for 9, the client for 6, the destination for 10), otherwise ::
--   UNIDIRECTIONAL  direction class (MODEL_TYPE 3-4) of types 1-2, 0 otherwise
--   L7_PROTO      protocol of type 6
--   DETAIL        type 5: server_type_id (server_types.lua), 6: destination port, 7: L7_CATEGORY, otherwise 0
--   VALUE         the metric of the day (1-4, 8: metric; 5, 6, 7: flows; 9: distinct hosts reached from the pivot; 10: peers of the host)
--   BASELINE_AVG, BASELINE_STDDEV, SCORE, DAYS_SEEN  baseline of the metric and distance in spreads (1-4, 8);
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
`DAYS_SEEN` UInt16,
`BASELINE_DAYS` UInt16,
`HOST_LABEL` String,
`PEER_LABEL` String
)
ENGINE = MergeTree
PARTITION BY toYYYYMMDD(WHEN)
ORDER BY (WHEN, INTERFACE_ID, ANOMALY_TYPE, HOST_ADDR, PEER_ADDR, DETAIL);

@

-- Score of the hosts of a day, from all the anomalies (written by traffic_model_utils.detect_anomalies, see
-- HOST_SCORE_* there): the value to report and to alert on. One row per host with a score of at least 30.
--   SCORE         0-100: points of the different kinds of anomaly of the host (the highest of each) plus a bonus
--                 for every kind after the first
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
`HOST_LABEL` String
)
ENGINE = MergeTree
PARTITION BY toYYYYMMDD(WHEN)
ORDER BY (WHEN, INTERFACE_ID, SEVERITY, HOST_ADDR);

@

-- IPv4: one scan of yesterday's flows produces all 4 model types
INSERT INTO traffic_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_SRC_ADDR, IPV4_DST_ADDR, L7_PROTO, L7_CATEGORY, IP_DST_PORT, PROTOCOL, MODEL_TYPE,
 NUM_FLOWS, TOT_KB, AVG_KB_PER_FLOW, STDDEV_KB_PER_FLOW, SRC_LABEL, DST_LABEL)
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
           + if(toHour(FIRST_SEEN) BETWEEN 9 AND 17, 1, 2)) AS MODEL_TYPE,
    count() AS NUM_FLOWS,
    sum(TOTAL_BYTES) / 1024 AS TOT_KB,
    avg(TOTAL_BYTES) / 1024 AS AVG_KB_PER_FLOW,
    stddevPop(TOTAL_BYTES) / 1024 AS STDDEV_KB_PER_FLOW,
    SRC_LABEL,
    DST_LABEL
FROM flows
WHERE SERVER_LOCATION = 1 AND CLIENT_LOCATION = 1
  AND IP_PROTOCOL_VERSION = 4
  AND FIRST_SEEN >= toDateTime(yesterday())
  AND FIRST_SEEN <  toDateTime(today())
  AND (SELECT count() FROM traffic_model_daily_v4 WHERE WHEN = yesterday()) = 0
GROUP BY INTERFACE_ID, IPV4_SRC_ADDR, IPV4_DST_ADDR, SRC_LABEL, DST_LABEL, L7_PROTO, L7_CATEGORY, IP_DST_PORT, PROTOCOL, MODEL_TYPE;

@

-- IPv6: same, excluding link-local (fe80::/10) on either side
INSERT INTO traffic_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_SRC_ADDR, IPV6_DST_ADDR, L7_PROTO, L7_CATEGORY, IP_DST_PORT, PROTOCOL, MODEL_TYPE,
 NUM_FLOWS, TOT_KB, AVG_KB_PER_FLOW, STDDEV_KB_PER_FLOW, SRC_LABEL, DST_LABEL)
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
           + if(toHour(FIRST_SEEN) BETWEEN 9 AND 17, 1, 2)) AS MODEL_TYPE,
    count() AS NUM_FLOWS,
    sum(TOTAL_BYTES) / 1024 AS TOT_KB,
    avg(TOTAL_BYTES) / 1024 AS AVG_KB_PER_FLOW,
    stddevPop(TOTAL_BYTES) / 1024 AS STDDEV_KB_PER_FLOW,
    SRC_LABEL,
    DST_LABEL
FROM flows
WHERE SERVER_LOCATION = 1 AND CLIENT_LOCATION = 1
  AND IP_PROTOCOL_VERSION = 6
  AND FIRST_SEEN >= toDateTime(yesterday())
  AND FIRST_SEEN <  toDateTime(today())
  AND NOT (IPV6_SRC_ADDR BETWEEN toIPv6('fe80::') AND toIPv6('febf:ffff:ffff:ffff:ffff:ffff:ffff:ffff'))
  AND NOT (IPV6_DST_ADDR BETWEEN toIPv6('fe80::') AND toIPv6('febf:ffff:ffff:ffff:ffff:ffff:ffff:ffff'))
  AND (SELECT count() FROM traffic_model_daily_v6 WHERE WHEN = yesterday()) = 0
GROUP BY INTERFACE_ID, IPV6_SRC_ADDR, IPV6_DST_ADDR, SRC_LABEL, DST_LABEL, L7_PROTO, L7_CATEGORY, IP_DST_PORT, PROTOCOL, MODEL_TYPE;

@

-- Detect server type based on the daily traffic model for IPV4 and IPV6

-- 1 DNS - IPv4
INSERT INTO server_model_daily_v4
  SELECT
      WHEN,
      INTERFACE_ID,
      IPV4_DST_ADDR AS ADDR,
      MODEL_TYPE,
      toUInt8(1) AS SERVER_TYPE,
      sum(NUM_FLOWS) AS FLOWS,
      sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
  FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (5)
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 1) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 1 DNS - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(1) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (5)
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 1) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 2 NTP - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(2) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (9)
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 2) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 2 NTP - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(2) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (9)
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 2) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 3 DHCP (DHCP, DHCPV6) - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(3) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (18,103)
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 3) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 3 DHCP (DHCP, DHCPV6) - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(3) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (18,103)
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 3) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 4 SMTP (SMTP, SMTPS) - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(4) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (3,29)
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 4) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 4 SMTP (SMTP, SMTPS) - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(4) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (3,29)
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 4) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 5 FTP (control, data) - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(5) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (1,175)
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 5) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 5 FTP (control, data) - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(5) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (1,175)
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 5) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 6 Windows Domain Controller (Kerberos AND LDAP) - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(6) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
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
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 6 Windows Domain Controller (Kerberos AND LDAP) - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(6) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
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
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 7 SSH - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(7) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (92)
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 7) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 7 SSH - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(7) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (92)
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 7) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 8 PowerShell - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(8) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (496)
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 8) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 8 PowerShell - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(8) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_PROTO IN (496)
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 8) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 10 HTTP(s) - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(10) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  -- HTTP only on port 80, HTTPS only on 443, all other options ignored
  AND ((L7_PROTO = 7 AND IP_DST_PORT = 80) OR (L7_PROTO = 91 AND IP_DST_PORT = 443))
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 10) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 10 HTTP(s) - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(10) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  -- HTTP only on port 80, HTTPS only on 443, all other options ignored
  AND ((L7_PROTO = 7 AND IP_DST_PORT = 80) OR (L7_PROTO = 91 AND IP_DST_PORT = 443))
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 10) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 11 nDPI IoT Scada category: id 31 - IPv4
INSERT INTO server_model_daily_v4
(WHEN, INTERFACE_ID, IPV4_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV4_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(11) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
FROM traffic_model_daily_v4
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_CATEGORY = 31
  AND (SELECT count() FROM server_model_daily_v4 WHERE WHEN = yesterday() AND SERVER_TYPE = 11) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;

@

-- 11 nDPI IoT Scada category: id 31 - IPv6
INSERT INTO server_model_daily_v6
(WHEN, INTERFACE_ID, IPV6_ADDR, MODEL_TYPE, SERVER_TYPE, NUM_FLOWS, TOT_KB, HOST_LABEL)
SELECT
    WHEN,
    INTERFACE_ID,
    IPV6_DST_ADDR AS ADDR,
    MODEL_TYPE,
    toUInt8(11) AS SERVER_TYPE,
    sum(NUM_FLOWS) AS FLOWS,
    sum(TOT_KB) AS KB,
    DST_LABEL AS HOST_LABEL
FROM traffic_model_daily_v6
WHERE WHEN = yesterday()
  AND MODEL_TYPE IN (1, 2)
  AND L7_CATEGORY = 31
  AND (SELECT count() FROM server_model_daily_v6 WHERE WHEN = yesterday() AND SERVER_TYPE = 11) = 0
GROUP BY WHEN, INTERFACE_ID, ADDR, DST_LABEL, MODEL_TYPE;
