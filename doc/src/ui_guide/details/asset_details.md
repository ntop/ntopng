---
title: "Asset Details: Device Inventory Record, Tags, Ports and Change Journal"
description: "Everything the asset inventory knows about one device: addresses, OS, tags, open server ports, SNMP switch port, Wazuh data and its change journal."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "journal|Journal", "pqc|PQC Status", "vulnerabilities|Vulnerabilities"]
filter_syntax: value
filters: ["status|Status|", "site_id|Site|", "label|Tag|", "wazuh_available|Wazuh|", "host|Host|"]
---

# Asset Details {#asset-details}

The full record of one device (asset) of the [Assets Inventory](/ui_guide/if_stats/assets.md). It answers "what is this device, where is it plugged in, what does it offer on the network and what changed on it?". It is part of passive asset discovery: the data comes from the traffic, with no agents or scans.

| | |
|---|---|
| **Menu** | Network › Assets Inventory, then the boxes button or the ⤢ icon of a row |
| **URL** | `/lua/pro/asset_details.lua?serial_key=<asset key>&ifid=<interface id>` |
| **Available since** | ntopng 6.4 |
| **License** | Enterprise M and up; the **Journal** tab needs Enterprise L |
| **Requirements** | Assets Inventory enabled in **Settings › Preferences › Behaviour Analysis**; the asset exists on the interface |

::: info
Without Enterprise M the page redirects to the home page; without an asset key it goes back to the Assets Inventory list. If the asset is not in your allowed networks its name is not shown.
:::

![Asset Details](../../img/ui_guide/ui-asset_details.png "Asset Details, Overview tab (addresses, names and MAC blurred)")

## What You See {#what-you-see}

The title shows the Assets Inventory link and the name of the asset (the alias, or its name or address). The back arrow on the right returns to the list. Below it two tabs: **Overview** and **Journal**.

## What You Can Do With It {#what-you-can-do}

- **Identify a device**: name, MAC address, device type, vendor, model and operating system.
- **Know if it is up**: the **Status** badge and the **First Seen** and **Last Seen** times.
- **Find where it is plugged in**: the switch and port row (SNMP).
- **See what it serves**: the TCP and UDP server ports, each with a link to the stored flows.
- **Classify it**: administrators edit its tags.
- **Audit it**: the **Journal** tab lists every change.

## Actions {#actions}

### Edit Tag {#edit-tag}

![Edit Tag](../../img/ui_guide/ui-asset_details-edit-tag.png "Edit Tag dialog")

Administrators only. Click a tag in the **Tags** row to open **Edit Tag**.

| Field | Meaning | Example |
|---|---|---|
| **Tag** | Name of the tag (read only). | DNS Server |
| **Tag Color** | Color of the tag badge. | blue |
| **Tag Description** | Free text. | Resolvers of the office |
| **Applications**, **Flow Risks**, **TTL** | Enterprise L only: applications and flow risks that give the tag, and its time to live. | |

**Save** applies the change to the tag everywhere it is used, not only on this asset. **Cancel** or the X closes the dialog with no change.

### Remove Tag {#remove-tag}

Administrators only. A tag you created has an x on its badge (tags set by ntopng itself cannot be removed). It opens a confirmation, "Remove tag ...?": the tag is removed from this asset and from all its hosts (the same address on every VLAN). **Cancel** keeps it.

### Remove VLAN {#remove-vlan}

Administrators only. When the asset was seen on several VLANs, the VLAN badges of hosts that are no longer active have an x. It opens a confirmation: the data of that VLAN (last seen, MAC address, usernames, TCP fingerprints) is removed from the asset, while the rest (names, server ports) is kept. If the host comes back, the VLAN is added again.

::: warning
Removing a VLAN or a tag changes the inventory and cannot be undone.
:::

## Overview Tab {#tab-overview}

A card with one row per piece of information. A row is shown only when the asset has that data.

| Row | Meaning |
|---|---|
| **Status** | **Online** or **Offline**. An **SNMP** badge links to the SNMP device when the address is a known SNMP device; a bolt icon means a DHCP fingerprint was seen. |
| **IP Address** | The address. When the asset is online the icon opens the live [host page](/ui_guide/details/host_details.md); with flows in ClickHouse the stream icon opens the stored flows of the address. |
| **VLANs** | Only on VLAN networks: green badge for an active VLAN (click to open its live host), gray when the host is not active. |
| **Network** | The local network of the address; click to list its hosts. |
| **Name** | The name of the asset. |
| **MAC Address** | The hardware address, with its alias if set. The arrows icon opens the [MAC page](/ui_guide/details/mac_details.md) while the MAC is active. |
| **Device Type**, **Manufacturer**, **Model**, **OS** | What the device is, from MAC vendor, fingerprints and traffic. |
| **First Seen**, **Last Seen** | Date and how long ago. |
| **Tags** | Labels such as DNS Server or Linux, see [Edit Tag](#edit-tag). |
| **Switch IP** | The SNMP switch and port where the device was learned (links to the SNMP device and port), a **Trunk** badge for trunk ports, and "Also seen on N more switch ports". |
| **Additional Host Names** | Names from other sources (DNS, HTTP, DHCP...). |
| **Usernames** | Users seen on the device, with the protocol. |
| **TCP Fingerprints** | Fingerprints of its TCP stack, used to guess the OS. |
| **TCP Server Ports**, **UDP Server Ports** | Ports where the device acts as server, with the service name; the stream icon (ClickHouse) opens the flows of that port. |
| **Endpoint Security** | With the [Wazuh integration](/third_party_integrations/wazuh.md#security-events-of-hosts): its vulnerable services reached from outside, the security events of the address in the last 24 hours and its open [vulnerabilities](/third_party_integrations/wazuh.md#vulnerabilities), by severity, as on the [host page](/ui_guide/details/host_details.md#tab-overview). |

A second card, **Wazuh**, appears when the asset was merged with Wazuh data (**Merge Assets from Wazuh** in the Assets Inventory): agent status and version, last keep-alive, OS, CPU, memory and open ports, and a **Network Interfaces** table with state and traffic.

## Journal Tab {#tab-journal}

![Journal](../../img/ui_guide/ui-asset_details-journal.png "Journal tab")

The history of the changes of this asset in a time range (choose it at the top, then **Apply**): **Event Time**, **Recorded Time**, **Action** (New, Update...), **About** (the field that changed), **Who** and the **Event** text. The table toolbar has rows per page, columns, refresh and search. The tab is disabled, with a tooltip, unless you have Enterprise L and the journal is enabled in **Preferences › Behaviour Analysis**. See also [Assets Journal](/advanced_features/assets_journal.md).

## PQC Status Tab {#tab-pqc}

Since 7.1. The tab shows how this asset uses post-quantum cryptography (PQC): the key exchange of its TLS, QUIC, SSH and IPsec connections, as a client and as a server. It answers "can this device protect its traffic against future quantum computers, and what must I upgrade?". The network-wide view is the [PQC Posture](/ui_guide/dashboard/pqc_posture.md) dashboard.

The tab appears only for assets tagged **Non-PQC Compliant** (they have at least one flow without post-quantum key exchange) and needs flows stored in ClickHouse.

![PQC Status](../../img/ui_guide/ui-asset_details-pqc.png "PQC Status tab")

**Toolbar.** A time range (preset or two dates, then **Apply**; the default is **Last Month**) and the **Acknowledge** button.

Acknowledge
: Administrators only. Marks the PQC status of the asset as known, for example when the device cannot be upgraded. It adds the tag **PQC_Acknowledged** to the asset; the red tiles turn green. Click again (**Acknowledged**) to remove it. Other users only see a green **Acknowledged** badge.

**Tiles.** **Non-PQ Flows As Client** and **Non-PQ Flows As Server** count the flows of the asset without post-quantum key exchange in the time range. Red with a triangle when above zero (and not acknowledged), green with a tick otherwise. Click a tile to open the [Historical Flows](/flow_dump/clickhouse/historical_flows.md) of those flows in a new tab.

**Charts.**

Top Non-PQ Processes
: The programs on the asset behind the non-PQ flows (for example `node` or `python3.12`). The process to upgrade is the biggest slice. "Unknown process" means the process is not known.

Negotiated Groups
: The key exchange algorithms in use (for example `X25519MLKEM768` is hybrid post-quantum, `x25519` is classical).

**Tables: As Client and As Server.**

![PQC tables](../../img/ui_guide/ui-asset_details-pqc-tables.png "The As Client and As Server tables")

- **As Client**: connections started by the asset. The client software decides if a post-quantum key exchange is offered.
- **As Server**: connections accepted by the asset. The server software decides if one is chosen. It also shows the **Server Port**.

Each row is a group of similar flows:

| Column | Meaning |
|---|---|
| **Actions** | The magnifier opens the historical flows of the row in a new tab. |
| **Protocol** | TLS, QUIC, SSH or IPSec. |
| **Process** | The program, with a **G** link to ask Google what it is. |
| **SNI** | The server name asked by the client (TLS and QUIC). |
| **Version** | The protocol version, with a lock: green is current, yellow is current but not post-quantum, red is outdated. |
| **Negotiated Group** | The key exchange algorithm, with the same colored lock. |
| **State** | The post-quantum state of the flows, see [PQC Posture](/ui_guide/dashboard/pqc_posture.md#states). |
| **Server Port** | The port of the server (As Server table only). |
| **Flows**, **Peers** | How many flows and how many different remote hosts. |
| **Sent**, **Received** | Traffic in the two directions. |
| **Last Seen** | When the last flow of the group ended. |

![State filter](../../img/ui_guide/ui-asset_details-pqc-state.png "Filtering by Post-Quantum State")

Above each table, **State** and **Process** filters narrow the rows (the charts follow). A non-PQ row tells what to do: not encrypted, enable TLS, SSH or IPsec; client or server to fix, upgrade the software or library of the asset (for example OpenSSL 3.5 or OpenSSH 9.0 or newer) and enable a hybrid group; or nothing to fix on this asset when the other end does not support post-quantum.

## Vulnerabilities Tab {#tab-vulnerabilities}

Since 7.1. The open vulnerabilities (CVEs) that the security sources found on this device, grouped by software
package. Today the source is Wazuh: the tab needs Enterprise L, ClickHouse and the Wazuh indexer set in
**Settings › Preferences › External Integrations** (see [Vulnerabilities](/third_party_integrations/wazuh.md#vulnerabilities)).
Otherwise the tab is disabled, with a tooltip that says why. ntopng copies the vulnerabilities once an hour.

| Column | Meaning |
|---|---|
| **Package**, **Version** | The installed software package with vulnerabilities, and its version. |
| **Source** | The tool that reported them (Wazuh). |
| **Critical**, **High**, **Medium**, **Low**, **Unknown** | How many vulnerabilities of each severity; Unknown when the source gives no score. |
| **Total**, **Max Score** | All the vulnerabilities of the package, and the highest CVSS score (0-10) among them. |

The packages with the most critical vulnerabilities come first; click a column title to sort by it, and use **Search** to
find a package or a CVE. The arrow at the left of a package opens its vulnerabilities, the highest score first:
**Vulnerability** (the CVE, which opens its page on cve.org in a new tab), **Severity**, **Score**, **Fixed In** (the
first version of the package without it, when known), **Published** and **Detected** (when Wazuh found it on this
device).

The same list for all the machines, with a filter by machine, is the
[Vulnerabilities tab](/ui_guide/alerts/wazuh_alerts.md#tab-vulnerabilities) of Wazuh Alerts.

Tip: often the most vulnerable package is an old Linux kernel left installed next to the one in use: removing it
clears thousands of CVEs at once.

## Related Pages {#related-pages}

- [Assets Inventory](/ui_guide/if_stats/assets.md): the list of all assets.
- [PQC Posture](/ui_guide/dashboard/pqc_posture.md): post-quantum readiness of the whole network.
- [Host Details](/ui_guide/details/host_details.md): the live host of an online asset.
- [MAC Details](/ui_guide/details/mac_details.md): the layer 2 device behind the asset.
