---
title: "Device rules"
description: "This feature needs ntopng Enterprise L and the SNMP timeseries enabled in Preferences. To receive the alerts, the SNMP Device Rules check (Behavioural..."
outline: [2, 3]
lastUpdated: 2026-11-24T15:23:43+01:00
---
# Device rules {#device-rules}

::: info
This feature needs ntopng Enterprise L and the SNMP timeseries enabled in Preferences. To receive the alerts, the *SNMP Device Rules* check (Behavioural Checks, SNMP Devices) must be enabled: the page shows a warning when it is not. The check adds its tags to the alerts; when it is disabled the rules are still evaluated, but no alert is triggered. Only administrators can add, edit or delete the rules.
:::

With the SNMP device rules (SNMP Devices -> Rules tab), ntopng triggers an alert when a metric of an interface of an SNMP device goes above or below a limit you choose. The page works like the Traffic Rules page, but only for SNMP devices.

![SNMP Devices Rules](../../../img/snmp_devices_rules.png "SNMP Devices Rules")

The table lists the rules: what is monitored (device / interface), the measure, when the alert is triggered (e.g. > 5 Gbps), the severity of its alerts and how often the rule is checked. The button of each row edits the rule; the arrow next to it opens the menu with Delete.

Click Add rule to create one. The dialog asks three questions and shows a summary of the rule in plain words:

> - What do you want to monitor: an SNMP device (or all of them) and one of its interfaces (or all of them);
>
> - What should be measured:
>
>   - Traffic, measured as average bandwidth (bits per second during the period), total traffic (bytes exchanged during the period) or change (increase or decrease compared to the previous period, in %);
>   - Errors: the number of interface errors during the period (alert only above the limit);
>   - Port usage: the percentage of the interface speed used during the period (uplink or downlink);
>
> - When should you be alerted: above or below the limit (a whole number, with its unit: Kbps/Mbps/Gbps, KB/MB/GB or %), checked every 5 minutes, hour or day. Each check measures the period that has just ended;
>
> - Severity: the severity of the alerts triggered by the rule (Info, Notice, Warning, Error, Critical or Emergency, default Error). The rules created before this option was available keep triggering Error alerts. The severity is shown in the Severity column of the rules table, in the alerts and is used by the notification policies (e.g. a minimum severity);
>
> - Tags: the tags (see [Tags](/user_interface/shared/settings/tags.md#tags)) added to the alerts of the rule, in addition to the ones of the *SNMP Device Rules* check, and to the issues they open or update: notification policies can then select the alerts of some rules by tag, e.g. to send the alerts of the core switches to the NOC.

For example, "Traffic (total traffic) above 1 GB, checked every 5 minutes" triggers an alert when the interface exchanges more than 1 GB in 5 minutes; "Traffic (change) above 20%, checked every day" triggers it when the traffic of the last day is at least 20% more than the day before.

![Add SNMP Device Rule](../../../img/add_snmp_device_rule.png "Add SNMP Device Rule")

Two rules with the same device, interface, metric, frequency and direction (above/below) cannot exist: the dialog says so when you try to save the second one.

Click *Simulate Notifications* in the rule dialog to see who is notified when the rule triggers an alert, with the severity and the tags selected in the dialog (see [Simulating the Notifications](/user_interface/shared/alerts/available_endpoints.md#notificationsimulation)).

These checks are useful for spotting misbehaving interfaces that instead would not have been noticed otherwise.
