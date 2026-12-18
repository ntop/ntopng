---
name: beaconing-detection
description: Detect beaconing: a host contacting the same destination at regular intervals with small payloads. Load it when the user asks about beaconing, C2, heartbeats or periodic connections.
version: 1
---

# Beaconing detection

Outcome: the client and destination pairs that look periodic, with the interval, or a clear "none found".

1. `describe_table` for `flows`. Load flow-sql-rules.
2. Candidates: group by client IP, server IP, `IP_DST_PORT`, `L7_PROTO` over the window, keep pairs with at least 20 flows. Select `count(*)`, `min(FIRST_SEEN)`, `max(FIRST_SEEN)`, `avg(TOTAL_BYTES)`, `uniqExact(toStartOfHour(FIRST_SEEN))`.
3. Average gap: `(toUnixTimestamp(max(FIRST_SEEN)) - toUnixTimestamp(min(FIRST_SEEN))) / (count(*) - 1)`.
4. Regularity of the best candidates: for one pair select `toUnixTimestamp(FIRST_SEEN)` ordered by time and compute the gaps. A beacon has gaps close to the average (small spread) and small, similar `TOTAL_BYTES`. Browsing has bursts and uneven gaps.
5. Exclude the normal periodic traffic: NTP, DNS to the resolver, update services, monitoring probes. Compare the server with `list_expected_servers` and the domain name with the usual ones.
6. For each strong candidate: destination domain (`DOMAIN_NAME`), country, ASN, blacklist flags, and `get_host_info` for the client.
7. Report: pair, number of flows, average gap, spread, bytes per flow, and one line on why it is or is not suspicious.

Do not report a pair as a beacon when the destination is a known update or time server.
