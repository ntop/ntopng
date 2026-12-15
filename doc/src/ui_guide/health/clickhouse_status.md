---
title: "ClickHouse Monitor: Health, Size and Records of the Flow Database"
description: "Check the health, version, disk size and record counts of the ClickHouse database that stores flows and alerts in ntopng. Network monitoring server health."
outline: [2, 3]
---

# ClickHouse {#clickhouse-status}

When flows are saved to ClickHouse (a fast database for large amounts of data), ntopng keeps its historical flows, alerts and other records there. This page answers "is ClickHouse healthy, how much space does each kind of data use, and did it report errors?". It refreshes by itself every 10 seconds.

| | |
|---|---|
| **Menu** | Health › ClickHouse (System interface) |
| **URL** | `/lua/pro/enterprise/monitor/clickhouse_monitor.lua` |
| **Available since** | ntopng 5.2 |
| **License** | Enterprise M or higher |
| **Requirements** | Flows dump to ClickHouse enabled (`-F clickhouse`), the System interface selected (choose **System** in the interface menu at the top left) |

::: info
The menu entry is hidden when ntopng does not dump flows to ClickHouse. Start ntopng with the ClickHouse flows dump option to see it.
:::

![ClickHouse](../../img/ui_guide/ui-clickhouse_status.png "ClickHouse page with the Status box")

## What You See {#what-you-see}

A single **Status** box with these rows. Each row has a short help line under its value. The page has no tabs, filters or buttons: it only shows data.

**Version**
: Version of the ClickHouse server (shown when known).

**Health**
: **OK** (green) when ClickHouse works. A red badge means a problem: ntopng cannot store or read flows reliably.

**Tables Size**
: A colored bar and a list with the disk space used by each group of data: **Flows Table Size**, **Hourly Flows Table Size**, **Alert Tables Size**, **Syslog Messages Size**, **Wazuh Alerts Size**, **Traffic Model Size** and **Server Traffic Model Size**. Flow alerts are counted in the flows table.

**Table Records**
: Number of rows in each table, with the average size of a record (not for alerts). Tables that are empty are not listed.

**Last Errors**
: The latest errors reported by ClickHouse, or "No error detected".

Values that change flash briefly at each refresh. If a refresh fails, the last values stay on screen.

## What You Can Do With It {#what-you-can-do}

- **Check ClickHouse is working**: the **Health** badge must be **OK**.
- **Find what fills the disk**: compare the colors in **Tables Size**. E.g. a large **Flows Table Size** means flow history is the main consumer; reduce the data retention in Preferences if space is short.
- **Troubleshoot**: read **Last Errors** when flows or alerts are missing from the historical pages.

## Actions {#actions}

None: the page is read only. Nothing on it changes the database. To free disk space, change the data retention in Preferences.

## Related Pages {#related-pages}

- [System](/ui_guide/health/system_status.md): CPU, memory, storage and logs of the ntopng server.
- [Redis](/ui_guide/health/redis_status.md): health of the Redis database used by ntopng.
- [Interfaces Status](/ui_guide/health/interfaces_status.md): health of each monitored interface.
