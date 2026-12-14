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

#ifndef HAVE_NEDGE

/* **************************************************** */

bool SyslogCollectorInterface::openSocket(syslog_socket* ss,
                                          const char* server_address,
                                          int server_port, int protocol) {
  struct sockaddr_in listen_addr;
  int reuse = 1;

  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[new] %s", __FILE__);

  ntop->getTrace()->traceEvent(TRACE_NORMAL, "Starting %s syslog collector on %s:%d",
			       protocol == SOCK_DGRAM ? "UDP" : "TCP", server_address, server_port);

  ss->sock =
    Utils::openSocket(AF_INET, protocol, 0, "SyslogCollectorInterface");

  if (ss->sock < 0) {
    ntop->getTrace()->traceEvent(TRACE_ERROR, "socket error");
    return false;
  }

  /* Allow to re-bind in case previous instance died */
  if (setsockopt(ss->sock, SOL_SOCKET, SO_REUSEADDR,
#ifdef WIN32
                 (const char*)
#endif
                 &reuse,
                 sizeof(reuse)) != 0) {
    ntop->getTrace()->traceEvent(TRACE_ERROR, "setsockopt error");
    return false;
  }

  memset(&listen_addr, 0, sizeof(listen_addr));

  listen_addr.sin_family = AF_INET;
  listen_addr.sin_addr.s_addr = inet_addr(server_address);
  listen_addr.sin_port = htons(server_port);

  if (::bind(ss->sock, (struct sockaddr*)&listen_addr,
             sizeof(struct sockaddr)) != 0) {
    ntop->getTrace()->traceEvent(TRACE_ERROR, "bind error");
    return false;
  }

  if (protocol == SOCK_STREAM) {
    if (listen(ss->sock, MAX_SYSLOG_SUBSCRIBERS) != 0) {
      ntop->getTrace()->traceEvent(TRACE_ERROR, "listen error");
      return false;
    }

    memset(tcp_connections, 0, sizeof(tcp_connections));
  }

  ntop->getTrace()->traceEvent(TRACE_NORMAL, "Accepting %s connections on %s:%d",
			       protocol == SOCK_DGRAM ? "UDP" : "TCP", server_address, server_port);

  return true;
}

/* **************************************************** */

void SyslogCollectorInterface::closeSocket(syslog_socket* ss, int protocol) {
  close(ss->sock);

  if (protocol == SOCK_STREAM) {
    for (int i = 0; i < MAX_SYSLOG_SUBSCRIBERS; ++i)
      if (tcp_connections[i].socket != 0)
        Utils::closeSocket(tcp_connections[i].socket);
  }
}

/* **************************************************** */

SyslogCollectorInterface::SyslogCollectorInterface(const char* _endpoint)
  : SyslogParserInterface(_endpoint) {
  char *tmp, *pos, *port, *address, *protocol;
  const char* server_address;
  int server_port;

  udp_socket.enable = true;
  tcp_socket.enable = true;

  endpoint = strdup(_endpoint);

  if (endpoint == NULL) throw("memory allocation error");

  tmp = strdup(_endpoint);

  if (tmp == NULL) throw("memory allocation error");

  /*
   * Interface name format:
   * syslog://<ip>:<port>[@{udp,tcp}]
   */

  if (strncmp(tmp, (char*)"syslog://", 9) == 0) {
    address = &tmp[9];
  } else {
    address = tmp;
  }

  pos = strchr(address, '@');

  if (pos != NULL) {
    pos[0] = '\0';
    pos++;
    protocol = pos;

    if (strcmp(protocol, "udp") == 0)
      tcp_socket.enable = false;
    else if (strcmp(protocol, "tcp") == 0)
      udp_socket.enable = false;
  }

  port = strchr(address, ':');

  if (port != NULL) {
    port[0] = '\0';
    port++;
    server_port = atoi(port);
  } else {
    throw("bad tcp bind address format");
  }

  if (strcmp(address, "*") == 0) {
    /* any address */
    server_address = "0.0.0.0";
  } else {
    server_address = address;
  }

  if (udp_socket.enable)
    if (!openSocket(&udp_socket, server_address, server_port, SOCK_DGRAM))
      throw("Error opening socket");

  if (tcp_socket.enable)
    if (!openSocket(&tcp_socket, server_address, server_port, SOCK_STREAM))
      throw("Error opening socket");

  free(tmp);
}

/* **************************************************** */

SyslogCollectorInterface::~SyslogCollectorInterface() {
  if (udp_socket.enable) closeSocket(&udp_socket, SOCK_DGRAM);

  if (tcp_socket.enable) closeSocket(&tcp_socket, SOCK_STREAM);

  free(endpoint);
}

/* **************************************************** */

/*
  Nothing is ever sent to a client: without keepalive a client that disappears
  without closing the connection (power loss, expired NAT/firewall state) is
  never detected and holds its slot forever
*/
static void setKeepAlive(int sock) {
  int val = DEFAULT_ZMQ_TCP_KEEPALIVE;

  if (setsockopt(sock, SOL_SOCKET, SO_KEEPALIVE, (const char*)&val,
                 sizeof(val)) != 0) {
    ntop->getTrace()->traceEvent(TRACE_WARNING,
                                 "Unable to set tcp keepalive on syslog client");
    return;
  }

#if defined(TCP_KEEPIDLE) && defined(TCP_KEEPINTVL) && defined(TCP_KEEPCNT)
  /* Same timings as the ZMQ collector (see ZMQUtils::setKeepalive) */
  val = DEFAULT_ZMQ_TCP_KEEPALIVE_IDLE;
  setsockopt(sock, IPPROTO_TCP, TCP_KEEPIDLE, (const char*)&val, sizeof(val));

  val = DEFAULT_ZMQ_TCP_KEEPALIVE_CNT;
  setsockopt(sock, IPPROTO_TCP, TCP_KEEPCNT, (const char*)&val, sizeof(val));

  val = DEFAULT_ZMQ_TCP_KEEPALIVE_INTVL;
  setsockopt(sock, IPPROTO_TCP, TCP_KEEPINTVL, (const char*)&val, sizeof(val));
#endif
}

/* **************************************************** */

int SyslogCollectorInterface::handleNewConnection() {
  char client_ipv4_str[INET_ADDRSTRLEN];
  struct sockaddr_in client_addr;
  socklen_t client_len = sizeof(client_addr);
  int new_client_sock;
  int i;

  memset(&client_addr, 0, sizeof(client_addr));

  new_client_sock =
    accept(tcp_socket.sock, (struct sockaddr*)&client_addr, &client_len);

  if (new_client_sock < 0) {
    ntop->getTrace()->traceEvent(TRACE_ERROR, "accept() failure");
    return -1;
  }

  inet_ntop(AF_INET, &client_addr.sin_addr, client_ipv4_str, INET_ADDRSTRLEN);

  ntop->getTrace()->traceEvent(TRACE_NORMAL, "Incoming connection from %s:%d",
                               client_ipv4_str, client_addr.sin_port);

  setKeepAlive(new_client_sock);

  for (i = 0; i < MAX_SYSLOG_SUBSCRIBERS; ++i) {
    if (tcp_connections[i].socket == 0) {
      tcp_connections[i].socket = new_client_sock;
      tcp_connections[i].address = client_addr;
      tcp_connections[i].line_len = 0;
      snprintf(tcp_connections[i].ip_str, sizeof(tcp_connections[i].ip_str),
               "%s", client_ipv4_str);
      return 0;
    }
  }

  ntop->getTrace()->traceEvent(
			       TRACE_NORMAL, "Too many connections. Closing connection from %s:%d",
			       client_ipv4_str, client_addr.sin_port);

  close(new_client_sock);

  return -1;
}

/* **************************************************** */

void SyslogCollectorInterface::closeConnection(syslog_client* client) {
  ntop->getTrace()->traceEvent(TRACE_NORMAL,
                               "Closing client socket for %s:%d\n",
                               client->ip_str, client->address.sin_port);

  close(client->socket);
  client->socket = 0;
}

/* **************************************************** */

int SyslogCollectorInterface::receiveUDP(int socket) {
  char buffer[8192], ip_str[INET_ADDRSTRLEN];
  int len;
  char *line, *pos;
  struct sockaddr_in client_addr;
  socklen_t client_addr_len = sizeof(client_addr);

  // Note: do not loop to handle other clients in round robin
  // and also handle purgeIdle
  len = recvfrom(socket,
#ifndef WIN32
                 (void*)
#endif
                 buffer,
                 sizeof(buffer) - 1,
#ifndef WIN32
                 MSG_DONTWAIT
#else
                 0
#endif
                 ,
                 (struct sockaddr*)&client_addr, &client_addr_len);

  if (len < 0) {
    if (errno == EAGAIN || errno == EWOULDBLOCK) {
      ntop->getTrace()->traceEvent(TRACE_INFO, "Client is not ready (%d)",
                                   errno);
      return 0;
    }

    ntop->getTrace()->traceEvent(TRACE_ERROR, "Client error");
    return -1;
  }

  inet_ntop(AF_INET, &client_addr.sin_addr, ip_str, sizeof(ip_str));

  buffer[len] = '\0';
  line = strtok_r(buffer, "\n", &pos);

  while (line) {
    recvStats.num_flows += parseLog(line, ip_str);
    line = strtok_r(NULL, "\n", &pos);
  }

  ntop->getTrace()->traceEvent(TRACE_INFO, "Total received bytes: %d", len);

  return 0;
}

/* **************************************************** */

int SyslogCollectorInterface::receiveFromClient(syslog_client* client) {
  const u_int32_t max_len = sizeof(client->line) - 1;
  char *line = client->line, *end, *newline;
  int len;

  ntop->getTrace()->traceEvent(TRACE_INFO, "Trying to receive from %s:%d",
                               client->ip_str, client->address.sin_port);

  /* Read what is available without waiting for the end of the line: it would
     block the only thread that serves all the clients. A line split across
     chunks is kept in client->line until its '\n' is received */
  len = recv(client->socket, &client->line[client->line_len],
             max_len - client->line_len,
#ifndef WIN32
             MSG_DONTWAIT
#else
             0
#endif
  );

  if (len < 0) {
    if (errno == EAGAIN || errno == EWOULDBLOCK || errno == EINTR) {
      ntop->getTrace()->traceEvent(TRACE_INFO, "Client is not ready (%d)",
                                   errno);
      return 0;
    }

    ntop->getTrace()->traceEvent(TRACE_ERROR, "Client error");
    return -1;
  } else if (len == 0) {
    if (client->line_len > 0) {
      /* Last line without '\n' */
      client->line[client->line_len] = '\0';
      recvStats.num_flows += parseLog(client->line, client->ip_str);
    }

    ntop->getTrace()->traceEvent(TRACE_NORMAL, "Client shutdown");
    return -1;
  }

  end = &client->line[client->line_len + len];

  while ((newline = (char*)memchr(line, '\n', end - line)) != NULL) {
    *newline = '\0';
    if (newline != line)
      recvStats.num_flows += parseLog(line, client->ip_str);
    line = newline + 1;
  }

  if ((line == client->line) && (end == &client->line[max_len])) {
    /* Line longer than the buffer: process what has been received so far */
    *end = '\0';
    recvStats.num_flows += parseLog(line, client->ip_str);
    line = end;
  }

  /* Keep the incomplete line (if any) for the next time */
  client->line_len = end - line;
  if ((client->line_len > 0) && (line != client->line))
    memmove(client->line, line, client->line_len);

  ntop->getTrace()->traceEvent(TRACE_INFO, "Total received bytes: %d", len);

  return 0;
}

/* **************************************************** */

void SyslogCollectorInterface::collect_events() {
  u_int32_t max_num_polls_before_purge = MAX_SYSLOG_POLLS_BEFORE_PURGE;
  int socks[2 /* UDP, TCP */ + MAX_SYSLOG_SUBSCRIBERS];
  time_t now, next_purge_idle = time(NULL) + FLOW_PURGE_FREQUENCY;
  int i, n, num_socks, rc;

  ntop->getTrace()->traceEvent(TRACE_NORMAL, "Collecting events on %s", ifname);

  while (isRunning()) {
    while (idle()) {
      purgeIdle(time(NULL));
      sleep(1);
      if (ntop->getGlobals()->isShutdown()) return;
    }

    num_socks = 0;

    if (udp_socket.enable) socks[num_socks++] = udp_socket.sock;

    if (tcp_socket.enable) {
      socks[num_socks++] = tcp_socket.sock;

      for (i = 0; i < MAX_SYSLOG_SUBSCRIBERS; ++i)
        if (tcp_connections[i].socket != 0)
          socks[num_socks++] = tcp_connections[i].socket;
    }

    /* No select() here: accept() can return descriptors >= FD_SETSIZE, which
       do not fit in a fd_set (stack overflow) */
    rc = Utils::pollSockets(socks, num_socks, MAX_SYSLOG_POLL_WAIT_MS);

    now = time(NULL);
    max_num_polls_before_purge--;
    if (rc == 0 || now >= next_purge_idle || max_num_polls_before_purge == 0) {
      purgeIdle(now);
      next_purge_idle = now + FLOW_PURGE_FREQUENCY;
      max_num_polls_before_purge = MAX_SYSLOG_POLLS_BEFORE_PURGE;
    }

    if (rc > 0) {
      for (n = 0; n < num_socks; n++) {
        if (socks[n] == -1) continue; /* Not ready */

        if (udp_socket.enable && (socks[n] == udp_socket.sock)) {
          if (receiveUDP(udp_socket.sock) != 0)
            ntop->getTrace()->traceEvent(TRACE_ERROR,
                                         "Error receiving from UDP socket fd");
        } else if (tcp_socket.enable && (socks[n] == tcp_socket.sock)) {
          handleNewConnection();
        } else {
          for (i = 0; i < MAX_SYSLOG_SUBSCRIBERS; ++i) {
            if (tcp_connections[i].socket == socks[n]) {
              if (receiveFromClient(&tcp_connections[i]) != 0)
                closeConnection(&tcp_connections[i]);
              break;
            }
          }
        }
      }
    }
  }

  ntop->getTrace()->traceEvent(TRACE_NORMAL, "Flow collection is over.");
}

/* **************************************************** */

static void* messagePollLoop(void* ptr) {
  SyslogCollectorInterface* iface = (SyslogCollectorInterface*)ptr;

  iface->setPollerThreadName();

  /* Wait until the initialization completes */
  while (iface->isStartingUp()) sleep(1);

  iface->collect_events();

  return (NULL);
}

/* **************************************************** */

void SyslogCollectorInterface::startPacketPolling() {
  pthread_create(&pollLoop, NULL, messagePollLoop, (void*)this);
  pollLoopCreated = true;

  SyslogParserInterface::startPacketPolling();
}

/* **************************************************** */

bool SyslogCollectorInterface::set_packet_filter(char* filter) {
  ntop->getTrace()->traceEvent(
			       TRACE_ERROR, "No filter can be set on a collector interface. Ignored %s",
			       filter);
  return (false);
}

/* **************************************************** */

void SyslogCollectorInterface::lua(lua_State* vm, bool fullStats) {
  SyslogParserInterface::lua(vm, fullStats);

  lua_push_bool_table_entry(vm, "isSyslog", true);

  lua_newtable(vm);
  lua_push_uint64_table_entry(vm, "flows", recvStats.num_flows);
  lua_pushstring(vm, "syslogRecvStats");
  lua_insert(vm, -2);
  lua_settable(vm, -3);
}

#endif
