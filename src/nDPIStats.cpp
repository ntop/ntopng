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
#include <string>

/* *************************************** */

nDPIStats::nDPIStats(bool _enable_throughput_stats,
                     bool _enable_behavior_stats) {
  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[new] %s", __FILE__);

#ifdef NTOPNG_PRO
  nextMinPeriodicUpdate = 0;
#endif
  enable_throughput_stats = _enable_throughput_stats;
  enable_behavior_stats = _enable_behavior_stats;
}

/* *************************************** */

nDPIStats::nDPIStats(nDPIStats& stats) {
  std::unordered_map<u_int16_t, ProtoCounter*>::iterator it;

  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[new] %s", __FILE__);

#ifdef NTOPNG_PRO
  nextMinPeriodicUpdate = 0;
#endif
  enable_throughput_stats = false;
  enable_behavior_stats = false;

  stats.lock().rdlock(__FILE__, __LINE__);

  for (it = stats.counters.begin(); it != stats.counters.end(); ++it) {
    ProtoCounter* c = it->second;

    if (c != NULL) {
      if (counters.find(it->first) == counters.end()) {
        ProtoCounter* pc =
            new (std::nothrow) ProtoCounter(it->first,
#ifdef NTOPNG_PRO
                                            stats.getEnableThptStats(),
#else
                                            false,
#endif
                                            stats.getEnableBehaviorStats());

        if (pc != NULL) {
          pc->set(c);
          counters[it->first] = pc;
        }
      } else {
        (it->second)->set(c);
      }
    }
  }

  std::unordered_map<u_int16_t, CategoryCounter>::iterator c_it;
  for (c_it = stats.cat_counters.begin(); c_it != stats.cat_counters.end();
       ++c_it) {
    u_int16_t cat_id = c_it->first;
    cat_counters[cat_id] = c_it->second;
  }

  stats.lock().unlock(__FILE__, __LINE__);
}

/* *************************************** */

nDPIStats::~nDPIStats() {
  std::unordered_map<u_int16_t, ProtoCounter*>::iterator it;

  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[delete] %s", __FILE__);

  for (it = counters.begin(); it != counters.end(); ++it) {
    ProtoCounter* c = it->second;

    delete c;
  }
}

/* *************************************** */

void nDPIStats::sum(nDPIStats* stats) {
  std::unordered_map<u_int16_t, ProtoCounter*>::iterator p_it;

  lock().rdlock(__FILE__, __LINE__);

  for (p_it = counters.begin(); p_it != counters.end(); ++p_it) {
    u_int16_t proto_id = p_it->first;
    ProtoCounter* c = p_it->second;
    std::unordered_map<u_int16_t, ProtoCounter*>::iterator p_it1 =
        stats->counters.find(proto_id);

    if (p_it1 != stats->counters.end())
      p_it1->second->sum(c);
    else {
      ProtoCounter* pc = new (std::nothrow) ProtoCounter(
          proto_id, enable_throughput_stats, enable_behavior_stats);

      if (pc != NULL) {
        pc->sum(c);
        stats->counters[proto_id] = pc;
      }
    }
  }

  std::unordered_map<u_int16_t, CategoryCounter>::iterator c_it;
  for (c_it = cat_counters.begin(); c_it != cat_counters.end(); ++c_it) {
    u_int16_t cat_id = c_it->first;

    if (stats->cat_counters.find(cat_id) == stats->cat_counters.end())
      stats->cat_counters[cat_id] = c_it->second;
    else
      stats->cat_counters[cat_id].sum(c_it->second);
  }

  lock().unlock(__FILE__, __LINE__);
}

/* *************************************** */

void nDPIStats::lua(NetworkInterface* iface, lua_State* vm,
                    bool with_categories, bool tsLua, bool diff) {
  std::unordered_map<u_int16_t, ProtoCounter*>::iterator it;

  lua_newtable(vm);

  lock().rdlock(__FILE__, __LINE__);

  for (it = counters.begin(); it != counters.end(); ++it)
    it->second->lua(vm, iface, tsLua, diff);

  lock().unlock(__FILE__, __LINE__);

  lua_pushstring(vm, "ndpi");
  lua_insert(vm, -2);
  lua_settable(vm, -3);

  /* *********************************************** */

  if (with_categories) {
    std::unordered_map<u_int16_t, CategoryCounter>::iterator it;

    lua_newtable(vm);

    lock().rdlock(__FILE__, __LINE__);

    for (it = cat_counters.begin(); it != cat_counters.end(); ++it)
      it->second.lua(iface, vm, it->first, tsLua);

    lock().unlock(__FILE__, __LINE__);

    lua_pushstring(vm, "ndpi_categories");
    lua_insert(vm, -2);
    lua_settable(vm, -3);
  }
}

/* *************************************** */

void nDPIStats::updateStats(const struct timeval* tv) {
  std::unordered_map<u_int16_t, ProtoCounter*>::iterator it;

  lock().rdlock(__FILE__, __LINE__);

  for (it = counters.begin(); it != counters.end(); ++it)
    it->second->updateStats(tv, nextMinPeriodicUpdate);

  lock().unlock(__FILE__, __LINE__);

  nextMinPeriodicUpdate = tv->tv_sec + NDPI_TRAFFIC_BEHAVIOR_REFRESH;
}

/* *************************************** */

void nDPIStats::incStats(u_int32_t when, u_int16_t proto_id,
                         u_int64_t sent_packets, u_int64_t sent_bytes,
                         u_int64_t rcvd_packets, u_int64_t rcvd_bytes) {
  std::unordered_map<u_int16_t, ProtoCounter*>::iterator cbr =
      counters.find(proto_id);
  ProtoCounter* pc;

  if (cbr != counters.end()) {
    pc = cbr->second;
  } else {
    pc = new (std::nothrow)
        ProtoCounter(proto_id, enable_throughput_stats, enable_behavior_stats);

    if (!pc) return;

    lock().wrlock(__FILE__, __LINE__);
    counters[proto_id] = pc;
    lock().unlock(__FILE__, __LINE__);
  }

  pc->incStats(when, sent_packets, sent_bytes, rcvd_packets, rcvd_bytes);
}

/* *************************************** */

void nDPIStats::incCategoryStats(u_int32_t when,
                                 ndpi_protocol_category_t category_id,
                                 u_int64_t sent_bytes, u_int64_t rcvd_bytes) {
  std::unordered_map<u_int16_t, CategoryCounter>::iterator it =
      cat_counters.find(category_id);
  ;

  if (it == cat_counters.end()) {
    CategoryCounter c;

    c.incStats(when, sent_bytes, rcvd_bytes);

    lock().wrlock(__FILE__, __LINE__);
    cat_counters[category_id] = c;
    lock().unlock(__FILE__, __LINE__);
  } else {
    it->second.incStats(when, sent_bytes, rcvd_bytes);
  }
}

/* *************************************** */

void nDPIStats::incFlowsStats(u_int16_t proto_id) {
  std::unordered_map<u_int16_t, ProtoCounter*>::iterator pc =
      counters.find(proto_id);

  if (pc != counters.end()) pc->second->inc_total_flows();
}

/* *************************************** */

bool nDPIStats::deserialize(json_object* o, NetworkInterface* iface) {
  if (!o || !json_object_is_type(o, json_type_object)) return false;

  resetStats();

  json_object* obj;
  // CategoryCounter
  if (json_object_object_get_ex(o, "categories", &obj) &&
      json_object_is_type(obj, json_type_object)) {
    json_object_object_foreach(obj, cat_key, cat_val) {
      if (!cat_key || !cat_val) continue;

      u_int16_t cat_id = iface->get_ndpi_category_id(cat_key);
      CategoryCounter cat;

      if (cat.deserialize(cat_val)) {
        lock().wrlock(__FILE__, __LINE__);
        cat_counters[cat_id] = cat;
        lock().unlock(__FILE__, __LINE__);
      }
    }
  }
  // ProtoCounter
  json_object_object_foreach(o, key, val) {
    if (!key || !val || strcmp(key, "categories") == 0) continue;
    u_int16_t proto_id = iface->get_ndpi_proto_id(key);
    if (proto_id == NDPI_PROTOCOL_UNKNOWN && strcmp(key, "Unknown") != 0) {
      continue;
    }

    ProtoCounter* pc = new (std::nothrow) ProtoCounter(proto_id,
#ifdef NTOPNG_PRO
                                                       enable_throughput_stats,
#else
                                                       false,
#endif
                                                       enable_behavior_stats);

    if (!pc) continue;

    if (pc->deserialize(val)) {
      lock().wrlock(__FILE__, __LINE__);
      counters[proto_id] = pc;
      lock().unlock(__FILE__, __LINE__);
    } else
      delete pc;
  }

  return true;
}

/* *************************************** */

json_object* nDPIStats::getJSONObject(NetworkInterface* iface) {
  json_object* my_object;
  json_object* inner;
  std::unordered_map<u_int16_t, ProtoCounter*>::iterator it;
  std::unordered_map<u_int16_t, CategoryCounter>::iterator it1;

  my_object = json_object_new_object();

  lock().rdlock(__FILE__, __LINE__);

  for (it = counters.begin(); it != counters.end(); ++it)
    it->second->addProtoJson(my_object, iface);

  /* ********************* */

  inner = json_object_new_object();

  for (it1 = cat_counters.begin(); it1 != cat_counters.end(); ++it1)
    it1->second.addProtoJson(inner, iface,
                             (ndpi_protocol_category_t)it1->first);

  lock().unlock(__FILE__, __LINE__);

  json_object_object_add(my_object, "categories", inner);

  return (my_object);
}

/* *************************************** */

void nDPIStats::resetStats() {
  std::unordered_map<u_int16_t, ProtoCounter*>::iterator it;
  std::unordered_map<u_int16_t, CategoryCounter>::iterator it1;

  /* NOTE: do not deallocate counters since they can be in use by other threads
   */

  lock().rdlock(__FILE__, __LINE__);

  for (it = counters.begin(); it != counters.end(); ++it)
    it->second->resetStats();

  for (it1 = cat_counters.begin(); it1 != cat_counters.end(); ++it1)
    it1->second.resetStats();

  lock().unlock(__FILE__, __LINE__);
}
