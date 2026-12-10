---
title: "MITRE ATT&CK Classification of ntopng Alerts"
description: "How ntopng maps its security alerts to MITRE ATT&CK IDs, tactics and techniques, and where to see them: Security Report, Alerts Explorer, Issues and alert details."
outline: [2, 3]
lastUpdated: 2025-02-12T16:12:50+01:00
---
# Mitre Classification {#mitre-classification}

ntopng offers in-depth insights into network performance and security, in fact
one of its powerful features is the ability to detect and trigger alerts related
to network security issues. These alerts are mapped to the MITRE ATT&CK framework,
a globally recognized knowledge base of adversary tactics and techniques.
This integration enhances ntopng providing a structured understanding of the nature
of these threats by associating them with specific MITRE ATT&CK IDs.
This section outlines how ntopng integrates with the MITRE ATT&CK framework and how
users can navigate and interpret the related data within ntopng.

## Mitre ATT&CK Framework Integration {#mitre-att-ck-framework-integration}

The MITRE ATT&CK framework is a curated knowledge base and model for cyber adversary
behavior, including a comprehensive matrix of tactics, techniques, and procedures
that adversaries use. By mapping security alerts to specific ATT&CK IDs, ntopng
allows users to understand the context of each alert in terms of the adversary's
behavior and goals:

- Each security alert in ntopng is associated with a specific MITRE ATT&CK ID,
  providing context about the tactics and techniques used in the attack.
- Improved Incident Response: by understanding the ATT&CK ID associated with an alert,
  security teams can prioritize and respond more effectively based on the severity
  and nature of the threat.
- Comprehensive Security Reports: ntopng offers visual representations of the most
  common MITRE attacks, tactics, and techniques through a Security Report, allowing
  for a quick overview of the security landscape.

## Security Report {#security-report}

The **Security Report** template of the [Traffic Report](/ui_guide/dashboard/traffic_report.md#report-templates)
(Dashboard › Traffic Report) charts the top MITRE ATT&CK attacks (IDs), tactics and techniques of flow and host
alerts in the selected period, next to the hosts with most alerts.

![Security Report](../img/ui_guide/ui-traffic_report-security.png "Security Report template of the Traffic Report")

## Alerts Explorer {#alerts-explorer}

In the [Alerts Explorer](/ui_guide/alerts/alerts_list.md), flow and host alerts show their **Mitre ID**,
**Mitre Tactic** and **Mitre Technique** columns (hide or show them with Visible Columns). To focus on a kind of
threat:

- click a value of those columns, or open **Top Mitre Tactics**, to filter the alerts on it;
- choose **Mitre Attacks**, **Mitre Tactics** or **Mitre Techniques** in the query menu (Enterprise L) to count
  the alerts per ATT&CK ID, tactic or technique.

![Alerts counted per MITRE tactic](../img/ui_guide/ui-alerts_list-mitre-tactics.png "Flow tab with the Mitre Tactics query: alerts counted per tactic (the empty row: alerts without a MITRE mapping); the magnifier lists the alerts of that tactic")

[Issues](/ui_guide/alerts/issues.md) (Enterprise XXL) can also be grouped **By MITRE Tactic**, to follow the
stages of an attack.

## Alert Details {#alert-details}

The [details of an alert](/ui_guide/details/alert_details.md) list each detected issue of the flow with its
**Mitre Att&ck** ID and tactic.

![MITRE ATT&CK column in the alert details](../img/ui_guide/ui-alert_details.png "Detected Issues with their MITRE ATT&CK ID and tactic")
