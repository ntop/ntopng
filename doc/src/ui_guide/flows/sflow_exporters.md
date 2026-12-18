---
title: "sFlow Exporters: sFlow Counter Collector Devices and Interface Statistics"
description: "List of the devices (sFlow agents) sending sFlow counters to ntopng through nProbe, with SNMP name, description and location, for network and bandwidth monitoring."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "historical|Historical Data"]
---

# sFlow Exporters {#sflow-exporters}

The devices (switches, routers, firewalls: the sFlow agents) whose sFlow counters reach the selected interface through nProbe. It answers "which sFlow devices are sending me data, and what are they?". From here you open the ports of a device and its traffic charts.

| | |
|---|---|
| **Menu** | Flows › Flow Exporters › sFlow Counter Exporters |
| **URL** | `/lua/pro/enterprise/sflowdevices_stats.lua` |
| **Available since** | ntopng 4.2 |
| **License** | Enterprise M or higher |
| **Requirements** | A network interface selected (not the System interface), at least one sFlow device seen, not nEdge |

::: info
The menu entry is hidden until a sFlow device has been seen. Send sFlow counters to ntopng with nProbe (the exporters forward the counters of the device to the ntopng interface). Until then the page shows a "Feature Not Available" message.
:::

![sFlow Exporters](../../img/ui_guide/ui-sflow_exporters.png "sFlow Exporters page when no sFlow device has been seen yet")

## What You See {#what-you-see}

When no device has been seen, the page shows **Feature Not Available - No sFlow devices configured**, as in the picture. When devices exist, the page shows an introduction and a table with one row per device (searchable with the **Search** box, sorted by IP address by default):

| Column | Meaning |
|---|---|
| **Actions** | Buttons to open the device interfaces, its charts and its SNMP device (see [Actions](#actions)). |
| **IP Address** | IP address of the sFlow device. The small arrow icon next to it opens the device interfaces. |
| **SNMP Device Name** | Name of the SNMP device with the same IP address. When there is none, it shows "No matching SNMP device found". |
| **SNMP Description** | Description of that SNMP device. |
| **SNMP Location** | Location of that SNMP device. |

The SNMP columns are filled only when a device with the same IP address is defined among the [SNMP devices](/ui_guide/monitoring/snmp_monitoring.md). A note below the table repeats this. If the table is empty, it says "No sFlow devices seen yet": devices appear when nProbe forwards their sFlow counters to the interface.

## What You Can Do With It {#what-you-can-do}

- **Find a device**: type part of its IP address or SNMP name in **Search**.
- **Sort devices**: click a column title, e.g. **IP Address**.
- **Check the ports of a device**: click the interfaces button of its row.
- **See traffic over time**: open the charts of a device (needs the timeseries enabled).
- **Jump to the SNMP device**: open it from the row, when it exists.

## Actions {#actions}

Each row has three buttons in the **Actions** column. They only open pages: nothing is changed or saved. They were not clicked on the test instance because it has no sFlow device: they are described from the page code.

### Device Interfaces {#device-interfaces}

The ethernet button (**Device interfaces**) opens the [device details](/ui_guide/details/sflowdevice_details.md): the ports of the device, with status, speed, traffic and errors from its sFlow counters. The **Timeseries** button of a port there opens the [sFlow Device Interface](/ui_guide/details/sflowdevice_interface_details.md) chart. With a matching SNMP device it also shows the port names and the Counters/SNMP ratio (how much of the SNMP traffic the sFlow counters report). It has two tabs: **Interfaces** and **Historical Data**.

### Timeseries {#timeseries}

The chart button (**Timeseries**) opens the **Historical Data** charts of the device. It is disabled with the message "Enable the flow exporters timeseries in Settings > Preferences > Timeseries" until that preference is on.

### Open SNMP Device {#open-snmp-device}

The server button (**SNMP device**) opens the [SNMP device](/ui_guide/details/snmp_device_details.md) with the same IP address. It is disabled with "No matching SNMP device found" when none exists.

## Overview and Historical Data Tabs {#tabs}

Choosing a device (an `ip` in the address) shows two tabs at the top of the page: **Overview** (the list above) and **Historical Data** (charts of that device). **Historical Data** is disabled until a device is selected and the exporters timeseries are enabled.

## Related Pages {#related-pages}

- [sFlow Device Interface](/ui_guide/details/sflowdevice_interface_details.md): traffic chart of one port of a device.
- [sFlow Device Details](/ui_guide/details/sflowdevice_details.md): ports and charts of one device.
- [Exporters Interfaces](/ui_guide/flows/exporters_interfaces_stats.md): interfaces of the flow exporters.
- [nProbe Instances](/ui_guide/flows/nprobe.md): the nProbe instances that forward the sFlow counters.
- [Observation Points](/ui_guide/flows/observation_points.md): exporters grouped by observation point.
