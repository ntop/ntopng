--
-- (C) 2019-26 - ntop.org
--
dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/import_export/?.lua;" .. package.path

require "lua_utils"

local rest_utils = require "rest_utils"
local import_export_rest_utils = require "import_export_rest_utils"

local all_import_export = require "all_import_export"
local nedge_import_export = ntop.isnEdge and ntop.isnEdge() and require "nedge_import_export" or nil

--
-- Export all configurations
-- Example: curl -u admin:admin http://localhost:3000/lua/rest/v2/export/all/config.lua
--
-- Params (GET query):
--   download  boolean  Download as file (no REST envelope)
--
-- NOTE: in case of invalid login, no error is returned but redirected to login
--

local download = _GET["download"] 

if not isAdministrator() then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

local instances = {}
instances["all"] = all_import_export:create()
if nedge_import_export then
   instances["system_config"] = nedge_import_export:create()
end
import_export_rest_utils.export(instances, not isEmptyString(download))

