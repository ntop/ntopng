---
title: "System Checks: ntopng Server and Process Health Alerts"
description: "Behavioural checks on the server running ntopng: disk, load, memory, Redis, slow periodic tasks. Triggers and settings."
outline: [2, 3]
---

# System Checks {#system-checks}

Checks run on the server and the ntopng process (System interface). Enable and configure them in **Settings › Behavioural Checks**; see [Behavioural Checks](/checks_guide/index.md) for categories and scores.

## Checks {#checks}

### BGP Prefix Update {#bgp-prefix-update}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Internals | Disabled | Community | System (runs every minute) |

Turns the BGP prefix update notifications received by ntopng into alerts, so route changes are visible in the alert list.

**Triggered when:**
- Every minute ntopng takes up to 100 messages from the internal BGP updates queue (`ntopng.bgp.queue.updates`) and stores one alert for each valid JSON message (severity notice, system entity).
- Messages that cannot be decoded are logged as errors and skipped.

**Configure:** No parameters: only the enable switch.

### Disk Space Low {#disk-space-low}

| Category | Default | License | Interfaces |
|---|---|---|---|
| System | Enabled | Community | System (runs every minute) |

Warns when the disk where ntopng stores its data is almost full, before the system stops working. Not available on Windows.

**Triggered when:**
- The used space of the ntopng data volume is greater than the threshold. The traffic recording (pcap) volume is checked in the same way when it is a separate volume.
- Each volume has its own alert, which is released when the usage goes back to the threshold or below.
- The storage information is read from the cache without forcing a refresh.
- Severity: error.

**Configure:** Threshold in percent of used space, operator "greater than", default 90, range 1 to 99.

### System Alerts Drops {#dropped-alerts}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Internals | Enabled | Community | System (runs every minute) |

Warns that alerts are being lost because the internal alert queue is full, usually due to too many alerts being generated.

**Triggered when:**
- The counter of alerts not enqueued in the internal alerts queue increased since the previous minute. The first run only records the counter.
- The alert is released when no alert was dropped in the last minute.
- Severity: error.

**Configure:** No parameters: only the enable switch.

### Exporters Limit Exceeded {#exporters-limit-exceeded}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Internals | Enabled | Community | System (runs every minute), ZMQ/collector interfaces |

Warns that more flow exporters (routers or probes sending NetFlow/sFlow) are sending data than the ntopng license allows, so some flows may be dropped.

**Triggered when:**
- The collector sets a flag when the number of exporters or exporter interfaces exceeds the licensed maximum (Pro/Enterprise builds only). Each minute the check finds the flag set, clears it, and stores an alert with score emergency.
- Severity: critical.

**Configure:** No parameters: only the enable switch.

### Intrusion Detection and Prevention Log {#ids-ips-log}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Intrusion Detection and Prevention | Disabled | Community | System (runs every minute) |

Keeps a record of hosts that ntopng's IDS/IPS added to, or removed from, the jailed hosts pool (the pool of hosts blocked as suspicious).

**Triggered when:**
- Every minute ntopng empties two queues: one alert "host added to the jail" for each host added (severity notice) and one alert "host removed from the jail" for each host removed (score notice).
- The alerts are stored on the system interface.

**Configure:** No parameters: only the enable switch.

### Periodic Activity Not Executed {#periodic-activity-not-executed}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Internals | Enabled | Community | System (runs every minute) |

Warns that an ntopng periodic task is waiting in the queue but is not being run, because all worker threads are busy. It tells that ntopng is overloaded.

**Triggered when:**
- For a periodic activity, the counter of "queued but not executed" runs increased since the previous minute. The alert is released when it did not increase.
- One alert per activity name; it shows when the activity was last queued.
- Severity: error.

**Configure:** No parameters: only the enable switch.

### Quota Exceeded {#quota-exceeded}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Network | Enabled | Pro (nEdge only) | nEdge |

Warns when a host pool exceeds a traffic or time quota configured for a protocol. Only available on nEdge.

**Triggered when:**
- Every minute, for each host pool of the first interface and each protocol with a quota, the traffic (bytes) quota or the time quota is exceeded and was not already marked as exceeded.
- One alert for the traffic quota (subtype `traffic_quota`) and one for the time quota (subtype `time_quota`), score warning. The marker is cleared when the quota is no longer exceeded, so the alert can fire again.
- Severity: notice.

**Configure:** No parameters: only the enable switch. Quotas are set in the nEdge host pool settings.

### Redis Reads Writes Exceeded {#redis-reads-writes-exceeded}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Internals | Enabled | Community | System (runs once a day) |

Warns when the number of Redis read operations is abnormal compared with the rest of the week. Redis is the database ntopng uses for its configuration and cache.

**Triggered when:**
- Once a day, using the last 7 days of the `redis:reads_writes_v2` time series, a z-score (how many standard deviations a value is from the weekly average) is computed for reads and for writes on the latest point.
- The alert is triggered when the reads z-score is above 2.5 or below -2.5. If only the writes z-score is out of range the code releases the alert instead of triggering it.
- Nothing is done when the series has 3 or fewer valid points or the latest point is missing.
- Needs time series data (the time series driver must be enabled).
- Severity: warning.

**Configure:** No parameters: only the enable switch.

### Slow Periodic Activity {#slow-periodic-activity}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Internals | Enabled | Community | System (runs every minute) |

Warns that an ntopng periodic task takes too long to run or starts late. It points to overload or slow external resources (disk, database, DNS).

**Triggered when:**
- For a periodic activity, the counter of "slow" runs increased since the previous minute. The alert is released when it did not increase.
- One alert per activity name, showing its maximum duration in milliseconds. The slowness limits are built into ntopng and cannot be changed.
- Severity: error.

**Configure:** No parameters: only the enable switch.

### System Error {#system-error}

| Category | Default | License | Interfaces |
|---|---|---|---|
| Internals | Enabled | Community | System (runs every minute) |

Reports internal errors of ntopng itself (a failure that should be reported to the developers).

**Triggered when:**
- Every minute ntopng empties the error queue `ntopng.trace_error.alert_queue` and stores one alert (score emergency) for each non-empty error message.
- Severity: emergency.

**Configure:** No parameters: only the enable switch.

## Always-Enabled System Alerts {#always-enabled-system-alerts}

These alerts are not raised by a check: they are not listed in **Settings › Behavioural Checks**, are
always enabled and cannot be disabled.

| Alert | Raised when |
|---|---|
| **Process** | ntopng starts or stops. |
| **Login Failed** | A login to the web GUI fails. |
| **User Activity** | A user performs a management or security action (see [User Activities](/basic_concepts/alerts.md#user-activities)). |
| **Endpoint Shell Script Executed** | The [Shell Script](/ui_guide/alerts/notification_endpoints.md#shell-script) endpoint runs a script. |
| **Fail2Ban Command Executed** | The [Fail2Ban](/ui_guide/alerts/notification_endpoints.md#fail2ban) endpoint runs a command. |
| **Misconfigured App** | The configuration is not adequate, e.g. more hosts or flows than the `-x` / `-X` limits. |
| **Packets Queue Flushed** | The NFQUEUE packet queue of an interface is flushed because it is full. |
| **List Download Failed** / **List Download Succeeded** | A blacklist or category list cannot be downloaded / is downloaded and updated. |
| **Gateway Unreachable** | A gateway does not answer to ping (nEdge only). |
| **Misconfigured DHCP Range** | A device gets an IP address outside the configured DHCP range. |
