--
-- (C) 2026 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

-- http_lint: validates the JSON body (CSRF included) into _POST
require "http_lint"
require "ntop_utils"
local json = require "dkjson"
local rest_utils = require "rest_utils"
local setup_wizard_utils = require "setup_wizard_utils"

--
-- Setup Wizard actions (administrators). JSON POST with the CSRF token:
--   wizard_action = "step"     wizard_values = {"step": "<id>", "status": "done|skipped"}
--   wizard_action = "conf"     wizard_values = {interfaces[], local_networks, dump_flows}
--                              dump_flows is "" (no dump) or {host, port, user, password, ro_user, ro_password} of the ClickHouse server (host optional)
--                              rewrites the configuration file, answers restart_required: true
--   wizard_action = "runtime"  wizard_values = {<field>: <value>} preferences applied immediately
--   wizard_action = "reset"    forgets the steps done, the wizard starts again (Preferences > Setup Wizard)
--   wizard_action = "finish"   the wizard does not open again at login
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"wizard_action": "finish"}' http://localhost:3000/lua/rest/v2/set/ntopng/setup_wizard.lua
--
-- Params (POST JSON body):
--   wizard_values  string  JSON string with the values, validated by the REST
--   wizard_action  string  action of POST /set/ntopng/setup_wizard
--

if not isAdministrator() then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

local MAX_PORT = 65535
local STEP_STATUSES = { done = true, skipped = true }
local INTERFACE_PATTERN = "^[%w%._:/@%-,*;]+$"
local LOCAL_NETWORK_PATTERN = "^[%x%.:]+/%d+$"
local TCP_INTERFACE_PATTERN = "^tcp://[%w%.%-%*]+:%d+c?$"
local KAFKA_INTERFACE_PATTERN = "^kafka://[%w%.%-]+[:%d]*;?[%w%.%-]*$"
local CLICKHOUSE_USER_PATTERN = "^[%w%._%-]+$"
local CLICKHOUSE_PASSWORD_PATTERN = "^[^%c%s;\"'\\]+$"
local CLICKHOUSE_HOST_PATTERN = "^[%w%.%-]+$"
local CLICKHOUSE_DEFAULT_HOST = "127.0.0.1"
local CLICKHOUSE_DATABASE = "ntopng"
local CLICKHOUSE_DEFAULT_PORT = 9000
local MAX_INTERFACE_LENGTH = 255

local function invalid(field)
   rest_utils.answer(rest_utils.consts.err.invalid_args, { field = field })
end

local function isIntegerInRange(value, min, max)
   local number = tonumber(value)

   return number ~= nil and number == math.floor(number) and number >= min and number <= max
end

local function saveStep(values)
   if isEmptyString(values.step) or not STEP_STATUSES[values.status] then
      return invalid("step")
   end

   setup_wizard_utils.setStepStatus(values.step, values.status)
   rest_utils.answer(rest_utils.consts.success.ok, {})
end

-- Only the fields present in values are changed, an empty value removes the option from the file
local function saveConf(values)
   local conf = {}

   if values.interfaces ~= nil then
      conf.interfaces = {}

      for _, interface_name in ipairs(values.interfaces) do
         if type(interface_name) ~= "string" or not interface_name:match(INTERFACE_PATTERN) or #interface_name > MAX_INTERFACE_LENGTH
            or (interface_name:find("^tcp://") and not interface_name:match(TCP_INTERFACE_PATTERN))
            or (interface_name:find("^kafka://") and not interface_name:match(KAFKA_INTERFACE_PATTERN)) then
            return invalid("interfaces")
         end

         conf.interfaces[#conf.interfaces + 1] = interface_name
      end

      if #conf.interfaces == 0 then
         return invalid("interfaces")
      end
   end

   if values.local_networks ~= nil then
      for network in tostring(values.local_networks):gmatch("[^,]+") do
         if not network:match(LOCAL_NETWORK_PATTERN) then
            return invalid("local_networks")
         end
      end

      conf.local_networks = values.local_networks
   end

   -- ClickHouse flows dump needs the Enterprise M license
   if values.dump_flows ~= nil then
      if values.dump_flows ~= "" then
         local dump = values.dump_flows

         if not (ntop.isEnterpriseM and ntop.isEnterpriseM()) then
            return rest_utils.answer(rest_utils.consts.err.not_granted, { field = "dump_flows" })
         end

         if type(dump) ~= "table" or not isIntegerInRange(dump.port, 1, MAX_PORT)
            or not (isEmptyString(dump.host) or tostring(dump.host):match(CLICKHOUSE_HOST_PATTERN))
            or not tostring(dump.user):match(CLICKHOUSE_USER_PATTERN)
            or isEmptyString(dump.password) or not tostring(dump.password):match(CLICKHOUSE_PASSWORD_PATTERN) then
            return invalid("dump_flows")
         end

         -- The read-only user and its password go together
         local has_ro_user, has_ro_password = not isEmptyString(dump.ro_user), not isEmptyString(dump.ro_password)

         if has_ro_user ~= has_ro_password
            or (has_ro_user and not (tostring(dump.ro_user):match(CLICKHOUSE_USER_PATTERN) and tostring(dump.ro_password):match(CLICKHOUSE_PASSWORD_PATTERN))) then
            return invalid("dump_flows")
         end

         local port = math.floor(tonumber(dump.port))
         local server = isEmptyString(dump.host) and CLICKHOUSE_DEFAULT_HOST or dump.host
         local host = port == CLICKHOUSE_DEFAULT_PORT and server or string.format("%s@%d", server, port)

         conf.dump_flows = string.format("clickhouse;%s;%s;%s;%s", host, CLICKHOUSE_DATABASE, dump.user, dump.password)

         if has_ro_user then
            conf.dump_flows = string.format("%s;%s;%s", conf.dump_flows, dump.ro_user, dump.ro_password)
         end
      else
         conf.dump_flows = ""
      end
   end

local ok, error_code = setup_wizard_utils.writeConf(conf)

   if not ok then
      return rest_utils.answer(rest_utils.consts.err.not_enabled, { reason = error_code })
   end

   rest_utils.answer(rest_utils.consts.success.ok, { restart_required = true })
end

local function saveRuntime(values)
   local enterprise_m = (ntop.isEnterpriseM and ntop.isEnterpriseM()) or false
   local to_save = {}

   -- Validate everything before saving anything
   for field, value in pairs(values) do
      local definition = setup_wizard_utils.RUNTIME_PREFS[field]

      if not definition then
         return invalid(field)
      end

      value = tostring(value)

      if not setup_wizard_utils.isValidRuntimeValue(definition, value) then
         return invalid(field)
      end

      local needs_license = field == "timeseries_driver" and value == "clickhouse"

      if needs_license and not enterprise_m then
         return rest_utils.answer(rest_utils.consts.err.not_granted, { field = field })
      end

      to_save[definition.redis_key] = value
   end

   for redis_key, value in pairs(to_save) do
      ntop.setPref(redis_key, value)
   end

   ntop.reloadPreferences()
   rest_utils.answer(rest_utils.consts.success.ok, {})
end

local values = json.decode(_POST["wizard_values"] or "{}") or {}
local action = _POST["wizard_action"]

if action == "step" then
   saveStep(values)
elseif action == "conf" then
   saveConf(values)
elseif action == "runtime" then
   saveRuntime(values)
elseif action == "reset" then
   setup_wizard_utils.resetState()
   rest_utils.answer(rest_utils.consts.success.ok, {})
elseif action == "finish" then
   setup_wizard_utils.setFinished()
   rest_utils.answer(rest_utils.consts.success.ok, {})
else
   invalid("wizard_action")
end
