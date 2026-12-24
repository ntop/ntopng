---
title: "Traffic Rules: Bandwidth and Traffic Threshold Alerts for Network Monitoring"
description: "Create threshold rules on interface, host, network, VLAN, AS or flow exporter traffic and get an alert when bandwidth monitoring crosses your limit."
outline: [2, 3]
---

# Traffic Rules {#traffic-rules}

This page lists the rules that raise an alert when a measure (for example the bandwidth of an interface or of one host) goes above or below a limit you choose. It answers "how do I get warned when my traffic is too high or too low?".

| | |
|---|---|
| **Menu** | Settings › Traffic Rules |
| **URL** | `/lua/pro/traffic_rules.lua` |
| **Available since** | ntopng 6.4 |
| **License** | Enterprise M |
| **Requirements** | Administrator user; not shown in the infrastructure view or the light view |

::: info
Without an Enterprise license the page only shows a message. Rules belong to the interface selected in the top bar: change the interface to see or add the rules of another one.
:::

![Traffic Rules](../../img/ui_guide/ui-traffic_rules.png "Traffic Rules")

## What You See {#what-you-see}

A short explanation, the **Add rule** button and the table of the rules of the selected interface. With no rule the table says "No traffic rules yet". Rules use the ntopng timeseries and are checked at the end of each period. At the end of a period ntopng measures the period that has just ended and compares it with the limit.

The table has the usual controls: rows per page, reset columns size, refresh, a column chooser (eye icon) and a **Search** box.

![Visible Columns](../../img/ui_guide/ui-traffic_rules-columns.png "Choose which columns to show")

Actions
: **Edit** (pencil) and **Delete** (trash) buttons of the rule.

Monitored
: What the rule watches, with a badge for its type (Interface, Host, Host pool, Network, VLAN, Traffic profile, Autonomous system, Flow exporter) and its name.

Measure
: The metric watched, e.g. Traffic (RX + TX).

Alert When
: The condition: `>` (above) or `<` (below) the limit, and how it is measured (average bandwidth, total traffic, change, value or usage).

Severity
: Severity of the alerts raised by the rule (Info, Warning, Error, Critical, Emergency). Rules saved without one raise Error alerts.

Tags
: The tags added to the alerts of the rule.

Active Hours
: When the rule can raise its alert: "Always", or the hours it is limited to (e.g. "22:00 to 06:00"). Below, how often it is checked: every 5 minutes, hour, day or month.

Last Value
: The last value measured. A red warning icon means it is over the limit, a green check that it is within. It shows "Not checked yet" for a new rule and "One value per host or port" for rules on all local hosts or all ports of an exporter.

How rules raise alerts:

- The alerts of all rules are switched on and off by the **Traffic Rules** interface check
  ([Behavioural Checks](/checks_guide/interface.md)), which also adds its tags to them. With the check off the
  rules are still measured, but no alert is raised.
- Each alert gets the severity and the tags of its rule, so a
  [notification policy](/ui_guide/alerts/notifications.md) can select the alerts of some rules by minimum
  severity or by tag.
- Values counted over time (Live Flows, Active Hosts, Active Local Hosts, Score) are compared using their
  highest value in the period for *Above* rules and their lowest value for *Below* rules. Live Flows is
  available for Interface and Host rules; for a host it counts the flows as client plus the flows as server.
- The metrics offered depend on the timeseries enabled in Preferences: e.g. without application timeseries no
  rule on an application can be made.

## What You Can Do With It {#what-you-can-do}
- Be warned of a saturated link: add an Interface rule on average bandwidth above e.g. 800 Mbps, checked every 5 minutes.
- Catch a chatty or compromised host: add a Host rule on total traffic above e.g. 10 GB, checked every day.
- Watch every local host at once: tick **All Local Hosts**.
- Detect a link that went quiet: choose **Below** with a low limit.
- Spot traffic out of working hours: add a Host or Host pool rule on traffic sent (Traffic TX), checked every hour, and tick **Only at some hours of the day** from 22:00 to 06:00. A second rule on the same target with other hours can have a different limit.
- Find a rule: type part of its name in **Search**, or sort by a column title.

## Actions {#actions}

### Add Rule {#add-rule}

The **Add rule** button opens the **New traffic rule** dialog, in three steps shown at its top: **Target** (what to monitor), **Measure** (what to measure) and **Alert** (when to be alerted). **Next** checks the fields of the step and moves on, **Back** returns to the previous one; a step already passed can also be reopened by clicking it.

![New traffic rule](../../img/ui_guide/ui-traffic_rules-add-rule.png "The New traffic rule dialog")

| Field | Meaning | Example |
|---|---|---|
| Type | What to monitor | Host |
| Interface / Host / Host pool / Network / VLAN / Traffic profile / Autonomous system / Exporter | The target, chosen from a list. For a Host, type its IP address (add `@VLAN` for a host on a VLAN, e.g. `192.168.1.10@2`), or tick **All Local Hosts**. For a Flow exporter, choose the device and the port (or all ports) | `192.168.1.10` |
| Metric | The measure to watch. The list depends on the type | Traffic (RX + TX) |
| Measured As | How the metric is read: **Average bandwidth** (bits per second over the period), **Total traffic** (bytes in the period), **Change** (increase or decrease against the previous period), **Value**, or **Usage** (port usage, for exporter ports). Only the options valid for the metric are shown | Average bandwidth |
| Alert When the Value Is | **Above** or **Below** the limit | Above |
| Limit | A number and its unit (Kbps, Mbps, Gbps, KB, MB, GB or %) | 500 Mbps |
| Check Every | 5 minutes, Hour, Day or Month | Hour |
| Only at Some Hours of the Day | For rules checked every 5 minutes or every hour: the rule is checked only from **From** to **To** (hours of the ntopng server, To excluded; a range past midnight such as 22:00 to 06:00 is allowed). Out of these hours the rule is not measured and its alert, if any, is closed. With Day or Month the option is disabled, as the period spans all the hours | 22:00 to 06:00 |
| Severity | Severity of the alerts raised (default Error) | Error |
| Tags | [Tags](/ui_guide/admin/tags.md) added to the alerts of the rule (in addition to the ones of the Traffic Rules check) and to the issues they open or update. A new tag can be created from the list | NOC |

The **Type** list shows every type. A type that cannot be used is greyed with the reason: VLAN needs VLAN traffic on the interface, Traffic profile needs defined [traffic profiles](/ui_guide/if_stats/interface.md), Autonomous system needs the autonomous systems timeseries enabled in [Preferences](/ui_guide/admin/preferences.md), Flow exporter works only on flow collector interfaces.

![Type list](../../img/ui_guide/ui-traffic_rules-add-rule-type.png "The Type list, with the types not available greyed")

Choosing **Host** replaces the target list with the **All Local Hosts** option and the IP address field.

![Host rule](../../img/ui_guide/ui-traffic_rules-add-rule-host.png "A Host rule")

Once the required fields are filled, a **Summary** at the bottom of the dialog repeats the rule in one sentence, e.g. "Alert when Traffic (RX + TX) of 192.168.1.10 goes above 500 Mbps, checked every hour". A missing or invalid field is reported under it when you click **Next** or **Add rule**.

![Filled rule](../../img/ui_guide/ui-traffic_rules-add-rule-filled.png "A rule filled with an example, with its summary")

Click **Add rule** to save: the dialog closes, the toast "Traffic rule saved" appears and the rule is in the table, checked at the end of each period. A rule identical to an existing one (same target, measure, period, condition and active hours) is refused. **Cancel** closes the dialog without saving.

### Add Preset {#add-preset}

**Add Preset** adds the recommended rules of the current interface in one step (Enterprise license). The dialog shows three cards, each with a threshold you can change:

- **Interface Flows**: alert when the active flows of the interface go above the threshold.
- **Interface Traffic**: alert when the traffic of the interface (received + sent) goes above the threshold, in Mbps.
- **Host Traffic Change**: alert when the traffic of any local host grows more than the threshold, in %, over the previous 5 minutes (50% by default).

For the first two cards the threshold is read from the timeseries of the last week, whatever the timeseries driver is: the peak of the week plus 30%, and the card shows the peak. With less than a week of data the card says it is too early and the threshold has to be entered by hand. Empty a threshold to skip that rule.

The rules are critical alerts, checked every 5 minutes and tagged **Anomalous Traffic** (the tag is created if it does not exist). A rule that already exists is not added again. Right after the first login there is no history, so the preset is not part of the Setup Wizard: a week later, while the interface has no traffic rules, the page shows a banner with **Add Preset** and a guided tour points at the button. **Dismiss** on the banner, or **Don't show again** in the tour, stops the reminder; the tour can be replayed from Preferences > Demo Tours.

### Simulate Notifications {#simulate}

**Simulate Notifications**, at the bottom of the dialog, shows what would happen when the rule fires, also for a rule not saved yet. Nothing is stored.

![Notification Simulation](../../img/ui_guide/ui-traffic_rules-simulate.png "What the alert of the rule would do")

It names the alert (e.g. "Interface Rule Threshold Crossed") with the severity and the tags selected in the dialog, and says if it is stored in the alerts database, if it opens or updates an issue and which recipients would be notified. If no recipient is set, it links to the notification policy page. See [Alerts](/ui_guide/alerts/alerts_list.md) for the alerts raised.

### Edit {#edit}

The pencil button of a row opens the same dialog, titled **Edit traffic rule**, with the fields of the rule. It opens on the **Alert** step (limit, hours, severity and tags, the fields changed most often); click **Target** or **Measure** at the top to change the other ones. **Save** works from any step. The table is refreshed and the toast "Traffic rule saved" appears. This action needs at least one rule, so it is not shown in the screenshots above.

### Delete {#delete}

The trash button of a row asks for confirmation ("Delete the rule on ...? Its active alert, if any, will be closed"). Confirming removes the rule and closes its open alert, with the toast "Traffic rule deleted". If the rule no longer exists (deleted by another user), the toast asks you to reload the page.

::: warning
Deleting a rule cannot be undone: add it again to get its alerts back.
:::

## Related Pages {#related-pages}
- [Alerts](/ui_guide/alerts/alerts_list.md): the alerts raised when a rule crosses its limit
- [Host Pools](/ui_guide/if_stats/host_pools.md): pools you can monitor with a rule
- [VLANs](/ui_guide/if_stats/vlans.md): VLAN traffic you can monitor with a rule
- [Preferences](/ui_guide/admin/preferences.md): enable the timeseries some rule types need
