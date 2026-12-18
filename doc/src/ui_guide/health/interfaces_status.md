---
title: "Interfaces Status: Health and Packet Drops of Every Monitored Interface"
description: "Network monitoring health of every ntopng interface: hosts, flows, alerts, traffic and dropped packets, plus hash tables, periodic activities and checks."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "internals|Internals"]
---

# Interfaces Status {#interfaces-status}

Counters and internal health of every network interface monitored by ntopng. It answers "is each
interface keeping up with its traffic, or is it dropping packets?".

| | |
|---|---|
| **Menu** | Health › Interfaces Status |
| **URL** | `/lua/system_interfaces_stats.lua` |
| **Available since** | ntopng 3.8.1 (**Internals** tab: ntopng 7.0) |
| **License** | Community (the **Behavioural Checks** list also shows the license each check needs) |
| **Requirements** | The **System** interface selected (the interface menu at the top left, entry **System**) |

::: info
On a normal network interface the page shows "Feature Not Available". Open the interface menu
at the top left and choose **System**: the **Health** section then appears in the sidebar.
:::

![Interfaces Status](../../img/ui_guide/ui-interfaces_status.png "Interfaces Status, Overview tab")

## What You See {#what-you-see}

The page has two tabs: **Overview** (counters, refreshed every 5 seconds when the switch next to
the refresh button is on) and **Internals** (how ntopng itself works, see [below](#tab-internals)).

The **Overview** table has one row per interface:

| Column | Meaning |
|---|---|
| **Name** | Interface name. The small arrows icon opens the [interface details](/ui_guide/if_stats/interface.md). |
| **Engaged Alerts** | Alerts of the interface that are still active. |
| **Active Alerted Flows** | Flows (connections) that are active now and have an alert. |
| **Local Hosts** | Hosts inside your networks. |
| **Remote Hosts** | Hosts outside your networks. |
| **Devices** | Devices (MAC addresses) seen. |
| **Flows** | Active flows. |
| **Total Traffic** | Bytes seen since the last counters reset. |
| **Total Packets** | Packets seen since the last counters reset. |
| **Dropped Packets** | Red bar with the share of packets lost, out of all packets received. Empty when nothing was dropped. |

Zero values are left blank, so the interesting numbers stand out.

## What You Can Do With It {#what-you-can-do}

- **Spot an overloaded interface**: look at **Dropped Packets**; a growing red bar means ntopng cannot keep up with the traffic.
- **Compare interfaces**: click a column title to sort, e.g. by **Total Traffic**.
- **Find an interface**: type part of its name in **Search**.
- **Hide columns**: use the eye button (see [Visible Columns](#columns)).
- **Open an interface**: click the arrows icon next to its name.

## Actions {#actions}

### Table tools {#columns}

![Visible columns](../../img/ui_guide/ui-interfaces_status-columns.png "Visible Columns menu")

Above the table: the number of rows per page, the refresh button, the auto-refresh switch, the
eye button (**Visible Columns**: switch each column on or off) and **Search**. These only change
what you see.

### Page menu {#page-menu}

![Page menu](../../img/ui_guide/ui-interfaces_status-menu.png "The three-dot menu, administrators only")

The three-dot button at the right of the description is shown to administrators only. It has two
items, both asking for confirmation first.

### Reset Drop Counters {#reset-drop-counters}

![Reset drop counters](../../img/ui_guide/ui-interfaces_status-reset-drops.png "Confirmation to reset the packet drop counters")

Asks "Are you sure to reset all Interfaces packet drops counters?". On **Reset** the dropped
packet counters of all interfaces go back to zero; traffic totals are kept. **Cancel** closes the dialog.

### Reset All Counters {#reset-all-counters}

![Reset all counters](../../img/ui_guide/ui-interfaces_status-reset-all.png "Confirmation to reset all the counters")

Asks "Are you sure to reset all Interfaces stats?". On **Reset** all the counters of all
interfaces restart from zero and a "Counters reset" message appears.

::: warning
Resetting cannot be undone: the totals of every interface are lost.
:::

## Internals Tab {#tab-internals}

Since 7.0. How ntopng itself is doing: a second row of tabs lists **Hash Tables**, **Periodic
Activities** and **Behavioural Checks**. The **Interface** menu filters the first two by one
interface; clicking an interface name in a row does the same.

### Hash Tables {#hash-tables}

![Hash tables](../../img/ui_guide/ui-interfaces_status-internals.png "Internals, Hash Tables")

The tables where ntopng keeps hosts, flows, MACs, VLANs, countries and autonomous systems in memory.

| Column | Meaning |
|---|---|
| **Actions** | The chart button opens the [history of that hash table](/ui_guide/details/hash_table_details.md). |
| **Interface** | Interface owning the table. |
| **Hash Table** | Table name, e.g. `FlowHash`, `HostHash`. |
| **Entries in Active State** | Items currently in use. |
| **Entries in Idle State** | Items waiting to be purged. |
| **Hash Table Utilization** | Bar with the share of active, idle and free slots. |

### Periodic Activities {#periodic-activities}

![Periodic activities](../../img/ui_guide/ui-interfaces_status-periodic-activities.png "Internals, Periodic Activities")

The background tasks ntopng runs every second, minute, hour, etc., for each interface and for the
System interface. Filters: **Interface** (**All**, **System** or one interface), **Script** and
**Issue** (**Not Executed**, **Running Slow**, **Alerts Drops**, **Any Issue**).

![Interface filter](../../img/ui_guide/ui-interfaces_status-interface-filter.png "The Interface filter")

| Column | Meaning |
|---|---|
| **Interface**, **Periodic Activity** | Where the task runs and its name. |
| **Frequency**, **Max Duration** | How often it is scheduled and how long it may run. |
| **Time Utilization** | Busy and available share of its time. |
| **Status** | **Sleeping** or **Running**. |
| **Last Start**, **Last Duration** | When it last started and how long it took. |
| **Not Executed**, **Running Slow** | Times it was skipped, or took too long. A non-zero value is worth a look. |
| **TS Writes / Drops** columns | Values delivered to, or discarded by, the timeseries database (RRD, InfluxDB, ClickHouse); and the same for SNMP. |

A notes box below the table explains the statuses.

### Behavioural Checks {#behavioural-checks}

![Behavioural checks](../../img/ui_guide/ui-interfaces_status-checks.png "Internals, Behavioural Checks")

The checks (scripts that raise alerts) with how much they run. The **Target** filter limits
the list by what is checked (hosts, flows, interfaces...).

| Column | Meaning |
|---|---|
| **Script** | Check name. |
| **Type** | What it checks. |
| **Activity** | The license needed (**Community**, **Pro**, **Enterprise L**...). |
| **Hooks** | How often it runs, e.g. `min`. |
| **Filters**, **Filtered** | Filters set on the check and how many alerts they hid. |
| **Tot Exec Time** | Total time spent running it. |

## Related Pages {#related-pages}

- [Troubleshooting with the Internals](/performances/internals.md): what the internals tables tell and how to fix slow activities or full tables.- [Interface](/ui_guide/if_stats/interface.md): details, charts and settings of one interface.
- [Hash Table Details](/ui_guide/details/hash_table_details.md): chart of one hash table over time.
- [System Status](/ui_guide/health/system_status.md): CPU, memory and disk of the server.
