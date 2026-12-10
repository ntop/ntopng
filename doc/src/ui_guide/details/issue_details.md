---
title: "Issue Details: One Network Problem, Its Alerts and Timeline"
description: "Investigate one issue (a group of related alerts) in the NDR and threat detection workflow: summary, timeline, alerts over time, conversations and actions."
outline: [2, 3]
---

# Issue Details {#issue-details}

The full page of one issue (a problem that groups many related alerts of a host or flow). It answers "what is happening, since when, who is involved, and what was done about it?", and lets you acknowledge, assign, suppress or resolve it.

| | |
|---|---|
| **Menu** | Alerts › Issues, then the issue (**Open Issue Page** in the row menu, or the full-page button of the side panel) |
| **URL** | `/lua/pro/issue_details.lua?issue_id=<id>` |
| **Available since** | ntopng 7.2 |
| **License** | Enterprise XXL |
| **Requirements** | Issues enabled (Experimental Features), a user allowed to see alerts |

::: info
Without the license, the feature enabled or the permission to see alerts, ntopng redirects to the home page.
:::

![Issue Details](../../img/ui_guide/ui-issue_details.png "Issue Details of an open issue")

## What You See {#what-you-see}

The path at the top (**Issues / #id name**) goes back to the [Issues](/ui_guide/alerts/issues.md) list. Cards:

Header
: Severity, issue number and name, the host involved with its role (e.g. **Attacker**), the status (**Open**, resolved...) and flags such as **Suppressed** or the auto-resolve hourglass. Below it the description of the **Last alert** and what the alert type means. On the right, the action buttons.

Summary
: **Open Since**, **Last Seen**, **Duration**, **Resolution Policy** (when an open issue is closed by itself if no new alert arrives), number of **Alerts**, total **Score** (risk level), **Interfaces** (each links to its alerts), **Peers** (other hosts of the flows), **Tags**, **Assignee**. **Reopened**, **Acknowledged** and **Suppressed** lines appear only when they apply.

Timeline
: Everything that happened to the issue (opened, escalated, acknowledged, assigned, resolved, reopened...) with time and user, and the comments. Type a note in the box and press **Comment** to add one.

Alerts over Time
: A small chart of how many alerts the issue raised in the period.

Conversations
: Only for flow issues. The alerts by client to server pair, with a bar for their number. Click one to open those alerts in the Alert Explorer.

Other Open Issues
: Other open issues of the same host and of its first peers. Click one to open it.

Latest Alerts (up to 20)
: A table with the most recent alerts of the issue: time, end, score, flow (flow issues), description, other alerts on the same flow and application.

![Latest Alerts](../../img/ui_guide/ui-issue_details-signals.png "Latest alerts of the issue")

## What You Can Do With It {#what-you-can-do}

- **Understand the problem**: read the last alert, the summary and the chart. E.g. a steep chart end means the problem is getting worse.
- **Follow the work**: use the timeline and comments to tell your team what you did.
- **Find the other side**: **Conversations**, **Peers** and **Other Open Issues** show who else is affected.
- **See the alerts**: **Alerts** (header button) opens the Alert Explorer filtered on this issue.

## Actions {#actions}

None of these buttons asks for a license other than the page's. Dialogs are shown only for an open issue where noted. Nothing is saved until you confirm.

| Button | When | What it does |
|---|---|---|
| **Alerts** | Always | Opens the Alert Explorer with the alerts of this issue. |
| **Acknowledge** | Open, not yet acknowledged | Marks the issue as seen by you, at once, and adds it to the timeline. |
| **Assign** | Always | Opens the [Assign](#assign) dialog. |
| **Change Severity** | Open | Opens the [Change Severity](#change-severity) dialog. |
| **Suppress** | Open | Opens the [Suppress](#suppress) dialog. |
| **Resolve** | Open | Opens the [Resolve](#resolve) dialog. |
| **Reopen** | Resolved | Reopens the issue, at once. |
| **Disable** | Flow and host issues | Opens the [Exclude Check](#disable) dialog. |

### Assign {#assign}

![Assign](../../img/ui_guide/ui-issue_details-assign.png "Assign Issue dialog")

| Field | Meaning | Example |
|---|---|---|
| **Users** | One or more users in charge. Leave empty to unassign. | `admin` |

On **Assign** the users appear in the **Assignee** line and in the timeline.

### Change Severity {#change-severity}

![Change Severity](../../img/ui_guide/ui-issue_details-severity.png "Change Severity dialog")

| Field | Meaning | Example |
|---|---|---|
| **Severity** | The new severity. | Critical |

A higher severity escalates the issue and notifies the recipients of issues. Alerts more severe than the one you chose still raise it again.

### Suppress {#suppress}

![Suppress](../../img/ui_guide/ui-issue_details-suppress.png "Suppress Issue dialog")

| Field | Meaning | Example |
|---|---|---|
| **Duration** | Hide the issue from the open problems for 1 hour, 4 hours, 1 day or 1 week. | 1 day |

After the time the issue is shown again.

### Resolve {#resolve}

![Resolve](../../img/ui_guide/ui-issue_details-resolve.png "Resolve Issue dialog")

| Field | Meaning | Example |
|---|---|---|
| **Resolution** | **Resolve only**: a new alert reopens the issue. **Add to the expected servers** (unexpected server issues): the server becomes expected in the Network Configuration. **Exclude the host**: no more alerts of this type for this host. **Disable the check**: no more alerts of this type for every host. The last three are for administrators and for flow and host issues. | Resolve only |
| **Comment** | Optional, added to the timeline. | Known NTP server |

### Exclude Check {#disable}

![Exclude Check](../../img/ui_guide/ui-issue_details-disable.png "Exclude Check dialog")

The same dialog as in the Alert Explorer. Choose **Any host (disable check)** or only this host. **Delete Alerts** also removes the alerts already stored.

::: warning
Excluding a check stops it from running and can delete stored alerts. It can be undone in Settings › Alert Exclusions.
:::

## Related Pages {#related-pages}

- [Issues](/ui_guide/alerts/issues.md): the list of all issues, with filters and the side panel.
- [Alerts](/ui_guide/alerts/alerts_list.md): the single alerts the issue is built from.
