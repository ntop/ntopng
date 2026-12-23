--
-- (C) 2013-26 - ntop.org
--
-- Get timeseries data
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/timeseries/ts.lua?ifid=0&epoch_begin=1735689600&epoch_end=1735693200"
--
-- Params (GET query):
--   ifid            integer  required  Interface identifier
--   epoch_begin     integer  required  Start time (epoch)
--   epoch_end       integer  required  End time (epoch)
--   limit           number             Maximum number of timeseries points
--   initial_point   boolean            A boolean used to return the first point of the timeseries or not
--   ts_compare      string             Choices available: '30m', '1h', '1d'. A string reporting the timeframe of the timeseries to be compared to (e.g. '30m', means to return other then the timeserie requested, the 30 minutes before)
--   ts_query        string             Containing the parameters used to find the timeserie in the following format, parameter:value;parameter:value;... (e.g. 'ifid:1;host:192.168.1.1')
--   tskey           string             Containing the timeseries key, whom the timeseries is referred to (e.g. if the timeserie is regarding the interface '7' or the host '192.168.1.1', then tskey is going to be '7' or '192.168.1.1')
--   ts_schema       string             Contains the timeserie schema (e.g. 'iface:traffic')
--   extended        boolean            Flag for extended report
--   ts_aggregation  string             Timeseries aggregation: raw, 1h or 1d
--   no_fill         boolean            Do not fill the missing points of the timeseries (true/false)
--

--
-- Example of REST call
-- 
-- curl -u admin:admin -X POST -d '{"ts_schema":"host:traffic", "ts_query": "ifid:3,host:192.168.1.98", "epoch_begin": "1532180495", "epoch_end": "1548839346"}' -H "Content-Type: application/json" "http://127.0.0.1:3000/lua/rest/v2/get/timeseries/ts.lua"
--

local dirs = ntop.getDirs()

package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/timeseries/?.lua;" .. package.path

local rest_utils = require("rest_utils")
local ts_data = require("ts_data")
local auth = require("auth")

if isEmptyString(_GET["ts_query"]) or isEmptyString(_GET["ts_schema"]) then
   rest_utils.answer(rest_utils.consts.err.invalid_args)
   return
end

local tags = tsQueryToTags(_GET["ts_query"])

-- Make sure the user is allowed to access this host pool
if not isEmptyString(tags.pool) and not auth.is_allowed_host_pool(tags.pool) then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

if not isEmptyString(tags.device)  and not isEmptyString(tags.port) and not isnumber(tags.port) then
   -- Ty to convert port name to index
   local port_idx = get_portidx_by_name(tags.device, tags.port)
   if port_idx then
      tags.port = port_idx
   end
end

local http_context = {
   ts_schema      = _GET["ts_schema"],
   epoch_begin    = _GET["epoch_begin"],
   epoch_end      = _GET["epoch_end"],
   ts_compare     = _GET["ts_compare"],
   tags           = tags,
   extended       = _GET["extended"],
   ts_aggregation = _GET["ts_aggregation"],
   no_fill        = _GET["no_fill"],
   tskey          = _GET["tskey"],
   limit          = _GET["limit"],
   initial_point  = _GET["initial_point"],
}
-- Epochs in _GET are assumed to be adjusted to UTC. This is always the case when the browser submits epoch using a
-- datetimepicker (e.g., from any chart page).

-- This is what happens for example when drawing a chart from firefox set on three different timezones

-- TZ=UTC firefox.        12 May 2020 11:00:00 -> 1589281200 (sent by browser in _GET)
-- TZ=Europe/Rome.        12 May 2020 11:00:00 -> 1589274000 (sent by browser in _GET)
-- TZ=America/Sao_Paulo   12 May 2020 11:00:00 -> 1589292000 (sent by browser in _GET)

-- Basically, timestamps are adjusted to UTC before being sent in _GET:

-- - 1589274000 (Rome) - 1589281200 (UTC) = -7200: As Rome (CEST) is at +2 from UTC, then UTC is 2 hours ahead Rome
--   - 12 May 2020 11:00:00 in Rome (UTC) is 12 May 2020 09:00:00 UTC (-2)
-- - 1589292000 (Sao Paulo) - 1589281200 (UTC) = +10800: As Sao Paulo is at -3 from UTC, then UTC is 3 hours after UTC
--    - 12 May 2020 11:00:00 in Sao Paolo is 12 May 2020 14:00:00 UTC (+3)

-- As timeseries epochs are always written adjusted to UTC, there is no need to do any extra processing to the received epochs.
-- They are valid from any timezone, provided they are sent in the _GET as UTC adjusted.

local res1 = ts_data.get_timeseries(http_context)

rest_utils.answer(rest_utils.consts.success.ok, res1)
