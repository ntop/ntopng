---
title: "Manage Users: Web Users, Roles and Access Control for ntopng"
description: "Add, edit and delete ntopng web users, set administrator or restricted roles, allowed networks, API tokens and two-factor authentication (MFA)."
outline: [2, 3]
---

# Manage Users {#manage-users}

The list of people who can log in to ntopng. It answers "who has access, with which role, and what
is each user allowed to see?". Administrators add, edit and delete users; any other user sees only
their own row and can change only their own profile.

| | |
|---|---|
| **Menu** | Settings › Manage Users |
| **URL** | `/lua/admin/users.lua` |
| **Available since** | All versions (this layout: ntopng 7.2) |
| **License** | Community |
| **Requirements** | Administrator user to manage all users; local user authentication (hidden for users coming from an external login such as LDAP) |

![Manage Users](../../img/ui_guide/ui-manage_users.png "Manage Users, list of web users")

## What You See {#what-you-see}

A short description, the **Add User** button (administrators only) and a table with one row per user.

| Column | Meaning |
|---|---|
| **Actions** | Menu with **Edit** and **Delete User**. |
| **Username** | Login name. An icon marks the user you are logged in as. |
| **Full Name** | Name of the person. |
| **Group** | **Administrator** (full access) or **Non Privileged User** (restricted access). |
| **MFA** | **Enabled** when the user has two-factor authentication. |

The table is sorted by **Username**. Above it: the number of rows per page, a button that resets the
column widths, a refresh button, an eye menu to show or hide columns, and a **Search** box that filters the rows.

![Columns menu](../../img/ui_guide/ui-manage_users-columns.png "Eye menu, choose the visible columns")

## What You Can Do With It {#what-you-can-do}

- **Add a user**: **Add User**, fill in the form, **Add New User**.
- **Change a user**: **Actions** › **Edit**.
- **Remove a user**: **Actions** › **Delete User**, then confirm.
- **Give limited access**: create a **Non Privileged User** and restrict the interface and networks it can see.

## Actions {#actions}

### Row Actions Menu {#row-actions}

![Row actions](../../img/ui_guide/ui-manage_users-actions.png "Row actions menu")

The **Actions** button of each row opens **Edit** and **Delete User**.

::: info
The built-in `admin` user and the user you are logged in as cannot be deleted: **Delete User** is
greyed out and a tooltip gives the reason. Users who are not administrators cannot delete anyone.
:::

### Add User {#add-user}

![Add User](../../img/ui_guide/ui-manage_users-add.png "Add Web User dialog, filled with an example")

![Add User, access options](../../img/ui_guide/ui-manage_users-add-more.png "Add Web User dialog, access options")

| Field | Meaning | Example |
|---|---|---|
| **Username** | 5 to 32 characters: letters, digits and `. _ - @`. Must not exist already. | `jsmith` |
| **Full Name** | At least 5 characters. | `John Smith` |
| **Password**, **Confirm Password** | Up to 128 characters, must match. The password `admin` is refused. | |
| **User Role** | **Non Privileged User** (default) or **Administrator**. | |
| **Allowed Interface** | Non privileged only: the one interface the user can see (default **Any Interface**). | `eth0` |
| **Allowed Host Pools** | Non privileged only, shown when host pools exist: limits the user to those pools. Empty means all pools. | |
| **Allowed Networks** | Non privileged only: comma separated networks the user can view. Applies to live and historical flow data, not to alerts. | `192.168.1.0/24,172.16.0.0/16` |
| **Allow Alerts** | Lets the user open the Alerts pages. | |
| **Allow Historical Flows** | Lets the user open historical flows and reports, filtered by allowed networks and pools. Shown only when flows are dumped to ClickHouse. | |
| **Allow PCAP Download** | Lets the user download live traffic and PCAP files. | |
| **Language** | Language of the user's interface. | English |

On **Add New User** the form is checked, the user appears in the table and can log in at once. Errors
(invalid name, weak password, user already exists) show as a message and nothing is created.

### Edit {#edit-user}

![Edit user](../../img/ui_guide/ui-manage_users-edit.png "Manage User dialog, Preferences tab")

The dialog is titled "Manage User" with the user name and has the tabs below. Each tab has its own save button.

#### Preferences Tab {#tab-prefs}
Role, language and, for non privileged users, the same access fields as the add form. Click
**Change User Preferences** to save. The role of the `admin` user is locked. Users who are not
administrators can change only their language.

#### Password Tab {#tab-password}

![Password](../../img/ui_guide/ui-manage_users-edit-password.png "Password tab")

Enter the new password twice and click **Change User Password**. A user changing their own password
must also type the current one; administrators do not.

#### User Authentication Token Tab {#tab-token}

![Token](../../img/ui_guide/ui-manage_users-edit-token.png "User Authentication Token tab")

The API token the user can use to call the ntopng API instead of a password. The copy button copies it.
**Generate Token** creates a new one and the old one stops working.

#### MFA Tab {#tab-mfa}

![MFA](../../img/ui_guide/ui-manage_users-edit-mfa.png "MFA tab")

Two-factor authentication with a one-time password app (TOTP), such as Google Authenticator or Authy.
**Set Up MFA** shows a QR code to scan; type the first 6-digit code and confirm to enable it.
**Disable MFA** turns it off again (it asks for a current code, except for administrators).

#### Passkeys Tab {#tab-passkeys}
Add or remove passkeys (fingerprint, security key) to log in without a password. The tab appears only
when ntopng is served over HTTPS, and it is disabled while MFA is enabled (and MFA is disabled while a passkey exists).

### Delete User {#delete-user}

![Delete User](../../img/ui_guide/ui-manage_users-delete.png "Delete User confirmation")

Asks "Are you sure you want to delete" the user. **Delete** removes the user for good; **Cancel**
closes the dialog.

::: warning
The user, with its preferences and token, is lost and cannot be restored.
:::

## Multitenancy {#multitenancy}

To show each user only their own part of the traffic (e.g. customers sharing one SPAN port), restrict
non-privileged users with **Allowed Interface** and **Allowed Networks**: they see only the hosts and flows
of those networks, live and historical. Examples in the
[multitenancy blog post](https://www.ntop.org/ntopng/using-multitenancy-in-ntopng/).

## Related Pages {#related-pages}
- [Preferences](/ui_guide/index.md): global settings of ntopng, including authentication.
