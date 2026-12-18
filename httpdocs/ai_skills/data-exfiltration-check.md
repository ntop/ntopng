---
name: data-exfiltration-check
description: Look for data exfiltration: large or unusual outbound volume to rare destinations, uploads, off-hours transfers. Load it when the user asks about exfiltration, data leaks, large uploads or top uploaders.
version: 1
---

# Data exfiltration check

Outcome: the internal hosts that sent unusual volume outside, with the destination, or none.

1. `describe_table` for `flows`. Load flow-sql-rules.
2. Top senders to external destinations: per client IP sum `SRC2DST_BYTES` where the server is not local. Use `list_networks` for the local subnets and `isIPAddressInRange` to exclude them. Keep the top 20.
3. Baseline: for each top host compare the volume with the same host in the previous day (same query on the earlier window). A host sending far more than its own baseline is the signal, not a big absolute number.
4. Destination: for the top hosts group by server IP, `DOMAIN_NAME`, destination country and ASN. A rare destination (seen on few days, one client) is more suspicious than a cloud storage or CDN.
5. Time: group by hour with `toHour(FIRST_SEEN)`. Transfers outside working hours add weight.
6. Protocol: uploads over unusual ports or over DNS, ICMP or an unknown protocol add weight.
7. Check `flow_alerts_view` for alerts of the host (load flow-alert-queries) and `get_host_info` for its current state.
8. Report per host: volume out, baseline, top destination, time, protocol, and a confidence (low, medium, high).

Do not flag backups or software updates without a rare destination or an off-hours pattern.
