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

Traffic policies are automatically exported to nProbe after a change to the policies configuration, or
when a new nProbe instance connects to ntopng via ZMQ. In order to publish policies to an additional ZMQ channel
configure the ntopng ZMQ endpoint for IPS events. Example:

```bash
nedgelite -q 0 -z tcp://ntopng-host:5556 -p tcp://ntopng-host:5557
ntopng -i tcp://127.0.0.1:1234 --zmq-publish-events tcp://*:5557
```

::: info
Policies are encrypted by default, as the collected flows are: ntopng uses a public builtin key until
`--zmq-encryption` is set. Use `--zmq-disable-encryption` only for old subscribers that need cleartext messages.
:::

Please refer to the [nEdgeLite documentation](https://www.ntop.org/guides/nedgelite/) for more
details about the nEdgeLite configuration and ntopng integration.

## Authorizing the nEdgeLite Instances {#authorizing-the-nedgelite-instances}

By default ntopng accepts any client that knows its public key. To accept only the known nEdgeLite
instances, list their public keys in a file:

1. Start nEdgeLite: at the first start it creates its own key, and it always logs the public part
   (`ZMQ client public key: ...`).
2. Add the key to a file on the ntopng host, one client per line, followed by a name without spaces:

   ```
   # <public key> <name>
   2b452f6939504d6441745b57705a702d67772575515647664b345e232d2478526c3a3d757b3c3738 nedgelite-office
   ```

3. Start ntopng with the file, and with its own encryption key:

   ```bash
   ntopng -i tcp://*:5556c --zmq-publish-events tcp://*:5557 --zmq-encryption --zmq-authorized-keys /etc/ntopng/zmq-clients.keys
   ```

   Then set the ntopng public key on nEdgeLite with `--zmq-encryption-key`.

Keys added to the file are accepted without restarting ntopng: a rejected nEdgeLite keeps on trying, and
meanwhile it enforces its local policy. A removed key is refused from the next connection: restart ntopng
to close the active ones. The keys of the rejected clients are reported in the ntopng log.

::: warning
The check applies to all the ZMQ clients of ntopng. nProbe changes its key at every start, so it cannot be
authorized: do not use `--zmq-authorized-keys` on an ntopng that also collects flows from nProbe.
:::

::: warning
Without `--zmq-encryption` ntopng uses a builtin key that is public: anybody could impersonate ntopng and push
policies to nEdgeLite.
:::

## Traffic Policies {#traffic-policies}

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
