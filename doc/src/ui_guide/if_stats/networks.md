---
title: "Networks: Traffic, Hosts and Risk Score per Local Network (Subnet)"
description: "Every local network (subnet) monitored by ntopng: hosts, score, alerted flows, throughput and traffic per network, with links to details and charts."
outline: [2, 3]
---

# Networks {#networks}

The local networks (subnets, e.g. `192.168.1.0/24`) you told ntopng to treat as yours, with the
traffic and risk of each one. It answers "which part of my network is the busiest or the most
at risk?".

| | |
|---|---|
| **Menu** | Network › Networks |
| **URL** | `/lua/network_stats.lua` |
| **Available since** | All versions |
| **License** | Community (replaced by the Sites Dashboard on Pro and above) |
| **Requirements** | A network interface selected (not the System interface); not a viewed (View) interface |

::: info
On Pro and higher licenses this entry is removed from the menu: the same networks are managed in the
[Sites Dashboard](/ui_guide/dashboard/sites_dashboard.md), where each network belongs to a site.
On the test instance used for this guide (Enterprise XXXL) the page shows "Feature Not Available",
so it is described here from the product code and has no screenshot.
:::

## What You See {#what-you-see}

A table with one row per local network seen on the interface. On Pro and higher licenses the page
also has a **Sites** tab, and a treemap above the table shows, for each network, its hosts by score
(colored by site, with the share in a tooltip).

| Column | Meaning |
|---|---|
| **Actions** | The cog opens the **Edit Network** dialog. Disabled for the default site. |
| **Network Name** | Alias of the network, or its CIDR when no alias is set. Click it to open the [network details](/ui_guide/details/network_details.md); the chart icon next to it opens the historical charts (only when network timeseries are enabled). |
| **Network CIDR** | Address range of the network. Click it to open the [network details](/ui_guide/details/network_details.md). |
| **Site Name** | Site the network belongs to. Only shown with a Pro or higher license. |
| **Hosts** | Active hosts of the network. |
| **Score** | Risk level ntopng gives to the network (sum of the score of its hosts as client and as server). |
| **Host/Score Ratio** | Score divided by the number of hosts: the average risk per host. |
| **Alerted Flows** | Flows (connections) of the network that raised an alert. |
| **Traffic** (first) | Bar with the share of traffic sent and received. |
| **Throughput** | Traffic now. |
| **Traffic** (last) | Bytes exchanged since the network was first seen. |

If no network is defined, the table shows "No local networks to show". Under the table, a note
explains overlapping networks: you see both entries in the table, and the broader network does not
include the hosts defined in the smaller ones.

## What You Can Do With It {#what-you-can-do}

- **Find the riskiest subnet**: sort by **Score** or **Host/Score Ratio**.
- **Find the busiest subnet**: sort by **Throughput** or the last **Traffic** column.
- **Look for networks with alerts**: sort by **Alerted Flows**.
- **Search a network**: type part of its name or CIDR in the search box.
- **Open a network**: click its name for hosts, traffic and charts ([Network Details](/ui_guide/details/network_details.md)).

## Actions {#actions}

### Edit Network {#edit-network}

The cog in the **Actions** column opens a dialog with these fields:

| Field | Meaning | Example |
|---|---|---|
| **Alias** | Name shown in ntopng instead of the CIDR. At least 2 characters; letters, numbers, spaces and `. _ , - @ / &` are allowed. | `Office LAN` |
| **Site Name** | Site the network belongs to (a site can hold several networks). Only shown with a Pro or higher license. | `Headquarters` |

**Save** is enabled once the alias is valid. On save the table is refreshed and a "changes applied"
message appears; **Cancel** closes the dialog without changes.

## Related Pages {#related-pages}
- [Sites Dashboard](/ui_guide/dashboard/sites_dashboard.md): the Pro replacement of this page, with sites and their networks.
- [Hosts](/ui_guide/if_stats/hosts.md): hosts of the networks, with filters by local network.
