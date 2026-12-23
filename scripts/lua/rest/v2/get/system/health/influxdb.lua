--
-- (C) 2021 - ntop.org
--
-- Get InfluxDB Stats
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/system/health/influxdb.lua"
--
-- Params (GET query): none
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"
local ts_utils = require("ts_utils")
local rest_utils = require("rest_utils")

-- -1: the system interface (Health > InfluxDB)
if not ntop.isAllowedInterface(-1) then
  rest_utils.answer(rest_utils.consts.err.not_granted)
  return
end

local influxdb = ts_utils.getQueryDriver()
local info = {}

if influxdb.getInfluxdbVersion then
  info.version = influxdb:getInfluxdbVersion()
  info.db_bytes = influxdb:getDiskUsage()
  info.memory = influxdb:getMemoryUsage()
  info.num_series = influxdb:getSeriesCardinality()
  info.points_exported = influxdb:get_exported_points()
  info.exports = influxdb:get_exports()
  info.health = influxdb:get_health()
  info.status = "UP"
else
  info.status = "DISABLED"
end


rest_utils.answer(rest_utils.consts.success.ok, info)
