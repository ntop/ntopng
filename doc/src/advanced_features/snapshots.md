---
title: "Snapshots"
description: "ntopng can save and manage one or many snapshots of charts filters. This feature is available only from Enterprise M license."
outline: [2, 3]
lastUpdated: 2023-10-06T15:20:07+00:00
---

<a id="managesnapshots"></a>

# Snapshots {#snapshots}

ntopng can save and manage one or many snapshots of charts filters.

::: info
This feature is available only from Enterprise M license.
:::

It is possible to use the Snapshot feature on the Alerts and Historical charts.

To open the snapshots, select **Actions › Manage Snapshots** in the toolbar, next to the time range.

![Manage Snapshots in the Actions menu](../img/advanced_features_snapshot_icon.png "Manage Snapshots in the Actions menu")

The Manage Snapshots dialog opens.

![ntopng Add Snapshot](../img/advanced_features_add_snapshot.png "ntopng Add Snapshot")

The first tab saves the current filters and time range under a name of your choice.

![ntopng Manage Snapshots](../img/advanced_features_manage_snapshots.png "ntopng Manage Snapshots")

With the Snapshot feature on the "Manage Snapshots" tab it's possible to restore one of the many snapshots created.
It's possible to choose the time interval to be applied to the snapshot.
If the "Apply current time interval XX/XX/XXXX XX:XX - YY/YY/YYYY YY:YY" flag isn't set, ntopng is going to restore filters using the same time interval set when the snapshot was created. Otherwise ntopng applies the filters of the snapshot on the current time interval selected.
Finally with the Snapshot feature is possible to delete one or all of the snapshots saved.
