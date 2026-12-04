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

#ifdef HAVE_ZMQ
#ifndef HAVE_NEDGE

// #define DEBUG_ZMQ_MSGID
// #define DEBUG_PROBES

/* **************************************************** */

ZMQCollectorInterface::ZMQCollectorInterface(const char* _endpoint)
    : ZMQParserInterface(_endpoint) {
  char *tmp, *e, *t;
  const char** topics = Utils::getMessagingTopics();

  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[new] %s", __FILE__);

  num_subscribers = 0;
  zmq_decompress_buf = NULL;
  server_secret_key[0] = '\0';
  server_public_key[0] = '\0';
  using_default_encryption_key = false;
  monitor_publishers = ntop->getPrefs()->shutdownWhenDone();
  publishers_connected = false;
  num_connected_publishers = 0;
  publishers_done = false;

  context = zmq_ctx_new();

  if ((tmp = strdup(_endpoint)) == NULL) throw("Out of memory");

  is_collector = false;

  e = strtok_r(tmp, ",", &t);
  while (e != NULL) {
    int l = strlen(e) - 1, val;
    char last_char = e[l];

    /* Replace zmq:// with tcp:// */
    if (strncmp(e, "zmq", 3) == 0) e[0] = 't', e[1] = 'c', e[2] = 'p';

    if (num_subscribers == MAX_ZMQ_SUBSCRIBERS) {
      ntop->getTrace()->traceEvent(
          TRACE_ERROR,
          "Too many endpoints defined %u: skipping those in excess",
          num_subscribers);
      break;
    }

    subscriber[num_subscribers].socket = zmq_socket(context, ZMQ_SUB);

    if (subscriber[num_subscribers].socket == NULL)
      ntop->getTrace()->traceEvent(TRACE_ERROR, "Unable to create ZMQ socket");

    if (ntop->getPrefs()->is_zmq_encryption_disabled()) {
      /*
        Encryption explicitly disabled by the user: do not even use the default key
        to accept cleartext messages from old probes deployed before introducing
        encryption by default.
      */
      ntop->getTrace()->traceEvent(
          TRACE_WARNING,
          "ZMQ encryption has been explicitly disabled: cleartext ZMQ "
          "messages will be accepted");
    } else {
#if ZMQ_VERSION >= ZMQ_MAKE_VERSION(4, 1, 0)
      const char* secret_key;

      if (ntop->getPrefs()->is_zmq_encryption_enabled()) {
        /* Encryption explicitly configured by the user */
        if (ntop->getPrefs()->get_zmq_encryption_priv_key() == NULL)
          ZMQUtils::generateEncryptionKeys();

        secret_key = findInterfaceEncryptionKeys(
            server_public_key, server_secret_key, sizeof(server_public_key),
            sizeof(server_secret_key));
      } else {
        /*
          Encryption not configured: use the default key so that cleartext
          messages are not accepted (a toast will warn the user to configure a key)
        */
        snprintf(server_public_key, sizeof(server_public_key), "%s",
                 DEFAULT_ZMQ_ENCRYPTION_PUB_KEY);
        snprintf(server_secret_key, sizeof(server_secret_key), "%s",
                 DEFAULT_ZMQ_ENCRYPTION_PRIV_KEY);
        secret_key = server_secret_key;
        using_default_encryption_key = true;
      }

      if (secret_key != NULL) {
        if (ZMQUtils::setServerEncryptionKeys(
                subscriber[num_subscribers].socket, secret_key) != 0)
          throw("Unable set ZMQ encryption");
      } else {
        ntop->getTrace()->traceEvent(TRACE_ERROR, "Unable to find ZMQ encryption keys");
        throw("Unable to find ZMQ encryption keys");
      }
#else
      ntop->getTrace()->traceEvent(
          TRACE_ERROR,
          "Unable to enable ZMQ CURVE encryption, ZMQ >= 4.1 is required");
      throw("ZMQ >= 4.1 is required to enable mandatory ZMQ CURVE encryption");
#endif
    }

    val = 8388608; /* 8M default: cat /proc/sys/net/core/rmem_max */
    if (zmq_setsockopt(subscriber[num_subscribers].socket, ZMQ_RCVBUF, &val,
                       sizeof(val)) != 0)
      ntop->getTrace()->traceEvent(TRACE_ERROR,
                                   "Unable to enlarge ZMQ buffer size");

    if (!strncmp(e, (char*)"tcp://", 6)) {
      /* TCP socket optimizations */
      ZMQUtils::setKeepalive(subscriber[num_subscribers].socket);
    }

    if (last_char == 'c') is_collector = true, e[l] = '\0';

    if(strchr(e, '[' /* IPv6 address tcp://[::1]:1234 */) != NULL) {
      /* Enable IPv6 support */
      int ipv6 = 1;
      int rc = zmq_setsockopt(subscriber[num_subscribers].socket, ZMQ_IPV6, &ipv6, sizeof(int));

      if(rc != 0)
	ntop->getTrace()->traceEvent(TRACE_ERROR, "Unable to enable IPv6 support with ZMQ");
    }

    /* Before bind/connect, not to miss the first connection */
    subscriber[num_subscribers].monitor =
        monitor_publishers
            ? createMonitor(subscriber[num_subscribers].socket, num_subscribers)
            : NULL;

    if (is_collector) {
      if (zmq_bind(subscriber[num_subscribers].socket, e) != 0) {
        if (subscriber[num_subscribers].monitor)
          zmq_close(subscriber[num_subscribers].monitor);
        zmq_close(subscriber[num_subscribers].socket);
        zmq_ctx_destroy(context);
        ntop->getTrace()->traceEvent(
				     TRACE_ERROR,
				     "Unable to bind to ZMQ endpoint %s [collector]: %s (%d)", e,
				     strerror(errno), errno);
        free(tmp);
        throw("Unable to bind to the specified ZMQ endpoint");
      }
    } else {
      if (zmq_connect(subscriber[num_subscribers].socket, e) != 0) {
        if (subscriber[num_subscribers].monitor)
          zmq_close(subscriber[num_subscribers].monitor);
        zmq_close(subscriber[num_subscribers].socket);
        zmq_ctx_destroy(context);
        ntop->getTrace()->traceEvent(
            TRACE_ERROR,
            "Unable to connect to ZMQ endpoint %s [probe]: %s (%d)", e,
            strerror(errno), errno);
        free(tmp);
        throw("Unable to connect to the specified ZMQ endpoint");
      }
    }

    for (int i = 0; topics[i] != NULL; i++) {
      if (zmq_setsockopt(subscriber[num_subscribers].socket, ZMQ_SUBSCRIBE,
                         topics[i], strlen(topics[i])) != 0) {
        if (subscriber[num_subscribers].monitor)
          zmq_close(subscriber[num_subscribers].monitor);
        zmq_close(subscriber[num_subscribers].socket);
        zmq_ctx_destroy(context);
        ntop->getTrace()->traceEvent(
            TRACE_ERROR, "Unable to connect to subscribe to topic %s",
            topics[i]);
        free(tmp);
        throw("Unable to subscribe to the specified ZMQ endpoint");
      }
    }

    subscriber[num_subscribers].endpoint = strdup(e);

    num_subscribers++;

    e = strtok_r(NULL, ",", &t);
  }

  free(tmp);
}

/* **************************************************** */

ZMQCollectorInterface::~ZMQCollectorInterface() {
  std::unordered_map<u_int32_t, zmq_probe*>::iterator p;

#ifdef INTERFACE_PROFILING
  u_int64_t n = recvStats.num_flows;

  if (n > 0) {
    for (u_int i = 0; i < INTERFACE_PROFILING_NUM_SECTIONS; i++) {
      if (INTERFACE_PROFILING_SECTION_LABEL(i) != NULL)
        ntop->getTrace()->traceEvent(
            TRACE_NORMAL, "[PROFILING] Section #%d '%s': AVG %llu ticks", i,
            INTERFACE_PROFILING_SECTION_LABEL(i),
            INTERFACE_PROFILING_SECTION_AVG(i, n));
      ntop->getTrace()->traceEvent(TRACE_NORMAL,
                                   "[PROFILING] Section #%d '%s': %llu ticks",
                                   i, INTERFACE_PROFILING_SECTION_LABEL(i),
                                   INTERFACE_PROFILING_SECTION_TICKS(i));
    }
  }
#endif

  if (zmq_decompress_buf) free(zmq_decompress_buf);

  for (int i = 0; i < num_subscribers; i++) {
    if (subscriber[i].endpoint) free(subscriber[i].endpoint);
    if (subscriber[i].monitor) zmq_close(subscriber[i].monitor);
    zmq_close(subscriber[i].socket);
  }

  for (p = active_probes.begin(); p != active_probes.end(); p++) {
    zmq_probe* probe = p->second;

    free(probe);
  }

  zmq_ctx_destroy(context);
}

/* **************************************************** */

#if ZMQ_VERSION >= ZMQ_MAKE_VERSION(4, 1, 0)
char* ZMQCollectorInterface::findInterfaceEncryptionKeys(char* public_key,
                                                         char* secret_key,
                                                         int public_key_len,
                                                         int secret_key_len) {
  char public_key_path[PATH_MAX], secret_key_path[PATH_MAX];
  bool rc = false;

  /* Keys from interface datadir (backward compatibility) */
  if (!ntop->getPrefs()->get_zmq_encryption_priv_key()) {
    snprintf(public_key_path, sizeof(public_key_path), "%s/%d/key.pub",
             ntop->get_working_dir(), get_id());
    snprintf(secret_key_path, sizeof(secret_key_path), "%s/%d/key.priv",
             ntop->get_working_dir(), get_id());
    rc = ZMQUtils::readEncryptionKeysFromFile(public_key_path, secret_key_path,
                                              public_key, secret_key,
                                              public_key_len, secret_key_len);
  }

  if (!rc) {
    /* Keys from option or datadir */
    return ZMQUtils::findEncryptionKeys(public_key, secret_key, public_key_len,
                                        secret_key_len);
  }

  return secret_key;
}
#endif

/* **************************************************** */

void ZMQCollectorInterface::checkIdleProbes(time_t now) {
  std::unordered_map<u_int32_t, zmq_probe*>::iterator p;

  /* Loop through active flows to find idle ones to be removed */
  for (p = active_probes.begin(); p != active_probes.end();) {
    zmq_probe* probe = p->second;

    if (now > probe->last_seen + ZMQ_PROBE_EXPIRATION_TIME) {
      // ntop->getTrace()->traceEvent(TRACE_NORMAL, "Check Idle Probes - expired
      // probe removed");
      active_probes.erase(p++); /* expired found - remove */
      decNumActiveProbes();
      free(probe);
    } else
      p++;
  }
}

/* **************************************************** */

/*
  Monitor the connections of socket: the events are read from a PAIR socket
  connected to the monitor endpoint. On error --shutdown-when-done does not wait
  for the collection, as without the events it cannot tell when it is over.
*/
void* ZMQCollectorInterface::createMonitor(void* socket,
                                           u_int16_t subscriber_id) {
  char monitor_endpoint[64];
  void* monitor;

  snprintf(monitor_endpoint, sizeof(monitor_endpoint), "inproc://monitor-%u",
           subscriber_id);

  if (zmq_socket_monitor(socket, monitor_endpoint,
                         ZMQ_EVENT_CONNECTED | ZMQ_EVENT_ACCEPTED |
                             ZMQ_EVENT_DISCONNECTED) != 0) {
    ntop->getTrace()->traceEvent(TRACE_ERROR,
                                 "Unable to monitor the ZMQ socket: %s",
                                 strerror(errno));
    monitor_publishers = false;
    return (NULL);
  }

  monitor = zmq_socket(context, ZMQ_PAIR);

  if ((monitor == NULL) || (zmq_connect(monitor, monitor_endpoint) != 0)) {
    ntop->getTrace()->traceEvent(TRACE_ERROR,
                                 "Unable to read the ZMQ socket events: %s",
                                 strerror(errno));
    if (monitor) zmq_close(monitor);
    monitor_publishers = false;
    return (NULL);
  }

  return (monitor);
}

/* **************************************************** */

/*
  Count the connected publishers. A monitor event has two frames: the event
  (16 bit id followed by a 32 bit value) and the endpoint.
*/
void ZMQCollectorInterface::readMonitorEvent(void* monitor) {
  zmq_msg_t event_msg, endpoint_msg;
  u_int16_t event;

  zmq_msg_init(&event_msg);
  zmq_msg_init(&endpoint_msg);

  if ((zmq_msg_recv(&event_msg, monitor, ZMQ_DONTWAIT) >= (int)sizeof(event)) &&
      (zmq_msg_recv(&endpoint_msg, monitor, 0) >= 0)) {
    memcpy(&event, zmq_msg_data(&event_msg), sizeof(event));

    if (event == ZMQ_EVENT_DISCONNECTED) {
      if (num_connected_publishers > 0) num_connected_publishers--;
    } else
      num_connected_publishers++, publishers_connected = true;

    ntop->getTrace()->traceEvent(
        TRACE_NORMAL, "ZMQ publisher %s [%.*s][connected publishers: %u]",
        (event == ZMQ_EVENT_DISCONNECTED) ? "disconnected" : "connected",
        (int)zmq_msg_size(&endpoint_msg), (char*)zmq_msg_data(&endpoint_msg),
        num_connected_publishers);
  }

  zmq_msg_close(&event_msg);
  zmq_msg_close(&endpoint_msg);
}

/* **************************************************** */

void ZMQCollectorInterface::collect_flows() {
  struct zmq_msg_hdr_v0 h0;
  struct zmq_msg_hdr_v1* h =
      (struct zmq_msg_hdr_v1*)&h0; /* NOTE: in network-byte-order format */
  char* zmq_payload = NULL;
  zmq_pollitem_t items[2 * MAX_ZMQ_SUBSCRIBERS /* sockets + monitors */];
  int num_items = 0;
  u_int32_t zmq_max_num_polls_before_purge = MAX_ZMQ_POLLS_BEFORE_PURGE;
  u_int32_t now = (u_int32_t)time(NULL);
  u_int32_t next_purge_idle = now + FLOW_PURGE_FREQUENCY;
  int rc, size;

  ntop->runTestPreScript();

  ntop->getTrace()->traceEvent(TRACE_NORMAL, "Collecting flows on %s", ifname);

  if ((zmq_payload = (char*)malloc(CONST_ZMQ_PAYLOAD_LEN +
                                   1 /* Leave a char for \0 */)) == NULL) {
    ntop->getTrace()->traceEvent(TRACE_ERROR, "Out of memory");
    return;
  }

  if (zmq_decompress_buf == NULL) {
    zmq_decompress_buf = (char*)malloc(MAX_ZMQ_FLOW_BUF + 1);
    if (zmq_decompress_buf == NULL) {
      ntop->getTrace()->traceEvent(TRACE_ERROR, "Out of memory");
      free(zmq_payload);
      return;
    }
  }

  for (int i = 0; i < num_subscribers; i++, num_items++)
    items[num_items].socket = subscriber[i].socket, items[num_items].fd = 0,
    items[num_items].events = ZMQ_POLLIN, items[num_items].revents = 0;

  /* The monitors follow the sockets */
  if (monitor_publishers) {
    for (int i = 0; i < num_subscribers; i++, num_items++)
      items[num_items].socket = subscriber[i].monitor, items[num_items].fd = 0,
      items[num_items].events = ZMQ_POLLIN, items[num_items].revents = 0;
  }

  while (isRunning()) {
    /* Check if State has been switched from Active to Paused from the interface
     * page */
    while (idle()) {
      now = (u_int32_t)time(NULL);
      purgeIdle(now);
      sleep(1);

      if (ntop->getGlobals()->isShutdown()) {
        ntop->getTrace()->traceEvent(
            TRACE_NORMAL,
            "Flow collection on %s is over: ntop is shutting down", ifname);
        free(zmq_payload);
        return;
      }
    }

    /* Poll ZMQ sockets for new messages */
    do {
      for (int i = 0; i < num_items; i++) items[i].revents = 0;

      rc = zmq_poll(items, num_items, MAX_ZMQ_POLL_WAIT_MS);

      now = (u_int32_t)time(NULL);
      zmq_max_num_polls_before_purge--;

      if (rc < 0 || !isRunning()) {
        if (zmq_payload) free(zmq_payload);
        ntop->getTrace()->traceEvent(
            TRACE_NORMAL,
            "Flow collection is over on %s: ntop is shutting down", ifname);
        return;
      }

      /* Housekeeping (on no messages or on timeout) */
      if ((rc == 0) || (now >= next_purge_idle) ||
          (zmq_max_num_polls_before_purge == 0)) {
        checkIdleProbes(now);
        purgeIdle(now);
        next_purge_idle = now + FLOW_PURGE_FREQUENCY;
        zmq_max_num_polls_before_purge = MAX_ZMQ_POLLS_BEFORE_PURGE;
      }

      /* Nothing left to read after the last publisher disconnected: the
       * messages it sent before closing can be read after the disconnection
       * event, which comes from another socket */
      if ((rc == 0) && monitor_publishers && publishers_connected &&
          (num_connected_publishers == 0) && !publishers_done) {
        /* Flow-end housekeeping as for pcap files, also on the sub-interfaces
         * whose flows are filled by this thread */
        runFlowEndHousekeeping();

        for (std::map<u_int64_t, NetworkInterface*>::iterator it =
                 flowHashing.begin();
             it != flowHashing.end(); ++it)
          it->second->runFlowEndHousekeeping();

        publishers_done = true;
        ntop->getTrace()->traceEvent(
            TRACE_NORMAL,
            "Flow collection on %s is done: the publishers disconnected",
            ifname);
      }
    } while (rc == 0);

    for (int i = num_subscribers; i < num_items; i++) {
      if (items[i].revents & ZMQ_POLLIN) readMonitorEvent(items[i].socket);
    }

    /* Receive messages */
    for (int subscriber_id = 0; subscriber_id < num_subscribers;
         subscriber_id++) {
      if (items[subscriber_id].revents & ZMQ_POLLIN) {
        u_int32_t msg_id = 0;
        u_int32_t source_id = 0;
        u_int32_t publisher_version = 0;
        // u_int32_t received_compressed_size = 0;
        u_int32_t received_uncompressed_size = 0;
        zmq_probe* probe = NULL;
        bool tlv_encoding = false;
        bool compressed = false;
        bool on_event_socket = false;
        bool check_clock_drift = true;

        size = zmq_recv(items[subscriber_id].socket, &h0, sizeof(h0),
                        ZMQ_DONTWAIT);

        if (size <= 0) {
          continue; /* error or no message (unexpected) */
        } else if (size == sizeof(struct zmq_msg_hdr_v0)) {
          /* Legacy version (msg_id = 0, source_id = 0) */
          publisher_version = h0.version;
        } else {
          /* safety checks */
          if ((size != sizeof(struct zmq_msg_hdr_v4) &&
               size != sizeof(struct zmq_msg_hdr_v2) &&
               size != sizeof(struct zmq_msg_hdr_v1)) ||
              h->version > ZMQ_MSG_VERSION) {
            ntop->getTrace()->traceEvent(
                TRACE_WARNING,
                "Unsupported publisher version: is your nProbe sender "
                "outdated? [%u][%u][%u][%u][%u]",
                size, sizeof(struct zmq_msg_hdr_v1), h->version,
                ZMQ_MSG_VERSION, ZMQ_COMPATIBILITY_MSG_VERSION);
            continue; /* skip message */
          }

          if (h->version == ZMQ_COMPATIBILITY_MSG_VERSION) {
            source_id = 0, msg_id = h->msg_id;  // host byte order
            publisher_version = h->version;
          } else if (size == sizeof(struct zmq_msg_hdr_v1)) {
            source_id = h->source_id, msg_id = ntohl(h->msg_id);
            publisher_version = h->version;
          } else if (size == sizeof(struct zmq_msg_hdr_v2)) {
            struct zmq_msg_hdr_v2* h2 = (struct zmq_msg_hdr_v2*)&h0;

            source_id = h2->source_id, msg_id = ntohl(h2->msg_id);
            publisher_version = h2->version;
          } else if ((h->version == ZMQ_MSG_VERSION) &&
                     (size == sizeof(struct zmq_msg_hdr_v4))) {
            struct zmq_msg_hdr_v4* h4 = (struct zmq_msg_hdr_v4*)&h0;
            u_int8_t flags = h4->flags;

            source_id = h4->source_id, msg_id = ntohl(h4->msg_id);
            publisher_version = h4->version;
            // received_compressed_size = ntohl(h4->compressed_size);
            received_uncompressed_size = ntohl(h4->uncompressed_size);

            if (flags & ZMQ_FLAG_IS_TLV) {
              flags &= ~ZMQ_FLAG_IS_TLV;
              tlv_encoding = true;
            }
            if (flags & ZMQ_FLAG_IS_COMPRESSED) {
              flags &= ~ZMQ_FLAG_IS_COMPRESSED;
              compressed = true;
            }
            if (flags & ZMQ_FLAG_EVENT_SOCKET) {
              flags &= ~ZMQ_FLAG_EVENT_SOCKET;
              on_event_socket = true;
            }
            if (flags) {
              ntop->getTrace()->traceEvent(
                  TRACE_WARNING,
                  "Unsupported ZMQ message flags (%u), likely your nProbe is "
                  "more recent than ntopng [%u][%u][%u][%u][%u]",
                  flags);
            }
          }
        }

#ifdef DEBUG_PROBES
        // ntop->getTrace()->traceEvent(TRACE_NORMAL, "[size: %u][source_id:
        // %u][topic: %s]", size, source_id, h->url);
#endif
	std::unordered_map<u_int32_t, zmq_probe*>::iterator it = active_probes.find(source_id);
        if (it != active_probes.end()) {
          /* Found - read last message ID for the current source ID */

          probe = it->second;

          if (!on_event_socket && probe->last_msg_id_set) {
            /* Check drops / rollback by using msg_id on data messages */

            // ntop->getTrace()->traceEvent(TRACE_NORMAL, "[subscriber_id:
            // %u][source_id: %u]"
            //			       "[msg_id: %u][last_msg_id: %u][lost:
            //%i]", 			       subscriber_id, source_id, msg_id, probe->last_msg_id, msg_id
            //- probe->last_msg_id - 1);

            if (msg_id == (probe->last_msg_id + 1)) {
              /* No drop */
            } else if (msg_id == probe->last_msg_id) {
              /* Same ID? Not expected */
            } else if (msg_id < probe->last_msg_id) {
              /* Start over (just reset last_msg_id) */
#ifdef DEBUG_ZMQ_MSGID
              ntop->getTrace()->traceEvent(
                  TRACE_NORMAL,
                  "ROLLBACK [%s][subscriber_id: %u][source_id: %u][msg_id: "
                  "%u][last: %u][tot msgs/drops: %u/%u]",
                  ifname, subscriber_id, source_id, msg_id,
                  probe->last_msg_id, recvStats.zmq_msg_rcvd,
                  recvStats.zmq_msg_drops);
#endif
            } else { /* msg_id > probe->last_msg_id + 1 (Drop!) */
                int32_t diff = msg_id - probe->last_msg_id; /* Delta: lost messages */

                if (now - ntop->getGlobals()->getStartTime() > 15 /* Ignore startup drops */)
                  recvStats.zmq_msg_drops += diff - 1; /* Increase msg drops */

                check_clock_drift = false;
#ifdef DEBUG_ZMQ_MSGID
                ntop->getTrace()->traceEvent(
                    TRACE_NORMAL,
                    "DROP [%s][subscriber_id: %u][source_id: %u][msg_id: "
                    "%u][last: %u][tot msgs/drops: %u/%u][drops: +%u]",
                    ifname, subscriber_id, source_id, msg_id,
                    probe->last_msg_id, recvStats.zmq_msg_rcvd,
                    recvStats.zmq_msg_drops, diff - 1);
#endif
            }
          }
        }

        if (recvStats.zmq_msg_drops > 0) {
          /*
            As soon as flows are stuck in buffer, it does not make
            sense to check the clock drift as flows can stay in
            cache for a while. So we use this trick to avoid
            silly clock drift errors that instead are not an error
          */
          check_clock_drift = false; /* So parseXXXX knowns that this message
                                        could be lost/OOO */
        }

        /*
          The zmq_recv() function shall return number of bytes in the message if
          successful. Note that the value can exceed the value of the len
          parameter in case the message was truncated. If not successful the
          function shall return -1 and set errno to one of the values defined
          below.
        */
        size = zmq_recv(items[subscriber_id].socket, zmq_payload,
                        CONST_ZMQ_PAYLOAD_LEN, 0);

        if (size > 0 && (u_int32_t)size > CONST_ZMQ_PAYLOAD_LEN) {
          ntop->getTrace()->traceEvent(
              TRACE_WARNING,
              "ZMQ message truncated? [size: %u][CONST_ZMQ_PAYLOAD_LEN: %u]",
              size, CONST_ZMQ_PAYLOAD_LEN);
        } else if (size > 0) {
          char* uncompressed = NULL;
          u_int uncompressed_len;

          recvStats.zmq_msg_rcvd++;

          zmq_payload[size] = '\0';

          if (publisher_version != ZMQ_MSG_VERSION) {
            /* Compatibility mode */

            if (publisher_version == ZMQ_MSG_VERSION_TLV)
              tlv_encoding = true;
            else if (zmq_payload[0] == 0)
              compressed = true;
          }

          if (compressed) {
            /* Compressed traffic (likely compressed JSON */
#ifdef HAVE_ZLIB
            int err;
            uLongf uLen;

            if (received_uncompressed_size ==
                0) /* Old nProbe: do the best to guess the size */
              uLen = uncompressed_len = MAX_ZMQ_FLOW_BUF; /* Compatibility mode: use full buffer */
            else {
              /* Guard against integer overflow: a malicious sender could set
                 uncompressed_size to UINT32_MAX causing +16 to wrap to ~15,
                 then malloc(16) would be followed by a multi-GB uncompress write. */
              if (received_uncompressed_size > MAX_ZMQ_FLOW_BUF) {
                ntop->getTrace()->traceEvent(
                    TRACE_WARNING,
                    "ZMQ: dropping message with oversized uncompressed_size claim "
                    "[%u > %u]",
                    received_uncompressed_size, MAX_ZMQ_FLOW_BUF);
                continue;
              }
              uLen = uncompressed_len =
                  received_uncompressed_size +
                  16; /* We know already the uncompressed size */

              /* zmq_decompress_buf is a fixed MAX_ZMQ_FLOW_BUF+1 byte buffer
                 and one byte is reserved for the trailing NUL, so the +16 slack
                 must not make us tell uncompress() the buffer is larger than it
                 is: with received_uncompressed_size == MAX_ZMQ_FLOW_BUF this
                 would otherwise write up to 15 bytes past the buffer. */
              if (uncompressed_len > MAX_ZMQ_FLOW_BUF)
                uLen = uncompressed_len = MAX_ZMQ_FLOW_BUF;
            }

            /* Reuse pre-allocated decompression buffer (MAX_ZMQ_FLOW_BUF+1 bytes) */
            uncompressed = zmq_decompress_buf;

            if (publisher_version ==
                ZMQ_MSG_VERSION /* struct zmq_msg_hdr_v4 */)
              err = uncompress((Bytef*)uncompressed, &uLen, (Bytef*)zmq_payload,
                               size);
            else
              err = uncompress((Bytef*)uncompressed, &uLen,
                               (Bytef*)&zmq_payload[1], size - 1);

            if (err != Z_OK) {
              ntop->getTrace()->traceEvent(
                  TRACE_ERROR,
                  "Uncompress error %d [topic: %s][version: %u][compressed "
                  "len: %u][max decompress len: %u]",
                  err, h->url, publisher_version, size, uncompressed_len);

              if (err == Z_BUF_ERROR)
                ntop->getTrace()->traceEvent(
                    TRACE_ERROR,
                    "Internal error: decompression buffer too short");

              continue;
            }

            uncompressed_len = uLen, uncompressed[uLen] = '\0';
#else
            static bool once = false;

            if (!once)
              ntop->getTrace()->traceEvent(TRACE_ERROR,
                                           "Unable to uncompress ZMQ traffic: "
                                           "ntopng compiled without zlib"),
                  once = true;

            continue;
#endif
          } else { /* Uncompressed TLV or JSON string */
            uncompressed = zmq_payload, uncompressed_len = size;
          }

          if (ntop->getPrefs()->get_zmq_encryption_pwd())
            Utils::xor_encdec(
                (u_char*)uncompressed, uncompressed_len,
                (u_char*)ntop->getPrefs()->get_zmq_encryption_pwd());

#if 0
            ntop->getTrace()->traceEvent(TRACE_NORMAL, "[url: %s]", h->url);
            ntop->getTrace()->traceEvent(TRACE_NORMAL,
                                         "%s [msg_id=%u][url: %s]",
                                         uncompressed, msg_id, h->url);
#endif

          /* Allocate probe info if it's the first time we see it */
          if (probe == NULL) {
#ifdef DEBUG_PROBES
            ntop->getTrace()->traceEvent(
                TRACE_NORMAL, "Allocating new probe/source [source_id: %u]",
                source_id);
#endif

            probe = (zmq_probe*)calloc(1, sizeof(zmq_probe));

            if (probe != NULL) {
              active_probes[source_id] = probe;
              incNumActiveProbes();
            }
          }

          /* Store last message ID for the current source ID */
          if (probe != NULL) {
            if (!on_event_socket) {
              probe->last_msg_id = msg_id;
              probe->last_msg_id_set = true;
            }

            probe->last_seen = now;
          }

          /* Process the message */
          switch (h->url[0]) {
            case 'e': /* event */
              recvStats.num_events++;
              parseEvent(uncompressed, uncompressed_len, check_clock_drift,
                         this);
              break;

            case 'f': /* flow */
              if (tlv_encoding)
                recvStats.num_flows +=
                    parseTLVFlows(uncompressed, uncompressed_len, this);
#ifdef NTOPNG_PRO
              else if (ntop->getPro()->is_pro_edition()) {
                uncompressed[uncompressed_len] = '\0';
                recvStats.num_flows +=
                    parseJSONFlows(uncompressed, uncompressed_len);
              }
#endif
              break;

            case 'c': /* counter / custom-ie */
              if (h->url[1] == 'o') {
                /* counter */
                if (tlv_encoding)
                  parseTLVCounter(uncompressed, uncompressed_len);
                else
                  parseJSONCounter(uncompressed, uncompressed_len);

                recvStats.num_counters++;
              } else {
                /* custom-ie (JSON only) */

                parseJSONCustomIE(uncompressed, uncompressed_len);
              }
              break;

            case 't': /* template */
              recvStats.num_templates++;
              parseTemplate(uncompressed, uncompressed_len, this);
              break;

            case 'o': /* option */
              recvStats.num_options++;
              parseOption(uncompressed, uncompressed_len, this);
              break;

            case 'h': /* hello */
              recvStats.num_hello++;
              /* ntop->getTrace()->traceEvent(TRACE_NORMAL, "[HELLO] %s",
               * uncompressed); */
              ntop->askToRefreshIPSRules();
              break;

            case 'l': /* listening-ports */
              recvStats.num_listening_ports++;
              parseListeningPorts(uncompressed, uncompressed_len, this);
              break;

            case 's': /* snmp-ifaces */
              recvStats.num_snmp_interfaces++;
              parseSNMPIntefaces(uncompressed, uncompressed_len, this);
              break;
          }

            /* ntop->getTrace()->traceEvent(TRACE_INFO, "[%s] %s", h->url,
             * uncompressed); */

        } /* size > 0 */
      }
    } /* for */
  }

  ntop->getTrace()->traceEvent(TRACE_NORMAL, "Flow collection is over.");

  if (zmq_payload) free(zmq_payload);
}

/* **************************************************** */

static void* packetPollLoop(void* ptr) {
  ZMQCollectorInterface* iface = (ZMQCollectorInterface*)ptr;

  iface->setPollerThreadName();

  /* Wait until the initialization completes */
  while (iface->isStartingUp()) sleep(1);

  iface->collect_flows();
  return (NULL);
}

/* **************************************************** */

void ZMQCollectorInterface::startPacketPolling() {
  pthread_create(&pollLoop, NULL, packetPollLoop, (void*)this);
  pollLoopCreated = true;
  NetworkInterface::startPacketPolling();
}

/* **************************************************** */

bool ZMQCollectorInterface::set_packet_filter(char* filter) {
  ntop->getTrace()->traceEvent(
      TRACE_ERROR, "No filter can be set on a collector interface. Ignored %s",
      filter);
  return (false);
}

/* **************************************************** */

void ZMQCollectorInterface::lua(lua_State* vm, bool fullStats) {
  ZMQParserInterface::lua(vm, fullStats);

  if (strlen(server_public_key) > 0) {
    char* probe_key;
    char hex_key[83];

    probe_key = Utils::toHex(server_public_key, strlen(server_public_key),
                             hex_key, sizeof(hex_key));

    lua_newtable(vm);
    lua_push_str_table_entry(vm, "public_key", probe_key ? probe_key : "");
    lua_push_bool_table_entry(vm, "is_default_key", using_default_encryption_key);
    lua_pushstring(vm, "encryption");
    lua_insert(vm, -2);
    lua_settable(vm, -3);
  }
}

/* **************************************************** */

void ZMQCollectorInterface::purgeIdle(time_t when, bool force_idle,
                                      bool full_scan) {
  NetworkInterface::purgeIdle(when, force_idle, full_scan);

#ifdef NTOPNG_PRO
  flow_devices_stats->purgeIdleProbes(when);
#endif

  for (std::map<u_int64_t, NetworkInterface*>::iterator it = flowHashing.begin(); it != flowHashing.end(); ++it)
    it->second->purgeIdle(when, force_idle, full_scan);
}

#endif
#endif
