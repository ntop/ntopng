---
name: ntopng-alerts
description: Explain what an ntopng alert or behavioural check is, when it is raised, its default state and license, and where to configure it. Load it when the user asks what an alert means or why it is raised.
version: 1
---

# What is this alert

1. Call `explain_alert` with the name of the alert as the user wrote it, for example "blacklisted flow".
2. Answer in this order, in short lines:
   - **What it is**: from `description`, in plain words.
   - **When it is raised**: the main `triggers`, as bullets (at most 4).
   - **Defaults**: `default` state, `license` and `interfaces`.
   - **Configure**: `configure`, and the link of `configure_in` as `[Settings › Behavioural Checks](link)`.
3. If several checks match, name the ones that fit the question and say which one you explain. Do not mix them.
4. `explain_alert` describes the check, not the alerts of this network. When the user asks about a real alert (who, when, how many), use the `query` tool on the alerts or flows table.
5. If nothing matches, say that the user guide has no check with that name. Do not guess what the alert means.
