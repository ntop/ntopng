---
title: "Host Details: Traffic, Applications, Flows and Risk of One Host"
description: "Everything ntopng knows about one host: traffic, packets, ports, DPI applications, DNS/HTTP/TLS protocols, flows, charts and settings for network monitoring."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "traffic|L4 Protocols", "packets|Packets", "ICMP|ICMP", "ndpi|Applications", "categories|Categories", "dns|DNS", "tls|TLS", "ssh|SSH", "http|HTTP", "sites|Sites", "snmp|SNMP", "listening_ports|Listening Ports", "flows|Flows", "historical|Charts", "traffic_report|Report", "config|Settings"]
---

# Host Details {#host-details}

The page of a single host (a device with an IP address). It answers "what is this host doing, with whom, with which applications, and is it risky?". The page has one tab per topic; some tabs have a second row of buttons for related views.

| | |
|---|---|
| **Menu** | Network › Hosts, then the magnifier of a host (also from flows, alerts and maps) |
| **URL** | `/lua/host_details.lua?host=<IP>&ifid=<interface id>` (add `&vlan=<id>` or `host=<IP>@<vlan>` for a VLAN host) |
| **Available since** | All versions |
| **License** | Community; **Sites** needs Pro, **SNMP** needs Enterprise M, **Report** needs Enterprise M |
| **Requirements** | The host must be known on the selected interface; the page shows "host not found" otherwise |

![Host Details](../../img/ui_guide/ui-host_details.png "Host Details, Overview tab (host name, IP and MAC blurred)")

## What You See {#what-you-see}

The title shows the host name, with its IP address and an icon for the host type. Under it:

- the **tabs** (below, one section each);
- the buttons **Open Alerts Explorer** (alerts of this host: the engaged ones if it has any, otherwise the historical ones) and **Open Historical Flows** (past flows of this host, needs flows dumped to ClickHouse);
- the **⋮** menu with **Open Periodicity Map** and **Open Service Map** (needs the behavior analysis, Enterprise L, on the interface).

A tab or button that cannot be used is shown greyed out, and hovering it tells why (e.g. "Needs Enterprise M", "No HTTP traffic seen for this host"). A tab that can never apply to the host is hidden.

::: info Tabs that appear only under conditions
| Tab / view | Shown when |
|---|---|
| **Traffic**: **Packets** | Hidden for broadcast and multicast hosts. Greyed out when there is no packet data. |
| **Traffic**: **Sites** | Not for broadcast and multicast addresses; needs Pro and ClickHouse (historical flows). |
| **Protocols**: **DNS**, **HTTP** | Local hosts only. |
| **Protocols**: **ICMP**, **TLS**, **SSH** | Greyed out until ICMP traffic, TLS (JA4) or SSH (HASSH) fingerprints are seen. |
| **SNMP** | Needs Enterprise M and the host seen on a monitored SNMP device. |
| **Charts** | Local hosts only, and host timeseries enabled in the preferences. |
| **Report** | Local hosts only; needs Enterprise M and the RRD timeseries driver. |
| **Settings** | Administrators only. |
| nEdge | The Packets view and the Protocols tab are not shown. |
:::

## What You Can Do With It {#what-you-can-do}

- **Check why a host is risky**: open **Overview** and read the **Score** row, then **Open Alerts Explorer**.
- **See who it talks to and how**: **Host Flows** lists its live connections; **Traffic** shows the applications, protocols and sites it uses.
- **Find the services it exposes**: **Listening Ports** lists the ports it accepts connections on, who uses them and
  whether the software behind them has known vulnerabilities.
- **Follow it over time**: the **Charts** tab.
- **Name and classify it**: alias, notes, tags and pool in **Settings**.

## Overview Tab {#tab-overview}

A table with the identity and the live counters of the host. Rows that do not apply to the host are not shown.


| Row | Meaning |
|---|---|
| **MAC Address** | Hardware address and vendor; links to the [MAC details](/ui_guide/details/mac_details.md). |
| **IP Address** | Address with a copy button, badges for the host type and the DNS/DHCP names. |
| **Tags**, **OS** | Tags (automatic and user-defined) and the operating system guessed from traffic. |
| **Name** | Name from DNS, DHCP or traffic, with badges: **L** local, **R** remote, device type, **P** host pool. |
| **Host Pool** (right column) | The pool the host belongs to (see **Settings**). |
| **Endpoint Security** | First, with a warning icon, the vulnerable services of the host that clients from outside used in the last 10 minutes, e.g. *openssh-server on TCP/22 (12 outside clients)*, linked to [Listening Ports](#tab-listening-ports) (see the [Vulnerable Service Reached from Outside](/checks_guide/host.md#vulnerable-service) check). Then, with the [Wazuh integration](/third_party_integrations/wazuh.md#security-events-of-hosts) (Enterprise L, ClickHouse): the security events reported for the host in the last 24 hours, as the machine where an agent raised them or as their source (e.g. an address that tried to log in). The number opens the events list; badges count them by severity (Critical, High, Medium, Low), and the last high or critical one is shown below. With the Wazuh indexer set, also the open [vulnerabilities](/third_party_integrations/wazuh.md#vulnerabilities) of the host by severity, with its most critical package; the number opens the [Vulnerabilities tab](/ui_guide/alerts/wazuh_alerts.md#tab-vulnerabilities) of Wazuh Alerts on this host. |
| **Active Monitoring** | Link to start an ICMP monitor for the host. |
| **Active Alerted Flows** | Flows of the host that currently have an alert. |
| **First / Last Seen** | When the host appeared and was last active. |
| **Sent vs Received Traffic**, **Local vs Non-Local Traffic** | Bars with the traffic split. |
| **Traffic Sent / Received** | Packets and bytes, with a trend arrow. |
| **Score** | Risk level ntopng gives to the host, split in **As Client** and **As Server**, with the main score categories. |
| **Flows** | Active, total, alerted and port-unreachable flows, as client and as server. |
| **Peers**, **Unidirectional Flows**, **Unresponsive Flows** | Counters useful to spot scans and broken services. |
| **Contacted Servers** | Number of DNS, SMTP, POP, IMAP and NTP servers used. |
| **TCP: Retransmissions / Out of Order / Lost / KeepAlive** | TCP quality counters, sent and received. |
| **Usernames** | Local hosts: the user names seen in the traffic, each with its protocol (e.g. Kerberos) and when it was first and last seen. |
| **Reset Host Stats** | Administrators: **Reset Host Stats** clears all the counters of the host, **Reset Blacklisted Hosts Stats** only the blacklist ones (after a confirmation). |
| **JSON** / **Download pcap** | Downloads all the data of the host as JSON; on packet interfaces, the live traffic of the host as pcap. |

The values refresh every 3 seconds; the arrow next to a counter shows it grew. When the host goes idle a
message says so and the values stop.

- **Drop All Host Traffic** / **Drop Only Active Host Flows** (next to the IP address): block the
  host or only its current flows, on inline interfaces. **Allow All Host Traffic** removes the block.
- For public addresses, links to external reputation sites open the address there.

## Listening Ports Tab {#tab-listening-ports}

The ports this host accepts connections on (its services), in one list that puts together everything ntopng knows about
them. Use it to answer "which services does this host offer, are they used, by whom, and are they vulnerable?". Clients,
flows and traffic are of the last 24 hours.

**Sources.** Each port shows a badge for every source that knows it, so you can see where the information comes from:

- **ntopng**: the port was seen in the traffic, the host answered on it. Clients, flows and traffic need flows stored in
  ClickHouse.
- **nProbe Agent**: the nProbe agent installed on the host reports the port, with its process and package.
- **Wazuh**: the Wazuh agent on the host reports the port, with its process and the address it listens on (with the
  [Wazuh indexer](/third_party_integrations/wazuh.md#vulnerabilities) set). Its data is copied once an hour: the badge
  tooltip says when.

A port seen only by an agent and never in the traffic is a service nobody used in the last 24 hours; a port seen in the
traffic but not by the agent can be a service the agent does not know about.

| Column | Meaning |
|---|---|
| **Port** | Opens the live flows of the host on that port. A pulsing green dot means flows in the last 5 minutes; the history icon opens its historical flows of the last 24 hours. |
| **Protocol** | TCP or UDP, and IPv4/IPv6 when an agent reports it. |
| **Address** | Where the service listens: **All addresses** (reachable from the network), **This host only** (the loopback address: not reachable from the network) or the specific addresses. |
| **Application** | The protocol ntopng recognized in the traffic (e.g. SSH, HTTP). |
| **Process**, **Package** | The program listening on the port, and its software package (nProbe agent). |
| **Vulnerabilities** | The package serving the port that has open vulnerabilities (CVEs), with the number of Critical and High ones; it opens them in [Wazuh Alerts › Vulnerabilities](/ui_guide/alerts/wazuh_alerts.md#tab-vulnerabilities). **probable** after the name means that no agent reported which package serves the port: it was found from the name of the process listening on it, or from the usual software of the port (e.g. OpenSSH on 22). The tooltip says which. |
| **Sources** | See above. |
| **Last Flow** | When the last flow on the port was seen, or *No flows in the last 24 hours*. |
| **Clients**, **Remote Clients** | How many different clients used the port, and how many of them have an address outside your local networks (the ones configured in ntopng). |
| **Flows**, **Traffic** | Flows and bytes on the port. |

A service with vulnerabilities and **Remote Clients** is the first one to update or close: an attacker on the Internet can
try its known vulnerabilities. You do not need to open
this tab to know it: while outside clients are using such a service, ntopng raises the
[Vulnerable Service Reached from Outside](/checks_guide/host.md#vulnerable-service) alert (Alerts Explorer,
notifications) and the **Endpoint Security** row of the host Overview lists it first. Keep in mind that vulnerability
scanners can report false positives, and that a *probable* package may not be the one serving the port.

**Filters**: **Sources**, **Traffic** (with or without flows in the last 24 hours) and **Address** are always shown;
**Application**, **Process** and **Vulnerabilities** are under **More Filters**. The list is computed at most every 30
seconds for each host, so the page stays light also when the host is under attack.

<a id="view-ports"></a><a id="view-listening-ports"></a>

## Traffic Tab {#tab-traffic}

![Traffic](../../img/ui_guide/ui-host_details-ndpi.png "Traffic tab, Applications view")

How the traffic of the host splits, since it was first seen. Five views, chosen with the buttons under the tabs, in the same order as the [Traffic tab of the interface](../if_stats/interface.md#tab-traffic).

### Applications {#view-apps}
Applications recognized by deep packet inspection (DPI) with **Top 10 Applications** and **Top Breeds** (how safe the application is) charts, and a table with duration, sent, received, total and percentage. The magnifier of a row opens the host flows filtered by that application.

### Categories {#view-categories}

![Categories](../../img/ui_guide/ui-host_details-categories.png "Categories view")

The same data grouped by category (e.g. Web, Cloud, Social).

### L4 Protocols {#view-traffic}

![L4 Protocols](../../img/ui_guide/ui-host_details-traffic.png "L4 Protocols view")

Layer-4 protocols (TCP, UDP, ICMP...): pie charts of protocols, contacted hosts and sent/received bytes, then a table with bytes sent, received and total for each protocol.

### Packets {#view-packets}

![Packets](../../img/ui_guide/ui-host_details-packets.png "Packets view")

Distributions of packet sizes sent and received, TCP flags (a lot of SYN without SYN/ACK may mean scanning) and ARP requests/replies.

### Sites {#view-sites}

![Sites](../../img/ui_guide/ui-host_details-sites.png "Sites view")

Web sites visited by the host as client in the time range chosen with the date picker, with number of contacts (flows), traffic and percentage. The sites are the domains of the HTTP, TLS, QUIC and DNS flows read from the historical flows, at most 20; a flow is counted once it is written to ClickHouse.
Needs Pro and ClickHouse, for local and remote hosts; greyed out without ClickHouse.

## Protocols Tab {#tab-protocols}

### ICMP {#view-icmp}
ICMP messages sent and received with the last peers. Greyed out without ICMP traffic.

### DNS {#view-dns}

![DNS](../../img/ui_guide/ui-host_details-dns.png "DNS view")

Queries, positive replies and error replies sent and received by a local host. Ideally every query gets one reply: a much lower reply count points to unresponsive or misconfigured DNS servers.

### HTTP {#view-http}

![HTTP](../../img/ui_guide/ui-host_details-http.png "HTTP view")

Requests by method (GET, POST...) and responses by code class (2xx success, 4xx client error, 5xx server error), with charts. The button shows the number of active HTTP hosts. Local hosts only.

### TLS and SSH {#view-tls-ssh}
JA4 (TLS) and HASSH (SSH) fingerprints of the clients seen on the host, with the application and the number of contacts. Fingerprints identify the software of a client even when the traffic is encrypted.

## Host Flows Tab {#tab-flows}

![Host Flows](../../img/ui_guide/ui-host_details-flows.png "Host Flows tab")

The [live flows](/ui_guide/flows/active_flows.md) of this host, refreshed every 10 seconds, with the same filters (**More Filters**, **Application**, **Networks**), columns and row actions. The **Details card** switch shows the flow as a card.

## SNMP Tab {#tab-snmp}
Shows the SNMP device and port the host is attached to, when its MAC was learned from a monitored SNMP device. Needs Enterprise M; greyed out otherwise.

## Charts Tab {#tab-charts}

![Charts](../../img/ui_guide/ui-host_details-historical.png "Charts tab")

Timeseries of the host (traffic, packets, flows, scores, DNS, applications...). Pick the period and the metric, switch between **Separate** and **Combined**, and use **Manage Timeseries** to add metrics to the chart. A table below gives average, 95th percentile, max, min and total. Application and category rankings need the Layer 7 timeseries enabled in the local hosts preferences (a notice tells it).

## Report Tab {#tab-report}
A traffic report of the host over a time range. Local hosts only; needs Enterprise M and RRD timeseries.

## Settings Tab {#tab-settings}

![Settings](../../img/ui_guide/ui-host_details-config.png "Settings tab")

Administrators only. Changes are saved when you confirm them.

| Setting | Meaning | Example |
|---|---|---|
| **Host Alias** | Name shown instead of the discovered host name. | `Office printer` |
| **Host Notes** | Free note, e.g. the role of the host. | `Second floor switch` |
| **User-Defined Tags** | Your own tags, added to the automatic ones, for filtering. | `critical` |
| **Host Pool** | Pool of the host, used for per-pool policies and reports. | `Default` |

## Actions {#actions}

- **Open Alerts Explorer**: opens the alerts page filtered on this host. Hidden without the alerts capability; greyed out when alerts are disabled.
- **Open Historical Flows**: opens the historical flows filtered on the host. Greyed out without ClickHouse flows dump.
- **⋮ › Open Periodicity Map / Open Service Map**: opens the behavior maps centered on the host (Enterprise L, behavior analysis on the interface).

## Related Pages {#related-pages}
- [Hosts](/ui_guide/if_stats/hosts.md): the list of hosts this page is opened from.
- [Live Flows](/ui_guide/flows/active_flows.md): all active flows.
- [MAC Details](/ui_guide/details/mac_details.md): the device behind the host.
- [Containers and Pods](/ui_guide/details/containers_stats.md): the lists of pods and containers seen in the flows.
- [Container Details](/ui_guide/details/container_details.md): charts of a container seen in the flows of the host.
- [Pod Details](/ui_guide/details/pod_details.md): charts of a Kubernetes pod seen in the flows of the host.
