--
-- (C) 2013-26 - ntop.org
--
-- Get available timeseries
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/timeseries/type/consts.lua?ifid=0&query=<query>"
--
-- Params (GET query):
--   ifid            integer  required  Interface identifier
--   query           string   required  Tag used to retrieve the timeseries; currently available: iface, host, mac, subnet, asn, all_asn, country, os, vlan, host_pool, pod, container, ht, system, profile, redis, influxdb, am, snmp_interface, snmp_device, obs_point, sflowdev_port, flowdev, flowdev_port
--   host            string             Host IP@VLAN, REQUIRED in case of timeseries regarding Host, SNMP or Flow devices
--   asn             integer            ASN identifier, REQUIRED in case of timeseries regarding Autonomous Systems (query=asn). With query=all_asn: the traffic metric of this ASN, without it the one of the top AS by live traffic
--   pool            integer            Host Pool identifier, REQUIRED in case of timeseries regarding Host Pools
--   vlan            integer            VLAN identifier, REQUIRED in case of timeseries regarding VLANs
--   mac             string             MAC address, REQUIRED in case of timeseries regarding MACs
--   hash_table      string             Hash table name (e.g. FlowHash), with query=ht: only the timeseries of that hash table
--   am_host         string             Active monitoring measured host (instead of host)
--   subnet          string             Network in CIDR format
--   device          string             Timeseries tag: IP of the SNMP device or of the flow exporter
--   port            integer            An application port
--   site            string             Site name
--   blacklist_name  string             Name of the blacklist
--   epoch_begin     integer            A timestamp value to indicate start time
--   epoch_end       integer            A timestamp value to indicate end time
--   if_index        integer            SNMP port index
--   profile         string             Traffic Profile name
--   cli_ip          string             An IPv4 or IPv6 address or an Hostname
--   srv_ip          string             An IPv4 or IPv6 address or an Hostname
--   cli_port        string             Client port
--   srv_port        string             Server port
--   protocol        string             An nDPI application protocol ID or name
--   first_seen      integer            Only the services seen after this epoch
--
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

local rest_utils = require "rest_utils"
local timeseries_info = require "timeseries_info"
require "lua_utils_gui"

local rc = rest_utils.consts.success.ok
local ifid = tostring(_GET["ifid"] or interface.getId())
local query = _GET["query"] or ''
local host = _GET["host"] or _GET["am_host"]
local asn = _GET["asn"]
local pool = _GET["pool"]
local vlan = _GET["vlan"]
local mac = _GET["mac"]
local subnet = _GET["subnet"]
local device = _GET["device"]
local port = _GET["port"]
local site = _GET["site"]
local blacklist_name = _GET["blacklist_name"]
local epoch_begin = _GET["epoch_begin"]
local epoch_end = _GET["epoch_end"]
local if_index = _GET["if_index"]
local profile = _GET["profile"]
-- ht query: only the hash table of the page (hash_table_details.lua)
local hash_table = _GET["hash_table"]

-- flow 5-tuple tags (used by flow:hr_traffic schema)
local cli_ip     = _GET["cli_ip"]
local srv_ip     = _GET["srv_ip"]
local cli_port   = _GET["cli_port"]
local srv_port   = _GET["srv_port"]
local protocol   = _GET["protocol"]
local first_seen = _GET["first_seen"]

local res = {}

if ifid then
    interface.select(ifid)
end

if isEmptyString(query) then
    rest_utils.answer(rest_utils.consts.err.invalid_args)
    return
end

local tags = {
    ifid       = ifid,
    host       = host,
    asn        = asn,
    pool       = pool,
    vlan       = vlan,
    mac        = mac,
    subnet     = subnet,
    device     = device,
    port       = port,
    site       = site,
    blacklist_name = blacklist_name,
    if_index   = if_index,
    profile    = profile,
    hash_table = hash_table,
    epoch_begin = tonumber(epoch_begin),
    epoch_end  = tonumber(epoch_end),
    -- flow 5-tuple tags
    cli_ip     = cli_ip,
    srv_ip     = srv_ip,
    cli_port   = cli_port,
    srv_port   = srv_port,
    protocol   = protocol,
    first_seen = first_seen,
}

-- For flow_aggr: convert GET params to filters so that any flowfilter
-- reaches clickhouse_utils.formatWhere dinamically/generically
if query == "flow_aggr" then
    local skip = { ifid=true, query=true, epoch_begin=true, epoch_end=true }
    for key, val in pairs(_GET) do
        if not skip[key] and not isEmptyString(val) then
            tags[key] = val
        end
    end
end

if query == "iface" and isLightView() then
    -- lightview: list timeseries available on any interface
    local seen = {}

    for if_id, _ in pairs(interface.getIfNames()) do
        interface.select(tostring(if_id))
        tags.ifid = tostring(if_id)

        for _, info in ipairs(timeseries_info.getTimeseries(tags, query)) do
            local key = tostring(info.schema) .. "|" .. tostring(info.query) .. "|" .. tostring(info.id)

            if not seen[key] then
                seen[key] = true
                res[#res + 1] = info
            end
        end
    end

    interface.select(ifid)
else
    res = table.merge(res, timeseries_info.getTimeseries(tags, query))
end

rest_utils.answer(rc, res)
