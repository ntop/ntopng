---
name: exporters-and-sites
description: Questions on flow exporters (NetFlow, sFlow, IPFIX), observation points, sites and site-to-site traffic. Load it for exporter, probe, observation point, site, branch or VLAN traffic questions.
version: 1
---

# Exporters, observation points, sites and VLANs

Outcome: which probes feed ntopng, what they carry, and how the sites talk, from the tools, not from memory.

1. Which probes: `list_flow_exporters` gives name, IP, version and last seen. An exporter not seen for a long time stopped sending: say it.
2. What they carry: `get_top_exporter_interfaces` ranks the exporter interfaces by traffic (pass the `ifid` and optionally an interface role). `get_observation_point_exporters` lists the exporters of one observation point (both `ifid` and the observation point are required).
3. How exporters and sites relate: `get_exporter_sites_map` (set `sankey` to true for a flow diagram).
4. Sites: `list_sites` for the sites and their networks, `get_site_traffic` for the matrix between them, `get_site_sankey` for the diagram. Call `list_sites` first so the names match.
5. VLANs: `get_vlan_traffic` needs the `ifid`. Add `vlan`, `l4proto` or `limit` to narrow, and `historical` with a `timeframe` for the past.
6. Answer with the numbers the tool returned and one line on what is unusual: an exporter that went silent, a site pair with a large or new exchange, a VLAN that dominates. When the tool returns an artifact, do not draw a second chart.

Do not guess the observation point or the interface id: take them from the exporter list.
