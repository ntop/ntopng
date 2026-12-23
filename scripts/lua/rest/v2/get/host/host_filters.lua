--
-- (C) 2013-26 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
--
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/host/host_filters.lua?ifid=0"
--
-- Params (GET query):
--   ifid      number  required  An ntopng interface ID
--   country   list              Country code
--   mac       list              a MAC address
--   asn       list              An ASN number
--   deviceIP  string            The switch/router probe ip address (%EXPORTER_IPV4/6_ADDRESS)
--   ifIdx     number            A generic switch/router port id
--   label     string            A device label
--
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path

require("label_utils")
require("lua_utils_gui")
require("http_lint")
require("lua_utils_get")
local rest_utils = require("rest_utils")

-- ?ifid= selects the interface; interface.select silently falls back to an allowed one: check it
local ifid = _GET["ifid"]
if not isEmptyString(ifid) then
	interface.select(tostring(ifid))
end
if not isEmptyString(ifid) and tostring(interface.getId()) ~= tostring(ifid) then
	rest_utils.answer(rest_utils.consts.err.invalid_interface)
	return
end

local rsp = {}
local country = _GET["country"]
local mac = _GET["mac"]
local asn = _GET["asn"]

local ip_version_filters = {
	{ key = "version", value = "", label = i18n("all") },
	{ key = "version", value = "4", label = i18n("flows_page.ipv4_only") },
	{ key = "version", value = "6", label = i18n("flows_page.ipv6_only") },
}

rsp[#rsp + 1] = {
	action = "version",
	label = i18n("flows_page.ip_version"),
	name = "version",
	value = ip_version_filters,
}

local networks_stats = interface.getNetworksStats() or {}
if table.len(networks_stats) > 1 then
	local network_filters = { { key = "network", value = "", label = i18n("all") } }
	local tmp_list = {}
	for n, local_network in pairs(networks_stats) do
		local network_name = getFullLocalNetworkName(tostring(local_network["network_key"]))
		tmp_list[network_name] = {
			key = "network",
			value = local_network["network_id"],
			label = network_name,
		}
	end

	for _, value in pairsByKeys(tmp_list, asc) do
		network_filters[#network_filters + 1] = value
	end

	rsp[#rsp + 1] = {
		action = "network",
		label = i18n("pools.pool_name.local_network"),
		name = "network",
		pinned = true,
		value = network_filters,
	}
end

local vlans = interface.getVLANsList()
if vlans then
	local vlan_filters = { { key = "vlan", value = "", label = i18n("all") } }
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

local direction_filters = {
	{ key = "traffic_type", value = "", label = i18n("all") },
	{
		key = "traffic_type",
		value = "one_way",
		label = i18n("hosts_stats.traffic_type_one_way"),
	},
	{
		key = "traffic_type",
		value = "bidirectional",
		label = i18n("hosts_stats.traffic_type_two_ways"),
	},
}

rsp[#rsp + 1] = {
	action = "traffic_type",
	label = i18n("flows_page.direction"),
	name = "traffic_type",
	value = direction_filters,
}

local hosts_filters = {
	{ key = "mode", value = "", label = i18n("all") },
	{
		key = "mode",
		value = "blacklisted",
		label = i18n("hosts_stats.blacklisted_hosts_only"),
	},
	{
		key = "mode",
		value = "broadcast_multicast",
		label = i18n("hosts_stats.broadcast_and_multicast"),
	},
	{
		key = "mode",
		value = "local",
		label = i18n("hosts_stats.local_hosts_only"),
	},
	{
		key = "mode",
		value = "local_no_tx",
		label = i18n("hosts_stats.local_no_tx"),
	},
	{
		key = "mode",
		value = "local_no_tcp_tx",
		label = i18n("hosts_stats.local_no_tcp_tx"),
	},
	{
		key = "mode",
		value = "remote",
		label = i18n("hosts_stats.remote_hosts_only"),
	},
	{
		key = "mode",
		value = "remote_no_tx",
		label = i18n("hosts_stats.remote_no_tx"),
	},
	{
		key = "mode",
		value = "remote_no_tcp_tx",
		label = i18n("hosts_stats.remote_no_tcp_tx"),
	},
}

if interface.isPacketInterface() and not interface.isPcapDumpInterface() then
	hosts_filters[#hosts_filters + 1] = {
		key = "mode",
		value = "broadcast_domain",
		label = i18n("hosts_stats.broadcast_domain_hosts_only"),
	}
	hosts_filters[#hosts_filters + 1] = {
		key = "mode",
		value = "dhcp",
		label = i18n("mac_stats.dhcp_only"),
	}
end

rsp[#rsp + 1] = {
	action = "mode",
	label = i18n("hosts_stats.filter_hosts"),
	name = "mode",
	pinned = true,
	value = hosts_filters,
}

-- Host pools
local host_pools = require("host_pools")
local host_pools_instance = host_pools:create()
local pools = host_pools_instance:get_all_pools()
if table.len(pools) > 1 then
	local pool_filters = { { key = "pool", value = "", label = i18n("all") } }
	local tmp_list = {}
	for _, pool in pairs(pools) do
		tmp_list[pool.name] = {
			key = "pool",
			value = pool.pool_id,
			label = pool.name,
		}
	end

	for _, value in pairsByKeys(tmp_list, asc) do
		pool_filters[#pool_filters + 1] = value
	end

	rsp[#rsp + 1] = {
		action = "pool",
		label = i18n("if_stats_config.add_rules_type_host_pool"),
		name = "pool",
		value = pool_filters,
	}
end

if ntop.isPro and ntop.isPro() then
	local flowdevs = interface.getFlowDevices() or {}
	local devips = getProbesName(flowdevs)
	if table.len(devips) > 0 then
		local exporter_filters = {
			{ key = "deviceIP", value = "", label = i18n("all") },
		}
		local tmp_list = {}
		for interface, device_list in pairs(devips or {}) do
			for dev_ip, dev_resolved_name in pairsByValues(device_list, asc) do
				local dev_name = dev_ip
				if not isEmptyString(dev_resolved_name) and dev_resolved_name ~= dev_name then
					dev_name = dev_resolved_name
				end
				tmp_list[dev_name] = {
					key = "deviceIP",
					value = dev_ip,
					label = dev_name,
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
			pinned = true,
			value = exporter_filters,
		}
	end
	local dev_ip = _GET["deviceIP"]
--[[
   NOTE: not correctly working
   if not isEmptyString(dev_ip) then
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
         local ports = { {
            key = "ifIdx",
            value = "",
            label = i18n("all"),
         } }
         local ports_table = interface.getFlowDeviceInfoByIP(dev_ip, false)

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
            ports[#ports + 1] = { key = "ifIdx", value = value.value, label = value.label }
         end

         rsp[#rsp + 1] = {
            action = "ifIdx",
            label = i18n("db_search.exporter_interface"),
            name = "ifIdx",
            value = ports,
            show_with_value = dev_ip,
            show_with_key = "deviceIP",
         }
      end
   end]]
end

local country_filter = {
	{ key = "country", value = "", label = i18n("all") },
	{
		key = "country",
		value = country,

		label = country, -- .. " <img src='/dist/images/blank.gif' class='flag flag-" .. string.lower(country) .. "' alt='" .. country .. "'>"
	},
}

if not isEmptyString(country) then
	rsp[#rsp + 1] = {
		action = "country",
		label = i18n("country"),
		name = "country",
		value = country_filter,
	}
end

if not isEmptyString(asn) then
	local as_info = ntop.getASNameFromASN(tonumber(asn)) or {}
	local as_filter = {
		{ key = "asn", value = "", label = i18n("all") },
		{ key = "asn", value = asn, label = as_info.description or as_info.handle or nil },
	}
	rsp[#rsp + 1] = {
		action = "asn",
		label = i18n("as"),
		name = "asn",
		value = as_filter,
	}
end

local mac_filter = {
	{ key = "mac", value = "", label = i18n("all") },
	{ key = "mac", value = mac, label = mac },
}

if not isEmptyString(mac) then
	rsp[#rsp + 1] = {
		action = "mac",
		label = i18n("mac_address"),
		name = "mac",
		value = mac_filter,
	}
end

if ntop.isnEdge and ntop.isnEdge() then
	local location_list = {
		{
			key = "location",
			value = "all",
			label = i18n("hosts_stats.all"),
		},
		{
			key = "location",
			value = "wan",
			label = i18n("nedge.wan"),
		},
		{
			key = "location",
			value = "lan",
			label = i18n("nedge.lan"),
		},
		{
			key = "location",
			value = "unknown",
			label = i18n("unknown"),
		},
	}

	rsp[#rsp + 1] = {
		action = "location",
		label = i18n("hosts_stats.location"),
		name = "location",
		value = location_list,
	}
end

-- Label filter: only the tags set on the active hosts are listed
local tag_badge_utils = require("tag_badge_utils")
local used_tags = interface.getActiveHostsTags() or 0
local selected_tag = tonumber(_GET["label"])
local label_filters = { { key = "label", value = "", label = i18n("all") } }

for _, lbl in ipairs(tag_badge_utils.getTags()) do
	local bit_index = tonumber(lbl.id) or 0

	if bit_index >= 0 and bit_index < 64 and
		((used_tags & (1 << bit_index)) ~= 0 or bit_index == selected_tag) then
		label_filters[#label_filters + 1] = {
			key = "label",
			value = tostring(lbl.id),
			label = lbl.name,
			color = lbl.color,
			tag_id = lbl.id,
			tag_name = lbl.name,
			tag_color = lbl.color,
			tag_description = lbl.description,
			tag_reserved = lbl.reserved,
			tag_protocols = lbl.protocols,
			tag_risks = lbl.risks,
			tag_ttl = lbl.ttl,
		}
	end
end

if #label_filters > 1 then
	rsp[#rsp + 1] = {
		action = "label",
		label = i18n("tags_page.tags"),
		name = "label",
		value = label_filters,
	}
end

rest_utils.answer(rest_utils.consts.success.ok, rsp)
