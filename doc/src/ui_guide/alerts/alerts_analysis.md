---
title: "Flow Alerts Analyser: Find the Riskiest Hosts and Alert Types"
description: "Bubble chart of flow alerts by client, server or alert type, sized by score: threat detection and anomaly triage to find what matters first."
outline: [2, 3]
---

# Flow Alerts Analyser {#flow-alerts-analyser}

A bubble chart of the flow alerts (alerts raised on connections between two hosts) of a period.
Each bubble is a host or a host and alert type. It answers "where should I look first?".

| | |
|---|---|
| **Menu** | Alerts › Flow Alerts Analyser |
| **URL** | `/lua/pro/enterprise/alerts_analysis.lua` |
| **Available since** | ntopng 5.4 |
| **License** | Enterprise M and up |
| **Requirements** | Alerts capability for the user; not on pcap files or in the Light view |

::: info
Without an Enterprise license or the alerts capability, ntopng redirects to the home page.
:::

![Flow Alerts Analyser](../../img/ui_guide/ui-alerts_analysis.png "Flow Alerts Analyser, Score: Client/Server, Last Hour")

## What You See {#what-you-see}

- **Filters** above the chart: **Criteria** and **Timeframe**. A **VLAN** filter appears only when
  the interface has VLANs. When a filter is not the default, **Clear filters** appears and
  restores them all. The filters are kept in the page address, so you can bookmark a view.
- **Refresh** button (arrows): loads the chart again with the same filters.
- **Chart**: a bubble per host or per host and alert type. The bubble size is its score (risk
  level ntopng gives to the alert). With the **Score** criteria the horizontal axis is **Total
  Score** and the vertical axis is **Alerts Count**; with the **AlertType** criteria the
  horizontal axis is **Alert Type**. The legend below lists the series (one color per alert type).
- **Notes** under the chart repeat how to use the page.

## What You Can Do With It {#what-you-can-do}

- **Find the riskiest host**: with **Score: Client**, the bubble at the top right is the client
  with the most and the worst alerts, e.g. an infected laptop.
- **Spot a targeted server**: **Score: Server** shows which server receives the most alerts.
- **See which threats dominate**: **AlertType: Client/Server** shows how many alerts of each type
  there are, e.g. a single large bubble for a scan.
- **Read a bubble**: move the mouse over it to see its label, series, and the values of both axes.
- **Open the alerts behind a bubble**: click it. The Alerts Explorer opens already filtered on
  that host and alert type.

## Actions {#actions}

### Criteria {#criteria}

![Criteria menu](../../img/ui_guide/ui-alerts_analysis-criteria.png "Criteria menu")

Chooses what a bubble is. The menu has a search box.

| Criteria | Bubbles |
|---|---|
| **Score: Client/Server** (default) | One per client and server pair: alerts count against total score. |
| **Score: Client** / **Score: Server** | One per client (or server) host. |
| **AlertType: Client/Server** | One per client, server and alert type. |
| **AlertType: Client** / **AlertType: Server** | One per client (or server) and alert type. |

![AlertType criteria](../../img/ui_guide/ui-alerts_analysis-alerttype.png "AlertType: Client/Server over the last day")

### Timeframe {#timeframe}

![Timeframe menu](../../img/ui_guide/ui-alerts_analysis-timeframe.png "Timeframe menu")

The period of alerts to include, up to now: **Last Hour** (default), **Last 2 Hours**,
**Last 12 Hours**, **Last Day**, **Last Week**, **Last Month**, **Last Year**.
A longer period needs more time to load.

### VLAN, Clear filters and Refresh {#vlan-clear-refresh}

- **VLAN** (only with VLANs): **All VLANs** or one VLAN, to see only its alerts.
- **Clear filters**: back to **Score: Client/Server**, **Last Hour**, all VLANs.
- **Refresh**: loads the chart again, e.g. to see alerts raised after the page was opened.

## Related Pages {#related-pages}

- [Alerts Explorer](/ui_guide/alerts/alerts_list.md): the alerts behind each bubble.
- [Alerts Graph](/ui_guide/alerts/alerts_graph.md): the same alerts as a graph of hosts.
