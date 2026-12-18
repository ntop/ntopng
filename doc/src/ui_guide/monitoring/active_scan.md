---
title: "Active Scan: Network Port Scanning and Open Port Discovery with nmap"
description: "Scan hosts and networks with nmap to find open TCP/UDP ports and exposed services, on demand or on a schedule, for network monitoring and threat detection."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "open_ports|Open Ports", "show_result|Scan Details", "va_historical|Historical Data", "reports|Scan Reports"]
---

# Active Scan {#active-scan}

ntopng scans hosts and networks with nmap to find their open TCP and UDP ports, and compares them
with the ports it sees in use in the traffic. It answers "which services are exposed on my hosts,
and are they the ones I expect?".

| | |
|---|---|
| **Menu** | Monitoring › Active Scan |
| **URL** | `/lua/active_scan.lua` |
| **Available since** | ntopng 7.0 |
| **License** | Community; Historical Data needs Pro; Open Ports, Scan Reports and Batch Edit need Enterprise L |
| **Requirements** | Administrator user; nmap installed on the ntopng server; not available on flow collector interfaces or the system interface |

::: info
Without nmap the buttons that start a scan are disabled: move the mouse over them to see why.
A tab that needs a higher license is greyed out, with the reason in its tooltip.
:::

![Active Scan](../../img/ui_guide/ui-active_scan.png "Active Scan, Overview tab")

## What You See {#what-you-see}

The page has five tabs (see below). The **Overview** tab lists the hosts and networks to scan, with
the result of their last scan. While scans are running, a line above the table shows how many are
still to complete, and the table refreshes by itself.

| Column | Meaning |
|---|---|
| **Actions** | Buttons on the row (see [Row Actions](#row-actions)). |
| **Address** | Host or network to scan. |
| **Name** | Host name, when known. |
| **Status** | Scanning, Scheduled, Success, Not Scanned, Failed or Error. |
| **Scan Type** | IPv4 Netscan (find the hosts of a network), TCP Portscan or UDP Portscan (find the open ports of a host). |
| **TCP Ports** / **UDP Ports** | Open ports found. A ghost icon: the port is open but not used in the traffic. A filter icon: the port is used in the traffic but nmap sees it as filtered (blocked by a firewall). |
| **Last Duration** | How long the last scan took. |
| **Last Scan** | When the last scan ran. |
| **Periodicity** | How often the scan repeats (Nightly or Weekly; empty when it runs only on demand). Periodicity needs Enterprise L. |

Use the **Search** box to filter the rows, and the table tools to change the page size, the visible
columns and to refresh. Click a column title to sort. When you arrive from the Open Ports tab
(**Show Hosts**), the table is filtered by that port.

A note under the table explains that, with a notification endpoint whose recipient has the type
**Active Scan Reports**, ntopng sends a message when a periodic scan starts and ends. Without
ClickHouse, a second note says that only the last report is kept.

## What You Can Do With It {#what-you-can-do}

- **Audit exposed services**: scan your servers weekly and check that only the expected ports are
  open, e.g. a database port open to everyone is a risk.
- **Find unused services**: a ghost icon means a port is open but nobody uses it, so the service can
  probably be turned off.
- **Map a network**: an IPv4 Netscan of `192.168.1.0/24` with a TCP Portscan as sub scan finds the
  hosts and then scans each one.
- **Be warned**: scan alerts are raised in the Alerts Explorer (**Open Alerts Explorer**).

## Actions {#actions}

### Add Host to Scan {#add-host}

![Add Host/Network to Scan](../../img/ui_guide/ui-active_scan-add-host.png "Add Host/Network to Scan dialog")

The orange **+ Add Host to Scan** button (disabled without nmap) opens the dialog.

| Field | Meaning | Example |
|---|---|---|
| **Host/Network** | IP address, host name (resolved when you add it), or a network address followed by the CIDR (prefix length). CIDR accepted: 24 to 30, 32 and 128. | `192.168.1.0` / `24` |
| **Ports** | Comma-separated ports or a range. Empty means all ports. | `22,8080` or `1-1024` |
| **Scan Type** | **IPv4 Netscan**, **TCP Portscan** or **UDP Portscan** (Linux only). | TCP Portscan |
| **Sub Scans** | Only for IPv4 Netscan (at least one is required): the scan to run on every host found. | TCP Portscan |
| **Periodicity** | **Disabled**, **Nightly** or **Weekly**. Shown with Enterprise L. | Weekly |

![Scan Type menu](../../img/ui_guide/ui-active_scan-add-portscan.png "The Scan Type menu")

![Add a network](../../img/ui_guide/ui-active_scan-add-network.png "A network filled in, choosing the Sub Scans")

**Add** stays disabled until the host, the CIDR and the ports are valid. On save the entry appears
in the table with the status Not Scanned (scanned at its next periodic run, or when you schedule it).
A toast tells you if the same host and scan type already exist, or if a network has no hosts.

### The More Actions Menu {#more-actions}

![More Actions menu](../../img/ui_guide/ui-active_scan-menu.png "More Actions menu")

The **⋮** button holds the actions on the whole list. An item that cannot be used now is greyed out
and its tooltip says why (e.g. no hosts yet).

| Item | What it does |
|---|---|
| **Open Alerts Explorer** | Opens the scan alerts. Disabled if alerts are off in Preferences. |
| **Schedule All Scans** | Asks for confirmation ("Do you really want to scan all configured hosts?"), then queues the scan of every entry. Needs nmap. |
| **Batch Edit** | Enterprise L. A dialog with the **Scan Frequency** (Disabled, Nightly, Weekly) and **Update All**, to set the same periodicity on every entry. |
| **Delete Failed** | Confirmation, then removes the entries whose last scan failed (host down or unreachable). |
| **Delete All** | Confirmation, then removes every entry. |

::: warning
**Delete Failed** and **Delete All** cannot be undone.
:::

### Row Actions {#row-actions}

Each row has a group of buttons (hover for the name). They need at least one entry in the table, so they
are described from the product code.

| Button | What it does |
|---|---|
| **Edit Host/Network** | Opens the same dialog as Add, with the host and scan type locked. You can change ports, sub scans and periodicity; **Apply** saves. |
| **Schedule Scan** | Confirmation (**Scan Selected Host**), then queues the scan; it starts in a few seconds and the status changes to Scheduled, then Scanning. |
| **Download Last Scan Report** | Downloads the nmap output of the last scan. |
| **Show Last Scan Report** | Opens the [Scan Details Tab](#tab-scan-details). |
| **Delete** | Confirmation, then removes the entry. |

## Open Ports Tab {#tab-open-ports}

![Open Ports](../../img/ui_guide/ui-active_scan-open-ports.png "Open Ports tab")

Needs Enterprise L. One row per open port found by the last scans: **Port**, **Service Name**,
**Hosts Count** and the **Hosts** that have it open. Use it to answer "which hosts have SSH open?".
The **Show Hosts** button of a row goes to the Overview filtered by that port. It is empty until
hosts have been scanned.

## Scan Details Tab {#tab-scan-details}

The full nmap output of one scan, titled "Scan Report for &lt;host&gt; at &lt;date&gt;". The host links to its
page when ntopng sees it. The tab is greyed out until you open it from **Show Last Scan Report** on a row.

## Historical Data Tab {#tab-historical}

![Historical Data](../../img/ui_guide/ui-active_scan-historical.png "Historical Data tab")

Needs Pro. A chart of the **Scanned Hosts** over time, compared with the previous day, with the
average, 95th percentile, maximum and minimum below. Choose the period at the top (e.g. Last Day),
switch **Separate**/**Combined**, **Stacked**, or use **Manage Timeseries** and **Actions** to add
other series or export the data.

## Scan Reports Tab {#tab-reports}

![Scan Reports](../../img/ui_guide/ui-active_scan-reports.png "Scan Reports tab")

Needs Enterprise L. A report is saved at the end of every periodic scan. With ClickHouse the reports
are listed in a table (**Date**, **Name**, **Num TCP Ports**, **Num UDP Ports**, **Num Hosts**) with
the row buttons **Edit Report** (change the date or name) and **Delete**; opening a report shows its
charts and can be printed. Without ClickHouse the tab shows only the last report. The table is empty
until a periodic scan has ended.

## Preferences, Alerts and Notifications {#settings}

- **Settings › Preferences › Active Scan** (Enterprise editions): **Maximum Concurrent Active Scans** (default 4, from 1 to
  16; more scans need more resources), **Slow Mode** (less aggressive scans) and **Active Scan Report
  Data Retention** (days, default 30).
- **Alerts**: with periodic scans, ntopng compares each run with the previous one and raises an alert
  when something changes, e.g. a new open port or a different number of CVEs. Enable the
  [Active Scan check](/checks_guide/active_monitoring.md) in Settings › Behavioural Checks; the alerts
  are on the Active Monitoring tab of the [Alerts Explorer](/ui_guide/alerts/alerts_list.md).
- **Reports**: a report is saved at the end of a periodic scan, of a **Schedule All Scans** run and of
  a single scan. It has four parts: the scanned hosts (address, name, scan type, open ports, last
  scan), the CVE count, the TCP ports and the UDP ports (each port with its hosts). The recipients of
  the [notification policies](/ui_guide/alerts/notifications.md) that send **Active Scan Reports**
  are notified when a periodic scan ends.

## Related Pages {#related-pages}

- [Active Scan in detail](/ui_guide/monitoring/active_scan.md): every option, alerts and report formats.
- [Network Discovery](/ui_guide/monitoring/network_discovery.md): find the devices of the LAN.
