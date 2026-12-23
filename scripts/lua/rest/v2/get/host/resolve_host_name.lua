--
-- (C) 2013-26 - ntop.org
--
-- Resolve the name of a host
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/host/resolve_host_name.lua?host=192.168.1.10"
--
-- Params (GET query):
--   host  string  required  Host IP
--
dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/host/?.lua;" .. package.path


-- http_lint (validates _GET/_POST) + the light modules of rest_utils, not the whole lua_utils
require "http_lint"
local rest_utils = require "rest_utils"

local host = _GET["host"]

if isEmptyString(host) then
    rest_utils.answer(rest_utils.consts.err.invalid_args)
    return
end

local result = ntop.resolveHost(host,true)
-- FIXME 

if result == nil then
    result = "no_success"
end
rest_utils.answer(rest_utils.consts.success.ok, result)
