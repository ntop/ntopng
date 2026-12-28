---
name: wazuh-alert-fields
description: What each Wazuh alert field means and which column of wazuh_alerts holds it (level, rule, agent, user, process, MITRE, compliance, full log). Load it to read or explain a Wazuh alert, or before writing SQL on wazuh_alerts.
version: 1
---

# Wazuh alert fields

Outcome: read every field of a Wazuh alert correctly and query the right column.

Call `describe_table` for `wazuh_alerts` before the first query of the turn. Wrap datetimes with `formatDateTime(timestamp, '%Y-%m-%d %H:%i:%S')` or `toUnixTimestamp(timestamp)`, a raw DateTime comes back blank.

### Page label to column

| Page label | Column | Meaning |
|---|---|---|
| Timestamp | `timestamp` | When the event happened, UTC. `ingested_at` is when ntopng stored it. |
| Level | `rule_level` | Severity 0-15, see below. |
| Description | `rule_description` | What the rule detects. |
| Rule ID | `rule_id` | Wazuh rule number: the same id is the same detection. |
| Rule Groups | `rule_groups` (array) | Tags such as `syslog`, `sudo`, `sshd`, `authentication_failed`. Use `has(rule_groups, 'sshd')`. |
| Agent Name (IP) | `agent_name`, `agent_ip`, `agent_id` | The monitored host that produced the log. `manager_name` is the Wazuh manager. |
| Username | `username` | The user that acted (for sudo, who ran it). |
| Destination Username | `username_dst` | The user acted on or switched to (sudo: `root`). `effective_user` is the user the action ran as. |
| Process | `process`, `process_id` | Program that wrote the log (`sudo`, `sshd`). |
| MITRE ID / Tactic / Technique | `rule_mitre_id`, `rule_mitre_tactic`, `rule_mitre_technique` (arrays) | ATT&CK mapping, e.g. T1548.003, Privilege Escalation, Sudo and Sudo Caching. |
| PCI DSS / GDPR / HIPAA | `rule_pci_dss`, `rule_gdpr`, `rule_hipaa` (arrays) | Compliance controls the rule supports. Context only, not severity. |
| Command | `command` | Command line, when the log has one (sudo `COMMAND=`). |
| Full Log | `full_log` | Original log line. The ground truth: read it when columns are empty. |

Not shown on the page: `alert_id`, `alert_action`, `domain`, `file_path` and the md5/sha1/sha256 hashes (file integrity alerts), `protocol`, `url`, `url_path` (web alerts), `vuln_cve`, `vuln_severity`, `vuln_package`, `vuln_version` (vulnerability alerts), `geo_country_src`, `geo_city_src`, `geo_lat_src`, `geo_lon_src`, `src_country`, `src_city`, `alert_rule_id` (the ntopng notification rule that matched), `raw_json` (full original alert).

### Network fields

`src_ip`, `src_port`, `src_hostname`, `dst_ip`, `dst_port`, `dst_hostname`. They are IPv4 columns: `0.0.0.0` and port 0 mean "not in this alert", not a real host. Only network-type alerts fill them (ssh login, web access, firewall). A sudo alert has none: the host is `agent_ip`.

Compare an IP with the other tables: `toIPv6(src_ip)` matches `syslog_messages.source_ip`; flows use `IPv4StringToNum('a.b.c.d')` (load flow-sql-rules).

### Level

- 0-2: ignored or system notification.
- 3: successful or authorized event (a sudo to root that worked).
- 4-5: system or user errors (a mistyped password).
- 6-7: low relevance attack, or a match on a suspicious word.
- 8-9: first time seen, or an error from an invalid source.
- 10: repeated user errors (brute force starting).
- 11-12: integrity checking warning, high importance event.
- 13-14: unusual error, high importance security event.
- 15: severe attack.

Level is the rule's severity, not proof of compromise: a level 3 can be an attack (a stolen account running sudo), a level 10 can be a typo loop.

### How to read one alert

1. Who: `agent_name`/`agent_ip` is where, `username` -> `username_dst` is who did what to whom.
2. What: `rule_description` and `rule_groups`, then `process` and `command`.
3. Why it matters: `rule_mitre_tactic` and `rule_level`.
4. Check `full_log` against the columns, and say when a column is empty because the rule does not extract it.
5. Authorized event (level 3, expected user, expected command) is normal activity: say so, do not raise it as an incident.

Example: rule 5402, level 3, groups syslog+sudo, agent gabriele-wazuh, user gabriele -> root, process sudo, MITRE T1548.003: user gabriele ran a command as root with sudo. Authorized and expected unless the user or command is unknown.
