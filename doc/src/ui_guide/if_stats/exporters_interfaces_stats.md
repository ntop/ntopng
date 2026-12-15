---
title: "Exporters/Interfaces Stats: Traffic of Every NetFlow/IPFIX/sFlow Exporter Interface"
description: "Traffic of each interface of your NetFlow, IPFIX and sFlow exporters (routers, firewalls) with its SNMP role: a flow collector view for bandwidth monitoring."
outline: [2, 3]
---

# Exporters/Interfaces Stats {#exporters-interfaces-stats}

The interfaces of the routers, switches and firewalls (flow exporters) that send NetFlow, IPFIX or
sFlow to ntopng, with the traffic seen on each one. It answers "which link of which device carries
the traffic?".

| | |
|---|---|
| **Menu** | Network › Exporters/Interfaces Stats (under Flow Exp.) |
| **URL** | `/lua/pro/exporters_interfaces_stats.lua` |
| **Available since** | ntopng 6.6 |
| **License** | Pro and up (the top interfaces chart needs Enterprise) |
| **Requirements** | A flow collector interface receiving flows from nProbe; not shown on the System interface |

::: info
The **Top Active Interfaces** chart above the table appears only with an Enterprise license and
when the flow exporters timeseries are enabled in **Settings › Preferences › Timeseries**. The
same preference enables the **Timeseries** row action.
:::

![Exporters/Interfaces Stats](../../img/ui_guide/ui-exporters_interfaces_stats.png "Exporters/Interfaces Stats (no exporter has sent flows yet, so the table is empty)")

## What You See {#what-you-see}

A short intro line, the optional chart, and a table with one row per exporter interface. With no
flows from an exporter yet, the table says that interfaces appear when nProbe sends flows.

**Top Active Interfaces** (Enterprise only)
: The traffic over the last day of the busiest interfaces, one line per interface. It follows the
  filters of the table.

Table columns:

Actions
: Buttons that open the interface pages (see [Actions](#actions)).

Flow Exporter
: The exporter name, or its IP address if it has no name. Click it to show only this exporter. The
  small expand icon next to it opens the exporter details page.

Interface Name
: The interface name reported by the exporter (or its number if unnamed). The expand icon opens
  the interface overview.

Role
: What the interface is used for (Customer, Internal LAN, Internet Connectivity, IX, Peering,
  Transit), as set on the SNMP interface. Click it to filter by that role. Interfaces with role
  "Other" or no role show an empty cell.

Bytes Sent, Bytes Rcvd, Total Bytes
: Traffic of the interface since ntopng started. The table is sorted by **Total Bytes**,
  highest first.

## What You Can Do With It {#what-you-can-do}

- **Find the busiest links**: keep the default sort by **Total Bytes**, e.g. the uplink of a
  branch router comes first.
- **Look at one device**: click its name in **Flow Exporter**; a **Device IP** filter tag appears
  and the chart and table follow it. Remove the tag to see all exporters again.
- **Look at one kind of link**: choose a role in the filter, e.g. **Peering**, or click a role in
  the table.
- **Find an interface**: type part of an exporter, interface or role name in **Search**.
- **Go deeper**: use the row buttons for the flows, hosts and charts of an interface.

## Actions {#actions}

### Role filter {#role-filter}

![Role filter](../../img/ui_guide/ui-exporters_interfaces_stats-role-filter.png "The Role filter menu")

The **Role** menu above the table lists **All Roles** and the SNMP roles. The table and the chart
show only the interfaces with the chosen role. It has a search box for long lists.

### Table tools {#table-tools}

![Visible Columns](../../img/ui_guide/ui-exporters_interfaces_stats-columns.png "Choosing the visible columns")

On the right of the filter: the number of rows per page, a refresh button, and **Visible Columns**
to hide or show each column (the choice is kept in your browser). **Search** filters the rows by
exporter, interface name and role.

### Row buttons {#row-buttons}

Each row has four buttons in the **Actions** column (no dialog opens, each one goes to another page).
They need at least one exporter interface in the table, so they are not shown in the screenshot.

| Button | What it does |
|---|---|
| **Interface Overview** | Opens the [Exporter Interface Overview](/ui_guide/details/exporter_interface_overview.md) of this interface (traffic by AS, charts, settings). |
| **Active Flows** | Opens the [Flows](/ui_guide/flows/active_flows.md) page showing only the flows seen on this interface. |
| **Active Hosts** | Opens the flows page grouped by host, for this interface. |
| **Timeseries** | Opens the **Historical Data** tab of the interface. Disabled, with a hint, until the flow exporters timeseries are enabled in the preferences. |

The interface page has the tabs **Overview**, **Historical Data** and, for administrators,
**Settings** (for example the role of the interface), plus a link to its flows.

## Related Pages {#related-pages}

- [nProbe](/ui_guide/if_stats/nprobe.md): the probes that send the flows, with their exporters and interfaces
- [sFlow Exporters](/ui_guide/if_stats/sflow_exporters.md): the sFlow counter devices
- [Exporter Interface Overview](/ui_guide/details/exporter_interface_overview.md): the page of one exporter interface
- [Observation Points](/ui_guide/if_stats/observation_points.md): flows grouped by observation point
