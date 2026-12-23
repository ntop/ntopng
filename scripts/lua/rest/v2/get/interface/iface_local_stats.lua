--
-- (C) 2013-26 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
if((dirs.scriptdir ~= nil) and (dirs.scriptdir ~= "")) then package.path = dirs.scriptdir .. "/lua/modules/?.lua;" .. package.path end

require "lua_utils"
local rest_utils = require "rest_utils"

--
-- Get local stats distribution for an interface
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/interface/iface_local_stats.lua?ifid=0&iflocalstat_mode=<iflocalstat_mode>"
--
-- Params (GET query):
--   ifid              number  An ntopng interface ID
--   iflocalstat_mode  string  A mode for iface_local_stats.lua
--

local rc = rest_utils.consts.success.ok
local res = {}

local ifid = _GET["ifid"]

if isEmptyString(ifid) then
   rc = rest_utils.consts.err.invalid_interface
   rest_utils.answer(rc)
end

interface.select(ifid)
local ifstats = interface.getStats()

if _GET["iflocalstat_mode"] == "distribution" then
   local eth = ifstats["eth"]


   local proto_list = {
      { label = "IPv4", value = eth.IPv4_packets},
      { label = "IPv6", value = eth.IPv6_packets},
      { label = "ARP", value = eth.ARP_packets},
      { label = "MPLS", value = eth.MPLS_packets},
      { label = "Other", value = eth.other_packets},
   }
   
   for _, entry in ipairs(proto_list) do
      if entry.value > 0 then
         res[#res + 1] = { label = entry.label, value = entry.value }
      end
   end
else
   local bytes = ifstats["localstats"]["bytes"]
   local sum = bytes["local2remote"] + bytes["local2local"] + bytes["remote2local"] + bytes["remote2remote"]

   if sum > 0 then
      local one = 0.001 * sum
      local other = 0

      local traffic_list = {
         { label = "Local->Remote",  key = "local2remote"  },
         { label = "Local->Local",   key = "local2local"   },
         { label = "Remote->Local",  key = "remote2local"  },
         { label = "Remote->Remote", key = "remote2remote" },
      }

      for _, entry in ipairs(traffic_list) do
         local val = bytes[entry.key]
         if val > one then
            res[#res + 1] = { label = entry.label, value = val }
         else
            other = other + val
         end
      end

      if other > 0 then
         res[#res + 1] = { label = "Other", value = other }
      end
   end
end

rest_utils.answer(rc, res)