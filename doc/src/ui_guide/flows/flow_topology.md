---
title: "Flow Topology: Routers and Hosts Seen in NetFlow/sFlow Traffic"
description: "Interactive map of the routers exporting NetFlow/sFlow/IPFIX and the hosts behind them, to understand how traffic is routed across your network."
outline: [2, 3]
---

# Flow Topology {#flow-topology}

A graph of the routers (devices that export flow records) seen in the collected flows, with the
hosts behind each one. It answers "which router sees which hosts, and how are my routers
connected to each other?".

| | |
|---|---|
| **Menu** | Flows › Maps › Flow Topology |
| **URL** | `/lua/pro/flow_topology.lua` |
| **Available since** | ntopng 7.2 |
| **License** | Enterprise XL |
| **Requirements** | A flow collector interface (ZMQ, e.g. NetFlow/sFlow/IPFIX from nProbe); not the System interface; not a view interface; experimental menu entries enabled in Preferences |

::: info
The entry is hidden unless the license is Enterprise XL, the selected interface receives flows
over ZMQ, and the experimental menu entries are enabled in the Preferences. On a packet capture
interface the page shows "Feature Not Available".
:::

::: warning
The test instance used for this guide listens on a packet interface only, so this page could not
be opened and has no screenshot. The text below is written from the page itself.
:::

## What You See {#what-you-see}

One card with an intro line and the topology graph, filling most of the screen height.

- **Router nodes** (grey): devices exporting flows, or next hops seen between exporters. Lines between routers show the traffic path.
- **Host nodes** (green): hosts seen by a router. In the overview they are not drawn one by one: each router has a single node "N hosts" (e.g. "25 hosts") standing for all the hosts it sees. The line thickness grows with that number.
- **Legend**: at the bottom, one entry per device type shown.
- **Hover** a node: a tooltip with its name and the click hints.
- Empty graph: "No topology data to display" (no router or host pair collected yet).

Only hosts behind a local router are drawn.

## What You Can Do With It {#what-you-can-do}

- **Open a host or router**: click its node to open its details page.
- **Show the hosts of a router**: double click the router, or its "N hosts" node. The graph shows that router alone with all its hosts and the path in the top bar becomes **Flow Topology › &lt;router&gt;**.
- **Go back to all routers**: click **Flow Topology** in the top path, or use the browser Back button.
- **Zoom and pan**: mouse wheel to zoom, drag the background to move. Drag a node to move it.

## Actions {#actions}

The graph has two buttons at the top right:

- **Fit to view** (expand icon): zooms and centers the graph so every node is visible.
- **Recompute layout** (magic wand icon): arranges the nodes again, e.g. after you moved them.

Both only change the view; nothing is saved. The page has no tabs, filters or tables.

## Related Pages {#related-pages}

- [Exporters](/ui_guide/flows/exporters_interfaces_stats.md): the flow exporters (routers) seen by the interface.
- [Hosts](/ui_guide/if_stats/hosts.md): the table of active hosts.
