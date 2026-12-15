---
title: "sFlow Device Interface: Port Traffic Chart of an sFlow Exporter"
description: "Historical traffic chart of one port of a switch or router sending sFlow counters, for bandwidth monitoring and network observability."
outline: [2, 3]
---

# sFlow Device Interface {#sflowdevice-interface-details}

The traffic over time of one port (interface) of an sFlow device, such as a switch or router that sends its sFlow counters to ntopng through nProbe. It answers "how much traffic did this port send and receive in the past?".

| | |
|---|---|
| **Menu** | Network › Exporters › sFlow Counter Exporters, open the device interfaces, then click the **Timeseries** button of a port |
| **URL** | `/lua/pro/enterprise/sflowdevice_interface_details.lua?ip=<device IP>&snmp_port_idx=<port index>&page=historical` |
| **Available since** | ntopng 5.4 |
| **License** | Enterprise M or higher |
| **Requirements** | An sFlow device seen on the selected interface, the flow exporters timeseries enabled in Settings › Preferences › Timeseries |

::: info
Without both the device IP and the port index in the address, the page goes back to [sFlow Exporters](/ui_guide/if_stats/sflow_exporters.md). The **Timeseries** button of a port is disabled until the flow exporters timeseries are enabled, and until traffic of that port has been stored.
:::

::: warning
Screenshots are pending: the test instance has no sFlow device, so this page is written from the code.
:::

## What You See {#what-you-see}

The page title shows the path **sFlow Counter Exporters › device IP address › Interface &lt;port index&gt;**. Click the first two parts to go back to the list of devices or to the ports of the device.

Below the title there is the historical chart of the port, the same chart used by the other historical pages of ntopng:

| Area | Meaning |
|---|---|
| **Traffic (Tx/Rx)** | Bits per second sent by the port (above the axis) and received by the port (below the axis), sampled every 5 minutes from the sFlow counters of the device. |
| Time selector | Choose the period to show (last hour, day, week...) or drag on the chart to zoom. |

## What You Can Do With It {#what-you-can-do}

- **Spot a busy port**: look for peaks in the sent or received traffic. E.g. a flat line at the port speed means the link is saturated.
- **Compare periods**: change the time range to see whether today looks like last week.
- **Go back to the ports**: click the device IP in the title and compare the totals of all its ports.

## Actions {#actions}

The page has no buttons that change data. The chart toolbar only changes what is shown (period, zoom, export of the chart data); nothing is saved on the instance.

## Related Pages {#related-pages}

- [sFlow Exporters](/ui_guide/if_stats/sflow_exporters.md): the list of sFlow devices, where this page is reached.
