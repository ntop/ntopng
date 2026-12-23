--
-- (C) 2021-21 - ntop.org
--
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/alert_store/?.lua;" .. package.path

local rest_utils = require("rest_utils")
local am_alert_store = require"am_alert_store".new()
local auth = require "auth"

--
-- Read alerts data
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/am_host/alert/list.lua?ifid=0&epoch_begin=1735689600&epoch_end=1735693200&format=json"
--
-- Params (GET query):
--   ifid         integer  required  Interface identifier
--   start        integer            Starting record (e.g. start=100, it will start returning records from the 101st)
--   length       integer            Maximum number of records to get: 1000 if not set, at most 10000 (a larger value returns 10000). recordsTotal is the number of records matching the filters: read the others with start and length, or download all of them with format=txt (CSV, ClickHouse only, no limit)
--   epoch_begin  integer  required  Start time (epoch)
--   epoch_end    integer  required  End time (epoch)
--   alert_id     integer            Alert identifier (format: 'id;eq', where 'id' is the id and 'eq' stands for 'equal', currently available: 'eq', 'neq')
--   severity     integer            Severity identifier (format: 'id;eq', where 'id' is the value and 'eq' stands for 'equal', currently available: 'eq' -> equal, 'neq' -> not equal, 'lt' -> less than, 'lte' -> less than or equal to, 'gt' -> greater than, 'gte' -> greater than or equal to
--   score        integer            Score (format: 'id;eq', where 'id' is the value and 'eq' stands for 'equal', currently available: 'eq' -> equal, 'neq' -> not equal, 'lt' -> less than, 'lte' -> less than or equal to, 'gt' -> greater than, 'gte' -> greater than or equal to
--   format       string   required  Format of the return data (json or txt)
--   draw         number             DataTables request counter, sent back as it is in the answer
--
-- NOTE: in case of invalid login, no error is returned but redirected to login
--
local format = _GET["format"] or "json"
local no_html = (format == "txt")

local rc = rest_utils.consts.success.ok
local res = {}

if not auth.has_capability(auth.capabilities.alerts) then
    rest_utils.answer(rest_utils.consts.err.not_granted)
    return
end

-- Active monitoring stay in the system interface
interface.select(getSystemInterfaceId())

-- Fetch the results
local alerts, recordsFiltered, info = am_alert_store:select_request()

for _key, _value in ipairs(alerts or {}) do
    local record = am_alert_store:format_record(_value, no_html)
    res[#res + 1] = record
end -- for

if no_html then
    local extra_headers = {}

    extra_headers["Content-Disposition"] = "attachment;filename=\"am_host_alerts_export_" .. os.time() .. ".csv\""
    res = am_alert_store:to_csv(res)
    rest_utils.vanilla_payload_response(rc, res, "text/csv", extra_headers)
else
    local data = {
        records = res,
        stats = info
    }

    rest_utils.extended_answer(rc, data, {
        ["draw"] = tonumber(_GET["draw"]),
        ["recordsFiltered"] = recordsFiltered,
        ["recordsTotal"] = recordsFiltered
    }, format)
end
