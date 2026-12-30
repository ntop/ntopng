---
title: "Traffic Model: Server Discovery and Baseline for Network Traffic Analysis"
description: "Learn which servers (DNS, SSH, HTTP, DHCP...) your clients use, spot new or silent servers and compare days: network traffic analysis (NTA) and anomaly detection."
outline: [2, 3]
tab_param: tab
tabs: ["summary|Summary", "new|New Servers", "inactive|Inactive Servers"]
filter_syntax: value
filters: ["status|Status|EXPECTED=Active;UNEXPECTED=New;MISSING=Inactive"]
---

# Traffic Model {#traffic-model}

The Traffic Model learns, every night, which hosts act as servers on your network (DNS, DHCP, SSH, HTTP(S), NTP, FTP, SMTP, gateways...) and which clients talk to them. It compares what it sees with the servers you declared in your Network Configuration. The page answers: "which new servers appeared, which configured servers went silent, and who uses what?"

| | |
|---|---|
| **Menu** | nAnalyst › Servers Model › Traffic Model |
| **URL** | `/lua/pro/admin/traffic_model.lua` |
| **Available since** | ntopng 7.2 |
| **License** | Enterprise XXL |
| **Requirements** | Flows dump to ClickHouse (`-F clickhouse`), administrator user, experimental features enabled, a non-system interface |

::: info
The model is built every night from the flows of the day before, only if **Traffic Model** is turned on in Preferences › Behaviour Analysis (see [Preferences](/ui_guide/admin/preferences.md)). Until the first build the tabs show "The traffic model has not been built yet" and only **Client Rules** works. You can also build older days by hand, see [Page Menu](#page-menu).
:::

![Traffic Model](../../img/ui_guide/ui-traffic_model.png "Traffic Model, Overview tab, Summary")

## What You See {#what-you-see}

The page has six tabs: **Overview**, **Servers**, **Clients**, **Compare Days**, **Activity** and **Client Rules**. A short sentence under the tabs explains the active one. The **⋮** menu at the top right holds the model actions (see [Page Menu](#page-menu)).

Common ideas used in all tabs:

Server type
: The role of the server, e.g. DNS Server, SSH Server, HTTP(S) Server, Network Gateway, Windows Domain Controller. A host can have several types.

Status (Servers and Overview)
: **Active**: in your Network Configuration and seen in the time range. **New**: seen but not in the configuration. **Inactive**: in the configuration but no traffic seen.

Status (Compare Days)
: **Newly Detected**, **No Longer Detected**, **More Flows**, **Fewer Flows**, **Unchanged**, as explained in the tab.

Address icons
: Every address links to the historical flows of that host (the same flows the model counted). The graph icon next to it opens the [Graph](#graph). A second icon opens the live host page when the host is currently known to ntopng.

## What You Can Do With It {#what-you-can-do}

- Find unknown servers: open **Overview › New Servers**, check them and add the trusted ones to your configuration.
- Find configured servers that no longer answer: open **Overview › Inactive Servers**.
- See who uses a server: open **Servers**, click the number in the **Clients** column.
- See what changed since yesterday or last week: open **Compare Days**.
- Control which clients can reach which servers: **Client Rules**.

## Overview Tab {#tab-overview}

What needs your attention today. It has three sub-tabs, with the number of servers to handle next to the name, and a **Day** picker (default: the last full day).

### Summary {#overview-summary}

Two tiles (**New Servers**, **Inactive Servers**), red when there is something to handle, green when not: click a tile to open its sub-tab. Below, two pie charts show the servers to handle by type, and a table gives, for each server type, the count of **New**, **Inactive**, **Active** and **Total** servers (New + Active + Inactive = Total).

### New Servers {#overview-new}

Servers seen on the chosen day that are not in your Network Configuration.

![New Servers](../../img/ui_guide/ui-traffic_model-new-servers.png "Overview › New Servers")

Columns: **IP address**, **Name**, **Type**. Use the **Server Type** filter above the table to show one type only. Select rows and use the selection bar to add them to the configuration, or click **Add All** to add every server of the list at once (no question asked). A toast tells how many servers were added. Only the configuration lists are changed (the servers are appended; the ones already there are kept).

### Inactive Servers {#overview-inactive}

Servers in your configuration with no traffic in the last N days up to the chosen day. Change N with the **No Traffic For (Days)** field (1 to 90).

![Inactive Servers](../../img/ui_guide/ui-traffic_model-inactive-servers.png "Overview › Inactive Servers")

Select rows and use **Remove from configuration**, or click **Remove All** to remove them all. Both ask for confirmation, as the servers disappear from the Network Configuration.

::: warning
Add and remove change the Network Configuration of the instance, for every server type of the selected servers.
:::

### Overview Menu {#overview-menu}

The **⋮** button of the Overview opens the model actions described in [Page Menu](#page-menu).

![Overview menu](../../img/ui_guide/ui-traffic_model-overview-page-menu.png "Overview, ⋮ menu")

## Servers Tab {#tab-servers}

Servers seen in the selected time range, compared with your Network Configuration.

![Servers](../../img/ui_guide/ui-traffic_model-servers.png "Servers tab")

Columns:

| Column | Meaning |
|---|---|
| IP address | Server address (flows link, graph icon, live host icon) |
| Name | Host name, when known |
| Type | Server types of the host |
| Network | Local network of the host (links to the Sites page) |
| Status | Active, New or Inactive (hover for the explanation) |
| Days Active | One small box per day (last 30 days at least); the darker, the more flows that day |
| Clients | Number of clients that used the server; click it to open the [Clients](#tab-clients) tab limited to that server |
| Protocols | Application protocols served |
| Flows answered as `<type>` | Flows the server answered, for the chosen type |
| Traffic as `<type>` | Bytes exchanged, for the chosen type |

Columns after Status show a dash for Inactive servers (no traffic).

### Filters {#servers-filters}

- **Server Type**: all types or one.
- **Time range** (preset list: Last Day, Last Week, Last Month, Last Year, or custom dates, then **Apply**). The refresh button reloads the data.
- **Status**: All servers, Active, New or Inactive.
- Search box (IP address or host name) and the usual table tools (page size, column visibility).

![Server Type filter](../../img/ui_guide/ui-traffic_model-servers-type-filter.png "Server Type filter")

![Time range presets](../../img/ui_guide/ui-traffic_model-servers-time-range.png "Time range presets")

![Status filter](../../img/ui_guide/ui-traffic_model-servers-status-filter.png "Status filter")

### Selecting servers {#servers-selection}

Each row that can be changed has a checkbox. The selection bar offers the actions that make sense for the selected statuses (never mixed):

| Action | Applies to | Effect |
|---|---|---|
| Add to configuration | New servers | Adds them to the Network Configuration list of that server type |
| Remove from configuration | Active and Inactive servers | Removes them from that list |
| Remove from traffic model | Servers seen in the range | Deletes them from the learned model of the selected days |

![Selection bar](../../img/ui_guide/ui-traffic_model-servers-selection.png "Servers selected, selection bar actions")

Each action asks for confirmation (dialog text from the code, not shot) and shows a toast with the result. With **All Server Types** the only action is **Remove from traffic model**, which removes the selected servers from all their types: the configuration list depends on the type, so choose one **Server Type** to change it.

## Clients Tab {#tab-clients}

Clients that used the servers of the selected type in the time range.

![Clients](../../img/ui_guide/ui-traffic_model-clients.png "Clients tab")

Columns: **Client**, **Name**, **Network**, **Servers** (how many servers it used), **Servers contacted (protocols)** (the busiest first), **Days Active**, **Flows**, **Traffic**. Filters: **Server Type**, **Protocol** (only protocols seen towards those servers) and the time range. When you arrive from the **Clients** count of a server, a banner shows "Clients of server ..." with **Show all clients**.

Click the arrow at the start of a row to expand all the servers of that client, with the same columns of the Servers tab.

![Client expanded](../../img/ui_guide/ui-traffic_model-clients-expanded.png "Clients, expanded row with its servers")

### Graph {#graph}

The graph icon next to any address opens the communications of that host, day by day.

![Graph](../../img/ui_guide/ui-traffic_model-clients-graph.png "Graph of a client with its servers")

Use the slider, the previous/next buttons or **play** to move between the days of the range; a thicker line means more flows. Servers and clients have different colors (legend below). When too many communications exist only the busiest are shown, and a warning says so. Click a host in the graph to open its page: the clients of a server, or the servers of a client. **Back to ...** returns to the table you came from.

## Compare Days Tab {#tab-compare}

One day against an earlier day. Pick **Day** and **Compared to**, or use **Day before** and **Week before** to set the compared day quickly.

![Compare Days](../../img/ui_guide/ui-traffic_model-compare-days.png "Compare Days tab")

The colored badges above the table count the servers for each status: **Newly Detected**, **No Longer Detected**, **More Flows**, **Fewer Flows**, **Unchanged**. Click a badge to show only those servers (click again to go back). The **Show** filter chooses **Changes only** (default), **All servers** or one status. The columns **Flows on `<day>`** show the flows of each day, with the change in percent. If a day has no model data, a yellow note says so and every server is shown as detected or lost.

![Show filter](../../img/ui_guide/ui-traffic_model-compare-show-filter.png "Show filter")

## Activity Tab {#tab-activity}

A calendar heatmap: one row per server type, one column per day. The darker the cell, the more servers appeared or disappeared that day. Hover a cell for the numbers. Click a cell to open **Compare Days** on that day and type.

![Activity](../../img/ui_guide/ui-traffic_model-activity.png "Activity tab")

If the range has no model data the page says "No data in the selected range". Use the time range to widen it.

## Client Rules Tab {#tab-client-rules}

Rules that pass or drop the traffic of a client towards a server. Only administrators can change them.

![Client Rules](../../img/ui_guide/ui-traffic_model-client-rules.png "Client Rules tab")

### Add a rule {#add-rule}

| Field | Meaning | Example |
|---|---|---|
| Client | `*` (any), an IP, a CIDR network or an IPv4 range | `192.168.2.[1-254]` |
| Server | Same formats as Client | `10.0.0.5` |
| Application | An application protocol, or `any` | `DNS` |
| Action | **Pass** or **Drop** | Drop |
| Note | Why the rule exists | Ticket 1234 |

![Invalid client](../../img/ui_guide/ui-traffic_model-client-rules-form.png "A wrong value turns the field red")

A wrong value turns the field red, with a hint on what is wrong (hover the field). Click **Add**: the rule appears in the table and a toast confirms it. The table shows **Client**, **Server**, **Application**, **Action**, **Note**, **Added by**, **Added**.

### Delete a rule {#delete-rule}

The trash button in the **Actions** column of a rule opens a confirmation ("Delete the rule of ... towards ...?"). Confirm to remove it. Not shot on the test instance because it has no rules; described from the code.

## Page Menu {#page-menu}

The **⋮** button (top right of every tab) opens the model actions on the selected days (the time range, or the compared days in Overview and Compare Days).

![Page menu](../../img/ui_guide/ui-traffic_model-servers-page-menu.png "Servers, ⋮ menu")

### Build Model of the Selected Days {#build-model}

Builds the model of the selected days from the stored flows. Days that are already built are skipped. It runs at once, without a question; a toast says how many days were built, skipped or failed. Use it to fill days from before you turned Traffic Model on. (Not clicked on the test instance.)

### Remove all servers of a type {#remove-all}

Only in the Servers tab: removes every server of the selected type from the model for the selected days, after a confirmation. This cannot be undone.

### Delete Model of the Selected Days {#delete-model}

![Delete confirmation](../../img/ui_guide/ui-traffic_model-delete-days-confirm.png "Delete Model of the Selected Days, confirmation")

::: warning
Deletes all the traffic model data of the selected days for all interfaces and removes all the expected servers from the Network Configuration. The dialog warns that it cannot be undone. Use **Cancel** unless you are sure.
:::

## Related Pages {#related-pages}

- [Network Configuration](/ui_guide/admin/network_config.md): the lists of expected servers that the model compares against.
- [Preferences](/ui_guide/admin/preferences.md): turn Traffic Model on and set its data retention.
- [nAnalyst](/ui_guide/nanalyst/nanalyst.md): ask questions about the same flows in plain language.
