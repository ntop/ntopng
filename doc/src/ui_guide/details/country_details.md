---
title: "Country Details: Traffic and Risk Score Charts of One Country (GeoIP)"
description: "Network traffic analysis by country: timeseries charts of the traffic and risk score of the hosts of one country, with snapshots and PNG export."
outline: [2, 3]
---

# Country Details {#country-details}

The charts over time of one country (the GeoIP location of the hosts). It answers "how much traffic did my network exchange with this country, and when?".

| | |
|---|---|
| **Menu** | Network › Countries, then the **Country timeseries** action of a row (see [Countries](/ui_guide/if_stats/countries.md#country-timeseries)) |
| **URL** | `/lua/country_details.lua?country=IT&page=historical` |
| **Available since** | ntopng 3.4 |
| **License** | Community |
| **Requirements** | GeoIP databases and the country timeseries enabled in Settings › Preferences › Timeseries |

::: info
The page needs a country in the address (e.g. `country=IT`). Without it you are sent back to [Countries](/ui_guide/if_stats/countries.md). **Jump to Historical Flows** needs flows dumped to ClickHouse.
:::

![Country Details](../../img/ui_guide/ui-country_details.png "Country Details: traffic of one country")

## What You See {#what-you-see}

The title reads **Countries / &lt;code&gt;** with the flag of the country. Click **Countries** to go back to the list. On the right, **Hosts** opens the [Hosts](/ui_guide/if_stats/hosts.md) page filtered by this country. The page has a single view, the charts, described below.

## What You Can Do With It {#what-you-can-do}

- **See when a country talks to your network**: pick a time range and read the chart. E.g. a night peak towards a country you do not expect.
- **Compare with the past**: the dashed "30m ago" lines repeat the previous period on the same chart.
- **Check the risk**: choose the score metric in the metric menu instead of traffic.
- **Keep or share a view**: save it as a snapshot, or export the chart as an image.

## Charts Tab {#tab-charts}

The only view of the page.

### Time range {#time-range}

![Time range](../../img/ui_guide/ui-country_details-time-range.png "Time range menu")

The first menu offers ready ranges, from **Last 10 Mins** to **Last Month**. You can also type the start and end dates and click **Apply**. The refresh button reloads the data now.

### Metric and chart layout {#metric}

The next menu chooses what to chart: **Traffic** (ingress, egress and inner bytes of the country) or the risk score of its hosts. **Separate** draws one chart per metric, **Combined** puts all of them in one chart. **Stacked** stacks the series.

| Series | Meaning |
|---|---|
| **Ingress** | Traffic entering your network from the country. |
| **Egress** | Traffic leaving your network towards the country. |
| **Inner** | Traffic between hosts of the same country, both on your network. |

Click a name in the legend to hide or show the series. Move the mouse over the chart to read the exact values, drag to zoom. The table below the chart shows **Average**, **95th Percentile**, **Max**, **Min** and **Total** of every series.

## Actions {#actions}

### Actions menu {#actions-menu}

![Actions menu](../../img/ui_guide/ui-country_details-actions-menu.png "Actions menu")

| Item | What it does |
|---|---|
| **Manage Snapshots** | Opens the snapshots dialog, see below. |
| **Export Chart Image as .png** | Downloads the chart as an image. |
| **Jump to Historical Flows** | Opens the stored flows of the same time range and country (needs ClickHouse). |

### Manage Snapshots {#manage-snapshots}

![Manage Snapshots](../../img/ui_guide/ui-country_details-snapshots.png "Manage Snapshots dialog")

A snapshot is a saved copy of the chart for the selected range, kept even when the old data expires. The **Add Snapshot** tab asks for a **Name** (e.g. `Night traffic`) and **Add Snapshot** saves it; the snapshot then appears as an extra metric in the metric menu. The **Manage Snapshots** tab lists them and lets you delete one or all. **Cancel** closes the dialog with no change.

### Manage Timeseries {#manage-timeseries}

![Manage Timeseries](../../img/ui_guide/ui-country_details-manage-timeseries.png "Manage Timeseries dialog")

The **Manage Timeseries** button chooses what the chart draws. The **Manage Timeseries** tab lists the series of the country: for each one tick whether to show it, its **Past** line (the previous period), the **Avg** line and the **95th Perc** line. **Apply** redraws the chart; **Cancel** closes without changes. The **Add Timeseries** tab adds series of other items (e.g. another country or a host) to compare on the same chart.

These choices only change the view of the chart. They do not change any setting of ntopng.

## Related Pages {#related-pages}

- [Countries](/ui_guide/if_stats/countries.md): the list of countries, where this page is opened from.
- [Hosts](/ui_guide/if_stats/hosts.md): the hosts of a country.
- [Geolocation](/basic_concepts/geolocation.md): how to install the GeoIP databases.
