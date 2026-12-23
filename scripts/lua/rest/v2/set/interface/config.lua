--
-- (C) 2026 - ntop.org
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

--
-- Save settings of an interface (administrators): only the fields in the body are changed,
-- with the names of the old interface settings form. Answers restart_required when ntopng must
-- be restarted to apply them (the flows dump of the interface).
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"ifid": "0", "interface_top_talkers_creation": "1"}' http://localhost:3000/lua/rest/v2/set/interface/config.lua
--
-- Params (POST JSON body):
--   ifid                            integer  required  Interface identifier
--   custom_name                     string             Custom name (empty: none), at most 64 characters, no < > " ' `
--   ifSpeed                         integer            Speed in Mbit/s (empty: the detected one)
--   scaling_factor                  integer            Scaling factor of sampled traffic (>= 1)
--   lbd_hosts_as_macs               string             1: identify the local broadcast domain hosts by MAC, 0: by IP
--   interface_top_talkers_creation  string             1 / 0
--   interface_flow_dump             string             1 / 0: store the flows of the interface (needs a restart)
--   automatic_reports_creation      string             1 / 0 (Enterprise L)
--   is_mirrored_traffic             string             1 / 0
--   gw_macs                         string             Comma separated gateway MAC addresses (mirrored traffic)
--   interface_network_discovery     string             1 / 0
--   companion_interface             string             Interface id of the companion (empty: none)
--   traffic_recording_provider      string             ntopng or an n2disk instance
--   disaggregation_criterion        string             none, vlan (flow interfaces also exporter_ip, iface_idx, ingress_iface_idx, ingress_vrf_id, exporter_ip_and_ingress_iface_idx)
--   show_dyn_iface_traffic          string             1 / 0
--   push_host_filters               string             1 / 0
--

-- http_lint: validates the JSON body (CSRF included) into _POST
require "http_lint"
require "ntop_utils"
local rest_utils = require "rest_utils"
local interface_config_utils = require "interface_config_utils"

if not isAdministrator() then
   rest_utils.answer(rest_utils.consts.err.not_granted)
   return
end

local ifid = _POST["ifid"]
if isEmptyString(ifid) then
   rest_utils.answer(rest_utils.consts.err.invalid_interface)
   return
end

interface.select(ifid)
if tostring(interface.getId()) ~= tostring(ifid) or interface.isPcapDumpInterface() then
   rest_utils.answer(rest_utils.consts.err.invalid_interface)
   return
end

local res, invalid_field = interface_config_utils.apply(interface.getId(), _POST)
if not res then
   rest_utils.answer(rest_utils.consts.err.invalid_args, { field = invalid_field })
   return
end

rest_utils.answer(rest_utils.consts.success.ok, res)
