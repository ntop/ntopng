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

#ifndef _COUNTRIES_H_
#define _COUNTRIES_H_

#include "ntop_includes.h"

class Score;

class Country : public GenericHashEntry,
                public GenericTrafficElement,
                public Score {
 private:
  /* Note: country name can be more then 2 chars, see
   * https://www.iso.org/iso-3166-country-codes.html
   */
  char* country_name;
  NetworkStats dirstats;


 public:
  Country(NetworkInterface* _iface, const char* country);
  ~Country();

  void set_hash_entry_state_idle();

  inline u_int32_t getNumHosts() { return getUses(); }
  inline u_int32_t key() { return Utils::stringHash(country_name); }
  inline char* get_country_name() { return country_name; }

  bool equal(const char* country);
  inline bool equal(Country* country) {
    return equal(country->get_country_name());
  }

  /* Sent by the hosts of the country to the other countries */
  inline void incEgress(time_t t, u_int64_t num_pkts, u_int64_t num_bytes,
                        bool broadcast) {
    last_seen = t, sent.incStats(t, num_pkts, num_bytes);
    dirstats.incEgress(t, num_pkts, num_bytes, broadcast);
  }

  /* Received by the hosts of the country from the other countries */
  inline void incIngress(time_t t, u_int64_t num_pkts, u_int64_t num_bytes,
                         bool broadcast) {
    last_seen = t, rcvd.incStats(t, num_pkts, num_bytes);
    dirstats.incIngress(t, num_pkts, num_bytes, broadcast);
  }

  /* Between two hosts of the country (once per flow): sent/rcvd from the
   * client side, so that every byte is counted once in the totals */
  inline void incInner(time_t t, u_int64_t sent_pkts, u_int64_t sent_bytes,
                       u_int64_t rcvd_pkts, u_int64_t rcvd_bytes,
                       bool broadcast) {
    last_seen = t;
    sent.incStats(t, sent_pkts, sent_bytes);
    rcvd.incStats(t, rcvd_pkts, rcvd_bytes);
    dirstats.incInner(t, sent_pkts + rcvd_pkts, sent_bytes + rcvd_bytes,
                      broadcast);
  }

  void lua(lua_State* vm, DetailsLevel details_level, bool asListElement);

  inline char* getSerializationKey(char* buf, u_int bufsize) {
    snprintf(buf, bufsize, COUNTRY_SERIALIZED_KEY, (u_int)iface->get_id(),
             country_name);
    return (buf);
  }
};

#endif /* _COUNTRIES_H_ */
