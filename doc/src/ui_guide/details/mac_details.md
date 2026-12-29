---
title: "MAC Details: Layer 2 Device Traffic, Packets and Asset Settings"
description: "Network monitoring of one MAC address: vendor, IPs, traffic, ARP and DHCP counters, IP version split, charts, SNMP location and device settings."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "packets|Packets", "snmp|SNMP", "historical|Timeseries", "config|Settings"]
---

# MAC Details {#mac-details}

Everything ntopng knows about one layer 2 device (a MAC address, the hardware address of a network card). It answers "who is this device, which IP addresses does it use, and how much traffic does it send and receive?". It is useful for asset inventory and asset discovery.

| | |
|---|---|
| **Menu** | Network › MAC Addresses, then open the details of a row (see [MAC Addresses](/ui_guide/if_stats/devices.md#open-mac-details)) |
| **URL** | `/lua/mac_details.lua?host=<MAC address>&ifid=<interface id>` |
| **Available since** | ntopng 3.0 |
| **License** | Community (the SNMP tab needs Enterprise M and SNMP devices) |
| **Requirements** | The MAC address is active on the interface, or has charts stored |

::: info
If the MAC address is no longer active, the page shows only its **Timeseries** tab (when the MAC timeseries are enabled in Preferences > Timeseries). If it was never seen, it says "MAC ... cannot be found".
:::

![MAC Details](../../img/ui_guide/ui-mac_details.png "MAC Details, Overview tab (addresses and names blurred)")

## What You See {#what-you-see}

The title shows the MAC address (or its name) with a way back to the [MAC Addresses](/ui_guide/if_stats/devices.md) list. Below it a row of tabs. A tab that is not available is greyed out: move the mouse over it to read why. On the right there is the **Historical Flows** button, which opens the stored flows of this MAC address, filtered on it. It needs flows dumped to ClickHouse and is greyed out otherwise.

## What You Can Do With It {#what-you-can-do}

- **Identify a device**: the **Overview** tab shows its vendor, device type, name and the IP addresses behind it.
- **Check what it does on the network**: traffic, DHCP and ARP counters update live, with an arrow showing whether they are growing.
- **Find where it is plugged in**: the **SNMP** tab lists the switch ports where the MAC was learned.
- **Name it or classify it**: the **Settings** tab sets an alias, device type and host pool.
- **Look at the past**: the **Timeseries** tab shows its traffic over time.

## Actions {#actions}

### Reset MAC Stats {#reset-mac-stats}

![Reset MAC Stats](../../img/ui_guide/ui-mac_details-reset.png "Reset MAC Stats confirmation (text blurred)")

The **Reset MAC Stats** button in the last row of the Overview tab (administrators only) opens a confirmation. **Cancel** closes it with no change. **Reset** zeroes the counters of the MAC within 5 seconds and the **Last Counter Reset** row shows when.

::: warning
Resetting loses the live counters and the historical charts of this MAC may show a gap.
:::

## Overview Tab {#tab-overview}

The default tab, a table that updates every 3 seconds:

| Row | Meaning |
|---|---|
| **MAC Address** | The address, its name if any, a link to the hosts using it, and its device type with an icon (administrators get a gear icon that opens **Settings**). |
| **IP Address** | The first host with this MAC, and a link to the others ("and N more hosts"). Click an IP to open the host details. |
| **SNMP Location** | Port and device where the MAC was seen. Only when the SNMP location is known. |
| **Name** | The name of the MAC, and its host pool. |
| **Device Type** | Type of device, and the Wi-Fi network name (SSID) if known. |
| **DHCP Fingerprint** | The DHCP fingerprint (a signature of the device DHCP requests, used to guess the OS), with a copy button. Only when seen. |
| **First / Last Seen** | When the MAC appeared and when it was last active, with the time elapsed. |
| **Sent vs Received Traffic** | A bar with the share of bytes sent and received. Only after some traffic. |
| **Traffic Sent / Received** | Packets and bytes in each direction, with a trend arrow. |
| **DHCP Sent / Received** | DHCP packets in each direction. |
| **Address Resolution Protocol** | ARP requests and replies, sent and received. |
| **Last Counter Reset** | When the counters were last reset, or "Never". Shown when the counters were reset at least once. |
| **Reset MAC Stats** | The reset button (administrators). |
| **Events** | Recent events of the device, when there are any. |

## Packets Tab {#tab-packets}

![Packets tab](../../img/ui_guide/ui-mac_details-packets.png "Packets tab")

A pie chart of the **IP Version Distribution** of the packets of this MAC (IPv4 and IPv6), refreshed live. Greyed out until packets were seen.

## SNMP Tab {#tab-snmp}

The ports of the monitored SNMP devices (switches) where this MAC address was learned, with links to the [SNMP device](/ui_guide/details/snmp_device_details.md) and [port](/ui_guide/details/snmp_interface_details.md). It is greyed out in the screenshots because the test instance has no SNMP devices; this tab is described from the code. It needs the Enterprise M license and SNMP devices added to ntopng.

## Timeseries Tab {#tab-historical}

![Timeseries tab](../../img/ui_guide/ui-mac_details-charts.png "Timeseries tab")

The traffic timeseries of the MAC (sent and received), with the same time selector, **Actions** menu and **Manage Timeseries** button as the other charts of ntopng, and a table with average, 95th percentile, maximum, minimum and total per metric. Needs the MAC timeseries enabled in Preferences > Timeseries.

## Settings Tab {#tab-config}

![Settings tab](../../img/ui_guide/ui-mac_details-settings.png "Settings tab (alias blurred)")

Administrators only; not available when analyzing a pcap file. Changes are saved with the usual save banner (not clicked on the test instance).

| Field | Meaning | Example |
|---|---|---|
| **Host Alias** | Name shown instead of the MAC address (max 64 characters). | `Core switch` |
| **Device Type** | The kind of device: sets its icon and the device type of its hosts. | Networking |
| **Host Pool** | The host pool of the MAC (its traffic policies and quotas). Shown when pools are available. | Default |

## Related Pages {#related-pages}
- [MAC Addresses](/ui_guide/if_stats/devices.md): the list of devices this page opens from
- [Hosts](/ui_guide/if_stats/hosts.md): the hosts behind a MAC address
- [SNMP Device Details](/ui_guide/details/snmp_device_details.md): the switch where the MAC was seen
