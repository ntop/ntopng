--
-- (C) 2019-26 - ntop.org
--

local checks = require("checks")
local flow_alert_keys = require "flow_alert_keys"

-- #################################################################

local script = {
   -- Script category
   category = checks.check_categories.security,

   -- This script is only for alerts generation
   alert_id = flow_alert_keys.flow_alert_ndpi_probing_attempt,

   default_value = {
      -- Alert only when the prober (client) is a local host
      local_hosts_only = false,
   },

   gui = {
      i18n_title = "flow_risk.ndpi_probing_attempt",
      i18n_description = "flow_risk.ndpi_probing_attempt_descr",
      fields = {
         local_hosts_only = {
            i18n_title = "flow_risk.ndpi_probing_attempt_local_hosts_only",
            i18n_description = "flow_risk.ndpi_probing_attempt_local_hosts_only_descr",
         },
      },
   }
}

-- #################################################################

-- Add the options missing in a configuration saved with an older version
function script.migrateConfig(script_conf)
   for field, default in pairs(script.default_value) do
      if script_conf[field] == nil then
         script_conf[field] = default
      end
   end

   return script_conf
end

-- #################################################################

return script
