--
-- (C) 2026 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

local rest_utils = require "rest_utils"
local auth       = require "auth"

--
-- Returns the URL of every REST v2 endpoint installed but the internal ones, to show in
-- the REST API page (Developer > REST API) also the endpoints missing from the OpenAPI spec.
-- Example: curl -u admin:admin http://localhost:3000/lua/rest/v2/get/ntopng/rest_endpoints.lua
--
-- Params (GET query): none
--

if not auth.has_capability(auth.capabilities.developer) then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

local is_nedge = ntop.isnEdge and ntop.isnEdge()
local res = {}

-- Header bytes read to find the marker: it goes right after the copyright lines
local HEADER_LEN = 1024

-- A REST used only by the ntopng pages has the line "-- @internal" in its header:
-- it is left out, so the explorer lists as undocumented only the REST to document
local function isInternal(path)
   local f = io.open(path, "r")
   if not f then return false end

   local header = f:read(HEADER_LEN) or ""
   f:close()

   return header:find("\n%-%- @internal") ~= nil
end

-- Endpoint files below `dir`, as URLs below `url`
local function listEndpoints(dir, url)
   for name in pairs(ntop.readdir(dir) or {}) do
      local path = dir .. "/" .. name

      if name:sub(-4) == ".lua" then
         if not isInternal(path) then res[#res + 1] = url .. "/" .. name end
      elseif (name:sub(1, 1) ~= ".") and ntop.isdir(path)
         -- nEdge endpoints only on nEdge
         and (is_nedge or (name ~= "nedge")) then
         listEndpoints(path, url .. "/" .. name)
      end
   end
end

listEndpoints(dirs.installdir .. "/scripts/lua/rest/v2", "/lua/rest/v2")

if ntop.isPro() then
   listEndpoints(dirs.installdir .. "/pro/scripts/lua/rest/v2", "/lua/pro/rest/v2")
end

table.sort(res)

rest_utils.answer(rest_utils.consts.success.ok, res)
