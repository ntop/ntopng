---
title: "Interface Checks: Packet Drops, Throughput and New Devices"
description: "Behavioural checks run on each monitored network interface: drops, throughput thresholds, new devices, exporters. Triggers and settings."
outline: [2, 3]
---

# Interface Checks {#interface-checks}

Checks run periodically on each monitored interface. Enable and configure them in **Settings › Behavioural Checks**; see [Behavioural Checks](/checks_guide/index.md) for categories and scores.

## Checks {#checks}

### ACL Violation (ARP) {#acl-violation-arp}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Enterprise L | Packet |

Raises an alert when a device (MAC address) that is not allowed by the Access Control List page sends ARP traffic. It only alerts: it does not block the traffic.

**Triggered when:**
- The check runs once a minute and looks at every MAC address (device) seen on the interface.
- For each MAC, the number of ARP requests sent or ARP replies sent is higher than the value stored at the previous run.
- The MAC is not in the interface ACL with the allow flag set (a MAC that is not listed, or that is listed as not allowed).
- The alert reports the number of new ARP packets (requests plus replies) since the previous run.
- Nothing is checked when ntopng runs in ASN mode.
- The counters of the previous run are kept in Redis, so a MAC with ARP activity is also reported on the first run after the check is enabled.

**Configure:** No parameters: only the enable switch. The allowed MAC addresses are set in the Access Control List page.

### Device/MAC Address Tracking {#device-connection-disconnection}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Enterprise M | All (uses the asset inventory) |

Tracks the MAC addresses that have an allow/deny policy and alerts when a device breaks it: a denied device that connects, or an allowed device with alerting on that disappears.

**Triggered when:**
- Connected alert: the asset inventory holds a MAC of this interface that is currently connected (last seen = 0) and whose status is `denied`. The alert is released when the status becomes `allowed`.
- Disconnected alert: the asset inventory holds a MAC of this interface that is no longer connected (last seen greater than 0) and has the "trigger alert" flag set to 1. The alert is released when the flag is cleared.
- Runs once a minute. MACs with no stored policy information are skipped.
- The default status of new MACs (allowed, denied or undecided) comes from the device learning preferences, not from this check.

**Configure:** No parameters: only the enable switch.

### DHCP Storm {#dhcp-storm}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Pro | Packet, ZMQ (flow collection) |

Detects a flood of DHCP packets (a DHCP storm or starvation attack), which can exhaust the address pool or overload the DHCP server.

**Triggered when:**
- More than 2048 DHCP packets are seen in a single second on the interface (DHCP is the nDPI-detected protocol).
- On packet interfaces only DHCP packets with a payload longer than 240 bytes are counted, and sampled traffic is ignored. On ZMQ interfaces the packets of each DHCP flow record are added at the time the record is received.
- The alert reports the requests, the replies, the number of distinct client MACs (estimated) and, when one sender produced more than half of the packets, the MAC, IP and VLAN of that main sender.
- The storm is evaluated when the second ends, then the alert is created by the check at its next minute run.

**Configure:** No parameters: only the enable switch. The 2048 packets/second limit is fixed and cannot be changed.

### Interface Alerts Drops {#dropped-alerts}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Internals | Enabled | Community | All |

Warns that ntopng had to discard alerts, usually because too many were generated or a recipient is too slow. Dropped alerts are lost for good.

**Triggered when:**
- The interface counter of dropped alerts (since its last reset) increased since the previous minute. The first run only stores the value.
- The alert is released at the first minute with no new drops.

**Configure:** No parameters: only the enable switch.

### Ghost Networks {#ghost-networks}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet |

Reports local broadcast domains (subnets seen in ARP traffic) that are not configured on the interface. They can be a misconfigured host, a rogue device or a network you forgot to declare.

**Triggered when:**
- ntopng learns a broadcast domain from ARP (and from IPv4 traffic sent to the broadcast MAC) and the domain is not a network of the interface, is not a local network listed in ntopng, and the interface is neither a mirrored/TAP interface nor a pcap file.
- The number of hits of that domain increased since the previous minute. The alert is released when no new hits arrive.
- Link-local addresses (169.254.0.0/16) and ARP probes (sender IP 0.0.0.0) are not used to build domains.

**Configure:** No parameters: only the enable switch.

### No Traffic Activity {#no-if-activity}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Internals | Enabled | Community | Packet, ZMQ (live interfaces only) |

Alerts when a live interface stops receiving data: a dead link, a stopped probe or a broken mirror port. Severity is emergency.

**Triggered when:**
- During the last minute the interface received no new packets, no new flows and no new syslog events, and it has no active hosts.
- Not evaluated in the first 10 minutes after ntopng started.
- Pcap file interfaces and database view interfaces are skipped.
- The alert is released as soon as one of the counters changes.

**Configure:** No parameters: only the enable switch.

### No Exporter Activity {#no-probe-or-exporter-activity}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Internals | Enabled | Community | ZMQ (flow collection) |

Alerts when a flow exporter (NetFlow/sFlow/nProbe source) behind a ZMQ interface goes silent.

**Triggered when:**
- The check runs once a minute on ZMQ interfaces only.
- For each probe that has not sent an update in the last 60 seconds, every exporter of that probe whose last activity is older than 60 seconds raises the alert.
- In the code the branch that should alert for the silent probe itself is unreachable, and the exporters are checked only when the probe is silent (the code comment says the opposite). Treat this behaviour as verified from the source only.

**Configure:** No parameters: only the enable switch. The 60 second limit is fixed and cannot be changed.

### Interface Periodic Activity Not Executed {#periodic-activity-not-executed}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Internals | Enabled | Community | All |

Warns that an internal periodic task of ntopng (for example a statistics or alert job) was queued but never started because all worker threads were busy. It points to an overloaded ntopng.

**Triggered when:**
- For a periodic activity, the counter of runs that stayed queued too long without being picked up by a thread increased since the previous minute.
- One alert per activity name. The alert is released when the counter stops increasing.

**Configure:** No parameters: only the enable switch.

### Unexpected Score Behavior {#score-behavior}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Enterprise M | All |

Alerts when the total score of the interface (the sum of the score of all hosts, client and server) leaves the range ntopng learned as normal.

**Triggered when:**
- Once a minute ntopng feeds the interface score to a double exponential smoothing model (a forecast with a confidence band).
- The alert fires when the latest value is above the upper bound or below the lower bound of the forecast. The first observation is only used for learning.
- It is released when the value is back in the band. Data is not available until the interface has behaviour data.

**Configure:** No parameters: only the enable switch.

### Interface Slow Periodic Activity {#slow-periodic-activity}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Internals | Enabled | Community | All |

Warns that an internal periodic task of ntopng is taking too long. Slow tasks delay statistics, alerts and timeseries.

**Triggered when:**
- For a periodic activity, the counter of slow runs increased since the previous minute. A run is slow when it is still running past its deadline when it must be scheduled again, or when it ends with the deadline close.
- The alert reports the maximum duration of that activity. One alert per activity name, released when no new slow run is counted.

**Configure:** No parameters: only the enable switch.

### Packet Drops {#too-many-drops}

| Category | Default | License | Interfaces |
|---|---|---|---|
| System | Enabled | Community | All (drops are reported by capture interfaces) |

Alerts when the interface drops too many packets, which means ntopng or the capture driver cannot keep up and the traffic analysis is incomplete.

**Triggered when:**
- The interface has seen more than 100 packets since its counters were reset, and
- drops divided by (drops + packets + 1), as a percentage, is greater than the threshold.
- The ratio uses the counters since the last reset, not only the last minute. The alert is released when the ratio falls to the threshold or below.

**Configure:** Threshold in percent of dropped packets over the observed packets, default 5%, range 1 to 99 (operator: greater than).

### Unexpected Traffic Behavior {#traffic-behavior}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Enterprise M | All |

Alerts when the received or sent traffic of the interface is outside what ntopng learned as normal, for example a data exfiltration, a DDoS or an outage.

**Triggered when:**
- Once a minute the bytes received and the bytes sent by the interface (difference with the previous minute) are fed to a double exponential smoothing model.
- An alert is raised for the received traffic and one for the sent traffic when the value is above the upper bound or below the lower bound of the forecast. Values are shown in bits.
- Released when the value is back in the band.

**Configure:** No parameters: only the enable switch.

### Traffic Rules {#traffic-rules}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Enabled | Enterprise M | All |

Master switch for the alerts of the rules defined in the Traffic Rules page (threshold rules on volume, throughput, percentage or score of an interface, host, host pool, network, VLAN, traffic profile, ASN or flow exporter).

**Triggered when:**
- A rule of the Traffic Rules page crosses its threshold (above or below, as set in the rule) at its frequency: every 5 minutes, hourly, daily or monthly.
- This check only turns the alerts on or off. If it is disabled, the rules are still measured and the engaged alerts are released, but no new alert is raised.
- Severity and score of each alert come from the severity chosen in the rule.

**Configure:** No parameters: only the enable switch. The rules and thresholds are configured in the Traffic Rules page.
