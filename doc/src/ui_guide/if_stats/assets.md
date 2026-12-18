---
title: "Assets Inventory: Passive Asset Discovery and Device Inventory (IT and OT)"
description: "Asset inventory of every device seen on the network, kept after it goes offline: IP, name, MAC, model, OS, status, SNMP switch port, filters, CSV import/export and change journal."
outline: [2, 3]
tab_param: page
tabs: ["details|Hosts", "snmp|SNMP", "journal|Journal"]
filter_syntax: value
filters: ["status|Status|", "site_id|Site|", "label|Tag|", "wazuh_available|Wazuh|"]
---

# Assets Inventory {#assets-inventory}

Every device (asset) ever seen on the interface, also after it went offline: an inventory built
passively from the traffic, without agents or scans. It answers "what devices do I have, where
are they, and what changed?".

| | |
|---|---|
| **Menu** | Network › Assets Inventory (System interface: Pollers › SNMP Assets) |
| **URL** | `/lua/pro/assets.lua` |
| **Available since** | ntopng 6.4 |
| **License** | Enterprise M and up; the **Journal** tab needs Enterprise L |
| **Requirements** | Assets Inventory enabled in **Settings › Preferences › Behaviour Analysis**; a single interface; not on Windows or in ASN mode |

::: info
Some actions need more than the license: **Open Assets Dashboard** and **Historical Flows** need flows dumped to ClickHouse (`-F clickhouse`), **Merge Assets from Wazuh** needs the Wazuh API set in **Settings › Preferences › Wazuh**, and **Export**, **Import** and the delete actions are for administrators. A disabled item shows the reason in its tooltip.
:::

![Assets Inventory](../../img/ui_guide/ui-assets.png "Assets Inventory, Hosts tab")

## What You See {#what-you-see}

The page has three tabs: **Hosts**, **SNMP** and **Journal**. On the System interface only the SNMP assets table is shown.

The **Hosts** table lists one row per device:

| Column | Meaning |
|---|---|
| **Actions** | The boxes button opens the asset details; the arrow opens the row menu. |
| **IP Address** | The device address, followed by the ⤢ link to the asset details and, when it is online, a link to the live host. Icons show the device type, flags (DHCP, Wazuh data, blacklisted, crawler or scanner, multicast, remote, blackhole...), the country flag and the number of tags (hover to list them). |
| **VLANs** | VLANs where the address was seen: green badge when online (click to open the live host), gray when offline. Only shown when the interface has VLANs. |
| **Name** | Name of the device; an alias you set is shown first, with the discovered name in square brackets. |
| **MAC Address** | Hardware address; click it to open the MAC page while it is still in memory. |
| **Model** | Device model, when known. |
| **OS** | Operating system tag. Click it to filter by it. |
| **Status** | **Online** or **Offline**. Click it to filter. |
| **First Seen** | When the device was first seen. |
| **Last Seen** | When it was last seen; empty while the device is online. |

## What You Can Do With It {#what-you-can-do}

- **Keep an up-to-date inventory**: export it as CSV for your CMDB or audit.
- **Find stale devices**: sort by **Last Seen** to find devices not seen for months.
- **Find new devices**: sort by **First Seen**, e.g. a device that appeared yesterday.
- **List one kind of device**: **More Filters › Device Type** or **Manufacturer**.
- **See where a device is plugged**: the **SNMP** tab shows the switch and port of each device.
- **Clean up**: delete one asset, or all assets not seen since a date.

## Filters and Toolbar {#filters}

### More Filters {#more-filters}

![More Filters](../../img/ui_guide/ui-assets-more-filters.png "More Filters menu")

| Filter | Meaning |
|---|---|
| **Device Type** | Only one type of device (server, printer, phone...). |
| **Manufacturer** | Only one vendor, from the MAC address. |
| **Tag** | Only assets with a tag (e.g. DNS Server, Linux). |
| **Wazuh** | Assets with or without Wazuh data. Only shown when the Wazuh API is set. |

**Clear filters** resets them; **Close** closes the menu.

### Tag filter and Edit Tag {#tag-filter}

![Tag filter](../../img/ui_guide/ui-assets-tag-filter.png "Tag filter with the edit icons")

Administrators see an edit icon next to each tag. It opens **Edit Tag**:

![Edit Tag](../../img/ui_guide/ui-assets-tag-edit.png "Edit Tag dialog")

| Field | Meaning | Example |
|---|---|---|
| **Tag** | Name of the tag (read only). | DNS Server |
| **Tag Color** | Color of the tag badge. | blue |
| **Tag Description** | Free text. | Resolvers of the office |
| **Applications**, **Flow Risks**, **TTL** | Enterprise L only: applications and flow risks that give the tag, and its time to live. | |

**Save** applies the change to the tag everywhere it is used (the change is shared with the other pages); **Cancel** closes the dialog.

### Network and Status {#network-status}

![Status filter](../../img/ui_guide/ui-assets-status-filter.png "Status filter")

**Network** shows only the assets of one local network. **Status** shows only **Online** or **Offline** assets. Filters are kept in the page address, so a filtered view can be bookmarked or shared. Clicking a manufacturer, OS or status in the table sets the same filters.

### Table toolbar {#toolbar}

![Visible Columns](../../img/ui_guide/ui-assets-columns-menu.png "Visible Columns menu")

Next to the **Search** box: **Rows per page**, **Reset Columns Size**, **Refresh** and **Visible Columns** (eye icon), which switches columns on and off; the choice is remembered.

## Actions {#actions}

### The ⋮ menu {#page-menu}

![The ⋮ menu](../../img/ui_guide/ui-assets-menu.png "The ⋮ menu")

| Item | What it does |
|---|---|
| **Open Assets Dashboard** | Opens the [Assets Inventory dashboard](/ui_guide/dashboard/assets_dashboard.md). Needs ClickHouse. Not on the SNMP view. |
| **Merge Assets from Wazuh** | Enriches the assets with the data collected by Wazuh agents. Asks for a confirmation first. Administrators, with the Wazuh API set (here it is disabled because it is not set). Not on the SNMP view. |
| **Export Assets** | Downloads all assets as `assets.csv` at once. Administrators only. |
| **Import Assets** | Opens the import dialog. Administrators only. |
| **Delete All** | Opens a confirmation to delete all assets. Administrators only. |
| **Delete Older Than** | Deletes the assets not seen since a date. Administrators only. |

### Import Assets {#import-assets}

![Import Assets](../../img/ui_guide/ui-assets-import.png "Import Assets dialog")

Pick a CSV file (for example the file you exported earlier, edited) with **Choose File**, then **Import**. The button stays disabled until a file is chosen. If the format is wrong an error is shown in the dialog; on success the dialog closes and the table is refreshed.

### Delete All {#delete-all}

Opens a dialog that asks "Are you sure to delete all Assets?" with **Cancel** and **Delete**. Same style as the single delete below.

::: warning
Deleted assets cannot be recovered. Their entries in the Assets Journal are deleted too; only the entry reporting the deletion is kept.
:::

### Delete Older Than {#delete-older}

![Delete Older Than](../../img/ui_guide/ui-assets-delete-older.png "Delete Older Than dialog")

| Field | Meaning | Example |
|---|---|---|
| **Last Time Seen** | Assets not seen since this date and time are removed. **Delete** stays disabled until a date is chosen. | 01/01/2026 00:00 |

### Row menu {#row-actions}

![Row actions](../../img/ui_guide/ui-assets-row-actions.png "Row Actions menu")

- **Asset details** (boxes button, or the ⤢ icon by the address): opens the [Asset Details](/ui_guide/details/asset_details.md) page.
- **Historical Flows**: opens the historical flows of the address between the first and the last time it was seen. Needs ClickHouse.
- **Delete**: opens a confirmation for that asset. Administrators only.

![Delete asset](../../img/ui_guide/ui-assets-delete-row.png "Delete confirmation of one asset")

::: warning
Deleting an asset cannot be undone, and removes its journal entries.
:::

## Hosts with Dynamic IP Addresses {#dynamic-ip-networks}

In networks where hosts get their address dynamically (DHCP pools, VPN, guest Wi-Fi) the same IP
address is used by many devices over time, so one asset per address would mix them. List these
networks in **Dynamic IP Networks** ([Network Configuration](/ui_guide/admin/network_config.md#tab-policy),
Policies tab): their hosts are not added to the assets, the assets they already have are no longer
updated (delete them if no longer needed), and **Import Assets** skips them (a message tells how many).
Hosts identified by their MAC address (local broadcast domain, or DHCP ranges with the **Local Broadcast
Domain Hosts Identifier** set to MAC address) still get their asset.

## Hosts Seen on Several VLANs {#several-vlans}

A host seen with the same IP address on several VLANs is **one asset**: the VLAN is not part of the
identity of an asset (e.g. traffic mirrored from both the access port and a trunk, or a router
forwarding the host to other VLANs).

- The asset is online when its host is active on any of its VLANs; the **VLAN** filter finds it by any of them.
- The MAC address (and so manufacturer, model and device type) is shown only when all the VLANs report
  the same one; behind a router the host appears with the router MAC, and the asset has none.
- The historical flows of the asset are those of all its VLANs; a user-defined tag applies on all its VLANs.
- Assets recorded once per VLAN by older versions are merged at startup into one asset, with all their
  VLANs, names, tags and history (the journal records it as one event).

::: warning
Networks that reuse the same addresses on different VLANs, each with its own devices, get one asset for
devices that are actually different.
:::

## SNMP Tab {#tab-snmp}

![SNMP](../../img/ui_guide/ui-assets-snmp.png "SNMP tab")

The devices learnt from the SNMP devices (the MAC address tables of the switches). Columns: **MAC Address**, **IP Address**, **Switch IP** and **Switch Port** (links to the SNMP device and port), **Manufacturer**, **Model**, **First Seen**, **Last Seen**. It has the same toolbar, **Export**, **Import** and delete items. It is empty until SNMP devices are polled (see [SNMP Monitoring](/ui_guide/monitoring/snmp_monitoring.md)). On the System interface this is the only view.

## Journal Tab {#tab-journal}

![Journal](../../img/ui_guide/ui-assets-journal.png "Journal tab")

The history of the changes of the assets in a time range (choose it at the top, then **Apply**): **Event Time**, **Recorded Time**, **Asset**, **Action** (**New** or **Update**), **About** (the field that changed, e.g. MAC address, Operating System, TCP Fingerprint), **Who** made the change and the **Event** text. The **About** filter and **More Filters** narrow the list. The tab is disabled with a tooltip unless you have Enterprise L and the journal is enabled in **Preferences › Behaviour Analysis**. See also [Assets Journal](/advanced_features/assets_journal.md).

## Related Pages {#related-pages}

- [Asset Details](/ui_guide/details/asset_details.md): the full record and journal of one asset.
- [Assets Inventory dashboard](/ui_guide/dashboard/assets_dashboard.md): charts of the inventory.
- [Assets Inventory in detail](/ui_guide/if_stats/assets.md): older guide.
- [Network Discovery](/ui_guide/monitoring/network_discovery.md): active discovery of the LAN.
