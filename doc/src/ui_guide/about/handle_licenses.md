---
title: "Licenses & Renewals: ntopng License Orders and Maintenance Status"
description: "List your ntop shop license orders, check maintenance validity and open license details or renewals from ntopng, to keep your network monitoring up to date."
outline: [2, 3]
---

# Licenses & Renewals {#handle-licenses}

The page lists the licenses (orders) bought with your e-mail address on the ntop shop and tells you whether the maintenance (updates and support) of each one is still valid. It answers "which of my licenses are about to expire, and where do I renew them?".

| | |
|---|---|
| **Menu** | Help › Licenses & Renewals |
| **URL** | `/lua/pro/handle_licenses.lua` |
| **Available since** | ntopng 7.0 |
| **License** | Pro (the entry is hidden on Community) |
| **Requirements** | Administrator user; the ntopng host must reach shop.ntop.org |

::: info
The table is empty until you set your credentials (the e-mail used on the ntop shop and an authentication token sent to it) with the **Credentials** button.
:::

![Licenses & Renewals](../../img/ui_guide/ui-handle_licenses.png "Licenses & Renewals (order IDs and info blurred)")

## What You See {#what-you-see}

The page has one tab (the key icon) with a table of licenses and a **NOTES** box that explains the buttons. Above the table, **Last update** shows when the list was last read from the ntop shop. A message tells you to set your credentials when none are stored.

| Column | Meaning |
|---|---|
| Actions | Two buttons per row, see [Row Actions](#row-actions). |
| Order ID | Number of the order on the ntop shop. Click the header to sort. |
| Maintenance | **Valid** or **Valid until** a date (green): updates and support are active. **Expired** (yellow): maintenance has ended. |
| Info | Text from the shop about the maintenance, e.g. days left or since expiry. |

The table has the usual table tools: rows per page, column chooser and reload. With more rows than one page, use the page buttons below the table.

## What You Can Do With It {#what-you-can-do}
- Find licenses to renew: sort by **Maintenance** and look for **Expired**.
- Read the details of an order or renew it on the ntop shop with the row buttons.
- Reload the list after a renewal with **Refresh**.

## Actions {#actions}

### Refresh {#refresh}
Reloads the licenses and their status from the ntop shop using the saved e-mail and token, then shows a "Licenses updated" message and the new **Last update** time. It is disabled until credentials are set. ntopng limits how often it really calls the shop, so repeated clicks are safe. If the shop cannot be reached, an error asks you to check the connection or register the token again.

### Credentials {#credentials}
Opens the credentials dialog (**Set User Credentials** the first time, **Update User Credentials** afterwards). It works in two steps, shown at the top of the dialog.

![Credentials dialog](../../img/ui_guide/ui-handle_licenses-credentials.png "Update User Credentials dialog at step 2 (e-mail and token blurred)")

| Field | Meaning | Example |
|---|---|---|
| Email | The e-mail used to buy the licenses on the ntop shop. Must be a valid address. Locked at step 2: click **Edit** to change it and go back to step 1. | `jsmith@example.com` |
| Auth. Token | The token the shop sends to that e-mail. Appears at step 2. If a token is already saved, it is filled in for you. | the code from the e-mail |

1. **Verify email** (step 1): type the e-mail and click **Send Email**. ntopng asks the shop for a token: a saved one is reused, otherwise a new one is sent to your mailbox ("New token sent").
2. **Enter token** (step 2): paste the token and click **Retrieve**. The dialog closes, the table reloads and "Licenses updated" is shown. If the token is wrong or the shop cannot be reached, a message asks you to check the token or request a new one.

**Email me a new token** (step 2) asks the shop to send a fresh token, useful when the saved one is rejected. The shop limits how often a token is sent. **Cancel** closes the dialog without changes.

::: tip
When an e-mail is already saved, opening the dialog goes straight to step 2 and asks the shop for the token on its own.
:::

### Row Actions {#row-actions}
Both buttons open the ntop shop in a new browser tab, with your e-mail and the order number already filled in. They do nothing else in ntopng.

| Button | Meaning |
|---|---|
| **License Information** (circle with an i) | Shop page with the details of the order: product, maintenance and so on. |
| **Renew Maintenance** (cart) | Shop page to renew the maintenance of the order. |

After renewing, come back and click **Refresh** to see the new status.

## Related Pages {#related-pages}
- [License](/ui_guide/about/license.md): license status, SystemId and usage limits of this ntopng.
- [About](/ui_guide/about/about.md): version and edition of this ntopng.
