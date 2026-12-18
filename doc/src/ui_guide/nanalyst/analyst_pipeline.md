---
title: "Analyst Pipeline: AI-Generated Multi-Step Threat Investigation Playbooks"
description: "Generate, review and run multi-step SQL investigation playbooks on historical flows with an LLM: threat detection and network traffic analysis (NTA)."
outline: [2, 3]
tab_param: tab
tabs: ["playbooks|Playbooks", "executor|Executor"]
---

# Analyst Pipeline {#analyst-pipeline}

Investigations made of several steps (SQL queries on the historical flow data) that an AI model writes from a plain-language description. You save them as **playbooks**, then run them on a time range whenever you need. It answers "how do I repeat this investigation without writing the queries again?".

| | |
|---|---|
| **Menu** | nAnalyst › Analyst Pipeline |
| **URL** | `/lua/pro/analyst_pipeline.lua` |
| **Available since** | ntopng 7.0 |
| **License** | Enterprise XL, with the nAnalyst license |
| **Requirements** | Flows dump to ClickHouse enabled (`-F clickhouse`), administrator user, a network interface selected (not the System interface), at least one LLM provider configured to generate playbooks |

::: info
The menu entry is greyed out, with the reason, until the Enterprise XL license, the nAnalyst license and the ClickHouse flows dump are all available. Only administrators can use the page. Configure the LLM provider as described in [LLM setup](/nanalyst/llm_setup.md).
:::

![Analyst Pipeline](../../img/ui_guide/ui-analyst_pipeline.png "Analyst Pipeline, Playbooks tab")

## What You See {#what-you-see}

The page has two tabs: **Playbooks** (the saved playbooks) and **Executor** (runs one playbook). **Executor** is disabled until you open a playbook from the list.

## Playbooks Tab {#tab-playbooks}

A one-line description of the page, the **Run history** and **Generate playbook** buttons, and the table of saved playbooks. The table has a search box, a page-size selector and the column chooser. When there are no playbooks it says so and suggests **Generate playbook**.

| Column | Meaning |
|---|---|
| **Actions** | The play button opens the playbook in the **Executor** tab; the arrow opens a menu with **View Definition** and **Delete**. |
| **Name** | Name of the playbook. |
| **Description** | What the investigation looks for. |
| **Provider** | The LLM provider and model that generated it. |
| **Date** | When it was saved. The table is sorted by this column, newest first. |

## What You Can Do With It {#what-you-can-do}

- Create an investigation without writing SQL: describe it, review the steps, save.
- Re-run a saved investigation on any time range, e.g. "top bandwidth consumers" on the last day.
- Check what the AI will run before running it: **View Definition**.
- Review past runs in **Run history**.

## Actions {#actions}

### Run History {#run-history}

Opens the AI audit log already filtered on this tool, to see who ran what and when. It is a link and changes nothing.

### Generate Playbook {#generate-playbook}

Opens the dialog **Generate Playbook from Natural Language**. The button is disabled, with the reason, when no LLM provider is configured.

![Generate Playbook](../../img/ui_guide/ui-analyst_pipeline-generate.png "Generate Playbook dialog")

| Field | Meaning | Example |
|---|---|---|
| **Describe your investigation** | What you want to find, in plain words. Click one of the four suggestions to fill the box. Press Enter to generate. | Track lateral movement: hosts scanning many destinations |
| **LLM Providers** | The provider and model that writes the playbook. The default provider is selected. | Local LLM |

Click **Generate**. The dialog shows the progress of the generation (writing, checking, fixing the queries, with a warning for any step that has a problem). When it finishes you see the result to review: the playbook **Name** and **Description** (both editable), an explanation, and the list of **Stages** with the SQL of each one and its output columns. **Back** returns to the description; **Save** stores the playbook and opens it in the **Executor**. A toast confirms or reports the error. **Save** is disabled when the name is empty.

The generation only creates the proposal: nothing is stored until you click **Save**.

![Row actions](../../img/ui_guide/ui-analyst_pipeline-actions-menu.png "Row actions menu")

### Run (play button) {#run}

Opens the playbook in the [Executor tab](#tab-executor).

### View Definition {#view-definition}

Opens a read-only window with every stage of the playbook: title, identifier, description, the SQL (highlighted) and the output columns. Close it with **Close**.

![View Definition](../../img/ui_guide/ui-analyst_pipeline-view-definition.png "View Definition dialog")

In the SQL, `{{epoch_start}}`, `{{epoch_end}}` and `{{ifid}}` are replaced with the chosen time range and the interface when the playbook runs.

### Delete {#delete}

Asks for confirmation ("Delete the playbook ... ? This cannot be undone."). **Delete** removes the playbook for good; **Cancel** keeps it.

![Delete playbook](../../img/ui_guide/ui-analyst_pipeline-delete.png "Delete confirmation")

::: warning
Deleting a playbook cannot be undone.
:::

## Executor Tab {#tab-executor}

Runs one playbook. The navbar shows **Analyst Pipeline / playbook name**; click the first part to go back to the list.

![Executor](../../img/ui_guide/ui-analyst_pipeline-executor.png "Executor tab")

- **Explanation**: a note, written by the AI, on what the playbook does.
- **Parameters**: each playbook defines its own. Typical ones: **Time Range** (default: last day), an IP address (several addresses separated by comma or space are combined with OR; a wrong address is highlighted), an IP role (src or dst), a numeric threshold or free text. Press Enter in a text field to run.
- **Run Playbook**: runs the stages one after the other, on the parameters you set. While it runs the button shows a spinner.
- **Delete**: deletes the open playbook (same confirmation as above), then returns to the list.
- **Stages** (left): the numbered steps. Each shows its state (waiting, running, done, error) and the number of rows it found. Click a stage to see its result.
- **Results** (right): the table of the selected stage, with a badge with the number of rows. A stage can show a warning badge when its alert condition fires. Before a run, the panel asks you to run the playbook.

This guide did not run any playbook, so the result tables are not shown here: they appear only after **Run Playbook**.

## Related Pages {#related-pages}

- [nAnalyst](/ui_guide/nanalyst/nanalyst.md): the AI assistant of ntopng.
- [LLM setup](/nanalyst/llm_setup.md): configure the LLM providers used to generate playbooks.
