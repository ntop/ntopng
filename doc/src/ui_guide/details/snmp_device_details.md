---
title: "SNMP Device Details: Switch and Router Ports, CPU, Memory and Topology"
description: "SNMP monitoring of one switch, router or printer: system data, port traffic, CPU and memory, LLDP/CDP topology, MAC addresses and QoS."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "interfaces|Interfaces", "usage|Usage", "netsnmp|CPU/Memory", "topology|Topology", "layer_2|MAC Addresses", "qos|QoS", "topology-graph|Topology Map", "interfaces-similarity|Interface Similarity", "printer|Printer", "historical|Timeseries", "config|Configuration"]
filter_syntax: value
filters: ["snmp_admin_status|Admin Status|", "snmp_status|Operational Status|", "snmp_if_type|Interface Type|", "err_counters_filter|Errors Filter|errors=Interfaces With Errors;discards=Interfaces With Discards;errors_or_discards=Interfaces With Errors/Discards", "roles|Roles|"]
---

# SNMP Device Details {#snmp-device-details}

Everything ntopng reads with SNMP (the standard protocol to read the status of network equipment) from one switch, router, firewall or printer. It answers "what is this device, which of its ports are busy or failing, and what is connected to it?".

| | |
|---|---|
| **Menu** | Monitoring › SNMP, then click the **Device IP** of a device (System interface: Pollers › SNMP) |
| **URL** | `/lua/pro/enterprise/snmp_device_details.lua?host=<device IP>` |
| **Available since** | ntopng 3.4 (CPU/Memory: 4.2) |
| **License** | Enterprise M and up; Usage needs Enterprise L |
| **Requirements** | The device is added in [SNMP Devices](/ui_guide/monitoring/snmp_monitoring.md) and was polled at least once; a user allowed to use SNMP |

::: info
The device link of the list works only after the first poll. If the address in the URL is not a known device, the page says "SNMP device is not found". Some tabs need the SNMP timeseries enabled in the Preferences.
:::

::: warning
Screenshots are pending: the test instance has no SNMP device, so this page is written from the code.
:::

## What You See {#what-you-see}

The title shows the device name and its address, with a way back to the SNMP devices list. Below it a row of tabs, and on the right two buttons that apply to the whole device:

| Button | What it does |
|---|---|
| **Historical Flows** | Opens the flows the device exported, filtered on it. Shown only when flows are stored in ClickHouse and the device is also a flow exporter (NetFlow/sFlow). |
| **Alerts** | Opens the [Alerts Explorer](/ui_guide/alerts/alerts_list.md) on the SNMP device alerts of this device. |

A tab that is not available is greyed out: move the mouse over it to read why (e.g. "No interfaces polled on this device yet"). The **Printer** tab appears only for printers and **Configuration** only for administrators.

## What You Can Do With It {#what-you-can-do}

- **Identify a device**: the **Overview** tab shows its model, location and uptime.
- **Find a failing or congested port**: open **Interfaces** (errors, status) or **Usage** (ports above a speed threshold).
- **Check the load of the device**: **CPU/Memory** shows CPU, memory and swap, with a link to the chart.
- **See what is connected to a port**: **Topology** (LLDP/CDP neighbours) and **MAC Addresses** (what the switch learned).
- **Look at the past**: **Historical** shows the timeseries of the device.

## Overview Tab {#tab-overview}

The default tab. A card with the system data the device reports: **IP Address**, **Description**, **ObjectID** (vendor identifier of the device type), **Uptime**, **Contact**, **Name**, **Location**, **Model** and **Service Tag**. Fields the device does not report are left out. If nothing was received, it says "No system data received from the device yet".

## Interfaces Tab {#tab-interfaces}

The ports of this device (click one to open its [port details](/ui_guide/details/snmp_interface_details.md)), with the same columns, filters and actions as the Interfaces tab of [SNMP Devices](/ui_guide/monitoring/snmp_monitoring.md#tab-interfaces), limited to this device. Available once the first ports were polled.

## Usage Tab {#tab-usage}

The busiest ports of this device, as in the Usage tab of [SNMP Devices](/ui_guide/monitoring/snmp_monitoring.md#tab-usage). Needs the Enterprise L license and the SNMP timeseries.

## CPU/Memory Tab {#tab-netsnmp}

Since 4.2. Resources of devices running the NET-SNMP agent (typically Linux servers and appliances): **Memory - Total**, **Memory - Available** (with a bar and the percentage), **Memory - Swap**, **CPU System**, **CPU Idle** and **CPU User**. The chart icon next to a value opens the Historical tab on that timeseries (shown only when the timeseries exist). The tab is greyed out when the device does not expose the NET-SNMP MIB.

## Topology Tab {#tab-topology}

The neighbours this device sees through LLDP/CDP (protocols where devices announce themselves to the cable's other end): which device and port is connected to each port. It is available only when neighbours were seen. See [SNMP Devices](/ui_guide/monitoring/snmp_monitoring.md#tab-topology).

## MAC Addresses Tab {#tab-layer-2}

The MAC addresses the switch learned on its ports (through the BRIDGE MIB). Click a column header to sort, use the search box to filter.

| Column | Meaning |
|---|---|
| **Interface Index** | Port where the address was learned; click to open the [port details](/ui_guide/details/snmp_interface_details.md). |
| **MAC Address** | Address of the device on that port; click to open the MAC page. |
| **IP Address** | Address associated to it; "N more hosts" when several. |
| **Manufacturer** | Vendor from the MAC prefix. |
| **Device Type** | Kind of device (printer, phone, workstation...) with an icon. |

## QoS Tab {#tab-qos}

Traffic of the QoS classes (priority classes of traffic) of the device ports, read every 5 minutes. Pick the filters, press **Search** and read the chart and the statistics table below it. The tab is greyed out until you turn on **Interface QoS MIB Polling** in the **Configuration** tab; after that, the first data arrives after the next poll and the tab shows a waiting message until then.

## Topology Map Tab {#tab-topology-graph}

The same LLDP/CDP neighbours as a graph, with this device in the middle. Available only when neighbours were seen.

## Interface Similarity Tab {#tab-interfaces-similarity}

Since 5.2. Pairs of ports with similar traffic in the last 24 hours, as in [SNMP Devices](/ui_guide/monitoring/snmp_monitoring.md#tab-interfaces-similarity). Needs the SNMP timeseries.

## Printer Tab {#tab-printer}

Only for devices that report as printers. A card with the printer **Operational Status** (idle, printing, warm-up...), its **Current Status** (every error set: low paper, no toner, door open, jammed, offline, service requested...), serial number, input tray level and capacity, and the supplies (toner, colorant) with their level and capacity.

## Historical Tab {#tab-historical}

The timeseries of the device (for example the CPU and memory charts, or the traffic of its ports) with the usual chart tools: time range, comparison and export. Needs the SNMP timeseries enabled in the Preferences.

## Configuration Tab {#tab-config}

Administrators only. One switch, **Interface QoS MIB Polling**: when on, ntopng also reads the QoS MIB of the ports of this device. Changing it shows an unsaved changes bar: **Save** applies it, **Discard** goes back. It enables the QoS tab.

## Related Pages {#related-pages}

- [SNMP Devices](/ui_guide/monitoring/snmp_monitoring.md): the list of devices, and add or import them.
- [Alerts Explorer](/ui_guide/alerts/alerts_list.md): the alerts of the device.
- [Preferences](/ui_guide/admin/preferences.md): enable SNMP polling and timeseries.
