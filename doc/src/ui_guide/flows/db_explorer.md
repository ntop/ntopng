---
title: "Historical Flows: Network Forensics and Threat Hunting on Stored Flows"
description: "Search stored network flows (ClickHouse) by any field for forensics and threat hunting: top talkers, applications, alerts, ready-made queries, export, PCAP."
outline: [2, 3]
filter_syntax: operator
filters: ["alert_id|Alert Type|eq,neq", "alert_category|Category|eq,neq", "l7proto|Application|eq,neq", "l7cat|Category|eq,neq", "flow_risk|Flow Risk|eq,neq,in,nin", "tag|Tag|in,nin", "cli_tag|Client Tag|in,nin", "srv_tag|Server Tag|in,nin", "l4proto|Protocol|eq,neq", "ip_version|IP Version|eq,neq", "ip|IP|eq,neq", "cli_ip|Client IP|eq,neq", "srv_ip|Server IP|eq,neq", "network_cidr|Network CIDR|eq,neq", "cli_network_cidr|Client Network CIDR|eq,neq", "srv_network_cidr|Server Network CIDR|eq,neq", "traffic_direction|Traffic Direction|eq,neq", "name|Hostname|eq,neq,in,nin", "cli_name|Client Hostname|eq,neq,in,nin", "srv_name|Server Hostname|eq,neq,in,nin", "network_name|Network Name|eq,neq", "src2dst_dscp|Client DSCP|eq,neq", "dst2src_dscp|Server DSCP|eq,neq", "duration|Duration|eq,neq,lt,gt,gte,lte", "cli_port|Client Port|eq,neq,lt,gt,gte,lte", "srv_port|Server Port|eq,neq,lt,gt,gte,lte", "country|Country|eq,neq", "cli_country|Client Country|eq,neq", "srv_country|Server Country|eq,neq", "asn|ASN|eq,neq", "cli_asn|Client ASN|eq,neq", "srv_asn|Server ASN|eq,neq", "src_peer_asn|Client Peer ASN|eq,neq", "dst_peer_asn|Server Peer ASN|eq,neq", "peer_asn|Peer ASN|eq,neq", "cli_nw_latency|Client Network Latency|eq,lt,gt,lte,gte", "srv_nw_latency|Server Network Latency|eq,lt,gt,lte,gte", "appl_latency|Application Latency|eq,lt,gt,lte,gte", "observation_point_id|Observation Point ID|eq,neq", "exporter_ip|Flow Exporter|eq,neq", "next_hop_ip|Next Hop|eq,neq", "site|Exporter Site|eq,neq", "next_hop_site|Next Hop Site|eq,neq", "network_site|Network Site|eq,neq", "cli_site|Client Site|eq,neq", "srv_site|Server Site|eq,neq", "vlan_id|VLAN|eq,neq,lt,gt,gte,lte", "vrf_id|VRF ID|eq,neq", "snmp_interface|SNMP Interface|eq,neq", "input_snmp|Input SNMP Interface|eq,neq", "output_snmp|Output SNMP Interface|eq,neq", "iface_role|Interface Role|eq,neq", "in_iface_role|Input Interface Role|eq,neq", "out_iface_role|Output Interface Role|eq,neq", "src2dst_tcp_flags|Client TCP Flags|eq,neq,in,nin", "dst2src_tcp_flags|Server TCP Flags|eq,neq,in,nin", "alert_status|Alert Status|eq,neq", "require_attention|Require Attention|eq,neq", "severity|Severity|eq,lte,gte,neq", "issue_id|Issue|eq,neq", "score|Score|eq,neq,lt,gt,gte,lte", "qoe_score|QoE|eq,neq,lt,gt,gte,lte", "mac|MAC|eq,neq", "cli_mac|Client MAC|eq,neq", "srv_mac|Server MAC|eq,neq", "network|Network|eq,neq", "cli_network|Client Network|eq,neq", "srv_network|Server Network|eq,neq", "info|Info|eq,neq,in,nin,empty,nempty", "bytes|Bytes|eq,neq,lt,gt,gte,lte", "cli2srv_bytes|Client to Server Bytes|eq,neq,lt,gt,gte,lte", "srv2cli_bytes|Server to Client Bytes|eq,neq,lt,gt,gte,lte", "packets|Packets|eq,neq,lt,gt,gte,lte", "cli2srv_packets|Client to Server Packets|eq,neq,lt,gt,gte,lte", "srv2cli_packets|Server to Client Packets|eq,neq,lt,gt,gte,lte", "number|Number|eq,neq,lt,gt,gte,lte", "out_of_order|Packets Out Of Order|eq,lt,gt,gte,lte", "lost|Packets Lost|eq,lt,gt,gte,lte", "retransmissions|Packets Retransmissions|eq,lt,gt,gte,lte", "flows_number|Total Flows|eq,neq,lt,gt,gte,lte", "host_pool|Host Pool|eq,neq,lt,gt,gte,lte", "cli_host_pool_id|Client Pool|eq,neq,lt,gt,gte,lte", "srv_host_pool_id|Server Pool|eq,neq,lt,gt,gte,lte", "subtype|Subject|eq,neq", "role|Role|eq", "role_cli_srv|Client/Server|eq", "l7_error_id|Error Code|eq,neq", "confidence|Confidence|eq,neq", "community_id|Community ID|eq,neq,in,nin,empty,nempty", "cli_fingerprint|JA4 Client Fingerprint|eq,neq,empty,nempty", "tcp_fingerprint|TCP Fingerprint|eq,neq,empty,nempty", "ndpi_fingerprint|nDPI Fingerprint|eq,neq,empty,nempty", "ja4_client|JA4 Client Hash|eq,neq", "http_method|HTTP Method|eq,neq", "http_return|HTTP Return Code|eq,neq", "http_url|HTTP URL|eq,neq,in,nin", "issuer_dn|TLS Issuer DN|eq,neq,in,nin,empty,nempty", "user_agent|User Agent|eq,neq,in,nin,empty,nempty", "last_server|HTTP Last Server|eq,neq,in,nin", "netbios_name|NetBios Name|eq,neq,in,nin", "dns_query|DNS Query|eq,neq,in,nin,empty,nempty", "dns_answer|DNS Answer|eq,neq,in,nin", "mdns_name|MDNS Name|eq,neq,in,nin,empty,nempty", "mdns_name_txt|MDNS Name TXT|eq,neq,in,nin,empty,nempty", "mdns_ssid|MDNS SSID|eq,neq,in,nin,empty,nempty", "domain_name|Domain Name|eq,neq,in,nin,empty,nempty", "requested_server_name|Contacted Hostname|eq,neq,in,nin,empty,nempty", "negotiated_group|Key Exchange Group|eq,neq,in,nin,empty,nempty", "l7_transport_version|Encryption Protocol Version|eq,neq,in,nin,empty,nempty", "pqc_state|Post-Quantum State|eq,neq", "custom_script|Custom Script|eq,neq,in,nin", "alert_domain|Requested Domain Name|eq,neq,in,nin,empty,nempty", "cli_location|Client Location|eq,neq", "srv_location|Server Location|eq,neq", "host_location|Host Location|eq,neq", "cli_proc_name|Client Process|eq,neq,empty,nempty", "srv_proc_name|Server Process|eq,neq,empty,nempty", "cli_user_name|Client User|eq,neq,empty,nempty", "srv_user_name|Server User|eq,neq,empty,nempty", "major_connection_state|Major Connection State|eq,neq", "minor_connection_state|Minor Connection State|eq,neq", "post_nat_ipv4_src_addr|Post-NAT Client IPv4|eq,neq", "post_nat_ipv4_dst_addr|Post-NAT Server IPv4|eq,neq", "post_nat_src_port|Post-NAT Client Port|eq,neq", "post_nat_dst_port|Post-NAT Server Port|eq,neq", "description|Description|in,empty,nempty", "mitre_tactic|Mitre Tactic|eq,neq", "mitre_technique|Mitre Technique|eq,neq", "mitre_subtechnique|Mitre Sub-Technique|eq,neq", "mitre_id|Mitre ID|eq,neq", "wlan_ssid|WLAN SSID|eq,neq,in,nin,empty,nempty", "apn_mac|APN MAC|eq,neq", "is_srv_blacklisted|Is Server Blacklisted|eq,neq", "is_cli_blacklisted|Is Client Blacklisted|eq,neq", "is_srv_victim|Is Server Victim|eq,neq", "is_cli_victim|Is Client Victim|eq,neq", "is_srv_attacker|Is Server Attacker|eq,neq", "is_cli_attacker|Is Client Attacker|eq,neq", "verdict|Flow Verdict|eq,neq", "ntopng_interface|Interface|eq,neq", "first_seen|First Seen|eq,neq,lt,gt,gte,lte", "last_seen|Last Seen|eq,neq,lt,gt,gte,lte", "first_flow_dump|First Flow Dump|eq,neq"]
---

# Historical Flows {#historical-flows}

Every flow (connection between two hosts) ntopng has stored, searchable by any field over any
time range. It is the place for forensics and threat hunting: "who talked to this IP last
Tuesday?", "how much did this host send to the Internet this week?".

| | |
|---|---|
| **Menu** | Flows › Historical Flows |
| **URL** | `/lua/pro/db_search.lua` |
| **Available since** | ntopng 5.2 |
| **License** | Enterprise M and up; the aggregated flows switch needs Enterprise XL; the QoE column needs Enterprise L |
| **Requirements** | Flows dump to ClickHouse enabled (`-F clickhouse`); a user allowed to see historical flows; not available on a view of several interfaces |

::: info
Flows are stored only when ntopng runs with the ClickHouse flow dump: see
[ClickHouse](/flow_dump/clickhouse/index.md) to set it up. ClickHouse is not available on Windows and on
embedded devices.
:::

![Historical Flows](../../img/ui_guide/ui-db_explorer.png "Historical Flows, Flows query")

## What You See {#what-you-see}

**Toolbar** (top row):

- **Query** (first menu): what the table shows. See [Queries](#queries).
- Truck icon: switch between single flows and aggregated flows (Enterprise XL).
- Layers icon: search all the interfaces instead of the selected one (not in the light view).
- **Time range** menu, the two dates and **Apply**, plus a refresh button.
- **Actions** menu: see [Actions](#actions).

**Filters bar**: the active filters as chips, with the buttons **+** (add a filter), **x**
(remove all filters) and the history icon (recent filters).

**Timeline**: a bar with one block per time slice. Green blocks have flows, grey ones do not.
Drag on it to zoom into a period. Some queries show a chart (throughput, bytes or score) here.

**Table**: one row per flow.

| Column | Meaning |
|---|---|
| **Actions** | Magnifier (details) and a menu with more actions, see [Row Actions](#row-actions). |
| **Begin** / **End** / **Duration** | When the flow started, ended, and how long it lasted. |
| **Protocol** | Transport protocol, e.g. TCP, UDP. |
| **Application** | Application found by deep packet inspection (DPI). **DPI** is a sure match, **Guess** a likely one. |
| **Score** | Risk level of the flow: higher is more suspicious. |
| **QoE** | Quality of experience of the connection (bars). Enterprise L. |
| **Flow Alerts** | Alerts raised by the flow; **+N** means more alerts, click to filter. |
| **Flow** | Client and server with ports. **L** marks a local host, **R** a remote one. |
| **Tags**, **Info** | Labels and extra details (e.g. the website name or the URL). |

Every value in the table is a link: click it to add a filter on it.

**Top menus** above the table (**Top L7 Applications**, **Top Protocols**, **Top Clients**, **Top
Servers**, **Top Flow Exporters**, **Top Info**) list the most frequent values of the current
results with their share. Pick one to filter on it.

![Top Clients menu](../../img/ui_guide/ui-db_explorer-top-menu.png "Top menus, e.g. Top Clients")

Under the table: the page and total of rows, and the time the database took to answer (**SQL**
shows the query).

## What You Can Do With It {#what-you-can-do}

- **Investigate an incident**: set the time of the alert, filter on the suspicious host and read
  every connection it made, e.g. to find data sent to an unknown country.
- **Find the top talkers of a period**: pick the **Clients** query and **Last Week**.
- **Hunt a threat**: filter on an indicator (an IP, a domain, a fingerprint) over days.
- **Follow one conversation**: use **Track Flow** on a row.
- **Share or export**: **Actions** gives a permanent link or downloads the rows.

## Time Range {#time-range}

The menu next to the dates offers ready ranges, from **Last 5 Mins** to **Last Week**. To use
exact dates, type them in the two date boxes and click **Apply**. The default is the last 30
minutes.

![Time range](../../img/ui_guide/ui-db_explorer-timeframe.png "Time range menu")

## Queries {#queries}

The first menu chooses what is computed on the stored flows:

![Queries](../../img/ui_guide/ui-db_explorer-queries.png "Query menu")

- **Flows**: the single flows. The variants **Throughput Chart**, **Bytes Chart** and **Score
  Chart** add a chart above the table.
- **Queries** group: ready-made aggregations, such as **ASN Flows**, **Alerted Domains**,
  **Clients**, **Conversations** and **DNS**. Each has its own columns. Queries saved by the
  administrator appear here too.

Changing the query reloads the page with the columns of that query.

### Built-in Queries {#built-in-queries}

| Query | What it shows |
|---|---|
| **Alerted Domains** | Domains with alerts, and how many |
| **Clients**, **Servers** | Top hosts as client or as server, with their traffic |
| **Conversations** | Client and server pairs with most flows and traffic |
| **L7 Contacts** | Client, server and application, with their traffic |
| **Latency By AS** | Average latency of the source and destination Autonomous Systems (AS) |
| **Number of Hosts** | Number of IPv4 and IPv6 clients and servers |
| **Server Contacts** | Servers by number of connections |
| **Server Ports** | Destination ports and how much they are used |
| **Top Clients Contacts** | Clients that contact most servers |
| **Top Contacted Servers** | Servers contacted by most clients |
| **Top Local Talkers**, **Top Remote Destinations** | Local hosts and remote destinations with most traffic |
| **Top Sender AS**, **Countries**, **Networks** | Who sends most traffic |
| **Top Receiver AS**, **Countries**, **Networks** | Who receives most traffic |
| **Visited Sites** | Most visited domains |

The menu has more queries, e.g. on DNS, VLANs, sites and fingerprints.

### Custom Queries {#custom-queries}

You can add your own queries to the menu. Each query is a JSON file in
`/usr/share/ntopng/scripts/historical/tables/`: add a file to add a query. The built-in queries are in the
same folder, and are a good starting point. This is the **Clients** query:

```json
{
  "name" : "Clients",
  "i18n_name" : "clients",
  "data_source" : "flows",
  "show_in_page" : "overview",
  "hourly": true,
  "visualization_type" : "table",
  "select" : {
    "items" : [
      {
        "name" : "VLAN_ID"
      },
      {
        "name" : "IPV4_SRC_ADDR"
      },
      {
        "name" : "IPV6_SRC_ADDR"
      },
      {
        "name" : "SRC_LABEL"
      },
      {
        "name" : "SRC_COUNTRY_CODE"
      },
      {
        "name" : "total_bytes",
        "func" : "SUM",
        "param" : "TOTAL_BYTES",
        "value_type" : "bytes"
      }
    ]
  },
  "filters" : {
    "items" : [
      {
        "name": "PROBE_IP"
      },
      {
        "name": "INPUT_SNMP"
      },
      {
        "name": "OUTPUT_SNMP"
      }
    ]
  },
  "groupby" : {
    "items" : [
      {
        "name" : "VLAN_ID"
      },
      {
        "name" : "IPV4_SRC_ADDR"
      },
      {
        "name" : "IPV6_SRC_ADDR"
      },
      {
        "name" : "SRC_LABEL"
      },
      {
        "name" : "SRC_COUNTRY_CODE"
      }
    ]
  },
  "sortby" : {
    "items" : [
      {
        "name" : "total_bytes",
        "order" : "DESC"
      }
    ]
  }
}
```

| Section | Meaning |
|---|---|
| `select` | The columns to show. `func` applies a function, such as the `SUM` of the bytes. |
| `filters` | The extra filters offered for this query. |
| `groupby` | The columns the flows are grouped by. |
| `sortby` | The column the table is sorted by. |

The `README` file in the folder explains the other options, such as writing the SQL by hand. All the columns
you can use are in `/usr/share/ntopng/httpdocs/misc/db_schema_clickhouse.sql`.

## Aggregated Flows {#aggregated-flows}

Enterprise XL. The truck icon switches to flows stored in aggregated form (per hour), which
answers faster on long periods. The table shows **Total Flows**, **Pkts**, **Total Bytes** and
the ASNs instead of the single-flow details.

![Aggregated flows](../../img/ui_guide/ui-db_explorer-aggregated.png "Aggregated flows")

Each row sums the flows of one hour with the same client, server, server port, application, exporter,
networks, countries, MAC addresses and SNMP interfaces. **Avg Score** is the average score of those flows.

To see the single flows behind a row, choose **Flows** in its **Actions** menu.

![Flows action](../../img/clickhouse_hourly_flows_button.png "From an aggregated row to its flows")

### Aggregation Preferences {#aggregation-preferences}

In **Settings › Preferences › ClickHouse**:

![Aggregation preferences](../../img/clickhouse_hourly_historical_flows_settings.png "Preferences of the aggregated flows")

| Setting | Meaning |
|---|---|
| **ClickHouse Aggregated Flows Data Retention** | Days to keep the aggregated flows (60 by default). It must be more than the days of the single flows. |
| **ClickHouse Limit Aggregated Flows** | Maximum number of aggregated flows saved every hour. |
| **ClickHouse Minimum Aggregated Flow Traffic** | Aggregated flows smaller than this size, in KB, are not saved. |
| **Include Alerted Flows** | Also aggregates the flows with alerts. |

## Filters {#filters}

### Add Filter {#add-filter}

**+** opens the **Add Filter** dialog.

![Add Filter](../../img/ui_guide/ui-db_explorer-filter-add.png "Add Filter dialog")

| Field | Meaning | Example |
|---|---|---|
| **Exclude** / field menu | The field to filter on (host, port, application, alert status, country...). | Server Port |
| Operator (**=**, **!=**, ...) | How to compare the value. | `=` |
| Value | The value to match. | `22` |

**Apply** adds the chip and reloads the table. **Cancel** closes the dialog. Click the eye on a
chip to turn the match into an exclusion, and the **x** on a chip to remove it.

### Remove Filters and Recent Filters {#recent-filters}

**x** removes every filter at once. The history icon lists the filters used recently (it says
**No recent filter** when there are none) to apply them again.

![Recent filters](../../img/ui_guide/ui-db_explorer-recent-filters.png "Recent filters menu")

## TCP Connection States {#connection-states}

The **Major Connection State** and **Minor Connection State** columns and filters describe how a TCP flow
went:

| Major | Minor | Meaning |
|---|---|---|
| ATTEMPTED | **S0** | Connection attempt seen, no reply. |
| ATTEMPTED | **REJ** | Connection attempt rejected. |
| ATTEMPTED | **RSTOS0** | The client sent a SYN then a RST; no SYN-ACK from the server. |
| ATTEMPTED | **RSTRH** | The server sent a SYN-ACK then a RST; no SYN from the client. |
| ATTEMPTED | **SH** | The client sent a SYN then a FIN; no SYN-ACK from the server (half open). |
| ATTEMPTED | **SHR** | The server sent a SYN-ACK then a FIN; no SYN from the client. |
| ATTEMPTED | **OTH** | No SYN seen, only midstream traffic. |
| ESTABLISHED | **S1** | Connection established, not terminated. |
| CLOSED | **SF** | Normal establishment and termination. |
| CLOSED | **S2** | Established; close attempt by the client, no reply from the server. |
| CLOSED | **S3** | Established; close attempt by the server, no reply from the client. |
| CLOSED | **RSTO** | Established; the client aborted (sent a RST). |
| CLOSED | **RSTR** | The server sent a RST. |

## Actions {#actions}

The **Actions** menu in the toolbar:

![Actions menu](../../img/ui_guide/ui-db_explorer-actions.png "Actions menu")

### Get Permanent Link {#get-permanent-link}

Copies the address of the page, with query, filters and time range, to the clipboard and shows
a "copied" message. Use it to share the exact view.

### Download Records {#download-records}

Opens **Select Export Columns**: choose the columns with the switches (**Default**, **Select
All**, **Deselect All**, or type in **Search**), then **Download** saves the rows that match the
current time range and filters (at most 1000 records). **Cancel** closes the dialog.

![Download Records](../../img/ui_guide/ui-db_explorer-download-records.png "Select Export Columns dialog")

### Analyse Records (Live) {#analyse-records}

Shown to administrators. It loads the matching flows into a new interface named **Database** and
shows them as live flows, so you can use all the live tools (charts, maps, hosts) on old data.
Select a time range and, if you want, some filters first, then confirm with **Analyse**.
Available since ntopng 6.2.

![Analyse Records](../../img/ui_guide/ui-db_explorer-analyse.png "Analyse Records (Live) dialog")

Loading many flows takes a while: a **Loading** badge stays at the top of the page until it ends. As for any
interface, the number of flows and hosts loaded is limited by the size of their caches.

![Database interface](../../img/historical_flows_replay_loading.png "The Database interface while it loads the flows")

### Download PCAP {#download-pcap}

Shown only when traffic recording (n2disk) is active and the time range is inside the recorded
window. It opens a dialog to extract the packets of the range, optionally with a BPF filter.
Not shown on this instance, documented from the code.

### Manage Snapshots {#manage-snapshots}

Enterprise M and up. A snapshot saves the current query, filters and time range under a name.
**Add Snapshot** takes a **Name** (e.g. `ssh-incident`) and saves it; the **Manage Snapshots**
tab lists the saved ones to open or delete.

![Manage Snapshots](../../img/ui_guide/ui-db_explorer-snapshots.png "Manage Snapshots dialog")

### Table tools {#table-tools}

Above the table, on the right:

- Rows per page menu (10, 20...).
- **Details card** switch (administrators): when on, the magnifier of a row opens its details in
  a side card; when off it opens the full flow page. The choice is saved as a preference.
  Not toggled on the test instance, documented from the code.
- Columns icon: resets the column widths. Refresh icon: reloads the table.
- Eye icon: **Visible Columns**, switches to show or hide each column.

![Visible columns](../../img/ui_guide/ui-db_explorer-columns.png "Visible Columns menu")

## Row Actions {#row-actions}

Each row has a split button. The magnifier is the main action, the arrow opens the menu.

![Row actions](../../img/ui_guide/ui-db_explorer-row-actions.png "Row Actions menu")

| Action | What it does |
|---|---|
| **Info** (magnifier) | Opens the [Historical Flow Details](/ui_guide/details/db_flow_details.md) page: the full record of the flow, in the side card if **Details card** is on. Not clicked on the test instance, documented from the code. |
| **Track Flow** | Reloads the table with filters on client and server IP, ports and protocol of this flow, so you see its whole history. |
| **Flows** | Reloads the table with a filter on every value of the row, to see the matching flows. |
| **PCAP Download** | Extracts the packets of the flow; disabled with a message when the flow is outside the recording window. |

Which actions show up depends on the query and the license.

### Track Flow {#track-flows}

ntopng saves a long flow in parts, at most every 15 minutes: a connection of one hour has several rows.
**Track Flow** shows all of them, from the start to the end of the connection.

![Track Flow](../../img/ui_guide/ui-db_explorer-track-flow.png "Track Flow: filters on the flow's addresses and ports")

## Data Retention {#data-retention}

Set how many days to keep the flows, and a maximum disk space in GB, in the
[Data Retention](/ui_guide/admin/preferences.md#data-retention) preferences. When the disk space limit is reached,
the oldest days of flows and alerts are deleted.

## Archive for Compliance {#historical-flows-archive-for-compliance}

Rules such as GDPR, SOX, HIPAA and PCI DSS can ask you to keep network data for a long time. ntopng can
save the flows to files before the data retention deletes them, so you can move them to another storage and
load them again when you need them, e.g. for an audit.

### Enable the Archive {#enabling-flow-export}

Turn on **Settings › Preferences › ClickHouse › Archive Flows Before TTL Deletion**. Every day at midnight
ntopng saves the flows that are about to be deleted.

### Archive Files {#default-export-location}

- One file per day, in the native format of ClickHouse. Each file has the flows of one day, in UTC time.
- The files are in `/var/lib/ntopng`. To change the folder, set **Flows Archive Path** in the same preferences,
  or start ntopng with `--db-archive-dir <path>` (or `-6 <path>`).

### Load Archived Flows {#importing-archived-flow-data}

1. Copy the file to a machine with `clickhouse-client` and access to the database.
2. Load it:

```bash
clickhouse-client --query="INSERT INTO ntopng.flows FORMAT Native" < /path/to/exported_file
```

3. Open **Flows › Historical Flows** and select the days you loaded.

::: warning
The data retention also applies to the flows you load: if they are older than the limit, they are deleted at the
next midnight. Raise the retention before loading them.
:::

## Related Pages {#related-pages}

- [ClickHouse](/flow_dump/clickhouse/index.md): how to install it and store the flows.
- [Historical Flow Details](/ui_guide/details/db_flow_details.md): the full record of a flow.
- [Live Flows](/ui_guide/flows/active_flows.md): the flows active now.
- [Traffic Report](/ui_guide/dashboard/traffic_report.md): reports built on the same data.
