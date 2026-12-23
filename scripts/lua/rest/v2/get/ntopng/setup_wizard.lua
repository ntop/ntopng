--
-- (C) 2026 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

-- Parses the JSON POST payload and validates/sanitizes _GET/_POST
require "http_lint"
require "ntop_utils"
local rest_utils = require "rest_utils"
local setup_wizard_utils = require "setup_wizard_utils"

--
-- Everything the Setup Wizard shows: the state of its steps, the license capabilities, the
-- options of the configuration file (they need a restart), the interfaces of the system and
-- the runtime preferences.
-- Example: curl -u admin:admin http://localhost:3000/lua/rest/v2/get/ntopng/setup_wizard.lua
--
-- Params (GET query): none
--

if not isAdministrator() then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

local enterprise_m = (ntop.isEnterpriseM and ntop.isEnterpriseM()) or false
local limits = ntop.getLicenseLimits() or { max = {} }
local system_interfaces = {}

for interface_name, details in pairs(ntop.listInterfaces() or {}) do
   system_interfaces[#system_interfaces + 1] = {
      name = interface_name,
      module = details.module,
      ipv4 = details.ipv4,
   }
end

table.sort(system_interfaces, function(a, b) return a.name < b.name end)

local conf = setup_wizard_utils.readConf()

rest_utils.answer(rest_utils.consts.success.ok, {
   state = setup_wizard_utils.getState(),
   configured = setup_wizard_utils.getConfigured(conf),
   license = {
      enterprise_m = enterprise_m,
      max_flows = limits.max.num_flows,
      max_hosts = limits.max.num_hosts,
   },
   conf = conf,
   restart_supported = ntop.serviceRestart ~= nil,
   system_interfaces = system_interfaces,
   active_interfaces = interface.getIfNames(),
   runtime = setup_wizard_utils.getRuntimePrefs(),
   clickhouse_enabled = ntop.isClickHouseEnabled(),
})
