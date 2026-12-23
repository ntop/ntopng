--
-- (C) 2026 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "http_lint"
local rest_utils = require "rest_utils"
local as_utils = require "as_utils"

--
-- Search/paginate the options of an AS filter of the live flows (Src AS, Dst AS, Peer AS of
-- flow_filters.lua): the ASNs of the active flows, tens of thousands, by ASN number. The id is the ASN.
--
-- Example:
--   curl -u admin:admin \
--     'http://localhost:3000/lua/rest/v2/get/flow/asn_filter_options.lua?ifid=0&asn_filter=peer_asn&map_search=goo&start=0&length=100'
--
-- Params (GET query):
--   ifid          number  An ntopng interface ID
--   asn_filter    string  AS filter whose options are listed: src_asn, dst_asn or peer_asn
--   map_search    string  Text searched in the entity (e.g. part of an IP), or an issue ID (e.g. 1573 or #1573)
--   start         number  Starting record (e.g. start=100, it will start returning records from the 101st)
--   length        number  Maximum number of records to get: 1000 if not set, at most 10000 (a larger value returns 10000). recordsTotal is the number of records matching the filters: read the others with start and length, or download all of them with format=txt (CSV, ClickHouse only, no limit)
--   host          string  an IPv4 (optional @vlan), IPv6 (optional @vlan), or MAC address or Domain
--   talking_with  string  A filter for hosts in each of the two directions
--   client        string  Only the flows of this client host
--   server        string  Only the flows of this server host
--   flow_info     string  Flow info filter (e.g. a DNS query or a TLS server name)
--

-- Filter -> ASNs of the active flows stats (getActiveFlowsStats): the peer ASNs are the transit ones
local FLOW_STATS_KEYS = { src_asn = "src_asn", dst_asn = "dst_asn", peer_asn = "transit_asn" }

-- ifid: optional as in flow_filters.lua, the interface of the session without it
local ifid = tonumber(_GET["ifid"])
local stats_key = FLOW_STATS_KEYS[_GET["asn_filter"]]
local map_search = string.lower(_GET["map_search"] or "")
local start = math.max(0, math.floor(tonumber(_GET["start"]) or 0))
local length = math.max(0, math.floor(tonumber(_GET["length"]) or 100))

if not stats_key then
   rest_utils.answer(rest_utils.consts.err.invalid_args)
   return
end

-- interface.select silently falls back to an allowed interface
if ifid then
   interface.select(tostring(ifid))
   if interface.getId() ~= ifid then
      rest_utils.answer(rest_utils.consts.err.invalid_interface)
      return
   end
end

-- The same flows of the filters (flow_filters.lua)
local flowstats = interface.getActiveFlowsStats(_GET["host"], nil, false, _GET["talking_with"], _GET["client"],
   _GET["server"], _GET["flow_info"])
-- The names known by the flows (keyed by string), the others are read only when needed (as_utils.getASNames)
local asn_names = flowstats.asn_names or {}
local asns = {}

for as_num in pairs(flowstats[stats_key] or {}) do
   as_num = math.tointeger(tonumber(as_num))
   if as_num and (as_num > 0) then
      asns[#asns + 1] = as_num
   end
end
table.sort(asns)

-- Adds the names missing from the flows of the ASNs (a single lookup for all of them)
local function addMissingNames(list)
   local missing = {}

   for _, as_num in ipairs(list) do
      if isEmptyString(asn_names[tostring(as_num)]) then
         missing[#missing + 1] = as_num
      end
   end

   for as_num, name in pairs(as_utils.getASNames(missing)) do
      asn_names[as_num] = name
   end
end

-- "ASN (name)", the ASN alone without a name
local function formatASN(as_num)
   local name = asn_names[tostring(as_num)]

   if isEmptyString(name) then
      return tostring(as_num)
   end

   return string.format("%d (%s)", as_num, name)
end

local matched = asns

-- The names are needed for every ASN only when searching
if map_search ~= "" then
   addMissingNames(asns)
   matched = {}

   for _, as_num in ipairs(asns) do
      if string.find(string.lower(formatASN(as_num)), map_search, 1, true) then
         matched[#matched + 1] = as_num
      end
   end
end

local page_asns = {}

for i = start + 1, math.min(start + length, #matched) do
   page_asns[#page_asns + 1] = matched[i]
end

if map_search == "" then
   addMissingNames(page_asns)
end

local page = {}

for _, as_num in ipairs(page_asns) do
   page[#page + 1] = { id = as_num, text = formatASN(as_num) }
end

rest_utils.answer(rest_utils.consts.success.ok, {
   results = page,
   pagination = {
      more = (start + length) < #matched,
   },
})
