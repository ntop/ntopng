---
title: "Observation Points: NetFlow/IPFIX Collector Views per Collection Point"
description: "Lists the observation points (places where nProbe collects NetFlow/IPFIX/sFlow) with exporters, flows, hosts and traffic, plus per-point exporters, charts and alias."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "exporters|Exporters", "historical|Historical Data", "config|Settings"]
---

# Observation Points {#observation-points}

An observation point is a place in the network where nProbe collects flows (set with the nProbe option `--observation-point-id`). This page answers "which collection points send me flows, and how much traffic does each one carry?".

| | |
|---|---|
| **Menu** | Flows › Flow Exporters › Observation Points |
| **URL** | `/lua/pro/enterprise/observation_points.lua` |
| **Available since** | ntopng 5.0 |
| **License** | Enterprise M or higher |
| **Requirements** | At least one observation point seen on the interface; not the System interface |

::: info
The menu entry is hidden until nProbe sends flows tagged with an observation point id. Charts need the observation points timeseries enabled in **Settings › Preferences › Timeseries**; historical flows need flows dump to ClickHouse (`-F clickhouse`).
:::

![Observation Points](../../img/ui_guide/ui-observation_points.png "Observation Points on an instance without observation points")

The test instance has no observation point, so the page shows the **Feature Not Available** message above. The sections below are written from the page code.

## What You See {#what-you-see}

The page has an **Overview** tab with one row per observation point (the table is searchable and refreshed from the interface; the default order is by observation point). Three more tabs act on one observation point and stay disabled until you choose one: **Exporters**, **Historical Data** and, for administrators, **Settings**.

| Column | Meaning |
|---|---|
| **Actions** | Three buttons: timeseries, historical flows and settings (see [Actions](#actions)). |
| **Observation Point** | The id of the point; if an alias is set it follows in square brackets. |
| **Exporters** | Number of devices exporting flows to this point. Click it to open the **Exporters** tab. |
| **Total Flows** | Flows received since startup. |
| **Hosts** | Hosts seen on this point. |
| **Throughput** | Traffic of the last minute. |
| **Traffic** | Bytes since startup. |

## What You Can Do With It {#what-you-can-do}

- **Find the busiest collection point**: sort by **Throughput** or **Traffic**.
- **See which devices feed a point**: click its **Exporters** count.
- **Give a point a readable name**: set an alias in its **Settings**.
- **Look at the past**: open the charts or the historical flows of a point.

## Actions {#actions}

Each row has three buttons. A disabled button shows the reason in its tooltip.

### Timeseries {#timeseries}
Opens the **Historical Data** tab of the point, with its traffic charts. Disabled when the observation points timeseries are not enabled in Preferences (the first points appear a few minutes after enabling).

### Historical Flows {#historical-flows}
Opens the historical flow explorer already filtered on this observation point. Disabled without ClickHouse flows dump.

### Settings {#settings}
Opens the **Settings** tab (administrators only; disabled for other users).

| Field | Meaning | Example |
|---|---|---|
| **Observation Point Alias** | Name shown next to the id in the table. Empty removes it. | `Datacenter Border` |

Pressing the save button stores the alias and shows a confirmation message; discard restores the saved value. The alias then appears in the **Observation Point** column.

## Exporters Tab {#tab-exporters}

Lists the flow exporters (devices sending flows to nProbe) seen on the chosen observation point, with **Exporter IP** and **Name**. Each row has two buttons: **Exporters Interfaces** opens the [Exporters Interfaces](/ui_guide/flows/exporters_interfaces_stats.md) page of that device, and **Historical Data** opens the flow explorer filtered on it (needs ClickHouse). Disabled until an observation point is chosen.

## Historical Data Tab {#tab-historical}

Traffic charts of the chosen observation point. Disabled until a point is chosen and while the timeseries are not enabled.

## Related Pages {#related-pages}
- [nProbe](/ui_guide/flows/nprobe.md): the probes that collect and send the flows.
- [Exporters Interfaces](/ui_guide/flows/exporters_interfaces_stats.md): interfaces of one exporter.
