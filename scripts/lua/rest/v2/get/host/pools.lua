--
-- (C) 2013-26 - ntop.org
--
-- Get the host pools
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/host/pools.lua"
--
-- Params (GET query): none
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path

local host_pools = require "host_pools"
local pools_rest_utils = require "pools_rest_utils"

pools_rest_utils.get_pools(host_pools)
