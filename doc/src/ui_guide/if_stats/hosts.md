---
title: "Hosts: Live Inventory of Network Hosts with Traffic, Score and Alerts"
description: "List of every active host on the network: IP, name, flows, alerts, risk score, traffic and throughput, with filters, plus the activity of local hosts over time."
outline: [2, 3]
tab_param: page
tabs: ["active_hosts|Live Hosts", "geomap|Geo Map", "local_hosts_report|Local Hosts Activity"]
filter_syntax: value
filters: ["version|IP Version|4=IPv4 Only;6=IPv6 Only", "network|Local Network|", "vlan|VLAN|", "traffic_type|Direction|one_way=One-Way Traffic;bidirectional=Bidirectional Traffic", "mode|Host Type|blacklisted=Blacklisted Hosts;broadcast_multicast=Broadcast or Multicast Hosts;local=Local Unicast;local_no_tx=Local Unicast No TX;local_no_tcp_tx=Local Unicast TCP/UDP No TX;remote=Remote Hosts;remote_no_tx=Remote No TX;remote_no_tcp_tx=Remote TCP/UDP No TX", "pool|Host Pools|", "deviceIP|Flow Exporter|", "ifIdx|Exporter Interface|", "country|Country|", "asn|AS|", "mac|MAC Address|", "location|Location|all=All;wan=WAN;lan=LAN;unknown=Unknown", "label|Tags|"]
---

# Hosts {#hosts}

Every host (device with an IP address) active on the selected interface: your servers, PCs and
phones, and the remote hosts they talk to. It answers "who is on the network, how much traffic
does each one make, and which ones are risky?".

| | |
|---|---|
| **Menu** | Network › Hosts |
| **URL** | `/lua/hosts_stats.lua` |
| **Available since** | All versions (**Loc. Hosts Activity** tab: ntopng 6.4) |
| **License** | Community; **Loc. Hosts Activity** needs Enterprise M |
| **Requirements** | A network interface selected (not the System interface); not in the Infrastructure or Light view |

![Hosts](../../img/ui_guide/ui-hosts.png "Hosts, Live Hosts tab")

## What You See {#what-you-see}

The page has three tabs: **Live Hosts** (hosts active now, refreshed every 10 seconds),
**Geo Map** (where they are, see [below](#tab-geo-map)) and **Loc. Hosts Activity** (traffic of local hosts over time, see [below](#tab-activity)).

The **Live Hosts** table has these columns:

| Column | Meaning |
|---|---|
| **Actions** | The magnifier opens the host details; the arrow opens a menu with more actions. |
| **IP Address** | The host (with its VLAN when it has one), followed by the magnifier link to its details and badges: operating system, device type, country flag, **L** local host (in your networks), **R** remote host, **M** multicast, blacklisted, DHCP, crawler/bot/scanner, hidden from top talkers, blackhole, and a shield when an endpoint security agent such as Wazuh is installed on the host (grey when the agent is not connected; needs Enterprise L and the [Wazuh integration](/third_party_integrations/wazuh.md)). Click the OS, country, **L**/**R**/**M** or blacklisted badge to filter the table by it. |
| **Name** | Name from DNS, DHCP, NetBIOS or traffic; an alias set by you is shown first, with the discovered name in square brackets. |
| **VLAN** | VLAN of the host. Only shown when the interface sees VLAN traffic. Click it to filter by that VLAN. |
| **Flows** | Active flows (connections) of the host. |
| **Alerts** | Engaged alerts of the host, with a red triangle. |
| **Score** | Risk level ntopng gives to the host: the higher, the more suspicious its behavior. |
| **Seen Since** | How long the host has been active. |
| **Traffic Breakdown** | Bar with the share of traffic sent (orange) and received (green). |
| **Throughput** | Traffic now, with an arrow showing whether it is growing or falling. |
| **Total Bytes** | Traffic since the host was first seen. |

On nEdge a **Location** column (LAN, WAN, unknown) is also shown.

## What You Can Do With It {#what-you-can-do}

- **Find the riskiest hosts**: click **Score** to sort, e.g. a host scoring thousands may be infected or scanning the network.
- **Find who uses the bandwidth**: sort by **Throughput** or **Total Bytes**.
- **List only your devices**: **Host Type: Local Unicast**.
- **Spot one-way talkers**: **More Filters › Direction › One-Way Traffic** shows hosts that only send or only receive.
- **Search one host**: type part of its IP or name in **Search**.
- **Open a host**: click the magnifier for its traffic, flows, applications and alerts.

## Filters and Toolbar {#filters}

Active filters are kept in the page address, so a filtered view can be bookmarked or shared.
Other pages link here with a filter already set (e.g. a country, an autonomous system or a MAC address); it appears as an extra dropdown or as a removable chip.

### Local Network {#local-network}

![Local Network](../../img/ui_guide/ui-hosts-local-network.png "Local Network filter")

Shows only the hosts of one of your local networks. It appears only when the interface has more than one local network.

### Host Type {#host-type}

![Host Type](../../img/ui_guide/ui-hosts-host-type.png "Host Type filter")

| Option | Hosts shown |
|---|---|
| **All** | Every active host. |
| **Blacklisted Hosts** | Hosts found in a blacklist. |
| **Broadcast or Multicast Hosts** | Broadcast and multicast addresses. |
| **Local Unicast** / **Remote Hosts** | Hosts inside / outside your local networks. |
| **Local Unicast No TX** / **Remote No TX** | Local / remote hosts that have not sent any traffic. |
| **Local Unicast TCP/UDP No TX** / **Remote TCP/UDP No TX** | Local / remote hosts that have not sent any TCP or UDP traffic. |
| **Broadcast Domain Hosts**, **DHCP Hosts** | Hosts of the local broadcast domain / hosts using DHCP. Only on live packet interfaces (not pcap files). |

### More Filters {#more-filters}

![More Filters](../../img/ui_guide/ui-hosts-more-filters.png "More Filters menu")

| Filter | Meaning |
|---|---|
| **IP Version** | All, IPv4 only or IPv6 only. |
| **VLAN** | One VLAN. Listed only when VLANs are seen. |
| **Direction** | **One-Way Traffic** (hosts that only send or only receive) or **Bidirectional Traffic**. |
| **Host Pools** | One [host pool](/ui_guide/if_stats/host_pools.md). Listed only when more than one pool exists. |
| **Flow Exporters** | Hosts seen through one NetFlow/sFlow exporter. Pro license, when exporters are present. |
| **Tags** | Hosts carrying a [tag](/ui_guide/admin/tags.md). Only tags in use by active hosts are listed. Administrators see an edit icon next to each tag: it opens the tag dialog (name, color, description and, with Enterprise L, applications, flow risks and TTL) and saves the change to the tag. |

**Clear filters** resets them; **Close** closes the menu.

### Table toolbar {#toolbar}

![Visible Columns](../../img/ui_guide/ui-hosts-columns-menu.png "Visible Columns menu")

From left to right, next to the **Search** box:

- **Rows per page** (10, 20, 40, 50, 80, 100).
- **Reset Columns Size**: restores the default column widths.
- **Refresh**: reloads the table now.
- **Visible Columns** (eye icon): switches columns on and off; the choice is remembered.

## Actions {#actions}

### Open Host Details {#open-host-details}

The magnifier button (also the link next to the IP address) opens [Host Details](/ui_guide/details/host_details.md): traffic, flows, applications, ports, alerts and more.

### Live Flows {#live-flows}

![Row actions](../../img/ui_guide/ui-hosts-row-actions.png "Row Actions menu")

The arrow next to the magnifier opens the row menu. **Live Flows** opens [Live Flows](/ui_guide/flows/active_flows.md) filtered on that host (the host key is `IP@VLAN` when it has a VLAN), to see its current connections.

### Block / Unblock Traffic {#block-host}

Third item of the row menu, only on nEdge. It blocks the traffic of the host (the IP is then struck through) or lets it pass again, and shows a confirmation message. Only administrators can use it; for other users it is disabled with an explanation. Not shown on this instance (no nEdge): documented from the code.

### Click-to-filter values {#click-to-filter}

Clicking a VLAN, location, operating system, country flag or **L**/**R**/**M**/blacklisted badge sets the matching filter at once.

## Geo Map Tab {#tab-geo-map}

The live hosts on a world map, from the GeoIP position of their address, refreshed every 10 seconds.
It has the same filters and search of the **Live Hosts** table, and needs the GeoIP databases (see
[Geolocation](/basic_concepts/geolocation.md)).

- Hosts with the same position share one dot, with their number inside. Click it to list them with
  their traffic, by name when known (the address is in the tooltip); a dot with one host shows its city, traffic, flows, score and alerts.
- Click the flag to see only the hosts of that country, the icon next to an address to open the host
  details.
- The map draws the first 5,000 hosts by traffic. Those without a known position, such as private
  addresses, are left out: a note on the map says how many hosts are shown.
- The hosts of the dot you selected stay in its list when they leave the map: **Inactive**, with the
  time they were last seen if known, when they are no longer active; **Not Shown** when they are
  active but not among the ones drawn.

## Loc. Hosts Activity Tab {#tab-activity}

Since 6.4.

![Loc. Hosts Activity](../../img/ui_guide/ui-hosts-activity.png "Loc. Hosts Activity tab, live")

How much traffic each local host made in a period you choose. It is built from the host timeseries, so it needs an Enterprise M license and the host timeseries enabled in **Preferences**; otherwise the tab is disabled and its tooltip says why.

| Column | Meaning |
|---|---|
| **IP Address**, **Host Name** | The host, with a link to its details while it is still active. |
| **Activity** | One square per slice of the period: gray no traffic, then three greens from few to many, relative to the host's own maximum. Empty in **Live** mode. |
| **Bytes Sent**, **Bytes Received** | Traffic sent and received in the period. |
| **Local Traffic**, **Remote Traffic** | Traffic with local hosts and with remote hosts. |
| **Total Traffic** | Sum of all traffic. |

### Period {#period}

![Period menu](../../img/ui_guide/ui-hosts-activity-period.png "Period selector")

The selector at the top chooses **Live** (now), **Last Hour**, **Last Day**, **Last Week**, **Last Month** or **Last Year**; the range can also be typed in the date boxes, then **Apply**. The refresh button reloads the data. The shortest range is 5 minutes.

![Last day](../../img/ui_guide/ui-hosts-activity-day.png "Last Day: the Activity squares")

### Hosts Type {#activity-hosts-type}

![Hosts Type](../../img/ui_guide/ui-hosts-activity-type.png "Hosts Type filter")

**Hosts with traffic** (default), **Hosts with no traffic**, **Visible Hosts** (all not hidden) or **Hidden Hosts**.

### Row actions {#activity-row-actions}

![Row actions](../../img/ui_guide/ui-hosts-activity-row-actions.png "Row Actions menu of Loc. Hosts Activity")

- **Timeseries** (button): opens the timeseries of the host. Disabled when the host is no longer active.
- **Hide Host** / **Show Host** (menu): hide a host you do not care about from the report, or show it again. Administrators only, and the change applies at once (no confirmation). **Hide Host** is disabled in the **Hidden Hosts** view and **Show Host** is disabled in all other views.

The notes under the table explain the Activity colors.

## Related Pages {#related-pages}

- [Host Details](/ui_guide/details/host_details.md): everything about one host.
- [Live Flows](/ui_guide/flows/active_flows.md): connections of a host.
- [Host Pools](/ui_guide/if_stats/host_pools.md): group hosts and filter by pool.
- [Hosts Map](/ui_guide/if_stats/hosts_map.md): the same hosts on a map.
- [Tags](/ui_guide/admin/tags.md): create and edit the tags used by the filter.
