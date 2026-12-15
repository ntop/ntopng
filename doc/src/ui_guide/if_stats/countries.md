---
title: "Countries: Network Traffic by Country (GeoIP)"
description: "Traffic, hosts and risk score of the hosts on your network grouped by country (GeoIP): network traffic analysis to spot traffic to unexpected countries."
outline: [2, 3]
---

# Countries {#countries}

The hosts active on the interface grouped by country, using the geolocation (GeoIP) database.
It answers "which countries does my network talk to, and how much?".

| | |
|---|---|
| **Menu** | Network › Countries |
| **URL** | `/lua/country_stats.lua` |
| **Available since** | All versions |
| **License** | Community |
| **Requirements** | GeoIP databases installed (see [Geolocation](/basic_concepts/geolocation.md)); not available on a view of several interfaces |

::: info
The country timeseries (charts over time) need the country timeseries enabled in
Settings › Preferences › Timeseries. Without them the **Country timeseries** action is disabled.
:::

![Countries](../../img/ui_guide/ui-countries.png "Countries")

## What You See {#what-you-see}

One row per country that has active hosts. The table is sorted by **Traffic**, highest first.

| Column | Meaning |
|---|---|
| **Actions** | Buttons to open the hosts or the charts of the country. |
| **Name** | Flag and two-letter country code (e.g. IT). |
| **Hosts** | Active hosts located in that country. |
| **Seen Since** | How long ago traffic of this country was first seen. |
| **Score** | Total risk score (risk level ntopng gives to hosts) of its hosts. |
| **Traffic Breakdown** | Bar with the share of data sent and received. |
| **Throughput** | Traffic speed right now. |
| **Traffic** | Total bytes exchanged. |

Click a column title to sort by it.

## What You Can Do With It {#what-you-can-do}

- **Spot unexpected destinations**: e.g. a server that suddenly talks to a country you have no business with.
- **Find risky countries**: sort by **Score**.
- **Find the biggest talkers**: sort by **Traffic** or **Throughput**.
- **Look at one country**: type its code in **Search** (e.g. `IT`).

![Search](../../img/ui_guide/ui-countries-search.png "Searching for a country")

## Table Tools {#table-tools}

Above the table, from left to right:

- **Rows per page** menu: how many countries to show per page.
- **Reset Columns Size**: restores the default column widths.
- **Refresh**: reloads the data now.
- **Visible Columns** (eye): choose which columns to show.
- **Search**: filters the countries by text.

![Visible Columns](../../img/ui_guide/ui-countries-visible-columns.png "Visible Columns menu")

## Actions {#actions}

Each row has a button and a small arrow menu in the **Actions** column.

![Row actions](../../img/ui_guide/ui-countries-actions-menu.png "Row Actions menu")

### Hosts in this country {#country-hosts}

The main button (laptop icon) opens the [Hosts](/ui_guide/if_stats/hosts.md) page filtered by that
country. It acts at once, no dialog.

### Country timeseries {#country-timeseries}

In the arrow menu. Opens the historical charts of the country (traffic over time), see [Country Details](/ui_guide/details/country_details.md). It is disabled,
with an explanation, when the country timeseries are off in the preferences.

There are no add, edit or delete actions: the list is built automatically from the traffic.

## Related Pages {#related-pages}

- [Country Details](/ui_guide/details/country_details.md): the charts of one country.
- [Hosts](/ui_guide/if_stats/hosts.md): the hosts of a country.
- [Geo Map](/ui_guide/if_stats/geo_map.md): the same hosts on a map.
- [Geolocation](/basic_concepts/geolocation.md): how to install the GeoIP databases.
