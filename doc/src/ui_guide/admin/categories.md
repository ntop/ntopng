---
title: "Applications and Categories: Customize Traffic Classification (DPI)"
description: "Browse the applications and categories ntopng detects with deep packet inspection (DPI), and add your own host, domain and port rules."
outline: [2, 3]
filter_syntax: value
filters: ["version|IP Version|4=IPv4 Only;6=IPv6 Only", "network|Local Network|", "vlan|VLAN|", "traffic_type|Direction|one_way=One-Way Traffic;bidirectional=Bidirectional Traffic", "mode|Host Type|blacklisted=Blacklisted Hosts;broadcast_multicast=Broadcast or Multicast Hosts;local=Local Unicast;local_no_tx=Local Unicast No TX;local_no_tcp_tx=Local Unicast TCP/UDP No TX;remote=Remote Hosts;remote_no_tx=Remote No TX;remote_no_tcp_tx=Remote TCP/UDP No TX", "pool|Host Pools|", "deviceIP|Flow Exporter|", "ifIdx|Exporter Interface|", "country|Country|", "asn|AS|", "mac|MAC Address|", "location|Location|all=All;wan=WAN;lan=LAN;unknown=Unknown", "label|Tags|"]
---

# Applications and Categories {#categories}

This page lists every application (e.g. Netflix, DNS) that ntopng recognizes with deep packet inspection (DPI), and the categories (e.g. Streaming, VPN) the applications belong to. You can add your own rules, so that traffic to your hosts, domains or ports is classified the way you want. It answers "how does ntopng name this traffic, and how can I change it?".

| | |
|---|---|
| **Menu** | Settings › Applications and Categories |
| **URL** | `/lua/admin/edit_categories.lua` |
| **Available since** | ntopng 3.8 |
| **License** | Community |
| **Requirements** | Administrator user; adding or editing applications also needs ntopng started with a custom protocols file (`-p` option) |

::: info
The **Add Application** button and the **Edit** and **Delete** application actions work only when ntopng is started with the `-p` option (a protocols file in the configuration). Without it the page is read-only for applications, as on the test instance used for the screenshots. Categories can always be edited.
:::

![Applications and Categories](../../img/ui_guide/ui-categories.png "Applications and Categories")

## What You See {#what-you-see}

A short introduction, then a table with two views selected by the buttons above it: **Apps** and **Categories**. In both views you can search, choose how many rows to show per page, show or hide columns, refresh, and download the list with the download button.

### Apps {#tab-apps}

| Column | Meaning |
|---|---|
| **Actions** | Menu with **Edit** and **Delete** (see [Actions](#actions)) |
| **Application** | Name of the application |
| **Category** | Category the application belongs to |
| **Custom Rules** | Your own rules (hosts, IPs, ports) that make traffic match this application |

The download button saves the list of applications as a file.

### Categories {#tab-categories}

![Categories view](../../img/ui_guide/ui-categories-categories.png "Categories view")

| Column | Meaning |
|---|---|
| **Actions** | Edit button (see [Edit Custom Rules](#edit-category)) |
| **Category** | Name of the category |
| **Num Applications** | How many applications belong to the category |
| **Custom Rules** | How many custom rules (hosts or networks) you added to the category |

The download button saves the list of categories as a file. The **Add Category** button appears above the table.

## What You Can Do With It {#what-you-can-do}
- Find the category of an application: search its name in **Apps**. E.g. search "Zoom" to see it is a Video application.
- Classify your own servers: add their domain names or networks to a category. E.g. put `intranet.example.org` in a category of your choice.
- Check what a category contains: sort **Categories** by **Num Applications**.
- Export the lists to share them or keep a copy.

## Actions {#actions}

### Row Actions menu (Apps) {#row-actions}

![Row Actions menu](../../img/ui_guide/ui-categories-actions.png "Row Actions menu of an application")

The menu of each application has **Edit** and **Delete**. **Edit** is greyed out when ntopng was not started with the `-p` option.

### Add Application and Edit Application {#add-application}

The **Add Application** button (top right, a plus icon) and **Edit** open a dialog; they are available only with the `-p` option, so they were not shot on the test instance.

| Field | Meaning | Example |
|---|---|---|
| **Application Name** | Name of the new application (letters, digits, `_` and `-`); shown only when adding | `MyIntranet` |
| **Category** | Category of the application; shown only when editing | `Web` |
| **Category Custom Rule** | One rule per line: `ip:`, `ip:ip:port`, `ipv6:`, `tcp:`/`udp:` port or port range, `host:` domain (matched as substring) | `host:example.org`, `tcp:8080-8090`, `ip:10.1.1.5` |

The **Add** or **Apply** button is enabled only when the name and every rule are valid. On save ntopng reloads in a few seconds and the application appears in the table.

### Delete Application {#delete-application}

![Delete Application](../../img/ui_guide/ui-categories-delete-application.png "Delete Application confirmation")

Asks for confirmation. Only applications you added are meant to be deleted.

::: warning
Deleting an application can affect the historical data of the other custom applications. Always read the confirmation text before deleting.
:::

### Add Category (Add Host Rule) {#add-category}

![Add Host Rule](../../img/ui_guide/ui-categories-add-category.png "Add Host Rule dialog")

The **Add Category** button (Categories view) opens **Add Host Rule**.

| Field | Meaning | Example |
|---|---|---|
| **Category** | Existing category that receives the rule | `AdultContent` |
| **Category Name** | Optional name (alias) shown for the category | `Intranet` |
| **Custom Rules** | One rule per line: domain names or IPv4 addresses/CIDR networks | `intranet.example.org`, `10.20.0.0/16` |

**Save** applies the rules (duplicates are removed) and the table is refreshed; **Cancel** closes the dialog.

### Edit Custom Rules {#edit-category}

![Edit Custom Rules](../../img/ui_guide/ui-categories-edit-category.png "Edit Custom Rules dialog")

The edit button of a category row opens the same form for that category, with the category name read-only, its alias and its current rules. Change the lines and press **Save**.

### Download {#download}

The download buttons save the applications or the categories list at once, without a dialog.

## Set Up the Protocols File {#protos-file}

Custom applications live in an nDPI protocols file (format and examples in the
[nDPI example](https://github.com/ntop/nDPI/blob/dev/example/protos.txt)), e.g.:

```text
# host:"<value>",host:"<value>",.....@<subproto>
host:"googlesyndacation.com"@Google
tcp:8080@HTTP
```

To edit it from this page, the file must be writable by ntopng: start ntopng with
`--ndpi-protocols=/var/lib/ntopng/protos.txt` (move an existing file there and run
`sudo chown ntopng:ntopng /var/lib/ntopng/protos.txt`). New applications and rule changes apply after a
restart of ntopng; to delete an application, clear all its rules, save and restart.

## Related Pages {#related-pages}
- [Category Lists](/ui_guide/admin/category_lists.md): external lists of hosts and domains that also fill categories
