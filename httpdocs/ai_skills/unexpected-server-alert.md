---
name: unexpected-server-alert
description: Explain an 'unexpected DNS/NTP/DHCP/SMTP/gateway server' alert: compare the server with the expected list and say if it is legitimate or rogue. Load it for any alert of this kind.
version: 1
---

# Unexpected server alert

Outcome: legitimate or rogue server, with the reason the alert fired.

1. Get the alert: the client, the server IP and the server type, from the alert text or from `flow_alerts_view` filtered on the alert name (load flow-alert-queries).
2. `list_expected_servers`: the approved servers of that type. The alert fires because the server IP is not in this list.
3. Look at the server: `get_host_info` or `get_asset_info` for its name and manufacturer, and `flows` for who else uses it (distinct clients, first and last seen, `DOMAIN_NAME`).
4. Judge:
   - Public resolver or time server used by one or few hosts: a misconfigured or roaming client.
   - A local host answering DHCP or DNS that is not in the list: a possible rogue server, high priority.
   - Used by many clients for a long time: probably a missing entry in the expected list.
5. Answer with the verdict and the evidence: clients, first seen, volume.
6. If the server is legitimate, offer `add_expected_server` and wait for the user to confirm.

Do not add the server to the expected list without a confirmation.
