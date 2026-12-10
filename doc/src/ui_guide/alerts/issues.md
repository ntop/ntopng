---
title: "Issues: Alert Correlation and Incident Triage for Network Threat Detection"
description: "Group thousands of alerts into a few issues to triage: open, resolved or in history, by problem, host or MITRE ATT&CK tactic, with assign, suppress and resolve."
outline: [2, 3]
---

# Issues {#issues}

The same problem often raises thousands of alerts, e.g. one per connection of a host scanning the
network. An issue groups all the alerts of one problem on one host or device into a single item
with a status (open or resolved), like an incident in a SOC or SIEM. The page answers "what are
the problems on my network right now, how severe are they, and who is dealing with them?".

| | |
|---|---|
| **Menu** | Alerts › Issues |
| **URL** | `/lua/pro/issues.lua` |
| **Available since** | ntopng 7.2 |
| **License** | Enterprise XXL |
| **Requirements** | Issues enabled, alerts enabled, and a user allowed to see alerts |

::: info
The entry is shown only with an Enterprise XXL license, with alerts enabled and with the Issues
feature enabled (experimental, off by default: **Issues** in Settings › Preferences › Alerts).
Without them the page redirects to the home page. When the feature is off, no issue is built and
the notification policies that send *Issues* send the alerts; the issues built before are kept and
shown again when it is turned on.
:::

![Issues](../../img/ui_guide/ui-issues.png "Issues, Open Issues grouped by problem")

## What You See {#what-you-see}

From top to bottom:

- **View tabs**: **Open Issues** (with their number), **Recently Resolved** (resolved in the last
  24 hours) and **History** (every issue in a time range you choose).
- **Grouping tabs**: how the issues are listed (see [Grouping](#grouping)).
- **Time tabs**: **All**, **Last 48h**, **Last 24h**, **Last Hour**. They keep only the issues
  that opened in that period.
- **Active filters**: the filters you set, each one a small button: click it to remove it. **Clear
  filters** removes them all.
- **Heatmap**: one square per time slot and severity (from Warning up to Emergency, depending on
  the minimum severity set in Preferences), darker when more issues were opened, reopened or
  escalated in that slot. Hover a square for the number of issues.
- **Filters panel** (left): the issues counted by **Family** (the kind of entity: flow, host,
  interface, system, user...), **Severity**, **Category**, **Problem**, **MITRE Tactic**,
  **Assignee**, **Tag**, and, in **Open Issues**, **Suppression** and **Resolved** (how the issue
  will be resolved). Click a value to filter, click it again to remove the filter. Counts follow
  the filters you already set. Long lists (problems, tags) show the first values and a **Other
  problems** / **Other tags** link for the rest.
- **Results** (right): the groups or the issues, see below.

| Column | Meaning |
|---|---|
| **Severity** | Highest severity of the issue (Warning, Error, Critical, Emergency). |
| **Id** | Number of the issue. |
| **Problem** | What happened, with the description of the latest alert. Click it to filter on that problem. |
| **Entity** | The host, interface or other entity involved, with its badges (local, attacker, server...). |
| **Tags** | Labels of the entity, e.g. server types. |
| **Status** | Open or Resolved, plus icons for acknowledged, suppressed, reopened and how it will be resolved. |
| **Open Since** / **Last Seen** | When the issue started and when its last alert arrived. |
| **Duration** | How long the issue has been open. |
| **Interfaces** | Interfaces where the alerts were seen. |
| **Alerts** | Number of alerts the issue groups. |
| **Score** | Sum of the score of its alerts: the higher, the riskier. |
| **Peers** | Number of remote hosts involved. |
| **Assignee** | User in charge of the issue. |

## What You Can Do With It {#what-you-can-do}

- **Find the worst problems first**: stay on **Open Issues** grouped **By Problem**, sorted by
  Severity.
- **Find the noisiest hosts**: choose **By Host**.
- **See the attack stages**: choose **By MITRE Tactic** to group issues by MITRE ATT&CK tactic
  (reconnaissance, command and control, exfiltration...).
- **Narrow down**: click values in the Filters panel, e.g. Severity Error and Family Flow.
- **Take ownership**: assign the issue to yourself, then resolve it with a comment.
- **Review the past**: **History** and its date picker show issues of any period.

## Grouping {#grouping}

The tabs next to the view tabs choose how the results are shown. The default is **By Problem**.
A group row shows the number of issues, alerts and the score of the group, with its highest
severity; click it (or the arrow) to open the next level, down to the single issues.

| Tab | Result |
|---|---|
| **By Problem** | One group per problem (e.g. Unexpected DNS server), then its issues. |
| **By Host** | One group per host, then its issues. |
| **By MITRE Tactic** | Tactic, then problem, then host. |
| **Custom** | Up to three levels you choose. |
| **List** | A flat table, one row per issue, with all the columns above. |

![By Host](../../img/ui_guide/ui-issues-by-host.png "Issues grouped by host")

![By MITRE Tactic](../../img/ui_guide/ui-issues-by-mitre.png "Issues grouped by MITRE tactic")

### Custom {#grouping-custom}

![Custom grouping](../../img/ui_guide/ui-issues-custom.png "Custom grouping with two levels")

The **Group By** bar lists the levels. For each level click its name to change the dimension
(Problem, Host, Peer, Severity, Category, Family, MITRE Tactic, Assignee), use the arrows to move
it, the eye to hide it for a moment, and the cross to remove it. **Add level** adds another one
(maximum three). Your choice is kept in the link and remembered for your next visit.

### List {#grouping-list}

![List](../../img/ui_guide/ui-issues-list.png "Issues as a flat list")

One row per issue, sortable, with a search box, the page size and a column chooser. The first
column has the actions of the issue, see [Row Actions](#row-actions).

![Expanded group](../../img/ui_guide/ui-issues-group-expanded.png "A group opened to show its issue")

![A filter set](../../img/ui_guide/ui-issues-filter.png "Filter Family: Flow, with its active filter button")

![Last 24h](../../img/ui_guide/ui-issues-last-24h.png "Only the issues opened in the last 24 hours")

## How Issues Work {#how-issues-work}

An issue is either *Open* or *Resolved*. Its alerts are called *signals*: they are still stored
and shown in the [Alerts Explorer](/ui_guide/alerts/alerts_list.md), each linked to its issue.
Only alerts at least as severe as **Issues Minimum Severity** (Settings › Preferences › Alerts,
*Warning* by default) open or reopen an issue; less severe alerts still update the issues already
open. At most **Issues Maximum Open** issues (same page, 50000 by default) are open at the same
time: above it no new issue is opened, the alerts are still stored and a warning is logged. Open
issues are kept in memory, so raise it with care.

### How Alerts Are Grouped {#how-alerts-are-grouped}

Alerts of the same type and on the same entity belong to the same issue:

- Host, interface, network, SNMP, system and the other alerts are grouped by
  alert type and entity (e.g. the host, or the interface), and by alert subtype
  when the alert has one.
- Flow alerts are grouped by alert type and by the host the alert is about: the
  attacker when known, otherwise the victim, otherwise the server. The other
  hosts of the flows are the *peers* of the issue (their number and a sample are
  shown). A flow with several alerts is a signal of an issue for each of its
  alert types.

The severity of an issue is the highest severity of its signals: when it is
raised the issue is *escalated*. The score of an issue is the sum of the scores
of its signals: a problem that keeps happening scores more than a single alert of
the same severity.

### How Issues Are Resolved {#how-issues-are-resolved}

Each alert type resolves its issues in one of these ways:

- **When the alert ends**: alerts that are engaged (e.g. thresholds) resolve the
  issue when the last engaged alert of the issue is released. An alert released
  only because it was engaged for too long, or because ntopng was restarted, does
  not resolve the issue unless it is not engaged again within a few minutes.
- **After 24 hours without alerts**: alerts that have no duration (e.g. flow
  alerts) resolve the issue when no signal is received for 24 hours.
- **Only by a user**: alerts that indicate a compromise are never resolved
  automatically. These are *Malware Host Contacted*, *Malicious Fingerprint*,
  *Malicious SHA1 Certificate*, *Data Exfiltration*, *DNS Data Exfiltration*,
  *Lateral Movement*, *Web Mining* and *Local Host Blacklisted*.

In the issues list and in the details, an open issue shows how it is resolved: a
*Manual* badge when only a user can resolve it, otherwise an icon whose tooltip tells
it is resolved automatically when its alert ends (spinner icon) or at what time, if no
new alert arrives (hourglass icon). The *Resolved* filter shows the open issues
resolved in each way: select *Only by a user* for the issues waiting for a user.

A new signal within *Issues Reopen Window* (in *Settings > Preferences >
Alerts*, 60 minutes by default, from 5 minutes to 24 hours) of the resolution
reopens the issue instead of opening a new one, so that flapping problems are
tracked as one issue. The reopened issue keeps its history: severity (the
highest reached), assignee, suppression, first seen and counters. The resolved
issues are kept in memory for this time: a longer window takes more memory.

Informational alerts that do not report a problem (e.g. *User Activity*,
*Process Notification*, *List Download Succeeded*, *Cloud Reconnected*,
*Shell Script Executed*, *Fail2Ban Executed*, *Network Discovery Executed*)
do not open issues. Neither do some alerts raised for each flow when an alert of
the hosts already reports the same problem, this includes for example
*Obsolete non-PQC Flow* (see *Obsolete non-PQC Host*).

Issues are tracked per ntopng instance, across all its interfaces.

## Open Issues, Recently Resolved and History {#views}

**Open Issues** lists the problems still active. A resolved issue leaves this view. If a new alert
of the same problem arrives within the reopen window (Preferences › Alerts), the issue is
reopened.

![Recently Resolved](../../img/ui_guide/ui-issues-recent.png "Recently Resolved tab")

**Recently Resolved** shows what was resolved in the last 24 hours, e.g. to check a fix held.
On a group, the actions available here are **Assign**, **Reopen** and **Comment**.

![History](../../img/ui_guide/ui-issues-history.png "History tab with its date picker")

**History** shows every issue, open or resolved, in the chosen period (**Last Day** by default,
also week, month, year or a custom range). The **Suppression** and **Resolved** filters apply to
open issues only and are not shown here.

## Actions {#actions}

### Resolve All {#resolve-all}

The **Resolve All** button (in **Open Issues** only) resolves every open issue that matches the
filters you set, on all the pages of results.

![Resolve All](../../img/ui_guide/ui-issues-resolve-all.png "Resolve All Issues confirmation")

The dialog says how many issues will be resolved. Type an optional comment (added to the timeline
of each issue) and click **Resolve All**; **Cancel** closes it without changes. The recipients of
the issues are notified of each resolution.

::: warning
With no filter set, **Resolve All** resolves all the open issues. Set the filters first and check
the number in the dialog.
:::

### Row Actions {#row-actions}

In the **List**, and for each issue in a grouped view, the first column has two buttons: the
magnifier opens the issue in a side panel, the arrow opens the menu.

![Row actions](../../img/ui_guide/ui-issues-row-actions.png "Menu of the actions of an issue")

| Action | What it does |
|---|---|
| **Issue Details** (magnifier) | Opens the issue in a side panel, see [Issue Details](#issue-details). |
| **Open Issue Page** | Opens the full page of the issue, see [Issue Details](/ui_guide/details/issue_details.md). |
| **Alerts** | Opens the Alerts Explorer with the alerts of this issue. |
| **Acknowledge** | Marks the issue as seen by you, at once (no dialog). |
| **Assign** | Opens the Assign dialog. |
| **Change Severity** | Opens the Change Severity dialog. |
| **Suppress** | Opens the Suppress dialog. |
| **Resolve** | Opens the Resolve dialog. |
| **Reopen** | Reopens a resolved issue, at once (no dialog). |

An action that does not apply stays in the menu, greyed out, with the reason as a tooltip: e.g.
**Reopen** for an open issue, or **Resolve**, **Suppress** and **Change Severity** for a resolved
one. **Acknowledge** and **Reopen** act at once, when you click them, and add an event to the
timeline of the issue.

### Issue Details {#issue-details}

![Issue details](../../img/ui_guide/ui-issues-card.png "Issue details in the side panel")

The side panel has the issue in short: its status, the same actions as the menu, a summary (open
since, last seen, duration, how it will be resolved, alerts, score, interfaces, peers, tags,
assignee), a chart of the alerts over time, the conversations (client to server) behind it and
the other open issues of the same hosts. Use the buttons at the top to open it as a [full page](/ui_guide/details/issue_details.md) or
to close it.

### Assign {#assign}

![Assign](../../img/ui_guide/ui-issues-assign.png "Assign Issue dialog")

| Field | Meaning | Example |
|---|---|---|
| **Users** | One or more users in charge of the issue. Leave it empty to unassign. | `admin` |

On **Assign** the user appears in the **Assignee** column and in the **Assignee** filter.

### Change Severity {#change-severity}

![Change Severity](../../img/ui_guide/ui-issues-severity.png "Change Severity dialog")

| Field | Meaning | Example |
|---|---|---|
| **Severity** | The new severity of the issue. | Critical |

A higher severity escalates the issue and notifies its recipients. Alerts more severe than the
one you chose still raise it again.

### Suppress {#suppress}

![Suppress](../../img/ui_guide/ui-issues-suppress.png "Suppress Issue dialog")

| Field | Meaning | Example |
|---|---|---|
| **Duration** | Hide the issue from the open problems for 1 hour, 4 hours, 1 day or 1 week. For an already suppressed issue there is also **Remove the suppression**. | 1 day |

After the time the issue is shown again. The **Suppression** filter lists the suppressed ones.

### Resolve {#resolve}

![Resolve](../../img/ui_guide/ui-issues-resolve.png "Resolve Issue dialog for a flow issue")

| Field | Meaning | Example |
|---|---|---|
| **Resolution** | **Resolve only**: a new alert reopens the issue. **Add to the expected servers**: for "Unexpected server" issues, adds the servers to the Network Configuration so they are no longer unexpected. **Exclude the host**: no more alerts of this problem for this host. **Disable the check**: no more alerts of this problem for every host. The last three are for administrators and for flow and host issues only. | Resolve only |
| **Comment** | Optional, added to the timeline of the issue (with an exclusion, it is also the label of the exclusion). | Known NTP server, reported to the owner |

On **Resolve** the issue moves to **Recently Resolved**. An exclusion can be undone in Settings ›
Alert Exclusions, a disabled check in Settings › Checks.

::: warning
**Disable the check** stops the alerts of that problem for every host, not only this one.
:::

### Actions on a Group {#group-actions}

Each group row has a menu button with actions on all its issues at once.

![Group menu](../../img/ui_guide/ui-issues-group-menu.png "Menu of a group")

The actions are the same as the row ones (**Acknowledge**, **Assign**, **Change Severity**,
**Suppress**, **Resolve**, **Reopen**) plus **Comment**, and depend on the view: for instance,
**Reopen** only in **Recently Resolved** and **History**. Each opens a dialog that says how many
issues it applies to and takes an optional comment (required for **Comment**), added to every
issue changed.

![Group dialog](../../img/ui_guide/ui-issues-group-dialog.png "Assign applied to the 7 issues of a group")

Issues the action does not apply to (e.g. already resolved) are skipped. A group of too many
issues must be narrowed down with the filters first.

## Related Pages {#related-pages}

- [Alerts](/ui_guide/alerts/alerts_list.md): the single alerts the issues are built from.
- [Alerts concepts](/basic_concepts/alerts.md): how alerts, severity and score work.
