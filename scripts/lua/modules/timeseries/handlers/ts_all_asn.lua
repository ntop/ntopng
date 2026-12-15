--
-- (C) 2014-26 - ntop.org
--
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/timeseries/?.lua;" .. package.path

require "check_redis_prefs"
local ts_utils = require "ts_utils"
local ts_gui_utils = require "ts_gui_utils"
local format_utils = require "format_utils"
local json = require "dkjson"

--
-- The traffic of every ASN (as_stats.lua historical page). There can be tens of thousands of
-- ASNs: the metrics list only has the requested one (tags.asn) or the default one, the select
-- searches and pages the others with rest/v2/get/timeseries/asn_options.lua.
--

local ts_all_asn = {}

local timeseries_id = "asn"

local function getASNMetric(asn)
    return {
        schema = "asn:traffic",
        id = timeseries_id,
        priority = 2,
        query = "asn:" .. asn,
        label = tostring(format_utils.formatASN(asn, false, false)),
        measure_unit = "bps",
        scale = i18n('graphs.metric_labels.traffic'),
        timeseries = {
            -- Same as asn:traffic in ts_asn.lua: rcvd below the x axis
            bytes_sent = {
                label = asn .. " " .. i18n('graphs.metric_labels.sent'),
                color = ts_gui_utils.get_timeseries_color('bytes_sent')
            },
            bytes_rcvd = {
                invert_direction = true,
                label = asn .. " " .. i18n('graphs.metric_labels.rcvd'),
                color = ts_gui_utils.get_timeseries_color('bytes_rcvd')
            }
        }
    }
end

-- ! @brief The ASNs with a traffic timeseries updated since tags.epoch_begin, by ASN number.
-- ! @note Only the series are listed, no data is read. With the RRD driver this still checks
-- ! every file (seconds with tens of thousands of ASNs): the list is cached for one series step,
-- ! so the following pages and searches of the select don't list them again
function ts_all_asn.listASNs(tags)
    local step = ts_utils.getSchema("asn:traffic").options.step
    local start_time = tags.epoch_begin - (tags.epoch_begin % step)
    local cache_key = string.format("ntopng.cache.ifid_%s.all_asn_series.%d", tags.ifid, start_time)
    local cached = json.decode(ntop.getCache(cache_key) or "")

    if cached then
        return cached
    end

    local asns = {}

    for _, serie_tags in pairs(ts_utils.listSeries("asn:traffic", { ifid = tags.ifid }, start_time) or {}) do
        asns[#asns + 1] = tonumber(serie_tags.asn)
    end

    table.sort(asns)
    ntop.setCache(cache_key, json.encode(asns), step)

    return asns
end

function ts_all_asn.getTimeseries(tags, tsOptions)
    if (ntop.getPref("ntopng.prefs.asn_rrd_creation") ~= "1") or (not tags.epoch_begin) or (not tags.epoch_end) then
        return {}
    end

    -- The ASN chosen in the select or found in the URL
    if tags.asn then
        return { getASNMetric(tags.asn) }
    end

    -- Default: the top AS by live traffic, else the first ASN with a series
    local top = interface.getASesInfo({ sortColumn = "column_traffic", a2zSortOrder = false, maxHits = 1 })
    local asn = (top and top.ASes and top.ASes[1] and top.ASes[1].asn) or ts_all_asn.listASNs(tags)[1]

    if not asn then
        return {}
    end

    local metric = getASNMetric(asn)
    metric.default_visible = true

    return { metric }
end

return ts_all_asn
