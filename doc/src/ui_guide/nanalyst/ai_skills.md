---
title: "Skills: Playbooks for the nAnalyst AI Assistant"
description: "Read, write and switch on or off the skills of nAnalyst: step-by-step playbooks the AI assistant follows for threat hunting, triage and reports."
outline: [2, 3]
---

# Skills {#ai-skills}

A skill is a playbook: written instructions that nAnalyst follows for one kind of request, such as triaging a suspicious host or writing a report. ntopng comes with a set of ready-made skills, and you can add your own to teach nAnalyst how your team works.

| | |
|---|---|
| **Menu** | nAnalyst › Skills |
| **URL** | `/lua/pro/ai_skills.lua` |
| **Available since** | ntopng 7.2 |
| **License** | nAnalyst license (Enterprise M and up) |
| **Requirements** | Administrator user, flows dump to ClickHouse enabled (`-F clickhouse`) |

![Skills](../../img/ui_guide/ui-ai_skills.png "Skills, the playbooks of nAnalyst")

## How Skills Work {#how-it-works}

nAnalyst always knows the **name** and the **description** of the enabled skills. When your request matches a description, it loads the instructions of that skill and follows them. You do not have to name the skill: "is there any beaconing on my network?" is enough to use `beaconing-detection`.

The description therefore decides when a skill is used. Say what the skill does and when to use it.

## What You See {#what-you-see}

| Column | Meaning |
|---|---|
| **Actions** | The eye opens the skill; the arrow opens the menu with **Edit** and **Delete**. |
| **Name** | Name of the skill. Click it to open the skill. |
| **Description** | What the skill does and when nAnalyst uses it. |
| **Source** | **Default** (shipped with ntopng) or **Custom** (written by you or by nAnalyst). |
| **Status** | **Enabled**, **Disabled**, or **Draft** (written by nAnalyst in the chat and not yet approved). |

Use **Search** to find a skill by name or description.

## What You Can Do With It {#what-you-can-do}

- **Know what nAnalyst does**: open a skill to read the steps it follows, e.g. `host-triage`.
- **Teach a procedure**: add a skill with the steps of your team, e.g. a weekly report with the sections your manager wants.
- **Approve what nAnalyst wrote**: read its drafts and enable the good ones.
- **Reuse a skill on a schedule**: choose it in an [Investigation](/ui_guide/nanalyst/ai_investigations.md).

## Actions {#actions}

![Row actions](../../img/ui_guide/ui-ai_skills-row-actions.png "Actions menu of a skill")

### View, Enable and Disable {#view}

![Skill details](../../img/ui_guide/ui-ai_skills-details.png "A skill open in the side card")

Click a name, or the eye, to read the skill in the side card. The **Enabled** switch at the bottom applies at once: nAnalyst ignores a disabled skill.

### Add Skill {#add-skill}

![Add Skill](../../img/ui_guide/ui-ai_skills-add.png "New skill dialog")

Click **Add Skill** and complete the text. It starts with a header between two `---` lines, followed by the instructions in Markdown:

| Part | Meaning | Limits |
|---|---|---|
| `name` | Name of the skill. It cannot be changed later. | Lowercase letters, digits and dashes, up to 48 characters |
| `description` | What the skill does and when to use it. | One line, up to 300 characters |
| Instructions | The steps to follow, in Markdown. | Up to 8000 characters |

For example:

```markdown
---
name: guest-wifi-review
description: Review the guest Wi-Fi network. Use it when the user asks about guests or the guest network.
---

# Guest Wi-Fi Review

1. List the top 10 hosts of 192.0.2.0/24 by traffic in the last 24 hours.
2. Report any flow from this network to our internal networks.
3. End with a table: host, traffic, main application, problem found.
```

**Save** adds the skill, already enabled. ntopng keeps up to 64 skills.

You can also ask in the nAnalyst chat, e.g. "remember this procedure as a skill". nAnalyst saves it as a **Draft**, which is not used until an administrator reads it and switches it on.

### Edit {#edit}

Opens the same dialog with the current text. A default skill that you edit is no longer updated by new ntopng versions.

### Delete {#delete}

Asks for a confirmation, then removes the skill. Default skills cannot be deleted: disable them instead.

::: warning
A deleted skill cannot be recovered. Copy its text first if you may need it again.
:::

## Related Pages {#related-pages}

- [nAnalyst](/ui_guide/nanalyst/nanalyst.md): the chat that uses the skills.
- [Investigations](/ui_guide/nanalyst/ai_investigations.md): scheduled questions that can follow a skill.
- [Usage Audit](/ui_guide/nanalyst/ai_audit.md): the actions done by nAnalyst.
