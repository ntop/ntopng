--
-- (C) 2013-26 - ntop.org
--
-- Change the custom hosts for a specific category
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"category":"<category>","custom_hosts":"<custom_hosts>","category_alias":"<category_alias>"}' http://localhost:3000/lua/rest/v2/edit/category/category.lua
--
-- Params (POST JSON body):
--   category        string  required  Category, formatted as cat_{id}, where ID is the ID of the category
--   custom_hosts    string  required  List of Hosts, Networks, Domain Names, separated by comma
--   category_alias  string  required  Alias of the Category
--
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "http_lint"
local categories_utils = require "categories_utils"
local lists_utils = require "lists_utils"
local rest_utils = require "rest_utils"

-- #################################

-- Checking root privileges
if not isAdministrator() then
  rest_utils.answer(rest_utils.consts.err.not_granted)
  return
end

local category_id = tonumber(split(_POST["category"], "cat_")[2])
local hosts_list = _POST["custom_hosts"]
local category_alias = _POST["category_alias"]
local hosts_ok = {}

local hosts = split(hosts_list, ",")

for _, host in ipairs(hosts) do
  if not isEmptyString(host) then
    local matched_category = ntop.matchCustomCategory(host)

    if not ((matched_category ~= nil) and (matched_category ~= category_id)) then
      hosts_ok[#hosts_ok + 1] = host
    end
  end
end

categories_utils.updateCustomCategoryHosts(category_id, hosts_ok)
categories_utils.updateCategoryName(category_id, category_alias)

lists_utils.reloadLists()

rest_utils.answer(rest_utils.consts.success.ok)
