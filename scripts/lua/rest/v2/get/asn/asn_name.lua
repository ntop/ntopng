--
-- (C) 2013-26 - ntop.org
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"
local rest_utils = require "rest_utils"

--
-- Get AS Name from IP
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"ip":"192.168.1.10"}' http://localhost:3000/lua/rest/v2/get/asn/asn_name.lua
--
-- Params (POST JSON body):
--   ip  integer  required  IP Address
--
-- NOTE: in case of invalid login, no error is returned but redirected to login
--

local ip = _GET['ip']

if isEmptyString(ip) then
   rest_utils.answer(rest_utils.consts.err.invalid_args)
   return
end
local rc = rest_utils.consts.success.ok

local label = ntop.getASName(ip)

rest_utils.answer(rc, label)
