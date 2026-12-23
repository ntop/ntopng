--
-- (C) 2013-26 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
--
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/interface/mac_pkts_distribution.lua?mac=AA:BB:CC:DD:EE:FF&distr=<distr>"
--
-- Params (GET query):
--   mac    list    a MAC address
--   distr  string  A type for host_sflow_distro
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"
local json = require("dkjson")
local rest_utils = require "rest_utils"

interface.select(ifname)

local rc = rest_utils.consts.success.ok
local mac = _GET["mac"]
local distr = _GET["distr"]
local res = {}
local found = false

if distr == "ipver" then
  local mac_hosts = interface.getHostsInfo(true --[[ no details ]], nil, nil, toSkip, nil, nil, nil, nil, nil, nil, mac)

  if mac_hosts ~= nil and mac_hosts.hosts ~= nil then
    local ipv4_packets = 0
    local ipv6_packets = 0

    for _, host in pairs(mac_hosts.hosts) do
      local host_packets = host["packets.sent"] + host["packets.rcvd"]

      if isIPv6(host.ip) then
        ipv6_packets = ipv6_packets + host_packets
      else
        ipv4_packets = ipv4_packets + host_packets
      end
    end

    if ipv4_packets > 0 then
      res[#res + 1] = {
        label = i18n("ipv4"),
        value = ipv4_packets,
      }
      found = true
    end

    if ipv6_packets > 0 then
      res[#res + 1] = {
        label = i18n("ipv6"),
        value = ipv6_packets,
      }
      found = true
    end
  end
end

if(not(found)) then
   res[#res + 1] = {
      label = "No IP",
      value = 1,
   }
end

rest_utils.answer(rc, res)

