---
title: "Tags"
description: "Tags are colored labels that can be attached to hosts and are used to group, identify or annotate assets on the monitored network. A host can carry one or"
outline: [2, 3]
lastUpdated: 2026-11-30T12:00:00+01:00
---

<a id="tags"></a>

# Tags {#tags}

Tags are colored labels that can be attached to hosts and are used to group,
identify or annotate assets on the monitored network. A host can carry one or
more tags. They are shown as colored badges next to the host through the UI,
and can be used to choose which alerts a notification policy sends.

There are 64 tags:

- 32 **built-in tags**, which ntopng assigns automatically based on what it
  observes on the network.
- 32 **user-defined tags**, which administrators name and assign.

Both kinds of tags are managed from the *Tags* page (*Settings -> Tags*,
administrators only), which lists every tag with its name, color,
description, applications, flow risks and TTL. The actions menu of each tag
has *Edit Tag*, which opens the edit dialog, and *Hosts*, which opens the
Hosts page showing only the hosts carrying that tag.

## Built-in Tags {#built-in-tags}

The name, description and applications of a built-in tag cannot be changed
(the corresponding fields are disabled in the edit dialog). Their color, flow
risks (see [Application- and Risk-Based Tagging](#application-and-risk-based-tagging)) and TTL (see
[Asset Tag Expiration (TTL)](#asset-tag-expiration-ttl)) can instead be customized. Built-in tags
cannot be reset.

ntopng currently defines the following built-in tags:

| Tag | Assigned when... |
|---|---|
| DNS Server | the host is configured as a DNS server, or has been observed acting as one |
| NTP Server | the host is configured as an NTP server, or has been observed acting as one |
| DHCP Server | the host is configured as a DHCP server, or has been observed acting as one |
| SMTP Server | the host is configured as an SMTP server, or has been observed acting as one |
| HTTP Server | the host is configured as an HTTP server, or has been observed acting as one |
| Network Gateway | the host is configured as a network gateway |
| IMAP Server | the host has been observed acting as an IMAP server |
| POP Server | the host has been observed acting as a POP server |
| SSH Server | the host is configured as an SSH server, or has been observed acting as one |
| RDP Server | the host has been observed acting as an RDP (Remote Desktop) server |
| Modbus Server | the host has been observed acting as a Modbus (ICS/SCADA) server |
| S7comm Server | the host has been observed acting as a Siemens S7comm (ICS/SCADA) server |
| Profinet Server | the host has been observed acting as a Profinet (ICS/SCADA) server |
| Non PQC Compliant | a TLS connection of the host uses cryptography that is not resistant<br>to quantum computer attacks (Post-Quantum Cryptography) |
| PowerShell Server | the host is configured as a PowerShell server |
| FTP Server | the host is configured as an FTP server |
| Windows Domain Controller | the host is configured as a Windows Domain Controller |
| Windows, macOS/iOS/iPadOS, Android, Linux, FreeBSD | this is the Operating System of the host, as detected by ntopng (see<br>[Operating System Tags](#operating-system-tags) below) |

A host is *configured* as a server when its address is listed in the
corresponding servers list of *Settings -> Network Configuration*. The
DNS, NTP, DHCP, SMTP, HTTP and SSH Server tags are assigned either because
of this configuration or because ntopng has observed the host providing that
service on the network. The Network Gateway, PowerShell Server, FTP Server and
Windows Domain Controller tags are assigned only by the configuration, while
the remaining server tags (IMAP, POP, RDP, Modbus, S7comm, Profinet) only by
observing the traffic. The *Non PQC Compliant* tag is set the first time
a TLS connection (flow) of the host is found to use cryptography that is not
Post-Quantum safe, on whichever of the client and the server is responsible
for it.

Built-in tags always reflect the current state of the host: for instance, when
a host is removed from a servers list, its tag disappears.

### Operating System Tags {#operating-system-tags}

A host whose Operating System is known is tagged with it: *Windows*,
*macOS/iOS/iPadOS*, *Android*, *Linux* or *FreeBSD*. These tags follow the
Operating System that ntopng reports for the host, learnt from the traffic
of the host itself (mainly the fingerprint of its TCP connections, but also
DHCP, the HTTP User-Agent, the information received from nProbe and the
network discovery).

Unlike the other tags, a host (and its asset) has **at most one** of them:
when a different Operating System is detected, the new tag replaces the
previous one. This means that the tag of a host that is seen with more
than one Operating System (e.g. a host running virtual machines, doing NAT
or sharing its connection) changes over time.

## User-Defined Tags {#user-defined-tags}

User-defined tags are tags that administrators can freely name, color and
describe. Until edited, they are named `Customizable_Tag_32` ..
`Customizable_Tag_63`, with the default color and an empty description.

From the *Tags* page, choosing *Edit Tag* in the actions menu of a tag opens a dialog
where the following can be changed:

- **Name**: letters, digits, `_` and `-` only, no spaces, at least 2
  characters long.
- **Color**: the badge color used to render the tag everywhere in the UI.
- **Description**: a free-text field to explain the purpose of the tag.
- **Applications**: one or more network applications that automatically
  tag matching flows and hosts with this tag (Enterprise L or above). See
  [Application- and Risk-Based Tagging](#application-and-risk-based-tagging) below.
- **Flow Risks**: one or more flow risks that automatically tag matching
  flows and hosts with this tag (Enterprise L or above), working just like
  Applications above. See [Application- and Risk-Based Tagging](#application-and-risk-based-tagging) below.
- **TTL**: disabled by default, meaning the tag never expires. When
  enabled, it is the number of days (from 1 to 365) after which the tag
  associated to an asset expires, unless it is refreshed (Enterprise L or
  above). See [Asset Tag Expiration (TTL)](#asset-tag-expiration-ttl) below.

The **Reset** button of the dialog reverts a user-defined tag to its
defaults (default name and color, empty description, no applications, flow
risks or TTL) and removes it from the assets, the checks, the active
monitoring measurements and the notification and AI policies it was
assigned to.

## Assigning Tags {#assigning-tags}

User-defined tags are not assigned automatically (unless bound to
applications or flow risks, see [Application- and Risk-Based Tagging](#application-and-risk-based-tagging)):
they are given to:

- **Hosts**, from the host configuration page (*Host Details -> Config*),
  in the *User Defined Tags* field. The tags stay with the host across
  ntopng restarts and, for the local hosts identified by their MAC address,
  also when the host changes IP address (e.g. a new address from DHCP).
  For a host seen with the same IP address on several VLANs (one asset, see
  [Assets Inventory](/user_interface/network_interface/interface/assets.md#assets)), the tags set
  or removed on one of them apply to the host on all its VLANs.
- **Checks**, to tag the alerts they trigger (see
  [Check Tags](/user_interface/shared/alerts/others/available_alerts.md#checktags)).
- **Active monitoring measurements**, to tag their alerts (see
  [Active Monitoring](/user_interface/shared/monitoring/active_monitoring.md)).
- **nAnalyst AI policies**, to tag their alerts (see
  [AI-Generated Network Policies](/nanalyst/features/policies.md#nanalystpolicies)).

In the *Tags* field of checks, measurements and AI policies, a new tag can
be created by typing its name and choosing *Create tag*: it takes one of the
user-defined tags never configured, with the next color of the palette. A
user-defined tag can also be renamed there, and the new name applies
wherever the tag is used. When all the 32 user-defined tags are in use, a new
tag cannot be created: rename an unused one or reset it from the *Tags*
page.

## Application- and Risk-Based Tagging {#application-and-risk-based-tagging}

::: info
Enterprise L license or above is required
:::

In addition to manual assignment, a user-defined tag can be bound to one
or more network applications and/or one or more flow risks, directly from
the tag edit dialog (built-in tags can be bound to flow risks only). Once one
or more applications and/or flow risks are associated with a tag, ntopng
starts tagging automatically: every time a flow (connection) is classified
as one of the linked applications, or raises one of the linked flow risks,
the flow itself is immediately tagged, and the same tag is assigned to the
flow's local client host, exactly as if it had been set by hand from that
host's configuration page.

From that moment on the tag is visible wherever tags normally appear: on the
matching flows in the Live Flows and Historical Flows pages, on the client
host in the Hosts and Host Details pages and on the corresponding entry in
the assets inventory - so the Assets page can be filtered by that tag to
list every asset that has been observed using the linked application(s).

This effectively turns a tag into a standing rule ("tag every host that
talks a given application") that is kept up to date automatically, rather
than a one-off manual annotation, making it a convenient way to build an
inventory of hosts by behavior rather than by identity.

**Example**: a network administrator wants to spot which PCs on the LAN
are still accessing mail servers in plaintext instead of over the
encrypted protocols the same mail server also supports - typically a sign
of a misconfigured or outdated mail client.

1. From the *Tags* page, pick one of the customizable tags (e.g.
   `Customizable_Tag_33`) and choose *Edit Tag* in its actions menu.

![Tags page listing built-in and user-defined tags](../../../img/tags_page_listing.png)

2. Rename it to `UnsafeMail`, pick a color, and in the **Applications**
   field add `IMAP`, `POP3` and `SMTP`, leaving their encrypted
   counterparts (`IMAPS`, `POPS`, `SMTPS`) out. Enable the **TTL**
   and set it to `7` days (see [Asset Tag Expiration (TTL)](#asset-tag-expiration-ttl)). Save.

![Tag edit dialog with IMAP, POP3 and SMTP added to the Applications field, and a TTL of 7 days](../../../img/tags_edit_applications.png)

3. As soon as any host on the network exchanges mail over one of the
   three plaintext protocols, ntopng tags both the flow and the client
   host `UnsafeMail` - visible right away on that host's Host Details
   page.

![Host Details page showing the UnsafeMail tag badge](../../../img/tags_host_details_badge.png)

4. Open the **Assets** page and filter by the `UnsafeMail` tag to get
   the full, always up-to-date list of misconfigured hosts network-wide,
   without having to hunt for them manually in the flow tables.

![Assets Inventory page filtered by the UnsafeMail tag](../../../img/tags_assets_filtered.png)

5. The administrator then reconfigures the mail clients one by one. No
   further action is needed in ntopng: thanks to the TTL, a PC that stops
   using the plaintext protocols loses the `UnsafeMail` tag about 7 days
   after its last plaintext mail flow, and disappears from the filtered
   list by itself. A PC that has not been fixed (or that has been
   misconfigured again) keeps the tag, as every new plaintext mail flow
   refreshes it. The filtered Assets page therefore always shows the work
   still to be done, rather than every host that has ever used plaintext
   mail.

   Without a TTL the tag would stay on those assets forever, and the list
   could only grow: the administrator would have to remove the tag by hand
   from every fixed host, or could not tell the fixed hosts from the ones
   still to be fixed.


<a id="assettagsttl"></a>

## Asset Tag Expiration (TTL) {#asset-tag-expiration-ttl}

::: info
Enterprise L license or above is required
:::

The assets inventory remembers the hosts seen on the network, together
with their tags, long after those hosts have stopped doing what earned
them a tag. By default a tag stays on an asset forever: a host that was a
DNS server one year ago, or that once used an outdated application, is
still listed as such. This is the right behaviour for tags used as
permanent annotations, but it makes tags describing a *behaviour* less and
less accurate over time.

The **TTL** (Time To Live) of a tag tells for how long the tag is kept on
an asset when nothing confirms it anymore. It is set in the tag edit
dialog, in days (from 1 to 365), for both built-in and user-defined tags.
When the TTL is disabled (the default) the tag never expires.

To set the same TTL on many tags at once, use the **Set TTL** button at
the top of the Tags page. The TTL is set on all the tags or, when
**All Tags** is disabled, on the selected ones.

A tag on an asset is **refreshed** every time ntopng has new evidence of
it:

- for the server tags (DNS Server, HTTP Server, ...), when the host is
  observed providing that service again;
- for the *Non PQC Compliant* tag, when a new non-Post-Quantum-safe flow of
  the host is detected;
- for the Operating System tags (see [Operating System Tags](#operating-system-tags)), when the
  same Operating System is detected again, e.g. when the host opens a new
  TCP connection;
- for the tags bound to applications or flow risks (see
  [Application- and Risk-Based Tagging](#application-and-risk-based-tagging)), when a new matching flow of the
  host is detected;
- for the tags assigned by hand, when the tag is assigned. Nothing
  refreshes them afterwards, so a tag assigned by hand with a TTL is a
  temporary annotation that removes itself (e.g. "under maintenance" for
  a week).

If a tag is not refreshed for longer than its TTL, it is removed from the
asset. For example, with a TTL of 30 days on the *DNS Server* tag, an
asset that has not been seen answering DNS queries for 30 days is no
longer listed as a DNS server; if it starts again, the tag is back.
Every tag added to or removed from an asset, with its cause, is recorded in
the [assets journal](/advanced_features/assets_journal.md#assetsjournal).

Things worth knowing:

- Tags assigned because the host is listed in *Settings -> Network
  Configuration* (DNS, NTP, DHCP, SMTP, HTTP, SSH, PowerShell and FTP
  servers, Windows Domain Controllers, network gateways) never expire as
  long as the host is listed there, whatever the TTL: for a host seen on
  several VLANs, when it is listed with any of them. If the host is removed
  from the configuration, the tag expires as any other.
- The TTL is in days and the expiration is checked periodically: a tag can
  be removed up to half a day later than its TTL, never earlier.
- The expiration is about the **assets**, not the live hosts: the tags of
  a host are those described in the previous sections.
- An Operating System tag that expires is removed from the asset, but the
  Operating System reported for the asset is not changed. The tag is back
  as soon as the Operating System is detected again.
- With a license below Enterprise L the TTL is not available, and the
  tags of an asset simply are the tags of its host (for a host seen on
  several VLANs, the tags of the host on all of them).

## Tags on Flows {#tags-on-flows}

The tags of a flow are the **user-defined** tags of its client and server
hosts. Built-in tags, such as *DNS Server* or *Non PQC Compliant*, are not
added to flows: they only describe the host itself, and would otherwise
appear on every single flow involving that host (e.g. every DNS query to a
DNS server), which would not be very informative.

In addition, a flow classified as an application, or raising a flow risk,
bound to a tag (see [Application- and Risk-Based Tagging](#application-and-risk-based-tagging)) is tagged
directly as soon as it is detected, whatever the tags of its hosts.

A flow that triggers an alert also gets the tags of the check that
triggered it (see [Check Tags](/user_interface/shared/alerts/others/available_alerts.md#checktags)).

## Where Tags Are Shown {#where-tags-are-shown}

Tags (both built-in and user-defined) are displayed as colored badges in
several places across the UI:

- On the **Host Details** page, in the host summary table.
- On the **Behavioural Checks** page, in the *Tags* column: the tags added
  to the alerts of each check (see [Check Tags](/user_interface/shared/alerts/others/available_alerts.md#checktags)).
- In the **Flow Alerts** and **Host Alerts** tables, in a dedicated *Tags*
  column. Since alerts are historical records, the tags shown are the ones
  that were active on the host/flow at the time the alert was generated,
  not the current ones, plus the tags of the check that triggered the alert.
- On the **Issues** page (Enterprise XXL), in the *Tags* column and in the
  issue details: the tags of an issue are all the tags of its alerts, and
  the issues can be filtered by tag.
- On the **Assets** page, as part of each asset's details: the tags of a
  host, built-in and user-defined (assigned manually or through
  [Application- and Risk-Based Tagging](#application-and-risk-based-tagging)), are copied to its
  asset, where they are kept until they expire (see
  [Asset Tag Expiration (TTL)](#asset-tag-expiration-ttl)).

Tags can also be used to filter hosts, traffic and assets across the UI
(e.g. in the Hosts, Flows and Historical Flows pages, the Alerts Explorer
and the Assets page).

## Using Tags for Notifications {#using-tags-for-notifications}

Tags can be used as a filter of a [Notification Policy](/user_interface/shared/alerts/available_endpoints.md#notificationpolicies),
alongside Severity, Alert Category and Host Pool. When one or more tags are
selected in a policy, it sends only the alerts carrying at least one of the
selected tags. The tags of an alert are those of its host or flow (for Flow
and Host alerts) and those of the check, active monitoring measurement or AI
policy that triggered it (see [Assigning Tags](#assigning-tags)). If no
tag is selected (the default), the alerts are sent regardless of their tags.
The tags are also the way to send only some alerts: tag their checks and
select those tags in the policy.

This makes it possible, for example, to tag a set of business-critical
hosts and configure a policy that sends the alerts related to those tagged
hosts to a dedicated, high-priority recipient (e.g. a Slack channel or a
PagerDuty integration), while other policies route the rest of the alerts
elsewhere.
