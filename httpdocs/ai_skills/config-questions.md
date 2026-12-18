---
name: config-questions
description: Which tool answers a configuration question (expected servers, networks, ASNs, preferences, SNMP, ACL) and what nAnalyst cannot read. Load it for any 'how is X configured' question.
version: 1
---

# Configuration questions

Outcome: an answer taken from the tool that holds the setting, never from memory.

1. Match the question to its tool:
   - DNS, NTP, DHCP, SMTP or gateway servers: `list_expected_servers`. This is not in ClickHouse.
   - Local subnets: `list_networks`.
   - Customer, sub-customer and remote ASNs, CDN, hosting or transit categories: `get_asn_config`.
   - Preferences (alerts, retention, timeseries driver, logging, LLM provider and model): `get_preferences`, with `section` or `search` to narrow.
   - SNMP: `list_snmp_devices`, then `get_snmp_device_config`.
   - ACL and policies: `get_access_control_list`, `get_network_policy`.
   - Active monitoring: `list_enabled_active_monitoring_scripts`.
2. Call the tool, then answer from its output. Do not tell the user to open a settings page.
3. An "unexpected DNS/NTP/DHCP/SMTP/gateway server" alert fires when a host uses a server of that type that is not in the expected list. Compare the alerted IP with the list to say if the server is legitimate or rogue.
4. There is no tool for connector status (Wazuh, syslog, MISP, cloud), notification endpoints or license details. Say plainly that you cannot read them. Do not invent a checklist for the user.
