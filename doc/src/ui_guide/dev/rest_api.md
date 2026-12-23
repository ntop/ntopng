---
title: "REST API Explorer: Browse and Test the ntopng REST Endpoints"
description: "Browse every ntopng REST API endpoint, read its parameters and try read-only requests from the web GUI. Automate network monitoring and XDR/SIEM integration."
outline: [2, 3]
---

# REST API {#rest-api}

This page lists every REST endpoint (a web address a script can call to read or change ntopng data) and lets you try it from the browser. It answers "which calls can I use to automate ntopng, and what do they return?".

| | |
|---|---|
| **Menu** | Developer › Documentation › REST API |
| **Tabs** | **REST API** and [MCP](/ui_guide/dev/mcp.md), switched with the tab bar at the top |
| **URL** | `/lua/documentation.lua?page=rest_api` |
| **Available since** | ntopng 6.0 |
| **License** | Community |
| **Requirements** | The Developer menu is available to users with the developer capability (hidden in OEM builds) |

![REST API](../../img/ui_guide/ui-rest_api.png "REST API, endpoint list and counters")

## What You See {#what-you-see}

The page has two columns.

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

## What You Can Do With It {#what-you-can-do}

- Find an endpoint: type part of its path, summary or category in the search box (e.g. `interfaces`).
- Try a read-only call: select a **GET** endpoint, fill the parameters and press **Send**.
- Build a script: press **Copy curl** to get the matching `curl` command, then replace the password placeholder.
- Share an endpoint: the address of the page keeps the selected endpoint, so a link opens the page with it selected.

## Search and Filters {#filters}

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

### Groups {#groups}

![Open group](../../img/ui_guide/ui-rest_api-group.png "An open group")

Click a group title to open or close it. The Undocumented group is always last.

## Endpoint Panel {#endpoint-panel}

![Endpoint](../../img/ui_guide/ui-rest_api-endpoint.png "A GET endpoint selected")

Click an endpoint to open its panel on the right: method, path, summary, description and **Parameters**. If the endpoint is not installed, a red box says so.

### Parameters {#parameters}

![Parameters](../../img/ui_guide/ui-rest_api-params.png "Parameters and the Copy curl confirmation")

Each parameter shows its name, a description, its type and a red star when it is required. Lists of allowed values appear as a menu. The interface id (`ifid`) starts with the current interface. For an undocumented endpoint you add the parameters yourself with **Add Parameter** (a name and a value, **x** removes a row), and for a POST also a **JSON Body**.

### Send, Copy curl and Reset {#buttons}

Send
: Runs the request with your session and shows the answer.

Copy curl
: Copies the equivalent `curl` command to the clipboard (a **Copied!** tip appears). It uses `-u user:<password>` that you must fill in.

Reset
: Puts the form back to its starting values and clears the answer.

### Response {#response}

![Response](../../img/ui_guide/ui-rest_api-response.png "Response of the interfaces endpoint")

After **Send** you see the HTTP status, the ntopng result code (green when 0), the time, the size, the formatted answer and a **Copy Response** link. Answers over 512 KB are cut for display (**Copy Response** still copies all of it). A network error or an invalid JSON body shows a red message instead.

### POST Endpoints {#post}

![POST endpoint](../../img/ui_guide/ui-rest_api-post.png "A POST endpoint with its warning")

POST endpoints show a yellow warning: the request runs for real and can change the configuration or delete data.

::: warning
**Send** on a POST endpoint executes the change at once, with no confirmation. Try POST calls only on a test system.
:::

## Related Pages {#related-pages}
- [REST API (user guide)](/ui_guide/dev/rest_api.md): how the API works and how to authenticate with tokens.
- [RESTful API v2](/api/rest/api_v2.md): the full written specification.
