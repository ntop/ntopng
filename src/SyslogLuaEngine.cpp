/*
 *
 * (C) 2019-26 - ntop.org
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

/* ****************************************** */

SyslogLuaEngine::SyslogLuaEngine(NetworkInterface* _iface) : LuaEngine() {
  if (trace_new_delete)
    ntop->getTrace()->traceEvent(TRACE_NORMAL, "[new] %s", __FILE__);

  initialized = false, iface = _iface;

  snprintf(script_path, sizeof(script_path), "%s/%s",
           ntop->getPrefs()->get_scripts_dir(), SYSLOG_SCRIPT_PATH);

  ntop->fixPath(script_path);

  if (load_script(script_path, lua_engine_mode_callback, iface) < 0) {
    ntop->getTrace()->traceEvent(TRACE_ERROR, "Failure loading %s",
                                 script_path);
    return;
  }

  /* Execute the script so that the "setup" function will be exposed */
  if (lua_pcall(L, 0, 0, 0)) {
    ntop->getTrace()->traceEvent(TRACE_WARNING, "Script failure[%s] [%s]",
                                 script_path, lua_tostring(L, -1));
    return;
  }

  initialized = true;

  /* Calling setup() */
  lua_getglobal(L, "setup");
  if (lua_isfunction(L, -1)) pcall(0 /* no argument */, 0);
}

/* ****************************************** */

SyslogLuaEngine::~SyslogLuaEngine() {
  if (!initialized) return;

  /* Calling teardown() */
  lua_getglobal(L, "teardown");
  if (lua_isfunction(L, -1)) pcall(0 /* no argument */, 0);
}

/* ****************************************** */

bool SyslogLuaEngine::pcall(int num_args, int num_results) {
  if (!initialized) {
    /* Remove possibly pushed values on the lua stack to avoid overflow */
    lua_settop(L, 0);
    return false;
  }

  if (lua_pcall(L, num_args, num_results, 0)) {
    ntop->getTrace()->traceEvent(TRACE_WARNING, "Script failure [%s]",
                                 lua_tostring(L, -1));
    /* Pop the error object: this VM is reused for every event received
       on the interface, so anything left on the lua stack piles up until
       it overflows */
    lua_pop(L, 1);
    return false;
  }

  return true;
}

/* **************************************************** */

void SyslogLuaEngine::handleEvent(const char* producer, const char* message,
                                  const char* host, int priority) {
  lua_State* L = getState();

  // ntop->getTrace()->traceEvent(TRACE_WARNING, "Producer = %s Host = %s
  // Message = %s",
  //   producer ? producer : "", host ? host : "", message ? message : "");

  /* Reset the stack in case anything was left by a previous event */
  lua_settop(L, 0);

  lua_getglobal(L, SYSLOG_SCRIPT_CALLBACK_EVENT);
  lua_pushstring(L, producer ? producer : "");
  lua_pushstring(L, message ? message : "");
  lua_pushstring(L, host ? host : "");
  lua_pushinteger(L, priority);
  pcall(4 /* num args */, 0);

  /* This VM is reused for all the events: restore the interface in case the
     handler failed after an interface.select() (e.g. delivering to a companion) */
  getLuaVMContext(L)->setInterface(iface);
}
