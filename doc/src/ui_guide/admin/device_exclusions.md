---
title: "Device/MAC Address Tracking: Authorize Network Devices and Detect Rogue Devices"
description: "Authorize or block the devices (MAC addresses) on your network and get alerts when an unauthorized device connects: asset discovery and intrusion detection."
outline: [2, 3]
---

# Device/MAC Address Tracking {#device-exclusions}

This page lists the devices (identified by their MAC address, the hardware address of a network card) that ntopng has seen on the selected interface. For each device you decide whether it is **Authorized** or **Unauthorized**: an unauthorized device raises an alert when it connects, so you can spot rogue or unknown devices. It answers "which devices are on my network, and which of them should not be?".

| | |
|---|---|
| **Menu** | Settings › Device/MAC Address Tracking |
| **URL** | `/lua/pro/admin/edit_device_exclusions.lua` |
| **Available since** | ntopng 7.0 |
| **License** | Enterprise M |
| **Requirements** | Administrator user; the Device/MAC Address Tracking interface check enabled; not available on the infrastructure view or lightview interfaces |

::: info
The menu entry is hidden until the Device/MAC Address Tracking check is enabled in the interface checks. The devices appear only after ntopng has seen traffic from them. The status given to a new device (authorized or not) is set in the Preferences.
:::

![Device/MAC Address Tracking](../../img/ui_guide/ui-device_exclusions.png "Device/MAC Address Tracking")

## What You See {#what-you-see}

An introduction line, the table of devices (10 rows per page, change it with the page size menu), and a **Notes** box that explains the two statuses. While ntopng is still learning the devices, a line "The Device/MAC Address Tracking is still learning the devices..." is shown above the table. When no device was seen yet, the table says so.

| Column | Meaning |
|---|---|
| **Actions** | **Edit** button and a menu with **Historical Flows** and **Delete**. |
| **Device** | The device name (if you gave an alias) and its MAC address, with an **Online** or **Offline** badge. Click it to search for it in the table; the small arrows icon opens the device details. |
| **IP Address** | Last IP address of the device. If the MAC has more hosts, a "+N more" link opens the hosts list filtered by that MAC. |
| **Manufacturer** | Vendor of the network card. Click it to filter the table. |
| **First Seen** | When the device was first seen. |
| **Last Seen** | When it was last seen. Empty while the device is online. |
| **Status** | **Authorized** (green), **Unauthorized** (red) or **Undecided** (grey: the device took the default of the Preferences and you have not chosen yet). |
| **Trigger Alert on Disconnection** | A check mark if an alert is raised when the device disconnects. |

Columns can be hidden with the column selector next to the search box. Click a column header to sort.

## What You Can Do With It {#what-you-can-do}

- **Find a device**: type a MAC address, IP, vendor or alias in **Search**. E.g. `Dell` leaves only Dell devices.
- **Authorize the known devices**: use **Add Authorized Devices**, or **Edit All** to set the status of every device at once.
- **Block an unknown device**: **Edit** it and choose **Unauthorized**; an alert is raised every time it connects.
- **Name a device**: give it an alias (one word) so it is easy to recognize.
- **See what a device did**: **Historical Flows** from the row menu.
- **Open the page from an alert**: the "Unexpected Device" alert links here, already filtered by that MAC address.

## Actions {#actions}

### Row Actions {#row-actions}

Each row has an **Edit** button and a menu (arrow next to it).

![Row actions menu](../../img/ui_guide/ui-device_exclusions-row-menu.png "Row actions menu")

| Item | What it does |
|---|---|
| **Edit** | Opens the [edit dialog](#edit-device). |
| **Historical Flows** | Opens the historical flows of that MAC address, from its first to its last seen time. Needs flows dumped to ClickHouse; otherwise the item is disabled. |
| **Delete** | Opens the [delete confirmation](#delete-device). |

### Add Authorized Devices {#add-authorized-devices}

The orange **Add Authorized Devices** button opens a dialog to authorize devices you know, even before ntopng sees them.

![Add Authorized Devices](../../img/ui_guide/ui-device_exclusions-add.png "Add Authorized Devices")

| Field | Meaning | Example |
|---|---|---|
| **Authorized Devices List** | MAC addresses, one per row (commas and spaces are accepted too). A wrong MAC is reported under the box and blocks **Add**. | `00:11:22:33:44:55` and `66:77:88:99:AA:BB` |
| **Trigger Alert on Disconnection** | Raise an alert when these devices disconnect. | off |

On **Add**, the devices appear in the table as **Authorized** and a "Devices added" message is shown. Devices already seen are set to authorized too. **Cancel** closes the dialog without changes.

### Edit Device {#edit-device}

![Edit a device](../../img/ui_guide/ui-device_exclusions-edit.png "Edit a device")

| Field | Meaning | Example |
|---|---|---|
| **Device Alias** | A name shown in the table, one word, no spaces or quotes. | `printer` |
| **Status** | **Authorized**: no alert when it connects. **Unauthorized**: an alert is raised when it connects. | Authorized |
| **Trigger Alert on Disconnection** | Raise an alert when the device disconnects. | off |

**Save** applies the changes and shows "Changes applied".

### Page Menu: Edit All and Delete Devices {#page-menu}

The **⋮** button next to **Add Authorized Devices** opens a menu.

![Page menu](../../img/ui_guide/ui-device_exclusions-page-menu.png "Page menu")

#### Edit All {#edit-all}

Sets the same **Status** and **Trigger Alert on Disconnection** on every device of the interface (no alias field).

![Edit All Devices](../../img/ui_guide/ui-device_exclusions-edit-all.png "Edit All Devices")

::: warning
**Save** changes all the devices, not only the ones in the current page or search.
:::

#### Delete Devices {#delete-all}

Asks "Do you really want to delete all configured excluded devices?". On **Delete** the whole list is emptied.

![Delete all devices](../../img/ui_guide/ui-device_exclusions-delete-all.png "Delete all devices")

::: warning
Deleted devices come back when ntopng sees them again, with the default status set in the Preferences. Use **Cancel** to keep them.
:::

### Delete Device {#delete-device}

From the row menu: confirms the deletion of one device. If it connects again it gets the status set in the Preferences for new devices.

![Delete a device](../../img/ui_guide/ui-device_exclusions-delete.png "Delete a device")

### Search {#search}

The **Search** box filters all the columns.

![Search](../../img/ui_guide/ui-device_exclusions-search.png "Search")

## Related Pages {#related-pages}
- [Preferences](/ui_guide/admin/preferences.md): default status of new devices.
- [Behavioural Checks Exclusion](/ui_guide/admin/alert_exclusions.md): other exclusions of alerts.
