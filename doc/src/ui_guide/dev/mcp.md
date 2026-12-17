---
title: "MCP: Connect AI Assistants to ntopng (Model Context Protocol Tools)"
description: "List the tools of the ntopng MCP (Model Context Protocol) server, with their parameters and annotations, to let AI assistants query your network monitoring data."
outline: [2, 3]
---

# MCP {#mcp}

This page lists the tools that the ntopng MCP server gives to AI assistants (Claude, ChatGPT and other MCP clients). MCP (Model Context Protocol) is a standard way for an AI assistant to call a program. It answers "what can an assistant read from ntopng, and with which parameters?".

| | |
|---|---|
| **Menu** | Developer › Documentation › MCP |
| **URL** | `/lua/documentation.lua?page=mcp` |
| **Available since** | ntopng 7.1 |
| **License** | Community; the nAnalyst tools need Enterprise M or higher |
| **Requirements** | The Developer menu is available to users with the developer capability (hidden in OEM builds); the MCP endpoint itself is for administrators |

![MCP](../../img/ui_guide/ui-mcp.png "MCP, the tools of the ntopng MCP server")

## What You See {#what-you-see}

The page is the **MCP** tab of Developer › Documentation (the other tab is [REST API](/ui_guide/dev/rest_api.md); the MCP tab shows only with Enterprise M or higher). It has two columns, like the [REST API](/ui_guide/dev/rest_api.md) page.

**Left: the tool list.**

- A search box: type part of a tool name or description.
- A counter such as "54 of 54 tools" (shown / total).
- The tools, grouped by license: **Community**, **Enterprise M**, **Enterprise L**, **Enterprise XL**. Each group is closed at start and shows how many tools it has; click a group to open it. While you search, all groups open. Each row shows the tool name and its description.

**Right: the selected tool.** At first it shows how to connect:

MCP endpoint
: The address of the server (`/lua/rest/v2/exec/llm/mcp.lua` on your ntopng). It speaks MCP over HTTP (version 2025-03-26).

Authentication
: HTTP Basic (user and password) or a Token (an API token) of an administrator.

## Tool Details {#tool-details}

![Tool details](../../img/ui_guide/ui-mcp-tool.png "A tool with its badges and parameters")

Click a tool to see:

- **Name and description**: what the tool does. The description is what the assistant reads to decide when to use it.
- **Badges**: the license that includes the tool; **Read-only** (the tool only reads data) or **Write** (it can change the configuration); **Artifact** (it also returns a chart or map); **ClickHouse** (it needs flows stored in ClickHouse).
- **Parameters**: a table with the name, the type and the description of each input. A red `*` marks a required parameter.

## What You Can Do With It {#what-you-can-do}

- Check which tools your license gives to an assistant, e.g. open **Enterprise XL** to see the most advanced ones.
- Find the write tools before you connect an assistant: only give it access if you accept that it can change the configuration.
- Copy the endpoint and the parameter names to set up your own MCP client or script.

The tools shown are the ones this ntopng can run: the nAnalyst tools of a higher license are not listed.

## Related Pages {#related-pages}

- [REST API](/ui_guide/dev/rest_api.md): the REST endpoints, to try requests from the browser.
- [nAnalyst MCP Server](/nanalyst/mcp_server.md): how to connect an assistant to ntopng.
