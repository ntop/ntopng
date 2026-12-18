---
title: "Flow Exporter Historical Data: NetFlow/IPFIX/sFlow Exporter Traffic Charts"
description: "Traffic history of one NetFlow, IPFIX or sFlow exporter (router or switch): charts, statistics and top interfaces for network monitoring."
outline: [2, 3]
tab_param: page
tabs: ["interfaces|Interfaces", "historical|Historical Data", "config|Settings"]
---

# Flow Exporter Historical Data {#exporter-details}

The traffic history of one flow exporter (a router or switch that sends NetFlow, IPFIX or sFlow
records, directly or through nProbe). It answers "how much traffic did this exporter report
over time, and which of its interfaces carried it?".

| | |
|---|---|
| **Menu** | Flows › Flow Exporters › nProbe › Exporters › (click an exporter) › Historical Data |
| **URL** | `/lua/pro/enterprise/exporter_details.lua?ip=<exporter IP>` |
| **Available since** | ntopng 6.2 |
| **License** | Enterprise M and up |
| **Requirements** | A network interface (not the System interface) receiving flows from the exporter; flow exporters timeseries enabled in the preferences |

::: info
The **Historical Data** tab is greyed out, and a notice is shown, when the flow exporters
timeseries are disabled. Enable them in the preferences, in the timeseries section. Without
them the chart stays empty.
:::

![Flow Exporter Historical Data](../../img/ui_guide/ui-exporter_details.png "Historical Data of a flow exporter (no traffic reported in the selected time range)")

## What You See {#what-you-see}

At the top, the path **nProbe / Exporters / &lt;exporter&gt;** (click a part to go back) and the
tabs of the exporter: **Interfaces**, **Historical Data** (this page) and **Settings**
(administrators only). If the exporter is unknown, the page only says so.

Below the tabs:

- **Time range bar**: a preset list, the start and end dates, **Apply**, a refresh button and the **Actions** menu.
- **Chart**: the traffic of the exporter in the selected range, by default **Traffic RX/TX** (bytes received and sent by the exporter). The legend above the chart turns each line on or off, and **Stacked** stacks them.
- **Statistics table**: for each line of the chart, its **Average**, **95th Percentile**, **Max**, **Min** and **Total**.
- **Top Interfaces table**: the interfaces of the exporter, with **Interface Name**, **Sent**, **Received**, **Traffic**, **Percentage** and **Throughput**, in the selected range. It says "No traffic in the selected time interval" when the exporter sent nothing.

## What You Can Do With It {#what-you-can-do}

- Look at an older period: pick a preset or set the dates, then press **Apply**. E.g. choose **Last Day** to see yesterday's traffic.
- Compare with the past: each line also has a "30m ago" line (same range shifted back) in the legend.
- Find the busiest interface of a router: sort the Top Interfaces table by **Traffic**.
- Choose another metric from the metric list (e.g. **Traffic RX/TX**), and show the lines in separate charts (**Separate**) or in one (**Combined**).

## Time Range {#time-range}

![Time range](../../img/ui_guide/ui-exporter_details-time-range.png "The time range presets")

Presets: **Last 10 Mins**, **Last 30 Mins**, **Last Hour**, **Last 2 Hours**, **Last 6 Hours**,
**Last 12 Hours**, **Last Day**, **Last Week**, **Last Month**. Changing a preset or a date
only changes what you see; nothing is saved.

## Actions {#actions}

![Actions menu](../../img/ui_guide/ui-exporter_details-actions.png "The Actions menu")

### Manage Snapshots {#manage-snapshots}
Opens the list of the chart snapshots (saved views of a chart with its time range) so you can
open or share them. Taking a snapshot saves it on the ntopng server.

### Export Chart Image as .png {#export-chart-image}
Downloads the current chart as a PNG image. Nothing changes on the server.

### Jump to Historical Flows {#jump-to-historical-flows}
Opens the historical flows of the same time range. It needs flows dumped to ClickHouse
(`-F clickhouse`).

### Manage Timeseries {#manage-timeseries}

![Manage Timeseries](../../img/ui_guide/ui-exporter_details-manage-timeseries.png "The Manage Timeseries dialog")

The **Manage Timeseries** button opens a dialog with two tabs:

| Tab | What it does |
|---|---|
| **Add Timeseries** | Add another metric to the chart. |
| **Manage Timeseries** | Choose the lines of each metric (here **In Bytes** and **Out Bytes**): **Past** (the same range shifted back, for comparison), **Avg** (average line) and **95th Perc** (95th percentile line). |

**Apply** redraws the chart with the new choice. **Cancel** closes the dialog without changes.

## Interfaces Tab {#tab-interfaces}
Lists the interfaces of this exporter with their traffic. See
[Exporters/Interfaces Stats](/ui_guide/flows/exporters_interfaces_stats.md).

## Settings Tab {#tab-config}
Administrators only. The settings of the exporter.

## Related Pages {#related-pages}
- [nProbe](/ui_guide/flows/nprobe.md): the probes and exporters that send flows to ntopng
- [Exporters/Interfaces Stats](/ui_guide/flows/exporters_interfaces_stats.md): all exporter interfaces and their traffic
