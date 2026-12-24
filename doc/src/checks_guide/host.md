---
title: "Host Checks: Scanners, Floods and Anomalous Hosts (Threat Detection)"
description: "Behavioural checks run on each host: port scans, floods, score anomalies, unexpected servers and contacts. Triggers, thresholds and settings."
outline: [2, 3]
---

# Host Checks {#host-checks}

Checks run periodically on each host seen by ntopng, local and remote, using the counters ntopng keeps for the host. Enable and configure them in **Settings › Behavioural Checks**; see [Behavioural Checks](/checks_guide/index.md) for categories and scores.

## Checks {#checks}

### Countries Contacts {#countries-contacts}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | Packet, ZMQ (flow collection) |

Detects a local host that talks to hosts in too many different countries, a typical sign of malware, scanning or data exfiltration.

**Triggered when:**
- A local host has contacted more than the threshold number of distinct countries (country of the peer, as geolocated by ntopng) since the last reset.
- The country list is cleared every 5 minutes, so the count is "distinct countries per 5 minutes". The check runs once per minute.
- Only local hosts are tracked. Peers without a known country are not counted. The check is not available on nEdge.
- The counter is stored in 8 bits: the maximum useful threshold is 255.

**Configure:** Threshold in Contacts (operator "greater than"), default 100, range 1 to 255.

### Host User Check Script {#custom-host-lua-script}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Community | Packet, ZMQ (flow collection) |

Lets you write your own Lua logic that runs on every host and raises a host alert when your code decides so.

**Triggered when:**
- The file `scripts/callbacks/checks/hosts/custom_host_lua_script.lua` exists in the ntopng install directory (a `.sample` file is shipped as a demo) and, when it runs for a host, it flags the host with an alert. The alert score and message come from your script.
- The script runs about once per minute for each host in memory; a host is evaluated at most once per packet timestamp.
- If the file is missing, ntopng logs a message once and the check does nothing. The check is not available on nEdge.

**Configure:** No parameters: only the enable switch.

### Dangerous Host {#dangerous-host}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Intrusion Detection and Prevention | Disabled | Community | Packet, ZMQ (flow collection) |

Raises an alert when a host keeps a very high behavioural score for several minutes. With Pro builds, such a host is also added to the "jailed hosts" pool.

**Triggered when:**
- The host score (client + server score) is above the threshold on more than 5 consecutive per-minute checks (that is, 6 or more minutes in a row). One check below the threshold resets the count.
- Pro builds: every time the alert is refreshed the host is queued for the jailed hosts pool for a limited time (its previous pool is remembered and restored). Jailed hosts are blocked only when nProbe runs in IPS mode or on nEdge. The description in the GUI mentions 30 minutes.

**Configure:** Threshold in Score (operator "greater than"), default 1000.

### DNS Server Contacts {#dns-contacts}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | Packet, ZMQ (flow collection) |

Detects a local client that uses many different DNS servers, which is unusual and can reveal malware, DNS tunnelling or misconfiguration.

**Triggered when:**
- The number of distinct servers a local host has contacted with DNS flows (estimated, approximate for large numbers) is greater than the threshold.
- Hosts that are DNS servers themselves (they provide the DNS service) are skipped.
- The counter grows from when ntopng first saw the host. The check runs once per minute.

**Configure:** Threshold in Contacts (operator "greater than"), default 5, range 1 to 65535.

### Flow Flood {#flow-flood}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | Packet, ZMQ (flow collection) |

Detects a host that opens an abnormal number of new flows in a very short time (flood or fast scan), or that receives them (is the victim).

**Triggered when:**
- Attacker: the number of new flows created by the host as client, counted in a window of about 2 to 3 seconds (best burst of the last minute), is greater than the threshold.
- Victim: only if the attacker test is false, the same count of new flows received by the host as server is greater than the threshold. The risk is assigned to the client in the attacker case, to the server in the victim case.
- The GUI unit is "Flows/sec", but the code compares the number of new flows in that short window.
- Counters are reset after every check (once per minute).

**Configure:** Threshold in Flows/sec (operator "greater than"), default 256, range 1 to 65535.

### Domain Names Contacts {#domain-names-contacts}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Community | Packet, ZMQ (flow collection) |

Detects a local host that resolves or contacts an unusual number of different domain names in one minute (e.g. DGA malware: domain names generated by an algorithm, or scraping).

**Triggered when:**
- The number of distinct domain names seen in the flows of a local host (estimated) is greater than the threshold.
- The counter is reset by the check itself, so it is "distinct domains per minute".
- Hosts that are DNS or SMTP servers, whether configured by hand or detected dynamically, are never reported.

**Configure:** Threshold in Contacts (operator "greater than"), default 250, range 1 to 65535.

### Host External Check (REST) {#external-host-script}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Community | Packet, ZMQ (flow collection) |

Lets an external tool raise a host alert through the ntopng REST API (for example a SIEM or a script of yours).

**Triggered when:**
- A client calls `/lua/rest/v2/trigger/host/alert.lua` with `ifid`, a host, an `info` text and optionally a `score` and an `alert_category`. The call is refused if this check is not enabled.
- The alert is stored directly; the host does not need to be active in memory, but some host metadata may be missing.

**Configure:** No parameters: only the enable switch.

### Unexpected Gateway {#unexpected-gateway}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | Packet, ZMQ (flow collection) |

Detects a device acting as a router that you did not list as an allowed gateway: a rogue router or a man-in-the-middle attempt.

**Triggered when:**
- The host is local, not a broadcast address, and ntopng considers it a gateway: its MAC is a networking device acting as router, with remote hosts reachable behind it.
- The IP is not declared as a gateway in the network configuration (Policies / Network Configuration).

**Configure:** No parameters in the dialog. Allowed gateways are configured in the network configuration.

### Remote Connection {#remote-connection}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Community | Packet, ZMQ (flow collection) |

Reports hosts that are using remote access tools (RDP, VNC, TeamViewer, VPN, file sharing...) toward the outside.

**Triggered when:**
- The host has at least one active flow, as client, whose application category is Remote Access, VPN or File Sharing and which is not local-to-local.
- The count comes from the flow check "Remote Access", which must be enabled; the host alert stays while such flows are active.

**Configure:** No parameters: only the enable switch.

### Too Many RX-only Host Contacts {#host-black-hole-contacts}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise L | Packet, ZMQ (flow collection) |

Detects a remote host that contacts many local hosts that never answer, which is the pattern of an Internet scanner probing your address space.

**Triggered when:**
- The host is not local, not broadcast or multicast, and the number of distinct hosts it contacted over TCP/UDP without getting any reply (estimated) is greater than 32.
- The threshold is fixed and cannot be changed (32) and cannot be changed.
- "RX-only" means peers that the host contacted and that never replied.
- Known issue: it is not certain that this switch controls the detection in this version.

**Configure:** No parameters: only the enable switch.

### ICMP Flood {#icmp-flood}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | Packet |

Detects ICMP floods (ping flood, smurf) sent by or received by a host.

**Triggered when:**
- Attacker: ICMP packets (ICMPv4 or ICMPv6, with more than 2 bytes of ICMP data) sent by the host, counted in a window of about 2 to 3 seconds (best burst of the last minute), exceed the threshold.
- Victim: if not an attacker, the same count of ICMP packets received exceeds the threshold.
- Counters are read from live packets and reset after each per-minute check.

**Configure:** Threshold in ICMP Pkts/sec (operator "greater than"), default 250, range 1 to 65535.

### NTP Server Contacts {#ntp-contacts}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | Packet, ZMQ (flow collection) |

Detects a local client that talks to many different NTP (time) servers, unusual for normal hosts and typical of scanning or NTP abuse.

**Triggered when:**
- The number of distinct servers the local host has contacted with NTP flows (estimated) is greater than the threshold.
- The host is not itself an NTP server.
- The counter grows from when ntopng first saw the host. The check runs once per minute.

**Configure:** Threshold in Contacts (operator "greater than"), default 5, range 1 to 65535.

### SMTP Server Contacts {#smtp-contacts}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Community | Packet, ZMQ (flow collection) |

Detects a local client that sends mail directly to many different SMTP servers, a sign of a spam bot or mass mailer.

**Triggered when:**
- The number of distinct servers the local host has contacted with SMTP or SMTPS flows (estimated) is greater than the threshold.
- Hosts that provide the SMTP service are skipped.
- The counter grows from when ntopng first saw the host. The check runs once per minute.

**Configure:** Threshold in Contacts (operator "greater than"), default 5, range 1 to 65535.

### Scan {#scan}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Enterprise M | Any interface; needs Historical Flows (ClickHouse) |

Finds hosts that scan ports, services or networks, by looking at the flows stored in the database.

**Triggered when:**
- Runs every 5 minutes on flows of the last 8 minutes. It does nothing if ClickHouse is not enabled.
- Only flows that were not answered (at most 1 packet from the server) and that are not DNS are considered.
- Port Scan: one source reaches at least N distinct destination ports on the same destination host (first 1000 results).
- Service Scan: one source reaches at least N distinct hosts on the same destination port. Not reported if the same source already has a port scan with 10 or more victims.
- Service Down: at least N distinct source ports from one source toward the same destination and port without replies, which suggests a service that does not answer.
- Network Scan: one source reaches at least N distinct hosts of the same local network. Not reported for sources already reported as Service Scan.
- Each alert has score 100; the attacker (and for port scans the victim) host receives it.

**Configure:** Four thresholds, each can be switched off: Port Scan (Ports, default 20, range 1 to 1000), Service Scan (Hosts, default 50), Service Down (Flows, default 50), Network Scan (Hosts, default 100); all ranges 1 to 1000.

### Scan (Realtime) {#scan-realtime}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Enterprise L | Packet (counters from live packets); ZMQ for flow based counters |

Collection of scan detections on live traffic (no ClickHouse needed): the host is flagged as scanner when any of the sub-conditions below is true.

**Triggered when (one per-minute check, any of these):**
- Incomplete flows: more than 32 TCP incomplete 3-way-handshake / unidirectional UDP flows created by the host since the last check.
- RX-only host scan: the host is RX-only unicast (it never transmits) and more than 16 peers, or more than 16 of its ports, were contacted without any reply from it, as server.
- SYN scan: SYNs sent minus SYN-ACKs received in the last minute is greater than 256.
- FIN scan: FINs sent minus FIN-ACKs received in the last minute is greater than 256.
- RST scan: more than 256 RSTs sent in a burst of about 2 to 3 seconds.
- A single alert lists all matching sub-conditions.

**Configure:** The dialog has no fields. Thresholds are fixed (32, 16, 256, 256, 256).

### Score Anomaly {#score-anomaly}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise L | Packet, ZMQ (flow collection) |

Detects a sudden rise of a host score compared with its own history, for example when a host starts behaving badly.

**Triggered when (client side first, then server side):**
- The score is sampled every 5 minutes and compared with a band predicted by a double exponential smoothing model.
- All must be true: the model reports an anomaly; the value is above the upper bound; at least 12 samples (1 hour) were collected; at least 2 consecutive samples above the bound (10 minutes); score at least 50; value exceeds the upper bound by at least 10 points and at least the configured percentage of the bound.
- Drops below the expected range are ignored.

**Configure:** Threshold in % (minimum increase above the upper bound), default 25.

### Server Port Detected {#server-ports-contacts}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Enterprise L | Packet, ZMQ (flow collection) |

Reports when a local host starts to serve on a new port (new service, backdoor, unexpected server).

**Triggered when:**
- A local host is seen as server on a TCP/UDP port that was never seen for it, and more than the host learning period has passed since the host was first seen (default 2 hours, from the global preferences).
- One alert per new port and protocol; the alert is stored directly (not engaged).
- Reports are dropped if the internal queue of new ports is full. The check is not available on nEdge.

**Configure:** No parameters: only the enable switch. The learning period is a global preference.

### Flows Anomaly {#flows-anomaly}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Enterprise L | Packet, ZMQ (flow collection) |

Detects an unusual number of active flows for a host compared with its own history (scans, DoS, malware, or a service that has stopped).

**Triggered when:**
- Every 5 minutes ntopng feeds the number of active flows as client and as server of the host to a double exponential smoothing model; the alert is raised when the value is outside the predicted band (above or below).
- The client side is checked first (risk to the host), then the server side.
- The alert shows value, lower and upper bound.

**Configure:** No parameters: only the enable switch.

### DNS Flood {#dns-flood}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Enterprise M | Packet |

Detects DNS floods or amplification traffic sent or received by a host.

**Triggered when:**
- Attacker: DNS packets sent by the host (UDP and TCP, including zero-payload TCP segments) in a window of about 2 to 3 seconds (best burst of the last minute) exceed the threshold.
- Victim: if not an attacker, the same count of DNS packets received exceeds the threshold.
- Counters are reset after each per-minute check.

**Configure:** Threshold in Flows/sec (operator "greater than"), default 750, range 1 to 65535. The count is of DNS packets in the short window.

### SNMP Flood {#snmp-flood}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Enterprise M | Packet |

Detects SNMP floods or scans (including reflection attacks) sent or received by a host.

**Triggered when:**
- Attacker: SNMP packets sent by the host in a window of about 2 to 3 seconds (best burst of the last minute) exceed the threshold.
- Victim: if not an attacker, the same count of SNMP packets received exceeds the threshold.
- Counters are reset after each per-minute check.

**Configure:** Threshold in Flows/sec (operator "greater than"), default 750, range 1 to 65535. The count is of SNMP packets in the short window.

### NAT Detected {#nat-detected}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Enterprise L | Packet, ZMQ (flow collection) |

Detects an IP address that hides several devices with different operating systems, meaning a NAT or router is in use (shadow IT, unauthorized access point).

**Triggered when:**
- ntopng learned a first OS for the host and later observed a different one (for example from TCP fingerprints); the previous OS is kept as "alternative OS" and the host is flagged while it is set.


**Configure:** No parameters in the dialog.

### Suspicious Domain Scan {#suspicious-domain-scan}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Enterprise M | Any interface; needs Historical Flows (ClickHouse) |

Detects a host that uses an unusually high number of different domain names toward the same server (virtual host scan, domain fronting or enumeration).

**Triggered when:**
- Runs once per hour and does nothing without ClickHouse.
- In the flows of the last hour of the interface, a source/destination pair with a non-empty domain name, excluding DNS, has more than the threshold number of distinct domain names.
- The alert is raised for the source host; the destination is the victim.

**Configure:** Threshold in Domains (operator "greater than"), default 100, range 1 to 1000.

### VPN Detection {#vpn-detection}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Pro | Packet, ZMQ (flow collection) |

Detects a local host that probably connects through a VPN tunnel, i.e. whose traffic goes mostly to the outside while its DNS and local activity suggest a tunnel.

**Triggered when:**
- Each minute, for a local host, ntopng counts new flows it started toward local servers (L) and toward remote servers (R). With more than 10 flows toward local servers, a ratio L/R above 5 (500 percent) and more than 10 DNS queries sent, the minute is marked as suspect.
- The host is flagged after more than 3 consecutive suspect minutes. A minute under the ratio resets the count.
- The heuristic is based on flow counts; it is not a signature of any VPN protocol.

**Configure:** No parameters in the dialog (empty item list).

### Vulnerable Service Reached from Outside {#vulnerable-service}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise L | Any interface; needs Historical Flows (ClickHouse) and the Wazuh indexer |

Warns when somebody outside your networks is using a service that runs vulnerable software: the first thing an attacker
looks for, and the first thing to update or close.

**Triggered when:**
- Runs every 5 minutes. It does nothing without ClickHouse or without a source of vulnerabilities (today Wazuh, with the
  [Wazuh indexer](/third_party_integrations/wazuh.md#vulnerabilities) set in the preferences).
- A host has a software package with critical or high open vulnerabilities (CVEs) serving one of its ports, and that port
  answered clients from outside your networks in the last 10 minutes. The package serving the port is the one an agent
  reports for it, otherwise the one of the process listening on it, otherwise the usual software of the port (e.g.
  OpenSSH on 22), as shown in the [Listening Ports](/ui_guide/details/host_details.md#tab-listening-ports) tab.
- One alert for each service (host, protocol and port): Critical when the package has critical vulnerabilities, Error
  with high ones. It stays engaged while the outside clients keep using the service and ends by itself when they stop.
- The alert says the package and version, the port, the number of critical and high vulnerabilities and of outside
  clients, with a link to the Listening Ports tab of the host. The Endpoint Security row of the host Overview lists the
  same services first. Vulnerability scanners can report false positives: check the package before acting.

**Configure:** No parameters: only the enable switch.

### Wazuh Info Changed {#wazuh-info-changed}

| Category | Default | License | Interfaces |
|---|---|---|---|
| System | Disabled | Enterprise M | Not applicable (data comes from the Wazuh integration) |

Raises an alert when the information that Wazuh reports for an asset changes, so you notice a new open port or a new network interface.

**Triggered when:**
- The asset information exported by Wazuh differs from the previously stored one: a new open port, a port no longer open, a process that changed, or a network interface added or removed (by interface name).
- The alert is raised by the Wazuh integration when it receives the event.

**Configure:** No parameters: only the enable switch.
