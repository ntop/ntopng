--
-- (C) 2013-26 - ntop.org
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"
local json = require "dkjson"
local rest_utils = require "rest_utils"
local stats_utils = require("stats_utils")


--
-- Get interface TCP flags packet distribution
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/interface/tcp_flags_distribution.lua?ifid=0&host=192.168.1.10&vlan=0"
--
-- Params (GET query):
--   ifid  integer  Interface identifier (default: the interface of the session)
--   host  string   Host IP (optional): the counters of this host instead of the interface
--   vlan  integer  VLAN of the host
--

local host_info = url2hostinfo(_GET)
local ifid = _GET["ifid"]
local what = {}

if not isEmptyString(ifid) then
   interface.select(ifid)
   -- interface.select() silently keeps the interface of the user when this one is not allowed
   if tostring(interface.getId()) ~= tostring(ifid) then
      rest_utils.answer(rest_utils.consts.err.invalid_interface)
      return
   end
end
local rc = rest_utils.consts.success.ok

local pkt_distribution = {
   ['syn'] = 'SYN',
   ['synack'] = 'SYN/ACK',
   ['finack'] = 'FIN/ACK',
   ['rst'] = 'RST',
}

if(host_info["host"] ~= nil) then
   local stats = interface.getHostInfo(host_info["host"],host_info["vlan"])
   if stats == nil then
      rest_utils.answer(rest_utils.consts.err.not_found)
      return
   end

   -- join sent and rcvd
   local sent_stats = stats["pktStats.sent"]["tcp_flags"]
   local rcvd_stats = stats["pktStats.recv"]["tcp_flags"]

   for k, _ in pairs(sent_stats) do
      what[k] = sent_stats[k] + rcvd_stats[k]
   end
else
   local stats = interface.getStats()
   if stats == nil then
      rest_utils.answer(rest_utils.consts.err.internal_error)
      return
   end

   what = stats["pktSizeDistribution"]["tcp_flags"]
end

local res = {}
for key, value in pairs(what) do
   if value > 0 then
      res[#res + 1] = {label = pkt_distribution[key], value = value}
   end
end

if table.len(res) == 0 then
   res[#res + 1] = {label = "Other", value = 100}
else
   res = stats_utils.collapse_stats(res, 1, 1 --[[ threshold ]])
end

rest_utils.answer(rc, res)
