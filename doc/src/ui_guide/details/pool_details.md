---
title: "Host Pool Details: Traffic Charts of a Host Pool"
description: "Network monitoring of one host pool: historical traffic charts (sent and received) of a group of hosts, networks or MAC addresses, with snapshots and PNG export."
outline: [2, 3]
---

# Host Pool Details {#pool-details}

The traffic of one host pool over time. It answers "how much did this group of hosts send and receive in the last hour, day or week?". It is useful for bandwidth monitoring per group, e.g. guests or IoT devices.

| | |
|---|---|
| **Menu** | Network › Host Pools, then **Timeseries** in the row menu of a pool (see [Host Pools](/ui_guide/if_stats/host_pools.md)) |
| **URL** | `/lua/pool_details.lua?pool=<pool id>&ifid=<interface id>` |
| **Available since** | ntopng 3.0 |
| **License** | Pro or higher |
| **Requirements** | Host pool timeseries enabled in Settings > Preferences > Timeseries. The user must be allowed to see the pool. Without a pool in the address the page goes back to the pool list. |

::: info
Without the pool timeseries the **Timeseries** item of the pool list is greyed out and the chart stays empty. The chart is also empty for a pool with no traffic, as on the screenshot.
:::

![Host Pool Details](../../img/ui_guide/ui-pool_details.png "Host Pool Details: traffic chart of a pool (no traffic on this instance)")

## What You See {#what-you-see}

The title shows the way back (**Host/Network/MAC Pool List**) and the pool. Below it the chart tools and the chart:

- **Time range**: the menu (e.g. **Last 30 Mins**) or the two date boxes, then **Apply**. The round arrow button refreshes the chart.
- **Metric menu**: the kind of data to draw. By default **Traffic (RX + TX)**.
- **Separate / Combined**: draw each line in its own chart or all lines together.
- **Stacked**: pile the lines up.
- **Chart**: **Sent** and **Rcvd** (received) traffic of the pool, each compared with the same period before (e.g. **Sent 30m ago**). Click a name in the legend to hide or show a line.
- **Table**: for each line the average, 95th percentile, maximum, minimum and total.

## What You Can Do With It {#what-you-can-do}

- **Check the past traffic of a group**: change the time range and click **Apply**.
- **Compare with the previous period**: read the lines marked with the time they are shifted by.
- **Choose other metrics**: use **Manage Timeseries**.
- **Find the hosts behind a peak**: use **Jump to Historical Flows** (see below).

## Actions {#actions}

### Actions menu {#actions-menu}

![Actions menu](../../img/ui_guide/ui-pool_details-actions.png "Actions menu of the chart")

- **Manage Snapshots**: saves the current view of the chart to open it again later, and lists the saved ones.
- **Export Chart Image as .png**: downloads the chart as an image.
- **Jump to Historical Flows**: opens the stored flows of the same time range. Needs flows dumped to ClickHouse.

### Manage Timeseries {#manage-timeseries}

![Manage Timeseries](../../img/ui_guide/ui-pool_details-manage_timeseries.png "Manage Timeseries dialog")

The orange **Manage Timeseries** button opens a dialog with two tabs.

| Tab | Meaning |
|---|---|
| **Add Timeseries** | Add other metrics of the pool to the chart. |
| **Manage Timeseries** | Choose which lines are drawn for the metric: **Rcvd** and **Sent**, each with **Past** (the same period before), **Avg** (average line) and **95th Perc** (95th percentile line). |

**Apply** redraws the chart with the choice. **Cancel** or the cross closes the dialog with no change.

## Related Pages {#related-pages}

- [Host Pools](/ui_guide/if_stats/host_pools.md): the list of pools, where this page is opened.
- [Host Pool Members](/ui_guide/details/host_pool_members.md): the hosts, networks and MAC addresses of the pool.
- [Hosts](/ui_guide/if_stats/hosts.md): the hosts of the pool, live.
