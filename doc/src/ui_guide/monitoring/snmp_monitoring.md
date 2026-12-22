---
title: "SNMP Monitoring: Switch and Router Interface Traffic, Usage and Topology"
description: "SNMP monitoring of switches, routers and firewalls (v1, v2c, v3): interface traffic, errors, congestion, LLDP/CDP topology and threshold alerts."
outline: [2, 3]
tab_param: page
tabs: ["table|Table", "map|Map", "overview|Overview", "interfaces|Interfaces", "rules|Rules", "usage|Usage", "topology|Topology", "interfaces-similarity|Interface Similarity"]
filter_syntax: value
filters: ["snmp_admin_status|Admin. Status|", "snmp_status|Oper. Status|", "snmp_if_type|Interface Type|", "err_counters_filter|Errors Filter|errors=Interfaces With Errors;discards=Interfaces With Discards;errors_or_discards=Interfaces With Errors/Discards", "roles|Roles|"]
---

# SNMP Devices {#snmp-monitoring}

ntopng polls your switches, routers, firewalls and access points with SNMP (the standard protocol to read the status of network equipment) every 5 minutes and shows the traffic, errors and status of every port. It answers "which port is down, full or dropping packets?" and "what is connected to what?".

| | |
|---|---|
| **Menu** | Monitoring › SNMP (System interface: Pollers › SNMP) |
| **URL** | `/lua/pro/enterprise/snmpdevices_stats.lua` |
| **Available since** | ntopng 3.0 (Interface Similarity: 5.2, Rules: 6.2) |
| **License** | Enterprise M and up; Rules and Usage need Enterprise L |
| **Requirements** | Devices reachable with SNMP v1, v2c or v3 from the ntopng server; SNMP polling enabled in the Preferences |

::: info
If SNMP polling is off, the page shows a warning with a link to **Settings › Preferences › SNMP**: enable it there. Rules, Usage and Interface Similarity also need the SNMP timeseries enabled in the Preferences. A tab that is not available is greyed out: move the mouse over it to read why (e.g. "Add an SNMP device first").
:::

![SNMP Devices](../../img/ui_guide/ui-snmp_monitoring.png "SNMP Devices, Overview tab (no device added yet)")

## What You See {#what-you-see}

The **Overview** tab lists the SNMP devices, refreshed every 10 seconds. A red banner appears if you configured more devices than the license allows: the extra ones are not polled.

| Column | Meaning |
|---|---|
| **Actions** | Row buttons, see [Row Actions](#row-actions). |
| **Device Name** | Name the device reports. |
| **Device IP** | Address of the device. Click to open its [details](/ui_guide/details/snmp_device_details.md) (only after the first poll). A yellow warning badge means the device does not answer; a spinning icon means a poll is running. |
| **Site** | Site the device belongs to (see [Sites](/ui_guide/dashboard/sites_dashboard.md)). |
| **Version** | SNMP version used to poll it. |
| **Description** | Model and firmware the device reports. |
| **Interfaces With Errors** | Ports with errors or discards. Click the number to open the interfaces of the device filtered on them. |
| **Time Since Last Poll** / **Last Poll Duration** | When the device was last read and how long it took. |

The **Device Filter** menu keeps **All** devices, only the **Responsive Devices** or only the **Unresponsive Devices**. The table also has the usual page size, column chooser, refresh and search box.

![Device Filter](../../img/ui_guide/ui-snmp_monitoring-filter.png "Device Filter menu")

## What You Can Do With It {#what-you-can-do}

- **Find a broken link**: open **Interfaces** and filter by **Oper. Status** or **Errors Filter**; e.g. a port with growing **In Errors** points to a bad cable.
- **Find congested ports**: open **Usage** to see the interfaces above 75% of their speed.
- **Check devices that stopped answering**: **Device Filter** › Unresponsive Devices.
- **Be alerted**: add a rule in **Rules**, e.g. alert when a port is above 80% usage.
- **See the cabling**: **Topology** shows the neighbours each port sees through LLDP/CDP.

## Actions {#actions}

The administrator sees all the actions below; other users only see the export items.

### Add Device {#add-device}

The **Add Device** button (administrators only) opens the dialog to start polling a device.

![Add SNMP Device](../../img/ui_guide/ui-snmp_monitoring-add-device-filled.png "Add SNMP Device(s), v2c, filled with an example")

| Field | Meaning | Example |
|---|---|---|
| **Host** and **CIDR** | Address of the device, and the prefix length. Use `32` for one device, a smaller number (e.g. `24`) to add every device of a network. | `192.168.1.10` / `32` |
| **Version** | SNMP version: v1, v2c or v3. | v2c |
| **Read Community** | Read-only password of the device (v1/v2c). | `public` |
| **Write Community** | Write password of the device (v1/v2c). Only shown if the device can be configured by ntopng; optional. | empty |

With **v3** the community fields are replaced by the fields below.

![Add SNMP Device, v3](../../img/ui_guide/ui-snmp_monitoring-add-device-v3.png "Add SNMP Device(s), v3")

| Field | Meaning |
|---|---|
| **Context** | SNMPv3 context, e.g. the VRF name. Leave empty if unsure. |
| **Security Level** | **None** (no authentication), **Auth. w/o Privacy** (password only) or **Auth. with Privacy** (password and encryption). Higher levels show the next fields. |
| **Username** | SNMPv3 user. |
| **Authentication Protocol** / **Authentication Passphrase** | How the user is verified, and its secret. |
| **Privacy Protocol** / **Privacy Passphrase** | Encryption used on the link, and its secret. |

On **Add** the device appears in the table and is polled at once; the page tabs become available as data arrives. **Cancel** closes the dialog without saving.

### More Actions Menu {#more-actions}

The **⋮** button next to **Add Device** opens the menu of the actions on all the devices.

![More Actions menu](../../img/ui_guide/ui-snmp_monitoring-menu.png "More Actions menu")

| Item | What it does |
|---|---|
| **Open Alerts Explorer** | Opens the SNMP device alerts (see [Alerts Explorer](/ui_guide/alerts/alerts_list.md)). |
| **Open Configurations** | Opens the saved SNMP configurations (backup and restore). |
| **Import SNMP Device(s)** | Opens a dialog to load a CSV or JSON file with a list of devices; **Import** adds them. The format must follow the linked documentation, otherwise the import may fail. |
| **Export SNMP Device(s)** | Downloads the device list as `snmp_config.json`, to keep it or load it in another ntopng. |
| **Ping Devices** | Checks that every device answers (administrator; greyed out with no device). |
| **Delete Unresponsive** | Removes the devices that do not answer (administrator; greyed out when all answer). |
| **Delete All** | Removes all the devices (administrator; greyed out with no device). |

![Import SNMP Device(s)](../../img/ui_guide/ui-snmp_monitoring-import.png "Import SNMP Device(s) dialog")

::: warning
**Delete Unresponsive** and **Delete All** open a confirmation first, then remove the devices and their stored data. Export the list before using them.
:::

#### Import File Format {#import-file}

**CSV**: one device per line, `DEVICE_IP,READ_COMMUNITY,WRITE_COMMUNITY,VERSION` for SNMP v1 and v2c
(`VERSION` is `1`, `2c` or `3`); SNMP v3 adds
`LEVEL,USERNAME,AUTH_PROTOCOL,AUTH_PASSPHRASE,PRIVACY_PROTOCOL,PRIVACY_PASSPHRASE[,CONTEXT]`. Leave a value
empty when it does not apply:

```text
192.168.2.222,public,,2c
192.168.2.1,,,3,authNoPriv,ntop,md5,mypassphrase,,
```

**JSON**: the file written by **Export SNMP Device(s)**: the devices keyed by IP address under
`modules.snmp`, with the version as a number (`0` v1, `1` v2c, `2` v3):

```json
{ "modules": { "snmp": {
  "192.168.2.38": { "version": 1, "community": "public" }
} } }
```

One device per entry: to find the devices of a subnet use **Add Device** instead.

### Row Actions {#row-actions}

Shown on each row of the Overview table (not shown here: the test instance has no device).

| Button | What it does |
|---|---|
| **Edit** | Opens the same dialog as **Add Device** with the device values; the host cannot change, and saved passwords stay unless you type new ones. |
| **Delete** | Asks for confirmation, then removes the device. |
| **Timeseries** | Opens the historical charts of the device. Greyed out when the SNMP timeseries are off. |
| **Download Debug Data** | Downloads a file with the raw SNMP answers of the device, useful for ntop support. |

## Interfaces Tab {#tab-interfaces}

![Interfaces tab](../../img/ui_guide/ui-snmp_monitoring-tab-interfaces.png "Interfaces tab")

Every port of every device, read at each poll. It needs at least one device. Filters: **Admin. Status** (port enabled or disabled by the administrator), **Oper. Status** (port actually up or down), **Errors Filter** and **Roles**. Main columns:

| Column | Meaning |
|---|---|
| **SNMP Device** / **Name** / **Interface Alias** / **Interface IPs** | Device, port name, description set on the device, and addresses of the port. Click a name to open its [port details](/ui_guide/details/snmp_interface_details.md). |
| **Role** | What the port is used for (e.g. uplink), to read the usage correctly. |
| **In Bytes** / **Out Bytes** / **Throughput** | Traffic received, sent, and current speed. |
| **VLAN**, **Admin. Status**, **Oper. Status**, **Duplex Status**, **MACs** | Port settings and learned MAC addresses. |
| **In Discards**, **In Errors**, **Out Errors** | Packets dropped or damaged. |
| **Uplink/Downlink Speed**, **Usage** | Link speed and how much of it is used. |
| **Last Change** | When the port status last changed. |

Row buttons: **Historical** opens the interface charts (only with timeseries on) and the menu opens the interface configuration, e.g. to fix a wrong link speed or exclude the port from Usage. The **Batch SNMP Interface Role Set** button above the table gives a role to all the ports, of every device, whose name or alias contains a string; the table then shows the new roles.

## Rules Tab {#tab-rules}

Since 6.2. Needs Enterprise L and the SNMP timeseries.

![Rules tab](../../img/ui_guide/ui-snmp_monitoring-tab-rules.png "Rules tab")

Alerts when a metric of an interface crosses a limit. Columns: **Monitored** (device and interface), **Measure**, **Alert when**, **Severity**, **Checked** (how often). A warning appears if the SNMP rules check is disabled in the Preferences. Row buttons: **Edit** (same dialog) and **Delete** (confirmation).

### Add Rule {#add-rule}

![New SNMP rule](../../img/ui_guide/ui-snmp_monitoring-add-rule.png "New SNMP rule dialog")

| Field | Meaning | Example |
|---|---|---|
| **SNMP device** (and interface) | What to monitor: all devices or one. | All SNMP devices |
| **Metric** | **Traffic**, **Errors** or **Port usage**. | Traffic |
| **Measured as** | For Traffic: average bandwidth, total traffic or change from the previous period. | Average bandwidth |
| **Alert when the value is** | **Above** or **Below** a threshold, with its unit (Kbps, Mbps, Gbps or %). | Above 800 Mbps |
| **Check every** | **5 minutes**, **Hour** or **Day**. Each check measures the period that just ended. | 5 minutes |
| **Severity** | Severity of the alert raised. | Error |
| **Tags** | Labels added to the alerts of the rule. | |

**Simulate Notifications** shows what would be sent; **Add rule** saves it and a toast confirms it.

**Errors** alert only above the limit; **Port usage** is the share of the interface speed used in the period
(uplink or downlink). E.g. "Traffic (total traffic) above 1 GB, every 5 minutes" alerts when the interface
exchanges more than 1 GB in 5 minutes. Two rules with the same device, interface, metric, frequency and
direction cannot exist: saving the second one shows an error. The alerts need the **SNMP Device Rules** check
([SNMP Checks](/checks_guide/snmp.md)), whose tags are added to those of the rule.

## Usage Tab {#tab-usage}

Since 6.2. Needs Enterprise L and the SNMP timeseries.

![Usage tab](../../img/ui_guide/ui-snmp_monitoring-tab-usage.png "Usage tab")

How full the links are. Pick the period (e.g. **Last 6 Hours**) and press **Apply**. The chart **Top Congested Interfaces** lists the ports that were above 75% of their speed; the table gives per interface **Link Speed**, **Congestion In/Out** (share of 5-minute points above 75%), **Average In/Out** and **Max In/Out**. Click a bar to open the usage charts of the port.

- Usage is saved every 5 minutes (traffic compared with the link speed), so the congestion rate has at most
  one point per 5 minutes. Bars are light green below 25%, green up to 49%, yellow up to 75%, red above.
- A wrong link speed reported by SNMP can be fixed in the port **Configuration**
  ([SNMP Interface Details](/ui_guide/details/snmp_interface_details.md)), where **Exclude From Usage** hides
  the port from this tab. To show only a few ports, enable **Exclude SNMP Interfaces from Usage by Default**
  (Settings › Preferences › SNMP) and include the ones to watch.

## Topology Tab {#tab-topology}

![Topology tab](../../img/ui_guide/ui-snmp_monitoring-tab-topology.png "Topology tab, Table view")

Neighbours of each port, learned through LLDP and CDP (protocols where devices announce themselves to their neighbours). Only available when some device reports neighbours. The **Table** view lists **Interface**, **Device**, **VLAN**, **Throughput**, **Status** and the remote port and system; the **Map** view draws the same links as a graph.

## Interface Similarity Tab {#tab-interfaces-similarity}

Since 5.2. Needs the SNMP timeseries.

![Interface Similarity tab](../../img/ui_guide/ui-snmp_monitoring-tab-interfaces-similarity.png "Interface Similarity tab")

Pairs of interfaces with a similar traffic (received + sent) in the last 24 hours, with their **Average Traffic** and a **Similarity Score**: the higher, the more alike. Use it to spot ports that carry the same flows (mirrors, redundant links, or a cable seen from both ends).

## Polling and Troubleshooting {#troubleshooting}

Devices are polled every 5 minutes (default community and timeseries in Settings › Preferences › SNMP, where
**SNMP Interface Label Format** also chooses alias or name for the ports). ntopng detects the MIBs of each
device (MIB-II, LLDP/CDP, BRIDGE, netSNMP...) and shows only the views they support.

To find polling problems:

- In the devices table, check **Time Since Last Poll** and **Last Poll Duration**; an icon next to the address
  tells when a device is unreachable.
- In the System interface [Health](/ui_guide/health/system_status.md) charts, **Devices Polled On Time** and
  **Devices With Late Poll (Overrun)** show whether polling keeps up with the schedule.

A growing number of late devices means the poller is overloaded: too many devices, slow or high-latency links,
slow SNMP agents, high CPU on the ntopng host, or disk/database I/O bottlenecks. Best practices:
[advanced SNMP monitoring](https://www.ntop.org/ntopng/advanced-snmp-monitoring-with-ntopng/),
[monitoring network devices with SNMP](https://www.ntop.org/ntopng/monitoring-network-devices-with-ntopng-and-snmp/).

## Related Pages {#related-pages}

- [Sites](/ui_guide/dashboard/sites_dashboard.md): the sites the devices belong to.
- [SNMP Device Details](/ui_guide/details/snmp_device_details.md): the page of one device.
- [Alerts Explorer](/ui_guide/alerts/alerts_list.md): the alerts raised by SNMP devices and rules.
- [Preferences](/ui_guide/admin/preferences.md): enable SNMP polling and timeseries.
