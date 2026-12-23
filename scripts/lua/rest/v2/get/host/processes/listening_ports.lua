--
-- (C) 2013-26 - ntop.org
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"
local rest_utils = require("rest_utils")

--
-- Retrieves all ntopng interfaces of a given host
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"ifid": "0", "host" : "192.168.1.1"}' http://localhost:3000/lua/rest/v2/get/host/processes/listening_ports.lua
--
-- Params (GET query):
--   ifid  integer  required  Interface identifier
--   host  string   required  Host address
--   vlan  integer            VLAN ID
--
-- NOTE: in case of invalid login, no error is returned but redirected to login
--

local rc = rest_utils.consts.success.ok
local res = {}
local ip = _GET["host"] or ""
local vlan = _GET["vlan"] or ""

if isEmptyString(ip) and isEmptyString(vlan) then
  rest_utils.answer(rest_utils.consts.err.invalid_args)
  return
end

if not isEmptyString(_GET["ifid"]) then
   interface.select(_GET["ifid"])
   if tostring(interface.getId()) ~= tostring(_GET["ifid"]) then
      rest_utils.answer(rest_utils.consts.err.invalid_interface)
      return
   end
else
   interface.select(ifname)
end

local elems = string.split(ip, "@")

if((elems ~= nil) and (elems[2] ~= nil)) then
   vlan = elems[2]
end

if(vlan ~= nil) then
   vlan = tonumber(vlan)
end


local host = interface.getHostInfo(ip, vlan)

if(host ~= nil) then
   for listening_type, data in pairs(host.listening_ports or {}) do
      for port, process_info in pairs(data) do
	 local process = {}
	 process["tcp_udp"] = listening_type
	 process["port"] = port
	 process["package"] = process_info["package"]
	 process["process"] = process_info["process"]
	 
	 if table.len(process) > 0 then
	    res[#res + 1] = process
	 end
      end
   end
end

rest_utils.answer(rc, res)
