---
title: "FAQ"
description: "Yes. See the nProbe product page. Yes. See the nProbe Cento product page. Yes. See the n2disk product page."
outline: [2, 3]
lastUpdated: 2023-10-06T09:58:15+00:00
---
# FAQ {#faq}

## Licenses {#licenses}

### I'm using nProbe with ntopng. Do I need a license for it? {#i-m-using-nprobe-with-ntopng-do-i-need-a-license-for-it}

Yes. See the [nProbe product page](https://www.ntop.org/products/netflow/nprobe/).

### I'm using nProbe Cento with ntopng. Do I need a license for it? {#i-m-using-nprobe-cento-with-ntopng-do-i-need-a-license-for-it}

Yes. See the [nProbe Cento product page](https://www.ntop.org/products/netflow/nprobe-cento/).

### I'm using n2disk with ntopng. Do I need a license for it? {#i-m-using-n2disk-with-ntopng-do-i-need-a-license-for-it}

Yes. See the [n2disk product page](https://www.ntop.org/products/traffic-recording/n2disk/).

## What to Save: Timeseries, Flows, pcaps {#what-to-save-timeseries-flows-pcaps}

In its standard setup, ntopng provides (near-)realtime visibility into what's happening on the network. Historical analyses can be done with ntopng using:

- [Timeseries](/basic_concepts/timeseries.md#basicconceptstimeseries)
- Flows
- pcaps

In terms of disk space used, timeseries take less space than flows which, in turn, take less space than pcaps. See [Disk Space Requirements](/basic_concepts/disk_space.md) for the space required.

A good introduction and discussion of how to use timeseries, flows and pcaps to investigate issues is available in blog post [Drill Down Deeper: Using ntopng to Zoom In, Filter Out and Go Straight to the Packets](https://www.ntop.org/drill-down-deeper-using-ntopng-to-zoom-in-filter-out-and-go-straight-to-the-packets/).

### Timeseries {#timeseries}

Timeseries are used to chart metrics over time, such as the bytes sent and received by an host, or the number of bytes for a Layer-7 application.

Use timeseries when neither flows nor packets are required for historical analyses.

### Flows {#flows}

Monitored [Flows](/ui_guide/flows/active_flows.md) can be saved so they can be accessed when doing historical analyses. This allows to go back in time and browse all the past flows. To dump flows refer to [Flows Dump](/flow_dump/index.md) and [Historical Flows](/ui_guide/flows/db_explorer.md#historical-flows).

### pcaps {#pcaps}

Saving pcaps means saving all the traffic seen into files. This allows to go back in time and fetch all the traffic packets seen at any past point in time. This can be highly challenging in terms of space used. To save pcaps, refer to [Using ntopng with n2disk](/using_with_other_tools/n2disk.md#usingntopngwithn2disk).

## Maximum Number of Interfaces {#maximum-number-of-interfaces}

The recommended number of interfaces monitored by an ntopng running on a commodity quad-core hardware is 8. However, the actual maximum number of interfaces can be greater than 8, when adequate hardware is used.

The maximum number of interfaces depends on the license, as is highlighted in the following table

|  | Maximum Number of Interfaces |
|---|---|
| Community | 8 |
| Pro | 8 |
| Enterprise M | 16 |
| Enterprise L | 32 |
| Enterprise XL, XXL and XXXL | 64 |

Limits above also apply when disaggregated interfaces are used. For example, the maximum 32 interfaces limit can be hit when:

- 32 interfaces are used without disaggregation
- A single interface is configured with disaggregation resulting in 31 disaggregated sub-interfaces
- Two interfaces are configured with disaggregation resulting in 15 and 16 disaggregated sub-interfaces, respectively

## Cannot Login into the GUI {#cannot-login-into-the-gui}

If you locked yourself out of the ntopng GUI after a change in the [authentication method],
you can reset the ntopng login method to the default one (local authentication) with the following command:

```bash
redis-cli set ntopng.prefs.local.auth_enabled 1
```

After restarting ntopng, you should be able to login with the administrator credentials.

If you forgot the administrator password, you can reset it with the following command:

```bash
redis-cli del ntopng.user.admin.password
```

After restarting ntopng, you can login with the default ntopng credentials (admin, admin).

This is also needed if you go back to ntopng 7.0 or older. Newer versions store the passwords
with a salted and slow hash (PBKDF2) instead of MD5, and older versions cannot check it. The MD5
of an existing user is replaced when this user logs in.

::: warning
Some browser plugins that perform JavaScript blocking may interfere with the login.
Sometimes adding an exception for ntopng is not enough. Try to disable them before
reporting an issue.
:::

::: info
If the login issue persist, deleting the browser cookies sometimes helps.
:::

## Too many failed authentication attempts {#too-many-failed-authentication-attempts}

If a device tries to login with wrong credentials too many times, its IP
address is blacklisted for 5 minutes. In order to manually clean the blacklist,
the following command can be used:

```bash
for k in `redis-cli keys ntopng.cache.failed_logins.*`; do redis-cli del $k; done
```

After executing the above command and restarting ntopng, the device will be able to
login again.

## Reset ntopng Preferences {#reset-ntopng-preferences}

In order to reset the ntopng preferences the following commands can be used:

```bash
sudo systemctl stop ntopng
redis-cli keys "ntopng.*" | xargs redis-cli unlink
sudo rm /var/lib/ntopng/runtimeprefs.json
sudo systemctl restart ntopng
```

::: info
On windows instead of restarting ntopng with the systemctl tool you need to use the Windows Services Manager.
:::

## How Can I Troubleshoot SNMP ? {#how-can-i-troubleshoot-snmp}

If SNMP polling is not working as expected it may be necessary to inspect
the low-level SNMP messages exchanged by ntopng and the SNMP agents.
In order to do this SNMP debug must be enabled as follows: inside menu Settings › Preferences
select SNMP on the left, enable "SNMP Debug" and save.

![Howto Enable SNMP Debug](./img/snmp_debug.png)

When SNMP polling starts (usually every 5 minutes) a detailed log of activities
will be produced. Logs can be accessed as follows

- Log to the system where ntopng is running
- (as root) journalctl -u ntopng --since "1 hour ago" > /tmp/ntopng_log.txt
- Send /tmp/ntopng_log.txt to the ntop team for troubleshooting

Do not forget to disable "SNMP Debug" in order to avoid filling
up your disk space with ntopng SNMP logs.

## How can I monitor the sites visited by an host? {#how-can-i-monitor-the-sites-visited-by-an-host}

To monitor the web sites visited by an host, make sure it is local (if unsure
about what is a local host check page [Hosts](/basic_concepts/hosts.md#hosts)). Then, you'll be
able to immediately view its visited sites by following the simple
instructions available at [Host Details](/ui_guide/details/host_details.md).

Note that both plain HTTP sites as well as HTTPS sites are monitored!

## How do I know who is using most of my bandwidth? {#how-do-i-know-who-is-using-most-of-my-bandwidth}

Is your Internet connection slow? Do you think someone in the network
is consuming all the available bandwidth? Well, ntopng helps you in
understanding this.

First, have a look at the [Traffic Dashboard](/ui_guide/dashboard/traffic_dashboard.md). You'll immediately see the top local talkers and
the top remote destinations there!

Then, you can click on any of the hosts that have the highest throughput to
see what are they doing. Open the **Flows** tab of the [host details](/ui_guide/details/host_details.md) and sort by throughput,
highest first, to see the traffic the host is doing right now.

## How can I associate an hostname to a certain category? {#how-can-i-associate-an-hostname-to-a-certain-category}

Let's say you want to associate traffic from and to hostname
`crazynetwork.it` to category "Download" as
you know that that particular host is a mirror for the download of ISO
images.

Open Settings › Applications and Categories and select the **Categories** tab.

![Edit Categories](./img/faq_edit_traffic_categories.png "The Categories Tab")

Then click the edit button of the category "Download" and add the hostname
`crazynetwork.it` to **Custom Rules**, one rule per line.

![Edit Category Hostnames](./img/faq_edit_traffic_categories_custom_host.png "The Edit Custom Rules Dialog")

Finally, save and from that moment on you'll have the matching traffic
correctly categorized

![Flow With a Custom Category](./img/faq_edit_traffic_categories_flow.png "The Flow Details Page of a Flow with a Custom Category")

Additional details and examples can be found at [Custom Categories](/ui_guide/admin/categories.md).

## How can I estimate the disk space required by ntopng? {#how-can-i-estimate-the-disk-space-required-by-ntopng}

See [Disk Space Requirements](/basic_concepts/disk_space.md): space needed by timeseries (RRD, InfluxDB,
ClickHouse), flows and alerts, with examples.

## Cannot see data in Grafana {#cannot-see-data-in-grafana}

When ntopng is configured to export timeseries to InfluxDB, it is possible to use
Grafana with InfluxDB as a data source to create customized dashboard. If the Grafana
visualization does not display any data, here are some steps for the troubleshooting:

- Verify that the data is actually written to the database. An easy way to do this
  is to open the interface charts page into ntopng and see if the past traffic is shown.
  A more accurate way is to run a query from command line:
  `influx -database ntopng -execute 'select * from "iface:traffic" order by time desc limit 1'`
  it will show the most recent data point written into the DB.

- Ensure that the InfluxDB database connected to Grafana is the same as the database
  configured into the ntopng timeseries settings.

- If the data is correctly written to the database, the problem may be related to
  the missing `Time Series Index` due to an InfluxDB version upgrade. The necessary
  steps to enable the TSI are described in the [InfluxDB documentation]. In short, the
  steps to perform should be:

  1. Change the `[data]` section of the config and set `index-version = "tsi1"`
  2. Convert the existing data to the TSI:
     `su -m influxdb -c "influx_inspect buildtsi -database ntopng -datadir /var/lib/influxdb/data -waldir /var/lib/influxdb/wal"`

## Permission denied errors {#permission-denied-errors}

If the ntopng log shows permission denied errors, then permissions on the ntopng data directory
may need to be set manually.

`Error 'opening '/var/lib/ntopng/1/rrd/bytes.rrd': Permission denied' while calling rrd_fetch_r(/var/lib/ntopng/1/rrd/bytes.rrd, AVERAGE): is the RRD corrupted perhaps`

Such errors usually occur in the following cases:

- ntopng was started as root with `-s` or `--dont-change-users` options and now
  it is started as a normal user
- files were copied or restored into the data directory by another user.

In order to fix this issue, the following commands should be used:

1. `sudo systemctl stop ntopng`
2. `sudo chown -R ntopng:ntopng /var/lib/ntopng`
3. `sudo find /var/lib/ntopng -type d -exec chmod 700 {} +`
4. `sudo find /var/lib/ntopng -type f -exec chmod 600 {} +`
5. `sudo systemctl restart ntopng`

[authentication method]: /authentication.md
[influxdb documentation]: https://docs.influxdata.com/influxdb/v1.7/administration/upgrading
