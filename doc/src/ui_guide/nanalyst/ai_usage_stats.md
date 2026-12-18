---
title: "Usage Stats: nAnalyst LLM Usage, Tokens and Cost Monitoring"
description: "See how many calls and tokens nAnalyst and the AI features send to LLM providers, per model and per user, and what they cost."
outline: [2, 3]
tab_param: tab
tabs: ["usage|Usage", "prices|Model prices"]
---

# Usage Stats {#ai-usage-stats}

Shows how much the nAnalyst AI assistant and the other AI features use the LLM providers (Anthropic, OpenAI, local models...): number of calls, tokens, response time and, if you set model prices, the cost. It answers: "who uses the AI, with which model, and how much does it cost?"

| | |
|---|---|
| **Menu** | nAnalyst › Usage Stats |
| **URL** | `/lua/pro/ai_stats.lua` |
| **Available since** | ntopng 7.0 |
| **License** | nAnalyst license |
| **Requirements** | Flows dump to ClickHouse enabled (`-F clickhouse`); not available on the System interface. The **Model prices** tab, the cost figures and the **User** filter are for administrators only |

::: info
The menu entry is not available without the flows dump to ClickHouse and the nAnalyst license. The page lists only calls that were made in the chosen time range: with no calls it shows "No LLM calls in this time range".
:::

![Usage Stats](../../img/ui_guide/ui-ai_usage_stats.png "Usage tab, time range of one year")

## What You See {#what-you-see}

The page has two tabs, **Usage** and **Model prices** (the second one only for administrators). The **Usage** tab opens on the last day.

### Toolbar {#toolbar}

A time range picker and up to three filters (see [Time Range](#time-range) and [Filters](#filters)). Every change reloads all the figures below.

### Key Figures {#key-figures}

First row:

Total LLM Calls
: Number of requests sent to the LLM providers.

Total Tokens
: Tokens sent and received (tokens are the pieces of text the model reads and writes; providers charge per token).

Average Response Time
: Average time the provider took to answer.

Unique Chats
: Number of different nAnalyst conversations that made calls.

Second row (administrators only, costs come from the [Model prices](#tab-prices) tab):

Total Cost
: Input Cost plus Generation Cost.

Input Cost
: Cost of the tokens sent to the model (prompt tokens).

Generation Cost
: Cost of the tokens the model wrote back (completion tokens).

Tool Usage Cost
: Estimated cost of the calls that nAnalyst makes to run its tools (the **Tool Followup** calls), at the average price per token of the range. This cost is already included in the other costs.

A model with no price counts as $0.00.

### Token Breakdown {#token-breakdown}

Prompt Tokens (sent to the model) against Completion Tokens (written by the model), with the amount and the percentage of the total. Usually most tokens are prompt tokens, because every call carries the conversation and the tool results.

### Call Type Breakdown {#call-type-breakdown}

Number of calls for each type, with a bar proportional to the largest one:

| Type | Meaning |
|---|---|
| User Question | The first call made for a question of the user |
| Tool Followup | A call that sends the result of a tool back to the model |
| Final Response | The call that produces the answer shown to the user |
| Retry | A call repeated after a failure (shown only when it happened) |

### By model {#by-model}

One row per provider and model. Columns: Provider, Model, Calls, Prompt Tokens, Completion Tokens, Total Tokens, Avg Response, Max Response and, for administrators, Input Cost, Generation Cost and Total Cost. Click a column title to sort.

### By user {#by-user}

One row per user: User, Calls, Total Tokens, Prompt Tokens, Completion Tokens, Unique Chats, Avg Response and Token Share (the share of all tokens used by that user, with a bar).

![By user](../../img/ui_guide/ui-ai_usage_stats-by-user.png "Cost cards, breakdowns and the two tables (user names hidden)")

Both tables have the standard table tools above them: rows per page, column chooser, refresh, show or hide columns, and a search box.

## What You Can Do With It {#what-you-can-do}

- Find the most expensive model: sort **By model** by Total Cost.
- Find who uses the AI most: sort **By user** by Total Tokens or look at Token Share.
- Check a spike: pick **Last Hour** and compare the Call Type Breakdown with the previous day.
- Keep costs correct: add the price of every model you use in the **Model prices** tab.

## Time Range {#time-range}

![Time range presets](../../img/ui_guide/ui-ai_usage_stats-time-presets.png "Time range presets")

The first list has the presets **Last Hour**, **Last 6 Hours**, **Last Day**, **Last Week**, **Last Month** and **Custom**. Next to it are the start and end dates: edit them (Custom) and press **Apply**. The refresh button reloads the data of the same range. The range is kept in the page address, so you can share or bookmark it.

## Filters {#filters}

![Provider filter](../../img/ui_guide/ui-ai_usage_stats-provider-filter.png "Provider filter")

| Filter | Meaning |
|---|---|
| **Provider** | Only calls to one provider (e.g. Anthropic, Local LLM, a custom provider). |
| **Model** | Only calls to one model. Lists the models of the chosen provider; changing the provider clears the model. |
| **User** | Only calls of one user. Administrators only. |

A filter is shown only when there is more than one value to choose from. The filters apply to the key figures, the breakdowns and both tables. When the combination has no calls the page shows the empty message: choose a wider range or clear the filters.

## Model prices Tab {#tab-prices}

Administrators only. The price per million tokens of each model, used to compute all the costs of the **Usage** tab.

![Model prices](../../img/ui_guide/ui-ai_usage_stats-prices.png "Model prices tab")

Columns: **Actions**, **Provider**, **Model**, **Input Price (1M Tokens)**, **Output Price (1M Tokens)** and **Updated At** (the day of the last change). Without prices the table shows "No model prices yet: add one to see the costs of the LLM calls".

## Actions {#actions}

### Add model price {#add-model-price}

The button at the top right of the **Model prices** tab. It is disabled for non-administrators ("Only administrators can change the model prices").

![Add Model Price](../../img/ui_guide/ui-ai_usage_stats-add-price.png "Add Model Price dialog filled with an example")

| Field | Meaning | Example |
|---|---|---|
| Provider | Anthropic, OpenAI or Local LLM | OpenAI |
| Model | A model already seen in the usage history of the provider, or **Custom model name** to type any name | my-custom-model |
| Input Price (1M Tokens) | US dollars for one million prompt tokens | 1.00 |
| Output Price (1M Tokens) | US dollars for one million completion tokens | 4.00 |

**Save** stays disabled until a provider and a model are set. On save the price appears in the table and every cost of the **Usage** tab is recalculated. If the provider and model are already in the table, a toast says "This provider/model combination is already registered". For Local LLM a note says that local models usually have no API cost. **Cancel** closes the dialog without saving.

### Row actions {#row-actions}

Each row of the prices table has a split button: the main part edits the price, the arrow opens the menu.

![Row actions](../../img/ui_guide/ui-ai_usage_stats-row-actions.png "Row actions menu with Delete")

### Edit {#edit-price}

![Edit Model Price](../../img/ui_guide/ui-ai_usage_stats-edit-price.png "Edit Model Price dialog")

Provider and Model are fixed (greyed); change the two prices. **Save** is enabled only when a price changed. The new prices apply to the costs of the whole range shown, also for calls made in the past.

### Delete {#delete-price}

![Delete Model Price](../../img/ui_guide/ui-ai_usage_stats-delete-price.png "Delete confirmation")

Opens a confirmation. **Delete** removes the price: the cost of that model goes back to $0.00. **Cancel** keeps it.

::: warning
Deleting a price changes the costs shown for all the past calls of that model.
:::

## Related Pages {#related-pages}

- [nAnalyst](/ui_guide/nanalyst/nanalyst.md): the AI assistant whose calls are counted here
- [AI Policy](/ui_guide/nanalyst/ai_policy.md): what the AI features are allowed to do
