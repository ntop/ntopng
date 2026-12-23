--
-- (C) 2013-21 - ntop.org
--
-- Bind a member to an host pool
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/bind/host/pool/member.lua?pool=1&member=<member>"
--
-- Params (GET query):
--   pool    integer  required  Host Pool ID
--   member  string   required  IP/MAC/Network CIDR to add to the Host Pool ID
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path

local host_pools = require "host_pools"
local pools_rest_utils = require "pools_rest_utils"

pools_rest_utils.edit_member()