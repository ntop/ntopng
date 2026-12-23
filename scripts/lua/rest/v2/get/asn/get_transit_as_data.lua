--
-- (C) 2026 - ntop.org
--
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "http_lint"
local format_utils = require "format_utils"
local as_utils = require "as_utils"
local rest_utils = require "rest_utils"

--
-- Traffic carried by the transit ASNs, per destination ASN: live or historical (ClickHouse)
-- Optional asn: only this transit ASN
-- Optional group_by=transit_asn: one row per transit ASN, all its destinations together (num_destinations)
-- Optional paging, as the GUI table asks it (start, length, sort, order, map_search): only the rows of
-- the page, recordsTotal = the rows matching the search. Without length: every row.
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/asn/get_transit_as_data.lua?ifid=0&is_live=true&start=0&length=10&sort=transit_traffic&order=desc"
--
-- Params (GET query):
--   ifid            integer  Interface identifier (default: the current interface)
--   asn             integer  Only the records of this transit AS (default: every transit AS)
--   is_live         boolean  true (default) live data, false historical data (ClickHouse)
--   epoch_begin     integer  Historical only: start of the time range (epoch)
--   epoch_end       integer  Historical only: end of the time range (epoch)
--   interface_role  string   Enterprise M: all (default), ix, peering or transit (SNMP interface role)
--   start           integer  Paging: index of the first record (default 0)
--   length          integer  Paging: number of records (default: every record)
--   sort            string   Paging: transit_asn, transit_as (name), dst_asn, dst_as (name), transit_share, transit_traffic (default) or traffic
--   order           string   Paging: asc or desc (default)
--   map_search      string   Paging: text matched (case insensitive) on the ASN numbers and names
--   group_by        string   HR chart group-by dimension (l7proto, l4proto, cli_asn, ...)
--

-- Fields the live rows can be sorted by: column id of the GUI table (as_stats_transit.json) -> field
local LIVE_SORT_FIELDS = {
    transit_asn = "transit_asn", transit_as = "transit_as", dst_asn = "dst_asn", dst_as = "dst_as",
    transit_share = "transit_share", transit_traffic = "transit_traffic", traffic = "traffic",
    num_destinations = "num_destinations",
}

local ifid = _GET["ifid"]
local is_live = toboolean(_GET["is_live"] or true)
local group_by_transit = (_GET["group_by"] == "transit_asn")
local page = {
    start = tonumber(_GET["start"]) or 0,
    length = tonumber(_GET["length"]),
    sort = _GET["sort"],
    order = _GET["order"],
    search = _GET["map_search"],
}

-- interface.select silently falls back to an allowed interface: check it
if not isEmptyString(ifid) then
    interface.select(tostring(ifid))
    if tostring(interface.getId()) ~= tostring(ifid) then
        rest_utils.answer(rest_utils.consts.err.invalid_interface)
        return
    end
end

local options = {
    -- The selected interface, never the raw parameter (used in the historical query)
    ifid = interface.getId(),
    epoch_begin = _GET["epoch_begin"] or 0,
    epoch_end = _GET["epoch_end"] or 0,
    interface_role = _GET["interface_role"],
    transit_asn = tonumber(_GET["asn"]),
}

if not isEmptyString(_GET["asn"]) and not options.transit_asn then
    rest_utils.answer(rest_utils.consts.err.invalid_args)
    return
end

if not is_live and not hasClickHouseSupport() then
    rest_utils.answer(rest_utils.consts.err.clickhouse_missing)
    return
end

-- The same ASN is in many rows: each AS is formatted once, with the fields of the get_as_data.lua rows
local as_by_asn = {}
local function get_as(asn)
    if not as_by_asn[asn] then
        local as = { asn = asn }
        -- ASN 0 (private hosts) has no name: the page shows its label
        if asn ~= 0 then
            as.asname = format_utils.getASDisplayName(asn)
        end
        as_utils.addASNConfiguration(as, asn)
        as_by_asn[asn] = as
    end
    return as_by_asn[asn]
end

-- The destination AS as the AS column of the AS overview tables (as_table.lua): "ASN (name)" linked to
-- its overview. ASN 0: the private hosts, without overview
local function get_dst_as(asn)
    local as = { id = asn, url = generateASNLink(asn) }
    as.name = (asn == 0) and i18n("as_stats.private_hosts") or format_utils.formatASN(asn)
    as_utils.addASNConfiguration(as, asn)
    return as
end

-- Live: the rows are in memory, searched (ASN numbers and names), sorted and paged here
local function live_page(rows)
    local search = string.lower(as_utils.cleanASSearch(page.search))
    local private_hosts = string.lower(i18n("as_stats.private_hosts") or "")
    local sort_field = LIVE_SORT_FIELDS[page.sort] or "transit_traffic"
    local sort_by_name = (sort_field == "transit_as") or (sort_field == "dst_as")
    local desc = (page.order ~= "asc")

    local function matches(asn)
        return string.find(tostring(asn), search, 1, true)
            or string.find(string.lower(get_as(asn).asname or ""), search, 1, true)
            or ((asn == 0) and string.find(private_hosts, search, 1, true))
    end

    local found = {}
    for _, row in ipairs(rows) do
        -- Grouped by transit ASN: no dst_asn
        if (search == "") or matches(row.transit_asn) or (row.dst_asn and matches(row.dst_asn)) then
            if sort_by_name then
                local asn = ternary(sort_field == "transit_as", row.transit_asn, row.dst_asn)
                row.sort_key = string.lower((asn and get_as(asn).asname) or "")
            else
                row.sort_key = row[sort_field]
            end
            found[#found + 1] = row
        end
    end

    -- As the historical rows: the destinations of the same transit AS stay together, the biggest first
    table.sort(found, function(a, b)
        -- As the historical rows: the ASNs without a name last, in both orders
        if sort_by_name and ((a.sort_key == "") ~= (b.sort_key == "")) then
            return b.sort_key == ""
        end
        if a.sort_key ~= b.sort_key then
            if desc then
                return a.sort_key > b.sort_key
            end
            return a.sort_key < b.sort_key
        end
        -- Grouped by transit ASN (no dst_asn): one row per transit ASN
        if (a.transit_asn ~= b.transit_asn) or not a.dst_asn then
            return a.transit_asn < b.transit_asn
        end
        if a.traffic ~= b.traffic then
            return a.traffic > b.traffic
        end
        return a.dst_asn < b.dst_asn
    end)

    if not page.length then
        return found, #found
    end

    local rows_of_page = {}
    for i = page.start + 1, math.min(page.start + page.length, #found) do
        rows_of_page[#rows_of_page + 1] = found[i]
    end
    return rows_of_page, #found
end

local transit_rows, total
if is_live and group_by_transit then
    transit_rows, total = live_page(as_utils.retrieveTransitPeersLiveTraffic(options))
elseif is_live then
    transit_rows, total = live_page(as_utils.retrieveTransitASLiveTraffic(options))
elseif group_by_transit then
    -- Historical: ClickHouse aggregates, searches, sorts and pages the rows
    transit_rows, total = as_utils.retrieveTransitPeersHistoricalPage(options, page)
else
    transit_rows, total = as_utils.retrieveTransitASHistoricalPage(options, page)
end

local res = {}
for _, row in ipairs(transit_rows) do
    res[#res + 1] = {
        transit_asn = row.transit_asn,
        transit_as = get_as(row.transit_asn),
        dst_asn = row.dst_asn,
        dst_as = row.dst_asn and get_dst_as(row.dst_asn),
        traffic = row.traffic,
        transit_traffic = row.transit_traffic,
        -- Share of the traffic of the transit ASN going to this destination ASN
        transit_share = row.transit_share,
        num_destinations = row.num_destinations,
    }
end

rest_utils.extended_answer(rest_utils.consts.success.ok, res, {
    recordsTotal = total,
    recordsFiltered = total,
})
