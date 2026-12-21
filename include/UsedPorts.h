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

#ifndef _USED_PORTS_H_
#define _USED_PORTS_H_

#include "ntop_includes.h"

/*
  Ports with their protocol, read by any thread (GUI, walkers) while the thread
  of the host appends to it, with no lock: an entry is written before count is
  increased (release), the readers read count first (acquire). The protocol of
  an entry is updated in place (relaxed). When full, UsedPorts replaces it with
  a larger copy (see UsedPorts::setPort).
*/
class PortsList {
 public:
  struct Entry {
    u_int16_t port;                /* Written once, before being counted */
    RelaxedValue<u_int32_t> proto; /* (master_protocol << 16) | app_protocol */
  };

 private:
  Entry* entries;
  u_int32_t capacity, count;

 public:
  PortsList(u_int32_t _capacity) {
    entries = new Entry[_capacity], capacity = _capacity, count = 0;
  }
  ~PortsList() { delete[] entries; }

  static inline u_int32_t packProto(ndpi_master_app_protocol p) {
    return (((u_int32_t)p.master_protocol << 16) | p.app_protocol);
  }
  static inline ndpi_master_app_protocol unpackProto(u_int32_t p) {
    ndpi_master_app_protocol r;

    r.master_protocol = p >> 16, r.app_protocol = p & 0xFFFF;
    return (r);
  }

  /* Thread of the host only: false when full */
  inline bool append(u_int16_t port, u_int32_t proto) {
    if (count == capacity) return (false);
    entries[count].port = port, entries[count].proto = proto;
    __atomic_store_n(&count, count + 1, __ATOMIC_RELEASE);
    return (true);
  }

  /* Any thread */
  inline u_int32_t size() const {
    return (__atomic_load_n(&count, __ATOMIC_ACQUIRE));
  }
  inline u_int32_t getCapacity() const { return (capacity); }
  inline Entry& operator[](u_int32_t i) { return (entries[i]); }
  inline const Entry& operator[](u_int32_t i) const { return (entries[i]); }
};

/* *************************************** */

class UsedPorts {
 private:
  /* The ports of a kind (e.g. TCP server) */
  struct Ports {
    std::unordered_map<u_int16_t /* port */, u_int32_t /* entry */>
        index;                  /* Thread of the host only */
    PublishedPtr<PortsList> list; /* NULL until the first port */
  };

  Host* h;
  Ports udp_server_ports, tcp_server_ports, udp_client_contacted_ports,
      tcp_client_contacted_ports;
  /* Lists replaced (when full, or on reset) but possibly still being read:
   * freed by freeRetiredLists() */
  std::vector<PortsList*> retired_lists;

  ServerPortsBitmap* bitmap_server_ports;

  bool setPort(Ports* p, u_int16_t port, ndpi_protocol* proto);
  void clearPorts(Ports* p);
  void setLuaArray(lua_State* vm, NetworkInterface* iface, bool isTCP,
                   const PortsList* ports);
  char* getRedisKey(char* redis_key, size_t key_len);
  void restore();

 public:
  UsedPorts(Host* h);
  ~UsedPorts();

  void reset();

  void lua(lua_State* vm, NetworkInterface* iface);

  bool setServerPort(bool isTCP, u_int16_t port, ndpi_protocol* proto);
  void setContactedPort(bool isTCP, u_int16_t port, ndpi_protocol* proto);
  /* Called periodically by the thread of the host: the readers of the lists
   * retired since the previous call are done with them */
  void freeRetiredLists();

  /* Any thread (NULL when there are no ports) */
  inline const PortsList* getServerPorts(bool isTCP) {
    return (isTCP ? tcp_server_ports.list : udp_server_ports.list);
  }
};

#endif /* _USED_PORTS_H_ */
