--
-- (C) 2026 - ntop.org
--
-- Get the listening ports of a host
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/host/listening_ports.lua?ifid=0&host=192.168.1.10"
--
-- Params (GET query):
--   ifid          integer  required  Interface identifier
--   host          string   required  Host address (IP or IP@VLAN)
--   port_source   string             Only the ports known by this source: ntopng, nprobe_agent or an external source (e.g. wazuh)
--   traffic_seen  integer            1: only the ports with flows in the last 24 hours, 0: the ones without
--   listen_scope  string             Only the ports listening on: all (every address), local (the loopback only), specific (other addresses)
--   application   string             Only the ports of this application (nDPI name)
--   process_name  string             Only the ports of this process
--   vulnerable    integer            1: only the ports served by a package with open vulnerabilities, 0: the others
--

-- GET /lua/rest/v2/get/host/listening_ports.lua
-- Listening ports of an active host from every source that knows them (ntopng traffic, nProbe agent, external security
-- sources), merged by protocol and port, matching the filters of listening_ports_filters.lua.
-- Returns: see host_listening_ports_utils.getPorts

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "http_lint"
require "label_utils"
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

-- The clients of the last 24 hours come from the historical flows
local historical = ntop.isClickHouseEnabled() and auth.has_capability(auth.capabilities.historical_flows)

local ports = host_listening_ports_utils.getPorts(interface.getId(), h, historical)
local filters = {
   port_source = _GET["port_source"], traffic_seen = _GET["traffic_seen"], listen_scope = _GET["listen_scope"],
   application = _GET["application"], process_name = _GET["process_name"], vulnerable = _GET["vulnerable"],
}

rest_utils.answer(rest_utils.consts.success.ok, host_listening_ports_utils.filterPorts(ports, filters))
