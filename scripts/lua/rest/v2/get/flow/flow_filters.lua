--
-- (C) 2013-26 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
--
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/flow/flow_filters.lua?host=192.168.1.10&talking_with=<talking_with>&client=<client>"
--
-- Params (GET query):
--   host            string  an IPv4 (optional @vlan), IPv6 (optional @vlan), or MAC address or Domain
--   talking_with    string  A filter for hosts in each of the two directions
--   client          string  Only the flows of this client host
--   server          string  Only the flows of this server host
--   flow_info       string  Flow info filter (e.g. a DNS query or a TLS server name)
--   flowhosts_type  string  A filter for local/remote hosts in each of the two directions
--   asn             list    An ASN number
--   port            number  An application port
--   deviceIP        string  The switch/router probe ip address (%EXPORTER_IPV4/6_ADDRESS)
--   ifIdx           number  A generic switch/router port id
--
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path

require("label_utils")
require("http_lint")
require("lua_utils_get")
-- lua_utils, not flow_utils: none of its functions is used here (~15 modules less)
require("lua_utils")
require("check_redis_prefs")

local tcp_flow_state_utils = require("tcp_flow_state_utils")
local format_utils = require("format_utils")
local as_utils = require("as_utils")
local alert_consts = require("alert_consts")
local alert_entities = require("alert_entities")
local rest_utils = require("rest_utils")
local dscp_consts = require("dscp_consts")
local site_utils = require("site_utils")

local ifstats = interface.getStats()
local host = _GET["host"]
local talking_with = _GET["talking_with"]
local client = _GET["client"]
local server = _GET["server"]
local flow_info = _GET["flow_info"]
local flowstats = interface.getActiveFlowsStats(host, nil, false, talking_with, client, server, flow_info)
local selected_ip = _GET["flowhosts_type"]
local asn = _GET["asn"]
local rsp = {}

if interface.isView() then
	local interfaces_filter = { {
		key = "interface_filter",
		value = "",
		label = i18n("all"),
	} }

	local interfaces = interface.getIfNames()
	if table.len(interfaces) > 1 then
		for id, _ in pairsByValues(interfaces, asc) do
			if tonumber(id) ~= interface.getId() then
				interfaces_filter[#interfaces_filter + 1] = {
					key = "interface_filter",
					value = id,
					label = getInterfaceName(id),
				}
			end
		end
	end

	rsp[#rsp + 1] = {
		action = "interface_filter",
		label = i18n("if_stats_config.target_exporter_device_ifid"),
		name = "interface_filter",
		value = interfaces_filter,
	}
end

if not host then
	local hosts_type_filters = { {
		key = "flowhosts_type",
		value = "",
		label = i18n("all"),
	} }

	local host = hostkey2hostinfo(selected_ip)
	if (not isEmptyString(host)) and (not isEmptyString(host.host)) and (isIPv4(host.host) or isIPv6(host.host)) then
		local newFilter = {
			key = "flowhosts_type",
			value = selected_ip,
			label = selected_ip,
		}

		hosts_type_filters[#hosts_type_filters + 1] = newFilter
	end

	local hosts_type_filters2 = {
		{
			key = "flowhosts_type",
			value = "ip_version_4",
			label = i18n("flows_page.ipv4_only"),
			group = i18n("flows_page.ip_version"),
		},
		{
			key = "flowhosts_type",
			value = "ip_version_6",
			label = i18n("flows_page.ipv6_only"),
			group = i18n("flows_page.ip_version"),
		},
		{
			key = "flowhosts_type",
			value = "local_only",
			label = i18n("flows_page.local_only"),
			group = i18n("db_search.traffic_direction"),
		},
		{
			key = "flowhosts_type",
			value = "remote_only",
			label = i18n("flows_page.remote_only"),
			group = i18n("db_search.traffic_direction"),
		},
		{
			key = "flowhosts_type",
			value = "local_origin_remote_target",
			label = i18n("flows_page.local_cli_remote_srv"),
			group = i18n("db_search.traffic_direction"),
		},
		{
			key = "flowhosts_type",
			value = "remote_origin_local_target",
			label = i18n("flows_page.local_srv_remote_cli"),
			group = i18n("db_search.traffic_direction"),
		},
	}

	hosts_type_filters = table.merge(hosts_type_filters, hosts_type_filters2)

	rsp[#rsp + 1] = {
		action = "flowhosts_type",
		label = i18n("db_explorer.host_data"),
		name = "flowhosts_type",
		value = hosts_type_filters,
	}
end

local protocol_filters = { {
	key = "l4proto",
	value = "",
	label = i18n("all"),
} }

if flowstats["l4_protocols"] then
	local tmp_list = {}
	for key, value in pairs(flowstats["l4_protocols"], asc) do
		local num_proto = tonumber(key)
		local proto_name = l4_proto_to_string(key)

		tmp_list[proto_name] = {
			key = "l4proto",
			value = num_proto,
			label = proto_name,
		}
	end

	for _, value in pairsByKeys(tmp_list, asc) do
		protocol_filters[#protocol_filters + 1] = value
	end
end

rsp[#rsp + 1] = {
	action = "l4proto",
	label = i18n("protocol"),
	name = "l4proto",
	value = protocol_filters,
}

local application_filters = { {
	key = "application",
	value = "",
	label = i18n("all"),
} }

local ndpicatstats = flowstats["ndpi_categories"]
local tmp_list = {}
local max_asn_len = 32

-- Names of the selected ASNs (keyed by string): the ones known by the flows, the others (e.g. the peer
-- ASNs, never a flow endpoint, and the ASNs without active flows) read all together. The AS filters list
-- only the selected ASN: the others are searched and paged by rest/v2/get/flow/asn_filter_options.lua
local asn_names = flowstats.asn_names or {}
local missing_asns = {}

for _, key in ipairs({ "asn", "src_asn", "dst_asn", "peer_asn" }) do
	local as_num = math.tointeger(tonumber(_GET[key]))
	if as_num and (as_num > 0) and isEmptyString(asn_names[tostring(as_num)]) then
		missing_asns[#missing_asns + 1] = as_num
	end
end

for as_num, name in pairs(as_utils.getASNames(missing_asns)) do
	asn_names[as_num] = name
end

-- "ASN (name)", the ASN alone without a name
local function formatASN(asn)
	local name = asn_names[tostring(asn)]
	if isEmptyString(name) then
		return tostring(asn)
	end

	return (string.format("%d (%s)", asn, shortenString(name, max_asn_len)))
end

for key, value in pairs(ndpicatstats) do
	local name = getCategoryLabel(key, value.category)
	tmp_list[name] = {
		key = "application",
		value = "cat_" .. value.category,
		label = name,
		group = i18n("category"),
	}
end

for _, value in pairsByKeys(tmp_list, asc) do
	application_filters[#application_filters + 1] = value
end

for key, value in pairsByKeys(flowstats["ndpi"], asc) do
	application_filters[#application_filters + 1] = {
		key = "application",
		value = interface.getnDPIProtoId(key),
		label = key,
		group = i18n("protocol"),
	}
end

rsp[#rsp + 1] = {
	action = "application",
	label = i18n("application"),
	name = "application",
	value = application_filters,
	pinned = true, -- one of the most used: always inline in the table toolbar (table-filters.vue)
}

if not isEmptyString(host) then
	local talking_with = { {
		key = "talking_with",
		value = "",
		label = i18n("all"),
	} }
	tmp_list = {}
	for talk_to_host, num_flows in pairs(flowstats["talking_with"] or {}) do
		if talk_to_host ~= host then
			local hinfo = hostkey2hostinfo(talk_to_host)
			local name = hostinfo2label(hinfo)
			tmp_list[name] = {
				key = "talking_with",
				value = talk_to_host,
				label = name,
			}
		end
	end

	for _, value in pairsByKeys(tmp_list, asc) do
		talking_with[#talking_with + 1] = value
	end

	rsp[#rsp + 1] = {
		action = "talking_with",
		label = i18n("flows_page.talking_with"),
		name = "talking_with",
		value = talking_with,
	}
end

if not isEmptyString(_GET["port"]) then
	local port_filters = { {
		key = "port",
		value = "",
		label = i18n("all"),
	} }
	port_filters[#port_filters + 1] = {
		key = "port",
		value = _GET["port"],
		label = _GET["port"],
	}

	rsp[#rsp + 1] = {
		action = "port",
		label = i18n("port"),
		name = "port",
		value = port_filters,
	}
end
local status_filters = {
	{
		key = "status",
		value = "",
		label = i18n("all"),
	},
	{
		key = "status",
		value = "normal",
		label = i18n("flows_page.normal"),
	},
	{
		key = "status",
		value = "alerted",
		label = i18n("flows_page.all_alerted"),
	},
}

if table.len(flowstats["transit_asn"]) > 0 then
	status_filters[#status_filters + 1] = {
		key = "status",
		value = "direct",
		label = i18n("direct"),
		group = i18n("peer_as"),
	}

	status_filters[#status_filters + 1] = {
		key = "status",
		value = "transit",
		label = i18n("transit"),
		group = i18n("peer_as"),
	}
end

for _, entry in pairs({ "connecting", "closed", "established", "reset" }) do
	status_filters[#status_filters + 1] = {
		key = "status",
		value = entry,
		label = tcp_flow_state_utils.state2i18n(entry),
		group = i18n("tcp_flow_state"),
	}
end

rsp[#rsp + 1] = {
	action = "status",
	label = i18n("status"),
	name = "status",
	value = status_filters,
}

-- Flow alerts filters (severity + alert type breakdown)
local alerts_filters = { {
	key = "status",
	value = "",
	label = i18n("all"),
} }

local severity_stats = flowstats["alert_levels"]
for s, severity_details in pairsByField(alert_consts.severity_groups, "severity_group_id", asc) do
	if severity_stats[s] and severity_stats[s] > 0 then
		alerts_filters[#alerts_filters + 1] = {
			group = i18n("severity"),
			key = "status",
			value = s,
			label = (i18n(severity_details.i18n_title) or s)
				.. " ("
				.. format_utils.formatValue(severity_stats[s])
				.. ")",
			count = severity_stats[s],
		}
	end
end

tmp_list = {}
-- nDPI risks already listed through their flow alert, not to show them twice
local alerted_risks = {}
for status_key, status in pairs(flowstats["status"]) do
	if status.count > 0 then
		alerted_risks[ntop.getFlowAlertRisk(tonumber(status_key))] = true

		-- Flow alerts: passing the entity loads only the flow alert definitions
		local name = alert_consts.alertTypeLabel(status_key, true --[[ no html --]], alert_entities.flow.entity_id)
		tmp_list[name] = {
			group = i18n("flow_details.alerted_flows"),
			key = "status",
			value = status_key,
			label = name .. " (" .. format_utils.formatValue(status.count) .. ")",
			count = status.count,
		}
	end
end
for risk_key, status in pairs(flowstats["risk"]) do
	if status.count > 0 and not alerted_risks[tonumber(risk_key)] then
		tmp_list[status.name] = {
			group = i18n("flow_details.alerted_flows"),
			key = "status",
			value = string.format("risk_%s", risk_key),
			label = status.name .. " (" .. format_utils.formatValue(status.count) .. ")",
			count = status.count,
		}
	end
end

for _, value in pairsByKeys(tmp_list, asc) do
	alerts_filters[#alerts_filters + 1] = value
end

if #alerts_filters > 1 then
	rsp[#rsp + 1] = {
		action = "status",
		label = i18n("flow_alerts_filter"),
		name = "status",
		value = alerts_filters,
	}
end

-- QOE filters
-- If ASN Mode is enabled remove QOE from filter as it is not present in the live flows table
local isASNModeEnabled = isASNModeEnabled()

if ntop.isEnterpriseL and ntop.isEnterpriseL() and not isASNModeEnabled then
	local qoe_filters = { {
		key = "qoe",
		value = "",
		label = i18n("all"),
	} }

	if flowstats["qoe"] then
		for key, value in pairsByField(flowstats["qoe"], "id", rev) do
			qoe_filters[#qoe_filters + 1] = {
				key = "qoe",
				value = value.id,
				label = i18n("flow_details.qoe_" .. key .. "_label"),
			}
		end
	end

	rsp[#rsp + 1] = {
		action = "qoe",
		label = i18n("qoe"),
		name = "qoe",
		value = qoe_filters,
	}
end

local tcp_state_filters = { {
	key = "tcp_flow_state",
	value = "",
	label = i18n("all"),
} }

local traffic_filters = {
	{
		key = "traffic_type",
		value = "",
		label = i18n("all"),
	},
	{
		key = "traffic_type",
		value = "unicast",
		label = i18n("flows_page.non_multicast"),
	},
	{
		key = "traffic_type",
		value = "broadcast_multicast",
		label = i18n("flows_page.multicast"),
	},
	{
		key = "traffic_type",
		value = "one_way_unicast",
		label = i18n("flows_page.one_way_non_multicast"),
	},
	{
		key = "traffic_type",
		value = "one_way_broadcast_multicast",
		label = i18n("flows_page.one_way_multicast"),
	},
	{
		key = "traffic_type",
		value = "bidirectional_unicast",
		label = i18n("flows_page.bidirectional_non_multicast"),
	},
	{
		key = "traffic_type",
		value = "bidirectional_broadcast_multicast",
		label = i18n("flows_page.bidirectional_multicast"),
	},
}

rsp[#rsp + 1] = {
	action = "traffic_type",
	label = i18n("traffic_type"),
	name = "traffic_type",
	value = traffic_filters,
}

local vlans = interface.getVLANsList()
if vlans then
	local vlan_filters = { {
		key = "vlan",
		value = "",
		label = i18n("all"),
	} }
	for _, vlan in pairs(vlans.VLANs) do
		local vlan_name = tostring(getFullVlanName(vlan["vlan_id"]))
		if isEmptyString(vlan_name) then
			vlan_name = i18n("no_vlan")
		end
		vlan_filters[#vlan_filters + 1] = {
			key = "vlan",
			value = vlan["vlan_id"],
			label = vlan_name,
		}
	end

	rsp[#rsp + 1] = {
		action = "vlan",
		label = i18n("flows_page.vlan"),
		name = "vlan",
		value = vlan_filters,
	}
end

-- Host pools
local host_pools = require("host_pools")
local host_pools_instance = host_pools:create()
local pools = host_pools_instance:get_all_pools()
if table.len(pools) > 1 then
	tmp_list = {}
	local pool_filters = { {
		key = "host_pool_id",
		value = "",
		label = i18n("all"),
	} }
	for _, pool in pairs(pools) do
		tmp_list[pool.name] = {
			key = "host_pool_id",
			value = pool.pool_id,
			label = pool.name,
		}
	end

	for _, value in pairsByKeys(tmp_list, asc) do
		pool_filters[#pool_filters + 1] = value
	end

	rsp[#rsp + 1] = {
		action = "host_pool_id",
		label = i18n("if_stats_config.add_rules_type_host_pool"),
		name = "host_pool_id",
		value = pool_filters,
	}
end

local networks_stats = interface.getNetworksStats()
if table.len(networks_stats) > 1 then
	local networks_filter = { {
		key = "network",
		value = "",
		label = i18n("all"),
	} }

	tmp_list = {}
	for n, local_network in pairs(networks_stats) do
		local name = getFullLocalNetworkName(local_network["network_key"])
		tmp_list[name] = {
			key = "network",
			value = local_network["network_id"],
			label = name,
		}
	end

	for _, value in pairsByKeys(tmp_list, asc) do
		networks_filter[#networks_filter + 1] = value
	end

	rsp[#rsp + 1] = {
		action = "network",
		label = i18n("flows_page.networks"),
		name = "network",
		value = networks_filter,
		pinned = true,
	}
end

if not isEmptyString(asn) then
	local as_filter = {
		{
			key = "asn",
			value = "",
			label = i18n("all"),
		},
		{
			key = "asn",
			value = asn,
			label = formatASN(asn),
		},
	}
	rsp[#rsp + 1] = {
		action = "asn",
		label = i18n("as"),
		name = "asn",
		value = as_filter,
	}
end

-- ASNs per page of the AS filters: a page costs about the same for 20 or 200 ASNs (asn_filter_options.lua walks
-- the active flows each time), bigger pages mean fewer requests while scrolling
local AS_FILTER_PAGE_SIZE = 100

-- AS filter of the flows: as_bytes = { [ASN] = bytes }. Tens of thousands of ASNs: only "All" and the
-- selected AS are listed, the select searches and pages the others with remote_url. The selected AS is
-- an option also without active flows (e.g. a peer AS of the client), otherwise the filter would be
-- applied without being shown
local function addASFilter(key, label, as_bytes)
	local selected = _GET[key]

	if (next(as_bytes or {}) == nil) and isEmptyString(selected) then
		return
	end

	local filters = { {
		key = key,
		value = "",
		label = i18n("all"),
	} }

	if not isEmptyString(selected) then
		filters[#filters + 1] = { key = key, value = selected, label = formatASN(selected) }
	end

	rsp[#rsp + 1] = {
		action = key,
		label = label,
		name = key,
		value = filters,
		remote_url = "lua/rest/v2/get/flow/asn_filter_options.lua?asn_filter=" .. key,
		remote_page_size = AS_FILTER_PAGE_SIZE,
	}
end

addASFilter("src_asn", i18n("as_overview.src_as"), flowstats["src_asn"])
addASFilter("dst_asn", i18n("as_overview.dst_as"), flowstats["dst_asn"])
-- The peer ASNs other than the AS of the flow endpoint (transit)
addASFilter("peer_asn", i18n("peer_as"), flowstats["transit_asn"])

local wlan_ssid_filters = { {
	key = "wlan_ssid",
	value = "",
	label = i18n("all"),
} }

if table.len(flowstats["wlan_ssid"]) > 0 then
	local tmp_list = {}
	for key, value in pairs(flowstats["wlan_ssid"] or {}, asc) do
		tmp_list[key] = {
			key = "wlan_ssid",
			value = key,
			label = key,
		}
	end

	for _, value in pairsByKeys(tmp_list, asc) do
		wlan_ssid_filters[#wlan_ssid_filters + 1] = value
	end

	rsp[#rsp + 1] = {
		action = "wlan_ssid",
		label = i18n("flow_fields_description.wlan_ssid"),
		name = "wlan_ssid",
		value = wlan_ssid_filters,
	}
end

local sites_list = site_utils.getSites()
if table.len(sites_list) > 1 then
	local sites = { {
		key = "site_id",
		value = "-1",
		label = i18n("all"),
	} }
	for _, site_info in pairsByField(sites_list, "name", asc) do
		sites[#sites + 1] = ({
			key = "site_id",
			value = site_info["id"],
			label = site_info["name"],
		})
	end

	rsp[#rsp + 1] = {
		action = "site_id",
		label = i18n("flow_devices.site"),
		name = "site_id",
		value = sites,
	}
end

if ntop.isPro and ntop.isPro() and interface.isPacketInterface() == false then
	package.path = dirs.installdir .. "/scripts/lua/pro/modules/?.lua;" .. package.path
	local site_utils = require("site_utils")
	local flowdevs = interface.getFlowDevices() or {}
	local devips = getProbesName(flowdevs)
	if table.len(devips) > 0 then
		local in_out_rsp = {}
		local exporter_filters = { {
			key = "deviceIP",
			value = "",
			label = i18n("all"),
		} }
		tmp_list = {}
		for _, device_list in pairs(devips or {}) do
			for dev_ip, dev_resolved_name in pairsByValues(device_list, asc) do
				local dev_name = dev_ip
				local group = site_utils.mapHostToSite(dev_ip).name
				if not isEmptyString(dev_resolved_name) and dev_resolved_name ~= dev_name then
					dev_name = dev_resolved_name
				end
				tmp_list[dev_name] = {
					key = "deviceIP",
					value = dev_ip,
					label = dev_name,
					group = group,
				}
			end
		end

		for _, value in pairsByKeys(tmp_list, asc) do
			exporter_filters[#exporter_filters + 1] = value
		end

		rsp[#rsp + 1] = {
			action = "deviceIP",
			label = i18n("flows_page.device_ip"),
			name = "deviceIP",
			value = exporter_filters,
			pinned = true, -- only when flow exporters exist
		}
	end
end

if ntop.isPro and ntop.isPro() and not isEmptyString(_GET["deviceIP"]) then
	local dev_ip = _GET["deviceIP"]

	if not isEmptyString(_GET["ifIdx"]) then
		local ports = {
			{
				key = "ifIdx",
				value = "",
				label = i18n("all"),
			},
			{
				key = "ifIdx",
				value = _GET["ifIdx"],
				label = format_portidx_name(dev_ip, _GET["ifIdx"], true),
			},
		}

		rsp[#rsp + 1] = {
			action = "ifIdx",
			label = i18n("db_search.exporter_interface"),
			name = "ifIdx",
			value = ports,
			show_with_value = dev_ip,
			show_with_key = "deviceIP",
		}
	else
		-- Flow exporter requested
		local in_ports = { {
			key = "inIfIdx",
			value = "",
			label = i18n("all"),
		} }
		local out_ports = { {
			key = "outIfIdx",
			value = "",
			label = i18n("all"),
		} }
		local ports_table = interface.getFlowDeviceInfoByIP(dev_ip, false --[[ Show minimal info ]])

		tmp_list = {}
		for _, ports in pairs(ports_table) do
			for portidx, _ in pairsByKeys(ports, asc) do
				local name = format_portidx_name(dev_ip, portidx, true)
				tmp_list[tostring(name)] = {
					value = portidx,
					label = name,
				}
			end
		end

		for _, value in pairsByKeys(tmp_list, asc) do
			in_ports[#in_ports + 1] = { key = "inIfIdx", value = value.value, label = value.label }
			out_ports[#out_ports + 1] = { key = "outIfIdx", value = value.value, label = value.label }
		end

		rsp[#rsp + 1] = {
			action = "inIfIdx",
			label = i18n("db_search.input_snmp"),
			name = "inIfIdx",
			value = in_ports,
			show_with_value = dev_ip,
			show_with_key = "deviceIP",
		}

		rsp[#rsp + 1] = {
			action = "outIfIdx",
			label = i18n("db_search.output_snmp"),
			name = "outIfIdx",
			value = out_ports,
			show_with_value = dev_ip,
			show_with_key = "deviceIP",
		}
	end
end

if isASNModeEnabled then
	-- Interface Role filter
	local interface_role_filters = {
		{
			key = "interface_role",
			value = "",
			label = i18n("all"),
		},
		{
			key = "interface_role",
			value = "peering",
			label = i18n("prefs.snmp_interface_role_list.peering"),
		},
		{
			key = "interface_role",
			value = "transit",
			label = i18n("prefs.snmp_interface_role_list.transit"),
		},
		{
			key = "interface_role",
			value = "ix",
			label = i18n("prefs.snmp_interface_role_list.ix"),
		},
	}

	rsp[#rsp + 1] = {
		action = "interface_role",
		label = i18n("flows_page.interface_role"),
		name = "interface_role",
		value = interface_role_filters,
	}
end

rest_utils.answer(rest_utils.consts.success.ok, rsp)
