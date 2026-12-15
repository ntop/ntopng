---
title: "Active Monitoring Checks: Reachability and Latency Alerts"
description: "Behavioural check of Active Monitoring measurements (ping, HTTP, speed test): threshold alerts."
outline: [2, 3]
---

# Active Monitoring Checks {#active-monitoring-checks}

Checks on the measurements of Active Monitoring. Enable and configure them in **Settings › Behavioural Checks**; see [Behavioural Checks](/checks_guide/index.md) for categories and scores.

## Checks {#checks}

### Active Scan {#active-scan}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise L | Not tied to an interface |

Alerts when an Active Scan (the nmap-based scan of configured hosts) finds something different from the previous scan: ports that opened or closed, which can mean a new service or a fixed vulnerability.

**Triggered when:**
- The Active Scan engine puts an event in a queue and the check, once a minute, creates one alert per event.
- Events are generated when the open ports of a TCP or UDP port scan differ from the previous scan, when a scanned host does not answer (host down, last scan failed), or when a host is scanned that is not configured.
- Each alert reports the host, the scan type and, for port changes, the ports that opened and closed.

**Configure:** No parameters: only the enable switch. Hosts and scan types are configured in the Active Scan page.
