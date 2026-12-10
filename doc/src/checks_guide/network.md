---
title: "Network Checks: Local Network Traffic and Anomalies"
description: "Behavioural checks run on each local network: traffic thresholds, scans, score. Triggers and settings."
outline: [2, 3]
---

# Network Checks {#network-checks}

Checks run periodically on each local network (the networks given with `-m` or in the configuration). Enable and configure them in **Settings › Behavioural Checks**; see [Behavioural Checks](/checks_guide/index.md) for categories and scores.

## Checks {#checks}

### Broadcast Domain Too Large {#broadcast-domain-too-large}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Enabled | Community | Packet |

Alerts when two hosts that talk at layer 2 (ARP or broadcast) have addresses so far apart that they would belong to a very large subnet (/16 or larger). It usually means a flat network with too many hosts, or a wrong netmask.

**Triggered when:**
- ntopng sees an ARP packet (sender and target IPv4 address), or an IPv4 packet sent to the broadcast MAC, and the smallest network that contains both addresses has a mask of /16 or shorter.
- Link-local addresses (169.254.0.0/16) and ARP probes (sender IP 0.0.0.0) are ignored.
- The alert is created directly by the ntopng engine when it sees the packet, one alert per event with the two MAC addresses, the two IPs and the VLAN.
- Known issue: on a new installation the check may stay inactive until you switch it off and on again in **Settings › Behavioural Checks**.

**Configure:** No parameters: only the enable switch.

### Flow Flood Victim {#flow-flood-victim}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | Packet, ZMQ (flow collection) |

Alerts when a local network receives an abnormal number of new flows as a server, typical of a flow flood (DoS) against that network.

**Triggered when:**
- The peak of new flows received by the hosts of the network as servers, counted in a one-second window during the last minute, is greater than the threshold. Flows started by the network (as client) are not counted.
- The counter is a 16-bit value, so it cannot exceed 65535.
- The alert marks the network as the victim and is released when the value is not above the threshold.

**Configure:** Threshold in flows/sec, default 32768, range 1 to 65535 (operator: greater than).

### IP/MAC Reassoc/Spoofing {#ip-reassignment}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Community | Packet |

Alerts when an IP address that was seen with one MAC address is now seen with another one. It can be a DHCP change, a replaced device or an ARP spoofing / man-in-the-middle attempt.

**Triggered when:**
- The IP to MAC pairs are learned from DHCP replies (the client MAC and the assigned address) and from ARP replies (sender and target pairs).
- An alert is raised when an ARP reply binds an IPv4 address to a different MAC address than the one stored for that IP. The new MAC then replaces the old one.
- IP 0.0.0.0 and the MAC addresses 00:00:00:00:00:00 and FF:FF:FF:FF:FF:FF are ignored.
- The check does the work only through the interface setting that its enable switch turns on or off. Per the description, it works only for the built-in alert recipient.

**Configure:** No parameters: only the enable switch.

### Network Discovery {#network-discovery}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Enabled | Community | Interfaces that support network discovery (not mirrored/TAP interfaces) |

Records an informational (notice) alert each time the periodic network discovery runs, so the discovery activity is visible in the alert history.

**Triggered when:**
- The periodic network discovery of the interface has started and set its marker, which stays valid for 5 minutes.
- At its next minute run the check consumes the marker and stores one alert. Discovery is skipped on interfaces that do not support it.

**Configure:** No parameters: only the enable switch.

### Network Issues {#network-issues}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Community | All (needs TCP statistics) |

Alerts when TCP quality inside a local network is poor: too many retransmissions, out-of-order packets or lost packets. These point to congestion, a faulty link or an overloaded device.

**Triggered when:**
- Percentages are computed on the total packets of the network (inner + egress + ingress): retransmissions, packets out of order and lost packets, each summed over the three directions.
- The alert fires when any one of the three percentages is greater than its threshold. It is released when none is.
- The percentages are computed on the counters of the network as given to the check; the code does not take a difference with the previous run.

**Configure:** Three thresholds, all in percent of the packets, default 15%, range 1 to 99 (operator: greater than): Retransmission, Out of Order, Packet Loss.

### Network Score Per Host {#network-score-per-host}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Pro | All |

Alerts when the total score of a network is too high for the number of hosts it has. Useful to spot a network that is generating many problems without looking at each host.

**Triggered when:**
- The network score is greater than (threshold per host x number of hosts in the network). Example: 500 hosts and a threshold of 10 means an alert when the network score is above 5000.
- Released when the score is not above that product.

**Configure:** Max Score per Host, default 200 (operator: greater than).

### SYN Scan Victim {#syn-scan-victim}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | Packet |

Alerts when a local network receives many TCP connection attempts that are not answered, typical of a port scan or SYN flood against it.

**Triggered when:**
- In the last minute, the SYN packets (first packet of a TCP connection, SYN flag only) received by the network as server, minus the SYN-ACK replies sent by the network, are greater than the threshold.
- Only the first SYN of each flow is counted. Nothing is reported when SYN-ACKs are equal or more than SYNs.
- The network is marked as the victim. Released when the value is not above the threshold.

**Configure:** Threshold in SYNs/min, default 32768, range 1 to 65535 (operator: greater than).
