--
-- (C) 2013-26 - ntop.org
--
-- Export the nDPI category rules
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/ndpi/export/categories.lua"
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

fname = "ndpi_categories.txt"

sendHTTPContentTypeHeader('text/plain', 'attachment; filename="'..fname..'"')
interface.dumpnDPICategoryId()

