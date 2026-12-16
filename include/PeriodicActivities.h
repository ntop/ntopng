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

#ifndef _PERIODIC_ACTIVITIES_H_
#define _PERIODIC_ACTIVITIES_H_

#include "ntop_includes.h"

class PeriodicActivities {
 private:
  ThreadedActivity* sec_min_activities[CONST_MAX_NUM_THREADED_ACTIVITIES];
  ThreadedActivity* hour_day_activities[CONST_MAX_NUM_THREADED_ACTIVITIES];
  ThreadedActivity* oneshot_activities[CONST_MAX_NUM_THREADED_ACTIVITIES];
  u_int16_t num_sec_min_activities, num_hour_day_activities, num_oneshot_activities;
  ThreadPool* th_pool;
  pthread_t pthreadLoop;
  bool thread_running; /* pthreadLoop started: set and read by the creator only */
  std::atomic<u_int16_t> num_running_sec_min_activities,
      num_running_hour_day_activities;

  u_int8_t getNumThreadsPerPool(const char* path,
                                std::vector<char*>* iface_scripts_list,
                                std::vector<char*>* system_scripts_list);

 public:
  PeriodicActivities();
  ~PeriodicActivities();

  void startPeriodicActivitiesLoop();
  void lua(NetworkInterface* iface, lua_State* vm);
  void run();

  /* Waits for run() to return (on shutdown): the activities can be deleted */
  inline void joinLoop() {
    if (thread_running) pthread_join(pthreadLoop, NULL), thread_running = false;
  }

  inline void incRunningTasks(bool hourly_daily_activity) {
    if (hourly_daily_activity)
      num_running_hour_day_activities++;
    else
      num_running_sec_min_activities++;
  }

  inline void decRunningTasks(bool hourly_daily_activity) {
    if (hourly_daily_activity)
      num_running_hour_day_activities--;
    else
      num_running_sec_min_activities--;
  }
};

#endif /* _PERIODIC_ACTIVITIES_H_ */
