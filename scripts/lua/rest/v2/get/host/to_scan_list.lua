--
-- (C) 2013-26 - ntop.org
--
-- List the hosts to scan
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/host/to_scan_list.lua?port=1&epoch_end=1735693200&was_down=true"
--
-- Params (GET query):
--   port            integer  Only the hosts with this port open
--   epoch_end       integer  Report time: the hosts as they were in that report
--   was_down        boolean  Only the hosts that were down and are now up
--   netscan_report  boolean  Hosts discovered by the network scans
--   map_search      string   Text searched in the entity (e.g. part of an IP), or an issue ID (e.g. 1573 or #1573)
--   sort            string   Column to sort by
--
dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/active_scan/?.lua;" .. package.path

require "lua_utils"
local rest_utils = require "rest_utils"

if not isAdministrator() then
    rest_utils.answer(rest_utils.consts.err.not_granted)
    return
end
local ascan_utils = require "ascan_utils"
local search_map = _GET["map_search"]
local ascan_rest_utils = require "ascan_rest_utils"

-- ##################################################################
-- params
local port = _GET["port"]
local sort = _GET["sort"]
local epoch = _GET["epoch_end"]
local was_down = toboolean(_GET["was_down"] or false)
local netscan_report = toboolean(_GET["netscan_report"] or false)

if (not isEmptyString(search_map)) then
    -- trim search_map string
    search_map = trimString(search_map)
end
-- ##################################################################



-- ##################################################################

-- Function to retrieve data
local function retrieve_host()
    local result = ascan_utils.retrieve_hosts_to_scan(epoch)

    return ascan_rest_utils.format_overview_result(result, search_map, sort, port, was_down, netscan_report)
end

-- ##################################################################

-- REST response
rest_utils.answer(rest_utils.consts.success.ok, retrieve_host())
