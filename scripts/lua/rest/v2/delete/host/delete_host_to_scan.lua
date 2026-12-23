--
-- (C) 2013-26 - ntop.org
--
-- Remove hosts to scan
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"host":"192.168.1.10","scan_type":"<scan_type>","delete_all_scan_hosts":true}' http://localhost:3000/lua/rest/v2/delete/host/delete_host_to_scan.lua
--
-- Params (POST JSON body):
--   host                      string   Host address
--   scan_type                 string   Scan type: tcp_portscan, udp_portscan, ipv4_netscan (the ids of get/host/active_scan_type_list.lua)
--   delete_all_scan_hosts     boolean  true: remove every host
--   delete_failed_scan_hosts  boolean  true: remove the hosts whose last scan failed
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/host/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/active_scan/?.lua;" .. package.path



require "http_lint"
local rest_utils = require "rest_utils"
local ascan_utils = require "ascan_utils"

if not isAdministrator() then
    rest_utils.answer(rest_utils.consts.err.not_granted)
    return
end

-- A write: _POST (filled only with a valid CSRF). The flags are "true"/"false" strings:
-- "false" is true in Lua, a single delete removed every host
local host = _POST["host"]
local scan_type = _POST["scan_type"]
local delete_all_scan_hosts = toboolean(_POST["delete_all_scan_hosts"])
local delete_failed_scan_hosts = toboolean(_POST["delete_failed_scan_hosts"])

if not delete_all_scan_hosts and not delete_failed_scan_hosts then
    if isEmptyString(host) or isEmptyString(scan_type) then
        rest_utils.answer(rest_utils.consts.err.bad_content)
        return
    end
end

local del_result = 0

if delete_all_scan_hosts then
    -- Delete all hosts to scan
    del_result = ascan_utils.delete_host_to_scan(nil, nil, true)
elseif delete_failed_scan_hosts then
    -- Only delete hosts whose last scan failed (host down or unreachable)
    del_result = ascan_utils.delete_failed_hosts_to_scan()
else
    -- Only delete a host and a scan type
    del_result = ascan_utils.delete_host_to_scan(host, scan_type, false)
end

if del_result then
    rest_utils.answer(rest_utils.consts.success.ok)
else
    rest_utils.answer(rest_utils.consts.err.internal_error)
end
