---
title: "Network Configuration: Known Servers, Network Policy and ASN Roles"
description: "Tell ntopng which DNS, NTP, DHCP, SMTP and gateway servers are expected, set host policies and ASN roles for threat detection and network monitoring."
outline: [2, 3]
tab_param: page
tabs: ["assets_inventory|Known Hosts", "policy|Policies", "asn_config|ASN Configuration"]
---

# Network Configuration {#network-config}

This page tells ntopng what is normal on your network, so that it can raise an alert when something else happens. It has three tabs: the servers you expect (**Known Hosts**), the connection rules for hosts (**Policies**) and the roles and categories of Autonomous Systems (**ASN Configuration**). It answers "which hosts are allowed to act as a DNS server, a gateway or a restricted host?".

| | |
|---|---|
| **Menu** | Settings › Network Configuration |
| **URL** | `/lua/admin/network_configuration.lua` (tabs: `?page=assets_inventory`, `?page=policy`, `?page=asn_config`) |
| **Available since** | ntopng 6.4 (the three tabs as shown here since 7.0) |
| **License** | Community for the page; the **Policies** tab is a Pro feature (license level not verified) |
| **Requirements** | Administrator user; the entry is hidden on the infrastructure and light views |

::: info
The **Known Hosts** and **Policies** tabs only work when the matching checks are enabled. If they are not, a yellow banner on top of the tab lists them with switches: turn them on and press **Save changes**, and the lists become editable. The lists are grayed out until then.
:::

![Network Configuration](../../img/ui_guide/ui-network_config.png "Network Configuration: Known Hosts tab")

## What You See {#what-you-see}

Each tab shows a set of cards, one per list. A card has the list name, a short description, a counter badge with the number of entries (gray when the list is empty) and a text box with one entry per line. Entries can also be separated by commas.

Every list of the page is saved with the same bar: as soon as you change something, a bar **You have unsaved changes in this section** appears on top, with **Discard** and **Save changes**. Cards you modified are highlighted with an orange edge, and **Save changes** saves all of them at once.

## What You Can Do With It {#what-you-can-do}

- **Define the expected servers**: type the IP address of each DNS, NTP, DHCP, SMTP, ... server of your network in its card. E.g. add your resolver `192.168.1.53` to **DNS Servers**.
- **Restrict hosts**: in **Policies**, list hosts that must not reach the Internet freely (e.g. a database server).
- **Describe your ASNs**: in **ASN Configuration**, list your own ASNs and classify other ASNs as CDN, hosting, transit or ISP.
- **Back up or move policies**: export the policies to a JSON file and import them in another ntopng.

## Known Hosts Tab {#tab-assets-inventory}

Lists the servers that are expected to provide a service. A host that provides the service but is not in the list triggers an unexpected-server alert (checks Unexpected DNS, NTP, DHCP, SMTP, OT Server and Gateway).

| Card | Meaning |
|---|---|
| **DNS Servers**, **NTP Servers**, **DHCP Servers**, **SMTP Servers** | Hosts allowed to run that service. |
| **OT Servers** | PLCs, RTUs, outstations and other OT devices allowed to serve Modbus, S7Comm, PROFINET, IEC 60870-5-104 or DNP3. |
| **FTP Servers**, **SSH Servers**, **PowerShell Servers**, **HTTP(s) Servers** | Hosts that are known to run that service. |
| **Windows Domain Controllers** | Active Directory servers. |
| **Network Gateways** | Your routers and default gateways. |

Each entry is an IP address or an IPv4 range of the last number, e.g. `192.168.1.1` or `192.168.2.[25-30]` (all the hosts from `192.168.2.25` to `192.168.2.30`). Add `@VLAN` when the hosts are on a VLAN, e.g. `10.0.0.1@100` or `192.168.2.[25-30]@10`. A **Search** box on the page filters the cards by name, description or an entry (e.g. `192.168.0`): the matching entries are listed under the card.

### Edit a List {#edit-list}

Click the text box of a card and type or paste entries, one per line. The counter updates while you type.

![Invalid entry](../../img/ui_guide/ui-network_config-invalid-entry.png "A value that is not an IP address is refused")

An entry that is not valid, here `not-an-ip`, turns the box red and shows **Not valid** with the offending values. **Save changes** is disabled until you fix or remove them. On save, the lists are stored and a toast confirms **Changes applied**; if the server refuses, an error toast is shown and your text stays in the box. **Discard** goes back to the saved values.

## Policies Tab {#tab-policy}

Since 7.0. Network policies for the **Host Policy** check: an alert is triggered when

- a restricted host connects to a public IP address that is not whitelisted,
- a restricted host connects to a core host,
- a core host connects to any address that is not whitelisted.

Unidirectional TCP flows and TCP resets are ignored, as well as flows with whitelisted clients.

![Policies](../../img/ui_guide/ui-network_config-policy.png "Policies tab")

| Card | Meaning |
|---|---|
| **Restricted Hosts (e.g. Servers, VPN servers)** | Networks (CIDR) or hosts with outbound connection restrictions. |
| **Core Hosts (e.g. Routers, Switches)** | Networks (CIDR) or hosts with outbound connection restrictions, as core devices. |
| **Whitelisted Hosts** | Networks, hosts or MAC addresses that are always allowed. |
| **Dynamic IP Networks** | Networks (CIDR) whose hosts get dynamic addresses (DHCP pools, VPN, guest Wi-Fi): their hosts are not added to the [Assets Inventory](/ui_guide/if_stats/assets.md#dynamic-ip-networks). Not used by the Host Policy check. |

Entries are networks such as `192.168.1.0/24` or single hosts such as `10.0.0.1` (saved as `10.0.0.1/32`; IPv6 hosts as `/128`). Only the whitelist accepts MAC addresses. Editing and saving works as in the Known Hosts tab. When saving, ntopng refuses malformed networks and networks that overlap one already entered (in any list), and shows the reason in an error toast. A smaller network inside an existing one is accepted: its hosts follow the list of the smaller network.

### Import Policies {#import-policies}

The **Import Policies** button (top left) opens a dialog to load policies from a JSON file, e.g. one exported from another ntopng.

![Import Policies](../../img/ui_guide/ui-network_config-policy-import.png "Import Policies dialog")

Press **Choose File** and pick a `.json` file (the file must be small, up to 128 KB). **Import** stays disabled until a valid file is chosen. A wrong file shows an error in red and nothing is changed. On success the dialog closes and the cards show the imported policies, replacing the current ones. **Cancel** closes the dialog without importing.

### Export Policies {#export-policies}

The **Export Policies** button downloads the current policies as `network_policies.json`. It acts at once and does not change anything.

## ASN Configuration Tab {#tab-asn-config}

Since 7.0. An ASN (Autonomous System Number) identifies a network on the Internet, e.g. an ISP. Here you tell ntopng what each ASN means to you. Entries are ASN numbers, one per line, e.g. `2404`.

![ASN Configuration](../../img/ui_guide/ui-network_config-asn.png "ASN Configuration tab")

**ASN Roles**: the relationship of an ASN with your network.

| Card | Meaning |
|---|---|
| **My ASNs** | ASNs that belong to your organization. |
| **My Customers ASNs** | Customer ASNs connected to the Internet through your ASNs. |
| **Relevant Remote ASNs** | Remote ASNs that matter for your monitoring. |

**ASN Categories**: the kind of network of an ASN, independent of its role. An ASN can be in one category only: if you type the same number in two categories, the boxes turn red with **Also in another list of this group**, and you cannot save.

| Card | Meaning |
|---|---|
| **CDN (Content Delivery Network)** | Networks that serve content from servers close to the users. |
| **Hosting Providers** | Hosting and cloud providers. |
| **Transit Providers** | Providers that carry traffic between your network and the rest of the Internet. |
| **ISP (Internet Service Provider)** | Providers that connect users and companies to the Internet. |

![Editing an ASN list](../../img/ui_guide/ui-network_config-asn-edit.png "Typing 2404 in CDN: the card is highlighted and the save bar appears")

After saving **My ASNs**, a warning toast reminds you that this list does not set the local ASNs of ntopng, which are configured with the `-m` startup option.

## Actions {#actions}

| Button | What it does |
|---|---|
| **Save changes** | Saves all the modified lists of the tab. |
| **Discard** | Throws away the unsaved edits of the tab. |
| **Import Policies** | Opens the import dialog (Policies tab). |
| **Export Policies** | Downloads the policies as JSON (Policies tab). |
| **Search** | Filters the cards (shown on tabs with more than 6 lists: Known Hosts and ASN Configuration). |

::: warning
Saving replaces the stored list with what is in the box: entries you delete are lost. Import also replaces the current policies. Export first if you want a backup.
:::

## Related Pages {#related-pages}
- [Preferences](/ui_guide/admin/preferences.md): other runtime settings of ntopng.
- [Alert Exclusions](/ui_guide/admin/alert_exclusions.md): silence alerts raised by the checks fed by these lists.
