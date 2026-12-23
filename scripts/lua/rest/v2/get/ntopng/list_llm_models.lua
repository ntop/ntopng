--
-- (C) 2014-26 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
-- GET /lua/rest/v2/get/ntopng/list_llm_models.lua
--
-- Lists the models of an LLM provider (GET <base>/v1/models, OpenAI and Anthropic).
-- Query params:
--   url       - the chat endpoint URL of the provider (required)
--   llm_token - bearer / API key
--   llm_key   - entry key name, used to detect the provider (e.g. "anthropic_url")
--
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/ntopng/list_llm_models.lua?url=<url>&llm_token=<llm_token>&llm_key=<llm_key>"
--
-- Params (GET query):
--   url        string  An URL
--   llm_token  string  LLM API key / bearer token (test_llm_connectivity)
--   llm_key    string  entry key name for provider detection (test_llm_connectivity)
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"

local rest_utils = require "rest_utils"
local auth       = require "auth"
local json       = require "dkjson"

local MODELS_TIMEOUT = 10
local ANTHROPIC_MAX_PAGE_SIZE = 1000

if not auth.has_capability(auth.capabilities.preferences) then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

local url   = _GET["url"]       or ""
local token = _GET["llm_token"] or ""
local key   = _GET["llm_key"]   or ""

if isEmptyString(url) then
   rest_utils.answer(rest_utils.consts.err.invalid_args, { message = "URL is required" })
   return
end

local is_anthropic = (key:find("anthropic") ~= nil)

-- The token of the provider setup, when the page did not send the one being edited
if isEmptyString(token) then
   token = ntop.getPref("ntopng.prefs.llm." .. key:gsub("_url$", "") .. "_token")
end
local models_url = url:gsub("/v1/.*$", "") .. "/v1/models"

if is_anthropic then
   models_url = models_url .. "?limit=" .. ANTHROPIC_MAX_PAGE_SIZE
end

local rc = ntop.httpGet(models_url, nil, nil, MODELS_TIMEOUT, true, false, true, 0,
   (not is_anthropic and not isEmptyString(token)) and token or nil,
   (is_anthropic and not isEmptyString(token)) and token or nil,
   MODELS_TIMEOUT,
   is_anthropic and "anthropic-version: 2023-06-01" or nil)

local response = type(rc) == "table" and json.decode(rc.CONTENT or "") or nil

if rc and rc.RESPONSE_CODE == 200 and type(response) == "table" and type(response.data) == "table" then
   local models = {}

   for _, model in ipairs(response.data) do
      models[#models + 1] = model.id
   end

   table.sort(models)
   rest_utils.answer(rest_utils.consts.success.ok, { models = models })
   return
end

local message = type(response) == "table" and type(response.error) == "table" and response.error.message
rest_utils.answer(rest_utils.consts.err.bad_content, { message = message or "Unable to list the models" })
