--
-- (C) 2013-26 - ntop.org
--
-- Get an host pool given a member
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/host/pool_by_member.lua?member=<member>"
--
-- Params (GET query):
--   member          string   required  IP/MAC/Network CIDR
--   pool_name_only  boolean            Return only the pool name (do not return pool details including members)
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path

local host_pools = require "host_pools"
local pools_rest_utils = require "pools_rest_utils"

pools_rest_utils.get_pool_by_member(host_pools)
