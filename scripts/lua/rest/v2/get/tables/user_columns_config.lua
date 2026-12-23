--
-- (C) 2013-26 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
--
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/tables/user_columns_config.lua?table_id=<table_id>"
--
-- Params (GET query):
--   table_id  string  required  Id of the GUI table (httpdocs/tables_config) the settings belong to
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

-- #####################################

local rest_utils = require("rest_utils")

-- #####################################

local redis_base_key = "ntopng.prefs.columns_config.%s.%s"

-- #####################################
-- @brief Retrieves columns configurations
local function get_column_config()
   require "lua_utils"
   local json = require "dkjson"
   local table_id = _GET["table_id"]
   local user_id = _SESSION["user"]
   
   if(isEmptyString(table_id)) then
      rest_utils.answer(rest_utils.consts.err.invalid_args)
      return
   end
   
   local redis_key = string.format(redis_base_key, table_id, user_id)   

   local visible_columns = ntop.getCache(redis_key) or {}
   if visible_columns == nil or visible_columns == "" then
      visible_columns = {}
   else
      visible_columns = json.decode(visible_columns)
   end
   
   return(rest_utils.answer(rest_utils.consts.success.ok, visible_columns))
end

return(get_column_config())


