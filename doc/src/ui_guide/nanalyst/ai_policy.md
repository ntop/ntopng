---
title: "AI Policy: Detect Network Anomalies with Plain-Language Rules"
description: "Create network threat detection and anomaly detection policies by describing them in plain language: an LLM writes the query ntopng runs on your flows."
outline: [2, 3]
---

# AI Policy {#ai-policy}

AI Policy raises alerts from questions you ask in plain language, such as "alert when any host downloads more than 5 GB". An AI model (LLM, a large language model) turns your sentence into a database query. ntopng runs that query on the historical flow data at a fixed frequency and raises an alert when it returns results. The page answers "which custom detection rules do I have, and how often do they fire?".

| | |
|---|---|
| **Menu** | nAnalyst › AI Policy |
| **URL** | `/lua/pro/ai_policy.lua` |
| **Available since** | ntopng 7.0 |
| **License** | Enterprise XL, with nAnalyst |
| **Requirements** | Administrator user, flows dump to ClickHouse enabled (`-F clickhouse`), an LLM provider configured, a physical or non-system interface selected |

::: info
The menu entry appears only with an Enterprise XL license, the nAnalyst license and the ClickHouse flows dump enabled. Without a configured LLM provider the **Generate policy** button is disabled (see [LLM setup](/nanalyst/llm_setup.md)). Only administrators can open the page.
:::

![AI Policy](../../img/ui_guide/ui-ai_policy.png "AI Policy")

## What You See {#what-you-see}
A short description, the **Generate policy** button and a table with one row per saved policy. When there are none, the table says "No policies yet".

| Column | Meaning |
|---|---|
| **Actions** | Edit button and a menu with **Delete**. |
| **Periodicity** | How often the policy runs: Every Minute, Every 5 minutes, Hourly or Daily. |
| **Score** | Alert level of the policy, shown as a badge with its value: Info (1), Notice (10), Warning (50), Error (100), Severe (150), Critical (200), Emergency (250). |
| **Status** | **Active** or **Inactive**. |
| **Times Triggered** | How many times the policy raised an alert. |
| **Times Run** | How many times the policy was run. |
| **Name** | Name of the policy. |
| **Tags** | Tags added to the alerts of the policy. |
| **Description** | What the policy detects. |

The table is sorted by creation time. The toolbar has the **Frequency** filter, the rows-per-page menu, a button to reset the column sizes, a refresh button, a **Visible Columns** menu and a search box.

## What You Can Do With It {#what-you-can-do}
- Create a detection rule without writing SQL: click **Generate policy** and describe it. E.g. "More than 100 unique destination ports contacted from a single internal host in 1 hour (port scan)".
- Check which policies fire: sort by **Times Triggered**.
- Show only the policies of one frequency with the **Frequency** filter.
- Tune a policy: change its frequency, score, tags or query with **Edit**.
- Remove a policy you no longer need with **Delete**.

## Actions {#actions}

### Frequency Filter {#frequency-filter}
The **Frequency** menu above the table shows All, Every Minute, Every 5 minutes, Hourly or Daily policies. The choice is kept in the page address.

![Frequency filter](../../img/ui_guide/ui-ai_policy-frequency.png "Frequency filter")

### Table Tools {#table-tools}
The **Visible Columns** button (eye icon) lets you hide or show each column.

![Visible columns](../../img/ui_guide/ui-ai_policy-columns.png "Visible columns")

### Generate Policy {#generate-policy}
Opens the **Generate Policy from Natural Language** dialog. Click one of the three example sentences to copy it into the text box, or write your own. Be specific about hosts, ports, protocols, time windows and traffic volumes.

![Generate policy dialog](../../img/ui_guide/ui-ai_policy-generate.png "Generate policy dialog")

| Field | Meaning | Example |
|---|---|---|
| **Describe your policy** | What to detect, in plain language. | Alert when any internal host sends more than 10 GB to the Internet in one day |
| **LLM Providers** | The AI provider that writes the query. The default provider is preselected. | Local LLM |

![Generate policy dialog filled](../../img/ui_guide/ui-ai_policy-generate-filled.png "Generate policy dialog filled")

**Generate** stays disabled until you write a description and a provider is available. Pressing Enter in the text box also generates. While the AI works the button reads "Generating…". Then:

- If a similar policy already exists, a warning toast shows it and nothing is created.
- If the generation fails, an error toast shows the reason.
- Otherwise the dialog moves to a review step with the proposed policy. The fields are the same as in **Edit Policy** below, plus a badge saying that a non-empty query result is a violation and, when the AI provides it, the criticality (low, medium, high) it suggests. The review step also shows the **Explanation** the AI gives of the query. Use **Back** to start over, or **Save policy** to store it. After saving, the toast "Policy saved" appears and the policy is added to the table.

::: warning
Always read the SQL query before saving: it is written by an AI model and decides when alerts fire. You can correct it in the review step.
:::

### Edit {#edit}
The pencil button of a row opens **Edit Policy**.

![Edit policy dialog](../../img/ui_guide/ui-ai_policy-edit.png "Edit policy dialog")

| Field | Meaning |
|---|---|
| **Name** | Name of the policy (up to 60 characters). Required. |
| **Run Every** | Frequency: Every Minute, Every 5 minutes, Hourly or Daily. |
| **Alert Score** | Level of the alerts raised, from Info (1) to Emergency (250). |
| **Description** | Free text describing the policy. |
| **Tags** | Tags added to the alerts of this policy and to the issues they open or update (see [Tags](/ui_guide/admin/tags.md)). |
| **Alert Message** | Text shown in the alerts table when the policy fires (up to 120 characters). |
| **SQL Query** | The query run on the historical data. Required. |
| **Explanation** | Notes on what the query does. |

**Save** is enabled when Name and SQL Query are filled. On save the policy is updated and the table is refreshed. **Cancel** closes the dialog without changes.

#### Simulate Notifications {#simulate-notifications}
The **Simulate Notifications** button, at the bottom left of the dialog, shows what an alert of this policy would do with the score and tags currently set, without saving and without sending anything: for example that it is stored in the alerts database, that it opens or updates an issue, and whether any recipient is notified (otherwise it links to the notification policy settings).

![Notification simulation](../../img/ui_guide/ui-ai_policy-simulate.png "Notification simulation")

### Row Actions Menu {#row-actions}
The arrow next to the pencil opens a menu with a single item, **Delete**.

![Row actions menu](../../img/ui_guide/ui-ai_policy-actions-menu.png "Row actions menu")

### Delete {#delete}
Asks "Delete the policy ...? This cannot be undone." with **Cancel** and **Delete** buttons. Confirming removes the policy and shows the toast "Policy deleted".

![Delete confirmation](../../img/ui_guide/ui-ai_policy-delete.png "Delete confirmation")

::: warning
Deleting a policy cannot be undone.
:::

## Related Pages {#related-pages}
- [AI Dashboard](/ui_guide/dashboard/ai_dashboard.md): build dashboards with the same AI assistance.
- [Tags](/ui_guide/admin/tags.md): the labels you can attach to the alerts of a policy.
- [Notifications](/ui_guide/alerts/notifications.md): where the alerts of a policy are sent.
- [nAnalyst LLM setup](/nanalyst/llm_setup.md): configure the AI provider needed to generate policies.
