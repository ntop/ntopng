---
title: "Pod Details: Containers, Flows and RTT Charts of One Kubernetes Pod"
description: "Network monitoring of Kubernetes pods: timeseries charts of the containers, flows and round trip time (RTT) of one pod, with snapshots and image export."
outline: [2, 3]
---

# Pod Details {#pod-details}

The charts over time of one Kubernetes pod seen in the flows of the interface. It answers "how many containers and connections does this pod have, and how fast does it answer?".

| | |
|---|---|
| **Menu** | Not in the menu. Open the pod list (**Pods** tab of the Containers page) and use the **Timeseries** action of a row |
| **URL** | `/lua/pod_details.lua?pod=<pod name>&page=historical` |
| **Available since** | ntopng 3.8.1 |
| **License** | Community |
| **Requirements** | Pod information in the traffic (e.g. flows from nProbe with Kubernetes fields) and the timeseries enabled in Settings › Preferences › Timeseries |

::: info
The page needs a pod in the address (`pod=`). Without it you are sent back to the pod list.
:::

::: warning
The test instance has no pod in its flows, so this page was written from the code and has no screenshot yet (screenshot_pending).
:::

## What You See {#what-you-see}

The title shows the pod list (**Pods**) as a link, followed by the name of the pod. Click **Pods** to go back to the list. The page has a single view, the charts, described below.

## What You Can Do With It {#what-you-can-do}

- **See when a pod is busy**: pick a time range and read the flows chart. E.g. a spike of flows as client after a deployment.
- **Follow the size of a pod**: the containers chart shows how many containers the pod had over time.
- **Check how fast a pod answers**: read the average round trip time (RTT, the time a packet takes to go and come back) as client and as server.
- **Compare with the past**: the dashed lines repeat the previous period on the same chart.
- **Keep or share a view**: save it as a snapshot, or export the chart as an image.

## Charts Tab {#tab-charts}

The only view of the page. Charts are the standard ntopng timeseries charts.

### Time range {#time-range}

The first menu offers ready ranges, from **Last 10 Mins** to **Last Month**. You can also type the start and end dates and click **Apply**. The refresh button reloads the data now.

### Metrics {#metrics}

The metric menu chooses what to chart. **Separate** draws one chart per metric, **Combined** puts all of them in one chart, **Stacked** stacks the series.

| Metric | Series | Meaning |
|---|---|---|
| **Containers** | Containers | Number of containers of the pod. |
| **Active Flows** | Flows as client, Flows as server | Flows (connections) the pod opened, and flows opened towards it. |
| **Avg RTT** | RTT as client, RTT as server | Average round trip time of those flows, in milliseconds. |
| **Avg RTT Variance** | Variance as client, Variance as server | How much the RTT changes: a high value means an unstable connection. |

Click a name in the legend to hide or show a series. Move the mouse over the chart to read the exact values, drag to zoom. The table below the chart shows **Average**, **95th Percentile**, **Max**, **Min** and **Total** of every series.

## Actions {#actions}

### Actions menu {#actions-menu}

| Item | What it does |
|---|---|
| **Manage Snapshots** | Opens the snapshots dialog, see below. |
| **Export Chart Image as .png** | Downloads the chart as an image. |
| **Jump to Historical Flows** | Opens the stored flows of the same time range (needs flows dumped to ClickHouse). |

### Manage Snapshots {#manage-snapshots}

A snapshot is a saved copy of the chart for the selected range, kept even when the old data expires. The **Add Snapshot** tab asks for a **Name** (e.g. `After deploy`) and **Add Snapshot** saves it; the snapshot then appears as an extra metric in the metric menu. The **Manage Snapshots** tab lists them and lets you delete one or all. **Cancel** closes the dialog with no change.

### Manage Timeseries {#manage-timeseries}

The **Manage Timeseries** button chooses what the chart draws: for each series tick whether to show it, its **Past** line (the previous period), the **Avg** line and the **95th Perc** line. **Apply** redraws the chart; **Cancel** closes without changes. The **Add Timeseries** tab adds series of other items to compare on the same chart. These choices only change the view of the chart, not any setting of ntopng.

## Related Pages {#related-pages}
- [Containers and Pods](/ui_guide/details/containers_stats.md): the list this page is opened from.
- [Container Details](/ui_guide/details/container_details.md): the charts of one container of the pod.
- [Host Details](/ui_guide/details/host_details.md): the host behind the traffic of a pod.
- [Live Flows](/ui_guide/flows/active_flows.md): the **Live Flows** action of a pod row shows only its flows.
- [Interface](/ui_guide/if_stats/interface.md): the interface the pods are seen on.
