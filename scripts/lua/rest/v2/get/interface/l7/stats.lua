--
-- (C) 2013-26 - ntop.org
--
-- Get L7 statistics for an interface
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/interface/l7/stats.lua?ifid=0&ndpistats_mode=<ndpistats_mode>"
--
-- Params (GET query):
--   ifid            integer  required  Interface identifier
--   ndpistats_mode  string   required  Stats mode: 'sinceStartup' or 'count'
--   breed           boolean            Show breed
--   ndpi_category   boolean            Show nDPI category
--   all_values      boolean            Return all the values available
--   max_values      int16              Get at most max_values, by default 5
--   collapse_stats  boolean            Collapse the returned stats into 'Other' stats if bytes/flows are too low (< 3%)
--   show_top        boolean            Used by rest/v2/get/interface/l7/stats.lua to know whether to display the top max_value statistics
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

-- Parses the JSON POST payload and validates/sanitizes _GET/_POST (normally
-- loaded by lua_utils): must be required before reading the parameters
require "http_lint"
require "ntop_utils" -- isEmptyString(), pairsByValues(), rev()
require "locales_utils" -- i18n()
local rest_utils = require("rest_utils")
local stats_utils = require("stats_utils")

local ifid = _GET["ifid"]
local ndpistats_mode = _GET["ndpistats_mode"]
local breed = _GET["breed"]
local ndpi_category = _GET["ndpi_category"]
local get_all_values = _GET["all_values"] or "false"
local collapse_stats = _GET["collapse_stats"] or "true"
local show_top = _GET["show_top"] or "false"
local max_values = tonumber(_GET["max_values"] or 5)

if isEmptyString(ifid) then
	rest_utils.answer(rest_utils.consts.err.invalid_interface)
	return
end

interface.select(ifid)

local ndpi_protos = interface.getnDPIProtocols()
local show_breed = (breed == "true")
local show_ndpi_category = (ndpi_category == "true")

local function getAppUrl(app)
	if ndpi_protos[app] ~= nil then
		return ntop.getHttpPrefix() .. "/lua/flows_stats.lua?application=" .. app
	end
	return nil
end

local stats
local data = {}

if ndpistats_mode == "sinceStartup" then
	stats = interface.getStats()
elseif ndpistats_mode == "count" then
	stats = interface.getnDPIFlowsCount()
else
	rest_utils.answer(rest_utils.consts.err.invalid_args)
	return
end

if stats == nil then
	rest_utils.answer(rest_utils.consts.err.internal_error)
	return
end

-- ##################################

if ndpistats_mode == "count" then
	local tot = 0
	local num = 0

	for k, v in pairsByValues(stats, rev) do
		data[#data + 1] = {
			label = k,
			value = v,
			url = getAppUrl(k),
		}
		num = num + 1
	end

	if tot > 0 then
		data[#data + 1] = {
			label = i18n("other"),
			value = tot,
		}
	end

	rest_utils.answer(rest_utils.consts.success.ok, data)
	return
end

-- ##################################

local _ifstats = stats_utils.computeL7Stats(stats, show_breed, show_ndpi_category)

for key, value in pairsByValues(_ifstats, rev) do
	data[#data + 1] = {
		label = key,
		value = value,
		url = getAppUrl(key),
	}
end

if show_top == "true" then
	data = stats_utils.collapse_top_stats(data, max_values)
elseif collapse_stats == "true" then
	data = stats_utils.collapse_stats(data, 1, 3)
end

rest_utils.answer(rest_utils.consts.success.ok, data)
