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
xo */

#include "ntop_includes.h"

#ifdef __APPLE__
#include <uuid/uuid.h>
#endif

// #define DEBUG_POLLING

#ifndef HAVE_NEDGE

#ifndef DLT_PKTAP
#define DLT_PKTAP 258 /* macOS packet tap: header with PID/process name */
#endif

/* Offsets in macOS struct pktap_header */
#define PKTAP_LEN_OFFSET 0
#define PKTAP_DLT_OFFSET 8
#define PKTAP_FLAGS_OFFSET 36
#define PKTAP_PID_OFFSET 52
#define PKTAP_COMM_OFFSET 56
#define PKTAP_COMM_LEN 20
#define PKTAP_MIN_LEN (PKTAP_COMM_OFFSET + PKTAP_COMM_LEN)
#define PKTAP_FLAG_DIR_OUT 0x2

/* **************************************************** */

#ifdef __APPLE__
/* Exported by Apple's libpcap but not declared in its headers */
extern "C" int pcap_set_want_pktap(pcap_t*, int);
#endif

/* On macOS PKTAP adds the PID/name of the process owning the packet, as
   Wireshark does: it is enabled on the handle, not via the device name */
static pcap_t* openLive(const char* dev, char* errbuf) {
#ifdef __APPLE__
  char mydev[64];
  pcap_t* pd;

  snprintf(mydev, sizeof(mydev), "pktap,%s", dev);
  pd = pcap_create(mydev, errbuf);

  if (pd) {
    // Configure options (avoid promiscuous mode on pktap)
    pcap_set_snaplen(pd, ntop->getGlobals()->getSnaplen(dev));
    pcap_set_promisc(pd, ntop->getPrefs()->use_promiscuous());
    pcap_set_timeout(pd, 1000 /* 1 sec */);

    // Enable Apple PKTAP metadata if supported by the SDK
#ifdef PCAP_ERROR_PROMISC_PERM_DENIED
    if (pcap_set_want_pktap(pd, 1) == 0 && pcap_activate(pd) >= 0 &&
        pcap_datalink(pd) == DLT_PKTAP)
      return (pd);
#endif

    pcap_close(pd);
  } else
    ntop->getTrace()->traceEvent(TRACE_WARNING, "Unable to open '%s': %s. Fallback tp libpcap",
				 mydev, errbuf);
#endif

  return (pcap_open_live(dev, ntop->getGlobals()->getSnaplen(dev),
                         ntop->getPrefs()->use_promiscuous(),
                         1000 /* 1 sec */, errbuf));
}

/* **************************************************** */

/* **************************************************** */

PcapInterface::PcapInterface(const char* name, u_int8_t ifIdx,
                             bool _delete_pcap_when_done)
    : NetworkInterface(name) {
  char pcap_error_buffer[PCAP_ERRBUF_SIZE];
  struct stat buf;

  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[new] %s", __FILE__);
  delete_pcap_when_done = _delete_pcap_when_done;
  memset(pcap_handle, 0, sizeof(pcap_handle));
  memset(pcap_ifaces, 0, sizeof(pcap_ifaces));
  memset(ifname_indexes, 0, sizeof(ifname_indexes));
  num_ifaces = 0, pcap_list = NULL;
  memset(&last_pcap_stat, 0, sizeof(last_pcap_stat));
  emulate_traffic_directions = false;
  read_pkts_from_pcap_dump = read_pkts_from_pcap_dump_done = false,
  processing_from_pcap_dump_done = false, read_pkts_from_directory = false,
  read_from_stdin_pipe = false;

  firstPktTS.tv_sec = 0;
  pcap_path = NULL;
  iface_datalink[0] = DLT_EN10MB; /* default */

  if ((stat(name, &buf) == 0) || (name[0] == '-') ||
      (!strncmp(name, "stdin", 5))) {
    /* The file exists so we need to check if it's a text file or a pcap file */

    num_ifaces = 1;

    if (strcmp(name, "-") == 0 || !strncmp(name, "stdin", 5)) {
      /* stdin */
      ntop->getTrace()->traceEvent(TRACE_NORMAL,
                                   "Reading packets from stdin...");
      pcap_error_buffer[0] = '\0';
      pcap_handle[0] = pcap_fopen_offline(stdin, pcap_error_buffer);
      iface_datalink[0] = pcap_datalink(pcap_handle[0]);
      read_pkts_from_pcap_dump = false;
      is_traffic_mirrored = true;
      emulate_traffic_directions = true;
      read_from_stdin_pipe = true;
    } else if ((pcap_handle[0] =
                    pcap_open_offline(ifname, pcap_error_buffer)) != NULL) {
      char* slash = strrchr(ifname, '/');

      pcap_path = strdup(ifname);
      if (slash) {
        char* old = ifname;
        ifname = strdup(&slash[1]);
        free(old);
      }

      ntop->getTrace()->traceEvent(
          TRACE_NORMAL, "Reading packets from pcap file %s...", ifname);
      read_pkts_from_pcap_dump = true,
      purge_idle_flows_hosts = ntop->getPrefs()->purgeHostsFlowsOnPcapFiles();
      iface_datalink[0] = pcap_datalink(pcap_handle[0]);
    } else {
      bool is_dir =
          ((stat(ifname, &buf) == 0) && (S_ISDIR(buf.st_mode))) ? true : false;

      if (is_dir) {
        read_pkts_from_pcap_dump = true, read_pkts_from_directory = true;
        loadPcapFilesFromDir();
      } else {
        /* Trying to open a playlist */
        if ((pcap_list = fopen(ifname, "r")) != NULL) {
          if (pcap_list != NULL) {
            char path[256], *fname;

            while ((fname = fgets(path, sizeof(path), pcap_list)) != NULL) {
              int l = (int)strlen(path) - 1;

              if ((l <= 1) || (path[0] == '#')) continue;
              path[l--] = '\0';

              /* Remove trailer white spaces */
              while ((l > 0) && (path[l] == ' ')) path[l--] = '\0';

              while (l > 0) {
                if (!isascii(path[l--])) {
                  /* This looks like a bad file */
                  fname = NULL;
                  break;
                }
              }

              pcap_files_queue.push_back(std::string(path));
              // ntop->getTrace()->traceEvent(TRACE_NORMAL, "****** Will read
              // from %s", path);
            }

            fclose(pcap_list);
          }

          read_pkts_from_pcap_dump = true;
        } else {
          ntop->getTrace()->traceEvent(TRACE_ERROR, "Unable to open file %s",
                                       name);
          exit(0);
        }
      }
    }
  } else {
    /* Multiple interface, example lo0,en0 */
    char dev_names[64], *dev;

    snprintf(dev_names, sizeof(dev_names), "%s", ifname);
    dev = strtok(dev_names, ",");

    while (dev != NULL) {
      if (num_ifaces == MAX_NUM_PCAP_INTERFACES) {
        ntop->getTrace()->traceEvent(TRACE_WARNING,
                                     "Too many interfaces (%d) in %s: skipping",
                                     num_ifaces, ifname);
        break;
      }

      pcap_handle[num_ifaces] = openLive(dev, pcap_error_buffer);

      if (pcap_handle[num_ifaces] != NULL) {
        iface_datalink[num_ifaces] = pcap_datalink(pcap_handle[num_ifaces]);
        ifname_indexes[num_ifaces] = if_nametoindex(dev);
        pcap_ifaces[num_ifaces] = strdup(dev);

        if (pcap_ifaces[num_ifaces] == NULL) {
          ntop->getTrace()->traceEvent(TRACE_ERROR, "Not enough memory");
          break;
        }

        /* This is necessay as with multiple comma separated interfaces we need
         * to take the max MTU */
        ifMTU = ndpi_max(ifMTU, Utils::getIfMTU(pcap_ifaces[num_ifaces]));

        pcap_path = NULL;
        ntop->getTrace()->traceEvent(
            TRACE_NORMAL, "Reading packets from %s [ifId: %d]", dev, ifIdx);
        read_pkts_from_pcap_dump = false;

        Utils::readMac(dev, ifMac);

#ifndef WIN32
        if (pcap_setdirection(pcap_handle[num_ifaces],
                              ntop->getPrefs()->getCaptureDirection()) != 0)
          ntop->getTrace()->traceEvent(
              TRACE_WARNING, "Unable to set packet capture direction");

        if (!isTrafficMirrored()) {
          if (Utils::readInterfaceStats(dev, &prev_stats_in, &prev_stats_out))
            emulate_traffic_directions = true;
        }
#endif

        num_ifaces++;
      } else
        throw errno;

      dev = strtok(NULL, ",");
    } /* while */
  }

  set_datalink(iface_datalink[0]);

  if (read_pkts_from_pcap_dump) {
    /* Used to cleanup data during next ntopng startup */
    char id_str[8];
    snprintf(id_str, sizeof(id_str), "%d", get_id());

    ntop->getRedis()->hashSet(PCAP_DUMP_INTERFACES_DELETE_HASH, id_str,
                              get_name());
  }

  if (ntop->getPrefs()->are_ixia_timestamps_enabled())
    ntop->getTrace()->traceEvent(
        TRACE_WARNING,
        "Hardware timestamps are supported only on PF_RING capture interfaces");
}

/* **************************************************** */

PcapInterface::~PcapInterface() {
  for (u_int8_t i = 0; i < get_num_ifaces(); i++) {
    if (pcap_handle[i]) {
      pcap_close(pcap_handle[i]);
      pcap_handle[i] = NULL;
    }

    if (pcap_ifaces[i]) free(pcap_ifaces[i]);
  }

  if (pcap_path != NULL) {
    if (delete_pcap_when_done) unlink(pcap_path);
    free(pcap_path);
  }

  if (getIfType() == interface_type_PCAP_DUMP) {
    /* Cleanup any possible leftover file */
    cleanupPcapDumpDir();
  }
}

/* **************************************************** */

void PcapInterface::cleanupPcapDumpDir() {
  char base_dir[MAX_PATH];

  if (snprintf(base_dir, sizeof(base_dir), "%s/%d", ntop->get_working_dir(),
               get_id()) < (int)sizeof(base_dir)) {
    ntop->fixPath(base_dir);
    Utils::remove_recursively(base_dir);
  }
}

/* **************************************************** */

/*
  Account flow traffic in the network interface
*/
static bool idle_flow_account(GenericHashEntry* h, void* user_data,
                              bool* matched) {
  Flow* f = (Flow*)h;

  f->accountFlowTraffic(true);

  return (false);
}

/* **************************************************** */

/*
  Run flow-end housekeeping (flow-end checks + stats propagation to hosts/ASes/networks)
  on all flows in the hash as soon as the pcap file(s) have been fully processed,
  without purging them from memory.
  The flows are then propagated to the view interface (if any), as Flow::housekeep
  does when a flow ends, so that it gets what has been set on them at their end
  (e.g. the services of their peers). The enqueue is retried when the view queue
  is full, as no other housekeeping will propagate them afterwards, until the
  deadline of the walk: then an error is logged (once) and the remaining flows
  are enqueued only if there is room (e.g. the view is paused or stuck).
 */
#define VIEW_ENQUEUE_TIMEOUT_SEC 60

typedef struct {
  time_t view_enqueue_deadline;
  bool view_enqueue_timed_out;
} flow_end_housekeeping_walker_data;

static bool flow_end_housekeeping_walker(GenericHashEntry* h, void* user_data,
                                         bool* matched) {
  Flow* f = (Flow*)h;
  NetworkInterface* iface = f->getInterface();
  flow_end_housekeeping_walker_data* data =
      (flow_end_housekeeping_walker_data*)user_data;

  f->flow_end_housekeeping();

  if (iface->isViewed()) {
    while (!iface->viewEnqueue(time(NULL), f) &&
           !ntop->getGlobals()->isShutdownRequested()) {
      if (time(NULL) > data->view_enqueue_deadline) {
        if (!data->view_enqueue_timed_out) {
          ntop->getTrace()->traceEvent(
              TRACE_ERROR,
              "The view interface is not processing the flows of %s: flows "
              "not propagated to the view",
              iface->get_name());
          data->view_enqueue_timed_out = true;
        }

        break;
      }

      _usleep(100);
    }
  }

  return (false);
}

/* **************************************************** */

static void* packetPollLoop(void* ptr) {
  PcapInterface* iface = (PcapInterface*)ptr;

  iface->setPollerThreadName();

  std::vector<std::string>* pcap_files_queue = iface->get_pcap_files_queue();
  int fds[MAX_NUM_PCAP_INTERFACES] = {-1};
  int socks[MAX_NUM_PCAP_INTERFACES] = {-1};
  std::string curr_file;
  const char* fname = NULL;

  /* Wait until the initialization completes */
  while (iface->isStartingUp()) sleep(1);

  /*****/

  /* Test Script (Pre Analysis) */
  if (ntop->getPrefs()->get_test_pre_script_path()) {
    const char* test_pre_script_path =
        ntop->getPrefs()->get_test_pre_script_path();

    /* Wait for the HTTP server to be able to serve requests
     * from the pre script, if any */
    while (!ntop->get_HTTPserver()->accepts_requests() &&
           !ntop->getGlobals()->isShutdown())
      sleep(1);

    /* Execute as Bash script */
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "Running Pre Script '%s'",
                                 test_pre_script_path);
    Utils::exec(test_pre_script_path);

    /* If the pre script toggled checks and/or alert exclusions, a hot-reload
       has been flagged (Ntop::flowChecksReloadInProgress /
       hostChecksReloadInProgress / alertExclusionsReloadInProgress) but is
       only applied on the next housekeeping cycle. Poll for its completion
       instead of guessing a fixed delay: this returns immediately when no
       reload was requested, and waits exactly as long as needed otherwise. */
    {
      u_int max_wait_sec = ntop->getPrefs()->get_housekeeping_frequency() * 6;

      for (u_int waited = 0; waited < max_wait_sec; waited++) {
       if (!ntop->isFlowChecksReloadPending() &&
           !ntop->isHostChecksReloadPending() &&
           !ntop->isAlertExclusionsReloadPending())
         break;

       sleep(1);
      }

      if (ntop->isFlowChecksReloadPending() ||
         ntop->isHostChecksReloadPending() ||
         ntop->isAlertExclusionsReloadPending())
       ntop->getTrace()->traceEvent(
           TRACE_WARNING,
           "Timed out after %us waiting for checks reload to complete",
           max_wait_sec);
    }

    ntop->getTrace()->traceEvent(TRACE_NORMAL, "Processing pcap file");
  }

  /*****/

  /* Main loop: get a pcap source (live interface, single pcap, or file
     from a directory or playlist queue) and run a processing loop */
  while (iface->isRunning() && (!ntop->getGlobals()->isShutdown())) {

    if (iface->readFromPcapDump() && (pcap_files_queue != NULL)) {
      if (pcap_files_queue->size() == 0) {
        if (iface->readFromPcapDir()) {
          if (iface->loadPcapFilesFromDir() == false) {
            /* No file to process */
            sleep(1);
            iface->purgeIdle(time(NULL));
          } else {
            /* Some new file to process */
          }

          /* Return to the main loop: either the directory scan found a new
             file (queued) or we should retry */
          continue;
        } else {
          /* We're reading a single pcap file */
        }

      } else { /* Pcap file(s) in the playlist */
        curr_file = pcap_files_queue->front();
        fname = curr_file.c_str();

        pcap_files_queue->erase(pcap_files_queue->begin()); /* Remove head */

        if (fname != NULL) {
          char pcap_error_buffer[PCAP_ERRBUF_SIZE];
          pcap_t* file_pcap_handle;

          if ((file_pcap_handle = pcap_open_offline(fname, pcap_error_buffer)) == NULL) {
            ntop->getTrace()->traceEvent(TRACE_ERROR, "Unable to open file '%s': %s",
                                         fname, pcap_error_buffer);
            /* Skip the unreadable file and move to the next one in the queue */
            continue;
          } else {
            ntop->getTrace()->traceEvent(TRACE_NORMAL, "Reading packets from pcap file %s", fname);
            iface->set_pcap_handle(file_pcap_handle, 0);
            iface->set_datalink(pcap_datalink(file_pcap_handle));
          }
        } else
          continue;
      }
    }

    while (iface->idle()) {
      /* Wait: interface paused via UI */
      iface->purgeIdle(time(NULL));
      sleep(1);
    }

#ifndef WIN32
    for (u_int8_t i = 0; i < iface->get_num_ifaces(); i++) {
      pcap_t* pd = iface->get_pcap_handle(i);

      if (!pd) continue;

      fds[i] = pcap_get_selectable_fd(pd);

#if defined(__APPLE__) || defined(__FreeBSD__)
      if (!iface->read_from_pcap_dump() && !iface->read_from_stdin()) {
        char pcap_error_buffer[PCAP_ERRBUF_SIZE];

        if (pcap_setnonblock(pd, 1, pcap_error_buffer))
          ntop->getTrace()->traceEvent(
              TRACE_ERROR, "Unable to enable non blocking mode on %s: %s",
              iface->getPcapIfaceName(i), pcap_error_buffer);
      }
#endif
    }
#endif

    /* Processing loop: poll all the pcap fds/sockets,
       return to the main loop when processing the current source completes */
    while (iface->isRunning() && (!ntop->getGlobals()->isShutdown())) {
#ifndef WIN32
      int timeout;
      bool do_break = false;
#ifdef DEBUG_POLLING
      bool found = false;
#endif

      for (u_int8_t i = 0; i < iface->get_num_ifaces(); i++) socks[i] = fds[i];

#if defined(__APPLE__) || defined(__FreeBSD__)
      /*
        On some, but not all, platforms, if a packet buffer timeout was
        specified, the wait will terminate after the packet buffer timeout
        expires; applications should be prepared for this, as it happens on some
        platforms, but should not rely on it, as it does not happen on other
        platforms. Note that the wait might, or might not, terminate even if no
        packets are available; applications should be prepared for this to
        happen, but must not rely on it happening.

        A handle can be put into ``non-blocking mode'', so that those routines
        will, rather than blocking, return an indication that no packets are
        available to read. Call pcap_setnonblock() to put a handle into
        non-blocking mode or to take it out of non-blocking mode; call
        pcap_getnonblock() to determine whether a handle is in non-blocking
        mode.
      */
      timeout = 10 /* (msec) it must be < pcap_open_live() timeout */;
#else
      timeout = 1000;
#endif

      if (Utils::pollSockets(socks, iface->get_num_ifaces(), timeout) == 0) {
        /* Nothing ready: check if any live interface disappeared went down and reopen it */
        for (u_int8_t i = 0; i < iface->get_num_ifaces(); i++) {
          if (iface->getPcapIfaceName(i) == NULL) continue;

          if (!iface->read_from_stdin() &&
              !Utils::nwInterfaceExists(iface->getPcapIfaceName(i))) {
            ntop->getTrace()->traceEvent(
                TRACE_WARNING,
                "Network Interface %s (id %d) disappeared (is it is down ?)",
                iface->getPcapIfaceName(i), i);
            iface->reopen(i); /* Try to reopen the interface that disappeared */
          }
        } /* for */

#if !(defined(__APPLE__) || defined(__FreeBSD__))
        /* Nothing to read yet, poll again */
        continue;
#else
        iface->purgeIdle(time(NULL));
#endif
      }

      if (iface->idle()) {
        /* Interface paused via UI */
        continue;
      }

      for (u_int8_t i = 0; i < iface->get_num_ifaces(); i++) {
        if (iface->get_pcap_handle(i) == NULL) continue;

#if !(defined(__APPLE__) || defined(__FreeBSD__))
        if (socks[i] == fds[i] /* ready */)
#endif
        {
          if (iface->processNextPacket(iface->get_pcap_handle(i),
                                       iface->get_ifindex(i),
                                       iface->get_ifdatalink(i)) == false) {
            /* pcap file/stdin exhausted or source down */
            do_break = true;
            break;
          }
        }
      }

      if (do_break) {
        if (iface->readFromPcapDir()) {
          /* Delete the processed file */
          if (fname) ::unlink(fname);
        } else {

          if (iface->read_from_pcap_dump() && (pcap_files_queue == NULL || pcap_files_queue->empty())) {
            /* No more pcap files to process: exit loop */
            goto done;
          } else {
            sleep(1);
          }
        }

        iface->purgeIdle(time(NULL));

        /* Exit the processing loop and go back to the main loop to check
           for other files/source */
        break;
      }
#else
      if (iface->processNextPacket(iface->get_pcap_handle(0),
                                   iface->get_ifindex(0),
                                   iface->get_ifdatalink(0)) == false)
        break;
#endif

    } /* while (processing loop) */

  } /* while (main loop) */

  /*****/

 done:

  if (iface->read_from_pcap_dump()) {
    FlowHash* fh = iface->get_flows_hash();
    u_int32_t begin_slot = 0;

    iface->set_read_from_pcap_dump_done();

    /* Account all flows traffic in the network interface */
    fh->walk(&begin_slot, true /* walk_all */, idle_flow_account,
             NULL /* user_data */);
  }

  /* Do two full scans to make sure all stats are updated
   * Note: is_purge_idle_interface() together with force_idle=false in all calls to iface->purgeIdle()
   * is preventing ntopng from moving flows to idle. Only in NetworkInterface::shutdown this is forced. */
  for (int i = 0; i < 2; i++)
    iface->purgeIdle(time(NULL), false, true /* Full scan */);

  if (iface->read_from_pcap_dump()) {
    u_int32_t begin_slot = 0;
    flow_end_housekeeping_walker_data data;

    data.view_enqueue_deadline = time(NULL) + VIEW_ENQUEUE_TIMEOUT_SEC;
    data.view_enqueue_timed_out = false;

    /* Run the flow-end housekeeping without purging them to keep them browsable) */
    iface->get_flows_hash()->walk(&begin_slot, true /* walk_all */,
                                  flow_end_housekeeping_walker,
                                  &data /* user_data */);
  }

  iface->set_pcap_dump_processing_done();

  while (iface->isRunning() && (!ntop->getGlobals()->isShutdown())) {
    sleep(1);
  }

  ntop->getTrace()->traceEvent(TRACE_NORMAL, "Terminated packet polling for %s",
                               iface->get_description());

  return (NULL);
}

/* **************************************************** */

void PcapInterface::startPacketPolling() {
  pthread_create(&pollLoop, NULL, packetPollLoop, (void*)this);
  pollLoopCreated = true;
  NetworkInterface::startPacketPolling();
}

/* **************************************************** */

u_int32_t PcapInterface::getNumDroppedPackets() {
#ifndef WIN32
  u_int32_t tot = 0;

  /* No statistics from pcap files, whose handles are also closed by the
   * packet thread when moving to the next file (see set_pcap_handle()) */
  if (read_pkts_from_pcap_dump) return (0);

  for (u_int8_t i = 0; i < get_num_ifaces(); i++) {
    /* It seems this leads to crashes on Windows */
    struct pcap_stat pcapStat;

    if (pcap_handle[i] && (pcap_stats(pcap_handle[i], &pcapStat) >= 0)) {
      tot += pcapStat.ps_drop;
#ifdef DEBUG_POLLING
      ntop->getTrace()->traceEvent(TRACE_NORMAL,
                                   "[id: %u][pkts: %u][drops: %u]", i,
                                   pcapStat.ps_recv, pcapStat.ps_drop);
#endif
    }
  }

  return (tot);
#endif

  return 0;
}

/* **************************************************** */

bool PcapInterface::set_packet_filter(char* filter) {
  for (u_int8_t i = 0; i < get_num_ifaces(); i++) {
    struct bpf_program fcode;
    struct in_addr netmask;
    int rc;

    if (!pcap_handle[i]) return (false);

    netmask.s_addr = htonl(0xFFFFFF00);

    rc = pcap_compile(pcap_handle[i], &fcode, filter, 1, netmask.s_addr);

    if (rc < 0) {
      ntop->getTrace()->traceEvent(
          TRACE_ERROR, "Unable to compile %s filter %s. Filter ignored.",
          ifname, filter);
      return (false);
    }

    rc = pcap_setfilter(pcap_handle[i], &fcode);

    pcap_freecode(&fcode);

    if (rc < 0) {
      ntop->getTrace()->traceEvent(
          TRACE_ERROR, "Unable to set on %s filter %s. Filter ignored.", ifname,
          filter);
      return (false);
    }
  } /* for */

  ntop->getTrace()->traceEvent(TRACE_NORMAL,
                               "Packet capture filter on %s set to \"%s\"",
                               ifname, filter);

  /* can't get consistent stats while bpf is set */
  emulate_traffic_directions = false;

  return (true);
}

/* **************************************************** */

/* Computes the counter delta handling wrapping on 32 bit platforms */
static u_int64_t getCounterInc(u_int64_t old_v, u_int64_t new_v) {
  /* Assume wrapping only occurs on 32 bit platforms (e.g. armv7l raspbian) */
  const u_int32_t max_val = (u_int32_t)-1;

  if (new_v >= old_v)
    return (new_v - old_v);
  else {
    /* Counter wrapped */
    if (max_val >= old_v)
      return ((max_val - old_v) + new_v);
    else
      /* this should never occur */
      return (new_v);
  }
}

/* **************************************************** */

/* This method is only executed by the periodic script second.lua
 * Note: this is required as libpcap does not provide packets/bytes
 * statistics per direction. Make sure ethStats are not increased
 * by the packet processing function when this is in place. */
void PcapInterface::updateDirectionStats() {
  if (emulate_traffic_directions) {
    ProtoStats current_stats_in, current_stats_out;
    bool ret = true;

    for (u_int8_t i = 0; i < get_num_ifaces(); i++) {
      if (pcap_ifaces[i]) {
        ret &= Utils::readInterfaceStats(pcap_ifaces[i], &current_stats_in,
                                         &current_stats_out);
      }
    }

    if (ret) {
      pcap_direction_t capture_dir = ntop->getPrefs()->getCaptureDirection();

      /* grsec check, the new ntopng user may not able to read the stats anymore
       */
      if ((prev_stats_in.getPkts() || prev_stats_out.getPkts()) &&
          (!(current_stats_in.getPkts() || current_stats_out.getPkts()))) {
        ntop->getTrace()->traceEvent(
            TRACE_WARNING,
            "Cannot read interface stats after user "
            "change (grsec kernel hardening in place?)");
        emulate_traffic_directions = false;
      } else {
        if ((capture_dir == PCAP_D_INOUT) || (capture_dir == PCAP_D_IN)) {
          ethStats.incNumPackets(true,
                                 getCounterInc(prev_stats_in.getPkts(),
                                               current_stats_in.getPkts()));
          ethStats.incNumBytes(true,
                               getCounterInc(prev_stats_in.getBytes(),
                                             current_stats_in.getBytes()));
        }

        if ((capture_dir == PCAP_D_INOUT) || (capture_dir == PCAP_D_OUT)) {
          ethStats.incNumPackets(false,
                                 getCounterInc(prev_stats_out.getPkts(),
                                               current_stats_out.getPkts()));
          ethStats.incNumBytes(false,
                               getCounterInc(prev_stats_out.getBytes(),
                                             current_stats_out.getBytes()));
        }

        prev_stats_in = current_stats_in, prev_stats_out = current_stats_out;
      }
    }
  }
}

/* **************************************************** */

bool PcapInterface::reproducePcapOriginalSpeed() const {
  return (read_pkts_from_pcap_dump &&
          ntop->getPrefs()->reproduceOriginalSpeed());
}

/* **************************************************** */

bool PcapInterface::reopen(u_int8_t iface_id) {
  if (pcap_handle[iface_id]) pcap_close(pcap_handle[iface_id]);

  Utils::gainWriteCapabilities();

  while (!ntop->getGlobals()->isShutdown()) {
    char pcap_error_buffer[PCAP_ERRBUF_SIZE];

    if (pcap_ifaces[iface_id] == NULL) continue;

    ntop->getTrace()->traceEvent(TRACE_INFO, "Trying to open %s",
                                 pcap_ifaces[iface_id]);

    pcap_handle[iface_id] = openLive(pcap_ifaces[iface_id], pcap_error_buffer);

    if (pcap_handle[iface_id]) {
      ntop->getTrace()->traceEvent(TRACE_NORMAL, "Interface %s is back",
                                   pcap_ifaces[iface_id]);
      Utils::dropWriteCapabilities();
      return (true);
    } else
      ntop->getTrace()->traceEvent(TRACE_INFO, "Unable to open %s: %s",
                                   pcap_ifaces[iface_id], pcap_error_buffer);

    sleep(1);
  }

  Utils::dropWriteCapabilities();

  return (false);
}

/* **************************************************** */

void PcapInterface::sendTermination() {
  for (u_int8_t i = 0; i < get_num_ifaces(); i++) {
    if (pcap_handle[i]) pcap_breakloop(pcap_handle[i]);
  }
}

/* **************************************************** */

#ifdef TRACE
static u_int32_t num_pkts = 0;
#endif

bool PcapInterface::processNextPacket(pcap_t* pd, int32_t if_index,
                                      int datalink_type) {
  const u_char* pkt;
  struct pcap_pkthdr* hdr;
  int rc;

  if ((rc = pcap_next_ex(pd, &hdr, &pkt)) > 0) {
    if (ntop->getPrefs()->doReforgeTimestamps()) gettimeofday(&hdr->ts, NULL);

    if (reproducePcapOriginalSpeed()) {
      struct timeval now;

      gettimeofday(&now, NULL);

      if (firstPktTS.tv_sec == 0) {
        startTS = now;
        firstPktTS = hdr->ts;
      } else {
        u_int32_t packetTimeDelta = Utils::msTimevalDiff(&hdr->ts, &firstPktTS);
        u_int32_t fromStartTimeDelta = Utils::msTimevalDiff(&now, &startTS);

        if (packetTimeDelta > fromStartTimeDelta) {
          u_int32_t sleepMs = packetTimeDelta - fromStartTimeDelta;

          ntop->getTrace()->traceEvent(TRACE_DEBUG, "Sleeping %.3f sec",
                                       ((float)(sleepMs)) / 1000);

          _usleep(sleepMs * 1000);

          /* Recompute after sleep */
          gettimeofday(&now, NULL);
        }
      }

      hdr->ts = now;
    }

    if ((pkt != NULL) && (hdr->caplen > 0)) {
      u_int16_t p;
      Host *srcHost = NULL, *dstHost = NULL;
      Flow* flow = NULL;

#ifdef WIN32
      /*
        For some unknown reason, on Windows winpcap
        gets crazy with specific packets and so ntopng
        crashes. Copying the packet memory onto a local buffer
        prevents that, as specified in
        https://github.com/ntop/ntopng/issues/194
      */
      u_char pkt_copy[1600];
      struct pcap_pkthdr hdr_copy;

      memcpy(&hdr_copy, hdr, sizeof(hdr_copy));
      hdr_copy.len = min(hdr->len, sizeof(pkt_copy) - 1);
      hdr_copy.caplen = min(hdr_copy.len, hdr_copy.caplen);
      memcpy(pkt_copy, pkt, hdr_copy.len);
      dissectPacket(if_index, DUMMY_BRIDGE_INTERFACE_ID, datalink_type,
                    true /* ingress - TODO: see if we pass the real
                            packet direction */
                    ,
                    NULL, &hdr_copy, (const u_char*)pkt_copy, &p, &srcHost,
                    &dstHost, &flow);
#else
      bool has_proc = false, proc_on_src = false;
      u_int32_t proc_pid = 0;
      char proc_name[PKTAP_COMM_LEN + 1] = {0};

      if (datalink_type == DLT_PKTAP && hdr->caplen >= PKTAP_MIN_LEN) {
        u_int32_t pktap_len, flags;
        int32_t pid;

        memcpy(&pktap_len, pkt + PKTAP_LEN_OFFSET, sizeof(pktap_len));
        memcpy(&datalink_type, pkt + PKTAP_DLT_OFFSET, sizeof(u_int32_t));
        memcpy(&flags, pkt + PKTAP_FLAGS_OFFSET, sizeof(flags));
        memcpy(&pid, pkt + PKTAP_PID_OFFSET, sizeof(pid));
        memcpy(proc_name, pkt + PKTAP_COMM_OFFSET, PKTAP_COMM_LEN);

        if (pktap_len < PKTAP_MIN_LEN || pktap_len >= hdr->caplen ||
            pktap_len > hdr->len)
          return (true); /* Malformed header */

        has_proc = pid > 0, proc_pid = pid;
        proc_on_src = (flags & PKTAP_FLAG_DIR_OUT) != 0;
        pkt += pktap_len, hdr->caplen -= pktap_len, hdr->len -= pktap_len;
      }

      hdr->caplen = min_val(hdr->caplen, getMTU());

      dissectPacket(if_index, DUMMY_BRIDGE_INTERFACE_ID, datalink_type,
                    true /* ingress - TODO: see if we pass the real
                            packet direction */
                    ,
                    NULL, hdr, pkt, &p, &srcHost, &dstHost, &flow);

      if (flow && !flow->getClientProcessInfo() &&
          !flow->getServerProcessInfo()) {
        if (has_proc) {
          Host* proc_host = proc_on_src ? srcHost : dstHost;

          Utils::setFlowProcess(flow, proc_host == flow->get_cli_host(), proc_pid,
                         proc_name);
        }
#ifdef __linux__
        else if (ntop->getPrefs()->is_flow_process_lookup_enabled() &&
                 flow->get_packets() <= 5 /* Socket may not exist yet */ &&
                 (flow->get_protocol() == IPPROTO_TCP ||
                  flow->get_protocol() == IPPROTO_UDP))
          Utils::setFlowProcessFromProc(flow);
#endif
      }
#endif
    } else {
      incStats(true /* ingressPacket */, hdr->ts.tv_sec, 0,
               NDPI_PROTOCOL_UNKNOWN, NDPI_PROTOCOL_CATEGORY_UNSPECIFIED, 0,
               hdr->len, 1, NULL, NULL);
    }
  } else if (rc < 0) {
    if (read_from_pcap_dump()) {
      set_read_from_pcap_dump_done();
      return (false);
    }
  } else {
    /* No packet received before the timeout */
    purgeIdle(time(NULL));
  }

#ifdef TRACE
  if (++num_pkts != ethStats.getNumPackets())
    ntop->getTrace()->traceEvent(TRACE_ERROR, "Received %u / processed %u",
                                 num_pkts, ethStats.getNumPackets());
#endif

  return (true);
}

/* *********************************************** */

static int alphasort_case_insensitive(const struct dirent** a,
                                      const struct dirent** b) {
  return (strcasecmp((*(const struct dirent**)a)->d_name,
                     (*(const struct dirent**)b)->d_name));
}

/* **************************************************** */

bool PcapInterface::loadPcapFilesFromDir() {
#ifdef WIN32
  return (false);
#else
  int fnum;
  struct dirent** pent;
  const char* pcap_extn = ".pcap";

  ntop->getTrace()->traceEvent(TRACE_INFO, "Scanning %s", ifname);

  fnum = scandir(ifname, &pent, NULL, alphasort_case_insensitive);

  if (fnum <= 0) {
    return (0);
  } else {
    int i;

    for (i = 0; i < fnum; i++) {
      char buf[600];
      struct stat st;
      struct dirent* dp = pent[i];

      snprintf(buf, sizeof(buf) - 1, "%s/%s", ifname, dp->d_name);

      if (dp->d_name[0] != '.') {
        if (strcmp(&dp->d_name[strlen(dp->d_name) - strlen(pcap_extn)],
                   pcap_extn) == 0) {
          pcap_files_queue.push_back(std::string(buf));
        } else if (stat(buf, &st) == 0 /* OK */) {
          ntop->getTrace()->traceEvent(
              TRACE_INFO, "Skipping file %s: invalid extension", dp->d_name);
        } else {
          ntop->getTrace()->traceEvent(TRACE_NORMAL, "Skipping file %s",
                                       dp->d_name);
        }
      }

      free(dp);
    } /* for() */

    free(pent);
  }

  return (pcap_files_queue.size() > 0 ? true : false);
#endif
}

#endif /* HAVE_NEDGE */
