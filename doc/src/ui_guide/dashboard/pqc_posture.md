---
title: "PQC Posture: Post-Quantum Cryptography Dashboard for TLS, QUIC, SSH and IPsec"
description: "See how much of your encrypted traffic is ready for quantum computers: post-quantum and hybrid key exchange, hosts to migrate, trends and a CBOM export."
outline: [2, 3]
---

# PQC Posture {#pqc-posture}

This dashboard shows how ready your network is for quantum computers. Today most encrypted connections (TLS, QUIC, SSH, IPsec) agree on their secret key with a classical algorithm. A future quantum computer could break it, so an attacker can record traffic now and decrypt it later. Post-quantum cryptography (PQC) closes this gap. The page answers "how many connections already use a post-quantum key exchange, and which hosts must I upgrade?".

| | |
|---|---|
| **Menu** | Dashboard › PQC Posture |
| **URL** | `/lua/pro/pqc_posture.lua` |
| **Available since** | ntopng 7.1 |
| **License** | Enterprise XXL |
| **Requirements** | Flows dump to ClickHouse enabled (`-F clickhouse`); not available on nEdge or Windows |

::: info
The numbers come from the flows stored in ClickHouse, so they cover the time range you choose, not only what is active now. Only flows whose handshake ntopng could read are classified: the others are counted as **Not Analysed**.
:::

![PQC Posture](../../img/ui_guide/ui-pqc_posture.png "PQC Posture dashboard")

## What You See {#what-you-see}

### Toolbar {#toolbar}

- **Time range**: a preset (**Last Hour**, **Last 6 Hours**, **Last Day**, **Last Week**, **Last Month**) or two dates you type, then **Apply**. The default is the last day.
- **Network**: show only the flows of one local network.
- **Post-Quantum State**: show only the flows in one state (see [Post-Quantum States](#states)).
- **Download CBOM (CycloneDX)**: downloads the cryptographic bill of materials, the list of the algorithms and protocols seen in the traffic, in CycloneDX format. Auditors use it to prove what cryptography you run.
- **⋮ menu**: the exports below.

The page and the exports follow the time range and the filters you set. When a filter is set, a chip and **Clear Filters** appear.

![Post-Quantum State filter](../../img/ui_guide/ui-pqc_posture-filter.png "Choosing a Post-Quantum State")

### Summary Tiles {#summary-tiles}

Four tiles at the top. A tile is red with a warning triangle when there is something to fix, green with a tick when there is nothing. Click a tile to open the list behind it in a new tab.

Non-PQ Flows
: Number of flows that do **not** use a post-quantum key exchange, and their share of all flows. Opens the [Historical Flows](/flow_dump/clickhouse/historical_flows.md) of those flows.

Active Non-PQC Hosts
: Local hosts that have a non post-quantum flow right now. Opens the Hosts list filtered on them. These are the first ones to migrate.

Local Clients
: Local hosts that started post-quantum protocol connections, and how many of them had non-PQ flows.

Local Servers
: Local hosts that accepted such connections, and how many of them had non-PQ flows.

### Distribution Charts {#charts}

Three donut charts, each one with its legend and percentages. Click a slice or a legend entry to open the historical flows of that value in a new tab.

Protocol Version
: The protocol version used (for example TLSv1.3, TLSv1.2, QUIC V-1, SSHv2). TLS 1.2 or older cannot use post-quantum key exchange: upgrade to TLS 1.3.

Key Exchange
: How the key was agreed. Green means safe, yellow partly, red not safe, light blue unknown. See the table below.

Negotiated Groups
: The exact algorithm chosen, for example `X25519MLKEM768` (hybrid post-quantum, green) or `x25519` (classical, red).

| Key Exchange | Meaning | What to do |
|---|---|---|
| **Cleartext** | No encryption at all. | Enable TLS, SSH or IPsec. |
| **Classical** | Only a classical algorithm: recorded traffic could be decrypted in the future. | Upgrade client and server software. |
| **Client PQ-Ready** | The client offered a post-quantum algorithm but the server did not choose it. | Upgrade the server. |
| **Hybrid** | A classical and a post-quantum algorithm together. Resists quantum computers. | Nothing. |
| **PQ** | Post-quantum algorithm only. Resists quantum computers. | Nothing. |
| **Not Analysed** | The connection is encrypted but the handshake was not read (or not seen). | Nothing to do: it is not known. |

### Trends {#trends}

![Trends](../../img/ui_guide/ui-pqc_posture-trend.png "Trend of the key exchange, hourly")

A line chart of the flows over time, to see if you are improving. Two button groups control it:

- **Trend of**: what is counted. **PQ vs Non-PQ** (default), **Key Exchange**, **Protocol Version**, **Negotiated Group** or **Cipher Suite**.
- **Aggregation**: the size of each point: **15 Minutes**, **Hourly**, **Daily**, **Weekly** or **Monthly**. It is chosen from the time range (about 100 points at most) and you can change it.

Click a point to open, in a new tab, the historical flows of that line.

### Top Talkers {#top-talkers}

![Top talkers](../../img/ui_guide/ui-pqc_posture-tables.png "Top talkers without and with post-quantum key exchange")

Two tables, side by side. Each row is a pair of a client and a server.

- **Top Talkers Without Post-Quantum Key Exchange** (red lock): the pairs to migrate first.
- **Top Talkers With Post-Quantum Key Exchange** (green lock): the pairs that are already safe.

Columns: **Actions**, **Client**, **Server**, **Flows** (click the title to sort). The name is the host name when known, the IP address in a tooltip. Click a name to open the flows of that host in the same state. The table toolbar has the rows per page, the columns menu, refresh and the show/hide eye. Pages are at the bottom.

## What You Can Do With It {#what-you-can-do}

- Find how much traffic is not quantum-safe: look at **Non-PQ Flows** and its percentage.
- Find what to upgrade first: open **Active Non-PQC Hosts** and the red top talkers table.
- Tell a client problem from a server problem: **Client PQ-Ready** means the server is the one to upgrade.
- Show progress to management: open **Trends** with **PQ vs Non-PQ** over a month.
- Prove compliance: download the CBOM.

## Actions {#actions}

### Export Menu {#export-menu}

![Export menu](../../img/ui_guide/ui-pqc_posture-menu.png "The export menu")

The **⋮** menu downloads a file of what you see (same time range and filters):

| Item | File |
|---|---|
| **Export Flows (CSV)** | The flows, one row each. |
| **Export Trend (CSV)** | The trend chart data, for the **Trend of** and **Aggregation** you selected. |
| **Export Trend (JSON)** | The same, as JSON. |

**Download CBOM (CycloneDX)** is the button next to the menu.

### Row Action {#row-action}

The magnifier icon of a top talkers row opens the historical flows of that client and server pair, with the post-quantum state of its table, in a new tab.

## Post-Quantum States {#states}

The **Post-Quantum State** filter and the historical flows use these states:

| State | Meaning |
|---|---|
| **Cleartext** | The flow is not encrypted. |
| **Encrypted (not analysed)** | Encrypted, handshake not analysed: key exchange unknown. |
| **Classical (client did not offer PQ)** | The client offered no post-quantum group. |
| **Classical (server did not choose PQ)** | The client offered one, the server did not choose it. |
| **Classical** | No post-quantum group offered or chosen. |
| **PQ offered (server unknown)** | The client offered one, the server answer was not seen. |
| **Hybrid PQ** | Classical and post-quantum together. |
| **Post-quantum** | Post-quantum only. |
| **Encrypted (handshake not seen)** | The handshake was not captured (for example the flow started earlier). |

## Related Pages {#related-pages}

- [Asset Details](/ui_guide/details/asset_details.md#tab-pqc): the PQC status of one device.
- [Historical Flows](/flow_dump/clickhouse/historical_flows.md): the flows behind every chart and tile.
- [Assets Inventory](/ui_guide/if_stats/assets.md): hosts tagged **Non-PQC Compliant**.
