--
-- (C) 2026 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/timeseries/handlers/?.lua;" .. package.path

require "lua_utils"
local rest_utils = require "rest_utils"
local format_utils = require "format_utils"
local ts_all_asn = require "ts_all_asn"

--
-- Search/paginate the ASNs with a traffic timeseries for the metrics select of the AS
-- historical charts. The id is the metric query.
--
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/timeseries/asn_options.lua?ifid=0&epoch_begin=1735689600"
--
-- Params (GET query):
--   ifid         number  required  An ntopng interface ID
--   epoch_begin  number  required  A timestamp value to indicate start time
--   map_search   string            Text searched in the entity (e.g. part of an IP), or an issue ID (e.g. 1573 or #1573)
--   start        number            Starting record (e.g. start=100, it will start returning records from the 101st)
--   length       number            Maximum number of records to get: 1000 if not set, at most 10000 (a larger value returns 10000). recordsTotal is the number of records matching the filters: read the others with start and length, or download all of them with format=txt (CSV, ClickHouse only, no limit)
--

local ifid = tonumber(_GET["ifid"])
local epoch_begin = tonumber(_GET["epoch_begin"])
local map_search = string.lower(_GET["map_search"] or "")
local start = math.max(0, math.floor(tonumber(_GET["start"]) or 0))
local length = math.max(0, math.floor(tonumber(_GET["length"]) or 20))

if (not ifid) or (not epoch_begin) then
   rest_utils.answer(rest_utils.consts.err.invalid_args)
   return
end

-- interface.select silently falls back to an allowed interface: check it
interface.select(tostring(ifid))
if interface.getId() ~= ifid then
   rest_utils.answer(rest_utils.consts.err.invalid_interface)
   return
end

local asns = ts_all_asn.listASNs({ ifid = ifid, epoch_begin = epoch_begin })
local matched = asns

-- The labels (AS names) are only needed for every ASN when searching
if map_search ~= "" then
   matched = {}

   for _, asn in ipairs(asns) do
      if string.find(string.lower(format_utils.formatASN(asn)), map_search, 1, true) then
         matched[#matched + 1] = asn
      end
   end
end

local page = {}

for i = start + 1, math.min(start + length, #matched) do
   page[#page + 1] = { id = "asn:" .. matched[i], text = tostring(format_utils.formatASN(matched[i])) }
end

rest_utils.answer(rest_utils.consts.success.ok, {
   results = page,
   pagination = {
      more = (start + length) < #matched,
   },
})
