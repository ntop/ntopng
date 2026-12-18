---
title: "Active Monitoring: Host Reachability, Latency (RTT) and Speed Tests"
description: "Network monitoring with ping (ICMP), HTTP(S), throughput and speed tests of hosts and services, with alerts when latency, loss or speed cross a threshold."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "historical|Historical Data"]
filter_syntax: value
filters: ["measurement|Measurement|", "only_alerted_hosts|Alert Status|1=Alerted;0=Not Alerted"]
---

# Active Monitoring {#active-monitoring}

ntopng checks hosts and services by itself: is the host reachable, how long does it take to answer (latency, or RTT: round-trip time), how fast is the link. This page lists these checks (measurements) and raises an alert when one crosses its threshold.

| | |
|---|---|
| **Menu** | Monitoring › Active Monitoring (System interface: Pollers › Active Monitoring) |
| **URL** | `/lua/active_monitoring.lua` |
| **Available since** | ntopng 6.4 |
| **License** | Community |
| **Requirements** | Administrator user, Active Monitoring enabled; not available on Windows |

::: info
If Active Monitoring is disabled, the page shows a warning and the table is greyed out. Enable it in **Settings › Preferences › Active Monitoring**, then restart ntopng.
:::

![Active Monitoring](../../img/ui_guide/ui-active_monitoring.png "Active Monitoring, with no measurement defined yet")

## What You See {#what-you-see}

A table with one row per measurement. When there is none, it says so and invites you to add one.

| Column | Meaning |
|---|---|
| **Actions** | Buttons of the row, see [Row Actions](#row-actions) |
| **Target** | Name of the host or service. Hover to see its address. A warning triangle means the measurement has an engaged alert; a building icon marks a measurement taken from another ntopng instance; the interface used is shown in brackets |
| **Last IP address** | Address the target resolved to at the last check |
| **Measurement (Type)** | Kind of check: Continuous ICMP, ICMP, HTTP(S), Speedtest, Throughput |
| **Threshold** | Value above or below which the measurement raises an alert, with its unit |
| **Last 24 Hours** | One small box per hour: whether the measurement was within the threshold, exceeded it, or the target was unreachable. The dashed box is the current hour |
| **Last Measurement Time** | When the last check ran |
| **Last Measurement Value** | Result of the last check (ms, %, or Mbit/s depending on the type) |
| **Mean RTT / Jitter** | Only for Continuous ICMP: average latency and its variation (jitter), in ms |

Click a column title to sort. The table is not paged.

## What You Can Do With It {#what-you-can-do}
- Check at a glance which targets are down or slow: look at the warning triangles and the **Last 24 Hours** boxes. E.g. show only the problems with the **Alert Status** filter.
- Monitor a new host, website or Internet link: **Add Measurement**.
- Find a target: type in **Search**.
- See the history of a measurement: **Timeseries** row action.

## Toolbar and Filters {#toolbar}

### Alert Status filter {#alert-status}

![Alert Status filter](../../img/ui_guide/ui-active_monitoring-alert-status.png "Alert Status filter")

Shows **All** measurements, only the **Alerted** ones (an alert is engaged now) or only the **Not Alerted** ones.

### Table tools {#table-tools}
Right of the filter: the number of rows to show, **Reset Columns Size** (after you resized columns), reload of the table, the eye button to show or hide columns, and the **Search** box that filters rows by text.

### ⋮ menu {#page-menu}

![Page menu](../../img/ui_guide/ui-active_monitoring-menu.png "The ⋮ menu next to Add Measurement")

- **Open Alerts Explorer**: the engaged alerts of the active monitoring hosts. Shown only when alerts are enabled. See [Alerts](/basic_concepts/alerts.md).
- **Open Configurations**: the page to export and import configurations, opened on Active Monitoring.

## Actions {#actions}

### Add Measurement {#add-measurement}

The **Add Measurement** button opens the **Add Active Monitoring Record** dialog (administrators only). Example: monitor the reachability of `www.example.com` every minute.

![Add measurement dialog](../../img/ui_guide/ui-active_monitoring-add-measurement.png "Add Active Monitoring Record, filled with an example")

| Field | Meaning | Example |
|---|---|---|
| **Measurement** | Kind of check, see the list below | Continuous ICMP |
| **Host** | IP address or domain to check. For Throughput, a full URL. For Speedtest it is fixed (`speedtest.net`) | `www.example.com` |
| **Run Monitoring** | How often the check runs: Every Minute, Every 5 Minutes or Hourly. Some types allow only one value | Every Minute |
| **Threshold** | The comparison sign and the value that raise an alert, with the unit on the right | `<` 99 % |
| **Tags** | Optional tags added to the alerts of this measurement and to the issues they open or update | production |
| **Interface Used** | Network interface the check goes out from. Hidden when no suitable interface exists | enp1s0 |

![Measurement types](../../img/ui_guide/ui-active_monitoring-measurement-types.png "The measurement types")

| Measurement | What it does | Run | Alert when |
|---|---|---|---|
| **Continuous ICMP** | Pings the host all the time and computes the share of answered pings, the mean RTT and the jitter | Every Minute | Availability `<` threshold (%, default 99) |
| **ICMP** | Sends a ping and measures the round-trip time | Minute, 5 Minutes, Hourly | RTT `>` threshold (ms) |
| **HTTP(S)** | Downloads a web page over HTTP and HTTPS and measures the response time | Minute, 5 Minutes, Hourly | Time `>` threshold (ms) |
| **Throughput** | Downloads a file from a URL and measures the speed | Minute, 5 Minutes, Hourly | Speed `<` threshold (Mbit/s) |
| **Speedtest** | Runs an Internet speed test | Hourly | Speed `<` threshold (Mbit/s) |

ICMP checks are not available on Windows. The threshold goes from 1 up to 100 for Continuous ICMP and up to 10000 for the other types.

**Simulate Notifications** (bottom left) shows the alerts this measurement would send to your endpoints, without saving it. **Cancel** closes the dialog without saving.

On **Add**, the measurement is saved, a "Measurement added" message is shown and the new row appears in the table. The first result appears after the first check.

::: info
ntopng generates traffic towards the configured hosts to measure them. Use a reasonable frequency for external targets.
:::

## Row Actions {#row-actions}
Each row has three buttons. The test instance has no measurement, so these are described from the product, without screenshots.

### Timeseries {#timeseries}
Opens the **Historical Data** tab on the charts of that measurement. Greyed out when the row has no timeseries yet.
For HTTP and HTTPS measurements the **HTTP Stats** chart splits the response time into **Name Lookup**
(DNS resolution), **App Connect** (TLS handshake, HTTPS only) and **Other** (the rest of the request).

### Edit {#edit}
Administrators only. Opens the same dialog as Add, titled **Edit Active Monitoring Record**, with the values of the row. You can change the measurement, host, frequency, threshold, tags and interface. On **Edit** the row is updated and a "Measurement updated" message is shown.

### Delete {#delete}
Administrators only. Asks "Are you sure to remove the selected Measurement? The action is irreversible". On **Delete** the measurement is removed and a "Measurement deleted" message is shown.

::: warning
Deleting a measurement is irreversible: its row goes away.
:::

## Historical Data Tab {#tab-historical}
The **Overview** tab is the table above. **Historical Data** shows the charts (latency, availability, speed) of one measurement over time, so you can see when it got slow.

- It opens from the **Timeseries** row action; the tab is not usable without choosing a measurement in the table first.
- It needs the system timeseries enabled in **Settings › Preferences**. If they are not, the tab is greyed out and its tooltip says so.

## Related Pages {#related-pages}
- [Active Scan](/ui_guide/monitoring/active_scan.md): scan hosts for open ports and vulnerabilities
- [Alerts](/basic_concepts/alerts.md): how alerts like "threshold crossed" work
