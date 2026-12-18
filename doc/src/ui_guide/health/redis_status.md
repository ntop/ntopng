---
title: "Redis Monitor: Health, Memory, Commands and Queues of the ntopng Database"
description: "Check the health, memory, keys and command load of the Redis database used by ntopng, and see how full its internal queues are. Network monitoring server health."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "historical|Historical Data", "queues|Queues"]
---

# Redis {#redis-status}

ntopng keeps its settings, users and caches in Redis, a small in-memory database. This page
answers "is Redis healthy, how much memory does it use, which commands does ntopng run, and are
the queues that depend on Redis filling up?".

| | |
|---|---|
| **Menu** | Health › Redis (System interface) |
| **URL** | `/lua/monitor/redis_monitor.lua` |
| **Available since** | ntopng 5.2 (the **Queues** tab is newer) |
| **License** | Community |
| **Requirements** | The System interface selected (choose **System** in the interface menu at the top left) |

::: info
The **Historical Data** tab and the chart icons need the system timeseries enabled in Preferences. Without them the chart icons are disabled.
:::

![Redis](../../img/ui_guide/ui-redis_status.png "Redis Monitor, Overview tab")

## What You See {#what-you-see}

The page has three tabs: **Overview** (shown first), **Historical Data** and **Queues**. The **Overview** tab has a **Status** box, refreshed every 5 seconds, and a table of commands.

**Health**
: **OK** (green) when Redis works. **Persistence Issues** (red) means Redis cannot save its data: expect ntopng to malfunction. Not shown on Windows.

**RAM**
: Memory Redis has obtained from the operating system.

**Database Keys**
: Number of entries stored in Redis. Not shown on Windows.

When system timeseries are enabled, the chart icon next to **RAM** and **Database Keys** opens the chart of that value in the **Historical Data** tab.

Below the box, a table lists the calls ntopng made to Redis since startup, one row per command (e.g. GET, HGET, DEL).

| Column | Meaning |
|---|---|
| **Actions** | Chart icon: shows the calls of that command over time. |
| **Command** | The Redis command. |
| **Total Calls** | How many times it was called since ntopng started. |

## What You Can Do With It {#what-you-can-do}

- **Check Redis is working**: the **Health** badge must be **OK**.
- **Watch memory growth**: a steadily increasing **RAM** or **Database Keys** may mean a lot of data is cached.
- **Find the busiest commands**: click **Total Calls** to sort, then open the chart of a command to see when the load happens.
- **Spot lost entries**: in **Queues**, a **Fill %** close to 100% means entries are being dropped.

## Actions {#actions}

### Command Chart {#command-chart}

The chart icon in the **Actions** column of a command row opens the **Historical Data** tab for that command, with its number of calls over time. The icon is disabled (with a tooltip) when system timeseries are off.

![Command chart](../../img/ui_guide/ui-redis_status-row-chart.png "Chart opened from a command row")

### Table Toolbar {#table-toolbar}

Above each table, from left to right:

| Control | What it does |
|---|---|
| Rows per page (e.g. **10**) | Number of rows shown per page: 10, 20, 40, 50, 80 or 100. |
| Columns icon | Resets the column widths you changed by dragging. |
| Refresh icon | Reloads the table now. |
| Switch (**Queues** tab only) | Reloads the table by itself every 5 seconds. |
| Eye icon | Opens the list of columns, to show or hide each one. |

![Rows per page](../../img/ui_guide/ui-redis_status-queues-rows-per-page.png "Rows per page menu of the Queues table")

![Visible columns](../../img/ui_guide/ui-redis_status-visible-columns.png "Visible Columns menu")

All these controls only change how the table is shown. Nothing is saved on the server.

## Historical Data Tab {#tab-historical}

![Historical Data](../../img/ui_guide/ui-redis_status-historical.png "Historical Data tab")

Charts of Redis memory, keys and calls per command. Choose the metric in the selector at the left (e.g. **RAM**), use **Separate** or **Combined** to draw several metrics in one chart or in many, change the time range or compare with the previous period, and use **Manage Timeseries** to add more metrics. The **Actions** menu next to the time range works as in the other chart pages. A table under the chart gives average, 95th percentile, maximum, minimum and total. The tab is disabled when the system timeseries are off.

## Queues Tab {#tab-queues}

![Queues](../../img/ui_guide/ui-redis_status-queues.png "Queues tab")

Redis lists that ntopng uses as queues: entries waiting to be processed. When a queue is full, entries are dropped (the newest or the oldest, depending on the queue). With many queues the table has more than one page.

| Column | Meaning |
|---|---|
| **Queue** | What the queue is for, e.g. **Assets Updates**, **Hosts to Jail**, **Traffic Extractions**. |
| **Interface Name** | The interface the queue belongs to, or **System**. |
| **Redis Key** | Name of the list in Redis. |
| **Length** | Entries waiting now. |
| **Max Length** | Size limit of the queue (empty when unlimited). |
| **Fill %** | How full the queue is, shown in red from 90%. Empty for queues without a limit. |

## Related Pages {#related-pages}

- [System](/ui_guide/health/system_status.md): CPU, memory, storage and logs of the ntopng server.
- [ClickHouse](/ui_guide/health/clickhouse_status.md): health of the ClickHouse flow database.
- [Interfaces Status](/ui_guide/health/interfaces_status.md): health of each monitored interface.
