---
title: "Sites: Multi-Site Network Monitoring and Traffic by Location"
description: "Monitor traffic, flows, NetFlow/sFlow exporters and assets per office, branch or data center, with a site map and a site-to-site traffic matrix."
outline: [2, 3]
filter_syntax: value
filters: ["status|Status|", "site_id|Site|", "label|Tag|", "wazuh_available|Wazuh|", "snmp_admin_status|Admin Status|", "snmp_status|Operational Status|", "snmp_if_type|Interface Type|", "err_counters_filter|Errors Filter|errors=Interfaces With Errors;discards=Interfaces With Discards;errors_or_discards=Interfaces With Errors/Discards", "roles|Roles|", "interface_filter|Network Interface|", "flowhosts_type|Host|ip_version_4=IPv4 Only;ip_version_6=IPv6 Only;local_only=Internal (Local Only);remote_only=Remote (Remote Only);local_origin_remote_target=Outbound (Local Client - Remote Server);remote_origin_local_target=Inbound (Remote Client - Local Server)", "l4proto|Protocol|", "application|Application|", "talking_with|Talking With|", "port|Port|", "qoe|Quality|", "traffic_type|Traffic Type|unicast=Non-Multicast/Non-Broadcast;broadcast_multicast=Multicast/Broadcast;one_way_unicast=One-Way Non-Multicast/Non-Broadcast;one_way_broadcast_multicast=One-Way Multicast/Broadcast;bidirectional_unicast=Bidirectional Non-Multicast/Non-Broadcast;bidirectional_broadcast_multicast=Bidirectional Multicast/Broadcast", "vlan|VLAN|", "host_pool_id|Host Pools|", "network|Networks|", "asn|AS|", "wlan_ssid|Wi-Fi SSID|", "deviceIP|Flow Exporter|", "ifIdx|Exporter Interface|", "inIfIdx|Input Interface|", "outIfIdx|Output Interface|", "interface_role|Interface Role|peering=Peering;transit=Transit;ix=IX", "version|IP Version|4=IPv4 Only;6=IPv6 Only", "mode|Host Type|blacklisted=Blacklisted Hosts;broadcast_multicast=Broadcast or Multicast Hosts;local=Local Unicast;local_no_tx=Local Unicast No TX;local_no_tcp_tx=Local Unicast TCP/UDP No TX;remote=Remote Hosts;remote_no_tx=Remote No TX;remote_no_tcp_tx=Remote TCP/UDP No TX", "pool|Host Pools|", "country|Country|", "mac|MAC Address|", "location|Location|all=All;wan=WAN;lan=LAN;unknown=Unknown"]
---

# Sites {#sites-dashboard}

Groups your networks by place (an office, a branch, a data center) and shows the traffic, flows,
flow exporters and assets of each place. It answers "how is each of my sites doing, and how much
traffic goes between them?". It is also where you create and edit the sites.

| | |
|---|---|
| **Menu** | Dashboard › Sites |
| **URL** | `/lua/pro/sites.lua` |
| **Available since** | ntopng 7.0 |
| **License** | Enterprise M and up |
| **Requirements** | A single network interface selected (not the Infrastructure view, Light view or a view of several interfaces) |

::: info
Every network belongs to the **Default** site until you assign it to another one. The Default site
cannot be deleted or renamed, but you can set its location. More on sites:
[Sites configuration](/ui_guide/dashboard/sites_dashboard.md).
:::

![Sites](../../img/ui_guide/ui-sites_dashboard.png "Sites page, the Default site selected")

## What You See {#what-you-see}

The page has two parts: a tree on the left and the view of the selected item on the right.

**Left panel.** A search box (sites, devices, interfaces), a refresh button and the tree:

| Item | What it opens |
|---|---|
| **Networks** | All the local networks, with a treemap and a table. |
| **Sites** | The list of sites, with a traffic flow diagram. Here you add, edit and delete sites. |
| **Map** | The sites on a world map, or as a traffic matrix. |
| A site name | That site. The number is how many networks it has. Open the arrow to see its sub-sites, networks, flow exporters and their interfaces. |

**Site view.** Shown when you select a site:

- **Networks**, **Sub-Sites**, **Exporters**: how many the site has.
- **Traffic Timeseries**: traffic of the site over time. **Ingress** is traffic into the site,
  **Egress** out of the site, **Inner** inside the site. **Stacked** stacks the three series. The arrow
  icon opens the full chart.
- **Historical Flows**: opens the past flows already filtered on this site.
- Tabs with a counter: **Networks**, **Exporters**, **Live Flows** and **Assets** (see below).

Selecting a network, an exporter (a device that sends NetFlow, IPFIX or sFlow), an exporter
interface or an SNMP device in the tree shows a similar view for that item, with its own charts
and tabs such as **Traffic Analysis**, **Hosts** and **SNMP**. When ClickHouse is enabled
(`-F clickhouse`), exporter views also get a time range picker (**Live**, hour, day, week, month,
custom) and a refresh button.

## What You Can Do With It {#what-you-can-do}

- **Compare branches**: select each site and compare its traffic chart, e.g. to find the branch
  that saturates its link every morning.
- **Investigate one site**: open **Live Flows** to see only the connections of that site, then open a flow.
- **Check what is installed at a site**: the **Assets** tab lists the devices found there.
- **Spot heavy site-to-site traffic**: use the **Matrix** (see below).
- **Look at the past**: click **Historical Flows** and pick a time range, e.g. last week.

## Site Tabs {#site-tabs}

### Networks Tab {#tab-networks}

The local networks of the site, with their CIDR (address range), hosts, score (risk level ntopng
gives to a network), traffic and throughput. Click a network to open its own view ([Network Details](/ui_guide/details/network_details.md)).

### Exporters Tab {#tab-exporters}

![Exporters tab](../../img/ui_guide/ui-sites_dashboard-exporters.png "Exporters tab (no exporter in this site)")

The NetFlow, IPFIX or sFlow devices that send flows from the site. Click one to see its traffic and
interfaces. The table is empty when no exporter is assigned to the site.

### Live Flows Tab {#tab-live-flows}

![Live Flows of a site](../../img/ui_guide/ui-sites_dashboard-live-flows.png "Live Flows tab of a site")

The same table as [Live Flows](/ui_guide/flows/active_flows.md), already limited to the selected site
(the **Site** filter is set). You can add the **Application** and **Networks** filters, sort by score
or bytes, and open a flow with the row actions. The arrow icon in the card title opens the full
Live Flows page.

### Assets Tab {#tab-assets}

![Assets of a site](../../img/ui_guide/ui-sites_dashboard-assets.png "Assets tab of a site")

The hosts seen at the site, kept also when they go offline: IP address, name, MAC address, model,
operating system, status and first/last seen. Filter by **Network** and **Status**. The **⋮**
menu and the arrow in the title open the full [Assets Inventory](/ui_guide/dashboard/assets_dashboard.md).

## Actions {#actions}

### Networks (tree entry) {#networks}

![Networks](../../img/ui_guide/ui-sites_dashboard-networks.png "Networks entry: treemap and table")

A treemap (the bigger the block, the more traffic) and a table with every local network: **Network
Name**, **Network CIDR**, **Site**, **Hosts**, **Score**, **Host/Score Ratio**, **Alerted Flows**,
**Traffic**, **Throughput** and **Total Traffic**. Use the toolbar to change the rows per page,
hide columns, refresh and search.

#### Edit Network {#edit-network}

![Edit Network](../../img/ui_guide/ui-sites_dashboard-networks-actions.png "Edit Network dialog")

The gear button of a row (column **Actions**) opens the dialog. Cancel closes it without changes.

| Field | Meaning | Example |
|---|---|---|
| **Alias** | A friendly name for the network | `Office LAN` |
| **Site** | The site the network belongs to | `Branch Milan` |

On **Save**, the network is renamed and moved to the chosen site: it then counts in that site's
traffic and appears under it in the tree. The same dialog opens from the gear next to the title
of a selected network.

### Sites (tree entry) {#sites}

![Sites list](../../img/ui_guide/ui-sites_dashboard-sites.png "Sites entry: traffic flow diagram and table")

Above the table, a diagram shows the traffic between sites. The table lists each site with its
**Parent Site**, **Networks**, **Description** and **Location**. The small chart icon next to a
site name shows that its traffic timeseries are available.

#### Add Site {#add-site}

![Add Site](../../img/ui_guide/ui-sites_dashboard-add-site.png "Add Site dialog filled with an example")

| Field | Meaning | Example |
|---|---|---|
| **Site** | Name of the site: 2 to 32 letters, numbers and spaces (accents allowed), unique | `Branch Milan` |
| **Description** | Free text, up to 256 characters | `Sales office, 3rd floor` |
| **Parent Site** | Puts the site under another one (a sub-site). The traffic of a sub-site also counts in its parent. | `No Parent` |
| **Location** | Latitude and longitude, set by typing, by searching an address or by clicking the map | `45.4642`, `9.1900` |

On **Save**, the site appears in the table, in the tree and on the **Map**. Then assign networks to it
with **Edit Network**. A site without a location is not drawn on the map.

#### Row Actions {#sites-row-actions}

![Row actions](../../img/ui_guide/ui-sites_dashboard-sites-actions.png "Actions menu of a site (Default site: Delete is disabled)")

- **Timeseries**: opens the traffic chart of the site ([Site Details](/ui_guide/details/site_details.md)). It needs the historical timeseries enabled.
- **Edit Site**: opens the same dialog as **Add Site** with the current values. On the Default
  site only the location can be changed.
- **Delete**: asks for confirmation (shown below) and removes the site.

![Delete Site](../../img/ui_guide/ui-sites_dashboard-delete-site.png "Delete Site confirmation")

::: warning
Deleting a site cannot be undone. Its networks go back to the Default site. **Delete** is disabled
for the Default site.
:::

#### The ⋮ Menu {#sites-menu}

![Sites menu](../../img/ui_guide/ui-sites_dashboard-sites-menu.png "The menu next to Add Site")

- **Import Sites from CSV**: opens a dialog with an **Upload** button for a `.csv` file. Sites in the
  file are added or updated, and a message tells whether the import worked.

  ![Import Sites from CSV](../../img/ui_guide/ui-sites_dashboard-import-sites.png "Import Sites from CSV dialog")

- **Export Sites to CSV**: downloads `sites.csv` with all the sites. Use it as a backup or as a
  template for the import.
- **Delete All Sites**: asks for confirmation and removes every site except Default.

  ![Delete All Sites](../../img/ui_guide/ui-sites_dashboard-delete-all-sites.png "Delete All Sites confirmation")

::: warning
**Delete All Sites** cannot be undone: all networks fall back to the Default site. The entry is
disabled when only the Default site exists.
:::

### Move a Flow Exporter to a Site {#exporter-to-site}

An exporter (NetFlow/sFlow/IPFIX device or nProbe) is not assigned to a site directly: it belongs to the
site of the network it is part of, the Default site at first.

1. Start ntopng with the list of the monitored networks, `-m` (e.g. `-m networks.txt`): the network of the
   exporter must be in it, otherwise it is not in the **Networks** list.
2. Create the destination site if needed ([Add Site](#add-site)).
3. **Networks** › **Edit Network** on the network of the exporter, choose the **Site** and save.

The exporter, and every other exporter of the same network, is now listed under the new site.

### Map (tree entry) {#map}

![Map](../../img/ui_guide/ui-sites_dashboard-map.png "Map view")

The **Map** tab shows the sites that have a location on a world map, colored by the **Metric** you
choose (e.g. **Traffic**). **Since Startup** switches between the totals since ntopng started and
a recent time window, and the refresh button reloads the data. If no marker appears, set a
location on the sites. A warning is shown when the GeoIP database is missing, as locations
cannot be resolved without it.

![Matrix](../../img/ui_guide/ui-sites_dashboard-matrix.png "Matrix tab")

The **Matrix** tab is a grid of the traffic from each **Source Site** (columns) to each
**Destination Site** (rows): the darker the cell, the more traffic (**Low** to **High**). Click a
cell to open the chart of the traffic between those two sites. With only the Default site, the
grid has a single cell.

## Related Pages {#related-pages}

- [Site Details](/ui_guide/details/site_details.md): the traffic charts of one site.
- [Sites configuration](/ui_guide/dashboard/sites_dashboard.md): create sites, set their location, assign networks and exporters.
- [Networks](/ui_guide/if_stats/networks.md): the local networks and their site.
- [Live Flows](/ui_guide/flows/active_flows.md): all the active connections of the interface.
- [Assets Inventory](/ui_guide/dashboard/assets_dashboard.md): all the assets of the interface.
