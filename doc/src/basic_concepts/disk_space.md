---
title: "Disk Space Requirements: Timeseries (RRD, InfluxDB, ClickHouse) and Flows"
description: "How much disk ntopng needs: timeseries per local host with RRD, InfluxDB or ClickHouse, and stored flows and alerts in ClickHouse, with sizing examples."
outline: [2, 3]
---

# Disk Space Requirements {#disk-space-requirements}

ntopng uses disk space for:

- **Timeseries** (the charts): stored with RRD, InfluxDB or ClickHouse, chosen in Settings › Preferences ›
  Timeseries. Interfaces, networks, pools and the other entities are few: the space is driven by the
  **local hosts**, so the figures below are per local host.
- **Flows and alerts**: stored in ClickHouse when ntopng runs with `-F clickhouse`.

Which host timeseries are written is set in Settings › Preferences › Timeseries: **Light** (the default) or
**Full**, plus the per-application and per-category timeseries.

| Host timeseries | What is written every 5 minutes, per local host |
|---|---|
| **Light** (default) | 5 to 7 series: traffic, packets, score, total flows, total alerts, and engaged alerts and active flows when present. |
| **Full** | Light, plus about 17 series: TCP and DNS statistics, unreachable and unidirectional flows, contacts, ICMP echo, one series per L4 protocol (TCP, UDP, ICMP) and per DSCP class seen. With Behaviour Analysis on, 5 more. |
| **Per application** / **Per category** | One more series per application (two with the application flows timeseries on) or per category the host used. |

## RRD {#rrd}

An RRD file has a fixed size, set when it is created: it does not grow over time. ntopng keeps 5-minute
points for 1 day, hourly points for 100 days and daily points for 1 year. Each RRD file takes about
**25 KB per metric** (a series of 1 to 3 metrics: 25 to 75 KB).

| Host timeseries | Disk space per local host |
|---|---|
| Light (default) | 230 to 300 KB |
| Full | about 1.3 MB (1.6 MB with Behaviour Analysis) |
| Per application / per category | + 50 KB per application or category used (+ 25 KB per application with the flows timeseries) |

E.g. 1,000 local hosts with Light timeseries need about 300 MB; with Full timeseries and 20 applications per
host, about 2.3 GB. RRD files are created once per host and kept until deleted, so count the hosts ever seen,
not only the active ones.

Local hosts are created from the addresses seen in the traffic, so the hosts with RRD files are limited per
interface: **Maximum Number of Hosts with Timeseries** (65,536 by default) in the local hosts timeseries preferences.
Hosts that already have RRD files are always updated; new hosts are added gradually, at most 1/128 of the maximum
every 5 minutes, until the maximum is reached. Containers and pods are limited the same way, to 2,048 per interface.

## InfluxDB {#influxdb}

InfluxDB grows over time: the space depends on the retention (Timeseries and Top Talkers retention, default
30 days), the resolution and the timeseries enabled. Measured with the Light host timeseries:

| Resolution | Disk space per local host |
|---|---|
| 10 seconds | ~450 KB per day |
| 60 seconds | ~75 KB per day |

E.g. 1,000 local hosts at 60-second resolution kept for 30 days need about 2.2 GB.

## ClickHouse {#clickhouse}

### Timeseries {#clickhouse-timeseries}

With the [ClickHouse timeseries driver](/advanced_features/clickhouse_timeseries.md) (Enterprise M and up)
every 5-minute sample of a series is one row of the `timeseries` table, about **6 bytes per row** on disk
after compression. The table grows until the **Timeseries and Top Talkers Retention** (default 30 days, the
same preference as InfluxDB).

| Host timeseries | Disk space per local host |
|---|---|
| Light (default) | ~12 KB per day (~360 KB with the default 30 days) |
| Full | ~40 KB per day (~1.2 MB with the default 30 days) |
| Per application / per category | + ~1.7 KB per day per application or category used |

E.g. 1,000 local hosts with Light timeseries need about 360 MB for 30 days, 4.4 GB for a year.

### Flows and Alerts {#flows}

Stored flows take about **65 bytes per flow** on disk, aggregated hourly flows about 45 bytes and alerts
about 40 bytes. The size changes with the traffic: IPv6, long names (DNS queries, URLs, TLS server names) and
the extra fields of the flows collected from nProbe make flows bigger.

E.g. 1,000 flows per second, kept for 30 days: 1,000 × 86,400 × 30 × 65 bytes ≈ 170 GB.

Flows and alerts are kept for the **Flows/Alerts Data Retention** (default 30 days) and can also be capped
with **Flows/Alerts Max Disk Space** (see [Data Retention](/ui_guide/admin/preferences.md#data-retention)).

::: tip
The [ClickHouse Status](/ui_guide/health/clickhouse_status.md) page shows the size of the flow and alert
tables and the average space used by one record on your system: use it to size from your own traffic.
:::

::: info
How these figures were obtained: RRD sizes are those of files created with the ntopng archives (1 day, 100
days, 1 year). ClickHouse figures were measured on a test system collecting flows from nProbe (15.8 million
flows in 1.03 GB, 413 million timeseries rows in 2.3 GB), and the per-host timeseries figures are estimated
from the number of series written per host. InfluxDB figures come from
[this ntop article](https://www.ntop.org/ntopng-disk-requirements-for-timeseries-and-flows/), which also
describes the method.
:::
