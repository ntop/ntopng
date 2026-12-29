---
title: "Documentation: REST API Explorer and MCP Tools of ntopng"
description: "Browse and try the ntopng REST API endpoints, and list the MCP (Model Context Protocol) tools for AI assistants, to automate network monitoring and SIEM integration."
outline: [2, 3]
---

# Documentation {#documentation}

This page describes the two ways a program can use ntopng, with one tab each: the **REST API**, for scripts and integrations, and **MCP**, for AI assistants.

| | |
|---|---|
| **Menu** | Developer › Documentation |
| **URL** | `/lua/documentation.lua` |
| **Available since** | ntopng 6.0 (**MCP** tab since 7.1) |
| **License** | Community; the **MCP** tab needs Enterprise M or higher |
| **Requirements** | The Developer menu is available to users with the developer capability (hidden in OEM builds); the MCP server itself is for administrators |

## REST API Tab {#tab-rest-api}

This tab lists every REST endpoint (a web address a script can call to read or change ntopng data) and lets you try it from the browser. It answers "which calls can I use to automate ntopng, and what do they return?".

![REST API](../../img/ui_guide/ui-rest_api.png "REST API, endpoint list and counters")

### What You See {#what-you-see}

The tab has two columns.

**Left: the endpoint list.**

- A search box, a method filter (**All**, **GET**, **POST**), a category menu and the **Show Undocumented** switch.
- A counter such as "777 of 777 endpoints" (shown / total).
- The endpoints, grouped by category. Each group is closed at start and shows how many endpoints it has. Each row shows the method (GET reads data, POST changes it), the path and a one-line summary.

**Right: the selected endpoint.** At first it shows three counters and the hint "Select an endpoint to see its parameters and try it."

Documented
: Endpoints described in the API specification, with their parameters.

Undocumented
: Endpoints installed in this ntopng but missing from the specification. You can still try them, adding the parameters by hand. The endpoints used only by the ntopng pages are not listed.

Not Installed
: Endpoints in the specification that this ntopng does not have (removed, renamed, or only in another edition). They show a red **Not Installed** badge in the list.

### What You Can Do With It {#what-you-can-do}

- Find an endpoint: type part of its path, summary or category in the search box (e.g. `interfaces`).
- Try a read-only call: select a **GET** endpoint, fill the parameters and press **Send**.
- Build a script: press **Copy curl** to get the matching `curl` command, then replace the password placeholder.
- Share an endpoint: the address of the page keeps the selected endpoint, so a link opens the page with it selected.

### Search and Filters {#filters}

![Search](../../img/ui_guide/ui-rest_api-search.png "Search for version")

Search
: Matches the path, the summary and the category. While you search, all the matching groups open. Use the **x** to clear the box.

![Method and category filters](../../img/ui_guide/ui-rest_api-get-filter.png "GET filter and the category menu")

Method filter
: **All**, **GET** (read only) or **POST** (changes data).

Category
: A searchable menu of all the categories. Choosing one shows only that category, open.

License
: Choose your license to see only the endpoints you can use with it (the ones of your edition and of the lower ones). The selected endpoint shows its license as a badge.

Data
: **Live** endpoints read the data in memory of the interfaces (active hosts and flows); **Historical** ones read the data stored in ClickHouse and need it. The selected endpoint shows it as a badge.

Show Undocumented
: On by default. Turn it off to hide the endpoints that are not in the specification.

#### Groups {#groups}

![Open group](../../img/ui_guide/ui-rest_api-group.png "An open group")

Click a group title to open or close it. The Undocumented group is always last.

### Endpoint Panel {#endpoint-panel}

![Endpoint](../../img/ui_guide/ui-rest_api-endpoint.png "A GET endpoint selected")

Click an endpoint to open its panel on the right: method, path, summary, description and **Parameters**. If the endpoint is not installed, a red box says so.

#### Parameters {#parameters}

![Parameters](../../img/ui_guide/ui-rest_api-params.png "Parameters and the Copy curl confirmation")

Each parameter shows its name, a description, its type and a red star when it is required. Lists of allowed values appear as a menu. The interface id (`ifid`) starts with the current interface. For an undocumented endpoint you add the parameters yourself with **Add Parameter** (a name and a value, **x** removes a row), and for a POST also a **JSON Body**.

#### Send, Copy curl and Reset {#buttons}

Send
: Runs the request with your session and shows the answer.

Copy curl
: Copies the equivalent `curl` command to the clipboard (a **Copied!** tip appears). It uses `-u user:<password>` that you must fill in.

Reset
: Puts the form back to its starting values and clears the answer.

#### Response {#response}

![Response](../../img/ui_guide/ui-rest_api-response.png "Response of the interfaces endpoint")

After **Send** you see the HTTP status, the ntopng result code (green when 0), the time, the size, the formatted answer and a **Copy Response** link. Answers over 512 KB are cut for display (**Copy Response** still copies all of it). A network error or an invalid JSON body shows a red message instead.

#### POST Endpoints {#post}

![POST endpoint](../../img/ui_guide/ui-rest_api-post.png "A POST endpoint with its warning")

POST endpoints show a yellow warning: the request runs for real and can change the configuration or delete data.

::: warning
**Send** on a POST endpoint executes the change at once, with no confirmation. Try POST calls only on a test system.
:::

## MCP Tab {#tab-mcp}

This tab (`/lua/documentation.lua?page=mcp`) lists the tools that the ntopng MCP server gives to AI assistants (Claude, ChatGPT and other MCP clients). MCP (Model Context Protocol) is a standard way for an AI assistant to call a program. It answers "what can an assistant read from ntopng, and with which parameters?".

![MCP](../../img/ui_guide/ui-mcp.png "MCP, the tools of the ntopng MCP server")

### What You See {#mcp-what-you-see}

The tab has two columns, like the REST API one.

**Left: the tool list.**

- A search box: type part of a tool name or description.
- A counter such as "54 of 54 tools" (shown / total).
- The tools, grouped by license: **Community**, **Enterprise M**, **Enterprise L**, **Enterprise XL**. Each group is closed at start and shows how many tools it has; click a group to open it. While you search, all groups open. Each row shows the tool name and its description.

**Right: the selected tool.** At first it shows how to connect:

MCP endpoint
: The address of the server (`/lua/rest/v2/exec/llm/mcp.lua` on your ntopng). It speaks MCP over HTTP (version 2025-03-26).

Authentication
: HTTP Basic (user and password) or a Token (an API token) of an administrator.

### Tool Details {#tool-details}

![Tool details](../../img/ui_guide/ui-mcp-tool.png "A tool with its badges and parameters")

Click a tool to see:

- **Name and description**: what the tool does. The description is what the assistant reads to decide when to use it.
- **Badges**: the license that includes the tool; **Read-only** (the tool only reads data) or **Write** (it can change the configuration); **Artifact** (it also returns a chart or map); **ClickHouse** (it needs flows stored in ClickHouse).
- **Parameters**: a table with the name, the type and the description of each input. A red `*` marks a required parameter.

### What You Can Do With It {#mcp-what-you-can-do}

- Check which tools your license gives to an assistant, e.g. open **Enterprise XL** to see the most advanced ones.
- Find the write tools before you connect an assistant: only give it access if you accept that it can change the configuration.
- Copy the endpoint and the parameter names to set up your own MCP client or script.

The tools shown are the ones this ntopng can run: the nAnalyst tools of a higher license are not listed.

## Related Pages {#related-pages}

- [RESTful API](/api/rest/index.md): how to authenticate, the full written specification and examples.
- [nAnalyst MCP Server](/nanalyst/mcp_server.md): how to connect an assistant to ntopng.
