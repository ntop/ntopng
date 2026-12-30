---
title: "Manage Configurations: Backup, Restore and Factory Reset for Network Monitoring"
description: "Back up, restore or factory-reset the whole ntopng configuration or single parts of it, and download the nightly backups, for network monitoring."
outline: [2, 3]
tab_param: page
tabs: ["manage_configurations|Configurations", "manage_configurations_backup|Nightly Backups"]
---

# Manage Configurations {#manage-configurations}

This page saves and restores the ntopng settings. You can back up everything or one part (for example only the Behavioural Checks), restore it on another system, go back to factory defaults, and download the automatic nightly backups. It answers "how do I save my configuration or move it to a new installation?".

| | |
|---|---|
| **Menu** | Settings › Manage Configurations |
| **URL** | `/lua/admin/manage_configurations.lua` |
| **Available since** | ntopng 4.2 (Nightly Backups tab: ntopng 6.0) |
| **License** | Community; some items need Pro or Enterprise L |
| **Requirements** | Administrator user; the menu entry is hidden when the dump cache is not available |

![Manage Configurations](../../img/ui_guide/ui-manage_configurations.png "Manage Configurations")

## What You See {#what-you-see}

The page has two tabs: **Configurations** (the default) and **Nightly Backups**.

## Configurations Tab {#tab-configurations}

A list of what you can save, with one choice selected at a time. The buttons below act on the selected choice.

| Choice | What it covers | When it appears |
|---|---|---|
| **Entire ntopng configuration** | Users, preferences and every configuration below. | Always |
| **SNMP (Devices Only)** | The list of SNMP devices. | Pro license |
| **SNMP (Devices & Data)** | SNMP devices and their data. | Pro license |
| **Active Monitoring and Active Scan** | Active monitoring measurements and scans. | Always |
| **Behavioural Checks** | The configuration of the checks. | Always |
| **Endpoints and Recipients** | Where alerts are sent: connections, recipients and policies, including the [Notifications tab](/ui_guide/alerts/wazuh_alerts.md#tab-notifications) of Wazuh Alerts. | Always |
| **Pools** | Host and other pools. | Always |
| **Infrastructure Instances** | The monitored ntopng instances. | Enterprise L |
| **Sites** | The sites. | Pro license |

Below the buttons, the **Notes** box reminds you to restart ntopng after restoring the entire configuration, to import on a clean installation (or after a Factory Reset), that SNMP import and export are also available in the SNMP page, and the CSV format for pools.

::: tip
Opening the page with `?item=` followed by a choice name preselects that choice.
:::

## Actions {#actions}

The three buttons work on the selected choice. With **Entire ntopng configuration** their names are **Restore**, **Backup** and **Factory Reset**; with any other choice they are **Import**, **Export** and **Factory Reset**.

### Restore / Import {#import}

![Restore dialog](../../img/ui_guide/ui-manage_configurations-restore.png "Restore dialog (entire configuration)")

![Import dialog](../../img/ui_guide/ui-manage_configurations-import.png "Import dialog (Behavioural Checks)")

Opens a dialog named after the selected choice.

| Field | Meaning | Example |
|---|---|---|
| **Choose File** | The file to load: JSON, or CSV for pools. | `checks-config.json` |

The **Restore** (or **Import**) button of the dialog is enabled once a file is chosen. A progress bar shows the upload. On success a green message appears and the dialog closes; on an invalid file an error message appears. **Cancel** closes the dialog without changes.

::: warning
Restoring replaces the current settings, and pools with the same name are replaced. After restoring the entire configuration, restart ntopng to make it effective.
:::

### Backup / Export {#export}

Downloads the selected configuration as a file, at once, with no dialog. Use **Backup** (entire configuration) before an upgrade or a risky change, and **Export** to copy one part to another ntopng.

### Factory Reset {#factory-reset}

![Factory Reset dialog](../../img/ui_guide/ui-manage_configurations-reset.png "Factory Reset dialog")

Opens a confirmation dialog "Reset ... Configuration" with the warning that all custom changes will be lost. **Factory Reset** in the dialog confirms and **Cancel** closes it.

::: warning
The reset cannot be undone. Make a **Backup** first.
:::

## Nightly Backups Tab {#tab-nightly-backups}

Since 6.0.

![Nightly Backups](../../img/ui_guide/ui-manage_configurations-backups.png "Nightly Backups")

ntopng saves its configuration every night. This tab lists the saved backups, newest first, with the search box and the usual table controls (rows per page, columns, refresh).

| Column | Meaning |
|---|---|
| **Actions** | The download button saves that backup to your computer. |
| **Backup Date** | When the backup was made. Click to sort. |
| **Version** | The ntopng version that made it. Click to sort. |

If there are no backups yet, the table says "No configuration backups yet".

## Import Pool Members from CSV {#pool-csv}

Select **Pools**, then **Import** with a `.csv` file (also reached from **Import Hosts** of the
[Host Pool Members](/ui_guide/details/host_pool_members.md) page). One member per line,
`<ip_or_mac><separator><pool_name>`, separated by space, comma or semicolon:

```text
# Office hosts
192.168.1.10/32   OfficePool
192.168.1.0/24    OfficePool
# Guest devices
192.168.2.0/24;GuestPool
AA:BB:CC:DD:EE:FF,GuestPool
# VLAN-tagged host (VLAN 10)
10.0.0.5/32@10 ServerPool
```

IP addresses are in CIDR notation with an optional `@vlan` (no VLAN means VLAN 0); MAC addresses are in
colon-separated hex. Empty lines and lines starting with `#` are ignored. The import **adds** members: an
existing pool with the same name gets the new members, a missing pool is created, nothing is removed.

## Import and Export with the REST API {#rest-api}

```bash
# export the whole configuration
curl -u admin:password "http://ntopng:3000/lua/rest/v2/export/all/config.lua?download=1" > all_config.json
# import it (restart ntopng afterwards)
curl -u admin:password --data-urlencode "JSON=$(cat all_config.json)" "http://ntopng:3000/lua/rest/v2/import/all/config.lua"
```

A successful import answers `{"rc":0,"rc_str":"OK",...}`.

## Related Pages {#related-pages}
- [Manage Users](/ui_guide/admin/manage_users.md): the users included in the entire configuration.
- [Preferences](/ui_guide/admin/preferences.md): the preferences included in the entire configuration.
