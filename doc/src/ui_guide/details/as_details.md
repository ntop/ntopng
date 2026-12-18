---
title: "AS Details: Autonomous System Traffic, Flow Exporters and BGP Peers"
description: "Network monitoring of one Autonomous System (ASN): ingress/egress traffic by NetFlow/IPFIX exporter and interface, AS-to-AS traffic and historical charts."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "historical|Historical Data"]
---

# AS Details {#as-details}

The page of one Autonomous System (AS, a network with its own number, the ASN, run by an ISP, a cloud or a content provider). It answers "through which flow exporters and interfaces does the traffic of this AS enter and leave, and which other ASes does it talk to?". It is useful for bandwidth monitoring, peering and transit analysis with a NetFlow/IPFIX/sFlow collector.

| | |
|---|---|
| **Menu** | Network › Autonomous Systems, then the main button of a row (see [Autonomous Systems](/ui_guide/if_stats/autonomous_systems.md#exporters-stats)) |
| **URL** | `/lua/as_overview.lua?asn=<ASN>&ifid=<interface id>` |
| **Available since** | ntopng 6.6 |
| **License** | Community (past time ranges need Enterprise XL, the interface role filter needs Enterprise M) |
| **Requirements** | An ASN number in the address. The **Historical Data** tab needs the Autonomous System timeseries enabled in Preferences |

::: info
The diagrams and tables are filled from flows sent by an nProbe or other flow exporter (NetFlow, IPFIX, sFlow) that carry the AS and the exporter interface. On a plain packet capture the page opens with "No Data Available. Is the ASN still doing traffic?", as in the screenshots below.
:::

![AS Details](../../img/ui_guide/ui-as_details.png "AS Details, Overview tab (no exporter data on this instance)")

## What You See {#what-you-see}

The title shows **Autonomous Systems / ASN &lt;number&gt;** with a way back to the [Autonomous Systems](/ui_guide/if_stats/autonomous_systems.md) list. Under it are the two tabs, and on the right the **Open Alerts Explorer** button and a **⋮** menu.

- **Open Alerts Explorer**: the alerts currently engaged for this AS. It is greyed out, with a hint, when alerts are disabled.
- **⋮** menu: shortcuts to other pages filtered on this AS.

## What You Can Do With It {#what-you-can-do}

- **See where an AS enters your network**: the diagram shows the flow exporters and interfaces that carry its traffic.
- **Find who it talks to**: switch to **AS Traffic** to list the other ASes and the transit ASes in between.
- **Look at the past**: pick a time range (Enterprise XL with ClickHouse) or open **Historical Data**.
- **Jump to the details**: open its flows, hosts or alerts.

## Actions {#actions}

### More Menu {#more-menu}

![More menu](../../img/ui_guide/ui-as_details-more-menu.png "The ⋮ menu")

Both items only open another page, nothing is changed:

- **Open Live Flows**: the [Active Flows](/ui_guide/flows/active_flows.md) of this AS.
- **Open Hosts**: the [Hosts](/ui_guide/if_stats/hosts.md) of this AS.

### View Options {#view-options}

![View options](../../img/ui_guide/ui-as_details-view-options.png "View Options menu")

Chooses what the diagram and the table show:

| Option | Meaning |
|---|---|
| **Ingress/Egress Interfaces** | The AS at the center, with the traffic coming in from the exporter interfaces on the left and going out on the right. The table lists each **Flow Exporter** and **Interface** with **Bytes Sent**, **Bytes Rcvd** and **Total Bytes**. |
| **AS Traffic** | The traffic between this AS and the other ASes. The table lists each **Autonomous System** with its **Src Transit AS** and **Dst Transit AS** (the ASes the traffic passes through). |
| **Customer Breakdown** | A table of **My Customers ASNs** with their traffic. Not offered for ASes configured as customers. |

Click a node of the diagram to open the page linked to it. The diagram refreshes every 10 seconds when auto-refresh is on.

### Time Range {#time-range}

![Time range](../../img/ui_guide/ui-as_details-time.png "Time range menu")

**Live** shows the current traffic. **Last 2 Hours** to **Last Year** and the two date boxes (then **Apply**) show a past range. The refresh button reloads the data. The range selector is shown with Enterprise XL and ClickHouse flows; without them the page is live only.

### Interface Role {#interface-role}

![Interface role](../../img/ui_guide/ui-as_details-interface-role.png "Interface Role menu")

Shown with **Ingress/Egress Interfaces** and Enterprise M. **Transit + Peering + IX** keeps the interfaces whose SNMP role is transit, peering or internet exchange; **All** shows every interface.

### Table Actions {#table-actions}

Rows have buttons that only open other pages:

- **Flows**: the live flows of that exporter interface or AS pair, or, in a past range, the historical flows (needs ClickHouse).
- **Timeseries** (Ingress/Egress table): the chart of that exporter interface in **Historical Data**. Disabled for ASN 0 or when the AS timeseries are off.

The table tools (rows per page, show or hide columns, reload, **Search**) work as in other tables.

## Overview Tab {#tab-overview}

The default tab, described above: view options, time range, diagram and table. A note under it explains the diagram.

## Historical Data Tab {#tab-historical}

![Historical Data](../../img/ui_guide/ui-as_details-historical.png "Historical Data tab")

Charts of the traffic of the AS over time: **Sent** and **Rcvd**, compared with the previous period (the "30m ago" lines). Tools: time range and **Apply**, **Actions** menu, a series selector (**Traffic (RX + TX)**), **Separate** or **Combined**, **Stacked** and **Manage Timeseries**. Below it a table with average, 95th percentile, maximum, minimum and total.

The tab is greyed out, with a hint, until the Autonomous System timeseries are enabled in Preferences.

## Related Pages {#related-pages}
- [Autonomous Systems](/ui_guide/if_stats/autonomous_systems.md): the list of ASes.
- [Hosts](/ui_guide/if_stats/hosts.md): the hosts of the AS.
