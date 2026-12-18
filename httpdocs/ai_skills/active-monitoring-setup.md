---
name: active-monitoring-setup
description: Set up active monitoring (periodic ping, HTTP or DNS checks) for a host: discover the scripts, infer defaults, confirm, add. Load it for any active monitoring request.
version: 1
---

# Active monitoring setup

Outcome: one new active monitoring check, created with valid parameters.

1. Call `list_available_active_monitoring_scripts`: it gives the valid measurement keys, thresholds, granularities and host constraints.
2. Call `list_enabled_active_monitoring_scripts` to see what already exists for the host. If the same check exists, say so and stop.
3. Infer what you can from the output, do not ask for it:
   - threshold: `default_threshold` of the script.
   - granularity: the finest one unless the user chose.
   - ifid: when only one pingable interface exists, use it.
4. Ask only for what cannot be inferred. If the check uses http or https, the user must say which.
5. Confirm with the user when anything is ambiguous, then call `add_active_monitoring_script`. Check before: the measurement key is in the available list, the threshold is in range, the granularity is allowed.
6. Answer with the host, the measurement, the threshold and the granularity that were configured.

Do not call `add_active_monitoring_script` with guessed parameters.
