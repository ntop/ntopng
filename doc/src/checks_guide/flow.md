---
title: "Flow Checks: Threat Detection on Every Connection (DPI, TLS, DNS, HTTP)"
description: "Behavioural checks run on each network flow: nDPI flow risks, TLS and DNS anomalies, blacklists, exfiltration, ICS/OT protocols. Triggers and settings."
outline: [2, 3]
---

# Flow Checks {#flow-checks}

Checks run on each flow (connection) while it is active and when it ends. Most use nDPI deep packet inspection (DPI): they work on packet interfaces and, when the flow exporter sends the same information, on collected flows (ZMQ). Enable and configure them in **Settings › Behavioural Checks**; see [Behavioural Checks](/checks_guide/index.md) for categories and scores.

## Checks {#checks}

### ACL Violation (ICMP/TCP/UDP) {#access-control-list}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Enterprise L | Packet, ZMQ (flow collection) |

Raises an alert when an ICMP, TCP or UDP flow does not follow the rules of the Access Control List page. It only reports: the traffic is not blocked.

**Triggered when:**
- The flow is TCP, UDP or ICMP (other protocols are never checked).
- The check runs when the application protocol is detected and again when the flow ends.
- If the ACL has a list of hosts, flows where neither the client nor the server is in that list are skipped.
- The flow does not match any allowed rule of the [Access Control List](/ui_guide/admin/access_control_list.md).
- Not evaluated at all when ntopng runs in AS mode (the ACL is per device).
- The client gets the highest share of the score; the server score is not increased.

**Configure:** No parameters: only the enable switch. The rules are edited in the Access Control List page.

### Binary App/.exe Transfer {#binary-application-transfer}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects the download or upload (attempt) of an executable program, a common step in malware delivery. The server is marked as the attacker, since it may be serving a malicious file.

**Triggered when:**
- nDPI (the traffic classification engine) sets the flow risk `NDPI_BINARY_APPLICATION_TRANSFER` on the flow. The alert is raised as soon as the application protocol is detected.
- nDPI sets this risk when it sees: an ELF header (Linux executable) or a Portable Executable header (Windows `.exe`/`.dll`) in the payload; in HTTP, executable first bytes (Windows, ELF, Unix script `#!/`, Android dex), an executable MIME type, or an executable file name in `Content-Disposition`; over SMB, a file name with an executable extension.
- HTTP transfers from `*.windowsupdate.com`, `*.microsoft.com`, `*.office365.com` and `*.windows.com` are excluded.
- If the HTTP answer is not 2xx the risk text says "(attempt)": the alert still fires.

**Configure:** No parameters: only the enable switch.

### Blacklisted Flow {#blacklisted}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Raises an alert when the traffic belongs to the malware category (for example a blacklisted domain) even though neither host IP is on a blacklist.

**Triggered when:**
- When the protocol is detected, the nDPI category of the flow is Malware.
- And neither the client nor the server is a blacklisted host. If one is, the Blacklisted Client Contact or Blacklisted Server Contact checks apply instead.

**Configure:** No parameters: only the enable switch.

### Blacklisted Client Contact {#blacklisted-client-contact}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

A remote host that is on a blacklist (IP lists of known attackers) contacted a local host and got an answer.

**Triggered when:**
- When the protocol is detected, the client is blacklisted and the flow is remote to local (client is not a local host, server is).
- And the server replied: for TCP, the three-way handshake completed; for other protocols, at least one packet went from server to client. Contacts the local host ignored are not reported.
- The client is flagged as attacker; the server as victim unless it is blacklisted too. Score: Notice.

**Configure:** No parameters: only the enable switch.

### Blacklisted Server Contact {#blacklisted-server-contact}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

A local host contacted a remote host that is on a blacklist, for example a command-and-control server of a botnet.

**Triggered when:**
- When the protocol is detected, the server is blacklisted and the flow is local to remote (client is a local host, server is not).
- No answer from the server is required.
- ICMP flows get the lowest score (Notice), because an ICMP message may be only the echo of an earlier contact (for example port unreachable).
- Both peers are flagged as attackers.

**Configure:** No parameters: only the enable switch.

### Broadcast Non-UDP Traffic {#broadcast-non-udp-traffic}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

A host sent TCP, ICMP or another non-UDP protocol to a broadcast address. Normal broadcasts use UDP, so this can be a scan looking for devices in the network.

**Triggered when:**
- At the first packet of the flow, the L4 protocol is not UDP.
- And the destination (server) IP is a broadcast address, or the destination MAC is the broadcast MAC.
- The client is flagged as attacker.

**Configure:** No parameters: only the enable switch.

### TCP With No Answer {#connection-failed}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Enabled | Professional or higher | Packet, ZMQ (flow collection) |

A client tried to open a TCP connection and the server never answered: closed port, filtered by a firewall, or host down. Many of them in a row is typical of a scan.

**Triggered when:**
- The flow is TCP and the client sent a SYN (connection request).
- And the server sent no bytes at all.
- Checked at each periodic update of the flow and when it ends. The client is flagged as attacker and the server as victim.

**Configure:** No parameters: only the enable switch.

### Blacklisted Country {#country-check}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | Packet, ZMQ (flow collection) |

Alerts on traffic with hosts located in countries you consider forbidden or high risk.

**Triggered when:**
- When the protocol is detected, the country of the client or of the server (from the GeoIP database) is in the configured list.
- Nothing happens while the list is empty.
- If the server is in a listed country, the client is the one at risk: the client score is higher. If only the client is in a listed country, the client is flagged as attacker and the server as victim.

**Configure:** Country list, written as two-letter country codes separated by commas (for example `IT,FR,DE,UK`). Default: empty.

### Flow User Check Script {#custom-lua-script}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | Packet, ZMQ (flow collection) |

Runs your own Lua scripts on flows and raises an alert when a script decides so. Use it for rules that no built-in check covers.

**Triggered when:**
- A `.lua` file in the custom flows directory (`/etc/ntopng/custom_checks/flows`, or `/usr/local/etc/ntopng/custom_checks/flows` on some builds) returns a table with a `check` function, and that function calls `flow.triggerAlert("message")`.
- Each script chooses when it runs with `hooks`: protocol detected (`detected`), periodic update (`periodic`) and flow end (`end`). Default: all three.
- Optional `filter` and `exclude` tables (client/server IP or CIDR, ports, L4 protocol, nDPI protocol, host pool) are evaluated first: your script only runs on matching flows.
- Optional `title` (default: the file name) and `score` (default 50). A script with errors is reported once and not run on every flow.

**Configure:** No parameters: only the enable switch. All the logic is in the script files.

### ICMP Data Exfiltration {#data-exfiltration}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise M | Packet |

Detects data leaving the network hidden inside ICMP packets (ping tunnels). Both peers are flagged as attackers because both need the exfiltration software.

**Triggered when:**
- The flow is ICMP, checked at each periodic update.
- And one of these is true: an ICMPv4 echo request/reply with payload larger than 128 bytes; an ICMPv6 echo request/reply with payload larger than 256 bytes; any other ICMP message type; or the flow carries more than 1 MB of payload.
- And the entropy of the ICMP packet payloads is above 0.5 (payloads differ from each other). Flows with near-identical payloads (usually a network problem, not exfiltration) are ignored.

**Configure:** No parameters: only the enable switch.

### Susp. Device Protocol {#device-protocol-not-allowed}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

A device used an application that its device type is not allowed to use (for example a printer browsing the web).

**Triggered when:**
- When the protocol is detected, the application protocol of the flow is not allowed for the client device, or for the server device.
- The server side counts only if the server sent at least one byte back.
- Rules are set in [Allowed Applications](/ui_guide/admin/device_protocols.md); on nEdge, in the user device protocol page, where the rule applies to devices that are not assigned.
- For unicast flows the device that broke the rule is flagged as attacker; the other peer is not flagged.

**Configure:** No parameters in the dialog: only the enable switch. The allowed applications are edited in their own page.

### DNS Data Exfiltration {#dns-data-exfiltration}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise M | Packet |

Detects a DNS flow that exchanges too many packets, a sign of data smuggled in DNS queries (DNS tunnelling). Both peers are flagged as attackers.

**Triggered when:**
- The flow is DNS over UDP.
- And client-to-server plus server-to-client packets are more than 10 (fixed value).
- Checked at each periodic update and when the flow ends.

**Configure:** No parameters: only the enable switch.

### Elephant Flows {#elephant-flows}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Professional or higher | Packet, ZMQ (flow collection) |

A flow moved a huge volume of data between a local and a remote host: backups, unexpected uploads or data theft.

**Triggered when:**
- The flow is local to remote or remote to local. Local-to-local and remote-to-remote flows are ignored.
- The bytes sent from local to remote reach the Local to Remote threshold, or the bytes received by the local host reach the Remote to Local threshold.
- Checked at each periodic update and when the flow ends. If the alert exists, it is refreshed with the new volumes instead of creating another one.
- The client is scored high when the exceeded direction is the one it started (upload from a local client, download to a local client), and low otherwise.
- The default exceptions skip these application categories: Data Transfer, Cloud, Software Update, Streaming and VPN. You can edit the exceptions in the dialog.

**Configure:** Elephant Flows Threshold (Local To Remote): default 1 GB (1073741824 bytes). Elephant Flows Threshold (Remote To Local): default 1 GB. Excluded applications and categories: default as above.

### External Alert {#external-alert-check}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Other | Enabled | Community (Suricata scoring: Enterprise M) | Packet, ZMQ (flow collection) |

Turns alerts sent by an external tool (for example Suricata, an intrusion detection system, through Syslog) into ntopng flow alerts.

**Triggered when:**
- The flow has an external alert attached by a collector, checked when the protocol is detected and when the flow ends.
- With Enterprise M, alerts whose source is `suricata` get the client/server score split based on the Suricata category (taken from the alert category or guessed from the signature scope). The category does not change the alert itself.

**Configure:** No parameters: only the enable switch.

### Host Policy {#host-policy}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Enterprise L | Packet, ZMQ (flow collection) |

Alerts when a host connects somewhere that the policies of the Network Policy page do not allow, for example a restricted host talking to the Internet.

**Triggered when:**
- A Network Policy configuration exists and the client IP is in it (client not in the policy: nothing happens).
- When the protocol is detected, the client is not whitelisted (by IP or by MAC) and the server is not whitelisted, and one of these holds:
  - the client is a Restricted host and the server is a public IP address;
  - the client is a Restricted host and the server is a Core host;
  - the client is a Core host (any non-whitelisted server).
- Ignored: ICMP other than echo request, flows with no client bytes, TCP flows reset by RST. For flows that ntopng swapped, the real initiator is used.
- The client is flagged as attacker.

**Configure:** No parameters in the dialog: only the enable switch. Policies are in the **Policies** tab of [Network Configuration](/ui_guide/admin/network_config.md).

### IEC Invalid Command Transition {#iec-invalid-command-transition}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | Packet |

On IEC 60870-5-104 (a SCADA/power-grid protocol on TCP port 2404), alerts when too many consecutive messages go between "command" and "measure" types, which is not normal operation of a control link.

**Triggered when:**
- The IEC 104 flow is analysed from its packets, counting transitions between consecutive information messages (type I). "Measure" TypeIDs are 40 or lower and 70; "command" TypeIDs are 45 to 64 and 100 to 107.
- The alert fires once per flow when there are more than 20 measure-to-command transitions, or more than 20 command-to-measure transitions, or more than 5 command-to-command transitions.
- Enabling the check stores a flag in Redis that the IEC analysis reads.
- Known issue: in this version enabling the check does not activate the detection, so the alert is not raised.

**Configure:** No parameters: only the enable switch.

### IEC Invalid Transition {#iec-invalid-transition}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | Packet |

Detects an IEC 60870-5-104 (IEC 104, a SCADA protocol used in power grids) flow that starts using a sequence of message types never seen before on that flow. A new sequence can mean a rogue or compromised controller.

**Triggered when:**
- The flow is IEC 60870-5-104 (detected by nDPI) on a packet interface.
- In the I-format messages (the ones carrying data), the pair "previous TypeID, current TypeID" has not been seen before on the same flow.
- The flow has already lasted longer than the IEC60870 Learning Period (default 6 hours, minimum 1 hour). During the learning period new pairs are only recorded and never alert.
- Each new pair alerts once; it is then added to the known pairs of that flow.
- The check state is kept per flow: a new flow starts its own learning period.

**Configure:** No parameters: only the enable switch. The learning period is a global setting in Settings › Preferences › OT Protocols › IEC60870 Learning Period.

### IEC Unexpected TypeID {#iec-unexpected-type-id}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | Packet |

Detects IEC 60870-5-104 messages that use a TypeID (the message kind: measurement, command, ...) outside the list you allow. Useful to spot commands that should never appear on a monitoring-only link.

**Triggered when:**
- The flow is IEC 60870-5-104 on a packet interface and an I-format message is parsed.
- The TypeID of the message is in the range 0 to 127 and is not in the allowed list (TypeIDs from 128 up are not checked).
- It alerts for every such message, not once per flow.
- When the check is disabled, all TypeIDs are treated as allowed.

**Configure:** Edit dialog, list field "Allowed TypeIDs" (comma separated values of IEC 60870-5-104 TypeIDs, for example 1,2,3,4). Default: 9, 13, 36, 45, 46, 48, 30, 103, 100, 37.

### Invalid DNS Query {#invalid-dns-query}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise M | Packet, ZMQ (flow collection) |

Detects DNS queries with characters that are not valid in a domain name, or a very long name. Both are typical of DNS tunnelling and data exfiltration, and of malware using made-up names.

**Triggered when:**
- The flow is DNS and its last query contains invalid characters (nDPI "invalid characters" risk) or is longer than 96 characters.
- The query domain is not in the excluded domain list (the list is matched against the lower-cased query).
- Checked once, as soon as the DNS protocol is detected. The client is marked as the attacker.

**Configure:** Edit dialog, list field "Excluded Domains" (domains to exclude from invalid queries). Default: `sophosxl.net`.

### Known Proto on Non Std Port {#known-proto-on-non-std-port}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects a well-known application running on a port that is not its usual one (for example HTTP on 8080). Attackers use it to hide traffic from port-based filtering.

**Triggered when:**
- nDPI identifies the application by content (deep packet inspection) and the flow ports do not match any default port of that protocol (for example HTTP expected on port 80, found on 9099). Applies to TCP and UDP.
- Not raised for STUN, BitTorrent, PROFINET/IO, Ookla speed tests detected by aggressive DPI, and for FTP data.
- Not raised when the only default ports known for the protocol come from custom nDPI rules.
- The alert is raised as soon as the protocol is detected.

**Configure:** No parameters: only the enable switch.

### Service Map Lateral Movement Detection {#lateral-movement}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise L | Packet, ZMQ (flow collection) |

Detects a flow between hosts that the Service Map marks as denied, i.e. a communication that is not allowed by the learned (or configured) service policy. It is a typical sign of an attacker moving from host to host. Traffic behaviour analysis must be enabled for it to work.

**Triggered when:**
- The flow matches a Service Map entry whose status is "denied". The flow is then flagged as lateral movement and the alert is raised as soon as the protocol is detected.
- Not available on nEdge builds.
- How an entry becomes "denied" (policy after the learning period, or set by hand) is not documented in this check.

**Configure:** No parameters: only the enable switch.

### Long Lived {#long-lived}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Pro | Packet, ZMQ (flow collection) |

Detects flows that stay open much longer than normal. Very long connections can be a backdoor, a tunnel or a forgotten session.

**Triggered when:**
- The flow duration is greater than the configured minimum duration (default 12 hours).
- The server address is a non-empty unicast address.
- The application category is not VPN, Database, Remote Access or Streaming (long connections are normal there). A default exclusion for the Database category is also pre-set in the filters.
- It is evaluated at each periodic flow update and when the flow ends.

**Configure:** Edit dialog, field "Minimum duration" with a Minutes/Hours/Days selector. Default: 12 hours (43200 seconds). Range: 1 to 59 minutes, 1 to 23 hours or 1 to 365 days.

### Low Goodput Ratio {#low-goodput}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Enabled | Community | Packet |

Detects TCP flows where most of the bytes are protocol overhead and little is real data (many tiny packets). It points to network problems, misbehaving applications or scans and slow attacks. Goodput ratio: share of the traffic that is application payload.

**Triggered when:**
- The flow is TCP, the three-way handshake completed, and it has more than 3 packets.
- The goodput ratio is 60% or less.
- Not evaluated on sampled-traffic interfaces, and not available on nEdge.
- Excluded applications: mDNS, ntop, Signal, QQ, IRC, Telnet, SSH, WhatsApp (also call and files), Telegram, KakaoTalk (also voice), WeChat.
- It is evaluated at each periodic flow update and when the flow ends.

**Configure:** No parameters: only the enable switch. The excluded applications are the default filters and can be edited as check filters.

### ModbusTCP Invalid Transition {#modbus-invalid-transition}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Enterprise L | Packet |

Detects a Modbus/TCP (an industrial control protocol) flow that starts using a sequence of function codes never seen before on that flow. It can reveal an unexpected client sending new kinds of requests to a PLC.

**Triggered when:**
- The flow is Modbus/TCP detected by DPI on a packet interface (malformed packets, where the length field does not match, are ignored).
- The pair "previous function code, current function code" has not been seen before on the same flow.
- The flow has lasted longer than the ModbusTCP Learning Period (default 6 hours, minimum 1 hour); before that, pairs are only learned.
- State is kept per flow.

**Configure:** No parameters: only the enable switch. The learning period is a global setting in Settings › Preferences › OT Protocols › ModbusTCP Learning Period.

### ModbusTCP Too Many Exceptions {#modbus-too-many-exceptions}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Enterprise L | Packet |

Detects a Modbus/TCP flow where the server answers with many exception (error) responses. It often means scanning, wrong addresses or unsupported commands.

**Triggered when:**
- The flow is Modbus/TCP detected by DPI on a packet interface.
- The number of exception responses (function code with the high bit set) in the flow reaches exactly the threshold. It alerts once per flow, when the counter reaches the value.

**Configure:** Edit dialog, threshold field "Exceptions" (operator fixed to "greater than"). Default: 5. Range: 1 to 255.

### ModbusTCP Unexpected Function Code {#modbus-unexpected-function-code}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Enterprise L | Packet |

Detects Modbus/TCP requests that use a function code outside the list you allow (for example write commands on a read-only link).

**Triggered when:**
- The flow is Modbus/TCP detected by DPI on a packet interface, and the packet is a request (query).
- The function code is not in the allowed list. It alerts the first time each function code is seen in the flow.
- When the check is disabled, all function codes are treated as allowed.

**Configure:** Edit dialog, list field "Allowed Function Codes" (comma separated ModbusTCP function codes, for example 1,2,3,4). Default: 3, 6, 16.

### Possible AI Inference Traffic {#ndpi-ai-inference-traffic}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects flows that probably go to a self-hosted LLM server (such as vLLM or llama.cpp). Useful to find unmanaged AI services on the network.

**Triggered when:**
- nDPI sets the "Possible AI Inference Traffic" flow risk: according to the nDPI documentation, TLS/HTTP traffic likely used to access a self-hosted LLM based on applications such as vLLM or llama.cpp.
- The exact detection rules are internal to nDPI.
- The alert is raised as soon as the protocol is detected.

**Configure:** No parameters: only the enable switch.

### Anonymous Subscriber {#ndpi-anonymous-subscriber}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects traffic whose client address is anonymized, so it cannot identify the real subscriber: a Tor exit node or an iCloud Private Relay address.

**Triggered when:**
- The client IP of the flow is in the nDPI lists of Tor exit nodes or of iCloud Private Relay addresses (IPv4 and IPv6).
- Only the client address is checked, never the server. For IPv4, both addresses must be public.
- The two lists can be turned off in nDPI configuration; with a list off, its addresses never alert.

**Configure:** No parameters: only the enable switch.

### Binary Data Transfer {#ndpi-binary-data-transfer}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects an HTTP download or upload of binary data (archives, generic binary files). It can be malware delivery or data theft.

**Triggered when:**
- The flow is HTTP and nDPI sees an HTTP response with one of these content types: `application/octet-stream`, `application/bz*`, `application/x-tar`, `application/x-zip` or `application/x-bzip`. Windows Update traffic is excluded.
- Or the response has a Content-Disposition attachment with a file name that is not an executable (.exe, .msi and .cab are reported as binary application transfer by another check).
- If the HTTP status is not 2xx the risk text says "(attempt)" but the alert is still raised.

**Configure:** No parameters: only the enable switch.

### Clear-Text Credentials {#ndpi-clear-text-credentials}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects passwords sent unencrypted, so anyone on the path can read them.

**Triggered when:**
- nDPI finds credentials in a clear-text protocol: FTP (USER command), Telnet, POP3, IMAP, SMTP, IRC, rsh, or HTTP.
- For HTTP: a request with an `Authorization: Basic` or `Digest` header, or a form body with the `password` or `pwd` field.
- HTTP without credentials does not alert. The alert is raised as soon as the protocol is detected.

**Configure:** No parameters: only the enable switch.

### Desktop/File Sharing {#ndpi-desktop-or-file-sharing-session}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects remote desktop and remote assistance sessions. They are legitimate tools but also a common way for attackers (and unauthorized support staff) to control a host.

**Triggered when:**
- nDPI detects one of: RDP, VNC, TeamViewer (UDP), AnyDesk, NoMachine, Radmin.
- The alert is raised as soon as the protocol is detected.

**Configure:** No parameters: only the enable switch.

### Fragmented DNS Message {#ndpi-dns-fragmented}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects DNS packets split in IP fragments. DNS over UDP should fit in one packet, so fragments suggest DNS used to carry data (tunnelling), an attack, or a misconfiguration.

**Triggered when:**
- The flow is DNS and a packet is an IPv4 fragment (More Fragments flag set or invalid or fragmented header) or an IPv6 packet with a Fragment extension header.
- The alert is raised as soon as the protocol is detected.

**Configure:** No parameters: only the enable switch.

### Large DNS Packet (512+ bytes) {#ndpi-dns-large-packet}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects DNS messages over UDP that are bigger than the classic 512-byte limit. Oversized DNS packets can carry hidden data (DNS tunnelling) or point to a misconfigured resolver.

**Triggered when:**
- nDPI classifies the flow as DNS (master protocol DNS) over UDP.
- The DNS payload is longer than 512 bytes and longer than the EDNS0 UDP size announced in that same packet (a packet without an EDNS0 size is compared with 0, so any packet above 512 bytes counts).
- The alert is raised once the flow protocol is detected. The client is not marked as attacker or victim.
- On ZMQ interfaces the risk comes from the flow exporter, so it depends on the exporter's nDPI.

**Configure:** No parameters: only the enable switch.

### Susp. DNS Traffic {#ndpi-dns-suspicious-traffic}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects DNS requests that look odd: obsolete record types or very long host names, typical of DNS tunnelling and data exfiltration.

**Triggered when:**
- nDPI sees a DNS message with an obsolete or unassigned record type (type numbers 3, 4, 7 to 11, 13, 14, 17, 19 to 27, 30 to 32, 34, 38, 40, 42, 56 to 58, 99 to 107, 253, 254, 259 and the other numbers listed in nDPI `ndpi_check_dns_type`), message "Obsolete DNS record type: N".
- Or the first label of a queried host name (the part before the first dot) is longer than 48 characters, message "Long DNS host name". Not applied to reverse lookups (`.in-addr.`), to mDNS, or to names ending in `multi.surbl.org`, `spamhaus.org`, `rackcdn.com`, `akamaiedge.net`, `mx-verification.google.com`, `amazonaws.com`.
- The client is marked as attacker and the server as victim.

**Configure:** No parameters: only the enable switch.

### Error Code {#ndpi-error-code-detected}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Reports flows where the server answered with an error. Useful to spot scans, broken applications or probing of missing pages.

**Triggered when:**
- An HTTP response has status code 400 or higher (and not above 509; out-of-range codes are ignored), message "HTTP Error Code N".
- Or a DNS response has a non-zero reply code (for example NXDOMAIN or SERVFAIL).
- nDPI also sets this risk for SNMP errors and Apache Thrift exceptions.
- No attacker or victim is assigned. The score is low.

**Configure:** No parameters: only the enable switch.

### Crawler/Bot {#ndpi-http-crawler-bot}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Reports HTTP clients that identify themselves as web crawlers or robots. Often harmless (search engines), but also a way to see scrapers and scanners.

**Triggered when:**
- The HTTP `User-Agent` contains `+http:` or ` http:` (a space before), or the text "Crawler" or "Bot" in any letter case (this also matches "robot").
- nDPI also flags some client IP ranges of known crawlers (built-in list).
- No attacker or victim is assigned.

**Configure:** No parameters: only the enable switch.

### HTTP Obsolete Server {#ndpi-http-obsolete-server}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects HTTP servers that announce an old, unsupported software version. Old servers usually have known vulnerabilities.

**Triggered when:**
- The HTTP response `Server` header starts with `Apache/` followed by a version lower than 2.4.0, or with `nginx/` followed by a version lower than 1.22.0 (header longer than 7 characters, version in the form X.Y.Z).
- Other server software and versions that the header does not show are not checked.
- No attacker or victim is assigned. The server is the accountable side.

**Configure:** No parameters: only the enable switch.

### HTTP Susp. Content {#ndpi-http-suspicious-content}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects HTTP bodies that should be text but start with binary bytes, a common way to hide a payload inside HTTP.

**Triggered when:**
- The first 4 bytes of the checked HTTP content are not all printable characters (letters, digits, punctuation, tab, CR, LF).
- Not raised if the content starts with a UTF-8 or UTF-16 byte order mark, or with the gzip signature `1F 8B 08 00`. Content shorter than 4 bytes is not checked.
- The message shows the first 4 bytes in hex, for example "Susp content 4D5A9000". The server is the accountable side.

**Configure:** No parameters: only the enable switch.

### HTTP Susp. Header {#ndpi-http-suspicious-header}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects HTTP headers that are inconsistent or contain strange characters, often seen in scans and web attacks.

**Triggered when:**
- The `Host` header is an IPv4 address that differs from the destination IP address of the packet ("HTTP Host header IP x does not match server IP y").
- Or the `Server` header contains a non-printable character ("Suspicious Agent").
- The client is marked as attacker and the server as victim.

**Configure:** No parameters: only the enable switch.

### HTTP Susp. URL {#ndpi-http-suspicious-url}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Meant to detect HTTP requests with a suspicious URL, for example path traversal.

**Triggered when:**
- nDPI sets the risk `NDPI_HTTP_SUSPICIOUS_URL` and the flow is received by ntopng. In the nDPI source read here, the HTTP dissector computes this risk for URLs containing `..` (path traversal) in `ndpi_validate_url` but returns before setting it on the flow, so the alert is not documented as reachable from the HTTP dissector in this version. XSS, SQL injection and RCE URLs are covered by other checks.
- If it fires, the client is marked as attacker and the server as victim.

**Configure:** No parameters: only the enable switch.

### HTTP Susp. User-Agent {#ndpi-http-suspicious-user-agent}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects HTTP clients with an empty or abnormal `User-Agent` header, typical of scripts, scanners and exploit tools.

**Triggered when:**
- The `User-Agent` is empty or missing (not applied to flows in the nDPI category "Connectivity Check").
- Or it is shorter than 4 characters, longer than 256, starts with "test", or contains `{` or `}`.
- Or it starts with `<?`, or contains `$`.
- Or it contains `://` that is not preceded by `p` or `s` (not http:// or https://), anywhere except at the start.
- Or it is longer than 12 characters, made only of letters up to its first non-letter, and at least 20% of those characters are upper case.
- The client is marked as attacker and the server as victim.

**Configure:** No parameters: only the enable switch.

### Invalid Characters {#ndpi-invalid-characters}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects protocol fields that contain characters that are not allowed, such as control characters in a DNS name. Often a sign of tunnelling, fuzzing or exploit attempts.

**Triggered when:**
- A DNS query name contains characters not valid in a host name ("Invalid printable char(s)" or "Invalid non printable char(s)").
- Or an HTTP `Host` header is not a valid host name (the risk "possible exploit" is raised too).
- Or some TLS and QUIC fields (for example the SNI) contain non-printable characters. nDPI also sets it for FastCGI and Thrift.
- No attacker or victim is assigned.

**Configure:** No parameters: only the enable switch.

### Malformed packet {#ndpi-malformed-packet}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects packets whose structure does not match the protocol. It can be a bug, a broken device, or an attempt to carry other data inside a valid protocol.

**Triggered when:**
- nDPI finds a packet with an invalid format. Examples: TCP header shorter than the minimum, invalid DNS header or query length, invalid ICMP checksum or header, invalid IPsec/ISAKMP header, invalid TLS lengths or certificate offset, invalid CAN, NAT-PMP or FastCGI headers.
- No attacker or victim is assigned. The score is low.

**Configure:** No parameters: only the enable switch.

### Malicious Fingerprint {#ndpi-malicious-fingerprint}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects connections whose network fingerprint matches known malware or attack tools.

**Triggered when:**
- The TLS/QUIC client JA4 fingerprint (a hash that identifies the TLS client software) is in nDPI's malicious JA4 list, when that list is loaded.
- Or, for a TCP SYN (no ACK), the IPv4 header has options (length above 20 bytes): "CVE-2026-98432 (Use-After-Free)".
- Or a TCP SYN carries the Multipath TCP option: "CVE-2026-98432 (MPTCP)".
- Or, when nDPI TCP fingerprinting is enabled, the SYN has no TCP options: "Massive scanner detected" (window 1024 suggests masscan, 65535 suggests zmap).
- Or, with TCP fingerprinting enabled, the SYN has exactly 4 bytes of options with an MSS, from a public IPv4 source or any IPv6 source: "Unusual TCP fingerprint (scanner detected?)".
- The fingerprint must be in the list of malicious JA4 fingerprints loaded into nDPI.

**Configure:** No parameters: only the enable switch.

### Malicious SHA1 TLS Cert. {#ndpi-malicious-sha1-certificate}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects TLS servers that present a certificate known as malicious, by its SHA1 fingerprint.

**Triggered when:**
- The SHA1 fingerprint of a certificate sent by the TLS server is found in nDPI's malicious SHA1 list. The check runs only if that list is loaded.
- The server is the accountable side.

**Configure:** No parameters: only the enable switch.

### Malware Host Contacted {#ndpi-malware-host-contacted}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Enabled | Community | Packet, ZMQ (flow collection) |

Reports a client that talked to an address classified as malware. It is a strong sign of infection or of a user reaching a bad site.

**Triggered when:**
- The server IP address (IPv4 or IPv6) matches an entry of the nDPI custom categories (ntopng blacklists and category lists) assigned to the category Malware, and the client address itself does not match.
- Message: "Client contacted malware host". The score is severe.

**Configure:** No parameters: only the enable switch.

### Minor Issues {#ndpi-minor-issues}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Enabled | Community | Packet, ZMQ (flow collection) |

Reports small protocol oddities that are not an attack by themselves but can help to diagnose problems.

**Triggered when:**
- Currently only: a DNS answer record with a TTL of 0 ("DNS Record with zero TTL").
- The score is low and both sides are accountable.

**Configure:** No parameters: only the enable switch.

### Mismatching Protocol with IP {#ndpi-mismatching-protocol-with-ip}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects traffic that says it is a well-known service (from the TLS name or other data) but goes to an IP that does not belong to that service. It can reveal DNS spoofing, proxying or domain fronting.

**Triggered when:**
- nDPI detects a service of the Microsoft, Amazon AWS, Meta (Facebook), Google or Apple families, and the server IP is not known as one of the matching networks (either unknown, or assigned to another service). Related infrastructure is accepted, for example Azure for Microsoft services, AWS sub-services for Amazon, Google Cloud for Google services, Akamai or Apple Push for Apple services.
- Message: "X protocol detected but server IP is not a known X address", or "... but server IP belongs to Y". The client is accountable.
- Only the services above are checked, not every protocol.

**Configure:** No parameters: only the enable switch.

### Obsolete non-PQC Host {#ndpi-non-pqc}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise M (on packet interfaces); on ZMQ the exporter must set the risk | Packet, ZMQ (flow collection) |

Detects encrypted traffic (SSH, TLS, QUIC, IPsec) that does not use post-quantum cryptography (PQC: algorithms designed to resist quantum computers). It also tags the hosts involved as non-PQC compliant.

**Triggered when:**
- The flow has the nDPI risk `NDPI_NON_PQC` set. On packet interfaces ntopng sets it with its PQC analysis, run only with an Enterprise M (or higher) license. On ZMQ interfaces the risk is set by the exporter (nProbe) and ntopng only reads it.
- The exact algorithm test is internal to nDPI.
- One alert per flow, raised as soon as the application protocol is detected.

**Configure:** No parameters: only the enable switch.

### Obsolete non-PQC Flow {#ndpi-non-pqc-flow}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects a TLS 1.3 connection whose server picked a key exchange that is not post-quantum (for example x25519), so the session is exposed to "harvest now, decrypt later" attacks.

**Triggered when:**
- A TLS ClientHello was seen, followed by a TLS 1.3 ServerHello (version 0x0304, not DTLS) whose first key-share group is not a post-quantum group. The standard ML-KEM hybrid groups count as post-quantum.
- Not raised from the ClientHello alone, from a server-only capture, from a HelloRetryRequest alone, from PSK-only resumed sessions, or when the handshake is incomplete.
- The alert text shows the negotiated group, for example `TLS 1.3 negotiated non-PQ group: x25519`.

**Configure:** No parameters: only the enable switch.

### HTTP/TLS/QUIC Numeric Hostname/SNI {#ndpi-numeric-ip-host}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects connections addressed to a bare IP address instead of a domain name. Malware and scanners often do this to skip DNS, while normal web traffic rarely does.

**Triggered when:**
- HTTP: the `Host` header is a literal IPv4 or IPv6 address (for example `http://1.2.3.4/`).
- TLS or QUIC: the SNI (server name in the handshake) is a literal IP address.

**Configure:** No parameters: only the enable switch.

### Obfuscated Traffic {#ndpi-obfuscated-traffic}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects connections that try to look like something else to hide what they really are (tunnels, proxies, evasion tools).

**Triggered when:**
- nDPI sets `NDPI_OBFUSCATED_TRAFFIC`, in these cases found in its code:
  - TLS records carrying an unusual layout: unknown protocol wrapped in TLS ("Obfuscated TLS traffic"), TLS inside TLS, or TLS inside an HTTP WebSocket.
  - A TLS ClientHello with a padding extension longer than 500 bytes.
  - Obfuscated OpenVPN.
  - A WebSocket handshake whose `Sec-WebSocket` header mentions "chisel" (a tunneling tool).
  - A flow of unknown protocol whose first packet is fully encrypted (looks random).

**Configure:** No parameters: only the enable switch.

### Periodic Flow {#ndpi-periodic-flow}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Enterprise L (Behavior Analysis must be enabled in the preferences) | Packet, ZMQ (flow collection) |

Reports flows that repeat at a regular pace (for example every 10 seconds). Machine-made beaconing, such as malware calling home, looks like this.

**Triggered when:**
- The periodicity map (a per-interface table of past flows, kept 1 hour) marks the flow as periodic. The risk text shows the period, for example `10 sec`.
- The map exists only with a valid Enterprise L (or nEdge Enterprise) license, Behavior Analysis enabled, and not on a viewed interface (it lives on the view).
- The detection algorithm is internal to nDPI.

**Configure:** No parameters: only the enable switch.

### Possible Exploit {#ndpi-possible-exploit}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects traffic that carries the signature of an exploit attempt, such as Log4J/Log4Shell.

**Triggered when:**
- nDPI sets `NDPI_POSSIBLE_EXPLOIT`, for example on:
  - HTTP: a suspicious Log4J pattern, or other suspicious request content.
  - TLS: invalid characters in the SNI or an invalid certificate DNS name.
  - FastCGI or QUIC: a suspicious hostname ("attack?").

**Configure:** No parameters: only the enable switch.

### Probing Attempt {#ndpi-probing-attempt}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects connections that look like a scan or a probe: they open a port but do not really talk to the service.

**Triggered when:**
- nDPI sets `NDPI_PROBING_ATTEMPT` in one of these TCP cases:
  - The server answers the SYN with a RST and no data was exchanged ("connection refused").
  - The client sends SYN then RST with no data exchanged.
  - The server answers with a single RST packet.
  - SSH detected by DPI, with data in both directions flagged PUSH but traffic in one direction only, and no server key exchange (no HASSH).
  - TLS, DTLS, SMTPS, POP3S or IMAPS detected by DPI, same one-direction condition, and no server name (SNI).
  - RDP with a mismatching client/server protocol.

**Configure:** No parameters: only the enable switch.

### Punicody IDN {#ndpi-punicody-idn}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects domain names written in IDN (internationalized) form. They are used in homograph attacks, where a name looks like a well-known site but uses look-alike characters.

**Triggered when:**
- A hostname seen in the flow (DNS query, SNI, HTTP host) contains the text `xn--` anywhere (the Punycode prefix of IDN names).

**Configure:** No parameters: only the enable switch.

### Risky ASN {#ndpi-risky-asn}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Meant to flag traffic exchanged with autonomous systems (ASN: networks identified by an AS number) considered risky.

**Triggered when:**
- The flow has the risk `NDPI_RISKY_ASN` set. nDPI documents this as a placeholder that it never sets itself, and no code in ntopng was found that sets it. In practice it can only fire for flows received over ZMQ whose exporter sets that risk.

**Configure:** No parameters: only the enable switch.

### Risky Domain {#ndpi-risky-domain}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects traffic to domain names on a risky-domain list, or DNS queries that look generated by malware.

**Triggered when:**
- nDPI sets `NDPI_RISKY_DOMAIN`, in two cases:
  - The hostname of the flow matches an entry of the risky-domain list loaded in nDPI (the list is empty unless one is loaded).
  - A DNS reply with no error code for a name already flagged as a suspicious DGA domain (DGA: domain names made by malware).

**Configure:** No parameters: only the enable switch.

### Slow DoS {#ndpi-slow-dos}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects TCP connections that are kept open by sending data very slowly, the method of Slowloris-like denial of service (DoS) attacks against web servers.

**Triggered when:**
- The 3-way handshake was fully observed and any of these holds:
  - The time between SYN and SYN-ACK is over 1.5 s.
  - The time between SYN-ACK and ACK is over 1.5 s.
  - TLS: the ClientHello comes more than 3 s after the final handshake ACK.
  - HTTP: a request method was seen and no response arrived 3 s after the handshake ACK (Slowloris).
- Needs a packet interface (the timings come from packets) or an exporter that sets the risk.

**Configure:** No parameters: only the enable switch.

### SMB Insecure Vers {#ndpi-smb-insecure-version}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects use of SMB version 1, an old file-sharing protocol with known serious flaws (it was abused by WannaCry).

**Triggered when:**
- nDPI sees an SMBv1 message, except SMB "Trans" commands (command byte `0x25`), which are ignored because they are used by broadcast discovery of old devices.

**Configure:** No parameters: only the enable switch.

### Obsolete SSH Client Version or Cipher {#ndpi-ssh-obsolete-client}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects an SSH client that is old or offers weak encryption, which can be broken or downgraded by an attacker.

**Triggered when:**
- The client banner shows a version older than the nDPI minimum for that software: OpenSSH below 10.0.0, Apache MINA SSHD below 2.5.1, FileZilla below 3.40.0, Paramiko below 2.4.0, Dropbear below 2020.0.
- Or the client offers one of the ciphers `arcfour256`, `arcfour128`, `3des-cbc`, `blowfish-cbc`, `cast128-cbc`, `arcfour`.

**Configure:** No parameters: only the enable switch.

### Obsolete SSH Server Version or Cipher {#ndpi-ssh-obsolete-server}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects an SSH server that is old or offers weak encryption. Same test as the client check, applied to the server side.

**Triggered when:**
- The server banner shows a version older than the nDPI minimum: OpenSSH below 10.0.0, Apache MINA SSHD below 2.5.1, FileZilla below 3.40.0, Paramiko below 2.4.0, Dropbear below 2020.0.
- Or the server offers one of the ciphers `arcfour256`, `arcfour128`, `3des-cbc`, `blowfish-cbc`, `cast128-cbc`, `arcfour`.

**Configure:** No parameters: only the enable switch.

### Susp. DGA Domain name {#ndpi-suspicious-dga-domain}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects domain names that look machine-generated. DGA (domain generation algorithm) names are produced by malware to find its control server. The test is a heuristic, so false positives are possible.

**Triggered when:**
- nDPI judges a hostname suspicious: names seen in DNS queries, TLS/QUIC SNI, HTTP Host, NetBIOS, FastCGI, or a URL path with a DGA-like pattern (long consonant runs, few vowels, long repeated characters).
- On ZMQ flows, domains listed in the nDPI risk exceptions are ignored.
- The exact scoring rules are in nDPI `ndpi_check_dga_name()`.

**Configure:** No parameters: only the enable switch.

### Susp. Entropy {#ndpi-suspicious-entropy}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects payload that looks random or encrypted where it should not, a sign of tunnels or data theft (for example data hidden in ICMP pings).

**Triggered when:**
- The payload entropy (a measure of randomness) is 4.941 or more. Plain-looking data below that is ignored.
- Computed on the first packets (under 5) of non-encrypted flows, and on ICMP payloads. TLS, QUIC and DTLS flows are skipped.
- If the protocol was identified with certainty, an alert needs another warning sign on the flow: malware host, binary transfer, possible exploit, suspicious HTTP content, DNS suspicious traffic, malformed packet, a download/data-transfer category, or an unspecified or web category.
- If the protocol was only guessed, a high entropy alone is enough.

**Configure:** No parameters: only the enable switch.

### TCP Issues {#ndpi-tcp-issues}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Enabled | Community | Packet, ZMQ (flow collection) |

Detects TCP connections that look like port scans or that were refused. It helps spotting probing and unreachable services.

**Triggered when:**
- nDPI (the traffic-inspection library used by ntopng) sets the "TCP Connection Issues" risk on the flow, and the flow carries that risk when the check runs (after the protocol is detected).
- nDPI sets it for any of these cases:
  - TCP NULL scan: a packet with no TCP flags set.
  - TCP XMAS scan: a packet with only FIN, PSH and URG set.
  - TCP FIN scan: a client-to-server packet with only FIN set.
  - Connection refused (server): the client sent a SYN, the server answered with a RST and no data was exchanged.
  - Connection refused (client): the client sent a SYN and then a RST, with no data exchanged.
  - Connection refused: the only packet sent by the server is a RST.
- TCP flows only. The refused-connection cases are evaluated when the flow is closed or given up by nDPI. Retransmissions, out-of-order packets and zero window are not set by nDPI for this risk (despite the GUI description); they are covered by other checks.

**Configure:** No parameters: only the enable switch.

### TLS ALPN/SNI Mismatch {#ndpi-tls-alpn-sni-mismatch}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects a TLS client that announces a web protocol (HTTP) but hides the server name. ALPN is the TLS field that lists the application protocols the client wants (for example `h2` for HTTP/2); SNI is the server name sent in clear in the TLS handshake. This mismatch is typical of tunnels and scanners.

**Triggered when:**
- The TLS Client Hello has no SNI, the TLS version is 1.1 or newer, the flow is not WebRTC, and
- the advertised ALPN list contains at least one value starting with `h` (for example `h2`, `http/1.1`, `h3`).

**Configure:** No parameters: only the enable switch.

### TLS Cert Validity Too Long {#ndpi-tls-cert-validity-too-long}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Pro | Packet, ZMQ (flow collection) |

Detects TLS certificates that last longer than the 13 months allowed for public certificates. Long-lived certificates are harder to revoke and often come from private or malicious servers.

**Triggered when:**
- The server certificate is seen in clear in the TLS handshake (TLS 1.2 or older, or other cases where the certificate is not encrypted).
- The certificate starts after 1 September 2020, and
- its validity (notAfter minus notBefore) is longer than 34,387,200 seconds (398 days).

**Configure:** No parameters: only the enable switch. The GUI description is the same as the title.

### TLS Cert About To Expire {#ndpi-tls-certificate-about-to-expire}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Warns when a server presents a TLS certificate that is still valid but close to its end date, so it can be renewed before the service breaks.

**Triggered when:**
- The server certificate is seen in clear in the TLS handshake, and
- it is not yet expired (an expired certificate raises a different alert), and
- the current time (flow time) is later than notAfter minus the nDPI threshold, which is 30 days by default.
- ntopng does not expose this 30-day threshold in the GUI (not changed in the ntopng code).

**Configure:** No parameters: only the enable switch.

### TLS Fatal Alert {#ndpi-tls-fatal-alert}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Pro | Packet, ZMQ (flow collection) |

Detects a TLS connection closed by a fatal alert (for example handshake failure, bad certificate, protocol version rejected). Many of them from one host often mean a failing client, an expired certificate or a probe.

**Triggered when:**
- nDPI sees a TLS (or DTLS) alert record with level 2 ("fatal"). Only alerts sent in clear are seen: encrypted alerts (typically after the handshake in TLS 1.3) are not recognised.
- Warning-level alerts (level 1) do not trigger.

**Configure:** No parameters: only the enable switch.

### Missing SNI TLS Extn {#ndpi-tls-missing-sni}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects TLS connections that do not tell the server name (SNI, Server Name Indication). Browsers and modern apps always send it; its absence is suspicious (scanners, malware, old or custom clients, connections made directly to an IP).

**Triggered when:**
- The TLS Client Hello has no server name, the TLS version is 1.1 or newer, and the flow is not WebRTC. nDPI's QUIC dissector also sets the same risk.

**Configure:** No parameters: only the enable switch.

### TLS (probably) Not Carrying HTTPS {#ndpi-tls-not-carrying-https}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects TLS traffic that does not look like web traffic (HTTPS). It can be a tunnel, a VPN or malware using TLS on port 443.

**Triggered when:**
- The negotiated/advertised TLS version is 1.2 or newer, the flow is not WebRTC, and
- the client does not advertise any ALPN (the TLS list of application protocols, for example `h2`). The GUI description is the same as the title.

**Configure:** No parameters: only the enable switch.

### Old TLS Version {#ndpi-tls-old-protocol-version}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise M | Packet, ZMQ (flow collection) |

Detects TLS clients that offer an obsolete and insecure protocol version, so you can find old software to upgrade.

**Triggered when:**
- The TLS Client Hello announces a version lower than TLS 1.2, that is SSL 3.0, TLS 1.0 or TLS 1.1 (nDPI names it "Obsolete TLS (v1.1 or older)"). The server does not need to accept it.

**Configure:** No parameters: only the enable switch.

### TLS Susp. Extension {#ndpi-tls-suspicious-extension}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Pro | Packet, ZMQ (flow collection) |

Detects TLS handshakes with malformed or unknown extensions, which is typical of non-standard clients, fuzzers or tunnels. The GUI text says "domain name (SNI) not printable"; the code checks the cases below.

**Triggered when:**
- A TLS extension has an id higher than 59 that is not in nDPI's allowed list (IANA-known extra ids such as renegotiation_info 65281 and ECH 65037, GREASE values, ALPS, and a few others), or
- the declared length of an extension is longer than the packet ("Invalid extension len"), or
- the server certificate contains an alternative name of an unknown type ("Unknown extension").

**Configure:** No parameters: only the enable switch.

### TLS Uncommon ALPN {#ndpi-tls-uncommon-alpn}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Pro | Packet, ZMQ (flow collection) |

Detects TLS connections that negotiate an application protocol (ALPN) that is not a well-known one. It can reveal tunnels and non-web software hidden in TLS.

**Triggered when:**
- At least one ALPN value in the TLS handshake is not in nDPI's list of common ALPNs: `http/0.9`, `http/1.0`, `http/1.1`, `spdy/1` to `spdy/3.1`, `stun.turn`, `stun.nat-discovery`, `h2` (and variants `h2c`, `h2-14`, `h2-15`, `h2-16`, `h2-fb`), `webrtc`, `c-webrtc`, `ftp`, `imap`, `pop3`, `managesieve`, `coap`, `xmpp-client`, `xmpp-server`, `acme-tls/1`, `mqtt`, `dot`, `ntske/1`, `sunrpc`, `smb`, `irc`, `h3` and the QUIC drafts (`h3-xx`, `hq-xx`, `hq-interop`, `h3-fb-05`, `h1q-fb`, `doq-i00`), `apns-security-v3`, `apns-pack-v1`, `/yamux/1.0.0`, `libp2p`.
- The check is on the first uncommon value found; the alert shows it ("Uncommon ALPN: ...").

**Configure:** No parameters: only the enable switch.

### Unidirectional Flow {#ndpi-unidirectional-traffic}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Enabled | Community | Packet, ZMQ (flow collection) |

Detects flows where only one side sent packets (no reply). It usually means a service that is down or filtered, a scan, spoofed traffic, or asymmetric routing where you see only one direction.

**Triggered when:**
- When the flow ends, one direction has zero packets: no client-to-server traffic or no server-to-client traffic (nDPI "Unidirectional Traffic").
- Not for multicast or broadcast destinations.
- Not for NetFlow, sFlow and collectd flows, and not for UDP flows detected as Syslog, mDNS, Sonos or RTP.
- If a server-to-client packet is later seen, ntopng clears the risk.

**Configure:** No parameters: only the enable switch. If your monitoring point sees only one direction of traffic (asymmetric routing, SPAN of a single link side), this check will fire on most flows: disable it.

### Unsafe Protocol {#ndpi-unsafe-protocol}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects the use of insecure protocols that send data (often passwords) unprotected or are known to be dangerous, such as FTP. It helps replacing them with secure versions.

**Triggered when:**
- One of the first two detected protocols of the flow (application or master protocol) belongs to an nDPI "breed" (risk class) of Unsafe, Potentially Dangerous or Dangerous.
- SMBv1 sent to broadcast addresses (SMB Trans command) is skipped.
- The exact list of protocols per breed is defined in nDPI, not in ntopng.

**Configure:** No parameters: only the enable switch. The GUI description is the same as the title.

### Possible RCE {#ndpi-url-possible-rce-injection}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects HTTP requests that try to run commands on the server (RCE, Remote Code Execution). The GUI label of the check is "Possible Remote Code Execution (RCE)".

**Triggered when:**
- Clear-text HTTP only (encrypted HTTPS requests are not inspected), and the requested URL
  - contains `<php>`, or
  - starts with `/shell?` (possible web shell), or
  - has a query-string parameter whose URL-decoded value matches nDPI's RCE patterns (regular expressions, only if nDPI is built with PCRE2, and lists of Unix shell and PowerShell commands). XSS and SQL injection are tested first on the same value.

**Configure:** No parameters: only the enable switch.

### Possible SQL Inj {#ndpi-url-possible-sql-injection}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects HTTP requests with SQL injection attempts (SQL code placed in a parameter to read or change a database). The GUI label of the check is "SQL Injection".

**Triggered when:**
- Clear-text HTTP only (HTTPS is not inspected), and a URL query-string parameter (after the `?`, split by `&`, URL-decoded) is recognised as SQL injection by the libinjection library, and it was not already recognised as XSS.

**Configure:** No parameters: only the enable switch.

### XSS Attack {#ndpi-url-possible-xss}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Detects HTTP requests with XSS attempts (Cross-Site Scripting: script code placed in a parameter so it runs in a victim's browser).

**Triggered when:**
- Clear-text HTTP only (HTTPS is not inspected), and a URL query-string parameter (after the `?`, split by `&`, URL-decoded) is recognised as XSS by the libinjection library. XSS is tested before SQL injection and RCE.

**Configure:** No parameters: only the enable switch. The GUI description is the same as the title.

### Blocked Flows {#nedge-blocked}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Pro (nEdge only) | nEdge (bridge/gateway) |

Reports each flow that nEdge blocks because of the configured policies, so you can see what the firewall rules stop.

**Triggered when:**
- On nEdge builds only, when the protocol of the flow is detected and the flow does not have a "pass" verdict (it is blocked).
- The check is not shown on non-nEdge systems (`nedge_only`).

**Configure:** No parameters: only the enable switch.

### Policy Violation {#nedge-policy-violation}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Pro (nEdge only) | nEdge |

Raises an alert when nEdge blocks a flow because it broke a configured policy. Useful to see which hosts hit the limits you set.

**Triggered when:**
- The ntopng build is nEdge and the flow verdict is "blocked" with the drop reason "flow size exceeded" (the maximum flow size configured in nEdge was reached).
- It is evaluated at every periodic update of the flow and when the flow ends. Other drop reasons do not raise this alert.

**Configure:** No parameters: only the enable switch.

### Not Purged {#not-purged}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Internals | Enabled | Community | Packet |

Internal self-check: it reports flows that should already have been removed from memory but are still there. It is meant to spot bugs in the flow purge logic, not network problems.

**Triggered when:**
- The interface is a packet interface with idle-flow purging enabled, the flow is not yet marked idle, and it has seen no traffic for more than 10 times the interface maximum flow idle time.
- It is evaluated at every periodic update of the flow and when the flow ends.

**Configure:** No parameters: only the enable switch.

### Periodicity Changed {#periodicity-changed}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Enterprise L | Packet, ZMQ (flow collection) |

Alerts when a service that used to talk at regular intervals stops doing so, or starts doing so. Regular beaconing is typical of both monitoring agents and malware, so a change is worth a look. The page description says the traffic behaviour preference must be enabled for this check to work.

**Triggered when:**
- When the application protocol of a new flow is detected, the flow is already marked periodic or aperiodic by the periodicity engine. Any of the two states raises the alert (it is a change notification, not only a loss of periodicity).
- A flow is marked periodic after at least 2 consecutive flow creations from the same client to the same service at the same interval (intervals of at least 2 seconds, standard deviation of the interval up to 3 seconds). It is marked aperiodic when a service that had more than 2 periodic loops breaks the pattern.
- Broadcast/multicast and non-unicast clients are ignored.

**Configure:** No parameters: only the enable switch.

### Profinet Too Many Errors {#profinet-too-many-errors}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Enterprise L | ZMQ (flow collection) |

Profinet is an industrial (OT) protocol. The alert fires when one Profinet flow accumulates too many errors, which can mean a misbehaving device or a scan/attack against a controller.

**Triggered when:**
- The statistics come from the OT information exported by the flow collector (nProbe), so it works only on flows received over ZMQ, for Profinet flows.
- The flow error counter (sum of the errors reported for all operations) reaches the threshold. It fires once, at the moment the counter crosses the threshold, not on every later record.
- Client score 90, server score 10.

**Configure:** Threshold dialog: operator "greater than" (the code fires when the count reaches the threshold value), default 5 errors, range 1 to 255.

### QoE Issues {#qoe-degraded}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Enterprise L | Packet, ZMQ (flow collection) |

Alerts when the Quality of Experience (QoE: a 0-100 score of how good the flow is for the user) is bad. Helps to find slow or lossy connections before users complain.

**Triggered when:**
- When the flow ends, its QoE score is 60 or less (and above 1). Score 51 to 60 is "Degraded" (alert score Notice); score 2 to 50 is "Poor" (alert score Warning).
- The flow score is the lower of the client-to-server and server-to-client scores (a direction with score 0 is ignored). The score is the one collected by the exporter, when present, or computed by ntopng.
- Not available on nEdge.

**Configure:** No parameters: only the enable switch.

### Rare Destination {#rare-destination}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Enabled | Community | Packet |

Meant to flag connections to destinations (host names) seen very rarely. In the current code the detection is not implemented, so this check never raises an alert.

**Triggered when:**
- Known issue: the detection is not implemented in this version, so the alert is never raised.

**Configure:** No parameters: only the enable switch.

### Remote Access {#remote-access}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Enabled | Community | Packet, ZMQ (flow collection) |

Reports remote-access, VPN and file-sharing sessions, which are common ways to reach (or leak data from) a network.

**Triggered when:**
- As soon as the application protocol is detected, the flow category is Remote Access (RDP, SSH, AnyDesk...), VPN or File Sharing, and the flow is not local-to-local (at least one side is remote).
- The client host remote-access counter is increased when it starts and decreased when the flow ends.
- Note: the GUI text says "when a Remote Access Session is ended", but the code raises the alert at protocol detection, not at the end.

**Configure:** No parameters: only the enable switch.

### Remote to Local Insecure Flow {#remote-to-local-insecure-flow}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Packet, ZMQ (flow collection) |

Alerts when an external host contacts a local server with an unsafe protocol (for example Telnet) or with traffic classified as malware. The remote client is treated as the attacker and the local server as the victim.

**Triggered when:**
- The client is remote and the server is local, and the protocol was identified by DPI (deep packet inspection).
- For TCP, the connection must be at least established (a bare SYN does not count); UDP and other protocols are checked at detection.
- The protocol breed is Unsafe, Dangerous or Potentially Dangerous, or the category is Malware or Banned Site. Client risk share: high for Unsafe, low for the other cases.

**Configure:** No parameters: only the enable switch.

### Remote to Remote Flow {#remote-to-remote}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Community | Packet, ZMQ (flow collection) |

Alerts on traffic between two non-local hosts, which should not normally cross your network. It can reveal a misconfigured router, spoofed addresses or a hijacked host.

**Triggered when:**
- When the protocol is detected, both client and server are remote (neither belongs to the local networks) and both addresses are unicast (no broadcast or multicast).

**Configure:** No parameters: only the enable switch.

### S7Comm Invalid Transition {#s7comm-invalid-transition}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Enterprise L | ZMQ (flow collection) |

S7Comm is the Siemens PLC protocol. The check learns which sequences of function codes a flow normally uses and alerts when a new, never-seen sequence appears.

**Triggered when:**
- A S7Comm flow reports a pair of consecutive function codes (from, to) never seen before in that flow, and the flow is older than the S7Comm learning period (default 6 hours, 21600 seconds, set in the S7Comm Learning Period preference). Transitions seen during the learning time are accepted silently.
- Data comes from the OT information exported by the collector (nProbe), so only flows received over ZMQ are analysed.
- Client score 50, server score 10.

**Configure:** No parameters: only the enable switch. The learning time is a global preference, not part of this check.

### S7Comm Too Many Errors {#s7comm-too-many-errors}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Enterprise L | ZMQ (flow collection) |

Alerts when one S7Comm flow collects too many protocol errors, which may point to a faulty device or to scanning of a PLC.

**Triggered when:**
- The per-flow error counter (S7Comm exceptions reported by the collector) reaches the threshold. It fires once, when the counter crosses the threshold.
- Only flows received over ZMQ with OT information. Client score 90, server score 10.

**Configure:** Threshold dialog: operator "greater than" (the code fires when the count reaches the threshold value), default 5 errors, range 1 to 255.

### S7Comm Unexpected Function Code {#s7comm-unexpected-function-code}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Enterprise L | ZMQ (flow collection) |

Alerts when a PLC conversation uses an S7Comm function code that is not in your allowed list, for example a PLC stop or a program download.

**Triggered when:**
- The first time a function code is seen in a flow, it is not in the allowed list. Later uses of the same code in the same flow do not raise it again.
- Disabling the check sets the allowed list to "everything allowed".
- Only flows received over ZMQ with OT information. Client score 90, server score 10.

**Configure:** "Allowed Function Codes": comma separated numbers (example: `4,5,240`). Default `0,4,5,240` (CPU services, Read Var, Write Var, Setup communication). Upload/download, PI-Service (for example PLC start) and PLC Stop are left out on purpose, so they alert.

### TCP Flow Reset {#tcp-flow-reset}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | Packet, ZMQ (flow collection) |

Alerts on TCP connections that were refused or aborted with a reset (RST). Many resets can mean a closed port, a firewall, a scan or a crashing service.

**Triggered when:**
- When the flow ends, it is TCP and an RST flag was seen in either direction, or the connection state is one of: REJ (refused), RSTO, RSTR, RSTOS0, RSTRH (reset by originator or responder, with or without handshake).
- A reset counter is also increased on each local host of the flow.
- Not available on nEdge.

**Configure:** No parameters: only the enable switch.

### TCP No Data Exchanged {#tcp-no-data-exchanged}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Enabled | Community | Packet |

Alerts on TCP connections that ended without any application data. They are typical of port scans, firewalled services and broken clients.

**Triggered when:**
- When the flow ends, it is TCP, the interface traffic is not sampled, the application payload (goodput) is 0 bytes in both directions, and both addresses are unicast.

**Configure:** No parameters: only the enable switch.

### TCP Packets Issues {#tcp-packets-issues}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Disabled | Pro | Packet, ZMQ (flow collection) |

Alerts when too many packets of a flow are retransmitted, out of order or lost, a sign of congestion, bad links or overloaded servers.

**Triggered when:**
- Checked at every periodic update and when the flow ends; the flow has at least one packet.
- Each percentage is (retransmitted, out-of-order or lost packets, both directions) x 100 / total flow packets. The alert fires when any one enabled percentage is strictly greater than its threshold. Disabled thresholds are ignored.
- Code note: the packet count is cast to 8 bits before the percentage is computed, so the value is exact only for fewer than 256 events.

**Configure:** Three thresholds, each with its own enable and value: Retransmission, Out of Order and Packet Loss. Default 15 % each, range 0 to 99 %, operator "greater than".

### TLS Cert Expired {#tls-certificate-expired}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise M | Packet, ZMQ (flow collection) |

Alerts when a server presents a TLS certificate that is not valid at the moment of the connection. Expired certificates break trust and often mean unmaintained servers.

**Triggered when:**
- nDPI (the traffic classification engine) reads the certificate validity from the TLS handshake and the packet time is earlier than "not before" or later than "not after". The risk is evaluated as soon as the protocol is detected.
- The certificate must be visible in the traffic: with TLS 1.3 it is encrypted, so only older handshakes can be checked.
- Flows received over ZMQ also honour the risk exceptions configured in ntopng.

**Configure:** No parameters: only the enable switch.

### TLS Cert Issues {#tls-certificate-mismatch}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise M or higher | Packet, ZMQ (flow collection) |

Detects a TLS server that presents a certificate issued for a different name than the one the client asked for. It can reveal a man-in-the-middle, a misconfigured server or a fake site.

**Triggered when:**
- nDPI sees a TLS server certificate that has a Subject Alternative Name list and none of its names (DNS names, e-mail names or IP addresses) matches the hostname the client requested (the SNI, the name sent in the TLS handshake). The alert reports "Requested X (SNI) but certificate is for Y".
- If the client did not send a hostname, the check cannot fire.
- The alert is raised as soon as the application protocol is detected. Risk score and the flow alert come from the nDPI risk `TLS Certificate Mismatch` (client risk share "fair", server accountable).

**Configure:** No parameters: only the enable switch.

### TLS Cert Self-signed {#tls-certificate-selfsigned}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Pro or higher | Packet, ZMQ (flow collection) |

Detects TLS or QUIC servers using a self-signed certificate (the certificate vouches for itself, no trusted authority signed it). Malware command servers and unmanaged devices often do this.

**Triggered when:**
- nDPI sees a TLS/QUIC certificate whose subject is identical to its issuer.
- Excluded: certificates whose issuer is in the nDPI trusted-issuer exceptions, and WebRTC flows.
- On ZMQ (collected) flows, the alert is also dropped (and the flow risks cleared) if the issuer matches a configured risk exception.

**Configure:** No parameters: only the enable switch.

### TLS Unsafe Ciphers {#tls-unsafe-ciphers}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise M or higher | Packet, ZMQ (flow collection) |

Detects TLS/QUIC sessions where the server selects a weak or insecure cipher suite (the encryption algorithm set), which exposes the traffic to decryption.

**Triggered when:**
- In the TLS Server Hello, the cipher chosen by the server is not classified as safe by nDPI (`ndpi_is_safe_ssl_cipher` returns something other than "safe"). The alert reports the cipher name. The list of unsafe ciphers is defined in nDPI and is not configurable.
- Requires nDPI cipher checking to be enabled (it is, by default, in ntopng).

**Configure:** No parameters: only the enable switch.

### Unexpected DHCP Server {#unexpected-dhcp}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | All (Packet, ZMQ) |

Detects a rogue DHCP server: a host handing out IP addresses that is not in the list of allowed DHCP servers.

**Triggered when:**
- The flow is DHCP or DHCPv6 and its DHCP server address is a known unicast address (broadcast and multicast are ignored).
- The DHCP server has actually replied (at least one packet from the server). It is checked when the protocol is detected and again when the flow ends.
- The server is not in the DHCP servers list configured under Policies / Network Configuration (matched on the flow VLAN, or VLAN 0), and the other peer of the flow is not itself a configured DHCP server (e.g. a relay agent).
- If no DHCP server is configured, the check never fires.
- Guessed protocols are ignored. The DHCP server is blamed as attacker.

**Configure:** No parameters in the dialog: only the enable switch. The allowed servers are set in Policies / Network Configuration.

### Unexpected (Rogue) OT Server {#unexpected-ot}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Enterprise L | All (Packet, ZMQ) |

Detects a rogue OT server: a host answering an industrial protocol that is not in the list of allowed OT servers. See [Industrial Monitoring](/scada/index.md).

**Triggered when:**
- The flow is an OT flow (Modbus, S7Comm or PROFINET).
- Its server is not in the OT Servers list configured under Policies / Network Configuration (matched on the flow VLAN, or VLAN 0). The server is reported as the attacker.
- If no OT server is configured, the check never fires.

**Configure:** No parameters: only the enable switch. The OT servers are set in [Network Configuration](/ui_guide/admin/network_config.md).

### Unexpected DNS server {#unexpected-dns}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | All (Packet, ZMQ) |

Detects hosts using a DNS server that is not in the allowed list. Useful against DNS hijacking, malware using its own resolver, or users bypassing the corporate DNS.

**Triggered when:**
- The flow is DNS (not a guessed protocol) and its DNS server address is not in the DNS servers list configured under Policies / Network Configuration (matched on the flow VLAN, or VLAN 0).
- The other peer of the flow is not itself a configured DNS server (so a local resolver forwarding to an upstream server is expected).
- If no DNS server is configured, the check never fires. The client is blamed as attacker.

**Configure:** No parameters in the dialog: only the enable switch. The allowed servers are set in Policies / Network Configuration.

### Unexpected NTP server {#unexpected-ntp}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | All (Packet, ZMQ) |

Detects hosts synchronising time with an NTP server that is not in the allowed list. Wrong time sources can break certificates, logs and authentication.

**Triggered when:**
- The flow is NTP (not a guessed protocol) and its server address is not in the NTP servers list configured under Policies / Network Configuration (matched on the flow VLAN, or VLAN 0).
- The other peer of the flow is not itself a configured NTP server (an internal NTP server syncing upstream is expected).
- If no NTP server is configured, the check never fires. The client is blamed as attacker.

**Configure:** No parameters in the dialog: only the enable switch. The allowed servers are set in Policies / Network Configuration.

### Unexpected SMTP server {#unexpected-smtp}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | All (Packet, ZMQ) |

Detects hosts sending mail through an SMTP server that is not in the allowed list. It helps spot spam bots and data exfiltration by e-mail.

**Triggered when:**
- The flow is SMTP or SMTPS (not a guessed protocol) and its server address is not in the SMTP servers list configured under Policies / Network Configuration (matched on the flow VLAN, or VLAN 0).
- The other peer of the flow is not itself a configured SMTP server (e.g. a mail relay).
- If no SMTP server is configured, the check never fires. The client is blamed as attacker.

**Configure:** No parameters in the dialog: only the enable switch. The allowed servers are set in Policies / Network Configuration.

### Unresolved Hostname {#unresolved-hostname}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Pro or higher | Packet only |

Detects connections to a named host (by TLS/QUIC SNI or HTTP Host) whose name was never resolved by DNS before. It can indicate hard-coded names, hosts file tricks or fake hosts.

**Triggered when:**
- A TLS, QUIC or HTTP flow uses a hostname that is not numeric and nDPI has not previously seen a DNS answer linking that name to the destination IP address.
- Enabling the check turns on nDPI's hostname/DNS cache on every enabled interface. Resolutions made before ntopng started, or not seen on the monitored link (e.g. DNS over HTTPS, a resolver on another path), cause alerts.
- The alert is raised when the protocol is detected.

**Configure:** No parameters: only the enable switch.

### VLAN Bidirectional Traffic {#vlan-bidirectional-traffic}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Disabled | Community | Packet only (not nEdge) |

Detects traffic that goes both ways between a VLAN and a remote (non-local) server. Meant to find VLANs, such as isolated or guest ones, that should not have two-way Internet communication.

**Triggered when:**
- The flow VLAN is in the configured list.
- The server of the flow is not a local host and not a multicast or broadcast address.
- The flow has traffic in both directions (bytes client to server and bytes server to client both greater than zero), checked when the protocol is detected.
- With an empty list, the check never fires.

**Configure:** Edit dialog: "Included VLANs", a comma separated list of VLAN IDs (0 means untagged flows). Default: empty list.

### Web Mining {#web-mining}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | All (Packet, ZMQ) |

Detects traffic to or from cryptocurrency mining services, a sign of cryptojacking (a host or browser used to mine without consent).

**Triggered when:**
- The nDPI category of the flow application is Mining (checked when the protocol is detected).

**Configure:** No parameters in the dialog: only the enable switch.

### TCP Zero Window {#zero-tcp-window}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Enabled | Community | Packet only (not nEdge) |

Detects TCP peers advertising a receive window of zero, meaning they cannot accept more data. It points to an overloaded or stalled application or host.

**Triggered when:**
- A TCP packet from either side of the flow has window size 0 and has neither RST nor FIN set.
- Checked at every periodic flow update and when the flow ends; the alert shows which direction (client or server) sent the zero window.
- Not raised on sampled traffic interfaces.

**Configure:** No parameters: only the enable switch.
- Known issue: in this version the payload variation of ICMP packets is not measured, so this check never raises an alert.
- Note: every DNS query/response pair with a new transaction id is a separate flow, so the packet count is reached only when the same transaction id is reused many times.
- Known issue: in this version IP addresses from category lists are not matched as Malware, so the alert is not raised for them.
- Known issue: ntopng does not load a list of malicious certificate fingerprints, so this alert is not raised.
