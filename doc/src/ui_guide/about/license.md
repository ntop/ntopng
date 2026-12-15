---
title: "License: ntopng License Status, SystemId, Maintenance and Limits"
description: "Check the ntopng license status, SystemId, maintenance expiry and usage against the license limits (hosts, flows, flow exporters) of your network monitoring deployment."
outline: [2, 3]
---

# License {#license}

The page that shows whether this ntopng instance has a valid license, the SystemId (the unique id of this installation, needed to generate a license) and how much of the licensed capacity (hosts, flows, flow exporters...) is in use.

| | |
|---|---|
| **Menu** | Help › License |
| **URL** | `/lua/license.lua` |
| **Available since** | ntopng 5.0 |
| **License** | Community (all editions) |
| **Requirements** | Administrator user; hidden in OEM builds and when the Help menu is disabled |

![License](../../img/ui_guide/ui-license.png "License, License tab")

## What You See {#what-you-see}

The page has two tabs, **License** and **License Limits**. The **License** tab is missing when the Pro features are forced off (only **License Limits** is shown). The URL keeps the tab, so you can bookmark either one.

If ntopng cannot work out the SystemId, a yellow notice says so. If the SystemId changed since the license was issued (e.g. the server was moved or reinstalled), a notice links to the instructions to transfer the license to the new SystemId.

## License Tab {#tab-license}

The **License** card has one row per item. Rows without data are not shown.

Status
: **Valid License** (green) or **Not Valid** (red). Shown when ntopng has a license type.

SystemId
: The id of this installation, a link to the ntop license generator. Click it to generate a license, or use the copy button next to it to copy the id. Below it ntopng links to the ntop shop and to the page for no-profit, research and education users.

License
: The license key text. Administrators see it in a read-only box when the license is read from a file. When no license is installed, ntopng tells you where to save the generated license (`/etc/ntopng.license`, or `/usr/local/etc` on BSD) and to restart ntopng.

Maintenance
: Expiry date of the maintenance (updates and support) and the days left, or "Maintenance expired (no days left)". With a Pro license the **Handle Licenses** button opens the [Handle Licenses](/ui_guide/about/about.md) page to check and renew licenses.

License Agreement
: Link to the EULA (end user license agreement).

The **NOTES** box links to the ntop FAQ about licenses and renewals, and (Pro) reminds you of the **Handle Licenses** button.

## License Limits Tab {#tab-limits}

![License Limits](../../img/ui_guide/ui-license-limits.png "License Limits tab")

One row per limit of the license, with the current value, the licensed maximum and a usage bar. A limit of 0 is shown as **no limit** and has no bar.

| Limit | Meaning |
|---|---|
| Flow Exporters Interfaces | Interfaces of the devices sending flows (NetFlow/IPFIX/sFlow) |
| Flow Exporters | Devices sending flows |
| Active Flows | Flows (connections) currently active |
| Host Pools | Host pools defined |
| Active Hosts (All) | Hosts currently active, local and remote |
| Active Local Hosts | Active hosts of your local networks |
| Host Pools Members (Default Pool Excluded) | Hosts assigned to a pool other than the default one |
| Profiles | Traffic profiles defined |

The bar is green below 80%, orange from 80% and red at 100%. A usage below 0.01% is shown as `<0.01%`. Watch the orange and red bars, and upgrade the license before a limit is reached.

## Actions {#actions}

### Refresh {#refresh}

The refresh icon at the top right of the **License Limits** card reloads the current values. It changes nothing.

### Copy SystemId {#copy-systemid}

The copy icon next to the SystemId copies it to the clipboard, to paste it in the license request.

### Handle Licenses {#handle-licenses}

Pro license only. The button next to Maintenance opens the Handle Licenses page, where you retrieve and renew licenses. See [Help](/ui_guide/about/about.md).

### Save License {#save-license}

::: info
This form is shown only to administrators on Windows, when the license is stored by ntopng itself or no license is installed. On other systems the license is read from the license file and the key is read-only.
:::

In the **License** row a text box (**Specify here your ntopng license**) takes the license key you generated from the SystemId link. Paste it and press **Save License**: ntopng stores it and reloads the page, showing **Saved** or an error message under the button.

## Related Pages {#related-pages}
- [Help](/ui_guide/about/about.md): other Help pages and the Handle Licenses page
