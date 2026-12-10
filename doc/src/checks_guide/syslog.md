---
title: "Syslog Checks: Alerts from Firewalls, IDS and Servers Logs"
description: "Behavioural checks on syslog messages received by ntopng: firewall, IDS and host events turned into alerts. Triggers and settings."
outline: [2, 3]
---

# Syslog Checks {#syslog-checks}

Checks run on the syslog messages received by ntopng (syslog interface). Enable and configure them in **Settings › Behavioural Checks**; see [Behavioural Checks](/checks_guide/index.md) for categories and scores.

## Checks {#checks}

### Fortinet {#fortinet}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise L | Syslog collector |

Collects syslog messages from Fortinet firewalls. It raises an alert for important messages and learns which user is behind a VPN IP address.

**Triggered when:**
- A syslog message arrives from a host: syslog severity level (priority modulo 8, 0 = emergency, 7 = debug) is less than or equal to the threshold. A "host log" alert is stored on the sending host.
- Alert score: 100 for levels 0 to 3, 50 for level 4, 10 for the others.
- Identity: for an event of type `event`, subtype `vpn`, action `tunnel-up` with `tunnelip` and `user` fields, the host name of that IP is set to the user name.

**Configure:** Severity threshold, default 5 (notice and more severe), range 0 to 7; the dialog explains the levels.

### Host Log {#host-log}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Syslog collector |

Collects the syslog messages sent by generic hosts and turns the important ones into alerts.

**Triggered when:**
- A syslog message arrives with a sender host and its severity level (priority modulo 8, 0 = emergency, 7 = debug) is less than or equal to the threshold. A "host log" alert is stored on the sending host.
- Alert score: 100 for levels 0 to 3, 50 for level 4, 10 for the others.
- Messages without a sender host are counted as unhandled and produce no alert.

**Configure:** Severity threshold, default 5 (notice and more severe), range 0 to 7.

### Kerberos/NXLog {#kerberos}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise L | Syslog collector |

Collects Kerberos authentication logs sent by NXLog (a Windows log forwarder) in XML or JSON, raises alerts for important messages and maps IP addresses to user names.

**Triggered when:**
- A syslog message arrives from a host with severity level (priority modulo 8) less than or equal to the threshold: "host log" alert on that host (score 100 for levels 0 to 3, 50 for level 4, 10 otherwise).
- Identity: when the log has `Category` equal to "Kerberos Authentication Service" and the fields `IpAddress` and `TargetUserName`, the host name of that IP (with a leading `::ffff:` removed) is set to the user name.

**Configure:** Severity threshold, default 5, range 0 to 7.

### nBox {#nbox}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Syslog collector |

Collects service events (start, stop, failure) sent by nBox appliances and turns them into alerts.

**Triggered when:**
- The message is valid JSON. The event type comes from the `event` field; a `stop` with a non-empty, non-zero `exit_status` is reported as `failure`.
- The syslog severity level (priority modulo 8) is less than or equal to the threshold. A "process notification" alert is stored on a system entity named after the service (score 100 for levels 0 to 3, 50 for level 4, 10 otherwise).
- Messages that are not valid JSON are counted as unhandled.

**Configure:** Severity threshold, default 5, range 0 to 7.

### OpenVPN {#openvpn}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise L | Syslog collector |

Collects OpenVPN logs, raises alerts for important messages and learns which user is behind a VPN address.

**Triggered when:**
- A syslog message arrives from a host with severity level (priority modulo 8) less than or equal to the threshold: "host log" alert on that host (score 100 for levels 0 to 3, 50 for level 4, 10 otherwise).
- Identity: a line with "pool returned IPv4=" remembers the assigned IP; the next "Peer Connection Initiated" line takes the user name between the square brackets and sets the host name of that IP to the user.

**Configure:** Severity threshold, default 3 (error and more severe), range 0 to 7.

### OPNsense {#opnsense}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise L | Syslog collector |

Collects logs from OPNsense firewalls, raises alerts for important messages and learns which user is behind a VPN address.

**Triggered when:**
- A syslog message arrives from a host with severity level (priority modulo 8) less than or equal to the threshold: "host log" alert on that host (score 100 for levels 0 to 3, 50 for level 4, 10 otherwise).
- Identity: a line containing "primary virtual IP for &lt;user&gt;/...: &lt;ip&gt;" sets the host name of that IP to the user.

**Configure:** Severity threshold, default 5, range 0 to 7.

### SonicWALL {#sonicwall}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise L | Syslog collector |

Collects logs from SonicWALL firewalls and SMA VPN appliances, raises alerts for important messages and learns which user is behind a VPN address.

**Triggered when:**
- A syslog message arrives from a host with severity level (priority modulo 8) less than or equal to the threshold: "host log" alert on that host (score 100 for levels 0 to 3, 50 for level 4, 10 otherwise).
- Identity (SMA 8200): a "handler is UP" line sets the host name of the client IP to the user.
- Identity (SMA 1000): an Audit line with `Command` = Tunnel sets the host name of the `Dest` address to `User`.
- Identity (SMA 100): SSL VPN lines are read, but no user name is set from them.

**Configure:** Severity threshold, default 5, range 0 to 7.

### Sophos {#sophos}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Enterprise L | Syslog collector |

Collects logs from Sophos firewalls, raises alerts for important messages and learns which user is behind a VPN address.

**Triggered when:**
- A syslog message arrives from a host with severity level (priority modulo 8) less than or equal to the threshold: "host log" alert on that host (score 100 for levels 0 to 3, 50 for level 4, 10 otherwise).
- Identity: an event with `log_type` = Event, `log_component` = "VPN Authentication" or "SSL VPN Authentication", `log_subtype` = Authentication and `status` = Successful sets the host name of `src_ip` to `user_name`.

**Configure:** Severity threshold, default 5, range 0 to 7.

### Suricata {#suricata}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Cybersecurity | Enabled | Community | Syslog collector (not on nEdge) |

Receives Suricata (an open source IDS) events in EVE JSON format and imports them in ntopng: IDS alerts become flow alerts, and flow, HTTP, DNS, TLS and file records become flows with metadata.

**Triggered when:**
- Event type `alert` with `flow` and `alert` objects: a flow with the Suricata alert attached is created and counted as an alert. An alert event missing either object is counted as unhandled.
- Event types `netflow`, `http`, `dns`, `tls`, `fileinfo`: a flow with the matching metadata is created (counted as collected flows).
- Event type `stats`: the capture packets, drops and loaded/failed signatures are saved as Suricata statistics.
- Other event types, and messages that are not valid JSON objects, are counted as unhandled.
- This check does not use a severity threshold.

**Configure:** No parameters: only the enable switch.
