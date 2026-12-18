---
name: flow-alert-queries
description: How to query flow alerts (flow_alerts_view): the joins, the lowercase columns and the attacker/victim flags. Load it for any question on flow alerts.
version: 1
---

# Flow alert queries

Outcome: alert rows with readable names and the right roles.

1. Call `describe_table` for `flow_alerts_view` first. Its columns are all lowercase: `cli_ip`, `srv_ip`, `cli_port`, `srv_port`, `proto`, `l7_proto`, `l7_cat`, `alert_id`, `severity`, `score`, `info`, `first_seen`.
2. A raw row query joins the lookup tables:
   - `LEFT JOIN alert_id_info AS ai ON ai.ALERT_ID = fav.alert_id AND ai.ENTITY_ID = 4` gives `ai.LABEL` as the alert name.
   - `LEFT JOIN flow_l4_map AS l4 ON l4.PROTOCOL = fav.proto` and `LEFT JOIN l7_protocols AS l7 ON l7.PROTO_ID = fav.l7_proto` give protocol, category and breed.
3. Select at least: alert name, severity, `cli_ip`, `cli_port`, `srv_ip`, `srv_port`, protocol names, the four role flags, `score`, `info`, `first_seen` (wrapped in `formatDateTime`).
4. Roles:
   - `is_cli_attacker = 1`: the client caused the alert.
   - `is_cli_victim = 1`: the client was targeted.
   - `is_srv_attacker` and `is_srv_victim`: the same for the server.
5. For "which alerts" questions group by `ai.LABEL` with `count(*)` and `max(score)`, then drill into the top one.
6. Time filter on `first_seen` with the epoch bounds of the request.

Do not show `alert_id` to the user, only the name.
