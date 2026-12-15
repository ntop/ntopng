---
title: "About: ntopng Version, Edition and Component Versions"
description: "See the ntopng version, edition, platform, startup line and the versions of nDPI, Redis and other components, to check your network monitoring setup."
outline: [2, 3]
---

# About {#about}

The About page shows which ntopng you are running: version, edition, system details and the
versions of the components it uses. It answers "what exactly is installed, and what do I send to
support?".

| | |
|---|---|
| **Menu** | Help › About |
| **URL** | `/lua/about.lua` |
| **Available since** | All versions |
| **License** | Community |
| **Requirements** | None |

![About](../../img/ui_guide/ui-about.png "About page (system ID, startup line and commit hash blurred)")

## What You See {#what-you-see}

The page has no tabs and nothing to configure. It is read-only.

### Banner {#banner}

| Item | Meaning |
|---|---|
| Product name | e.g. ntopng. |
| Edition badge | The edition or license level (e.g. **Enterprise XXXL**). Not shown on the Community edition. |
| Version | Version number, build revision and operating system. |
| Commit link | Short code of the source commit this build comes from. Click it to open the commit on GitHub. |
| Copyright | Copyright notice. |

### System Information {#system-information}

| Row | Meaning |
|---|---|
| **System Id** | Unique ID of this installation. The license is issued for this ID, so send it when you ask for or renew a license. Only shown on Pro and Enterprise editions. |
| **Platform** | Operating system, CPU architecture and 32/64 bit. A **jemalloc** badge appears when the memory allocator jemalloc is in use. |
| **Hardware Model** | Device model. Only shown when ntopng can detect it (e.g. on appliances). |
| **Startup Line** | The command line options ntopng was started with. |
| **Local Timezone** | Time zone ntopng uses for dates. |
| **Hosts Hash Size** | Maximum number of hosts kept in memory per interface. |
| **Flows Hash Size** | Maximum number of flows (connections) kept in memory per interface. |

### Component Versions {#component-versions}

Versions of the libraries and services ntopng is built on: nDPI (deep packet inspection engine),
Redis, cURL, Mongoose (web server), Lua, RRDtool, ØMQ, GeoLite (with the MaxMind and DB-IP
attribution), nIndex (when present), Bootstrap, Font Awesome and d3.js. The name of each component links to its
web site. The nDPI version links to its source commit. **InfluxDB** is listed, with its version
read from the server, only when InfluxDB is the timeseries driver.

## What You Can Do With It {#what-you-can-do}
- Check the version before an upgrade or when you open a support request: copy the version, the
  commit and the platform from this page.
- Find the System Id needed to request a license.
- Check which options ntopng was started with (**Startup Line**).

## Actions {#actions}

### Copy System ID {#copy-system-id}
The copy button next to **System Id** puts the ID in the clipboard. Nothing is changed.

### License Settings {#license-settings}
The gear button next to **System Id** opens the License page, where the license is viewed and
managed. It is a normal link: nothing is applied from the About page.

## Related Pages {#related-pages}
- [About (older guide)](/ui_guide/about/about.md): previous description of this page.
