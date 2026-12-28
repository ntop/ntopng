--
-- (C) 2013-26 - ntop.org
--
-- Get the active flows
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/flow/active_list.lua?ifid=0"
--
-- Params (GET query):
--   ifid              integer  required  Interface id
--   start             integer            Index of the first flow (paging)
--   length            integer            Number of flows to return (paging), at most 1000
--   sort              string             Column to sort by: protocol, score, first_seen, last_seen, duration, throughput, bytes, qoe, cli_asn, srv_asn, transit_asn, cli_asn_asnmode_disabled, srv_asn_asnmode_disabled, flow_exporter, in_index, out_index. Any other value sorts by throughput
--   order             string             asc or desc
--   map_search        string             Text to search in the flows
--   application       string             Application (nDPI id, or <master>.<app>)
--   l4proto           integer            Layer 4 protocol number (e.g. 6 TCP, 17 UDP)
--   flowhosts_type    string             local_only, remote_only, local_origin_remote_target, remote_origin_local_target, ip_version_4, ip_version_6
--   status            string             normal, alerted, connecting, closed, error, or an alert type id
--   traffic_type      string             unicast, broadcast_multicast, one_way_unicast, one_way_broadcast_multicast
--   host              string             Flows of this host (IP[@vlan])
--   client            string             Flows with this client
--   server            string             Flows with this server
--   port              integer            Flows with this port
--   vlan              integer            VLAN id
--   network           integer            Local network id
--   host_pool_id      integer            Host pool id
--   site_id           integer            Site id
--   dst_asn           integer            Destination AS number
--   peer_asn          integer            Peer AS number of either the client or the server
--   qoe               string             Quality of Experience class, 0 (worst) to 5 (best)
--   deviceIP          string             Flow exporter IP
--   inIfIdx           integer            Exporter input interface index
--   outIfIdx          integer            Exporter output interface index
--   interface_filter  integer            Sub-interface (view interfaces)
--   flow_risk         integer            nDPI flow risk id
--   category          string             An nDPI protocol category name
--   version           string             IP version: 4 or 6
--
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"
-- getFlowsFilter() only: not the whole flow_utils (~15 more modules)
require "live_flows_filter"
local http_utils = require "http_utils"
local rest_utils = require "rest_utils"
local alert_consts = require "alert_consts"
local alert_entities = require "alert_entities"
local format_utils = require "format_utils"
local l4_protocol_list = require "l4_protocol_list"
local as_utils = require "as_utils"
local icmp_utils = require("icmp_utils")
local auth = require "auth"

if ntop.isPro and ntop.isPro() then
   package.path = dirs.installdir .. "/scripts/lua/pro/modules/?.lua;" .. package.path
end

-- SNMP interface roles are an Enterprise M feature, and are reported only to
-- users having the SNMP capability (same check done by the exporter interfaces page)
local snmp_utils = nil
local roles_available = (ntop.isEnterpriseM and ntop.isEnterpriseM()) and
                        auth.has_capability(auth.capabilities.snmp)

if roles_available then
   snmp_utils = require "snmp_utils"
end

-- Returns the raw role (e.g. "transit") of an exporter SNMP interface,
-- or nil when the role is unset/not worth reporting
local function get_exporter_interface_role(device_ip, port_idx)
   if (not roles_available) or (device_ip == nil) or (port_idx == nil) then
      return nil
   end

   if tonumber(device_ip) then
      device_ip = ntop.inet_ntoa(device_ip)
   end

   return snmp_utils.get_snmp_interface_raw_role(device_ip, port_idx)
end

-- Trick to handle the application and the categories togheter
local application = _GET["application"]
local ip_version_or_host = _GET["flowhosts_type"]
local flow_alerts = _GET["status"] or ""
local search = _GET["map_search"] or ""
local ifid = _GET["ifid"] or interface.getId()
local current_ifid = interface.getId()

interface.select(ifid)

if not isEmptyString(application) then
   if string.starts(application, "cat_") then
      local category = split(application, "cat_")
      _GET["category"] = category[2]
      _GET["application"] = nil
   end
end

if not isEmptyString(ip_version_or_host) then
   if string.starts(ip_version_or_host, "ip_version_") then
      local version = split(ip_version_or_host, "ip_version_")
      _GET["version"] = version[2]
      _GET["flowhosts_type"] = nil
   else
      local host = hostkey2hostinfo(ip_version_or_host)
      if isIPv4(host.host) or isIPv6(host.host) then
         _GET["host"] = ip_version_or_host
         _GET["flowhosts_type"] = nil
      end
   end
end

if not isEmptyString(flow_alerts) then
   local tmp_string = string.split(flow_alerts, "_")
   if (table.len(tmp_string) == 2 and tmp_string[1] == "risk") then
      _GET["flow_risk"] = tmp_string[2]
      _GET["status"] = nil
   elseif (table.len(tmp_string) == 2 and tmp_string[1] == "alert") then
      -- risk badge click sends status=alert_<alert_type_id> but a numeric id is needed
      _GET["status"] = tmp_string[2]
   end
end

local throughput_type = getThroughputType()
local flows_filter = getFlowsFilter()
flows_filter = as_utils.formatFilters(flows_filter, true)

-- column names defined in include/ntop_typedefs.h:682 enum sortField
-- Only the columns sortable in the Live Flows table (httpdocs/tables_config/flows_list.json):
-- any other value sorts by the default column (throughput, see Paginator)
local mapping_column_lua_c = {
   protocol = "column_protocol",
   score = "column_score",
   first_seen = "column_first_seen",
   last_seen = "column_last_seen",
   throughput = "column_thpt",
   bytes = "column_bytes",
   flow_exporter = "column_device_ip",
   in_index = "column_in_index",
   out_index = "column_out_index",
   qoe = "column_qoe",
   cli_asn = "column_cli_asn",
   srv_asn = "column_srv_asn",
   cli_asn_asnmode_disabled = "column_cli_asn",
   srv_asn_asnmode_disabled = "column_srv_asn",
   peer_asn = "column_peer_asn",
   duration = "column_duration"
}

if _GET["start"] and _GET["length"] then
   -- Same limit applied to perPage by getFlowsFilter()
   local length = getFlowsPageSize(_GET["length"])

   flows_filter.perPage = length
   flows_filter.maxHits = length
   flows_filter.toSkip = tonumber(_GET["start"])
end

if not isEmptyString(_GET["sort"]) then
   flows_filter.sortColumn = mapping_column_lua_c[_GET["sort"]]
   local order = _GET["order"]
   local asc = (order == "asc")
 
   -- first_seen and last_seen are displayed in the UI as a delta from now
   -- so the user expects ascending to mean "most recent first".
   -- Since the underlying sort is by raw Unix timestamp, ascending
   -- and descending are visually swapped for these two columns
   local invert = (_GET["sort"] == "first_seen" or _GET["sort"] == "last_seen")
   if invert then
      flows_filter.a2zSortOrder = not asc
   else
      flows_filter.a2zSortOrder = asc
   end
end

-- A cheat for retrocompatibility
if not isEmptyString(flows_filter.statusFilter) then
   local alert_severity_groups = require "alert_severity_groups"
   for alert_severity, value in pairs(alert_severity_groups) do
      if (alert_severity == flows_filter.statusFilter) then
         flows_filter.statusSeverityFilter = value.severity_group_id
         flows_filter.statusFilter = nil
         break
      end
   end
end

local rsp = {}
local flows_stats = interface.getFlowsInfo(flows_filter["hostFilter"], flows_filter, flows_filter["talkingWith"], flows_filter["client"],
   flows_filter["server"], flows_filter["flow_info"], search)

if not flows_stats then
   rest_utils.extended_answer(rest_utils.consts.success.ok, {}, {
      ["recordsTotal"] = 0
   })
   return
end

-- The hosts with an agent of an external security source (e.g. Wazuh), copied every 5 minutes: one read per request
local security_agents = {}
if ntop.isEnterpriseL() then
   package.path = dirs.installdir .. "/pro/scripts/lua/modules/?.lua;" .. package.path
   security_agents = require("security_sources").getAgentsByIp()
end

for _, value in ipairs(flows_stats.flows) do
   local record = {}

   local key = value["ntopng.key"]
   local cli_ip = value["cli.ip"]
   local srv_ip = value["srv.ip"]

   local info_cli = interface.getHostMinInfo(cli_ip, value["cli.vlan"])
   local info_srv = interface.getHostMinInfo(srv_ip, value["srv.vlan"])

   if not info_cli then
      info_cli = {
         host = cli_ip,
         vlan = value["cli.vlan"],
         localhost = value["cli.localhost"],
         systemhost = value["cli.systemhost"]
      }
   end

   if not info_srv then
      info_srv = {
         host = srv_ip,
         vlan = value["srv.vlan"],
         localhost = value["srv.localhost"],
         systemhost = value["srv.systemhost"]
      }
   end

   -- ASN data extraction
   local cli_asn = value['src_as']
   local srv_asn = value['dst_as']

   local cli_asn_data = {
      asn = cli_asn,
      name = format_utils.formatASN(cli_asn, true, false)
   }

   local srv_asn_data = {
      asn = srv_asn,
      name = format_utils.formatASN(srv_asn, true, false)
   }

   -- The flow only reports the peer ASNs that differ from the client/server ASN
   local peer_asn_data = {}
   if value.src_peer_as then
      peer_asn_data.cli = {
         asn = value.src_peer_as,
         name = format_utils.formatASN(value.src_peer_as, true, false)
      }
   end
   if value.dst_peer_as then
      peer_asn_data.srv = {
         asn = value.dst_peer_as,
         name = format_utils.formatASN(value.dst_peer_as, true, false)
      }
   end

   -- Formatting client column
   local client = {
      ip = cli_ip,
      vlan = value["cli.vlan"],
      name = hostinfo2label(info_cli, true),
      port = value["cli.port"],
      process = {},
      container = {}
   }
   client = format_utils.formatMainAddressCategoryNoHTML(info_cli, client)
   client.allowed_host = value["cli.allowed_host"] and not interface.isViewed()
   client.security_agent = security_agents[cli_ip]
   if client.allowed_host then
      if value["cli.port"] > 0 or value["proto.l4"] == "TCP" or value["proto.l4"] == "UDP" then
         client.service_port = ntop.getservbyport(value["cli.port"], string.lower(value["proto.l4"]))
      end
   end

   if (value["cli.serialize_by_mac"] and (value["cli.mac"] ~= nil)) then
      client.mac = value["cli.mac"]
   end
   if value["client_process"] and not isEmptyString(value["client_process"]["name"]) then
      local name = value["client_process"]["name"]
      client.process.name = name
      client.process.pid = value["client_process"]["pid"]
      client.process.pid_name = value["client_process"]["name"]:gsub("'", '')
      local tmp = split(client.process.pid_name, "/")
      client.process.process_name = tmp[#tmp]
   end
   if value["client_container"] then
      client.container.id = value["client_container"]["id"]
      client.container.name = format_utils.formatContainer(value["client_container"])
   end

   -- Formatting server column
   local server = {
      ip = srv_ip,
      vlan = value["srv.vlan"],
      name = hostinfo2label(info_srv, true),
      port = value["srv.port"],
      process = {},
      container = {}
   }
   server = format_utils.formatMainAddressCategoryNoHTML(info_srv, server)
   server.allowed_host = value["srv.allowed_host"] and not interface.isViewed()
   server.security_agent = security_agents[srv_ip]
   if server.allowed_host then
      if value["cli.port"] > 0 or value["proto.l4"] == "TCP" or value["proto.l4"] == "UDP" then
         server.service_port = ntop.getservbyport(value["srv.port"], string.lower(value["proto.l4"]))
      end
   end

   if value["server_process"] and not isEmptyString(value["server_process"]["name"]) then
      local name = value["server_process"]["name"]
      server.process.name = name
      server.process.pid = value["server_process"]["pid"]
      server.process.pid_name = value["server_process"]["name"]:gsub("'", '')
      local tmp = split(server.process.pid_name, "/")
      server.process.process_name = tmp[#tmp]
   end
   if value["server_container"] then
      server.container.id = value["server_container"]["id"]
      server.container.name = format_utils.formatContainer(value["server_container"])
      server.container.pod = value["server_container"]["k8s.pod"]
   end

   -- snmp interface index
   if (value["in_index"] ~= nil and value["out_index"] ~= nil) then
      local probe_source_id = 0
      local in_port_name = ""
      local out_port_name = ""
      local device_ip = value["device_ip"]

      if ntop.isPro and ntop.isPro() then
         local snmp_cached_dev = require "snmp_cached_dev"
         local exporters_utils = require "exporters_utils"
         local cached_dev = snmp_cached_dev:get_interfaces(device_ip)
         in_port_name = format_portidx_name(device_ip, value["in_index"], true)
         out_port_name = format_portidx_name(device_ip, value["out_index"], true)
         -- The probe collecting the exporter
         probe_source_id = exporters_utils.getProbeID(device_ip) or 0
      end

      record.flow_exporter = {
         device = {
            ip = device_ip,
            name = device_ip,
            label = getExporterName(device_ip, false, false, false),
            probe_source_id = probe_source_id
         },
         in_port = {
            index = value["in_index"],
            -- last param is short version
            name = in_port_name,
            role = get_exporter_interface_role(device_ip, value["in_index"])
         },
         out_port = {
            index = value["out_index"],
            -- last param is short version
            name = out_port_name,
            role = get_exporter_interface_role(device_ip, value["out_index"])
         }
      }

   end

   -- View interfaces: the interface (of the view) where ntopng saw the flow. Not the exporter:
   -- that is the router/switch that exported it (flow_exporter.device)
   if interface.isView() and value["iface_index"] then
      record.seen_on_interface = {
         name = getInterfaceName(value["iface_index"], true),
         id = value["iface_index"]
      }
   end

   if value["predominant_alert"] then
      record["predominant_alert"] = {
         severity_id = map_score_to_severity(value["predominant_alert_score"]),
         name = alert_consts.alertTypeLabel(value["predominant_alert"], true)
      }
   end

   local proto_id = 0
   local proto_name = ""

   -- l4_protocol_list.l4_keys entry is like:  { "IP",        "ip",          0 }
   for _, proto in pairs(l4_protocol_list.l4_keys) do
      if proto[1] == value["proto.l4"] or proto[2] == value["proto.l4"] or proto[3] == tonumber(value["proto.l4"]) then
         proto_id = (proto[3])
         proto_name = (proto[1])
         break
      end
   end

   record["l4_proto"] = {
      id = proto_id,
      name = proto_name
   }
   record["first_seen"] = value["seen.first"]
   record["last_seen"] = value["seen.last"]
   record["key"] = string.format("%u", value["ntopng.key"])
   record["hash_id"] = string.format("%u", value["hash_entry_id"])
   record["verdict"] = value["verdict.pass"]
   record["duration"] = value["duration"]
   if (((record.l4_proto.id == 58) or (record.l4_proto.id == 1)) -- ICMP or ICMPv6
   and (value["info"] ~= "")) then
      local tc = split(value["info"], ",")
      record["info"] = icmp_utils.get_icmp_label(tc[1], tc[2],
         icmp_utils.icmp_version_from_l4(record.l4_proto.id))
   elseif(record.l4_proto.id == 2) then
      record["info"] = igmpType2String(tonumber(value["info"]))
   else
      record["info"] = value["info"]
   end

   record["periodic_flow"] = value.periodic_flow
   record["flow_swapped"] = value.flow_swapped
   record["client"] = client
   record["server"] = server
   record["cli_asn"] = cli_asn_data
   record["srv_asn"] = srv_asn_data
   record["peer_asn"] = peer_asn_data
   
   record["ifid"] = ifid

   if value.score then
      record["score"] = value.score.flow_score
   end
   
   record["bytes"] = {
      total = value["bytes"],
      cli_bytes = value["cli2srv.bytes"],
      srv_bytes = value["srv2cli.bytes"]
   }

   record["throughput"] = {
      type = throughput_type,
      pps = value["throughput_pps"],
      bps = (8 * value["throughput_bps"] or 0), -- This is in BYTES per seconds, see Flow.cpp:7005!
      trend = value["throughput_trend_" .. throughput_type]
   }
   
   record["application"] = {
      confidence_id = value["confidence"],
      confidence = get_confidence(value["confidence"]),
      name = value["proto.ndpi"],
      master_id = value["proto.master_ndpi_id"],
      app_id = value["proto.ndpi_id"],
      breed = value["proto.ndpi_breed"],
      encrypted = value["proto.is_encrypted"]
   }

   if (not isEmptyString(value["protos.http.last_method"])) then
      record["application"]["http_method"] = value["protos.http.last_method"]
      record["application"]["return_code"] = value["protos.http.last_return_code"]
      record["application"]["rsp_status_code"] = http_utils.getResponseStatusCode(value["protos.http.last_return_code"])
   end

   if ((value.qoe ~= nil) and (value.qoe.score ~= nil)) then
      record["qoe"] = value.qoe.score.overall
   end

   if not isEmptyString(value["searched_field"]) then
      record["searched_field"] = value["searched_field"]
   end

   -- add alerts to show in alerts column
   if value["alerts_map"] then
      record["alerts"] = {}

      for alert_id, _ in pairs(value["alerts_map"] or {}) do
         local alert_score = value.score and value.score.alert_score and value.score.alert_score[tostring(alert_id)] or 0
         local severity = alert_consts.alertSeverityById(map_score_to_severity(alert_score))
         local alert_label = alert_consts.alertTypeLabel(alert_id, true, alert_entities.flow.entity_id)

         record["alerts"][#record["alerts"] + 1] = {
            alert_id = alert_id,
            alert_label = alert_label,
            is_predominant = alert_id == value["predominant_alert"],
            score = alert_score,
            badge = severity and severity.label,
            severity = i18n(severity.i18n_title)
         }

      end
   end

   rsp[#rsp + 1] = record
end

if tostring(current_ifid) ~= tostring(ifid) then
   interface.select(current_ifid)
end

rest_utils.extended_answer(rest_utils.consts.success.ok, rsp, {
   ["recordsTotal"] = flows_stats["numFlows"]
})
