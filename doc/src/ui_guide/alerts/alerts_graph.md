---
title: "Alerts Graph: Visualize Attack Paths and Compromised Hosts (NDR)"
description: "Graph of the hosts linked by flow alerts: spot attackers, victims, lateral movement, brute force, botnets and C2 traffic at a glance."
outline: [2, 3]
---

# Alerts Graph {#alerts-graph}

A graph of the hosts that generated or received flow alerts in a period, with the alerts between them. Instead of reading thousands of rows, you see who attacks whom: hubs, chains of alerts and isolated victims. Useful for spotting brute force, scans, botnets, command-and-control (C2) traffic and lateral movement.

| | |
|---|---|
| **Menu** | Alerts › Alerts Graph |
| **URL** | `/lua/pro/alerts_graph.lua` |
| **Available since** | ntopng 6.4 |
| **License** | Enterprise L and up |
| **Requirements** | Flows dump to ClickHouse enabled (`-F clickhouse`); a user allowed to see historical flows; not on pcap files or in the Light view |

::: info
Without the license or the permission, the page redirects to the home page. The alerts come from the flows stored in ClickHouse.
:::

![Alerts Graph](../../img/ui_guide/ui-alerts_graph.png "Alerts Graph of the last 30 minutes")

## What You See {#what-you-see}

- **Time range**: the last 30 minutes by default. Pick another range or set the dates, then press **Apply**; the round arrows button reloads the data.
- **Filters**: **Minimum severity**, **Alert type**, **Hosts** and **Focus on a host**, plus **Clear filters**.
- **Tiles**: number of **Alerts** and **Hosts** shown, the **Top alert generator** and the **Top alert receiver**. Click a host tile to focus on that host.
- **Graph**: each node is a host (a screen icon for a local host, a globe for a remote one). Arrows go from the client to the server of the alert; thick arrows mean more alerts, and the color is the highest severity between the two hosts. Move the mouse over an arrow to see its top alert types.
  The color of a host shows its role:

  | Color | Meaning |
  |---|---|
  | Red | Generates alerts (attacker) |
  | Blue | Receives alerts (victim) |
  | Purple | Generates and receives alerts (pivot, e.g. a compromised host moving sideways) |

- **Host panel** (right): details of the selected host, see [Host Panel](#host-panel).
- At most 150 hosts are drawn, the ones with most alerts. A note above the graph says when hosts are hidden: narrow the filters or focus on a host to see the others.

## What You Can Do With It {#what-you-can-do}

- **Find the noisiest attacker**: look at the **Top alert generator** tile, or choose **Attackers** in **Hosts**.
- **Follow a lateral movement**: purple hosts both receive and generate alerts. Select one to see where it received alerts from and where it sent them.
- **Investigate a host**: select it, then open its live flows, historical flows or historical alerts from the panel.
- **Focus on serious alerts**: set **Minimum severity** to **Error** or higher.

## Actions {#actions}

### Time Range {#time-range}

![Time range](../../img/ui_guide/ui-alerts_graph-time-range.png "Time range menu")

The menu offers the last 5 minutes up to the last week. You can also type the start and end date. The graph reloads when the range changes (after **Apply** for typed dates).

### Minimum Severity {#minimum-severity}

![Minimum severity](../../img/ui_guide/ui-alerts_graph-severity.png "Minimum severity menu")

Shows only alerts with the chosen severity or higher: **All severities**, **Debug**, **Info**, **Notice**, **Warning**, **Error**, **Critical**, **Emergency**.

### Alert Type {#alert-type}

![Alert type](../../img/ui_guide/ui-alerts_graph-alert-type.png "Alert type menu")

Shows one type of alert only. The list contains the types found in the selected period; type in the box to search it.

### Hosts {#hosts-filter}

![Attackers only](../../img/ui_guide/ui-alerts_graph-attackers.png "Hosts filter set to Attackers")

| Button | Shows |
|---|---|
| **All** | Every host |
| **Attackers** | Hosts that generate alerts, with the hosts they talk to |
| **Victims** | Hosts that only receive alerts, with their peers |
| **Both** | Hosts that generate and receive alerts, with their peers |

### Focus on a Host {#focus-on-a-host}

![Host list](../../img/ui_guide/ui-alerts_graph-focus-host.png "Focus on a host menu")

![Focus on a host](../../img/ui_guide/ui-alerts_graph-host-detail.png "Graph focused on one host, with its panel")

Choose a host from the list (busiest first, type to search). The graph shows only that host and its direct peers, and the host panel opens. The same happens by double clicking a node, clicking a host tile or clicking a peer in the panel. A button above the graph (**Focused on ...**) shows all hosts again.

### Clear Filters {#clear-filters}

Resets severity, alert type, hosts and focus. The time range is kept.

### Host Panel {#host-panel}

Click a node to select it (double click to focus). The panel shows:

- Role, local or remote host, country and AS.
- **Alerts generated**, **Alerts received**, **Total score** (risk level ntopng gives to the alerts), **First seen** and **Last seen**.
- **Alert types**: each type with its severity color, an arrow for generated or received, and the count.
- **Alerts generated towards** and **Alerts received from**: the top 8 peers with the alert count. Click a peer to focus on it.
- Buttons **Live flows** (current flows of the host), **Historical flows** and **Historical alerts**, opened on the same time range. They only navigate; nothing is changed.

The graph toolbar lets you go full screen and edit the layout; **Local host** and **Remote host** explain the icons.

## Related Pages {#related-pages}

- [Alerts Explorer](/ui_guide/alerts/alerts_list.md): the alerts as a table, with every filter.
- [Flow Alerts Analyser](/ui_guide/alerts/alerts_analysis.md): the same alerts as a bubble chart.
