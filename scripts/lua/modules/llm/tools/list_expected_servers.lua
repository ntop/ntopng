--
-- (C) 2013-26 - ntop.org
--

local json = require("dkjson")
local network_config_utils = require("network_config_utils")

return {
   name = "list_expected_servers",
   description = "Return the IP addresses of all EXPECTED/APPROVED servers configured in ntopng (Network Configuration), per server type " ..
      "(the types of add_expected_server, e.g. dns, ntp, dhcp, smtp, gateway, ot). " ..
      "IMPORTANT: this list defines the LEGITIMATE servers the network administrator expects to see. " ..
      "ntopng monitors all traffic and raises an alert whenever a host communicates with a server of the same type that is NOT in this list. " ..
      "No input parameters needed.",
   handler = function()
      local servers_list = {}

      for _, server in ipairs(network_config_utils.servers) do
         servers_list[#servers_list + 1] = {
            server_type = server.key:gsub("_list$", ""),
            list = ntop.getCache(server.redis_key) or "",
         }
      end

      return json.encode(servers_list)
   end,
   opts = { read_only = true }
}
