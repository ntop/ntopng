---
title: "Alerts Explorer: Network Security Alerts and Threat Detection (NDR)"
description: "Browse, filter and investigate the security and network alerts raised by ntopng behavioural checks, with score, MITRE ATT&CK mapping and top talkers."
outline: [2, 3]
tab_param: page
tabs: ["all|All", "host|Host", "interface|Interface", "network|Local Networks", "as|AS", "snmp_device|SNMP", "flow|Flow", "mac|MAC Address", "system|System", "am_host|Active Monitoring", "user|User"]
filter_syntax: operator
filters: ["alert_id|Alert Type|eq,neq|all+am_host+as+flow+host+interface+mac+network+snmp_device+system+user", "alert_category|Category|eq,neq|all+am_host+as+flow+host+interface+mac+network+snmp_device+system+user", "severity|Severity|eq,lte,gte,neq|all+am_host+as+flow+host+interface+mac+network+snmp_device+system+user", "score|Score|eq,neq,lt,gt,gte,lte|all+am_host+as+flow+host+interface+mac+network+snmp_device+system+user", "description|Description|in,empty,nempty|all+am_host+as+flow+host+interface+mac+network+snmp_device+system+user", "issue_id|Issue|eq,neq|all+am_host+as+flow+host+interface+mac+network+snmp_device+system+user", "asn|ASN|eq,neq|as", "vlan_id|VLAN|eq,neq,lt,gt,gte,lte|flow+host", "ip_version|IP Version|eq,neq|flow+host", "ip|IP|eq,neq|flow+host+snmp_device", "cli_ip|Client IP|eq,neq|flow", "srv_ip|Server IP|eq,neq|flow", "cli_name|Client Hostname|eq,neq,in,nin|flow", "srv_name|Server Hostname|eq,neq,in,nin|flow", "cli_port|Client Port|eq,neq,lt,gt,gte,lte|flow", "srv_port|Server Port|eq,neq,lt,gt,gte,lte|flow", "cli_country|Client Country|eq,neq|flow", "srv_country|Server Country|eq,neq|flow", "role|Role|eq|flow+host", "l7proto|Application|eq,neq|flow", "info|Info|eq,neq,in,nin,empty,nempty|flow", "flow_risk|Flow Risk|eq,neq,in,nin|flow", "cli_host_pool_id|Client Pool|eq,neq,lt,gt,gte,lte|flow", "srv_host_pool_id|Server Pool|eq,neq,lt,gt,gte,lte|flow", "cli_network|Client Network|eq,neq|flow", "srv_network|Server Network|eq,neq|flow", "l7_error_id|Error Code|eq,neq|flow", "confidence|Confidence|eq,neq|flow", "community_id|Community ID|eq,neq,in,nin,empty,nempty|flow", "ja4_client|JA4 Client Hash|eq,neq|flow", "traffic_direction|Traffic Direction|eq,neq|flow", "alert_domain|Requested Domain Name|eq,neq,in,nin,empty,nempty|flow", "custom_script|Custom Script|eq,neq,in,nin|flow", "exporter_ip|Flow Exporter|eq,neq|flow", "input_snmp|Input SNMP Interface|eq,neq|flow", "output_snmp|Output SNMP Interface|eq,neq|flow", "snmp_interface|SNMP Interface|eq,neq|flow+snmp_device", "host_location|Host Location|eq,neq|flow+host", "cli_location|Client Location|eq,neq|flow", "srv_location|Server Location|eq,neq|flow", "last_server|HTTP Last Server|eq,neq,in,nin|flow", "issuer_dn|TLS Issuer DN|eq,neq,in,nin,empty,nempty|flow", "l4proto|Protocol|eq,neq|flow", "cli2srv_bytes|Client to Server Bytes|eq,neq,lt,gt,gte,lte|flow", "srv2cli_bytes|Server to Client Bytes|eq,neq,lt,gt,gte,lte|flow", "mitre_id|Mitre ID|eq,neq|flow+host", "mitre_tactic|Mitre Tactic|eq,neq|flow+host", "mitre_technique|Mitre Technique|eq,neq|flow+host", "mitre_subtechnique|Mitre Sub-Technique|eq,neq|flow+host", "tag|Tag|in,nin|flow+host", "alert_status|Alert Status|eq,neq|host", "name|Hostname|eq,neq,in,nin|host", "role_cli_srv|Client/Server|eq|host", "network|Network|eq,neq|host", "subtype|Subject|eq,neq|interface", "mac|MAC|eq,neq|mac", "network_name|Network Name|eq,neq|network"]
---

# Alerts Explorer {#alerts-explorer}

All the alerts ntopng raised on the selected interface: suspicious flows, misbehaving hosts,
interfaces in trouble, SNMP devices, unreachable services, user actions. It is the starting point
of every investigation, as in a network detection and response (NDR) console. It answers "what
went wrong, when, and who was involved?".

| | |
|---|---|
| **Menu** | Alerts › Explorer |
| **URL** | `/lua/alert_stats.lua` |
| **Available since** | ntopng 5.0 |
| **License** | Community; top-talker buttons need Pro, SNMP alerts need Pro, snapshots and historical flow links need Enterprise M, query presets need Enterprise L |
| **Requirements** | Alerts enabled in Preferences; the user needs the alerts permission; not available on a view interface |

::: info
Historical flow links and the map view need flows dumped to ClickHouse (`-F clickhouse`).
The map view also needs GeoIP data.
:::

![Alerts Explorer](../../img/ui_guide/ui-alerts_list.png "Alerts Explorer, All tab")

## What You See {#what-you-see}

**Tabs**, one per kind of alert: **All**, **Host**, **Interface**, **Local Networks**, **AS**,
**SNMP**, **Flow**, **MAC Address**, **System**, **Active Monitoring**, **User**. On the System
interface the Host, Local Networks, AS, Flow and MAC Address tabs are not shown.

The **All** tab (picture above) is a summary: a chart of alerts over time and a table with the
number of alerts per kind (Interface, Host, Flow, User...) and per severity (Notice or Lower,
Warning, Error, Critical, Emergency). Click a kind to open its tab.

Every other tab has the same layout:

- **Status**: **Engaged** shows alerts still active now; **All** shows engaged and past alerts.
  Flow alerts are never engaged, so that tab has only **All**.
- **Chart view / map view** switch, **query** menu, **time range** and **Apply**, a refresh button
  and the **Actions** menu.
- **Filters** bar with three buttons: add a filter (**+**), remove all filters, recent filters.
- A **chart** of the alerts over time, split by severity.
- **Top-talker buttons** (Pro): **Top Clients**, **Top Servers**, **Top Alerts**, **Top
  Applications**, **Top Client Networks**, **Top Server Networks**, **Top DGA Domains**, **Top Mitre
  Tactics**. They change with the tab. Each lists the most frequent values with their share; click
  one to filter the table on it.
- The **table** of alerts, with table tools on its top right.

![Flow alerts](../../img/ui_guide/ui-alerts_list-flow.png "Flow tab")

Main columns (they change with the tab; names and addresses are blurred in the pictures):

| Column | Meaning |
|---|---|
| **Actions** | Magnifier and a menu with more actions (see below). |
| **Date / Time** | When the alert was raised. |
| **Score** | Risk level ntopng gives to the alert (higher: more serious). |
| **Application** | Protocol or application of the flow. |
| **Main Alert** / **Alert** | What happened, e.g. "Low Goodput Ratio". |
| **Flow** / **Host** | The client and server involved, with country flags and ports. Click a value to filter on it. |
| **Description** | Details of the alert. |
| **Tags**, **Mitre ID**, **Mitre Tactic**, **Mitre Technique** | Labels and the MITRE ATT&CK mapping of the alert. |
| **Category**, **Community ID** | Alert category and the flow identifier shared with other tools (hidden by default for some tabs, see Visible Columns). |

Table tools (top right of the table): rows per page, **Details card** switch (flow alerts: open the
details in a side card instead of a new tab), reset column sizes, refresh, and **Visible Columns**.

![Visible Columns](../../img/ui_guide/ui-alerts_list-visible-columns.png "Visible Columns menu")

Below the table a note explains that an alert is *Engaged* while it is still active, and that in
Enterprise editions alerts of the same problem are grouped in [Issues](/ui_guide/alerts/issues.md).

![Engaged host alerts](../../img/ui_guide/ui-alerts_list-host-engaged.png "Host tab, Engaged view (no engaged alerts)")

## What You Can Do With It {#what-you-can-do}

- **Find what is wrong right now**: open a tab and select **Engaged**.
- **Find the riskiest alerts**: sort the table by **Score**.
- **Focus on one client, server or alert type**: click a value in the table or in a top-talker
  list to add it as a filter.
- **Look at a past period**: change the time range and press **Apply**.
- **Group alerts by a question**: choose a query (e.g. alerts per alert type, per client/server)
  in the query menu (Enterprise L).
- **Keep evidence**: save the view as a snapshot, or download the records.

## Actions {#actions}

### Filters {#filters}

Type in the **Filters** bar or press **+** to open **Add Filter**. Pick the field (e.g. **Alert
Type**), the operator (`=`, `!=`...) and the value, then **Apply**. Filters stay in the page link,
so they can be shared. The cross button removes all filters; the history button lists the recent
ones.

- Two filters on the **same** field are combined with OR, filters on **different** fields with AND.
  E.g. Severity >= Error AND Client = office AND (Alert Type = Binary Application Transfer OR Alert
  Type = ICMP Data Exfiltration).
- **Alert Type** matches the main problem of the alert (the one in the Description column). With
  ClickHouse it also matches the secondary problems of the alert.
- **Custom Script** (Flow tab) selects the alerts raised by the
  [custom flow scripts](/scada/custom_detections.md) by script title: `=` for the exact title (e.g.
  `Modbus custom function code rate`), *contains* for a part of it. It also finds flows whose main
  alert is a different one.

![Add Filter](../../img/ui_guide/ui-alerts_list-add-filter.png "Add Filter dialog")

![Recent filters](../../img/ui_guide/ui-alerts_list-recent-filters.png "Recent filters")

### Top-Talker Lists {#top-lists}

Open a button such as **Top Alerts** to see the most frequent values in the selected period, each
with its share. Click a value to add it as a filter (Pro license; not shown for engaged alerts).

![Top Alerts](../../img/ui_guide/ui-alerts_list-top-clients.png "Top Alerts list (names blurred)")

### Query Menu {#queries}

The menu next to the view switch (**Alerts** by default) runs a ready-made grouping of the alerts:
**Alert Type**, **Cli / Srv**, **Cli / Srv / Alert Type**, **Cli / Srv / Srv Port**, **Info**,
**Mitre Attacks**, **Mitre Tactics**, **Mitre Techniques** (the list depends on the tab). The table
then shows counters instead of single alerts; the magnifier of a row goes back to the alerts that
make up the group. Needs Enterprise L.

![Queries](../../img/ui_guide/ui-alerts_list-presets.png "Query menu")

#### Custom Queries {#custom-queries}

Each query is a JSON file in `/usr/share/ntopng/scripts/historical/alerts/<entity>/` (e.g.
`flow/alert_types.json`). To add a view, put one more JSON file in the same folder: it appears in
the query menu. The file lists the columns to show (`select`, with optional aggregation functions
such as `COUNT`), the columns to group by (`groupby`) and the default sort (`sortby`):

```json
{
  "name": "Alert Type",
  "i18n_name": "alert_types",
  "select": { "items": [ { "name": "alert_id" },
                         { "name": "count", "func": "COUNT", "param": "*", "value_type": "number" } ] },
  "filters": { "items": [ { "name": "alert_id" } ] },
  "groupby": { "items": [ { "name": "alert_id" } ] },
  "sortby": { "items": [ { "name": "count", "order": "DESC" } ] }
}
```

Start from the built-in files in the same folders. The available columns are in the database schema
`/usr/share/ntopng/httpdocs/misc/alert_store_schema.sql`.

### Chart and Map View {#map-view}

The two buttons at the left of the query menu switch between the timeline chart and a world map
that shades the countries by number of alerts. The map is only for the Host and Flow tabs, and
needs ClickHouse and GeoIP data.

### Actions Menu {#actions-menu}

![Actions menu](../../img/ui_guide/ui-alerts_list-actions-menu.png "Actions menu")

| Item | What it does |
|---|---|
| **Get Permanent Link** | Copies to the clipboard a link to this view (tab, filters, time range). |
| **Download Records** | Downloads the alerts of the view as a text file, with the visible columns. Not on the All tab. |
| **Download PCAP** | Extracts the traffic of the period (needs traffic extraction enabled). |
| **Manage Snapshots** | Saves the view or opens a saved one (Enterprise M). |
| **Delete Alerts** | Deletes the alerts of the view (administrators, not for engaged alerts). |

#### Manage Snapshots {#snapshots}

A snapshot saves the current filters and time range under a name. **Add Snapshot** asks for the
**Name** (e.g. `Night scan 30 Nov`) and saves it; the second tab, **Manage Snapshots**, lists the
saved ones to open or delete.

![Manage Snapshots](../../img/ui_guide/ui-alerts_list-snapshots.png "Manage Snapshots dialog")

#### Delete Alerts {#delete-alerts}

Shows the time range of the view and asks to confirm. **Delete** removes every stored alert
matching the filters and range.

::: warning
Deleted alerts cannot be recovered. Check the filters and time range first.
:::

![Delete Alerts](../../img/ui_guide/ui-alerts_list-delete-alerts.png "Delete Alerts confirmation")

### Row Actions {#row-actions}

The **Actions** column has a magnifier and a menu.

![Row actions](../../img/ui_guide/ui-alerts_list-row-actions.png "Row actions menu of a flow alert")

| Action | What it does | Shown for |
|---|---|---|
| **Info** (magnifier) | Opens the [details of the alert](/ui_guide/details/alert_details.md). Flow alerts open a side card (if **Details card** is on) or a new tab; host and interface alerts open the host or interface page; AS alerts open the [alert details](/ui_guide/details/alert_details.md). | Host, Interface, AS, Flow. Disabled with the reason on other tabs. |
| **Historical Flows** | Opens the historical flow search for the host or flow of the alert. | Host, Flow, Active Monitoring; disabled without ClickHouse. |
| **Disable** | Opens **Exclude Check**: see below. | Host and Flow, administrators; disabled below Enterprise M. |
| **Settings** | Opens the configuration of the check that raised the alert. | Administrators, all tabs but System. |
| **Remove** | Deletes this alert after confirmation. | Administrators; disabled while the alert is engaged. |

On the SNMP tab the magnifier opens the SNMP device or interface page; on Flow alerts a
**Download PCAP** action appears when traffic extraction is available.

#### Disable (Exclude Check) {#disable}

Stops a check from raising alerts for some hosts, so you can silence false positives. Choose what
to exclude: **Any host (disable check)**, only the client, only the server, or all checks for a
domain. **Delete Alerts** also removes the stored alerts that match. **Exclude** saves the rule;
from then on the check is not run for those hosts and no alert is raised.

![Exclude Check](../../img/ui_guide/ui-alerts_list-disable.png "Exclude Check dialog (hosts blurred)")

#### Remove {#remove}

Asks for confirmation; **Delete** removes only that alert from the history.

![Delete Alert](../../img/ui_guide/ui-alerts_list-remove.png "Delete Alert confirmation")

## Related Pages {#related-pages}

- [Issues](/ui_guide/alerts/issues.md): alerts grouped into problems to follow up (Enterprise XXL).
- [Alerts](/basic_concepts/alerts.md): how alerts, severity and score work.
