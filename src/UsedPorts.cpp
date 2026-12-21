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

  clearPorts(&udp_server_ports), clearPorts(&tcp_server_ports);
  clearPorts(&udp_client_contacted_ports), clearPorts(&tcp_client_contacted_ports);
  freeRetiredLists();
}

/* *************************************** */

void UsedPorts::reset() {
  clearPorts(&udp_server_ports), clearPorts(&tcp_server_ports);
  clearPorts(&udp_client_contacted_ports), clearPorts(&tcp_client_contacted_ports);

  if (h) {
    /* The ports saved in redis are forgotten too: an empty bitmap, rather
     * than none, so that they are not restored (see restore()). It is saved,
     * with the ports learnt from now on, when the host is deleted */
    if (bitmap_server_ports) delete bitmap_server_ports;
    bitmap_server_ports = new (std::nothrow) ServerPortsBitmap();
  }

}

/* *************************************** */

void UsedPorts::setLuaArray(lua_State* vm, NetworkInterface* iface,
                            bool isTCP, const PortsList* ports) {
  if (ports) {
    u_int32_t num = ports->size();

    for (u_int32_t i = 0; i < num; i++) {
      char str[32], buf[64];

      snprintf(str, sizeof(str), "%s:%u", isTCP ? "tcp" : "udp",
               (*ports)[i].port);
      lua_push_str_table_entry(
          vm, str,
          ndpi_protocol2name(iface->get_ndpi_struct(),
                             PortsList::unpackProto((*ports)[i].proto), buf,
                             sizeof(buf)));
    }
  }
}

/* *************************************** */

/* The list is retired, not deleted: it can still be read */
void UsedPorts::clearPorts(Ports* p) {
  PortsList* l = p->list;

  p->index.clear();

  if (l) retired_lists.push_back(l), p->list = NULL;
}

/* *************************************** */

void UsedPorts::freeRetiredLists() {
  for (u_int i = 0; i < retired_lists.size(); i++) delete retired_lists[i];

  retired_lists.clear();
}

/* *************************************** */

void UsedPorts::lua(lua_State* vm, NetworkInterface* iface) {
  lua_newtable(vm);

  /* ***************************** */
  lua_newtable(vm);

  setLuaArray(vm, iface, true, tcp_server_ports.list);
  setLuaArray(vm, iface, false, udp_server_ports.list);

  lua_pushstring(vm, "local_server_ports");
  lua_insert(vm, -2);
  lua_settable(vm, -3);

  /* ***************************** */

  lua_newtable(vm);

  setLuaArray(vm, iface, true, tcp_client_contacted_ports.list);
  setLuaArray(vm, iface, false, udp_client_contacted_ports.list);

  lua_pushstring(vm, "remote_contacted_ports");
  lua_insert(vm, -2);
  lua_settable(vm, -3);

  /* ***************************** */

  lua_pushstring(vm, "used_ports");
  lua_insert(vm, -2);
  lua_settable(vm, -3);
}

/* *************************************** */

/* Set the protocol of a port: the protocol of the latest flow of the port, but
 * a protocol not known (e.g. a flow whose protocol has only been guessed, see
 * Flow::updateServerPortsStats) never replaces a known one.
 * Return true when the port is new */
bool UsedPorts::setPort(Ports* p, u_int16_t port, ndpi_protocol* proto) {
  std::unordered_map<u_int16_t, u_int32_t>::iterator it = p->index.find(port);
  PortsList* l = p->list;
  u_int32_t packed = PortsList::packProto(proto->proto);

  if (it != p->index.end()) {
    if ((proto->proto.master_protocol != NDPI_PROTOCOL_UNKNOWN) ||
        (proto->proto.app_protocol != NDPI_PROTOCOL_UNKNOWN))
      (*l)[it->second].proto = packed;

    return (false);
  }

  /* The ports are chosen by the traffic (e.g. a port scan) and copied to Lua
     with the host: bound them */
  if (l && (l->size() >= MAX_NUM_USED_PORTS)) return (false);

  if ((l == NULL) || (l->size() == l->getCapacity())) {
    /* Full (or none yet): a copy twice as large, so that over the life of the
     * host at most twice its ports are copied */
    PortsList* bigger = new (std::nothrow) PortsList(l ? 2 * l->getCapacity() : 8);

    if (bigger == NULL) return (false);

    if (l) {
      for (u_int32_t i = 0; i < l->size(); i++)
        bigger->append((*l)[i].port, (*l)[i].proto);

      retired_lists.push_back(l);
    }

    p->list = l = bigger;
  }

  p->index[port] = l->size();
  l->append(port, packed);

  return (true);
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

  restore();

  if (isTCP) {
    set_new_port = setPort(&tcp_server_ports, port, proto);
    if (bitmap_server_ports) bitmap_server_ports->addPort(true, port);
  } else {
    set_new_port = setPort(&udp_server_ports, port, proto);
    if (bitmap_server_ports) bitmap_server_ports->addPort(false, port);
  }

  return set_new_port;
}

/* *************************************** */

void UsedPorts::setContactedPort(bool isTCP, u_int16_t port,
                                 ndpi_protocol* proto) {
  if (isSecondaryFlowProtocol(proto)) return;

  setPort(isTCP ? &tcp_client_contacted_ports : &udp_client_contacted_ports,
          port, proto);
}

/* *************************************** */

char* UsedPorts::getRedisKey(char* redis_key, size_t key_len) {
  static char buf[64];

  snprintf(redis_key, key_len, LOCALHOST_SERVER_PORT_BITMAP,
           h->getSerializationKey(buf, sizeof(buf), true));
  return redis_key;
}
