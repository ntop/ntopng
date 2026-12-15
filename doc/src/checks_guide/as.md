---
title: "AS Checks: Autonomous System Traffic Alerts"
description: "Behavioural checks run on autonomous systems (AS): traffic thresholds. Triggers and settings."
outline: [2, 3]
---

# AS Checks {#as-checks}

Checks run periodically on the autonomous systems seen in the traffic. Enable and configure them in **Settings › Behavioural Checks**; see [Behavioural Checks](/checks_guide/index.md) for categories and scores.

## Checks {#checks}

### AS Exporter Ranking Changed {#as-ranking-changed-check}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Enterprise XL | ZMQ (flow collection) |

Alerts when, for an AS you configured, the exporter and interface that carry most of its traffic change. It helps to notice a change of upstream provider or of routing.

**Triggered when:**
- It is evaluated once an hour, from the hourly ClickHouse flow aggregation (it needs ClickHouse), only if this check is enabled.
- For each AS of the configured customer, sub-customer and remote ASN lists, and for both directions (traffic to the AS and traffic from the AS), the top 5 pairs of exporter IP and SNMP interface by bytes in the last full hour are ranked.
- An alert is raised when the top pair (exporter and interface) differs from the previous hour. Other rank changes below the first place are ignored.

**Configure:** No parameters: only the enable switch. The ASNs are set in Policies, Network Config, ASN Config.
