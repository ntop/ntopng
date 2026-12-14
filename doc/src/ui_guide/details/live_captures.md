---
title: "Live Captures: Running pcap Downloads of Live Traffic"
description: "The live packet captures running on an ntopng interface: captured host, packets captured so far, time left, and how to stop a capture."
outline: [2, 3]
---

# Live Captures {#live-captures}

The packet captures (pcap downloads of live traffic) running now on the selected interface, started
from the ⋮ menu of the [interface](/ui_guide/if_stats/interface.md#live-capture) or from **Download pcap**
of a [host](/ui_guide/details/host_details.md). It answers "who is downloading traffic right now, and
until when?".

| | |
|---|---|
| **Menu** | Badge with the number of running captures in the top bar (shown only while captures run) |
| **URL** | `/lua/live_capture_stats.lua` |
| **Available since** | ntopng 3.6 |
| **License** | Community |
| **Requirements** | A user allowed to download live traffic and pcap files ([Manage Users](/ui_guide/admin/manage_users.md)) |

## What You See {#what-you-see}

A table, refreshed every 10 seconds:

| Column | Meaning |
|---|---|
| **Capture Host** | The captured host, or **All** when the whole interface is captured. |
| **Captured Packets** | Packets captured so far, out of the maximum of the capture. |
| **Capture Until** | When the capture stops, with the time left. |

Each capture stops by itself at its time or packet limit. It also stops when the user who started it can no
longer download traffic: the session is closed, the API token replaced, the user deleted or the permission
withdrawn.

## Actions {#actions}

- **Stop**: ends the capture at once, without confirmation. Administrators only; for other users the
  button is disabled with the reason.

## Related Pages {#related-pages}

- [Interface](/ui_guide/if_stats/interface.md#live-capture): start a capture of the whole interface.
- [Host Details](/ui_guide/details/host_details.md): download the live traffic of one host.
