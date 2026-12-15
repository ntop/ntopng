---
title: "Tags: Label Hosts by Application and Risk for Asset Inventory"
description: "Manage the tags that label hosts by role (DNS server, gateway...), applications and flow risks, for asset inventory and network monitoring."
outline: [2, 3]
---

# Tags {#tags}

Tags are labels that ntopng puts on hosts, such as **DNS Server** or **Network Gateway**, according to the applications they serve and the flow risks they show. This page lists all tags and lets you change their color, description and rules. It answers "which labels exist, and what makes a host get one?". How tags work (built-in and OS tags, automatic tagging, TTL) is explained in [Tags](/basic_concepts/tags.md).

| | |
|---|---|
| **Menu** | Settings › Tags |
| **URL** | `/lua/tags.lua` |
| **Available since** | ntopng 7.0 (**Set TTL** and the **TTL** column since 7.2) |
| **License** | Community; Applications, Flow Risks and TTL need Enterprise L |
| **Requirements** | Administrator user |

::: info
The **Applications**, **Flow Risks** and **TTL** columns, the matching dialog fields and the **Set TTL** button appear only with an Enterprise L or higher license. Without it you can change only the color and description of a tag.
:::

![Tags](../../img/ui_guide/ui-tags.png "Tags")

## What You See {#what-you-see}

A table with one row per tag, 10 rows per page (change it with the page size menu). Reserved system tags (DNS Server, NTP Server, DHCP Server, SMTP Server, Network Gateway...) come first, followed by the user-defined tags, e.g. `Customizable_Tag_60`.

| Column | Meaning |
|---|---|
| **Actions** | Row menu: **Edit Tag** and **Hosts**. |
| **Tag** | The tag, drawn as a badge in its color. Click the header to sort. |
| **Tag Description** | Free text that explains the tag. |
| **Applications** | Applications (e.g. DNS, SSH) that give the tag to a host. The first 5 are shown, then a `+N` badge. |
| **Flow Risks** | Flow risks (security problems found in a connection) that give the tag. Same `+N` badge. |
| **TTL** | Days after which the tag expires on a host if not refreshed. Empty means it never expires. Click the header to sort. |

## What You Can Do With It {#what-you-can-do}

- **Find a tag**: type in the **Search** box. E.g. `SSH` leaves only **SSH Server**.
- **Find the hosts with a tag**: row menu, **Hosts**.
- **Change a tag**: row menu, **Edit Tag**.
- **Make tags expire**: set a TTL on one tag or on many at once (Enterprise L).

## Table Toolbar {#toolbar}

Above the table, from left to right: the page size menu (10 rows by default), **Reset Columns Size** (restores the column widths), **Refresh** (reloads the list), **Visible Columns** (eye icon) and the **Search** box.

![Visible Columns menu](../../img/ui_guide/ui-tags-columns-menu.png "Visible Columns menu")

**Visible Columns** shows one switch per column: switch a column off to hide it. This only changes your view.

![Search](../../img/ui_guide/ui-tags-search.png "Search for SSH")

## Actions {#actions}

### Row Actions Menu {#row-actions}

The **Actions** button of a row opens a menu with two items.

![Row Actions menu](../../img/ui_guide/ui-tags-row-actions.png "Row Actions menu")

### Hosts {#hosts}

Leaves the page and opens the [Hosts](/ui_guide/if_stats/hosts.md) page filtered by this tag, e.g. all DNS servers of the network. Nothing is changed.

### Edit Tag {#edit-tag}

Opens the **Edit Tag** dialog of the row.

![Edit Tag of a reserved tag](../../img/ui_guide/ui-tags-edit.png "Edit Tag of a reserved system tag")

For a reserved system tag the name and the description cannot be changed (a tooltip says "Reserved System Tag"), and there is no **Reset** button. The Applications field is disabled: ntopng decides which applications give them. With Enterprise L you can still change the color, the flow risks and the TTL.

![Edit Tag of a user-defined tag](../../img/ui_guide/ui-tags-edit-custom-fields.png "Edit Tag of a user-defined tag, filled with an example")

| Field | Meaning | Example |
|---|---|---|
| **Tag** | Name of the tag. At least 2 characters; letters, digits, `_` and `-` only, no spaces. The new name applies wherever the tag is used. | `Backup_Server` |
| **Tag Color** | Color of the badge. | black |
| **Tag Description** | Free text. | `Nightly backup servers` |
| **Applications** | Applications that give the tag to a host (user-defined tags only, Enterprise L). Choose many from the list. | `SSH` |
| **Flow Risks** | Flow risks that give the tag (any tag, Enterprise L). | `Known Proto on Non Std Port` |
| **TTL** | Switch on, then the days (1 to 365) after which the tag expires on a host if not refreshed. Off means never. Enterprise L. | `30` days |

**Save** is enabled only when the name and the TTL are valid. On save the table is refreshed and a toast confirms the change. **Cancel** or the X closes the dialog without changes.

### Reset (in Edit Tag) {#reset-tag}

Shown only for user-defined tags. Asks for confirmation ("Are you sure to reset the selected tag? This action cannot be undone."). The **Reset** button of the confirmation resets the tag to its default, so the name can be used again.

![Reset Tag confirmation](../../img/ui_guide/ui-tags-reset.png "Reset Tag confirmation")

::: warning
Reset cannot be undone: the name, color, description, applications, risks and TTL of the tag are lost.
:::

### Set TTL {#set-ttl}

Button above the table, shown with Enterprise L only. Sets the expiry of many tags in one step.

![Set TTL](../../img/ui_guide/ui-tags-ttl.png "Set TTL for all tags")

| Field | Meaning | Example |
|---|---|---|
| **TTL** | Days, from 1 to 365. | `30` |
| **All Tags** | On: applies to every tag. | on |
| **Tags** | Shown when **All Tags** is off: choose the tags to change. | `SSH Server` |

![Set TTL with a tag selection](../../img/ui_guide/ui-tags-ttl-tags.png "Set TTL on selected tags")

**Apply** is enabled when the TTL is valid and at least one tag is chosen. It overwrites the TTL of those tags and refreshes the table. **Cancel** closes the dialog.

## Related Pages {#related-pages}
- [Hosts](/ui_guide/if_stats/hosts.md): the hosts that carry each tag, also filterable by **Tags**.
