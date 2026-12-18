---
name: dns-tunneling-dga
description: Look for DNS tunneling and DGA (generated domains): long or random names, many unique subdomains, many NXDOMAIN. Load it when the user asks about DNS tunneling, DGA, suspicious domains or DNS exfiltration.
version: 1
---

# DNS tunneling and DGA

Outcome: the hosts and domains that look generated or tunneled, or none.

1. `describe_table` for `flows`. Load flow-sql-rules. DNS is L7 protocol DNS: get its id with `resolve_proto` and filter `L7_PROTO`.
2. Per client and parent domain over the window: `count(*)`, `uniqExact(DOMAIN_NAME)`, `avg(length(DOMAIN_NAME))`, `sum(TOTAL_BYTES)`. Tunneling shows as hundreds of unique long subdomains under one parent domain, with more bytes than normal lookups.
3. DGA shows as many unique random-looking second-level names from one host, most of which fail. Count the flows with a DNS error with `get_host_info` (DNS replies with error against queries sent).
4. Check the top suspects: is the parent domain a CDN or a known service? Use `classify_domain` and `domain_intelligence` of the Mosaic MCP tools when they are available, and say so when they are not.
5. Check `flow_alerts_view` for DNS related alerts of the same host (name contains DNS, load flow-alert-queries).
6. Report: host, parent domain, unique names, average length, volume, the Mosaic category if known, and the confidence (low, medium, high).

Do not call a CDN or an antivirus domain a tunnel because it has many subdomains.
