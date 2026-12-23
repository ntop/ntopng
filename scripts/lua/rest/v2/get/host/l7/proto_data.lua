--
-- (C) 2013-26 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
--
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/host/l7/proto_data.lua?host=192.168.1.10"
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

local host_stats = interface.getHostInfo(host_ip, vlan) or {}
local max_data   = 10
local data       = {}

local ifstats = computeL7Stats(host_stats, false --[[ show breed ]], false --[[ show ndpi category ]])

for key, value in pairsByValues(ifstats, rev) do
  data[#data + 1] = {
    label = key,
    value = value
  }

  if #data >= max_data then break end
end

rest_utils.answer(rest_utils.consts.success.ok, data)