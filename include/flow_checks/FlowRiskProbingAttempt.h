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

#ifndef _FLOW_RISK_PROBING_ATTEMPT_H_
#define _FLOW_RISK_PROBING_ATTEMPT_H_

#include "ntop_includes.h"

class FlowRiskProbingAttempt : public FlowRiskGeneric {
 private:
  bool local_hosts_only;

 public:
  FlowRiskProbingAttempt() : FlowRiskGeneric(NDPI_PROBING_ATTEMPT) {
    local_hosts_only = false;
  };
  ~FlowRiskProbingAttempt() {};

  bool loadConfiguration(json_object* config) {
    json_object* local_hosts_only_json;

    FlowCheck::loadConfiguration(config); /* Parse parameters in common */

    local_hosts_only =
        json_object_object_get_ex(config, "local_hosts_only",
                                  &local_hosts_only_json) &&
        json_object_get_boolean(local_hosts_only_json);

    return (true);
  }

  void protocolDetected(Flow* f) {
    /* Ignore remote probers (clients) when configured for local hosts only */
    if (local_hosts_only && !f->get_cli_ip_addr()->isLocalHost()) return;

    FlowRiskGeneric::protocolDetected(f);
  }
};

#endif
