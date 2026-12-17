---
title: "High-Resolution Traffic: Network Traffic Charts (15-Second Granularity)"
description: "Network observability with 15-second traffic charts built from stored flows: filter by any flow field and split by application, protocol or ASN."
outline: [2, 3]
---

# High-Resolution Traffic {#observability}

Traffic charts with one point every 15 seconds, built from the flows stored in ClickHouse. They
show short bursts and micro-spikes that charts with one point per minute hide, for any subset of
the traffic you choose.

| | |
|---|---|
| **Menu** | Flows › High-Resolution Traffic |
| **URL** | `/lua/pro/hr_chart.lua` |
| **Available since** | ntopng 7.0 |
| **License** | Enterprise M and up |
| **Requirements** | Flows dump to ClickHouse enabled (`-F clickhouse`); the interface must have received flows with high-resolution counters (from nProbe) |

::: info
The data comes from nProbe: add `%HR_DST_TO_SRC_BYTES %HR_SRC_TO_DST_BYTES` to its export
template (see [nProbe configuration](/advanced_features/high_resolution_timeseries.md#nprobe-configuration)).
Without such flows the menu entry is greyed out, and the page shows **Feature Not Available**,
as in the screenshot. If the license is too low, the page says that high-resolution charts need
an Enterprise M license (or higher) and ClickHouse.
:::

![High-Resolution Traffic](../../img/ui_guide/ui-hr_chart.png "High-Resolution Traffic page on an interface without high-resolution flows")

## What You See {#what-you-see}

The page title is followed by a short intro, a filter bar and the charts.

- **Group By** (first control of the filter bar): splits the traffic into one series per
  **By Application**, **By L7 Category**, **By L4 Protocol**, **By Client ASN** or
  **By Server ASN**. **Aggregate all** shows a single total.
- **Filter bar**: limits the charts to the flows that match, using the flow fields of the
  historical flows search (IP address, port, protocol, application, VLAN, ASN...). Each filter
  is a field, an operator and a value.
- **Charts**: the traffic of the matching flows, at 15-second resolution, with the usual chart
  controls. Pick the time range with the date picker above the charts. The default range is the
  last 30 minutes.

Filters, grouping and time range are kept in the page address, so you can bookmark or share a
view.

## What You Can Do With It {#what-you-can-do}

- **Find micro-bursts**: filter one server and check whether a slow application matches
  15-second traffic spikes that the per-minute charts flatten.
- **Break down a spike**: set **Group By** to **By Application** to see which application caused it.
- **Follow a provider**: filter by ASN (Autonomous System, the network of an Internet provider)
  to see how much traffic it sent, and when.
- **Check a maintenance window**: filter a server port and look at the traffic during the window.

## Actions {#actions}

The page has no buttons that change data: it only reads stored flows.

### Group By {#group-by}

Choose how the traffic is split. On change the charts are redrawn at once; **Aggregate all**
removes the split.

### Filters {#filters}

Add, change or remove filters in the filter bar. The charts are redrawn at every change.

## Related Pages {#related-pages}

- [High-Resolution Timeseries](/advanced_features/high_resolution_timeseries.md): how the data is collected, and the HR charts of interfaces, hosts and flows.
- [Historical Flows](/ui_guide/flows/db_explorer.md): the stored flows behind the chart.
