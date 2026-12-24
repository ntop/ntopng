--
-- (C) 2026 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
--
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/host/listening_ports_filters.lua?ifid=0&host=192.168.1.10"
--
-- Params (GET query):
--   ifid  number  required  An ntopng interface ID
--   host  string  required  an IPv4 (optional @vlan), IPv6 (optional @vlan), or MAC address or Domain
--

-- GET /lua/rest/v2/get/host/listening_ports_filters.lua
-- Filters of the listening ports of a host (filters_url of tables_config/host_listening_ports.json): the values of its
-- ports for each filter, with their count. Returns: see host_listening_ports_utils.getFilters

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "http_lint"
require "label_utils"
require "locales_utils"
local rest_utils = require "rest_utils"
local auth = require "auth"
local host_listening_ports_utils = require "host_listening_ports_utils"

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

local historical = ntop.isClickHouseEnabled() and auth.has_capability(auth.capabilities.historical_flows)

rest_utils.answer(rest_utils.consts.success.ok,
   host_listening_ports_utils.getFilters(host_listening_ports_utils.getPorts(interface.getId(), h, historical)))
