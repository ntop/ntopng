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
#include "flow_checks_includes.h"

/* ***************************************************** */

ServerConfiguration::ServerConfiguration() {
  servers = new (std::nothrow) ServersTree();
}

/* ***************************************************** */

ServerConfiguration::~ServerConfiguration() {
  if (servers) delete servers;
}

/* ***************************************************** */

void ServerConfiguration::reloadServersConfiguration() {
  ServersTree *old_servers, *new_servers = new (std::nothrow) ServersTree();

  if (new_servers == NULL) return;

  for (int type = 1; type < HOST_SERVICE_MAX; type++)
    loadConfiguration(new_servers, (HostService)type);

  /* Swap trees */
  lock.wrlock(__FILE__, __LINE__);
  old_servers = servers;
  servers = new_servers;
  lock.unlock(__FILE__, __LINE__);

  if (old_servers) delete old_servers;
}

/* ***************************************************** */

bool ServerConfiguration::isEmptyConfiguration(HostService type) {
  bool empty;

  lock.rdlock(__FILE__, __LINE__);
  empty = ((servers == NULL) || (servers->num_servers[type] == 0));
  lock.unlock(__FILE__, __LINE__);

  return (empty);
}

/* ***************************************************** */

u_int32_t ServerConfiguration::getServerTypes(IpAddress* ip,
                                              u_int16_t vlan_id) {
  ndpi_patricia_node_t* found_node;
  u_int32_t types = 0;

  if (!ip) return (0);

  lock.rdlock(__FILE__, __LINE__); /* servers can be swapped */

  if (servers) {
    found_node = (ndpi_patricia_node_t*)ip->findAddress(servers->tree.getAddressTree(vlan_id & 0xFFF));

    if (found_node) types = (u_int32_t)ndpi_patricia_get_node_u64(found_node);
  }

  lock.unlock(__FILE__, __LINE__);

  return (types);
}

/* ***************************************************** */

/* Add server to the tree. Note: the same address can be configured for multiple server types,
 * we merge the new type with the types already set for the address (bitmap) */
void ServerConfiguration::addServer(ServersTree* st, HostService type,
                                    u_int16_t vlan_id, const char* net) {
  AddressTree* t = st->tree.getAddressTree(vlan_id & 0xFFF);
  int64_t cur_types = t ? t->find(net) : -1 /* Not found */;
  u_int64_t types = (cur_types > 0) ? (u_int64_t) cur_types : 0;

  types |= ((u_int64_t)1 << type);

  if (!st->tree.addAddress(vlan_id, net, (int64_t)types)) {
    ntop->getTrace()->traceEvent(TRACE_WARNING, "Unable to add tree node in Server "
                                 "Configuration [vlan %i] [IP: %s]", vlan_id, net);
    return;
  }

  st->num_servers[type]++;
}

/* ***************************************************** */

/* Load the configured servers for the service from Redis
 * (see CONST_SERVICE_CONFIGURATION_REDIS_KEY) */
void ServerConfiguration::loadConfiguration(ServersTree* st, HostService type) {
  char* rsp = NULL;
  const char* service_name = Utils::hostService2str(type);
  char key[64];
  Redis* redis = ntop->getRedis();
  u_int actual_len;

  if (service_name == NULL) return;

  snprintf(key, sizeof(key), CONST_SERVICE_CONFIGURATION_REDIS_KEY, service_name);

  actual_len = redis->len(key);

  if (actual_len++ /* ++ for the \0 */ > 0 && (rsp = (char*)malloc(actual_len)) != NULL) {
    redis->get(key, rsp, actual_len);
    /* Get a list of Servers separated by commas */
    std::string ipStr(rsp);
    char charToRemove = ' ';

    /* Remove the spaces between the IPs */
    ipStr.erase(std::remove(ipStr.begin(), ipStr.end(), charToRemove), ipStr.end());

    /* Now iterate the string */
    std::stringstream ipList(ipStr);
    std::string ip;
    while (std::getline(ipList, ip, ',')) {
      u_int16_t vlan_id = 0;
      char* at = NULL;

      if (ip.empty()) continue;

      /* Check for the VLAN */
      if ((at = strchr((char*)ip.c_str(), '@'))) {
        vlan_id = atoi(at + 1);
        *at = '\0';
      } else
        vlan_id = 0;

      std::vector<std::string> hosts;

      switch (Utils::ipv4RangeToHosts(ip.c_str(), &hosts)) {
        case 0: /* Not a range */
          addServer(st, type, vlan_id, ip.c_str());
          break;

        case 1: /* Host range, e.g. 192.168.2.[25-30] */
          for (const std::string& host : hosts)
            addServer(st, type, vlan_id, host.c_str());
          break;

        default:
          ntop->getTrace()->traceEvent(
              TRACE_WARNING, "Invalid host range in Server Configuration [%s]",
              ip.c_str());
          break;
      }
    }

    if (rsp) free(rsp);
  }
}

/* ***************************************************** */
