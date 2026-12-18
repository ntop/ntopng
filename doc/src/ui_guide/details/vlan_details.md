---
title: "VLAN Details: Traffic Charts and Alias of One VLAN"
description: "Network monitoring of one VLAN: historical traffic charts, a link to its hosts and, for administrators, a settings tab to give the VLAN a readable name."
outline: [2, 3]
tab_param: page
tabs: ["historical|Historical Data", "config|Settings"]
---

# VLAN Details {#vlan-details}

Everything ntopng keeps about one VLAN (a virtual LAN, a network tagged with a numeric ID on the same cable). It answers "how did the traffic of this VLAN change over time, and which hosts are in it?". It is useful for bandwidth monitoring per VLAN.

| | |
|---|---|
| **Menu** | Network › VLANs, then the timeseries or settings button of a row (see [VLANs](/ui_guide/if_stats/vlans.md)) |
| **URL** | `/lua/vlan_details.lua?vlan=<VLAN ID>` |
| **Available since** | ntopng 2.4 |
| **License** | Community |
| **Requirements** | A VLAN ID in the address (`0` is the untagged traffic); an interface that has seen VLAN-tagged traffic. The **Settings** tab is for administrators only. |

::: info
The **Historical Data** tab needs the VLAN timeseries enabled in **Settings › Preferences › Timeseries**: otherwise it is greyed out and the tooltip says "VLAN timeseries are disabled". Without a valid VLAN ID in the address the page goes back to the [VLANs](/ui_guide/if_stats/vlans.md) list.
:::

::: warning
Screenshots pending: the test instance has not seen any VLAN-tagged traffic, so the page only shows **Feature Not Available: No VLANs observed on this interface**. This page was written from the product code.
:::

## What You See {#what-you-see}

The title shows the way back (**VLANs**, then **VLAN** followed by the ID, or **Untagged** for ID 0). Below it, the **Historical Data** tab, the **Settings** tab (administrators) and, on the right, a **Hosts** link. The page opens on **Historical Data**.

## What You Can Do With It {#what-you-can-do}

- **See how the traffic of a VLAN evolved**: open **Historical Data** and change the time range.
- **See which devices are in the VLAN**: click **Hosts**.
- **Give the VLAN a readable name**: open **Settings** and set an alias, e.g. `Guests`.

## Actions {#actions}

### Hosts {#hosts-link}
The **Hosts** link next to the tabs opens [Hosts](/ui_guide/if_stats/hosts.md) filtered by this VLAN. It changes nothing.

## Historical Data Tab {#tab-historical}

The charts of the traffic of the VLAN over time, with the usual time range selector and the choice of the timeseries to show. It needs the VLAN timeseries enabled (see above).

## Settings Tab {#tab-settings}

Administrators only. It has one field.

| Field | Meaning | Example |
|---|---|---|
| **VLAN Alias** | Name shown next to the VLAN ID in the [VLANs](/ui_guide/if_stats/vlans.md) list. Leave it empty to remove the alias. The ID is shown as placeholder. | `Guests` |

Press **Save** to store the alias: a toast says "VLAN alias saved", or "The VLAN alias could not be saved" on error. **Discard** restores the stored value. The tab is disabled for the untagged traffic (ID 0): "Untagged traffic has no VLAN settings".

## Related Pages {#related-pages}
- [VLANs](/ui_guide/if_stats/vlans.md): the list of VLANs seen on the interface.
- [Hosts](/ui_guide/if_stats/hosts.md): the hosts of a VLAN.
