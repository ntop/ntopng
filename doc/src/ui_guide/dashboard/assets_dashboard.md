---
title: "Assets Inventory Dashboard: Network Asset Inventory and Asset Discovery Overview"
description: "Overview of every device ntopng discovered on the network: servers by service, operating systems, manufacturers and non post-quantum (PQC) hosts."
outline: [2, 3]
---

# Assets Inventory {#assets-dashboard}

A summary of the asset inventory: the devices (assets) ntopng discovered by watching the traffic,
grouped by role, operating system, device type and manufacturer. It answers "what is on my
network?" without active scanning.

| | |
|---|---|
| **Menu** | Dashboard › Assets Inventory |
| **URL** | `/lua/pro/assets_dashboard.lua` |
| **Available since** | ntopng 6.4 |
| **License** | Enterprise L and up |
| **Requirements** | Flows dump to ClickHouse enabled (`-F clickhouse`), Assets Inventory enabled, a single network interface selected |

::: info
Enable the inventory in **Settings › Preferences › Behaviour Analysis › Enable Assets Inventory**.
The page is not available on Windows, in ASN mode or when a view of several interfaces is selected.
:::

![Assets Inventory](../../img/ui_guide/ui-assets_dashboard.png "Assets Inventory dashboard")

## What You See {#what-you-see}

- **Total Assets**: all the devices discovered on the selected interface.
- **Counters by role**: up to ten counters, the largest first, one per built-in asset tag. E.g.
  **Linux**, **HTTP(S) Server**, **DNS Server**, **SSH Server**, **Network Gateway**,
  **Windows Domain Controller**, OT/ICS servers such as **Modbus**, **S7comm** and **PROFINET**.
  A grey counter means zero assets with that tag.
- **Non-PQC Compliant**: hosts using cryptography that is not post-quantum safe (PQC), to plan
  their upgrade.
- **Assets By Manufacturer**: share of devices per vendor, found from the MAC address
  (**unknown** when the vendor cannot be found).
- **Assets By Device Type**: devices per type (Networking, Computer, Unknown...).
- **Assets By OS**: devices per operating system (Linux, Windows, macOS/iOS/iPadOS...).

All the charts cover every asset seen so far (**All Seen**), not only the active ones.

## What You Can Do With It {#what-you-can-do}

- **Check your inventory**: compare **Total Assets** with the devices you expect. More devices
  may mean unknown or unauthorized hosts (shadow IT).
- **Find servers**: click a counter, e.g. **SSH Server**, to open the assets list with only those
  devices.
- **Find unexpected services**: a host in **DHCP Server** or **Network Gateway** that is not your
  router may be a misconfiguration or a rogue device.
- **Plan PQC migration**: click **Non-PQC Compliant** to list the hosts to upgrade.

## Actions {#actions}

The page has no toolbar, no tabs and no time selector: it always shows the current inventory.
The only actions are the clicks below.

### Open an Asset Counter {#open-counter}

Click **Total Assets** or any counter (e.g. **SSH Server**) to open [Assets](/ui_guide/if_stats/assets.md)
with the **Tag** filter already set to that role. Use the **x** in the filter or **Clear filters**
to go back to the full list. Counters at zero are grey but can be clicked too.

![Assets filtered by SSH Server](../../img/ui_guide/ui-assets_dashboard-counter.png "Assets list opened from the SSH Server counter")

### Charts {#charts}

Hover a slice or a bar to see the exact number of devices. The charts are read-only: they do
not open other pages and have no export or edit button.

## Related Pages {#related-pages}

- [Assets](/ui_guide/if_stats/assets.md): the full list of assets, with filters and details.
- [Tags](/basic_concepts/tags.md): the tags used to group assets.
- [Wazuh Assets Collection](/third_party_integrations/wazuh.md#wazuh-assets-collection): enrich assets with data from the Wazuh SIEM/XDR.
