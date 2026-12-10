---
title: "Analyze pcap: Upload a Packet Capture for Network Traffic Analysis"
description: "Upload a pcap file to ntopng and analyze its traffic with deep packet inspection (DPI) on a new network interface, for offline packet capture analysis."
outline: [2, 3]
---

# Analyze pcap {#analyze-pcap}

Upload a packet capture (a `.pcap` file recorded with tools such as tcpdump or Wireshark) and let ntopng analyze it like live traffic: hosts, flows (connections between two hosts), applications and alerts. It answers "what is inside this capture?".

| | |
|---|---|
| **Menu** | Developer › Analyze pcap |
| **URL** | `/lua/upload_pcap.lua` |
| **Available since** | ntopng 5.4 |
| **License** | Community |
| **Requirements** | Administrator user; the Developer menu enabled |

![Analyze pcap](../../img/ui_guide/ui-analyze_pcap.png "Analyze pcap")

## What You See {#what-you-see}

A small form with two rows and one button:

| Row | Meaning |
|---|---|
| **PCAP File To Analyse** | File chooser. Only `.pcap` files are accepted, up to 25 MB. |
| **Open On New Network Interface** | Switch, on by default. When on, the capture is opened on a new network interface, so it does not mix with your live traffic. |
| **Upload pcap** | Starts the upload. Disabled until a valid file is chosen. |

The switch can be turned off only when the selected interface is itself a pcap interface: then the capture is loaded on that interface. On any other interface (e.g. a live network card) the switch is on and locked, because a live interface cannot load a file.

## What You Can Do With It {#what-you-can-do}

- **Analyze a capture offline**: choose the file, leave the switch on and click **Upload pcap**. E.g. inspect a capture sent by a customer without touching your live monitoring.
- **Check the size first**: a file bigger than 25 MB is refused at once, the page shows the maximum and the size of your file in red.

## Actions {#actions}

### Choose a pcap file {#choose-file}

Click **Choose File** and pick a `.pcap` file. If it is larger than 25 MB the page shows "File too big, max upload size: 25 MB" with the file size, and **Upload pcap** stays disabled. Otherwise the button is enabled.

### Upload pcap {#upload-pcap}

Sends the file to ntopng and creates the analysis. It acts at once: there is no confirmation. While the file is processed a loading indicator is shown.

- On success, a **Success** dialog says "Pcap uploaded succesfully". Click **View Uploaded pcap** to switch to the new interface (the Flows page of that interface opens), or close the dialog to stay where you are.
- On failure the page shows "Error while creating a new pcap interface (same pcap already uploaded ?)". Uploading the same capture twice is the usual cause.
- If no file is chosen the page shows "No file selected".

::: info
The success dialog appears only after a real upload, so it is documented here from the code and not shown in a screenshot. The test instance is read-only, no file was uploaded.
:::

::: tip
After the upload the new interface stays in the interface menu: use it to come back to the analysis later.
:::

## Related Pages {#related-pages}

- [Active Flows](/ui_guide/flows/active_flows.md): flows of the new pcap interface, opened by **View Uploaded pcap**.
