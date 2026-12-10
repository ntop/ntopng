---
title: "Allowed Applications: Per-Device-Type Application Policy for Anomaly Detection"
description: "Choose which applications each device type may use as client or server; ntopng raises an alert for the others. Network monitoring and threat detection."
outline: [2, 3]
---

# Allowed Applications {#device-protocols}

This page lists every application (protocol) that ntopng recognizes with deep packet inspection (DPI) and lets you decide, for each type of device (printer, phone, IoT...), whether the application is expected or must raise an alert. It answers "what is a printer allowed to talk?".

| | |
|---|---|
| **Menu** | Settings › Allowed Applications |
| **URL** | `/lua/admin/edit_device_protocols.lua` |
| **Available since** | ntopng 3.8 |
| **License** | Community |
| **Requirements** | Administrator user. Not shown in the infrastructure view or when ASN mode is enabled. |

::: info
The policy only takes effect when the flow check **Device Application Not Allowed** is enabled in the Checks configuration page. Without it the choices are stored but no alert is generated.
:::

![Allowed Applications](../../img/ui_guide/ui-device_protocols.png "Allowed Applications")

## What You See {#what-you-see}

A short intro, a row of filters, a table of applications and two buttons below it.

| Column | Meaning |
|---|---|
| **Application** | Application name (e.g. SSH, AccuWeather). Click the header to sort. |
| **Category** | Group the application belongs to (e.g. Web, VPN, Streaming). Click the header to sort. |
| **Device As Client** | Policy when a device of the selected type opens the connection, i.e. uses the application. |
| **Device As Server** | Policy when a device of the selected type receives the connection, i.e. offers the application. |

Each policy cell has two radio buttons:

* the warning triangle (**Trigger Alert**): an alert is generated when the device uses the application in that direction;
* the check mark (**Acceptable**): the application is allowed, no alert. This is the default for all applications.

The table shows 10 rows per page; the page size, column and refresh buttons are at its top right. The **Notes** box below repeats what the page does.

## What You Can Do With It {#what-you-can-do}

- Restrict a device type: pick the type, search the application and select **Trigger Alert**, e.g. mark SSH as client on **Printer**, then click **Save Settings**.
- Review what is already restricted: set **Filter Policies** to **Trigger Alert**.
- Go back to the factory settings of one type with **Reset To Defaults**.

## Filters {#filters}

### Device Type {#device-type}
The list of device types: Computer, IoT, Laptop, Multimedia, NAS, Networking, Phone, Printer, Tablet, TV, Unknown, Video, Wireless Network. Policies are kept separately for each type; changing the type reloads the table and clears the other filters. The type can also be preselected from other pages with a link. Unsaved changes are lost when you change the type.

![Device Type Tablet](../../img/ui_guide/ui-device_protocols-device-type.png "Policies of the Tablet device type")

### Search Applications {#search-applications}
Type at least 2 characters: the table keeps only the matching applications and a suggestion list appears; pick a suggestion to fill the box. Click the **x** to clear.

![Search](../../img/ui_guide/ui-device_protocols-search.png "Search for ssh")

### Category {#category}
Keeps only the applications of one category. The list is built from the rows of the selected device type; **All** removes the filter.

![Category](../../img/ui_guide/ui-device_protocols-category.png "Category filter")

### Filter Policies {#filter-policies}
Keeps only the applications with a given policy: **All**, **Trigger Alert** or **Acceptable**.

![Filter Policies](../../img/ui_guide/ui-device_protocols-policy-filter.png "Policy filter")

## Actions {#actions}

### Change a Policy {#change-policy}
Click the triangle or the check mark of a row, in the **Device As Client** or **Device As Server** column. Nothing is stored yet: the change is only pending and **Save Settings** becomes active. You can change many rows, also across filters and pages of the same device type, before saving.

### Save Settings {#save-settings}
Stores the policies of the selected device type and shows a **Saved** message (or an error message). The button is disabled until you change a policy. ntopng applies the new policies to the following traffic.

### Reset To Defaults {#reset-to-defaults}
Opens a confirmation dialog: *Do you really want to reset the device type "&lt;type&gt;" policies to the defaults?* **Cancel** closes it; the confirm button (labelled **Delete**) restores the default policy of every application of that device type at once and reloads the table.

![Reset To Defaults](../../img/ui_guide/ui-device_protocols-reset.png "Reset confirmation")

::: warning
The reset acts at once and replaces all the policies of the selected device type, including the ones you saved before.
:::

## Related Pages {#related-pages}
- [Categories](/ui_guide/admin/categories.md): the application categories used by the Category column.
