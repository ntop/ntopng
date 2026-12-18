---
name: lateral-movement-scan
description: Look for lateral movement and scanning inside the network: one host contacting many internal hosts or ports, SMB, RDP and SSH use. Load it when the user asks about scans, lateral movement or a host contacting many internal hosts.
version: 1
---

# Lateral movement and scans

Outcome: the internal hosts that fan out to many peers or ports, with the protocols, or none.

1. `describe_table` for `flows`. Load flow-sql-rules.
2. Fan-out per client over the window: `uniqExact` of server IP and of `IP_DST_PORT`, `count(*)`, `sum(PACKETS)`. A scan has many peers or ports with few packets per flow. Keep the top 20.
3. Restrict to internal destinations with `isIPAddressInRange` on the subnets from `list_networks`.
4. Admin protocols: filter `L7_PROTO` for SMB, RDP, SSH, WinRM, Telnet (get the ids with `resolve_proto`). A workstation talking SMB or RDP to many other workstations is suspicious; an admin host or a server is often normal.
5. Failed attempts: many flows with few bytes in both directions, or reset flows, to many peers. `get_host_info` shows contacted peers that gave no response and unidirectional flows.
6. First time: compare with the previous day. A host that never contacted these peers before is a stronger signal.
7. Alerts: scan and brute force alerts of the host in `flow_alerts_view` (name contains Scan or Brute, load flow-alert-queries) and `is_cli_attacker`.
8. Report per host: peers, ports, protocols, first seen, the alerts, and a confidence.

Do not flag a vulnerability scanner, monitoring system or admin jump host as an attacker without asking whether it is expected.
