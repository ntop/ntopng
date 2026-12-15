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

/* **************************************** */

RoundTripStats::RoundTripStats() {
  // if(trace_new_delete) ntop->getTrace()->traceEvent(TRACE_NORMAL, "[new] %s",
  // __FILE__);

  stats_it = ROUND_TRIP_LENGTH - 1; /* Last Item */
}

/* **************************************** */

RoundTripStats::~RoundTripStats() {}

/* **************************************** */

// Add a point to the rt stats
void RoundTripStats::addPoint(u_int32_t data) {
  u_int8_t it =
      (stats_it + 1) % ROUND_TRIP_LENGTH;  // Max num entry is ROUND_TRIP_LENGTH

  stats[it] = data;
  __atomic_store_n(&stats_it, it, __ATOMIC_RELEASE);
}

/* **************************************** */

void RoundTripStats::luaRTStats(lua_State* vm, const char* stats_name) {
  u_int8_t stats_it_shadow = __atomic_load_n(&stats_it, __ATOMIC_ACQUIRE);

  lua_newtable(vm);

  for (int i = ROUND_TRIP_LENGTH; i > 0; i--) {
    int j = (stats_it_shadow + i) % ROUND_TRIP_LENGTH;
    lua_pushinteger(vm, stats[j]);
    lua_rawseti(vm, -2, i);
  }

  lua_pushstring(vm, stats_name);
  lua_insert(vm, -2);
  lua_settable(vm, -3);
}

/* **************************************** */

// Add the points of this ring to _stats, the newest to the newest: each ring has its own last
// item (stats_it), summing them slot by slot mixed points of different times
void RoundTripStats::sum(RoundTripStats* _stats) {
  SingleWriterCounter<u_int32_t>* _viewed_stats = _stats->getStats();
  /* Shadow copies: addPoint() may run meanwhile in another thread (as in luaRTStats) */
  u_int8_t src_it = __atomic_load_n(&stats_it, __ATOMIC_ACQUIRE),
           dst_it = _stats->stats_it;

  for (int k = 0; k < ROUND_TRIP_LENGTH; k++)
    _viewed_stats[(dst_it + ROUND_TRIP_LENGTH - k) % ROUND_TRIP_LENGTH] +=
        stats[(src_it + ROUND_TRIP_LENGTH - k) % ROUND_TRIP_LENGTH];
}

/* **************************************** */
