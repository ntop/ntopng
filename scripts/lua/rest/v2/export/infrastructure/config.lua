--
-- (C) 2020 - ntop.org
--
-- Export the Infrastructure configurations as a JSON file
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/export/infrastructure/config.lua?download=true"
--
-- Params (GET query):
--   download  boolean  Download as file (no REST envelope)
--
dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/pro/scripts/lua/enterprise/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/import_export/?.lua;" .. package.path

require "lua_utils"

local infrastructure_import_export = require("infrastructure_import_export")
local rest_utils = require "rest_utils"
local import_export_rest_utils = require "import_export_rest_utils"

if not isAdministrator() then
    rest_utils.answer(rest_utils.consts.err.not_granted)
    return
end

if not (ntop.isEnterpriseL and ntop.isEnterpriseL()) and not (ntop.isnEdgeEnterprise and ntop.isnEdgeEnterprise()) then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

-- ################################################

local download = _GET["download"] 
local instances = {}
instances["infrastructure"] = infrastructure_import_export:create()
import_export_rest_utils.export(instances, not isEmptyString(download))
