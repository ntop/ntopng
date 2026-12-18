---
name: network-health-report
description: Short network health report: traffic, top talkers, protocols, alerts, latency and QoE, for an interface or the whole network. Load it for requests like 'how is the network', 'daily report' or 'summary of today'.
version: 1
---

# Network health report

Outcome: a one-page report with numbers and three findings.

1. `get_infrastructure_stats` for hosts, flows and engaged alerts. `get_interface_addresses` if the interface matters.
2. Traffic: `query` on `flows` for total bytes, flows and active clients in the window, and the same for the previous equal window to show the change in percent. Load flow-sql-rules.
3. Top 5 talkers by bytes, top 5 applications (join `l7_protocols`), top 5 destination countries.
4. Alerts: count of `flow_alerts_view` by alert name and severity, top 5 (load flow-alert-queries). New alert names compared with the previous window are the most interesting.
5. Quality: average and 95th percentile of `CLIENT_NW_LATENCY_US`, `SERVER_NW_LATENCY_US` and `APPL_LATENCY_US` (only flows where they are above 0), and the share of flows with `QOE_SCORE` below 50 (exclude 255). Load qoe-analysis for the detail.
6. Findings: at most 3, each one a fact with a number, and the next step.
7. One chart at most (load charts-and-maps), for the metric with the largest change.

Latency columns are microseconds: divide by 1000 for ms. Do not compare windows of different length.
