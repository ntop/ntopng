---
name: qoe-analysis
description: Quality of experience analysis of a host, application or the network: QoE score, latency, TCP health, and which flows or peers hurt it. Load it when the user asks about QoE, slow connections, poor experience, latency or retransmissions.
version: 1
---

# QoE analysis

Outcome: is the experience good or poor, for whom, since when, and the most likely cause.

1. `describe_table` for `flows`. Load flow-sql-rules. `QOE_SCORE` is 0 (bad) to 100 (perfect); 255 means unknown and must be excluded.
2. Scope: one host (client or server IP), one application (`L7_PROTO`), or everything. Use the epoch bounds of the request.
3. Distribution: flows by QoE band: `countIf(QOE_SCORE >= 80)`, `countIf(QOE_SCORE >= 50 AND QOE_SCORE < 80)`, `countIf(QOE_SCORE < 50)`, only where `QOE_SCORE != 255`. Add the average and the share below 50.
4. For a host also call `get_host_info`: its QoE buckets (excellent, good, degraded, poor), TCP retransmissions and lost packets sent and received, and DNS errors.
5. Latency: average and 95th percentile of `CLIENT_NW_LATENCY_US`, `SERVER_NW_LATENCY_US` and `APPL_LATENCY_US` where above 0, shown in ms. Where it is high tells the cause:
   - Client network latency high: the problem is between the probe and the client (Wi-Fi, access link).
   - Server network latency high: the path to the server (WAN, remote site).
   - Application latency high with low network latency: the server or the application is slow.
6. Who is affected: group the poor flows (`QOE_SCORE < 50`) by server IP, `L7_PROTO`, `DOMAIN_NAME` and destination ASN. A single server or ASN is a remote problem; many different ones point to the local network or the link.
7. When: group by `toStartOfHour(FIRST_SEEN)` to see if it is constant or at peaks. Use `list_timeseries` and `get_timeseries` for host or interface traffic around the peaks: saturation explains poor QoE.
8. Report: the verdict (good, degraded, poor), the number behind it, the most likely cause with the evidence, and at most 3 next steps. One chart at most (load charts-and-maps).

Latency columns are microseconds. Do not average QoE over flows with score 255. Do not blame the network when only the application latency is high.
