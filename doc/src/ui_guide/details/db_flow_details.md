---
title: "Historical Flow Details: Stored Flow Record, Score, Issues and Protocol Info"
description: "Full record of one flow stored in ClickHouse: peers, traffic, score, detected issues, MITRE ATT&CK, DNS/TLS/HTTP info, for network traffic analysis and NDR."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "pqc|Post-Quantum", "bgp|BGP", "modbus|Modbus", "s7comm|S7Comm", "profinet|Profinet", "hr_charts|High-Resolution Charts"]
---

# Historical Flow Details {#db-flow-details}

The full record of one flow (a connection between two hosts) that ntopng stored in the past. It answers "who talked to whom, how much, what was wrong with it and what did the protocol say?" for a flow that is no longer active.

| | |
|---|---|
| **Menu** | Opened from Flows › Historical Flows (the **Info** action of a row; the side card has a link to the full page) and from the magnifier of a flow in the [Alerts Explorer](/ui_guide/alerts/alerts_list.md) |
| **URL** | `/lua/pro/db_flow_details.lua?row_id=<flow id>&tstamp=<flow time>&instance_name=<ntopng instance>` |
| **Available since** | ntopng 5.2 |
| **License** | Enterprise M (as [Historical Flows](/ui_guide/flows/db_explorer.md)) |
| **Requirements** | Flows dump to ClickHouse enabled (`-F clickhouse`) and a user allowed to see historical flows |

::: info
The page needs the flow identifier, so it is always reached from a list of historical flows. If the flow was removed by the data retention, the page shows "This historical flow cannot be found". Users without access to historical flows see a message that ClickHouse and the permission are needed.
:::

![Historical Flow Details](../../img/ui_guide/ui-db_flow_details.png "Historical Flow Details of a DNS flow (addresses and names blurred)")

## What You See {#what-you-see}

The title bar shows the way back: **Historical Flows / client ⇄ server**. The arrow on the right returns to the previous page. Below, one table with a row per fact. Only the rows that have data are shown, so two flows can look different.

| Row | Meaning |
|---|---|
| **Flow Peers** | Client and server with name, copy button, VLAN, country flag, a **L**ocal / **R**emote badge, port and the AS or MAC address. Icons mark an attacker (skull), a victim (sad face) or a blacklisted host (ban). A shield icon opens the Wazuh alerts of a local host. |
| **Tags** | Labels attached to the flow, when any. |
| **Post-NAT** | Addresses and ports after address translation, when the exporter reports them. |
| **Protocol / Application** | Transport and application protocol, category and the detection **Confidence** (**DPI** when the protocol was recognized by deep packet inspection, a warning badge when it was only guessed). Shown struck through when the flow was dropped. |
| **Date / Time** | First and last time the flow was seen. |
| **Verdict** | Pass or drop, with the drop reason. Only when the flow was checked by a policy. |
| **Traffic Information** | Packets and bytes, then the split Client to Server and Server to Client, and a bar with the share of each peer. |
| **ASN [ Client / Server ]** | AS number and name of both ends, with the AS the traffic goes through when different. Only when the exporter sends them. |
| **BGP info** | Prefix, peers, AS path, next hop and communities of both ends. Only for flows that carry BGP data. |
| **Network Quality (QoE)** | Quality of experience of each direction, from Poor to Excellent. Needs Enterprise L. |
| **RTT breakdown** | Share of the client and server network latency. |
| **DSCP** | Traffic class (QoS) of each direction. |
| **TCP Flags** | TCP flags seen in each direction (S, A, F, R, P...) and a count of SYN, FIN, RST and zero-window packets. Connection state rows follow when known. TCP flows only. |
| **Host Pool** | Pool of client and server, when they belong to one. |
| **Total Flow Score** | Risk level (score) of the flow: the sum of the scores of its issues. Red is 100 or more, yellow 50 or more. |
| **Detected Issues** | One line per problem: description with its source (**ntopng** or **nDPI**), score, details, a briefcase icon with the remediation guide, and the MITRE ATT&CK technique and tactic (links to the MITRE site). |
| **Community ID** | Standard flow hash, to match the same flow in other tools (Zeek, Suricata, Wireshark). The label links to the specification. |
| **Info** | The flow information (e.g. the website). Click it to search the flows with the same value. Hidden when a protocol section below already shows it. |
| **Latencies** | Client, server and application latency in milliseconds. |
| **TCP Packet Analysis** | Retransmitted, out of order and lost packets of each direction, when there are any. |
| **Exporters Info** | For flows collected from NetFlow/IPFIX/sFlow: the exporter, next hop, input and output interface (links to the SNMP interface page) and a graph of the path. |
| **Observation point, sites, WLAN SSID, WTP MAC** | Only when the flow carries them. |
| **Fingerprints** | nDPI and TCP fingerprints, with a copy button. |
| **DNS / HTTP / TLS / ICMP Related Info** | The first protocol found: DNS query, type, return code and answers; HTTP method, status, URL and user agent; TLS version, certificate validity, server name and JA4 hash; ICMP type and code. SSH, SMB and Kerberos rows are shown when none of these is present. Server names and URLs open the site in a new tab. |
| **Additional Flow Elements** | Other fields of the record that have no row of their own. |

## What You Can Do With It {#what-you-can-do}
- Find flows like this one: click a protocol, port, host, AS, country, VLAN or the **Info** text. It opens [Historical Flows](/ui_guide/flows/db_explorer.md) filtered on that value. E.g. click the client name to see all its stored flows.
- Judge the risk: read **Total Flow Score** and **Detected Issues**, follow the briefcase icon for the fix and the MITRE link for the attack technique.
- Copy an address, the Community ID or a fingerprint with the copy buttons, to search for them elsewhere.
- Open the page of a MAC address, an AS or an SNMP interface from the links in the peers and exporters rows.

## Actions {#actions}

### Explain {#explain}
The orange **Explain** button (bottom right) opens the nAnalyst assistant with the data of this flow, to explain it in plain words. It is shown only when nAnalyst is available. Not opened on the test instance, documented from the code.

### Copy buttons {#copy-buttons}
The clipboard icons next to the peers, the Info text, the Community ID and the fingerprints copy the value. They change nothing.

## Tabs {#tabs}
When the flow carries data of a special protocol, a navbar appears above the table with the **Overview** tab and one more tab per protocol. A tab is greyed out, with a tooltip, when the flow was stored without that protocol's details or the license is missing. The test flow has only the Overview tab, the others are documented from the code.

| Tab | Shown for | Needs |
|---|---|---|
| **BGP** | Flows with BGP information | Enterprise L |
| **Modbus Server** | Modbus flows (OT/ICS) | Enterprise L |
| **S7Comm Server** | Siemens S7Comm flows (OT/ICS) | Enterprise L |
| **Profinet Server** | Profinet flows (OT/ICS) | Enterprise L |
| **High-Resolution Charts** | Flows with per-second charts, showing the last 30 minutes of the flow at most | Enterprise M |

## Related Pages {#related-pages}
- [Historical Flows](/ui_guide/flows/db_explorer.md): the list of stored flows this page is opened from, and where the links filter.
- [Alert Details](/ui_guide/details/alert_details.md): the alert of a flow, with a link to this page.
