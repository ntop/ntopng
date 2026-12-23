--
-- (C) 2020 - ntop.org
--
dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/pro/scripts/lua/enterprise/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/import_export/?.lua;" .. package.path

require "lua_utils"

local infrastructure_import_export = require("infrastructure_import_export")
local rest_utils = require "rest_utils"
local import_export_rest_utils = require "import_export_rest_utils"

--
-- Reset infrastructure Dashboard configuration
-- Example: curl -u admin:admin http://localhost:3000/lua/rest/v2/reset/infrastructure/config.lua
--
-- Params (POST JSON body): none
--
-- NOTE: in case of invalid login, no error is returned but redirected to login
--

if not isAdministrator() then
    rest_utils.answer(rest_utils.consts.err.not_granted)
    return
end

if not (ntop.isEnterpriseL and ntop.isEnterpriseL()) and not (ntop.isnEdgeEnterprise and ntop.isnEdgeEnterprise()) then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

local instances = {}
instances["infrastructure"] = infrastructure_import_export:create()
import_export_rest_utils.reset(instances)

