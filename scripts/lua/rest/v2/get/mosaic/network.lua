--
-- (C) 2026 - ntop.org
--
-- One page of the public domains of the traffic of an interface with what ntop Mosaic knows about
-- them: category, risk, post-quantum posture, certificate and favicon. The summary of the domains
-- of the page comes from ntop Mosaic in one call; pending = true marks the domains it is still
-- analyzing (ask again after a while).
-- With epoch_begin and epoch_end (ClickHouse) the domains are those of the flows of that time
-- range, paged by the database, else those of the live flows (the TLS server name, else the HTTP host).
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/mosaic/network.lua?ifid=0&epoch_begin=1790000000&epoch_end=1790003600&start=0&length=25"
--
-- Params (GET query):
--   ifid         integer  required  Interface identifier
--   epoch_begin  integer            Start of the time range (Unix epoch, with epoch_end, needs ClickHouse)
--   epoch_end    integer            End of the time range (Unix epoch)
--   start        integer            Starting record (e.g. start=100, it will start returning records from the 101st)
--   length       integer            Maximum number of records to get: 1000 if not set, at most 10000 (a larger value returns 10000). recordsTotal is the number of records matching the filters: read the others with start and length, or download all of them with format=txt (CSV, ClickHouse only, no limit)
--   sort         string             Column to sort by
--   order        string             asc or desc
--   map_search   string             Text searched in the entity (e.g. part of an IP), or an issue ID (e.g. 1573 or #1573)
--   sortColumn   string             A sort column
--   sortOrder    string             A sort order
--   currentPage  integer            The currently displayed page number (used for pagination)
--   perPage      integer            Number of results per page (used for pagination)
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"
require "live_flows_filter"
require "http_lint"
local rest_utils = require "rest_utils"
local mosaic = require "mosaic_connector"

local MAX_LIVE_FLOWS = 1000
local DEFAULT_PAGE_LENGTH = 10
local MAX_PAGE_LENGTH = 100
-- Sortable columns: the key is the column of the table, the value the SQL (and Lua) field
local SORT_FIELDS = { domain = "domain", flows = "flows", traffic = "bytes" }

local ifid = _GET["ifid"]

if isEmptyString(ifid) then
   rest_utils.answer(rest_utils.consts.err.invalid_interface)
   return
end

interface.select(ifid)
-- interface.select silently falls back to an allowed interface
if tostring(interface.getId()) ~= tostring(ifid) then
   rest_utils.answer(rest_utils.consts.err.invalid_interface)
   return
end

local epoch_begin = tonumber(_GET["epoch_begin"])
local epoch_end = tonumber(_GET["epoch_end"])
local start = tonumber(_GET["start"]) or 0
local length = math.min(tonumber(_GET["length"]) or DEFAULT_PAGE_LENGTH, MAX_PAGE_LENGTH)
local sort_field = SORT_FIELDS[_GET["sort"]] or "bytes"
local descending = (_GET["order"] or "desc") ~= "asc"
local search = _GET["map_search"]

local rows = {}
local total = 0

local function is_domain(name)
   return not isEmptyString(name) and mosaic.is_public_target(name) and not isIPv4(name) and not isIPv6(name)
end

if epoch_begin and epoch_end and hasClickHouseSupport() then
   -- Historical flows: grouped, sorted and paged by the database. IP addresses are left out in the
   -- query (a domain has a dot, a letter and no colon)
   local where = string.format("FIRST_SEEN >= toDateTime(%d) AND FIRST_SEEN <= toDateTime(%d) AND INTERFACE_ID = %d " ..
      "AND position(DOMAIN_NAME, '.') > 0 AND position(DOMAIN_NAME, ':') = 0 AND match(DOMAIN_NAME, '[a-zA-Z]')",
      epoch_begin, epoch_end, tonumber(ifid) or -1)

   if not isEmptyString(search) then
      where = where .. string.format(" AND positionCaseInsensitive(DOMAIN_NAME, '%s') > 0", (search:gsub("[\\']", "")))
   end

   -- Only the flows of the networks and host pools allowed to the user
   package.path = dirs.installdir .. "/scripts/lua/pro/modules/flow_db/?.lua;" .. package.path
   where = require("clickhouse_utils").validateWhere(where)

   local function query(sql)
      local ok, res = pcall(interface.execSQLQuery, sql, false --[[no row limit]], false --[[don't wait]])

      return ok and type(res) == "table" and res or {}
   end

   local count = query(string.format("SELECT count() AS total FROM (SELECT DOMAIN_NAME FROM flows WHERE %s GROUP BY DOMAIN_NAME)", where))
   total = tonumber(count[1] and count[1]["total"]) or 0

   for _, row in ipairs(query(string.format("SELECT DOMAIN_NAME AS domain, count() AS flows, sum(TOTAL_BYTES) AS bytes FROM flows " ..
      "WHERE %s GROUP BY DOMAIN_NAME ORDER BY %s %s LIMIT %d OFFSET %d",
      where, sort_field, descending and "DESC" or "ASC", length, start))) do
      rows[#rows + 1] = { domain = row["domain"]:lower(), flows = tonumber(row["flows"]), bytes = tonumber(row["bytes"]) }
   end
else
   -- Live flows: no database, the page is cut from the list of the busiest flows
   _GET["sortColumn"] = "column_bytes"
   _GET["sortOrder"] = "desc"
   _GET["currentPage"] = "1"
   _GET["perPage"] = tostring(MAX_LIVE_FLOWS)

   local flows_filter = getFlowsFilter()
   local flows = interface.getFlowsInfo(flows_filter["hostFilter"], flows_filter)
   local domains = {}

   for _, flow in pairs(flows and flows["flows"] or {}) do
      local domain = flow["protos.tls.client_requested_server_name"] or flow["host_server_name"]

      if is_domain(domain) then
         domain = domain:lower()

         if isEmptyString(search) or domain:find(search:lower(), 1, true) then
            domains[domain] = domains[domain] or { domain = domain, flows = 0, bytes = 0 }
            domains[domain].flows = domains[domain].flows + 1
            domains[domain].bytes = domains[domain].bytes + flow["bytes"]
         end
      end
   end

   local list = {}

   for _, row in pairs(domains) do
      list[#list + 1] = row
   end

   table.sort(list, function(a, b)
      if descending then return a[sort_field] > b[sort_field] end
      return a[sort_field] < b[sort_field]
   end)

   total = #list

   for i = start + 1, math.min(start + length, total) do
      rows[#rows + 1] = list[i]
   end
end

-- What ntop Mosaic knows about the domains of the page, in one call
local names = {}

for _, row in ipairs(rows) do
   names[#names + 1] = row.domain
end

local summaries, status = mosaic.summary_bulk(names)

for _, row in ipairs(rows) do
   local summary = summaries[row.domain]

   if summary and summary.status == "classified" then
      row.category = summary.category
      row.risk_level = summary.risk and summary.risk.level
      row.risk_score = summary.risk and summary.risk.score
      row.pq_posture = summary.pq and summary.pq.posture
      row.cert_not_after = summary.certificate and summary.certificate.not_after
      row.favicon = summary.favicon_url
   elseif summary == nil or summary.status == "queued" or summary.status == "already_queued" then
      row.pending = true
   end
end

rest_utils.extended_answer(rest_utils.consts.success.ok, rows, {
   recordsTotal = total,
   recordsFiltered = total,
   mosaic_status = status,
})
