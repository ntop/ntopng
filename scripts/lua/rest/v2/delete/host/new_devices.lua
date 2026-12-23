--
-- (C) 2013-26 - ntop.org
--
-- Delete all new devices
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/delete/host/new_devices.lua"
--
-- Params (GET query): none
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path

require "lua_utils"
local rest_utils = require "rest_utils"
local new_devices = require "new_devices"

if not isAdministrator() then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

new_devices.reset_macs()

