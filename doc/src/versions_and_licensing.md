---
title: "Available Versions & Licensing"
description: "The ntopng software comes in four versions: Community, Professional, Enterprise M, Enterprise L, and Enterprise L Bundle. Each version unlocks additional..."
outline: [2, 3]
lastUpdated: 2026-11-04T12:43:21+01:00
---

<a id="availableversions"></a>

# Available Versions & Licensing {#available-versions-licensing}

ntopng comes in these editions: Community, Professional, Enterprise M, L, XL, XXL and XXXL, plus the Enterprise L and XL Bundles. Each edition unlocks additional features with respect to the smaller one: see the [Versions Comparison Table](#versions-comparison-table).

The full list of features and differences between versions is available in the ntopng
[Product Page](https://www.ntop.org/products/traffic-analysis/ntop/).

## ntopng Community {#ntopng-community}

The Community version is free to use and open source. The full source code can be found on [Github](https://github.com/ntop/ntopng).

## ntopng Professional {#ntopng-professional}

The Professional version offers some extra features with respect to the Community, which are particularly useful for SMEs, including graphical reports, traffic profiles and LDAP / OIDC (SSO) authentication.

## ntopng Enterprise M {#ntopng-enterprise-m}

The Enterprise M version offers some extra features with respect to the Professional version, which are particularly useful for large organizations, including SNMP support, advanced alerts management. Enterprise M and every higher edition also include [nAnalyst](/nanalyst/index.md#nanalyst), the agentic AI network intelligence assistant; the number of nAnalyst tools available grows with the edition (see [nAnalyst Tools and Licensing](/nanalyst/tools_and_licensing.md#nanalysttoolslicensing)).

## ntopng Enterprise L {#ntopng-enterprise-l}

The Enterprise L version offers some extra features with respect to the Enterprise M version, including fast ClickHouse export, historical data explorer and analysis, Identity Management (the ability to correlate users to traffic).

## ntopng Enterprise L Bundle {#ntopng-enterprise-l-bundle}

The Enterprise L Bundle unlocks ntopng Enterprise L, nProbe Pro (Flow Collection), and n2disk 1 Gbit (Continuous Recording).

::: warning
ntopng and nProbe must be on the same machine to have them unlocked with the ntopng Enterprise L Bundle license. The bundle license must be placed under `/etc/ntopng/ntopng.license`.
:::

## ntopng Enterprise XL/XXL/XXXL {#ntopng-enterprise-xl-xxl-xxxl}

The Enterprise XL/XXL/XXXL version offer additional features and releases some limitations in terms of number of hosts, SNMP devices and flow collectors number. See the [Versions Comparison Table](#versions-comparison-table) for the differences.

## Licensing {#licensing}

The Community edition does not need any license. Professional and Enterprise
versions require a license. ntopng automatically switches to one of these four versions,
depending on the presence of a license.

License is per-server and is released according to the EULA (End User
License Agreement). Each license is perpetual (i.e. it does not
expire) and it allows to install updates for one year since
purchase/license issue. This means that a license generated on
1/1/2021 will be able to activate new versions of the software until
12/31/2021. If you want to install new versions of the software release
after that date, you need to renew the maintenance or avoid further
updating the software. For source-based ntopng you can refer to the
GPL-v3 License.

ntopng licenses are generated using the orderId and email you provided
when the license has been purchased on <https://shop.ntop.org/>.

Once the license has been generated, it can be applied to ntopng
simply by visiting page "Settings"->"License" of the web GUI and
pasting the license key in the license form.

Alternatively, the license key can be placed in a one-line file
`ntopng.license`:

- On Linux, the file must be placed in `/etc/ntopng.license`
- On Windows, the file must be placed in `Program Files/ntopng/ntopng.license`

::: info
An ntopng restart is recommended once the license has been applied
to make sure all the new functionalities will be unlocked.
:::


<a id="purchasingalicense"></a>

## Purchasing a License {#purchasing-a-license}

The first step is to purchase a license. Licenses can be purchased online at <https://shop.ntop.org>. For bulk purchases, reseller discounts, or any other special requirement related to the purchase of licenses you can [contact ntop](https://www.ntop.org/support/need-help/contacts/) directly.
Once the purchase has been completed successfully, you will receive an `Order Id`.

![The Order Id](img/adding_a_license_the_order_id.png "The Order Id")

The `Order Id` is a numeric identifier associated to the purchase. Along with the `Order Id` you'll also find the `email` indicated during the purchase procedure. Both `Order Id` and the `email` are necessary to generate the license key.

## Generating the License Key {#generating-the-license-key}

License keys are generated at <https://shop.ntop.org/mkntopng/>. To generate the license key, you need:

- The `Order Id` received after the purchase and the `email` indicated during the purchase procedure (see [Purchasing a License](/versions_and_licensing.md#purchasingalicense)).
- The `System Id`, that is, an identifier associated to the host running ntopng
- The ntopng `version`, that is, a string representing the version of the installed ntopng (e.g., `5.1.210819`).

::: info
The `System Id` and the `version` can only be obtained after ntopng has been installed successfully. If you have not yet installed it, follow the installation procedure indicated at <https://packages.ntop.org/> before moving forward with the license key generation.
:::

The `System Id` and the `version` can be always obtained from the ntopng UI, page `"Help -> About"`

!['`System Id` and `version` from the UI'](img/adding_a_license_ui_systemid_version.png "System Id and version from the UI")

On Linux, FreeBSD and other unix-based systems, the `System Id` and the `version` can also be obtained from the command line simply with an `ntopng --version`

```bash
$ ntopng --version
Version: 5.1.210819 [Enterprise/Professional build]
GIT rev: dev:065742705143bd1af06cf99fb2f35505ee349bb3:20210819
Pro rev: r4187
Built on:   Ubuntu 16.04.7 LTS
System Id:  LA2D7D2FB9206AAF2--UA2D7D2FBDDCCD490--OL
Platform:   x86_64
Edition: Enterprise L (Bundle)
License Type:  Time-Limited [Empty license file]
Validity:   Until Thu Aug 19 18:23:03 2021
```

On Windows, `System Id` and the `version` can be printed from the command interpreter with a `ntopng.exe /c --version` inside the ntopng installation directory `C:\Program Files\ntopng`.

## Generating The Key {#generating-the-key}

To generate the license visit <https://shop.ntop.org/mkntopng/> and fill the form using all the information indicated above.

::: warning
You must also pick the right version from the dropdown `ntopng Edition:`. Make sure this version matches with the version you've purchased or the license generation will fail.
:::

## Installing The Key {#installing-the-key}

Upon successful generation, the license key will be printed in the browser. At this point you have two options:

You can copy the license key in a plain text file `/etc/ntopng.license`, e.g.,

```bash
# echo "XJQ6U04QIW2ixxzNMfGnWibAySvd8Rd3K4qxymrZNT3DoR0m1K6Ybx1nnG1Y1n+7O4znPE4Zroy+A5EZZfu/i0UzrOhly/HNUgNju+RTP6d/zAvMTs04ZtIG9/BjalrrOfHzw0bU3uTm0z1F+S5N6IFUP6cXzoWP+yrpGmPjzmQHGa5kSw5IJw6YjmPvAgGLHsKn+u2KoA6xP7c4eZ7YGJ/S6MTmYtLFOBse4qoaViSC30RBu54QVG4Zafz4qwhMEnT+hijwbkWJfjZBRzl3eLE05HclnkRWibuYJqKG6c9NRExF0u6a3+P/+ouB7PcczDf8G4O22MWgr2cTNjsmRA==" > /etc/ntopng.license
```

Alternatively on selected platforms (e.g. Windows), you can paste the license key straight into the ntopng UI, page `"Settings -> License"`

![Installing the ntopng License Key](img/adding_a_license_ui_install.png "Installing the ntopng License Key")

This said it is recommended to place the license key in the plain text file.

::: info
A restart of ntopng is required after license installation to make sure all the licensed features will be properly unlocked.
:::

## Example {#example}

Let's say that we've purchased an ntopng Enterprise L license for:

```bash
$ ntopng --version
Version: 5.1.210819 [Enterprise/Professional build]
[...]
System Id:  LA2D7D2FB9206AAF2--UA2D7D2FBDDCCD490--OL
```

The `Order Id` received after the purchase is 1621231231 and the email indicated during the purchase procedure is <mailto:info@ntop.org>.

The form at <https://shop.ntop.org/mkntopng/> will be filled as follow

![License Generation Example](img/adding_a_license_example.png "License Generation Example")

Upon successful generation, the license key will be printed in the browser:

![The Obtained License Key](img/adding_a_license_browser_generated_license.png "The Obtained License Key")

At this point the license can be installed as described above or simply by following the instructions indicated in the resulting page.


<a id="licensemanager"></a>

## Using the License Manager {#using-the-license-manager}

In addition to the standard licenses described above, ntopng can use the license manager (LM). Please refer to <https://www.ntop.org/guides/nprobe/introduction.html#using-the-license-manager> for details about the LM.

In order to use the LM simply do `ntopng --license-mgr <licensemgr>.conf <other ntopng options>`.

Below you can find an example of license manager configuration file for ntopng:

```bash
LICENSE_MANAGER=127.0.0.1:9999

#
# Unique instance name
#
INSTANCE_NAME=dummy ntopng instance

#
# User authentication token
#
AUTH_TOKEN=fjfgsfgsj

#
# nprobe ntopng
#
PRODUCT_FAMILY=ntopng

#
# pro enterprise_s enterprise_m enterprise_l
#
PRODUCT_EDITION=enterprise_m
```

where

- LICENSE_MANAGER is the IP and port of the host where the LM is running.
- INSTANCE_NAME is a string used to indetity this specific instance
- AUTH_TOKEN is a token that the LM can use to prevent issuing valid licenses for unknown AUTH_TOKEN. Its value must be configured in the LM.
- PRODUCT_FAMILY and PRODUCT_EDITION define what license the ntop application will as the LM when contacting it.

## Licenses on a Container {#licenses-on-a-container}

An article that explain everything in details on how to deploy a license inside a container can be found here:
[Deploying Licenses inside Conteainers](https://www.ntop.org/faq/my-license-does-not-work-inside-a-container-what-can-i-do/)

## Versions Comparison Table {#versions-comparison-table}

Each edition includes everything of the editions to its left. The tables list the main differences; the
**License** row at the top of each [User Interface](/ui_guide/index.md) page and the
[Checks by License](/checks_guide/index.md#checks-by-license) table give the details.

### What Each Edition Adds {#what-each-edition-adds}

| Edition | Main additions |
|---|---|
| **Community** | Live traffic analysis with deep packet inspection (applications, hosts, flows, countries, ASes, VLANs), timeseries, geo map, network discovery, active monitoring and active scan, behavioural checks and alerts, notifications by email, Slack, Telegram, Discord, Mattermost, webhook, syslog and shell script, NetFlow/IPFIX/sFlow collection with nProbe, host pools, IEC 60870-5-104 analysis. |
| **Pro** | LDAP and OpenID Connect (SSO) login, traffic profiles, host pool traffic policies, view interfaces (several interfaces in one), custom applications, more checks, Fail2Ban and WeChat notifications. |
| **Enterprise M** | Flows stored in ClickHouse with Historical Flows explorer, Traffic Report, SNMP monitoring, Assets Inventory, Sites, Traffic Rules, Behavioural Check Exclusions, Device/MAC Address Tracking, Hosts Map, sFlow/NetFlow device statistics, Kafka export, Elasticsearch and TheHive notifications, [nAnalyst](/nanalyst/index.md) (with its license). |
| **Enterprise L** | All the behavioural checks, Service and Periodicity Maps, Alerts Graph, Access Control List, Infrastructure (monitor other ntopng), Identity Management, OT analysis (ModbusTCP, S7Comm, PROFINET), nTap, SNMP rules and usage, Assets Journal, Wazuh integration, daily automatic reports, Active Scan reports, MS Teams and PagerDuty notifications. |
| **Enterprise XL** | Flow deduplication, ClickHouse Explorer, report template editor, aggregated historical flows, syslog log ingestion, CEF syslog for SIEM, AI Dashboards. |
| **Enterprise XXL** | [Issues](/ui_guide/alerts/issues.md) (alerts grouped into problems to triage), Traffic Model. |
| **Enterprise XXXL** | The highest limits (see below). |

### Limits {#limits}

| Limit | Community | Pro | M | L | XL | XXL | XXXL |
|---|---|---|---|---|---|---|---|
| Active local hosts (suggested) | 256 | 256 | 1K | 4K | 32K | 128K | 256K |
| Active flows (suggested) | 128K | 1M | 4M | 8M | 16M | 32M | 64M |
| Monitored interfaces (`-i`) | 8 | 8 | 16 | 32 | 64 | 64 | 64 |
| Host pools | 3 | 3 | 4096 | 4096 | 4096 | 4096 | 4096 |
| Members per host pool | 8 | 8 | No limit \* | No limit \* | No limit \* | No limit \* | No limit \* |
| Traffic profiles | - | 16 | 128 | 128 | 128 | 128 | 128 |
| SNMP devices | - | - | 16 | 32 | 128 | 512 | 1024 |
| Flow exporters (e.g. NetFlow routers) | - | 4 | 16 | 128 | 256 | 512 | 1024 |
| Flow exporter interfaces | - | 128 | 256 | 512 | 2K | 8K | 16K |

\* As many as the system resources allow.

### Bundles {#bundles}

The **Enterprise L Bundle** adds nProbe Pro (flow collection) and n2disk 1 Gbit (continuous recording); the
**Enterprise XL Bundle** adds nProbe Enterprise S and n2disk 1 Gbit (continuous and smart recording). See the
[FAQ](https://www.ntop.org/faq/what-is-included-in-ntopng-enterprise-l-xl-bundle/).

Some features are not available on every platform: traffic policies, quotas and ClickHouse export are not
available on Windows; LDAP login, flow export and the bundled recording are not available on FreeBSD,
OPNsense and pfSense.
