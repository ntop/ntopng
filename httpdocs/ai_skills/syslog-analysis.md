---
name: syslog-analysis
description: Search and analyze syslog messages (Fortinet and any other producer) stored in syslog_messages by IP, user, device and time range, and count, group or rank them. Load it for questions about syslog, firewall or VPN events, logins, blocked traffic.
version: 1
---

# Syslog analysis

Outcome: the right rows of `syslog_messages` for the IP, user or device and the time range, summarized.

Call `describe_table` for `syslog_messages` before the first query of the turn. For Fortinet fields load `fortinet-log-fields`.

### Columns

- Always set: `received_at` (when ntopng got it), `source_ip` (the sender, for example the firewall), `hostname`, `facility`, `severity` (0 emergency ... 7 debug), `app_name` (the producer: fortinet, suricata...), `message`.
- Set only for the producers with a parser (today Fortinet), empty otherwise: `event_time` (UTC time on the device), `context`, `device`, `device_id`, `category`, `subtype`, `level`, `event_id`, `action`, `user`, `object`, `status`, `srcip`, `dstip`, `srcport`, `dstport`, `ips`, `attrs`.
- `event_time` equals `received_at` for the lines that are not parsed.

### Rules

1. Time range first: `event_time BETWEEN toDateTime64('...', 3, 'UTC') AND ...`, always, the table is partitioned by time. Say the window in the answer.
2. Search an IP with `has(ips, toIPv6('::ffff:10.0.0.1'))`, it covers source, destination, user and the IPs inside the text. `source_ip` is only the sender. Lines of a producer with no parser have `ips = []`: search their `message` with `positionCaseInsensitive(message, '10.0.0.1') > 0`.
3. Show IPs with `IPv4NumToString(toIPv4(srcip))` (IPv4 is stored as IPv4-mapped IPv6), `::` means absent.
4. Wrap datetimes with `formatDateTime(event_time, '%Y-%m-%d %H:%i:%S')` or `toUnixTimestamp(event_time)`.
5. Start with a count, then the detail: `SELECT action, status, count() FROM syslog_messages WHERE ... GROUP BY action, status ORDER BY count() DESC`. `LIMIT 100` on the rows.
6. Read `attrs` as `attrs['key']`; list a key only when it is in the rows you need.

### Recipes

- Everything about an IP: filter `has(ips, ...)`, group by `context`, `subtype`, `action`, then the last 20 rows.
- VPN logins: `subtype = 'vpn'` and `action` in (`login`, `logout`, `tunnel-up`); failed ones have `status = 'failed'`. Group by `user`, `srcip`: many failures from one IP is a brute force.
- Blocked traffic: `action IN ('blocked', 'deny', 'dropped')` grouped by `srcip`, `dstip`, `dstport`.
- One customer: `context = 'SIS'`; one firewall: `device = 'FW-CUST_FG9H0G'`.
- Top talkers of a firewall: group by `srcip` and count.
- Is the source alive: `SELECT max(received_at) FROM syslog_messages WHERE app_name = 'fortinet'`. Nothing recent means ingestion is broken, not that the network is quiet.
- Correlate with flows and Wazuh: use the `correlate_ip` tool (IP and time range): one timeline of syslog, flows and Wazuh alerts. Use `incident-investigation` for a full verdict.

### Answer

Say how many rows matched and in which window, group them, show the 5 to 10 that matter (first, last, unusual), then what it means in one or two sentences. Zero rows is a finding: say it, and say which parsed columns the producer fills, since a producer with no parser can only be searched in `message`.
