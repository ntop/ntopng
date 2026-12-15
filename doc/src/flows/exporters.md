---
title: "Flow Exporters"
description: "A flow exporter is any network device or software that generates and sends flow data to a collector. It's essentially the source of flow information in..."
outline: [2, 3]
lastUpdated: 2026-10-21T10:36:08+02:00
---
# Flow Exporters {#flow-exporters}

A flow exporter is any network device or software that generates and sends flow data to a collector. It's essentially the source of flow information in network monitoring.

Key exporters caracteristics include:

- Flow Creation: Examines packets and groups them into flows based on 5-tuple (source IP, destination IP, source port, destination port, protocol)
- Statistics Aggregation: Counts bytes, packets, tracks TCP flags, timestamps
- Protocol Support: Exports in a specific flow format (NetFlow v5/v9, IPFIX, sFlow)
- Configurable Export: Destination IP/port, sampling rate, template refresh rates

![exporters](../img/exporters.png)

In the above figure

- All exporters send to nProbe, not directly to ntopng
- nProbe becomes the single exporter from ntopng's perspective
- ntopng sees flows coming from nProbe's IP (e.g., 127.0.0.1)

Management happens at nProbe level:

- Configure exporters to send to nProbe's IP:port
- nProbe handles protocol translation, load balancing
- Exporters are "hidden" from ntopng

## Collecting sFlow {#sflow-collection}

nProbe collects the flows and sends them to ntopng (see [Using ntopng with nProbe](/using_with_other_tools/nprobe.md)).
E.g. with sFlow agents exporting to port 6343 of the ntopng host:

```bash
nprobe -i none -n none --collector-port 6343 --zmq tcp://127.0.0.1:5556
ntopng -i tcp://127.0.0.1:5556
```

The dashboard and the other pages fill with the collected data. More in the
[sFlow collection blog post](https://www.ntop.org/nprobe/sflow-collection-and-analysis-with-nprobe-and-ntopng).
NetFlow and IPFIX work the same way, on the port set with `--collector-port`.

## Exporters in ntopng {#exporters-in-ntopng}

| Page | What it shows |
|---|---|
| [nProbe](/ui_guide/if_stats/nprobe.md) | The nProbe instances sending flows, with a diagram exporters › probes › ntopng, and their exported and lost flows. |
| [Exporters/Interfaces Stats](/ui_guide/if_stats/exporters_interfaces_stats.md) | Every flow exporter and its interfaces, with traffic and the Flow/SNMP ratio. |
| [sFlow Counter Exporters](/ui_guide/if_stats/sflow_exporters.md) | The sFlow devices whose interface counters nProbe forwards, with their ports. |
| [Sites](/ui_guide/dashboard/sites_dashboard.md) | Exporters grouped by location (see [Move a Flow Exporter to a Site](/ui_guide/dashboard/sites_dashboard.md#exporter-to-site)). |

Exporter sites also appear in the live flows and in the dashboard; with historical flows you can search
flows by site. The bandwidth usage per application of the exporter interfaces is described in
[Exporter Interfaces Bandwidth Usage per Application](/flows/exporters_bandwidth_usage.md).

## Flow/SNMP Ratio {#flow-snmp-ratio}

The **Flow/SNMP** ratio of an exporter interface (**Counters/SNMP** for sFlow devices) divides the interface
traffic reported by the flows by the traffic of the same interface read via SNMP, over the last 5 minutes
(SNMP is polled every 5 minutes). Flows do not count layer-2 headers and non-IP traffic, so typical values are
0.8-0.9 (0.9: the flows report 90% of the traffic seen by SNMP); much lower values mean missing flows
(e.g. sampling or drops). It is computed only when the flow device and SNMP timeseries are enabled and the
device is configured in [SNMP](/ui_guide/monitoring/snmp_monitoring.md).
