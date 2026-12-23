--
-- (C) 2013-26 - ntop.org
--
-- Edit a blacklist
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"list_name":"<list_name>","list_enabled":"<list_enabled>","list_update":1}' http://localhost:3000/lua/rest/v2/edit/system/edit_blacklist.lua
--
-- Params (POST JSON body):
--   list_name     string   required  Name of the list (get/system/blacklists/blacklists.lua)
--   list_enabled  string   required  on to enable it, anything else to disable it
--   url           string             Download URL (required unless reset_url)
--   reset_url     boolean            Restore the default URL
--   list_update   integer  required  Update interval in seconds
--
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "ntop_utils"
require "http_lint"
local rest_utils = require "rest_utils"
local lists_utils = require "lists_utils"

-- #################################

-- Checking root privileges
if not isAdministrator() then
  rest_utils.answer(rest_utils.consts.err.not_granted)
  return
end

-- #################################

local enabled = _POST["list_enabled"]
local list_name = _POST["list_name"]
local url = _POST["url"]
local reset_url = _POST["reset_url"] or false
local list_update = tonumber(_POST["list_update"])

if enabled == "on" then
    enabled = true
else
    enabled = false
end
if isEmptyString(enabled) or isEmptyString(list_name) or (isEmptyString(url) and not reset_url) or
    isEmptyString(list_update) then
    rest_utils.answer(rest_utils.consts.err.bad_content)
    return
end

-- An unknown list would be ignored (edit) or break the URL reset
if not lists_utils.getCategoryLists()[list_name] then
    rest_utils.answer(rest_utils.consts.err.invalid_args)
    return
end

if (reset_url) then
    lists_utils.reset_blacklist_url(list_name, enabled)
else
    url = string.gsub(url, "http:__", "http://")
    url = string.gsub(url, "https:__", "https://")

    lists_utils.editList(list_name, {
        enabled = enabled,
        category = nil,
        url = url,
        update_interval = list_update
    })
end

rest_utils.answer(rest_utils.consts.success.ok)
