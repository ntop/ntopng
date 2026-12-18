---
title: "Behavioural Check Exclusions: Silence Alerts for Trusted Hosts, Domains and TLS Certificates"
description: "Exclude trusted hosts, networks, domains and TLS certificate issuers from alerts to cut false positives in network monitoring and threat detection."
outline: [2, 3]
tab_param: subdir
tabs: ["hosts|Hosts", "domain_names|Domain Names", "tls_certificate|TLS Cert Issuer"]
---

# Behavioural Check Exclusions {#alert-exclusions}

This page lists the exclusions you set to stop alerts you do not need, for trusted hosts, networks, domain names and TLS certificate issuers. An excluded alert is no longer generated for that target. It answers "why do I no longer get this alert, and how do I get it back?".

| | |
|---|---|
| **Menu** | Settings › Behavioural Check Exclusions |
| **URL** | `/lua/pro/admin/edit_alert_exclusions.lua` |
| **Available since** | ntopng 5.0 |
| **License** | Enterprise M |
| **Requirements** | Administrator user with the checks permission; not shown in the infrastructure view or the light view, nor on the system interface |

::: info
The page needs an Enterprise M or higher license. Only administrators who may edit checks can open it.
:::

![Behavioural Check Exclusions](../../img/ui_guide/ui-alert_exclusions.png "Behavioural Check Exclusions")

## What You See {#what-you-see}

Three tabs choose the kind of exclusion: **Hosts**, **Domain Names** and **TLS Cert Issuer**. Under the tabs a short explanation, the **Add Exclusion** button and the **⋮** menu. Below them the table of the current exclusions.

The table has the usual controls: rows per page, column chooser, refresh, and a **Search** box that filters the rows. Click a column title to sort. When a tab has no exclusions, the table says so.

## What You Can Do With It {#what-you-can-do}
- Stop a noisy alert for one trusted server: add a host exclusion with its IP address, e.g. a backup server that scans the network.
- Stop an alert for a whole subnet: add a network exclusion, e.g. `172.16.0.0/24`.
- Ignore alerts of a known service: add its domain name or the issuer of its TLS certificate.
- Get the alerts back: delete the exclusion. New alerts are generated again from that moment.
- Find an exclusion: type part of the address, alert type or comment in **Search**.

## Hosts Tab {#tab-hosts}

Exclusions for an IP address or a network.

Alert Type
: The alert that is not generated. For an exclusion of all alerts of a host, the type shows the host-wide entry.

Family
: **Host** (alerts about a host) or **Flow** (alerts about a connection).

Category
: Icon of the alert category, for flow alerts.

Excluded Host
: The IP address or network, with the VLAN when set.

Excluded Host Name
: The name of the host, when known.

Comment
: The free text you wrote when you added the exclusion.

## Domain Names Tab {#tab-domain-names}

![Domain Names tab](../../img/ui_guide/ui-alert_exclusions-domain-names.png "Domain Names tab")

Lists the excluded domain names (**Excluded Domain Name**) with their **Comment**. Alerts about these domains are not generated.

## TLS Cert Issuer Tab {#tab-tls-certificate}

![TLS Cert Issuer tab](../../img/ui_guide/ui-alert_exclusions-tls-certificate.png "TLS Cert Issuer tab")

Lists the excluded TLS certificate issuers (**TLS Cert Issuer**) with their **Comment**. Alerts about certificates from these issuers are not generated. An empty tab shows a hint on how to add the first one.

## Actions {#actions}

Actions apply to the tab you are on: the type of the exclusion follows the active tab.

### Add Exclusion {#add-exclusion}

**Add Exclusion** opens the **Add Check Exclusion** dialog. Its fields depend on the tab. The **Add** button stays disabled until the required fields are valid; an invalid value turns the field border red.

Hosts tab:

![Add a host exclusion](../../img/ui_guide/ui-alert_exclusions-add-host.png "Add a host exclusion")

| Field | Meaning | Example |
|---|---|---|
| Exclude type | **IP Address** for one host, **Network** for a subnet | IP Address |
| Host Alerts | The host alert to exclude: **None**, **All Alerts** or one alert type | All Alerts |
| Flow Alerts | The flow alert to exclude: **None**, **All Alerts** or one alert type | None |
| IP Address | The host (IPv4 or IPv6) | `192.168.1.50` |
| VLAN | VLAN of the host; 0 means no VLAN | 0 |
| Comment | Why the exclusion exists (up to 450 characters) | Backup server, scans allowed |

At least one of **Host Alerts** and **Flow Alerts** must be set. With **Network**, the IP field becomes a network address plus a prefix length:

![Add a network exclusion](../../img/ui_guide/ui-alert_exclusions-add-network.png "Add a network exclusion")

| Field | Meaning | Example |
|---|---|---|
| Network | Network address and prefix length (1 to 127) | `172.16.0.0` / `24` |

Domain Names tab:

![Add a domain exclusion](../../img/ui_guide/ui-alert_exclusions-add-domain.png "Add a domain exclusion")

| Field | Meaning | Example |
|---|---|---|
| Domain | The domain name to exclude | `www.example.com` |
| Comment | Why the exclusion exists | Internal portal |

TLS Cert Issuer tab:

![Add a TLS certificate exclusion](../../img/ui_guide/ui-alert_exclusions-add-certificate.png "Add a TLS certificate exclusion")

| Field | Meaning | Example |
|---|---|---|
| TLS Cert Issuer | The issuer of the certificate, as `key=value` pairs | `CN=Example CA, O=Example, C=US` |
| Comment | Why the exclusion exists | Internal CA |

On **Add** the dialog closes, a toast says **Exclusion added** and the row appears in the table.

### Row Actions Menu {#row-actions}

The button in the **Action** column of each row opens a menu with **Edit** and **Delete**.

![Row actions menu](../../img/ui_guide/ui-alert_exclusions-row-menu.png "Row actions menu")

### Edit {#edit}

Opens the same dialog filled with the values of the row.

![Edit an exclusion](../../img/ui_guide/ui-alert_exclusions-edit.png "Edit an exclusion")

Change the fields and press **Add**: the old exclusion is replaced by the new one.

::: warning
The title of this dialog reads **Add Check Exclusion** and its button **Add**, even when you edit.
:::

### Delete {#delete}

Asks for confirmation (**Delete** or **Cancel**) and warns that new alerts will be triggered again.

![Delete one exclusion](../../img/ui_guide/ui-alert_exclusions-delete.png "Delete one exclusion")

On confirm a toast says **Exclusion deleted**.

### Delete Check Exclusions {#delete-all}

The **⋮** menu has one item, **Delete Check Exclusions**.

![The menu](../../img/ui_guide/ui-alert_exclusions-menu.png "The menu")

It asks for confirmation:

![Delete all exclusions](../../img/ui_guide/ui-alert_exclusions-delete-all.png "Delete all exclusions")

::: warning
It deletes all the exclusions of the active tab at once, and the alerts are generated again. It cannot be undone.
:::

## Exclude nDPI Risks for Domains or Networks {#ndpi-risk-exceptions}

Flow risks found by nDPI (e.g. a self-signed certificate on an internal server) can also be excluded
for hosts, networks and domains by nDPI itself, before any alert is raised. Write the exceptions in an
nDPI protocol file (see the [nDPI example](https://github.com/ntop/nDPI/blob/dev/example/protos.txt)
and the [how-to](https://www.ntop.org/ndpi/howto-define-ndpi-risk-exceptions-for-networks-and-domains/))
and start ntopng with `--ndpi-protocols|-p <file>` (a file or a URL).

## Related Pages {#related-pages}
- [Alerts](/ui_guide/alerts/alerts_list.md): the alerts you can exclude.
- [Preferences](/ui_guide/admin/preferences.md): other settings of the alert engine.
