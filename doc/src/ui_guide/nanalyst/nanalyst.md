---
title: "nAnalyst: AI Chat Assistant for Network Traffic Analysis"
description: "Ask questions about your flows, hosts and alerts in plain language with the nAnalyst AI chat: network traffic analysis (NTA) and threat investigation without SQL."
outline: [2, 3]
---

# nAnalyst {#nanalyst}

A chat window where you ask questions about your network in plain words, e.g. "Which are the
top 5 applications in the last hour?". nAnalyst runs the queries on the stored flows and alerts
and answers with text, tables and charts. The page answers: "what is going on in my network,
without writing a query or opening ten pages?"

| | |
|---|---|
| **Menu** | nAnalyst › nAnalyst |
| **URL** | `/lua/pro/nanalyst.lua` |
| **Available since** | ntopng 7.0 |
| **License** | nAnalyst license (Enterprise M and up); the tools you can use depend on the edition |
| **Requirements** | Flows dump to ClickHouse (`-F clickhouse`), an AI provider configured, a non-system interface |

::: info
The chat needs an AI provider (a cloud model or a local one). Without it the input box stays
disabled. Add the provider in **Settings** (gear icon of the chat header, opens
Preferences › LLM Providers). See [LLM Setup](/nanalyst/llm_setup.md).
:::

![nAnalyst](../../img/ui_guide/ui-nanalyst.png "nAnalyst chat: history on the left, evidence panel on the right")

## What You See {#what-you-see}

The page has three areas.

- **History** (left): your previous conversations. It is closed or open depending on the last
  time you used it.
- **Chat** (center): a header with buttons and the provider selector, the conversation, and the
  input box at the bottom. A new chat shows "Ask nAnalyst a question" with four suggested
  questions.
- **Investigation Evidence** (right): what nAnalyst did to produce the last answer.

A line under the input box reminds you that nAnalyst can make mistakes: verify critical
information independently.

## What You Can Do With It {#what-you-can-do}

- **Find the top talkers, applications or protocols**: e.g. "List the top talkers by bytes sent in the last 24 hours".
- **Investigate an alert or a flow**: ask "Is this flow suspicious?" from a flow or alert page, and the chat opens with that item as context.
- **Check how the answer was built**: open the Evidence panel to see every tool and query used.
- **Continue an older investigation**: pick a conversation in the History list.
- **Share a conversation**: copy its link with the share button.

## Asking a Question {#asking}

Click the input box, type the question and press **Enter** (or the arrow button). Use plain
English and name a time range ("last hour", "last 24 hours") for better answers. While
nAnalyst works, a "Working" line shows the tool in use, and the arrow turns into a stop button
to cancel. If the model is slow, a warning offers **Retry**.

![Typing a question](../../img/ui_guide/ui-nanalyst-typing.png "A question typed in the input box")

### Suggested Questions {#suggested-questions}

On an empty chat, click one of the four suggested questions to put it in the input box (it is
not sent until you press Enter). They are disabled while a request is running or when no
provider is configured.

### Answers and Errors {#answers}

An answer can contain text, tables and charts, and under it the **Suggested next steps**:
click a step to put it in the input box. Each reply has buttons to copy it, retry it, and,
when tools were used, the number of tool calls made (click to show them in the Evidence panel).
Your own messages can be edited or re-sent.

If the provider fails, the reply shows the error in red. The example below is a model that
does not exist on the provider: fix the provider in Settings and press retry.

![Provider error](../../img/ui_guide/ui-nanalyst-error.png "An error returned by the AI provider")

## Header Buttons {#header-buttons}

From left to right:

| Button | What it does |
|---|---|
| History (clock) | Opens or closes the History list. |
| Settings (gear) | Opens the LLM provider settings in a new tab. |
| Usage stats (bars) | Opens the AI usage statistics (tokens and cost) in a new tab. |
| Concise mode (flame) | Switches between short, direct answers (on, highlighted) and detailed answers. |
| Chat dump (file) | Available when the chat has messages: opens a dialog to download the chat as a JSON file for support. |
| Tools | Opens the Tools Catalog. |
| Provider | Chooses the AI provider and model used for the next questions. |
| Evidence | Shows or hides the Evidence panel. |
| Source link | Only for chats started from a flow or Wazuh alert: goes back to that item. |
| Share | Only for a saved chat: copies the chat link to the clipboard. |

::: warning
The concise mode, the provider choice and the share button act at once, without confirmation.
Concise mode is saved for your user.
:::

### Tools Catalog {#tools-catalog}

![Tools Catalog](../../img/ui_guide/ui-nanalyst-tools.png "Tools Catalog dialog")

Lists every tool nAnalyst can use. The **nAnalyst** tab shows the built-in tools, the **MCP
Servers** tab the tools of external MCP servers (disabled when there are none). Columns:

Tool
: Name of the tool.

Description
: What it does.

License
: The edition that unlocks it (Community, Enterprise M, L or XL).

Availability
: Whether it is available on this instance or locked by a higher license.

Annotations
: **Read-only** or **Write** (it can change the configuration), **Artifact** (produces a chart), **ClickHouse** (needs ClickHouse).

Search, page size and column selection work as in other tables. Close it with **Close**.
See [Tools and Licensing](/nanalyst/tools_and_licensing.md).

### Provider Selector {#provider-selector}

![Provider selector](../../img/ui_guide/ui-nanalyst-provider.png "Provider selector open")

Shows the provider and model in use. Click it to choose another configured provider; the choice
applies to the next question and cannot be changed while a question is running.

### Chat Dump {#chat-dump}

![Chat dump](../../img/ui_guide/ui-nanalyst-debug.png "Chat Debug Dump dialog")

The dialog explains that the dump is for troubleshooting and should be sent to the ntop
support team. **Download JSON** saves the whole conversation on your computer; **Close**
dismisses it. The button is disabled on an empty chat.

## History {#history}

Every conversation is saved for your user. The list shows its title (the first question),
the icon of the provider used, and a pin for pinned chats, which stay on top.

![Filtered history](../../img/ui_guide/ui-nanalyst-filter.png "History filtered by Live Flows")

- **New Chat**: starts an empty conversation.
- **Filters**: **All**, **Live Flows** (chats started from an active flow), **Historical**
  (chats about stored flows) and **nAnalyst** (chats started here).
- **Open a chat**: click it. The list shows "No Conversations Yet" when it is empty.
- **Row buttons** (shown when the mouse is over the row): **Pin** or **Unpin** the chat,
  **Rename** it (a small box asks for the new title, **Save** or **Cancel**), **Delete** it.

::: warning
Delete removes the conversation for good. These row buttons were not used on the test instance
and are described from the code.
:::

## Investigation Evidence Panel {#evidence}

Shows how the answer was built, so nothing is a black box. Open it with **Evidence** (the
badge counts the tool calls) or with the tool-calls button of a reply, and close it with the X.

- **Evidence** tab: each tool called, its parameters and its result; for database queries you
  can run the SQL again. A link at the top jumps back to the question that produced it.
  "No evidence for this message" appears when the reply needed no tool.
- **Artifacts** tab: the charts and other items generated in the conversation. "No artifacts"
  appears when there are none.

![Artifacts tab](../../img/ui_guide/ui-nanalyst-artifacts.png "Artifacts tab of the panel")

## Related Pages {#related-pages}

- [Chat Interface](/nanalyst/chat_interface.md): the same chat explained with answer examples.
- [Tools and Licensing](/nanalyst/tools_and_licensing.md): which tools each edition unlocks.
- [LLM Setup](/nanalyst/llm_setup.md): configure the AI provider.
- [AI Dashboard](/ui_guide/dashboard/ai_dashboard.md): build dashboards by describing them to nAnalyst.
