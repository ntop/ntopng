---
name: fortinet-log-fields
description: What each field of a Fortinet log (FortiGate, FortiMail) means and which column of syslog_messages holds it (vd, devid, type, subtype, logid, action, srcip/dstip, user, vpntunnel, status, init...). Load it to read or explain a Fortinet event, or before filtering syslog_messages on a Fortinet field.
version: 1
---

# Fortinet log fields

Outcome: read every field of a Fortinet event correctly and query the right column.

Fortinet lines are stored in `syslog_messages` with `app_name = 'fortinet'`. The collector fills the columns below, every other `key=value` of the line is kept in `attrs`, read it as `attrs['key']`. Call `describe_table` for `syslog_messages` before the first query of the turn.

### Fortinet key to column

| Fortinet key | Column | Meaning |
|---|---|---|
| `eventtime` | `event_time` | When the event happened on the firewall, UTC. `received_at` is when ntopng got it: filter on `event_time`. |
| `vd` | `context` | Virtual domain: the customer or context (root, remi, alia, Estracom, SIS...). |
| `devname` | `device` | Firewall name, for example `FW-CUST_FG9H0G` (customers) or `FW-MISC_FG100F` (the rest). |
| `devid` | `device_id` | Serial number without the 8 characters model prefix (`FG100FTK22055305` is `22055305`). |
| `type` | `category` | `event` (system, vpn, user...) or `utm` (security: ips, virus, webfilter, app-ctrl, ssl). |
| `subtype` | `subtype` | `vpn`, `system`, `security-rating`, `webfilter`, `app-ctrl`, `ssl`, `virus`, `ips`... Router, wireless, ha and user are discarded by the default rule. |
| `level` / `pri` | `level` | Level of the device: emergency, alert, critical, error, warning, notice, information, debug. |
| `logid` / `log_id` | `event_id` | Id of the log type: the same id is the same kind of event. |
| `action` | `action` | login, logout, tunnel-up, tunnel-down, pass, passthrough, blocked, deny, install_sa... |
| `user` | `user` | User name or user IP. |
| `vpntunnel` | `object` | VPN tunnel name (also the wireless ssid). |
| `status` | `status` | Outcome: success, failed... Empty when the log has none. |
| `msg` | `message` | Human readable description. |
| `srcip` or `remip` | `srcip` | Source. For VPN events `remip` is the remote peer. |
| `dstip` or `locip` | `dstip` | Destination. For VPN events `locip` is the firewall side. |
| `srcport` or `remport` | `srcport` | Source port. |
| `dstport` or `locport` | `dstport` | Destination port. |
| every IP of the line | `ips` | Array of all the IPs found: use it to search an IP. |
| `init` | `attrs['init']` | Who started the VPN negotiation (as reported by the firewall). |

IPs are IPv4-mapped IPv6: filter with `has(ips, toIPv6('::ffff:10.0.0.1'))`, show with `IPv4NumToString(toIPv4(srcip))`. `::` means no IP.

### How to read one event

1. Who and where: `context` (customer), `device`, then `user`, `srcip` -> `dstip` and ports.
2. What: `category`/`subtype`, `event_id`, `action`, `status`, `message`.
3. How serious: `level`, and `action`: `blocked` or `deny` was stopped, `pass` or `passthrough` went through (learn mode only logs).
4. Details: `attrs`, see the table below.
5. A VPN `login` with `status = success` from a known user is normal, many `failed` from one `remip` is a brute force.

### Other keys (in `attrs`)

| Key | Name | Meaning |
|---|---|---|
| `advpnsc` | ADVPN Shortcut | Whether the IPsec tunnel is an ADVPN shortcut: 1 when it is, 0 when it is not. |
| `app` | Application | Name of the application. |
| `appcat` | Application Category | Category of the application. |
| `appid` | Application ID | ID of the application. |
| `applist` | Application Control List | Name of the application control profile that matched the traffic. |
| `apprisk` | Application Risk | Risk level of the application. |
| `authalgo` | Authentication Algorithm | Authentication algorithm negotiated for the connection. |
| `cipher` | Cipher | Cipher suite or encryption algorithm negotiated for the connection. |
| `cookies` | IKE Cookies | Initiator and responder cookies that identify the IKE security association of the negotiation. |
| `dir` | Message Direction | Direction of the negotiation message: inbound or outbound. |
| `direction` | Traffic Direction | Direction of the traffic: incoming or outgoing. |
| `dstcountry` | Destination Country | Name of the destination country. |
| `dstintf` | Destination Interface | Interface of the traffic's destination. |
| `dstintfrole` | Destination Interface Role | Role of the destination interface, e.g. lan, wan, dmz or undefined. |
| `dstuuid` | Destination UUID | Unique identifier (UUID) of the destination address object of the policy. |
| `eventsubtype` | Event Subtype | Subtype of the event, when the log subtype is split further. |
| `eventtype` | Event Type | Type of the event inside the log subtype, e.g. signature for an application control match or urlmonitor for a visited URL. |
| `group` | User Group | User group of the user. |
| `hostname` | Requested Host | Host name that the traffic was directed to, as found in the request, the URL or the TLS server name. |
| `in_spi` | Inbound SPI | Security Parameter Index of the inbound IPsec security association. |
| `incidentserialno` | Incident Serial Number | Serial number that the device assigned to the incident. |
| `init` | Initiator | Which side started the negotiation: local or remote. |
| `kxproto` | Key Exchange Protocol | Key exchange protocol of the negotiation. |
| `logdesc` | Log Description | Description of the log type. |
| `out_spi` | Outbound SPI | Security Parameter Index of the outbound IPsec security association. |
| `outintf` | Outgoing Interface | Interface the traffic or the tunnel goes out from. |
| `policyid` | Policy ID | ID of the firewall policy governing the traffic which caused the log message. |
| `policymode` | Policy Mode | Mode of the firewall policy, e.g. learn when the policy only records the traffic. |
| `policytype` | Policy Type | Type of the firewall policy, e.g. policy or security-policy. |
| `poluuid` | Policy UUID | Unique identifier (UUID) of the firewall policy. |
| `profile` | Security Profile | Name of the security profile applied to the traffic, e.g. the web filter profile. |
| `proto` | Protocol | IP protocol number of the traffic: 6 is TCP, 17 is UDP. |
| `rcvdbyte` | Received Bytes | Number of bytes received. |
| `reason` | Reason | Reason of the event. |
| `reqtype` | Request Type | Type of the web request: direct, or referral when it comes from another page. |
| `result` | Result | Result of the operation, e.g. OK or ERROR. |
| `role` | Role | Role of the device in the negotiation: initiator or responder. |
| `sentbyte` | Sent Bytes | Number of bytes sent. |
| `service` | Service | Name of the service of the traffic. |
| `sessionid` | Session ID | ID of the session. |
| `sni` | TLS Server Name | Server Name Indication of the TLS handshake: the host name the client is connecting to. |
| `srccountry` | Source Country | Name of the source country. |
| `srcintf` | Source Interface | Interface of the traffic's origin. |
| `srcintfrole` | Source Interface Role | Role of the source interface, e.g. lan, wan, dmz or undefined. |
| `srcuuid` | Source UUID | Unique identifier (UUID) of the source address object of the policy. |
| `stage` | Stage | Stage of the negotiation: IKE phase 1 or phase 2. |
| `tlsver` | TLS Version | Version of the TLS protocol of the session. |
| `tunnelid` | Tunnel ID | ID of the IPsec tunnel. |
| `tunnelip` | Tunnel IP | IP address of the tunnel. |
| `ui` | Interface of the Administrator | Interface the administrator used for the action, e.g. GUI, ssh or console. |
| `url` | URL | URL of the request. |
| `vrf` | VRF | ID of the virtual routing and forwarding instance of the traffic. |
| `xauthgroup` | XAuth Group | User group of the extended authentication (XAuth). |
| `xauthuser` | XAuth User | User of the extended authentication (XAuth), N/A when it is not used. |
Rules:
- Search an event by IP with `has(ips, ...)`, not with `source_ip`: `source_ip` is the firewall that sent the line.
- Use `event_time` for the time range, the firewall clock is the real one.
- A key not in the tables is vendor specific: show it as is, do not guess its meaning.
