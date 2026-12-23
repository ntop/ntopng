--
-- (C) 2013-26 - ntop.org
--
-- Unified timeseries batch endpoint.
-- Replaces: ts.lua, ts_multi.lua (pro)
-- Accepts N queries in one POST, returns all results + metadata in one response.
-- No serial waterfall: each query is independently pcall'd so one bad schema
-- does not kill the entire response.
--
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"queries":"<queries>","payload":"<payload>","ifid":0}' http://localhost:3000/lua/rest/v2/get/timeseries/batch.lua
--
-- Params (POST JSON body):
--   epoch_begin    integer            Start time (epoch), default: one hour ago
--   epoch_end      integer            End time (epoch), default: now
--   limit          integer            Maximum number of points per serie (default 180), can be overridden per query
--   ts_compare     string             Timeframe to compare with (e.g. '1h', '1d'), can be overridden per query (compare)
--   queries        array    required
--   count          string             Number of points or records requested
--   ifid           integer            An ntopng interface ID
--   any_interface  boolean            Search every interface
--   zoom           string             a graph zoom specifier
--   version        string             IP version: 4 or 6
--   payload        string   required  JSON object with the parameters, for x-www-form-urlencoded requests (its fields are copied into _GET/_POST)
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/timeseries/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/timeseries/handlers/?.lua;" .. package.path
if ntop.isPro and ntop.isPro() then
   package.path = dirs.installdir .. "/scripts/lua/pro/modules/timeseries/handlers/?.lua;" .. package.path
end

local rest_utils = require("rest_utils")
local format_utils = require("format_utils")
local ts_data = require("ts_data")
local json = require("dkjson")
require("lua_utils_generic")

local function get_date_format()
   local key
   if _SESSION then
      key = ntop.getPref("ntopng.user." .. (_SESSION["user"] or "") .. ".date_format")
   end
   if key == "big_endian" then
      return "YYYY/MM/DD HH:mm:ss"
   elseif key == "middle_endian" then
      return "MM/DD/YYYY HH:mm:ss"
   else
      return "DD/MM/YYYY HH:mm:ss"
   end
end

-- Build a schema_name -> measure_unit cache by loading only the relevant
-- handler module for a given schema prefix (lazy, memoised per request).
local _unit_cache = {}
local _handler_cache = {}

-- Schema prefix -> handler module name (handler files use different names)
local _prefix_to_module = {
   -- community handlers
   iface = "ts_interface",
   host = "ts_host",
   asn = "ts_asn",
   mac = "ts_mac",
   subnet = "ts_network",
   country = "ts_country",
   os = "ts_os",
   vlan = "ts_vlan",
   host_pool = "ts_host_pool",
   pod = "ts_pod",
   container = "ts_container",
   ht = "ts_hash_state",
   system = "ts_system",
   profile = "ts_profile",
   redis = "ts_redis",
   influxdb = "ts_influxdb",
   am = "ts_active_monitoring",
   am_host = "ts_active_monitoring",
   flow = "ts_flow",
   flow_aggr = "ts_flow_aggr",
   -- pro handlers
   flowdev = "ts_flow_device",
   flowdev_port = "ts_flow_device_port",
   sflowdev = "ts_sflow_device",
   sflowdev_port = "ts_sflow_device_port",
   snmp_device = "ts_snmp_device",
   snmp_if = "ts_snmp_interface",
   obs_point = "ts_observation_point",
   am_vuln_scan = "ts_active_scan",
   nedge = "ts_nedge",
   site = "ts_sites",
   snmp = "ts_system", -- This is a particular case. These are SNMP Stats timeseries, like devices polled ecc...
}

local function get_handler_module(prefix)
   if _handler_cache[prefix] ~= nil then
      return _handler_cache[prefix]
   end
   local mod_name = _prefix_to_module[prefix]
   if mod_name then
      local ok, mod = pcall(require, mod_name)
      _handler_cache[prefix] = ok and mod or false
      return _handler_cache[prefix]
   end
   return nil
end

-- Cache for schema -> { measure_unit, series_meta }
local _schema_cache = {}

local function get_schema_info(schema_name)
   local is_top_ts = false
   if _schema_cache[schema_name] ~= nil then
      return _schema_cache[schema_name]
   end
   if schema_name == "top:iface:ndpi" then
      schema_name = "top:" .. getIfacenDPITsName()
      is_top_ts = true
   end

   local base_schema = schema_name:gsub("^top:", "")
   local prefix = base_schema:match("^([^:]+):")

   local info = { measure_unit = "number", series_meta = {} }

   if schema_name == "top:snmp_if:traffic" then
      prefix = "snmp_device"
   end

   if prefix then
      local mod = get_handler_module(prefix)
      if mod and mod.getTimeseries then
	 local ok, ts_list = pcall(mod.getTimeseries, {}, { emptyEpoch = true })
	 if ok and ts_list then
	    for _, entry in ipairs(ts_list) do
	       if entry.schema == schema_name then
		  info.measure_unit = entry.measure_unit or "number"
		  -- Build per-series label + invert_direction map
		  if type(entry.timeseries) == "table" then
		     for series_id, smeta in pairs(entry.timeseries) do
                        local serie_label = smeta.label
                        if isEmptyString(serie_label) or (is_top_ts) then
                           serie_label = nil
                        end
			info.series_meta[series_id] = {
			   label = serie_label,
			   invert_direction = smeta.invert_direction or false,
			   color = smeta.color,
			}
		     end
		  end
		  break
	       end
	    end
	 end
      end
   end

   _schema_cache[schema_name] = info
   return info
end

local function get_measure_unit(schema_name)
   return get_schema_info(schema_name).measure_unit
end

-- Parse the raw JSON payload directly to recover the queries array and any
-- other fields that http_lint may have stringified.

local payload = _POST["payload"]
local body = {}
if payload and payload ~= "" then
   body = json.decode(payload) or {}
end

-- #####################################
-- Legacy flow-DB compat: serves what pro/rest/v2/get/db/ts.lua used to serve
-- (historical flow charts, e.g. query_preset=conversations). Detected via
-- GET params (ifid/any_interface + count) instead of the POST "queries" payload.
if isEmptyString(payload) and not isEmptyString(_GET["count"]) then
   if not ntop.isPro() and not ntop.isnEdgeEnterprise() then
      rest_utils.answer(rest_utils.consts.err.not_granted)
      return
   end

   local auth = require("auth")
   if not auth.has_capability(auth.capabilities.historical_flows) then
      rest_utils.answer(rest_utils.consts.err.not_granted)
      return
   end

   local ifid = _GET["ifid"]
   local any_interface = toboolean(_GET["any_interface"])

   if isEmptyString(ifid) and not any_interface then
      rest_utils.answer(rest_utils.consts.err.invalid_interface)
      return
   end

   if not isEmptyString(ifid) then
      interface.select(ifid)
   end

   if any_interface then
      ifid = nil
   end

   package.path = dirs.installdir .. "/scripts/lua/pro/modules/flow_db/?.lua;" .. package.path
   local db_search_manager = require("db_search_manager")

   local res = db_search_manager.count_by_time(ifid, nil, _GET["count"], nil)
   rest_utils.answer(rest_utils.consts.success.ok, res)
   return
end

local epoch_begin = tonumber(body["epoch_begin"] or _POST["epoch_begin"]) or (os.time() - 3600)
local epoch_end = tonumber(body["epoch_end"] or _POST["epoch_end"]) or os.time()
local queries = body["queries"] -- JSON array, preserved from raw payload
local ts_compare = body["ts_compare"] or _POST["ts_compare"]
local zoom = body["zoom"] or _POST["zoom"]
local limit = tonumber(body["limit"] or _POST["limit"]) or 180
local version = tostring(body["version"] or _POST["version"] or "4")

-- meta block (returned once, not per chart)

local meta = {
   epoch_begin = epoch_begin,
   epoch_end = epoch_end,
   date_format = get_date_format(),
}

-- process queries
local results = {}

-- Run one query of the request; min_step forces at least that step (see align_group)
local function run_query(q, min_step)
   local schema_name = tostring(q.ts_schema or "")
   local tags = tsQueryToTags(tostring(q.ts_query or ""))

   -- Select the correct interface so RRD paths resolve
   if tags.ifid then
      interface.select(tostring(tags.ifid))
   end

   local http_context = {
      ts_schema = schema_name,
      epoch_begin = tostring(epoch_begin),
      epoch_end = tostring(epoch_end),
      tags = tags,
      ts_compare = q.compare or ts_compare,
      zoom = q.zoom or zoom,
      limit = tostring(q.limit or limit),
      version = version,
      initial_point = tostring(q.initial_point or false),
      min_step = min_step,
   }

   if q.tskey ~= nil then
      http_context.tskey = tostring(q.tskey)
   end
   if q.ts_unify ~= nil then
      http_context.ts_unify = tostring(q.ts_unify)
   end

   local ok, res = pcall(ts_data.get_timeseries, http_context)
   if ok then
      res.error = nil
      -- ts_data may resolve schema aliases (e.g. top:iface:ndpi -> top:iface:ndpi_full).
      -- Re-attach the top: prefix so the handler lookup finds the right entry.
      local resolved_schema = schema_name
      if res.metadata and res.metadata.schema then
	 local ms = res.metadata.schema
	 if schema_name:sub(1, 4) == "top:" and ms:sub(1, 4) ~= "top:" then
	    resolved_schema = "top:" .. ms
	 else
	    resolved_schema = ms
	 end
      end
      local schema_info = get_schema_info(resolved_schema)
      res.measure_unit = schema_info.measure_unit
      -- Annotate each series with label + invert_direction from handler definition
      if type(res.series) == "table" then
	 for _, serie in ipairs(res.series) do
	    local smeta = schema_info.series_meta[serie.id]
	    if smeta then
	       serie.label = smeta.label
	       serie.invert_direction = smeta.invert_direction
	       if smeta.color then
		  serie.color = smeta.color
	       end
	    end
	 end
      end
      -- Default source label (used as series prefix when a chart mixes sources)
      if res.metadata and isEmptyString(res.metadata.label) then
	 if tags.asn then
	    -- "AS<asn> (<name>)": formatASN takes the name of an AS without active hosts from the geolocation database
	    local asn = tonumber(tags.asn)
	    res.metadata.label = "AS" .. ((asn and asn ~= 0) and format_utils.formatASN(asn) or tags.asn)
	 elseif tags.ifid and table.len(tags) == 1 then
	    res.metadata.label = getHumanReadableInterfaceName(tostring(tags.ifid))
	 end
      end
      -- sum_series: collapse all the series of this query into a single "Total"
      -- (e.g. asn:traffic sent + rcvd), NaN only where every series is NaN
      if toboolean(q.sum_series) and type(res.series) == "table" and #res.series > 1 then
	 local ts_common = require("ts_common")
	 local ts_schema = require("ts_utils_core").getSchema(res.metadata and res.metadata.schema or schema_name)
	 local len = 0
	 for _, serie in ipairs(res.series) do
	    if #serie.data > len then len = #serie.data end
	 end
	 local sum = {}
	 for idx = 1, len do
	    local acc
	    for _, serie in ipairs(res.series) do
	       local v = serie.data[idx]
	       if v and v == v then acc = (acc or 0) + v end
	    end
	    sum[idx] = acc or (0/0)
	 end
	 local step = (res.metadata and res.metadata.epoch_step) or 1
	 local stats = ts_common.calculateStatistics(sum, step, true,
	    ts_schema and ts_schema.options.metrics_type or ts_common.metrics.counter)
	 res.series = { {
	    id = "total",
	    label = i18n("total"),
	    color = res.series[1].color,
	    data = sum,
	    statistics = table.merge(stats or {}, ts_common.calculateMinMax(sum)),
	 } }
      end
      return res
   else
      return {
	 series = {},
	 metadata = {},
	 measure_unit = "number",
	 error = tostring(res),
      }
   end
end

-- All the results are kept in memory until the answer is sent: bound the queries
-- of a request (a chart of all the local networks sends one per network)
local MAX_NUM_QUERIES = 1024

if (type(queries) == "table") and (#queries > MAX_NUM_QUERIES) then
   rest_utils.answer(rest_utils.consts.err.invalid_args)
   return
end

if queries and type(queries) == "table" then
   for _, q in ipairs(queries) do
      local qid = tostring(q.id or "")
      if not isEmptyString(qid) then
	 results[qid] = run_query(q)
      end
   end

   -- align_group: the queries drawn in the same chart get the same step, the largest one,
   -- so every point covers the same time for all the series (e.g. asn:traffic 60s and
   -- iface:traffic 1s). The finer queries run again with that step.
   local group_step = {}
   for _, q in ipairs(queries) do
      local res = results[tostring(q.id or "")]
      local step = res and res.metadata and res.metadata.epoch_step
      if q.align_group and step and (#(res.series or {}) > 0) then
	 group_step[q.align_group] = math.max(group_step[q.align_group] or 0, step)
      end
   end
   for _, q in ipairs(queries) do
      local qid = tostring(q.id or "")
      local res = results[qid]
      local step = res and res.metadata and res.metadata.epoch_step
      local common_step = q.align_group and group_step[q.align_group]
      if common_step and step and (step < common_step) then
	 results[qid] = run_query(q, common_step)
      end
   end
end

rest_utils.answer(rest_utils.consts.success.ok, {
		     meta = meta,
		     results = results,
})
