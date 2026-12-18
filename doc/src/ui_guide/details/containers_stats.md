---
title: "Containers and Pods: Kubernetes and Docker Network Monitoring"
description: "List of Kubernetes pods and Docker containers seen in the flows: flows as client and server and average round trip time (RTT) for network monitoring."
outline: [2, 3]
tab_param: page
tabs: ["pods|Pods", "containers|Containers"]
---

# Containers and Pods {#containers-stats}

The lists of the Kubernetes pods and of the containers (Docker or Kubernetes) seen in the flows of the interface. They answer "which pods and containers talk on this network, how many connections do they have, and how fast do they answer?". The page has two tabs, **Pods** and **Containers**.

| | |
|---|---|
| **Menu** | Not in the menu. Open it from the container or pod column of the flows (see [Live Flows](/ui_guide/flows/active_flows.md)) and from the [Host Details](/ui_guide/details/host_details.md) and [Flow Details](/ui_guide/details/flow_details.md) pages |
| **URL** | `/lua/pods_stats.lua` (Pods tab), `/lua/containers_stats.lua` (Containers tab), `/lua/containers_stats.lua?pod=<pod name>` (only the containers of a pod) |
| **Available since** | ntopng 3.8.1 |
| **License** | Community |
| **Requirements** | Container and pod information in the traffic (e.g. flows from nProbe with Kubernetes or Docker fields) |

::: warning
The test instance has no pod or container in its flows: the tables are empty in the screenshots and the columns were written from the code (screenshot_pending for the filled tables).
:::

![Pods tab](../../img/ui_guide/ui-containers_stats.png "Pods tab: the Kubernetes pods of the interface")

## What You See {#what-you-see}
A short description of the tab, then a table that refreshes by itself every 10 seconds (the switch next to the refresh button turns it off). Use **Search** to filter the rows and the column button to hide columns. Click a column title to sort. When the interface has none, the table says that no pod (or container) was seen in its flows.

## Pods Tab {#tab-pods}
One row per pod.

Pod
: The name of the Kubernetes pod.

Containers
: How many containers of the pod were seen.

Flows As Client, Flows As Server
: Active flows (connections) where a container of the pod is the client or the server.

Avg RTT as Client, Avg RTT as Server
: Average round trip time (RTT, the time a packet takes to go to the peer and back) of those flows. A high value means a slow network or a slow peer.

Avg RTT Variance as Client, Avg RTT Variance as Server
: How much the RTT changes. A high value means an unstable connection.

## Containers Tab {#tab-containers}
Same columns, one row per container, with the **Container** name in place of Pod and no Containers column. The tab shows all containers of the interface; open from a pod row (**Containers** action) or from a pod link in the flows it shows only the containers of that pod, and the page title adds the pod name after the **Pods** link.

![Containers tab](../../img/ui_guide/ui-containers_stats-containers.png "Containers tab")

## Actions {#actions}
The **Actions** column has one button per action.

| Action | Where | What it does |
|---|---|---|
| **Live Flows** | Pods and Containers | Opens [Live Flows](/ui_guide/flows/active_flows.md) with only the flows of that pod or container. |
| **Containers** | Pods | Opens the Containers tab with only the containers of the pod. Disabled when the pod has no container. |
| **Timeseries** | Pods and Containers | Opens the charts: [Pod Details](/ui_guide/details/pod_details.md) or [Container Details](/ui_guide/details/container_details.md). |

## What You Can Do With It {#what-you-can-do}
- Find the slowest pod: sort by **Avg RTT as Server**.
- See what runs in a pod: use the **Containers** action.
- Look at the history of a pod or container: use **Timeseries**.

## Related Pages {#related-pages}
- [Pod Details](/ui_guide/details/pod_details.md): the charts of one pod.
- [Container Details](/ui_guide/details/container_details.md): the charts of one container.
- [Host Details](/ui_guide/details/host_details.md): the host behind the traffic.
- [Live Flows](/ui_guide/flows/active_flows.md): the flows of a pod or container.
