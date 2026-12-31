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

void ZMQUtils::setKeepalive(void* zmq_socket) {
  int val = DEFAULT_ZMQ_TCP_KEEPALIVE;

  if (zmq_setsockopt(zmq_socket, ZMQ_TCP_KEEPALIVE, &val, sizeof(val)) != 0)
    ntop->getTrace()->traceEvent(TRACE_ERROR, "Unable to set tcp keepalive");
  else
    ntop->getTrace()->traceEvent(TRACE_INFO, "TCP keepalive set");

  val = DEFAULT_ZMQ_TCP_KEEPALIVE_IDLE;
  if (zmq_setsockopt(zmq_socket, ZMQ_TCP_KEEPALIVE_IDLE, &val, sizeof(val)) !=
      0)
    ntop->getTrace()->traceEvent(
        TRACE_ERROR, "Unable to set tcp keepalive idle to %u seconds", val);
  else
    ntop->getTrace()->traceEvent(TRACE_INFO,
                                 "TCP keepalive idle set to %u seconds", val);

  val = DEFAULT_ZMQ_TCP_KEEPALIVE_CNT;
  if (zmq_setsockopt(zmq_socket, ZMQ_TCP_KEEPALIVE_CNT, &val, sizeof(val)) != 0)
    ntop->getTrace()->traceEvent(
        TRACE_ERROR, "Unable to set tcp keepalive count to %u", val);
  else
    ntop->getTrace()->traceEvent(TRACE_INFO, "TCP keepalive count set to %u",
                                 val);

  val = DEFAULT_ZMQ_TCP_KEEPALIVE_INTVL;
  if (zmq_setsockopt(zmq_socket, ZMQ_TCP_KEEPALIVE_INTVL, &val, sizeof(val)) !=
      0)
    ntop->getTrace()->traceEvent(
        TRACE_ERROR, "Unable to set tcp keepalive interval to %u seconds", val);
  else
    ntop->getTrace()->traceEvent(
        TRACE_INFO, "TCP keepalive interval set to %u seconds", val);
}

/* *********************************************************** */

/*
  By default libzmq reads in memory inbound frames of any size, including
  those sent by peers that have not (yet) completed the CURVE handshake.
  Messages larger than CONST_ZMQ_PAYLOAD_LEN are not handled by ntopng: let
  libzmq disconnect the peers announcing them instead of buffering them.
  The limit applies to the frame as seen on the wire, so leave some room for
  the CURVE encryption overhead.

  NOTE: to be called before zmq_bind() / zmq_connect()
*/
void ZMQUtils::setMaxMsgSize(void* zmq_socket) {
  int64_t val = CONST_ZMQ_PAYLOAD_LEN + 1024;

  if (zmq_setsockopt(zmq_socket, ZMQ_MAXMSGSIZE, &val, sizeof(val)) != 0)
    ntop->getTrace()->traceEvent(TRACE_ERROR,
                                 "Unable to set ZMQ max message size");
}

/* *********************************************************** */

#if ZMQ_VERSION >= ZMQ_MAKE_VERSION(4, 1, 0)

bool ZMQUtils::readEncryptionKeysFromFile(char* public_key_path,
                                          char* secret_key_path,
                                          char* public_key, char* secret_key,
                                          int public_key_len,
                                          int secret_key_len) {
  char *tmp_public_key = NULL, *tmp_secret_key = NULL;
  bool rc = false;

  ntop->fixPath(public_key_path);
  ntop->fixPath(secret_key_path);

  if (Utils::file_read(public_key_path, &tmp_public_key) > 0 &&
      Utils::file_read(secret_key_path, &tmp_secret_key) > 0) {
    memcpy(public_key, tmp_public_key, public_key_len - 1);
    memcpy(secret_key, tmp_secret_key, secret_key_len - 1);
    public_key[public_key_len - 1] = '\0';
    secret_key[secret_key_len - 1] = '\0';
    rc = true;
  }

  if (tmp_public_key != NULL) free(tmp_public_key);
  if (tmp_secret_key != NULL) free(tmp_secret_key);

  return rc;
}

/* **************************************************** */

void ZMQUtils::generateEncryptionKeys() {
  char public_key[41], secret_key[41];
  char public_key_path[PATH_MAX], secret_key_path[PATH_MAX];
  bool rc = -1;

  snprintf(public_key_path, sizeof(public_key_path), "%s/zmq-key.pub",
           ntop->get_working_dir());
  snprintf(secret_key_path, sizeof(secret_key_path), "%s/zmq-key.priv",
           ntop->get_working_dir());

  if (readEncryptionKeysFromFile(public_key_path, secret_key_path, public_key,
                                 secret_key, sizeof(public_key),
                                 sizeof(secret_key))) {
    /* Keys already on file */
    rc = 0;
  }

  if (rc != 0) {
    /* Keys not found, generate keys */
    rc = zmq_curve_keypair(public_key, secret_key);
    if (rc == 0) {
      Utils::file_write(public_key_path, public_key, strlen(public_key));
      Utils::file_write(secret_key_path, secret_key, strlen(secret_key));
    }
  }

  if (rc != 0)
    ntop->getTrace()->traceEvent(TRACE_ERROR,
                                 "Unable to generate ZMQ encryption keys");
}

/* **************************************************** */

char* ZMQUtils::findEncryptionKeys(char* public_key, char* secret_key,
                                   int public_key_len, int secret_key_len) {
  char public_key_path[PATH_MAX], secret_key_path[PATH_MAX];
  bool rc = false;

  /* Private key from option */
  if (ntop->getPrefs()->get_zmq_encryption_priv_key()) {
    strncpy(secret_key, ntop->getPrefs()->get_zmq_encryption_priv_key(),
            secret_key_len - 1);
    secret_key[secret_key_len - 1] = '\0';
    rc = true;
  }

  if (!rc) {
    /* Keys from datadir */
    snprintf(public_key_path, sizeof(public_key_path), "%s/zmq-key.pub",
             ntop->get_working_dir());
    snprintf(secret_key_path, sizeof(secret_key_path), "%s/zmq-key.priv",
             ntop->get_working_dir());
    rc =
        readEncryptionKeysFromFile(public_key_path, secret_key_path, public_key,
                                   secret_key, public_key_len, secret_key_len);
  }

  if (!rc) {
    ntop->getTrace()->traceEvent(TRACE_ERROR,
                                 "Unable to find ZMQ encryption keys");
    return NULL;
  }

  return secret_key;
}

/* *********************************************************** */

/*
  Searches the client key (hex, as logged by nEdge Lite) in the
  --zmq-authorized-keys file. The file is read at every connection (a few,
  never per message), so changes are applied without restarting ntopng.
*/
bool ZMQUtils::isAuthorizedKey(const char* hex_key, char* name,
                               u_int name_len) {
  char line[512], key[82], client_name[64];
  bool found = false;
  FILE* fd = fopen(ntop->getPrefs()->get_zmq_authorized_keys_path(), "r");

  if (fd == NULL) return (false);

  while (!found && (fgets(line, sizeof(line), fd) != NULL)) {
    client_name[0] = '\0';

    /* <key> <name>. Comments (#) and empty lines never match a key */
    if ((sscanf(line, "%81s %63s", key, client_name) >= 1) &&
        (strcasecmp(key, hex_key) == 0)) {
      snprintf(name, name_len, "%s", client_name);
      found = true;
    }
  }

  fclose(fd);

  return (found);
}

/* *********************************************************** */

/*
  ZAP server: libzmq asks here whether each new client can connect.
  Request:  version, request id, domain, address, identity, mechanism, key
  Reply:    version, request id, status code, status text, user id, metadata
*/
void* ZMQUtils::authenticatorLoop(void* zap_socket) {
  char frames[ZMQ_ZAP_NUM_FRAMES][ZMQ_ZAP_MAX_FRAME_LEN];
  std::set<std::string> rejected_keys; /* Logged in the last minute */
  time_t next_reset = 0;

  Utils::setThreadName("ntopng-zap");

  while (true) {
    int num_frames = 0, key_len = 0, more = 1;
    size_t more_len = sizeof(more);
    char z85_key[41] = {'\0'}, hex_key[81] = {'\0'}, name[64] = {'\0'};
    bool authorized = false;

    memset(frames, 0, sizeof(frames));

    while (more) {
      char skipped[1];
      bool store = (num_frames < ZMQ_ZAP_NUM_FRAMES);
      int len = zmq_recv(zap_socket, store ? frames[num_frames] : skipped,
                         store ? ZMQ_ZAP_MAX_FRAME_LEN - 1 : 0, 0);

      if (len < 0) {
        if (errno == EINTR) continue;

        /* ETERM: the owner of the context is destroying it, and waits for this
           socket to be closed */
        zmq_close(zap_socket);
        return (NULL);
      }

      key_len = len; /* The key is the last frame */
      num_frames++;
      zmq_getsockopt(zap_socket, ZMQ_RCVMORE, &more, &more_len);
    }

    if ((num_frames == ZMQ_ZAP_NUM_FRAMES) &&
        (strcmp(frames[5], "CURVE") == 0) && (key_len == ZMQ_CURVE_KEY_LEN) &&
        (zmq_z85_encode(z85_key, (u_int8_t*)frames[6], ZMQ_CURVE_KEY_LEN) !=
         NULL)) {
      Utils::toHex(z85_key, strlen(z85_key), hex_key, sizeof(hex_key));
      authorized = isAuthorizedKey(hex_key, name, sizeof(name));
    }

    if (authorized)
      ntop->getTrace()->traceEvent(TRACE_INFO,
                                   "ZMQ client %s [%s] authorized", name,
                                   frames[3]);
    else {
      time_t now = time(NULL);

      /* Rejected clients keep on trying: log each key once per minute */
      if (now >= next_reset) rejected_keys.clear(), next_reset = now + 60;

      if ((rejected_keys.size() < MAX_ZMQ_REJECTED_KEYS_LOG) &&
          rejected_keys.insert(hex_key).second)
        ntop->getTrace()->traceEvent(
            TRACE_WARNING, "ZMQ client %s rejected: key %s is not in %s",
            frames[3], hex_key,
            ntop->getPrefs()->get_zmq_authorized_keys_path());
    }

    zmq_send(zap_socket, "1.0", 3, ZMQ_SNDMORE);
    zmq_send(zap_socket, frames[1], strlen(frames[1]), ZMQ_SNDMORE);
    zmq_send(zap_socket, authorized ? "200" : "400", 3, ZMQ_SNDMORE);
    zmq_send(zap_socket, "", 0, ZMQ_SNDMORE);
    zmq_send(zap_socket, name, strlen(name), ZMQ_SNDMORE);
    zmq_send(zap_socket, "", 0, 0);
  }
}

/* *********************************************************** */

/*
  Checks the clients of all the (CURVE server) sockets of this context against
  --zmq-authorized-keys. To be called before zmq_bind(). Returns true also when
  the option is not used (any client is accepted). The caller must not go on
  when it fails: without this server libzmq accepts any client.
*/
bool ZMQUtils::startAuthenticator(void* context) {
  const char* keys_path = ntop->getPrefs()->get_zmq_authorized_keys_path();
  void* zap_socket;
  pthread_t thread;

  if (keys_path == NULL) return (true);

  if (access(keys_path, R_OK) != 0)
    ntop->getTrace()->traceEvent(
        TRACE_ERROR,
        "Unable to read %s [%s]: ZMQ clients are rejected until it is readable",
        keys_path, strerror(errno));

  zap_socket = zmq_socket(context, ZMQ_REP);

  if (zap_socket == NULL) return (false);

  if ((zmq_bind(zap_socket, ZMQ_ZAP_ENDPOINT) != 0) ||
      (pthread_create(&thread, NULL, authenticatorLoop, zap_socket) != 0)) {
    zmq_close(zap_socket);
    return (false);
  }

  /* It ends by itself when the context is destroyed */
  pthread_detach(thread);

  return (true);
}

/* *********************************************************** */

int ZMQUtils::setServerEncryptionKeys(void* zmq_socket,
                                      const char* secret_key) {
  int val = 1;

  if (strlen(secret_key) != 40) {
    ntop->getTrace()->traceEvent(
        TRACE_ERROR, "Bad ZMQ secret key len (%lu != 40)", strlen(secret_key));
    return -1;
  }

  if (zmq_setsockopt(zmq_socket, ZMQ_CURVE_SERVER, &val, sizeof(val)) != 0) {
    ntop->getTrace()->traceEvent(TRACE_ERROR, "Unable to set ZMQ_CURVE_SERVER");
    return -1;
  }

  if (zmq_setsockopt(zmq_socket, ZMQ_CURVE_SECRETKEY, secret_key, 41) != 0) {
    ntop->getTrace()->traceEvent(TRACE_ERROR,
                                 "Unable to set ZMQ_CURVE_SECRETKEY");
    return -1;
  }

  ntop->getTrace()->traceEvent(TRACE_INFO, "ZMQ CURVE encryption enabled");

  return 0;
}

/* *********************************************************** */

int ZMQUtils::setClientEncryptionKeys(void* zmq_socket,
                                      const char* server_public_key) {
  char client_public_key[41];
  char client_secret_key[41];
  int rc;

  rc = zmq_curve_keypair(client_public_key, client_secret_key);

  if (rc != 0) {
    ntop->getTrace()->traceEvent(TRACE_ERROR,
                                 "Error generating ZMQ client key pair");
    return (-3);
  }

  if (strlen(server_public_key) != 40) {
    ntop->getTrace()->traceEvent(
        TRACE_ERROR, "Bad ZMQ server public key size (%lu != 40) '%s'",
        strlen(server_public_key), server_public_key);
    return (-3);
  }

  rc = zmq_setsockopt(zmq_socket, ZMQ_CURVE_SERVERKEY, server_public_key,
                      strlen(server_public_key) + 1);

  if (rc != 0) {
    ntop->getTrace()->traceEvent(TRACE_ERROR,
                                 "Error setting ZMQ_CURVE_SERVERKEY = %s (%d)",
                                 server_public_key, errno);
    return (-3);
  }

  rc = zmq_setsockopt(zmq_socket, ZMQ_CURVE_PUBLICKEY, client_public_key,
                      strlen(client_public_key) + 1);

  if (rc != 0) {
    ntop->getTrace()->traceEvent(TRACE_ERROR,
                                 "Error setting ZMQ_CURVE_PUBLICKEY = %s",
                                 client_public_key);
    return (-3);
  }

  rc = zmq_setsockopt(zmq_socket, ZMQ_CURVE_SECRETKEY, client_secret_key,
                      strlen(client_secret_key) + 1);

  if (rc != 0) {
    ntop->getTrace()->traceEvent(TRACE_ERROR,
                                 "Error setting ZMQ_CURVE_SECRETKEY = %s",
                                 client_secret_key);
    return (-3);
  }

  return (0);
}

#endif

#endif /* HAVE_NEDGE */
#endif
