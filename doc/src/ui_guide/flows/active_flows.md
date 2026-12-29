---
title: "Live Flows: Real-Time Network Connections with Deep Packet Inspection"
description: "Every active network connection in real time: application (DPI), client and server, score, QoE, throughput, with aggregation, geo map and server ports views."
outline: [2, 3]
tab_param: page
tabs: ["flows|Flows", "analysis|Aggregation", "geomap|Geo Map View", "server_ports|Server Ports"]
filter_syntax: value
filters: ["interface_filter|Network Interface|", "flowhosts_type|Host|ip_version_4=IPv4 Only;ip_version_6=IPv6 Only;local_only=Internal (Local Only);remote_only=Remote (Remote Only);local_origin_remote_target=Outbound (Local Client - Remote Server);remote_origin_local_target=Inbound (Remote Client - Local Server)", "l4proto|Protocol|", "application|Application|", "talking_with|Talking With|", "port|Port|", "status|Flow Alerts|normal=Normal;alerted=All Alerted;direct=Direct;transit=Transit", "qoe|Quality|", "traffic_type|Traffic Type|unicast=Non-Multicast/Non-Broadcast;broadcast_multicast=Multicast/Broadcast;one_way_unicast=One-Way Non-Multicast/Non-Broadcast;one_way_broadcast_multicast=One-Way Multicast/Broadcast;bidirectional_unicast=Bidirectional Non-Multicast/Non-Broadcast;bidirectional_broadcast_multicast=Bidirectional Multicast/Broadcast", "vlan|VLAN|", "host_pool_id|Host Pools|", "network|Networks|", "asn|AS|", "wlan_ssid|Wi-Fi SSID|", "site_id|Site|-1=All", "deviceIP|Flow Exporter|", "ifIdx|Exporter Interface|", "inIfIdx|Input Interface|", "outIfIdx|Output Interface|", "interface_role|Interface Role|peering=Peering;transit=Transit;ix=IX", "host_locality|Location|local=Local;remote=Remote", "vlan_id|VLAN|"]
---

# Live Flows {#live-flows}

Every connection (flow) active now on the selected interface: who talks to whom, with which
application, how much and how risky. It answers "what is happening on the network right now,
connection by connection?".

| | |
|---|---|
| **Menu** | Flows › Live Flows |
| **URL** | `/lua/flows_stats.lua` |
| **Available since** | All versions |
| **License** | Community; Geo Map View and Server Ports need Enterprise L; some aggregation types need Enterprise M |
| **Requirements** | A network interface selected (not the System interface); not in the Infrastructure or Light view |

![Live Flows](../../img/ui_guide/ui-active_flows.png "Live Flows, Flows tab")

## What You See {#what-you-see}

The page has four tabs: **Flows**, **Aggregation**, **Geo Map View** and **Server Ports**. A tab
you cannot use is greyed out, and its tooltip says what is missing (Enterprise L license, or the
GeoIP database). The **Flows** tab lists the flows and refreshes every 10 seconds:

| Column | Meaning |
|---|---|
| **Actions** | Magnifier for the flow details, arrow for more actions (see [Actions](#actions)). |
| **First Seen** / **Last Seen** / **Duration** | When the flow started, when it was last active, how long it has lasted. |
| **Protocol** | Transport and application found by deep packet inspection (DPI), e.g. `TCP:TLS`, with icons for the application category and for encryption. **DPI** means a sure match, **Guess** a likely one, **Unknown** none. |
| **Score** | Risk level ntopng gives to the flow: empty means no problem, higher means more suspicious. |
| **QoE** | Quality of experience of the connection, drawn as signal bars. |
| **Flow** | Client and server with ports, plus badges: **L** local host, **R** remote host, country flags, a shield when an endpoint security agent such as Wazuh is installed on the host, and a swap icon when ntopng had to invert client and server. Click a value to filter by it; the laptop icon opens the host. |
| **Actual Thpt** | Speed of the flow now, with an arrow for the main direction. |
| **Total Bytes** | Traffic of the flow so far. |
| **Info** | Extra detail seen in the traffic: web address and request, DNS query, TLS certificate name... A **Periodic** badge links to the periodic activity map. |
| **Flow Alerts** | Alerts raised by the flow (hover for severity and score). Hidden by default. |
| **Cli ASN** / **Srv ASN** / **Transit ASN** | Autonomous systems (network operators) of client, server and, in ASN mode, transit. Hidden by default. |
| **Seen On Interface**, **Exporter**, **In/Out Interface** | Where the flow was collected: shown only on interfaces fed by NetFlow/sFlow exporters. The exporter is shown as `name [IP]`, or only its IP when it has no name. |

Counters in the top bar show the same numbers as the page: flows, hosts, alerts.

## What You Can Do With It {#what-you-can-do}

- **Find who uses an application**: set **Application** to, e.g., Netflix or DNS.
- **Find risky connections**: sort by **Score**, then open the magnifier to see why.
- **Follow a host**: click a host in **Flow** to filter on it, or its laptop icon to open the host.
- **Find the bandwidth hog**: sort by **Actual Thpt** or **Total Bytes**.
- **Find a connection by text**: type part of an address, port or web address in **Search**.

## Filters and Toolbar {#filters}

![Filters and toolbar](../../img/ui_guide/ui-active_flows-more-filters.png "More Filters menu")

### More Filters {#more-filters}

Opens a menu with one drop-down per field: **Host**, **Protocol**, **Status**, **Flow Alerts**,
**Quality**, **Traffic Type** (unicast, multicast...), **Host Pools**, **Server AS** and **Site**.
Pick a value and the table reloads at once. **Clear filters** resets them all; **Close** hides
the menu. Other filters (client, server, port, process...) are added by clicking a value in the
table or by a link from another page: they appear as removable tags above the table.

### Application {#application}

![Application filter](../../img/ui_guide/ui-active_flows-application.png "Application filter")

Shows only flows of one application (**Protocol**, e.g. DNS) or of a whole category (**Category**,
e.g. Web). Type in the box to search the list.

### Networks {#networks}

![Networks filter](../../img/ui_guide/ui-active_flows-networks.png "Networks filter")

Shows only the flows of one of your local networks.

### Rows Per Page {#rows-per-page}

![Rows per page](../../img/ui_guide/ui-active_flows-rows-per-page.png "Rows per page")

Chooses how many flows each page shows (10 to 100).

### Details Card {#details-card}

The **Details card** switch decides what the magnifier does: on, the flow opens in a side card
over the page; off, it opens the full flow page. The choice is a preference saved for all
administrators. It only shows to an administrator.

### Reset Columns Size, Refresh and Visible Columns {#table-tools}

![Visible columns](../../img/ui_guide/ui-active_flows-columns.png "Visible Columns menu")

- **Reset Columns Size**: returns every column to its default width.
- **Refresh**: reloads the table now, without waiting for the 10 seconds.
- **Visible Columns** (eye): switches each column on or off, e.g. to show **Cli ASN** and
  **Srv ASN**. The choice is remembered by the browser.
- **Search**: filters the rows as you type.

![Search](../../img/ui_guide/ui-active_flows-search.png "Search box")

## Actions {#actions}

Each row has a split button in the **Actions** column.

### Flow Details {#flow-details}

The magnifier opens the details of the flow (traffic, application, TLS, alerts...). With **Details card**
on it opens in a side card, otherwise in the full page. See [Flow Details](/ui_guide/details/flow_details.md) for every field.

### Row menu {#row-menu}

![Row actions menu](../../img/ui_guide/ui-active_flows-row-menu.png "Row actions menu")

The arrow next to the magnifier opens the menu:

| Item | What it does |
|---|---|
| **Open the flow page** | Opens the full page of the flow. |
| **Historical Flows** | Opens the [Historical Flows](/ui_guide/flows/db_explorer.md) explorer on this flow, with the time of the flow plus or minus 30 seconds. Greyed out (the tooltip says why) when flows are not saved to ClickHouse, or when the flow is shorter than about 5 minutes. |
| **Drop Flow Traffic** | Blocks the flow. Only on nEdge. |

## Aggregation Tab {#tab-aggregation}

![Aggregation](../../img/ui_guide/ui-active_flows-aggregation.png "Aggregation tab")

The active flows grouped by the **Aggregation type** you choose, refreshed every 10 seconds. Each
row shows the number of flows, total score, clients, servers and traffic (sent, received, total
with a bar). Use it to answer "which client talks most to which server?".

![Aggregation type](../../img/ui_guide/ui-active_flows-aggregation-type.png "Aggregation type menu")

| Aggregation type | Groups flows by | License |
|---|---|---|
| **Application Protocol** | Application | Community |
| **Client** / **Server** | One host | Community |
| **Client / Server** | Pair of hosts | Enterprise M |
| **Client / Server / App. Proto** | Pair of hosts and application | Enterprise M |
| **Client / Server / Server Port** | Pair of hosts and server port | Community |
| **Client / Server / Server Port / App. Proto** | Pair, port and application (default) | Community |
| **Info** | Info text (web address, DNS name...) | Enterprise M |
| **Client AS / Server AS**, **Client AS / Transit AS / Server AS** | Autonomous systems | Enterprise M |
| **Host Data** | Host, with its traffic | Enterprise M |

In ASN mode only the AS and host groupings are offered. **Status** filters by flow status, and the
search box appears for the types that can be searched. The menu button of a row (**Live Flows**)
opens the **Flows** tab already filtered on that row (same client, server, port or application).

## Geo Map View Tab {#tab-geomap}

![Geo Map View](../../img/ui_guide/ui-active_flows-geomap.png "Geo Map View tab")

Where the active flows go on a world map, from the GeoIP position of their hosts. The panel on
the right, **Flow Alerts**, counts the alerts of the flows shown, by type. Hosts with the same
position share one dot, with their number inside: click it to list them. Click an address to filter
the map by it, or the icon next to it to open the host details; use the buttons on the map to zoom,
reset the view or stop the refresh. The map draws up to 5,000 flows: when there are more, a note
on it says how many are shown, and the filters bring in the others.

The hosts of the dot you selected stay on the map when they have no more flows on it: **Inactive**,
with the time they were last seen if known, when they have no active flows (a dot with only inactive hosts
turns gray); **Not Shown** when their flows are not among the ones drawn.

While a dot is selected, small dots move along its lines from the client to the server of the flows,
in both directions when both sides start flows. A ring marks, once, a position that was not on the
map before. With the reduced motion setting of the system the lines stay still and the ring only fades.

![Geo Map filters](../../img/ui_guide/ui-active_flows-geomap-filters.png "Geo Map filters")

**Filters** has the same drop-downs as **More Filters** of the Flows tab, plus **Application** and
**Networks**. Needs Enterprise L and the GeoIP databases (see
[Geolocation](/basic_concepts/geolocation.md)); the map tiles need Internet access.

## Server Ports Tab {#tab-server-ports}

![Server Ports](../../img/ui_guide/ui-active_flows-server-ports.png "Server Ports tab")

A diagram from each VLAN (**No VLAN** when there is none) to the server ports used on it, e.g.
how much traffic goes to SSH or HTTPS. The thicker the band, the more flows. Click a VLAN or a
port to open its flows; the zoom buttons on the chart enlarge it. Needs Enterprise L.

![Timeframe](../../img/ui_guide/ui-active_flows-server-ports-timeframe.png "Timeframe menu")

| Filter | Meaning |
|---|---|
| **Timeframe** | **Live Flows** (now), or the last hour up to the last year from the historical flows: the past choices need flows saved to ClickHouse. |
| **VLAN** | Only one VLAN. |
| **Protocol** | **All (TCP and UDP)**, or one of them. |

## Related Pages {#related-pages}

- [Live Flows in detail](/ui_guide/flows/active_flows.md): every column and badge, and the flow details page.
- [Historical Flows](/ui_guide/flows/db_explorer.md): the flows of the past (with ClickHouse).
- [Server Ports](/ui_guide/flows/active_flows.md#tab-server-ports): more on the server ports view.
