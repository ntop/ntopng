---
name: snmp-device-health
description: Check SNMP devices and their interfaces: unreachable devices, interfaces down, errors, speed, saturation, neighbors. Load it for switch, router, SNMP, port or link status questions.
version: 1
---

# SNMP device health

Outcome: the devices and ports that need attention, with the reason, or "all healthy".

1. `list_snmp_devices`: every monitored device with its last poll and whether it is unreachable. Unreachable devices come first in the answer.
2. For one device: `get_snmp_device_info` gives the system data, all interfaces with counters, and the LLDP or CDP neighbors. Call `list_snmp_devices` first when the IP is not exact.
3. Look at the interfaces:
   - Admin up and operational down: a link that should work is down.
   - Errors or discards that grow: a bad cable, duplex mismatch or congestion. A counter that is only large is not a problem if it does not grow; compare with a second reading when you can.
   - A speed lower than the neighbor or than the usual one: a negotiation problem.
   - Time since the last change that is very recent: a flapping port.
4. One port in detail: `get_snmp_interface_details` with the device IP and the `port_idx`.
5. Port roles (transit, peering, access): `get_snmp_interface_roles`, to say how important a port is.
6. Traffic of a port over time, when the user asks about saturation: `list_timeseries` then `get_timeseries` (load charts-and-maps for the chart).
7. Report: devices polled, unreachable ones, the ports with a problem (device, port name, state, error or speed, what to do), and what looks normal in one line.

Do not report an unused port that is admin down as a fault.
