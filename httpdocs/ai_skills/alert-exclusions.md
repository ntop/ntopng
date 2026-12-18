---
name: alert-exclusions
description: Silence a false positive: add an alert exclusion for a host, a domain or a TLS certificate, after judging if the alert is really benign. Load it when the user wants to ignore, suppress or exclude an alert.
version: 1
---

# Alert exclusions

Outcome: one exclusion, as narrow as possible, with a written reason, or a clear "do not exclude".

1. Find what raised the alert: the host, the domain or the certificate and the alert name (load flow-alert-queries). Do not exclude from the user's words alone.
2. Judge it before you silence it:
   - Look at the evidence (`get_host_info`, flows of the host, `DOMAIN_NAME`). A known scanner, backup, monitoring or update service is a good exclusion.
   - An unknown destination, a blacklisted host, or a host that also has other alerts is not. Say so and offer `host-triage` instead.
3. Pick the narrowest tool:
   - `add_domain_alert_exclusion`: alerts towards one domain name.
   - `add_certificate_alert_exclusion`: alerts of one TLS certificate (its domain).
   - `add_host_alert_exclusion`: one host. Pass `alert_key` to silence only that alert (default: all alerts of the host), and `subdir` (`host`, `flow` or `both`) to limit the kind. Prefer a single alert over the whole host.
4. A comment with the reason is mandatory. Ask the user for it when they did not give one. Never invent a reason.
5. Say what will be silenced and wait for the user to confirm, then call the tool. `delete_existing` removes the alerts already raised: use it only when the user asks.
6. Answer with the exclusion that was added (target, scope, reason), and say that it hides future alerts: it can be removed in Settings › Behavioural Check Exclusions (use `find_page` for the link).

Do not exclude a whole subnet or all alerts of a host to hide one noisy alert.
