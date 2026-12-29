---
title: "Hash Table Details: History of ntopng Memory Tables for Network Monitoring"
description: "Chart the active and idle entries of one ntopng hash table (flows, hosts, MACs...) over time to size memory and spot overload in network traffic analysis."
outline: [2, 3]
---

# Hash Table Details {#hash-table-details}

The history of one hash table of an interface. A hash table is the memory table where ntopng keeps
its flows (connections), hosts, MAC addresses, VLANs, countries or autonomous systems. The page
answers "how many entries did this table hold over time, and are they growing?".

| | |
|---|---|
| **Menu** | None: opened from Health › Interfaces Status › Internals › Hash Tables |
| **URL** | `/lua/hash_table_details.lua?ifid=<interface>&hash_table=<name>` |
| **Available since** | ntopng 3.8 |
| **License** | Community |
| **Requirements** | The **System** interface selected; timeseries enabled in the preferences |

::: info
The page opens only from the **Timeseries** button of a row in
[Interfaces Status](/ui_guide/health/interfaces_status.md#hash-tables). Without a hash table name
it goes back to that list.
:::

![Hash Table Details](../../img/ui_guide/ui-hash_table_details.png "Hash Table Details, FlowHash of an interface")

## What You See {#what-you-see}

The title bar shows **Hash Tables** (a link back to the list) and the name of the table, e.g.
`FlowHash`. Below it are the time and chart controls, the chart and a summary table.

| Item | Meaning |
|---|---|
| **active entries** | Items of the table in use at that minute. |
| **idle entries** | Items that ended and wait to be purged. |
| Dashed lines | The same values 30 minutes (or the chosen period) earlier, to compare. |
| **Average**, **95th Percentile**, **Max**, **Min**, **Total** | Statistics of each series over the period shown. |

Click a name in the chart legend to hide or show that series.

## What You Can Do With It {#what-you-can-do}

- **Spot growth**: a table whose active entries keep climbing may need a larger memory limit or point to a scan or attack.
- **Compare with the past**: the dashed lines show the previous period.
- **Zoom**: drag over the chart to select a period.

## Actions {#actions}

### Time selector {#timeframe}

![Time selector](../../img/ui_guide/ui-hash_table_details-timeframe.png "The period menu")

The first menu picks a period (**Last 10 Mins** to **Last Month**). The two date boxes set an
exact range; press **Apply** to load it. The round arrows button refreshes the chart.

### Metric, Separate and Combined {#metric}

The metric menu (e.g. **Flows**) and the **Separate** / **Combined** buttons choose what is
charted and whether each series has its own chart. **Manage Timeseries** opens the list of
series that can be added to the chart; **Stacked** stacks the series.

### Actions menu {#actions-menu}

![Actions menu](../../img/ui_guide/ui-hash_table_details-actions.png "The Actions menu")

| Item | What it does |
|---|---|
| **Manage Snapshots** | Opens the saved chart snapshots. |
| **Export Chart Image as .png** | Downloads the chart as an image. |
| **Jump to Historical Flows** | Opens the historical flows of the same period (needs flows dump to ClickHouse). |

The arrow at the top right goes back to the previous page.

## Related Pages {#related-pages}
- [Interfaces Status](/ui_guide/health/interfaces_status.md#hash-tables): the list of hash tables with their utilization.
