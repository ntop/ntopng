--
-- (C) 2026 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
--
-- Host details > Traffic: the traffic of a host since it was first seen by application, category,
-- layer-4 protocol and breed (bytes, the biggest first), and its packet distributions, in one call.
-- No i18n here: the page labels the parts that need it (e.g. the ARP directions).
--
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/host/traffic_summary.lua?host=192.168.1.10"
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
local stats_utils = require "stats_utils"

-- tcp_flags counters of pktStats -> label
local TCP_FLAG_LABELS = { syn = "SYN", synack = "SYN/ACK", finack = "FIN/ACK", rst = "RST" }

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

local host = interface.getHostInfo(host_ip, vlan)
if not host then
   rest_utils.answer(rest_utils.consts.err.not_found)
   return
end

-- { [label] = value } -> [{ label, value }], without zeros, the biggest first
local function series(values, labels)
   local res = {}
   for key, value in pairs(values) do
      if value > 0 then
         res[#res + 1] = { label = labels and labels[key] or key, value = value }
      end
   end
   table.sort(res, function(a, b) return a.value > b.value end)
   return res
end

local applications, breeds = {}, {}
for name, stats in pairs(host["ndpi"] or {}) do
   local bytes = (stats["bytes.sent"] or 0) + (stats["bytes.rcvd"] or 0)
   applications[name] = bytes
   if stats.breed then
      breeds[stats.breed] = (breeds[stats.breed] or 0) + bytes
   end
end

local categories = {}
for name, stats in pairs(host["ndpi_categories"] or {}) do
   categories[name] = stats.bytes or 0
end

local l4 = {}
for _, proto in ipairs(l4_keys) do
   local key = proto[2]
   l4[proto[1]] = (host[key .. ".bytes.sent"] or 0) + (host[key .. ".bytes.rcvd"] or 0)
end

local sent = host["pktStats.sent"] or {}
local rcvd = host["pktStats.recv"] or {}
local tcp_flags = {}
for _, flags in ipairs({ sent.tcp_flags or {}, rcvd.tcp_flags or {} }) do
   for flag, value in pairs(flags) do
      tcp_flags[flag] = (tcp_flags[flag] or 0) + value
   end
end

-- ARP: counted on the MAC of the host
local mac = host["mac"] and interface.getMacInfo(host["mac"]) or {}

rest_utils.answer(rest_utils.consts.success.ok, {
   applications = series(applications),
   categories = series(categories),
   l4 = series(l4),
   breeds = series(breeds),
   packets = {
      size_sent = series(sent.size or {}, stats_utils.PKT_SIZE_LABELS),
      size_rcvd = series(rcvd.size or {}, stats_utils.PKT_SIZE_LABELS),
      tcp_flags = series(tcp_flags, TCP_FLAG_LABELS),
      arp_sent = (mac["arp_requests.sent"] or 0) + (mac["arp_replies.sent"] or 0),
      arp_rcvd = (mac["arp_requests.rcvd"] or 0) + (mac["arp_replies.rcvd"] or 0),
   },
})
