---
title: "Infrastructure: Monitor Distributed ntopng Probes from One Console"
description: "Check status, throughput, hosts, flows and alerts of remote ntopng instances in other sites, with alerts when one is down, slow or over its bandwidth."
outline: [2, 3]
---

# Infrastructure {#infrastructure-dashboard}

Monitors other ntopng instances, e.g. the probes of your branches or data centers, from one
place (network observability of a distributed deployment). It answers "are all my ntopng probes
up, and what do they see?".

| | |
|---|---|
| **Menu** | Monitoring › Infrastructure (System interface: Pollers › Infrastructure) |
| **URL** | `/lua/pro/enterprise/infrastructure_config.lua` |
| **Available since** | ntopng 7.0 |
| **License** | Enterprise L and up |
| **Requirements** | Administrator user; Active Monitoring enabled; an authentication token of each remote ntopng |

::: info
Each instance is polled by Active Monitoring. If it is disabled, a yellow banner on top of the
page says so: enable it in **Settings › Preferences › Active Monitoring**.
:::

![Infrastructure](../../img/ui_guide/ui-infrastructure_dashboard.png "Infrastructure page, with no instance added yet")

## What You See {#what-you-see}

A short description, the **Manage Configurations** and **Add Instance** buttons, and a table with
one row per remote instance. It refreshes by itself every minute. With no instance the table
says "No instances. Add one to monitor a remote ntopng". The table has the usual controls:
rows per page, column chooser, refresh and **Search**; click a column title to sort.

| Column | Meaning |
|---|---|
| **Actions** | Chart, edit and delete buttons of the row. |
| **Name** | The alias you gave to the instance. |
| **URL** | Address of the remote ntopng; a click opens its own web interface. |
| **Status** | **Up** (green): the last poll worked. **Error** (red): the last poll failed. **Not polled yet** (grey): no poll done yet. |
| **Throughput** | Traffic the remote instance is seeing now. |
| **Hosts** / **Flows** | Active hosts and flows (connections) on the remote instance. |
| **Engaged Alerts** / **Flow Alerts** | Alerts active now and alerted flows on the remote instance. |
| **Last Update** | When the instance was last polled. |

## What You Can Do With It {#what-you-can-do}

- **One view of all your probes**: add the ntopng of each branch and spot at once which one is
  down or sees unusual traffic. E.g. sort by **Status** to bring failing instances to the top.
- **Be alerted**: an alert is raised when an instance does not answer, answers slower than its
  **RTT Threshold**, or the speed measured toward it crosses its **Bandwidth Threshold**.
- **Back up or move the list**: use **Manage Configurations**.

## Actions {#actions}

### Add Instance {#add-instance}

![Add ntopng Instance](../../img/ui_guide/ui-infrastructure_dashboard-add.png "Add ntopng Instance dialog filled with an example")

Click **+ Add Instance**. Fields:

| Field | Meaning | Example |
|---|---|---|
| **Instance Alias** | Name to recognize the instance (required). | `milan-office` |
| **URL** | Address of the remote ntopng (http or https). Only scheme, host and port are kept. | `https://203.0.113.10:3000` |
| **User Authentication Token** | 32-character token, generated in the user profile page of the remote ntopng. | `8e7bf9c1067f4445f5d3781794b1caff` |
| **RTT Threshold** | Seconds of response time above which an alert is raised (1 to 10, default 3). | `3` |
| **Bandwidth Threshold** | Mbps of speed toward the instance that triggers an alert (0 to 1000, default 1). | `1` |

- **Check** (enabled when URL and token are valid) tests the login on the remote instance and
  shows a success or an error message, without saving.
- **Add** (enabled when all fields are valid) saves: the instance appears in the table, shows
  **Not polled yet** and is polled every minute. **Cancel** or the close button discard it.

### Chart, Edit and Delete {#row-actions}

The row buttons are shown for every instance (the instance list was empty on the test
system, so they are described from the code).

- **Chart**: opens the timeseries of the instance in **Historical Data**. Disabled until the
  instance has a chart.
- **Edit**: opens the same dialog as **Add Instance**, titled **Edit ntopng Instance**, with the
  current values; **Save** stores the changes.
- **Delete**: asks "Do you really want to delete '&lt;name&gt;' instance?"; on confirmation the
  instance and its checks are removed.

### Manage Configurations {#manage-configurations}

![Manage Configurations](../../img/ui_guide/ui-infrastructure_dashboard-manage.png "Manage Configurations, Infrastructure Instances selected")

Opens **Manage Configurations** with **Infrastructure Instances** selected. There **Import** loads
a list of instances from a file, **Export** saves it (e.g. to copy it to another ntopng), and
**Factory Reset** deletes the selected configuration.

::: warning
**Factory Reset** removes all the configured instances. Export first.
:::

## Related Pages {#related-pages}

- [Infrastructure Monitoring in detail](/ui_guide/monitoring/infrastructure_dashboard.md)
- [Active Monitoring](/ui_guide/monitoring/active_monitoring.md): the engine that polls the instances.
- [Authentication tokens](/authentication.md): how to create a token.
