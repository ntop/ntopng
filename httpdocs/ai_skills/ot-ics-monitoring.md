---
name: ot-ics-monitoring
description: Investigate industrial (OT/SCADA) traffic: Modbus, S7comm and PROFINET flows, function codes, writes, unknown masters. Load it for OT, ICS, SCADA, PLC, Modbus, Siemens S7 or PROFINET questions.
version: 1
---

# OT and industrial traffic

Outcome: who talks to the controllers, what they do (read or write), and what is unusual, or none.

1. Find the flows: `resolve_proto` for Modbus, S7Comm and PROFINET to get their ids, then `query` on `flows` grouped by client IP, server IP and `L7_PROTO` over the window, with flows and bytes. Load flow-sql-rules.
2. Normal OT traffic is few masters polling the same controllers at a steady rate. List the masters (the clients) per controller. A new master, a master outside the OT network, or an engineering workstation that talks outside its usual time is the signal.
3. For the interesting flows call the matching tool with the flow identifiers: `get_modbus_stats`, `get_s7comm_stats` or `get_profinet_stats`. Live flows come from `get_live_flows_for_host` (use its flow key and hash id); a past flow is read from the historical flow identifiers. If you have no identifiers, say so and stay with the SQL view.
4. Read the result:
   - Modbus: function codes. Reads (1 to 4) are normal polling; writes (5, 6, 15, 16) and diagnostics are the sensitive ones.
   - S7comm: read versus write and the CPU control functions (start, stop, download). Stop, download or write from an unusual client is high priority.
   - PROFINET: the devices and the discovery traffic. Unknown devices appearing are the signal.
5. Add context: `flow_alerts_view` alerts of the same hosts (load flow-alert-queries), and the blacklist and country flags when the client is not local.
6. Report per controller: masters, protocol, reads and writes, what is new, and a priority. Name the exact write or stop operation and its time when there is one.

Do not call a write malicious on its own: engineering changes also write. Say that a change window must confirm it.
