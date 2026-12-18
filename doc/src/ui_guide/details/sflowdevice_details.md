---
title: "sFlow Device Details: Switch and Router Port Statistics from sFlow Counters"
description: "Ports of one sFlow device: status, speed, traffic, errors and the sFlow/SNMP ratio. sFlow collector port monitoring and bandwidth monitoring."
outline: [2, 3]
tab_param: page
tabs: ["interfaces|Interfaces", "historical|Historical Data"]
---

# sFlow Device Details {#sflowdevice-details}

The ports (interfaces) of one device (switch, router, firewall: the sFlow agent) that sends sFlow counters to ntopng. It answers "which ports of this device are up, how fast are they, how much traffic do they carry and do they have errors?".

| | |
|---|---|
| **Menu** | Flows › Flow Exporters › sFlow Counter Exporters, then click the **IP Address** of a device (or its interfaces button) |
| **URL** | `/lua/pro/enterprise/sflowdevice_details.lua?ip=<device IP>` |
| **Available since** | ntopng 4.2 |
| **License** | Enterprise M or higher |
| **Requirements** | A network interface selected (not the System interface), the device seen at least once |

::: info
Without the device address in the link, ntopng goes back to the [sFlow Exporters](/ui_guide/flows/sflow_exporters.md) list. Send the sFlow counters to ntopng with nProbe.
:::

::: warning
Screenshots are pending: the test instance has no sFlow device, so this page is written from the code.
:::

## What You See {#what-you-see}

The title shows **sFlow Exporters** and the device address, with a way back to the list. Below it come two tabs and a table with one row per port of the device, searchable with the **Search** box and sorted by **SNMP Index**. A note below the table explains the SNMP columns. If the device has not sent counters yet, the table says "No sFlow counters received from this device yet".

| Column | Meaning |
|---|---|
| **Actions** | Buttons to open the port charts and its SNMP interface (see [Actions](#actions)). |
| **SNMP Index** | Number of the port on the device. |
| **SNMP Interface** | Name of the port. Filled when an SNMP device with the same IP address exists; otherwise the index is shown. |
| **Type** | Type of the port (e.g. Ethernet). |
| **Speed** | Speed of the port. |
| **Duplex** | **Full-Duplex** or **Half-Duplex**. |
| **Status** | **Up** (green) or **Down** (red). |
| **Promisc** | **Yes** (highlighted) when the port listens to all the traffic it sees. |
| **In Bytes**, **Out Bytes** | Traffic received and sent by the port. |
| **In Errors**, **Out Errors** | Errors counted on the port. |
| **Counters/SNMP Ratio** | How much of the traffic read with SNMP the sFlow counters report, in the last 30 minutes. A bar: green above 0.8, red at 0.8 or below (the counters miss traffic). If it cannot be computed, the reason is shown instead. Needs a matching SNMP device. |

## What You Can Do With It {#what-you-can-do}

- **Find a port**: type part of its name or index in **Search**.
- **Spot a busy or failing port**: sort by **In Bytes**, **Out Bytes** or the error columns.
- **Check the sFlow data is complete**: look at **Counters/SNMP Ratio**; a red bar means missing traffic.
- **See a port over time**: click its chart button.

## Actions {#actions}

Both buttons only open other pages: nothing is changed.

### Timeseries {#timeseries}

The chart button (**Timeseries**) opens the charts of that port. It is disabled with "Enable the flow exporters timeseries in Settings > Preferences > Timeseries" until that preference is on.

### SNMP Interface {#snmp-interface}

The ethernet button (**SNMP interface**) opens the [SNMP interface](/ui_guide/details/snmp_interface_details.md) with the same device IP and port. It is disabled with "No matching SNMP device found" when the device is not among the SNMP devices.

## Interfaces Tab {#tab-interfaces}

The default tab: the port table above.

## Historical Data Tab {#tab-historical}

Charts of the whole device. It is greyed out, with the message "Enable the flow exporters timeseries in Settings > Preferences > Timeseries", until the flow exporters timeseries are enabled.

## Related Pages {#related-pages}

- [sFlow Exporters](/ui_guide/flows/sflow_exporters.md): the list of sFlow devices.
- [SNMP Interface Details](/ui_guide/details/snmp_interface_details.md): the SNMP view of a port.
- [SNMP Devices](/ui_guide/monitoring/snmp_monitoring.md): where the device must be defined to get port names and the ratio.
