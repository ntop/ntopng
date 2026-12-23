--
-- (C) 2013-26 - ntop.org
--
-- Remove a custom protocol
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"protocol_alias":"<protocol_alias>"}' http://localhost:3000/lua/rest/v2/delete/application/application.lua
--
-- Params (POST JSON body):
--   protocol_alias  string  required  Application Name
--   csrf            string            CSRF token (not needed with HTTP authentication)
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path

require "lua_utils"
local protos_utils = require("protos_utils")
local rest_utils = require("rest_utils")

-- ##################################################

-- Checking root privileges
if not isAdministrator() then
  rest_utils.answer(rest_utils.consts.err.not_granted)
  return
end

-- ##################################################

local rc = rest_utils.consts.success.ok
local res = {}

local l7_proto = _POST["protocol_alias"]
local has_protos_file = protos_utils.hasProtosFile()

if has_protos_file then
  protos_utils.deleteAppRules(l7_proto)
end

rest_utils.answer(rc, res)