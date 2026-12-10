---
title: "Host Pool Members: Assign Hosts, Networks and MAC Addresses to a Pool"
description: "Add, edit and remove the IP addresses, networks and MAC addresses of a host pool, used for network monitoring, asset grouping and policies."
outline: [2, 3]
---

# Host Pool Members {#host-pool-members}

The list of the hosts, networks and MAC addresses that belong to one [host pool](/ui_guide/if_stats/host_pools.md).
It answers "which devices are in this group?" and is where you add or remove them.

| | |
|---|---|
| **Menu** | Network › Host Pools › Actions › Manage Members |
| **URL** | `/lua/admin/manage_host_members.lua?pool=<pool id>` |
| **Available since** | ntopng 4.2 |
| **License** | Community |
| **Requirements** | Administrator user |

![Host Pool Members](../../img/ui_guide/ui-host_pool_members.png "Members of a pool (an empty pool)")

## What You See {#what-you-see}

The title bar shows the pool name; click **Host/Network/MAC Pool List** to go back to the pools.
Below it, a short description and two buttons, then the table of members.

| Column | Meaning |
|---|---|
| **Actions** | Edit and delete buttons of the member. |
| **Member Address** | The IP address, the network (e.g. `192.168.1.0/24`) or the MAC address. |
| **Member Type** | **Host**, **Network** or **Mac**. |
| **VLAN** | VLAN (virtual LAN) number of the member; 0 means no VLAN. Empty for MAC addresses. |

When the pool has no members the table says "No members yet. Add a host, a network or a MAC address".
Above the table: the page size, the column chooser, refresh, the column visibility switch and a **Search** box.
Click a column title to sort (addresses are sorted as IP addresses, not as text).

## What You Can Do With It {#what-you-can-do}

- **Group a subnet**: add a network such as `192.168.1.0/24` to put every host of it in the pool.
- **Pin a device**: add its MAC address, so it stays in the pool even when its IP address changes.
- **Move a member**: a member belongs to one pool only; remove it from the other pool first.
- **Load many members**: use **Import Host Pools Members**.

## Actions {#actions}

### Add Host Pool Member {#add-host-pool-member}

The orange button at the top right opens a dialog. Choose the **Member Type** first; the fields change with it.

![Add an IP address](../../img/ui_guide/ui-host_pool_members-add-ip.png "Add Host Pool Member: IPv4/IPv6 address")

| Field | Meaning | Example |
|---|---|---|
| **Member Type** | **IPv4/IPv6** (one host), **Network** or **MAC Address**. | IPv4/IPv6 |
| **IP Address** | Address of the host (IPv4/IPv6 type). | `192.168.1.10` |
| **Network** and prefix | Network address and prefix length, 1 to 32 (1 to 128 for IPv6) (Network type). | `192.168.1.0` / `24` |
| **MAC Address** | MAC address, with `:` or `-` between the bytes (MAC type). | `00:11:22:33:44:55` |
| **VLAN** | VLAN number, 0 to 4094 (IPv4/IPv6 and Network types). Leave 0 for none. | `0` |

![Add a network](../../img/ui_guide/ui-host_pool_members-add-network.png "Add Host Pool Member: network with prefix")

![Add a MAC address](../../img/ui_guide/ui-host_pool_members-add-mac.png "Add Host Pool Member: MAC address")

Wrong values are flagged under the field and **Add** stays disabled until the form is valid. **Add** saves
the member and shows "Changes applied"; it appears in the table. If the member already belongs to another
pool an error names that pool. **Cancel** closes the dialog without changes.

### Row actions {#row-actions}

Each member has two buttons. They appear only when the pool has members (not shown with a screenshot:
the pool of the test instance is empty).

- **Edit** (pencil): opens the same dialog titled **Edit Host Pool Member**, filled with the member.
  Change the type, the address or the VLAN and press **Save**; the old member is replaced by the new one.
- **Delete** (bin): asks "Are you really sure to remove the member ... from the pool?". Confirming removes
  the member from the pool. The host or device itself is not touched; it goes back to the **Default** pool.

::: warning
Removing a member takes effect at once: the device loses the pool configuration, alert and policy settings.
:::

### Import Host Pools Members {#import-host-pools-members}

Opens the configurations page on the pool item, where a CSV file with the members of all pools can be
uploaded (or the pools exported and restored). No dialog opens on this page.

## Related Pages {#related-pages}

- [Host Pools](/ui_guide/if_stats/host_pools.md): the list of pools, back from this page.
- [Host Pools concepts](/basic_concepts/host_pools.md): what pools are used for.
