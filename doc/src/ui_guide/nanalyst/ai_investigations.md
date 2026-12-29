---
title: "Investigations: Scheduled nAnalyst Reports and Checks"
description: "Ask nAnalyst a question once and have it answered again hour or day, with the report sent to an email or chat recipient."
outline: [2, 3]
---

# Investigations {#ai-investigations}

An investigation is a question for nAnalyst that is answered again and again on a schedule, for example "Report the top talkers and the alerts of the day" every morning, or "Did any host contact a blocklisted address?" every hour. Each time, nAnalyst reads your data with its tools, writes a short report, and can send it to a notification recipient. Every report is kept, and you can open it in the nAnalyst chat to ask follow-up questions.

| | |
|---|---|
| **Menu** | nAnalyst › Investigations |
| **URL** | `/lua/pro/ai_investigations.lua` |
| **License** | Enterprise XL, with nAnalyst |
| **Requirements** | Administrator user, flows dump to ClickHouse enabled (`-F clickhouse`), an LLM provider configured |

::: info
An investigation can only **read** your data. It cannot add exclusions, change policies or touch the configuration, whatever the question says.
:::

## What You See {#what-you-see}
A short description, the **Add Investigation** button and a table with one row per investigation.

| Column | Meaning |
|---|---|
| **Actions** | View, Run Now, Edit and Delete. |
| **Name** | Name of the investigation. Click it to open its details. |
| **Runs** | How often it runs: every hour or every day. |
| **Recipient** | Where the report is sent. |
| **Last Run** | When it last ran. |
| **Last Result** | **Completed** or **Failed**. |
| **Status** | **Enabled**, **Disabled**, or **Draft** (written by nAnalyst in the chat and not yet approved). |

The menu (three dots) next to **Add Investigation** has **Pause All Runs**, which stops every scheduled run until you resume them. A pause does not stop **Run Now**.

## Add an Investigation {#add}
Click **Add Investigation** and fill in:

- **Name**: lowercase letters, digits and dashes. It cannot be changed later.
- **Instructions**: what to check and what the report must contain, as you would ask it in the nAnalyst chat.
- **Runs**: how often. A run must finish before the next one starts. Questions that need many steps fit every day better.
- **Skills**: optional playbooks (see [Skills](/ui_guide/nanalyst/ai_skills.md)) that the run follows.
- **Recipient**: where the report goes. Choose **Send Test** to check the delivery before the first run. Recipients are created in Notifications: **Add Recipient** takes you there.
- **Send the Report**: **Only when something is found** (the default) or **At every run**. When nothing is found, nothing is sent: an hourly check would otherwise fill your inbox. If a run fails, you get one message, and another only after a run has worked again.

You can also ask in the nAnalyst chat, for example "every day, report the top 5 talkers". nAnalyst saves the investigation as a **Draft**: it does not run until you open the page, read it and switch it on.

## The Details Card {#details}
Click a name (or the time of its last run) to open the details on the right. At the top are **Download Report**, **Open in nAnalyst** and **Run Now**, so they are always in view. Below them, four tabs:

- **Report**: the report of the selected run, laid out as a document: the risk level and a two-line headline, one chart with the main result, the findings with their severity (the same names and colors as the ntopng alerts: Emergency, Critical, Error, Warning, Notice, Info), the recommended actions with their priority, then the details with tables and charts. A run that failed shows the reason here, for example when the AI server could not be reached.
- **Runs**: the history. Each line shows when the run happened, whether it worked, whether something was found, whether it was scheduled or manual, and whether the report was delivered. Click a line to read that run.
- **Steps**: what the agent read and ran to write the report.
- **Configuration**: the instructions and the skills of the investigation.

**Download Report** saves the report as one HTML file in A4 format, with the ntop logo, the name of the investigation and the time of the run. It opens in any browser with no connection and can be printed or sent by email. **Run Now** puts the run in line and ntopng starts it within a minute, so you can leave the page: the report is saved in the history. While it waits or runs, the table shows **Waiting** or **Running**, and if you stay on the page it opens the report when it is done. The card also has the **Enabled** switch, **Edit** and **Delete**.

Investigations, with their report, are an **Enterprise XL** feature: below it the menu entry is hidden, the REST answers not granted, no run starts and the chat cannot create one. An email recipient receives the same HTML report, laid out for a mail client (the charts become bars). Other recipient types (Telegram, Slack, ...) receive the text.

## Good to Know {#good-to-know}
- Runs happen at the usual ntopng times (the start of hour or day), not at a time you choose.
- Reports come from an AI model: they can be wrong or incomplete. They show what was read from your data, and an investigation never acts by itself.
- Every run uses the LLM provider and is counted in **Usage Stats**.
- Deleting an investigation keeps the history of its runs for 180 days.
- Runs use the default LLM provider of nAnalyst, or the first one configured.
