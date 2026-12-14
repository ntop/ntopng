---
title: "BGP Looking Glass: BGP Routes, AS Path and RPKI of Any IP Address"
description: "Look up the BGP routes of an IP address from your BGP feed: prefix, peers, AS path, next hop, communities and RPKI validity, for ISP and IXP network monitoring."
outline: [2, 3]
---

# BGP Looking Glass {#bgp-looking-glass}

Shows how your network reaches an IP address according to BGP (the routing protocol of the
Internet): which prefixes (blocks of addresses) cover it, through which peers (BGP neighbors) and
Autonomous Systems (AS, the networks that make up the Internet). It is a tool for ISPs, IXPs and
large networks running ntopng in ASN mode.

| | |
|---|---|
| **Menu** | Flows › BGP Looking Glass (in ASN mode: Views › BGP Looking Glass) |
| **URL** | `/lua/bgp_looking_glass.lua` |
| **Available since** | ntopng 7.0 |
| **License** | Pro and up |
| **Requirements** | ASN mode enabled, and a BGP server set in **Settings › Preferences** (**Server Address** and port of the BGP server section) |

::: info
Without a BGP server the page shows **Feature Not Available** (see the picture below) and the
menu entry is greyed out with the hint **Configure a BGP server to access this**. It is also not
available in the Lightview mode. Enable ASN mode and fill in the BGP server address and port in
the Preferences to use it.
:::

![BGP Looking Glass without a BGP server](../../img/ui_guide/ui-bgp_looking_glass.png "BGP Looking Glass when no BGP server is configured")

The test instance used for these pictures has no BGP server, so the sections below are written
from the page itself.

## What You See {#what-you-see}

At the top, the **Search IP** box with the search button. Under it, the table with one row per
prefix and peer. Until you search, the table says that there are no BGP routes to show and asks
for an IP address.

After a search, next to the box you also see:

- the **prefix** found for the address, in a grey tag with a network icon;
- the **RPKI** badge (see below).

| Column | Meaning |
|---|---|
| **Best** | A trophy on the route BGP chose as the best path. It is the first column, so it stays visible when the table is too wide for the screen. |
| **Prefix** | The block of addresses announced in BGP that contains the IP. |
| **BGP Peer Id** | The BGP neighbor that announced the route, with its name and site when known. The icon after it opens the host details. |
| **BGP Peer ASN** | The AS of the peer, with its name. The icon after it opens the hosts of that AS. |
| **Origin** | How the route was learned (e.g. IGP, EGP, incomplete). |
| **AS Path** | The ASes the traffic goes through, in order, one per line with its name. The icon after each AS opens the hosts of that AS. |
| **Next Hop** | The router the traffic is sent to, with its name when an SNMP device has this IP (as in the flows). |
| **Local Pref.** | BGP preference value used to choose a route (100 when the route does not carry one). |
| **MED** | Multi Exit Discriminator: the preference the neighbor AS suggests between several entry points. |
| **Communities** | BGP tags attached to the route, one per line. |

All columns can be sorted by clicking the header. The table has a search box to filter the rows
already shown.

### RPKI badge {#rpki-badge}

The page asks the public RIPE validator whether the origin AS is allowed to announce the prefix.
The badge reads **RPKI: Valid** (green), **RPKI: Invalid** (red) or another state (grey, e.g.
not found). Click it to open the check on **RIPE Routinator** in a new tab. If the validator
cannot be reached (e.g. no Internet access from your browser), the badge is not shown.

## What You Can Do With It {#what-you-can-do}

- **Debug routing**: check which peer and AS path the traffic to a customer or a service takes,
  e.g. after a provider changed its announcements.
- **Detect hijacks**: an RPKI **Invalid** route means the prefix may be announced by an AS that
  does not own it.
- **Compare paths**: sort by **AS Path** or **Local Pref.** to see why one route is the best.
- **Jump to the details**: from a peer or AS, open the host or AS page.

## Actions {#actions}

### Search IP {#search-ip}

Type an IPv4 or IPv6 address (e.g. `8.8.8.8`) and press Enter or click the search button. The
table is reloaded with the routes of that address and the address is kept in the page link, so
you can bookmark or share the search. An address that is not valid turns the box red with the
message **Enter a valid IPv4 or IPv6 address** and nothing is searched.

The page has no other buttons and no row menus: it only reads data from the BGP server and
changes nothing.

## Related Pages {#related-pages}

- [Autonomous Systems](/ui_guide/if_stats/autonomous_systems.md): traffic by AS.
- [ASN mode](/asmode/index.md): how to run ntopng for ISPs and IXPs.
