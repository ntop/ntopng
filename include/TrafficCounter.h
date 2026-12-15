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

#ifndef _TRAFFIC_COUNTER_H_
#define _TRAFFIC_COUNTER_H_

#include "ntop_includes.h"

class TrafficCounter {
 private:
  SingleWriterCounter<u_int64_t> sent, rcvd;

 public:
  TrafficCounter() { resetStats(); }

  inline void resetStats() { sent = 0, rcvd = 0; }
  inline u_int64_t getTotal() { return (sent + rcvd); }
  inline u_int64_t getSent() { return (sent); }
  inline u_int64_t getRcvd() { return (rcvd); }
  /* Generic traffic counter, used for both bytes and packets */
  inline void set(const TrafficCounter& c) {
    sent = c.sent;
    rcvd = c.rcvd;
  }
  inline void sum(const TrafficCounter& c) {
    sent += c.sent;
    rcvd += c.rcvd;
  }
  inline void setSent(u_int64_t v) { sent = v; }
  inline void setRcvd(u_int64_t v) { rcvd = v; }
  inline void incStats(u_int64_t s, u_int64_t r) { rcvd += r, sent += s; }
};

#endif /* _TRAFFIC_COUNTER_H_ */
