---
title: "Using ntopng with nEdgeLite"
description: "ntopng can be used to enforce traffic policies when used in combination with nEdgeLite."
outline: [2, 3]
lastUpdated: 2026-08-27T19:09:16+02:00
---

<a id="usingntopngwithnfw"></a>

# Using ntopng with nEdgeLite {#using-ntopng-with-nedgelite}

ntopng can be used to enforce traffic policies when used in combination with
[nEdgeLite](https://www.ntop.org/guides/nedgelite).

::: info
A ntopng Pro or Enterprise license is required.
:::

Traffic policies are automatically exported to nEdgeLite after a change to the policies configuration, or
when a new nEdgeLite instance connects to ntopng via ZMQ. In order to publish policies to an additional ZMQ channel
configure the ntopng ZMQ endpoint for IPS events. Example:

```bash
nedgelite -q 0 -z tcp://ntopng-host:5556 -p tcp://ntopng-host:5557
ntopng -i tcp://127.0.0.1:1234 --zmq-publish-events tcp://*:5557
```

Please refer to the [nEdgeLite documentation](https://www.ntop.org/guides/nedgelite/) for more
details about the nEdgeLite configuration and ntopng integration.

A different traffic policy can be configured for each pool of hosts (see [Host Pools](/ui_guide/if_stats/host_pools.md)) by opening the menu of the pool in the **Actions** column of the *Network* › *Host/Network/MAC Pools* page and selecting **Edit Traffic Policy**.

![Manage Host Pool](../img/web_gui_interfaces_manage_pool.png "The Host Pool Page")

The policies configuration includes a default policy, that can be Pass or Drop (Default Deny), and
more specific rules that can be used to configure exceptions with respect to the default policy, including:

- L7 Application Protocol Rules
- L7 Category Rules
- Host Rules to configure hostnames used in TLS and DNS protocols for instance
- Country Rules
- Continent Rules
- Risk Rules to apply policies based on the Flow Risk computed by nDPI

The policy of the *Default* pool applies to the hosts that are in no pool. The other pools do not inherit its rules, and a pool
without a policy lets all its traffic pass.

::: warning
- Country and Continent Rules need the GeoIP databases on the nEdgeLite host: start nEdgeLite with the `--geoip-city` option,
  otherwise these rules never match.
- nEdgeLite rejects the whole configuration when it has more pools than its limits: 4096 by default, only 16 in older versions.
  With more host pools (the *Default* and *Jailed Hosts* pools count too), raise them with `--max-pools` and `--max-policies`.
- VLANs are not supported by nEdgeLite: pool members are exported without them. If the same address is in more pools with
  different VLANs, only one pool gets it (the *Jailed Hosts* pool first, then the pool with the lowest id).
- `0.0.0.0/0` and `::/0` members are not exported: use the policy of the *Default* pool instead.
:::

![Edit Traffic Policies](../img/web_gui_interfaces_edit_policies.png "The Traffic Policies Page")

An *Auto Configure* functionality is also available to automatically create a recommended configuration
for the Traffic Policy by leveraging on the protocols/hosts seen by ntopng for the devices belonging to the Pool
(please note ntopng should run for at least 1 day in order to get the best results). Please note that this
configuration is a *guess* and should be manually fine tuned. This feature is particularly useful in case of
devices which are supposed to use a limited/static set of services, which is the case of *IoT devices* for
instance. In this case the *Default Policy* is set to Drop (*Default Deny*) and the *Auto Configure*
functionality adds those L7 protocols and hostnames which are actually required for the device to work
(according to the historical data). The *Host Rules* are the sites visited by the hosts of the pool in the
last day, read from the historical flows (ClickHouse).

![Auto Configure Traffic Policies](../img/web_gui_interfaces_autoconfigure_policies.png "The Auto Configure Feature")
