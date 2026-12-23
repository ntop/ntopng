--
-- (C) 2013-26 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation

--
-- Read actually date format selected by the user on the user preferences
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/timeseries/date_format.lua?is_range_picker=true"
--
-- Params (GET query):
--   is_range_picker  boolean  Format for the date range picker (true/false)
--
-- NOTE: in case of invalid login, no error is returned but redirected to login
--

local dirs = ntop.getDirs()

package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
require "http_lint" -- validates _GET/_POST: this script does not load lua_utils

local rest_utils = require("rest_utils")
require "lua_utils_generic"

local is_range_picker = toboolean(_GET["is_range_picker"]) or false


local key, time
if _SESSION then
    key = ntop.getPref('ntopng.user.' .. (_SESSION["user"] or "") .. '.date_format')
end

--dateFormat: "d/m/Y H:i", (for timerange_picker)

if(key == "big_endian") then
-- do NOT specify the ! to indicate UTC time; the time must be in Local Server Time
    if (is_range_picker) then
        time = "Y/m/d H:i"
    else
        time = "YYYY/MM/DD HH:mm:ss"
    end
elseif( key == "middle_endian") then
-- do NOT specify the ! to indicate UTC time; the time must be in Local Server Time
    if (is_range_picker) then
        time = "m/d/Y H:i"
    else
        time = "MM/DD/YYYY HH:mm:ss"
    end
else
-- do NOT specify the ! to indicate UTC time; the time must be in Local Server Time
    if (is_range_picker) then
        time = "d/m/Y H:i"
    else    
        time = "DD/MM/YYYY HH:mm:ss"
    end
end

rest_utils.answer(rest_utils.consts.success.ok, time)