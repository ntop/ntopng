--
-- (C) 2026 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/notifications/?.lua;" .. package.path

--
-- Context of the Notifications SPA page (page-notifications.vue): channel types with their
-- params, policy types and filter options, shell scripts. Only raw values (i18n keys, no labels).
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/notification/page_context.lua"
--
-- Params (GET query): none
--

-- lua_utils (~14 ms) is loaded anyway: endpoints.get_types() loads the channel modules
-- (notifications/endpoints/*.lua), which require it
require "lua_utils"
local rest_utils = require "rest_utils"

if not isAdministrator() then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

local endpoints = require "endpoints"
local recipients = require "recipients"
local alert_severities = require "alert_severities"
local alert_categories = require "alert_categories"
local am_utils = require "am_utils"
local host_pools = require "host_pools":create()
local tag_badge_utils = require "tag_badge_utils"

local function params_list(params)
   local res = {}
   for _, param in ipairs(params or {}) do
      if param.param_name then
         res[#res + 1] = { name = param.param_name, optional = param.optional or false }
      end
   end
   return res
end

-- Channel types (builtin DB store excluded: it can not be created)
local types = {}
for key, endpoint in pairsByKeys(endpoints.get_types(true --[[ exclude builtin ]])) do
   types[#types + 1] = {
      key = key,
      name = endpoint.name,
      endpoint_params = params_list(endpoint.endpoint_params),
      recipient_params = params_list(endpoint.recipient_params),
   }
end

local severities = {}
for key, severity in pairs(alert_severities) do
   severities[#severities + 1] = { id = severity.severity_id, key = key }
end
table.sort(severities, function(a, b) return a.id < b.id end)

local categories = {}
for _, category in pairs(alert_categories) do
   categories[#categories + 1] = { id = category.id, i18n_title = category.i18n_title }
end
table.sort(categories, function(a, b) return a.id < b.id end)

local available_types = recipients.get_notification_types()
local notification_types = {}
for key in pairsByKeys(available_types) do
   notification_types[#notification_types + 1] = key
end

local pools = {}
for _, pool in pairs(host_pools:get_all_pools()) do
   pools[#pools + 1] = { id = pool.pool_id, name = pool.name }
end
table.sort(pools, function(a, b) return a.id < b.id end)

local am_hosts = {}
for key, am_host in pairsByKeys(am_utils.getHosts()) do
   local m_info = am_utils.getMeasurementInfo(am_host.measurement)
   am_hosts[#am_hosts + 1] = {
      id = key,
      label = am_host.label,
      measurement_i18n = m_info and m_info.i18n_label or nil,
   }
end

local tags = {}
for _, tag in ipairs(tag_badge_utils.getTags()) do
   tags[#tags + 1] = { id = tag.id, name = tag.name, color = tag.color }
end

-- Wazuh agents of the stored Wazuh alerts (any time, by name, at most the largest page of
-- getAgents), to filter the Wazuh Alerts policies: the others can be typed by IP address
local MAX_WAZUH_AGENTS = 500
local wazuh_agents = {}
if available_types.wazuh_alerts and hasClickHouseSupport() then
   package.path = dirs.installdir .. "/pro/scripts/lua/modules/?.lua;" .. package.path
   local wazuh_alert_config_utils = require "wazuh_alert_config_utils"

   if wazuh_alert_config_utils.isAvailable() then
      wazuh_agents = wazuh_alert_config_utils.getAgents(0, MAX_WAZUH_AGENTS, "agent_name", "asc")
   end
end

-- Scripts the Shell channel can run (same folders as shell.runScript)
local shell_scripts = {}
for _, dir in ipairs({ "/usr/share/ntopng/scripts/shell/", dirs.installdir .. "/scripts/shell/" }) do
   for name in pairsByKeys(ntop.readdir(dir) or {}) do
      if name:match("%.sh$") or name:match("%.py$") then
         shell_scripts[#shell_scripts + 1] = name
      end
   end
end

rest_utils.answer(rest_utils.consts.success.ok, {
   types = types,
   severities = severities,
   categories = categories,
   -- Policy types: issues only on Enterprise XXL+ with the issues enabled
   notification_types = notification_types,
   host_pools = pools,
   am_hosts = am_hosts,
   tags = tags,
   wazuh_agents = wazuh_agents,
   shell_scripts = shell_scripts,
})
