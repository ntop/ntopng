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

**Save** stores the data currently shown on ntopng. It stays available after the flows expire, until the
reports [data retention](#data-retention) deletes it.

### Open Report {#open-report}

![Open Report](../../img/ui_guide/ui-traffic_report-open.png "Open Report dialog")

| Field | Meaning |
|---|---|
| **Order By** | Sort the list of saved reports, e.g. by **Date**. |
| **Report Name** | The saved report to open. |

Administrators see the reports saved by all the administrators. Other users see only their own.

**Open** shows the report; **Delete** removes the chosen one; **Delete All** removes every saved
report.

::: warning
**Delete** and **Delete All** cannot be undone.
:::

### Download {#download}

Saves the current report as a JSON file on your computer, to keep a backup or to open it on another
ntopng. Nothing to fill in.

### Upload {#upload}

![Upload](../../img/ui_guide/ui-traffic_report-upload.png "Upload dialog")

Choose a file saved with **Download** in **Report File** and click **Open** to show it. The report is
only shown: use **Save Report** to keep a copy on ntopng.

### Print Report {#print-report}

Opens a print-friendly view of the report (no menu): print it, or save it as PDF from the
browser print dialog.

![Print Report](../../img/report-print.png "A report ready to be printed")

### New Template {#new-template}

![New Template](../../img/ui_guide/ui-traffic_report-new-template.png "New Template dialog")

| Field | Meaning | Example |
|---|---|---|
| **Name** | Name of your template. | `SOC Morning Check` |

**Save** creates an empty template and selects it: fill it with the [Template Editor](#template-editor).
Needs Enterprise XL or higher.

## Automatic Reports and Notifications {#automatic-reports-and-notifications}

::: info
Automatic reports need Enterprise L or higher.
:::

ntopng can build a report of the last 24 hours every night, for every interface. Turn on **Settings ›
Preferences › Reports › Daily Reports Generation**.

![Reports preferences](../../img/report-preferences-daily.png "Daily reports and their data retention")

To skip an interface, turn off **Create Daily Reports** in the **Settings** tab of its
[Interface](/ui_guide/if_stats/interface.md) page. It is on by default.

![Interface setting](../../img/report-interface-preferences-daily.png "Create Daily Reports, in the interface settings")

To be told when a report is ready, e.g. by email, create a recipient and a
[notification](/ui_guide/alerts/notifications.md#how-it-works) with **Send** set to **Reports**.

![Report notification](../../img/report-notifications-recipient.png "A notification for the reports")

The message has a direct link to the report:

![Report email](../../img/report-email-preview.png "Email sent when a daily report is ready")

## Data Retention {#data-retention}

ntopng deletes old reports, both saved by hand and automatic, so that they do not fill the disk. Set how
many days to keep them in **Settings › Preferences › Reports › Reports Data Retention**.

## Template Editor {#template-editor}

::: info
The template editor needs Enterprise XL or higher.
:::

Build your own report by choosing its widgets (charts, tables and number boxes). Create a template with
[New Template](#new-template): it starts empty.

![Empty template](../../img/report_editor_empty_template.png "A new, empty template")

The pencil button next to **Actions** turns on the editor. It appears only on your own templates: the
built-in ones cannot be changed.

![Editor button](../../img/report_editor_button.png "The button of the template editor")

In the editor you can:

- **Add Widget** (plus icon): choose a widget from the list. It is added at the end of the template.
- **Delete template** (trash icon): asks for a confirmation, then removes the template.
- **Move** a widget: drag it to its new place.
- **Edit** or **remove** a widget, with the buttons on it.

![Widget list](../../img/report_editor_widgets.png "The widgets you can add")

![Template with widgets](../../img/report_editor_sample.png "A template with some widgets")

![Moving a widget](../../img/report_editor_drag.png "Drag a widget to move it")

![Widget buttons](../../img/report_editor_widget_actions.png "The buttons of a widget in the editor")

Every change is saved at once: there is no Save button in the editor.

### Widget Settings {#widget-settings}

![Widget settings](../../img/report_editor_edit.png "Settings of a widget")

Edit a widget to change its title, its size (height and width) and its **Time Offset**, which shows the
traffic of an earlier period, e.g. one week before, to compare it with the current one.

**Advanced Settings** changes the data of the widget: the REST API address and its parameters, in JSON
format. Special words are replaced when the report is built, e.g. `$IFID$` becomes the ID of the selected interface.

![Advanced settings](../../img/report_editor_advanced_edit.png "Advanced settings of a widget")

### Charts with Multiple Timeseries {#charts-with-multiple-timeseries}

The **Interface Traffic** widget can draw several timeseries in the same chart,
for instance the traffic of an Autonomous System (AS) next to the traffic of
the whole interface. Add the widget, open its settings, enable Advanced Settings
and list one entry per timeseries in the `ts_requests` section. Leave the
other settings as they are.

Each entry has a name of your choice (it only has to be unique in the widget) and:

- `ts_schema`: the timeseries to draw, e.g. `iface:traffic` (interface traffic)
  or `asn:traffic` (AS traffic). The full list is in [Metrics](/api/timeseries/metrics.md).
- `ts_query`: what the timeseries refers to, as `name:value` pairs separated
  by commas, using the tags listed for that timeseries (e.g. `ifid:$IFID$,asn:15169`
  for AS 15169 on the interface selected in ntopng).
- `tskey`: the main value of the query (the AS number, the interface ID, the host...).

The example below draws AS 15169 (Google) and the whole interface in one chart:

```json
{
  "url": "/lua/pro/rest/v2/get/timeseries/ts_multi.lua",
  "url_params": {},
  "post_params": {
    "limit": 180,
    "version": 4,
    "ts_requests": {
      "google": { "ts_schema": "asn:traffic",   "ts_query": "ifid:$IFID$,asn:15169", "tskey": "15169" },
      "iface":  { "ts_schema": "iface:traffic", "ts_query": "ifid:$IFID$",           "tskey": "$IFID$" }
    }
  },
  "source_type": "interface"
}
```

Each line of the chart is named after its source (e.g. "AS15169 (Google LLC) - Sent",
or the interface name) followed by the name of the value.

Special entry names add one timeseries per item, using the same settings:

- `$ANY_IFID$`: one timeseries per monitored interface.
- `$ANY_EXPORTER$`: one timeseries per flow exporter (e.g. a router sending NetFlow).
- `$ANY_NETWORK$`: one timeseries per local network.

**Total instead of separate values.** Some timeseries contain more than one value,
e.g. `asn:traffic` has the traffic sent and the traffic received by the AS.
Add `"sum_series": true` to the entry to draw a single "Total" line with their
sum; the statistics shown below the chart (average, 95th percentile, total) are
computed on the sum too:

```json
"google": { "ts_schema": "asn:traffic", "ts_query": "ifid:$IFID$,asn:15169", "tskey": "15169", "sum_series": true }
```

Things to know when combining timeseries:

- Timeseries can be stored with different resolutions (e.g. every second for the
  interface traffic, every minute or every 5 minutes for an AS). In the same chart
  all of them are shown with the coarsest one: every point of the chart covers the
  same time for all the lines, so their values can be compared.
- "Sent" and "Received" do not mean the same thing everywhere: for an AS they are
  the traffic sent and received by the hosts of that AS, for an interface they
  are the outgoing and incoming traffic seen by the interface. To compare an AS
  with the interface, compare the AS total (`"sum_series": true`) with the
  interface total (`iface:traffic`).
- Values received are drawn below the zero line, values sent above it.


## Related Pages {#related-pages}

- [REST API](/ui_guide/dev/documentation.md#tab-rest-api): the calls you can use in the advanced settings of a widget.
- [Traffic Dashboard](/ui_guide/dashboard/traffic_dashboard.md): the same kind of charts, live.
