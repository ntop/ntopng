/*
 *
 * (C) 2019-26 - ntop.org
 *
 * This code is proprietary code subject to the terms and conditions
 * defined in LICENSE file which is part of this source code package.
 *
 */

#include "ntop_includes.h"

#ifdef HAVE_ZMQ
#ifndef HAVE_NEDGE

/* *********************************************************** */

/**
 * Constructor: initializes ZMQ sockets.
 * @param endpoint The ZMQ endpoint.
 */
ZMQPublisher::ZMQPublisher(char* endpoint) {
  int64_t max_msg_size = MAX_ZMQ_PUBLISHER_IN_MSG_LEN;

  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[new] %s", __FILE__);

  server_secret_key[0] = '\0';
  server_public_key[0] = '\0';

  ntop->getTrace()->traceEvent(TRACE_INFO, "Initializing ZMQPublisher with %s",
                               endpoint);

  if (endpoint == NULL) throw("NULL endpoint");

  context = zmq_ctx_new();

  if (context == NULL) {
    ntop->getTrace()->traceEvent(
        TRACE_ERROR, "Unable to initialize ZMQ %s (context)", endpoint);
    throw "Unable to initialize ZMQ (context)";
  }

  /* ntopng publish events to remote collectors (probes) */
  pub_socket = zmq_socket(context, ZMQ_PUB);

  if (pub_socket == NULL) {
    ntop->getTrace()->traceEvent(
        TRACE_ERROR, "Unable to initialize ZMQ %s (pub_socket)", endpoint);
    throw "Unable to initialize ZMQ (pub_socket)";
  }

  if (!ntop->getPrefs()->is_zmq_encryption_disabled()) {
#if ZMQ_VERSION >= ZMQ_MAKE_VERSION(4, 1, 0)
    /* Same default as the ZMQ collector: subscribers (nEdge Lite) always
       encrypt, with the default key when none is configured */
    const char* secret_key = DEFAULT_ZMQ_ENCRYPTION_PRIV_KEY;

    if (ntop->getPrefs()->is_zmq_encryption_enabled()) {
      if (ntop->getPrefs()->get_zmq_encryption_priv_key() == NULL)
        ZMQUtils::generateEncryptionKeys();

      secret_key = ZMQUtils::findEncryptionKeys(
          server_public_key, server_secret_key, sizeof(server_public_key),
          sizeof(server_secret_key));
    }

    /* Never fall back to cleartext, or to accepting any client */
    if ((secret_key == NULL) ||
        (ZMQUtils::setServerEncryptionKeys(pub_socket, secret_key) < 0) ||
        !ZMQUtils::startAuthenticator(context)) {
      zmq_close(pub_socket);
      zmq_ctx_destroy(context);
      throw "Unable to set ZMQ encryption";
    }
#else
    ntop->getTrace()->traceEvent(
        TRACE_ERROR,
        "Unable to enable ZMQ CURVE encryption, ZMQ >= 4.1 is required");
#endif
  }

  /*
    Subscribers only send the topics they subscribe to: do not accept (and
    queue) messages of arbitrary size from them.
    NOTE: this must be set before zmq_bind() to be effective.
  */
  if (zmq_setsockopt(pub_socket, ZMQ_MAXMSGSIZE, &max_msg_size,
                     sizeof(max_msg_size)) != 0)
    ntop->getTrace()->traceEvent(TRACE_ERROR,
                                 "Unable to set ZMQ max message size");

  if (zmq_bind(pub_socket, endpoint) != 0) {
    zmq_close(pub_socket);
    zmq_ctx_destroy(context);
    ntop->getTrace()->traceEvent(
        TRACE_ERROR, "Unable to connect to ZMQ endpoint %s", endpoint);
    throw("Unable to connect to the specified ZMQ endpoint");
  }

  if (strncmp(endpoint, (char*)"tcp://", 6) == 0) {
    /* TCP socket optimizations */
    ZMQUtils::setKeepalive(pub_socket);
  }
};

/* *********************************************************** */

/**
 * Destructor.
 */
ZMQPublisher::~ZMQPublisher() {
  zmq_close(pub_socket);
  zmq_ctx_destroy(context);
}

/* *********************************************************** */

/**
 * Processes what subscribers have sent (subscriptions, disconnections).
 * libzmq queues it in memory and handles it (releasing that memory) only
 * inside a call on the socket: as nothing is called on this socket until
 * there is a message to publish, this must be called periodically.
 * Reading ZMQ_EVENTS does that without sending or receiving anything.
 */
void ZMQPublisher::runHousekeepingTasks() {
  int events;
  size_t len = sizeof(events);

  m.lock(__FILE__, __LINE__);
  zmq_getsockopt(pub_socket, ZMQ_EVENTS, &events, &len);
  m.unlock(__FILE__, __LINE__);
}

/* *********************************************************** */

/**
 * Sends a message on ZMQ, encoding and compressing it.
 * @param str The message.
 */
bool ZMQPublisher::sendMessage(const char* topic, char* str) {
  struct zmq_msg_hdr_v1 msg_hdr;
  int len = strlen(str), rc;
#ifdef HAVE_ZLIB
  char* compressed;
#endif

  ntop->getTrace()->traceEvent(TRACE_INFO, "Sending msg on topic '%s' [%s]",
                               topic, str);

  snprintf(msg_hdr.url, sizeof(msg_hdr.url), "%s", topic);

#ifdef HAVE_ZLIB
  if ((compressed = (char*)malloc(len + 16)) != NULL) {
    uLongf complen = len + 14;
    int err;

    if ((err = compress((Byte*)&compressed[1], &complen, (Byte*)str, len)) !=
        Z_OK) {
      ntop->getTrace()->traceEvent(TRACE_ERROR, "compress error [%d][%s]", err,
                                   str);
      /* Continue with plain json */
    } else {
      // ntop->getTrace()->traceEvent(TRACE_ERROR, "%u -> %u [%d %%]", len,
      // complen, 100-((100*complen)/len));
      bool ret;

      compressed[0] = 0; /* 1st byte = 0 means compressed */
      msg_hdr.version = 0, msg_hdr.size = complen + 1;
      m.lock(__FILE__, __LINE__);
      err = zmq_send(pub_socket, &msg_hdr, sizeof(msg_hdr), ZMQ_SNDMORE);
      if (err >= 0) err = zmq_send(pub_socket, compressed, msg_hdr.size, 0);
      m.unlock(__FILE__, __LINE__);

      if (err >= 0) {
        ntop->getTrace()->traceEvent(TRACE_INFO, "[ZMQ] OK [len: %u]",
                                     msg_hdr.size);
        ret = true;
      } else {
        ntop->getTrace()->traceEvent(TRACE_WARNING, "zmq_send error %d [%d]",
                                     err, errno);
        ret = false;
      }

      free(compressed);
      return (ret);
    }
  }
#endif

  msg_hdr.version = 0, msg_hdr.size = len;
  m.lock(__FILE__, __LINE__);
  rc = zmq_send(pub_socket, &msg_hdr, sizeof(msg_hdr), ZMQ_SNDMORE);
  rc = zmq_send(pub_socket, str, msg_hdr.size, 0);
  m.unlock(__FILE__, __LINE__);

  if (rc <= 0)
    ntop->getTrace()->traceEvent(TRACE_WARNING, "[ZMQ] rc=%d - errno=%d/%s", rc,
                                 errno, strerror(errno));
  else
    ntop->getTrace()->traceEvent(TRACE_INFO, "[ZMQ] OK [len: %u]",
                                 msg_hdr.size);

  return ((rc == -1) ? false : true);
}

#endif /* HAVE_NEDGE */
#endif
