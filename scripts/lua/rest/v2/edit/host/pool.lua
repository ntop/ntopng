--
-- (C) 2013-26 - ntop.org
--
-- Edit an host pool
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"pool":1,"pool_name":"<pool_name>","pool_members":"<pool_members>"}' http://localhost:3000/lua/rest/v2/edit/host/pool.lua
--
-- Params (POST JSON body):
--   pool          integer  required  Host pool id
--   pool_name     string   required  Host pool name
--   pool_members  string   required  Members separated by commas, each <ip or network>/<prefix>@<vlan> or a MAC address. They replace the current members
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path

local host_pools = require "host_pools"
local pools_rest_utils = require "pools_rest_utils"

pools_rest_utils.edit_pool(host_pools)
