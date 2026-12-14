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

/* *************************************** */

UsedPorts::UsedPorts(Host* _h) {
  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[new] %s", __FILE__);
  h = _h, bitmap_server_ports = NULL;
}

/* *************************************** */

void UsedPorts::restore() {
  if (h && (bitmap_server_ports == NULL)) {
    char redis_key[128];

    bitmap_server_ports = new (std::nothrow) ServerPortsBitmap();

    if (bitmap_server_ports != NULL) {
      getRedisKey(redis_key, sizeof(redis_key));

      u_int actual_len = ntop->getRedis()->len(redis_key);
      char* json_str = (char*)malloc(actual_len + 1);

      if (json_str != NULL) {
        if ((ntop->getRedis()->get(redis_key, json_str, actual_len + 1)) == 0) {
          if (!(bitmap_server_ports->deserializer((const char*)json_str)))
            ntop->getTrace()->traceEvent(TRACE_WARNING,
                                         "Bitmap deserialization went wrong");
        }

        free(json_str);
      }
    }
  }
}

/* *************************************** */

UsedPorts::~UsedPorts() {
  if (bitmap_server_ports) {
    if (h) {
      char redis_key[128];
      const char* rsp;

      /* The bitmap, restored from redis, can contain more ports than the
       * allowed ones (e.g. saved by older versions) */
      bitmap_server_ports->limitPorts(MAX_NUM_ASSET_SERVER_PORTS);
      rsp = bitmap_server_ports->serializer();

      if (rsp != NULL) {
        getRedisKey(redis_key, 128);
        ntop->getRedis()->set(redis_key, rsp);
        ndpi_free((void*)rsp);
      }
    }

    delete bitmap_server_ports;
  }
}

/* *************************************** */

void UsedPorts::reset() {
  m.lock(__FILE__, __LINE__);

  udp_server_ports.clear(), tcp_server_ports.clear();
  udp_client_contacted_ports.clear(), tcp_client_contacted_ports.clear();

  if (h) {
    /* The ports saved in redis are forgotten too: an empty bitmap, rather
     * than none, so that they are not restored (see restore()). It is saved,
     * with the ports learnt from now on, when the host is deleted */
    if (bitmap_server_ports) delete bitmap_server_ports;
    bitmap_server_ports = new (std::nothrow) ServerPortsBitmap();
  }

  m.unlock(__FILE__, __LINE__);
}

/* *************************************** */

void UsedPorts::setLuaArray(
    lua_State* vm, NetworkInterface* iface, bool isTCP,
    std::unordered_map<u_int16_t, ndpi_protocol>* ports) {
  if (ports) {
    std::vector<std::pair<u_int16_t, ndpi_protocol>> ports_copy;
    std::vector<std::pair<u_int16_t, ndpi_protocol>>::iterator it;

    /* Walk a copy, not to hold the lock (and with it the threads processing
     * the flows) while the Lua table is built */
    m.lock(__FILE__, __LINE__);
    ports_copy.assign(ports->begin(), ports->end());
    m.unlock(__FILE__, __LINE__);

    for (it = ports_copy.begin(); it != ports_copy.end(); ++it) {
      char str[32], buf[64];

      snprintf(str, sizeof(str), "%s:%u", isTCP ? "tcp" : "udp", it->first);
      lua_push_str_table_entry(
          vm, str,
          ndpi_protocol2name(iface->get_ndpi_struct(), it->second.proto, buf,
                             sizeof(buf)));
    }
  }
}

/* *************************************** */

void UsedPorts::lua(lua_State* vm, NetworkInterface* iface) {
  lua_newtable(vm);

  /* ***************************** */
  lua_newtable(vm);

  setLuaArray(vm, iface, true, &tcp_server_ports);
  setLuaArray(vm, iface, false, &udp_server_ports);

  lua_pushstring(vm, "local_server_ports");
  lua_insert(vm, -2);
  lua_settable(vm, -3);

  /* ***************************** */

  lua_newtable(vm);

  setLuaArray(vm, iface, true, &tcp_client_contacted_ports);
  setLuaArray(vm, iface, false, &udp_client_contacted_ports);

  lua_pushstring(vm, "remote_contacted_ports");
  lua_insert(vm, -2);
  lua_settable(vm, -3);

  /* ***************************** */

  lua_pushstring(vm, "used_ports");
  lua_insert(vm, -2);
  lua_settable(vm, -3);
}

/* *************************************** */

/* Set the protocol of a port of a map: the protocol of the latest flow of the
 * port, but a protocol not known (e.g. a flow whose protocol has only been
 * guessed, see Flow::updateServerPortsStats) never replaces a known one.
 * Return true when the port is new */
static bool setPortProtocol(std::unordered_map<u_int16_t, ndpi_protocol>* ports,
                            u_int16_t port, ndpi_protocol* proto) {
  std::unordered_map<u_int16_t, ndpi_protocol>::iterator it = ports->find(port);

  if (it == ports->end()) {
    /* The ports are chosen by the traffic (e.g. a port scan) and copied to
       Lua with the host: bound them */
    if (ports->size() >= MAX_NUM_USED_PORTS) return (false);

    (*ports)[port] = *proto;
    return (true);
  }

  if ((proto->proto.master_protocol != NDPI_PROTOCOL_UNKNOWN) ||
      (proto->proto.app_protocol != NDPI_PROTOCOL_UNKNOWN))
    it->second = *proto;

  return (false);
}

/* *************************************** */

/* The ports of the flows opened by another one, the real server being the one
 * of the control flow: FTP data (FTP control), RTP, RTCP and SRTP media (SIP,
 * RTSP, H.323, WebRTC signalling). Both sides of a media flow send, and its
 * ports are negotiated: none of them is a server port */
static bool isSecondaryFlowProtocol(u_int16_t protocol) {
  switch (protocol) {
    case NDPI_PROTOCOL_FTP_DATA:
    case NDPI_PROTOCOL_RTP:
    case NDPI_PROTOCOL_RTCP:
    case NDPI_PROTOCOL_SRTP:
      return (true);
    default:
      return (false);
  }
}

static bool isSecondaryFlowProtocol(ndpi_protocol* proto) {
  return (isSecondaryFlowProtocol(proto->proto.master_protocol) ||
          isSecondaryFlowProtocol(proto->proto.app_protocol));
}

/* *************************************** */

/*Return false if not new server port are detected after the learning period,
 * true otherwise */
bool UsedPorts::setServerPort(bool isTCP, u_int16_t port,
                              ndpi_protocol* proto) {
  bool set_new_port = false;

  if (isSecondaryFlowProtocol(proto)) return (false);

  m.lock(__FILE__, __LINE__);

  restore();

  if (isTCP) {
    set_new_port = setPortProtocol(&tcp_server_ports, port, proto);
    if (bitmap_server_ports) bitmap_server_ports->addPort(true, port);
  } else {
    set_new_port = setPortProtocol(&udp_server_ports, port, proto);
    if (bitmap_server_ports) bitmap_server_ports->addPort(false, port);
  }

  m.unlock(__FILE__, __LINE__);

  return set_new_port;
}

/* *************************************** */

void UsedPorts::setContactedPort(bool isTCP, u_int16_t port,
                                 ndpi_protocol* proto) {
  if (isSecondaryFlowProtocol(proto)) return;

  m.lock(__FILE__, __LINE__);
  setPortProtocol(isTCP ? &tcp_client_contacted_ports : &udp_client_contacted_ports, port,
                  proto);
  m.unlock(__FILE__, __LINE__);
}

/* *************************************** */

char* UsedPorts::getRedisKey(char* redis_key, size_t key_len) {
  static char buf[64];

  snprintf(redis_key, key_len, LOCALHOST_SERVER_PORT_BITMAP,
           h->getSerializationKey(buf, sizeof(buf), true));
  return redis_key;
}
