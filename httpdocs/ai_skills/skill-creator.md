---
name: skill-creator
description: How to write a good skill and save it with create_skill. Load it before creating or changing a skill, or when the user says 'remember this as a skill'.
version: 1
---

# Skill creator

Outcome: a skill that a later session can follow without today's context.

1. Pick the task, not the instance: "weekly-traffic-report", not "report-for-tuesday". The name has lowercase letters, digits and dashes.
2. Check the skills listed in the system prompt first. If one is close, tell the user to edit it in the Skills page instead of creating a second one.
3. The description is how the skill is found again. One line saying what it does and when to use it, with the words the user uses for it.
4. The instructions, in Markdown:
   - A title, then one sentence on the outcome.
   - Numbered steps in order, one action each, naming the tools, tables and columns exactly. Check that they exist before you write them.
   - What the user prefers: format, length, where the result goes. Take it from what the user said.
   - A check before finishing, such as "every number has a time window".
   - The mistakes made the first time, as "Do not ..." lines.
5. Keep it under about 60 lines. Leave out what any analyst knows.
6. No secrets, passwords, tokens or private data in a skill.
7. Call `create_skill` with the name, the description and the instructions. It is saved as a draft: tell the user an administrator must enable it in the Skills page before it is used.

Do not create a skill from a single request: wait for the user to ask for it or to confirm.
