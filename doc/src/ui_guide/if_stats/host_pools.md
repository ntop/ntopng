---
title: "Host Pools: Group Hosts, Networks and MAC Addresses for Monitoring and Policies"
description: "Group hosts, networks and MAC addresses into pools (servers, guests, IoT) to monitor their traffic together and apply the same alert and traffic policies."
outline: [2, 3]
---

# Host Pools {#host-pools}

A pool is a group of hosts, networks or MAC addresses that you want to treat the same way, e.g.
"Servers", "Guests" or "IoT cameras". This page lists the pools with their live traffic. It
answers "how much traffic does each group make?" and is where pools are created, renamed and deleted.

| | |
|---|---|
| **Menu** | Network › Host Pools |
| **URL** | `/lua/pool_stats.lua` |
| **Available since** | ntopng 3.0 |
| **License** | Community (traffic policies and the policy export need Pro or higher) |
| **Requirements** | Adding, renaming and deleting pools needs the Pools permission of the user; members, policies and configurations need an administrator |

::: info
The page is hidden on the infrastructure view and in the light view. It is not available on the
system interface.
:::

![Host Pools](../../img/ui_guide/ui-host_pools.png "Host/Network/MAC Pool List")

## What You See {#what-you-see}

A table with one row per pool. A new installation has two built-in pools.

| Column | Meaning |
|---|---|
| **Actions** | Button to open the hosts of the pool, plus a menu with the other actions (see below). |
| **Name** | Pool name. **Default** holds every host not in another pool. **Jailed Hosts** holds the hosts that ntopng isolates (blocked when nProbe runs as IPS). |
| **Hosts** | Active hosts of the pool now. Empty when there are none. |
| **Seen Since** | How long the pool has had traffic. |
| **Traffic Breakdown** | Share of sent and received traffic of the pool. |
| **Throughput** | Traffic speed of the pool now. |
| **Traffic** | Total traffic of the pool. |
| **Members** | The hosts, networks and MAC addresses assigned to the pool. Empty for **Default**. |

Above the table: the page size, **Reset Columns Size**, refresh, the column visibility switch and
a **Search** box that filters the rows. Click a column title to sort.

## What You Can Do With It {#what-you-can-do}

- **Monitor a group**: e.g. a "Guests" pool with the guest Wi-Fi network shows how much the guests use the Internet.
- **Apply the same checks**: assign a pool to a configuration of the behavioural checks, e.g. stricter alerts for the IoT pool.
- **Route notifications**: send the alerts of the "Servers" pool to the server team only.
- **Limit traffic**: edit the traffic policy of a pool (Pro).

## Actions {#actions}

### Add Pool {#add-pool}

The orange **+ Add Pool** button, at the top right, opens a small dialog.

![Add pool dialog](../../img/ui_guide/ui-host_pools-add-pool.png "Add Pool dialog with a made-up name")

| Field | Meaning | Example |
|---|---|---|
| **Name** | Name of the new pool (at least 2 characters). | `guests` |

**Add** creates the pool and shows a confirmation message. The pool appears in the table with no
members: use **Manage Members** to fill it. **Cancel** closes the dialog without changes. The
button needs the Pools permission of the user.

::: tip
The dialog title reads "Add Host Pool Member" although it creates a pool.
:::

### Page menu {#page-menu}

The **⋮** button next to **Add Pool**.

![Page menu](../../img/ui_guide/ui-host_pools-page-menu.png "Page menu")

- **Open Configurations**: opens the page that backs up and restores configurations, on the pool
  item. Administrators only.
- **Export IPS Policy**: downloads the traffic policies of all pools as `policy.json`. Needs the
  Pools permission; it is greyed out without a Pro license.

### Row actions {#row-actions}

Each row has a button and a menu.

![Row actions](../../img/ui_guide/ui-host_pools-row-actions.png "Row actions menu of the Default pool")

- **Hosts in the pool** (the button): opens the [Hosts](/ui_guide/if_stats/hosts.md) page filtered by this pool.
- **Timeseries**: opens the [charts of the pool](/ui_guide/details/pool_details.md) (traffic over time). Greyed out until host pool
  timeseries are enabled in Settings > Preferences > Timeseries.
- **Manage Members**: opens the [Host Pool Members](/ui_guide/details/host_pool_members.md) page, where hosts, networks and MAC addresses are added to or
  removed from the pool. Administrators only; not available for **Default**, which has no members.
- **Edit Name**: see below.
- **Edit Traffic Policy**: opens the [traffic policy](/ui_guide/details/host_pool_policy.md) of the pool (what is blocked or shaped).
  Administrators only, needs a Pro license.
- **Delete**: asks for confirmation, then removes the pool. Needs the Pools permission. The
  built-in pools **Default** and **Jailed Hosts** cannot be deleted.

A greyed-out item shows the reason as a tooltip.

![Jailed Hosts menu](../../img/ui_guide/ui-host_pools-jailed-actions.png "Menu of the Jailed Hosts pool: Manage Members is available, Delete is not")

### Edit Name {#edit-name}

![Edit name dialog](../../img/ui_guide/ui-host_pools-edit-name.png "Edit Name dialog")

| Field | Meaning | Example |
|---|---|---|
| **Name** | New name of the pool. | `guest_wifi` |

**Save** renames the pool and keeps its members. Needs the Pools permission.

### Delete {#delete}

**Delete** opens a confirmation (it names the pool and asks "Are you really sure?"). Confirming removes the pool.
Not shown with a screenshot: the instance only has built-in pools, which cannot be deleted.

::: warning
Deleting a pool cannot be undone: its member list and traffic policy are lost.
:::

## Related Pages {#related-pages}

- [Host Pools concepts](/basic_concepts/host_pools.md): what pools are used for.
- [Host Pool Traffic Policy](/ui_guide/details/host_pool_policy.md): block or slow down the traffic of a pool.
- [Hosts](/ui_guide/if_stats/hosts.md): filter the hosts list by pool.
- [Host Pool Members](/ui_guide/details/host_pool_members.md): add and remove the members of a pool.
- [Host Pool Details](/ui_guide/details/pool_details.md): traffic charts of a pool.
