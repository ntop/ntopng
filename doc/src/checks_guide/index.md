---
title: "Behavioural Checks: Threat Detection and Network Anomaly Rules of ntopng (NDR)"
description: "How ntopng behavioural checks detect threats and network issues: categories, trigger conditions, defaults, licenses and how to enable or tune each check."
outline: [2, 3]
---

# Behavioural Checks {#behavioural-checks}

Behavioural checks are the detection rules of ntopng. Each check looks at flows, hosts, interfaces,
networks, SNMP devices or ntopng itself and raises an **alert** when its condition is met. They are what
makes ntopng a network detection and response (NDR) and network monitoring tool: no signatures to update,
the rules work on the live traffic and on the collected flows (NetFlow, IPFIX, sFlow).

This guide lists every check with its category, what triggers it and how to tune it.

## Where to Enable and Configure {#where}

**Settings › Behavioural Checks**, one tab per entity:

- the switch in each row enables or disables the check;
- checks with parameters (thresholds, lists) have an edit dialog;
- changes apply at once, without restarting ntopng.

To silence a check for a trusted host, network or domain without disabling it everywhere, use
[Behavioural Check Exclusions](/ui_guide/admin/alert_exclusions.md).

## Categories {#categories}

| Category | What it covers |
|---|---|
| **Cybersecurity** | Threats and attacks: blacklisted hosts, scans, malware, data exfiltration, suspicious protocols. |
| **Network** | Network problems and misuse: retransmissions, unexpected servers, traffic above thresholds. |
| **System** | The server running ntopng: disk space, load. |
| **Internals** | ntopng internal functions: memory, host and flow lifecycle. |
| **SNMP** | Switches and routers polled with SNMP: port status, errors, bandwidth. |
| **Active Monitoring** | Measurements of [Active Monitoring](/ui_guide/monitoring/active_monitoring.md). |
| **Intrusion Detection and Prevention** | Checks that move suspicious hosts to the jailed hosts pool. |
| **Other** | Checks that fit no other category. |

## Score and Severity {#score}

Every alert carries a **score**, the risk level ntopng gives it. The score sets the severity (e.g. Notice,
Warning, Error) and adds to the score of the hosts involved, so the riskiest hosts rise to the top of
[Hosts](/ui_guide/if_stats/hosts.md).

## Checks by Entity {#entities}

| Page | Checks on |
|---|---|
| [Flow Checks](/checks_guide/flow.md) | Each connection: application (DPI), TLS, DNS, HTTP, risks found by nDPI. |
| [Host Checks](/checks_guide/host.md) | Each host: scans, floods, score, contacts, traffic behaviour. |
| [Interface Checks](/checks_guide/interface.md) | Each monitored interface: drops, throughput, new devices. |
| [Network Checks](/checks_guide/network.md) | Each local network: traffic, scans, score. |
| [AS Checks](/checks_guide/as.md) | Autonomous systems: traffic thresholds. |
| [Active Monitoring Checks](/checks_guide/active_monitoring.md) | Active measurements (ping, HTTP, speed test). |
| [SNMP Checks](/checks_guide/snmp.md) | SNMP devices and their ports. |
| [System Checks](/checks_guide/system.md) | The ntopng server and process. |
| [Syslog Checks](/checks_guide/syslog.md) | Messages received from syslog producers. |

## Checks by License {#checks-by-license}

Every check not listed here is available in the Community edition. A license includes the checks of
the lower ones (e.g. Enterprise L also has the Pro and Enterprise M checks).

| Entity | Pro | Enterprise M | Enterprise L | Enterprise XL |
|---|---|---|---|---|
| Host | [VPN Detection](/checks_guide/host.md#vpn-detection) | [Scan](/checks_guide/host.md#scan), [DNS Flood](/checks_guide/host.md#dns-flood), [SNMP Flood](/checks_guide/host.md#snmp-flood), [Suspicious Domain Scan](/checks_guide/host.md#suspicious-domain-scan), [Wazuh Info Changed](/checks_guide/host.md#wazuh-info-changed) | [Too Many RX-only Host Contacts](/checks_guide/host.md#host-black-hole-contacts), [Scan (Realtime)](/checks_guide/host.md#scan-realtime), [Score Anomaly](/checks_guide/host.md#score-anomaly), [Server Port Detected](/checks_guide/host.md#server-ports-contacts), [Flows Anomaly](/checks_guide/host.md#flows-anomaly), [NAT Detected](/checks_guide/host.md#nat-detected) | - |
| Flow | [TCP With No Answer](/checks_guide/flow.md#connection-failed), [Elephant Flows](/checks_guide/flow.md#elephant-flows), [Long Lived](/checks_guide/flow.md#long-lived), [TLS Cert Validity Too Long](/checks_guide/flow.md#ndpi-tls-cert-validity-too-long), [TLS Fatal Alert](/checks_guide/flow.md#ndpi-tls-fatal-alert), [TLS Susp. Extension](/checks_guide/flow.md#ndpi-tls-suspicious-extension), [TLS Uncommon ALPN](/checks_guide/flow.md#ndpi-tls-uncommon-alpn), [Blocked Flows](/checks_guide/flow.md#nedge-blocked), [Policy Violation](/checks_guide/flow.md#nedge-policy-violation), [TCP Packets Issues](/checks_guide/flow.md#tcp-packets-issues), [TLS Cert Self-signed](/checks_guide/flow.md#tls-certificate-selfsigned), [Unresolved Hostname](/checks_guide/flow.md#unresolved-hostname) | [ICMP Data Exfiltration](/checks_guide/flow.md#data-exfiltration), [DNS Data Exfiltration](/checks_guide/flow.md#dns-data-exfiltration), [Invalid DNS Query](/checks_guide/flow.md#invalid-dns-query), [Obsolete non-PQC Host](/checks_guide/flow.md#ndpi-non-pqc), [Old TLS Version](/checks_guide/flow.md#ndpi-tls-old-protocol-version), [TLS Cert Expired](/checks_guide/flow.md#tls-certificate-expired), [TLS Cert Issues](/checks_guide/flow.md#tls-certificate-mismatch), [TLS Unsafe Ciphers](/checks_guide/flow.md#tls-unsafe-ciphers) | [ACL Violation (ICMP/TCP/UDP)](/checks_guide/flow.md#access-control-list), [Host Policy](/checks_guide/flow.md#host-policy), [Service Map Lateral Movement Detection](/checks_guide/flow.md#lateral-movement), [ModbusTCP Invalid Transition](/checks_guide/flow.md#modbus-invalid-transition), [ModbusTCP Too Many Exceptions](/checks_guide/flow.md#modbus-too-many-exceptions), [ModbusTCP Unexpected Function Code](/checks_guide/flow.md#modbus-unexpected-function-code), [Periodic Flow](/checks_guide/flow.md#ndpi-periodic-flow), [Periodicity Changed](/checks_guide/flow.md#periodicity-changed), [Profinet Too Many Errors](/checks_guide/flow.md#profinet-too-many-errors), [QoE Issues](/checks_guide/flow.md#qoe-degraded), [S7Comm Invalid Transition](/checks_guide/flow.md#s7comm-invalid-transition), [S7Comm Too Many Errors](/checks_guide/flow.md#s7comm-too-many-errors), [S7Comm Unexpected Function Code](/checks_guide/flow.md#s7comm-unexpected-function-code), [Unexpected (Rogue) OT Server](/checks_guide/flow.md#unexpected-ot) | - |
| Interface | [DHCP Storm](/checks_guide/interface.md#dhcp-storm) | [Device/MAC Address Tracking](/checks_guide/interface.md#device-connection-disconnection), [Unexpected Score Behavior](/checks_guide/interface.md#score-behavior), [Unexpected Traffic Behavior](/checks_guide/interface.md#traffic-behavior), [Traffic Rules](/checks_guide/interface.md#traffic-rules) | [ACL Violation (ARP)](/checks_guide/interface.md#acl-violation-arp) | - |
| Network | [Network Score Per Host](/checks_guide/network.md#network-score-per-host) | - | - | - |
| SNMP | - | [LLDP/CDP Topology Monitor](/checks_guide/snmp.md#lldp-topology-changed), [High Interface Discards/Errors](/checks_guide/snmp.md#snmp-device-interface-discards-errors), [Duplex Status Change](/checks_guide/snmp.md#snmp-device-interface-duplex-status-change), [Interface Errors Exceeded](/checks_guide/snmp.md#snmp-device-interface-errors), [MAC Port Changed](/checks_guide/snmp.md#snmp-device-interface-mac-changed), [MAC Detection](/checks_guide/snmp.md#snmp-device-interface-mac-detection), [Oper. Status Change](/checks_guide/snmp.md#snmp-device-interface-status-change), [Too Many MACs on Non-Trunk](/checks_guide/snmp.md#snmp-device-interface-too-many-macs), [SNMP Device Restart](/checks_guide/snmp.md#snmp-device-reset), [Traffic Change Detected](/checks_guide/snmp.md#snmp-device-traffic-change) | [SNMP Device Rules](/checks_guide/snmp.md#snmp-device-interface-threshold-crossed) | - |
| System | [Quota Exceeded](/checks_guide/system.md#quota-exceeded) | - | - | - |
| Active Monitoring | - | - | [Active Scan](/checks_guide/active_monitoring.md#active-scan) | - |
| Syslog | - | - | [Fortinet](/checks_guide/syslog.md#fortinet), [Kerberos/NXLog](/checks_guide/syslog.md#kerberos), [OpenVPN](/checks_guide/syslog.md#openvpn), [OPNsense](/checks_guide/syslog.md#opnsense), [SonicWALL](/checks_guide/syslog.md#sonicwall), [Sophos](/checks_guide/syslog.md#sophos) | - |
| AS | - | - | - | [AS Exporter Ranking Changed](/checks_guide/as.md#as-ranking-changed-check) |

## Check Tags {#check-tags}

Each check can have one or more [Tags](/ui_guide/admin/tags.md): set them in the **Tags** field of the
check edit dialog; the **Tags** column of the checks list shows them. The tags of a check are added to
every alert it raises, together with the tags the alert already has (e.g. those of the host). Group
checks by topic or team (e.g. tag the DNS checks `DNS-Team`), then:

- send their alerts to a dedicated recipient with a notification policy filtering on the tags
  (see [Notifications](/ui_guide/alerts/notifications.md#how-it-works));
- find their [issues](/ui_guide/alerts/issues.md) (Enterprise XXL) with the **Tag** filter: an issue
  gets the tags of the check of its alerts.

A flow alert raised by several checks shows the tags of all of them, while each issue gets only the
tags of its own check. Tags are added when the alert is raised: changing the tags of a check does not
change past alerts and issues. Deleting a tag removes it from the checks.

**Simulate Notifications**, in the edit dialog of a check, shows who would be notified with the values
of the dialog (see [Simulate Notifications](/ui_guide/alerts/notifications.md#simulate)).

## Related Pages {#related-pages}

- [Alerts Explorer](/ui_guide/alerts/alerts_list.md): where the alerts appear.
- [Notifications](/ui_guide/alerts/notifications.md): send alerts to e-mail, chat, SIEM.
- [Flow Behavioural Checks reference](/checks_guide/flow.md): the previous reference of the checks.
