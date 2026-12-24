--
-- (C) 2014-26 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
-- GET /lua/rest/v2/get/ntopng/test_wazuh_connectivity.lua
--
-- Tests Wazuh credentials by hitting /security/user/authenticate?raw=true (API) or / (indexer).
-- Query params:
--   url      - Wazuh base URL (required)
--   username - Wazuh username (required)
--   password - Wazuh password (required)
--
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/ntopng/test_wazuh_connectivity.lua?url=<url>&username=mario&password=<password>"
--
-- Params (GET query):
--   url       string  An URL
--   username  string  A ntopng user name, new or existing
--   password  string  User password
--   llm_key   string  entry key name for provider detection (test_llm_connectivity)
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"

local rest_utils = require "rest_utils"
local auth       = require "auth"

if not auth.has_capability(auth.capabilities.preferences) then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

local url      = _GET["url"]      or ""
local username = _GET["username"] or ""
local password = _GET["password"] or ""

if isEmptyString(url) then
   rest_utils.answer(rest_utils.consts.err.invalid_args, { message = i18n("prefs.wazuh_missing_url") })
   return
end

url = url:gsub("/$", "")

-- The indexer (llm_key: the preference being tested) answers its root with the cluster info, the API gives a token
local test_url = url .. "/security/user/authenticate?raw=true"
if _GET["llm_key"] == "wazuh_indexer_url" then
   test_url = url .. "/"
end
local rc = ntop.httpGet(test_url, username, password, 8 --[[timeout]], true --[[return_content]])

if rc == nil or (type(rc) == "table" and (rc.RESPONSE_CODE == nil or rc.RESPONSE_CODE == 0)) then
   rest_utils.answer(rest_utils.consts.err.bad_content, { message = i18n("prefs.wazuh_unreachable") })
   return
end

if type(rc) == "table" and rc.RESPONSE_CODE ~= 200 then
   rest_utils.answer(rest_utils.consts.err.bad_content, { message = i18n("prefs.wazuh_auth_failed") })
   return
end

if type(rc) == "table" and isEmptyString(rc.CONTENT) then
   rest_utils.answer(rest_utils.consts.err.bad_content, { message = i18n("prefs.wazuh_connection_failed") })
   return
end

rest_utils.answer(rest_utils.consts.success.ok, { message = i18n("prefs.wazuh_connection_ok") })
