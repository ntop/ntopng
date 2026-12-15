---
title: "VLANs: Traffic and Hosts per VLAN for Network Monitoring"
description: "List of the VLANs seen on the interface with hosts, score, throughput and traffic, plus links to the hosts, timeseries and settings of each VLAN."
outline: [2, 3]
---

# VLANs {#vlans}

The VLANs (virtual LANs, networks tagged with a numeric ID on the same cable) seen on the selected
interface, with the untagged traffic. It answers "which VLANs carry traffic, how many hosts are in
each one, and which ones are busy or risky?".

| | |
|---|---|
| **Menu** | Network › VLANs |
| **URL** | `/lua/vlan_stats.lua` |
| **Available since** | All versions |
| **License** | Community (the **VLAN timeseries** button needs the VLAN timeseries enabled) |
| **Requirements** | A network interface that has seen VLAN-tagged traffic (not the System interface); not in the Infrastructure or Light view; not for a viewed interface |

::: info
The menu entry is hidden until the interface sees VLAN-tagged packets. Opening the page before that
shows **Feature Not Available: No VLANs observed on this interface**, as in the screenshot below.
The VLAN timeseries are enabled in **Settings › Preferences › Timeseries**.
:::

![VLANs](../../img/ui_guide/ui-vlans.png "VLANs page on an interface without VLAN traffic")

## What You See {#what-you-see}

A single table, with the VLANs active on the interface. When no VLAN has been seen yet the table
says **No VLANs seen yet**. The page does not refresh by itself; reload it to see new data.

| Column | Meaning |
|---|---|
| **Actions** | Three buttons: hosts, timeseries and settings of the VLAN (see [Actions](#actions)). |
| **VLAN ID** | The VLAN number, followed by its alias in square brackets when you set one. Packets without a VLAN tag are listed as **Untagged**. |
| **Hosts** | Number of hosts seen in the VLAN. |
| **Seen Since** | How long the VLAN has been active. |
| **Score** | Risk level ntopng gives to the VLAN, the sum of the scores of its traffic. Empty when it is zero. |
| **Traffic Breakdown** | Bar with the share of traffic sent and received. |
| **Throughput** | Traffic now, in bits per second. |
| **Traffic** | Total bytes since the VLAN was first seen. |

Sort by clicking a column title (default: **VLAN ID**). **Search** filters the rows by text.

## What You Can Do With It {#what-you-can-do}

- **Find the busiest VLAN**: sort by **Throughput** or **Traffic**.
- **Find the riskiest VLAN**: sort by **Score**.
- **Check how big a VLAN is**: read **Hosts**, or open its hosts list.
- **Check untagged traffic**: the **Untagged** row is the traffic that carries no VLAN tag.

## Actions {#actions}

The **Actions** column has three buttons on every row. They open another page and change nothing.

### Hosts in this VLAN {#vlan-hosts}
The laptop button opens [Hosts](/ui_guide/if_stats/hosts.md) filtered by that VLAN, to see its devices.

### VLAN timeseries {#vlan-timeseries}
The chart button opens the historical charts of the VLAN (traffic over time). It is disabled, with
the tooltip "VLAN timeseries are disabled", until the VLAN timeseries are enabled in the preferences.

### VLAN settings {#vlan-settings}
The gear button opens the **Settings** tab of the VLAN, where an administrator can set its alias.
It is disabled for the **Untagged** row ("Untagged traffic has no VLAN settings") and for users
that are not administrators ("Only administrators can change the VLAN settings").

## VLAN Details {#vlan-details}
The timeseries and settings buttons open the detail page of one VLAN ([VLAN Details](/ui_guide/details/vlan_details.md)),
with the tabs **Historical Data** and **Settings** (administrators only), and a **Hosts** link back
to the hosts of the VLAN. The breadcrumb leads back to this list.

::: info
No VLAN traffic was available on the test instance, so this page was written from the product code and
only the empty state could be captured. The table, the buttons and the VLAN detail page are not shown.
:::

## Related Pages {#related-pages}
- [Hosts](/ui_guide/if_stats/hosts.md): hosts of a VLAN, with traffic, score and alerts.
- [VLAN Details](/ui_guide/details/vlan_details.md): charts and alias of one VLAN.
- [Networks](/ui_guide/if_stats/networks.md): traffic grouped by local network.
