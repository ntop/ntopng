--
-- (C) 2013-26 - ntop.org
--
-- Delete an host pool
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"pool":1}' http://localhost:3000/lua/rest/v2/delete/host/pool.lua
--
-- Params (POST JSON body):
--   pool  integer  required  Host pool id
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path

local host_pools = require "host_pools"
local pools_rest_utils = require "pools_rest_utils"

pools_rest_utils.delete_pool(host_pools)
