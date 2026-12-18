---
title: "Syslog: Collect, Store and Search Log Messages (Log Management)"
description: "Store the syslog messages collected by ntopng in ClickHouse, search them by severity, source, host or text, and choose which messages are kept."
outline: [2, 3]
tab_param: tab
tabs: ["events|Events", "rules|Ingestion Rules"]
---

# Syslog {#syslog}

The syslog messages received by ntopng (from firewalls, servers, IDS, network devices), stored
and searchable next to the network data. It answers "what did my devices log around the time of
this incident?".

| | |
|---|---|
| **Menu** | Alerts › Logs and Integrations › Syslog |
| **URL** | `/lua/pro/syslog_config.lua` |
| **Available since** | ntopng 7.2 |
| **License** | Enterprise XL and up |
| **Requirements** | Flows dump to ClickHouse (`-F clickhouse`), a syslog interface (`-i syslog://<ip>:<port>`), administrator user, **Experimental Features** enabled in **Settings › Preferences › User Interface** |

::: info
This is an experimental page, and it is not available on the System interface. To receive the
messages, add a syslog interface to ntopng and point your devices to it: see
[Syslog Log Ingestion](/advanced_features/syslog.md).
:::

![Syslog](../../img/ui_guide/ui-syslog_config.png "Syslog, Events tab (no message in the selected range)")

## What You See {#what-you-see}

The page has two tabs, **Events** and **Ingestion Rules**. A short description sits under the tabs.

## Events Tab {#tab-events}

The messages stored in the selected time range.

- **Message statistics** (top right): opens the interface charts of messages received and stored.
  It is greyed out until a syslog interface with statistics exists.
- **Time range** (default **Last 2 Hours**), with the **Apply** and refresh buttons.
- **Search box**: looks into every field (message, IP, host, application, facility, severity).
- **Filters** (left): the values found in the range with their message count, grouped by
  **Severity**, **Source IP**, **Hostname**, **Application** and **Facility**.
- **Table**: **Time**, **Severity** (colored badge, red for the most serious), **Source IP**,
  **Hostname**, **Facility**, **Application** and **Message**. With no message in the range it
  says "No syslog message in the selected time range".

### Time Range {#time-range}

Pick a preset (30 minutes up to a year) or click the begin or end date to choose a custom
period, then click **Apply**. Filters and table follow the range.

![Date picker](../../img/ui_guide/ui-syslog_config-range.png "Choosing the begin date of the range")

### Search {#search}

Type text in the search box: the table is filtered half a second after you stop typing, or at
once with Enter. The filters on the left are not narrowed by the search.

![Search](../../img/ui_guide/ui-syslog_config-search.png "Searching all the fields")

### Filters {#filters}

Click a value in the left card to keep only its messages (click it again to remove it). Each
group can be collapsed with its arrow. Active filters appear as removable buttons above the
card, with **Clear filters** to remove them all. The Source IP filter is also set when you come
here from the exporters pages.

### Table Options {#table-options}

The toolbar of the table has the rows per page, the **Visible Columns** menu (show or hide each
column, listed in the picture), and a refresh button. The columns can be sorted by clicking
their title.

![Visible columns](../../img/ui_guide/ui-syslog_config-columns.png "Visible Columns menu")

### Message Details {#message-details}

The **Info** button in the **Actions** column of a row (shown when there are messages) opens
**Syslog Message Details**: time, severity, source IP, hostname, facility, application and the
full message. A message in JSON format is pretty-printed; the others are shown as plain text.

## Ingestion Rules Tab {#tab-rules}

Rules applied before a message is stored. A message is stored when it matches an enabled rule,
unless that rule discards it. Discard rules are checked first. When no rule is enabled, every
message is stored.

![Ingestion Rules](../../img/ui_guide/ui-syslog_config-rules.png "Ingestion Rules tab with the default rule")

| Column | Meaning |
|---|---|
| **Enabled** | A green check when the rule is active |
| **Severity** | The rule matches this level and the more severe ones, e.g. "4 - Warning (or more severe)"; "7 - Debug (any severity)" matches everything |
| **Discard** | A trash icon when matching messages are dropped instead of stored |
| **Source** | Sender address or network, or "(any sender)" |
| **Pattern** | Regular expression on the message, or "(any message)" |
| **Comment** | Free note |

The default rule stores all the messages. Rules are saved for the collector.

## Actions {#actions}

### Add Syslog Rule {#add-rule}

Click **+ Add Syslog Rule** (top right of the Ingestion Rules tab).

![Add Syslog Rule](../../img/ui_guide/ui-syslog_config-add-rule.png "Add Syslog Rule dialog filled with an example")

| Field | Meaning | Example |
|---|---|---|
| **Enabled** | Turns the rule on or off | on |
| **Discard** | Drop matching messages instead of storing them | off |
| **Severity** | Matches this severity and the more severe ones (0 Emergency to 7 Debug) | 4 - Warning |
| **Source** | Sender IP address or network (CIDR), empty for any sender | `10.0.0.0/24` |
| **Pattern** | Regular expression (RE2) the message must match, empty for any message | `Failed password for .*` |
| **Test message** | A sample message to try the pattern: the dialog says if the pattern is valid and whether it matches. Not saved | `Failed password for root from 1.2.3.4` |
| **Comment** | A note shown in the table | `Drop SSH noise from the DMZ` |

Click **Add** to save: the rule appears in the table and applies to the next messages received.
An invalid source or pattern shows an error and nothing is saved.

### Row Actions menu {#row-actions}

The **Actions** button of each rule opens a menu with **Edit** and **Delete**.

![Row actions](../../img/ui_guide/ui-syslog_config-rule-actions.png "Actions menu of a rule")

### Edit Syslog Rule {#edit-rule}

Opens the same dialog filled with the rule; **Edit** saves the changes.

![Edit Syslog Rule](../../img/ui_guide/ui-syslog_config-edit-rule.png "Edit Syslog Rule dialog")

### Delete Syslog Rule {#delete-rule}

Asks for confirmation with the rule comment. **Delete** removes the rule at once.

![Delete Syslog Rule](../../img/ui_guide/ui-syslog_config-delete-rule.png "Delete confirmation")

::: warning
Deleting the default rule, or having only discard rules, changes what is stored: check that at
least one enabled rule keeps the messages you need.
:::

## What You Can Do With It {#what-you-can-do}

- **Investigate an incident**: set the time of an alert and search the logs of the involved
  host, e.g. failed logins on a server.
- **Find noisy devices**: the **Source IP** filter shows which device sends the most messages.
- **Store only what matters**: add a discard rule for debug messages of a chatty device.

## Related Pages {#related-pages}

- [Syslog Log Ingestion](/advanced_features/syslog.md): how to set up the syslog interface and the vendor plugins.
- [Historical Flows](/ui_guide/flows/db_explorer.md): the flows of the same period.
