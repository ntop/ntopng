--
-- (C) 2019-26 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"
local rest_utils = require "rest_utils"
local checks = require "checks"

--
-- Read all the defined syslog producer typed
-- Example: curl -u admin:admin -H "Content-Type: application/json" http://localhost:3000/lua/rest/v2/get/syslog/producer/consts.lua
--
-- Params (GET query): none
--
-- NOTE: in case of invalid login, no error is returned but redirected to login
--

local rc = rest_utils.consts.success.ok
local res = {}

local res = {};
local syslog_scripts = checks.listScripts(checks.script_types.syslog, "syslog")
for k, v in pairs(syslog_scripts) do
  res[#res + 1] = { title = i18n(v.."_collector.title"), value = v  }
end

rest_utils.answer(rc, res)
