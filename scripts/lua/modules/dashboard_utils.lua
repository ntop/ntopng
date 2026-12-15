--
-- (C) 2023 - ntop.org
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/active_scan/?.lua;" .. package.path

require "lua_utils"
require "lua_utils_get"
local os_utils = require "os_utils"
local rest_utils = require "rest_utils"
local lua_path_utils = require "lua_path_utils"
local file_utils = require "file_utils"
local json = require "dkjson"
-- Light: ascan_utils loads the scan modules, recipients, alert_consts, ...
local ascan_status_utils = require "ascan_status_utils"
local prefs = ntop.getPrefs()

local dashboard_utils = {}

-- ##############################################

-- Historical flows (ClickHouse), for users allowed to see them
local function is_clickhouse_available()
   local auth = require "auth"

   return ntop.isClickHouseEnabled() and auth.has_capability(auth.capabilities.historical_flows)
end

local function is_l7_timeseries_available()
   return areInterfaceL7TimeseriesEnabled()
end

local function is_asn_timeseries_available()
   return ntop.getPref("ntopng.prefs.asn_rrd_creation") == "1"
end

-- Issues (Enterprise XXL+, Issues preference on), for users allowed to see the alerts
local function is_issues_available()
   if not (ntop.issuesIsEnabled and ntop.issuesIsEnabled()) then
      return false
   end

   package.path = dirs.installdir .. "/pro/scripts/lua/modules/issues/?.lua;" .. package.path
   local auth = require "auth"
   local issue_utils = require "issue_utils"

   return issue_utils.is_enabled() and auth.has_capability(auth.capabilities.alerts)
end

dashboard_utils.module_available = {
   ['historical_flows']   = is_clickhouse_available,
   ['active_scan'] = ascan_status_utils.is_available,
   ['l7_timeseries'] = is_l7_timeseries_available,
   ['asn_timeseries'] = is_asn_timeseries_available,
   ['packet_interface'] = interface.isPacketInterface,
   ['zmq_interface'] = interface.isZMQInterface,
   ['issues'] = is_issues_available,
}

-- ##############################################

local function check_requires(requires)
   local info = ntop.getInfo()

   if not requires then
      return true
   end

   if requires.model then
      local model = requires.model
      if     model == 'pro' and not info['pro.release']                   then return false
      elseif model == 'm'   and not info['version.enterprise_m_edition']  then return false
      elseif model == 'l'   and not info['version.enterprise_l_edition']  then return false
      elseif model == 'xl'  and not info['version.enterprise_xl_edition'] then return false
      end
   end

   if requires.modules then
      for _, module in ipairs(requires.modules) do
         local neg = false
         if string.sub(module, 1, 1) == "!" then
            neg = true
            module = string.sub(module, 2)
         end

         if not neg then
            if not dashboard_utils.module_available[module] or
               not dashboard_utils.module_available[module]() then
               return false
            end
         else
            if dashboard_utils.module_available[module] and
               dashboard_utils.module_available[module]() then
               return false
            end
         end
      end
   end

   return true
end

-- ##############################################

-- Get all configured dashboard templates
local function get_templates_from_dir(templates_dir)
   local templates = {}

   local templates_names = ntop.readdir(templates_dir)

   for template_name in pairs(templates_names) do
      if not ends(template_name, ".json") then
         goto continue
      end

      local template_path = os_utils.fixPath(templates_dir .. "/" .. template_name)

      local template = file_utils.read_json_file(template_path)

      if not template then
         goto continue
      end

      if not check_requires(template.requires) then
         goto continue
      end

      local filtered_components = {}
      for _, c in ipairs(template.components) do
         if check_requires(c.requires) then
            filtered_components[#filtered_components+1] = c
         elseif c.requires.unavailable_i18n then
            -- Keep the component and tell the user why it has no data
            c.unavailable_i18n = c.requires.unavailable_i18n
            filtered_components[#filtered_components+1] = c
         end
      end
      template.components = filtered_components

      template_name = template_name:sub(1, #template_name - 5)

      if template ~= nil then
         template.id = template_name
         templates[template_name] = template
      end

      ::continue::
   end

   return templates
end

-- ##############################################

-- Get all configured dashboard templates
function dashboard_utils.get_templates(templates_dirs)
   local templates = {}

   if type(templates_dirs) == "string" then
      templates = get_templates_from_dir(templates_dirs)
   else -- array of dir
      for _, dir in ipairs(templates_dirs) do
          local dir_templates = get_templates_from_dir(dir)
          templates = table.merge(templates, dir_templates)
      end
   end

   return templates
end

-- #################################################################

function dashboard_utils.get_widgets_definitions()
   local path = os_utils.fixPath(dirs.installdir .. "/scripts/templates/widgets.json")

   local definitions = file_utils.read_json_file(path)

   if not definitions or not definitions.widgets then
      return {}
   end

   return definitions.widgets
end

-- #################################################################

function dashboard_utils.get_widgets_definitions_by_id()
   local widgets = dashboard_utils.get_widgets_definitions()

   local widgets_by_id = {}
   for _, c in ipairs(widgets) do
      widgets_by_id[c.id] = c
   end

   return widgets_by_id
end

-- #################################################################

return dashboard_utils

