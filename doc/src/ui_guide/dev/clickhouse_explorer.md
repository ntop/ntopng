---
title: "ClickHouse Explorer: Run SQL Queries on Your Network Traffic Database"
description: "Run read-only SQL queries on the ClickHouse database of ntopng to analyze flows, alerts and assets from NetFlow/IPFIX/sFlow collection and DPI."
outline: [2, 3]
---

# ClickHouse Explorer {#clickhouse-explorer}

Run read-only SQL queries (SELECT) on the ClickHouse database where ntopng stores flows (connections between two hosts), alerts and assets. It answers questions the standard pages do not, e.g. "how many flows are stored?" or "which flows moved the most bytes?".

| | |
|---|---|
| **Menu** | Developer › ClickHouse Explorer |
| **URL** | `/lua/pro/admin/clickhouse_explorer.lua` |
| **Available since** | ntopng 7.2 |
| **License** | Enterprise XL |
| **Requirements** | Administrator user; flows dump to ClickHouse enabled (`-F clickhouse`); experimental features enabled in the Developer menu preferences |

::: info
The page is for administrators and works only from the web interface: it cannot be used with API tokens. Only SELECT statements are executed, so the database cannot be changed from here.
:::

![ClickHouse Explorer](../../img/ui_guide/ui-clickhouse_explorer.png "ClickHouse Explorer")

## What You See {#what-you-see}

The page has two cards.

**Table and columns** (top card):

| Element | Meaning |
|---|---|
| **Table** | The database table to explore. `flows` is selected at start. |
| Table summary | Table engine, number of rows and size on disk, e.g. `MergeTree, 2.9 M rows, 329.46 MB`. |
| **Filter columns** | Search box that keeps only the columns whose name contains the text. |
| Column list | One box per column, with the column name and its data type (e.g. `UInt32`, `String`, `DateTime`). |

**SQL Query** (bottom card):

| Element | Meaning |
|---|---|
| **SQL Query** | Text box with the query. At start it holds `SELECT * FROM flows LIMIT 100`. |
| **Max rows** | Maximum number of rows returned: 100, 1 K, 5 K or 10 K (default 1 K). |
| Result badge | After a run: rows returned and time taken, e.g. `10 rows in 68 ms`. |
| **Preview table** | Shows the first 100 rows of the selected table. |
| **Run** | Executes the query. |
| Results table | The rows returned, see below. |

## What You Can Do With It {#what-you-can-do}
- Count stored data: run `SELECT count() AS total_flows FROM flows`.
- Find the biggest flows: select the columns you need and sort the result by clicking a column title (numbers sort as numbers).
- Look inside a table: pick it in **Table** and press **Preview table**.
- Build a query without typing column names: click the column boxes.
- Search inside the rows returned with the **Search** box of the results.

## Actions {#actions}

### Select a Table {#select-table}

![Table list](../../img/ui_guide/ui-clickhouse_explorer-tables.png "Table list")

Open the **Table** menu, type to search, and pick a table (flows, alert tables, `flow_alerts_view`...). The page loads its columns, shows its summary and replaces the query with `SELECT * FROM <table> LIMIT 100`. It does not run the query.

### Filter and Add Columns {#filter-columns}

![Filter columns](../../img/ui_guide/ui-clickhouse_explorer-filter-columns.png "Filter columns")

Type in **Filter columns** to narrow the list (e.g. `ADDR` shows the 6 address columns). Click a column box to write its name in the query at the cursor position. The data type tells how to read the value: `UInt32` columns with ADDR in the name are IPv4 addresses and are shown in dotted form in the results.

### Write and Run a Query {#run-query}

![A query and its result](../../img/ui_guide/ui-clickhouse_explorer-query.png "A query and its result")

Type a SELECT query in **SQL Query** and press **Run**, or press Ctrl+Enter. The result badge shows rows and time. **Max rows** caps the rows returned even when the query has no LIMIT. Anything that is not a SELECT is refused and an error message is shown.

### Results Table {#results}

![Query results](../../img/ui_guide/ui-clickhouse_explorer-results.png "Query results")

The columns of the table are the ones of the query. Click a title to sort. Date columns are shown as date and time, IPv4 address columns in dotted form. Above the table you can change the rows per page, choose the visible columns, reload the table and search the rows. When the query returns nothing, the page shows "No Data Found".

### Preview Table {#preview-table}

![Preview of the flows table](../../img/ui_guide/ui-clickhouse_explorer-preview.png "Preview of the flows table")

**Preview table** resets the query to `SELECT * FROM <table> LIMIT 100` for the selected table and runs it at once. It is disabled until a table is selected.

::: warning
Queries on large tables (millions of rows) with many columns can take long and load the database: keep a LIMIT and select only the columns you need.
:::

## Related Pages {#related-pages}
- [Catalog](/ui_guide/dev/catalog.md): the other page of the Developer › Internals group.
