---
title: "Catalog: Checks, Alert Definitions and Timeseries Reference"
description: "Reference of the behavioural checks, alert and flow status definitions, timeseries and directories of ntopng, for threat detection and network monitoring."
outline: [2, 3]
tab_param: page
tabs: ["checks|Behavioural Checks", "alerts|Alert and Flow Status Definitions", "timeseries|Timeseries", "directories|Directories"]
---

# Catalog {#catalog}

The Catalog is a read-only reference of what ntopng can detect and record. It lists the behavioural checks (the scripts that look for anomalies), the alerts they can raise, the timeseries ntopng stores and the folders it uses. It answers "which checks and alerts exist, which license they need, and where do they live?".

| | |
|---|---|
| **Menu** | Developer › Catalog |
| **URL** | `/lua/catalog.lua` |
| **Available since** | ntopng 7.2 |
| **License** | Community (some listed checks need Pro or Enterprise) |
| **Requirements** | A user with the developer capability. The entry is hidden in OEM builds and, with an Enterprise M license, when the Developer menu is switched off in the preferences |

::: info
The page only shows information: nothing on it changes the configuration.
:::

![Catalog](../../img/ui_guide/ui-catalog.png "Catalog, Behavioural Checks tab")

## What You See {#what-you-see}

Four tabs: **Behavioural Checks**, **Alert and Flow Status Definitions**, **Timeseries** and **Directories**. The active tab is kept in the address, so you can bookmark it. The first three show a table with these tools above it:

| Tool | What it does |
|---|---|
| Page size menu | Rows per page (starts at 10). |
| Reset Columns Size | Puts the columns back to their default width. |
| Refresh | Reloads the data. |
| Visible Columns | Switches single columns on and off. |
| **Search** | Keeps only the rows that contain the text. |

Click a column header to sort, click again to reverse the order. The page numbers at the bottom move between pages ("Showing page 1 of 18: total 180 rows").

## What You Can Do With It {#what-you-can-do}

- Find a check: type part of its name in **Search**, e.g. `flow`.
- Spot the costly checks: sort **Behavioural Checks** by **Tot Exec Time**.
- Understand an alert: search its name in **Alert and Flow Status Definitions**.
- Find the name of a timeseries: search the **Timeseries** tab.
- Find where scripts are installed: open **Directories** and copy a path.

## Actions {#actions}

No button on this page changes data: the actions below only change how a table is shown.

### Search {#search}

![Search](../../img/ui_guide/ui-catalog-search.png "Search for flow")

Type in **Search** (top right of the table). Rows are filtered as you type and the page counter shows the new total. Clear the box to see all rows again.

### Sort {#sort}

![Sort](../../img/ui_guide/ui-catalog-sort.png "Sorted by Tot Exec Time")

Click a header to sort by that column. Columns such as **Hooks** and **Filters** cannot be sorted.

### Visible Columns {#visible-columns}

![Visible Columns](../../img/ui_guide/ui-catalog-visibility.png "Visible Columns menu")

The eye button opens one switch per column: switch it off to hide the column, on to show it again.

### Reset Columns Size {#reset-columns-size}

![Reset Columns Size](../../img/ui_guide/ui-catalog-columns.png "Reset Columns Size")

After you resize columns by dragging the header borders, this button restores the default widths.

### Refresh {#refresh}

The circular arrows button reloads the table data.

## Behavioural Checks Tab {#tab-checks}

One row per check (host, network, interface and flow checks).

| Column | Meaning |
|---|---|
| **Script** | Name of the check. |
| **Type** | What it inspects: Hosts, Networks, Interfaces or Flows. |
| **Activity** | Edition that includes the check: Community, Pro, Enterprise L... |
| **Hooks** | How often the check runs (e.g. `min` = every minute). Empty for flow checks. |
| **Filters** | Where the check can be restricted. |
| **Filtered** | How many times the check was skipped because of an exclusion. |
| **Tot Exec Time** | Total time spent running the check, in milliseconds. Empty for checks that never ran. |

## Alert and Flow Status Definitions Tab {#tab-alerts}

![Alert and Flow Status Definitions](../../img/ui_guide/ui-catalog-alerts.png "Alert and Flow Status Definitions tab")

Every alert ntopng can generate.

| Column | Meaning |
|---|---|
| **Alert Key** | Numeric id of the alert, unique inside its entity. |
| **Entity** | What the alert refers to: Flow, Host, Network... |
| **Alert Key String** | Internal name of the alert. |
| **Alert Name** | Name shown in the alert lists. A name in italics with `*` is an alert not yet migrated to the new format. |
| **Known Attacker** | A tick means the alert marks the source as the attacker. |
| **Known Victim** | A tick means the alert marks the destination as the victim. |
| **Flow Status Key** | Numeric id of the matching flow status, when there is one. |

## Timeseries Tab {#tab-timeseries}

![Timeseries](../../img/ui_guide/ui-catalog-timeseries.png "Timeseries tab")

Every timeseries (value over time) ntopng can store.

| Column | Meaning |
|---|---|
| **Schema** | Name of the group of series, e.g. `country:traffic`. |
| **Timeseries** | The values saved in the group, e.g. `bytes_ingress`. |
| **Measure Unit** | Unit of the values: bps, pps, bytes, number... |
| **Description** | Short explanation, when available. |

## Directories Tab {#tab-directories}

![Directories](../../img/ui_guide/ui-catalog-directories.png "Directories tab")

Three cards list the folders ntopng uses:

- **Directories**: the **Data** folder (where ntopng saves its data) and the **Scripts** folder.
- **Checks Directories**: where the **Flow**, **Host**, **Network** and **Interface** checks are loaded from. A **Pro** badge marks the folders of the licensed code.
- **Definitions Directories**: where the **Alerts** definitions are loaded from.

The common installation prefix is shown in a lighter color. Each path has a copy button that copies it to the clipboard. This tab has no search, sort or paging.

## Related Pages {#related-pages}

- [Alerts List](/ui_guide/alerts/alerts_list.md): the alerts defined here, when they are raised.
- [Manage Users](/ui_guide/admin/manage_users.md): give a user the developer capability.
