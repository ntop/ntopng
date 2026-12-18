---
title: "Usage Audit: AI Audit Log of nAnalyst and AI Actions"
description: "Audit log of every action done by the nAnalyst AI agent and by users from the AI features: who did what, when, with which tool, for security review and accountability."
outline: [2, 3]
filter_syntax: value
filters: ["username|User|", "triggered_by|Triggered By|llm=LLM Agent;user=Direct User Action", "tool_name|Tool|"]
---

# Usage Audit {#ai-audit}

The AI audit log lists the actions done by the nAnalyst AI agent (LLM agent) and by users from the AI features (policies, alert exclusions, pipelines, dashboard generation). It answers: "who asked the AI to do what, and when?", so you can review AI activity for security and accountability.

| | |
|---|---|
| **Menu** | nAnalyst › Usage Audit |
| **URL** | `/lua/pro/ai_audit.lua` |
| **Available since** | ntopng 7.0 |
| **License** | Enterprise L and up, with the nAnalyst license |
| **Requirements** | Flows dump to ClickHouse (`-F clickhouse`), administrator user, a non-system interface |

::: info
The log is stored in ClickHouse, so the menu entry is hidden when flows are not dumped to ClickHouse or when the nAnalyst license is missing. Only administrators can read the data. The page title in the browser is "Usage Audit"; the table is the "AI Audit Log".
:::

![Usage Audit](../../img/ui_guide/ui-ai_audit.png "Usage Audit: AI actions of the last months, newest first")

## What You See {#what-you-see}

A short description, a time range selector, and a table of actions, newest first. The table shows at most the 500 most recent actions of the chosen time range, with 10 rows per page by default (change it with the rows selector above the table).

| Column | Meaning |
|---|---|
| **Timestamp** | When the action happened. Default sort: newest first. |
| **User** | The ntopng user the action belongs to. |
| **Triggered By** | **LLM Agent** (orange badge): the AI decided to call the tool while answering. **Direct User Action** (grey badge): the user did it from the GUI (e.g. creating a policy). |
| **Tool** | What was called, e.g. `dashboard_generate`, `Create AI Policy`, or a tool of an external MCP server (`mcp:<server>/<tool>`). A readable name is shown when ntopng knows the tool, otherwise the raw tool name. |
| **Action** | A short description of the action, e.g. "MCP call to ..." or `generate_widgets`. |
| **Content** | The parameters of the action (e.g. the request typed by the user), in a small fixed-width font. Empty content shows a dash. Hover a long value to read it in a tooltip. |

When there is no action in the range (or the filters exclude everything), the table says "No AI actions in this time range: choose a wider range or clear the filters".

## What You Can Do With It {#what-you-can-do}

- Review what the AI did on your network: set a time range and read the table from the top.
- Find the actions of one person: choose the user in the **User** filter.
- Separate automatic from manual: use **Triggered By** to see only **LLM Agent** calls or only **Direct User Action** entries.
- Check how often an external service (MCP server) was called: choose it in the **Tool** filter.
- Sort by any column except Content: click the column title.

## Actions {#actions}

The page has no row actions menu, no add or edit buttons and no detail dialog: it is a read-only log. Every control is described below.

### Time Range {#time-range}

![Time range](../../img/ui_guide/ui-ai_audit-time-range.png "Time range presets")

The selector offers **Last Hour**, **Last 6 Hours**, **Last Day**, **Last Week**, **Last Month** and **Custom**. The default is **Last Day**, so a page with no AI activity in the last 24 hours is empty: choose a wider range first. The refresh button next to **Apply** reloads the data.

### Custom Range {#date-picker}

![Date picker](../../img/ui_guide/ui-ai_audit-date-picker.png "Calendar and time of the end of the range")

Click the begin or end date to open a calendar with hour and minute fields, pick the values and press **Apply**. The filters (users and tools) are rebuilt for the new range, so they only list what exists in it.

### User Filter {#user-filter}

![User filter](../../img/ui_guide/ui-ai_audit-user-filter.png "User filter: users with actions in the range")

Lists the users that have at least one action in the range. **All** removes the filter.

### Triggered By Filter {#triggered-filter}

![Triggered By filter](../../img/ui_guide/ui-ai_audit-triggered-filter.png "Triggered By filter")

**All**, **LLM Agent** or **Direct User Action**.

### Tool Filter {#tool-filter}

![Tool filter](../../img/ui_guide/ui-ai_audit-tool-filter.png "Tool filter: tools used in the range")

Lists the tools used in the range. Type in the box at the top of the menu to find one in a long list.

### Table Toolbar {#table-toolbar}

- **Rows per page**: how many rows per page (10 by default).
- **Reset Columns Size** (columns icon): restores the default column widths after you resized them.
- **Refresh** (arrows icon): reloads the table.
- **Visible Columns** (eye icon): a list of switches to show or hide each column.
- **Search**: filters the rows of the loaded range by text.

::: tip
The filters, the search box and the pages work on the loaded rows (up to 500). For a long history, narrow the time range instead of paging.
:::

## Related Pages {#related-pages}
- [nAnalyst](/ui_guide/nanalyst/nanalyst.md): the AI chat whose tool calls are logged here.
