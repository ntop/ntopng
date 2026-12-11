--
-- (C) 2019-26 - ntop.org
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "ntop_utils"
local json = require "dkjson"
local checks = require("checks")

local syslog_module = {
  -- Script category
  category = checks.check_categories.security,

  key = "nbox",
   not_periodic_check = true,

  -- See below
  hooks = {},

  gui = {
    i18n_title = "nbox_collector.title",
    i18n_description = "nbox_collector.description",
    input_builder = "threshold_cross",
    field_max = 7,
    field_min = 0,
    field_operator = "lt"
  },

  default_value = {
    operator = "lt",
    threshold = 5,
  },
}

-- #################################################################

-- The function below is called once (#pragma once)
function syslog_module.setup()
   return true
end

-- #################################################################

-- Fields of the event used to build the alert
local event_string_fields = { "event", "service_name", "instance_name", "hostname", "exit_status" }

-- The event is received from the network: make sure it is a JSON object and
-- that the fields used to build the alert, when present, are strings, as
-- other types (e.g. booleans or tables) cannot be handled by alert formatters
local function isValidEvent(event)
   if type(event) ~= "table" then
      return false
   end

   for _, field in ipairs(event_string_fields) do
      if event[field] ~= nil and type(event[field]) ~= "string" then
         return false
      end
   end

   return true
end

-- #################################################################

-- The function below is called for each received alert
function syslog_module.hooks.handleEvent(syslog_conf, message, host, priority)
   local syslog_utils = require "syslog_utils"
   local num_unhandled = 0
   local num_alerts = 0

   local event = json.decode(message)

   if isValidEvent(event) then

      local event_type = event.event
      local reason = ''

      if event_type == 'stop' and not isEmptyString(event.exit_status) and event.exit_status ~= '0' then 
         event_type = 'failure'
         reason = '[' .. event.exit_status .. ']'
      end

      -- NOTE: the message is rendered as HTML, use safeHtml to protect against malicious events trying to inject code
      local message = i18n("alert_messages.nbox_service", {service=safeHtml(event.service_name), host=safeHtml(event.hostname), ip=safeHtml(host), reason=safeHtml(reason)})
      if not isEmptyString(event.instance_name) then
         message = i18n("alert_messages.nbox_service_instance", {service=safeHtml(event.service_name), instance=safeHtml(event.instance_name), host=safeHtml(event.hostname), ip=safeHtml(host), reason=safeHtml(reason)})
      end

      local is_alert = syslog_utils.handle_system_event(host, event.service_name, event_type, message, priority,
         syslog_conf.nbox.all.script_conf.threshold)

      if is_alert then
         num_alerts = num_alerts + 1
      end
   else
      num_unhandled = num_unhandled + 1
   end

   interface.incSyslogStats(1, 0, num_unhandled, num_alerts, 0, 0)
end 

-- #################################################################

-- The function below is called once (#pragma once)
function syslog_module.teardown()
   return true
end

-- #################################################################

return syslog_module
