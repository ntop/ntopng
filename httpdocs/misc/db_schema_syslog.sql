 /* Keep table definitions in sync with: */
/* - httpdocs/misc/db_schema_syslog_cluster.sql */

/* Stores table definition for syslog ingestion */

/*
   Rules are evaluated by the collector before writing to the DB, and reloaded every 10 seconds.
   Enabled rules are an allowlist: a message is stored only if it matches at least one of them
   (when there are no enabled rules every message is stored).
   A rule matches when the message severity is <= min_severity (i.e. at least as severe, 7 = any) and, if set, source matches the sender IP
   (single IP or CIDR network) and, if set, pattern (RE2) matches the message.
*/
CREATE TABLE IF NOT EXISTS `syslog_rules` (
    id           String        COMMENT 'Unique syslog rule identifier',
    enabled      UInt8         DEFAULT 1   COMMENT '0 = disabled',
    min_severity UInt8         DEFAULT 7   COMMENT 'Least severe level matched (inclusive): the rule matches messages with severity <= min_severity. 0 = Emergency, 1 = Alert, 2 = Critical, 3 = Error, 4 = Warning, 5 = Notice, 6 = Informational, 7 = Debug (any severity)',
    source       String        DEFAULT ''  COMMENT 'If not empty, sender IP address or CIDR network (e.g. 10.0.0.1 or 10.0.0.0/24) the message must come from',
    pattern      String        DEFAULT ''  COMMENT 'If not empty, RE2 regular expression that must match the message',
    comment      String        DEFAULT ''  COMMENT 'Free-text description',
    discard      UInt8         DEFAULT 0   COMMENT '1 = if case of match this rule discards the message (i.e. it is not logged to the DB)'
)
ENGINE = ReplacingMergeTree(min_severity)
ORDER BY id;

@
ALTER TABLE `syslog_rules` ADD COLUMN IF NOT EXISTS `discard` UInt8 DEFAULT 0 COMMENT '1 = if case of match this rule discards the message (i.e. it is not logged to the DB)' AFTER comment;
@
ALTER TABLE `syslog_rules` ADD COLUMN IF NOT EXISTS `source` String DEFAULT '' COMMENT 'If not empty, sender IP address or CIDR network (e.g. 10.0.0.1 or 10.0.0.0/24) the message must come from' AFTER min_severity;

@

/* Default rule matching every message (any severity, any sender) */
INSERT INTO syslog_rules (id, enabled, min_severity, source, pattern, comment, discard)
SELECT * FROM (
    SELECT '00000000-0000-4000-8000-000000000001' AS id, 1 AS enabled, 7 AS min_severity, '' AS source, '' AS pattern, 'Default rule: store all the syslog messages' AS comment, 0 AS discard
    UNION ALL
    SELECT '00000000-0000-4000-8000-000000000002', 1, 7, '', 'subtype="(router|wireless|ha|user)"', 'Fortinet: discard router, wireless, HA and user events', 1
)
WHERE (SELECT count() FROM syslog_rules) = 0;

@

CREATE TABLE IF NOT EXISTS `syslog_messages` (
    received_at DateTime64(3, 'UTC')   COMMENT 'Time the collector received the message',
    source_ip   IPv6                   COMMENT 'Sender IP address (IPv4 stored as IPv4-mapped IPv6)',
    hostname    LowCardinality(String) DEFAULT '' COMMENT 'Hostname reported in the syslog header',
    facility    LowCardinality(String) DEFAULT '' COMMENT 'Syslog facility (e.g. auth, kern, daemon)',
    severity    UInt8                  COMMENT '0 = Emergency, 1 = Alert, 2 = Critical, 3 = Error, 4 = Warning, 5 = Notice, 6 = Informational, 7 = Debug',
    app_name    LowCardinality(String) DEFAULT '' COMMENT 'Application name (e.g. sshd), empty if not reported',
    message     String CODEC(ZSTD(3)),
    `event_time` DateTime64(3, 'UTC') DEFAULT received_at COMMENT 'Time the event happened on the source device (UTC), as reported by the device. Equal to received_at when the message is not parsed. Use it for the time range of an investigation',
    `context` LowCardinality(String) DEFAULT '' COMMENT 'Tenant or administrative domain of the event, e.g. a customer or a virtual domain (Fortinet: vd)',
    `device` LowCardinality(String) DEFAULT '' COMMENT 'Name of the device that generated the event (Fortinet: devname)',
    `device_id` LowCardinality(String) DEFAULT '' COMMENT 'Unique identifier of the device, e.g. the serial number without the vendor model prefix (Fortinet: devid)',
    `category` LowCardinality(String) DEFAULT '' COMMENT 'Class of the event, e.g. event, security, traffic (Fortinet: type)',
    `subtype` LowCardinality(String) DEFAULT '' COMMENT 'Kind of event inside the category, e.g. vpn, system, authentication, virus (Fortinet: subtype)',
    `level` LowCardinality(String) DEFAULT '' COMMENT 'Level reported by the device, e.g. notice, warning, error. The syslog severity is in severity (Fortinet: level, pri)',
    `event_id` LowCardinality(String) DEFAULT '' COMMENT 'Vendor identifier of the type of event (Fortinet: logid, log_id)',
    `action` LowCardinality(String) DEFAULT '' COMMENT 'Action performed or taken, e.g. login, logout, tunnel-up, blocked, allowed',
    `user` String DEFAULT '' COMMENT 'User name or user IP address the event refers to',
    `object` String DEFAULT '' COMMENT 'Entity the event is about, e.g. a VPN tunnel or a wireless network (Fortinet: vpntunnel, ssid)',
    `status` LowCardinality(String) DEFAULT '' COMMENT 'Outcome of the action, e.g. success, failed',
    `srcip` IPv6 COMMENT 'Source or initiating IP address (Fortinet: srcip, remip). IPv4 is stored as IPv4-mapped IPv6, :: if not present',
    `dstip` IPv6 COMMENT 'Destination or local IP address (Fortinet: dstip, locip). IPv4 is stored as IPv4-mapped IPv6, :: if not present',
    `srcport` UInt16 COMMENT 'Source or initiating port (Fortinet: srcport, remport), 0 if not present',
    `dstport` UInt16 COMMENT 'Destination or local port (Fortinet: dstport, locport), 0 if not present',
    `ips` Array(IPv6) COMMENT 'Every IP address found in the event, in any field and in the message text. IPv4 is stored as IPv4-mapped IPv6. Search an IP with has(ips, toIPv6(\'::ffff:10.0.0.1\'))',
    `attrs` Map(LowCardinality(String), String) CODEC(ZSTD(3)) COMMENT 'Every other key=value pair of the event that has no column of its own, e.g. attrs[\'init\'], empty if missing',
    INDEX `idx_event_time` event_time TYPE minmax GRANULARITY 1
)
ENGINE = MergeTree()
PARTITION BY toYYYYMMDD(received_at)
ORDER BY (source_ip, received_at)
COMMENT 'Syslog messages. For the producers with a parser (today Fortinet) also the normalized fields of the event: filter by event_time and has(ips, toIPv6(\'::ffff:a.b.c.d\')) to investigate an IP';

@

ALTER TABLE `syslog_messages`
  ADD COLUMN IF NOT EXISTS `event_time` DateTime64(3, 'UTC') DEFAULT received_at COMMENT 'Time the event happened on the source device (UTC), as reported by the device. Equal to received_at when the message is not parsed. Use it for the time range of an investigation' AFTER received_at,
  ADD COLUMN IF NOT EXISTS `context` LowCardinality(String) DEFAULT '' COMMENT 'Tenant or administrative domain of the event, e.g. a customer or a virtual domain (Fortinet: vd)',
  ADD COLUMN IF NOT EXISTS `device` LowCardinality(String) DEFAULT '' COMMENT 'Name of the device that generated the event (Fortinet: devname)',
  ADD COLUMN IF NOT EXISTS `device_id` LowCardinality(String) DEFAULT '' COMMENT 'Unique identifier of the device, e.g. the serial number without the vendor model prefix (Fortinet: devid)',
  ADD COLUMN IF NOT EXISTS `category` LowCardinality(String) DEFAULT '' COMMENT 'Class of the event, e.g. event, security, traffic (Fortinet: type)',
  ADD COLUMN IF NOT EXISTS `subtype` LowCardinality(String) DEFAULT '' COMMENT 'Kind of event inside the category, e.g. vpn, system, authentication, virus (Fortinet: subtype)',
  ADD COLUMN IF NOT EXISTS `level` LowCardinality(String) DEFAULT '' COMMENT 'Level reported by the device, e.g. notice, warning, error. The syslog severity is in severity (Fortinet: level, pri)',
  ADD COLUMN IF NOT EXISTS `event_id` LowCardinality(String) DEFAULT '' COMMENT 'Vendor identifier of the type of event (Fortinet: logid, log_id)',
  ADD COLUMN IF NOT EXISTS `action` LowCardinality(String) DEFAULT '' COMMENT 'Action performed or taken, e.g. login, logout, tunnel-up, blocked, allowed',
  ADD COLUMN IF NOT EXISTS `user` String DEFAULT '' COMMENT 'User name or user IP address the event refers to',
  ADD COLUMN IF NOT EXISTS `object` String DEFAULT '' COMMENT 'Entity the event is about, e.g. a VPN tunnel or a wireless network (Fortinet: vpntunnel, ssid)',
  ADD COLUMN IF NOT EXISTS `status` LowCardinality(String) DEFAULT '' COMMENT 'Outcome of the action, e.g. success, failed',
  ADD COLUMN IF NOT EXISTS `srcip` IPv6 COMMENT 'Source or initiating IP address (Fortinet: srcip, remip). IPv4 is stored as IPv4-mapped IPv6, :: if not present',
  ADD COLUMN IF NOT EXISTS `dstip` IPv6 COMMENT 'Destination or local IP address (Fortinet: dstip, locip). IPv4 is stored as IPv4-mapped IPv6, :: if not present',
  ADD COLUMN IF NOT EXISTS `srcport` UInt16 COMMENT 'Source or initiating port (Fortinet: srcport, remport), 0 if not present',
  ADD COLUMN IF NOT EXISTS `dstport` UInt16 COMMENT 'Destination or local port (Fortinet: dstport, locport), 0 if not present',
  ADD COLUMN IF NOT EXISTS `ips` Array(IPv6) COMMENT 'Every IP address found in the event, in any field and in the message text. IPv4 is stored as IPv4-mapped IPv6. Search an IP with has(ips, toIPv6(\'::ffff:10.0.0.1\'))',
  ADD COLUMN IF NOT EXISTS `attrs` Map(LowCardinality(String), String) CODEC(ZSTD(3)) COMMENT 'Every other key=value pair of the event that has no column of its own, e.g. attrs[\'init\'], empty if missing',
  ADD INDEX IF NOT EXISTS `idx_event_time` event_time TYPE minmax GRANULARITY 1;

@

ALTER TABLE `syslog_messages` MODIFY COMMENT 'Syslog messages. For the producers with a parser (today Fortinet) also the normalized fields of the event: filter by event_time and has(ips, toIPv6(\'::ffff:a.b.c.d\')) to investigate an IP';
