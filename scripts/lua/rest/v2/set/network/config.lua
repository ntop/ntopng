
--
-- (C) 2021 - ntop.org
--
-- Set the Network Configuration servers
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"dns_list":"<dns_list>","ntp_list":"<ntp_list>","dhcp_list":"<dhcp_list>"}' http://localhost:3000/lua/rest/v2/set/network/config.lua
--
-- Params (POST JSON body):
--   dns_list                        string   DNS servers
--   ntp_list                        string   NTP servers
--   dhcp_list                       string   DHCP servers
--   smtp_list                       string   SMTP servers
--   ftp_list                        string   FTP servers
--   windows_domain_controller_list  string   Windows Domain Controllers
--   ssh_list                        string   SSH servers
--   powershell_list                 string   PowerShell servers
--   gateway_list                    string   Network gateways
--   http_list                       string   HTTP(S) servers
--   ot_list                         string   OT servers
--   append_only                     boolean  Add the posted IPs to the saved lists (duplicates skipped) instead of replacing them
--   remove_only                     boolean  Remove the posted IPs from the saved lists (matched without the VLAN)
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

local http_lint = require "http_lint" -- also ntop_utils: isAdministrator()
local rest_utils = require "rest_utils"

if not isAdministrator() then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

local network_config_utils = require "network_config_utils"

-- append_only=1|true: the posted IPs are added to the saved list (duplicates skipped) instead of replacing it
local append_only = (_POST["append_only"] == "1" or _POST["append_only"] == "true")

-- remove_only=1|true: the posted IPs are removed from the saved list, the others are kept (with their VLAN)
local remove_only = (_POST["remove_only"] == "1" or _POST["remove_only"] == "true")

-- Strips the spaces and, with append_only/remove_only, merges or removes the posted IPs in the list saved in redis
local function save_list(redis_key, value)
   local parsed = value:gsub("%s+", "")

   if append_only then
      network_config_utils.add_servers(redis_key, parsed)
      return
   elseif remove_only then
      local removed, kept = {}, {}
      for ip in parsed:gmatch("[^,]+") do removed[ip:lower()] = true end
      for entry in (ntop.getCache(redis_key) or ""):gmatch("[^,]+") do
         -- entries are "IP" or "IP@VLAN": the IP is matched without the VLAN, as the status of the page does
         if not removed[(entry:match("^([^@]+)") or entry):lower()] then kept[#kept + 1] = entry end
      end
      parsed = table.concat(kept, ",")
   end

   ntop.setCache(redis_key, parsed)
end

-- A list with an invalid value (removed from _POST by http_lint) refuses the whole request: nothing is saved
for _, server in ipairs(network_config_utils.servers) do
   if http_lint.invalid_params[server.key] then
      rest_utils.answer(rest_utils.consts.err.invalid_args, { field = server.key })
      return
   end
end

-- Only the posted lists are changed
for _, server in ipairs(network_config_utils.servers) do
   local value = _POST[server.key]

   if value then
      save_list(server.redis_key, value)
   end
end

ntop.reloadServersConfiguration()

rest_utils.answer(rest_utils.consts.success.ok, {})
