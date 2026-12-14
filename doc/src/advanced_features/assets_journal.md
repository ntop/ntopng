---
title: "Assets Journal"
description: "The assets inventory keeps the current state of the hosts seen on the network. The assets journal records how that state has changed over time:"
outline: [2, 3]
lastUpdated: 2026-11-26T12:33:03+01:00
---

<a id="assetsjournal"></a>

# Assets Journal {#assets-journal}

The assets inventory keeps the current state of the hosts seen on the
network. The **assets journal** records how that state has changed over time:
one entry for every event (an asset created or deleted, a field changed, a tag
added or removed), with **who** caused it and **why**.

::: info
This feature is available only from Enterprise L license, with the assets
inventory enabled.
:::

The journal is enabled by default. It can be disabled from *Settings >
Preferences > Behaviour Analysis* (section *Assets*), with the *Enable Assets Journal*
preference. When it is enabled a *Baseline* entry is written for every asset
already in the inventory; while it is disabled nothing is recorded, and when it
is enabled again a new *Baseline* is written.

## Viewing the Journal {#viewing-the-journal}

The journal is shown in two places:

- The *Journal* tab of the *Assets Inventory* page (*Network* menu, see
  [Assets Inventory](/ui_guide/if_stats/assets.md)): the events of all the assets of the selected interface.
- The *Journal* tab of the details page of an asset: the events of that asset
  only.

![Journal tab of the Assets Inventory page](../img/assets_journal_inventory.png "The Journal tab of the Assets Inventory page")

![Journal of a single asset](../img/assets_journal_asset_details.png "The Journal tab of the details page of an asset")

Each row is an event, newest first:

- **Time**: when the event happened.
- **Asset**: the asset (only in the *Assets Inventory* page): its name, or its
  IP address. Click it to open its details. An event about several assets at
  once (e.g. all of them deleted) is a single event, shown as *Host Assets* or
  *SNMP Devices*.
- **Action**: *Baseline*, *New*, *Update*, *Delete* or *Note* (see below).
- **About**: what has changed, e.g. *MAC address*, *DNS name*,
  *TCP fingerprint*, *Operating System* or *Tag*. Empty when the event is
  about the asset as a whole.
- **Who**: `ntopng` for the events detected automatically, otherwise the
  user that caused the event (e.g. `admin` for a tag set by hand).
- **Event**: what happened and why (see [Causes]). For an event seen in the
  traffic, it shows the flow (connection) where it has been seen.

By default the last month is shown: choose another time interval with the
selector above the table and click *Apply*. The table can be searched (the
IP of the asset, the user, the action, the subaction and the values of the
event), and the columns shown can be
chosen with the eye icon.

The tabs are enabled only when the journal is enabled (see above): otherwise
they are disabled, and a tooltip says how to enable it. Without an Enterprise L
license the tooltip says that an upgrade is needed.

## Entries {#entries}

Every entry has:

- **Event time**: when the event happened (epoch).
- **Created time**: when the entry has been written (epoch).
- **Who**: `ntopng` for the events detected automatically, otherwise the
  name of the user that caused the event from the GUI or the REST API.
- **Action**: see below.
- **Subaction** (*About* in the GUI): what the entry is about: `os` (the
  Operating System tags), `tag` (the other tags), `vlan` (a VLAN added
  to the asset, see below), the name of the field (`ip`, `mac`,
  `dhcp_fingerprint`, `dns_name`,
  `dhcp_name`, `mdns_name`, `mdns_txt_name`, `netbios_name`; `kerberos_name`
  only in the entries written by older versions),
  `tcp_fingerprint` (the TCP fingerprints of the host),
  `usernames` (the usernames of the host), empty for the asset as a whole
  (Baseline, New, Delete, Manual).
- **Asset**: the interface id, the type of the asset (`host`) and its key,
  as in the assets inventory.
- **Message**: what happened, and its cause.

Actions:

- **Baseline**: the asset was already in the inventory when the journal has
  been enabled (one entry per asset, no details).
- **New**: the asset has been created. The entry is followed by one *Update*
  entry for each field with a value (except the IP address, the identity of
  the asset) and for each tag of the new asset.
- **Update**: one property of the asset changed or has been added/removed (i.e.
  a new tag has been set or a fingerprint changed).
- **Delete**: the asset has been deleted. When several assets are deleted at
  once (all the assets, the ones not seen for a while), there is a single
  entry with their number, not one per asset.
- **Manual** (*Note* in the GUI): a free text note, written by a user or by an integration.

The fields of the host assets currently recorded are: IP address, MAC
address, DHCP fingerprint, DNS name,
DHCP name, mDNS name, mDNS TXT name, NetBIOS name, the TCP fingerprints, the usernames and the tags. The name of the
host is not recorded, as it is derived from the other names of the host (DNS,
DHCP, mDNS, ...).

The Kerberos machine account of a host (e.g. `ws1$@corp.local`) is shown in
the host details only: it is not stored in the asset, and is never the name
of the asset. The value stored by older versions is kept (and shown in the
asset details), but it is no longer updated.

The names of a host, as recorded by its asset:

- **DHCP name**: the name sent by the host in its latest DHCP request, so a
  device renamed is seen with its new name, e.g.
  `Update DHCP name from "old-name" to "new-name": <flow>`.
- **mDNS name**, **mDNS TXT name** (the friendly name of the device, `nm=`
  key of an mDNS TXT record) and **NetBIOS name**: the name of the first flow
  of the host that carries one, lowercased. ntopng keeps the first name as these names can
  also be learnt from replies about other hosts (e.g. a NetBIOS name server
  answering a query).

Host names are case insensitive: a change of case only is not recorded.

The usernames are the users seen in the traffic of the host, each with the
protocol it has been seen with (e.g. `alice@corp.local (Kerberos)`, the
client of a Kerberos authentication accepted by the KDC). A host keeps the 3
most recent ones: a new one replaces the one seen least recently. Each username
added or removed has its own entry and cause. An asset seen on several VLANs
has the usernames of the hosts of all its VLANs.

The TCP fingerprints describe the TCP/IP stack of the host, as seen in the
connections it opens (the first packet, SYN). The same device can show more
than one: the window or the options of its connections can change with the
application, and an IP address shared by several devices (NAT, virtual
machines) shows the stacks of all of them. The host shows the fingerprint of
its latest connection, and its operating system is the one of that
fingerprint; the asset keeps the fingerprints seen on the host over time, up
to 6 per VLAN (a new one replaces the one seen least recently). Each
fingerprint added or removed has its own entry and cause, e.g.
`Add TCP fingerprint 2_64_64240_789c1d1f: <flow>`. A fingerprint seen only
briefly, between two updates of the asset, can be missed.

The VLAN is not a field: an asset is one IP address, with all the VLANs where
it has been seen. When the IP address is seen on a new VLAN, an *Update* entry
(`vlan`) tells it, e.g. `Add VLAN 188: <flow>`. When its VLANs report
different MAC addresses, the MAC address of the asset is cleared
(`Clear MAC address (was ...)`), see [Assets Inventory](/ui_guide/if_stats/assets.md).

## Causes {#causes}

The message always tells the cause of the event, with all the information
available. An event caused by the traffic reports the flow it has been seen in,
with the interface that has seen it (with a view interface, the viewed
interface the flow belongs to):

```text
New asset: UDP 192.168.1.93:51409->192.168.1.1:53 eth0 (0)
Set MAC address to "10:13:31:F1:39:76": UDP 192.168.1.93:51409->192.168.1.1:53 eth0 (0)
Add tag 0 (0x00) DNS Server: UDP 192.168.1.93:52340->192.168.1.1:53 eth0 (0) [DNS]
Add tag 13 (0x0d) Non-PQC Compliant: risk Non PQC Compliant Flow - TCP 192.168.1.93:61562->92.122.247.92:443 eth0 (0) [TLS]
Add TCP fingerprint 2_64_64240_789c1d1f: TCP 172.16.1.137:39970->116.203.142.127:80 eth0 (0) [HTTP.ntop]
Remove tag 31 (0x1f) Windows: replaced by tag 28 (0x1c) Linux, Linux (TCP Fingerprint) - TCP 172.16.1.137:39970->116.203.142.127:80 eth0 (0)
Add username dave@corp.local (Kerberos): UDP 10.0.0.5:50012->10.0.0.1:88 eth0 (0) [Kerberos]
Update DHCP name from "old-name" to "new-name": UDP 192.168.4.60:68->255.255.255.255:67 eth0 (0) [DHCP]
Set mDNS name to "my-laptop": UDP 192.168.5.10:5353->224.0.0.251:5353 eth0 (0) [MDNS]
Remove username alice@corp.local (Kerberos): replaced by dave@corp.local (Kerberos) - UDP 10.0.0.5:50012->10.0.0.1:88 eth0 (0) [Kerberos]
```

A flow is shown as `<protocol> <client>-><server> <interface name> (<interface id>) [<application>]`,
the application only when it is known. When the cause has an evidence other
than the flow (the risk of a tag bound to a risk, the fingerprint or the
User-Agent an Operating System has been learnt from) the evidence comes first,
followed by a dash (`-`) and the flow.

The flow of a *New* entry is the first flow of the host (the one that has
created it), shown without application, as it was not yet known when the host
has been created.

The other causes:

| Event | Example |
|---|---|
| Tag set or unset by a user on a host | `Add tag 41 (0x29) Servers: manually set` |
| Tag deleted | `Remove tag 41 (0x29) Servers: the tag has been deleted` |
| Tag expired (see :ref:`Asset Tag Expiration (TTL) <AssetTagsTTL>`) | `Remove tag 8 (0x08) SSH Server: TTL (30 days) expiration, last seen on 01/10/2026 10:00:00` |
| Tag of a host in the network configuration | `Add tag 0 (0x00) DNS Server: from network configuration` |
| Name resolved by ntopng | `Set DNS name to "www.example.com": reverse DNS lookup by ntopng` |
| Asset deleted by a user | `Asset deleted` |
| All the host assets deleted by a user | `Assets deleted (1250): all the host assets of the interface` |
| All the SNMP devices deleted by a user | `Assets deleted (12): all the SNMP devices` |
| Assets not seen for a while deleted | `Assets deleted (37): not seen since 01/09/2026 00:00:00` |
| Duplicated asset deleted | `Asset deleted: duplicate of asset 0_192.168.1.10@0 (same IP address and VLAN)` |
| Assets of an older version converted at startup (see :ref:`Assets`) | `Assets recorded per VLAN by an older version (6) converted into one asset per IP address (3)` |
| Assets imported | `New asset: imported` |

## Storage {#storage}

The entries are stored in the `assets_journal` table, in ClickHouse when
available, otherwise in the SQLite database of the interface.

With ClickHouse the entries are kept for the number of days of the *Assets
Journal Retention* preference (*Settings > Preferences > ClickHouse*, default
365 days): the check runs daily and deletes the entries, notes included,
written before then (see [Flows/Alerts Data Retention](/ui_guide/admin/preferences.md#data-retention)). The journal of an asset
older than that starts with its oldest entry still kept, without its
*Baseline* or *New* entry. The ClickHouse database size limit never deletes
entries of the journal. The instances of ntopng sharing a ClickHouse database
share the journal too: the instance with the shortest retention deletes the
entries of all of them. With SQLite the entries are kept until their assets
are deleted.

When a user deletes assets from the inventory, their entries are deleted too, and
only the entry reporting the deletion (with the user who did it) is kept:

- deleting an asset deletes its entries;
- deleting the assets not seen since a date deletes their entries;
- deleting all the assets (or all the SNMP devices) deletes the whole journal
  of those assets of the interface.

The confirmation dialog of each deletion tells it. A duplicated asset deleted
by ntopng keeps its entries, as its history is the one of the asset kept.
When the assets recorded
per VLAN by an older version are converted (see [Assets Inventory](/ui_guide/if_stats/assets.md)), their entries
move to the asset of their IP address.

Besides the *Journal* tabs (see [Viewing the Journal]), the entries of an
asset can also be read with SQL, e.g. with ClickHouse:

```sql
SELECT event_time, who, action, subaction, message_id, message_values, message
FROM ntopng.assets_journal
WHERE ifid = 0 AND key = '0_192.168.1.1@0'
ORDER BY event_time, created_time
```

The messages are stored as a template (`message_id`) and its values
(`message_values`, JSON), and shown in the language of the user; free text
notes are stored in `message`.

## Lua API {#lua-api}

The journal can be read and written by Lua code (e.g. by integrations) with the
`assets_journal` module (`pro/scripts/lua/modules/assets_journal.lua`):

- `assets_journal.get(ifid, key, from, to)`: the entries of an asset in a
  time interval (epochs in seconds, both ends included), oldest first,
  with the text of their messages.
- `assets_journal.add(entry)` and `assets_journal.addBatch(entries)`:
  write one or more entries. They can be called concurrently, never raise an
  error, and do nothing while the journal is disabled. An entry has an
  `action` (`assets_journal.actions`), an optional `subaction` (e.g. the
  name of the integration), and either a free text `message` or a template
  (`message_id`, `message_values`).

An entry written by an integration:

```lua
local assets_journal = require "assets_journal"

assets_journal.add({
   ifid = 0,
   key = "0_192.168.1.1@0",
   who = assets_journal.currentUser(), -- "ntopng" outside of a request
   action = assets_journal.actions.manual,
   subaction = "wazuh",
   message = "Moved to the server room",
})
```
