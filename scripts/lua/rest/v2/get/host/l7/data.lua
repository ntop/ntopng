--
-- (C) 2013-26 - ntop.org
--
-- Get the nDPI applications or categories of a host
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/host/l7/data.lua?host=192.168.1.10"
--
-- Params (GET query):
--   ifid      integer            Interface identifier
--   host      string   required  Host address
--   vlan      integer            VLAN ID
--   view      string             applications, or categories (any other value)
--   category  string             Applications view: only the applications whose default nDPI category has this name (e.g. Web)
--

dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

-- Imports
require "lua_utils"
local rest_utils = require "rest_utils"

local ifid       = _GET["ifid"]
local host_ip    = _GET["host"]
local vlan       = _GET["vlan"]

if isEmptyString(ifid) then
   ifid = interface.getId()
end

interface.select(ifid)

if isEmptyString(host_ip) then
   rest_utils.answer(rest_utils.consts.err.invalid_host)
   return
end

if not isEmptyString(vlan) then
   vlan = tonumber(vlan)
end

local view = _GET["view"]
local category_filter = _GET["category"]
local host = interface.getHostInfo(host_ip, vlan) or {}
local total_bytes = 0
local rsp = {}

-- Applications
if view == 'applications' and host then
  local host_applications = host["ndpi"] or {}

  -- Calculate the total bytes sent and received, to calculate the percentages
  for _, v in pairs(host_applications) do
    total_bytes = total_bytes + (v["bytes.rcvd"] or 0) + (v["bytes.sent"] or 0)
  end

  -- Now format the values (the percentage stays of the whole host traffic, also with a category filter)
  for k, v in pairs(host_applications) do
    local tot_l7_bytes = (v["bytes.sent"] or 0) + (v["bytes.rcvd"] or 0)
    local proto_id = interface.getnDPIProtoId(k)
    -- The default category of the application (the host counts its categories per flow, custom ones included)
    local category = ntop.getnDPIProtoCategory(proto_id) or {}

    if isEmptyString(category_filter) or category.name == category_filter then
      rsp[#rsp + 1] = {
        application = {
          id = proto_id,
          label = k,
        },
        -- The name, as the category pie chart (cat_data.lua) shows it
        category    = category.name,
        breed       = v["breed"],
        duration    = (v["duration"] or 0),
        bytes_sent  = (v["bytes.sent"] or 0),
        bytes_rcvd  = (v["bytes.rcvd"] or 0),
        tot_bytes   = tot_l7_bytes,
        percentage  = (tot_l7_bytes * 100) / total_bytes,
      }
    end
  end
elseif host then
-- Categories
  local categories_utils = require "categories_utils"
  local host_categories = host["ndpi_categories"] or {}

  -- Calculate the total bytes sent and received, to calculate the percentages
  for _, v in pairs(host_categories) do
    total_bytes = total_bytes + (v["bytes"] or 0)
  end

  -- Now format the values
  for k, v in pairs(host_categories) do
    rsp[#rsp + 1] = {
      category     = {
        id = interface.getnDPICategoryId(k),
        label = getCategoryLabel(k, v.category),
      },
      applications = categories_utils.get_category_protocols_list(v.category, true),
      duration     = (v["duration"] or 0),
      tot_bytes    = (v["bytes"] or 0),
      percentage   = ((v["bytes"] or 0) * 100) / total_bytes,
    }
  end
end

rest_utils.answer(rest_utils.consts.success.ok, rsp)
