--
-- (C) 2013-21 - ntop.org
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/alert_store/?.lua;" .. package.path

local alert_utils = require "alert_utils"
local alert_consts = require "alert_consts"
local alert_entities = require "alert_entities"
local rest_utils = require("rest_utils")
local as_alert_store = require "as_alert_store".new()
local auth = require "auth"

--
-- Read alerts count by time
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/as/alert/ts.lua?ifid=0&epoch_begin=1735689600&epoch_end=1735693200"
--
-- Params (GET query):
--   ifid         integer  required  Interface identifier
--   epoch_begin  integer  required  Start time (epoch)
--   epoch_end    integer  required  End time (epoch)
--   status       string             Alerts status: 'historical' (require attention, default), 'engaged' or 'any'
--   alert_id     string             Alert type (format: 'value;op', op: 'eq', 'neq', 'lt', 'lte', 'gt', 'gte')
--   severity     string             Severity (format: 'value;op', op: 'eq', 'neq', 'lt', 'lte', 'gt', 'gte')
--   score        string             Score (format: 'value;op', op: 'eq', 'neq', 'lt', 'lte', 'gt', 'gte')
--   asn          string             Autonomous System number (format: 'value;op', op: 'eq', 'neq', 'lt', 'lte', 'gt', 'gte')
--
-- NOTE: in case of invalid login, no error is returned but redirected to login
--

local rc = rest_utils.consts.success.ok

local ifid = _GET["ifid"]

if not auth.has_capability(auth.capabilities.alerts) then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

if isEmptyString(ifid) then
   rc = rest_utils.consts.err.invalid_interface
   rest_utils.answer(rc)
   return
end

interface.select(ifid)

local res = as_alert_store:count_by_severity_and_time_request()

rest_utils.answer(rc, res)
