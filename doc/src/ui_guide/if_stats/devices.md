---
title: "MAC Addresses: Layer 2 Device Discovery and Inventory"
description: "Every active MAC address on the LAN: manufacturer, device type, name, hosts and ARP activity, traffic and throughput, for layer 2 device discovery."
outline: [2, 3]
filter_syntax: value
filters: ["devices_mode|Filter MACs|source_macs_only=Source Only", "manufacturer|Manufacturer|", "device_type|Device Type|", "location|Location|"]
---

# MAC Addresses {#mac-addresses}

Every device seen on the local network by its MAC address (the hardware address of its network
card), even when it has several IP addresses or none. It answers "which physical devices are on
my LAN, and what are they?".

| | |
|---|---|
| **Menu** | Network › MAC Addresses |
| **URL** | `/lua/macs_stats.lua` |
| **Available since** | ntopng 3.2 |
| **License** | Community |
| **Requirements** | An interface that sees MAC addresses (packet capture, not flows from a collector); not on a view of several interfaces or the System interface |

![MAC Addresses](../../img/ui_guide/ui-devices.png "MAC Addresses")

## What You See {#what-you-see}

Only the MAC addresses active now are listed. The table refreshes with the **Refresh** button and
shows 10 rows per page by default.

| Column | Meaning |
|---|---|
| **Actions** | Magnifier: open the MAC details. Arrow: more actions (see [Actions](#actions)). |
| **MAC Address** | The hardware address. The ⤢ icon next to it also opens its details. |
| **Manufacturer** | Vendor of the network card, taken from the MAC address. Click to filter by it. Empty when unknown. |
| **Device Type** | Computer, networking device, phone, printer, TV... (Unknown when not recognised), with an icon. Click to filter by it. |
| **Name** | Name of the device, when known. Otherwise the first host that uses it, followed by "and N more hosts" (click to list them). |
| **Hosts** | Number of IP addresses seen with this MAC address. A router or gateway shows many. |
| **ARP** | ARP packets (address resolution requests on the LAN) it sent. |
| **Seen Since** | How long the device has been active. |
| **Traffic Breakdown** | Share of traffic sent (orange) and received (green). |
| **Throughput** | Traffic now, in bits (or packets) per second. |
| **Traffic** | Total bytes since the device was first seen. |

On nEdge systems a **Location** column (LAN or WAN) and a **Location** filter also appear.

## What You Can Do With It {#what-you-can-do}

- **Find the routers and gateways**: filter **Device Type** on Networking, or sort by **Hosts**;
  e.g. one MAC with hundreds of hosts is usually the router of the subnet.
- **Spot unknown devices**: filter **Device Type** on Unknown, or sort by **Seen Since** to find
  the newest ones.
- **Find who uses the bandwidth**: sort by **Throughput** or **Traffic**.
- **List what a device is doing**: open its details, or list the hosts behind a MAC address.
- **Look up a vendor or a device**: type part of a MAC address, manufacturer or name in **Search**.

## Actions {#actions}

### Filters {#filters}

Three drop-down filters above the table. Each one has a search box and can be combined with the
others; **Clear filters** appears when one is set and resets them. The chosen values stay in the
page address, so a filtered view can be bookmarked or shared.

| Filter | Meaning |
|---|---|
| **Filter MACs** | **All**, or **Source Only**: only the MAC addresses that sent traffic (hides the ones only seen as destinations). |
| **Manufacturer** | One vendor, from the list of those seen now. Shown only when there is more than one. |
| **Device Type** | One type of device, from the list of those seen now. Shown only when there is more than one. |

![Filter MACs](../../img/ui_guide/ui-devices-filter-macs.png "Filter MACs menu")

![Manufacturer](../../img/ui_guide/ui-devices-manufacturer.png "Manufacturer filter")

![Device Type](../../img/ui_guide/ui-devices-device-type.png "Device Type filter")

![Filtered table](../../img/ui_guide/ui-devices-filtered.png "Table filtered on Device Type: Networking")

Clicking a manufacturer or a device type inside the table sets the same filter.

### Table Tools {#table-tools}

Next to the filters, on the right of the card:

- **Rows per page** menu: how many rows to show.
- **Reset Columns Size**: restores the default width of the columns.
- **Refresh**: reloads the table now.
- **Visible Columns** (eye icon): switch columns on or off. The choice is remembered by the browser.
- **Search**: filters the rows by any text of the table.

![Visible Columns](../../img/ui_guide/ui-devices-columns-menu.png "Visible Columns menu")

### Open the MAC Details {#open-mac-details}

The magnifier button (or the ⤢ icon next to the address) opens the details page of that MAC
address: see [MAC Details](/ui_guide/details/mac_details.md).

### Hosts with this MAC {#hosts-with-mac}

The arrow next to the magnifier opens the row menu, with one item: **Hosts with this MAC**. It
opens the [Hosts](/ui_guide/if_stats/hosts.md) page listing only the hosts that use this MAC
address. The same page opens from the "and N more hosts" link in the **Name** column.

![Row actions](../../img/ui_guide/ui-devices-row-actions.png "Row Actions menu")

Both actions only open pages: nothing is changed.

## Related Pages {#related-pages}

- [Hosts](/ui_guide/if_stats/hosts.md): the IP addresses behind each MAC address, with traffic and score.
