---
name: wazuh-alert-triage
description: Explain and prioritize Wazuh alerts, and correlate them with ntopng flows. Load it for any question on Wazuh alerts.
version: 1
---

# Wazuh alert triage

Outcome: what the alert means, how serious it is, and what to check next.

1. Wazuh data is only in the Wazuh alerts, use `get_wazuh_alerts` for them. ntopng's own alerts are in `flow_alerts_view` and `host_alerts`, not there.
2. For one alert get the rule, level, agent, source IP, destination IP, user and process. For many, group by rule and level and list the top ones.
3. Say in two sentences what the rule detects and why it fires.
4. Correlate: query `flows` for the source and destination IP around the alert time (load flow-sql-rules) and `get_host_info` for the host. Do the network flows confirm the alert (the same peers, a spike, a blacklisted destination)?
5. Check `get_wazuh_alert_exceptions`: an exception may already hide this kind of alert.
6. Priority: high when the level is high and the network confirms it; medium when only one side shows it; low when it is a known noisy rule with no network evidence.
7. Next steps: at most 3, concrete.

Datetimes in `wazuh_alerts` must be wrapped with `formatDateTime` or `toUnixTimestamp`. Do not mix Wazuh alerts with ntopng alerts in one count.
