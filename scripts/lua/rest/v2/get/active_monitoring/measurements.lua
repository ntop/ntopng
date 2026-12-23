--
-- (C) 2013-26 - ntop.org
--
-- Active monitoring measurement types
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/active_monitoring/measurements.lua"
--
-- Params (GET query): none
--
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

-- ####################################

require "http_lint"
require "check_redis_prefs"
require "ntop_utils"
local active_monitoring_utils = require "am_utils"
local rest_utils = require "rest_utils"
local active_monitoring = require "active_monitoring"

-- Same access as the Active Monitoring page (system interface)
if not isAllowedSystemInterface() then
    rest_utils.answer(rest_utils.consts.err.not_granted)
    return
end

local rc = rest_utils.consts.success.ok
-- ################################################

local rsp = active_monitoring.get_am_defs()

-- ################################################

rest_utils.answer(rc, rsp)
