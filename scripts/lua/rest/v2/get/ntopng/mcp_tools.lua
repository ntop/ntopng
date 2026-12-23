--
-- (C) 2013-26 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
-- GET /lua/rest/v2/get/ntopng/mcp_tools.lua
--
-- Tools exposed by the ntopng MCP server (/lua/rest/v2/exec/llm/mcp.lua), as in
-- its "tools/list": name, description, input schema and annotations.
-- Admin only. The nAnalyst tools are listed when the license includes them.
--
-- Example: curl -u admin:admin http://localhost:3000/lua/rest/v2/get/ntopng/mcp_tools.lua
--
-- Params (GET query): none
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/llm/?.lua;" .. package.path

require "lua_utils"
require "check_redis_prefs"
local rest_utils = require("rest_utils")

if not isAdministrator() then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

local tools = require("tools")

if isnAnalystAvailable() then
   package.path = dirs.installdir .. "/pro/scripts/lua/modules/?.lua;" .. package.path
   package.path = dirs.installdir .. "/pro/scripts/lua/modules/llm/?.lua;" .. package.path

   local ok, pro_tools = pcall(require, "pro_tools")
   if ok and pro_tools then tools = pro_tools end
end

local list = {}

for name, entry in pairs(tools._registry) do
   list[#list + 1] = {
      name                = name,
      description         = entry.description,
      parameters          = entry.parameters,
      license             = entry.license,
      read_only           = entry.read_only,
      artifact            = entry.artifact,
      requires_clickhouse = entry.requires_clickhouse,
   }
end

table.sort(list, function(a, b) return a.name < b.name end)

rest_utils.answer(rest_utils.consts.success.ok, { tools = list, total = #list })
