--
-- (C) 2019-26 - ntop.org
--
-- Get Redis Stats
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/system/health/redis.lua"
--
-- Params (GET query): none
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

local redis_api = require "redis_api"
local rest_utils = require("rest_utils")

-- -1: the system interface (Health > Redis)
if not ntop.isAllowedInterface(-1) then
    rest_utils.answer(rest_utils.consts.err.not_granted)
    return
end

local stats = redis_api.getStats()

rest_utils.answer(rest_utils.consts.success.ok, stats)
