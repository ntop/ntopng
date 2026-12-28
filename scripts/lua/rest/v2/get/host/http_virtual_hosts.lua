--
-- (C) 2026 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
--
-- The HTTP virtual hosts served by an active host as table rows (tables_config/host_http_virtual_hosts.json,
-- Host details > Traffic > Application Details > HTTP): name, traffic sent and received, requests served.
-- The public host/http.lua gives the same counters as an object.
--
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/host/http_virtual_hosts.lua?ifid=0&host=192.168.1.10"
--
-- Params (GET query):
--   ifid  number  required  An ntopng interface ID
--   host  string  required  an IPv4 (optional @vlan), IPv6 (optional @vlan), or MAC address or Domain
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "http_lint"
require "label_utils"
local rest_utils = require "rest_utils"

local ifid = _GET["ifid"]
local host_key = _GET["host"]

if isEmptyString(ifid) or isEmptyString(host_key) then
   rest_utils.answer(rest_utils.consts.err.invalid_args)
   return
end

interface.select(ifid)
if tostring(interface.getId()) ~= tostring(ifid) then
   rest_utils.answer(rest_utils.consts.err.invalid_interface)
   return
end

local host_info = hostkey2hostinfo(host_key)
local h = interface.getHostInfo(host_info["host"], host_info["vlan"])

if h == nil then
   rest_utils.answer(rest_utils.consts.err.not_found)
   return
end

local rows = {}
for name, stats in pairs((h["http"] or {})["virtual_hosts"] or {}) do
   local sent, rcvd = stats["bytes.sent"] or 0, stats["bytes.rcvd"] or 0
   rows[#rows + 1] = {
      name = name,
      bytes_sent = sent,
      bytes_rcvd = rcvd,
      total_bytes = sent + rcvd,
      requests = stats["http.requests"] or 0,
   }
end

rest_utils.answer(rest_utils.consts.success.ok, rows)
