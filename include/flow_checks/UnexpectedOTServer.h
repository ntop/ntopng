/*
 *
 * (C) 2026 - ntop.org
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

#ifndef _UNEXPECTED_OT_SERVER_H_
#define _UNEXPECTED_OT_SERVER_H_

#include "ntop_includes.h"

class UnexpectedOTServer : public UnexpectedServer {
 private:
  FlowAlertType getAlertType() const {
    return UnexpectedOTServerAlert::getClassType();
  }
  HostService getHostService() const { return (HOST_SERVICE_OT); }
  /* Whether the server of the flow has sent at least a packet (a reply) */
  bool serverReplied(Flow* f) { return (f->get_packets_srv2cli() > 0); }

 protected:
  bool isAllowedHost(Flow* f);
  bool isAllowedProto(Flow* f) { return (f->isOT()); }

 public:
  UnexpectedOTServer()
      : UnexpectedServer(true /* has_flow_end */, ntopng_edition_enterprise_l) {};
  ~UnexpectedOTServer() {};

  /* A host is an unexpected OT server only when it replies (not when a client
   * probes it): the flows are checked as soon as the protocol is detected, if
   * the server has already replied, and again when they end. A flow alerted
   * twice keeps the first alert only (see Flow::triggerAlert()) */
  void protocolDetected(Flow* f) {
    if (serverReplied(f)) UnexpectedServer::protocolDetected(f);
  }
  void flowEnd(Flow* f) {
    if (serverReplied(f)) UnexpectedServer::protocolDetected(f);
  }

  FlowAlert* buildAlert(Flow* f) {
    UnexpectedOTServerAlert* alert = new UnexpectedOTServerAlert(this, f);

    /* The OT server not in the list is the one to blame */
    alert->setSrvAttacker();
    return alert;
  }

  std::string getName() const { return (std::string("unexpected_ot")); }
};

#endif /* _UNEXPECTED_OT_SERVER_H_ */
