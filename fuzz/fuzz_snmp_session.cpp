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

/*
 * Fuzzer for the SNMP request/session side (OSS-Fuzz target).
 *
 * Threat model: polled SNMP devices are untrusted/spoofable network peers.
 * fuzz_snmp_response already covers ntopng's response varbind-to-Lua
 * conversion fed by hand-built PDUs; this target exercises the other half
 * - session creation (v1/v2c community and v3 USM security configuration),
 *   request PDU build and transmission, and the response collection event
 *   loop - by pointing the public send_snmpv1v2c_request /
 *   send_snmpv3_request / send_snmp_set_request / snmp_fetch_responses APIs
 *   at a loopback UDP agent owned by the harness ("127.0.0.1:<port>" is
 *   passed as the net-snmp peername). The harness answers every request
 *   datagram with fuzz bytes, so the net-snmp read path, the
 *   asynch_response() callback, timeouts and retries all run against
 *   attacker-controlled datagrams exactly like against a malicious agent.
 *
 * Input layout: byte 0 selects the operation (mod 9):
 *   0 v2c GET (session reuse)   1 v2c GETNEXT     2 v2c GETBULK
 *   3 v2c SET                   4 v2c GET (batch) 5 v3 noAuthNoPriv
 *   6 v3 authNoPriv/md5         7 v3 authPriv/sha+AES
 *   8 fetch-only (drain/timeout paths)
 * The remaining bytes up to the trailing 2-byte response length (LE16) are
 * NUL-separated fields: community, v3 security fields, OIDs and set values.
 * Session-referenced strings live in static storage because net-snmp keeps
 * the pointers. Batch mode pushes a session per request; a
 * FUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION-guarded teardown in
 * SNMP::snmp_fetch_responses() keeps campaigns bounded.
 *
 * Expected bug classes: buffer handling in community/USM/OID configuration,
 * request PDU construction, session lifecycle errors, and error paths on
 * hostile responses flowing through the real event loop.
 */

#include <fcntl.h>
#include <poll.h>
#include <sys/socket.h>
#include <unistd.h>

#include "ntop_includes.h"

#ifdef INCLUDE_ONEFILE
#include "onefile.cpp"
#endif

AfterShutdownAction afterShutdownAction = after_shutdown_nop;
NetworkInterface *iface;
constexpr const char *PROG_NAME = "ntopng";
static ndpi_protocol ndpiUnknownProtocol;

bool trace_new_delete = false;

static SNMP *snmp = NULL;
static int agent_sock = -1;
static char agent_addr[64]; /* "127.0.0.1:<port>", stable address */

/* net-snmp keeps pointers to these inside the session: static storage so
 * the addresses never change across iterations. */
#define SNMP_FUZZ_FIELD 96
#define SNMP_FUZZ_TOKENS 24
static char f_agent[SNMP_FUZZ_FIELD];
static char f_community[SNMP_FUZZ_FIELD] = "public";
static char f_level[SNMP_FUZZ_FIELD] = "noAuthNoPriv";
static char f_username[SNMP_FUZZ_FIELD] = "fuzzuser";
static char f_authproto[SNMP_FUZZ_FIELD] = "md5";
static char f_authpass[SNMP_FUZZ_FIELD] = "password1";
static char f_privproto[SNMP_FUZZ_FIELD] = "AES";
static char f_privpass[SNMP_FUZZ_FIELD] = "privpass1";
static char f_context[SNMP_FUZZ_FIELD];
static char f_oids[SNMP_MAX_NUM_OIDS][SNMP_FUZZ_FIELD];
static char f_values[SNMP_MAX_NUM_OIDS][SNMP_FUZZ_FIELD];
static char *oid_p[SNMP_MAX_NUM_OIDS];
static char *value_p[SNMP_MAX_NUM_OIDS];
static char value_types[SNMP_MAX_NUM_OIDS];

static void cleanup() {
  if (snmp) delete snmp;
  if (agent_sock >= 0) close(agent_sock);
  if (iface) delete iface;
  if (ntop) delete ntop;
}

/**
 * Set the CLI args for prefs.
 *
 * The function must be called like this:
 * setCLIArgs(Prefs *prefs, int params, const char * ...)
 */
static void setCLIArgs(Prefs *prefs, int params...) {
  if (params == 0) return;

  va_list args;
  va_start(args, params);

  // Get path of the binary itself. This is needed to get the absolute path of
  // the required directories
  char exePath[MAX_PATH + 1];
  ssize_t pathLen = readlink("/proc/self/exe", exePath, MAX_PATH);
  if (pathLen == -1) {
    std::cerr << "Error while crafting the command line. Failed to "
      "retrieve the absolute path of the executable."
      << std::endl;
    exit(1);
  } else {
    exePath[pathLen] = '\0';
    ssize_t len = pathLen;
    while (len > 0 && exePath[len] != '/') len--;
    if (len == 0) {
      std::cerr << "Error while crafting the command line. Relative "
"have been used."
<< std::endl;
      exit(1);
    }
    exePath[len] = '\0';
    pathLen = len;
  }

  // Create the new argv
  std::vector<char *> new_argv(params);
  for (int i = 0; i < params; ++i) {
    const char *opt = va_arg(args, const char *);

    if (!strstr(opt, "_PATH_")) {
      new_argv[i] = strdup(opt);
    } else {
      // size = pathLen + / + opt - _PATH_ + \0
      size_t size = pathLen + 1 + strlen(opt) - 6 + 1;
      new_argv[i] = (char *)malloc(size);
      int len = snprintf(new_argv[i], size, "%s/%s", exePath, opt + 6);
      if (len <= 0) {
std::cerr << "Error while crafting the command line. Wrong "
  "buffer size."
  << std::endl;
exit(1);
      }
    }
  }

  prefs->loadFromCLI(params, new_argv.data());

  // Free arguments
  for (int k = 0; k < params; ++k) free(new_argv[k]);

  va_end(args);
}

const ndpi_protocol getConstNdpiUnknownProtocol() {
  return((const ndpi_protocol)ndpiUnknownProtocol);
}

extern "C" int LLVMFuzzerInitialize(int *argc, char ***argv) {
  // Final cleanup
  atexit(cleanup);

  Prefs *prefs = NULL;
  struct sockaddr_in a;
  socklen_t alen = sizeof(a);

  if ((ntop = new (std::nothrow) Ntop(PROG_NAME)) == NULL) _exit(1);
  if ((prefs = new (std::nothrow) Prefs(ntop)) == NULL) _exit(1);

  ntop->getTrace()->set_trace_level(1);
  memset((void*)&ndpiUnknownProtocol, 0, sizeof(ndpiUnknownProtocol));

  setCLIArgs(prefs, 11, PROG_NAME, "-1", "_PATH_docs", "-2", "_PATH_scripts",
     "-3", "_PATH_scripts/callbacks", "-d", "_PATH_data-dir", "-t",
     "_PATH_install");

  ntop->registerPrefs(prefs, false);

  ntop->loadGeolocation();

  /* The SNMP session paths don't need an interface (same as
   * fuzz_snmp_response); the loopback agent below stands in for the
   * polled device. */
  snmp = new SNMP();

  if ((agent_sock = socket(AF_INET, SOCK_DGRAM, 0)) < 0) _exit(1);
  memset(&a, 0, sizeof(a));
  a.sin_family = AF_INET;
  a.sin_port = 0; /* let the OS pick a free port */
  a.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
  if (::bind(agent_sock, (struct sockaddr *)&a, sizeof(a)) < 0) _exit(1);
  if (getsockname(agent_sock, (struct sockaddr *)&a, &alen) < 0) _exit(1);
  fcntl(agent_sock, F_SETFL, fcntl(agent_sock, F_GETFL, 0) | O_NONBLOCK);
  snprintf(agent_addr, sizeof(agent_addr), "127.0.0.1:%u",
   (unsigned)ntohs(a.sin_port));

  /* Initial defaults for the OID/value pointer arrays */
  for (u_int i = 0; i < SNMP_MAX_NUM_OIDS; i++) {
    oid_p[i] = NULL;
    value_p[i] = NULL;
    value_types[i] = 'i';
  }

  return 0;
}

#ifdef HAVE_LIBSNMP

/* Copy src (at most srclen bytes) into the static dst, NUL-terminated. */
static void set_field(char *dst, int dstlen, const u_int8_t *src, int srclen) {
  int n = srclen < dstlen - 1 ? srclen : dstlen - 1;

  if (n < 0) n = 0;
  memcpy(dst, src, n);
  dst[n] = '\0';
}

extern "C" int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
  const u_int8_t *fields, *resp;
  size_t fields_len, resp_len;
  u_char mode;
  const u_int8_t *tokens[SNMP_FUZZ_TOKENS];
  int token_len[SNMP_FUZZ_TOKENS];
  int ntokens = 0, noids = 0, nvalues = 0, replies = 0, t = 0;
  struct pollfd pfd;
  struct sockaddr_storage src;
  socklen_t srclen;
  u_char rbuf[2048];
  static const char type_cycle[] = "isnxutd";

  if (size < 4) return 0;

  /* Trailing 2 bytes: response datagram length (LE16); the response bytes
   * sit immediately before them, everything in between are the
   * NUL-separated fields. */
  resp_len = (size_t)data[size - 2] | ((size_t)data[size - 1] << 8);
  if (resp_len > size - 3) resp_len = size - 3;
  resp = data + (size - 2 - resp_len);
  fields = data + 1;
  fields_len = size - 3 - resp_len;

  mode = data[0] % 9;

  /* Tokenize the fields (NUL-separated, bounded) */
  {
    size_t i = 0;
    while (i < fields_len && ntokens < SNMP_FUZZ_TOKENS) {
      size_t j = i;
      while (j < fields_len && fields[j] != 0) j++;
      if (j > i) {
tokens[ntokens] = &fields[i];
token_len[ntokens] = (int)(j - i);
ntokens++;
      }
      i = j + 1;
    }
  }

  /* Per-iteration defaults into the stable static buffers */
  snprintf(f_agent, sizeof(f_agent), "%s", agent_addr);
  snprintf(f_community, sizeof(f_community), "public");
  snprintf(f_level, sizeof(f_level), "noAuthNoPriv");
  snprintf(f_username, sizeof(f_username), "fuzzuser");
  snprintf(f_authproto, sizeof(f_authproto), "md5");
  snprintf(f_authpass, sizeof(f_authpass), "password1");
  snprintf(f_privproto, sizeof(f_privproto), "AES");
  snprintf(f_privpass, sizeof(f_privpass), "privpass1");
  f_context[0] = '\0';
  for (u_int i = 0; i < SNMP_MAX_NUM_OIDS; i++) {
    oid_p[i] = NULL;
    value_p[i] = NULL;
    value_types[i] = type_cycle[i % (sizeof(type_cycle) - 1)];
  }

  if (mode <= 4) {
    /* v2c: [community][oid]* */
    if (t < ntokens) set_field(f_community, sizeof(f_community), tokens[t], token_len[t]);
    t++;
    while (t < ntokens && noids < SNMP_MAX_NUM_OIDS) {
      set_field(f_oids[noids], SNMP_FUZZ_FIELD, tokens[t], token_len[t]);
      oid_p[noids] = f_oids[noids];
      noids++;
      t++;
    }
    if (mode == 3) {
      /* SET: values follow the OIDs */
      for (int i = 0; t < ntokens && i < SNMP_MAX_NUM_OIDS; i++, t++) {
set_field(f_values[i], SNMP_FUZZ_FIELD, tokens[t], token_len[t]);
value_p[i] = f_values[i];
nvalues++;
      }
      if (nvalues == 0) {
	/* SET needs at least one value; deterministic fallback */
	snprintf(f_values[0], SNMP_FUZZ_FIELD, "42");
	value_p[0] = f_values[0];
	snprintf(f_oids[0], SNMP_FUZZ_FIELD, "1.3.6.1.2.1.1.4.0");
	oid_p[0] = f_oids[0];
      }
      /* SET contract (mirrors the production Lua caller, which fills
	 oid/values/types in lockstep from type-checked strings): every
	 OID must have a typed, non-NULL value entry. */
      for (int i = 0; i < SNMP_MAX_NUM_OIDS; i++) {
	if (oid_p[i] != NULL && value_p[i] == NULL) {
	  snprintf(f_values[i], SNMP_FUZZ_FIELD, "0");
	  value_p[i] = f_values[i];
	}
      }
    }
  } else if (mode <= 7) {
    /* v3: [username][authproto][authpass][privproto][privpass][context][oid]* */
    if (t < ntokens) set_field(f_username, sizeof(f_username), tokens[t], token_len[t]);
    t++;
    if (t < ntokens) set_field(f_authproto, sizeof(f_authproto), tokens[t], token_len[t]);
    t++;
    if (t < ntokens) set_field(f_authpass, sizeof(f_authpass), tokens[t], token_len[t]);
    t++;
    if (t < ntokens) set_field(f_privproto, sizeof(f_privproto), tokens[t], token_len[t]);
    t++;
    if (t < ntokens) set_field(f_privpass, sizeof(f_privpass), tokens[t], token_len[t]);
    t++;
    if (t < ntokens) set_field(f_context, sizeof(f_context), tokens[t], token_len[t]);
    t++;
    while (t < ntokens && noids < SNMP_MAX_NUM_OIDS) {
      set_field(f_oids[noids], SNMP_FUZZ_FIELD, tokens[t], token_len[t]);
      oid_p[noids] = f_oids[noids];
      noids++;
      t++;
    }
    if (mode == 5) snprintf(f_level, sizeof(f_level), "noAuthNoPriv");
    else if (mode == 6) snprintf(f_level, sizeof(f_level), "authNoPriv");
    else {
      snprintf(f_level, sizeof(f_level), "authPriv");
      snprintf(f_authproto, sizeof(f_authproto), "sha");
      snprintf(f_privproto, sizeof(f_privproto), "AES");
    }
  }

  /* Send the request (async: snmp_sess_send queues and transmits) */
  if (mode <= 3 || mode == 4) {
    snmp_pdu_primitive pdu = (mode == 1) ? snmp_get_next_pdu
     : (mode == 2) ? snmp_get_bulk_pdu
     : (mode == 3) ? snmp_set_pdu
     : snmp_get_pdu;
    if (mode == 3)
      snmp->send_snmp_set_request(f_agent, f_community, pdu, 1 /* v2c */,
  oid_p, value_types, value_p);
    else
      snmp->send_snmpv1v2c_request(f_agent, f_community, pdu, 1 /* v2c */,
   oid_p, (mode == 4) /* batch */);
  } else if (mode <= 7) {
    snmp->send_snmpv3_request(f_agent, f_level, f_username, f_authproto,
      f_authpass, f_privproto, f_privpass, f_context,
      snmp_get_pdu, oid_p, value_types, value_p,
      true /* batch */);
  }

  /* The loopback agent answers every request datagram with the fuzzed
   * response; net-snmp retries are answered by later iterations too. */
  pfd.fd = agent_sock;
  pfd.events = POLLIN;
  while (replies < 8 && poll(&pfd, 1, 5) > 0 && (pfd.revents & POLLIN)) {
    srclen = sizeof(src);
    if (recvfrom(agent_sock, rbuf, sizeof(rbuf), 0,
 (struct sockaddr *)&src, &srclen) <= 0)
      break;
    if (resp_len > 0)
      sendto(agent_sock, resp, resp_len, 0, (struct sockaddr *)&src, srclen);
    replies++;
  }

  /* Collect responses through the real event loop (non-blocking; the
   * guarded teardown releases the per-request sessions) */
  snmp->snmp_fetch_responses(snmp->get_vm(), 0);
  lua_settop(snmp->get_vm(), 0); /* the callbacks leave tables behind */

  return 0;
}

#else /* !HAVE_LIBSNMP */

extern "C" int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
  return 0; /* the session APIs need net-snmp */
}

#endif /* HAVE_LIBSNMP */
