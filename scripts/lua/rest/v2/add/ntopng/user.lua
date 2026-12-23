--
-- (C) 2013-26 - ntop.org
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path

require "lua_utils"
local json = require ("dkjson")
local rest_utils = require("rest_utils")
local tracker = require("tracker")

--
-- Add a new ntopng user
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"username":"mario","full_name":"<full_name>","password":"<password>","confirm_password":"<confirm_password>","user_role":"unprivileged","allowed_networks":"0.0.0.0/0,::/0","allowed_interface":"<allowed_interface>","add_user_language":"en","allow_pcap_download":1,"allow_historical_flows":1,"allow_alerts":1}' http://localhost:3000/lua/rest/v2/add/ntopng/user.lua
--
-- Params (POST JSON body):
--   username                string   required  Username
--   full_name               string   required  Full name
--   password                string   required  Password
--   confirm_password        string   required  Confirmed password
--   user_role               string   required  User role (unprivileged / administrator)
--   allowed_networks        string   required  Allowed networks (e.g. 0.0.0.0/0,::/0)
--   allowed_interface       string   required  Allowed interfaces (empty for all)
--   add_user_language       string   required  Language (en, it, de, jp, pt, cz)
--   allow_pcap_download     string   required  Allow PCAPs download (1 to allow)
--   allow_historical_flows  string   required  Allow Historical Flows page (1 to allow, 0 to deny)
--   allow_alerts            string   required  Allow Alerts page (1 to allow, 0 to deny)
--   host_pool_id            integer            Host pool id
--   allowed_host_pools      string             Comma separated host pool ids the user can see (empty: all)
--
-- NOTE: in case of invalid login, no error is returned but redirected to login
--

local rc = rest_utils.consts.success.ok
local res = {}

if not isAdministrator() then
   rest_utils.answer(rest_utils.consts.err.not_granted, res)
   return
end

local username = _POST["username"]
local full_name = _POST["full_name"]
local password = _POST["password"]
local confirm_password = _POST["confirm_password"]
local host_role = _POST["user_role"]
local networks = _POST["allowed_networks"]
local allowed_interface = _POST["allowed_interface"]
local language = _POST["add_user_language"]
local host_pool_id = _POST["host_pool_id"]
local allowed_host_pools = _POST["allowed_host_pools"] or ""
local allow_historical_flows = _POST["allow_historical_flows"]
local allow_alerts = _POST["allow_alerts"]
local allow_pcap_download = _POST["allow_pcap_download"]

if allow_historical_flows == "1" then
   allow_historical_flows = true
else
   allow_historical_flows = false
end

if allow_alerts == "1" then
   allow_alerts = true
else
   allow_alerts = false
end

if allow_pcap_download == "1" then
   allow_pcap_download = true
else
   allow_pcap_download = false
end

if username == nil or full_name == nil or password == nil or
   confirm_password == nil or host_role == nil or networks == nil or
   allowed_interface == nil then
   rest_utils.answer(rest_utils.consts.err.invalid_args, res)
   return
end

if(password ~= confirm_password) then
   -- "Passwords do not match: typo?"
   rest_utils.answer(rest_utils.consts.err.password_mismatch, res)
   return
end

username = string.lower(username)

-- NOTE: usernames longer than NTOP_USERNAME_MAXLEN-1 are
-- truncated by the authentication layer, so the user would be unusable
if string.len(username) > 32 then
   rest_utils.answer(rest_utils.consts.err.invalid_args, res)
   return
end

-- Letters, digits and . _ - @ only: the username is shown in many pages
-- (http_lint only refuses spaces and quotes, so e.g. "<" would pass)
if not username:match("^[%w%._%-@]+$") then
   rest_utils.answer(rest_utils.consts.err.invalid_args, res)
   return
end

local all_users = ntop.getUsers()

if(all_users[username] ~= nil) then
   -- User already existing
   rest_utils.answer(rest_utils.consts.err.user_already_existing, res)
   return
end

-- NOTE: an empty name means any interface, so an interface that cannot be
-- resolved must be refused rather than stored
local allowed_ifname = getAllowedInterfaceName(allowed_interface)

if allowed_ifname == nil then
   rest_utils.answer(rest_utils.consts.err.invalid_args, res)
   return
end

if not ntop.addUser(username, full_name, password, host_role, networks,
		    allowed_ifname, host_pool_id, language,
                    allow_pcap_download, allow_historical_flows, allow_alerts,
                    allowed_host_pools) then
   rest_utils.answer(rest_utils.consts.err.add_user_failed, res)
   return
end

rest_utils.answer(rc, res)
   
-- TRACKER HOOK
-- Note: already tracked by ntop.addUser
-- tracker.log('add_ntopng_user', { username = username })

