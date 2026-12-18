---
title: "Autonomous Systems: Traffic per ISP and Network Operator (ASN)"
description: "Network traffic analysis per autonomous system (ASN): which ISPs and operators your hosts talk to, with traffic, score, alerts and transit ASN statistics."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "historical|Historical Data"]
---

# Autonomous Systems {#autonomous-systems}

The autonomous systems (ASes: networks run by one operator, such as an ISP, a cloud provider or a company) of the hosts seen on the interface. It answers "which operators does my traffic go to, and how much traffic, risk and alerts does each one have?".

| | |
|---|---|
| **Menu** | Network › Autonomous Systems |
| **URL** | `/lua/as_stats.lua` |
| **Available since** | All versions |
| **License** | Community for the table; Enterprise for the chart; Enterprise M for the **Interface Role** filter |
| **Requirements** | A network interface selected (not the System interface); a geolocation database installed (the ASN of each host comes from it); not a viewed interface. The chart and the **Historical Data** tab need the Autonomous System timeseries enabled in Preferences; past time ranges need flows dump to ClickHouse |

::: info
The menu entry is hidden when no geolocation database is available or the interface is a viewed one. The menu then shows the reason and what to do.
:::

![Autonomous Systems](../../img/ui_guide/ui-autonomous_systems.png "Autonomous Systems, Overview tab")

## What You See {#what-you-see}

From top to bottom: the tabs, the time range, the filters, the **Top Active ASN** chart and the table of ASes.

### Chart {#chart}
The **Top Active ASN** chart draws the traffic sent (above the zero line) and received (below it) by the busiest ASes over the selected time range. Each AS has its own legend entry: click it to hide or show the AS. **Stacked** piles the ASes on top of each other. The chart needs an Enterprise license and the AS timeseries enabled; it is hidden for the transit ASNs. When there is no traffic in the range, the chart shows "No Data Found".

### Table {#table}

| Column | Meaning |
|---|---|
| **Actions** | Buttons to open the AS details and the related pages, see [Actions](#actions). |
| **ASN** | Autonomous system number. ASN 0 groups the private hosts (local addresses that belong to no AS). |
| **Name** | Name of the AS, with links to RIPEstat and PeeringDB (public information about the AS, opened on another site) and icons for its role and category when set in the ASN configuration. |
| **Current Hosts** | Hosts of the AS active now. |
| **Score** | Risk level ntopng gives to the AS: the sum of the scores of its hosts. |
| **Alerted Flows** | Flows (connections) of the AS that raised an alert. |
| **Traffic Breakdown** | Bar with the share of traffic sent (orange) and received (green). |
| **Throughput** | Traffic now. The table is sorted by it, highest first. |
| **Traffic** | Traffic since ntopng started (Live) or in the selected range. |

In ASN mode (ntopng started to monitor ASNs) **Current Hosts**, **Score** and **Alerted Flows** are replaced by **Breakdown Role**: a bar with the share of traffic of the AS by interface role (Other, Transit, Peering, IX).

In **Live** the table adds up the traffic since ntopng started and does not follow the chart range; a note above the table says so. With ClickHouse, a past range shows the data stored there.

## What You Can Do With It {#what-you-can-do}
- **Find who you exchange the most traffic with**: sort by **Throughput** or **Traffic**.
- **Spot risky operators**: sort by **Score** or **Alerted Flows**, e.g. an AS with many alerted flows may host a scanner or malware.
- **Look at the past**: pick a range such as **Last Day** (needs ClickHouse).
- **Show only your own networks**: **ASN Filter: My ASNs**.
- **See how much traffic crosses you**: **ASN Filter: Transit ASNs**.
- **Find one AS**: type part of its number or name in **Search**.
- **Dig into an AS**: use the buttons of its row.

## Filters and Toolbar {#filters}
The filters are kept in the page address, so a filtered view can be bookmarked or shared. They apply to the chart and to the table. When a filter is not the default, **Clear filters** appears next to them.

### Time Range {#time-range}
![Time range](../../img/ui_guide/ui-autonomous_systems-time-range.png "Time range menu")

Shown with ClickHouse enabled. **Live** (the traffic since startup), **Last 30 Mins**, **Last Hour**, **Last 12 Hours** (the default), **Last Day**, **Last Week**, or two dates with **Apply**. The refresh button reloads chart and table. Without ClickHouse the page is always Live and the chart has its own range picker.

### ASN Filter {#asn-filter}
![ASN filter](../../img/ui_guide/ui-autonomous_systems-asn-filter.png "ASN Filter menu")

| Option | Shows |
|---|---|
| **All ASNs** | Every AS (default). |
| **My ASNs** | The ASes of your organization. |
| **My Customers ASNs** | The ASes of your customers, connected to the Internet through you. |
| **Relevant Remote ASNs** | The remote ASes you marked as relevant. |
| **Other** | The ASes not in any list. |
| **Transit ASNs** | The transit ASes, see [Transit ASNs](#transit). |

The lists are set in the ASN configuration of the preferences.

### Interface Role {#interface-role}
![Interface role](../../img/ui_guide/ui-autonomous_systems-role-filter.png "Interface Role menu")

Needs Enterprise M. Keeps the traffic seen on the interfaces (of SNMP devices) with the role **IX** (Internet exchange), **Peering** or **Transit**; **All Roles** is the default.

### Search and Table Tools {#table-tools}
Above the table: rows per page, show or hide columns, reload and **Search**. Click a column title to sort by it.

## Actions {#actions}
![Row actions](../../img/ui_guide/ui-autonomous_systems-actions-menu.png "Actions of an AS")

Each row has a main button and an arrow with a menu. The actions only open other pages: nothing is changed.

### Exporters Stats {#exporters-stats}
The main button (arrows leaving a box) opens the [AS Details](/ui_guide/details/as_details.md) page. It is disabled with a hint when the flows do not come from an nProbe exporter, for ASN 0 (private hosts) and, in a past range, for ASes no longer active.

### Flows of this AS {#as-flows}
Live: the live flows of the AS. In a past range: the historical flows of that range (needs ClickHouse).

### Hosts of this AS {#as-hosts}
Opens the [Hosts](/ui_guide/if_stats/hosts.md) page filtered by the AS. Disabled in a past range for ASes no longer active.

### Timeseries {#as-timeseries}
Opens the **Historical Data** chart of the AS. Disabled when the AS timeseries are not enabled.

### AS details {#as-details}
Opens `/lua/as_overview.lua?asn=...`, the page of one AS: its overview and its historical charts, with shortcuts to its alerts, flows and hosts. See [AS Details](/ui_guide/details/as_details.md).

## Transit ASNs {#transit}
![Transit ASNs](../../img/ui_guide/ui-autonomous_systems-transit.png "ASN Filter: Transit ASNs")

Choosing **Transit ASNs** replaces the table with the traffic that other ASes send through you: each transit AS is listed with the destination AS of its traffic.

| Column | Meaning |
|---|---|
| **Transit ASN**, **Transit AS** | The AS the traffic passes through. |
| **Destination ASN**, **Destination AS** | The AS the traffic is going to. |
| **Transit Share** | Share of the transit traffic of the AS going to that destination. |
| **Transit Traffic** | Traffic of the transit AS to that destination. |
| **Traffic** | Total traffic of the transit AS. |

The transit ASes are the BGP peer ASes of the flows that differ from the AS of the flow endpoints, so the table is empty when no flow carries this information (e.g. the exporter does not send it). In the example the range has no such flows.

## Historical Data Tab {#tab-historical}
![Historical Data](../../img/ui_guide/ui-autonomous_systems-historical.png "Historical Data tab")

Charts of the traffic of one AS over time, with the usual chart tools: time range and **Apply**, an **Actions** menu, **Stacked**, comparison with the previous period (the dashed "30m ago" lines), **Separate** or **Combined** charts and **Manage Timeseries**. Pick the AS in the first dropdown (**No ASN** until you choose one). Below the chart, a table with the average, 95th percentile, maximum, minimum and total of **Sent** and **Rcvd** traffic.

The tab is disabled, with a hint, until the Autonomous System timeseries are enabled in Preferences.

## Related Pages {#related-pages}
- [Hosts](/ui_guide/if_stats/hosts.md): the hosts of an AS.
- [Countries](/ui_guide/if_stats/countries.md): the same view per country.
