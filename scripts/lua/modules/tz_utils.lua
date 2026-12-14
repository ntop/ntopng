--
-- (C) 2014-26 - ntop.org
--

local dirs = ntop.getDirs()
local os_utils = require("os_utils")
local tz_utils = {}

function tz_utils.ListTimeZones()
   local tz_file = os_utils.fixPath(dirs.httpdocsdir.."/other/TimeZones.txt")
   local res = {}

   if ntop.exists(tz_file) then
      for line in io.lines(tz_file) do
	 res[#res + 1] = line
      end
   end

   return res
end

-- Set of the timezone names, built the first time it is needed
local timezone_names = nil

-- Returns true if tz is one of the timezones listed by tz_utils.ListTimeZones().
-- The text file is read only once, no matter how many times this is called
function tz_utils.isValidTimeZone(tz)
   if timezone_names == nil then
      timezone_names = {}

      for _, t in ipairs(tz_utils.ListTimeZones()) do
	 timezone_names[t] = true
      end
   end

   return (timezone_names[tz] == true)
end

function tz_utils.TimeZone()
   -- currently not portable for WINDOWS
   local f = io.open(os_utils.fixPath("/etc/timezone"), "r")
   local tz
   if f then
      tz = f:read "*l"
      f:close()
   end
   return tz
end

return tz_utils
