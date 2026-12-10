--
-- (C) 2013-26 - ntop.org
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

-- #####################################

local rest_utils = require("rest_utils")

-- #####################################

local redis_base_key = "ntopng.prefs.columns_config.%s.%s"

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

  if(isEmptyString(table_id)) then
    return(rest_utils.answer(rest_utils.consts.err.invalid_args))
  end

  local redis_key = string.format(redis_base_key, table_id, user_id)
  ntop.setCache(redis_key, json.encode(visible_columns))

  return(rest_utils.answer(rest_utils.consts.success.ok, visible_columns))
end

if(_POST.payload) then
   return(save_column_config())
else
   return("")
end

