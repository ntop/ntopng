--
-- (C) 2013-26 - ntop.org
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path

local host_pools = require "host_pools"
local pools_rest_utils = require "pools_rest_utils"

--
-- Add host pool
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"pool_name":"TestPool","pool_members":"192.168.223.128/32@0,192.168.223.129/32@0"}' http://localhost:3000/lua/rest/v2/add/host/pool.lua
--
-- Params (POST JSON body):
--   pool_name     string  required  Host pool name
--   pool_members  string  required  Members separated by commas, each <ip or network>/<prefix>@<vlan> or a MAC address (e.g. 192.168.1.10/32@0,10.0.0.0/24@0). Can be empty
--
-- NOTE: in case of invalid login, no error is returned but redirected to login
--

pools_rest_utils.add_pool(host_pools)
