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

#ifndef _THREADED_ACTIVITY_STATS_H_
#define _THREADED_ACTIVITY_STATS_H_

#include "ntop_includes.h"

class ThreadedActivity;

/* The fields below are RelaxedValue: written by the thread running the
 * activity (or scheduling it), read by ThreadedActivity::lua() for the GUI */
typedef struct {
  RelaxedValue<ticks> tot_ticks, max_ticks;
  RelaxedValue<u_long> tot_calls;             /* Total number of calls */
} threaded_activity_timeseries_delta_stats_t; /* Stats periodically reset to
                                                 keep a most-recent view */

typedef struct {
  /* Overall totals */
  RelaxedValue<u_long> tot_calls; /* Total number of calls */
  RelaxedValue<u_long> tot_drops; /* Total number of times timeseries haven't
                                     been called because writes are detected
                                     to be slow */
  /* Stats for the last run */
  RelaxedValue<float> last_max_call_duration_ms; /* Maximum time taken to
                                                    perform a call during the
                                                    last run */
  RelaxedValue<float> last_avg_call_duration_ms; /* Average time taken to
                                                    perform a call during the
                                                    last run */
  RelaxedValue<bool> last_slow; /* True if slow timeseries updates have been
                                   detected during the last run */
  threaded_activity_timeseries_delta_stats_t last; /* Keep stats for the last run */
} threaded_activity_timeseries_stats_t;

typedef struct {
  struct {
    threaded_activity_timeseries_stats_t write;
  } timeseries;

  struct {
    RelaxedValue<bool> has_drops;
  } alerts;

  struct {
    RelaxedValue<u_int32_t> num_polled_hosts_counters_only,
        num_polled_hosts_all_mibs;
  } snmp;
} threaded_activity_stats_t;

class ThreadedActivityStats {
 private:
  threaded_activity_stats_t ta_stats;
  RelaxedValue<time_t> last_start_time, in_progress_since, last_queued_time;
  const ThreadedActivity* threaded_activity;
  RelaxedValue<u_long> num_not_executed, num_is_slow;
  RelaxedValue<u_long> max_duration_ms, last_duration_ms;
  RelaxedValue<int> progress;
  RelaxedValue<time_t> scheduled_time, deadline;
  static ticks tickspersec;
  RelaxedValue<bool> not_executed, is_slow;
  RelaxedValue<ThreadedActivityState> state;

  void updateTimeseriesStats(bool write, ticks cur_ticks);

 public:
  ThreadedActivityStats(const ThreadedActivity* ta);
  ~ThreadedActivityStats();

  inline time_t getLastQueueTime() const { return (last_queued_time); }
  inline time_t getInProgressSince() const { return (in_progress_since); }
  inline time_t getLastStartTime() const { return (last_start_time); }
  inline time_t getDeadline() const { return (deadline); }

  inline bool hasAlertsDrops() const { return ta_stats.alerts.has_drops; }

  /* Timeseries stats and drops for writes */
  void updateTimeseriesWriteStats(ticks cur_ticks);
  void updateTimeseriesWritten(u_int32_t num_ts);
  void incTimeseriesWriteDrops(u_long num_drops);
  void incSNMPHostPolls(bool non_qos_poll);
  void sumTimeseriesStats(ThreadedActivityStats* oth_tas);

  void updateStatsQueuedTime(time_t queued_time);
  void updateStatsBegin(struct timeval* begin);
  void updateStatsEnd(u_long duration_ms);

  void setNotExecutedActivity(bool _not_executed);
  void setSlowPeriodicActivity(bool _slow);
  inline void setScheduledTime(time_t t) { scheduled_time = t; }
  inline void setDeadline(time_t t) { deadline = t; }
  inline void setCurrentProgress(int _progress) {
    progress = min(max(_progress, 0), 100);
  }
  inline void setAlertsDrops() { ta_stats.alerts.has_drops = true; }

  void luaTimeseriesStats(lua_State* vm);
  void lua(lua_State* vm, bool includeTimeseriesStats = true);

  inline ThreadedActivityState getState() { return (state); }
  void setState(ThreadedActivityState s);
};

#endif /* _THREADED_ACTIVITY_STATS_H_ */
