--
-- (C) 2026 - ntop.org
--
-- A service of the host served by a package with critical or high vulnerabilities (external security sources, e.g.
-- Wazuh) is reached by clients from outside: engaged while it lasts (check vulnerable_service.lua)

-- ##############################################

local host_alert_keys = require "host_alert_keys"

local classes = require "classes"
local alert = require "alert"
local mitre = require "mitre_utils"

-- ##############################################

local host_alert_vulnerable_service = classes.class(alert)

-- ##############################################

host_alert_vulnerable_service.meta = {
   alert_key = host_alert_keys.host_alert_vulnerable_service,
   i18n_title = "alerts_dashboard.vulnerable_service_title",
   icon = "fas fa-fw fa-bug",

   -- Mitre Att&ck Matrix values
   mitre_values = {
      mitre_tactic = mitre.tactic.initial_access,
      mitre_technique = mitre.technique.exploit_pub_facing_app,
      mitre_id = "T1190"
   },
}

-- ##############################################

-- @brief Prepare an alert table used to generate the alert
-- @param service see security_sources.getExposedServices
function host_alert_vulnerable_service:init(service)
   self.super:init()
   self.alert_type_params = {
      ip = service.ip,
      l4proto = service.l4proto,
      port = service.port,
      package = service.package,
      version = service.version,
      critical = service.critical,
      high = service.high,
      match = service.match,
      clients = service.clients,
   }
end

-- #######################################################

-- @brief Format an alert into a human-readable string
-- @param ifid The integer interface id of the generated alert
-- @param alert The alert description table, including alert data such as the generating entity, timestamp, granularity, type
-- @param alert_type_params Table `alert_type_params` as built in the `:init` method
-- @return A human-readable string
function host_alert_vulnerable_service.format(ifid, alert, alert_type_params)
   local params = alert_type_params or {}
   -- The Listening Ports tab of the host: its services, their vulnerabilities and clients
   local ports_url = string.format("%s/lua/host_details.lua?host=%s&page=listening_ports%s", ntop.getHttpPrefix(),
      tostring(params.ip), ifid and ("&ifid=" .. tostring(ifid)) or "")

   return i18n("alert_messages.host_alert_vulnerable_service", {
      package = params.package or "",
      version = params.version or "",
      proto = string.upper(params.l4proto or ""),
      port = params.port or "",
      clients = params.clients or 0,
      critical = params.critical or 0,
      high = params.high or 0,
      url = ports_url,
   })
end

-- #######################################################

return host_alert_vulnerable_service
