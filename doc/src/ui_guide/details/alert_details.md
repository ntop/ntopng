---
title: "Alert Details: Flow Alert, Risk Score, Remediation and MITRE ATT&CK"
description: "Details of one network alert: flow peers, protocol, traffic, score, detected issues, remediation and MITRE ATT&CK mapping, for threat detection and NDR."
outline: [2, 3]
---

# Alert Details {#alert-details}

The full record of one alert: who was involved, what happened, how risky it is and what to do about it. It answers "why was this alert raised and how do I fix it?".

| | |
|---|---|
| **Menu** | Alerts › Explorer, then the **Details** action of an alert row (flow and AS alerts) |
| **URL** | `/lua/alert_details.lua?page=flow&row_id=<alert id>&tstamp=<alert time>` |
| **Available since** | ntopng 5.2 |
| **License** | Community |
| **Requirements** | A user allowed to see alerts. The page opens only for **Flow** and **AS** alerts |

::: info
The page needs the alert row, so it is always reached from the [Alerts Explorer](/ui_guide/alerts/alerts_list.md). A link without the alert identifier, or for another alert type, goes back to the Explorer. Other alert types (host, interface, network...) have their own link in the Explorer instead: the host, interface or entity page.
:::

![Alert Details](../../img/ui_guide/ui-alert_details.png "Alert Details of a flow alert (addresses blurred)")

## What You See {#what-you-see}

The title bar shows the way back: **Alerts Explorer / Alert**, with an arrow on the right to return to the previous page. Below, one table with a row per fact. Names and addresses are links to their own pages; a click on a value (e.g. the protocol) opens the Explorer filtered on it.

### Flow alert {#flow-alert}

| Row | Meaning |
|---|---|
| **Alert** | The alert name, e.g. "Unexpected DNS server", with the alert text. The **Ask Google AI** link opens a Google search with the alert data (an external site: it sends the alert text to Google). |
| **Flow Peers** | Client and server of the flow (connection) with host name, address and port. The copy buttons copy the address. If flows are stored in ClickHouse, a magnifier icon opens the historical details of the flow. |
| **Protocol / Application** | Transport and application protocol, e.g. `UDP:DNS`. |
| **Date / Time** | When the alert was raised. |
| **Traffic Information** | Packets and bytes of the flow, then the split Client to Server and Server to Client, and a bar with the share of each peer. |
| **Total Flow Score** | Risk level (score) of the whole flow: the sum of the scores of all its issues. |
| **Detected Issues** | One line per problem found on the flow, see below. |
| **L7 Error Code** | Only when the application protocol returned an error (e.g. a DNS or HTTP error code). |
| **Flow Related Info** | Only when the protocol gave more data: e.g. DNS query, HTTP URL, TLS server name. |

**Detected Issues** is a table:

: **Description**
  The issue name, with a badge showing the source (e.g. **ntopng**).

: **Score**
  Risk level of that issue, in red or orange when high.

: **Info / Remediation**
  Details of the problem, and a remediation icon that opens the guide on how to fix it (on ntop.org).

: **Mitre Att&ck**
  The technique of the MITRE ATT&CK knowledge base the issue maps to (e.g. `T1071.004`) and its tactic (e.g. Command and Control). The id links to attack.mitre.org.

A flow can have several issues: the alert shows the main one, the table lists all of them.

### AS alert {#as-alert}

For an alert on an Autonomous System (AS, a network with its own routing policy) the table is shorter: **AS** (name, linking to the AS page), **Date / Time**, **Alert** and **Alert Description** (the full message).

## What You Can Do With It {#what-you-can-do}

- **Understand an alert**: read **Detected Issues** and the **Info / Remediation** text.
- **Fix it**: click the remediation icon to open the guide for that risk.
- **Rate the risk**: compare **Total Flow Score** with the score of each issue.
- **Map it to an attack**: the MITRE ATT&CK id tells which attack technique the traffic matches, useful for threat detection reports.
- **Investigate the hosts**: click a peer to open its host page, or the magnifier icon for the stored flow.

## Actions {#actions}

The page is read only, there are no buttons that change data.

| Action | What it does |
|---|---|
| Alerts Explorer link / back arrow | Returns to the [Alerts Explorer](/ui_guide/alerts/alerts_list.md) on the same alert type. |
| Ask Google AI | Opens an external Google search with the alert data. Not opened in the screenshots. |
| Copy button | Copies the host address to the clipboard. |
| Magnifier icon | Opens the [Historical Flow Details](/ui_guide/details/db_flow_details.md) in a new tab. Shown only with flows dump to ClickHouse enabled (`-F clickhouse`). |
| Remediation icon | Opens the remediation guide of the risk on ntop.org, in a new tab. |
| MITRE id | Opens the technique on attack.mitre.org, in a new tab. |

::: tip
In the Alerts Explorer, a **flow** alert can also open this table in a side card, without leaving the list (when the flow details side card is enabled in the Preferences); otherwise it opens this page in a new tab.
:::

## Related Pages {#related-pages}
- [Alerts Explorer](/ui_guide/alerts/alerts_list.md): the alerts list, with every filter.
- [Alerts Analysis](/ui_guide/alerts/alerts_analysis.md): alerts grouped by score and type.
