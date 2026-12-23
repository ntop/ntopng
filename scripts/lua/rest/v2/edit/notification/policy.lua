--
-- (C) 2026 - ntop.org
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/notifications/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path

--
-- Edit a notification policy (same params as add/notification/policy.lua, plus policy_id).
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"policy_id":1,"policy_name":"<policy_name>","policy_notifications_type":"<policy_notifications_type>"}' http://localhost:3000/lua/rest/v2/edit/notification/policy.lua
--
-- Params (POST JSON body):
--   policy_id                  integer  required  Policy id
--   policy_name                string   required  Policy name (unique)
--   policy_enabled             boolean            false: the policy delivers nothing (default: true)
--   policy_notifications_type  string   required  What the policy delivers: alerts, reports, active_scans, wazuh_alerts (Enterprise M+), issues (Enterprise XXL+ with the issues enabled)
--   policy_minimum_severity    integer            Minimum severity id (default: notice)
--   policy_check_categories    string             Comma-separated alert category ids (empty: all)
--   policy_host_pools          string             Comma-separated host pool ids (empty: all)
--   policy_am_hosts            string             Comma-separated active monitoring host keys (empty: all)
--   policy_labels              string             Comma-separated tag ids, at least one on the alert (empty: all)
--   policy_wazuh_agents        string             Wazuh alerts only: comma-separated names or IP addresses of the Wazuh agents (empty: all)
--   policy_wazuh_min_level     integer            Wazuh alerts only: minimum Wazuh level, 0-16 (default: 0, all)
--   policy_recipients          string             Comma-separated recipient ids (builtin recipient excluded)
--

-- lua_utils: the validation of the recipients loads the channel modules, which require it
require "lua_utils"
local rest_utils = require "rest_utils"

if not isAdministrator() then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

local notification_policies = require "notification_policies"
local recipients_rest_utils = require "recipients_rest_utils"

local policy_id = tonumber(_POST["policy_id"])
local res = notification_policies.edit_policy(policy_id, recipients_rest_utils.parse_policy(_POST))

if res.status ~= "OK" then
   rest_utils.answer(rest_utils.consts.err.invalid_args, res.error)
   return
end

rest_utils.answer(rest_utils.consts.success.ok, { policy_id = policy_id })
