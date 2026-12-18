---
title: "nProbe Instances: Monitor Your NetFlow/IPFIX/sFlow Collectors and Probes"
description: "Health of every nProbe sending flows to ntopng: version, license, exported and dropped flows and packets, flow exporters and their interfaces."
outline: [2, 3]
tab_param: page
tabs: ["nprobe|nProbe", "exporters|Exporters", "interfaces|Interfaces", "exporter_map|Exporters Map", "sites_map|Sites", "historical_probe|Historical Data"]
---

# nProbe {#nprobe}

The nProbe instances that send flows to this ntopng (nProbe collects NetFlow, IPFIX and sFlow
from your routers and switches, or captures packets, and forwards the flows). It answers "are my
probes healthy and losing nothing?".

| | |
|---|---|
| **Menu** | Flows › Flow Exporters › nProbe |
| **URL** | `/lua/pro/enterprise/nprobe.lua` |
| **Available since** | ntopng 6.2 |
| **License** | Enterprise M and up |
| **Requirements** | A network interface selected (not the System interface); at least one nProbe sending flows to the interface |

![nProbe](../../img/ui_guide/ui-nprobe.png "nProbe instances, no probe connected yet")

## What You See {#what-you-see}

At the top, a short description and the tabs shared with the other flow exporter pages:
**nProbe** (this page), **Exporters**, **Interfaces**, **Exporters Map**, **Sites** and
**Historical Data**. Some tabs are greyed out when their data is not available. On the test instance a notice
said the flow exporters timeseries were disabled and can be enabled in the preferences; they feed
**Historical Data**.

Below there are two blocks, refreshed every 10 seconds.

**Flow diagram.** A Sankey diagram (flows drawn as bands of different width) from the flow
exporters, through the nProbe instances, to ntopng. The wider the band, the larger the value.
Click a node to open its page. The two buttons above it choose what the width means:

| Button | Meaning |
|---|---|
| **Total Flows** | Number of flows received. |
| **Total Drops** | Number of flows lost or dropped. |

Without nProbe instances the diagram shows "No nProbe instances found" and the table shows
"No nProbe instances connected to this interface yet: start nProbe with --zmq pointing to it".

![Total Drops](../../img/ui_guide/ui-nprobe-total-drops.png "Diagram drawn by Total Drops")

**Table of probes**, one row per nProbe instance:

| Column | Meaning |
|---|---|
| **Actions** | Buttons to open the exporters, the interfaces and the host page of the probe (see [Actions](#actions)). |
| **Probe** | Name or IP address of the nProbe. When the probe is also a host seen by ntopng, a magnifier opens its host page. |
| **Instance Name** | Name given to the nProbe instance. |
| **Version (nProbe)** | nProbe version. |
| **IfName (ntopng)** | The ntopng interface that receives the flows. |
| **IfName (nProbe)** | The interface nProbe listens on. Shows "Collector mode" when nProbe collects flows from exporters instead of capturing packets. |
| **Exporters** | Number of flow exporters (routers, switches) sending flows through the probe. |
| **Interfaces** | Number of exporter interfaces seen. |
| **Exported Flows** | Flows sent to ntopng. |
| **Failed Exports** | Flows the probe saw missing in collector mode (see the notes below the table). |
| **Captured Pkts** | Packets captured by the probe. |
| **Capture Drops** | Packets the probe dropped while capturing (probe mode). |
| **Edition** | nProbe edition. |
| **Last Update** | How long ago the probe last sent its data. |
| **License** | nProbe license; "No license" when none. |
| **Maintenance** | Maintenance expiry of the license; "Expired" when over. |
| **Public IP** | Public IP address of the probe. |
| **UUID** | Unique identifier of the instance. |

The four counters (**Exported Flows**, **Failed Exports**, **Captured Pkts**, **Capture Drops**)
show an up arrow when they grew since the previous refresh and a dash when they did not.
The page ends with notes explaining **Failed Exports** and **Capture Drops**: Failed Exports
happens in collector mode, when packets were lost between the exporter and nProbe or nProbe was
overloaded; Capture Drops are packets nProbe could not account for in the exported flows.

## What You Can Do With It {#what-you-can-do}

- **Check the probes are alive**: sort by **Last Update**; an old value means the probe stopped sending.
- **Find lossy probes**: switch the diagram to **Total Drops**, or sort by **Failed Exports** or **Capture Drops**.
- **Check licenses**: look at **License** and **Maintenance** before they expire.
- **See what a probe collects**: use the row buttons to open its exporters and their interfaces.
- **Search**: type part of a probe name, IP or version in **Search**.

## Actions {#actions}

### Table toolbar {#table-toolbar}

Above the table: the page size menu, **Reset Columns Size** (restores the column widths of your
browser), the refresh button, **Visible Columns** and **Search**.

![Visible columns](../../img/ui_guide/ui-nprobe-column-menu.png "Visible Columns menu")

**Visible Columns** lists every column with a switch to show or hide it. The choice is kept in
your browser only.

### Row buttons {#row-buttons}

Each probe row has up to three buttons in **Actions**. They open pages and change nothing.

| Button | What it does |
|---|---|
| **Exporters** | Opens the list of exporters of this probe. |
| **Interfaces** | Opens the interfaces of the exporters of this probe. |
| **Probe host** | Opens the host page of the probe. Disabled with a tooltip when the probe host is not active in memory. |

These buttons appear only when a probe is connected: the test instance had none, so they are
described from the code and not shown in a screenshot.

## Related Pages {#related-pages}

- [Flow Exporter Historical Data](/ui_guide/details/exporter_details.md): traffic history of one exporter
- [Exporters/Interfaces Stats](/ui_guide/flows/exporters_interfaces_stats.md): all exporter interfaces and their traffic
- [sFlow Counter Exporters](/ui_guide/flows/sflow_exporters.md): switches sending sFlow counters
