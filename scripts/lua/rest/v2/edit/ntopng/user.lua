--
-- (C) 2013-26 - ntop.org
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path

require "lua_utils"
local rest_utils = require("rest_utils")

--
-- Edit a ntopng user
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"username":"mario","full_name":"<full_name>","password":"<password>","confirm_password":"<confirm_password>","user_role":"unprivileged","allowed_networks":"0.0.0.0/0,::/0","allowed_interface":"<allowed_interface>","user_language":"en","allow_pcap_download":1,"allow_historical_flows":1,"allow_alerts":1}' http://localhost:3000/lua/rest/v2/edit/ntopng/user.lua
--
-- Params (POST JSON body):
--   username                string   required  Username
--   full_name               string   required  Full name
--   password                string   required  Password
--   confirm_password        string   required  Confirmed password
--   user_role               string   required  User role (unprivileged / administrator)
--   allowed_networks        string   required  Allowed networks (e.g. 0.0.0.0/0,::/0)
--   allowed_interface       string   required  Allowed interfaces (empty for all)
--   user_language           string   required  Language (en, it, de, jp, pt, cz)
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
local host_role = _POST["user_role"]
local host_pool_id = _POST["host_pool_id"]
local allowed_host_pools = _POST["allowed_host_pools"]
local networks = _POST["allowed_networks"]
local allowed_interface = _POST["allowed_interface"]
local language = _POST["user_language"]
local allow_pcap_download = _POST["allow_pcap_download"]
local allow_historical_flows = _POST["allow_historical_flows"]
local allow_alerts = _POST["allow_alerts"]
local password = _POST["password"]
local confirm_password = _POST["confirm_password"]

if username == nil then
   rest_utils.answer(rest_utils.consts.err.invalid_args, res)
   return
end

if host_role == nil and
    networks == nil and
    allowed_interface == nil and
    allow_pcap_download == nil and
    allow_alerts == nil and
    language == nil and
    full_name == nil and
    (password == nil or confirm_password == nil) and
    host_pool_id == nil and
    allowed_host_pools == nil and
    allow_historical_flows == nil then
    rest_utils.answer(rest_utils.consts.err.invalid_args, res)
   return
end

username = string.lower(username)

local all_users = ntop.getUsers()
if(all_users[username] == nil) then
   -- User doesn't exist
   rest_utils.answer(rest_utils.consts.err.user_does_not_exist, res)
   return
end

-- NOTE: an empty name removes the restriction, so an interface that cannot be
-- resolved must be refused (before changing anything) rather than stored
local allowed_ifname = nil

if(allowed_interface ~= nil) then
   allowed_ifname = getAllowedInterfaceName(allowed_interface)

   if(allowed_ifname == nil) then
      rest_utils.answer(rest_utils.consts.err.invalid_args, res)
      return
   end
end

if(full_name ~= nil) then
   if(not ntop.changeUserFullName(username, full_name)) then
      rest_utils.answer(rest_utils.consts.err.edit_user_failed, res)
      return
   end
end

-- The built-in admin always stays an administrator
if (username == "admin") and (host_role ~= nil) and (host_role ~= "administrator") then
   rest_utils.answer(rest_utils.consts.err.edit_user_failed, res)
   return
end

if(host_role ~= nil) then
   if(not ntop.changeUserRole(username, host_role)) then
      rest_utils.answer(rest_utils.consts.err.edit_user_failed, res)
      return
   end
end

-- The allowed networks, host pools and interface are changed as a whole: a
-- request of the user served while one restriction is being replaced with
-- another (e.g. the networks with an interface) must not find both missing
if(networks ~= nil) or (allowed_host_pools ~= nil) or (allowed_interface ~= nil) then
   if(not ntop.changeUserRestrictions(username, networks, allowed_host_pools, allowed_ifname)) then
      rest_utils.answer(rest_utils.consts.err.edit_user_failed, res)
      return
   end
end

if(host_pool_id ~= nil) then
   if(not ntop.changeUserHostPool(username, host_pool_id)) then
      rest_utils.answer(rest_utils.consts.err.edit_user_failed, res)
      return
   end
end

if(allow_pcap_download ~= nil) then
   local allow_pcap_download_enabled = false
   if(tonumber(allow_pcap_download) == 1) then
      allow_pcap_download_enabled = true;
   end
   if(not ntop.changePcapDownloadPermission(username, allow_pcap_download_enabled)) then
      rest_utils.answer(rest_utils.consts.err.edit_user_failed, res)
      return
   end
end

if(language ~= nil) then
   if(not ntop.changeUserLanguage(username, language)) then
      rest_utils.answer(rest_utils.consts.err.edit_user_failed, res)
      return
   end
end

if(password ~= nil and confirm_password ~= nil) then
   -- Note: the old password is not required here as the admin is doing the request

   if(password ~= confirm_password) then
      rest_utils.answer(rest_utils.consts.err.password_mismatch, res)
      return
   end

   if(not ntop.resetUserPassword(_SESSION["user"], username, "", password)) then
      rest_utils.answer(rest_utils.consts.err.edit_user_failed, res)
      return
   end
end

if(allow_historical_flows ~= nil) then
  local allow_historical_flows_enabled = false
  if(tonumber(allow_historical_flows) == 1) then
     allow_historical_flows_enabled = true;
  end
  if(not ntop.changeHistoricalFlowPermission(username, allow_historical_flows_enabled)) then
    rest_utils.answer(rest_utils.consts.err.edit_user_failed, res)
    return
  end
end

if(allow_alerts ~= nil) then
  local allow_alerts_enabled = false
  if(tonumber(allow_alerts) == 1) then
     allow_alerts_enabled = true;
  end
  if(not ntop.changeAlertsPermission(username, allow_alerts_enabled)) then
    rest_utils.answer(rest_utils.consts.err.edit_user_failed, res)
    return
  end
end

rest_utils.answer(rc, res)
