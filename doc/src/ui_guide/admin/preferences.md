---
title: "Preferences: Configure ntopng Alerts, Timeseries, Flows Dump, Authentication and Monitoring Settings"
description: "Central settings page of ntopng: alerts, timeseries retention, flows dump, SNMP, authentication, ClickHouse and more, for network monitoring and NTA deployments."
outline: [2, 3]
---

# Preferences {#preferences}

The place where an administrator changes how ntopng behaves: what is stored and for how long, which alerts are raised, how users log in and which optional features are on. It answers "how do I tune ntopng for my network?".

| | |
|---|---|
| **Menu** | Settings › Preferences |
| **URL** | `/lua/admin/prefs.lua` (a section opens with `?tab=<section>`, e.g. `?tab=alerts`) |
| **Available since** | All versions (current layout: ntopng 7.0) |
| **License** | Community; the sections marked with a crown need a Pro license |
| **Requirements** | Administrator user (or a user allowed to edit preferences) |

::: info
Sections that need a Pro license (Applications, Behaviour Analysis, ClickHouse, External Integrations, LLM Providers, Reports, SNMP) are shown greyed out, with a crown, on a Community edition. Some settings need an ntopng restart: ntopng tells you after you save.
:::

![Preferences](../../img/ui_guide/ui-preferences.png "Preferences: the section list on the left and the settings of the selected section")

## What You See {#what-you-see}

- **Section list** (left): all the sections in alphabetical order. Click one to open it. The section you are in is highlighted. A lock icon next to a section means its settings are read-only until a requirement is met (hover it to read why). A dot means you have unsaved changes in that section.
- **Search settings** (top left): looks in the section names and in the name and description of every setting. See [Search](#search).
- **Settings** (right): one row per setting, with its name, a short help text and the control: a switch, a number or text box, a list, or a group of buttons. Rows are grouped in cards under a small heading (e.g. "Connectivity Check", "Report").
- **Dependent settings**: some rows are indented and appear only when the setting above them is on (e.g. **Emit Alerts** shows the alert limits only when it is on). A lock icon next to a row means it is read-only: hover it to see what to change first.
- **Hints under a box**: allowed range ("Allowed range: 1 - 3650"), "Minimum", "Max 255 characters". A value outside the range is marked in red and blocks saving.
- **Time boxes** have unit buttons next to the number (Secs, Mins, Hours, Days): the value is shown in the unit you pick.

The page opens on the first section (**Active Monitoring**). A link such as `/lua/admin/prefs.lua?tab=gui` opens that section directly, and **Back** in the browser returns to the previous section.

## What You Can Do With It {#what-you-can-do}

- **Tune data retention**: Timeseries, ClickHouse and Reports hold how many days are kept. E.g. lower **Flows/Alerts Data Retention** to save disk space.
- **Control alert load**: turn off **Emit Flow Alerts** or **Emit Host Alerts** to save CPU, or cap the number of stored alerts.
- **Choose how users log in**: User Authentication enables local, LDAP, RADIUS, HTTP, OpenID Connect (SSO) or client certificate login.
- **Find a setting without knowing its section**: type a word in the search box.
- **Change several settings, then save once**: edits are kept while you move between sections.

## Saving Changes {#saving}

Nothing is saved while you edit. When at least one value differs from the saved one, a banner appears above the settings, "Unsaved changes in ..." with the names of the sections concerned:

| Button | What it does |
|---|---|
| **Discard** | Throws away every unsaved edit, of all sections, and restores the saved values. |
| **Save Changes** | Saves all the edited settings together and shows a "Changes saved" message. It is disabled while a value is invalid (hover it to see why). |

If a saved setting needs a restart (marked in its help text, e.g. "Changes to this setting require a ntopng restart"), a warning message tells you to restart ntopng. Changing the **Theme** applies at once.

::: warning
Preferences change the running ntopng for every user. Some of them (flows dump, retention, authentication) can delete data or lock users out: check the value before saving, especially **Access Control List** and the login methods.
:::

## Search {#search}

![Search](../../img/ui_guide/ui-preferences-search.png "Searching for retention")

Type in **Search settings...**. The section list keeps only the sections that contain a match, and a **Search results** entry shows the matching settings of all sections together, each group headed by the section name. You can edit the settings right there and save them as usual. The matching rows are highlighted.

- Click the section name (with the arrow) to open the whole section, with the matches still highlighted.
- A match that is hidden behind a switch (e.g. an option of a disabled feature) is shown read-only with a lock: hover it to see which switch to turn on.
- The **x** button in the box clears the search. With no match, the list says no result for your text.

## Reset to Default {#reset-to-default}

The groups of **External Integrations** and **LLM Providers** (ntop Mosaic, Local LLM, Qwen, Anthropic, OpenAI, Wazuh...) have a **Reset to Default** button at the right of the group title. It puts the default values back in the form of that group: it is one more edit, and nothing is changed until you click **Save Changes**.

## Sections {#sections}

Each section below lists its main settings. Settings marked "restart" need an ntopng restart to take effect.

### Active Monitoring {#section-active-monitoring}

![Active Monitoring](../../img/ui_guide/ui-preferences-active-monitoring.png "Active Monitoring section")

One switch: turns on the [Active Monitoring](/ui_guide/monitoring/active_monitoring.md) feature (periodic checks of hosts and URLs).

### Alerts {#section-alerts}

![Alerts](../../img/ui_guide/ui-preferences-alerts.png "Alerts section")

- **Emit Alerts**: master switch. When on, the following settings appear.
- **Issues**, **Issues Minimum Severity**, **Issues Maximum Open**, **Issues Reopen Window**: group alerts of the same problem into [issues](/ui_guide/alerts/issues.md), and decide which severity opens one, how many can be open, and how long after resolution a new alert reopens the issue.
- **Emit Flow Alerts**, **Emit Host Alerts**: turn off to save CPU. The score (risk level) is still updated.
- **Maximum Number of Alerts**, **Maximum Number of Days Before Delete**: limits on the stored alerts.
- **Alert Refresh**, **Alert Refresh Rate**: refresh the alert pages automatically while you look at them.

### Applications {#section-applications}

![Applications](../../img/ui_guide/ui-preferences-protocols.png "Applications section")

Pro license. **DNS Cache** (in-memory cache used to resolve host names, restart), **TLS & QUIC hostnames** (use the requested server name as host name).

### Behaviour Analysis {#section-behaviour-analysis}

![Behaviour Analysis](../../img/ui_guide/ui-preferences-traffic-behaviour.png "Behaviour Analysis section")

Pro license. Learning behaviour of ntopng:

- **Assets Inventory**: enable the inventory of assets and its **Journal** of changes.
- **Traffic Model**: enable traffic model learning.
- **Service Map** and **Device/MAC Address Tracking**: **Learning Period Duration**, and the status given to a newly seen service or device during and after the learning period.
- **Host Analysis**: **Server Port Learning Period** for the server port usage alerts.

### Cache Settings {#section-cache-settings}

![Cache Settings](../../img/ui_guide/ui-preferences-in-memory.png "Cache Settings section")

- **Midnight Stats Reset**: reset host and MAC statistics every midnight.
- **Local Hosts Cache**: keep idle or active local hosts counters in the cache (**Idle Local Hosts Cache**, **Local Hosts Cache Duration**, **Active Local Hosts Cache**, **Active Local Host Cache Interval**).
- **Flows Cache**: **Flow Swap Heuristic** (fix flows with a wrong client-server direction) and **Skip Local DPI for Collected Flows** (trust the protocol sent by the probe).
- **Idle Timeout**: time after which a flow, local host, remote host or MAC address is considered idle.

### ClickHouse {#section-clickhouse}

![ClickHouse](../../img/ui_guide/ui-preferences-clickhouse.png "ClickHouse section")

Pro license, with the ClickHouse flows dump. Retention in days of raw flows and alerts, aggregated ASN and flows, scan reports, traffic model, syslog events and assets journal; a maximum disk space; limits on aggregated flows; **Archive Flows Before TTL Deletion** and its path. The first retention box shows an estimate of the disk space needed. See also [ClickHouse Status](/ui_guide/health/clickhouse_status.md).

### Demo Tours {#section-demo-tours}

![Demo Tours](../../img/ui_guide/ui-preferences-demo-tours.png "Demo Tours section")

The guided tours of the GUI, each with its status (Completed / dismissed, or pending). **Reset** clears the progress of that tour, so it is shown again the next time you visit its pages. It acts at once, without asking.

### External Integrations {#section-external-integrations}

![External Integrations](../../img/ui_guide/ui-preferences-connectors.png "External Integrations section")

Pro license. **ntop Mosaic**: base URL and API key, with a **Test** button next to the URL that checks the connection. **Wazuh**: **Enable Wazuh** shows the URL, user name and password of the Wazuh API, the same three fields for the Wazuh indexer (where Wazuh keeps the vulnerabilities of the agents; usually port 9200, the user of the Wazuh web interface), each URL with a **Test** button, and **Auto-merge Wazuh Assets** (see [Wazuh Alerts](/ui_guide/alerts/wazuh_alerts.md)).

### Flows Dump {#section-flows-dump}

![Flows Dump](../../img/ui_guide/ui-preferences-dump-settings.png "Flows Dump section")

**Flows Dump** switch (store flows in the configured database), **Elasticsearch Flow Dump Frequency**, and **Tiny Flows Dump** with the packet and byte limits under which a flow is "tiny" (so you can skip them and reduce the database size).

### LLM Providers {#section-llm-providers}

![LLM Providers](../../img/ui_guide/ui-preferences-llm-providers.png "LLM Providers section")

Pro license. The AI models used by nAnalyst. One group per provider (**Local LLM**, **Qwen (Alibaba)**, **Anthropic**, **OpenAI**) with API URL (and a **Test** button), API token (hidden), model name and request timeout. Below them: **Default Provider** (the provider used when a new nAnalyst chat starts), and **Custom LLM Providers**. The external MCP servers have their own section, [MCP Servers](#section-mcp-servers).

#### Add Provider {#add-custom-provider}

![Add custom provider](../../img/ui_guide/ui-preferences-llm-providers-custom.png "Adding a custom LLM provider")

**Add Provider** opens a form for any OpenAI or Anthropic compatible endpoint:

| Field | Meaning | Example |
|---|---|---|
| **Name** | Name shown in the provider list | `Company LLM` |
| **API URL** | Chat completions endpoint (**Test** checks it) | `https://host:port/v1/chat/completions` |
| **API Token** | Key, if the service needs one | |
| **Model Name** | Model to ask | |
| **Request Timeout (seconds)** | How long to wait for an answer (default 120) | `120` |

**Save changes** in the form saves the provider at once (it does not wait for the page **Save Changes**) and adds it to the list; **Discard** closes the form. Each saved provider has its own **Save changes** and a **Delete** button.

### MCP Servers {#section-mcp-servers}

Pro license. The external MCP servers that give nAnalyst extra tools (before, they were at the end of LLM Providers).

#### Add MCP Server {#add-mcp-server}

![Add MCP server](../../img/ui_guide/ui-preferences-llm-providers-mcp.png "Adding an MCP server")

MCP servers give nAnalyst extra tools. **Add MCP Server** opens a form:

| Field | Meaning | Example |
|---|---|---|
| **Name** | Name of the server | `Inventory` |
| **Server URL** | Streamable HTTP endpoint | `https://host/mcp` |
| **Auth header name** | Name of the header, e.g. Authorization or X-API-Key | `Authorization` |
| **Auth header value** | Value only, e.g. `Bearer <token>`; empty if no login is needed | |
| **Timeout (seconds)** | Wait time for the server | `30` |
| **Enabled** | Switch the server on or off | |

**Test Connection** contacts the server and lists its tools. **Save changes** saves the server at once. For every saved server you can switch its tools on or off: read-only tools are on by default, tools that change something must be enabled one by one. **Delete** removes the server.

### Logging {#section-logging}

![Logging](../../img/ui_guide/ui-preferences-logging.png "Logging section")

**Log level** and switches for the trace log file (**Enable Trace Log**), the HTTP access log, assets log, host pool events log and Active Monitoring log. The file switches need a restart.

### Misc {#section-misc}

![Misc](../../img/ui_guide/ui-preferences-misc.png "Misc section")

- **Connectivity Check**: the URL ntopng uses to test Internet access, and the authentication token of the classification service.
- **Report**: **Throughput Unit** (Bytes or Packets) and **Top-K Heuristic** for long period reports.
- **Flow Table**: **Enable Full Flow Statistics**, the **Begin** column, **Flow Table Time** (Duration or Last Seen) and the order of the probe filter (IP or Name).

### Names {#section-names}

![Names](../../img/ui_guide/ui-preferences-names.png "Names section")

**Host Address**: the name or public IP address used to reach the web interface, used to build external links (e.g. in reports and e-mails). **Instance Name**: name of this ntopng, shown in the subject of e-mail notifications.

### Network Discovery {#section-network-discovery}

![Network Discovery](../../img/ui_guide/ui-preferences-discovery.png "Network Discovery section")

**Network Discovery** (allows running it), **Active Network Discovery** (periodic ARP, mDNS and SSDP scan) with its **Interval** (default 15 minutes), and **Network Discovery Debug**. See [Network Discovery](/ui_guide/monitoring/network_discovery.md).

### Network Interfaces {#section-network-interfaces}

![Network Interfaces](../../img/ui_guide/ui-preferences-ifaces.png "Network Interfaces section")

**Ignored interfaces** (flows from these interfaces are not added to dynamic interfaces) and the switches to use post-NAT destination and source addresses and ports in collected flows.

### OT Protocols {#section-ot-protocols}

![OT Protocols](../../img/ui_guide/ui-preferences-ot-protocols.png "OT Protocols section")

Learning period of the OT/ICS protocols analysis: **IEC60870**, **ModbusTCP** and **S7Comm** (default 6 hours).

### Reports {#section-reports}

![Reports](../../img/ui_guide/ui-preferences-reports.png "Reports section")

Pro license. **Daily Reports Generation** and **Reports Data Retention** (days kept on disk).

### Setup Wizard {#section-setup-wizard}

![Setup Wizard](../../img/ui_guide/ui-preferences-setup-wizard.png "Setup Wizard section")

**Restart Setup Wizard** goes through the setup of interfaces, nProbe, local networks, servers and flows again from the first step. It opens the wizard: do not use it on a working instance unless you want to redo the setup.

### SNMP {#section-snmp}

![SNMP](../../img/ui_guide/ui-preferences-snmp.png "SNMP section")

Pro license. SNMP polling and traps: device timeseries, **SNMP Polling**, number of pollers, default version and community, interface label (alias or name), response timeout, **SNMP Trap Collection** (UDP port 162) and debug. See [SNMP Monitoring](/ui_guide/monitoring/snmp_monitoring.md).

### Telemetry {#section-telemetry}

![Telemetry](../../img/ui_guide/ui-preferences-telemetry.png "Telemetry section")

**Fingerprint Statistics** (local fingerprints and unknown fingerprints database) and **Sites Collection** (database of visited domains, used for classification).

### Timeseries {#section-timeseries}

![Timeseries](../../img/ui_guide/ui-preferences-on-disk-ts.png "Timeseries section")

- **Timeseries Database**: **Timeseries Driver** (ClickHouse or InfluxDB), the driver options (queue and batch sizes, InfluxDB URL, database, user and password, query timeout), **Timeseries Resolution** (1 or 5 minutes) and **Timeseries and Top Talkers Retention** in days (restart). **Download Dashboard** gives a sample Grafana dashboard.
- **What is recorded**: one card each for Interfaces, Local Hosts, MAC Addresses, Flow Exporters, System and Other (networks matrix, observation points, host pools, VLANs, autonomous systems, countries, L7 flows, internals). Recording more timeseries, e.g. one per application, needs more disk space.

### User Authentication {#section-user-authentication}

![User Authentication](../../img/ui_guide/ui-preferences-auth.png "User Authentication section")

**Authenticated Session Duration** (how long a login lasts; applies to new sessions only) and **Authenticated Session Termination at Midnight**. Then one group per login method, each with its switch: **OpenID Connect (SSO)** (issuer, client ID and secret, redirect, scopes, group claims and user attributes), **HTTPS Client Authentication** (X.509 certificate, restart), **LDAP**, **RADIUS**, **HTTP** and **Local Authentication**. The fields of a method appear when its switch is on. The LDAP and RADIUS server fields accept a comma-separated list of servers, tried in order for failover: see [LDAP Authentication](/authentication.md#ldap-authentication) and [RADIUS Authentication](/authentication.md#radius-authentication). See [Manage Users](/ui_guide/admin/manage_users.md).

::: warning
Do not turn off Local Authentication unless another method already works: you could be locked out.
:::

### User Interface {#section-user-interface}

![User Interface](../../img/ui_guide/ui-preferences-gui.png "User Interface section")

- **Web User Interface**: **Auto Logout**, **Theme** (Default, White, Dark: applies at once), **Date Format**, **Maximum Displayed String Length**, **Access Control List** (IP networks allowed or denied to use the GUI), **Interface Name Only**, **Flow Details Side Card** (open flow details in a side panel) and **Index Landing Page**.
- **Menu Entries**: show or hide the **Help** and **Developer** menus and the **Experimental Features** pages.
- **Search Preferences**: what the top bar search looks into (all interfaces, hosts, networks, autonomous systems, SNMP, historical flows, assets and these preferences).

## Data Retention in Detail {#data-retention}

- **Timeseries and top talkers**: retention in days. With RRD timeseries a change applies only to the RRD
  files created after it.
- **Flows/Alerts Data Retention** (ClickHouse, default 30 days): days of raw flows and alerts kept. The check
  runs daily and deletes whole daily partitions older than the limit. Aggregated flows, aggregated ASN data,
  scan reports, Wazuh alerts and the assets journal have their own retention in the same section; aggregated
  flows must be kept longer than raw flows, so when the raw retention reaches the aggregated one, the latter
  is set to raw + 1 day.
- **Flows/Alerts Max Disk Space (GB)** (default 0, off): also limits the ClickHouse database by size. Every day,
  while the database is above the limit, the oldest day of raw flows and alerts is deleted (never the current
  day); the other data keep their own retention. Data is deleted when either limit is reached.
- **Archive Flows Before TTL Deletion**: each day is archived to the archive path before being deleted (see
  [Historical Flows](/flow_dump/clickhouse/historical_flows.md)).

::: info
The disk space limit reads the partition sizes from the ClickHouse `system.parts` table. If the ClickHouse
user of ntopng cannot read it (e.g. `select_from_system_db_requires_grant` is on), the limit is not enforced
and a warning is logged: grant it with `GRANT SELECT ON system.parts TO <ntopng user>;`.
:::

**Index Landing Page** (User Interface section) sets the page opened after login instead of the Traffic
Dashboard, e.g. `/lua/pro/enterprise/snmpdevices_stats.lua` for SNMP.

## Related Pages {#related-pages}

- [Manage Users](/ui_guide/admin/manage_users.md): create the users that log in with the methods set here.
- [Active Monitoring](/ui_guide/monitoring/active_monitoring.md): the checks enabled by the Active Monitoring section.
- [ClickHouse Status](/ui_guide/health/clickhouse_status.md): state of the database used by the retention settings.
