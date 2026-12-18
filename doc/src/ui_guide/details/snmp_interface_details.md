---
title: "SNMP Interface Details: Port Status, Errors, Speed and Learned MAC Addresses"
description: "SNMP monitoring of one switch or router port: status, speed, errors, LLDP neighbour, learned MAC addresses, flows and port settings."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "layer_2|MAC Addresses", "historical|Historical Data", "config|Configuration"]
---

# SNMP Interface Details {#snmp-interface-details}

Everything ntopng reads with SNMP (the standard protocol to read the status of network equipment) from one port of a switch, router or firewall. It answers "is this port up, how fast is it, does it have errors, and what is connected to it?".

| | |
|---|---|
| **Menu** | Monitoring › SNMP, open a device, then click a port in its **Interfaces** tab (System interface: Pollers › SNMP) |
| **URL** | `/lua/pro/enterprise/snmp_interface_details.lua?host=<device IP>&snmp_port_idx=<port index>` |
| **Available since** | ntopng 3.4 |
| **License** | Enterprise M and up |
| **Requirements** | The device is added in [SNMP Devices](/ui_guide/monitoring/snmp_monitoring.md) and polled at least once; a user allowed to use SNMP |

::: info
If the device or the port is not known, the page says that the SNMP device or interface "cannot be found". The **Historical** tab needs the SNMP timeseries enabled in the Preferences.
:::

::: warning
Screenshots are pending: the test instance has no SNMP device, so this page is written from the code.
:::

## What You See {#what-you-see}

The page title shows the path **SNMP Devices › device name (IP address) › port name**, with the port role in brackets when one is set. Click the first two parts to go back to the list or to the device. Below it a row of tabs, and on the right buttons that open related pages:

| Button | What it does |
|---|---|
| **Alerts** | Opens the [Alerts Explorer](/ui_guide/alerts/alerts_list.md) on the SNMP device alerts of this port. Always shown. |
| **Historical Flows** | Opens the stored flows exported through this port. Needs flows stored in ClickHouse and the device also exporting flows (NetFlow/sFlow). |
| **Ingress Live Flows** | Live flows (current connections) entering the device through this port. Shown only when the device also exports flows. |
| **Egress Live Flows** | Live flows leaving the device through this port. Same condition. |
| **AS View** | Traffic of this port grouped by autonomous system (AS, the network of an internet provider). Same condition. |

A tab that is not available is greyed out: move the mouse over it to read why. **Configuration** is shown only to administrators.

## What You Can Do With It {#what-you-can-do}

- **Check that a port is working**: the **Overview** tab shows its administrative and operational status, speed and duplex.
- **Find a faulty cable or port**: look at **In Errors**, **Out Errors** and **In Discards**; a **Low port speed** warning means the port negotiated less than expected.
- **See what is connected**: the LLDP rows show the remote device and port; **MAC Addresses** lists the hosts learned on the port.
- **Look at the past**: **Historical** charts the traffic of the port.
- **Tune the port**: **Configuration** sets alerts, role and speeds.

## Overview Tab {#tab-overview}

The default tab. A card with the data the device reports for the port. Rows the device does not report are left out.

| Row | Meaning |
|---|---|
| **Interface** | Index of the port on the device. |
| **Name** | Port name, with a **Trunk** badge when the port carries several VLANs. |
| **Alias** | Description set on the device, shown when different from the name. |
| **Interface Role** | Role you assigned (see Configuration), shown when not "Other". |
| **Interface Type** | Kind of port (e.g. Ethernet) and its SNMP code. |
| **Interface IP** | Addresses of the port; click to open the host. |
| **VLAN** | VLAN of the port, when known. |
| **Uplink (Out) Speed**, **Downlink (In) Speed** | Speed of the port. Not shown for loopback ports. Administrators get a cog that opens **Configuration**. A **Low port speed** warning appears on slow ports. |
| **Administrative Status**, **Operational Status** | Whether the port is enabled and whether it is really up. |
| **Duplex Status** | Full or half duplex. |
| **In Discards**, **In Errors**, **Out Errors** | Packets dropped or damaged on the port. |
| **Last Change** | How long ago the status last changed. |
| **In Bytes**, **Out Bytes** | Total traffic counted by the port. |
| **MAC Addresses** | A warning "Multiple MACs on non-trunk port" when several hosts appear on a port that is not a trunk (e.g. an unmanaged switch plugged in). |
| **Remote Port ID**, **Remote Port Description**, **Remote System**, **Remote System Description** | The neighbour seen with LLDP (devices announce themselves to the other end of the cable). The remote system links to the [device](/ui_guide/details/snmp_device_details.md) Topology tab; the port ID links to the MAC page when known. |
| **Last In Usage**, **Last Out Usage** | Percentage of the port speed used in the last poll, with the rate. Shown when usage was measured. |

## MAC Addresses Tab {#tab-layer-2}

The MAC addresses (hardware addresses of network cards) the device learned on this port, through the BRIDGE MIB. Greyed out with "No MAC addresses learned on this interface" when none were seen. Click a column header to sort, use the search box to filter. The columns are the same as in the MAC Addresses tab of [SNMP Device Details](/ui_guide/details/snmp_device_details.md#tab-layer-2): **MAC Address**, **IP Address**, **Manufacturer** and **Device Type**.

## Historical Tab {#tab-historical}

The timeseries charts of the port (traffic in and out), with the usual period and chart controls. In the metrics table, the downlink and uplink rows link to the flows of the port in the historical flows explorer. Greyed out with "Enable the SNMP timeseries in the Preferences" until the timeseries are on.

## Configuration Tab {#tab-config}

Shown only to administrators. The settings apply to this port only; the global ones are in the device Configuration tab, linked at the bottom of the page. Change the fields, then press the save button that appears with the unsaved changes bar (or discard). A message confirms the save, or reports an error.

| Field | Meaning |
|---|---|
| **Interface Admin Status** | Enables or disables the port on the device itself. Shown only when the device allows SNMP writes. |
| **Exclude From Usage** | Leaves the port out of the Usage page. Not shown for loopback ports. |
| **Port Role** | Role of the port (Customer, Internal LAN, Internet Connectivity, IX, Peering, Transit, Transit + Peering + IX, Other). Used to classify traffic. |
| **Interface Operational Status Change Alerts** | Raises an alert when the port goes up or down. |
| **Interface Duplex Status Change Alerts** | Alert when the duplex mode changes. |
| **Interface Discards/Errors Alerts** | Alert when errors or discards grow. |
| **Uplink (Out) Speed**, **Downlink (In) Speed** | Speed in Gbit used to compute the usage percentage. Hidden for loopback ports. The advertised speed is shown below; **Reset Speed** goes back to it. |

::: warning
Turning off **Interface Admin Status** shuts the port down on the real device and can cut the connectivity of whatever is behind it.
:::

## Related Pages {#related-pages}
- [SNMP Device Details](/ui_guide/details/snmp_device_details.md): the device that owns the port.
- [SNMP Devices](/ui_guide/monitoring/snmp_monitoring.md): the list of devices and ports.
