---
title: "Flow Details: Live Connection Analysis with Traffic, Latency, TLS and Score"
description: "Details of one live flow: peers, application (DPI), traffic, latency, TCP analysis, TLS certificate, risk score and issues, for network traffic analysis and threat detection."
outline: [2, 3]
tab_param: page
tabs: ["pqc|Post-Quantum", "modbus|Modbus", "bgp|BGP", "s7comm|S7Comm", "profinet|Profinet", "overview|Overview"]
---

# Flow Details {#flow-details}

Everything ntopng knows about one live flow (a connection between two hosts): who talks to whom, the application, how much traffic, how fast it answers, what went wrong and how risky it is. It answers "what is this connection doing and is it healthy?". The page refreshes by itself every 3 seconds.

| | |
|---|---|
| **Menu** | Flows › Live Flows, then the magnifier of a flow row (also reachable from alerts, hosts and other flow lists) |
| **URL** | `/lua/flow_details.lua?flow_key=<key>&flow_hash_id=<id>` (optional `&page=<tab>`) |
| **Available since** | All versions (tabs for Modbus, S7Comm and Profinet: ntopng 6.0) |
| **License** | Community; the Modbus, S7Comm and Profinet tabs need Enterprise L |
| **Requirements** | The flow must still be in memory; a network interface selected |

::: info
The page opens only with the identifiers of a flow, so open it from a flow list. Without them you are sent back to [Live Flows](/ui_guide/flows/active_flows.md). Only the rows that apply to the flow are shown: a DNS flow has a DNS row, a TLS flow the certificate rows, and so on.
:::

![Flow Details](../../img/ui_guide/ui-flow_details.png "Flow Details of a closed HTTP flow (addresses and names blurred)")

## What You See {#what-you-see}

The page is a two-column table, label on the left and value on the right. The title shows the two peers; the **Live Flows** link above goes back to the list. Arrows next to the counters show whether the value is growing (up), falling (down) or steady since the last refresh.

| Row | Meaning |
|---|---|
| **Flow Peers** | Client and server, each with name, copy button, badges (local, remote, blacklisted...), port and MAC address. Names link to the [host page](/ui_guide/if_stats/hosts.md). Port links to the live flows with that port. The interface the flow was seen on, a **Periodic** badge and a swapped-direction icon appear when they apply. |
| **Protocol / Application** | Transport (TCP, UDP...), application found by deep packet inspection (DPI), its category, a lock if encrypted, and the detection **Confidence** (how ntopng recognized it, e.g. DPI or match by port). Application and category link to the live flows filtered by them. TLS flows also show the TLS version, with a warning for obsolete versions. |
| **VLAN**, **Tags** | VLAN of the flow and its tags, when present. |
| **First / Last Seen** | When the flow started and when its last packet arrived. |
| **Flow Duration** | Time between the two. |
| **Fingerprint(s)** | TCP and application fingerprints, with a copy button. |
| **Total Traffic** | Total bytes, goodput (useful payload without retransmissions and overhead, with its percentage: red when low) and packets and bytes in each direction, with a bar of the share sent by each peer. |
| **Network Quality (QoE)** | Quality of experience estimate for each direction, from Excellent to Poor. |
| **RTT Breakdown**, **Application Latency** | Round trip time split between client and server side, and the time the server takes to answer. |
| **Packet Inter-Arrival Time** | Minimum, average and maximum gap between packets in each direction. |
| **TCP Packet Analysis** | Retransmissions, out-of-order, lost packets and similar, per direction. |
| **Max (Estimated) TCP Throughput** | Best speed the connection could reach given its latency and losses. |
| **TCP Flags and Connection State** | TCP flags seen (S, A, F, R, P...) and a plain explanation of the state: connecting, established, closed or reset, and who reset it. |
| **TLS Certificate** and validity | Server name requested by the client, names in the certificate and validity dates, with a warning for expired certificates. A magnifier opens the last-hour flows of that name (needs flows dump to ClickHouse). |
| **DNS Query**, **HTTP**, **SSH**, **Kerberos**... | Protocol rows: query type and answers, method, server name, user agent, URL and response code, HASSH and SSH signatures, and so on. |
| **Total Flow Score / Breakdown** | [Score](/checks_guide/index.md#score) (risk level) of the flow, split between Network and Cybersecurity. |
| **Issues** | Why the flow has a score, see [Issues](#issues). |
| **CommunityId** | Standard flow identifier, to match the flow in other tools (Zeek, Suricata...). |
| **Actual / Peak / Average Throughput** | Speed now, highest and average, with a small chart of the last values. |
| **ASN**, **Sites**, **Exporters**, **Observation Point** | Autonomous system of each side (links to the AS hosts), sites and, for flows collected from NetFlow/sFlow, the exporter, next hop and interfaces (with a graph of the exporters). |
| **Process / Container** | Process, user and container information of each peer, when the flow comes from an agent such as nProbe with process monitoring. |
| **Payload** | First bytes of the payload when payload collection is on. |
| **Additional Flow Elements** | Extra fields sent by the flow exporter. |

More rows exist for specific protocols (SIP and RTP call quality, ICMP, IEC 60870-5-104, BitTorrent, SMB, STUN, WLAN...) and appear only when the flow uses them.

::: tip
Explain a flow with nAnalyst: with an nAnalyst license, an **Explain** button at the bottom right opens a side chat that already knows this flow.
:::

## What You Can Do With It {#what-you-can-do}

- **Judge a slow connection**: check **RTT Breakdown**, **Application Latency**, **TCP Packet Analysis** and goodput. Many retransmissions and a low goodput mean a lossy path.
- **Understand a score**: read **Issues** to see which checks raised the flow score and how to fix them.
- **Find out who the peers are**: follow the host, MAC and ASN links.
- **See similar traffic**: click the application, category or port to open the live flows with that filter.
- **Share the flow with other tools**: copy the **CommunityId** or a fingerprint.

## Issues {#issues}

![Issues](../../img/ui_guide/ui-flow_details-issues.png "Issues of a flow, with the HTTP rows below (details blurred)")

When the flow has a score, the **Issues** row lists each problem found:

| Column | Meaning |
|---|---|
| **Description** | Name of the check and where the issue comes from. |
| **Score** | Points the issue adds to the flow score. |
| **Info** | Details, e.g. the domain or certificate involved, and a link to the remediation text. |
| **Mitre Att&ck** | Technique and tactic of the [MITRE ATT&CK](https://attack.mitre.org) framework, linked to its page. |
| **Remediation** | Link to what to do about it. |
| **Actions** | The three buttons described below. |

## Actions {#actions}

### Exclude a Check {#disable-check}

The yellow bell (administrators) opens the **Exclude Check** dialog for that issue.

![Exclude Check](../../img/ui_guide/ui-flow_details-disable-check.png "Exclude Check dialog (hosts blurred)")

| Field | Meaning | Example |
|---|---|---|
| **Exclude for** | **Any host** turns the check off everywhere; the other options exclude only the client or the server of this flow. | Any host |
| **Delete Alerts** | Also delete the stored alerts that match the exclusion. | On |

**Exclude** saves the exclusion: the check is no longer run for the chosen hosts and no alert is raised. **Cancel** closes the dialog without changes. The exclusions can be reviewed in the checks configuration.

### Configure the Check {#configure-check}

The blue gear opens the configuration of the check in **Settings › Checks** (flow checks).

### Historical Alerts {#historical-alerts}

The blue warning triangle opens the stored alerts of the same check in the [Alerts Explorer](/ui_guide/alerts/alerts_list.md). It is hidden on view interfaces.

### Add a Host to a Custom Category {#host-rule}

Administrators see a **+** next to server names (TLS, DNS, HTTP). It opens a dialog to add the name to a custom category, to change how its traffic is classified. Save only after checking the category.

### Drop Flow Traffic {#drop-flow}

The **Drop Flow Traffic** button (administrators, inline interfaces only) asks for confirmation and then blocks the traffic of the flow. The row then shows the **Drop** verdict.

::: warning
Dropping a flow cuts a live connection. Confirm only if you are sure.
:::

Not shown on the test instance, described from the code: **Drop Flow Traffic** and the **+** custom category dialog.

## Protocol Tabs {#protocol-tabs}

When the flow uses an industrial or routing protocol, a tab bar appears above the table with **Overview** and the protocol view: **Modbus**, **S7Comm** and **Profinet** (Enterprise L; disabled with a reason when the flow has no data or the exporter does not send it) and **BGP**. Without these protocols there is only the Overview and no tab bar. Each tab shows the protocol details of the flow, such as the requests and responses of the Modbus server.

## Flow Not Found {#flow-not-found}

Flows are kept in memory only while active and a short time after. When the flow is gone, the page shows **Flow Not Found**: go back to **Live Flows** and open a current flow. If the flow disappears while the page is open, a red banner says it was purged. Use [Historical Flows](/ui_guide/flows/db_explorer.md) for flows stored in ClickHouse.

![Flow Not Found](../../img/ui_guide/ui-flow_details-not-found.png "Flow Not Found")

## Related Pages {#related-pages}
- [Live Flows](/ui_guide/flows/active_flows.md): the list of flows this page opens from.
- [Historical Flow Details](/ui_guide/details/db_flow_details.md): the same record for a stored flow.
- [Alert Details](/ui_guide/details/alert_details.md): the alert raised by a flow issue.
