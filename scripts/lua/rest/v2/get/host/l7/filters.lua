--
-- (C) 2026 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
--
-- Filters of the nDPI applications of a host (filters_url of tables_config/host_l7_applications.json):
-- the default categories of its applications, with the number of applications of each one.
--
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/host/l7/filters.lua?host=192.168.1.10"
--
-- Params (GET query):
--   ifid  number            An ntopng interface ID
--   host  string  required  an IPv4 (optional @vlan), IPv6 (optional @vlan), or MAC address or Domain
--   vlan  number            A VLAN id
--

dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"
local rest_utils = require "rest_utils"

local ifid       = _GET["ifid"]
local host_ip    = _GET["host"]
local vlan       = _GET["vlan"]

if isEmptyString(ifid) then
   ifid = interface.getId()
end

interface.select(ifid)

if isEmptyString(host_ip) then
   rest_utils.answer(rest_utils.consts.err.invalid_host)
   return
end

if not isEmptyString(vlan) then
   vlan = tonumber(vlan)
end

local host = interface.getHostInfo(host_ip, vlan) or {}

-- Same category as the rows of l7/data.lua
local counts = {}
for name in pairs(host["ndpi"] or {}) do
   local category = ntop.getnDPIProtoCategory(interface.getnDPIProtoId(name)) or {}
   if category.name then
      counts[category.name] = (counts[category.name] or 0) + 1
   end
end

local options = { { key = "category", value = "", label = i18n("all") } }
for name, count in pairsByKeys(counts, asc_insensitive) do
   options[#options + 1] = { key = "category", value = name, label = name, count = count }
end

rest_utils.answer(rest_utils.consts.success.ok, {
   { name = "category", label = i18n("category"), pinned = true, value = options },
})
