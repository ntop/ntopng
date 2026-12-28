--
-- (C) 2026 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
--
-- The ICMP messages of an active host as table rows (tables_config/host_icmp_messages.json, Host details >
-- Traffic > Application Details > ICMP): one row per ICMP version, type and code, with the packets sent and
-- received and the last peers. The public host/icmp.lua gives the same counters as an object.
--
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/host/icmp_messages.lua?ifid=0&host=192.168.1.10"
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
local icmp_utils = require "icmp_utils"

-- ICMP versions of the host counters
local VERSIONS = { { key = "ICMPv4", version = 4 }, { key = "ICMPv6", version = 6 } }
-- ICMPv4 error messages (RFC 792, 1812): destination unreachable, source quench, redirect, time exceeded,
-- parameter problem; ICMPv6 ones are the types below 128 (RFC 4443)
local ICMPV4_ERRORS = { [3] = true, [4] = true, [5] = true, [11] = true, [12] = true }
local ICMPV6_FIRST_INFO_TYPE = 128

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
for _, v in ipairs(VERSIONS) do
   for key, stats in pairs(h[v.key] or {}) do
      -- key: "<type>,<code>"
      local icmp_type, icmp_code = key:match("^(%d+),(%d+)$")
      icmp_type, icmp_code = tonumber(icmp_type), tonumber(icmp_code)
      if icmp_type then
         local sent, rcvd = stats.sent or 0, stats.rcvd or 0
         rows[#rows + 1] = {
            version = v.version,
            type = icmp_type,
            code = icmp_code,
            message = icmp_utils.get_icmp_type(icmp_type, true, v.version),
            code_label = icmp_utils.get_icmp_code(icmp_type, icmp_code, v.version),
            is_error = (v.version == 4 and ICMPV4_ERRORS[icmp_type] == true) or (v.version == 6 and icmp_type < ICMPV6_FIRST_INFO_TYPE),
            sent = sent,
            rcvd = rcvd,
            total = sent + rcvd,
            last_sent_peer = stats.last_host_sent_peer,
            last_rcvd_peer = stats.last_host_rcvd_peer,
         }
      end
   end
end

rest_utils.answer(rest_utils.consts.success.ok, rows)
