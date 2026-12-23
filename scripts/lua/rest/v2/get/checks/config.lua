--
-- (C) 2019-26 - ntop.org
--
dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/import_export/?.lua;" .. package.path

require "lua_utils"

local checks_import_export = require "checks_import_export"
local json = require ("dkjson")
local rest_utils = require("rest_utils")

--
-- Read checks configuration
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/checks/config.lua?download=true"
--
-- Params (GET query):
--   download  boolean  required  Download the data or not
--
-- NOTE: in case of invalid login, no error is returned but redirected to login
--

local download = _GET["download"] 

if not isAdministrator() then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

local checks_import_export = checks_import_export:create()
local res = checks_import_export:export()

if isEmptyString(download) then
   rest_utils.answer(rest_utils.consts.success.ok, res)
else
   sendHTTPContentTypeHeader('application/json', 'attachment; filename="scripts_configuration.json"')
   print(json.encode(res, nil))
end
