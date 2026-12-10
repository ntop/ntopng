---
title: "Traffic Report: Historical Network Traffic and Security Reports"
description: "Build network traffic analysis, MITRE ATT&CK security and AS reports for any time range from stored flows; save, upload, print to PDF or download them."
outline: [2, 3]
---

# Traffic Report {#traffic-report}

Reports of the traffic seen in a past time range: how much traffic, which applications, which
hosts, which threats. Use it to answer "what happened on my network yesterday, last week or last
month?" and to share the answer as a PDF.

| | |
|---|---|
| **Menu** | Dashboard › Traffic Report |
| **URL** | `/lua/pro/report.lua` |
| **Available since** | ntopng 2.4 (report templates since 6.0) |
| **License** | Enterprise M and up (create and edit templates: Enterprise XL and up) |
| **Requirements** | Flows dump to ClickHouse enabled (`-F clickhouse`); the user needs the historical flows permission |

::: info
The report reads the flows stored in ClickHouse: start ntopng with `-F clickhouse`. The page is
hidden in the Infrastructure view and when a view of several interfaces is selected.
:::

![Traffic Report](../../img/ui_guide/ui-traffic_report.png "Traffic Report, Default Report template")

## What You See {#what-you-see}

The toolbar at the top chooses what the report shows; the charts and tables below follow it.

| Control | What it does |
|---|---|
| **Report template** (e.g. **Default Report**) | Chooses the set of charts and tables. |
| Layers icon (**Any Interface**) | On: the report covers all the interfaces, not only the selected one. Not shown in the light view. |
| Time range (e.g. **Last 30 Mins**) and the two dates | The period of the report. |
| **Apply** | Applies the dates you typed. |
| Refresh icon | Reloads the report with the same period. |
| **Actions** | Save, open, download, upload, print, new template. |
| **More Filters**, **Application**, **Network** | Limit the report to some traffic. |

The **Default Report** shows the total, ingress (incoming) and egress (outgoing) bytes, the top
application categories, applications, protocols and Quality of Experience (QoE, how good the
flows were), then tables of applications, local and remote hosts, clients and servers. Each chart
shows at its bottom the period it covers.

Under a chart or table that has nothing to show you read **No Data Found**: widen the period or
remove a filter.

## What You Can Do With It {#what-you-can-do}

- **Weekly traffic review**: choose **Last Week**, then **Actions › Print Report** to get a PDF
  for your manager.
- **Security review**: choose **Security Report** to see which hosts raised most alerts and which
  MITRE ATT&CK techniques were seen, e.g. to feed your SOC or SIEM review.
- **Investigate one application**: set the **Application** filter, e.g. to Zoom, to see who used
  it and how much.
- **Keep a report**: **Actions › Save Report** stores it on ntopng, **Open Report** opens it later,
  also after the flows have expired.

## Report Templates {#report-templates}

![Report templates](../../img/ui_guide/ui-traffic_report-templates.png "The report template menu")

Open the first menu and pick a template. You can type to search in the menu.

| Template | Content |
|---|---|
| **Default Report** | Traffic volume, applications, protocols, quality, top hosts. |
| **Security Report** | Hosts with most alerts, top MITRE ATT&CK tactics, techniques and IDs for flows and hosts. |
| **Local vs Remote** | Traffic between your networks and the Internet, in both directions. |
| **Networks Report** | Traffic, applications and top clients and servers of your local networks. |
| **AS Report** | Top Autonomous Systems (AS, the networks of Internet providers) by traffic and latency. Default in ASN mode. |
| **Active Scan Report** | Results of the active scans: hosts, open TCP and UDP ports. |
| **Flow Exporters** | Traffic by NetFlow/IPFIX/sFlow exporter, network, AS and country. Only on interfaces that collect flows from nProbe. |

Templates you create yourself appear in the same menu.

![Security Report](../../img/ui_guide/ui-traffic_report-security.png "Security Report template")

![Local vs Remote](../../img/ui_guide/ui-traffic_report-local-remote.png "Local vs Remote template")

## Time Range {#time-range}

![Time range menu](../../img/ui_guide/ui-traffic_report-timerange.png "Time range presets")

Pick a preset (**Last 5 Mins** up to **Last Week**), or type a start and an end date and click
**Apply**. The period is kept in the address of the page, so you can bookmark or share the link.

## Filters {#filters}

Filters limit every chart and table of the report. The ones you set are shown next to the toolbar.

![Application filter](../../img/ui_guide/ui-traffic_report-application.png "Application filter")

![More Filters](../../img/ui_guide/ui-traffic_report-more-filters.png "More Filters menu")

| Filter | Meaning |
|---|---|
| **Application** | Only the traffic of one application protocol, e.g. TLS or DNS. |
| **Network** | Only the traffic of one local network. |
| **Network Site** | Only the traffic of one site (needs sites defined). |
| **Protocol** | Only one layer-4 or application protocol. |
| **Category** | Only one application category, e.g. Web. |
| **Host Pool** | Only the hosts of one host pool. |

Use **Clear filters** in **More Filters** to remove them all.

## Actions {#actions}

![Actions menu](../../img/ui_guide/ui-traffic_report-actions.png "Actions menu")

### Save Report {#save-report}

![Save Report](../../img/ui_guide/ui-traffic_report-save.png "Save Report dialog")

| Field | Meaning | Example |
|---|---|---|
| **Name** | Name of the stored report. A date-based name is suggested. | `weekly-review` |

**Save** stores the data currently shown on ntopng. It stays available after the flows expire.

### Open Report {#open-report}

![Open Report](../../img/ui_guide/ui-traffic_report-open.png "Open Report dialog")

| Field | Meaning |
|---|---|
| **Order By** | Sort the list of saved reports, e.g. by **Date**. |
| **Report Name** | The saved report to open. |

**Open** shows the report; **Delete** removes the chosen one; **Delete All** removes every saved
report.

::: warning
**Delete** and **Delete All** cannot be undone.
:::

### Download {#download}

Saves the current report as a file on your computer. Nothing to fill in.

### Upload {#upload}

![Upload](../../img/ui_guide/ui-traffic_report-upload.png "Upload dialog")

Choose a file saved with **Download** in **Report File** and click **Open** to show it.

### Print Report {#print-report}

Opens a print-friendly view of the report (no menu): print it, or save it as PDF from the
browser print dialog.

### New Template {#new-template}

![New Template](../../img/ui_guide/ui-traffic_report-new-template.png "New Template dialog")

| Field | Meaning | Example |
|---|---|---|
| **Name** | Name of your template. | `SOC Morning Check` |

**Save** creates an empty template and selects it. Needs Enterprise XL or higher.

### Template Editor {#template-editor}

Shown with Enterprise XL and up, only on your own templates: the built-in ones cannot be
changed. The pencil button next to **Actions** turns on **Edit Mode**, which shows:

- **Add component** (plus icon): picks a chart, table or number box for the template;
- **Delete template** (trash icon): asks for a confirmation, then removes the template;
- on each component, move, resize, edit and remove.

## Related Pages {#related-pages}

- [Traffic Reports in detail](/flow_dump/clickhouse/reports.md): automatic reports, notifications, data retention and the template editor.
- [Traffic Dashboard](/ui_guide/dashboard/traffic_dashboard.md): the same kind of charts, live.
