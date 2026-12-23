--
-- (C) 2013-26 - ntop.org
--
-- Get the geolocated hosts of an interface
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/geo_map/hosts.lua?ifid=0"
--
-- Params (GET query):
--   ifid            integer  required  Interface identifier
--   hosts_category  integer            0 active hosts by traffic (default), 1 alerted hosts by score, 2 local hosts, 3 remote hosts
--   host            string             When set, the hosts the given host is talking with (active flows) instead of the category
--
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "ntop_utils"
require "http_lint"
require "label_utils"
local rest_utils = require("rest_utils")
local country_code = require "country_keys"

local ifid = _GET["ifid"]

if isEmptyString(ifid) then
    rest_utils.answer(rest_utils.consts.err.invalid_interface)
    return
end

-- interface.select silently falls back to an allowed interface: check it
interface.select(tostring(ifid))
if tostring(interface.getId()) ~= tostring(ifid) then
    rest_utils.answer(rest_utils.consts.err.invalid_interface)
    return
end

local rsp = {}
local data = {}
local host_key = _GET["host"]
local hosts_category = tonumber(_GET["hosts_category"] or 0)
local MAX_HOSTS = 512

-- ##############

-- Active hosts
if (hosts_category == 0) then
    data =
        interface.getHostsInfo(false, "column_traffic", MAX_HOSTS, nil, false --[[ Desc order ]] )
    -- Alerted hosts
elseif (hosts_category == 1) then
    data =
        interface.getHostsInfo(false, "column_score", MAX_HOSTS, nil, false --[[ Desc order ]] ,
                               nil, nil, nil, nil, nil, nil, nil, nil, nil, nil,
                               nil, nil, nil, nil, nil, nil, nil, true) -- Get alerted hosts
    -- Local hosts
elseif (hosts_category == 2) then
    data = interface.getLocalHostsInfo(false, "column_traffic", MAX_HOSTS, nil,
                                       false --[[ Desc order ]] )
    -- Remote hosts
elseif (hosts_category == 3) then
    data = interface.getRemoteHostsInfo(false, "column_traffic", MAX_HOSTS, nil,
                                        false --[[ Desc order ]] )
else
    rest_utils.answer(rest_utils.consts.err.invalid_args)
    return
end

-- Get single host data (host_key is the requested IP)
if host_key then
    data.hosts = {}

    local flowstats = interface.getActiveFlowsStats(host_key, nil, false, nil,
                                                    nil, nil, nil)

    -- now only print the IPs inside "talking_with"
    if flowstats and flowstats["talking_with"] then
        for ip, count in pairs(flowstats["talking_with"]) do

            local host_info = interface.getHostMinInfo(ip)
            data.hosts[#data.hosts + 1] = host_info
        end
    end
end


if (data) and (data["hosts"]) then
    for address, value in pairs(data["hosts"]) do
        if value["latitude"] ~= 0 or value["longitude"] ~= 0 then
            local country = value["country"]
            local country_info = country_code.get_country_info(country)

            if (country_info) then
                local iso3_country = country_info[1]
                local country_id = country_info[2]

                if (hosts_category == 1) and (value.score == 0) then
                    traceError(TRACE_ERROR, TRACE_CONSOLE,
                               "Requested alerted hosts, but got Host with no score [Host: " ..
                                   address .. "][Score: " .. value.score .. "]")
                    goto skip_host
                end

                local host = {
                    lat = value["latitude"],
                    lng = value["longitude"],
                    isRoot = false,
                    country = iso3_country,
                    country_id = country_id,
                    ip = value["ip"],
                    name = value["name"],
                    vlan = {
                        id = value["vlan"],
                        name = getFullVlanName(value["vlan"], true, false)   
                    },
                    scoreClient = value["score.as_client"] or 0,
                    scoreServer = value["score.as_server"] or 0,
                    numAlerts = value["active_alerted_flows"] or 0,
                    country_code = country,
                    isAlert = (value.score or 0) > 0
                }

                if not isEmptyString(value["city"]) then
                    host["city"] = value["city"]
                end

                rsp[#rsp + 1] = host

                ::skip_host::
            end
        end
    end

end

rest_utils.answer(rest_utils.consts.success.ok, rsp)
