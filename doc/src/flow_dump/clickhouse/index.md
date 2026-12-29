---
title: "ClickHouse (Flow Dump)"
description: "ntopng (Enterprise M or better license is required) for using ClickHouse to store historical flows and alerts. Enterprise XL instead is required for using..."
outline: [2, 3]
lastUpdated: 2026-01-19T08:51:19+01:00
---

<a id="clickhouse"></a>

# ClickHouse (Flow Dump) {#clickhouse-flow-dump}

ntopng (Enterprise M or better license is required) for using ClickHouse to store historical flows and alerts. Enterprise XL instead is required for using aggregated flow and other advanced features.

::: warning
ClickHouse support is not available on Windows.
:::

- [Installation](/flow_dump/clickhouse/installation.md)
  - [FreeBSD Notes](/flow_dump/clickhouse/installation.md#freebsd-notes)
  - [Cluster Configuration](/flow_dump/clickhouse/installation.md#cluster-configuration)
  - [ClickHouse Cloud](/flow_dump/clickhouse/installation.md#clickhouse-cloud)
  - [ClickHouse Tuning](/flow_dump/clickhouse/installation.md#clickhouse-tuning)
- [Connect to ClickHouse](/flow_dump/clickhouse/clickhouse.md)
  - [Example](/flow_dump/clickhouse/clickhouse.md#example)
  - [What's Stored in ClickHouse](/flow_dump/clickhouse/clickhouse.md#what-s-stored-in-clickhouse)
  - [TLS Connection](/flow_dump/clickhouse/clickhouse.md#tls-connection)
  - [Securing the Connection in ClickHouse Cloud](/flow_dump/clickhouse/clickhouse.md#securing-the-connection-in-clickhouse-cloud)
  - [Server Certificate Verification](/flow_dump/clickhouse/clickhouse.md#server-certificate-verification)
  - [Mutual TLS (mTLS)](/flow_dump/clickhouse/clickhouse.md#mutual-tls-mtls)
  - [Strict Startup](/flow_dump/clickhouse/clickhouse.md#strict-startup)
- [ClickHouse DB Schema](/flow_dump/clickhouse/clickhouse_schema.md)

Once the flows are stored, see:

- [Historical Flows](/ui_guide/flows/db_explorer.md): search, [custom queries](/ui_guide/flows/db_explorer.md#custom-queries), [aggregated flows](/ui_guide/flows/db_explorer.md#aggregated-flows), [data retention](/ui_guide/flows/db_explorer.md#data-retention) and [archive](/ui_guide/flows/db_explorer.md#historical-flows-archive-for-compliance)
- [Traffic Report](/ui_guide/dashboard/traffic_report.md): reports on demand and [automatic reports](/ui_guide/dashboard/traffic_report.md#automatic-reports-and-notifications)
