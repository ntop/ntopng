---
title: "System Status: ntopng Server Health, CPU, Memory, Storage and Logs"
description: "Network monitoring health page: CPU, memory, ntopng process, alerts queue, disk usage per interface, last log lines, historical charts and internal tasks."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "historical|Historical Data", "internals|Internals"]
---

# System Status {#system-status}

The health of the server running ntopng and of the ntopng process itself. It answers "is ntopng
running well, and does it have enough CPU, memory and disk?". It has three tabs: **Overview**
(live values), **Historical Data** (charts of the same values over time) and **Internals**
(queues, scheduled tasks and checks of ntopng).

| | |
|---|---|
| **Menu** | Health › System Status |
| **URL** | `/lua/system_stats.lua` |
| **Available since** | ntopng 3.8.1 (**Internals** tab: ntopng 4.0) |
| **License** | Community (some checks listed in **Internals** need Pro or Enterprise) |
| **Requirements** | The System interface selected (choose **System** in the interface menu at the top left); **Historical Data** needs system timeseries enabled |

![System Status](../../img/ui_guide/ui-system_status.png "System Status, Overview tab")

## What You See {#what-you-see}

The **Overview** tab refreshes every 5 seconds and has three cards.

### System {#system}

| Row | Meaning |
|---|---|
| **System CPU Load** | CPU load of the whole server. |
| **System CPU States** | Share of CPU time spent waiting for the disk (**iowait**), working (**active**) and doing nothing (**Idle**). A high iowait means a slow disk. |
| **RAM** | Memory used (%), available and total. |

Next to a value, the small chart icon opens the **Historical Data** tab on that measure (only when
system timeseries are enabled).

### ntopng {#ntopng-process}

| Row | Meaning |
|---|---|
| **PID (Process ID)** | Process number of ntopng on the server. |
| **RAM** | Memory used by the ntopng process alone. |
| **Alerts** | Alert queries made, alerts stored and alerts dropped (lost because the alert queue was full). Only shown when alerts are enabled. Dropped alerts above zero mean ntopng is overloaded. |
| **Storage Utilization** | Bar of the disk volume holding the ntopng data: the space used by each interface (click its name to open it), by the rest of the system and what is still available. A second bar is shown when packet captures are saved on their own volume. |

### Last Log Trace {#last-log-trace}

The last lines of the ntopng log, with **ERROR** (red) and **WARNING** (yellow) badges. Read it
first when something looks wrong. Not shown on OEM builds. Administrators also see the
**Download last 1 day(s)** button, which saves the log of the last day as a file.

## What You Can Do With It {#what-you-can-do}

- **Check that the server is not overloaded**: look at **System CPU Load**, **iowait** and **RAM**.
- **Find out if you are losing alerts**: **Alerts › Dropped** must stay at 0.
- **Plan disk space**: **Storage Utilization** shows which interface uses most of the volume.
- **Find a cause in the log**: look for **ERROR** and **WARNING** badges in **Last Log Trace**.
- **See a trend**: click the chart icon next to a value, or open **Historical Data**.
- **Spot a stuck task**: **Internals › Periodic Activities** with the **Issue** filter.

## Historical Data Tab {#tab-historical}

Charts of the system measures over time, as in every ntopng chart page. It is disabled (greyed out,
with a tooltip) when system timeseries are not enabled in the preferences.

![Historical Data](../../img/ui_guide/ui-system_status-historical.png "Historical Data tab: CPU states, last 30 minutes")

The chart compares the selected period with the same period before ("iowait 30m ago"). Click a
legend entry to hide or show a series. The table below the chart gives **Average**, **95th
Percentile**, **Max**, **Min** and **Total** of each series. The measure dropdown (e.g. **System CPU
States**) changes the chart: CPU load, CPU states, memory, process memory, alerts and more.

### Time Range {#time-range}

![Time range menu](../../img/ui_guide/ui-system_status-time-range.png "Time range menu")

The first dropdown picks a period from **Last 10 Mins** to **Last Month**. You can also type the
start and end date and click **Apply**. The round arrow reloads the chart.

### Separate / Combined {#separate-combined}

**Separate** draws one chart per measure, **Combined** puts them all in one chart. The **Stacked**
switch stacks the series instead of overlapping them.

### Actions Menu {#actions-menu}

![Actions menu](../../img/ui_guide/ui-system_status-historical-actions.png "Actions menu")

| Item | What it does |
|---|---|
| **Manage Snapshots** | Opens a dialog to save the current chart as a snapshot and open or delete saved ones. |
| **Export Chart Image as .png** | Downloads the chart as a picture. |
| **Jump to Historical Flows** | Opens the historical flows of the same period (needs flows saved in ClickHouse). |

### Manage Timeseries {#manage-timeseries}

![Manage Timeseries](../../img/ui_guide/ui-system_status-manage-timeseries.png "Manage Timeseries dialog, closed without saving")

The dialog has two tabs: **Add Timeseries** (add another measure to the chart) and **Manage
Timeseries** (shown). For each series tick the lines to draw: the series itself, its **Past**
value (same period before), **Avg** or **95th Perc** as flat lines. **Apply** redraws the chart,
**Cancel** closes the dialog. Nothing is stored on the server.

## Internals Tab {#tab-internals}

Technical details of ntopng itself, in three sub-tabs. Each table has the usual controls on the
right: rows per page, show/hide columns, refresh and automatic refresh.

### Queues {#queues}

![Queues](../../img/ui_guide/ui-system_status-internals.png "Internals tab, Queues")

Internal queues that pass work between ntopng threads. **Failed Enqueues** counts items that could
not be queued because the queue was full: it should be 0. A growing number means ntopng cannot
keep up (e.g. flows are lost before they are stored).

### Periodic Activities {#periodic-activities}

![Periodic Activities](../../img/ui_guide/ui-system_status-periodic-activities.png "Periodic Activities")

The tasks ntopng runs on a schedule (every second, every minute, every hour...).

| Column | Meaning |
|---|---|
| **Periodic Activity** | Name of the task (e.g. `5second`, `minute`, `hourly`). Hover for its description. |
| **Frequency** | How often it is scheduled. |
| **Max Duration** | How long it is allowed to run. |
| **Time Utilization** | Bar of how busy the task is (**Busy**) and how much time is left (**Available**). |
| **Status** | **Sleeping**, **Queued** or **Running**. |
| **Last Start** / **Last Duration** | When it last started and how long it took. |
| **Completion** | Progress of the run in progress, when known. |
| **Not Executed** | Times the task was skipped because it was still running or already queued. |
| **Running Slow** | Times the task took too long. |
| **TS Writes** / **TS Drops** | Timeseries points delivered to the timeseries engine, and points discarded because its queue was full. The column name shows the engine (RRD, InfluxDB or CH). |
| **SNMP Polls** (fat / other MIBs) | SNMP polling counters, when SNMP is used. |

**Script** filters by one task. **Issue** (open in the screenshot below) shows only the tasks that were **Not Executed**, **Running Slow**, have alert drops, or any of these issues.

![Filter by task](../../img/ui_guide/ui-system_status-issue-filter.png "Script filter menu")

A **Notes** box under the table explains the columns.

### Behavioural Checks {#behavioural-checks}

![Behavioural Checks](../../img/ui_guide/ui-system_status-checks.png "Behavioural Checks")

The checks (detection scripts) loaded by ntopng, with the time they use.

| Column | Meaning |
|---|---|
| **Script** | Name of the check. |
| **Type** | What it inspects: hosts, interfaces, networks, flows, and so on. |
| **Activity** | License needed: empty/Community, **Pro** or **Enterprise**. |
| **Hooks** | How often it runs (e.g. `min` every minute). |
| **Filters** | Exclusions set for the check. |
| **Filtered** | How many alerts the filters suppressed. |
| **Tot Exec Time** | Total time spent running it: a check with a very high value slows ntopng down. |

The **Target** filter shows the checks of one type only.

## Related Pages {#related-pages}

- [Troubleshooting with the Internals](/performances/internals.md): what the internals tables tell and how to fix slow activities or full tables.
- [Interfaces Status](/ui_guide/health/interfaces_status.md): the same internals for each monitored interface.
- [Redis Status](/ui_guide/health/redis_status.md): health of the Redis database used by ntopng.
- [ClickHouse Status](/ui_guide/health/clickhouse_status.md): health of the flow and alert database.
