---
title: "Wazuh Alerts: Correlate SIEM/XDR Endpoint Alerts with Network Traffic"
description: "Collect Wazuh SIEM/XDR endpoint alerts in ntopng, see at a glance how many are critical and which agents raised them, explore them next to network flows, choose which ones are notified with rules and exceptions, and email each team the alerts of its machines, also from a CSV file."
outline: [2, 3]
tab_param: tab
tabs: ["overview|Overview", "alerts|Alerts", "agents|Agents", "vulnerabilities|Vulnerabilities", "rules|Rules", "exceptions|Rules Exceptions", "notifications|Notifications"]
filter_syntax: value
filters: ["host|Host|"]
---

# Wazuh Alerts {#wazuh-alerts}

ntopng collects the alerts of [Wazuh](https://wazuh.com), an open-source SIEM and XDR (security monitoring on servers and PCs through agents, small programs installed on each machine). Here you see them next to the network data and decide which ones are notified. It answers "is anything critical going on, on which machines, and what did the network see at the same time?".

| | |
|---|---|
| **Menu** | Alerts › Wazuh Alerts |
| **URL** | `/lua/pro/wazuh_alert_config.lua` |
| **Available since** | ntopng 7.0 |
| **License** | Enterprise L and up |
| **Requirements** | Flows dump to ClickHouse enabled (`-F clickhouse`), Wazuh enabled in Preferences, Wazuh alerts forwarded to ntopng. Only administrators can add, edit or delete rules and exceptions, and see the Notifications tab |

::: info
Enable the integration in **Settings › Preferences › External Integrations › Wazuh**, then forward the Wazuh alerts to ntopng as described in [Wazuh Alerts Collection](/third_party_integrations/wazuh.md#wazuh-alerts-collection). Until then the page shows **Feature Not Available**. The menu entry is hidden without the license or the ClickHouse dump.
:::

![Wazuh Alerts](../../img/ui_guide/ui-wazuh_alerts.png "Wazuh Alerts, Overview tab")

## What You See {#what-you-see}

The page has seven tabs: **Overview** (opened by default), **Alerts**, **Agents**, **Vulnerabilities**, **Rules**, **Rules Exceptions** and **Notifications** (administrators only). Overview, Alerts and Agents show the same time range, chosen above them: it stays the same when you move from one tab to another (default: last day).

Wazuh gives every alert a level from 0 to 16. ntopng groups the levels in four severities, shown with the same color everywhere in the page:

| Severity | Levels | Color |
|---|---|---|
| **Critical** | 15-16 | red |
| **High** | 12-14 | yellow |
| **Medium** | 8-11 | light blue |
| **Low** | 0-7 | grey |

## What You Can Do With It {#what-you-can-do}

- **Check if something is critical**: open the page and look at the **Critical** and **High** tiles; a click lists those alerts.
- **Find the machines at risk**: the **Agents** tab lists the agents with the most critical alerts first.
- **Correlate endpoint and network**: a Wazuh alert reports a brute force on a server: open its details and follow the attacker IP to the flows seen at the same time.
- **Get only what matters**: add a rule that notifies alerts of level 10 and up of the `authentication_failed` group as soon as they arrive.
- **Silence noise**: add an exception for a known scanner or a noisy rule ID.
- **Tell the owner of each machine**: in the **Notifications** tab, import a CSV file with the IP address of each machine and the email address of who manages it.
- **Decide what to update first**: the **Vulnerabilities** tab lists the software packages with the most critical vulnerabilities.

## From Alert to Notification {#alert-to-notification}

ntopng reads the new Wazuh alerts once a minute and stores all of them: you always find them in the **Alerts** tab, notified or not. Then, for each alert:

1. If it matches an [exception](#tab-exceptions), it is not notified.
2. Otherwise the enabled [rules](#tab-rules) are checked by priority, and the first one that matches is used. With no matching rule, the alert is not notified.
3. The rule decides when it is sent: soon (**Immediate** on), or together with other alerts in a digest (**Immediate** off).
4. The alert is sent to who asked for it: the mails of the [Notifications tab](#tab-notifications) and the recipients of the policies that send **Wazuh Alerts** (see [Notifications](/ui_guide/alerts/notifications.md)). Each one has its own minimum level and machines.

A rule alone sends nothing: at least one mail or policy is needed too.

## Overview Tab {#tab-overview}

The dashboard of the Wazuh alerts in the selected time range, the most important information first. Every number and every name is a link to the alerts it counts.

- **Tiles**: **Total Alerts**; **Critical** and **High**, the number of alerts of these severities (red or yellow when there is at least one, green when there are none); **Agents**, how many agents raised alerts; **Agents at Risk**, how many of them raised critical alerts. A click on Total Alerts, Critical or High opens the **Alerts** tab with those alerts; a click on Agents or Agents at Risk opens the **Agents** tab.
- **Alerts over Time by Severity**: how many alerts arrived over time, one colored area per severity. Click a severity in the legend to hide or show it.
- **Top Rules**, **Top Source IPs**, **Top MITRE ATT&CK Tactics**: the five most frequent rule descriptions, source addresses and MITRE ATT&CK tactics (the attacker goal Wazuh assigns to the rule, e.g. "Persistence"), with the number and the share of the alerts. A click opens the **Alerts** tab with that filter already selected.
- At the bottom, two lists one at a time, chosen with the tabs above them:
  - **Top Agents**: the agents with alerts, the most critical first, as in the [Agents tab](#tab-agents).
  - **Latest Critical and High Alerts**: the alerts of level 12 and up, newest first, with the same columns and **Info** button of the Alerts tab.

## Alerts Tab {#tab-alerts}

The Wazuh alerts received from the Wazuh manager and stored in ClickHouse. Use the time range selector above the table (presets from 30 minutes to a year) and the filters:

- **Min Level**, **Networks** and **Agent Name**, always shown.
- **Description**, **Source IP** and **MITRE Tactic**, under **More Filters**.

**Min Level** lists **All Levels** and every Wazuh level from 0 to 16 with its name (e.g. "12 - High Importance Event"). The other filters list the values of the alerts in the selected time range (the 200 most frequent), with the number of alerts of each one; type in the filter to search a value. A filter shows only the alerts with exactly that value. **Networks** lists the local networks configured in ntopng (the IPv4 ones, shown when there are at least two): it keeps the alerts with the agent, the source or the destination address in that network, as in the [Live Flows](/ui_guide/flows/active_flows.md). **Clear filters** removes them all. The links of the Overview and of the Agents tab open this tab with the filters already set.

![Alerts tab, level 10 and up](../../img/ui_guide/ui-wazuh_alerts-alerts.png "Alerts tab, level 10 and up")

Columns: **Rule ID** (the ntopng rule that matched the alert, blank when none did), **Timestamp**, **Level**, **Description**, **Agent Name**, **Agent IP**, **Source IP**, **Source Port**, **Destination IP**, **Destination Port**, **Username**, **Domain** and **Command**. Empty values are shown blank. The page can be opened with a search already applied (e.g. from a host page).

### Find Similar Alerts {#find-similar}

Open the menu next to the **Info** button of a row and choose **Find Similar**: the table shows only the alerts of the selected time range that look like that one, the most similar first. Use it to see if the same thing happened before, or on other machines, even when names, addresses or times in the log are different.

![Alerts similar to the selected one](../../img/ui_guide/ui-wazuh_alerts-find-similar.png "Alerts similar to the selected one")

The **Similarity** column says how much the description and the log (its first 1024 characters) are alike: 100% means identical, alerts below 50% are not listed. Times and numbers of the log that change at every event, such as ports and process IDs, are ignored; IP addresses are compared. The alert you started from is in the list too, when it is in the time range. The other filters still apply. Remove **Similar To** from the filters above the table to go back to all the alerts.

### Alert Details {#alert-details}

The **Info** button (magnifier) of a row opens the **Wazuh Alert Details** panel with two tabs:

![Alert Details](../../img/ui_guide/ui-wazuh_alerts-details.png "Wazuh Alert Details")

- **Alert Details**: source and destination endpoint (IP and port link to the historical flows search, so you can see the network side), then all the fields of the alert: agent, manager, rule, groups, MITRE, compliance tags (PCI DSS, GDPR, HIPAA), file path and hashes, vulnerability data when present, the **Command** and the **Full Log**.
- **Explain with AI**: opens a chat with nAnalyst, with ready questions such as "Explain this alert and why it may matter" or how many alerts the host produced in the last 1h or 6h.

This action only reads data and is available to every user.

## Agents Tab {#tab-agents}

The Wazuh agents that raised alerts in the selected time range, the ones with the most critical alerts first. Use it to see which machines need attention.

![Agents tab](../../img/ui_guide/ui-wazuh_alerts-agents.png "Agents tab")

Columns: **Agent Name**, **Agent IP** (the last one seen, blank when the agent has none, e.g. the Wazuh manager), **Critical** and **High** (number of alerts of these severities), **Critical CVEs** and **High CVEs** (open vulnerabilities found by Wazuh on the machine, only when the Wazuh indexer is set, see [Vulnerabilities](#tab-vulnerabilities)), **Alerts** (all the alerts of the agent), **Max Level** (the highest level it reached, with its name) and **Last Alert**. Every column except the CVE ones can be sorted and the search box finds an agent by name or IP. The **Networks** filter keeps the agents with the IP in one of your local networks (IPv4 only, shown when there are at least two).

A click on a number opens the **Alerts** tab with the alerts of that agent: all of them (**Alerts**), or the critical ones (**Critical**). The **High** number is a link only when the agent has no critical alerts, because the Alerts tab filters by minimum level and would list the critical ones too. A CVE number opens the [Vulnerabilities](#tab-vulnerabilities) tab with the vulnerabilities of that machine.

## Vulnerabilities Tab {#tab-vulnerabilities}

The open vulnerabilities (CVEs) that Wazuh found on the agents, grouped by software package, the packages with the most
critical vulnerabilities first. Use it to decide what to update first: a package installed on many machines, or with
critical vulnerabilities, is a good start. ntopng reads them from the Wazuh indexer once an hour, so it needs the
**Wazuh Indexer URL**, username and password in **Settings › Preferences › External Integrations**; otherwise the tab is
disabled, with a tooltip that says why (see [Vulnerabilities](/third_party_integrations/wazuh.md#vulnerabilities)).

![Vulnerabilities tab](../../img/ui_guide/ui-wazuh_alerts-vulnerabilities.png "Vulnerabilities tab")

| Column | Meaning |
|---|---|
| **Package**, **Versions** | The software package and the versions installed on the machines. |
| **Hosts** | How many machines have it with vulnerabilities. |
| **Critical**, **High**, **Medium**, **Low**, **Unknown** | How many distinct vulnerabilities of each severity; Unknown when Wazuh gives no score. |
| **Total**, **Max Score** | All its distinct vulnerabilities, and the highest CVSS score (0-10) among them. |

The **Host** filter shows one machine only: it lists the machines with vulnerabilities, the most critical first. The **Networks** filter keeps the machines of one local network. The
Vulnerabilities line of the [host details](/ui_guide/details/host_details.md#tab-overview) and the CVE numbers of the
[Agents](#tab-agents) tab open this tab with the machine already chosen. **Search** finds a package or a CVE.

The arrow at the left of a package opens its vulnerabilities, the highest score first: **Vulnerability** (the CVE, which
opens its page on cve.org in a new tab), **Severity**, **Score**, **Hosts**, **Fixed In** (the first version of the
package without it, when known), **Published** and **Detected** (when Wazuh first found it).

Tip: often the most vulnerable package is an old Linux kernel left installed next to the one in use: removing it clears
thousands of CVEs at once. The same list for one machine is also in the
[Vulnerabilities tab](/ui_guide/details/asset_details.md#tab-vulnerabilities) of its asset.

## Rules Tab {#tab-rules}

Rules choose which Wazuh alerts are notified, by level, group and pattern, in priority order: the first rule that matches an alert is used, the following ones are not checked. Some default rules are installed with ntopng. Notifications go to the recipients of the policies that send **Wazuh Alerts** (see [Notifications](/ui_guide/alerts/notifications.md)), and to the mails of the [Notifications tab](#tab-notifications).

![Rules tab](../../img/ui_guide/ui-wazuh_alerts-rules.png "Rules tab")

Columns: **ID**, **Priority**, **Min Level**, **Groups** (`*` when empty), **Immediate**, **Subject**, **Pattern**, **Enabled** (check or cross) and **Comment**.

### Add Rule {#add-rule}

The **Add rule** button above the table opens **Add Wazuh Alert Rule**.

![Add Wazuh Alert Rule](../../img/ui_guide/ui-wazuh_alerts-add-rule.png "Add Wazuh Alert Rule")

Fields (example values in the last column):

| Field | Meaning | Example |
|---|---|---|
| **ID** | Unique name of the rule, no spaces. Changing it later renames the rule | `ssh-brute-force` |
| **Priority** | Evaluation order, lower runs first (default 100) | `10` |
| **Min Level** | The rule does not match alerts below this Wazuh level | `10 - Multiple User Errors / Misuse` |
| **Groups** | Comma-separated Wazuh rule groups; empty means any | `syslog,sshd,authentication_failed` |
| **Pattern** | Optional regular expression matched against the full log; empty means any | `Failed password for.*root` |
| **Subject** | Subject of the notification. With **Immediate** on it can contain data of the alert, see below | `[Wazuh] Alert digest` |
| **Immediate** | On: the alert is sent as soon as ntopng reads it. Off: alerts are collected into a digest | off |
| **Enabled** | The rule is evaluated | on |
| **Comment** | Free text | `Brute force on SSH` |

With **Immediate** on, these words in the **Subject** are replaced with the data of the alert: `{rule_id}`, `{rule_description}`, `{rule_level}`, `{agent_name}`, `{src_ip}` and `{username}`. For example `[CRITICAL] {rule_description} on {agent_name}` becomes `[CRITICAL] A web attack returned code 200 (success). on web-01`. The subject of a digest is sent as you write it, followed by the number of alerts.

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

## Notifications Tab {#tab-notifications}

Sends by email the alerts of a machine to who manages it: a list of Wazuh agent IPs, each with a mail address. The tab is visible to administrators only.

An alert is sent to a mail when all these conditions are met:

- it matches a rule, whichever it is, and no exception;
- its level is at least the **Min Level** of the mail, the same for all its machines;
- its **Agent IP** is one of the IPs of the mail, or the mail has `*` (any machine).

![Notifications tab, with the menu to import a CSV file](../../img/ui_guide/ui-wazuh_alerts-notifications.png "Notifications tab, with the menu to import a CSV file")

Columns: **Agent IP**, **Mail**, **Min Level** and **Connection**. Each mail is an Email recipient with a policy sending **Wazuh Alerts**, both listed in [Notifications](/ui_guide/alerts/notifications.md): the policies created there for an Email recipient are in this table too, with `*` when they have no agents. Agents selected by name in a policy are not shown. They count towards the limits of that page (64 recipients, 128 policies).

### What Is Received {#what-is-received}

When the matching rule has **Immediate** on, the email is sent within a minute or two. Alerts read together can arrive in the same email. Each one shows the time, the Wazuh rule, the ntopng rule, the agent, the source and the full log.

With **Immediate** off, each mail receives its own digest about five minutes after the first alert, with only the alerts of its machines. A digest lists up to 10 alerts and says how many others were left out: find them all in the **Alerts** tab. Example:

```text
Wazuh Digest - fim-changes  (2 events)
------------------------------------------------------------------------

[1] 2026-12-30 08:32:13  rule=550    lv=7   agent=web-01                src=0.0.0.0          user=-
     Integrity checksum changed.
     File '/etc/nginx/nginx.conf' modified

[2] 2026-12-30 08:32:13  rule=554    lv=7   agent=web-01                src=0.0.0.0          user=-
     File added to the system.
     File '/var/www/html/shell.php' added
```

The same alert (same Wazuh rule, agent and source) repeated within 10 seconds is notified once.

### Add Notification {#add-notification}

**Add notification** opens **Add Wazuh Notification**.

![Add Wazuh Notification](../../img/ui_guide/ui-wazuh_alerts-add-notification.png "Add Wazuh Notification")

| Field | Meaning | Example |
|---|---|---|
| **Agent IP** | IPv4 address of the machine, as Wazuh reports it, or `*` for all the machines | `192.168.20.42` |
| **Mail** | Who receives the alerts of the machine | `helpdesk@example.com` |
| **Min Level** | Only the alerts of at least this level are sent (default 12) | `12 - High Importance Event` |
| **Connection** | The mail server used to send: an existing connection or a new one | `ntopng@example.com` |

Level and connection are used when the mail is a new one: a mail already in the list keeps its own.

### Edit and Delete Notification {#edit-delete-notification}

**Edit** and **Delete** are in the menu of each row. Changing the level with **Edit** applies to all the machines of the mail. Deleting the last IP of a mail also deletes its policy; the recipient is kept. When a policy has several recipients, its rows can be changed only from the Notifications page.

### Import CSV {#import-csv}

Use it to add many machines at once.

1. Prepare a text file with one `ip,mail` per line; a first line `ip,mail` is optional. Repeat the mail to give it more machines, and use `*` for a mail that receives the alerts of all the machines.

   ```
   ip,mail
   192.168.10.11,web-team@example.com
   192.168.10.12,web-team@example.com
   192.168.10.21,dba@example.com
   *,soc@example.com
   ```

2. Open the menu (⋮) next to **Add notification** and choose **Import CSV**.
3. Choose the file, the **Min Level** and the **Connection**, then click **Import**. A message says how many notifications were added.

![Import Wazuh Notifications](../../img/ui_guide/ui-wazuh_alerts-import-csv.png "Import Wazuh Notifications")

The import adds the entries to the list: the ones already present are ignored, nothing is removed. The level and the connection chosen in the dialog are used by all the new mails, while a mail already in the list keeps its own (a message says which ones). If a mail has `*`, its other IPs are not added. To give a different level to a mail, use **Edit** after the import.

If a line is not valid nothing is imported, and the message lists the lines to fix (the first 10). Correct the file and import it again.

![Import failed: the lines to fix](../../img/ui_guide/ui-wazuh_alerts-import-failed.png "Import failed: the lines to fix")

## Related Pages {#related-pages}

- [Wazuh Integration](/third_party_integrations/wazuh.md): setup, alerts and assets collection.
- [Notifications](/ui_guide/alerts/notifications.md): where the Wazuh alerts are sent.
