---
title: "Network Details: Hosts, Traffic Charts and Traffic Report of a Local Network"
description: "Network monitoring of one local network (subnet): active hosts with score and throughput, historical traffic charts and a daily, weekly or monthly traffic report."
outline: [2, 3]
tab_param: page
tabs: ["overview|Hosts", "historical|Historical Data", "traffic_report|Traffic Report"]
filter_syntax: value
filters: ["version|IP Version|4=IPv4 Only;6=IPv6 Only", "network|Local Network|", "vlan|VLAN|", "traffic_type|Direction|one_way=One-Way Traffic;bidirectional=Bidirectional Traffic", "mode|Host Type|blacklisted=Blacklisted Hosts;broadcast_multicast=Broadcast or Multicast Hosts;local=Local Unicast;local_no_tx=Local Unicast No TX;local_no_tcp_tx=Local Unicast TCP/UDP No TX;remote=Remote Hosts;remote_no_tx=Remote No TX;remote_no_tcp_tx=Remote TCP/UDP No TX", "pool|Host Pools|", "deviceIP|Flow Exporter|", "ifIdx|Exporter Interface|", "country|Country|", "asn|AS|", "mac|MAC Address|", "location|Location|all=All;wan=WAN;lan=LAN;unknown=Unknown", "label|Tags|"]
---

# Network Details {#network-details}

Everything ntopng knows about one local network (a subnet such as 192.168.1.0/24). It answers "which hosts of this network are active, how much traffic do they generate, and how did the network behave in the past?". It is useful for bandwidth monitoring and network traffic analysis per subnet.

| | |
|---|---|
| **Menu** | Dashboard › Sites, then open a network (see [Sites](/ui_guide/dashboard/sites_dashboard.md)); Community and without Pro: Interface › Networks (see [Networks](/ui_guide/if_stats/networks.md)) |
| **URL** | `/lua/network_details.lua?network=<network id>&ifid=<interface id>` |
| **Available since** | ntopng 2.4 |
| **License** | Community (the **Traffic Report** tab needs Enterprise M) |
| **Requirements** | The network is one of the local networks of the interface. Without a network in the address the page goes back to the networks list. |

::: info
The **Historical Data** tab needs the network timeseries enabled in Preferences > Timeseries. The **Traffic Report** tab needs an Enterprise M license and the RRD timeseries driver, and is not available on pcap files: otherwise it is greyed out and the tooltip says why.
:::

![Network Details](../../img/ui_guide/ui-network_details.png "Network Details, Hosts tab (network address and host addresses blurred)")

## What You See {#what-you-see}

The title shows the way back (**Sites**, or **Networks** without Pro) and the network. Below it, three tabs: **Hosts**, **Historical Data** and **Traffic Report**. The tab you pick is kept when you reload the page. With alerts enabled, an **Alerts** link on the right of the title opens the alerts of this network.

## What You Can Do With It {#what-you-can-do}

- **Find the busiest hosts of the network**: in **Hosts**, sort by **Throughput** or **Total Bytes**. E.g. sort by **Score** to find the riskiest hosts first.
- **Look at the past traffic of the network**: open **Historical Data** and change the time range.
- **Compare with the previous period**: open **Traffic Report** and read the difference column.
- **Jump to a host**: click the magnifier of a row to open its [Host Details](/ui_guide/details/host_details.md).

## Actions {#actions}

### Open Host Details {#open-host-details}
The magnifier button of each row opens the [Host Details](/ui_guide/details/host_details.md) of that host.

### Live Flows {#live-flows}

![Row actions menu](../../img/ui_guide/ui-network_details-row_actions.png "Row actions menu of the Hosts tab (addresses blurred)")

The arrow next to the magnifier opens a menu. **Live Flows** lists the flows (connections) of that host happening now. On nEdge only, administrators also see **Block/Unblock Host**, which acts at once with no dialog.

### More Filters {#more-filters}

![More Filters](../../img/ui_guide/ui-network_details-filters.png "More Filters menu (network blurred)")

Opens a panel to narrow the table. **Clear filters** resets it, **Close** hides it. Nothing is saved.

| Filter | Meaning |
|---|---|
| **IP Version** | Only IPv4 or only IPv6 hosts. |
| **Direction** | Hosts that mostly send or mostly receive. |
| **Host Pools** | Only the hosts of one host pool. |
| **Tags** | Only the hosts with a tag. Administrators can edit tags from this list. |

Next to the button, **Local Network** is fixed to the network of the page and **Host Type** chooses all, local or remote hosts.

## Hosts Tab {#tab-hosts}

The hosts of the network that are active now, refreshed every 10 seconds. Besides the filters above, the table has the usual toolbar: rows per page, column chooser, refresh, and a **Search** box.

| Column | Meaning |
|---|---|
| **Actions** | Open the host details or its menu (see above). |
| **IP Address** | Address of the host with badges (local, remote, multicast, blacklisted...). Click a badge to filter by it. |
| **Name** | Resolved name of the host. |
| **VLAN** | VLAN of the host. Only when VLANs were seen. |
| **Flows** | Number of active flows of the host. |
| **Alerts** | Number of alerts of the host, with an icon. |
| **Score** | Risk level ntopng gives to the host. |
| **Seen Since** | How long the host has been active. |
| **Traffic Breakdown** | Bar of the bytes sent against received. |
| **Throughput** | Current speed, with an arrow for the trend. |
| **Total Bytes** | Bytes exchanged since the host appeared. |

## Historical Data Tab {#tab-historical}

![Historical Data](../../img/ui_guide/ui-network_details-historical.png "Historical Data tab (network blurred)")

The traffic of the network over time, from the stored timeseries. The chart shows the **Ingress** (into the network), **Egress** (out of it) and **Inner** (between its hosts) traffic, each compared with the same period before. The table below gives average, 95th percentile, maximum, minimum and total for each line.

Use the time range menu or the two date boxes and **Apply**, the refresh button, **Separate**/**Combined** to draw the lines in separate charts or together, **Stacked** to pile them up, and **Manage Timeseries** to choose other metrics.

![Historical Data actions](../../img/ui_guide/ui-network_details-historical_actions.png "Actions menu of the Historical Data tab")

The **Actions** menu has **Manage Snapshots** (saved views of the chart), **Export Chart Image as .png** and **Jump to Historical Flows**, which opens the stored flows of the network (needs flows dumped to ClickHouse).

## Traffic Report Tab {#tab-traffic-report}

![Traffic Report](../../img/ui_guide/ui-network_details-traffic_report.png "Traffic Report tab when it is not available")

Compares the traffic of the network, hour by hour (**Daily**) or day by day (**Weekly**, **Monthly**), with the previous period. For each hour or day you see the **Traffic** and the **Active time** of the current period, of the previous one and the **Difference**. Click a time to open its charts. Use the buttons for the report type, the arrows for the previous and next period, the date box to jump to a day and **Today** to come back.

On the test system the tab is not available (no RRD driver), so only the message is shown: the report was described from the product, not seen with data.

## Related Pages {#related-pages}
- [Sites](/ui_guide/dashboard/sites_dashboard.md): the list of sites and networks.
- [Networks](/ui_guide/if_stats/networks.md): the list of local networks without Pro.
- [Host Details](/ui_guide/details/host_details.md): everything about one host of the network.
