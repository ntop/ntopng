---
title: "InfluxDB Status: Health of the Timeseries Export to InfluxDB"
description: "Check that ntopng writes its timeseries to InfluxDB: export health, storage, memory, exported points and series cardinality, for network monitoring."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "historical|Historical Data"]
---

# InfluxDB Status {#influxdb-status}

The health of the export of the ntopng timeseries to [InfluxDB](https://www.influxdata.com/). It answers
"are my charts still being written?".

| | |
|---|---|
| **Menu** | Health › InfluxDB (System interface) |
| **URL** | `/lua/monitor/influxdb_monitor.lua` |
| **Available since** | ntopng 5.2 |
| **License** | Community |
| **Requirements** | Timeseries driver set to InfluxDB (see [Timeseries](/basic_concepts/timeseries.md#influxdb-driver)) |

## What You See {#what-you-see}

A **Status** card, refreshed every 5 seconds:

| Row | Meaning |
|---|---|
| **Health** | **OK** (green): the export works. **Temporarily unable to export** (yellow): writes fail and ntopng is retrying. **Failing to export** (red): InfluxDB is unreachable or too slow and points are dropped. |
| **Storage Utilization** | Disk space used by InfluxDB. |
| **RAM** | Memory InfluxDB obtained from the operating system. |
| **Total Exports** | Successful writes to InfluxDB (each write carries many points). |
| **Total Points** | Points successfully written. |
| **Series Cardinality** | How hard InfluxDB has to work to handle the points. A warning icon appears from 950,000 series: high cardinality slows InfluxDB down. |

Storage, RAM and cardinality are shown only when ntopng can read the InfluxDB internal monitoring database.
The chart icon next to a value opens its chart; icons and charts are off when the system timeseries are
disabled (Settings › Preferences › Timeseries).

## What You Can Do With It {#what-you-can-do}

- **Find why charts have gaps**: a yellow or red **Health** means points were retried or dropped. Exports fail
  when InfluxDB is down or cannot ingest more data; after several attempts ntopng drops the points it could not
  write. ntopng keeps retrying even when red, and recovers as soon as InfluxDB works again.
- **Get warned**: a failing export also raises an alert with the reason (see [System Checks](/checks_guide/system.md)).

## Related Pages {#related-pages}

- [Timeseries](/basic_concepts/timeseries.md): drivers and retention of the timeseries.
- [System](/ui_guide/health/system_status.md): the health of the ntopng host.
