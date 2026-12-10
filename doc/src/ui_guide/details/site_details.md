---
title: "Site Details: Traffic Charts of One Site (Multi-Site Network Monitoring)"
description: "Bandwidth monitoring per site: timeseries charts of the ingress, egress and inner traffic of one office, branch or data center, with snapshots and PNG export."
outline: [2, 3]
---

# Site Details {#site-details}

The charts over time of one site (an office, a branch or a data center). It answers "how much traffic did this site receive, send and keep inside, and when?".

| | |
|---|---|
| **Menu** | Dashboard › Sites, then the chart icon next to a site name (see [Sites](/ui_guide/dashboard/sites_dashboard.md)) |
| **URL** | `/lua/pro/site_details.lua?site=0&page=historical` |
| **Available since** | ntopng 7.0 |
| **License** | Enterprise M and up |
| **Requirements** | A single network interface selected; timeseries enabled in Settings › Preferences › Timeseries |

::: info
The page needs a site in the address (e.g. `site=0`, the Default site). Without it you are sent back to the Sites list. **Jump to Historical Flows** needs flows dumped to ClickHouse.
:::

![Site Details](../../img/ui_guide/ui-site_details.png "Site Details: traffic of one site")

## What You See {#what-you-see}

The title reads **Sites / &lt;site name&gt;**. Click **Sites** to go back to the list. The page has a single view, the charts, described below.

## What You Can Do With It {#what-you-can-do}

- **Spot busy periods of a branch**: pick a time range and read the chart. E.g. a morning peak that saturates the link.
- **Compare with the past**: the "30m ago" lines repeat the previous period on the same chart.
- **Tell inside from outside traffic**: compare **Inner** (kept inside the site) with **Ingress** and **Egress**.
- **Keep or share a view**: save it as a snapshot, or export the chart as an image.

## Charts Tab {#tab-charts}

The only view of the page.

### Time range {#time-range}

![Time range](../../img/ui_guide/ui-site_details-time-range.png "Time range menu")

The first menu offers ready ranges, from **Last 10 Mins** to **Last Month**. You can also type the start and end dates and click **Apply**. The refresh button reloads the data now.

### Metric and chart layout {#metric}

The next menu chooses what to chart (**Traffic**, or a snapshot you saved). **Separate** draws one chart per metric, **Combined** puts all of them in one chart. **Stacked** stacks the series.

| Series | Meaning |
|---|---|
| **Ingress** | Traffic entering the site from outside. |
| **Egress** | Traffic leaving the site. |
| **Inner** | Traffic between hosts of the same site. |

Click a name in the legend to hide or show the series. Move the mouse over the chart to read the exact values, drag to zoom. The table below the chart shows **Average**, **95th Percentile**, **Max**, **Min** and **Total** of every series.

## Actions {#actions}

### Actions menu {#actions-menu}

![Actions menu](../../img/ui_guide/ui-site_details-actions-menu.png "Actions menu")

| Item | What it does |
|---|---|
| **Manage Snapshots** | Opens the snapshots dialog, see below. |
| **Export Chart Image as .png** | Downloads the chart as an image. |
| **Jump to Historical Flows** | Opens the stored flows of the same time range and site (needs ClickHouse). |

### Manage Snapshots {#manage-snapshots}

![Manage Snapshots](../../img/ui_guide/ui-site_details-snapshots.png "Manage Snapshots dialog")

A snapshot is a saved copy of the chart for the selected range, kept even when the old data expires. The **Add Snapshot** tab asks for a **Name** (e.g. `Morning peak`) and **Add Snapshot** saves it; the snapshot then appears as an extra metric in the metric menu. The **Manage Snapshots** tab lists them and lets you delete one or all. **Cancel** closes the dialog with no change.

### Manage Timeseries {#manage-timeseries}

![Manage Timeseries](../../img/ui_guide/ui-site_details-manage-timeseries.png "Manage Timeseries dialog")

The **Manage Timeseries** button chooses what the chart draws. The **Manage Timeseries** tab lists the series of the site: for each one tick whether to show it, its **Past** line (the previous period), the **Avg** line and the **95th Perc** line. **Apply** redraws the chart; **Cancel** closes without changes. The **Add Timeseries** tab adds series of other items (e.g. another site or a host) to compare on the same chart.

These choices only change the view of the chart. They do not change any setting of ntopng.

## Related Pages {#related-pages}

- [Sites](/ui_guide/dashboard/sites_dashboard.md): the list and dashboard of sites, where this page is opened from.
