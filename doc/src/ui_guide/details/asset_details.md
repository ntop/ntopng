---
title: "Asset Details: Device Inventory Record, Tags, Ports and Change Journal"
description: "Everything the asset inventory knows about one device: addresses, OS, tags, open server ports, SNMP switch port, Wazuh data and its change journal."
outline: [2, 3]
---

# Asset Details {#asset-details}

The full record of one device (asset) of the [Assets Inventory](/ui_guide/if_stats/assets.md). It answers "what is this device, where is it plugged in, what does it offer on the network and what changed on it?". It is part of passive asset discovery: the data comes from the traffic, with no agents or scans.

| | |
|---|---|
| **Menu** | Network › Assets Inventory, then the boxes button or the ⤢ icon of a row |
| **URL** | `/lua/pro/asset_details.lua?serial_key=<asset key>&ifid=<interface id>` |
| **Available since** | ntopng 6.4 |
| **License** | Enterprise M and up; the **Journal** tab needs Enterprise L |
| **Requirements** | Assets Inventory enabled in **Settings › Preferences › Behaviour Analysis**; the asset exists on the interface |

::: info
Without Enterprise M the page redirects to the home page; without an asset key it goes back to the Assets Inventory list. If the asset is not in your allowed networks its name is not shown.
:::

![Asset Details](../../img/ui_guide/ui-asset_details.png "Asset Details, Overview tab (addresses, names and MAC blurred)")

## What You See {#what-you-see}

The title shows the Assets Inventory link and the name of the asset (the alias, or its name or address). The back arrow on the right returns to the list. Below it two tabs: **Overview** and **Journal**.

## What You Can Do With It {#what-you-can-do}

- **Identify a device**: name, MAC address, device type, vendor, model and operating system.
- **Know if it is up**: the **Status** badge and the **First Seen** and **Last Seen** times.
- **Find where it is plugged in**: the switch and port row (SNMP).
- **See what it serves**: the TCP and UDP server ports, each with a link to the stored flows.
- **Classify it**: administrators edit its tags.
- **Audit it**: the **Journal** tab lists every change.

## Actions {#actions}

### Edit Tag {#edit-tag}

![Edit Tag](../../img/ui_guide/ui-asset_details-edit-tag.png "Edit Tag dialog")

Administrators only. Click a tag in the **Tags** row to open **Edit Tag**.

| Field | Meaning | Example |
|---|---|---|
| **Tag** | Name of the tag (read only). | DNS Server |
| **Tag Color** | Color of the tag badge. | blue |
| **Tag Description** | Free text. | Resolvers of the office |
| **Applications**, **Flow Risks**, **TTL** | Enterprise L only: applications and flow risks that give the tag, and its time to live. | |

**Save** applies the change to the tag everywhere it is used, not only on this asset. **Cancel** or the X closes the dialog with no change.

### Remove Tag {#remove-tag}

Administrators only. A tag you created has an x on its badge (tags set by ntopng itself cannot be removed). It opens a confirmation, "Remove tag ...?": the tag is removed from this asset and from all its hosts (the same address on every VLAN). **Cancel** keeps it.

### Remove VLAN {#remove-vlan}

Administrators only. When the asset was seen on several VLANs, the VLAN badges of hosts that are no longer active have an x. It opens a confirmation: the data of that VLAN (last seen, MAC address, usernames, TCP fingerprints) is removed from the asset, while the rest (names, server ports) is kept. If the host comes back, the VLAN is added again.

::: warning
Removing a VLAN or a tag changes the inventory and cannot be undone.
:::

## Overview Tab {#tab-overview}

A card with one row per piece of information. A row is shown only when the asset has that data.

| Row | Meaning |
|---|---|
| **Status** | **Online** or **Offline**. An **SNMP** badge links to the SNMP device when the address is a known SNMP device; a bolt icon means a DHCP fingerprint was seen. |
| **IP Address** | The address. When the asset is online the icon opens the live [host page](/ui_guide/details/host_details.md); with flows in ClickHouse the stream icon opens the stored flows of the address. |
| **VLANs** | Only on VLAN networks: green badge for an active VLAN (click to open its live host), gray when the host is not active. |
| **Network** | The local network of the address; click to list its hosts. |
| **Name** | The name of the asset. |
| **MAC Address** | The hardware address, with its alias if set. The arrows icon opens the [MAC page](/ui_guide/details/mac_details.md) while the MAC is active. |
| **Device Type**, **Manufacturer**, **Model**, **OS** | What the device is, from MAC vendor, fingerprints and traffic. |
| **First Seen**, **Last Seen** | Date and how long ago. |
| **Tags** | Labels such as DNS Server or Linux, see [Edit Tag](#edit-tag). |
| **Switch IP** | The SNMP switch and port where the device was learned (links to the SNMP device and port), a **Trunk** badge for trunk ports, and "Also seen on N more switch ports". |
| **Additional Host Names** | Names from other sources (DNS, HTTP, DHCP...). |
| **Usernames** | Users seen on the device, with the protocol. |
| **TCP Fingerprints** | Fingerprints of its TCP stack, used to guess the OS. |
| **TCP Server Ports**, **UDP Server Ports** | Ports where the device acts as server, with the service name; the stream icon (ClickHouse) opens the flows of that port. |

A second card, **Wazuh**, appears when the asset was merged with Wazuh data (**Merge Assets from Wazuh** in the Assets Inventory): agent status and version, last keep-alive, OS, CPU, memory and open ports, and a **Network Interfaces** table with state and traffic.

## Journal Tab {#tab-journal}

![Journal](../../img/ui_guide/ui-asset_details-journal.png "Journal tab")

The history of the changes of this asset in a time range (choose it at the top, then **Apply**): **Event Time**, **Recorded Time**, **Action** (New, Update...), **About** (the field that changed), **Who** and the **Event** text. The table toolbar has rows per page, columns, refresh and search. The tab is disabled, with a tooltip, unless you have Enterprise L and the journal is enabled in **Preferences › Behaviour Analysis**. See also [Assets Journal](/advanced_features/assets_journal.md).

## Related Pages {#related-pages}

- [Assets Inventory](/ui_guide/if_stats/assets.md): the list of all assets.
- [Host Details](/ui_guide/details/host_details.md): the live host of an online asset.
- [MAC Details](/ui_guide/details/mac_details.md): the layer 2 device behind the asset.
