---
title: "AI Dashboard: Build Network Analytics Dashboards in Plain Language"
description: "Create custom dashboards of flows, alerts and Wazuh SIEM data by describing them in plain language to the nAnalyst AI, or by writing the query yourself."
outline: [2, 3]
tab_param: tab
tabs: ["my_dashboards|My Dashboards", "create_dashboard|Create Dashboard"]
---

# AI Dashboard {#ai-dashboard}

Your own dashboards of charts and tables built on the stored flows and alerts. Describe a chart
in plain words, e.g. "top 10 talkers by bytes in the last hour", and the nAnalyst AI builds it
for you; or build it by hand with a query. The page answers: "can I get my own view of the
traffic, without asking for a new report?"

| | |
|---|---|
| **Menu** | Dashboard › AI Dashboard |
| **URL** | `/lua/pro/ai_dashboard.lua` |
| **Available since** | ntopng 7.0 |
| **License** | Enterprise XL and up; an nAnalyst AI provider to generate widgets from a description |
| **Requirements** | Flows dump to ClickHouse (`-F clickhouse`), administrator user |

::: info
Building widgets from a description needs an AI provider configured in the nAnalyst settings.
Without it you can still add widgets by hand, writing the query yourself.
:::

![AI Dashboard](../../img/ui_guide/ui-ai_dashboard.png "My Dashboards tab, before choosing a dashboard")

## What You See {#what-you-see}

The page has two tabs, **My Dashboards** and **Create Dashboard**. A dashboard is a named set of
widgets (charts, tables, single numbers) laid out on a 12-column grid.

## What You Can Do With It {#what-you-can-do}

- **Answer a recurring question in one click**: e.g. a dashboard with "Table of the most recent
  Wazuh alerts" and "Pie chart of alert severity distribution" for the morning SOC check.
- **Build a chart without SQL**: describe it to nAnalyst, review the result, add it.
- **Fine-tune a query**: use **Revise with nAnalyst** on a widget, e.g. "only count TCP flows",
  or edit the SQL yourself.
- **Look at another period**: change the time range and every widget reloads.

## My Dashboards Tab {#tab-my-dashboards}

The page explains itself: "No dashboards yet. Create one from the Create Dashboard tab." is
shown until the first dashboard is saved.

### Select a Dashboard {#select-dashboard}

![Dashboard list](../../img/ui_guide/ui-ai_dashboard-select.png "The list of saved dashboards")

Open **Select a dashboard** and choose one (type to search). The widgets load with the time
range chosen below.

![Dashboard with a widget](../../img/ui_guide/ui-ai_dashboard-widgets.png "A dashboard with one bar chart")

Each widget has a title and an info icon: hover it to read the query of the widget, click it to
copy the query.

### Time Range {#time-range}

![Time range](../../img/ui_guide/ui-ai_dashboard-time-range.png "Time range presets")

Pick a preset (**Last 5 Mins** up to **Last Week**) or type the begin and end dates, then click
**Apply**. The refresh button reloads all the widgets with the same range. The range is also in
the page address, so a link keeps it.

### Filters {#filters}

![Add filter](../../img/ui_guide/ui-ai_dashboard-filters.png "Add Filter dialog")

The **Filters** bar narrows every widget of the dashboard, e.g. only one host or one alert
status.

| Button | Meaning |
|---|---|
| **+** (Add Filter) | Opens the dialog: choose the field, the operator and the value, then **Apply**. **Cancel** closes it. |
| **×** (Remove Filters) | Removes all the filters. |
| History | Lists the filters used recently, to apply one again. |

### Edit Layout {#edit-layout}

![Edit layout](../../img/ui_guide/ui-ai_dashboard-edit-layout.png "Edit layout mode")

The pencil button turns on the edit mode (it becomes a check mark, click it again to finish).
In this mode drag a widget by its grip to move it and drag its lower right corner to resize it.
The new layout is saved automatically (a "Dashboard saved" message appears). Each widget also shows:

- **Edit** (pencil): opens the widget in the Create Dashboard tab to change it.
- **Remove** (trash): asks for confirmation.

![Remove widget](../../img/ui_guide/ui-ai_dashboard-remove-widget.png "Remove widget confirmation")

::: warning
**Remove** deletes the widget from the dashboard right away, without a separate save.
:::

### Delete Dashboard {#delete-dashboard}

![Delete dashboard](../../img/ui_guide/ui-ai_dashboard-delete.png "Delete Dashboard confirmation")

The red trash button next to the pencil asks "Are you sure you want to delete the dashboard?".
Click **Delete** to remove the dashboard and all its widgets, **Cancel** to keep it.

::: warning
A deleted dashboard cannot be restored.
:::

## Create Dashboard Tab {#tab-create-dashboard}

![Create Dashboard](../../img/ui_guide/ui-ai_dashboard-create.png "Create Dashboard tab")

The top bar chooses where the widgets go; below it, on the left, the widgets and the manual
steps, on the right the nAnalyst chat. Until a dashboard is chosen or started, the chat is
disabled ("Pick a dashboard above (or start a new one) to begin generating widgets").

### Select an Existing Dashboard {#select-existing}

![Existing dashboard](../../img/ui_guide/ui-ai_dashboard-select-existing.png "An existing dashboard selected")

Choose a saved dashboard in **Select a dashboard**: its **Current widgets** are listed, with the
edit and remove buttons, and new widgets are added to them.

### New Dashboard {#new-dashboard}

![New dashboard](../../img/ui_guide/ui-ai_dashboard-new-dashboard.png "New Dashboard with a name")

| Field | Meaning | Example |
|---|---|---|
| **Dashboard name** | Name shown in the list. Any text, except the single quote (') | `Weekly SOC Review` |

Click **New Dashboard**, type the name, then add widgets. Nothing is stored until **Save
Dashboard**, which stays disabled until there is a name and at least one new, reviewed widget
(the button explains why while you hover it). On save the dashboard appears in **My Dashboards**.

### Add Widget by Hand {#add-widget}

**Add Widget** opens a four-step guide. The step bar shows where you are, click a finished step
to go back.

1. **Component**: choose the chart type.

   ![Component](../../img/ui_guide/ui-ai_dashboard-component.png "Step 1, Component")

   Timeseries, Bar chart, Pie chart, Bubble chart, Heatmap, Sankey, Chord, Table or Single number.

2. **Configure**: title and units.

   ![Configure](../../img/ui_guide/ui-ai_dashboard-configure.png "Step 2, Configure")

   | Field | Meaning | Example |
   |---|---|---|
   | **Title** | Widget title (required) | `Top Talkers by Bytes` |
   | **Unit** | How values are shown: Number, Bytes, Bits per second, Packets, Flows, Percentage, Milliseconds... | Bytes |
   | **X Axis Title**, **Y Axis Title** | Axis labels, only for charts with axes | `Host`, `Traffic` |

3. **Query**: the ClickHouse query.

   ![Query](../../img/ui_guide/ui-ai_dashboard-query.png "Step 3, Query")

   Write the query; use `$EPOCH_BEGIN$`, `$EPOCH_END$` and `$IFID$` so it follows the time
   range and the interface of the dashboard. **Revise with nAnalyst** asks the AI to change the
   query (needs an AI provider). **Test Query** runs it once; **Preview** unlocks only after a
   successful test.

   ![Test query](../../img/ui_guide/ui-ai_dashboard-test-query.png "Query executed successfully")

4. **Preview**: check the widget and set its size.

   ![Preview](../../img/ui_guide/ui-ai_dashboard-preview.png "Step 4, Preview")

   | Field | Meaning | Example |
   |---|---|---|
   | **Width (columns)** | 2 to 12 of the 12 grid columns | 6 |
   | **Height (rows)** | 2 to 12 rows | 4 |

   **Add to Dashboard** puts the widget in the list of new widgets; **Back** returns to the query.

![Pending widget](../../img/ui_guide/ui-ai_dashboard-pending.png "A new widget, not saved yet")

New widgets are listed under **New widgets (not yet saved)** with the counter of those reviewed,
and the top bar shows "1 widget not saved yet". On each one: the check mark (**Looks good,
mark as reviewed**), edit and remove. **Save Dashboard** is enabled when every new widget is
reviewed.

### Describe It to nAnalyst {#describe-it}

![Describe](../../img/ui_guide/ui-ai_dashboard-describe.png "An example sentence in the chat box")

Click an example (e.g. **Pie chart of alert severity distribution**) or type your own request,
choose the AI model under the box and press Enter or the send arrow. nAnalyst can use the flow
and alert tables, and the Wazuh alerts when Wazuh is connected. It shows its progress, builds
the widget and adds it to the new widgets, where you review it. While it works the send arrow
becomes a stop button. Without an AI provider the arrow is disabled and a hint explains how to
add one.

### Revise a Query with nAnalyst {#revise-query}

On the Query step, **Revise with nAnalyst** turns the chat into "Editing query for &lt;widget&gt;":
describe the change (e.g. "only count TCP flows") and only the SQL changes, not the title or the
layout. The cross in the chat header stops the editing.

### Unsaved Widgets {#unsaved-widgets}

Widgets that are not saved are kept in the browser. The next time you open the tab, the page asks:

![Restore unsaved widgets](../../img/ui_guide/ui-ai_dashboard-restore-draft.png "Restore unsaved widgets dialog")

**Restore** brings them back, **Discard** deletes them. If you leave the tab with unreviewed
changes, an **Unsaved changes** dialog asks to **Discard changes** or **Cancel**.

## Related Pages {#related-pages}

- [nAnalyst](/nanalyst/index.md): the AI assistant, its providers and its settings.
- [Traffic Report](/ui_guide/dashboard/traffic_report.md): ready-made reports, no AI needed.
