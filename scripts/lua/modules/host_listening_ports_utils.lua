--
-- (C) 2026 - ntop.org
--
-- Listening ports of a host from every source that knows them, merged by protocol and port: each port lists its
-- sources and what each one adds (Host details > Listening Ports, rest/v2/get/host/listening_ports.lua).
--   ntopng        the traffic: the server ports the host answers on now, and the last 24 hours of historical flows
--                 (clients, clients from outside, flows, bytes; ClickHouse)
--   nprobe_agent  the nProbe agent on the host: process and package of each port
--   <source>      the external security sources (security_sources.lua, e.g. Wazuh): process and listening address of each
--                 port, from their last hourly copy, and the open vulnerabilities of the package serving it
--

local host_listening_ports_utils = {}

-- Sources of the ports of ntopng itself: name and description (i18n keys)
local NTOPNG_SOURCE = {
   id = "ntopng", label_i18n = "listening_ports_page.source.ntopng", tooltip_i18n = "listening_ports_page.source_tooltip.ntopng",
}
local AGENT_SOURCE = {
   id = "nprobe_agent", label_i18n = "listening_ports_page.source.nprobe_agent",
   tooltip_i18n = "listening_ports_page.source_tooltip.nprobe_agent",
}
-- Order of the badges: ntopng, the nProbe agent, then the external security sources
local SOURCE_ORDER = { ntopng = 1, nprobe_agent = 2 }
-- Description of the external security sources: %{source} their name, %{time} the time of their copy
local SECURITY_SOURCE_TOOLTIP = "listening_ports_page.source_tooltip.security_source"
-- Time range of the historical flows (s), and the most active ports read from them
local HISTORY_S = 86400
local MAX_HISTORICAL_PORTS = 500
-- IP protocol numbers of the historical flows
local L4_PROTOCOLS = { [6] = "tcp", [17] = "udp" }
-- Listening addresses: every address of the host (reachable from the network), or the loopback only
local ANY_ADDRESSES = { ["0.0.0.0"] = true, ["::"] = true }
local function is_loopback(address) return address:match("^127%.") ~= nil or address == "::1" end
-- Filters of the list (rest/v2/get/host/listening_ports_filters.lua): param -> label, pinned
local FILTERS = {
   { name = "port_source", label_i18n = "listening_ports_page.col.sources", pinned = true },
   { name = "traffic_seen", label_i18n = "listening_ports_page.filter.traffic", pinned = true },
   { name = "listen_scope", label_i18n = "listening_ports_page.col.address", pinned = true },
   { name = "application", label_i18n = "listening_ports_page.col.application" },
   { name = "process_name", label_i18n = "listening_ports_page.col.process" },
   { name = "vulnerable", label_i18n = "listening_ports_page.col.vulnerabilities" },
}
local SCOPE_LABELS = {
   all = "listening_ports_page.address_all", ["local"] = "listening_ports_page.address_local",
   specific = "listening_ports_page.address_specific",
}

-- The list and its filters are asked together: the ports of a host are computed once for both (and not again on
-- reloads), so that the page stays light when the host is under attack
local CACHE_TTL_S = 30

local TRAFFIC_LABELS = { ["1"] = "listening_ports_page.filter.with_flows", ["0"] = "listening_ports_page.filter.without_flows" }
local VULNERABLE_LABELS = { ["1"] = "listening_ports_page.filter.vulnerable", ["0"] = "listening_ports_page.filter.not_vulnerable" }

-- ##############################################

-- Every source that knows the port is listed once
local function add_source(row, source)
   if not row.has_source[source.id] then
      row.has_source[source.id] = true
      row.sources[#row.sources + 1] = source
   end
end

-- The row of a port, created on its first source
local function port_row(rows, l4proto, port)
   local key = l4proto .. ":" .. port
   local row = rows[key]
   if row == nil then
      row = { l4proto = l4proto, port = port, sources = {}, has_source = {}, ip_versions = {}, processes = {}, bind_addresses = {} }
      rows[key] = row
   end
   return row
end

-- ##############################################

-- ntopng, the ports the host answered on since it is in memory: "<l4proto>:<port>" -> application
local function add_live_ports(rows, h)
   local used = h.used_ports or {}
   for key, application in pairs(used.local_server_ports or {}) do
      local l4proto, port = key:match("^(%a+):(%d+)$")
      port = tonumber(port)
      if port and port > 0 then
         local row = port_row(rows, l4proto, port)
         row.application = application
         add_source(row, NTOPNG_SOURCE)
      end
   end
end

-- ##############################################

-- nProbe agent: { tcp4, tcp6, udp4, udp6 } -> port -> { process, package }
local function add_agent_ports(rows, h)
   for family, ports in pairs(h.listening_ports or {}) do
      local l4proto, ip_version = family:match("^(%a%a%a)(%d)$")
      for port, info in pairs(ports) do
         local row = port_row(rows, l4proto, tonumber(port))
         if (info.process or "") ~= "" then row.processes[info.process] = true end
         row.package = info.package
         row.ip_versions[ip_version] = true
         add_source(row, AGENT_SOURCE)
      end
   end
end

-- ##############################################

-- External security sources (Enterprise L): the services of their last copy
local function add_security_source_ports(rows, security_sources, ip)
   for _, source in ipairs(security_sources.getHostServices(ip)) do
      local port_source = { id = source.id, label_i18n = source.label_i18n, tooltip_i18n = SECURITY_SOURCE_TOOLTIP,
         synced_at = source.synced_at }
      for _, service in ipairs(source.services) do
         local row = port_row(rows, service.l4proto, service.port)
         for _, process in ipairs(service.processes) do row.processes[process] = true end
         for _, address in ipairs(service.bind_addresses) do row.bind_addresses[address] = true end
         for _, ip_version in ipairs(service.ip_versions) do row.ip_versions[ip_version] = true end
         add_source(row, port_source)
      end
   end
end

-- ##############################################

-- ntopng, last 24 hours: the ports where the host answered as server, with their clients
local function add_historical_ports(rows, ifid, ip, vlan)
   local server, client
   if isIPv4(ip) then
      server = string.format("IPV4_DST_ADDR = IPv4StringToNum('%s')", ip)
      client = "IPV4_SRC_ADDR"
   elseif isIPv6(ip) then
      server = string.format("IPV6_DST_ADDR = toIPv6('%s')", ip)
      client = "IPV6_SRC_ADDR"
   else
      return
   end

   -- CLIENT_LOCATION 0: a remote client; DST2SRC_PACKETS: the host answered; port 0: fragments, not a port
   local res = interface.execSQLQuery(string.format(
      "SELECT PROTOCOL AS l4, IP_DST_PORT AS port, uniqExact(%s) AS clients, uniqExactIf(%s, CLIENT_LOCATION = 0) AS remote_clients, " ..
      "count() AS flows, sum(TOTAL_BYTES) AS bytes, argMax(L7_PROTO, TOTAL_BYTES) AS l7_proto, " ..
      "toUnixTimestamp(max(LAST_SEEN)) AS last_seen FROM flows " ..
      "WHERE FIRST_SEEN >= toDateTime(%d) AND INTERFACE_ID = %d AND %s AND VLAN_ID = %d AND DST2SRC_PACKETS > 0 " ..
      "AND PROTOCOL IN (6, 17) AND IP_DST_PORT > 0 GROUP BY l4, port ORDER BY flows DESC LIMIT %d",
      client, client, os.time() - HISTORY_S, ifid, server, vlan, MAX_HISTORICAL_PORTS))

   -- execSQLQuery gives a bare row when there is only one
   if type(res) == "table" and res[1] == nil and next(res) ~= nil then res = { res } end

   for _, record in ipairs(res or {}) do
      local row = port_row(rows, L4_PROTOCOLS[tonumber(record.l4)], tonumber(record.port))
      row.clients = tonumber(record.clients) or 0
      row.remote_clients = tonumber(record.remote_clients) or 0
      row.flows = tonumber(record.flows) or 0
      row.bytes = tonumber(record.bytes) or 0
      row.last_seen = tonumber(record.last_seen) or 0
      row.application = row.application or interface.getnDPIProtoName(tonumber(record.l7_proto) or 0)
      add_source(row, NTOPNG_SOURCE)
   end
end

-- ##############################################

-- The vulnerable package serving each port (the most critical when more match), from the last copy of the sources:
-- row.vulnerability = { source, package, version, critical, high, total, match (agent, process or port: how the package
-- was found, see security_sources.matchVulnerablePackage), link = { page, params } }
local function add_vulnerabilities(list, security_sources, ip)
   local packages = security_sources.getHostVulnerablePackages(ip)
   if #packages == 0 then return end

   for _, row in ipairs(list) do
      local best, match = security_sources.matchVulnerablePackage(row, packages)
      if best then
         local params = {}
         for key, value in pairs(best.source.link.params) do params[key] = value end
         params.map_search = best.info.name
         row.vulnerability = {
            source = best.source.id, package = best.info.name, version = best.info.version, critical = best.info.critical,
            high = best.info.high, total = best.info.total, match = match,
            link = { page = best.source.link.page, params = params },
         }
      end
   end
end

-- ##############################################

--@brief The listening ports of an active host of the selected interface, by port
--@param h          the host (interface.getHostInfo)
--@param historical read the last 24 hours of historical flows (ClickHouse and the capability of the user)
--@return [{ l4proto, port, sources = [{ id, label_i18n, tooltip_i18n, synced_at }], application, processes = [...],
--           package, bind_addresses = [...], listen_scope (all, local, specific or nil when unknown),
--           ip_versions = ["4", "6"], clients, remote_clients, flows, bytes, last_seen (last 24 hours),
--           vulnerability (see add_vulnerabilities) }]
function host_listening_ports_utils.getPorts(ifid, h, historical)
   -- External security sources (Enterprise L) the user can see
   local security_sources
   if ntop.isEnterpriseL and ntop.isEnterpriseL() then
      local dirs = ntop.getDirs()
      package.path = dirs.installdir .. "/pro/scripts/lua/modules/?.lua;" .. package.path
      security_sources = require "security_sources"
      if not security_sources.hasEnabled() then security_sources = nil end
   end

   -- The same answer for the users that can see the same sources
   local cache_key = string.format("ntopng.cache.listening_ports.%d.%s@%d.%s.%s", ifid, h.ip, tonumber(h.vlan) or 0,
      tostring(historical), tostring(security_sources ~= nil))
   local cached = ntop.getCache(cache_key)
   if (cached or "") ~= "" then
      return ntop.jsonDecode(cached) or {}
   end

   local rows = {}

   add_live_ports(rows, h)
   add_agent_ports(rows, h)
   if security_sources then
      add_security_source_ports(rows, security_sources, h.ip)
   end
   if historical then
      add_historical_ports(rows, tonumber(ifid), h.ip, tonumber(h.vlan) or 0)
   end

   local list = {}
   for _, row in pairs(rows) do
      -- Sets of values of more sources -> sorted lists
      for _, field in ipairs({ "ip_versions", "processes", "bind_addresses" }) do
         local values = {}
         for value in pairs(row[field]) do values[#values + 1] = value end
         table.sort(values)
         row[field] = values
      end
      if #row.bind_addresses > 0 then
         row.listen_scope = "specific"
         local all_loopback = true
         for _, address in ipairs(row.bind_addresses) do
            if ANY_ADDRESSES[address] then row.listen_scope = "all" end
            if not is_loopback(address) then all_loopback = false end
         end
         if row.listen_scope ~= "all" and all_loopback then row.listen_scope = "local" end
      end
      table.sort(row.sources, function(a, b)
         local rank_a, rank_b = SOURCE_ORDER[a.id] or 3, SOURCE_ORDER[b.id] or 3
         if rank_a ~= rank_b then return rank_a < rank_b end
         return a.id < b.id
      end)
      row.has_source = nil
      list[#list + 1] = row
   end
   table.sort(list, function(a, b)
      if a.port ~= b.port then return a.port < b.port end
      return a.l4proto < b.l4proto
   end)

   if security_sources then
      add_vulnerabilities(list, security_sources, h.ip)
   end

   ntop.setCache(cache_key, require("dkjson").encode(list), CACHE_TTL_S)

   return list
end

-- ##############################################

-- The values of a port for each filter: filter name -> list of values
local function filter_values(row)
   local sources = {}
   for _, source in ipairs(row.sources) do sources[#sources + 1] = source.id end
   return {
      port_source = sources,
      traffic_seen = { (row.flows or 0) > 0 and "1" or "0" },
      listen_scope = { row.listen_scope },
      application = { row.application },
      process_name = row.processes,
      vulnerable = { row.vulnerability and "1" or "0" },
   }
end

--@brief The ports matching the filters ({ name -> value }, an empty value matches every port)
function host_listening_ports_utils.filterPorts(ports, filters)
   local matching = {}
   for _, row in ipairs(ports) do
      local values = filter_values(row)
      local match = true
      for _, filter in ipairs(FILTERS) do
         local wanted = filters[filter.name]
         if (wanted or "") ~= "" then
            local found = false
            for _, value in ipairs(values[filter.name]) do
               if tostring(value) == wanted then found = true end
            end
            match = match and found
         end
      end
      if match then matching[#matching + 1] = row end
   end
   return matching
end

-- ##############################################

--@brief The filters of the list (table-with-config filters_url format), with the values of the ports and their count
function host_listening_ports_utils.getFilters(ports)
   local counts, labels = {}, {}
   for _, filter in ipairs(FILTERS) do counts[filter.name] = {} end

   for _, row in ipairs(ports) do
      for name, values in pairs(filter_values(row)) do
         for _, value in ipairs(values) do
            value = tostring(value)
            counts[name][value] = (counts[name][value] or 0) + 1
         end
      end
      for _, source in ipairs(row.sources) do labels[source.id] = i18n(source.label_i18n) end
   end

   local filters = {}
   for _, filter in ipairs(FILTERS) do
      local options = { { key = filter.name, value = "", label = i18n("all") } }
      local values = {}
      for value in pairs(counts[filter.name]) do values[#values + 1] = value end
      table.sort(values)
      for _, value in ipairs(values) do
         local label = value
         if filter.name == "port_source" then label = labels[value]
         elseif filter.name == "listen_scope" then label = i18n(SCOPE_LABELS[value])
         elseif filter.name == "traffic_seen" then label = i18n(TRAFFIC_LABELS[value])
         elseif filter.name == "vulnerable" then label = i18n(VULNERABLE_LABELS[value]) end
         options[#options + 1] = { key = filter.name, value = value, label = label, count = counts[filter.name][value] }
      end
      filters[#filters + 1] = { name = filter.name, label = i18n(filter.label_i18n), pinned = filter.pinned, value = options }
   end
   return filters
end

-- ##############################################

return host_listening_ports_utils
