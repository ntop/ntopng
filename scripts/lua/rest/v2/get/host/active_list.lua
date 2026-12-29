--
-- (C) 2013-26 - ntop.org
--
-- Get the active hosts list
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/host/active_list.lua?ifid=0&start=0&length=10"
--
-- Params (GET query):
--   ifid           integer  Interface identifier (optional, default: the selected one). An interface the user cannot access answers INVALID_INTERFACE
--   start          integer  Pagination: index of the first host (optional)
--   length         integer  Pagination: number of hosts (optional)
--   sort           string   Sort column: ip_address, hostname, vlan, num_flows, alerts, score, first_seen, throughput, bytes, location (nEdge only). Any other value sorts by ip_address (optional)
--   order          string   Sort order: asc or desc (optional)
--   map_search     string   Text search on the hosts (optional)
--   mode           string   Hosts filter: local, local_no_tx, local_no_tcp_tx, remote, remote_no_tx, remote_no_tcp_tx, broadcast_domain, broadcast_multicast, filtered, blacklisted, dhcp (optional)
--   version        integer  IP version: 4 or 6 (optional)
--   traffic_type   string   Direction: one_way or bidirectional (optional)
--   vlan           integer  VLAN id (optional)
--   network        integer  Local network id (optional)
--   network_cidr   string   Network in CIDR format (optional)
--   pool           integer  Host pool id (optional)
--   asn            integer  Autonomous System number (optional)
--   country        string   Country code, e.g. IT (optional)
--   os             integer  Operating system id (optional)
--   mac            string   MAC address (optional)
--   protocol       integer  nDPI application protocol id (optional)
--   deviceIP       string   Flow exporter IP (optional)
--   location       string   nEdge only: lan, wan or unknown (optional)
--   label          integer  Host tag id (optional)
--   all            boolean  To remove limit on results
--   custom_column  string   Extra column of the hosts list (one of custom_column_utils.available_custom_columns)
--   tracked        integer  Host status filter (number, as used by the hosts list)
--
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "label_utils"
require "ntop_utils"
require "http_lint"
require "check_redis_prefs" -- getThroughputType
local rest_utils = require "rest_utils"
local have_nedge = ntop.isnEdge and ntop.isnEdge()

-- ?ifid= selects the interface; interface.select silently falls back to an allowed one: check it
local ifid = _GET["ifid"]
if not isEmptyString(ifid) then
    interface.select(tostring(ifid))
end
if not isEmptyString(ifid) and tostring(interface.getId()) ~= tostring(ifid) then
    rest_utils.answer(rest_utils.consts.err.invalid_interface)
    return
end

-- Table parameters
local all = _GET["all"]
local length = tonumber(_GET["length"])
local start = tonumber(_GET["start"])
local sort_column = _GET["sort"]
local sort_order = _GET["order"]
local protocol = _GET["protocol"]
local custom_column = _GET["custom_column"]
local traffic_type = _GET["traffic_type"]
local device_ip = _GET["deviceIP"]

-- Host comparison parameters
local mode = _GET["mode"]
local tracked = _GET["tracked"]
local ipversion = _GET["version"]

-- Used when filtering by ASn, VLAN or network
local asn = _GET["asn"]
local vlan = _GET["vlan"]
local network = _GET["network"]
local cidr = _GET["network_cidr"]
local pool = _GET["pool"]
local country = _GET["country"]
local os_ = tonumber(_GET["os"])
local mac = _GET["mac"]
local mac_location = _GET["location"]
local map_search = _GET["map_search"] or ""
local label_filter = tonumber(_GET["label"])
--local ifIdx = _GET["ifIdx"]

local c_order = true
local lua_order = asc
local filtered_hosts = false
local blacklisted_hosts = false
local anomalous = false
local dhcp_hosts = false
local throughput_type = getThroughputType()

if (sort_order == "desc") then
    lua_order = rev
    c_order = false
end

local hosts_retrv_function = interface.getHostsInfo

if mode == "local" then
    hosts_retrv_function = interface.getLocalHostsInfo
elseif mode == "local_no_tx" then
    hosts_retrv_function = interface.getLocalHostsInfoNoTX
elseif mode == "local_no_tcp_tx" then
    hosts_retrv_function = interface.getLocalHostsInfoNoTXTCP
elseif mode == "remote" then
    hosts_retrv_function = interface.getRemoteHostsInfo
elseif mode == "remote_no_tx" then
    hosts_retrv_function = interface.getRemoteHostsInfoNoTX
elseif mode == "remote_no_tcp_tx" then
    hosts_retrv_function = interface.getRemoteHostsInfoNoTXTCP
elseif mode == "broadcast_domain" then
    hosts_retrv_function = interface.getBroadcastDomainHostsInfo
elseif mode == "broadcast_multicast" then
    hosts_retrv_function = interface.getBroadcastMulticastHostsInfo
elseif mode == "filtered" then
    filtered_hosts = true
elseif mode == "blacklisted" then
    blacklisted_hosts = true
elseif mode == "dhcp" then
    dhcp_hosts = true
end
local traffic_type_filter

if traffic_type == "one_way" then
    traffic_type_filter = 1 -- ntop_typedefs.h TrafficType traffic_type_one_way
elseif traffic_type == "bidirectional" then
    traffic_type_filter = 2 -- ntop_typedefs.h TrafficType traffic_type_bidirectional
end

if isEmptyString(device_ip) then
    device_ip = nil
end

if isEmptyString(mac) then
    mac = nil
end

local rsp = {}

-- Only the columns sortable in the Hosts table (httpdocs/tables_config/hosts_list.json):
-- any other value sorts by the default column (IP)
local mapping_column_lua_c = {
    ip_address = "column_ip",
    alerts = "column_alerts",
    hostname = "column_name",
    num_flows = "column_num_flows",
    score = "column_score",
    first_seen = "column_since",
    throughput = "column_thpt",
    bytes = "column_traffic",
    vlan = "column_vlan"
}
-- The LAN/WAN location of the MAC exists only on nEdge (the column is hidden elsewhere)
if have_nedge then
    mapping_column_lua_c.location = "column_mac_location_filter"
end

local hosts_stats = hosts_retrv_function(false, mapping_column_lua_c[sort_column], length, start, c_order, country, os_, tonumber(vlan),
    tonumber(asn), tonumber(network), mac, tonumber(pool), tonumber(ipversion), tonumber(protocol), traffic_type_filter,
    filtered_hosts, blacklisted_hosts, anomalous, dhcp_hosts, cidr, device_ip, true --[[ Array format ]], false, mac_location, map_search,
    label_filter, ifIdx)

-- The hosts with an agent of an external security source (e.g. Wazuh), copied every 5 minutes: one read per request
local security_agents = {}
if ntop.isEnterpriseL() then
    package.path = dirs.installdir .. "/pro/scripts/lua/modules/?.lua;" .. package.path
    security_agents = require("security_sources").getAgentsByIp()
end

for key, value in pairs(hosts_stats["hosts"]) do
    local record = {}
    local host_ip = value.ip

    local column_ip = {
        ip = host_ip
    }

    local drop_traffic = false
    local host_vlan = value.vlan

    if have_nedge and ntop.getHashCache("ntopng.prefs.drop_host_traffic", host_ip) == "true" then
        drop_traffic = true
    end

    if not isEmptyString(value.os) then
        column_ip.os = tonumber(value.os)
    end
    if value["systemhost"] then
        column_ip.system_host = true
    end
    if value["hiddenFromTop"] then
        column_ip.hidden_from_top = true
    end
    if value["childSafe"] then
        column_ip.child_safe = true
    end
    if value["dhcpHost"] then
        column_ip.dhcp_host = true
    end
    if value["devtype"] then
        column_ip.device_type = value["devtype"]
    end
    if value["country"] then
        column_ip.country = value["country"]
    end
    if value["latitude"] and value["longitude"] and (value["latitude"] ~= 0 or value["longitude"] ~= 0) then
        column_ip.latitude = value["latitude"]
        column_ip.longitude = value["longitude"]
        column_ip.city = value["city"]
    end
    if value["is_blacklisted"] then
        column_ip.is_blacklisted = value["is_blacklisted"]
    end
    column_ip.security_agent = security_agents[host_ip]
    if value["crawlerBotScannerHost"] then
        column_ip.crawler_bot_scanner_host = value["crawlerBotScannerHost"]
    end
    if value["is_multicast"] then
        column_ip.is_multicast = true
    elseif value["localhost"] then
        column_ip.localhost = true
    else
        column_ip.remotehost = true
    end
    if value["is_blackhole"] then
        column_ip.is_blackhole = value["is_blackhole"]
    end

    record.hostname = {
        alt_name = "",
        name = value["name"]
    }

    if value["has_blocking_quota"] or value["has_blocking_shaper"] then
        column_ip.blocking_traffic_policy = true
    end
    local alt_name = getHostAltName(value["ip"])
    if not isEmptyString(alt_name) then
        record.hostname.alt_name = alt_name
    end

    if ntop.isnEdge and ntop.isnEdge() and value["mac"] then
        local mac_info = interface.getMacInfo(value["mac"])
        record["location"] = mac_info.location
    end

    column_ip["mac"] = {
        address = value["mac"]
    }

    column_ip["vlan"] = {
        name = '',
        id = 0
    }

    if not isEmptyString(value["vlan"]) then
        column_ip["vlan"]["name"] = getFullVlanName(value["vlan"])
        column_ip["vlan"]["id"] = value["vlan"]
    end

    record["host"] = column_ip
    record["first_seen"] = value["seen.first"]
    record["last_seen"] = value["seen.last"]

    record.throughput = {
        type = throughput_type,
        pps = value["throughput_pps"],
        bps = value["throughput_bps"],
        trend = value["throughput_trend_"..throughput_type]
    }
    record["bytes"] = {
        total = value["bytes.sent"] + value["bytes.rcvd"],
        sent = value["bytes.sent"],
        rcvd = value["bytes.rcvd"]
    }
    record["alerts"] = value["num_alerts"]
    record["num_flows"] = value["active_flows.as_client"] + value["active_flows.as_server"]
    record["score"] = value["score"]
    record["isBlocked"] = drop_traffic

    rsp[#rsp + 1] = record
end

rest_utils.extended_answer(rest_utils.consts.success.ok, rsp, {
    ["recordsTotal"] = hosts_stats["numHosts"]
})
