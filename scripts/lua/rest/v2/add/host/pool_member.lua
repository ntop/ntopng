--
-- (C) 2013-21 - ntop.org
--
-- Add a member to an host pool
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"pool":1,"member":"192.168.1.10/32@0"}' http://localhost:3000/lua/rest/v2/add/host/pool_member.lua
--
-- Params (POST JSON body):
--   pool    integer  required  Pool id
--   member  string   required  IP/prefix@VLAN (e.g. 192.168.1.10/32@0, 10.0.0.0/24@5) or MAC address
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path

local pools_rest_utils = require "pools_rest_utils"

pools_rest_utils.add_member()

-- diventa per fare delete questa rest
--pools_rest_utils.delete_member()