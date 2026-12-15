---
title: "Traffic Profiles: Measure Traffic Matching a Filter"
description: "Create traffic profiles with nBPF filters to get dedicated counters and timeseries for the traffic you care about, for bandwidth monitoring and network traffic analysis."
outline: [2, 3]
---

# Traffic Profiles {#profiles}

A traffic profile is a name plus a filter. ntopng checks every flow (connection between two hosts) against the filters and counts the matching traffic in the profile, with its own counters and charts. It answers "how much traffic does this application, host or network generate?".

| | |
|---|---|
| **Menu** | Settings › Traffic Profiles |
| **URL** | `/lua/pro/admin/edit_profiles.lua` |
| **Available since** | ntopng 3.0 |
| **License** | Pro (the number of profiles is limited unless you have Enterprise) |
| **Requirements** | Administrator user |

::: info
The page is hidden in the infrastructure view and in the light view. Non-administrator users do not get this page: they see the profiles in the **Traffic Profiles** tab of the interface page.
:::

![Traffic Profiles](../../img/ui_guide/ui-profiles.png "Traffic Profiles, still empty")

## What You See {#what-you-see}

A table with one row per profile. When there are no profiles it says "No traffic profiles. Add one to measure the traffic matching a filter".

| Column | Meaning |
|---|---|
| **Actions** | Three buttons: **Edit**, **Timeseries** (charts of the profile) and **Delete**. |
| **Profile Name** | Name of the profile. Click the header to sort. |
| **Traffic Filter (nBPF Format)** | The filter that selects the traffic of the profile. |

Above the table: the page size menu, **Reset Columns Size**, **Refresh**, **Visible Columns** and the **Search** box.

![Visible Columns menu](../../img/ui_guide/ui-profiles-columns-menu.png "Visible Columns menu")

**Visible Columns** shows one switch per column: switch a column off to hide it. This only changes your view.

## What You Can Do With It {#what-you-can-do}
- **Measure one application or host**: add a profile, e.g. `l7proto Facebook` or `host 192.168.1.2`.
- **See its trend**: row button **Timeseries**.
- **Find a profile**: type in **Search**.

## Actions {#actions}

### Add Profile {#add-profile}

The **Add Profile** button opens the **Add Traffic Profile** dialog.

![Add Traffic Profile](../../img/ui_guide/ui-profiles-add-profile.png "Add Traffic Profile, filled with an example")

| Field | Meaning | Example |
|---|---|---|
| **Profile Name** | Name of the profile, at least 2 characters, no spaces. Must be unique. | `web_traffic` |
| **Traffic Filter (nBPF Format)** | Filter in nBPF format (like BPF, plus `l7proto`). It is checked while you type: an invalid filter shows "Invalid BPF filter" and **Add** stays disabled. | `tcp and port 80` |

The dialog lists examples: simple ones (HTTP `tcp and port 80`, a host, `l7proto Facebook`) and advanced ones (traffic between two hosts, from one host to another, to a network, a host on HTTP/HTTPS, a source MAC address).

::: info
Each flow gets at most one profile: if several profiles match, only the first one is used. Put the most specific profiles first.
:::

On **Add**, the profile appears in the table and starts counting new flows. If the server refuses it (e.g. the name is already used, or the profile limit of your license is reached), an error message is shown and the dialog stays open. **Cancel** closes it without saving.

### Edit {#edit}

The **Edit** button of a row (pencil) opens **Edit Traffic Profile** with the same two fields, already filled. **Save** changes the name and the filter in one step; if the new filter is invalid nothing changes and the profile keeps its timeseries.

### Timeseries {#timeseries}

Opens the [profile details page](/ui_guide/details/profile_details.md), with the traffic charts of that profile. It is disabled when timeseries are off in the preferences.

### Delete {#delete}

Asks "Do you really want to delete the profile ..." and removes it on **Delete**.

::: warning
Deleting a profile also removes its timeseries.
:::

## Profiles in Flows and History {#profiles-in-flows}

Every flow matching a profile shows its name as a badge in the **Info** column of the live flows (also in the
Host Flows tab of a host). Profile traffic is sampled every minute into timeseries
([Traffic Profile Details](/ui_guide/details/profile_details.md)); with the flows dump (`-F`) the profile is
also stored with each flow.

::: warning
Overlapping profiles are not handled: a flow matching more than one profile is assigned to one of them only,
in a non-predictable way.
:::

## Related Pages {#related-pages}
- [Traffic Profile Details](/ui_guide/details/profile_details.md): the charts of one profile.
- [Traffic Profiles](/ui_guide/admin/profiles.md): the general description of profiles.
