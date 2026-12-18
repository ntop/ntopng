---
title: "Category Lists: Threat Intelligence Blacklists for Threat Detection"
description: "Enable, update and chart the blacklists (malware, mining, advertising) ntopng uses for threat detection and traffic categorization."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "charts|Historical Data"]
filter_syntax: value
filters: ["enabled_status|Status|enabled=Enabled;disabled=Disabled;all=All", "category|Category|"]
---

# Category Lists {#category-lists}

Category lists (also called blacklists or threat intelligence feeds) are lists of malicious or unwanted hosts and domains. ntopng checks the traffic against the enabled lists to categorize it and to raise alerts. This page answers "which lists are active, how fresh are they and how often do they match?".

| | |
|---|---|
| **Menu** | Settings › Category Lists |
| **URL** | `/lua/admin/blacklists.lua?enabled_status=enabled` |
| **Available since** | ntopng 6.2 |
| **License** | Community |
| **Requirements** | Administrator user |

![Category Lists](../../img/ui_guide/ui-category_lists.png "Category Lists")

The page title on screen is **Threat Intelligence**. It has two tabs: **Overview** and **Historical Data**.

## What You See {#what-you-see}

A table with one row per list. By default only enabled lists are shown (**Status: Enabled**).

| Column | Meaning |
|---|---|
| **Actions** | Row menu: **Chart**, **Edit** and **Refresh**. |
| **Name** | Name of the list. |
| **Status** | **Enabled** (green) or **Disabled**; **Error** if the last download failed. |
| **Category** | What the hosts of the list are: e.g. **Malware**, **Advertisement**, **Mining**. |
| **Update Frequency** | How often ntopng downloads the list again: **Daily**, **Hourly** or **Manual**. |
| **Last Update** | Time of the last download (empty if never updated). |
| **Entries** | Number of addresses and domains in the list. |
| **Hits** | How many times traffic matched the list. Empty when there were none. The table is sorted by Hits, highest first. |

Table tools, above the table on the right:

- **Rows per page** selector.
- **Reset Columns Size** button: restores the default column widths.
- **Refresh** button: reloads the table.
- **Visible Columns** menu: shows or hides each column.

![Visible Columns menu](../../img/ui_guide/ui-category_lists-visible-columns.png "Visible Columns menu")

## What You Can Do With It {#what-you-can-do}

- **See the lists that are not active**: set the Status filter to **Disabled** or **All**.
- **Find the lists of one kind**: set the Category filter, e.g. **Mining**.
- **Find the lists that really match your traffic**: look at **Hits**, e.g. a list with many entries and no hits can be disabled.
- **Check a list is up to date**: look at **Last Update**; use **Refresh** if it is old.

### Status filter {#status-filter}

Choose **Enabled**, **Disabled** or **All**.

![Status filter](../../img/ui_guide/ui-category_lists-status-filter.png "Status filter")

### Category filter {#category-filter}

Choose **All**, **Malware**, **Advertisement** or **Mining**.

![Category filter](../../img/ui_guide/ui-category_lists-category-filter.png "Category filter")

## Actions {#actions}

The row menu (the button in the **Actions** column) has three items.

![Row Actions menu](../../img/ui_guide/ui-category_lists-actions.png "Row Actions menu")

### Chart {#chart}

Opens the **Historical Data** tab with the hits of that list over time. It is greyed out, with a tooltip, when the list is disabled or has no hits yet.

### Edit {#edit}

Opens the **Edit Category List** dialog.

![Edit Category List dialog](../../img/ui_guide/ui-category_lists-edit.png "Edit Category List dialog")

| Field | Meaning | Example |
|---|---|---|
| **Name** | Name of the list. Read-only. | NetAPI Compromised Domains |
| **URL** | Where ntopng downloads the list from. Must be a valid URL. | `https://www.example.com/lists/bad-domains.txt` |
| **Enabled** | Switch: the list is used only when on. | on |
| **Category** | Category given to the matching traffic. Read-only. | Malware |
| **Update Frequency** | **Daily**, **Hourly** or **Manual** (only the **Refresh** action updates it). | Daily |

Buttons:

- **Edit Category List**: saves the changes (disabled while the URL is not valid). The table is reloaded after a moment and a toast confirms the result.
- **Reset Category List**: puts the default URL of the list back.
- **Cancel** or the **X**: closes the dialog without saving.

### Refresh {#refresh}

Downloads the list again now, without opening a dialog. It works only on enabled lists or on lists in error; otherwise it is greyed out with a tooltip. Not clicked while documenting, to avoid load on the instance.

::: warning
Enabling a very large list, or a short update frequency on many lists, makes ntopng download and load many entries: memory use and update time grow with the total number of entries.
:::

## Historical Data Tab {#tab-charts}

Time series of the **Top Blacklist Hits** of the system, with the usual time range selector, **Separate**/**Combined** chart mode, **Manage Timeseries** button and a table of Average, 95th Percentile, Max, Min and Total. It shows "No Data Found" until some list has hits and timeseries are stored.

![Historical Data tab](../../img/ui_guide/ui-category_lists-historical.png "Historical Data tab")

## Lists from Files {#custom-list-files}

Besides the lists added here, ntopng loads list definitions from files: the built-in ones are in
`/usr/share/ntopng/httpdocs/misc/lists/builtin`, your own go in `/usr/share/ntopng/httpdocs/misc/lists/custom`.
One JSON per file, e.g.:

```json
{"name":"NoCoin Filter List","format":"hosts","enabled":true,"update_interval":86400,
 "url":"https://raw.githubusercontent.com/hoshsadiq/adblock-nocoin-list/master/hosts.txt","category":"mining"}
```

`format` is `ip` (one IPv4 address per line) or `hosts` (one host name per line); see the built-in files for
the other formats. The `sha1` format (abuse.ch SSLBL list) holds the fingerprints of malicious TLS certificates,
not hosts: they raise the *Malicious SHA1 TLS Cert.* alert. The lists are downloaded at startup and then every `update_interval` seconds.

## Related Pages {#related-pages}
- [Preferences](/ui_guide/admin/preferences.md): other detection and alerting settings.
