---
title: "Access Control List: Allowed Communications Between Hosts for Network Monitoring"
description: "Define which host-to-host communications are allowed and raise ACL Violation alerts for the rest: network detection and response (NDR) and intrusion detection."
outline: [2, 3]
tab_param: page
tabs: ["overview|Overview", "scope_filters|Scope Filters"]
---

# Access Control List {#access-control-list}

The Access Control List (ACL) is a whitelist of the communications you expect on your network: protocol, client, server and port or application. Traffic that does not match any rule raises an **ACL Violation** alert. It answers "is any host talking to someone it should not?".

| | |
|---|---|
| **Menu** | Settings › Access Control List |
| **URL** | `/lua/pro/admin/access_control_list.lua` |
| **Available since** | ntopng 6.4 |
| **License** | Enterprise L |
| **Requirements** | Administrator user. The entry is hidden in infrastructure view, lightview and ASN mode. |

::: info
Rules never block traffic: they only decide which flows (connections between two hosts) raise an alert. Alerts are generated only when at least one of the two checks **ACL Violation (ARP)** and **ACL Violation (ICMP/TCP/UDP)** is enabled. When both are off, a yellow banner appears at the top of both tabs with a switch for each check, and the rest of the page is grayed out and cannot be used until you enable one and save.
:::

![Access Control List](../../img/ui_guide/ui-access_control_list.png "Access Control List with the checks disabled")

## What You See {#what-you-see}

The page has two tabs, **Overview** (the rules) and **Scope Filters**. Under the **Overview** tab:

- The check banner, only when both ACL checks are disabled.
- A short description, the **Add Rule** button and the **⋮** menu (**More Actions**).
- Five filters (**Proto**, **L7 Proto**, **Client**, **Server**, **Port**), each listing only the values present in the rules, and a **Reset** button.
- The table of rules. When there are none it shows "No access control rules. Add one to allow or deny traffic between hosts".
- Notes that remind you that rules do not block traffic.

| Column | Meaning |
|---|---|
| **Actions** | Edit (pencil) and delete (trash) buttons of the rule. |
| **Proto** | Protocol: ICMP, TCP, UDP, ARP... |
| **L7 Proto** | Application protocol (e.g. TLS), for TCP and UDP rules made with an application. |
| **Client** | Client IP address or network. For ARP, the client MAC address. |
| **Server** | Server IP address or network. For ARP it is always `FF:FF:FF:FF:FF:FF`. |
| **Port** | Server port, port range or `All`, for TCP and UDP rules made with a port. |
| **Creation Date** | When the rule was added. |
| **Notes** | Your free text: why the rule exists. |

All columns can be sorted by clicking the header. Above the table, from right to left: **Visible Columns** (eye icon, one switch per column), **Refresh**, **Reset Columns Size** and the page size menu.

## What You Can Do With It {#what-you-can-do}

- Whitelist expected traffic: add a rule per client, server and service. E.g. TCP from your workstation network to the intranet web server on port 443.
- Find a rule: use the filters. E.g. set **Server** to one host to see everything allowed towards it.
- Limit the ACL to part of the network: use the [Scope Filters](#tab-scope-filters).
- Back up the rules: **⋮** › **Export Rules**.
- Understand an alert: when a flow matches no rule, ntopng raises an **ACL Violation** alert whose description says which protocol, client, server and port were not allowed.

## Actions {#actions}

### Add Rule {#add-rule}

![Add Rule dialog](../../img/ui_guide/ui-access_control_list-add-rule.png "Add Rule dialog")

**Add Rule** opens a dialog with one row per rule. The **+** button under the rows adds another row, so you can create several rules at once; the trash button removes a row. Fill the fields:

| Field | Meaning | Example |
|---|---|---|
| Protocol (list) | ICMP, TCP, UDP, ARP or another protocol. The other fields change with it. | `TCP` |
| **Client IP** | Client host or network. Mandatory. | `192.168.1.10` |
| **Server IP** | Server host or network. Mandatory. | `10.0.0.5` |
| **Port** | TCP and UDP only: the server port, a range (`100-200`) or `*` / `All` for every port. | `443` |
| **Port** / **Application** switch | TCP and UDP only: choose a port or an application protocol. A rule has one of the two. | **Port** |
| **Notes** | Optional text to remember why the rule was added. | `HTTPS to the intranet web server` |

![Add Rule filled](../../img/ui_guide/ui-access_control_list-add-rule-filled.png "A TCP rule filled with example values")

With **Application**, the port field becomes a list of application protocols (e.g. TLS).

![Add Rule with an application](../../img/ui_guide/ui-access_control_list-add-rule-application.png "Rule on an application protocol")

With **ARP** only the **Client MAC** field remains: the server is set automatically to the broadcast address.

![Add Rule ARP](../../img/ui_guide/ui-access_control_list-add-rule-arp.png "ARP rule")

The **Advanced Settings** switch replaces the rows with a text box, one rule per line, as `PROTOCOL;CLIENT;SERVER;L7_PROTO|PORT` (e.g. `TCP;192.168.1.10;10.0.0.5;443`). Use either the application or the port, not both.

![Add Rule advanced](../../img/ui_guide/ui-access_control_list-add-rule-advanced.png "Advanced Settings, one rule per line")

On **Add** the rules are checked: a wrong address, protocol or port, a missing client or server, a TCP/UDP rule without port or application, or a rule that already exists is refused with an error. When accepted, the rules appear in the table and take effect for new flows. **Cancel** closes the dialog without saving.

### Page Menu (⋮) {#page-menu}

![More Actions menu](../../img/ui_guide/ui-access_control_list-menu.png "More Actions menu")

- **Export Rules**: downloads the rules (respecting the current filters) as a file.
- **Delete All Rules**: opens a confirmation dialog.

### Delete All Rules {#delete-all-rules}

![Delete All Rules](../../img/ui_guide/ui-access_control_list-delete-all.png "Delete All Rules confirmation")

Asks "Are you sure you want to delete all the rules configured?". **Delete** removes every rule at once; **Cancel** keeps them.

::: warning
With no rules left every flow can violate the ACL. Export the rules first if you may need them again.
:::

### Edit a Rule {#edit-rule}

The pencil button in the **Actions** column opens the **Edit Rule** dialog, with the same fields as **Add Rule** for a single rule, filled with the current values (no Advanced Settings and no **+**). **Edit** saves the change, **Cancel** discards it. The table needs at least one rule for this button to exist, so it is not shown in the screenshots.

### Delete a Rule {#delete-rule}

The trash button of a row opens **Delete Rule**: "Are you sure you want to delete the selected rule". **Delete** removes only that rule.

### Filters {#filters}

Pick a value in **Proto**, **L7 Proto**, **Client**, **Server** or **Port** to show only the matching rules; filters combine. **Reset** clears all of them.

## Scope Filters Tab {#tab-scope-filters}

![Scope Filters](../../img/ui_guide/ui-access_control_list-scope-filters.png "Scope Filters with two example entries")

The list of hosts and networks the rules apply to. Write one IP address or network in CIDR format per line (commas also work), e.g. `192.168.1.0/24`. The counter at the top right shows how many entries there are; invalid entries are underlined in red and **Save Settings** stays disabled until all are valid.

- Empty list: the rules apply to all flows.
- With entries: the rules apply only to flows of those hosts and networks.
- The list is global: every interface uses the same one.

**Save Settings** stores the list; it is enabled once you change the text.

## Related Pages {#related-pages}
- [Preferences](/ui_guide/admin/preferences.md): general settings of ntopng.
- [Alerts](/basic_concepts/alerts.md): where the ACL Violation alerts are shown.
