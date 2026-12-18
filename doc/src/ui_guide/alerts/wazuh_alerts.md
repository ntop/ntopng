---
title: "Wazuh Alerts: Correlate SIEM/XDR Endpoint Alerts with Network Traffic"
description: "Collect Wazuh SIEM/XDR endpoint alerts in ntopng, explore them next to network flows, and choose which ones are notified with rules and exceptions."
outline: [2, 3]
tab_param: tab
tabs: ["alerts|Alerts", "rules|Rules", "exceptions|Rules Exceptions"]
---

# Wazuh Alerts {#wazuh-alerts}

ntopng collects the alerts of [Wazuh](https://wazuh.com), an open-source SIEM and XDR (security monitoring on servers and PCs through agents). Here you see them next to the network data and decide which ones are notified. It answers "what did the endpoints report, and what did the network see at the same time?".

| | |
|---|---|
| **Menu** | Alerts › Wazuh Alerts |
| **URL** | `/lua/pro/wazuh_alert_config.lua` |
| **Available since** | ntopng 7.0 |
| **License** | Enterprise L and up |
| **Requirements** | Flows dump to ClickHouse enabled (`-F clickhouse`), Wazuh enabled in Preferences, Wazuh alerts forwarded to ntopng. Only administrators can add, edit or delete rules and exceptions |

::: info
Enable the integration in **Settings › Preferences › External Integrations › Wazuh**, then forward the Wazuh alerts to ntopng as described in [Wazuh Alerts Collection](/third_party_integrations/wazuh.md#wazuh-alerts-collection). Until then the page shows **Feature Not Available**, as in the screenshot below. The menu entry is hidden without the license or the ClickHouse dump.
:::

![Wazuh Alerts](../../img/ui_guide/ui-wazuh_alerts.png "Feature Not Available: Wazuh is not enabled on this system")

## What You See {#what-you-see}

The page has three tabs, **Alerts**, **Rules** and **Rules Exceptions**, each with a search box and sortable columns.

## What You Can Do With It {#what-you-can-do}

- **Correlate endpoint and network**: a Wazuh alert reports a brute force on a server: open its details and follow the attacker IP to the flows seen at the same time.
- **Get only what matters**: add a rule that notifies alerts of level 10 and up of the `authentication_failed` group one by one.
- **Silence noise**: add an exception for a known scanner or a noisy rule ID.

## Alerts Tab {#tab-alerts}

The Wazuh alerts received from the Wazuh manager and stored in ClickHouse. Use the time range selector above the table (default: last 2 hours; presets from 30 minutes to a year) and the **Min Level** filter (**All Levels**, or a Wazuh level from 0 to 16 with its name, e.g. "12 - High Importance Event").

Columns: **Rule ID**, **Timestamp**, **Level**, **Description**, **Agent Name**, **Agent IP**, **Source IP**, **Source Port**, **Destination IP**, **Destination Port**, **Username**, **Domain** and **Command**. Empty values are shown blank. The page can be opened with a search already applied (e.g. from a host page).

### Alert Details {#alert-details}

The **Info** button (magnifier) of a row opens the **Wazuh Alert Details** dialog with two tabs:

- **Alert Details**: source and destination endpoint (IP and port link to the historical flows search, so you can see the network side), then all the fields of the alert: agent, manager, rule, groups, MITRE, compliance tags (PCI DSS, GDPR, HIPAA), file path and hashes, vulnerability data when present, the **Command** and the **Full Log**.
- **Explain with AI**: opens a chat with nAnalyst, with ready questions such as "Explain this alert and why it may matter" or how many alerts the host produced in the last 1h or 6h.

This action only reads data and is available to every user.

## Rules Tab {#tab-rules}

Rules choose which Wazuh alerts are notified, by level, group and pattern, in priority order. Some default rules are installed with ntopng. Notifications go to the recipients of the policies that send **Wazuh Alerts** (see [Notifications](/ui_guide/alerts/notifications.md)).

Columns: **ID**, **Priority**, **Min Level**, **Groups** (`*` when empty), **Immediate**, **Subject**, **Pattern**, **Enabled** (check or cross) and **Comment**.

### Add Rule {#add-rule}

The **Add rule** button above the table opens **Add Wazuh Alert Rule**. Fields (example values in the last column):

| Field | Meaning | Example |
|---|---|---|
| **ID** | Unique name of the rule, no spaces. Changing it later renames the rule | `ssh-brute-force` |
| **Priority** | Evaluation order, lower runs first (default 100) | `10` |
| **Min Level** | Alerts below this Wazuh level are ignored | `10 - Multiple User Errors / Misuse` |
| **Groups** | Comma-separated Wazuh rule groups; empty means any | `syslog,sshd,authentication_failed` |
| **Pattern** | Optional regular expression matched against the full log; empty means any | `Failed password for.*root` |
| **Subject** | Subject of the notification | `[Wazuh] Alert digest` |
| **Immediate** | On: one notification per alert. Off: alerts are collected into a digest | off |
| **Enabled** | The rule is evaluated | on |
| **Comment** | Free text | `Brute force on SSH` |

On **Add** the rule appears in the table and applies to the next alerts received. An error (e.g. an ID already in use) is shown inside the dialog.

### Edit and Delete Rule {#edit-delete-rule}

The row buttons **Edit** (same dialog, titled **Edit Wazuh Alert Rule**, saved with **Edit**) and **Delete** (asks "Are you sure you want to delete this entry?" in **Delete Wazuh Alert Rule**; the rule is removed for good) are shown to administrators only. Without the license/ClickHouse or as a non-administrator, **Add rule** is disabled.

## Rules Exceptions Tab {#tab-exceptions}

Alerts matching an exception are never notified, even when a rule matches them. An empty field means "any" and is shown as `*`; a rule ID of 0 means any rule.

Columns: **Exception ID**, **Enabled**, **Rule ID**, **Agent Name**, **Source IP**, **Destination IP**, **Username**, **Process**, **Rule Group**, **Pattern** and **Comment**.

### Add Exception {#add-exception}

**Add exception** opens **Add Wazuh Alert Exception**:

| Field | Meaning | Example |
|---|---|---|
| **Exception ID** | Unique among all exceptions | `scanner-lab` |
| **Rule ID** | Wazuh rule to match, 0 = any | `5710` |
| **Agent Name**, **Username**, **Process**, **Rule Group** | Glob patterns (`*` wildcards), empty = any | `web-*` |
| **Source IP**, **Destination IP** | IP address to match, empty = any | `192.0.2.10` |
| **Pattern** | Optional regular expression on the full log | `Failed password for.*root` |
| **Check Pattern** | Type a sample string and press **Test**: the result is **Match**, **Not Matching** or **Invalid**. Nothing is saved | `Failed password for root` |
| **Enabled**, **Comment** | As for rules | on, `Known scanner` |

On **Add** the exception is active at once for new alerts. **Edit** and **Delete** work as for rules (administrators only; the dialog is titled **Edit Wazuh Alert Exception**).

## Related Pages {#related-pages}

- [Wazuh Integration](/third_party_integrations/wazuh.md): setup, alerts and assets collection.
- [Notifications](/ui_guide/alerts/notifications.md): where the Wazuh alerts are sent.
