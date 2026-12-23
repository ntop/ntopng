--
-- (C) 2013-26 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
--
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"table_id":"<table_id>"}' http://localhost:3000/lua/rest/v2/add/tables/user_columns_config.lua
--
-- Params (POST JSON body):
--   table_id  string  required  Id of the GUI table (httpdocs/tables_config) the settings belong to
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

-- #####################################

local rest_utils = require("rest_utils")

-- #####################################

local redis_base_key = "ntopng.prefs.columns_config.%s.%s"

-- The layouts are kept with no expiration: bound what a user can store.
-- The GUI saves a few KB for each table (tables have at most some tens of columns)
local max_table_id_len = 64
local max_layout_len = 32768
local max_num_layouts = 512

-- #####################################

-- @brief Number of layouts saved by a user
local function get_num_layouts(user_id)
   local num_layouts = 0

   -- NOTE: the user name is not put in the pattern as it can contain glob characters
   for key, _ in pairs(ntop.getKeysCache(string.format(redis_base_key, "*", "*")) or {}) do
      -- Table ids have no dots (user names can): the user name follows the first one
      if key:match("^ntopng%.prefs%.columns_config%.[^%.]+%.(.*)$") == user_id then
         num_layouts = num_layouts + 1
      end
   end

   return num_layouts
end

-- #####################################

-- @brief Save columns configurations
local function save_column_config()
   require "lua_utils"
   local json = require "dkjson"
   local payload = json.decode(_POST.payload)
   local visible_columns = payload.visible_columns_ids
   -- Validated by http_lint, unlike the raw payload
   local table_id = _POST["table_id"]
   local user_id = _SESSION["user"]

  if(isEmptyString(table_id)) or (#table_id > max_table_id_len) or (type(visible_columns) ~= "table") then
    return(rest_utils.answer(rest_utils.consts.err.invalid_args))
  end

  local layout = json.encode(visible_columns)
  local redis_key = string.format(redis_base_key, table_id, user_id)

  -- A layout that already exists can always be updated
  if(#layout > max_layout_len)
     or (isEmptyString(ntop.getCache(redis_key)) and (get_num_layouts(user_id) >= max_num_layouts)) then
    return(rest_utils.answer(rest_utils.consts.err.invalid_args))
  end

  ntop.setCache(redis_key, layout)

  return(rest_utils.answer(rest_utils.consts.success.ok, visible_columns))
end

if(_POST.payload) then
   return(save_column_config())
else
   return("")
end

