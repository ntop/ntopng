# Unexpected Server Checks

The *Unexpected DNS / NTP / DHCP / SMTP / (Rogue) OT Server* flow checks share
the base class `UnexpectedServer` (`include/flow_checks/UnexpectedServer.h`,
`src/flow_checks/UnexpectedServer.cpp`). A subclass gives:

| Method | Purpose |
|---|---|
| `getHostService()` | the servers list of the Network Configuration (`HostService`, e.g. `HOST_SERVICE_OT`) |
| `isAllowedProto(f)` | the flows the check looks at |
| `isAllowedHost(f)` | true when the server is listed (or the list is empty: no alert) |
| `getServerIP(f)` | the host matched against the list (default: the flow server) |
| `buildAlert(f)` | the alert, and who is blamed (`setSrvAttacker()` for DHCP and OT) |

A flow is checked when the protocol is detected and again at flow end, only if
the server answered and the protocol was not guessed from the port
(`isGuessedProtocolFlow()`).

## OT protocols

`UnexpectedOTServer::isAllowedProto()` is `Flow::isOT()` (`include/Flow.h`):
Modbus, S7Comm, PROFINET IO, IEC 60870-5-104 and DNP3. They are client/server
protocols where the PLC, RTU or outstation is the responder, so the flow server
is the host to blame.

`Flow::isOT()` is deliberately narrower than `server_types.ot`
(`pro/scripts/lua/modules/server_types.lua`), which takes the whole nDPI
IoT-Scada category for the traffic model. Peer-to-peer protocols of that
category (e.g. BACnet/IP, KNXnet/IP) have no server to blame: do not add them
to `isOT()`.

To add a protocol to the check:

1. add an `is<Proto>()` helper next to the others in `include/Flow.h` and
   call it from `isOT()`;
2. update the protocol lists of the user guide: `checks_guide/flow.md`
   (`#unexpected-ot`), `checks_guide/remediations/ntopng_flow_risks.md`,
   `scada/index.md`, `ui_guide/admin/network_config.md`;
3. add the case to the e2e test `alert_unexpected_ot_server_01` (Enterprise
   L): merge a pcap of the protocol into its `ot_servers.pcap`, shifted in
   time as described in the test (the empty list case is in
   `tags_ot_server_01`).

## OT Server tag

The *OT Server* host tag (`HOST_TAG_OT_SERVER`) of the hosts observed serving an
OT protocol is not tied to `isOT()`: it is set in `pro/src/FlowPro.cpp` only by
the Modbus packet dissector and by the OT info that nProbe exports over ZMQ on
an `isOT()` flow (today only for S7Comm, Modbus and PROFINET). Hosts listed in the OT servers always get it. So an
IEC 104 or DNP3 server raises the alert but is not tagged unless it is listed.
