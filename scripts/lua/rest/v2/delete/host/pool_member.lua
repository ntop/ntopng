--
-- (C) 2013-21 - ntop.org
--
-- Remove a member from its host pool
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"member":"192.168.1.10/32@0"}' http://localhost:3000/lua/rest/v2/delete/host/pool_member.lua
--
-- Params (POST JSON body):
--   member  string  required  IP/prefix@VLAN (e.g. 192.168.1.10/32@0, 10.0.0.0/24@5) or MAC address
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path

local pools_rest_utils = require "pools_rest_utils"

pools_rest_utils.delete_member()