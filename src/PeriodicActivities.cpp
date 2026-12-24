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

typedef struct _activity_descr {
  const char* path;
  u_int32_t periodicity;
  u_int32_t max_duration_secs;
  bool align_to_localtime;
  bool exclude_viewed_interfaces;
  bool exclude_pcap_dump_interfaces;
} activity_descr;

/* Each periodic folder has also a <folder>-delayed one (periodicity of at
 * least a minute), started a few seconds later, and a <folder>-priority one,
 * whose scripts do not wait for the others: each job gets a thread of its
 * own, but only up to CONST_MAX_NUM_PRIORITY_ACTIVITY_THREADS, then it waits
 * in queue like the others */
static activity_descr ad[] = {
    // Script                  Periodicity (s) Max (s) Align  !View  !PCAP
    {SECOND_SCRIPT_DIR, 1, 65, false, false, true},
    {FIVE_SECOND_SCRIPT_DIR, 5, 65, false, false, true},
    {MINUTE_SCRIPT_DIR, 60, 60, false, false, true},
    {FIVE_MINUTES_SCRIPT_DIR, 300, 300, false, false, true},
    {HOURLY_SCRIPT_DIR, 3600, 600, false, false, true},
    {DAILY_SCRIPT_DIR, 86400, 3600, true, false, true},
    {MONTHLY_SCRIPT_DIR, 2592000, 3600, true, false, true},
    {ONESHOT_SCRIPT_DIR, 0, 0, true, false, true}, /* One shot scripts */

    {NULL, 0, 0, false, false, false}};

/* ******************************************* */

PeriodicActivities::PeriodicActivities() {
  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[new] %s", __FILE__);

  num_periodic_activities = 0, num_oneshot_activities = 0;

  th_pool = new ThreadPool();
  priority_pool = new ThreadPool(CONST_MAX_NUM_PRIORITY_ACTIVITY_THREADS,
                                 true /* One thread per job */);
  thread_running = false;
}

/* ******************************************* */

PeriodicActivities::~PeriodicActivities() {
  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[delete] %s", __FILE__);

  delete th_pool;
  delete priority_pool;

  /* Now it's safe to delete the activities as no other thread is executing
   * their code. */
  for (u_int16_t i = 0; i < num_periodic_activities; i++)
    delete periodic_activities[i]; /* This line calls
                                      ThreadedActivity::~ThreadedActivity() */

  for (u_int16_t i = 0; i < num_oneshot_activities; i++)
    delete oneshot_activities[i]; /* This line calls
				     ThreadedActivity::~ThreadedActivity() */  
}

/* ******************************************* */

void PeriodicActivities::lua(NetworkInterface* iface, lua_State* vm) {
  for (u_int16_t i = 0; i < num_periodic_activities; i++)
    periodic_activities[i]->lua(iface, vm);

  for (u_int16_t i = 0; i < num_oneshot_activities; i++)
    oneshot_activities[i]->lua(iface, vm);
}

/* **************************************************** */

static ThreadedActivity* newActivity(const activity_descr* d, const char* path,
                                     bool delayed, ThreadPool* pool) {
  return (new (std::nothrow) ThreadedActivity(
      path, delayed, d->periodicity, d->max_duration_secs,
      d->align_to_localtime, d->exclude_viewed_interfaces,
      d->exclude_pcap_dump_interfaces, pool));
}

/* **************************************************** */

static void* startActivity(void* ptr) {
  ntop->registerThread("periodic", pthread_self());

  ((PeriodicActivities*)ptr)->run();

  return (NULL);
}

/* ******************************************* */

/* This is the main infinite loop */
void PeriodicActivities::run() {
  /* One shot activities aer started once */
  for (u_int16_t i = 0; i < num_oneshot_activities; i++)
    oneshot_activities[i]->schedule((u_int32_t)time(NULL));
    
  while (!(ntop->getGlobals()->isShutdownRequested() ||
           ntop->getGlobals()->isShutdown())) {
    u_int32_t now = (u_int32_t)time(NULL);

    for (u_int16_t i = 0; i < num_periodic_activities; i++)
      periodic_activities[i]->schedule(now);

    sleep(1);
  }

  ntop->getTrace()->traceEvent(TRACE_NORMAL,
                               "Terminated periodic activites...");
}

/* ******************************************* */

void PeriodicActivities::startPeriodicActivitiesLoop() {
  struct stat buf;
  ThreadedActivity* startup_activity;

  ntop->getTrace()->traceEvent(TRACE_NORMAL,
                               "Started periodic activities loop...");

  if (stat(ntop->get_callbacks_dir(), &buf) != 0) {
    ntop->getTrace()->traceEvent(TRACE_ERROR, "Unable to read directory %s",
                                 ntop->get_callbacks_dir());
    ntop->getTrace()->traceEvent(TRACE_ERROR, "Possible cause:\n");
    ntop->getTrace()->traceEvent(TRACE_ERROR,
                                 "The current user cannot access %s.",
                                 ntop->get_callbacks_dir());
    ntop->getTrace()->traceEvent(
        TRACE_ERROR,
        "Please fix the directory right or add --dont-change-user to");
    ntop->getTrace()->traceEvent(TRACE_ERROR, "the ntopng command line.");
    exit(0);
  }

  if ((startup_activity =
           new (std::nothrow) ThreadedActivity(STARTUP_SCRIPT_PATH))) {
    /*
      Don't call run() as by the time the script will be run
      the delete below will free the memory
    */
    startup_activity->runSystemScript(time(NULL));
    delete startup_activity;
    startup_activity = NULL;
  }

  for (u_int i = 0; ad[i].path != NULL; i++) {
    ThreadedActivity* ta = newActivity(&ad[i], ad[i].path, false, th_pool);
    char script_dir[64];

    if (ad[i].periodicity == 0) {
      if (ta) oneshot_activities[num_oneshot_activities++] = ta;
      continue;
    }

    if (ta) periodic_activities[num_periodic_activities++] = ta;

    if (ad[i].periodicity >= 60 /* no delay for sub-minute scripts */) {
      snprintf(script_dir, sizeof(script_dir), "%s%s", ad[i].path,
               DELAYED_TRAILER);

      if ((ta = newActivity(&ad[i], script_dir, true /* Delayed */, th_pool)))
        periodic_activities[num_periodic_activities++] = ta;
    }

    snprintf(script_dir, sizeof(script_dir), "%s%s", ad[i].path,
             PRIORITY_TRAILER);

    if ((ta = newActivity(&ad[i], script_dir, false, priority_pool)))
      periodic_activities[num_periodic_activities++] = ta;
  }

  ntop->getTrace()->traceEvent(TRACE_INFO,
                               "Found [%u periodic][%u oneshot] activity dirs",
                               num_periodic_activities, num_oneshot_activities);

  if (pthread_create(&pthreadLoop, NULL, startActivity, (void*)this) == 0) {
    thread_running = true;
#ifdef __linux__
    Utils::setThreadAffinityWithMask(
        pthreadLoop, ntop->getPrefs()->get_other_cpu_affinity_mask());
#endif
  }

}

/* ******************************************* */
