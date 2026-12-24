--
-- (C) 2026 - ntop.org
--
-- Every 5 minutes: the services of the hosts served by a package with critical or high vulnerabilities (external security
-- sources, e.g. Wazuh) that clients from outside reached in the last minutes. One alert per service (host, protocol and
-- port), engaged while it lasts and released when the clients stop (security_sources.getExposedServices).
-- Two queries for all the hosts, whatever the traffic: the check stays light under attack.
--

local checks = require("checks")
local alert_consts = require("alert_consts")
local host_alert_keys = require "host_alert_keys"
local alert_entity_builders = require "alert_entity_builders"

-- #################################################################

local script = {
   edition = "enterprise_l",
   category = checks.check_categories.security,
   severity = alert_consts.get_printable_severities().error,
   alert_id = host_alert_keys.host_alert_vulnerable_service,

   -- Only with a source of vulnerabilities (e.g. the Wazuh indexer set in the preferences)
   default_enabled = true,

   gui = {
      i18n_title = "flow_checks.vulnerable_service_title",
      i18n_description = "flow_checks.vulnerable_service_description",
   },

   hooks = {}
}

-- Services with an engaged alert on an interface, to release them
local ENGAGED_KEY = "ntopng.cache.security_sources.exposed_alerts.%d"

-- #################################################################

local function service_alert(service)
   local alert = alert_consts.alert_types.host_alert_vulnerable_service.new(service)
   alert:set_subtype(string.format("%s/%d", service.l4proto, service.port))
   alert:set_granularity("5mins")
   if service.critical > 0 then alert:set_score_critical() else alert:set_score_error() end
   alert:set_category(checks.check_categories.security)
   alert:set_as_victim()
   alert:set_require_attention()
   return alert
end

-- #################################################################

local function vulnerable_service_check(params)
   if not (ntop.isEnterpriseL and ntop.isEnterpriseL()) or not ntop.isClickHouseEnabled() then
      return
   end

   local dirs = ntop.getDirs()
   package.path = dirs.installdir .. "/pro/scripts/lua/modules/?.lua;" .. package.path
   local json = require "dkjson"
   local ifid = interface.getId()
   local engaged_key = string.format(ENGAGED_KEY, ifid)
   local previous = ntop.jsonDecode(ntop.getCache(engaged_key) or "") or {}
   local current, by_host = {}, {}

   local security_sources = require "security_sources"
   for _, service in ipairs(security_sources.getExposedServices()) do
      local key = string.format("%s|%s|%d", service.ip, service.l4proto, service.port)
      service_alert(service):trigger(alert_entity_builders.hostAlertEntity(service.ip, 0))
      current[key] = service
      by_host[service.ip] = by_host[service.ip] or {}
      table.insert(by_host[service.ip], service)
   end

   -- The services no longer reached from outside
   for key, service in pairs(previous) do
      if not current[key] then
         service_alert(service):release(alert_entity_builders.hostAlertEntity(service.ip, 0))
      end
   end

   ntop.setCache(engaged_key, json.encode(current))
   -- For the host pages
   security_sources.saveExposedServices(ifid, by_host)
end

-- #################################################################

script.hooks["5mins"] = vulnerable_service_check

-- #################################################################

return script
