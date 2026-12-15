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

/* *************************************** */

MostVisitedList::MostVisitedList(u_int32_t _max_num_items) {
  struct tm t_now;

  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[new] %s", __FILE__);
  top_data = new (std::nothrow) FrequentStringItems(_max_num_items);
  hour_data = day_data = NULL;
  old_data = shadow_old_data = NULL;
  max_num_items = _max_num_items;

  getCurrentTime(&t_now);
  bucket_mday = t_now.tm_mday, bucket_hour = t_now.tm_hour;
  partial_hour = partial_day = true;
}

/* *************************************** */

MostVisitedList::~MostVisitedList() {
  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[delete] %s", __FILE__);
  if (top_data) delete (top_data);
  if (hour_data) delete (hour_data);
  if (day_data) delete (day_data);
  if (old_data) free(old_data);
  if (shadow_old_data) free(shadow_old_data);
}

/* *************************************** */

void MostVisitedList::getCurrentTime(struct tm* t_now) {
  time_t now = time(NULL);

  memset(t_now, 0, sizeof(*t_now));
  localtime_r(&now, t_now);
}

/* *************************************** */

/* Called every HOST_SITES_REFRESH: one redis write per hour, only when the
   hour (or the day) changes. entity_key is the host tskey, empty for the
   interface. */
void MostVisitedList::periodicUpdate(u_int32_t iface_id,
                                     const char* entity_key) {
  struct tm t_now;

  // Using a shadow due to a possible segv while freeing
  // old_data and getting stats from lua
  if (shadow_old_data) free(shadow_old_data);
  shadow_old_data = old_data;
  old_data = top_data ? top_data->json() : NULL;

  getCurrentTime(&t_now);

  if (t_now.tm_hour != bucket_hour || t_now.tm_mday != bucket_mday) {
    saveHour(iface_id, entity_key);
    partial_hour = false;

    if (t_now.tm_mday != bucket_mday) {
      saveDay(iface_id, entity_key);
      partial_day = false;
    }

    bucket_mday = t_now.tm_mday, bucket_hour = t_now.tm_hour;
  }
}

/* *************************************** */

/* Save the hour and day collected so far (the host or the interface goes
   away): who collects them next merges with these keys */
void MostVisitedList::flush(u_int32_t iface_id, const char* entity_key) {
  partial_hour = partial_day = true;
  saveHour(iface_id, entity_key);
  saveDay(iface_id, entity_key);
}

/* *************************************** */

/* Keys like ntopng.topVisitedSites.hour_1.1.1.1@2_1_17_11 (host) or
   ntopng.topVisitedSites.hour_1_17_11 (interface) */
void MostVisitedList::saveHour(u_int32_t iface_id, const char* entity_key) {
  char redis_key[128];

  if (!hour_data || !hour_data->getSize()) return;

  snprintf(redis_key, sizeof(redis_key), "%s_%s%s%u_%d_%d",
           TOP_SITES_HOUR_KEY, entity_key, entity_key[0] ? "_" : "", iface_id,
           bucket_mday, bucket_hour);
  saveTopData(redis_key, hour_data, partial_hour);
}

/* *************************************** */

void MostVisitedList::saveDay(u_int32_t iface_id, const char* entity_key) {
  char redis_key[128];

  if (!day_data || !day_data->getSize()) return;

  snprintf(redis_key, sizeof(redis_key), "%s_%s%s%u_%d", TOP_SITES_DAY_KEY,
           entity_key, entity_key[0] ? "_" : "", iface_id, bucket_mday);
  saveTopData(redis_key, day_data, partial_day);
}

/* *************************************** */

void MostVisitedList::saveTopData(const char* redis_key,
                                  FrequentStringItems* items, bool merge) {
  char* json;

  if (!ntop->getRedis()) return;

  if (merge) loadTopData(redis_key, items);

  /* Keep twice the top, as the heuristic does in memory */
  json = items->json(2 * max_num_items);
  items->clear(); /* Before the redis write: sites seen meanwhile are kept */

  if (json) {
    ntop->getRedis()->set(redis_key, json, TOP_SITES_KEY_TTL);
    free(json);
  }
}

/* *************************************** */

void MostVisitedList::lua(lua_State* vm, char* name, char* old_name) {
  FrequentStringItems* cur_top_data = top_data;
  char* cur_old_data = old_data;

  if (cur_top_data) {
    char* cur_top_data_json = cur_top_data->json();

    if (cur_top_data_json) {
      lua_push_str_table_entry(vm, name, cur_top_data_json);
      free(cur_top_data_json);
    }
  }

  if (cur_old_data) lua_push_str_table_entry(vm, old_name, cur_old_data);
}

/* *************************************** */

void MostVisitedList::loadTopData(const char* redis_key,
                                  FrequentStringItems* items) {
  char* json;
  u_int json_len;
  json_object* j;
  enum json_tokener_error jerr;

  if ((json_len = ntop->getRedis()->len(redis_key)) == 0)
    return; /* Nothing saved */

  json_len += 8; /* Little overhead */

  if ((json = (char*)malloc(json_len)) == NULL) {
    ntop->getTrace()->traceEvent(TRACE_WARNING, "Not enough memory");
    return;
  }

  if ((ntop->getRedis()->get((char*)redis_key, json, json_len) == -1) ||
      (json[0] == '\0')) {
    free(json);
    return; /* Nothing found */
  }

  j = json_tokener_parse_verbose(json, &jerr);

  if (j != NULL) {
#ifdef DEBUG
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "%s [%u]", json, json_len);
#endif

    if (json_object_get_type(j) == json_type_object) {
      struct lh_entry* entry = json_object_get_object(j)->head;

      for (; entry != NULL; entry = entry->next) {
        char* key = (char*)entry->k;
        struct json_object* val = (struct json_object*)entry->v;
        enum json_type type = json_object_get_type(val);

        if (type == json_type_int) {
          u_int32_t value = json_object_get_int64(val);

#ifdef DEBUG
          ntop->getTrace()->traceEvent(TRACE_NORMAL, "%s = %u", key, value);
#endif

          items->add(key, value);
        }
      }
    } else
      ntop->getTrace()->traceEvent(
          TRACE_WARNING, "Invalid JSON content for key %s", redis_key);

    json_object_put(j); /* Free memory */
  } else
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "Deserialization Error: %s",
                                 json);

  free(json);
}
