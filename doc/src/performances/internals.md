---
title: "Troubleshooting ntopng Performance with the Internals"
description: "How to read the ntopng internals (hash tables, periodic activities, checks, thread CPU load) to find slow activities, full tables and dropped alerts."
outline: [2, 3]
---

# Troubleshooting with the Internals {#internals}

The **Internals** tab of [System](/ui_guide/health/system_status.md#tab-internals) and of
[Interfaces](/ui_guide/health/interfaces_status.md#tab-internals) (Health menu, System interface) shows the
state of the ntopng components: hash tables, periodic activities and checks. This page explains what to look
for. The columns of each table are described in those pages. Internals timeseries are off by default: enable
them in Settings › Preferences › Timeseries › Internals.

## Hash Tables {#hash-tables}

ntopng keeps the active network elements in memory in hash tables (hosts in the Hosts table, flows in the
Flows table, and so on). For ntopng to work, a hash table must have room for all the active elements and for
the new ones, without being so full that lookups slow down; an element must stay active while it has
traffic, and become idle and be removed when its traffic stops.

| What you see | What it means | What to do |
|---|---|---|
| **Entries in Idle State** close to, or above, **Entries in Active State** | Idle elements are not removed fast enough and fill the table. | It should not happen: report it. |
| **Hash Table Utilization** almost all active | The table is nearly full: lookups are slower and new elements may be refused. | Raise the hosts and flows limits, see [Operating ntopng on Large Networks](/operating_ntopng_on_large_networks.md). |

## Periodic Activities {#periodic-activities}

Periodic activities are scripts that ntopng runs at a fixed **Frequency**, e.g. to write timeseries, run the
[behavioural checks](/checks_guide/index.md) and purge idle hash table entries. A pool of threads runs them,
one activity per thread at a time. Each activity has a **Max Duration**: a new run does not start while the
previous one is still running. E.g. an activity every 5 seconds that takes 9 seconds runs at t=0, is skipped
at t=5 (still running), and runs again at t=10.

An activity is healthy when it ends within its max duration, runs at its frequency and drops no alert. It is
not when all the threads are busy (**Not Executed** grows), when it is slow, e.g. too many checks enabled
(**Running Slow** grows, **Completion** stays below 100%), or when alerts are raised faster than they are
stored.

### Degraded Performance {#degraded-performance}

When an activity has a problem, a triangle appears next to its name (move the mouse over it for the reason)
and a yellow triangle at the top of every page; click it for the list of the activities with issues. The
triangles disappear when the problem stops. Each problem also raises an alert, engaged while it lasts (see
[System Checks](/checks_guide/system.md): Periodic Activity Not Executed, Slow Periodic Activity).

## Checks {#checks}

The **Behavioural Checks** table lists, for each check, its target (host, flow...), its hook, how many times it
was called in the last run and how long those calls took. When a periodic activity is slow, sort by duration to
find the checks that take most of its time, and disable or tune them.

## Thread CPU Load {#threads-cpu}

ntopng records the CPU load of the system and of each of its threads every 5 seconds. The **ntopng Threads CPU Load**
chart of the [System](/ui_guide/health/system_status.md#tab-historical) Historical Data tab shows how the CPU
time splits between threads (packet processing, periodic activities...), to match a CPU spike with the
activity that caused it.
