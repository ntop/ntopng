---
name: host-triage
description: Triage a suspicious host: alerts, live state, peers and traffic, ending with a verdict and next steps. Load it when the user asks if a host is compromised, suspicious or what is wrong with it.
version: 1
---

# Host triage

Outcome: a verdict (benign, suspicious, likely compromised) with the evidence, for one host.

1. Live state: `get_host_info` for the IP. If the host is offline use `get_asset_info`. Note score, alerts, unidirectional flows, contacted peers with no response, TCP problems.
2. Alerts of the window: `query` on `host_alerts` (columns `ip`, `alert_id`, `severity`, `score`, `description`, `is_attacker`, `is_victim`, `tstamp`) and on `flow_alerts_view` where `cli_ip` or `srv_ip` is the host. Group by alert name. Load flow-alert-queries for the joins.
3. Who it talks to: top peers on `flows` by `TOTAL_BYTES`, with `DOMAIN_NAME`, `REQUESTED_SERVER_NAME`, `L7_PROTO`, destination country and ASN. Load flow-sql-rules for the IP filters.
4. Risk markers on its flows: `IS_CLI_BLACKLISTED` or `IS_SRV_BLACKLISTED` = 1, `FLOW_RISK` != 0, high `SCORE`.
5. Role: more bytes sent than received to external hosts is a possible exfiltration (load data-exfiltration-check); many peers or ports is a possible scan (lateral-movement-scan); regular intervals is possible beaconing (beaconing-detection).
6. Verdict: state it first, then the 3 strongest pieces of evidence, each with a number and a time. Say what you could not check.
7. Next steps: at most 3, concrete (for example "open the alerts for X", "check the DNS names contacted").

Do not call a host compromised on a single alert. Do not reuse numbers from an earlier answer.
