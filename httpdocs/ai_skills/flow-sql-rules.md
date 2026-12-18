---
name: flow-sql-rules
description: Rules for ClickHouse queries on the flows table: IP and subnet filters, time window, datetimes, protocol IDs, units. Load it before writing SQL on flows.
version: 2
---

# Flow SQL rules

Outcome: queries on `flows` that run once and return correct rows.

1. Call `describe_table` for `flows` before the first query of the turn. Column names are case-sensitive (`IPV4_SRC_ADDR`, `FIRST_SEEN`).
2. Use the epoch_begin and epoch_end of the REQUEST TIME WINDOW as `WHERE FIRST_SEEN >= toDateTime(<epoch_begin>) AND FIRST_SEEN <= toDateTime(<epoch_end>)`. Never `toDateTime64(<seconds>, 3)`.
3. Always add a `LIMIT` (100 by default). No SQL comments. Alias every column.
4. IPs:
   - Dotted string to number: `IPv4StringToNum('a.b.c.d')`. Never compute the number by hand.
   - Number to string: `if(IPV4_SRC_ADDR != 0, IPv4NumToString(IPV4_SRC_ADDR), IPv6NumToString(IPV6_SRC_ADDR))`.
   - `IPV6_SRC_ADDR` is an IPv6 type: never compare it to an integer.
   - Unless the user names a role, match the host as source OR destination.
5. Subnets, only when the user names one: `isIPAddressInRange(IPv4NumToString(IPV4_SRC_ADDR), '10.1.0.0/16')`. Group by /24: `IPv4NumToString(bitAnd(IPV4_SRC_ADDR, 0xFFFFFF00))`.
6. Datetimes: wrap them, a raw DateTime comes back blank. Use `formatDateTime(FIRST_SEEN, '%Y-%m-%d %H:%i:%S')` or `toUnixTimestamp(FIRST_SEEN)`. A blank datetime is not an empty table: check with `count(*)`.
7. Use `bitShiftRight()` and `bitAnd()`, never `>>` or `&`. Countries: `concat(char(bitShiftRight(SRC_COUNTRY_CODE, 8)), char(bitAnd(SRC_COUNTRY_CODE, 255)))`.
8. Protocols: L4 TCP=6 UDP=17 ICMP=1. For names join `flow_l4_map` (PROTOCOL, NAME) and `l7_protocols` (PROTO_ID, PROTO_NAME, CATEGORY_NAME). Use `resolve_proto` for any other id. Never show a numeric id to the user.
9. Units: GiB and MiB are binary (`pow(1024, 3)`), GB and MB decimal. Without a unit use `formatReadableSize(...)`.
10. `QOE_SCORE` is 0 (bad) to 100 (perfect); 255 means unknown, exclude it.
11. A count of 0 for a window: check the unfiltered count in the same turn. If it is large, the time filter is wrong.

Do not use `list_tables` for the lookup tables above, they are always there.

Names that models get wrong: the JSON of a protocol is the column `PROTOCOL_INFO_JSON` (read it with `JSONExtractString(PROTOCOL_INFO_JSON, 'proto', 'ssh', 'client_signature')`), the regular expression function of ClickHouse is `match(column, 'regex')` (there is no `matches`), and a protocol name comes from `l7_protocols` (`PROTO_NAME`) by a join on `PROTO_ID = L7_PROTO`: a table that is not joined has no `PROTO_NAME`.
