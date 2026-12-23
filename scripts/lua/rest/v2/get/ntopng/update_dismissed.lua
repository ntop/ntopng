--
-- (C) 2013-26 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
-- GET /lua/rest/v2/get/ntopng/update_dismissed.lua
--
-- Returns the previously dismissed update version stored in Redis.
--
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/ntopng/update_dismissed.lua"
--
-- Params (GET query): none
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"
local rest_utils = require "rest_utils"

if not isAdministrator() then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

local version = ntop.getCache("ntopng.prefs.update_available") or ""

rest_utils.answer(rest_utils.consts.success.ok, { version = version })
