---
title: "Host Pool Traffic Policy: Block Traffic per Host Pool"
description: "Set the default pass or drop policy of a host pool and add exceptions per application, category, host name, country, continent or flow risk."
outline: [2, 3]
---

# Host Pool Traffic Policy {#host-pool-policy}

This page decides what happens to the traffic of the hosts of one pool: let it pass or drop it. You set a default (**Pass** or **Drop**) and add exceptions for applications, categories, host names, countries, continents and flow risks. It answers "what may the hosts of this group do on the network?".

| | |
|---|---|
| **Menu** | Network › Host Pools › Edit Traffic Policy (pool row) |
| **URL** | `/lua/pro/policy.lua?pool=0` (the number is the pool) |
| **Available since** | ntopng 5.0 |
| **License** | Pro or higher |
| **Requirements** | Administrator user; not available on nEdge |

::: info
Users who are not administrators, instances without a Pro license and nEdge are redirected to the [Host Pools](/ui_guide/if_stats/host_pools.md) list.
:::

The policy is enforced only when ntopng drives a device that can act on the traffic: ntopng with
[nEdgeLite / nFW](/using_with_other_tools/nedgelite.md) (nEdge has its own user policies). Otherwise
it is only stored.

![Host Pool Traffic Policy](../../img/ui_guide/ui-host_pool_policy.png "Traffic policy of the Default pool")

## What You See {#what-you-see}

- **Title bar**: a link back to the pool list and the name of the pool, e.g. "Default: Traffic Policy".
- **Default Policy**: the action for all traffic of the pool, **Pass** or **Drop**. Rules below are exceptions to it.
- **Policy Rules**: one row per kind of rule, each with an **Add Rule** button. Existing rules are shown as small tags under the row title (name of the item, and its action). Click a tag to edit it, or its **x** to remove it.

| Rule kind | Matches |
|---|---|
| L7 Protocol Rules | Application protocol (e.g. a streaming service) |
| L7 Category Rules | Traffic category (e.g. a group of similar applications) |
| Host Rules | Host name (as used in TLS or DNS) or IP address |
| Country Rules | Country of the remote host |
| Continent Rules | Continent of the remote host |
| Risk Rules | Flow risk detected by the engine; always dropped |

Action of a rule: **Pass** or **Drop**. To limit the speed of the hosts, use the
[per-user shaping](https://www.ntop.org/guides/nedgelite/shaping.html) of nEdge Lite: it is configured there and kept when
ntopng sends a new policy.

The policy of the **Default** pool applies to the hosts that are in no pool. The other pools do not inherit its rules: a pool
without a policy lets all its traffic pass.

## What You Can Do With It {#what-you-can-do}

- Block everything but a few applications: set the default to **Drop**, then add **Pass** rules.
- Block a few things only: keep **Pass** and add **Drop** rules, e.g. for a category or a country.
- Changes are kept in the page until you press **Save**. **Save** is disabled while nothing changed.

## Actions {#actions}

### Add Rule {#add-rule}

![Add Rule](../../img/ui_guide/ui-host_pool_policy-add-rule.png "Add an L7 protocol rule")

| Field | Meaning | Example |
|---|---|---|
| Item (L7 Protocol, L7 Category, Country, Continent) | Choose from a searchable list | an application |
| Action | **Pass** or **Drop** | Drop |

**Add** puts the rule in the list. If the same item already has a rule, its action is replaced. Nothing is stored until **Save**. **Cancel** or the close button discards it.

### Add Host Rule {#add-host-rule}

![Host rule](../../img/ui_guide/ui-host_pool_policy-host-rule.png "Add a host rule")

The **Host** field takes a host name or an IP address, e.g. `www.example.com`. An invalid value is flagged and **Add** stays disabled. Choose the action as above.

### Add Risk Rule {#add-risk-rule}

![Risk rule](../../img/ui_guide/ui-host_pool_policy-risk-rule.png "Add a risk rule")

Choose a flow risk. There is no action choice: flows with this risk are dropped.

### Edit and remove a rule {#edit-remove-rule}

Click a rule tag to open the same dialog filled with its values (button **Apply**). The **x** of the tag removes the rule from the list. Both need **Save** to take effect.

### Auto Configure {#auto-configure}

![Auto Configure](../../img/ui_guide/ui-host_pool_policy-autoconfigure.png "Auto Configure confirmation")

Asks for confirmation, then replaces the rules with a suggestion built from the traffic of the hosts of the pool. The default policy becomes **Drop** unless one was already set. It is applied at once, without **Save**. The host rules are the sites visited by the hosts of the pool in the last day, read from the historical flows: they need ClickHouse.

::: warning
Auto Configure overwrites the existing rules of the pool.
:::

### Save {#save}

Stores the default policy and the rules of the pool and shows a confirmation message.

## Related Pages {#related-pages}

- [Host Pools](/ui_guide/if_stats/host_pools.md): the list of pools, where this page is opened.
- [Host Pools concepts](/basic_concepts/host_pools.md): what pools are used for.
