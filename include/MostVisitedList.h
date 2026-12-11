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

#ifndef _MOST_VISITED_LIST_H_
#define _MOST_VISITED_LIST_H_

/* A list used to identify the "Tops", for example Top Sites
   (most visited sites, used by the host and interface) */
class MostVisitedList {
 private:
  u_int32_t max_num_items;

  /* top_data is cumulative, hour_data and day_data hold the current local hour
     and day (bucket_mday/bucket_hour): they are saved to redis once, when the
     hour or the day changes, so no per-host work is done on redis meanwhile */
  FrequentStringItems *top_data, *hour_data, *day_data;
  char *old_data, *shadow_old_data;
  int bucket_mday, bucket_hour;
  /* The bucket started after the data was already being collected (e.g. host
     purged and seen again, restart): merge with what is saved in redis */
  bool partial_hour, partial_day;

  void getCurrentTime(struct tm* t_now);
  void loadTopData(const char* redis_key, FrequentStringItems* items);
  void saveTopData(const char* redis_key, FrequentStringItems* items,
                   bool merge);
  void saveHour(u_int32_t iface_id, const char* entity_key);
  void saveDay(u_int32_t iface_id, const char* entity_key);

 public:
  MostVisitedList(u_int32_t _max_num_items);
  ~MostVisitedList();

  void periodicUpdate(u_int32_t iface_id, const char* entity_key);
  void flush(u_int32_t iface_id, const char* entity_key);
  void lua(lua_State* vm, char* name, char* old_name);
  void clear() {
    if (top_data) top_data->clear();
    if (hour_data) hour_data->clear();
    if (day_data) day_data->clear();
  }
  inline void incrVisitedData(char* data, u_int32_t num) {
    if (top_data) top_data->add(data, num);

    /* Allocated on the first visited site: most hosts never visit any */
    if (!hour_data)
      hour_data = new (std::nothrow) FrequentStringItems(max_num_items);
    if (!day_data)
      day_data = new (std::nothrow) FrequentStringItems(max_num_items);

    if (hour_data) hour_data->add(data, num);
    if (day_data) day_data->add(data, num);
  };
};

#endif /* _MOST_VISITED_LIST_H_ */
