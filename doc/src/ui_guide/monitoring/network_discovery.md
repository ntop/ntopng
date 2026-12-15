---
title: "Network Discovery: Find Every Device on Your LAN (Asset Discovery)"
description: "Active asset discovery of the local network with ARP, SSDP, mDNS and SNMP: IP and MAC address, vendor, OS, services and device type of every device."
outline: [2, 3]
---

# Network Discovery {#network-discovery}

ntopng scans the local network of the selected interface and lists every device that answers:
computers, phones, printers, routers, IoT devices. It answers "which devices are on this LAN?",
also for devices that are not sending traffic right now.

| | |
|---|---|
| **Menu** | Monitoring › Network Discovery |
| **URL** | `/lua/discover.lua` |
| **Available since** | ntopng 3.2 |
| **License** | Community |
| **Requirements** | Administrator user; a packet capture interface connected to the LAN (not a flow collector, the loopback or the System interface); not on Windows |

::: info
Enable it in **Settings › Preferences › Network Discovery**. There you can also turn on
**Active Network Discovery**, which repeats the scan at the chosen interval. The page is hidden
when ntopng runs with limited resources, in the Infrastructure view and in the Light view.
:::

![Network Discovery](../../img/ui_guide/ui-network_discovery.png "Network Discovery, results of a past scan")

## What You See {#what-you-see}

The table lists the devices found by the last scan (IP addresses and MAC addresses are blurred in the screenshots):

| Column | Meaning |
|---|---|
| **IP Address** | Address of the device, a link to its host page. |
| **Name** | Name of the device, when it announces one. |
| **Manufacturer** | Vendor, found from the MAC address. |
| **MAC Address** | Hardware address of the network card. |
| **OS** | Operating system icon, when it can be guessed. |
| **Info** | Services the device announces (e.g. printer, media server). |
| **Device** | Device type icon: router, PC, printer, phone... |

Click a column title to sort. Under the table, a **Notes** box lists the protocols used (ARP, SSDP, mDNS, SNMP).
Below it ntopng shows when the last discovery ran. Two warnings can appear in the notes: one for ghost hosts
(devices with an address outside the interface network) and one when too many devices were found.

When discovery is disabled in the preferences, a red banner says so, with a gear button that opens the
preferences, and the table is greyed out. While a scan runs, a blue banner with the progress is shown.

## What You Can Do With It {#what-you-can-do}

- **Build an asset inventory of the LAN**: run the discovery and compare the list with the devices
  you expect, e.g. to find a new IoT camera or an unauthorized access point.
- **Find ghost hosts**: devices with an address outside your network are often misconfigured.
- **Identify a device**: use **Manufacturer**, **OS** and **Device** to understand what an unknown
  IP address is.

## Actions {#actions}

### Run Discovery {#run-discovery}

Starts a scan of the network now. The table is greyed out while the scan runs and refreshes
by itself when it ends. It acts at once, without a dialog, so it was not run for the screenshots.

### Visible Columns {#visible-columns}

The eye button above the table chooses which columns are shown.

![Visible Columns](../../img/ui_guide/ui-network_discovery-columns.png "Visible Columns menu")

### Other table tools {#table-tools}

- **Rows per page** (drop-down): 10 rows by default; the footer shows the page and the total rows.
- **Reset Columns Size** (columns icon): restores the default column widths.
- **Refresh** (arrow icon): reloads the table without starting a new scan.

There are no row actions and no add/edit dialogs on this page.

## Related Pages {#related-pages}

- [Network Discovery in detail](/ui_guide/monitoring/network_discovery.md)
- [Assets Inventory](/ui_guide/dashboard/assets_dashboard.md): devices found by watching the traffic, without scanning.
- [Active Scan](/ui_guide/monitoring/active_scan.md): scan a host for open ports and vulnerabilities.
