/*
 *
 * (C) 2013-24 - ntop.org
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

void RemoteToLocalInsecureFlow::checkRemoteToLocalInsecure(Flow* f) {
  /* Trigger only when the local server replies: a remote client contacting a
   * local host that does not reply does not make the local host insecure. As
   * the reply may arrive after the protocol detection (e.g. UDP), this is also
   * evaluated periodically and at flow end. */
  bool server_replied = f->isTCP() ? (f->getMajorConnState() >= ESTABLISHED)
                                   : (f->get_packets_srv2cli() > 0);

  if (f->getAlertsBitmap().isSetBit(
          RemoteToLocalInsecureFlowAlert::getClassType().id))
    return; /* Already triggered */

  if (f->isRemoteToLocal() && f->isDPIDetectedFlow() && server_replied) {
    risk_percentage cli_score_pctg = CLIENT_FAIR_RISK_PERCENTAGE;
    /* Remote to local */
    bool unsafe;

    switch (f->get_protocol_breed()) {
      case NDPI_PROTOCOL_UNSAFE:
        unsafe = true;
        cli_score_pctg = CLIENT_HIGH_RISK_PERCENTAGE;
        break;

      case NDPI_PROTOCOL_POTENTIALLY_DANGEROUS:
        unsafe = true;
        cli_score_pctg = CLIENT_LOW_RISK_PERCENTAGE;
        break;

      case NDPI_PROTOCOL_DANGEROUS:
        unsafe = true;
        cli_score_pctg = CLIENT_LOW_RISK_PERCENTAGE;
        break;

      default:
        unsafe = false;
        break;
    }

    if (!unsafe) {
      switch (f->get_protocol_category()) {
        case NDPI_PROTOCOL_CATEGORY_MALWARE:
        case NDPI_PROTOCOL_CATEGORY_BANNED_SITE:
          cli_score_pctg = CLIENT_LOW_RISK_PERCENTAGE;
          unsafe = true;
          break;

        default:
          break;
      }
    }

    if (unsafe) {
      FlowAlertType alert_type = RemoteToLocalInsecureFlowAlert::getClassType();
      u_int8_t c_score, s_score;

      computeCliSrvScore(ntop->getFlowAlertScore(alert_type.id), cli_score_pctg,
                         &c_score, &s_score);

      FlowAlert* alert = buildAlert(f);
      alert->setCliSrvScores(c_score, s_score);
      f->triggerAlert(alert);
    }
  }
}

/* ***************************************************** */

void RemoteToLocalInsecureFlow::protocolDetected(Flow* f) {
  checkRemoteToLocalInsecure(f);
}

/* ***************************************************** */

void RemoteToLocalInsecureFlow::periodicUpdate(Flow* f) {
  checkRemoteToLocalInsecure(f);
}

/* ***************************************************** */

void RemoteToLocalInsecureFlow::flowEnd(Flow* f) {
  checkRemoteToLocalInsecure(f);
}

/* ***************************************************** */

FlowAlert* RemoteToLocalInsecureFlow::buildAlert(Flow* f) {
  RemoteToLocalInsecureFlowAlert* alert =
      new (std::nothrow) RemoteToLocalInsecureFlowAlert(this, f);

  if (alert) {
    /* The remote client is considered the attacker. The victim is the local
     * server */
    alert->setCliAttacker(), alert->setSrvVictim();
  }

  return alert;
}

/* ***************************************************** */
