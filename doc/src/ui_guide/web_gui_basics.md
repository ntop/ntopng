---
title: "Using the ntopng Web GUI: Login, Header Bar, Menu and Search"
description: "First steps in the ntopng web interface: default login, password change, header bar badges, sidebar menu and the global search of pages, hosts and preferences."
outline: [2, 3]
---

# Using the Web GUI {#web-gui-basics}

## Login {#login}

The GUI answers on port 3000 of the ntopng host, `http://<ntopng IP>:3000/` (another port can be set at
startup, see [Command Line Options](/cli_options/cli_options.md)). The default user is `admin`, password
`admin`. At the first login a page asks for a new password (5 to 128 characters, not `admin`) and the
language of the interface; until it is changed every page leads back there. A URL opened without being
logged in goes to the login page, then to the URL requested. Other users and login methods:
[Manage Users](/ui_guide/admin/manage_users.md), [User Authentication](/authentication.md).

## Header Bar {#header-bar}

From left to right: the selected [interface](/basic_concepts/interfaces.md) (click to change it), its live
throughput, the status badges, **Search**, the notifications bell (news from the ntop blog) and the user
menu (logout).

The badges count, when not zero: the [engaged alerts](/basic_concepts/alerts.md), the flows with warning
and error alerts, the active local and remote hosts, the devices and the flows. Click a badge to open its page.
A **red** hosts or flows badge means the hash tables are full and some data can be lost: see
[Operating ntopng on Large Networks](/operating_ntopng_on_large_networks.md).
A yellow triangle means degraded performance: see [Troubleshooting with the Internals](/performances/internals.md#degraded-performance).

The menu on the left changes with the selected interface: the [System interface](/basic_concepts/system_interface.md)
has its own entries (Health, Pollers...). A page that is not available (missing license, preference or data)
is greyed out with a lock whose tooltip says why.

## Search {#search}

**Search** (or <kbd>Ctrl+F</kbd> on any page) opens the search box. Results are grouped:

- **Menu pages**, by menu section (all of them while the box is empty).
- **Preferences** that can be switched on or off (up to 8): clicking one, or <kbd>Enter</kbd>, switches it at
  once. Locked ones (license, command line, a parent preference off) show why. Listed only to users allowed
  to change them.
- **Hosts, MACs, networks & more**: hosts by IP or name, MAC addresses, local networks, Autonomous Systems,
  SNMP devices and interfaces, assets. The icons on the right open the alerts and, with ClickHouse, the
  historical flows of the host; when nothing matches, a shortcut searches the historical flows.

Arrows move through the results, <kbd>Enter</kbd> opens one, <kbd>Esc</kbd> closes the box.

### Search Preferences {#search-preferences}

The slider icon next to the search field (also Settings › Preferences › User Interface) chooses what is
searched; a change is saved at once:

| Preference | Default | Note |
|---|---|---|
| **Search In All Interfaces** | Off | Hosts of every interface, not only the selected one; always on in the Overview ([Light View](/advanced_features/lightview/index.md)). |
| **Search Hosts**, **Search Networks**, **Search Autonomous Systems** | On | |
| **Search SNMP** | On | Enterprise M. |
| **Search Historical Flows** | On | Needs ClickHouse. |
| **Search Assets** | Off | Enterprise M; queries the assets database at every search. |
| **Search Preferences** | On | Lists the preferences in the results. |

## Charts {#charts}

The **Historical Data** tab of interfaces, hosts, networks and the other entities works the same way
everywhere: time range, comparison with the past, average and 95th percentile, **Manage Timeseries** and the
actions menu (permanent link, pcap download with traffic recording, [snapshots](/advanced_features/snapshots.md)).
See [Historical Data](/ui_guide/health/system_status.md#tab-historical).
