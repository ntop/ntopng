---
title: "Interface: Network Interface Traffic, Packets, Applications and Settings"
description: "Monitor one network interface: throughput, drops, DPI applications, visited sites, packet statistics, charts, reports, disaggregation and settings."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "networks|Networks", "traffic|Traffic", "historical|Historical Data", "trafficprofiles|Traffic Profiles", "traffic_recording|Recording", "traffic_report|Report", "disaggregation|Disaggregation", "config|Settings"]
---

# Interface {#interface}

The page of one network interface ntopng monitors (a network card, a mirror/SPAN port, a flow collector...). It answers "how is the traffic on this link, and is ntopng keeping up with it?". Each tab shows one aspect of the interface.

| | |
|---|---|
| **Menu** | Interface selector in the top bar, then the interface name (Light view: Network › Interface Details) |
| **URL** | `/lua/if_stats.lua` |
| **Available since** | All versions (Sites tab: ntopng 3.0) |
| **License** | Community; Sites and Traffic Profiles need Pro, Report needs Enterprise M |
| **Requirements** | A network interface selected (not the System interface); Disaggregation and Settings for administrators only |

![Interface](../../img/ui_guide/ui-interface.png "Interface, Overview tab")

## What You See {#what-you-see}

The top bar shows the interface name and the tabs. Which tabs appear depends on the interface type, the license and the user. A tab that is greyed out is not usable yet: hover it to read why (e.g. no timeseries enabled, no traffic profile defined, n2disk not installed).

| Tab | Shows | Needs |
|---|---|---|
| [Overview](#tab-overview) | State, key figures, throughput, packet capture | Always |
| [Networks](#tab-networks) | Interface addresses and broadcast domains | Packet capture interface |
| [Traffic](#tab-traffic) | Traffic by application, category, packets (TCP analysis, distributions, ICMP) and visited sites | Always (Packets: packets received; Sites: Pro license, ClickHouse) |
| [Historical Data](#tab-historical) | Charts over time | Timeseries enabled |
| [Traffic Profiles](#tab-traffic-profiles) | Traffic of each profile | Pro license, a profile defined |
| [Recording](#tab-recording) | Packet recording with n2disk | Administrator, n2disk |
| [Report](#tab-report) | Daily, weekly, monthly traffic | Enterprise M, RRD timeseries |
| [Disaggregation](#tab-disaggregation) | Split traffic into sub-interfaces | Administrator |
| [Settings](#tab-settings) | Interface configuration | Administrator |

## What You Can Do With It {#what-you-can-do}

- **Check the link**: compare the throughput with the interface speed and watch **Dropped Packets** on the Overview. Drops mean ntopng cannot keep up with the capture.
- **Find network problems**: on **Traffic** > **Packets**, many TCP retransmissions or lost packets point to congestion or a faulty link.
- **See what the traffic is made of**: **Traffic** groups it by application (found by deep packet inspection, DPI) or by category.
- **Go back in time**: **Historical Data** charts the interface over any period.
- **Capture packets now**: **Live capture** in the **⋮** menu downloads a pcap of the next seconds.

## Actions {#actions}

### Pause and Resume {#pause}

The **Pause** button (Overview, Pause/Resume) stops ntopng from analysing the traffic of the interface until you press **Resume**. While paused the interface shows **Paused** and a notice with a **Resume** button. It appears only when the interface can be paused (administrators).

### The ⋮ Menu {#more-menu}

![The menu](../../img/ui_guide/ui-interface-menu.png "The ⋮ menu of the Overview tab")

| Item | What it does |
|---|---|
| **Live capture** | Opens the [Live capture](#live-capture) dialog. Only for packet capture interfaces. |
| **Service Map** | Opens the service map of the interface (Enterprise). |
| **Periodicity Map** | Opens the periodicity map of the interface (Enterprise). |
| **Reset Drop Counters** | Sets the dropped packets counters to zero, keeping all other counters. |
| **Reset All Counters** | Sets all the counters of the interface to zero (traffic, packets, hosts statistics). |

The two reset items appear for administrators and ask for confirmation. They act at once on the live instance.

::: warning
**Reset All Counters** erases the statistics since the interface started: it cannot be undone. Timeseries already saved are kept.
:::

### Live Capture {#live-capture}

![Live capture](../../img/ui_guide/ui-interface-live-capture.png "Live capture dialog")

| Field | Meaning | Example |
|---|---|---|
| **Duration** | How long to capture: 10 s, 30 s, 1 min (default), 5 min or 10 min | 1 min |
| **Filter (BPF)** | Optional filter, only matching packets are saved | `host 192.168.1.1 and port 443` |

**Download pcap** captures for the chosen time and downloads the pcap file, to open in Wireshark.

## Overview Tab {#tab-overview}

The default tab. From top to bottom:

- **Header**: name, **Active** or **Paused** status, ID, capture library (e.g. PF_RING), speed and MAC address, with the **Pause** button and the **⋮** menu.
- **Problems**: a list shown only when something is wrong (dropped packets, flows dropped by a probe, flow export drops, lost alerts, a recording gap, netfilter queue nearly full). Each line may link to the chart of the problem.
- **Throughput**, **Traffic**, **Hosts** and **Active flows** tiles. Click a tile to open the interface charts, the Traffic tab, the hosts list or the live flows.
- **Throughput, last 2.5 minutes**: sent and received traffic, with a **Charts** link to the historical chart.
- **Packet capture**: capture family, MTU, speed and dropped packets. For interfaces fed by a flow collector (ZMQ) it becomes **Flow collection**: probes, collected and discarded flows, messages received and dropped.
- Panels shown only when they apply: traffic split (sent/received, local/remote), top local and remote hosts, top applications, syslog statistics, netfilter statistics, database statistics.

![Technical details](../../img/ui_guide/ui-interface-technical-details.png "Technical details open")

**Technical details** opens a list of internal counters: name, behaviour anomalies (how many times the flows or the score of a host went out of the expected range), disk space used, flow export status, packet recording window and the ZMQ encryption key, when they apply.

## Networks Tab {#tab-networks}

![Networks](../../img/ui_guide/ui-interface-networks.png "Networks tab")

- **IP addresses**: the addresses and masks of the interface, as set in the operating system.
- **Broadcast Domain**: the local subnets found by looking at ARP traffic, with the number of ARP packets seen. Click a domain to see its hosts. A domain marked **Ghost** does not belong to any network of the interface addresses: a device may be misconfigured (see the [Ghost Networks check](/checks_guide/interface.md)).

### Reset Broadcast Domains {#reset-broadcast-domains}

![Reset](../../img/ui_guide/ui-interface-networks-reset.png "Confirmation to reset the broadcast domains")

Asks for confirmation, then forgets the broadcast domains seen so far: they are learned again from the ARP traffic. Only for packet capture interfaces.

## Traffic Tab {#tab-traffic}

How the traffic of the interface splits. Four views, chosen with the buttons under the tabs. A view that cannot be used is greyed out; hover it to read why. In ASN mode only **Sites** is shown.

### Applications {#tab-applications}

![Applications](../../img/ui_guide/ui-interface-ndpi.png "Applications view")

Two groups of charts: **Since Startup** (top applications and breed, i.e. how safe the protocol is) and **Live Flows** (top applications and TCP flags of the flows now active). The table lists, for each application, the packets, bytes sent and received and the share of traffic.

#### Row Actions {#applications-row-actions}

![Row actions](../../img/ui_guide/ui-interface-ndpi-actions.png "Application row Actions menu")

| Item | What it does |
|---|---|
| **Historical Flows** | Opens the flows of the application stored in the database |
| **Live Flows** | Opens the active flows of the application |
| **Timeseries** | Opens the chart of the application (when timeseries are enabled) |

### Categories {#applications-category}

![Category](../../img/ui_guide/ui-interface-ndpi-category.png "Applications grouped by category")

The table shows the categories (Web, RemoteAccess, Network...), the applications each contains and their traffic. Its row menu opens the flows of the category.

### Packets {#tab-protocols}

![Packets](../../img/ui_guide/ui-interface-protocols.png "Packets view")

- **TCP Packets Analysis**: **Retransmissions**, **Out of Order** and **Lost** packets, with their share of all packets.
- **Packet distributions**: bars for packet size, IP version, TCP flags, precedence (DSCP) classes and ARP requests/replies.
- **ICMP**: the **ICMP Stats** table (message, type, code, packets) and the **Top ICMP Hosts** table. The **ICMP Version** menu chooses ICMPv4 or ICMPv6.

![ICMP version](../../img/ui_guide/ui-interface-protocols-icmp-version.png "ICMP Version menu")

Each table has the usual controls: rows per page, column chooser and refresh.

### Sites {#tab-sites}

![Sites](../../img/ui_guide/ui-interface-sites.png "Sites view")

**Top Visited Sites**: the web sites most contacted by the local hosts in the time range chosen with the date picker, from their HTTP, TLS, QUIC and DNS flows, with the number of contacts (flows) and the share of each. The sites are read from the historical flows: a flow is counted once it is written to ClickHouse.

::: info
Needs a Pro license and ClickHouse: the view is greyed out without ClickHouse.
:::

## Historical Data Tab {#tab-historical}

![Historical Data](../../img/ui_guide/ui-interface-historical.png "Historical Data tab")

The charts of the interface over time. Controls:

- **Time range menu**, two date fields and **Apply**: choose a preset or an interval.

![Time range](../../img/ui_guide/ui-interface-historical-range.png "Time range presets, from Last 10 Mins to Last Month")

- The refresh button reloads the chart.
- **Metric menu** (e.g. **Traffic (RX + TX)**), **Separate** / **Combined**, **Stacked**: pick the metric and how series are drawn. The legend toggles each series, also compared with the previous period.
- Below the chart: **Metric**, **Average**, **95th Percentile**, **Max**, **Min** and **Total**, then a table of the top applications of the period.

### Actions Menu {#historical-actions}

![Actions menu](../../img/ui_guide/ui-interface-historical-actions.png "Actions menu")

| Item | What it does |
|---|---|
| **Manage Snapshots** | Save, open or delete a view of the chart |
| **Export Chart Image as .png** | Downloads the chart as an image |
| **Jump to Historical Flows** | Opens the flows of the same period |

### Manage Timeseries {#manage-timeseries}

![Manage Timeseries](../../img/ui_guide/ui-interface-historical-manage.png "Manage Timeseries, Manage tab")

The **Manage Timeseries** tab lists the series on the chart: tick **Past** (same period before), **Avg** or **95th Perc** to add those lines.

![Add Timeseries](../../img/ui_guide/ui-interface-historical-add-ts.png "Manage Timeseries, Add tab")

**Add Timeseries** adds another series: choose the **Source Type**, the **Interface**, the **Metric** and the timeseries to show, then **Add**.

### Row Actions {#historical-row-actions}

![Row actions](../../img/ui_guide/ui-interface-historical-row-actions.png "Top applications row menu")

In the table of top applications, the row menu opens the **Historical Flows** or the **Live Flows** of that application.

::: info
Needs the interface timeseries enabled in Preferences > Timeseries.
:::

## Traffic Profiles Tab {#tab-traffic-profiles}

![Traffic Profiles](../../img/ui_guide/ui-interface-trafficprofiles.png "Traffic Profiles tab")

The traffic of each traffic profile (the flows that match a filter you define) on this interface, biggest first. Click a profile to see its charts. **Manage profiles** (administrators) opens the page where profiles are created. Pro license; greyed out until a profile exists.

## Recording Tab {#tab-recording}

![Recording](../../img/ui_guide/ui-interface-traffic_recording.png "Recording tab without n2disk")

Continuous packet recording with n2disk, to download the packets of any past moment. Without n2disk (or without an administrator) the page says recording is not available. When available it has three views, chosen with buttons:

- **Status**: running or failed (with a restart button), dump window, storage used, n2disk log.
- **Settings**: the recording options, when ntopng manages n2disk.
- **Jobs**: the traffic extractions and their pcap files (Enterprise M).

These views are not shown here because n2disk is not installed on the test instance.

## Report Tab {#tab-report}

![Report](../../img/ui_guide/ui-interface-traffic_report.png "Report tab")

Traffic and activity of each hour (**Daily**), or each day (**Weekly**, **Monthly**), next to the same hour or day of the previous period and the difference, with arrows for the previous and next period, a date field and **Today**. Click a time to open its charts. On the test instance the tab shows that it needs the Enterprise M license and the RRD timeseries driver.

## Disaggregation Tab {#tab-disaggregation}

![Disaggregation](../../img/ui_guide/ui-interface-disaggregation.png "Disaggregation tab")

Splits the traffic of the interface into logical sub-interfaces. Administrators only. Changes need a restart of ntopng.

- **Dynamic Traffic Disaggregation**: a menu to create one interface per value found.

![Dynamic](../../img/ui_guide/ui-interface-disaggregation-dynamic.png "Dynamic Traffic Disaggregation menu")

  **None** or **VLAN Id** on this interface; for flows collected from nProbe there are more criteria (exporter address, input interface...).
- **Custom Traffic Disaggregation** (Enterprise M): sub-interfaces defined by a filter you write (nBPF for packet interfaces, xnBPF for flow collection). See [Interfaces Disaggregation](/advanced_features/interfaces/dynamic_interfaces_disaggregation.md).
- **Duplicate Disaggregated Traffic**: when on, the traffic sent to a sub-interface is also counted in the master interface.

### Add Sub-Interface {#add-sub-interface}

![Add sub-interface](../../img/ui_guide/ui-interface-disaggregation-add.png "Add sub-interface dialog")

| Field | Meaning | Example |
|---|---|---|
| **Sub-Interface Name** | Name of the new interface | `guest_wifi` |
| **Traffic Filter (nBPF Format)** | Which packets go to it | `vlan 20 and net 10.20.0.0/16` |

**Save** adds it to the table after a restart of ntopng. Each row of the table has an **Actions** menu to edit or delete it. The same traffic can go to several sub-interfaces when filters overlap.

## Settings Tab {#tab-settings}

![Settings](../../img/ui_guide/ui-interface-config.png "Settings tab")

Administrators only. Changing a field shows **You have unsaved changes** with **Discard** and **Save changes**.

| Field | Meaning |
|---|---|
| **Custom Name** | Alias of the interface (max 64 characters) |
| **Interface Speed** | Maximum speed in Mbit/s, used for percentages and alerts |
| **Ingress Packets Sampling Rate** | Must match the sampling of your capture |
| **Mirrored Traffic** | Turn on for a mirror/SPAN port (usually without an IP address): ntopng skips features that cannot work on mirrored traffic, such as network discovery. When ntopng sees only received traffic on an interface, a dismissable message suggests to turn this on |
| **MAC Address Based Traffic Directions** | With mirrored traffic: the MAC addresses of your gateways (comma-separated), used to tell ingress from egress traffic |
| **Dump Flows to Database** | Stores the flows in the database (needs a restart) |
| **Create Interface Top Talkers** | Keeps the top talkers for the reports |
| **Create Daily Reports** | Creates the daily traffic reports of the interface automatically (Enterprise L, when enabled in Preferences) |
| **Push Alerted Hosts to PF_RING** | Sends the addresses of hosts with alerts to PF_RING, for IDS tools |
| **Local Broadcast Domain Hosts Identifier** | Identify the hosts of the [local broadcast domain](/basic_concepts/local_broadcast_domain.md) inside a DHCP range by **IP Address** or **MAC Address** (also in their timeseries). In DHCP networks addresses change, so the MAC identifies a host better. Mirrored traffic and flow collection always use the IP address |
| **Periodic Interface Network Discovery** | Discovers the devices of the network periodically (frequency in Preferences, 15 minutes by default) |
| **Companion Interface** | Another interface (e.g. a syslog one) whose events and alerts are bound to the traffic of this interface |
| **Traffic Recording Provider** | When n2disk is installed: which recorder stores the traffic of the interface, ntopng or an n2disk instance |

Only the fields that apply to the interface are shown.

### Syslog Log Producers {#syslog-producers}

Syslog interfaces only: the hosts that send their logs to the interface and the type of their logs (e.g.
Suricata). **Add** a producer with its IP address or host name and type; edit or delete it from its menu.
A change is saved at once. See [Syslog Log Ingestion](/advanced_features/syslog.md).

### DHCP Ranges {#dhcp-ranges}

![Add range](../../img/ui_guide/ui-interface-config-add-range.png "DHCP ranges, new range")

**Add range** adds a row: enter the **First IP address** (e.g. `192.168.1.100`) and the **Last IP address** (e.g. `192.168.1.200`). When saved, ntopng raises an alert if an address is given by DHCP outside the ranges (e.g. a misconfigured device acting as DHCP server). DHCP replies go to single hosts, so this works best on mirrored traffic. The trash button removes a row.

## Related Pages {#related-pages}

- [Network Interfaces](/basic_concepts/interfaces.md): kinds of interfaces and how to choose them.
- [Hosts](/ui_guide/if_stats/hosts.md) and [Live Flows](/ui_guide/flows/active_flows.md): the hosts and flows of the interface.
- [Interfaces Status](/ui_guide/health/interfaces_status.md): internal health of every interface.
