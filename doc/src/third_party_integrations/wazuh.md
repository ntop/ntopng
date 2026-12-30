---
title: "Wazuh Integration"
description: "ntopng integrates with Wazuh, an open-source security platform that provides threat detection, integrity monitoring, incident response, and compliance..."
outline: [2, 3]
lastUpdated: 2026-11-24T15:23:43+01:00
---

<a id="wazuhintegration"></a>

# Wazuh Integration {#wazuh-integration}

ntopng integrates with [Wazuh](https://wazuh.com), an open-source security platform that provides threat detection, integrity monitoring, incident response, and compliance capabilities. This integration enriches the ntopng asset inventory by merging endpoint security information, collected by Wazuh agents, directly into ntopng host assets, giving operators a unified view of both network traffic and host security posture.
Currently ntopng uses Wazuh for both collecting Wazuh-generated alerts, and accessing the Wazuh endpoint to fetch information about known assets.

::: info
In order to use Wazuh you need to use an Enterprise edition of ntopng and enable ClickHouse for storing data persistently.
:::

In order to enable Wazuh you need to

- Open ntopng and navigate to **Settings → Preferences → External Integrations → Wazuh**

- Enable Wazuh and fill in the following fields:

  > - **Wazuh URL**: The base URL of the Wazuh Manager API, including the protocol and port (e.g. `https://WAZUH_HOST:55000`). Note that if your Wazuh server is accessed over https without a valid certificate (e.g. a self-signed certificate), you need to start ntopng using --insecure.
  > - **Username**: The Wazuh user account that ntopng will use to authenticate against the API (Usually wazuh-wui)
  > - **Password**: The password for the above account
  > - **Wazuh Indexer URL**, **Username** and **Password** (optional): where Wazuh keeps the vulnerabilities of the machines (e.g. `https://WAZUH_HOST:9200`), see [Vulnerabilities](#vulnerabilities)

- Use the **Test** button next to each URL to check the connection, then **Save changes**

![Wazuh Preferences](../img/wazuh_prefs.png "Wazuh Preferences")

## Wazuh Alerts Collection {#wazuh-alerts-collection}

ntopng can receive the alerts that the Wazuh manager generates, so you can look at them next to the network data. They travel through Redis, the database ntopng already uses:

1. The Wazuh manager writes every alert in the file `/var/ossec/logs/alerts/alerts.json`.
2. Filebeat, a small program running on the Wazuh machine, reads the file and sends each new alert to the Redis of the ntopng machine.
3. Every minute ntopng takes the alerts from Redis and stores them in ClickHouse.

::: info
Wazuh alerts need ntopng Enterprise L or better with [ClickHouse](/flow_dump/clickhouse/index.md) enabled.
:::

## Configuration {#configuration}

Steps 1 to 3 are done on the ntopng machine, steps 4 and 5 on the Wazuh machine. In the examples replace:

- `NTOPNG_IP` with the IP address of the ntopng machine
- `WAZUH_IP` with the IP address of the Wazuh manager
- `REDIS_PASSWORD` with a long password of your choice, letters and digits only

### Step 1: Let Redis Accept Remote Connections {#redis-remote}

**On the ntopng machine.** Out of the box Redis answers only to programs on the same machine. Open its configuration file, `/etc/redis/redis.conf` (`/etc/redis.conf` on some distributions), and set these lines. They already exist in the file: change them instead of adding a second copy.

```bash
# The addresses Redis listens on: keep 127.0.0.1 and add the one of this machine
bind 127.0.0.1 -::1 NTOPNG_IP
# Commented out by default: remove the # and set the password
requirepass REDIS_PASSWORD
# Leave it to yes: remote connections without a password are refused
protected-mode yes
```

::: warning
Do not open Redis to the network without a password. It holds the ntopng users, sessions and settings: anyone who can reach it can read and change them.
:::

Allow only the Wazuh manager through the firewall. For example with `ufw`:

```bash
sudo ufw allow from WAZUH_IP to any port 6379 proto tcp
```

Redis traffic is not encrypted: use a trusted network, or a VPN between the two machines.

### Step 2: Give the Password to ntopng {#redis-ntopng-password}

**On the ntopng machine.** ntopng uses the same Redis, so now it needs the password too. In `/etc/ntopng/ntopng.conf` add this line, or change the existing `-r` one:

```bash
-r=127.0.0.1:6379:REDIS_PASSWORD@0
```

The number after `@` is the Redis database, 0 by default. Then restart both services:

```bash
sudo systemctl restart redis-server   # "redis" on Red Hat, Rocky and similar
sudo systemctl restart ntopng
```

Any other program using this Redis (e.g. nProbe) needs the password as well.

### Step 3: Enable Wazuh in ntopng {#enable-wazuh}

In **Settings → Preferences → External Integrations → Wazuh** turn on **Enable Wazuh**. Until then ntopng leaves the alerts in Redis.

### Step 4: Create a Second Filebeat Service {#filebeat-service}

**On the Wazuh machine.** Wazuh already runs a Filebeat that feeds its own dashboard. Do not modify it: add a second one, with its own configuration and data folder.

Create `/etc/filebeat-ntop/filebeat.yml`:

```yaml
filebeat.inputs:
- type: filestream
  id: wazuh-ntop
  paths:
    - /var/ossec/logs/alerts/alerts.json

output.redis:
  hosts: ["NTOPNG_IP:6379"]
  password: "REDIS_PASSWORD"
  key: "filebeat"   # do not change it: ntopng reads this list
  db: 0             # the number after @ in the -r option of ntopng
  timeout: 5

# Lets the Filebeat version shipped with Wazuh run on recent Linux distributions
seccomp:
  default_action: allow
  syscalls:
  - action: allow
    names:
    - rseq

logging.level: info
logging.to_files: true
logging.files:
  path: /var/log/filebeat-ntop
  name: filebeat
```

Create `/etc/systemd/system/filebeat-ntop.service`:

```ini
[Unit]
Description=Filebeat: Wazuh alerts to ntopng
Wants=network-online.target
After=network-online.target

[Service]
ExecStart=/usr/share/filebeat/bin/filebeat -c /etc/filebeat-ntop/filebeat.yml --path.home /usr/share/filebeat --path.config /etc/filebeat-ntop --path.data /var/lib/filebeat-ntop --path.logs /var/log/filebeat-ntop
Restart=always

[Install]
WantedBy=multi-user.target
```

The configuration contains the password, so make it readable by root only. Then start the service:

```bash
sudo chown root:root /etc/filebeat-ntop/filebeat.yml
sudo chmod 600 /etc/filebeat-ntop/filebeat.yml
sudo systemctl daemon-reload
sudo systemctl enable --now filebeat-ntop
```

### Step 5: Check That the Alerts Arrive {#check-alerts}

1. **On the Wazuh machine**, check the connection. The log must contain `Connection to redis(...) established`; the line appears when the first alert is sent:

   ```bash
   sudo grep -rh "redis" /var/log/filebeat-ntop/ | tail
   ```

2. **On the ntopng machine**, count the alerts waiting in Redis (it asks for the password). The number grows, then goes back to 0 every minute, when ntopng takes them:

   ```bash
   redis-cli --askpass llen filebeat
   ```

3. **In ntopng**, open **Alerts → Wazuh Alerts**: the alerts appear within a couple of minutes.

If something does not work:

| What you see | Cause |
|---|---|
| `connection refused` in the Filebeat log | Redis is not listening on `NTOPNG_IP`: check `bind` and that Redis was restarted (step 1) |
| `i/o timeout` in the Filebeat log | A firewall blocks port 6379 |
| `WRONGPASS` or `NOAUTH` in the Filebeat log | The password in `filebeat.yml` is wrong or missing |
| `DENIED Redis is running in protected mode` | Redis has no password: set `requirepass` (step 1) |
| Filebeat is connected but the number stays at 0 and ntopng shows nothing | `db` in `filebeat.yml` is not the database used by ntopng, or Wazuh has no new alerts: check `sudo tail -1 /var/ossec/logs/alerts/alerts.json` |
| The number grows and never goes back to 0 | ntopng is not reading: check that Wazuh and ClickHouse are enabled (step 3) |

## Alert Rules {#alert-rules}

Once the alerts arrive, open **Alerts → Wazuh Alerts** from the left sidebar. The page opens on the **Overview** tab, with the alerts by severity, the machines that raised them and the most frequent rules and sources.

![Wazuh Alerts](../img/ui_guide/ui-wazuh_alerts.png "Wazuh Alerts, Overview tab")

Each tab is described in the [Wazuh Alerts](/ui_guide/alerts/wazuh_alerts.md) page of the user guide.

During the ntop installation, some default rules are installed in order to have a ready-to-go configuration

![Wazuh Alert Rules](../img/ui_guide/ui-wazuh_alerts-rules.png "Wazuh Alerts, Rules tab")

You can add or edit a rule

![Wazuh Rule](../img/ui_guide/ui-wazuh_alerts-add-rule.png "Add Wazuh Alert Rule")

specifying parameters such as

- ID: the unique name of the rule
- Priority: it specifies the rule evaluation order (lower first)
- Minimum Level: the rule has no effect on alerts with level less than the specified value
- Groups: if empty it will apply to all alert groups, otherwise only to the specified alert groups
- Pattern: if set, the rule applies only to the alerts whose log matches it
- Subject: Subject of the notification that will be sent if this rule triggers. It can contain data of the alert, such as `{agent_name}` (see [Add Rule](/ui_guide/alerts/wazuh_alerts.md#add-rule)).
- Immediate: if set the alert is sent as soon as ntopng reads it, if not it is sent with other alerts in a digest, about five minutes after the first one.
- Enabled: you can temporarily disable a rule by using this slider
- Comment: human readable comment for this rule.

The list of the collected alerts is in the **Alerts** tab.

![Wazuh Alerts](../img/ui_guide/ui-wazuh_alerts-alerts.png "Wazuh Alerts, Alerts tab")

Note that in the ntopng preferences page, you can set the alert retention time (by default is one year).

## Alerts Lifecycle {#alerts-lifecycle}

Every minute ntopng polls redis for new incoming alerts and processes them

- Alerts are stored permanently in the database
- A notification is triggered if an alert rule matches the received alert, and no exception does (see [From Alert to Notification](/ui_guide/alerts/wazuh_alerts.md#alert-to-notification)). No alerts are generated in the ntopng alerts page, to avoid duplicating data.

In order to deliver notifications to remote users, you need to configure a Recipient and a Notification Policy:

- Go to left menubar, Alerts -> Notifications and add a Recipient (e.g. an email address).
- Then, in the Policies tab, add a policy with "Send" set to "Wazuh Alerts", optionally select the Min Level and the Agents whose alerts are sent (all when none is selected), and select the Recipient (see [Notification Policies](/ui_guide/alerts/notifications.md#how-it-works)).

![Wazuh Alerts policy](../img/ui_guide/ui-notifications-policy-wazuh.png "Policy sending the Wazuh alerts of two machines")

To send the alerts of each machine to a different mail address, use instead the [Notifications tab](/ui_guide/alerts/wazuh_alerts.md#tab-notifications) of the Wazuh Alerts page, where the list can also be imported from a CSV file.

![Wazuh Notifications](../img/ui_guide/ui-wazuh_alerts-notifications.png "Wazuh Alerts, Notifications tab")

## Security Events of Hosts {#security-events-of-hosts}

The Wazuh data is also shown where you look at a single machine: the **Endpoint Security** row of the
[host page](/ui_guide/details/host_details.md#tab-overview) and of the [asset page](/ui_guide/details/asset_details.md#tab-overview).
It counts the alerts of the last 24 hours that involve the address:

- **Agent**: alerts raised by the Wazuh agent installed on that machine.
- **As source**: alerts where the address is the source, e.g. a remote address that tried to log in on one of your
  machines. This works also for hosts without an agent.

Alerts are grouped by severity: **Critical** (levels 15-16), **High** (12-14), **Medium** (8-11) and **Low** (0-7). The
number opens the [Wazuh Alerts](/ui_guide/alerts/wazuh_alerts.md) list with the same filter. The row is shown to users
who can see alerts and historical flows; alerts outside their allowed networks are not counted. Only IPv4 addresses are
matched, as Wazuh reports them.

### Vulnerabilities {#vulnerabilities}

When the **Wazuh Indexer URL**, username and password are set in **Settings › Preferences › External Integrations**,
the same row also shows the open vulnerabilities (CVEs) that Wazuh found on the machine: how many, in how many
software packages, by severity (**Unknown** when Wazuh gives no score), and the most critical package. The number opens the
[Vulnerabilities tab](/ui_guide/alerts/wazuh_alerts.md#tab-vulnerabilities) of Wazuh Alerts on that machine, with every
package and CVE; the Agents tab shows the critical and high ones of each agent.

ntopng copies the vulnerabilities from the Wazuh indexer once an hour, so a CVE fixed on the machine disappears within an
hour of the next Wazuh scan. The indexer must accept connections from ntopng: by default it listens only on the Wazuh
server itself (`network.host` in `/etc/wazuh-indexer/opensearch.yml`). Its username is usually the one of the Wazuh web
interface. With the self-signed certificate of a default Wazuh install, start ntopng with `--insecure`.

### Listening Services {#listening-services}

With the indexer set, ntopng also copies every hour the ports each agent listens on, with the process and the address
(all addresses, or only the machine itself). They are shown, together with what ntopng sees in the traffic, in the
[Listening Ports](/ui_guide/details/host_details.md#tab-listening-ports) tab of the host: there each port also shows the
vulnerable package serving it, with the clients from outside of the last 24 hours. While outside clients keep using one
of them, the
[Vulnerable Service Reached from Outside](/checks_guide/host.md#vulnerable-service) alert is raised on the host.

### Hosts with an Agent {#hosts-with-an-agent}

Every 5 minutes ntopng reads the list of agents from the Wazuh API. In the
[Hosts](/ui_guide/if_stats/hosts.md) and [Live Flows](/ui_guide/flows/active_flows.md) lists, a host with an agent shows
a shield icon next to its address: grey when the agent is not connected to the manager. Point at it to see the agent ID.
Hosts without an agent show no icon. If the Wazuh API cannot be reached, the icons stay for up to 15 minutes, then
disappear until the API answers again.

## Wazuh Assets Collection {#wazuh-assets-collection}

Wazuh deploys agents on monitored endpoints that continuously report status, operating system details, connectivity information, and security events to a central Wazuh Manager. By connecting ntopng to the Wazuh Manager REST API, the asset inventory can be automatically enriched with this agent-level data.

The merge process matches Wazuh agents to ntopng assets based on their IP addresses. When a match is found, the asset is updated with security metadata retrieved from Wazuh, including the agent status, operating system, registration date, and last keep-alive timestamp. Assets enriched with Wazuh data are visually distinguishable in the inventory and can be filtered separately from assets without Wazuh information.

## Prerequisites {#prerequisites}

Before enabling the integration, ensure the following requirements are met:

**ntopng Requirements:**

- ntopng with asset inventory support enabled (Enterprise M or better).
- Network connectivity from the ntopng host to the Wazuh Manager API endpoint.
- Host assets already present in the ntopng asset inventory (the integration updates existing assets only; it does not create new ones)

**Wazuh Requirements:**

- A running Wazuh Manager instance
- A Wazuh user account with read access to the `/agents` API endpoint
- The Wazuh Manager API reachable on its configured port (default: `55000`)

::: info
The integration performs a read-only query against the Wazuh API. No data is written to Wazuh.
:::

## Setup {#setup}

### Step 1: Merge Assets from Wazuh {#step-1-merge-assets-from-wazuh}

Once the credentials are saved, you can trigger the merge at any time from the asset inventory.

1. Navigate to **Network → Assets Inventory**
2. Click the **Merge Assets from Wazuh** button above the table (administrators only)
3. ntopng will authenticate against the Wazuh Manager API, retrieve the full list of registered agents, and update all matching assets

![Wazuh Merge Check](../img/wazuh_merge_check.png "Wazuh Merge Check")

The operation runs synchronously and returns a brief summary indicating how many assets were updated, how many agents had no matching ntopng asset, and whether any errors occurred.

![Wazuh Merge Completed](../img/wazuh_merge.png "Wazuh Merge Completed")

::: info
Only assets that already exist in the ntopng inventory are updated. Wazuh agents whose IP address does not match any known ntopng asset are silently skipped and counted as "not found" in the summary.
:::

In case you want to nightly automatically synchronize Wazuh with ntopng, you can avoid manual import and set this option in the wazuh preferences.

### Step 2: Review Enriched Assets {#step-2-review-enriched-assets}

After the merge completes, enriched assets can be identified and inspected in two ways.

**Visual indicator in the inventory**

Assets that have been successfully enriched with Wazuh data display a **W** badge next to their name in the asset inventory table, making them immediately recognisable at a glance.

**Filtering by Wazuh status**

The asset inventory provides a dedicated filter to narrow the view to:

- Assets **with** Wazuh information (merge was performed and data is available)
- Assets **without** Wazuh information (no merge has been performed, or no matching Wazuh agent was found)

This filter is useful to quickly identify which endpoints in your network are covered by Wazuh monitoring and which are not.

**Wazuh detail panel**

Clicking on an enriched asset opens its detail page, where a dedicated **Wazuh** section is displayed. This section contains a table with the following information retrieved from the Wazuh agent record:

| Field | Description |
|---|---|
| **Status** | Current agent status as reported by Wazuh (e.g. `active`, `disconnected`, `never_connected`) |
| **Version** | Version of the Wazuh agent installed on the endpoint |
| **Date Added (First Seen)** | Date and time the agent was first registered with the Wazuh Manager |
| **Last Keep-Alive (Last Seen)** | Date and time of the most recent heartbeat received from the agent |
| **OS** | Operating system information of the monitored endpoint |

::: info
Timestamp fields are stored and displayed in UTC, consistent with the rest of ntopng.
:::

![Wazuh Agent Information](../img/wazuh_agent.png "Wazuh Agent Information")

Above you can see an example of the information reported by Wazuh that includes (but not limited to)

- Operating System and Architecture
- Available resources (memory and CPU)
- Network Interfaces
- Open TCP/UDP server ports including process name

## Alerts {#alerts}

Every time a Wazuh merge is performed, ntopng compares the newly retrieved agent data against the previously stored state for each asset and automatically generates **informative alerts** for any change detected. These alerts are visible under the **network interface** and are labelled with the IP address of the affected host.

### Alert triggers {#alert-triggers}

An alert is generated for each of the following events:

| Event | Description |
|---|---|
| **New open port** | A TCP or UDP port that was not previously open is now reported as open by the Wazuh agent. |
| **Port no longer open** | A TCP or UDP port that was previously open is no longer present in the agent report. |
| **Process behind a port changed** | A port is still open, but the process (application) listening on it has changed since the last merge. |
| **Network interface added** | A new network interface has appeared on the endpoint. Virtual interfaces whose name starts with `veth` are excluded from this check as they are not considered meaningful (e.g. container-generated interfaces). |
| **Network interface removed** | A previously known network interface is no longer reported by the agent. As above, `veth`-prefixed interfaces are ignored. |

### New assets {#new-assets}

When a Wazuh agent is matched to an ntopng asset **for the first time** (i.e. the asset has no prior Wazuh data), ntopng treats the entire set of data received as new and generates a single alert that summarises all ports, processes, and network interfaces discovered on that endpoint. This provides an immediate baseline notification whenever a previously unknown host is enrolled.

### Alert format {#alert-format}

All Wazuh-generated alerts share the following properties:

- **Severity**: Informative
- **Interface**: The network interface where ntopng observes the host
- **Label**: IP address of the affected host

This makes it straightforward to correlate alerts with specific hosts directly from the ntopng alert view, and to filter or aggregate them by IP address across the fleet.

### Keeping Data Up to Date {#keeping-data-up-to-date}

The Wazuh integration does not poll the Wazuh API continuously. The merge must be triggered manually from the asset inventory, or scheduled nightly via the automatic synchronization option in the Wazuh preferences.

### Troubleshooting {#troubleshooting}

**The "Merge Assets from Wazuh" button returns an error**

- Verify that the Wazuh URL, username, and password saved are correct
- Confirm that the Wazuh Manager API is reachable from the ntopng host on the configured port
- Check that the Wazuh user account has permission to call the `/agents` endpoint
- Inspect the ntopng log for additional error details

**Agents are retrieved but no assets are updated**

- The merge matches agents to assets exclusively by IP address. Ensure that the IP addresses reported by Wazuh agents correspond to IPs already present in the ntopng asset inventory
- Assets that have never been seen by ntopng cannot be created by the merge; traffic must be observed first for an asset to exist in the inventory

**The "W" badge does not appear after the merge**

- Reload the asset inventory page; the badge is rendered client-side and may require a page refresh
- Confirm the merge summary reported at least one updated asset

**No alerts are generated after the merge**

- Alerts are only generated when a change is detected relative to the previous merge. If this is the first merge ever performed, a baseline alert is created for each newly matched asset. If no changes occurred since the last merge, no alerts are produced.
- Confirm that the alerts view is filtered to show the correct network interface, as Wazuh alerts are associated with the interface on which the host is observed by ntopng.
