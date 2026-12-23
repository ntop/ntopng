--
-- (C) 2013-26 - ntop.org
--
-- Get the blacklists
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/system/blacklists/blacklists.lua?category=<category>&enabled_status=<enabled_status>"
--
-- Params (GET query):
--   category        string  Category id
--   enabled_status  string  enabled (default), disabled or all
--
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
require "http_lint" -- validates _GET/_POST: this script does not load lua_utils

require "ntop_utils"
require "lua_utils_get"
local rest_utils = require "rest_utils"
local lists_utils = require "lists_utils"

if not isAdministrator() then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

local rsp = {}
local category_filter = _GET["category"]
-- Enabled lists by default: the first option of the Status filter (blacklists_filters.lua), the one
-- the table shows when the filter is not set
local enabled_status = _GET["enabled_status"] or "enabled"
local lists = lists_utils.getCategoryLists()

-- ################################################

local function getListStatusLabel(list)
    if not list.enabled then
        return "disabled"
    end

    if list.status.last_error then
        return "error"
    end

    return "enabled"
end

-- ################################################

for list_name, list in pairs(lists) do
    local catname = interface.getnDPICategoryName(tonumber(list.category))

    if ((not isEmptyString(category_filter)) and (category_filter ~= catname)) then
        goto continue
    end

    if enabled_status == "disabled" and list.enabled then
        goto continue
    elseif enabled_status == "enabled" and not list.enabled then
        goto continue
    end

    rsp[#rsp + 1] = {
        name = list_name,
        status = getListStatusLabel(list),
        category = getCategoryLabel(catname, list.category),
        update_frequency = list.update_interval,
        last_update = list.status.last_update,
        entries = list.status.num_hosts,
        hits = list.status.num_hits.current,
        url = list.url,
        category_id = list.category
    }

    ::continue::
end

rest_utils.extended_answer(rest_utils.consts.success.ok, rsp, {
    ["recordsTotal"] = 0
})
