---
title: "Exporter Interface Overview: AS Traffic of One NetFlow/IPFIX/sFlow Interface"
description: "Traffic of one interface of a NetFlow, IPFIX or sFlow exporter: AS flow diagram, historical charts and port settings for bandwidth monitoring."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "historical|Historical Data", "config|Settings"]
---

# Exporter Interface Overview {#exporter-interface-overview}

The page of one interface (port) of a router, switch or firewall that sends NetFlow, IPFIX or sFlow to ntopng (a flow exporter). It answers "which autonomous systems (AS, the networks of internet providers) send and receive the traffic of this port, and how much traffic did it carry over time?".

| | |
|---|---|
| **Menu** | Flows › Flow Exporters › Exporters/Interfaces Stats, then the interface link of a row (the page has no menu entry of its own) |
| **URL** | `/lua/pro/exporter_interface_overview.lua?deviceIP=<exporter IP>&ifIdx=<interface index>` |
| **Available since** | ntopng 6.6 |
| **License** | Pro and up (flow diagram table and time range: Enterprise XL) |
| **Requirements** | A flow collector interface receiving flows from the exporter; **Historical Data** needs the flow exporters timeseries enabled; **Settings** needs an administrator user |

::: info
The table under the diagram and the time range selector need an Enterprise XL license. The time range selector also needs flows stored in ClickHouse (`-F clickhouse`). **Historical Data** is greyed out until the flow exporters timeseries are enabled in **Settings › Preferences › Timeseries**.
:::

![Exporter Interface Overview](../../img/ui_guide/ui-exporter_interface_overview.png "Overview tab: traffic of one exporter interface by AS")

## What You See {#what-you-see}

The title shows the path **Exporters/Interfaces Stats › exporter address › Interface N**. Click the first part to go back to the list, the second to open all the interfaces of that exporter. On the right, the **Flows** link opens the [Active Flows](/ui_guide/flows/active_flows.md) page showing only the flows seen on this interface.

Below the title are the tabs **Overview**, **Historical Data** and, for administrators, **Settings**. If the exporter is not known on the selected interface, the page says that the flow exporter was not found.

## Overview Tab {#tab-overview}

The default tab. It has a flow diagram and a table.

**Flow diagram (Sankey)**
: Traffic read from left to right: the ASes that send traffic, the exporter interface, and the ASes that receive it. The thicker the band, the more bytes. Move the mouse over a band for the value; click a node that has a link to open its page. The magnifier buttons at the top right zoom in and out. A band of zero bytes is drawn with a minimum width so it stays visible.

**View Options**
: The type of view. Today there is one: **AS View**, traffic of the interface grouped by AS.

**Time range**
: **Live** shows the current traffic and refreshes every 10 seconds when the auto refresh of the diagram is on. With an Enterprise XL license and ClickHouse, choose a preset (2 hours, 12 hours, day, week, month, year, custom) or use the calendar switch to pick the period with a slider. Click **Apply** after changing it.

**Table** (Enterprise XL)
: One row per AS seen on this interface:

| Column | Meaning |
|---|---|
| **Flow Exporter** | Address or name of the exporter; click it to open the exporter. |
| **Interface** | The interface index, with its role when set. Click it to open the interface. |
| **Autonomous System** | AS number and name of the remote side. |
| **Transit AS** | AS that carried the traffic between, when known. |
| **Bytes Sent** | Bytes sent by the exporter side to the AS. |
| **Bytes Rcvd** | Bytes received from the AS. |
| **Total Bytes** | Sent plus received. |

![Table](../../img/ui_guide/ui-exporter_interface_overview-table.png "The table of ASes seen on the interface")

Use the search box to find an AS, the column menu to choose the visible columns, and click a header to sort (the default is by Total Bytes).

## What You Can Do With It {#what-you-can-do}
- **Find who uses a link**: open the Overview and look at the thickest bands, or sort the table by **Total Bytes**.
- **See a past period**: pick a time range (Enterprise XL and ClickHouse).
- **Check the trend**: open **Historical Data** for the traffic charts of the port.
- **Name the port**: open **Settings** and set an alias and the link speeds.

## Historical Data Tab {#tab-historical}

Charts of the traffic of this interface over time (in and out bytes), with the usual time range selector, the **Traffic RX/TX** metric menu, **Separate** or **Combined** view, **Manage Timeseries** to add other metrics, and a table of average, 95th percentile, maximum, minimum and total. The **Actions** menu exports the chart data. Greyed out, with a hint, until the flow exporters timeseries are enabled.

![Historical Data](../../img/ui_guide/ui-exporter_interface_overview-historical.png "Historical Data tab")

## Settings Tab {#tab-settings}

Administrators only. A form with:

| Field | Meaning | Example |
|---|---|---|
| **Alias** | A name shown for the interface instead of its index. | `Uplink to ISP` |
| **Uplink (Out) Speed** | Speed of the port outwards, in Gbit. Minimum 0. | `1` |
| **Downlink (In) Speed** | Speed of the port inwards, in Gbit. Minimum 0. | `1` |

When you change a value a banner offers to save or discard the changes; saving stores them for the interface of this exporter.

![Settings](../../img/ui_guide/ui-exporter_interface_overview-settings.png "Settings tab")

::: tip
If the exporter is also an SNMP device known to ntopng, this tab only shows a button to open the SNMP interface page, where these settings live.
:::

## Related Pages {#related-pages}
- [Exporters/Interfaces Stats](/ui_guide/flows/exporters_interfaces_stats.md): the list of exporter interfaces this page opens from
- [Active Flows](/ui_guide/flows/active_flows.md): the live flows of this interface
- [SNMP Interface Details](/ui_guide/details/snmp_interface_details.md): port status and settings when the exporter is an SNMP device
