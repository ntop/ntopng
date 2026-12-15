---
title: "Historical Flows: Network Forensics and Threat Hunting on Stored Flows"
description: "Search stored network flows (ClickHouse) by any field for forensics and threat hunting: top talkers, applications, alerts, ready-made queries, export, PCAP."
outline: [2, 3]
---

# Historical Flows {#historical-flows}

Every flow (connection between two hosts) ntopng has stored, searchable by any field over any
time range. It is the place for forensics and threat hunting: "who talked to this IP last
Tuesday?", "how much did this host send to the Internet this week?".

| | |
|---|---|
| **Menu** | Flows › Historical Flows (ASN mode: Views › Historical Flows) |
| **URL** | `/lua/pro/db_search.lua` |
| **Available since** | ntopng 5.2 |
| **License** | Enterprise M and up; the aggregated flows switch needs Enterprise XL; the QoE column needs Enterprise L |
| **Requirements** | Flows dump to ClickHouse enabled (`-F clickhouse`); a user allowed to see historical flows; not available on a view of several interfaces |

::: info
Flows are stored only when ntopng runs with the ClickHouse flow dump. See
[Historical Flows in detail](/flow_dump/clickhouse/historical_flows.md) to set it up.
:::

![Historical Flows](../../img/ui_guide/ui-db_explorer.png "Historical Flows, Flows query")

## What You See {#what-you-see}

**Toolbar** (top row):

- **Query** (first menu): what the table shows. See [Queries](#queries).
- Truck icon: switch between single flows and aggregated flows (Enterprise XL).
- Layers icon: search all the interfaces instead of the selected one (not in the light view).
- **Time range** menu, the two dates and **Apply**, plus a refresh button.
- **Actions** menu: see [Actions](#actions).

**Filters bar**: the active filters as chips, with the buttons **+** (add a filter), **x**
(remove all filters) and the history icon (recent filters).

**Timeline**: a bar with one block per time slice. Green blocks have flows, grey ones do not.
Drag on it to zoom into a period. Some queries show a chart (throughput, bytes or score) here.

**Table**: one row per flow.

| Column | Meaning |
|---|---|
| **Actions** | Magnifier (details) and a menu with more actions, see [Row Actions](#row-actions). |
| **Begin** / **End** / **Duration** | When the flow started, ended, and how long it lasted. |
| **Protocol** | Transport protocol, e.g. TCP, UDP. |
| **Application** | Application found by deep packet inspection (DPI). **DPI** is a sure match, **Guess** a likely one. |
| **Score** | Risk level of the flow: higher is more suspicious. |
| **QoE** | Quality of experience of the connection (bars). Enterprise L. |
| **Flow Alerts** | Alerts raised by the flow; **+N** means more alerts, click to filter. |
| **Flow** | Client and server with ports. **L** marks a local host, **R** a remote one. |
| **Tags**, **Info** | Labels and extra details (e.g. the website name or the URL). |

Every value in the table is a link: click it to add a filter on it.

**Top menus** above the table (**Top L7 Applications**, **Top Protocols**, **Top Clients**, **Top
Servers**, **Top Flow Exporters**, **Top Info**) list the most frequent values of the current
results with their share. Pick one to filter on it.

![Top Clients menu](../../img/ui_guide/ui-db_explorer-top-menu.png "Top menus, e.g. Top Clients")

Under the table: the page and total of rows, and the time the database took to answer (**SQL**
shows the query).

## What You Can Do With It {#what-you-can-do}

- **Investigate an incident**: set the time of the alert, filter on the suspicious host and read
  every connection it made, e.g. to find data sent to an unknown country.
- **Find the top talkers of a period**: pick the **Clients** query and **Last Week**.
- **Hunt a threat**: filter on an indicator (an IP, a domain, a fingerprint) over days.
- **Follow one conversation**: use **Track Flow** on a row.
- **Share or export**: **Actions** gives a permanent link or downloads the rows.

## Time Range {#time-range}

The menu next to the dates offers ready ranges, from **Last 5 Mins** to **Last Week**. To use
exact dates, type them in the two date boxes and click **Apply**. The default is the last 30
minutes.

![Time range](../../img/ui_guide/ui-db_explorer-timeframe.png "Time range menu")

## Queries {#queries}

The first menu chooses what is computed on the stored flows:

![Queries](../../img/ui_guide/ui-db_explorer-queries.png "Query menu")

- **Flows**: the single flows. The variants **Throughput Chart**, **Bytes Chart** and **Score
  Chart** add a chart above the table.
- **Queries** group: ready-made aggregations, such as **ASN Flows**, **Alerted Domains**,
  **Clients**, **Conversations** and **DNS**. Each has its own columns. Queries saved by the
  administrator appear here too.

Changing the query reloads the page with the columns of that query.

## Aggregated Flows {#aggregated-flows}

Enterprise XL. The truck icon switches to flows stored in aggregated form (per hour), which
answers faster on long periods. The table shows **Total Flows**, **Pkts**, **Total Bytes** and
the ASNs instead of the single-flow details.

![Aggregated flows](../../img/ui_guide/ui-db_explorer-aggregated.png "Aggregated flows")

## Filters {#filters}

### Add Filter {#add-filter}

**+** opens the **Add Filter** dialog.

![Add Filter](../../img/ui_guide/ui-db_explorer-filter-add.png "Add Filter dialog")

| Field | Meaning | Example |
|---|---|---|
| **Exclude** / field menu | The field to filter on (host, port, application, alert status, country...). | Server Port |
| Operator (**=**, **!=**, ...) | How to compare the value. | `=` |
| Value | The value to match. | `22` |

**Apply** adds the chip and reloads the table. **Cancel** closes the dialog. Click the eye on a
chip to turn the match into an exclusion, and the **x** on a chip to remove it.

### Remove Filters and Recent Filters {#recent-filters}

**x** removes every filter at once. The history icon lists the filters used recently (it says
**No recent filter** when there are none) to apply them again.

![Recent filters](../../img/ui_guide/ui-db_explorer-recent-filters.png "Recent filters menu")

## TCP Connection States {#connection-states}

The **Major Connection State** and **Minor Connection State** columns and filters describe how a TCP flow
went:

| Major | Minor | Meaning |
|---|---|---|
| ATTEMPTED | **S0** | Connection attempt seen, no reply. |
| ATTEMPTED | **REJ** | Connection attempt rejected. |
| ATTEMPTED | **RSTOS0** | The client sent a SYN then a RST; no SYN-ACK from the server. |
| ATTEMPTED | **RSTRH** | The server sent a SYN-ACK then a RST; no SYN from the client. |
| ATTEMPTED | **SH** | The client sent a SYN then a FIN; no SYN-ACK from the server (half open). |
| ATTEMPTED | **SHR** | The server sent a SYN-ACK then a FIN; no SYN from the client. |
| ATTEMPTED | **OTH** | No SYN seen, only midstream traffic. |
| ESTABLISHED | **S1** | Connection established, not terminated. |
| CLOSED | **SF** | Normal establishment and termination. |
| CLOSED | **S2** | Established; close attempt by the client, no reply from the server. |
| CLOSED | **S3** | Established; close attempt by the server, no reply from the client. |
| CLOSED | **RSTO** | Established; the client aborted (sent a RST). |
| CLOSED | **RSTR** | The server sent a RST. |

## Actions {#actions}

The **Actions** menu in the toolbar:

![Actions menu](../../img/ui_guide/ui-db_explorer-actions.png "Actions menu")

### Get Permanent Link {#get-permanent-link}

Copies the address of the page, with query, filters and time range, to the clipboard and shows
a "copied" message. Use it to share the exact view.

### Download Records {#download-records}

Opens **Select Export Columns**: choose the columns with the switches (**Default**, **Select
All**, **Deselect All**, or type in **Search**), then **Download** saves the rows that match the
current time range and filters (at most 1000 records). **Cancel** closes the dialog.

![Download Records](../../img/ui_guide/ui-db_explorer-download-records.png "Select Export Columns dialog")

### Analyse Records (Live) {#analyse-records}

Shown to administrators. It loads the matching flows into a new interface named **Database** and
shows them as live flows, so you can use all the live tools (charts, maps, hosts) on old data.
The number of flows loaded is limited by the size of the flow cache. Confirm with **Analyse**.

![Analyse Records](../../img/ui_guide/ui-db_explorer-analyse.png "Analyse Records (Live) dialog")

### Download PCAP {#download-pcap}

Shown only when traffic recording (n2disk) is active and the time range is inside the recorded
window. It opens a dialog to extract the packets of the range, optionally with a BPF filter.
Not shown on this instance, documented from the code.

### Manage Snapshots {#manage-snapshots}

Enterprise M and up. A snapshot saves the current query, filters and time range under a name.
**Add Snapshot** takes a **Name** (e.g. `ssh-incident`) and saves it; the **Manage Snapshots**
tab lists the saved ones to open or delete.

![Manage Snapshots](../../img/ui_guide/ui-db_explorer-snapshots.png "Manage Snapshots dialog")

### Table tools {#table-tools}

Above the table, on the right:

- Rows per page menu (10, 20...).
- **Details card** switch (administrators): when on, the magnifier of a row opens its details in
  a side card; when off it opens the full flow page. The choice is saved as a preference.
  Not toggled on the test instance, documented from the code.
- Columns icon: resets the column widths. Refresh icon: reloads the table.
- Eye icon: **Visible Columns**, switches to show or hide each column.

![Visible columns](../../img/ui_guide/ui-db_explorer-columns.png "Visible Columns menu")

## Row Actions {#row-actions}

Each row has a split button. The magnifier is the main action, the arrow opens the menu.

![Row actions](../../img/ui_guide/ui-db_explorer-row-actions.png "Row Actions menu")

| Action | What it does |
|---|---|
| **Info** (magnifier) | Opens the [Historical Flow Details](/ui_guide/details/db_flow_details.md) page: the full record of the flow, in the side card if **Details card** is on. Not clicked on the test instance, documented from the code. |
| **Track Flow** | Reloads the table with filters on client and server IP, ports and protocol of this flow, so you see its whole history. |
| **Flows** | Reloads the table with a filter on every value of the row, to see the matching flows. |
| **PCAP Download** | Extracts the packets of the flow; disabled with a message when the flow is outside the recording window. |

![Track Flow](../../img/ui_guide/ui-db_explorer-track-flow.png "Track Flow: filters on the flow's addresses and ports")

Which actions show up depends on the query and the license.

## Related Pages {#related-pages}

- [Historical Flows in detail](/flow_dump/clickhouse/historical_flows.md): custom queries, export, retention, archive.
- [Live Flows](/ui_guide/flows/active_flows.md): the flows active now.
- [Traffic Report](/ui_guide/dashboard/traffic_report.md): reports built on the same data.
