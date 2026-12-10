--
-- (C) 2019-26 - ntop.org
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"
local json = require("dkjson")
local endpoints = require("endpoints")
local rest_utils = require "rest_utils"
local auth = require "auth"

-- ################################################

if not auth.has_capability(auth.capabilities.notifications) then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

-- ################################################

local action = _POST["action"]

sendHTTPContentTypeHeader('application/json')

local endpoint_id = _POST["endpoint_id"]
local endpoint_conf_name = _POST["endpoint_conf_name"]

local response = {}

-- The type of the endpoint to add, or of the existing endpoint to edit/remove
local endpoint_conf_type = _POST["endpoint_conf_type"]

if (action == "edit") or (action == "remove") then
   endpoint_conf_type = endpoints.get_endpoint_config(endpoint_id).endpoint_key
end

local endpoint_type = endpoints.get_types()[endpoint_conf_type]

if endpoint_type and endpoint_type.builtin then
   -- Builtin endpoints (e.g., the alert database) are created by ntopng itself (see recipients.initialize)
   -- and must not be added, edited or removed by users: the UI disables the buttons, this enforces it server-side
   response.result = {status = "failed", error = {type = "endpoint_config_builtin"}}
elseif (action == "add") then
    response.result = endpoints.add_config(endpoint_conf_type, endpoint_conf_name, _POST)
elseif (action == "edit") then
   response.result = endpoints.edit_config(endpoint_id, endpoint_conf_name, _POST)
elseif (action == "remove") then
    response.result = endpoints.delete_config(endpoint_id)
end

print(json.encode(response))
