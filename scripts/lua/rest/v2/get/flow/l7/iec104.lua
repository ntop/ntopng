--
-- (C) 2013-21 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"
local json = require ("dkjson")
local rest_utils = require("rest_utils")

--
-- Read number of active flows per protocol
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/flow/l7/iec104.lua?ifid=0&flow_key=1&flow_hash_id=1"
--
-- Params (GET query):
--   ifid          number  required  An ntopng interface ID
--   flow_key      number  required  The key of the flow
--   flow_hash_id  number  required  The ID uniquely identifying the flow in the hash table
--
-- NOTE: in case of invalid login, no error is returned but redirected to login
--

local rc = rest_utils.consts.success.ok
local res = {}

local ifid = _GET["ifid"]
local flow_key = _GET["flow_key"]
local flow_hash_id = _GET["flow_hash_id"]

if isEmptyString(flow_key) or isEmptyString(flow_hash_id) then
   rest_utils.answer(rest_utils.consts.err.missing_parameters, {"Required parameters: flow_key and flow_hash_id"})
   return
end

if isEmptyString(ifid) then
   rest_utils.answer(rest_utils.consts.err.invalid_interface)
   return
end

interface.select(ifid)

local flow = interface.findFlowByKeyAndHashId(tonumber(flow_key), tonumber(flow_hash_id))

-- The flow is gone (idle and purged) or the key is wrong
if flow == nil then
   rest_utils.answer(rest_utils.consts.err.not_found)
   return
end

local res = {}

if(flow.iec104) then
   res = flow.iec104
end

rest_utils.answer(rc, res)
