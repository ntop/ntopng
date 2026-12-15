# Assets journal (design)

## Goal

A journal of what happens to the assets: one entry per event, reporting a
change (the difference), not the state of the asset.

- One row per event.
- Every change of a field of an asset gives an event. The first version
  covers the host assets and some of their fields (see "Fields"); the code is
  ready for all the fields and for the other types of assets.
- Each entry tells when the event happened, who caused it (ntopng or a user),
  the kind of action, the asset, and a message as precise as possible: for an
  event caused by traffic, the flow (and the interface that saw it); otherwise
  the cause (TTL expiration, configuration, user, ...).
- Entries can also be written by other code (e.g. external integration) and,
  manually, by the users (free text).
- The entries are deleted with their assets, when a user deletes them (see
  "Deletion"), and, on ClickHouse only, after the retention days of the
  journal (see "Retention").
- The entries are read by time interval: of one asset, or of all the assets of
  an interface, optionally filtered by action, who and subaction (see "GUI").
- ClickHouse and SQLite.

Decisions:

| Topic | Decision |
|---|---|
| Assets | Host assets first; the other types (MAC devices, SNMP devices, ...) later, with no change to the table or to the generic code |
| Granularity | One row per changed field; one row per item for lists (each tag, each server port) |
| Who | `ntopng` for automatic events; the username for events caused from the GUI or the REST API |
| Actions | `Baseline`, `New`, `Update`, `Delete`, `Manual` (see "Actions") |
| Timestamps | Two, in seconds (32 bits): when the event happened, and when the entry has been written |
| Message | A template with values (localized when read), or a plain text (stored and shown as is) |
| Flows | Every event caused by traffic reports the flow and the interface that saw it, and the evidence of the change (see "Causes") |
| Interfaces | Packet and ZMQ interfaces, with and without view interfaces |
| Writers | A generic Lua function (single entry and batch), used by the assets code, by the REST handlers, and by any other code (e.g. Wazuh). Concurrent calls are supported |
| Queries | By time interval, of one asset or of all the assets of an interface; optional filters (action, who, subaction) |
| Retention | ClickHouse: a preference, 365 days by default (see "Retention"); SQLite: none. Also deleted with their assets (see "Deletion") |
| License | Enterprise L or above |
| Preference | "Enable Assets Journal", enabled by default (it also requires the assets inventory) |

## Table

`assets_journal`

| Column | ClickHouse | SQLite | Content |
|---|---|---|---|
| `ifid` | `UInt8` | `INTEGER` | Interface of the asset |
| `asset_type` | `LowCardinality(String)` | `TEXT` | Type of the asset (`host`, later `mac`, `snmp`, ...) |
| `key` | `String` | `TEXT` | Key of the asset, as in the `assets` table (e.g. `2_192.168.1.20@0`); empty for an entry about several assets at once (`Delete`, `Update`) |
| `event_time` | `DateTime` | `INTEGER` (epoch, seconds) | When the event happened |
| `created_time` | `DateTime` | `INTEGER` (epoch, seconds) | When the entry has been written |
| `who` | `String` | `TEXT` | `ntopng`, or the username |
| `action` | `LowCardinality(String)` | `TEXT` | See "Actions" |
| `subaction` | `LowCardinality(String)` | `TEXT` | What the entry is about, see "Subactions" |
| `message_id` | `LowCardinality(String)` | `TEXT` | Template of the message (i18n key), empty for a plain text |
| `message_values` | `String` | `TEXT` | Values of the template, as JSON |
| `message` | `String` | `TEXT` | Plain text, when there is no template |
| `ntopng_instance_name` | `LowCardinality(String)` | - | As in the `assets` table |

ClickHouse:

```sql
CREATE TABLE IF NOT EXISTS `assets_journal` (
  `ifid` UInt8,
  `asset_type` LowCardinality(String),
  `key` String,
  `event_time` DateTime,
  `created_time` DateTime,
  `who` String,
  `action` LowCardinality(String),
  `subaction` LowCardinality(String) DEFAULT '',
  `message_id` LowCardinality(String),
  `message_values` String DEFAULT '',
  `message` String DEFAULT '',
  `ntopng_instance_name` LowCardinality(String)
) ENGINE = MergeTree()
PARTITION BY toYYYYMMDD(`created_time`)
ORDER BY (`ifid`, `key`, `event_time`);
```

SQLite (in `alert_store_schema.sql`, next to the `assets` table):

```sql
CREATE TABLE IF NOT EXISTS assets_journal (
  rowid INTEGER PRIMARY KEY AUTOINCREMENT,
  ifid INTEGER NOT NULL,
  asset_type TEXT NOT NULL,
  key TEXT NOT NULL,
  event_time INTEGER NOT NULL,
  created_time INTEGER NOT NULL,
  who TEXT NOT NULL,
  action TEXT NOT NULL,
  subaction TEXT NULL,
  message_id TEXT NULL,
  message_values TEXT NULL,
  message TEXT NULL
);
CREATE INDEX IF NOT EXISTS assets_journal_i_key_time
  ON assets_journal (ifid, key, event_time);
```

Notes:

- On ClickHouse the table is partitioned by day, for its retention (see
  "Retention"). The partition is on `created_time`, that never goes back in
  time, rather than on `event_time`.
- The entries of an asset are deleted with the asset, apart from the
  `Delete` entry of the deletion (see "Deletion"). The entries of the assets recorded
  per VLAN by an older version move to the key of the asset of their IP when
  those assets are converted (see "VLANs").
- The cluster schema (`db_schema_clickhouse_cluster.sql`) has the same table
  with `ON CLUSTER` and `ReplicatedMergeTree`.
- The times are in seconds (32 bits): milliseconds are not needed to read the
  journal, and the entries written together (e.g. a `New` entry and the
  fields of the new asset) have the same times anyway (see "Host assets").

## Actions

| Action | When | Who |
|---|---|---|
| `Baseline` | The journal starts (first time, or enabled again): one entry per asset already there. Message: "Asset already in the inventory when the journal has been enabled", no details | `ntopng` |
| `New` | An asset is created. One entry for the creation itself, with the flow that created the host of the asset (see "Causes"), then one entry for each field with a value and for each tag of the new asset, with their details (`Update` action, same event time) | `ntopng` |
| `Update` | A field of an asset changes, automatically or by a user | `ntopng` or the user |
| `Delete` | An asset is deleted: by ntopng (e.g. not seen for too long) or by a user. Several assets deleted at once (all the host assets or SNMP devices of the interface, the ones not seen since a time) are a single entry with no key and their number ("Assets deleted (1250): all the host assets of the interface"), not one per asset, which would only flood the journal (issue #11206). The deletion of a single asset (by a user, a duplicate) keeps its own entry | `ntopng` or the user |
| `Manual` | A free text written by a user (e.g. "Asset removed from the network because too old") | The user |

## Subactions

What an entry is about (`subaction`), to filter the entries (e.g. the history
of the Operating System or of the MAC address of an asset):

| `subaction` | Entries |
|---|---|
| empty | The asset as a whole: Baseline, New (the creation), Delete, Manual |
| `os` | The Operating System: its tags (27-31, `asset_tags.os_tags`) |
| `tag` | The other tags |
| `vlan` | A VLAN added to the asset (`vlan_added`): the VLAN is not a field, see "VLANs" |
| `tcp_fingerprint` | A TCP fingerprint added to or removed from the asset (list field `tcp_fingerprints`), and the field `tcp_fingerprint` of the entries written before it was a list |
| `server_ports` | A server port added to the asset (`json_info.server_ports`), see "Server ports" |
| `<field>` | A field of the asset: its name (`ip`, `mac`, `dhcp_fingerprint`, `dns_name`, `dhcp_name`, `mdns_name`, `mdns_txt_name`, `netbios_name`, and `kerberos_name` in the entries written before it left the assets; later `network`, `gateway_mac`, `model`, `device_type`, `manufacturer`, `ssid`, `router`, `snmp_*`, `switch_*`, `custom`) |

The field entries take the `name` of the field in `assets_journal.host_fields`
(or its `subaction`, e.g. `os` for `os_type`), so a new field has its
subaction without other changes. The entries written by other modules can use
their own values.

## Messages

A message is either:

- a **template** (`message_id`, an i18n key) with its **values**
  (`message_values`, JSON), localized when the entries are read. Used by
  the assets code;
- or a **plain text** (`message`), stored and shown as is: free text of the
  users (`Manual`), and any caller that prefers to pass the final text.

The message must always have as much information as possible about the
event (see "Causes"). Tags are reported with their id in decimal and in
hexadecimal, and their name. The cause is part of the values: a template with
its own values for the causes known to Lua (TTL, user, configuration, ...),
or the plain string sent by the host for the causes seen in the traffic
(evidence and flow, see "Flows"):

```json
{ "tag_id": 28, "tag_hex": "0x1c", "tag_name": "Linux",
  "cause": "TCP fingerprint 2_64_64240_789c1d1f (Linux) - TCP 172.16.1.137:39970->116.203.142.127:80 enp0s3 (0) [HTTP.ntop]" }
{ "tag_id": 8, "tag_hex": "0x08", "tag_name": "SSH Server",
  "cause": { "id": "assets_journal.cause_expired",
             "values": { "ttl": "30 days", "last_seen": "01/10/2026 10:00:00" } } }
```

Examples (English, from live tests):

| Event | Message |
|---|---|
| New asset | New asset: UDP 192.168.1.93:51409->192.168.1.1:53 enp0s3 (0) |
| Field of a new asset | Set MAC address to "10:13:31:F1:39:76": UDP 192.168.1.93:51409->192.168.1.1:53 enp0s3 (0) |
| Field changed | Update DHCP name from "old-name" to "new-name": UDP 192.168.4.60:68->255.255.255.255:67 eth0 (0) [DHCP] |
| Element of a list added | Add TCP fingerprint 2_64_64240_789c1d1f: TCP 172.16.1.137:39970->116.203.142.127:80 enp0s3 (0) [HTTP.ntop] |
| Server port | Add server port TCP 22 (SSH): TCP 192.168.1.10:50000->192.168.1.2:22 eth0 (0) [SSH] |
| Service tag | Add tag 0 (0x00) DNS Server: UDP 192.168.1.93:52340->192.168.1.1:53 enp0s3 (0) [DNS] |
| Tag bound to a risk | Add tag 13 (0x0d) Non-PQC Compliant: risk Non PQC Compliant Flow - TCP 192.168.1.93:61562->92.122.247.92:443 enp0s3 (0) [TLS] |
| OS tag | Add tag 28 (0x1c) Linux: HTTP User-Agent "Mozilla/5.0 (X11; ...)" (Linux) - TCP 10.0.2.15:45734->192.168.160.8:3000 enp0s3 (0) [HTTP] |
| Tag replaced | Remove tag 31 (0x1f) Windows: replaced by tag 28 (0x1c) Linux, Linux (TCP Fingerprint) - TCP 172.16.1.137:39970->116.203.142.127:80 enp0s3 (0) |
| Tag set by a user | Add tag 40 (0x28) Test40: manually set (user in `who`) |
| Tag expired | Remove tag 8 (0x08) SSH Server: TTL (30 days) expiration, last seen on 01/10/2026 10:00:00 |
| Tag from the configuration | Add tag 0 (0x00) DNS Server: from network configuration |
| Name resolved by ntopng | Set DNS name to "precision-3591.lan": reverse DNS lookup by ntopng |
| Device renamed (DHCP) | Update DHCP name from "old-name" to "new-name": UDP 192.168.4.60:68->255.255.255.255:67 eth0 (0) [DHCP] |
| mDNS name | Set mDNS name to "my-laptop": UDP 192.168.5.10:5353->224.0.0.251:5353 eth0 (0) [MDNS] |
| mDNS TXT name | Set mDNS TXT name to "living room tv": UDP 192.168.5.12:5353->224.0.0.251:5353 eth0 (0) [MDNS] |
| Asset deleted by a user | Asset deleted |
| All the host assets deleted by a user | Assets deleted (1250): all the host assets of the interface |

## Causes

The cause of an event tells **what** made the change (the evidence) and,
when it comes from traffic, **where** it has been seen (the flow, and the
interface that saw it). A removal caused by a replacement reports the cause of
the new value (e.g. the Operating System tag replaced: the evidence of the new
Operating System).

| Change | Cause reported |
|---|---|
| Tag bound to an application | The flow (application detected) |
| Tag bound to a flow risk | The flow and the risk |
| Service tag (DNS Server, ...) | The flow where the host has been seen providing the service |
| Non-PQC Compliant tag | The flow and the risk information |
| Operating System (tag, `os_type`) | The evidence and its flow: TCP fingerprint, HTTP User-Agent, OS hint received from nProbe; or the DHCP fingerprint, the network discovery |
| Fingerprints, names | The flow they have been seen in (e.g. the DNS name: the DNS response) |
| Server ports | The flow where the host has been seen as server on the port |
| New asset | The flow that created the host of the asset |
| User actions | The user, in `who` (not repeated in the message) |
| Tag expired | The TTL of the tag and the last time it has been seen |
| Configuration | "from network configuration" |
| Seeding of the Operating System tags | The Operating System stored in the asset |
| Tag deleted | The tag deleted (by a user) |
| SNMP data | The SNMP device |

A flow is described with the short format of `Flow::print()` (see "The flow
string"), for flows seen on packet interfaces as well as for flows collected
from nProbe (ZMQ). The causes have been reviewed one by one on real examples
(see "Causes, case by case").

## Fields

First version (to ease the tests and the debugging): only these fields of the
host assets give events.

| Field | Where | Events |
|---|---|---|
| `ip`, `mac` | Columns | Value changed (old and new value) |
| Tags | `json_info.tags`, `tags_info` | One per tag added or removed, with the reason (observed, manual, configuration, seeding, TTL expiration, replaced, tag deleted) |
| `dhcp_fingerprint`, `dns_name` | `json_info` | Value changed |
| `kerberos_name` | `json_info` | None: no longer sent by the hosts (`LocalHost::setKerberosClient`), the value stored by older versions is kept (`asset_merge.keepMissing`). Kept in `host_fields` for an imported asset that has it |
| `usernames`, `tcp_fingerprints` (list fields, `asset_merge.LIST_FIELDS`) | `json_info` | One per element added or removed (the oldest one beyond the limit, or replaced by the host), see README.assets_vlan.md |
| `server_ports` (per protocol) | `json_info` | One per port added, see "Server ports" |
| `dhcp_name`, `mdns_name`, `mdns_txt_name`, `netbios_name` | `json_info` | Value changed, ignoring the case (see "Host names") |

The code is meant for the whole list below: the list of the fields is a table
(`assets_journal.host_fields`: name, where, `in_key`, `subaction`,
`case_insensitive`; the label is
the template `assets_journal.field_<name>`), so that adding a field is adding
an entry, and the code has comments at the points where the other fields will
be added.

| Field | Where | Notes |
|---|---|---|
| `network`, `gateway_mac` | Columns | |
| `os_type`, `model`, `device_type`, `manufacturer` | Columns | |
| `ssid`, `router` | `json_info` | |
| `snmp_name`, `snmp_descr`, `switch_ip`, `switch_port` | `json_info` | From the SNMP data |
| Custom fields | `json_info` | Set with `interface.addDataToLocalHostAssets()` |

Never giving events (noisy or internal): `last_seen`, `first_seen`,
`version`, `type`, `key`, `ifid`, `tags_info` (first/last/source of each
tag), `tags_refreshed`, `tags_assigned`, `tags_removed`, `tags_pinned`, the
`<service>_server` flags (same information as the service tags),
`mac_meaningful`, `tls_name`, `http_name`, `wazuh_info`
(the Wazuh code writes its own entries).

Never journaled: `name` (column). It is not a value of its own but derived
from other fields: the first one set among the server, DHCP, DNS, mDNS TXT,
mDNS, TLS and HTTP names (`Host::get_name()` without the Kerberos machine
name, the last choice of the host only), computed when the host is dumped. A
change of the name is caused by a change of one of them, journaled one by
one instead (`dns_name`, `dhcp_name`, `mdns_txt_name`,
`mdns_name`, `netbios_name`; the TLS and HTTP names are never journaled, see above).

## Writing the entries

### Generic function

A Lua module (`pro/scripts/lua/modules/assets_journal.lua`):

| Function | Use |
|---|---|
| `add(entry)` | Write an entry |
| `addBatch(entries)` | Write many entries with a single statement (e.g. the baseline) |
| `get(ifid, key, from, to, filters)` | The entries in a time interval (epochs in seconds), oldest first, with the messages localized: of an asset, or of all the assets of the interface when `key` is nil or empty; `filters` (optional): `{ action, who, subaction }`, exact match |

An entry: `{ ifid, asset_type, key, event_time, who, action, subaction,
message_id, message_values }` or `{ ..., message }` for a plain text; `created_time` is
set when the entry is written, `who` defaults to `ntopng`.

Concurrent calls (e.g. from external/integration code and from the assets code) are
supported: every call is a self-contained insert, and nothing depends on the
order of the entries of different callers (each entry has its own times).
SQLite writes are serialized by ntopng; ClickHouse supports concurrent
inserts.

As for the other modules of the assets, the logic (building the statements,
the messages) has no dependency on ntopng, so that it can be tested
standalone and on real databases.

| Function (no dependency on ntopng) | Use |
|---|---|
| `normalizeEntry(entry, now)` | Check an entry and fill in its defaults (`asset_type` `host`, `who` `ntopng`, `event_time` now, epoch in seconds). Return `nil` and the reason when the entry is not valid |
| `buildInserts(entries, is_clickhouse, instance_name, created)` | The `INSERT` statements, at most 500 entries each |
| `buildQuery(params, is_clickhouse)` | The query of the entries in an interval (`ifid`, `key`, `from`, `to`; `key` nil or empty: all the assets of the interface; `action`, `who`, `subaction`: optional filters, exact match), ordered by event time and then by the time they have been written |
| `toEntries(rows, translate)` | The rows read back, as entries with `text`: the template rendered with its values (a value can itself be a template, e.g. the cause), or the plain text. An unknown template gives its key and values, so that nothing is lost |
| `render(message_id, values, translate)` | Render a template |
| `template(id, values)` | A value that is itself a template (e.g. a cause) |
| `tagValues(tag_id, tag_names)` | The values of a tag in a message (`tag_id`, `tag_hex`, `tag_name`) |
| `fieldEntries(base, fields, old, new, causes, default_cause)` | One `Update` entry per changed field (`subaction`: the name of the field) |
| `tagEntries(base, events, tag_names, extra, details)` | One `Update` entry per tag added or removed (`subaction`: `os` or `tag`); `details(event, events)` adds the cause sent by the host |
| `newEntries(base, cause, fields, asset, field_cause, tag_events, tag_names, field_causes, tag_extra, tag_details)` | `New` entry, then the fields (except the ones in the key) and the tags of the new asset |
| `newEntry`, `baselineEntry`, `deleteEntry` | The entries about the asset as a whole |
| `deletedAssetsEntry(base, count, cause)` | The single `Delete` entry (no key) of several assets deleted at once |
| `convertedAssetsEntry(base, count, assets)` | The single `Update` entry (no key) of the conversion of the assets recorded per VLAN |
| `vlanEntries(base, vlans, cause)` | One `Update` entry (subaction `vlan`) per VLAN added to the asset |
| `serverPortEntries(base, old, new, causes, default_cause)` | One `Update` entry (subaction `server_ports`) per server port added (`json_info.server_ports`), see "Server ports" |

Database functions (they need ntopng, and run on the database of the current
interface, as the rest of the assets code):

| Function | Use |
|---|---|
| `add(entry)`, `addBatch(entries)` | Write. Nothing when the journal is disabled (license, or preference `ntopng.prefs.assets_journal_enabled` set to `0`); invalid entries are skipped and logged; a failure is logged, never raised |
| `get(ifid, key, from, to, filters)` | Read, with the messages localized (`i18n`) |
| `isEnabled()` | Enterprise L or above, the assets inventory, and the preference |
| `currentUser()` | The user of the current request (`_SESSION`), `ntopng` when there is none |

NOTE: the times are epochs in seconds (`DateTime` on ClickHouse, written with
`toDateTime()`, read with `toUnixTimestamp()`). On ClickHouse the query
returns them as `event_epoch` and `created_epoch`: an alias with the name of a column (`... AS event_time`) would
be used in place of the column in the `WHERE` clause too.

Tests (from the ntopng root):

```
third-party/lua-5.4.6/src/lua pro/tests/lua/assets_journal_test.lua
third-party/lua-5.4.6/src/lua pro/tests/lua/assets_journal_db_test.lua
```

The first one is standalone. The second one creates the table (from the
schema files) in a temporary SQLite database and, when `clickhouse-client` can
connect to a local server, in a scratch ClickHouse database (dropped at the
end), writes entries with the statements of the module (templates with a
nested cause, plain text with characters to be escaped, entries with the same
event time, other assets and interfaces, and 4 writers at the same time) and
reads them back with its query. It uses the `sqlite3` command, or the
`sqlite3` module of Python when the command is not installed.

### Host assets

When a host snapshot is merged into its asset (`asset_utils.lua`,
`updateData`), the fields of the list are compared with the stored ones: one
`Update` entry for each one that changed, and one per tag added or removed
(with the reason given by `asset_tags.lua`). A new asset gives a `New` entry,
then one `Update` entry for each field with a value ("Set ..."), except the
ones in the key of the asset (`ip`), and for each of its tags ("Add
tag ...").

### VLANs

The VLAN is not part of the key of a host asset (`<ifid>_<ip>@0`, see
`README.assets_vlan.md`): the hosts with the same IP on several VLANs update
one asset. The VLAN is not a field: the asset keeps the list of its VLANs
(`json_info.vlans`, column `vlans`), and a VLAN added to the list gives an
`Update` entry with subaction `vlan` (`vlan_added`: "Add VLAN 188: <cause>",
the cause being the flow that has created the host of that VLAN, sent with its
first snapshot). The MAC of the asset is kept only when all its VLANs agree:
otherwise it is cleared once ("Clear MAC address (was ...)"). A VLAN removed by
a user (`delete/host/asset_vlan.lua`, see `README.assets_vlan.md`) gives
`vlan_removed` ("Remove VLAN 188: manually removed by a user", subaction
`vlan`), then the changes it brings (e.g. the MAC set again) with the cause
`cause_vlan_removed` ("removed with VLAN 188").

### Server ports

The server ports of a host asset (`json_info.server_ports`, `{ <l4 proto> = {
<port> = <application> } }`, see `LocalHost::dumpAssetPortsJson`) give one
`Update` entry per port added (subaction `server_ports`, `server_port_added`:
"Add server port TCP 22 (SSH): <cause>"), also for a new asset, after its
fields and its tags; the cause is the flow where the host has been seen as
server on the port (`journal.server_ports_added`, key `"<l4 proto>:<port>"`,
see "Causes, case by case"). The ports are compared once merged and limited
(`asset_utils` `limitServerPorts`: the 64 lowest per protocol), with the ones
stored before the merge.

Not journaled (decisions):
- the ports removed: an asset never loses its ports (the snapshots are merged
  into it), but for the limit of the ports kept, when a lower one arrives;
- the application of a port that changes: the host keeps the one of the
  latest flow of the port (e.g. `TLS`, then `TLS.Google`, then `TLS`; a
  protocol only guessed is Unknown and does not replace a known one), the
  asset the latest one reported; the entry tells the application of the flow
  that has added the port.

A port is learned again by a new host for the same address (after a restart,
an idle purge, a data reset): the asset already has it, no entry.

### Host names

The DHCP, mDNS, mDNS TXT and NetBIOS names of a host (`json_info.dhcp_name`,
`mdns_name`, `mdns_txt_name`, `netbios_name`) are journaled as fields. The host and its asset
always agree: the asset gets the name kept by the host (`LocalHost` reads it
back with the locking getter before `addDataToAssets()`), not the value just
received.

| Name | Kept by the host | Why |
|---|---|---|
| `dhcp_name` | The one of the latest DHCP flow (and of the latest DHCP packet for the MAC address) | Sent by the client itself (option 12), found by the MAC address in the payload (`chaddr`): a device renamed keeps its address |
| `mdns_name`, `mdns_txt_name`, `netbios_name` | The one of the first flow of the host, lowercased, while the host is in memory | Not always given to the right host (see "Known limits"): the latest name would let a wrong name replace the right one at every flow |
| `http_name` (not journaled) | The one of the first flow of the server, lowercased: the `Host:` header of a request answered 200 (packet flows: when the protocol is detected; collected flows: `HTTP_RET_CODE`, no name without it), not an IP address | A server usually answers several names (virtual hosts): the latest one would change at every flow. Not given to proxies (HTTP_PROXY, HTTP CONNECT): the header names the site requested through the proxy (nor is the server name of the host, the first one used for its name) |
| `tls_name` (not journaled) | The one of the first flow of the server, lowercased, for remote hosts only: the name of its certificate, or the SNI when the server answered with data (not a RST or no answer, the peers matched by IP address as a flow can be swapped) and the handshake did not fail (`NDPI_TLS_FATAL_ALERT`) | No check of the certificate: the local hosts get their names from other protocols, so their assets never have a TLS name. The SNI is chosen by the client: without an answer it can be anything (a scan, a blocked site) |

The flows set their names at every periodic update, in no particular order:
the time of the flow (its first seen) decides (`Host::setNameByTime()`,
newer for DHCP, older for the other names), so that the result does not
depend on the order (an older DHCP flow still active does not set its name
again; the same pcap gives the same names on a packet interface and on its
view). The names are replaced under `Host::m` (and `Mac::m`), as they are
read by other threads.

The flow keeps the name of its first request (`protos.dhcp.name`, read by the
view interface): a renewal is normally a flow of its own (renewals are hours
apart). The name of a DHCP flow is the one of the packet (option 12),
otherwise the one of the MAC address of the client (`chaddr`), also on the
viewed interfaces, that have no hosts and MAC addresses.

The names are compared ignoring the case (`case_insensitive` in
`host_fields`): no entry for a change of case only, e.g. a name stored by an
older version as received (the host now keeps mDNS, mDNS TXT and NetBIOS
names lowercased), or the DHCP name of a flow lowercased by nDPI.

### Conversion of the assets recorded per VLAN

At startup the host assets recorded per VLAN by an older version
(`<ifid>_<ip>@<vlan>`, VLAN other than 0) are converted into the asset of
their IP (`asset_utils.convertLegacyAssets`, see `README.assets_vlan.md`):
their entries move to the `@0` key, and the conversion is one `Update` entry
(subaction `vlan`) with no key (`convertedAssetsEntry`, `assets_converted`:
"Assets recorded per VLAN by an older version (N) converted into one asset
per IP address (M)").

The other places where the tags of an asset change write their entries too:
expiration of the tags (`expireTags`), tag deleted (`removeTagFromAssets`),
seeding of the Operating System tags.

`Delete`: after an asset and its entries are deleted (`deleteHost`, deletion
of all the host assets of an interface, deletion of the assets not seen since
a time), see "Deletion".

### Retention

ClickHouse only: "Assets Journal Retention" (Settings > Preferences >
ClickHouse, `assets_journal_data_retention`, Redis key
`ntopng.prefs.assets_journal_retention_days`, days, default 365, minimum 1,
`data_retention_utils.getAssetsJournalRetentionDays()`), locked without
ClickHouse or Enterprise L. The daily ClickHouse retention
(`clickhouse_retention.lua`, `callbacks/daily-delayed/system/clickhouse_check_retention.lua`)
drops the partitions (`created_time`) older than that, as for the other tables
with their own retention, whatever the state of the journal (the entries
written while it was enabled expire too). Decisions:

- All the entries expire, `Manual` notes and `Baseline` included: the journal
  of an asset older than the retention starts with its oldest entry kept, and
  no new baseline is written (the key of the baseline of the interface is
  still set).
- Not deleted by the size limit of the database (`clickhouse_max_size_gb`,
  only for the tables with no retention of their own).
- The table holds all the interfaces and the instances sharing the database:
  the instance with the shortest retention deletes for all of them, as for
  flows and alerts.
- SQLite: no retention (the entries are deleted only with their assets).

### Deletion

The journal and the assets are kept in sync: when a user deletes assets, their
entries are deleted too (`assets_journal.deleteEntries`, also when the
journal is disabled), then the `Delete` entry of the deletion is written,
the only one left:

| Deletion | Entries deleted | Entry written |
|---|---|---|
| One asset by a user (`deleteHost`, `delete_journal`) | the entries of its key | `asset_deleted_plain` |
| A duplicate by ntopng (`delete_duplicated_host_assets`, daily) | none: its history is the one of the asset kept | `cause_duplicated` |
| The assets not seen since a time (`deleteAllEntriesSince`) | the entries of their keys (`key IN (<query of the assets>)`) | `assets_deleted` (no key), `cause_not_seen_since` |
| All the host assets / SNMP devices (`deleteAll`) | all the entries of the type on the interface, the ones with no key too | `assets_deleted` (no key), `cause_all_host_assets` / `cause_all_snmp_devices` |

Order: the assets to delete are read (keys, number), their entries are
deleted, then the assets, then the `Delete` entry is written. No `TRUNCATE`
or partition drop: on ClickHouse the table holds all the interfaces (and the
instances sharing the database), and it is partitioned by `created_time`. The
deletion is a mutation (`ALTER TABLE ... DELETE`) waited for on all the
replicas (`mutations_sync = 2`), so that the query of the keys reads the
assets before they are deleted; as it has a subquery, it needs
`allow_nondeterministic_mutations = 1` on `ReplicatedMergeTree` (cluster).
The entry written after the mutation is not touched by it. On ClickHouse the
assets not seen since a time are the ones whose latest version is not seen
since then (`argMax(last_seen, version)`): an older version, not merged yet,
of an asset seen recently is older than the time too.

`Baseline` (one entry per asset, no details): once per interface, when the
journal is enabled (at startup, and by the one-minute callback of the assets,
so that enabling it at runtime writes the baseline within a minute). A key
per interface (`ntopng.prefs.assets_journal.baseline.ifid_<id>`) tells it has
been written; it is deleted when the journal is disabled, so that enabling it
again writes a new baseline, and with the other data of the interface. It is
always reset together with the key of the seeding of the OS tags
(`ntopng.prefs.assets.os_tags_seeded.ifid_<id>`). The start and the end are
always logged (`TRACE_NORMAL`, number of assets, time): about 1 s per 5-7k
assets on ClickHouse. As the baseline is written once per interface, they are
logged at the first startup with the journal enabled (e.g. the first one after
the upgrade to the version enabling it by default), and never since then,
unless the baseline is written again (journal enabled again, data of the
interface deleted, new interface).

Times of the entries: the `last_seen` of the snapshot; for a `New` entry (and
its fields and tags) the `first_seen` of the host, that can be older than a
previous `Delete` of the same asset (asset deleted while its host was in
memory). The entries of a batch have the same times: on ClickHouse their order
is not guaranteed (on SQLite, `rowid`).

Values missing in a snapshot: a host snapshot without MAC or without DNS name
keeps the stored value of the asset (and its manufacturer), see `updateData`,
rather than clearing it (snapshots of hosts being deleted, of hosts of a view
not yet bound to their MAC, of hosts not yet resolved).

Where (`pro/scripts/lua/modules/asset_utils.lua`, section "JOURNAL OF THE
ASSETS" for the helpers):

| Entry | Function | Cause (template) |
|---|---|---|
| `Baseline` | `updateJournalBaseline(ifid)`, called by `init` (all the interfaces, after the seeding of the OS tags) and by `callbacks/minute-delayed/interface/assets.lua` | - |
| `New` | `updateData`, `assets_journal.newEntries` | The flow that has created the host (`journal.created`), or `cause_host_seen` (first seen time) without it; then the causes of the fields and of the tags sent by the host (`cause_snapshot` without them) |
| `Update` (fields, tags) | `updateData` | The causes sent by the host (`cause_snapshot` without them); the tags: the cause sent by the host, or the reason of the tag (`cause_replaced` with the tag of the same group and its cause, ...) |
| `Update` (tags) | `expireTags` | `cause_expired` (TTL, last seen) |
| `Update` (tags) | `changeAssetsTags` / `removeTagFromAssets` | `cause_tag_deleted` |
| `Update` (tags) | `seedOSTags` (only when the Baseline of the interface has already been written: otherwise the Baseline, written just after, tells the state with the seeded tags) | `cause_os_seed` (Operating System stored in the asset) |
| `Update` (VLANs) | `updateData`, `assets_journal.vlanEntries` | `journal.created` of the host of the new VLAN, or `cause_snapshot` |
| `Update` (conversion, no key) | `convertLegacyAssets` | none: `assets_converted` (the number of assets converted and of the assets they have become) |
| `Delete` | `deleteHost`, `deleteAll` (host, SNMP), `deleteAllEntriesSince` | none (`asset_deleted_plain`: "Asset deleted"), `cause_all_deleted`, `cause_not_seen_since`, `cause_duplicated` |

The deletions and the tag changes take an optional `who` (default `ntopng`),
given by the REST handlers (see "User actions").

### User actions

An event caused from the GUI or the REST API is written by the handler of the
request, that knows the user, at that time:

- tag added to or removed from a host;
- tag deleted (removed from all the assets);
- asset deleted;
- status of a MAC device changed (later, with the MAC assets);
- assets imported.

The changes made by users on the hosts (tags) reach the assets later, with a
host snapshot that does not tell who made them; they are marked as such in
the snapshot (`tags_assigned`, `tags_removed`), so the snapshot does not write
them again.

The user is `assets_journal.currentUser()` (`_SESSION["user"]`, `ntopng` when
there is none), in the `who` column only (not repeated in the message).

| Action | Handler | Function | Cause |
|---|---|---|---|
| Tags set/unset on a host | `scripts/lua/rest/v2/set/host/config.lua` | `asset_utils.journalHostUserTags` | `cause_user_tag_set` / `cause_user_tag_unset` |
| Tag deleted | `scripts/lua/rest/v2/delete/tag/tag.lua` -> `tag_badge_utils.deleteTag(id, who)` | `asset_utils.removeTagFromAssets(tag_id, who, tag_name)` | `cause_tag_deleted` |
| Asset(s) deleted | `pro/scripts/lua/rest/v2/delete/host/asset.lua` | `deleteHost` / `deleteAllAssets` / `deleteAllEntriesSince` | none ("Asset deleted") / `cause_all_deleted` / `cause_not_seen_since` |
| Assets imported | `pro/scripts/lua/rest/v2/add/assets/assets.lua` | `asset_utils.import_assets(assets, ifid, who)` (each host asset read before and after its row is imported) | `cause_imported`: `New` + one `Update` per field/tag for a new asset, `Update` for what has changed otherwise |

Tags set/unset on a host:

- only the user-defined tags (32-63) can be set by a user on a host;
- written only when the host is active and its asset exists, and only the
  changes of the tags of the asset (a tag already on the asset is not added
  again); otherwise the tags reach the asset with the snapshot (a new asset:
  its `New` entries);
- the snapshot skips the user-defined tags added as `manual` or removed as
  `removed` (`journalSnapshotTagEvents`): a user-defined tag is removed from a
  host only by a user. A tag that is not user-defined removed by the host (the
  Operating System changed to one without a tag) has the cause
  `cause_host_removed`.

The daily deletion of the duplicated host assets is not a user action: cause
`cause_duplicated` (the asset kept).

### Flows

Every event caused by traffic reports the flow and the interface that saw it
(with a view, the viewed interface: it can be other than the interface of the
asset), and the evidence (see "Causes"). It must work on packet and ZMQ
interfaces, with and without view interfaces. Every event has its own cause,
also when a snapshot carries several changes.

The assets only receive the snapshots of the hosts, that do not tell why
something changed. So the host (C++) keeps, for each change not dumped yet,
its cause, and sends it with the snapshot; the causes are freed when the
snapshot is sent, so the memory used is bounded.

#### The flow string

The short format of `Flow::print()` (`full_report` false) becomes one line
with the interface (its other callers are debug messages):

```
TCP 10.0.0.5:51234->1.2.3.4:443 enp0s3 (0) [TLS.Google]
UDP 10.0.0.5:68->255.255.255.255:67 enp0s3 (0) [DHCP]
TCP 10.0.0.5:51234->1.2.3.4:443 enp0s3 (0)
TCP [fe80::1]:51234->[2001:db8::1]:443 enp0s3 (0) [TLS]
ICMP 10.0.0.5->1.2.3.4 enp0s3 (0)
```

- L4 protocol, client and server (IPv6 addresses in brackets; no ports for
  protocols other than TCP/UDP);
- name and id of the interface of the flow (with a view, the viewed
  interface; with ZMQ, the collector interface);
- the application as given by nDPI (`MASTER.APP`, see
  `get_detected_protocol_name()`), only when it is not Unknown.

#### Pending causes on the host

`LocalHost` gets one pointer: the head of a list of pending causes, NULL when
nothing is pending. Each node is `{ what, tag_id, char *cause }`
(`AssetJournalCause`, `LocalHost.h`; `AssetJournalWhat` in `ntop_typedefs.h`;
both, as all the new code, under `NTOPNG_PRO`):

- `what` (`AssetJournalWhat`): "created" (also the cause of `ip`, `mac`,
  `vlan`), a field (`dhcp_fingerprint`, `dns_name`), an element of a list
  field (`usernames_added`, `tcp_fingerprints_added`, `server_ports_added`,
  with its key), "tag
  refreshed" or "tag removed" (the host does not know whether the asset has the tag: "Add tag"
  is decided in Lua);
- `tag_id`: the tag, for the tag ones (kept out of the string: Lua finds the
  cause of a tag by its id, and the dump keeps one cause per tag);
- `cause`: ONE string, composed once when the change happens: the evidence,
  when there is one, and the flow string.

The nodes are added by `LocalHost::addJournalCause(what, tag_id, flow,
evidence)`, the only place that allocates them; `Flow::print(..., false)` makes
the flow string.

No time is kept: the time of the entries is the `last_seen` of the snapshot.

When the snapshot is dumped, the nodes are written in its top-level `journal`
key and freed:

```json
"journal": {
  "created": "<cause>",
  "fields":  { "dhcp_fingerprint": "<cause>", "dns_name": "<cause>" },
  "tcp_fingerprints_added": { "<fingerprint>": "<cause>" },
  "server_ports_added": { "tcp:22": "<cause>" },
  "tags_refreshed": { "28": "<cause>", "0": "<cause>" },
  "tags_removed":   { "31": "<cause>" }
}
```

A cause is recorded only when something changes: a field when its value
changes, a tag the first time it is refreshed in the dump window (the bit is
not yet in `tags_refreshed_bitmap`), so `Flow::print()` is never called per
packet. One field changing more than once in the same window (A -> B -> C):
the snapshot carries C only, so the asset never sees B; the journal writes one
entry A -> C with the cause of C.

The pending causes are added by the threads processing the flows and by the
Lua/REST threads, and taken by the housekeeping thread that dumps the host:
like the other asset data of the host (`asset_map`), the list is protected by
`Host::m`, held only around the list operations:
- `addJournalCause()` builds the cause (`Flow::print()`) and allocates the node
  before locking, then replaces or inserts it under `m`, and frees the replaced
  cause after unlocking;
- the dump takes the whole list under `m` (`takeJournalCauses()`, the list is
  left empty), then serializes and frees it without the lock: a cause added in
  the meantime goes with the next dump;
- `freeJournalCauses()` does not lock: it is called with `m` already held
  (`deleteHostData()`) or when the host is deleted.

NOTE: never call `addJournalCause()` with `m` held: it takes `m`, that is not
recursive.

`journal_created_pending` (the flow that has created the host is still to be
recorded) is an atomic flag, out of the bitfield of the host flags: it is
cleared with an atomic test and clear, so only one flow is recorded.

#### Causes, case by case (reviewed)

"flow" is the flow string above. The flow is passed explicitly to the setters
(`Flow*` argument, NULL by default), never taken from a "current flow"
context.

| Event | Recorded in | Cause string |
|---|---|---|
| TCP fingerprint (list `tcp_fingerprints`) | `LocalHost::setTCPfingerprint(fp, os, flow)`: the fingerprint of the latest flow of the host (time of the flow) | flow |
| Server port (`server_ports`) | `LocalHost::setServerPort(..., flow)` (`Flow::updateServerPortsStats`), when the port is new for the host (see README.flow_direction.md, `Flow::isServerPortAnswered`) | flow (the host is its server) |
| `dhcp_fingerprint` | `LocalHost::offlineSetDhcpFingerprint(fp, flow)` | flow (the DHCP request) |
| `dns_name` from a DNS response | `setResolvedName(name, flow)` | flow (the PTR response) |
| `dns_name` without flow (ntopng reverse lookup, name cached from another flow) | `setResolvedName(name, NULL)` | "reverse DNS lookup by ntopng" |
| OS tag, TCP fingerprint | `setTCPfingerprint` -> `setOS(os, mode, flow)` | "TCP fingerprint <fp> (<OS>) - " + flow |
| OS tag, OS hint (nDPI, nProbe) | `Host::setnDPIOS(os, when, flow)` | "<OS> (TCP Fingerprint) - " + flow (no fingerprint, see "Known limits") |
| OS tag, HTTP User-Agent | `setOS(os, mode, flow)` | "HTTP User-Agent "<ua>" (<OS>) - " + flow |
| OS tag, DHCP | `setOS(os, mode, NULL)` (host init, from the MAC) | "DHCP fingerprint <fp> (<OS>)" |
| OS tag, set from Lua | `setOS(os, mode, NULL)` | "<OS> (Set by User via Lua)" |
| Service tag (DNS Server, ...) | `setService(s, flow)` | flow (the flow where the host is the server) |
| Tag bound to an application | `addTags(bitmap, flow)` | flow (the flow that matched: the application is in the flow string) |
| Tag bound to a risk, Non-PQC Compliant | `setCliTag(tag, evidence)` -> `addTags(bitmap, flow, evidence)` | "risk <name>" + flow (the flow that matched); on views the flow only (the evidence does not go through the tags of the IP address) |
| New asset, `ip`, `mac`, `vlan` | `setJournalCreatedBy(flow)`: the first flow of the host (`Flow` constructor; with a view, the view walker) | flow, printed when the host is created (no application yet; not refreshed later) |
| Tag removed by the host (OS replaced) | `setOS` | the cause of the new OS tag |
| `dhcp_name` | `offlineSetDHCPName(name, when, flow)`: at the detection and at the periodic updates of the DHCP flow | flow (the DHCP request, or the reply to the client) |
| `dhcp_name` from the MAC address | `LocalHost::syncMACMetadata` -> `offlineSetDHCPName(name, when, NULL, evidence)` | the flow of the packet that has set the name of the MAC (`Mac::names.dhcp_cause`, printed by `Mac::inlineSetDHCPName` when the name changes), e.g. a request sent before the host had its address |
| `mdns_name` | `offlineSetMDNSName(name, when, flow)` | flow (the mDNS response) |
| `mdns_txt_name` | `offlineSetMDNSTXTName(name, when, flow)` | flow (the mDNS response with the TXT record, `nm=` key) |
| `netbios_name` | `offlineSetNetbiosName(name, when, flow)` | flow (the NetBIOS registration or response) |

The risk of a tag bound to a risk is given by the code setting the tag
(`FlowPro`, Non-PQC): nothing is added to `Flow`.

Views: the view walker (`ViewInterface::viewed_flows_walker`) applies to the
hosts of the view the OS, the services and the tags of one viewed flow `f` at
a time: it passes `f`. To be verified: the DNS names on the viewed interfaces
(flows without hosts: names cached in Redis, reaching the view hosts without
flow).

#### Implementation notes

- The cause string is "<evidence> - <flow>" (each one if any), e.g.
  `risk Non PQC Compliant Flow - TCP 192.168.1.10:52346->192.168.1.20:22 eth0 (0) [SSH]`,
  `TCP fingerprint 2_64_64240_789c1d1f (Linux) - TCP ...`.
- One cause per what (and tag) on the host: a later cause replaces the
  previous one (`LocalHost::addJournalCause`), so the list is bounded.
- The causes are freed also when the host is not dumped (e.g. not a unicast
  host, see `LocalHost::dumpAssetInfo`) and with the other data of the host.
- `LocalHost` grows by a pointer (`journal_causes`) and an atomic flag
  (`journal_created_pending`).
- A tag observed in the traffic: the cause sent by the host only, e.g.
  "Add tag 0 (0x00) DNS Server: UDP 192.168.1.93:52340->192.168.1.1:53 eth0 (0) [DNS]".
  Other reasons: the reason, then the cause (`cause_detail`: "<reason>,
  <cause>"), e.g. "Remove tag 31 (0x1f) Windows: replaced by tag 28 (0x1c)
  Linux, Linux (TCP Fingerprint) - TCP ...".
- Evidence of the OS tags: "TCP fingerprint <fp> (<OS>)", "HTTP User-Agent
  "<ua>" (<OS>)", "DHCP fingerprint <fp> (<OS>)", "<OS> (Set by User via
  Lua)"; "<OS> (TCP Fingerprint)" for the OS hint (nDPI, nProbe: the OS of the
  TCP fingerprint, `Host::setnDPIOS`), as the hint is applied before the flow
  has its fingerprint.
- A new asset: the New entry, then its fields except `ip` (in the key of the
  asset), and its tags.
- Other causes: "from network configuration", "manually set", "manually
  unset" (user in `who`); an asset deleted by a user: "Asset deleted" (no
  cause).

Known limits:

- The OS hint (`Host::setnDPIOS`) has no fingerprint in its evidence: the
  hint is applied before the flow has its TCP fingerprint (packets: hint in
  `Flow::processDetectedProtocol`, fingerprint in `Flow::freeDPIMemory`;
  ZMQ: `ParserInterface` sets the hint before the fingerprint). To be done
  later: apply the fingerprint before the hint (packets: call
  `setHostTCPFingerprint()` in `processDetectedProtocol()` before
  `setClientOSHint()`; ZMQ: move `setClientOSHint()` after the fingerprint).
- Hosts of a view created without MAC by `Flow::setAlertsMap` (it checks the
  alert exclusions of the hosts of the view, and creates the missing ones):
  the view walker sets their MAC on the first visit of a flow (e2e test
  `view_host_mac_01`); the ones never handled by the walker stay without MAC
  (their asset keeps its MAC, see "Host assets"). To be fixed: do not create
  hosts there.
- The last snapshots of the hosts at shutdown are dumped after the queue has
  been drained: the hosts still referenced by a flow when the interface stops
  (most of the active ones) are deleted, and dumped, only when the interface
  is deleted, after `shutdown.lua`. On live interfaces they are written at the
  next start (entries dated before the restart, after the entries written at
  startup); on pcap interfaces they are lost (the queue is deleted at the next
  boot with the other Redis data of the interface). Not fixed yet: the fix
  proposed is a final dump of all the hosts and MACs after the interfaces have
  stopped and before `shutdown.lua` drains the queue.
- `mac`, `ip`, `vlan` have the cause of the flow that has created the host:
  a MAC changing later (`Host::set_mac`) has no cause ("reported by the host").
- The flow that has created the host is printed without application (not yet
  detected). So is the cause of a DHCP name taken from the MAC address,
  printed when the DHCP packet is dissected.
- mDNS, mDNS TXT and NetBIOS names: given to the client of the flow, that is not always
  the host the name belongs to (a unicast mDNS response, a Bonjour Sleep Proxy
  answering for other hosts, a NetBIOS name server answering a query, a node
  status response): kept "first seen" for this reason. To be done: give the
  name to the host of its address record (mDNS A/AAAA, NetBIOS NB_ADDRESS) or
  to the sender of the packet, then keep the latest name, as for DHCP.
- Host names of an IP address seen on several VLANs: the hosts of the VLANs
  update one asset, so different names (e.g. different devices in overlapping
  address spaces) replace each other, an entry each time.

#### Lua

`updateData` (and the New path) take the `journal` key out of the snapshot
(never stored), and pass the causes to `fieldEntries` (per field),
`tagEntries` (per tag) and `newEntries` (`created`). A missing cause (older
snapshot, change coming from stored data) falls back to `cause_snapshot`.
New templates: the cause string is shown as it is.

## Preference

"Enable Assets Journal" (Settings > Preferences > Behaviour Analysis, section
Assets, `toggle_assets_journal`): enabled by default, Enterprise L or above.

- Redis key `ntopng.prefs.assets_journal_enabled` ("0" disabled, enabled when
  not set).
- Upgrade: the versions disabling it by default wrote "0" in the key at
  startup (`Prefs::getDefaultPrefsValue`), that cannot be told from a user
  disabling it. So `Prefs::reloadPrefsFromRedis` sets it to "1" once, when the
  key `ntopng.prefs.assets_journal_default_on`
  (`CONST_PREFS_ASSETS_JOURNAL_DEFAULT_ON`) is not set, and then sets that key:
  every installation gets the journal enabled at the upgrade (also the ones
  where it had been disabled), and a user disabling it later is never
  overridden. The baseline is written, and logged, at that first startup.: `assets_journal.isEnabled()` in Lua,
  `Prefs::isAssetsJournalEnabled()` in C++ (`CONST_PREFS_ASSETS_JOURNAL_ENABLED`,
  reloaded with the other preferences). Both also require the assets
  inventory (`ntop.assetsEnabled()`, `Prefs::isAssetInventoryEnabled()`).
- Disabled: no entry is written, the hosts do not record the causes of their
  changes, and the baseline key of each interface is deleted (by the
  one-minute callback of the assets).
- Enabled again: a new baseline is written by the next run of the one-minute
  callback.
- The *Journal* tabs of the GUI are disabled while the journal is not enabled
  (see "GUI").

## GUI

The journal is shown (user guide: `doc/src/advanced_features/assets_journal.rst`,
section "Viewing the Journal") in:

- the *Journal* tab of the Assets Inventory page (`pro/assets.lua?page=journal`,
  route in `router.js`: `componentByQuery`, `page=journal` ->
  `PageAssetsJournal`): the entries of all the assets of the interface, with
  the *Asset* column (name or IP of the asset, link to its details; *Host
  Assets* or *SNMP Devices* for an entry with no key);
- the *Journal* tab of the details page of an asset
  (`pro/asset_details.lua?page=journal`): the entries of that asset.

Both use the Vue page `pro/http_src/vue/page-assets-journal.vue` and the table
`httpdocs/tables_config/assets_journal.json` (columns: Time, Asset, Action,
About, Who, Event; labels in `assets_journal_page.*` of `en.lua`: `Manual` is
shown as "Note", the subaction as "About", with the label of the field).

| REST (`pro/scripts/lua/rest/v2/get/host/`) | Use |
|---|---|
| `assets_journal.lua` | The entries in `epoch_begin`..`epoch_end` (default: the last day), newest first, of the asset `serial_key` or, without it, of all the assets of the interface `ifid`; optional filters `action`, `who`, `subaction`. Each entry with its asset (one lookup for all the keys, `asset_utils.getAssetsByKeys`) and its rendered message |
| `assets_journal_filters.lua` | The values of `action`, `who` and `subaction` found in the same interval (and asset), with their labels, for the filters of the table |

All are documented in `httpdocs/misc/rest-api-v2.json`. They answer
`not_granted` when the journal is not enabled (`assets_journal.isEnabled()`),
and `invalid_interface` when the interface cannot be selected. The system
interface (-1) is read as 255, as in the assets table.

When the journal is not enabled the tabs are disabled, with a tooltip
(`tab_journal_disabled`, or `tab_no_enterprise_l` without the license): the
Assets Inventory page gets the flag from `rest/v2/get/ntopng/menu.lua`
(`is_assets_journal_enabled`), the asset details page from `asset_details.lua`;
`assets.lua?page=journal` redirects to the asset list.

## Implementation steps

| # | Step | Repo | Status |
|---|---|---|---|
| 1 | This document | ntopng | Done |
| 2 | Table (ClickHouse, cluster, SQLite), excluded from the retention | ntopng, pro | Done |
| 3 | `assets_journal.lua`: add, batch, query, messages; standalone test and test on real databases | pro | Done |
| 4 | Host assets: fields, tags (with reasons), New, Baseline, Delete | pro | Done |
| 5 | User actions in the REST handlers | ntopng, pro | Done |
| 6 | Flows: C++ (including views), see "Flows" | ntopng, pro | Done (causes reviewed) |
| 7 | Preference | ntopng, pro | Done |
| 8 | Documentation (`doc/src/advanced_features/assets_journal.rst`), live tests | ntopng, pro | Done (see "Tests") |
| 9 | GUI: *Journal* tabs (all the assets, one asset), REST, filters; user guide with screenshots | ntopng, pro | Done (see "GUI") |
| 10 | VLAN not part of the key of the host assets (issue #11208): VLAN entries, conversion of the assets recorded per VLAN (see `README.assets_vlan.md`) | ntopng, pro | Done (see "VLANs") |
| 11 | Host names: DHCP (latest), mDNS, mDNS TXT and NetBIOS (first flow), host and asset agree, causes, fields of the journal | ntopng, pro, e2e | Done (see "Host names") |
| 12 | Retention on ClickHouse (preference, partition drop) | ntopng, pro | Done (see "Retention") |

## Tests

- Standalone test of the module (statements, messages, rendering).
- Test of the statements on real databases (SQLite, and ClickHouse when
  available), as for the previous history of the tags.
- Live tests on a running ntopng; a ZMQ collector interface needs no root,
  runs the one-minute callbacks and keeps its SQLite database on disk.

### Showing the entries

Besides the GUI (see "GUI"), `pro/tools/assets_journal/show.sh` prints the
entries of the journal with the full English message (rendered by
`assets_journal.lua` with `en.lua`), in the order they have been written:

```
pro/tools/assets_journal/show.sh                         # ClickHouse, database ntopng
pro/tools/assets_journal/show.sh ch ntopng 0_10.0.0.1@0  # one asset
pro/tools/assets_journal/show.sh sqlite <datadir>/0/alerts/alert_store_v11.db [<key>]
```

### Live tests done (2026-10-21)

Without root and without nProbe license, in two halves:

- C++: ntopng reading the e2e pcaps (`non_pqc`, `dhcp`, `dns_contacts`,
  `host_os_change`, `test_01`, `tor`), also with a view on the pcap
  interface: the snapshots of the hosts left in the Redis queue at shutdown
  have the expected `journal` block (created, fields, tags_refreshed,
  tags_removed; interface of the flow, the viewed one with the view).
- Lua: those snapshots pushed to the queue of a ZMQ collector interface, on
  SQLite and on ClickHouse: New, Update (fields, tags, replaced tags), Delete
  (REST), Baseline, preference on/off, user actions (REST: tags of a host,
  tag deleted, asset deleted, import).

Found and fixed: empty addresses in the flow string (`IpAddress::print`
returns a pointer inside the buffer), "[Unknown]" while the protocol is being
detected, a tag replaced on the asset but never set on the host (view) without
cause (now the cause of the tag replacing it).

### Live tests done with nProbe (2026-10-22)

A separate ntopng (ZMQ collector, own data directory and Redis DB, scratch
ClickHouse database) fed by nProbe reading the e2e pcaps
(`nprobe -i <pcap> --zmq tcp://127.0.0.1:5599 --zmq-probe-mode`, default ZMQ
encryption key on both sides; no root needed), with the journal enabled
(`redis-cli -n <db> set ntopng.prefs.assets_journal_enabled 1` before the
start, as it is disabled by default):

1. ZMQ, ClickHouse: New with the creating flow, MACs, TCP fingerprints, OS
   tag, service tags; the flows report the collector interface
   (`tcp://127.0.0.1:5599c (0)`).
2. ZMQ with a view on top: the assets of the view, the causes report the
   viewed interface, the hosts of the view have their MAC.
3. ZMQ, SQLite: as 1.
4. REST on active hosts: user tags set/unset (one entry each, the user in
   `who`, nothing written again by the snapshot), asset deleted, preference
   off (nothing written) and on (Baseline), restart.
5. Tags expiration (TTL in minutes, test mode): "TTL (1 minutes) expiration,
   last seen on ...".

Not covered by these pcaps through nProbe: the DHCP fingerprint, a DNS name
from a PTR response, the Non-PQC risk (not exported by nProbe), an OS change.

e2e test: `view_host_mac_01` (hosts of a view with their MAC).

### Live tests on a real interface (2026-11-02)

Packet interface (`enp0s3`), seen in the *Journal* tabs of the GUI (the
screenshots of the user guide):

- New with the creating flow, then MAC address, TCP fingerprint and DNS name
  ("reverse DNS lookup by ntopng") of the new asset;
- OS tag from the HTTP User-Agent: "Add tag 28 (0x1c) Linux: HTTP User-Agent
  "..." (Linux) - TCP ... [HTTP]";
- tag bound to an application, with its flow ("... [TLS.ntop]"), and its TTL
  expiration (TTL in minutes, test mode);
- user tags set and unset from the GUI ("manually set", "manually unset",
  who: the user), a tag deleted ("the tag has been deleted").

### Tests of the host names (2026-11-16)

- e2e: `flow_direction_dhcp_02` and `flow_direction_dhcp_view_01` (client
  192.168.4.60 of `dhcp_v4_cases.pcap` renamed between a renewal and a
  rebinding): the host keeps the latest DHCP name, on the view too.
- e2e: `host_names_01` and `host_names_view_01` (`host_names.pcap`: an mDNS
  name, a NetBIOS name and an mDNS TXT `nm=` name, each followed by another
  name in a later flow): the host keeps the names of its first flow,
  lowercased, on the view too. HTTP names in the same pcap: two virtual
  hosts of a server (the first one kept), a 404 answer and an IP address in
  the `Host:` header (no name), a forward proxy and a CONNECT proxy (no
  name), a remote server.
- e2e: `host_tls_name_01`, `host_tls_name_view_01` and
  `host_tls_name_local_01` (`tls_cert_expired.pcap`): the TLS name of a
  remote server, on the view too; none for a local server.
- By hand (the snapshots of the hosts of the pcap interfaces reach the Redis
  queue only when the hosts are deleted, after the scripts of the e2e tests):
  the snapshots left in the queue at shutdown, packet interface and view,
  with the names of the host and their causes; synthetic snapshots pushed to a
  ZMQ collector interface (SQLite) for the entries of the journal: New with
  the names and their flows, Update of the DHCP and mDNS TXT names, no entry
  for a change of case.

### Live tests still to be done (real interfaces)

1. Packet interface: a DNS server gives "Add tag 0 (0x00) DNS Server: <flow>
   [DNS]"; a Windows/Linux host gives the OS tag with "TCP fingerprint <fp>
   (<OS>) - <flow>".
2. Same with a view interface on top of it: the causes report the viewed
   interface.
3. Change of OS of a host (e.g. `host_os_change.pcap` replayed with
   tcpreplay): "Remove tag 31 ... replaced by tag 28 ..., <evidence> - <flow>".
4. GUI: delete assets, import assets; disable/enable the preference (Baseline
   after the next minute).
5. A DNS PTR response for a local host: "Set DNS name to ...: <DNS flow>".
