--
-- (C) 2013-26 - ntop.org
--
-- Delete all pools for any available pool type
-- Example: curl -u admin:admin -H "Content-Type: application/json" http://localhost:3000/lua/rest/v2/delete/pools.lua
--
-- Params (POST JSON body): none
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path

local pools_rest_utils = require "pools_rest_utils"

pools_rest_utils.delete_all_instances_pools()
