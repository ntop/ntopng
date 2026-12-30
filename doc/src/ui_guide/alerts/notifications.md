---
title: "Notifications: Send Network Alerts to Email, Slack, Teams, Syslog and SIEM"
description: "Route ntopng alerts, issues and reports to email, Slack, Teams, Telegram, webhooks, syslog/CEF SIEM, Elasticsearch or TheHive with notification policies."
outline: [2, 3]
tab_param: subdir
tabs: ["recipient|Recipients", "policy|Policies", "endpoint|Connections"]
---

# Notifications {#notifications}

Sends the alerts, issues and reports of ntopng outside the web interface: to an email address,
a chat (Slack, Microsoft Teams, Telegram, Discord...), a webhook, a syslog or SIEM (CEF format),
Elasticsearch, TheHive and more. It answers "who is told, and how, when something happens?".

| | |
|---|---|
| **Menu** | Alerts › Notifications |
| **URL** | `/lua/admin/endpoint_notifications_list.lua` |
| **Available since** | ntopng 4.2 |
| **License** | Community; some channels (e.g. Microsoft Teams, PagerDuty, Elasticsearch, TheHive, WeChat, Fail2Ban) and some syslog formats (ECS, Checkmk) need a Pro or Enterprise license: the channels you cannot use are not listed |
| **Requirements** | Administrator user, alerts enabled |

::: info
Notifications work in three steps, one per tab: add a **Recipient** (where to send), add a
**Policy** (what to send and to which recipients), and ntopng sends. The **Connection** (mail
server, bot token, webhook URL...) is created for you together with the first recipient of a channel.
:::

![Notifications](../../img/ui_guide/ui-notifications-recipient.png "Notifications, Recipients tab")

## What You See {#what-you-see}

Three tabs, used in this order: **Recipients**, **Policies**, **Connections**. Each one has a short
description, a table (page size, column chooser, refresh, search, sort by clicking a header) and, at
the bottom, a **Notes** box that repeats the three steps. **Add Recipient** and **Add Policy** are at
the top right of their tab. Connections have no Add button: they are created with a recipient.

## What You Can Do With It {#what-you-can-do}

- **Get an email for every severe alert**: add an Email recipient, then a policy sending **Alerts**,
  **Severe** and above, to that recipient.
- **Post in a team chat**: add a Slack, Teams, Discord, Mattermost or Telegram recipient.
- **Feed a SIEM**: add a Syslog recipient (plain text, RFC 5424, JSON, CEF, ECS or Checkmk) or an
  Elasticsearch one.
- **Send the Wazuh alerts of some machines**: add a policy sending **Wazuh Alerts** and select the **Agents**, or
  use the [Notifications tab](/ui_guide/alerts/wazuh_alerts.md#tab-notifications) of the Wazuh Alerts page to give
  each machine an email address, also from a CSV file.
- **Check that it works**: use **Send test** on a recipient before relying on it.
- **Find what does not send**: a recipient with **Nothing is sent, configure a policy** in the
  Policies column, or a policy with **No recipient configured**, delivers nothing: click the
  warning to fix it.

## Actions {#actions}

### Add Recipient {#add-recipient}

**Add Recipient** (Recipients tab) first asks where you want to receive the notifications: click a channel.

![Choose the channel](../../img/ui_guide/ui-notifications-add-recipient-channel.png "Add Recipient, step 1: the channel")

Then one form is shown (**Change channel** goes back to the list). Example with Email:

![Add an Email recipient](../../img/ui_guide/ui-notifications-add-recipient-email.png "Add Recipient, Email")

| Field | Meaning | Example |
|---|---|---|
| **Name** | A name to recognize the recipient. | `Security team` |
| **Connection** | Reuse the settings of an existing connection of that channel, or choose **New connection** and fill its fields (mail server, sender...). Shown only if a connection of the channel already exists. | `TrafficModelTest` |
| **Destination** | Where this recipient is reached: the email receiver, the Telegram channel, the syslog host... Channels without a destination (Slack, webhook) skip it. | `soc@example.com` |
| **More settings (optional)** | Extra, optional values (e.g. CC for email). | |
| **Policies** | The policies that send to this recipient (they choose what it receives). | |

A channel that needs its own settings shows them in the **Connection** part. Example with Slack:

![Add a Slack recipient](../../img/ui_guide/ui-notifications-add-recipient-slack.png "Add Recipient, Slack")

| Field | Meaning | Example |
|---|---|---|
| **Sender Username** | Name shown as the sender of the messages. | `ntopng` |
| **Notification Webhook** | Incoming webhook URL of the Slack channel (the steps to get it are listed under the field). | `https://hooks.example.com/services/T000/B000/XXXX` |

**Send test** (in the dialog) sends a test message with the values typed so far. **Save** creates the
recipient (and its connection, if new): it appears in the table. The dialog also tells you when the
limit of 64 recipients is reached. Nothing is sent until a policy points to the recipient.

### Row actions of the Recipients tab {#recipient-actions}

Each row has the **Edit** button and a menu with **Send test** and **Delete**.

![Recipient row menu](../../img/ui_guide/ui-notifications-recipient-menu.png "Recipient row menu")

- **Edit**: the same form as Add; the connection cannot be changed here (it is edited in the Connections tab).

  ![Edit Recipient](../../img/ui_guide/ui-notifications-edit-recipient.png "Edit Recipient")

- **Send test**: sends a test notification at once, without a dialog; a green message tells it was
  sent, a red one shows the error of the destination (e.g. mail server refused the login).
- **Delete**: asks for a confirmation, then removes the recipient. If its connection has no other
  settings of its own (e.g. Slack, webhook), the connection is removed too.

  ![Delete Recipient](../../img/ui_guide/ui-notifications-delete-recipient.png "Delete Recipient confirmation")

The **Alerts database** row is built in: it stores the alerts you see in the web interface. Its
**Edit** only sets the **Minimum severity** of the stored alerts; **Send test** and **Delete** are disabled.

![Edit the Alerts database](../../img/ui_guide/ui-notifications-edit-builtin.png "Edit the built-in Alerts database")

### Add Policy {#add-policy}

**Add Policy** (Policies tab) chooses what is sent and to whom.

![Add Policy](../../img/ui_guide/ui-notifications-add-policy.png "Add Policy")

| Field | Meaning | Example |
|---|---|---|
| **Name** | A name to recognize the policy. | `Security alerts to the SOC` |
| **Enabled** | A disabled policy sends nothing and is kept. | on |
| **Send** | The type: **Alerts**, **Reports**, **Active Scan Reports**, **Wazuh Alerts**, or **Issues** (one notification when a problem is opened, escalated, reopened or resolved, instead of one per alert). Only the types available on your system are listed. | `Alerts` |
| Severity buttons | **All** (Notice and above), **Important** (Warning and above), **Severe** (Error and above), **Emergency only**. Shown for alerts and issues. | **Severe** |
| **Min Level** | Only for **Wazuh Alerts**: the alerts of at least this Wazuh level. | `12 - High Importance Event` |
| **Agents** | Only for **Wazuh Alerts**: the alerts of the selected Wazuh agents, by name or IP address. None selected: all the agents. See also the [Notifications tab](/ui_guide/alerts/wazuh_alerts.md#tab-notifications) of the Wazuh Alerts page. | `192.0.2.10` |
| **Tags** | Only the alerts with at least one of the selected tags. | |
| **Advanced filters** | See below. | |
| **Recipients** | Who receives it. A recipient reached by more policies gets each notification once. | `Security team` |

::: tip
Traffic reports are formatted for email only: send them to an Email recipient.
:::

**Advanced filters** narrow the alerts further; empty means no filter:

![Advanced filters](../../img/ui_guide/ui-notifications-add-policy-advanced.png "Add Policy, Advanced filters")

- **Alert Categories**: only alerts of these categories.
- **Host/Network/MAC Pools**: only the alerts of hosts and flows in the selected pools.
- **Active Monitoring**: only the alerts of the selected Active Monitoring hosts.

**Save** adds the policy to the table: the matching notifications start to flow at once. The limit is 128 policies.

#### Wazuh Alerts {#wazuh-policy}

With **Send** set to **Wazuh Alerts** the policy has two fields of its own, **Min Level** and **Agents**, instead of
the severity, the tags and the advanced filters. The menu of **Agents** lists the agents that already sent alerts; for
another one, type its IP address.

![Wazuh Alerts policy](../../img/ui_guide/ui-notifications-policy-wazuh.png "Policy sending the Wazuh alerts of two machines")

Only the alerts that match a [rule](/ui_guide/alerts/wazuh_alerts.md#tab-rules) of the Wazuh Alerts page, and no
exception, are sent: the policy then chooses who receives them.

The policies named **Wazuh alerts of** followed by an email address were created by the Notifications tab of the Wazuh
Alerts page, together with their recipient. You can change them here or there: they are the same policies. Be careful
when you remove the last agent of a policy here: with none selected, it sends the alerts of all the machines.

### Row actions of the Policies tab {#policy-actions}

![Policy row menu](../../img/ui_guide/ui-notifications-policy-menu.png "Policy row menu")

- **Edit**: the same form as Add, with the current values.

  ![Edit Policy](../../img/ui_guide/ui-notifications-edit-policy.png "Edit Policy")

- **Delete**: after a confirmation, removes the policy; its recipients no longer receive what it sent.

  ![Delete Policy](../../img/ui_guide/ui-notifications-delete-policy.png "Delete Policy confirmation")

### Row actions of the Connections tab {#connection-actions}

![Connection row menu](../../img/ui_guide/ui-notifications-connection-menu.png "Connection row menu")

- **Edit**: change the name and the channel settings (mail server, sender, port, proxy, user and
  password...). The change applies to all the recipients using the connection. Passwords are shown masked.

  ![Edit Connection](../../img/ui_guide/ui-notifications-edit-connection.png "Edit Connection")

- **Delete**: after a confirmation, removes the connection **and all the recipients using it**.

  ![Delete Connection](../../img/ui_guide/ui-notifications-delete-connection.png "Delete Connection confirmation")

## How Notifications Work {#how-it-works}

- A notification reaches a recipient when at least one **enabled** policy that matches it lists that
  recipient. A recipient listed by several matching policies receives it once. A recipient in no
  policy receives nothing.
- In a policy, an empty filter does not filter; with several filters an alert must match all of them.
  **Active Monitoring** filters only the Active Monitoring alerts, the others pass.
- When a host pool or a tag used by a policy is deleted, it is removed from the policy. A policy left
  without its only pool or tag is **disabled** instead of sending every alert: edit it and enable it again.
- To send only some alerts, or the alerts of some hosts, use tags: tag the checks (see
  [Check Tags](/checks_guide/index.md#check-tags)), the [Traffic Rules](/ui_guide/admin/traffic_rules.md), the
  SNMP device rules or the hosts ([Tags](/ui_guide/admin/tags.md)) and select those tags in the policy. E.g. tag
  the datacenter hosts and send their alerts to a dedicated recipient.
- The **Alerts database** recipient stores the alerts shown in the GUI and is not part of the
  policies. Engaged alerts are always shown, whatever its minimum severity.
- A syslog recipient in CEF format receives only alerts and issues.
- After an upgrade from a version without policies, the filters of each recipient become a policy named
  after the recipient. Filters on the alert entity and on single alerts are dropped: use tags instead.

### Simulate Notifications {#simulate}

**Simulate Notifications**, in the edit dialog of a [behavioural check](/checks_guide/index.md) (also the
Access Control List alerts), a [Traffic Rule](/ui_guide/admin/traffic_rules.md), an SNMP device rule, an
[Active Monitoring](/ui_guide/monitoring/active_monitoring.md) measurement or an
[AI Policy](/ui_guide/nanalyst/ai_policy.md), shows who would be notified. Nothing is sent or saved,
and it uses the values typed in the dialog, so you can try another severity or other tags first.
For each alert the dialog can raise it shows its severity and category, and:

- whether the alert is stored in the alerts database, or why not (e.g. below its minimum severity);
- whether it opens or updates an issue (Issues enabled, Enterprise XXL);
- each notified recipient, with its channel and the policies that notify it. A recipient is
  **Conditional** when its policies depend on something known only when the alert is raised (e.g. a
  policy for some host pools, when the host is not known yet): the condition is shown next to the policy.

### Issues Notifications {#sending-issues}

With [Issues](/ui_guide/alerts/issues.md) enabled (Enterprise XXL), a policy can send **Issues**: its
recipients are notified when an issue is opened, escalated (severity raised), reopened or resolved,
instead of once per alert. The minimum severity and filters of the policy apply to the issues: a
policy can send the escalation of an issue whose opening was below its severity. Suppressed issues
are not notified. With Issues turned off, the policy sends the alerts (**Issues (disabled: the alerts
are sent)**). Example message:

```text
[Interface: eth0] [Severity: Notice] [Flow] [Unsafe Protocol] [192.168.1.58 (Attacker)] [Issue #3 Opened]
Insecure protocol used - Alerts: 1 since 28/10/2026 07:05:22 - Peers: 1 - Details: https://ntopng:3000/lua/pro/issue_details.lua?issue_id=3
```

Webhook and the other JSON channels receive the alert fields with `"action": "issue"` and an `issue`
object: `issue_id`, `event` (open, escalate, reopen, resolve), `status`, `severity`, `first_seen`,
`last_seen`, `resolution`, `signal_count`, `peers_count`, `role` and `url`. The link uses the **Host
Address** preference, when set.

## Recipients Tab {#tab-recipient}

Where notifications go. Columns:

Name
: The recipient name.

Channel
: The channel with its icon (Email, Slack, Local for the Alerts database...).

Destination
: The address or channel, with the connection name below it.

Policies
: The policies sending to it. For the Alerts database, the minimum severity stored. If empty, a
  link to the Policies tab tells that nothing is sent.

Delivered / Failed Deliveries
: How many notifications were sent successfully and how many failed (red when above 0).

Last Use
: When the last notification was sent, or **Never**.

## Policies Tab {#tab-policy}

What is sent, and to which recipients.

![Policies](../../img/ui_guide/ui-notifications-policy.png "Notifications, Policies tab")

Name
: The policy name.

Status
: **Enabled** or **Disabled**.

Sends
: The type (e.g. Traffic Reports). For alerts and issues, also the minimum severity, the tags and
  the number of other filters. For Wazuh alerts, the minimum level and the agents.

Recipients
: The recipients receiving it. **No recipient configured** (click to open the policy) means nothing is sent.

## Connections Tab {#tab-endpoint}

The settings shared by the recipients of a channel (e.g. one mail server for several email addresses).

![Connections](../../img/ui_guide/ui-notifications-connection.png "Notifications, Connections tab")

Name
: The connection name.

Channel
: Its channel and icon.

Used by
: The recipients using it. Deleting the connection deletes them.

## Related Pages {#related-pages}

- [Notification Endpoints](/ui_guide/alerts/notification_endpoints.md): the settings of each channel (email, Slack, syslog/CEF, webhook...).
- [Alerts Explorer](/ui_guide/alerts/alerts_list.md): the alerts that notifications are made of.
- [Issues](/ui_guide/alerts/issues.md): the problems you can send as **Issues** notifications.
- [Wazuh Alerts](/ui_guide/alerts/wazuh_alerts.md): the alerts sent with the **Wazuh Alerts** type.
