/*
 *
 * (C) 2013-26 - ntop.org
 *
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program; if not, write to the Free Software Foundation,
 * Inc., 59 Temple Place - Suite 330, Boston, MA 02111-1307, USA.
 *
 */

#include "ntop_includes.h"

/* ******************************* */

NtopngLuaContext::NtopngLuaContext() {
  allowed_ifname = user = group = csrf = sqlite_hosts_filter =
      sqlite_flows_filter = NULL;
  sqlite_filters_loaded = false;
  zmq_context = zmq_subscriber = NULL;
  can_https_be_insecure = ntop->getPrefs()->do_insecure_tls();
  conn = NULL;
  allowedNets = NULL;
  allowed_nets = NULL;
  allowed_pools = NULL;
  iface = ref_iface = NULL;
  addr_tree = NULL;
  snmpBatch = NULL;
  db = NULL;
  memset(snmpAsyncEngine, 0, sizeof(snmpAsyncEngine));
  host = NULL, network = NULL, flow = NULL, flow_in_use = false;
  localuser = false, observationPointId = 0, engine = NULL;
  capabilities = 0;
  buffer_http_response = false;
  memset(&pkt_capture, 0, sizeof(pkt_capture));
  memset(&live_capture, 0, sizeof(live_capture));
  next_reload = deadline = 0, threaded_activity = NULL;
  threaded_activity_stats = NULL;
  threaded_activity_script_path = NULL;
#if defined(NTOPNG_PRO)
  bin = NULL;
#endif
  getbulkMaxNumRepetitions = 10;
}

/* ******************************* */

NtopngLuaContext::~NtopngLuaContext() {
  if (flow_in_use) flow->decUses(); /* incUses in findFlowByKeyAndHashId */

  if (snmpBatch) delete snmpBatch;

  for (u_int16_t slot_id = 0; slot_id < MAX_NUM_ASYNC_SNMP_ENGINES; slot_id++) {
    if (snmpAsyncEngine[slot_id] != NULL) delete snmpAsyncEngine[slot_id];
  }

  if (pkt_capture.end_capture > 0) {
    pkt_capture.end_capture = 0; /* Force stop */
    pthread_join(pkt_capture.captureThreadLoop, NULL);
  }

  if ((iface != NULL) && live_capture.pcaphdr_sent)
    iface->deregisterLiveCapture(this);

  /* Release the host reference taken in ntop_interface_live_capture() */
  if (live_capture.matching_host != NULL)
    ((Host*)live_capture.matching_host)->decUses();

  if (addr_tree != NULL) delete addr_tree;
  if (sqlite_hosts_filter) free(sqlite_hosts_filter);
  if (sqlite_flows_filter) free(sqlite_flows_filter);

#if defined(NTOPNG_PRO)
  if (bin) delete bin;
#endif

  if (db) delete db;

  if (ref_iface != NULL) ref_iface->decUsers();
}

/* ******************************* */

void NtopngLuaContext::setInterface(NetworkInterface* _iface) {
  /* Take the new reference before dropping the old one */
  if (_iface != NULL) _iface->incUsers();
  if (ref_iface != NULL) ref_iface->decUsers();

  iface = ref_iface = _iface;
}
