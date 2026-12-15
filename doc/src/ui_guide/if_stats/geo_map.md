---
title: "Geo Map: Where Your Network Hosts Are on a World Map (GeoIP)"
description: "World map of the hosts active on an interface from the GeoIP database: all, alerted, local or remote hosts, for network monitoring and threat detection."
outline: [2, 3]
---

# Geo Map {#geo-map}

The hosts active on the interface placed on a world map, from their geographic location
(GeoIP). It answers "where in the world are the hosts my network talks to?".

| | |
|---|---|
| **Menu** | Network › Geo Map |
| **URL** | `/lua/hosts_geomap.lua` |
| **Available since** | All versions |
| **License** | Community |
| **Requirements** | GeoIP databases installed (see [Geolocation](/basic_concepts/geolocation.md)); not shown on the loopback interface, the System interface or a view of several interfaces |

![Geo Map](../../img/ui_guide/ui-geo_map.png "Hosts Geo Map")

## What You See {#what-you-see}

- **Host selector**: four buttons above the map choose which hosts to show (see below).
- **Map**: one dot per host location. At most 512 hosts are shown: those with the most traffic,
  or the highest score for **Alerted Hosts**. Hosts with private addresses and hosts without a
  known location are not shown. Country names are written on the map.
- **Zoom buttons** (top right of the map): the magnifier with **+** zooms in, the one with **-**
  zooms out. You can also zoom with the mouse wheel and move the map by dragging it. The zoom
  level is remembered by the browser.
- **Host details**: click a dot to open a small box with the host address (a link to the host
  page), name, country with its flag (a link to the hosts of that country), city, number of
  alerts, and score as client and as server (score is the risk level ntopng gives to a host). Close it with the **x**.
- A warning at the top reminds you that the location comes from the GeoIP database and can be approximate.

## What You Can Do With It {#what-you-can-do}

- **See where alerts come from**: choose **Alerted Hosts**, e.g. to spot attackers from one region.
- **Check your remote offices**: choose **Local Hosts** when your networks have a known location.
- **Spot unexpected destinations**: a remote host in a country you do not work with deserves a look.
- **Open a host**: click its dot, then its address.

## Host Selector {#actions}

The selector only changes what the map shows. Nothing is saved on the server.

### Active Hosts {#active-hosts}

All the hosts currently active on the interface (the default view, shown at the top of the page).

### Alerted Hosts {#alerted-hosts}

Only hosts with alerts, the ones with the highest score first.

![Alerted Hosts](../../img/ui_guide/ui-geo_map-alerted.png "Alerted Hosts")

### Local Hosts {#local-hosts}

Only the hosts of your own networks (local hosts).

![Local Hosts](../../img/ui_guide/ui-geo_map-local.png "Local Hosts")

### Remote Hosts {#remote-hosts}

Only the hosts outside your networks (remote hosts).

![Remote Hosts](../../img/ui_guide/ui-geo_map-remote.png "Remote Hosts")

The choice is kept in the page address, so you can bookmark or share a view.

### Zoom {#zoom}

![Zoomed map](../../img/ui_guide/ui-geo_map-zoomed.png "Map zoomed in with the zoom buttons")

## Related Pages {#related-pages}

- [Countries](/ui_guide/if_stats/countries.md): the same data as a table by country.
- [Hosts](/ui_guide/if_stats/hosts.md): the hosts as a table.
- [Live Flows › Geo Map View](/ui_guide/flows/active_flows.md#tab-geomap): the flows on a map.
