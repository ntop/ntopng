---
title: "SNMP Checks: Switch and Router Port Monitoring Alerts"
description: "Behavioural checks on SNMP devices and ports: status changes, errors, discards, MAC changes, threshold rules. Triggers and settings."
outline: [2, 3]
---

# SNMP Checks {#snmp-checks}

Checks run on the SNMP devices polled by ntopng and on their interfaces (ports). Enable and configure them in **Settings › Behavioural Checks**; see [Behavioural Checks](/checks_guide/index.md) for categories and scores.

## Checks {#checks}

### LLDP/CDP Topology Monitor {#lldp-topology-changed}

| Category | Default | License | Interfaces |
|---|---|---|---|
| SNMP | Disabled | Enterprise M | SNMP devices (polled every 5 minutes) |

Detects changes in the network topology that ntopng learns from LLDP/CDP (the protocols switches use to announce their neighbours over SNMP). A new or lost link between two devices can mean a cable was moved, a device was added, or an uplink failed.

**Triggered when:**
- For each polled SNMP device, ntopng compares the list of topology links (arcs between two nodes) with the list saved at the previous poll.
- A link that was not present before raises an alert with subtype "arc added"; a link that is no longer present raises one with subtype "arc removed".
- The first poll of a device only saves the links and raises no alert.
- Severity: warning.

**Configure:** No parameters: only the enable switch.

### High Interface Discards/Errors {#snmp-device-interface-discards-errors}

| Category | Default | License | Interfaces |
|---|---|---|---|
| SNMP | Enabled | Enterprise M | SNMP devices (polled every 5 minutes) |

Warns when an interface of an SNMP device starts dropping or corrupting incoming packets, a typical sign of a bad cable, a duplex mismatch or congestion.

**Triggered when:**
- Between two consecutive polls (at most 15 minutes apart) the interface counter of incoming discards (`indisc`) or incoming errors (`inerr`) increased by more than 0.
- Counter wraps are ignored (a negative difference counts as 0).
- Not raised for an interface for which the per-interface "port errors" alerts were switched off in the SNMP interface settings (they are on by default).
- Severity: notice.

**Configure:** No parameters: only the enable switch.

### Duplex Status Change {#snmp-device-interface-duplex-status-change}

| Category | Default | License | Interfaces |
|---|---|---|---|
| SNMP | Enabled | Enterprise M | SNMP devices (polled every 5 minutes) |

Warns when the duplex mode of a switch port (half or full) changes. Unexpected changes often come from auto-negotiation problems and cause errors and slow links.

**Triggered when:**
- The duplex status read from the device differs from the one saved at the previous poll, and the device uptime did not decrease (no reboot in between).
- A previous status that was not available is treated as "unknown".
- Virtual interfaces are skipped.
- Not raised for an interface for which the per-interface "duplex status change" alerts were switched off in the SNMP interface settings (on by default).
- Severity: warning.

**Configure:** No parameters: only the enable switch.

### Interface Errors Exceeded {#snmp-device-interface-errors}

| Category | Default | License | Interfaces |
|---|---|---|---|
| SNMP | Enabled | Enterprise M | SNMP devices (polled every 5 minutes) |

Warns when the share of erroneous incoming packets on an interface is high, which points to a faulty link or port.

**Triggered when:**
- The interface counter of incoming errors (`inerr`) is greater than 0 and greater than 5% of the incoming packets (unicast plus non-unicast), using the counters as read from the device.
- The 5% value is fixed and cannot be changed.
- Not raised for an interface for which the per-interface "port errors" alerts were switched off in the SNMP interface settings (on by default).
- Severity: error.

**Configure:** No parameters: only the enable switch.

### MAC Port Changed {#snmp-device-interface-mac-changed}

| Category | Default | License | Interfaces |
|---|---|---|---|
| SNMP | Enabled | Enterprise M | SNMP devices (polled every 5 minutes) |

Warns when a MAC address is seen on a different switch port or device than before. It helps to spot moved hosts, loops, or MAC spoofing.

**Triggered when:**
- On a non-trunk, non-virtual interface, a MAC address in the bridge table has previous locations (another device and port where it was seen earlier).
- The previous port must be known from the cached data of the other device and must not be a virtual interface; the current interface must not be virtual either.
- One alert is raised for each previous location, with the MAC, the previous device and the previous port name.
- Severity: warning.

**Configure:** No parameters: only the enable switch.

### MAC Detection {#snmp-device-interface-mac-detection}

| Category | Default | License | Interfaces |
|---|---|---|---|
| SNMP | Enabled | Enterprise M | SNMP devices (polled every 5 minutes) |

Reports MAC addresses that show up on, or vanish from, a switch port. It gives a log of devices connecting to and leaving the network.

**Triggered when:**
- A MAC address is found for the first time on a port of the bridge table: "MAC appeared" alert (severity notice).
- A MAC address that was on the port at the previous poll is gone: "MAC disappeared" alert (severity notice).
- Trunk and virtual ports are excluded from the new/disappeared tracking.

**Configure:** No parameters: only the enable switch.

### Oper. Status Change {#snmp-device-interface-status-change}

| Category | Default | License | Interfaces |
|---|---|---|---|
| SNMP | Enabled | Enterprise M | SNMP devices (polled every 5 minutes) |

Warns when a switch port goes up or down (or flaps), so a lost uplink or unplugged cable is noticed.

**Triggered when:**
- The "last change" time of the interface (`ifLastChange`) differs from the one saved at the previous poll, and the device uptime did not decrease (no reboot in between).
- The alert reports the current operational status of the port.
- Virtual interfaces are skipped.
- Not raised for an interface for which the per-interface "status change" alerts were switched off in the SNMP interface settings (on by default).
- Severity: warning.

**Configure:** No parameters: only the enable switch.

### SNMP Device Rules {#snmp-device-interface-threshold-crossed}

| Category | Default | License | Interfaces |
|---|---|---|---|
| SNMP | Enabled | Enterprise L | SNMP devices |

Alerts when an SNMP interface (or a whole device) crosses a threshold you set in the SNMP rules, e.g. a
WAN port above 80% usage or a port with errors. The switch turns the alerts on or off; the rules are
evaluated in any case.

**Triggered when:**
- A rule of **Monitoring › SNMP Devices › Rules** matches: for the device (or all devices) and interface
  in its scope, the value of the chosen metric (bytes, packets, errors or usage %) over the rule's
  frequency (5 minutes, hour or day) is above the threshold (operator `>`) or below it (`<`).
- Bytes as throughput use the average, as volume the total; usage checks uplink and downlink, and either
  one crossing the threshold is enough.
- No data for the period never counts as a crossing. The alert is released when the value is back within
  the threshold, or when the rule is no longer evaluated.

**Configure:** No parameters here: only the enable switch. Add and edit the rules in the **Rules** tab of
[SNMP Devices](/ui_guide/monitoring/snmp_monitoring.md).

### Too Many MACs on Non-Trunk {#snmp-device-interface-too-many-macs}

| Category | Default | License | Interfaces |
|---|---|---|---|
| SNMP | Enabled | Enterprise M | SNMP devices (polled every 5 minutes) |

Warns when a normal access port sees many MAC addresses, which usually means an unmanaged switch or hub plugged in, a bridge, or a MAC flooding attack.

**Triggered when:**
- The interface reports trunk information, is not a trunk, and has a bridge table.
- The number of MAC addresses on the port is greater than the threshold.
- Known issue: port-channel (LAG) ports are meant to be skipped but in this version they are checked too, so a LAG port can raise this alert.
- Severity: error.

**Configure:** Threshold in MACs, operator "greater than", default 64, range 0 to 65535.

### SNMP Device Restart {#snmp-device-reset}

| Category | Default | License | Interfaces |
|---|---|---|---|
| SNMP | Enabled | Enterprise M | SNMP devices (polled every 5 minutes) |

Warns when a monitored SNMP device (switch, router) has rebooted. A restart may be a crash, a power loss or a planned change.

**Triggered when:**
- The device uptime (`sysUpTime`) read now is lower than the value saved at a previous poll.
- The saved uptime is kept in the cache for 1 hour, so a restart is only detected if the previous poll was less than 1 hour earlier.
- Severity: warning.

**Configure:** No parameters: only the enable switch.

### Traffic Change Detected {#snmp-device-traffic-change}

| Category | Default | License | Interfaces |
|---|---|---|---|
| SNMP | Enabled | Enterprise M | SNMP devices (polled every 5 minutes) |

Warns when an interface of an SNMP device suddenly stops carrying traffic, or starts carrying traffic after being silent.

**Triggered when:**
- A previous traffic value for the interface is saved in the cache (kept 10 minutes) and the traffic value now (bytes in plus bytes out) is 0 while the previous was greater than 0, or is greater than 0 while the previous was 0.
- The saved value is updated at every poll only after the first value exists.
- Known issue: in this version the reference value is never saved, so the alert may never be raised.
- Severity: warning.

**Configure:** No parameters: only the enable switch.
