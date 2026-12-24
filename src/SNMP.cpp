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

/* Code needed by both implementations for batch mode */
extern "C" {
#include "../third-party/snmp/snmp.c"
#include "../third-party/snmp/asn1.c"
#include "../third-party/snmp/net.c"
};

#ifdef HAVE_LIBSNMP

#include <net-snmp/library/snmp_assert.h>
#include <net-snmp/library/large_fd_set.h>

// #include <net-snmp/session_api.h>

/*
  In case of large installations with many devices to poll
  libsnmp offers and alternative API for handling large
  workloads.

  In case you want to use the "classic" API please:
*/

#if NETSNMP_API_VERSION < 5008000
// #define USE_STANDARD_FDSET
#endif

/* ******************************* */

#ifdef HAVE_LIBSNMP
static pthread_once_t snmp_library_init_once = PTHREAD_ONCE_INIT;

static void snmp_library_init() {
  init_snmp("ntopng");
  snmp_disable_stderrlog(); /* Suppress SNMP library error messages to stderr */
}
#endif

/* ******************************* */

SNMP::SNMP() {
  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[new] %s", __FILE__);
  batch_mode = false;
#ifdef HAVE_LIBSNMP
  /* Once per process (README.thread): init_snmp() is not thread safe and calls
     setlocale(): concurrent calls from the Lua VMs creating SNMP objects can
     corrupt the heap */
  pthread_once(&snmp_library_init_once, snmp_library_init);
#ifdef FUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION
  /* With fuzzing we don't have a state since we process only responses,
     without any previous requests */
  vm = luaL_newstate();
#endif
#endif
  getbulk_max_num_repetitions = 10;
}

/* ******************************* */

SNMP::~SNMP() {
  for (unsigned int i = 0; i < sessions.size(); i++) delete sessions.at(i);
#ifdef HAVE_LIBSNMP
#ifdef FUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION
  if (vm) lua_close(vm);
#endif
#endif
}

/* ******************************* */

void SNMP::configure_timeout(void* _snmpSession) {
  SNMPSession* snmpSession = (SNMPSession*)_snmpSession;

  /* Avoid long delays on disconnected devices */
#ifdef FUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION
  /* The SNMPv3 engine ID probe is synchronous and the fuzzer never answers it */
  snmpSession->session.timeout = 1000; /* usec (1ms) */
#else
  snmpSession->session.timeout = 1000000; /* usec (1s) */
#endif
  snmpSession->session.retries = 1;       /* num retries (2 total) */
}

/* ******************************* */

/*
  http://www.net-snmp.org/docs/README.thread.html
  https://github.com/bluecmd/python3-netsnmp/blob/master/netsnmp/client_intf.c
*/

void SNMP::handle_async_response(struct snmp_pdu* pdu, const char* agent_ip) {
  netsnmp_variable_list* vp = pdu->variables;
  bool table_added = false;

  while (vp != NULL) {
    /* OID */
    char rsp_oid[256], buf[256];
    int offset = 0;

    /*
      We got a real response: return a table (possibly empty) instead of nil,
      since for the callers
      (example [LUA] snmp_dev:_snmpget(oid) [in pro/scripts/lua/modules/snmp_dev_utils.lua]->
               [LUA] snmpreadasyncrsp() ->
               [C++] ntop_snmpreadasyncrsp() ->
               [C++] snmp_fetch_responses())
      nil means that the remote host has probably not answered yet
      and it keep waiting for an answer (until a timeout event).
      The table is created here, once, so that no varbind type handler
      below can push an entry without a table on the Lua stack.
    */
    if (!table_added) lua_newtable(vm), table_added = true;

    rsp_oid[0] = '\0';

    switch (vp->type) {
      case SNMP_NOSUCHOBJECT:
      case SNMP_NOSUCHINSTANCE:
      case SNMP_ENDOFMIBVIEW:
        /* We got a real response but without any real data */
        vp = vp->next_variable;
        continue; /* Error found */
        break;
    }

    if (batch_mode)
      snprintf(rsp_oid, sizeof(rsp_oid), "%s", agent_ip);
    else {
      for (u_int i = 0; i < vp->name_length; i++) {
        int rc = snprintf(&rsp_oid[offset], sizeof(rsp_oid) - offset, "%s%d",
                          (offset > 0) ? "." : "", (int)vp->name_loc[i]);

        if ((rc > 0) && (rc < (int)(sizeof(rsp_oid) - offset)))
          offset += rc;
        else
          break;
      }
    }
#if 0
    ntop->getTrace()->traceEvent(TRACE_WARNING, "%s, type= %d", rsp_oid, vp->type);
#endif

    switch (vp->type) {
      case ASN_INTEGER:
        /* case ASN_GAUGE: */ /* Alias of ASN_INTEGER */
#ifdef NATIVE_TYPE
        lua_push_int32_table_entry(vm, rsp_oid, (long)*vp->val.integer);
#else
        snprintf(buf, sizeof(buf), "%ld", (long)*vp->val.integer);
        lua_push_str_table_entry(vm, rsp_oid, buf);
#endif
        break;

      case ASN_UNSIGNED:
      case ASN_TIMETICKS:
      case ASN_COUNTER:
        // ntop->getTrace()->traceEvent(TRACE_WARNING, "%s = %d", rsp_oid,
        // vp->val.integer);
#ifdef NATIVE_TYPE
        lua_push_uint32_table_entry(vm, rsp_oid, (u_int32_t)*vp->val.integer);
#else
        snprintf(buf, sizeof(buf), "%u", (u_int32_t)*vp->val.integer);
        lua_push_str_table_entry(vm, rsp_oid, buf);
#endif
        break;

      case ASN_COUNTER64: {
        u_int64_t v =
            ((u_int64_t)vp->val.counter64->high << 32) + vp->val.counter64->low;

#ifdef NATIVE_TYPE
        lua_push_uint32_table_entry(vm, rsp_oid, v);
#else
        snprintf(buf, sizeof(buf), "%llu", (long long unsigned int)v);
        lua_push_str_table_entry(vm, rsp_oid, buf);
#endif
      } break;

      case ASN_OCTET_STR: {
        // ntop->getTrace()->traceEvent(TRACE_WARNING, "%s = %s", rsp_oid,
        // vp->val.string);
        char buf[512];
        bool is_printable = true;
        u_int i, len = min(sizeof(buf) - 1, vp->val_len);

        for (i = 0; i < len; i++) {
          if ((!isprint(vp->val.string[i])) && (!isspace(vp->val.string[i])) &&
              (!ispunct(vp->val.string[i]))
              // && (vp->val.string[i] < 191) /* Windows-1252 */
          ) {
            is_printable = false;
          }
        }

        if (is_printable) {
          bool already_set = false;

          if (len > 2) {
            /* Bug with NET-SNMP <name> */
            if ((vp->val.string[0] == 0x3C) &&
                (vp->val.string[len - 1] == 0x3E)) {
              strncpy(buf, (const char*)&vp->val.string[1], len - 2);
              buf[len - 2] = '\0', already_set = true;
            }
          }

          if (!already_set) {
            strncpy(buf, (const char*)vp->val.string, len);
            buf[len] = '\0';
          }

#ifdef DEBUG
          if (len >= 4)
            ntop->getTrace()->traceEvent(
                TRACE_WARNING, "%s [%02X %02X %02X %02X][len: %u]", buf, buf[0],
                buf[1], buf[2], buf[3], len);
#endif
        } else if (len == 4) {
          snprintf(buf, sizeof(buf), "%u.%u.%u.%u", vp->val.string[0],
                   vp->val.string[1], vp->val.string[2], vp->val.string[3]);
        } else {
          u_int idx = 0;

          for (i = 0; i < len; i++) {
            int left = sizeof(buf) - idx - 1;
            int rc;

            if (left <= 2) break;

            // rc = snprintf(&buf[idx], left, "%s%02X", (i == 0) ? "" : " ",
            // vp->val.string[i] & 0xFF);
            rc = snprintf(&buf[idx], left, "%02X", vp->val.string[i] & 0xFF);
            if (rc <= 0)
              break;
            else
              idx += rc;
          } /* for */

          buf[idx] = '\0';
        }

        lua_push_str_table_entry(vm, rsp_oid, buf);
      } break;

      case ASN_OBJECT_ID: {
        char response[128];
        int rsp_offset = 0;

        response[0] = '\0';

        for (u_int i = 0; i < vp->val_len / 8; i++) {
          int rc = snprintf(&response[rsp_offset],
                            sizeof(response) - rsp_offset, "%s%d",
                            (rsp_offset > 0) ? "." : "", (int)vp->val.objid[i]);

          if ((rc > 0) && (rc < (int)(sizeof(response) - rsp_offset)))
            rsp_offset += rc;
          else
            break;
        }

        lua_push_str_table_entry(vm, rsp_oid, response);
      } break;

    case ASN_OPAQUE_FLOAT:
      if(vp->val.floatVal) {
	float value = *(vp->val.floatVal);
	
	lua_push_float_table_entry(vm, rsp_oid, value);
      }
      break;
	  
    case ASN_APPLICATION:
    case ASN_NULL:
      break;
      
    default:
      ntop->getTrace()->traceEvent(TRACE_WARNING,
				   "Missing %d type handler [agent: %s][OID: %s]",
				   vp->type, agent_ip, rsp_oid);
      break;
    }
    
    vp = vp->next_variable;
  } /* while */
  
  if (!table_added) lua_pushnil(vm);
}

/* ******************************* */

int asynch_response(int operation, struct snmp_session* sp, int reqid,
                    struct snmp_pdu* pdu, void* magic) {
  SNMP* s = (SNMP*)magic;
  int rc = 0;

  switch (operation) {
    case NETSNMP_CALLBACK_OP_RECEIVED_MESSAGE:
      switch (pdu->command) {
        case SNMP_MSG_RESPONSE:
        case SNMP_MSG_REPORT: {
          sockaddr_in* sa = (sockaddr_in*)pdu->transport_data;
          char buf[32], *peer = sp->peername;

          if (peer == NULL) {
            if (sa && (sa->sin_family == AF_INET))
              peer =
                  Utils::intoaV4(ntohl(sa->sin_addr.s_addr), buf, sizeof(buf));
            else
              ntop->getTrace()->traceEvent(TRACE_WARNING,
                                           "Missing IPv6 support");
          }

          if (peer == NULL) peer = (char*)"";

          if (pdu->command == SNMP_MSG_RESPONSE) {
            s->handle_async_response(pdu, peer);
            rc = 1; /* SNMP_MSG_REPORT needs to be considered as an error */
          } else {
            /* SNMP_MSG_REPORT */
            lua_pushnil(s->get_vm());
          }
        } break;

        default:
          ntop->getTrace()->traceEvent(
              TRACE_WARNING, "Unhandled pdu command %d", pdu->command);
          break;
      }
      break;

    case NETSNMP_CALLBACK_OP_TIMED_OUT:
      /* Reached when snmp_sess_timeout is called due to a timeout */
    default:
      break;
  }

  return (rc);
}

/* ******************************* */

/* See
 * https://raw.githubusercontent.com/winlibs/net-snmp/master/snmplib/snmp_client.c
 */

bool SNMP::send_snmpv1v2c_request(char* agent_host, char* community,
                                  snmp_pdu_primitive pduType, u_int version,
                                  char* _oid[SNMP_MAX_NUM_OIDS],
                                  bool _batch_mode) {
  int rc, pdu_type = SNMP_MSG_GET;
  struct snmp_pdu* pdu;
  SNMPSession* snmpSession;
  bool initSession = false, oid_added = false;
  ;

  batch_mode = _batch_mode;

  if (batch_mode) {
  create_snmp_session:
    try {
      snmpSession = new SNMPSession;
      sessions.push_back(snmpSession);
      initSession = true;
    } catch (std::bad_alloc& ba) {
      ntop->getTrace()->traceEvent(TRACE_WARNING,
                                   "Unable to allocate SNMP session");
      return (false);
    }
  } else {
    if (sessions.size() == 0) {
      goto create_snmp_session;
    } else {
      snmpSession = sessions.at(0);
    }
  }

  /* Initialize the session */
  if (initSession) {
    snmp_sess_init(&snmpSession->session);
    snmpSession->session.peername = agent_host;

    configure_timeout(snmpSession);

    /* set the SNMP version number */
    snmpSession->session.version =
        (version == 0) ? SNMP_VERSION_1 : SNMP_VERSION_2c;

    /* set the SNMP community name used for authentication */
    snmpSession->session.community = (u_char*)community;
    snmpSession->session.community_len = strlen(community);
    snmpSession->session.callback = asynch_response;
    snmpSession->session.callback_magic = this;

    /* Open the session */
    snmpSession->session_ptr = snmp_sess_open(&snmpSession->session);
  }

  /* Create the PDU */
  switch (pduType) {
    case snmp_get_pdu:
      pdu_type = SNMP_MSG_GET;
      break;
    case snmp_get_next_pdu:
      pdu_type = SNMP_MSG_GETNEXT;
      break;
    case snmp_get_bulk_pdu:
      pdu_type =
          (version == 0 /* SNMPv1 */) ? SNMP_MSG_GETNEXT : SNMP_MSG_GETBULK;
      break;
    case snmp_set_pdu:
      pdu_type = SNMP_MSG_SET;
      break;
  }

  if ((pdu = snmp_pdu_create(pdu_type)) == NULL) {
    ntop->getTrace()->traceEvent(TRACE_WARNING, "SNMP PDU create error");
    return (false);
  }

  if (pdu_type == SNMP_MSG_GETBULK) {
    pdu->non_repeaters = 0;                             /* GET      */
    pdu->max_repetitions = getbulk_max_num_repetitions; /* GET-NEXT */
  }

  for (u_int i = 0; i < SNMP_MAX_NUM_OIDS; i++) {
    if (_oid[i] != NULL) {
      size_t name_length = MAX_OID_LEN;
      oid name[MAX_OID_LEN];

      /*
        Use read_objid() and not snmp_parse_oid(): when the OID is not valid,
        the latter uses it as a regular expression on the MIB names, and with
        some patterns (e.g. "++++++++++++++++++++++") regcomp() allocates GBs
        of memory
      */
      if (read_objid(_oid[i], name, &name_length))
        snmp_add_null_var(pdu, name, name_length), oid_added = true;
      else
        ntop->getTrace()->traceEvent(TRACE_WARNING, "Unable to parse OID %s",
                                     _oid[i]);
    } else
      break;
  }

  if (!oid_added) {
    ntop->getTrace()->traceEvent(TRACE_WARNING, "SNMP send: no OID specified");
    snmp_free_pdu(pdu);
    snmp_perror("read_objid");
    return (false);
  } else {
    /* Send the request */
    if ((rc = snmp_sess_send(snmpSession->session_ptr, pdu)) == 0) {
      int liberr, snmperr;
      char* errstr = NULL;

      /* Get detailed error information */
      snmp_sess_error(snmpSession->session_ptr, &liberr, &snmperr, &errstr);

      snmp_free_pdu(pdu);
      ntop->getTrace()->traceEvent(TRACE_WARNING,
                                   "SNMP send error [rc: %d][error: %s]", rc,
                                   errstr ? errstr : "unknown");

      if (errstr) free(errstr); /* Must free the error string */
      return (false);
    }
  }

  // snmp_free_pdu(pdu); /* TODO: this is apparently freed when we close the
  // session */

  return (true);
}

/* ******************************************* */

bool SNMP::send_snmpv3_request(char* agent_host, char* level, char* username,
                               char* auth_protocol, char* auth_passphrase,
                               char* privacy_protocol, char* privacy_passphrase,
                               char* contextName, snmp_pdu_primitive pduType,
                               char* oid[SNMP_MAX_NUM_OIDS],
                               char value_types[SNMP_MAX_NUM_OIDS],
                               char* values[SNMP_MAX_NUM_OIDS],
                               bool _batch_mode) {
  return (send_snmp_request(agent_host, 2 /* SNMPv3 */, NULL, level, username,
                            auth_protocol, auth_passphrase, privacy_protocol,
                            privacy_passphrase, contextName, pduType, oid,
                            value_types, values, _batch_mode));
}

/* ******************************************* */

bool SNMP::send_snmp_request(char* agent_host, u_int version, char* community,
                             char* level, char* username, char* auth_protocol,
                             char* auth_passphrase, char* privacy_protocol,
                             char* privacy_passphrase, char* contextName,
                             snmp_pdu_primitive pduType,
                             char* _oid[SNMP_MAX_NUM_OIDS],
                             char value_types[SNMP_MAX_NUM_OIDS],
                             char* values[SNMP_MAX_NUM_OIDS],
                             bool _batch_mode) {
  int rc, pdu_type;
  struct snmp_pdu* pdu;
  SNMPSession* snmpSession;
  bool initSession = false;

  batch_mode = _batch_mode;

  if (batch_mode) {
  create_snmp_session:
    try {
      snmpSession = new SNMPSession;
      sessions.push_back(snmpSession);
      initSession = true;
    } catch (std::bad_alloc& ba) {
      ntop->getTrace()->traceEvent(TRACE_WARNING,
                                   "Unable to allocate SNMP session");
      return (false);
    }
  } else {
    if (sessions.size() == 0) {
      goto create_snmp_session;
    } else {
      snmpSession = sessions.at(0);
    }
  }

  /* Initialize the session */
  if (initSession) {
    snmp_sess_init(&snmpSession->session);
    snmpSession->session.peername = agent_host;

    configure_timeout(snmpSession);

    if (version <= 1) {
      /* SNMP v1/v2c */
      snmpSession->session.version =
          (version == 0) ? SNMP_VERSION_1 : SNMP_VERSION_2c;

      /* set the SNMP community name used for authentication */
      snmpSession->session.community = (u_char*)community;
      snmpSession->session.community_len = strlen(community);
    } else {
      /* SNMP v3 */
      snmpSession->session.version = SNMP_VERSION_3;

      if (username && (username[0] == '\0')) username = NULL;

      if (!strcasecmp(level, "noAuthNoPriv")) {
        auth_protocol = NULL;
        privacy_protocol = NULL;

        snmpSession->session.securityModel =
            SNMP_SEC_MODEL_USM; /* User-based Security Model (USM) */
      } else {
        if ((!strcasecmp(level, "authNoPriv")) ||
            (!strcasecmp(level, "authPriv"))) {
          if (!strcasecmp(auth_protocol, "md5")) {
            snmpSession->session.securityAuthProto = usmHMACMD5AuthProtocol;
            snmpSession->session.securityAuthProtoLen =
                sizeof(usmHMACMD5AuthProtocol) / sizeof(oid);
          } else if (!strcasecmp(auth_protocol, "sha")) {
            snmpSession->session.securityAuthProto = usmHMACSHA1AuthProtocol;
            snmpSession->session.securityAuthProtoLen =
                sizeof(usmHMACSHA1AuthProtocol) / sizeof(oid);
#ifdef NETSNMP_USMAUTH_HMAC192SHA256
          } else if (!strcasecmp(auth_protocol, "sha256")) {
            snmpSession->session.securityAuthProto =
                usmHMAC192SHA256AuthProtocol;
            snmpSession->session.securityAuthProtoLen =
                sizeof(usmHMAC192SHA256AuthProtocol) / sizeof(oid);
          } else if (!strcasecmp(auth_protocol, "sha384")) {
            snmpSession->session.securityAuthProto =
                usmHMAC256SHA384AuthProtocol;
            snmpSession->session.securityAuthProtoLen =
                sizeof(usmHMAC256SHA384AuthProtocol) / sizeof(oid);
          } else if (!strcasecmp(auth_protocol, "sha512")) {
            snmpSession->session.securityAuthProto =
                usmHMAC384SHA512AuthProtocol;
            snmpSession->session.securityAuthProtoLen =
                sizeof(usmHMAC384SHA512AuthProtocol) / sizeof(oid);
#endif
          } else {
            ntop->getTrace()->traceEvent(
                TRACE_WARNING, "SNMP PDU invalid authentication protocol [%s]",
                auth_protocol);
            return (false);
          }

          snmpSession->session.securityAuthKeyLen = USM_AUTH_KU_LEN; /* CHECK */

          if (generate_Ku(snmpSession->session.securityAuthProto,
                          snmpSession->session.securityAuthProtoLen,
                          (u_char*)auth_passphrase, strlen(auth_passphrase),
                          snmpSession->session.securityAuthKey,
                          &snmpSession->session.securityAuthKeyLen) !=
              SNMPERR_SUCCESS) {
            /* snmp_perror(""); */
            ntop->getTrace()->traceEvent(
                TRACE_WARNING, "SNMP PDU authentication pass phrase error");
            return (false);
          }

          if (!strcasecmp(level, "authPriv")) {
            snmpSession->session.securityLevel = SNMP_SEC_LEVEL_AUTHPRIV;

#ifndef NETSNMP_DISABLE_DES
            if (!strcasecmp(privacy_protocol, "DES")) {
              snmpSession->session.securityPrivProto = usmDESPrivProtocol;
              snmpSession->session.securityPrivProtoLen =
                  USM_PRIV_PROTO_DES_LEN;
            } else
#endif
                if (!strncasecmp(privacy_protocol, "AES", 3)) {
              snmpSession->session.securityPrivProto = usmAESPrivProtocol;
              snmpSession->session.securityPrivProtoLen =
                  USM_PRIV_PROTO_AES_LEN;
            } else if (!strncasecmp(privacy_protocol, "AES128", 6)) {
              snmpSession->session.securityPrivProto = usmAESPrivProtocol;
              snmpSession->session.securityPrivProtoLen =
                  USM_PRIV_PROTO_AES128_LEN;
#ifdef USM_PRIV_PROTO_AES256_LEN /* Just in case one day it twill be supported \
                                  */
                                 /*
                                    Note AES-256 is not supported by net-snmp
                                    See also https://snmp.com/snmpv3/snmpv3_aes256.shtml
                                 */

            } else if (!strncasecmp(privacy_protocol, "AES256", 6)) {
              snmpSession->session.securityPrivProto = usmAESPrivProtocol;
              snmpSession->session.securityPrivProtoLen =
                  USM_PRIV_PROTO_AES256_LEN;
#endif
            }

            snmpSession->session.securityPrivKeyLen = USM_PRIV_KU_LEN;
            if (generate_Ku(snmpSession->session.securityAuthProto,
                            snmpSession->session.securityAuthProtoLen,
                            (u_char*)privacy_passphrase,
                            strlen(privacy_passphrase),
                            snmpSession->session.securityPrivKey,
                            &snmpSession->session.securityPrivKeyLen) !=
                SNMPERR_SUCCESS) {
              ntop->getTrace()->traceEvent(TRACE_WARNING,
                                           "SNMP PDU security privacy error");
              return (false);
            }
          } else
            snmpSession->session.securityLevel = SNMP_SEC_LEVEL_AUTHNOPRIV;
        }
      }

      if (username) {
        /* SNMPv3 user name */
        snmpSession->session.securityName = username;
        snmpSession->session.securityNameLen =
            strlen(snmpSession->session.securityName);
      }

      if (snmpSession->session.securityLevel == 0)
        snmpSession->session.securityLevel = SNMP_SEC_LEVEL_NOAUTH;
    }

    if ((contextName != NULL) && (contextName[0] != '\0')) {
      snmpSession->session.contextName = contextName;
      snmpSession->session.contextNameLen = strlen(contextName);
    }

    snmpSession->session.callback = asynch_response;
    snmpSession->session.callback_magic = this;

    /* Open the session */
    snmpSession->session_ptr = snmp_sess_open(&snmpSession->session);
  }

  /* Create the PDU */
  switch (pduType) {
    case snmp_get_pdu:
      pdu_type = SNMP_MSG_GET;
      break;
    case snmp_get_next_pdu:
      pdu_type = SNMP_MSG_GETNEXT;
      break;
    case snmp_get_bulk_pdu:
      pdu_type =
          (version == 0 /* SNMPv1 */) ? SNMP_MSG_GETNEXT : SNMP_MSG_GETBULK;
      break;
    case snmp_set_pdu:
      pdu_type = SNMP_MSG_SET;
      if (values == NULL) {
        ntop->getTrace()->traceEvent(TRACE_WARNING, "SNMP PDU create error");
        return (false);
      }
      break;
    default:
      ntop->getTrace()->traceEvent(TRACE_WARNING, "Unknown SNMP PDU type %u",
                                   pduType);
      pdu_type = SNMP_MSG_GET;
      break;
  }

  if ((pdu = snmp_pdu_create(pdu_type)) == NULL) {
    ntop->getTrace()->traceEvent(TRACE_WARNING, "SNMP PDU create error");
    return (false);
  }

  if (pdu_type == SNMP_MSG_GETBULK) {
    pdu->non_repeaters = 0;                             /* GET      */
    pdu->max_repetitions = getbulk_max_num_repetitions; /* GET-NEXT */
  }

  for (u_int i = 0; i < SNMP_MAX_NUM_OIDS; i++) {
    if (_oid[i] != NULL) {
      size_t name_length = MAX_OID_LEN;
      oid name[MAX_OID_LEN];

      if (read_objid(_oid[i], name, &name_length)) {
        if ((values != NULL) && (values[i] != NULL))
          snmp_add_var(pdu, name, name_length, value_types[i], values[i]);
        else
          snmp_add_null_var(pdu, name, name_length);
      }
    } else
      break;
  }

  /* Send the request */
  struct timeval start, end;
  gettimeofday(&start, NULL);
  if ((rc = snmp_sess_send(snmpSession->session_ptr, pdu)) == 0) {
    int liberr, snmperr;
    char* errstr = NULL;

    gettimeofday(&end, NULL);

    /* Note: in case of SNMPv3, if the device is unreachable snmp_sess_send()
     * call takes "session.timeout × session.retries" time. This because
     * Net-SNMP has to discover the engineID before it can build a proper
     * encrypted packet and this is done in snmp_sess_send by sending an empty
     * get. */

    /* Get detailed error information */
    snmp_sess_error(snmpSession->session_ptr, &liberr, &snmperr, &errstr);

    snmp_free_pdu(pdu);
    ntop->getTrace()->traceEvent(
        TRACE_INFO, "SNMP send error [rc: %d][%.03fs][host: %s][error: %s]", rc,
        Utils::msTimevalDiff(&end, &start) / 1000, agent_host,
        errstr ? errstr : "unknown");

    if (errstr) free(errstr); /* Must free the error string */
    return (false);
  }

  // snmp_free_pdu(pdu); /* TODO: this is apparently freed when we close the
  // session */

  return (true);
}

/* ******************************************* */

bool SNMP::send_snmp_set_request(char* agent_host, char* community,
                                 snmp_pdu_primitive pduType, u_int version,
                                 char* _oid[SNMP_MAX_NUM_OIDS],
                                 char value_types[SNMP_MAX_NUM_OIDS],
                                 char* values[SNMP_MAX_NUM_OIDS]) {
  int rc;
  struct snmp_pdu* pdu;
  SNMPSession* snmpSession;
  bool initSession = false;

  batch_mode = false;

  if (batch_mode) {
  create_snmp_session:
    try {
      snmpSession = new SNMPSession;
      sessions.push_back(snmpSession);
      initSession = true;
    } catch (std::bad_alloc& ba) {
      ntop->getTrace()->traceEvent(TRACE_WARNING,
                                   "Unable to allocate SNMP session");
      return (false);
    }
  } else {
    if (sessions.size() == 0) {
      goto create_snmp_session;
    } else {
      snmpSession = sessions.at(0);
    }
  }

  /* Initialize the session */
  if (initSession) {
    snmp_sess_init(&snmpSession->session);
    snmpSession->session.peername = agent_host;

    configure_timeout(snmpSession);

    /* set the SNMP version number */
    snmpSession->session.version =
        (version == 0) ? SNMP_VERSION_1 : SNMP_VERSION_2c;

    /* set the SNMP community name used for authentication */
    snmpSession->session.community = (u_char*)community;
    snmpSession->session.community_len = strlen(community);
    snmpSession->session.callback = asynch_response;
    snmpSession->session.callback_magic = this;

    /* Open the session */
    snmpSession->session_ptr = snmp_sess_open(&snmpSession->session);
  }

  /* Create the PDU */
  if ((pdu = snmp_pdu_create(SNMP_MSG_SET)) == NULL) {
    ntop->getTrace()->traceEvent(TRACE_WARNING, "SNMP PDU create error");
    return (false);
  }

  for (u_int i = 0; i < SNMP_MAX_NUM_OIDS; i++) {
    if (_oid[i] != NULL) {
      size_t name_length = MAX_OID_LEN;
      oid name[MAX_OID_LEN];

      if (read_objid(_oid[i], name, &name_length))
        snmp_add_var(pdu, name, name_length, value_types[i], values[i]);
      else
        ntop->getTrace()->traceEvent(TRACE_WARNING, "Unable to parse OID %s",
                                     _oid[i]);
    } else
      break;
  }

  /* Send the request */
  if ((rc = snmp_sess_send(snmpSession->session_ptr, pdu)) == 0) {
    int liberr, snmperr;
    char* errstr = NULL;

    /* Get detailed error information */
    snmp_sess_error(snmpSession->session_ptr, &liberr, &snmperr, &errstr);

    snmp_free_pdu(pdu);
    ntop->getTrace()->traceEvent(TRACE_WARNING,
                                 "SNMP send error [rc: %d][error: %s]", rc,
                                 errstr ? errstr : "unknown");

    if (errstr) free(errstr); /* Must free the error string */
    return (false);
  }

  return (true);
}

/* ******************************************* */

void SNMP::snmp_fetch_responses(lua_State* _vm, u_int timeout) {
  bool add_nil = true;
#ifdef HAVE_LIBSNMP_LARGE_FD
  netsnmp_large_fd_set fdset;
#else
  fd_set fdset;
#endif

#ifdef HAVE_LIBSNMP_LARGE_FD
  netsnmp_large_fd_set_init(&fdset, 1024 /* max # file descriptors */);
#endif

  for (unsigned int i = 0; i < sessions.size(); i++) {
    int numfds;
    struct timeval tvp;
    int count, block = 0;
    SNMPSession* snmpSession = sessions.at(i);

    numfds = 0;
    tvp.tv_sec = timeout, tvp.tv_usec = 0;

#ifdef HAVE_LIBSNMP_LARGE_FD
    NETSNMP_LARGE_FD_ZERO(&fdset);
    snmp_sess_select_info2(snmpSession->session_ptr, &numfds, &fdset, &tvp,
                           &block);
#else
    FD_ZERO(&fdset);
    snmp_sess_select_info(snmpSession->session_ptr, &numfds, &fdset, &tvp,
                          &block);
#endif

    /*
      Experiments run have shown that:

      1. `tvp` is altered by `snmp_sess_select_info` into something >= 0
      2. `block`
      - When there's data, i.e, `count` > 0, then `block` == 0 always
      - Then there's  NO data, i.e., `count` == 0 then block == 0 but
      timeout is set to zero as well.

      So select can safely be called when block == 0 to have it non-blocking for
      `timeout` == 0. Examples:
      https://www.itcodet.com/cpp/cpp-snmp_sess_read-function-examples.html
    */

    /* ntop->getTrace()->traceEvent(TRACE_WARNING, "%s() [timeout: %u][block:
     * %u]", __FUNCTION__, timeout, block); */

    if ((timeout > 0 /* The caller is willing to wait up to a timeout */) || (block ==
                                                                              0 /* The caller doesn't want to wait so the select is only performed when it doesn't block */)) {
      /* ntop->getTrace()->traceEvent(TRACE_WARNING, "%s(timeout: %u)[count:
       * %u]", __FUNCTION__, tvp.tv_sec, count); */

      if ((timeout > 0) && (tvp.tv_sec == 0))
        tvp.tv_sec = 1; /* Set a minimum timeout in case it has been cleared by
                           snmp_sess_select_info */

#ifdef HAVE_LIBSNMP_LARGE_FD
      snmp_select_info2(&numfds, &fdset, NULL, &block);
      count = netsnmp_large_fd_set_select(fdset.lfs_setsize, &fdset, NULL, NULL,
                                          &tvp);
#else
      snmp_select_info(&numfds, &fdset, NULL, &block);
      count = select(numfds, &fdset, NULL, NULL, &tvp);
#endif

      if (count > 0) {
        vm = _vm;
#ifdef HAVE_LIBSNMP_LARGE_FD
        snmp_sess_read2(snmpSession->session_ptr,
                        &fdset); /* Will trigger asynch_response() */
#else
        snmp_sess_read(snmpSession->session_ptr,
                       &fdset); /* Will trigger asynch_response() */
#endif

        /* Add a nil in case no response was pushed in the stack */
        if (lua_gettop(vm) > 0) add_nil = false;
      } else {
        /*
          If select(2) times out (that is, it returns zero), snmp_sess_timeout()
          should be called to see if a timeout has occurred on the SNMP session.
          Done also with `timeout` == 0 (non-blocking reads), otherwise
          requests are never retransmitted. It does not push anything on the
          Lua stack.
        */
        snmp_sess_timeout(snmpSession->session_ptr);
      }
    }
  }

#ifdef HAVE_LIBSNMP_LARGE_FD
  // netsnmp_large_fd_set_cleanup(&fdset);
  netsnmp_large_fd_set_resize(&fdset, 0);
#endif

#ifdef FUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION
  /* OSS-Fuzz (fuzz_snmp_session): batch mode pushes a session per request
   * and no production path ever pops them again, so a fuzzing campaign
   * would accumulate sessions without bound. Tear the sessions down once
   * the responses have been collected; production keeps the caching
   * semantics unchanged. */
  for (unsigned int i = 0; i < sessions.size(); i++) delete sessions.at(i);
  sessions.clear();
#endif

  if (add_nil) lua_pushnil(_vm);
}

/* ******************************************* */

int SNMP::snmp_read_response(lua_State* _vm, u_int timeout) {
  snmp_fetch_responses(_vm, timeout);
  return (CONST_LUA_OK);
}

/* ******************************* */
/* ******************************* */

#else

/* ******************************* */
/* ******************************* */

/* Self-contained SNMP implementation */

/* ******************************************* */

int SNMP::snmp_read_response(lua_State* vm, u_int timeout) {
  int i = 0;

  if (ntop->getGlobals()->isShutdown() ||
      input_timeout(udp_sock, timeout) == 0) {
    /* Timeout or shutdown in progress */
    lua_pushnil(vm);
  } else {
    char buf[BUFLEN];
    SNMPMessage* message;
    char *sender_host, *oid_str, *value_str;
    int sender_port, added = 0, len;

    /* This receive doesn't block */
    len =
        receive_udp_datagram(buf, BUFLEN, udp_sock, &sender_host, &sender_port);
    message = snmp_parse_message(buf, len);

    i = 0;
    while (snmp_get_varbind_as_string(message, i, &oid_str, NULL, &value_str)) {
      if (!added) lua_newtable(vm), added = 1;
      lua_push_str_table_entry(vm, oid_str, value_str);
      if (value_str) free(value_str), value_str = NULL;
      i++;
    }

    snmp_destroy_message(message);
    free(message); /* malloc'd by snmp_parse_message */

    if (!added) lua_pushnil(vm);
  }

  return (CONST_LUA_OK);
}

/* ******************************************* */

bool SNMP::send_snmpv1v2c_request(char* agent_host, char* community,
                                  snmp_pdu_primitive pduType, u_int version,
                                  char* oid[SNMP_MAX_NUM_OIDS],
                                  bool _batch_mode) {
  u_int agent_port = 161;
  int i = 0;
  SNMPMessage* message;
  int len;
  u_char buf[1500];
  int operation = (pduType == snmp_get_pdu) ? NTOP_SNMP_GET_REQUEST_TYPE
                                            : NTOP_SNMP_GETNEXT_REQUEST_TYPE;
  bool found = false;

  batch_mode = _batch_mode;

  if ((message = snmp_create_message())) {
    snmp_set_version(message, version);
    snmp_set_community(message, community);
    snmp_set_pdu_type(message, operation);
    snmp_set_request_id(message, request_id++);
    snmp_set_error(message, 0);
    snmp_set_error_index(message, 0);

    for (i = 0; i < SNMP_MAX_NUM_OIDS; i++) {
      if (oid[i] != NULL)
        snmp_add_varbind_null(message, oid[i]), found = true;
      else
        break;
    }

    len = snmp_message_length(message);
    snmp_render_message(message, buf);
    snmp_destroy_message(message);
    free(message); /* malloc'd by snmp_create_message */

    send_udp_datagram(buf, len, udp_sock, agent_host, agent_port);
  }

  return (found);
}

/* ******************************************* */

void SNMP::snmp_fetch_responses(lua_State* vm, u_int sec_timeout) {
  int i = 0;

  if (ntop->getGlobals()->isShutdown() ||
      input_timeout(udp_sock, sec_timeout) == 0) {
    /* Timeout or shutdown in progress */
  } else {
    char buf[BUFLEN];
    SNMPMessage* message;
    char *sender_host, *oid_str, *value_str = NULL;
    int sender_port, len;

    len =
        receive_udp_datagram(buf, BUFLEN, udp_sock, &sender_host, &sender_port);

    if ((message = snmp_parse_message(buf, len))) {
      bool table_added = false;

      i = 0;

      while (
          snmp_get_varbind_as_string(message, i, &oid_str, NULL, &value_str)) {
        if (value_str /* && (value_str[0] != '\0') */) {
          if (!table_added) lua_newtable(vm), table_added = true;

          if (batch_mode /* Used in batch mode */) {
            /*
              The key is the IP address as this is used when contacting multiple
              hosts so we need to know who has sent back the response
            */
            lua_push_str_table_entry(vm, sender_host /* Sender IP */,
                                     value_str);
          } else
            lua_push_str_table_entry(vm, oid_str, value_str);

          free(value_str),
              value_str = NULL; /* malloc'd by snmp_get_varbind_as_string */
        }

        i++;
      } /* while */

      snmp_destroy_message(message);
      free(message); /* malloc'd by snmp_parse_message */
      if (table_added) return;
    }
  }

  lua_pushnil(vm);
}

/* ******************************************* */

SNMP::SNMP() {
  char version[4] = {'\0'};

  ntop->getRedis()->get((char*)CONST_RUNTIME_PREFS_SNMP_PROTO_VERSION, version,
                        sizeof(version));

  if ((udp_sock = Utils::openSocket(AF_INET, SOCK_DGRAM, 0, "SNMP")) < 0)
    throw("Unable to start network discovery");

  Utils::maximizeSocketBuffer(udp_sock, true /* RX */, 2 /* MB */);
  snmp_version = atoi(version);
  if (snmp_version > 1 /* v2c */) snmp_version = 1;
  request_id = rand();  // Avoid overlaps with coroutines
}

/* ******************************************* */

SNMP::~SNMP() { Utils::closeSocket(udp_sock); }

/* ******************************************* */

#endif /* HAVE_LIBSNMP */

/* Common code */

/* ******************************************* */

int SNMP::get(lua_State* vm, bool skip_first_param) {
  return (snmp_get_fctn(vm, snmp_get_pdu, skip_first_param, false));
}

/* ******************************************* */

int SNMP::getnext(lua_State* vm, bool skip_first_param) {
  return (snmp_get_fctn(vm, snmp_get_next_pdu, skip_first_param, false));
}

/* ******************************************* */

int SNMP::getnextbulk(lua_State* vm, bool skip_first_param) {
  NtopngLuaContext* c = getLuaVMContext(vm);

  set_snmpbulk_max_repetitions(c->getbulkMaxNumRepetitions);

  return (snmp_get_fctn(vm,
#ifdef HAVE_LIBSNMP
                        snmp_get_bulk_pdu /* GET-BULK (next only) */,
#else
                        snmp_get_next_pdu /* GET-NEXT (no bulk) */,
#endif
                        skip_first_param, false));
}

/* ******************************************* */

int SNMP::set(lua_State* vm, bool skip_first_param) {
#ifdef HAVE_LIBSNMP
  return (snmp_get_fctn(vm, snmp_set_pdu, skip_first_param, false));
#else
  return (-1);
#endif
}

/* ******************************************* */

#ifdef HAVE_LIBSNMP
int SNMP::snmpv3_get_fctn(lua_State* vm, snmp_pdu_primitive pduType,
                          bool skip_first_param, bool _batch_mode) {
  char *agent_host, *level, *username, *auth_protocol, *auth_passphrase,
      *privacy_protocol, *privacy_passphrase, *context_name;
  u_int timeout = 5, oid_idx = 0, idx = skip_first_param ? 2 : 1;
  char *oid[SNMP_MAX_NUM_OIDS] = {NULL},
       value_types[SNMP_MAX_NUM_OIDS] = {'\0'},
       *values[SNMP_MAX_NUM_OIDS] = {NULL};

  if (ntop_lua_check(vm, __FUNCTION__, idx, LUA_TSTRING) != CONST_LUA_OK)
    return (CONST_LUA_ERROR);
  agent_host = (char*)lua_tostring(vm, idx++);

  if (ntop_lua_check(vm, __FUNCTION__, idx, LUA_TSTRING) != CONST_LUA_OK)
    return (CONST_LUA_ERROR);
  level = (char*)lua_tostring(vm, idx++);

  if (ntop_lua_check(vm, __FUNCTION__, idx, LUA_TSTRING) != CONST_LUA_OK)
    return (CONST_LUA_ERROR);
  username = (char*)lua_tostring(vm, idx++);

  if (ntop_lua_check(vm, __FUNCTION__, idx, LUA_TSTRING) != CONST_LUA_OK)
    return (CONST_LUA_ERROR);
  auth_protocol = (char*)lua_tostring(vm, idx++);

  if (ntop_lua_check(vm, __FUNCTION__, idx, LUA_TSTRING) != CONST_LUA_OK)
    return (CONST_LUA_ERROR);
  auth_passphrase = (char*)lua_tostring(vm, idx++);

  if (ntop_lua_check(vm, __FUNCTION__, idx, LUA_TSTRING) != CONST_LUA_OK)
    return (CONST_LUA_ERROR);
  privacy_protocol = (char*)lua_tostring(vm, idx++);

  if (ntop_lua_check(vm, __FUNCTION__, idx, LUA_TSTRING) != CONST_LUA_OK)
    return (CONST_LUA_ERROR);
  privacy_passphrase = (char*)lua_tostring(vm, idx++);

  if (ntop_lua_check(vm, __FUNCTION__, idx, LUA_TSTRING) != CONST_LUA_OK)
    return (CONST_LUA_ERROR);
  context_name = (char*)lua_tostring(vm, idx++);

  if (ntop_lua_check(vm, __FUNCTION__, idx, LUA_TNUMBER) != CONST_LUA_OK)
    return (CONST_LUA_ERROR);
  timeout = min(timeout, (u_int)lua_tointeger(vm, idx));
  idx++;  // Do not out idx++ above as min is a #define and on some platforms it
          // will increase idx twice

  /* Add OIDs */
  while ((oid_idx < SNMP_MAX_NUM_OIDS) && (lua_type(vm, idx) == LUA_TSTRING)) {
    if (pduType == snmp_set_pdu) {
      /* SET */
      oid[oid_idx] = (char*)lua_tostring(vm, idx);

      /* Types
         i: INTEGER, u: unsigned INTEGER, t: TIMETICKS, a: IPADDRESS
         o: OBJID, s: STRING, x: HEX STRING, d: DECIMAL STRING
         U: unsigned int64, I: signed int64, F: float, D: double
      */
      if (lua_type(vm, idx + 1) != LUA_TSTRING) return (CONST_LUA_ERROR);
      value_types[oid_idx] = ((char*)lua_tostring(vm, idx + 1))[0];

      if (lua_type(vm, idx + 2) != LUA_TSTRING) return (CONST_LUA_ERROR);
      values[oid_idx] = (char*)lua_tostring(vm, idx + 2);

      oid_idx += 3, idx += 3;
    } else {
      oid[oid_idx++] = (char*)lua_tostring(vm, idx);
      idx++;
    }
  }

  if (oid_idx == 0) {
    /* Missing OIDs */
    return (CONST_LUA_ERROR);
  }

  send_snmpv3_request(agent_host, level, username, auth_protocol,
                      auth_passphrase, privacy_protocol, privacy_passphrase,
                      context_name, pduType, oid, value_types, values,
                      _batch_mode);

  if (skip_first_param)
    return (CONST_LUA_OK); /* This is an async call */
  else
    return (snmp_read_response(vm, timeout));
}
#endif

/* ******************************************* */

int SNMP::snmp_get_fctn(lua_State* vm, snmp_pdu_primitive pduType,
                        bool skip_first_param, bool _batch_mode) {
  if (lua_type(vm, skip_first_param ? 5 : 4) != LUA_TNUMBER) {
#ifdef HAVE_LIBSNMP
    return (snmpv3_get_fctn(vm, pduType, skip_first_param, _batch_mode));
#else
    return (CONST_LUA_ERROR); /* not supported */
#endif
  } else {
    char *agent_host, *community;
    u_int timeout = 5, version = snmp_version, oid_idx = 0,
          idx = skip_first_param ? 2 : 1;
    char* oid[SNMP_MAX_NUM_OIDS] = {NULL};
#ifdef HAVE_LIBSNMP
    char value_types[SNMP_MAX_NUM_OIDS] = {'\0'},
         *values[SNMP_MAX_NUM_OIDS] = {NULL};
#endif

    if (ntop_lua_check(vm, __FUNCTION__, idx, LUA_TSTRING) != CONST_LUA_OK)
      return (CONST_LUA_ERROR);
    agent_host = (char*)lua_tostring(vm, idx++);

    if (ntop_lua_check(vm, __FUNCTION__, idx, LUA_TSTRING) != CONST_LUA_OK)
      return (CONST_LUA_ERROR);
    community = (char*)lua_tostring(vm, idx++);

    if (ntop_lua_check(vm, __FUNCTION__, idx, LUA_TNUMBER) != CONST_LUA_OK)
      return (CONST_LUA_ERROR);

    timeout = min(timeout, (u_int)lua_tointeger(vm, idx));

    idx++;  // Do not out idx++ above as min is a #define and on some platforms
    // it will increase idx twice

    if (ntop_lua_check(vm, __FUNCTION__, idx, LUA_TNUMBER) != CONST_LUA_OK)
      return (CONST_LUA_ERROR);
    version = (u_int)lua_tointeger(vm, idx++);

    /* Add OIDs */
    while ((oid_idx < SNMP_MAX_NUM_OIDS) &&
           (lua_type(vm, idx) == LUA_TSTRING)) {
      if (pduType == snmp_set_pdu) {
        /* SET */
        char* o = (char*)lua_tostring(vm, idx);

        /* Remove heading spaces */
        while (o[0] == ' ') o++;

        oid[oid_idx] = o;

        /* Types
           i: INTEGER, u: unsigned INTEGER, t: TIMETICKS, a: IPADDRESS
           o: OBJID, s: STRING, x: HEX STRING, d: DECIMAL STRING
           U: unsigned int64, I: signed int64, F: float, D: double
        */
        if (lua_type(vm, idx + 1) != LUA_TSTRING) return (CONST_LUA_ERROR);
#ifdef HAVE_LIBSNMP
        value_types[oid_idx] = ((char*)lua_tostring(vm, idx + 1))[0];
#endif

        if (lua_type(vm, idx + 2) != LUA_TSTRING) return (CONST_LUA_ERROR);
#ifdef HAVE_LIBSNMP
        values[oid_idx] = (char*)lua_tostring(vm, idx + 2);
#endif

        oid_idx += 3, idx += 3;
      } else {
        /* GET */
        char* o = (char*)lua_tostring(vm, idx);

        /* Remove heading spaces */
        while (o[0] == ' ') o++;

        oid[oid_idx++] = o;
        idx++;
      }
    }

    if (oid_idx == 0) {
      /* Missing OIDs */
      return (CONST_LUA_ERROR);
    }

    if (pduType == snmp_set_pdu) {
      /* SET */
#ifdef HAVE_LIBSNMP
      send_snmp_set_request(agent_host, community, pduType, version, oid,
                            value_types, values);
#else
      return (CONST_LUA_ERROR); /* not supported */
#endif
    } else {
      send_snmpv1v2c_request(agent_host, community, pduType, version, oid,
                             _batch_mode);
    }

    if (skip_first_param)
      return (CONST_LUA_OK); /* This is an async call */
    else
      return (snmp_read_response(vm, timeout));
  }
}

/* ******************************************* */
