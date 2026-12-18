---
name: ai-policy-builder
description: Turn a security rule written in plain words into an AI policy (a scheduled ClickHouse check that raises alerts): check duplicates, write the SQL, confirm, save. Load it when the user wants a policy, a rule or a recurring detection.
version: 1
---

# AI policy builder

Outcome: one saved policy that raises an alert only when the rule is broken.

1. `list_ai_policies` first. If a similar policy exists, say so and stop or offer to adapt it.
2. Make the rule concrete: which hosts or subnet, which behavior, the threshold, the window and how often it runs (`hourly` or `daily`; the minute choices exist but are heavy and work on a delayed window). Ask only for what you cannot infer.
3. Write the query on `flows` (load flow-sql-rules and call `describe_table`). It returns rows only when the rule is violated, and it must:
   - start the `WHERE` with `FIRST_SEEN >= now() - INTERVAL ...` (the partition key);
   - select `src_ip` (and group by it), `count() AS query_count` and `max(FIRST_SEEN) AS first_seen_epoch`, every column with an alias;
   - end with a `LIMIT` (100 by default);
   - have no SQL comments, and never pass raw numeric IPs to `isIPAddressInRange`: wrap them with `IPv4NumToString`.
4. Run it once with `query` over a short window and show the rows or "no rows". A policy that returns thousands of rows is too wide.
5. Show the policy: name, what it detects in one sentence, the period, the score (1 info, 10 notice, 50 warning, 100 error, 200 critical, 250 emergency) and the message with its `{column}` placeholders. Wait for the user to confirm.
6. Call `create_ai_policy`. Answer with the id and say where to see it (`find_page` for the AI policies page).

Do not save a policy the user did not confirm, and do not run a heavy query without a time filter.
