--
-- (C) 2026 - ntop.org
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/notifications/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path

--
-- Simulate the alerts raised by a check, an ACL, a traffic rule, an SNMP device rule, an active
-- monitoring measurement or an AI policy, with the (not necessarily saved)
-- values of its dialog: stored or not, matching notification policies and notified recipients.
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"simulation_source":"check"}' http://localhost:3000/lua/rest/v2/exec/notification/simulate.lua
--
-- Params (POST JSON body):
--   simulation_source     string   required  What raises the alerts
--   check_subdir          string             check: check family (e.g. host, flow)
--   script_key            string             check: check key
--   JSON                  string             check: hooks configuration of the dialog (as set/checks/check_config.lua), the saved one when missing
--   tag_ids               string             check, am: comma separated tag ids of the dialog, the saved ones when missing; traffic_rule, snmp_rule: tag ids of the rule (added to the ones of the check)
--   ifid                  integer            traffic_rule, snmp_rule: interface id (host pools of the hosts)
--   rule_type             string             traffic_rule: rule type (Host, interface, CIDR, host_pool, vlan, profiles, asn, exporter)
--   rule_target           string             traffic_rule: rule target (* for any host)
--   snmp_device           string             snmp_rule: SNMP device IP, or all
--   severity_id           integer            traffic_rule, snmp_rule: severity of the alerts of the rule (default 5 = Error)
--   am_host               string             am: measured host
--   measurement           string             am: measurement (e.g. icmp)
--   custom_score          integer            ai_policy: alert score
--   wazuh_rule_immediate  string             wazuh_rule: 1 sent immediately, 0 batched digest
--

require "lua_utils"
local rest_utils = require "rest_utils"

if not isAdministrator() then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

-- Interface of the host pools of the hosts (traffic rules) and SNMP devices
if not isEmptyString(_POST["ifid"]) then
   interface.select(tostring(_POST["ifid"]))
end

local notification_simulation = require "notification_simulation"

local res = notification_simulation.simulate(_POST["simulation_source"], _POST)

if not res then
   rest_utils.answer(rest_utils.consts.err.invalid_args)
   return
end

rest_utils.answer(rest_utils.consts.success.ok, res)
