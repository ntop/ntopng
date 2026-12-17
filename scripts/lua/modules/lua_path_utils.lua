--
-- (C) 2014-26 - ntop.org
--

local lua_path_utils = {}

-- ########################################################

function string.starts(String,Start)
   return string.sub(String,1,string.len(Start)) == Start
end

-- ########################################################

function lua_path_utils.package_path_prepend(path)
   local include_path = path.."/?.lua;"
   -- Plain search: the path contains pattern characters (? . -)
   local pos = package.path:find(include_path, 1, true)

   if pos == 1 then return end -- Already first

   -- If the path is already inside package.path, we remove it, before prepending it
   if pos then
      package.path = package.path:sub(1, pos - 1)..package.path:sub(pos + #include_path)
   end

   package.path = include_path..package.path
end

-- ########################################################

return lua_path_utils

