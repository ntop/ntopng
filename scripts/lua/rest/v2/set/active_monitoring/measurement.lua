--
-- (C) 2019-26 - ntop.org
--
-- Add or edit an Active Monitoring measurement
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"action":"<action>","am_host":"<am_host>","measurement":"icmp"}' http://localhost:3000/lua/rest/v2/set/active_monitoring/measurement.lua
--
-- Params (POST JSON body):
--   action           string  required  add or edit
--   am_host          string  required  Host or URL to measure
--   measurement      string  required  Measurement type (e.g. icmp, cicmp, http, https, throughput, speedtest)
--   ifname           string            Interface used for the measurement
--   threshold        string            Alert threshold (unit of the measurement)
--   granularity      string            How often to measure (e.g. min, 5mins, hour)
--   tag_ids          string            Comma separated ids of the tags added to the alerts of the measurement, empty for none. Not sent: an edit keeps the current tags
--   old_host         string            With action=edit: the current host
--   old_measurement  string            With action=edit: the current measurement
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "http_lint"
local auth = require "auth"
local rest_utils = require "rest_utils"
local am_utils = require "am_utils"
local active_monitoring = require "active_monitoring"

-- ################################################

local action      = _POST["action"]
local host        = _POST["am_host"]
local measurement = _POST["measurement"]
local ifname      = _POST["ifname"]
local threshold   = _POST["threshold"]
local granularity = _POST["granularity"]
-- Tags added to the alerts of the measurement (comma separated ids, empty for none). Not sent:
-- an edit keeps the current tags
local tag_ids
if _POST["tag_ids"] then
    tag_ids = {}
    for _, tag_id in ipairs(split(_POST["tag_ids"], ",")) do
        tag_ids[#tag_ids + 1] = tonumber(tag_id) -- validated by http_lint, "" (no tags) is skipped
    end
end

local res = {}
local rc  = rest_utils.consts.success.ok

-- ################################################

if isEmptyString(action) then
    res.result = i18n("active_monitoring_stats.empty_action")
    rest_utils.answer(rc, res)
    return
end

-- ################################################

if isEmptyString(host) then
    res.result = i18n("missing_x_parameter", { param = "Host" })
    rest_utils.answer(rc, res)
    return
end

-- ################################################

if isEmptyString(measurement) then
    res.result = i18n("missing_x_parameter", { param = "Measurement" })
    rest_utils.answer(rc, res)
    return
end

-- ################################################

if not auth.has_capability(auth.capabilities.active_monitoring) then
    res.result = i18n("not_admin")
    rest_utils.answer(rc, res)
    return
end

-- ################################################

if action == "add" then
    local ok, err = active_monitoring.add_am_script(host, measurement, ifname, threshold, granularity, tag_ids)
    if not ok then
        res.result = err
    else
        res.result = "ok"
    end

elseif action == "edit" then
    local old_am_host    = _POST["old_host"]
    local old_measurement = _POST["old_measurement"]

    local ok, err = active_monitoring.edit_am_script(host, measurement, ifname, threshold, granularity,
                                                      old_am_host, old_measurement, tag_ids)
    if not ok then
        res.result = err
    else
        res.result = "ok"
    end

else
    res.result = i18n("active_monitoring_stats.empty_action")
end

-- ################################################

rest_utils.answer(rc, res)
