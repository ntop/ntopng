---
title: "Traffic Dashboard: Real-Time Network Traffic Monitoring Overview"
description: "The ntopng home page: live bandwidth, top applications (DPI), top talkers, traffic quality and alerts of a network interface at a glance."
outline: [2, 3]
---

# Traffic Dashboard {#traffic-dashboard}

The first page after login. It answers "what is happening on my network right now?": how much
traffic, which applications, which hosts and how many alerts, for the selected network interface.

| | |
|---|---|
| **Menu** | Dashboard › Traffic Dashboard |
| **URL** | `/lua/index.lua` (also `/`) |
| **Available since** | All versions; widget layout since 6.0 |
| **License** | Community, Pro, Enterprise (more widgets with higher editions) |
| **Requirements** | A network interface selected (not the System interface or a pcap file) |

![Traffic Dashboard](../../img/ui_guide/ui-traffic_dashboard.png "Traffic Dashboard (Enterprise XXL)")

## What You See {#what-you-see}

The dashboard is a grid of widgets. Each widget shows its time range under the title:
**Live** (now), **Last 1 Hour**, **Since Startup** (since ntopng started) or a past period such as
**1 Week Ago · 1 Day**. The time of the last update is at the bottom right.

| Widget | What it shows | Edition |
|---|---|---|
| **Active Local Hosts** | Hosts of your networks seen now. Click to open the hosts list. | Pro and up |
| **Active Flows** | Flows (connections between two hosts) active now. Click to open the flows list. | Pro and up |
| **Engaged Alerts** | Alerts still active now. Click to open them. | Pro and up |
| **Problems** | Open problems by severity (Emergency, Critical, Error, Warning), replacing Engaged Alerts. Click to open them. | Enterprise XXL with Issues enabled, since 7.2 |
| **Interfaces Traffic** | Bandwidth sent and received in the last hour. | Pro and up |
| **Quality** | Share of flows by quality of experience (QoE): Excellent, Good, Acceptable, Degraded, Poor, Unknown. | Enterprise, since 6.4 |
| **Top Applications** | Applications found by deep packet inspection (DPI), e.g. TLS, DNS, Zabbix: a chart of the last hour and a live share. | All |
| **Top Local Hosts** / **Top Remote Hosts** | Hosts of your networks and external hosts that move the most traffic now. | Pro and up |
| **Top Local Hosts** / **Top Remote Hosts** (past day) | The same, for one day a week ago. | Enterprise, with ClickHouse |
| **Traffic Classification** | Traffic by protocol class: Safe, Acceptable, Fun, Unsafe, Dangerous. | All |
| **Server Ports** | Diagram of traffic from VLANs to applications to server ports. | Enterprise |
| **Top Flow Talkers** / **Top Hosts** | Pairs of hosts that talk the most, and busiest hosts. | Community |

::: info
The widgets depend on the license. The Community edition shows Top Flow Talkers, Top Hosts, Top
Applications and Traffic Classification. Pro adds the counters, the traffic chart and the top
local and remote hosts. Enterprise adds Quality and Server Ports. The past-day tables need flows
stored in ClickHouse (`-F clickhouse`).
:::

![Traffic Dashboard, lower widgets](../../img/ui_guide/ui-traffic_dashboard-server-ports.png "Top hosts, Traffic Classification and Server Ports")

## What You Can Do With It {#what-you-can-do}

- **Spot a traffic spike**: a peak in **Interfaces Traffic** or **Top Applications** shows when it
  happened and which application caused it. E.g. a tall Github area at 09:35 means a large download.
- **Find who uses the bandwidth**: **Top Local Hosts** lists the hosts of your network with the
  highest traffic. Click a host to open its details.
- **Check security at a glance**: engaged alerts, **Critical** or **Emergency** problems, or
  **Unsafe** and **Dangerous** traffic in **Traffic Classification** need attention. Click the
  counter to open the list.
- **Check user experience**: a growing **Degraded** or **Poor** share in **Quality** points to slow or
  lossy connections.
- **Compare with the past**: the past-day tables show the top hosts of the same day last week.
- **Hide a series**: click a name in a chart legend; the **Stacked** switch shows the total.

## Actions {#actions}

The dashboard is read-only: it has no Add, Edit or Delete buttons. These controls are available.

### Stacked Switch {#stacked-switch}

Every time chart has a **Stacked** switch. Off, each series is drawn on its own; on, the series are
piled up so the top line is the total.

![Stacked switch on](../../img/ui_guide/ui-traffic_dashboard-stacked.png "Top Applications with Stacked on")

### Legend {#legend}

Click a name or its checkbox in a chart legend (e.g. **TLS**, **Sent**) to hide or show that series.
Drag on a chart to zoom into a time range.

### Server Ports Zoom {#server-ports-zoom}

The **Server Ports** diagram has two orange magnifier buttons at its top right: **+** zooms in,
**-** zooms out.

### Interface Menu {#interface-menu}

The interface button at the top left lists the interfaces. Choose one to reload the dashboard with
its data. **System** opens the System Status page instead. Nothing is changed by opening the menu.

![Interface menu](../../img/ui_guide/ui-traffic_dashboard-interface-menu.png "Interface menu")

### Clickable Widgets {#clickable-widgets}

The counters (**Active Local Hosts**, **Active Flows**, **Engaged Alerts** or **Problems**) open the
matching list. Host names in the top tables open the host details. The small badges next to the
interface name show hosts, devices, flows and alerts and also open their lists.

## Special Views {#special-views}

- **System interface**: the menu sends you to the [System Status](/ui_guide/health/system_status.md) page instead.
- **pcap file**: when the interface reads a capture file, you land on the interface details page.
- **Infrastructure view** (Enterprise L and up) and **Light view** show their own widget sets.

## Related Pages {#related-pages}

- [Dashboard in detail](/ui_guide/dashboard/traffic_dashboard.md): the widgets of every edition, explained.
- [Alerts](/basic_concepts/alerts.md): what alert severities and scores mean.
