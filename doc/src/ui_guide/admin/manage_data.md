---
title: "Manage Data: Export Host Data and Purge Stored Network Monitoring Data"
description: "Export hosts as JSON, purge the stored data of a host or an interface, or wipe all historical data of ntopng and ClickHouse to free disk space."
outline: [2, 3]
---

# Manage Data {#manage-data}

Export the hosts ntopng sees as a JSON file, or delete the data ntopng has stored (traffic counters, timeseries, flows, alerts) for one host, for the whole interface or for everything. It answers "how do I get host data out of ntopng, or free disk space and start again from a clean state?".

| | |
|---|---|
| **Menu** | Settings › System › Manage Data |
| **URL** | `/lua/manage_data.lua` |
| **Available since** | ntopng 3.4 (the **Purge All Data** tab: ntopng 7.0) |
| **License** | Community |
| **Requirements** | Administrator user |

::: warning
The **Purge Host Data** and **Purge All Data** tabs delete stored data and it cannot be undone. Deletions of interface data and of all data run at the next restart of ntopng.
:::

![Manage Data](../../img/ui_guide/ui-manage_data.png "Manage Data, Export Host Data tab")

## What You See {#what-you-see}

The page works on the interface selected at the top and has three tabs: **Export Host Data**, **Purge Host Data** and **Purge All Data** (this last one is hidden on nEdge). Each tab has its fields, its button below them and a **Notes** box with the limits of the action. Nothing is shown in a table: every action is a form.

## What You Can Do With It {#what-you-can-do}

- **Download the hosts of the interface**: **Export Host Data**, choose **All**, **Local** or **Remote**, then **Export JSON Data**.
- **Download one host**: choose **Single**, type its IP or MAC address, **Export JSON Data**.
- **Forget a host**: **Purge Host Data**, type its address, **Purge Host Data**.
- **Free disk space or restart from zero**: **Purge All Data**, select what to wipe, **Purge Selected Data**, then restart ntopng.

## Export Host Data Tab {#tab-export}

Downloads the active hosts of the selected interface as a JSON file (the data of each host, e.g. traffic, flows and alerts counters).

| Field | Meaning | Example |
|---|---|---|
| **Select Export Type** | **All**: every host. **Local**: only the hosts of your own networks. **Remote**: only the hosts outside your networks. **Single**: one host, chosen below. | **Local** |
| **Specify Host IP or MAC Address or /24** | The host to export. Only enabled with **Single**. While you type, ntopng suggests the matching active hosts: click one to fill the field. | `192.168.1.10` |
| **Specify VLAN Host** | VLAN (virtual LAN) of the host, from 1 to 65535. Only enabled with **Single**. Filled by the suggestion when the host has a VLAN. | `10` |

![Export a single host](../../img/ui_guide/ui-manage_data-export-single.png "Single selected: the host and VLAN fields are enabled")

![Single host filled](../../img/ui_guide/ui-manage_data-export-single-filled.png "A host typed in the Single export")

### Export JSON Data {#export-json-data}

Starts the download of the JSON file at once, with no confirmation. Only active hosts are returned, up to 32,768 hosts: use **Local**, **Remote** or **Single** to stay under the limit.

## Purge Host Data Tab {#tab-purge-host}

Deletes the stored data of one host, or of the whole interface.

![Purge Host Data](../../img/ui_guide/ui-manage_data-purge-host.png "Purge Host Data tab")

| Field | Meaning | Example |
|---|---|---|
| **Specify Host IP or MAC Address or /24** | The host to purge. Suggestions of active hosts appear while you type. Required. | `192.168.1.10` |
| **VLAN** | VLAN of the host, from 1 to 65535. Leave empty for a host without VLAN. | `10` |

![Host typed](../../img/ui_guide/ui-manage_data-purge-host-filled.png "A host typed in the Purge Host Data form")

The **Notes** say that all the persistent data is deleted (traffic counters, timeseries, flows, alerts and Redis caches). They also say that the **System** interface data (CPU, InfluxDB, SNMP...) is part of the interface data. When flows are stored with nIndex, historical flows are not deleted.

### Purge Host Data {#purge-host-data}

Click it with an empty address and the field turns red with "Please insert a valid IP or MAC Address".

![Address required](../../img/ui_guide/ui-manage_data-purge-host-error.png "Error when the address is empty")

With an address, a confirmation dialog asks "Are you sure you want to delete all persistent data for the host?" (the address, with the VLAN as `@vlan`). **Cancel** closes it; **Delete** removes the data at once and a toast confirms or reports the failure.

![Purge Host Data dialog](../../img/ui_guide/ui-manage_data-purge-host-dialog.png "Confirmation to purge a host")

### Delete Interface Data {#delete-interface-data}

Deletes all the persistent data of the selected interface. The dialog asks for confirmation; after **Delete** the data is marked for deletion and removed when ntopng restarts (a toast reminds you). The button is hidden once a request is pending, and on nEdge.

![Delete Interface Data dialog](../../img/ui_guide/ui-manage_data-purge-interface-dialog.png "Confirmation to delete the interface data")

## Purge All Data Tab {#tab-purge-all}

Since 7.0. Removes the historical data of every interface so that ntopng starts again from a clean state. Configuration and user settings are not affected.

![Purge All Data](../../img/ui_guide/ui-manage_data-purge-all.png "Purge All Data tab")

| Option | Meaning |
|---|---|
| **Data Directory** | Deletes all the data stored on disk for every interface, including RRD timeseries. |
| **ClickHouse Database** | Deletes all the historical flows, alerts and reports in ClickHouse. Shown only when ClickHouse is enabled (`-F clickhouse`). |

When a purge is already requested, its option is disabled and a clock line says it will run at the next restart.

![Data Directory selected](../../img/ui_guide/ui-manage_data-purge-all-selected.png "An option selected")

### Purge Selected Data {#purge-selected-data}

Enabled only when at least one option is selected. It opens a dialog that names what will be purged and warns that it cannot be undone. **Cancel** closes it; **Purge Selected Data** marks the data for deletion, and it is removed when ntopng restarts.

![Purge All Data dialog](../../img/ui_guide/ui-manage_data-purge-all-dialog.png "Confirmation to purge the selected data")

## Related Pages {#related-pages}

- [Preferences](/ui_guide/admin/preferences.md): data retention and timeseries settings, to keep less data automatically.
- [Hosts](/ui_guide/if_stats/hosts.md): the live list of the hosts you can export.
