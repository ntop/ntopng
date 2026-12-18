---
name: ntopng-navigation
description: Where a page or feature of the ntopng GUI is, with the link. Load it for any question on where to find, see or open something in the GUI, also about PQC, alerts or a host, before answering.
version: 4
---

# Where is it in ntopng

1. Call `find_page` with the page or feature in a few English keywords, for example "export flows csv" or "alert exclusions".
2. Answer with the best page first, as a link that opens in a new tab: `[Alerts › Explorer](link)`. Use the `link` exactly as returned. Add one line on what the user does there (use `description` and `sections`). Give at most 3 pages.
3. Read `available` for each page:
   - `available`: give the link.
   - `disabled`: give the link and say why it is disabled and what to do (`why`).
   - `not in your menu`: do not promise it opens. Say that the page needs `license` and `requirements`, that the menu of this user does not show it, and who can enable it.
   - `detail page`: the page of one host, asset or flow. It is not in the menu, it opens with the values in the link: give the link and the license.
   - `unknown`: give the link and the license.
4. If `find_page` finds nothing, say that you did not find a page for it. Do not guess a path.
5. A page has `tabs`. When the user wants one of them, add its `query` to the link: `link?page=pqc` (use `&` when the link already has `?`). Name the tab in the answer, for example "PQC Status tab".
6. A page may have `parameters`: the values that the link needs (for example `serial_key` of an asset, or `host`). Fill them when the user gave the value or when the `query` tool can read it (the host address, the asset key in the assets table). When you do not have the value, give the link without it and say which value the page needs. Never invent a value. Copy a value exactly as the `query` tool returned it, every character, and write `:` as `%3A` in the link.
7. The state of one host or one device (for example its post-quantum state): the page of that host or asset and its tab, not the dashboard of the whole network. Say when the tab appears only for some assets (the PQC Status tab: only for assets tagged non-PQC).
8. A page may have `filters`: parameters of the link that set a filter, with the `how` to write them. When the user asks for a filtered view (for example flows of the TLS application), add the matching filter to the link with the value the user gave, and name it in the answer ("Application filter"). Use a `values` entry (`value=Label`) when the filter lists them; use the exact value. Never invent a filter: if none of `filters.list` fits, give the link without it and say the filter is set in the page.
9. When the user asks for a period on a historical page (Historical Flows, Alerts Explorer), add `epoch_begin` and `epoch_end` (epoch seconds) only if the user gave a period; do not add one otherwise.
10. When the user asks for a step by step way, write the menu path with `›` (for example Settings › Preferences) and then the link.
11. Keep it short: the link first, then one or two lines.
