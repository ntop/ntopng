---
title: "Traffic Profile Details: Traffic Charts of a Profile"
description: "Bandwidth monitoring of one traffic profile: historical charts of the traffic matching an nBPF filter, with snapshots, PNG export and flow drill-down."
outline: [2, 3]
---

# Traffic Profile Details {#profile-details}

The traffic of one traffic profile over time. It answers "how much traffic did this application, host or network generate in the last hour, day or week?". A profile is a name plus a filter, see [Traffic Profiles](/ui_guide/admin/profiles.md).

| | |
|---|---|
| **Menu** | Network › Interface › **Traffic Profiles** tab, or Settings › Traffic Profiles, then **Timeseries** in the row of a profile |
| **URL** | `/lua/pro/profile_details.lua?profile=<profile name>&ifid=<interface id>` |
| **Available since** | ntopng 2.4 |
| **License** | Pro or higher (traffic profiles) |
| **Requirements** | Interface timeseries enabled in Settings > Preferences > Timeseries. Without a profile name in the address the page goes back to the **Traffic Profiles** tab of the interface. |

::: info
Without timeseries the profile names in the interface tab are not clickable and the **Timeseries** button of the profile list is greyed out. The chart is also empty for a profile with no matching traffic, as on the screenshot (the test instance has no profile, so the name `web_traffic` is only an example).
:::

![Traffic Profile Details](../../img/ui_guide/ui-profile_details.png "Traffic Profile Details: traffic chart of a profile (no traffic on this instance)")

## What You See {#what-you-see}

The title shows the way back (**Traffic Profiles**) and the profile name. Below it the chart tools and the chart:

- **Time range**: the menu (e.g. **Last 30 Mins**) or the two date boxes, then **Apply**. The round arrow button refreshes the chart.
- **Metric menu**: the kind of data to draw. By default **Traffic**.
- **Separate / Combined**: draw each line in its own chart or all lines together.
- **Stacked**: pile the lines up.
- **Chart**: **Bytes** of the profile, compared with the same period before (e.g. **Bytes 30m ago**). Click a name in the legend to hide or show a line.
- **Table**: for each line the average, 95th percentile, maximum, minimum and total.

## What You Can Do With It {#what-you-can-do}

- **Check the past traffic of a profile**: change the time range and click **Apply**.
- **Compare with the previous period**: read the line marked with the time it is shifted by.
- **Find the flows behind a peak**: use **Jump to Historical Flows**.

## Actions {#actions}

### Actions menu {#actions-menu}

![Actions menu](../../img/ui_guide/ui-profile_details-actions.png "Actions menu of the chart")

- **Manage Snapshots**: saves the current view of the chart to open it again later, and lists the saved ones.
- **Export Chart Image as .png**: downloads the chart as an image.
- **Jump to Historical Flows**: opens the stored flows of the same time range. Needs flows dumped to ClickHouse.

### Manage Timeseries {#manage-timeseries}

![Manage Timeseries](../../img/ui_guide/ui-profile_details-manage_timeseries.png "Manage Timeseries dialog")

The orange **Manage Timeseries** button opens a dialog with two tabs.

| Tab | Meaning |
|---|---|
| **Add Timeseries** | Add other metrics to the chart. |
| **Manage Timeseries** | Choose which lines are drawn for **Bytes**: **Past** (the same period before), **Avg** (average line) and **95th Perc** (95th percentile line). |

**Apply** redraws the chart with the choice. **Cancel** or the cross closes the dialog with no change.

## Related Pages {#related-pages}

- [Traffic Profiles](/ui_guide/admin/profiles.md): create, edit and delete profiles; the **Timeseries** button opens this page.
- [Interface](/ui_guide/if_stats/interface.md): its **Traffic Profiles** tab lists the profiles with their traffic.
