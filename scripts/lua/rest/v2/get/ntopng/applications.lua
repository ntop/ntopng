--
-- (C) 2013-26 - ntop.org
--
-- Read the nDPI applications with their category
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/ntopng/applications.lua?ifid=0&category=cat_5&l7proto=<l7proto>"
--
-- Params (GET query):
--   ifid      integer  Interface identifier
--   category  string   Only the applications of this category: its id, also as cat_<id> (e.g. cat_5)
--   l7proto   string   An nDPI application protocol ID, layer 7
--
dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

-- No lua_utils: http_lint validates _GET, the category label comes from
-- categories_utils (what getCategoryLabel() calls)
require "http_lint"
require "ntop_utils"
local protos_utils = require("protos_utils")
local categories_utils = require("categories_utils")
local rest_utils = require("rest_utils")

-- Table parameters
if not isAdministrator() then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

local ifid = _GET["ifid"] or interface.getId()
local proto_filter = _GET["l7proto"]
-- Category id, as cat_<id> (link of the categories table) or <id>
local category_filter = tonumber((_GET["category"] or ""):gsub("^cat_", ""), 10)

local sortPrefs = "ndpi_application_category"
local custom_protos = protos_utils.parseProtosTxt()
local proto_to_num_rules = {}
local applications = interface.getnDPIProtocols()

for proto, rules in pairs(custom_protos) do
    proto_to_num_rules[proto] = #rules
end

local function makeApplicationHostsList(appname)
    local hosts_list = {}

    for _, rule in ipairs(custom_protos[appname] or {}) do
        if rule.match ~= 'port' then
            hosts_list[#hosts_list + 1] = rule.match .. ":" .. rule.value
        else
            hosts_list[#hosts_list + 1] = rule.value
        end
    end

    return table.concat(hosts_list, ",")
end

interface.select(ifid)

local categories = interface.getnDPICategories()

local result = {}

for app_name, app_id in pairs(applications) do
    local record = {}
    local category = ntop.getnDPIProtoCategory(tonumber(app_id))
    if category_filter and category.id ~= category_filter then
        goto continue
    end
    record["application_id"] = app_id
    record["category_id"] = category.id
    record["application"] = app_name
    record["num_hosts"] = proto_to_num_rules[app_name] or 0
    record["custom_rules"] = makeApplicationHostsList(app_name)
    record["is_custom"] = ntop.isCustomApplication(tonumber(app_id))
    record["category"] = categories_utils.getCustomCategoryName(category.id, category.name)

    result[#result + 1] = record
    ::continue::
end

rest_utils.answer(rest_utils.consts.success.ok, result)
