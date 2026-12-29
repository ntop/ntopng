---
title: "Hosts Map: Spot Anomalous Hosts on a Bubble Chart (Anomaly Detection)"
description: "Bubble chart of the active hosts by flows, alerts, DNS, SYN/RST packets or score: outliers far from the others are anomalies such as scanners or infected hosts."
outline: [2, 3]
---

# Hosts Map {#hosts-map}

The active hosts as bubbles on a chart, placed by the criteria you choose (e.g. flows as client
against flows as server). Normal hosts cluster together; a host far from the others behaves
differently and is worth a look. A quick visual anomaly detection (network threat detection).

| | |
|---|---|
| **Menu** | Network › Hosts Map |
| **URL** | `/lua/pro/enterprise/hosts_map.lua` |
| **Available since** | ntopng 5.4 |
| **License** | Enterprise M and up |
| **Requirements** | Not on the System interface, a view of several interfaces or in ASN mode; not in the Infrastructure view |

::: info
Without an Enterprise license the page redirects to the home page.
:::

![Hosts Map](../../img/ui_guide/ui-hosts_map.png "Hosts Map, criteria All Flows")

## What You See {#what-you-see}

- **Bubbles**: up to 64 local hosts (blue, hosts in your networks) and up to 64 remote hosts
  (green) currently active on the interface. The size of a bubble is the traffic of the host.
- **Axes**: the two values of the chosen criteria. With **All Flows**, the horizontal axis is
  **Flows as Server** and the vertical axis is **Flows as Client**. A host high on the chart
  opens many connections; a host far to the right receives many.
- **Legend**: **Local Hosts** and **Remote Hosts**. Click a name to hide or show that group.
- Click a bubble to open the details page of that host.

## What You Can Do With It {#what-you-can-do}

- Find a scanner: with **Unreacheable Flows** or **SYN Distribution**, a host far above the others sends many failed or SYN-only connections.
- Find a host under attack or attacking: with **Host Score**, the vertical axis is the score as victim and the horizontal axis the score as attacker.
- Find a download or upload heavy host: with **Traffic Ratio**, hosts at the extremes only download or only upload.
- Click the suspicious bubble to read its flows and alerts in the host details.

## Actions {#actions}

### Criteria {#criteria}

The **Criteria** menu chooses what the two axes show. The chart reloads at once and the choice
is kept in the page address, so you can bookmark it. **Clear filters** goes back to **All Flows**.

![Criteria menu](../../img/ui_guide/ui-hosts_map-criteria.png "Criteria menu")

| Criteria | Horizontal axis | Vertical axis |
|---|---|---|
| **All Flows** | Flows as Server | Flows as Client |
| **Unreacheable Flows** | Unreachable Flows as Server | Unreachable Flows as Client |
| **Total Alerted Flows** | Alerted Flows as Server | Alerted Flows as Client |
| **DNS Queries vs Replies** | Positive DNS Replies Received | DNS Queries Sent |
| **SYN Distribution** | SYN Sent | SYN Received |
| **SYN vs RST** | SYN Sent | RST Received |
| **SYN vs SYNACK** | SYN Sent | SYN/ACK Received |
| **TCP Packets Sent/Received** | TCP Packets Sent | TCP Packets Received |
| **TCP Bytes Sent/Received** | TCP Bytes Sent | TCP Bytes Received |
| **Active Alerted Flows** | Alerted Flows as Server | Alerted Flows as Client (flows still active) |
| **Traffic Ratio** | Bytes Ratio (-100 download, 0 mixed, 100 upload) | Packets Ratio (-1 download, 0 mixed, 1 upload) |
| **Host Score** | Score as Attacker | Score as Victim |
| **Flows with Blacklisted Hosts** | Client flows with blacklisted hosts | Server flows with blacklisted hosts |
| **Hosts with RX-Only TCP Flows** | RX-only TCP flows as client | RX-only TCP flows as server |

::: info
**SYN Distribution**, **SYN vs RST** and **SYN vs SYNACK** need packet counters: they are
not offered on interfaces that receive flows (NetFlow, sFlow, ZMQ) or on views.
:::

![Host Score criteria](../../img/ui_guide/ui-hosts_map-score.png "Criteria Host Score")

![DNS criteria](../../img/ui_guide/ui-hosts_map-dns.png "Criteria DNS Queries vs Replies")

The page has no tabs, no toolbar buttons and no row actions: the criteria menu and the bubbles are everything.

## Related Pages {#related-pages}

- [Hosts](/ui_guide/if_stats/hosts.md): the full table of the active hosts
- [Geo Map](/ui_guide/if_stats/hosts.md#tab-geo-map): the same hosts placed on a world map
