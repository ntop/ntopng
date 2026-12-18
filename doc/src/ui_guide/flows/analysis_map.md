---
title: "Service Map and Periodicity Map: Learn Network Services and Beaconing"
description: "Maps learnt from traffic: which hosts offer and use which services (authorize or flag them), and which hosts talk at regular intervals (beaconing, C2)."
outline: [2, 3]
tab_param: map
tabs: ["service_map|Service Map", "periodicity_map|Periodicity Map"]
---

# Analysis Maps {#analysis-map}

Two maps that ntopng learns from the flows (connections between two hosts) of the interface. They answer "who talks to whom, on which service?" (**Service Map**) and "which communications repeat at a regular interval?" (**Periodicity Map**).

| | |
|---|---|
| **Menu** | Flows › Maps › Service Map |
| **URL** | `/lua/pro/enterprise/network_maps.lua?map=service_map` (Periodicity Map: `?map=periodicity_map`) |
| **Available since** | ntopng 5.4 |
| **License** | Enterprise L and up |
| **Requirements** | Behavior analysis available on the interface; not the System interface, not a view of several interfaces. Historical Flows needs flows dump to ClickHouse |

::: info
When the maps are not available, the menu entry is hidden. Opening the page by its address shows a message saying that the Enterprise L license and behavior analysis on the interface are needed.
:::

![Service Map](../../img/ui_guide/ui-analysis_map.png "Service Map, Graph view")

## What You See {#what-you-see}

The two tabs at the top choose the map: **Service Map** and **Periodicity Map**. For each map, the buttons on the right choose the view: **Graph**, **Services** and **Hosts Ranking**. The choice is kept in the page address. While the map is young, a message says it is still learning, so data keeps changing.

The **⋮** menu next to the view buttons has **Download** (the data of the current view with the current filters, as a JSON file) and, for administrators, **Delete Services**.

### Graph view {#graph}

Hosts are nodes, services are arrows from client to server. A node color tells the host type (see the legend below the graph): local host, remote host, multicast, broadcast or MAC address. The icon tells the device: **Computer**, **Networking** or **Unknown**. In the Service Map the arrow color is the status: **Authorized**, **Unauthorized** or **Undecided**. Hover an arrow to see its protocols.

- Click a host to highlight the hosts it talks with; double-click it to keep only its services (a **Host** chip appears, remove it to go back).
- Use the mouse wheel to zoom; the buttons on the top left of the graph fit it to the screen and edit the layout.
- The reload button on the right redraws the graph. A warning triangle means too many entries: the graph shows only part of them, use the filters.

Filters above the graph:

| Filter | Meaning |
|---|---|
| **Group by** | Groups the nodes by a common property (e.g. network). |
| **Network** | Only services between hosts of that local network. |
| **Host Pool** | Only hosts of that host pool. |
| **Application** | Only services of that application (e.g. DNS, SSH). |
| **Status** (Service Map) | **Authorized**, **Unauthorized** or **Undecided** services. |
| **Direction** (Periodicity Map) | Local only, remote only, local client to remote server, local server to remote client. |

![Application filter](../../img/ui_guide/ui-analysis_map-filter-application.png "Application filter of the graph")

### Services view {#services}

![Services](../../img/ui_guide/ui-analysis_map-services.png "Service Map, Services view")

One row per service.

| Column | Meaning |
|---|---|
| **Actions** | Flows of the service and, for the Service Map, its status (see [Actions](#actions)). |
| **Client**, **Server** | The two hosts. Click one to filter by it; the laptop icon (active hosts only) opens its details. |
| **Port**, **Protocol** | Server port and protocol (e.g. `TCP:ntop`); click the application to filter by it. |
| **VLAN** | VLAN of the service, if any. Click it to filter. |
| **Num Uses** | How many times the service was used (Service Map). |
| **First Seen**, **Last Seen** | When the service was first and last seen. |
| **Info** | Extra information (e.g. a name or URL seen in the traffic). |
| **Status** | **Authorized**, **Unauthorized** or **Undecided** (Service Map). Click it to filter. |

The filters **Network**, **Host Pool**, **Application** and **Status** work as in the graph. Above the table you can also choose the rows per page, show or hide columns, reload and search.

![Status filter](../../img/ui_guide/ui-analysis_map-filter-status.png "Status filter of the Services view")

### Hosts Ranking view {#ranking}

![Hosts Ranking](../../img/ui_guide/ui-analysis_map-ranking.png "Hosts Ranking view")

Hosts ordered by importance in the map. **Rank**: the higher, the more important the host is. **Total Edges**, **Incoming Edges** and **Outgoing Edges**: services the host uses or offers. Right after the map starts learning, all values may be 0.

## What You Can Do With It {#what-you-can-do}

- **Know your services**: e.g. find every host acting as a DNS or SSH server with the **Application** filter.
- **Enforce a policy**: mark the services you expect as **Authorized**; new services are **Undecided** until you decide.
- **Find the key hosts**: open **Hosts Ranking** and look at the top ranks.
- **Hunt beaconing**: on the Periodicity Map, a host contacting an unknown remote server at a fixed interval may be infected.
- **Investigate**: from a row, open the live or historical flows of the service.
- **Export**: **⋮ › Download**.

## Actions {#actions}

### Row actions {#row-actions}

![Row actions](../../img/ui_guide/ui-analysis_map-services-actions.png "Row actions menu")

Each row of the **Services** and **Hosts Ranking** tables has a button and an arrow menu.

| Action | What it does |
|---|---|
| **Live Flows** (the button) | Opens the Flows page with only the active flows of that service (or of that host in Hosts Ranking). |
| **Historical Flows** | Opens the historical flows of the service in the same time range as it was seen. Disabled when flows are not dumped to ClickHouse. |
| **Mark as authorized**, **Mark as unauthorized**, **Mark as undecided** | Service Map only, administrators only. Sets the status of the service at once, no confirmation; the table is reloaded and a message confirms. The current status is disabled. |

### Delete Services {#delete-services}

![Delete Services](../../img/ui_guide/ui-analysis_map-delete.png "Delete Services confirmation")

**⋮ › Delete Services** (administrators only) asks for confirmation. On **Delete**, all the services learnt by the selected map on this interface are removed, including the statuses you set, and the map starts learning again from new traffic. Close the dialog with **Cancel** to keep them.

::: warning
Deleting is not reversible: authorized and unauthorized decisions are lost.
:::

![Page menu](../../img/ui_guide/ui-analysis_map-menu.png "Page menu")

## Periodicity Map Tab {#tab-periodicity-map}

![Periodicity Map](../../img/ui_guide/ui-analysis_map-periodicity.png "Periodicity Map, Graph view")

The same three views for communications repeated at regular intervals: updates and monitoring, but also malware beaconing to a command-and-control (C2) server. The filter **Direction** replaces **Status**; there are no authorization statuses.

![Periodicity services](../../img/ui_guide/ui-analysis_map-periodicity-table.png "Periodicity Map, Services view")

The **Services** table shows **Observations** (times seen) and **Frequency** (the interval, e.g. `5 s`) instead of **Num Uses** and **Status**. Row actions are **Live Flows** and **Historical Flows**.

## Service Status and Learning {#learning}

During a learning period ntopng gives the new services of the Service Map a default status (authorized,
undecided or unauthorized); after it, new services get another default status. Set both, and the length of
the period, in **Settings › Preferences › Behaviour Analysis** (**Learning Period Duration**, **Status During
Learning Period**, **Status Post Learning Period**). With the
[Service Map Lateral Movement check](/checks_guide/flow.md#lateral-movement) enabled, a flow of an unauthorized service raises
an alert. Administrators change the status of a service from its actions menu; after
[Delete Services](#delete-services) the map learns the services again from new traffic.
The graph draws at most 2500 services: a warning icon appears when there are more, use the filters to see the
others. Background: [Service Map](https://www.ntop.org/ntop/whats-new-in-ntopng-keep-an-eye-to-lateral-movements/),
[Periodicity Map](https://www.ntop.org/news/whats-new-in-ntopng-a-periodic-problem/).

## Related Pages {#related-pages}

- [Hosts Map](/ui_guide/if_stats/hosts_map.md): hosts on a chart by traffic and score.
