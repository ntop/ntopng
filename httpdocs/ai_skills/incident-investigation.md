---
name: incident-investigation
description: Investigate an IP, host, user or Wazuh rule over a time range (default 15 minutes) across Wazuh alerts, syslog, Fortinet events, flows and ntopng alerts, ending in one timeline, a verdict and next steps. Load it for "what happened to X".
version: 2
---

# Incident investigation

Outcome: one time-ordered timeline from every source, a verdict, at most 3 next steps.

1. Entity: the IP, host name, user, agent or Wazuh rule the user gave. If there is none, take it from the alert being discussed. Ask only when nothing identifies it.
2. Time range, in this order:
   - the range the user states ("last hour", "between 10:00 and 10:30");
   - else 15 minutes before and 15 minutes after the alert time when a Wazuh alert is the anchor;
   - else the last 15 minutes.
   Compute the window once and use it in every query. Say it in the answer ("window 10:45-11:15 UTC"). If a source returns nothing, widen to 60 minutes once and say so.
3. Load `wazuh-alert-fields` and `flow-sql-rules` first. Call `describe_table` for each table before querying it.
4. Collect, one query per source, `LIMIT 100`, same window:
   - Wazuh: `wazuh_alerts` where `agent_ip`, `src_ip` or `dst_ip` is the IP (or `username`, `agent_name`, `rule_id`). Group by `rule_id`, `rule_level` with a count, then list the highest levels.
   - Syslog and Fortinet: `syslog_messages` where `has(ips, toIPv6('::ffff:a.b.c.d'))` and `event_time` in the window (load `syslog-analysis`; Fortinet columns in `fortinet-log-fields`). For a producer with no parser, `source_ip`, `hostname` or `positionCaseInsensitive(message, ...)`. Errors first: `severity <= 4`.
   - Flows: `flows` with the IP as source or destination (flow-sql-rules). Top peers, ports, protocols, bytes, and the first and last flow time.
   - ntopng alerts: `flow_alerts_view` and `host_alerts` for the IP. `get_host_info` for the live host.
5. Timeline: merge the rows by time into one list, columns time, source (wazuh, syslog or fortinet, flow, ntopng), what happened. Keep the 15 to 25 rows that matter: first, last, and the unusual ones. Do not paste raw rows.
6. Correlate: which sources agree? A login failure burst in syslog and Wazuh plus many short flows to port 22 is confirmed; one source alone is a hint. Check `get_wazuh_alert_exceptions`: a known exception lowers the priority.
7. Verdict, one of: confirmed incident, suspicious (needs a check), expected activity, not enough data. Give the 2 or 3 facts that decide it.
8. Next steps, at most 3, concrete: the host to isolate, the account to reset, the query or check to run, an exclusion to add.

Rules:
- IPv4 in `syslog_messages` is IPv4-mapped IPv6: filter with `toIPv6('a.b.c.d')`, show with `IPv4NumToString(toIPv4(ip))`. `::` means no IP.
- `wazuh_alerts` IPs are IPv4, `0.0.0.0` means absent. Compare with `toIPv6(src_ip)`.
- Wrap datetimes with `formatDateTime` or `toUnixTimestamp`.
- Do not mix Wazuh alerts and ntopng alerts in one count.
- A source with no rows is a finding: say it. A dead source (no rows at all in the last day) means ingestion is broken, not that the host is clean.
- Do not call a level 3 authorized event an incident because it is the only row.
