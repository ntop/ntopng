--
-- (C) 2013-21 - ntop.org
--
local dirs = ntop.getDirs()

package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "ntop_utils"
require "lua_utils_get" -- getExporterName
require "http_lint"
local rest_utils = require("rest_utils")

--
-- Read information about the nprobes connected to an interface
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/interface/nprobes/data.lua?ifid=1"
--
-- Params (GET query):
--   ifid  integer  Interface identifier (default: the current interface)
--

local rc = rest_utils.consts.success.ok
local res = {}

-- ?ifid= selects the interface; interface.select silently falls back to an allowed one: check it
local ifid = _GET["ifid"]
if not isEmptyString(ifid) then
    interface.select(tostring(ifid))
    if tostring(interface.getId()) ~= tostring(ifid) then
        rest_utils.answer(rest_utils.consts.err.invalid_interface)
        return
    end
end

local if_names = interface.getIfNames()
local ifstats = interface.getStats()
-- Same pref as areFlowdevTimeseriesEnabled (check_redis_prefs)
local timeseries_enabled = (ntop.getPref("ntopng.prefs.flow_device_port_rrd_creation") == "1")

for interface_id, probes_list in pairs(ifstats.probes or {}) do
    for source_id, probe_info in pairs(probes_list or {}) do
        local flow_drops = 0
        local exported_flows = 0
        local probe_interface
        local is_collector = false
        local num_ports = 0
        local flow_exporters_num = table.len(probe_info.exporters or {})
        local is_probe_in_memory = false
        local probe_ip = probe_info["probe.ip"] or ""
        local probe_name = getExporterName(probe_ip, true, true, false)  

        -- Drops on the export side (apply to both packet and flow collection mode)
        local export_drops = (probe_info["drops.export_queue_full"] or 0) +
            (probe_info["drops.elk_flow_drops"] or 0)

        if probe_info["probe.mode"] and probe_info["probe.mode"] == "packet_collection" then
            flow_exporters_num = 1 -- Packet exporter
            flow_drops = export_drops + (probe_info["drops.too_many_flows"] or 0)
            exported_flows = (probe_info["zmq.num_flow_exports"] or 0)
            probe_interface = probe_info["remote.name"] or ""
            local ports_table = interface.getFlowDeviceInfo(probe_info["probe.source_id"], true)
            for _, ports in pairs(ports_table or {}) do
                num_ports = num_ports + table.len(ports)
            end
        else
            -- Collector drops
            -- Note: drops.flow_collection_drops is their total (not accounted)
            flow_drops = export_drops +
                (probe_info["drops.flow_collection_udp_socket_drops"] or 0) +
                (probe_info["drops.sflow_pkt_sample_drops"] or 0)
            for _, values in pairs(probe_info.exporters or {}) do
                local ports_table = interface.getFlowDeviceInfo(values.unique_source_id, true)
                for _, ports in pairs(ports_table or {}) do
                    num_ports = num_ports + table.len(ports)
                end
                flow_drops = flow_drops + (values.num_drops or 0)
                exported_flows = exported_flows + (values.num_netflow_flows or 0) + (values.num_sflow_flows or 0)
            end
            -- Flow collector: no capture interface (the page shows "collector mode")
            probe_interface = ""
            is_collector = true
        end
        
        if interface.getHostInfo(probe_ip) then
            is_probe_in_memory = true
        end

        res[#res + 1] = {
            probe_interface = probe_interface,
            probe_version = probe_info["probe.probe_version"] or "",
            probe_ip = probe_ip,
            probe_name = probe_name,
            probe_uuid = probe_info["probe.uuid"] or "",
            probe_source_id = probe_info["probe.source_id"],
            probe_public_ip = probe_info["probe.public_ip"] or "",
            probe_edition = probe_info["probe.probe_edition"] or "",
            probe_instance_name = probe_info["probe.instance_name"] or "",
            -- "" when the probe has no license / its maintenance expired
            probe_license = probe_info["probe.probe_license"] or "",
            probe_maintenance = probe_info["probe.probe_maintenance"] or "",
            is_collector = is_collector,
            probe_last_update = (probe_info["probe.last_update"] or 0),
            flow_exporters = flow_exporters_num,
            exporters_interfaces = num_ports,
            dropped_flows = flow_drops,
            is_in_memory = is_probe_in_memory, 
            captured_packets = (probe_info["packets.total"] or 0),
            dropped_packets = (probe_info["packets.drops"] or 0),
            exported_flows = exported_flows,
            ntopng_interface = if_names[tostring(interface_id)],
            timeseries_enabled = timeseries_enabled,
            ifid = interface_id,
        }
    end
end

rest_utils.answer(rc, res)
