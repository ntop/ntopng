--
-- (C) 2013-26 - ntop.org
--
-- Get all pools of any type
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/pools.lua"
--
-- Params (GET query): none
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path

local pools_rest_utils = require "pools_rest_utils"

pools_rest_utils.get_all_instances_pools()
