--
-- (C) 2014-26 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
-- GET /lua/rest/v2/get/ntopng/test_url_connectivity.lua
--
-- Tests whether a URL is reachable from ntopng.
-- Used by the Vue preferences page for Wazuh, LLM provider URLs, etc.
--
-- Query params:
--   url  - the URL to test (required)
--
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/ntopng/test_url_connectivity.lua?url=<url>"
--
-- Params (GET query):
--   url  string  An URL
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"

local rest_utils = require "rest_utils"
local auth       = require "auth"

local function connection_failed(detail)
   local message = i18n("prefs.vue_prefs.connection_failed") or
      "Unable to reach the server. Check the URL and network connectivity, or start ntopng with --insecure for unsafe TLS certificates."

   if not isEmptyString(detail) then
      message = message .. ": " .. detail
   end

   rest_utils.answer(rest_utils.consts.err.bad_content, { message = message })
end


if not auth.has_capability(auth.capabilities.preferences) then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

local url = _GET["url"] or ""

if isEmptyString(url) then
   rest_utils.answer(rest_utils.consts.err.invalid_args, { message = i18n("prefs.missing_url") })
   return
end

-- Strip trailing slash for cleaner display
url = url:gsub("/$", "")

local rc = ntop.httpGet(url, nil, nil, 5 --[[timeout secs]], true --[[return_content]])

if type(rc) ~= "table" then
   connection_failed()
   return
end

local response_code = tonumber(rc.RESPONSE_CODE) or 0

if not isEmptyString(rc.ERROR) or response_code == 0 then
   connection_failed(rc.ERROR)
   return
end

if response_code >= 500 then
   connection_failed(string.format("HTTP %d", response_code))
   return
end

rest_utils.answer(rest_utils.consts.success.ok, { message = i18n("prefs.vue_prefs.connection_successful") or "Connection successful" })
