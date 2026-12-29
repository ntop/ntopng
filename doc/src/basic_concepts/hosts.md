---
title: "Hosts"
description: "Broadly speaking, ntopng considers an host any IPv4 or IPv6 address for which it has seen some traffic in at least one of the interfaces monitored. Hosts..."
outline: [2, 3]
lastUpdated: 2025-02-14T18:12:37+01:00
---

<a id="hosts"></a>

# Hosts {#hosts}

Broadly speaking, ntopng considers an host any IPv4 or IPv6 address for which it has seen some traffic in at least one of the interfaces monitored. Hosts are continuously monitored by ntopng to account for total traffic volume, layer-7 application protocols, and contacted peers, just to name a few.

To give an example, let's consider ntopng is monitoring interface `eth1` with IP address `192.168.2.1` of a desktop that is trying to PING host `192.168.2.2`. ntopng will see the following packets:

- ICMP echo requests exiting `eth1` with source IP `192.168.2.1` and destination IP `192.168.2.2`
- ICMP echo replies entering `eth1` with source IP `192.168.2.2` and destination IP `192.168.2.1`

As two different IP addresses are seen, ntopng will create, update and make available through the Web GUI two hosts, namely, `192.168.2.1` and `192.168.2.2`. The whole section of this guide thoroughly discuss all the information that is available for any host.

## Local Networks {#local-networks}

However, not all hosts are handled equally by ntopng. ntopng can be told to treat some hosts with special care. ntopng refers to those hosts as `local hosts`. But why we should tell ntopng to handle some hosts differently from all the others? Basically, to save resources. Indeed, extra work is done by ntopng to collect, extract, and store additional information for local hosts, including visited websites, DNS requests, and historical timeseries of layer-7 application protocols. Therefore, we should avoid letting ntopng do extra work for hosts we do not care with the aim of saving CPU cycles and disk space.

Typically, local hosts coincide with the hosts in the Local Area Network (LAN). A network administrator cares most about the hosts he/she is managing, rather than those in the rest of the world. For this reason, a network administrator that is managing a network `10.0.0.0/8` would start ntopng as

```bash
ntopng --local-networks 10.0.0.0/8 <plus other options>
```

Optionally you can name the local networks in the following way, in order to remember the place those Hosts belongs to.

```bash
ntopng --local-networks 10.0.0.0/8=Office,192.168.2.0/24=Home <plus other options>
```

As the networks list can be quite long, it is a good idea to write a configuration file containing the networks as in the following example:

```bash
ntopng --local-networks /etc/ntopng/localnetworks.txt
```

Then make sure that the configuration file /etc/ntopng/localnetworks.txt is readable by ntopng and put one network per line. Example:

```bash
10.0.0.0/8=Office
192.168.2.0/24=Home
```

### Expected VLAN of Local Networks {#local-networks-vlans}

When the same traffic is captured more than once on different VLANs (e.g. a SPAN port mirroring several VLANs a packet crosses), ntopng can be told on which VLAN the packets of each network are expected with the `--local-networks-vlans` (`-M`) option. A packet whose source IP belongs to a configured network, and whose VLAN is not the expected one, is discarded without updating any statistics: the destination IP is not checked. Sources not belonging to any listed network are considered remote: they are checked only when the `0.0.0.0/0` (IPv4) or `::/0` (IPv6) network is configured, with VLAN 0 meaning untagged traffic. The local networks of `--local-networks` are not taken into account.

```bash
ntopng --local-networks 10.0.0.0/8,192.168.2.0/24 --local-networks-vlans 10.0.0.0/8=5,192.168.2.0/24=27,0.0.0.0/0=0 <plus other options>
```

Like `--local-networks`, the option also accepts the path of a file with one or more `<network>=<VLAN id>` entries per line. Notes:

- Only the source IP of each packet is checked, against the most specific listed network.
- With QinQ (stacked VLAN tags) the inner VLAN is checked. Untagged packets have VLAN 0.
- The VLAN is only used to discard the duplicated packets: the option implies `--ignore-vlans`, so the accepted packets are accounted without VLAN (hosts and flows are not split by VLAN).
- The check applies to captured packets only (not to flows collected from nProbe).
- The number of discarded packets is reported as `vlan_mismatch_discards` by the interface data REST API (`/lua/rest/v2/get/interface/data.lua`) and in the interface overview page. On a view interface it is the sum of the viewed interfaces.
- The discarded packets can be analysed on an additional interface, with their VLAN, selecting the `VLAN Mismatch` [disaggregation](/advanced_features/interfaces/dynamic_interfaces_disaggregation.md#dynamic-disaggregation) of the packet interface.

All hosts that are non-local are defined as `remote hosts`.
Below a table showing which pages and the relative statistics, `remote hosts` don't have in comparison with `local hosts`.

::: info
`remote hosts` have no Timeseries. If Timeseries for `remote hosts` are needed, use the `--local-networks` option to define them as `local hosts`
:::

|                                                      | Local Hosts | Remote Hosts |
| ---------------------------------------------------- | ----------- | ------------ |
| Overview Page                                        | x           | x            |
| Traffic Page                                         | x           | x            |
| Packets Page                                         | x           | x            |
| DSCP Page                                            | x           | x            |
| Ports Page                                           | x           | x            |
| Peers Page                                           | x           | x            |
| ICMP Page                                            | x           | x            |
| Application Page                                     | x           | x            |
| DNS Page                                             | x           | x            |
| TLS Page                                             | x           | x            |
| SSH Page                                             | x           | x            |
| Flows Page                                           | x           | x            |
| GeoMap Page                                          | x           | x            |
| Alerts Page                                          | x           | x            |
| Http Page                                            | x           |              |
| Sites Page                                           | x           |              |
| Timeseries Page                                      | x           |              |
| Configuration Page                                   | x           | x            |
| Historical Flow Explorer (Enterprise M license or above) | x           | x            |
| Quotas Page (Enterprise M license or above)              | x           | x            |
| SNMP Page (Enterprise M license or above)                | x           | x            |
| Periodicity Map (Enterprise M license or above)          | x           | x            |
| Service Map (Enterprise M license or above)              | x           |              |
| Traffic Report (Enterprise M license or above)       | x           |              |
