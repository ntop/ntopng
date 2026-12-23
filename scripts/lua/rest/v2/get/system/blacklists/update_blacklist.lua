--
-- (C) 2013-26 - ntop.org
--
-- Update a blacklist now
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/system/blacklists/update_blacklist.lua?list_name=<list_name>"
--
-- Params (GET query):
--   list_name  string  required  Name of the list
--
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
require "http_lint" -- validates _GET/_POST: this script does not load lua_utils

require "ntop_utils"
local rest_utils = require "rest_utils"
local lists_utils = require "lists_utils"
if not isAdministrator() then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

local list_name = _GET["list_name"]

if isEmptyString(list_name) then
   rest_utils.answer(rest_utils.consts.err.bad_content)
   return 
end

-- An unknown list would get the update flag of a list that does not exist
if not lists_utils.getCategoryLists()[list_name] then
   rest_utils.answer(rest_utils.consts.err.invalid_args)
   return
end
lists_utils.updateList(list_name)

rest_utils.answer(rest_utils.consts.success.ok)