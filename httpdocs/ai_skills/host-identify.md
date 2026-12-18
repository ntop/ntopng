---
name: host-identify
description: Find out what a host is: device type, operating system, vendor, role (client, server, printer, camera, IoT), services it offers and what it is used for. Load it when the user asks what a host or IP is.
version: 1
---

# Identify a host

Outcome: a short profile of what the host is, with the evidence and a confidence for each claim.

1. Inventory: `get_asset_info` by IP (or MAC) for name, manufacturer, device type, OS, model, first and last seen. If it is not an asset or is offline, say so.
2. Live: `get_host_info` for the MAC, the OS or TCP fingerprint, the hostname, local or remote, the traffic split between client and server role, and the protocol breakdown. `get_mac_info` for the manufacturer of the MAC when needed.
3. Is it a server? On `flows` count the flows where the host is the server by `IP_DST_PORT` and `L7_PROTO`. A port with many distinct clients is a service the host offers (load flow-sql-rules for the filters).
4. Is it a client? Group flows where it is the client by `L7_PROTO`, `DOMAIN_NAME` and `REQUESTED_SERVER_NAME`: browsing, cloud services, updates, messaging, streaming.
5. Fingerprints: `CLIENT_FINGERPRINT` and the TLS names point to the software (browser, agent, device firmware). The vendor domains it contacts (update servers, cloud backends) identify IoT devices and appliances.
6. If it is remote, classify it: `classify_domain` or `asn_reputation_lookup` of the Mosaic MCP tools when they are available, and the country and ASN from `flows`.
7. Answer in this order: type (for example "Windows laptop", "network camera", "DNS server"), vendor and OS, role and main services, what it talks to, anything unusual. Mark each claim as certain (inventory), likely (fingerprint or traffic) or a guess.

Do not state an OS or device type that no tool returned. Say "unknown" instead.
