---
title: "User Interface: ntopng Web GUI Manual, Page by Page"
description: "Every page of the ntopng web interface explained: where to find it in the menu, what it shows and what to use it for in network monitoring and NDR."
outline: [2, 3]
---

# User Interface {#user-interface}

A short manual for each page of the ntopng web interface, in menu order. Each page tells you how
to reach it, which ntopng version and license it needs, what it shows and what you can do with it. New to the GUI? Start with
[Using the Web GUI](/ui_guide/web_gui_basics.md): login, header bar, menu and search.

## Dashboard {#dashboard}

| Page | What it is for |
|---|---|
| [Traffic Dashboard](/ui_guide/dashboard/traffic_dashboard.md) | Live overview of traffic, applications, top hosts and alerts |
| [Traffic Report](/ui_guide/dashboard/traffic_report.md) | Historical traffic and security reports, PDF export |
| [Sites](/ui_guide/dashboard/sites_dashboard.md) | Traffic, flows, exporters and assets per site, map and traffic matrix |
| [Assets Inventory](/ui_guide/dashboard/assets_dashboard.md) | Devices discovered on the network, by role, OS and vendor |
| [PQC Posture](/ui_guide/dashboard/pqc_posture.md) | Post-quantum readiness of TLS, QUIC, SSH and IPsec traffic, hosts to migrate, trends and CBOM export. |
| [AI Dashboard](/ui_guide/dashboard/ai_dashboard.md) | Custom dashboards built in plain language with nAnalyst |

## Monitoring {#monitoring}

| Page | What it is for |
|---|---|
| [Active Monitoring](/ui_guide/monitoring/active_monitoring.md) | Ping, HTTP and speed checks of hosts with threshold alerts |
| [Network Discovery](/ui_guide/monitoring/network_discovery.md) | Scan the LAN and list every device: vendor, OS, services |
| [Active Scan](/ui_guide/monitoring/active_scan.md) | nmap port scans of hosts and networks, open ports, reports |
| [Infrastructure](/ui_guide/monitoring/infrastructure_dashboard.md) | Status and traffic of remote ntopng instances, with alerts |
| [SNMP](/ui_guide/monitoring/snmp_monitoring.md) | Switch and router ports: traffic, errors, usage, topology, rules |

## Alerts {#alerts}

| Page | What it is for |
|---|---|
| [Issues](/ui_guide/alerts/issues.md) | Alerts grouped into problems to triage, assign and resolve |
| [Explorer](/ui_guide/alerts/alerts_list.md) | All the alerts by entity, with filters, MITRE mapping and top talkers |
| [Alerts Graph](/ui_guide/alerts/alerts_graph.md) | Graph of hosts linked by alerts: attackers, victims and pivots |
| [Flow Alerts Analyser](/ui_guide/alerts/alerts_analysis.md) | Bubble chart of the riskiest hosts and alert types |
| [Syslog](/ui_guide/alerts/syslog_config.md) | Collected syslog messages: search, filters, ingestion rules |
| [Wazuh Alerts](/ui_guide/alerts/wazuh_alerts.md) | Wazuh SIEM/XDR endpoint alerts: overview by severity, alerts, agents at risk, notification rules and exceptions |
| [Notifications](/ui_guide/alerts/notifications.md) | Send alerts, issues and reports to email, chat, SIEM, webhook |
| [Notification Endpoints](/ui_guide/alerts/notification_endpoints.md) | Settings of each channel: email, Slack, Teams, syslog/CEF, webhook, Elasticsearch... |

## Flows {#flows}

| Page | What it is for |
|---|---|
| [Live Flows](/ui_guide/flows/active_flows.md) | Active connections with DPI, score, aggregation, geo map, server ports |
| [Historical Flows](/ui_guide/flows/db_explorer.md) | Search stored flows by any field: forensics and threat hunting |
| [High-Resolution Traffic](/ui_guide/flows/hr_chart.md) | 15-second traffic charts of stored flows, by application, protocol or ASN |
| [Flow Topology](/ui_guide/flows/flow_topology.md) | Routers and the hosts behind them, from flow data (experimental) |
| [Service Map (and Periodicity Map)](/ui_guide/flows/analysis_map.md) | Services and periodic communications learnt from traffic |
| [nProbe](/ui_guide/flows/nprobe.md) | Health of the nProbe instances: drops, licenses, exporters |
| [sFlow Counter Exporters](/ui_guide/flows/sflow_exporters.md) | Interface counters of sFlow switches and routers |
| [Exporters/Interfaces Stats](/ui_guide/flows/exporters_interfaces_stats.md) | Traffic of every flow exporter interface |
| [Observation Points](/ui_guide/flows/observation_points.md) | Traffic per capture point (observation point ID) |
| [BGP Looking Glass](/ui_guide/flows/bgp_looking_glass.md) | BGP routes, AS path and RPKI of an IP (ASN mode) |

## Network {#if-stats}

| Page | What it is for |
|---|---|
| [Hosts](/ui_guide/if_stats/hosts.md) | Active hosts with traffic, score and alerts; local hosts activity |
| [MAC Addresses](/ui_guide/if_stats/devices.md) | Layer 2 devices: vendor, type, hosts, traffic |
| [Assets Inventory](/ui_guide/if_stats/assets.md) | Every device seen, online or offline: OS, model, switch port, journal |
| [Host Pools](/ui_guide/if_stats/host_pools.md) | Groups of hosts, networks, MACs: traffic and policies |
| [Interface](/ui_guide/if_stats/interface.md) | One interface: traffic, packets, applications, sites, charts, settings |
| [Analyze pcap](/ui_guide/if_stats/analyze_pcap.md) | Upload a pcap file and analyze its traffic on a new interface (max 25 MB) |
| [Networks](/ui_guide/if_stats/networks.md) | Traffic, hosts and score per local network (Community) |
| [Autonomous Systems](/ui_guide/if_stats/autonomous_systems.md) | Traffic by ISP, cloud and content provider (ASN) |
| [Countries](/ui_guide/if_stats/countries.md) | Traffic, hosts and score by country (GeoIP) |
| [VLANs](/ui_guide/if_stats/vlans.md) | Traffic, hosts and score per VLAN |
| [Geo Map](/ui_guide/if_stats/geo_map.md) | Active, alerted, local or remote hosts on a world map |
| [Hosts Map](/ui_guide/if_stats/hosts_map.md) | Bubble chart of hosts to spot anomalies |

## Health {#health}

| Page | What it is for |
|---|---|
| [System](/ui_guide/health/system_status.md) | Server and ntopng health: CPU, memory, disk, logs, internals |
| [Interfaces](/ui_guide/health/interfaces_status.md) | Counters and packet drops of every interface, hash tables |
| [Redis](/ui_guide/health/redis_status.md) | Health, memory, keys, command calls and internal queues of the Redis database |
| [InfluxDB](/ui_guide/health/influxdb_status.md) | Health of the timeseries export to InfluxDB |
| [ClickHouse](/ui_guide/health/clickhouse_status.md) | Health, version, size and records of the ClickHouse flow database |

## Settings {#admin}

| Page | What it is for |
|---|---|
| [Manage Users](/ui_guide/admin/manage_users.md) | Add, edit and delete web users, roles, allowed networks, API token, MFA |
| [Preferences](/ui_guide/admin/preferences.md) | Runtime settings of ntopng: alerts, timeseries, flows dump, retention and more. |
| [Manage Configurations](/ui_guide/admin/manage_configurations.md) | Back up, restore or factory-reset the whole configuration or single parts, and download nightly backups |
| [Manage Data](/ui_guide/admin/manage_data.md) | Export host data as JSON, purge the data of a host or interface, or wipe all stored historical data |
| [Applications and Categories](/ui_guide/admin/categories.md) | Browse the applications and categories ntopng detects (DPI) and add custom host, domain and port rules |
| [Tags](/ui_guide/admin/tags.md) | Labels given to hosts by application and risk, with color, description and TTL |
| [Category Lists](/ui_guide/admin/category_lists.md) | Blacklists used for threat detection: enable, edit, refresh and chart them |
| [Traffic Profiles](/ui_guide/admin/profiles.md) | Create named nBPF filters that count and chart the matching traffic |
| [Behavioural Check Exclusions](/ui_guide/admin/alert_exclusions.md) | Exclusions that stop alerts for trusted hosts, networks, domains and TLS certificate issuers |
| [Access Control List](/ui_guide/admin/access_control_list.md) | Whitelist of allowed host-to-host communications; traffic outside the rules raises ACL Violation alerts, with scope filters |
| [Allowed Applications](/ui_guide/admin/device_protocols.md) | Choose which applications each device type may use as client or server; ntopng alerts on the others. |
| [Device/MAC Address Tracking](/ui_guide/admin/device_exclusions.md) | Authorize or block devices by MAC address and get alerts when an unauthorized device connects. |
| [Network Configuration](/ui_guide/admin/network_config.md) | Expected servers (DNS, NTP, DHCP, gateway...), host policies and ASN roles for alerting. |
| [Traffic Rules](/ui_guide/admin/traffic_rules.md) | Threshold alerts on interface, host, network, VLAN, AS or exporter traffic |

## Developer {#dev}

| Page | What it is for |
|---|---|
| [Documentation](/ui_guide/dev/documentation.md) | List and test the ntopng REST endpoints, and list the MCP tools for AI assistants |
| [Catalog](/ui_guide/dev/catalog.md) | Reference of behavioural checks, alert and flow status definitions, timeseries and directories (read-only tables with search and sort) |
| [ClickHouse Explorer](/ui_guide/dev/clickhouse_explorer.md) | Run read-only SQL queries on the ClickHouse flows and alerts database |

## Help {#about}

| Page | What it is for |
|---|---|
| [About](/ui_guide/about/about.md) | Version, edition, system information and component versions of this ntopng |
| [License](/ui_guide/about/license.md) | License status, SystemId, maintenance and license limits usage |
| [Licenses & Renewals](/ui_guide/about/handle_licenses.md) | Shop license orders with maintenance status, shop credentials, and links to license details and renewal |

## nAnalyst {#nanalyst}

| Page | What it is for |
|---|---|
| [nAnalyst](/ui_guide/nanalyst/nanalyst.md) | AI chat assistant: ask questions about flows, hosts and alerts in plain language, with history, tools catalog and evidence panel |
| [Skills](/ui_guide/nanalyst/ai_skills.md) | The playbooks nAnalyst follows: read, write and switch them on or off |
| [Analyst Pipeline](/ui_guide/nanalyst/analyst_pipeline.md) | AI-generated multi-step SQL investigation playbooks on historical flows, saved and run on a time range |
| [AI Policy](/ui_guide/nanalyst/ai_policy.md) | Create and manage plain-language detection policies that an LLM turns into SQL alerts |
| [Investigations](/ui_guide/nanalyst/ai_investigations.md) | Questions nAnalyst answers on a schedule, with the report sent to a recipient |

## Details {#details}

| Page | What it is for |
|---|---|
| [SNMP Device Details](/ui_guide/details/snmp_device_details.md) | Everything read by SNMP from one switch, router or printer: system data, ports, CPU/memory, topology, MAC addresses, QoS. |
| [SNMP Interface Details](/ui_guide/details/snmp_interface_details.md) | Everything read by SNMP from one switch or router port: status, speed, errors, LLDP neighbour, learned MAC addresses, flows, historical charts and port settings. |
| [Alert Details](/ui_guide/details/alert_details.md) | Full record of one flow or AS alert: peers, traffic, score, detected issues, remediation and MITRE ATT&CK |
| [Issue Details](/ui_guide/details/issue_details.md) | Full page of one issue: summary, timeline, alerts over time, conversations, latest alerts, assign/severity/suppress/resolve actions |
| [Usage Stats](/ui_guide/nanalyst/ai_usage_stats.md) | LLM calls, tokens, response time and cost of nAnalyst and the AI features, by model and by user, with model prices |
| [Traffic Model](/ui_guide/nanalyst/traffic_model.md) | Learns the servers of your network (DNS, SSH, HTTP...), flags new and inactive servers against the Network Configuration, compares days and manages client pass/drop rules |
| [Historical Flow Details](/ui_guide/details/db_flow_details.md) | Full record of one stored flow: peers, traffic, score, detected issues, MITRE ATT&CK and DNS/TLS/HTTP info |
| [MAC Details](/ui_guide/details/mac_details.md) | Layer 2 device: vendor, IPs, live traffic, ARP/DHCP counters, packets, charts, settings |
| [Host Details](/ui_guide/details/host_details.md) | Everything about one host: overview, traffic, packets, ports, apps, protocols, flows, charts and settings |
| [Usage Audit](/ui_guide/nanalyst/ai_audit.md) | Audit log of the actions done by the nAnalyst AI agent and by users from the AI features, with time range, user, trigger and tool filters |
| [Flow Details](/ui_guide/details/flow_details.md) | Live view of one flow: peers, application (DPI), traffic, latency, TCP analysis, TLS, score and issues, with exclude-check and drop actions |
| [Network Details](/ui_guide/details/network_details.md) | Hosts, historical traffic charts and traffic report of one local network |
| [Asset Details](/ui_guide/details/asset_details.md) | Full record of one inventory asset: addresses, OS, tags, server ports, SNMP switch port, Wazuh data and change journal |
| [AS Details](/ui_guide/details/as_details.md) | Traffic of one Autonomous System by flow exporter, interface and peer AS, with historical charts |
| [Host Pool Members](/ui_guide/details/host_pool_members.md) | Add, edit and remove the hosts, networks and MAC addresses of a host pool |
| [Host Pool Traffic Policy](/ui_guide/details/host_pool_policy.md) | Default pass/drop policy of a host pool plus exception rules per application, category, host, country, continent and flow risk |
| [Country Details](/ui_guide/details/country_details.md) | Traffic and risk score charts of one country over time (GeoIP), with snapshots, PNG export and timeseries management |
| [sFlow Device Interface](/ui_guide/details/sflowdevice_interface_details.md) | Traffic chart over time of one port of an sFlow exporter (Enterprise M) |
| [Host Pool Details](/ui_guide/details/pool_details.md) | Traffic charts of one host pool (sent and received over time) |
| [sFlow Device Details](/ui_guide/details/sflowdevice_details.md) | Ports of one sFlow device: status, speed, traffic, errors and the sFlow/SNMP ratio |
| [Exporter Interface Overview](/ui_guide/details/exporter_interface_overview.md) | Traffic by AS, charts and settings of one NetFlow/IPFIX/sFlow exporter interface |
| [Flow Exporter Timeseries](/ui_guide/details/exporter_details.md) | Traffic history of one NetFlow/IPFIX/sFlow exporter: chart, statistics and top interfaces |
| [VLAN Details](/ui_guide/details/vlan_details.md) | Historical charts, hosts link and alias settings of one VLAN |
| [Traffic Profile Details](/ui_guide/details/profile_details.md) | Traffic charts of one traffic profile (bandwidth over time, snapshots, PNG export) |
| [Site Details](/ui_guide/details/site_details.md) | Traffic charts (ingress, egress, inner) of one site, with snapshots and export |
| [Hash Table Details](/ui_guide/details/hash_table_details.md) | History chart of the active and idle entries of one ntopng hash table (flows, hosts, MACs...) of an interface. |
| [Container Details](/ui_guide/details/container_details.md) | Flows and RTT charts of one Docker or Kubernetes container |
| [Pod Details](/ui_guide/details/pod_details.md) | Charts of a Kubernetes pod: containers, flows and RTT over time |
| [Containers and Pods](/ui_guide/details/containers_stats.md) | Lists of Kubernetes pods and Docker containers seen in the flows, with flows and RTT |
| [Live Captures](/ui_guide/details/live_captures.md) | Packet captures of live traffic running now, with time left and Stop |
