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

/*
 * Component-API fuzzer for the Lua C bindings (OSS-Fuzz target).
 *
 * Threat model: the LuaEngine* classes (interface/ntop/flow/host/network
 * tables) expose hundreds of C functions to Lua scripts. The arguments
 * those functions parse are ultimately script-controlled and often carry
 * user-supplied strings (REST parameters flow straight into calls like
 * interface.getHostDetails(ip)), yet no harness ever invokes them: the
 * bindings are only reachable through the interpreter running real
 * scripts, so they stay dark. This harness walks the production
 * registration tables (ntop_interface_reg, ntop_reg, ntop_flow_reg,
 * ntop_host_reg, ntop_network_reg - the same luaL_Reg arrays
 * LuaEngine::lua_register_classes() installs), selects one bound
 * lua_CFunction per iteration, shapes fuzz-built arguments onto the Lua
 * stack and invokes the function inside lua_pcall() so luaL_error()
 * longjmps stay contained.
 *
 * The NtopngLuaContext the bindings expect is installed as the global
 * "userdata" light userdata (exactly what getUserdata()/
 * getLuaVMUserdata() read back), pointing at a real context whose iface
 * is a real NetworkInterface, mirroring a script run. Everything used
 * here is public API or an exposed extern: no product code is modified.
 *
 * Expected bug classes: unchecked stack/argument parsing in the bindings,
 * string handling of user-shaped arguments, NULL context-field
 * dereferences, table-building errors.
 */

#include <fcntl.h>
#include <nss.h>
#include <unistd.h>

#include "ntop_includes.h"

#ifdef INCLUDE_ONEFILE
#include "onefile.cpp"
#endif

/* The registration tables (defined in LuaEngineInterface.cpp,
 * LuaEngine.cpp, LuaEngineFlow.cpp, LuaEngineNetwork.cpp,
 * LuaEngineHost.cpp and installed by LuaEngine::lua_register_classes). */
extern luaL_Reg *ntop_interface_reg;
extern luaL_Reg *ntop_reg;
extern luaL_Reg *ntop_network_reg;
extern luaL_Reg *ntop_flow_reg;
extern luaL_Reg *ntop_host_reg;

AfterShutdownAction afterShutdownAction = after_shutdown_nop;
NetworkInterface *iface;
constexpr const char *PROG_NAME = "ntopng";
static ndpi_protocol ndpiUnknownProtocol;

bool trace_new_delete = false;

static lua_State *vm = NULL;
static NtopngLuaContext *ctx = NULL;
static luaL_Reg *tables[5];
static const char *table_names[5] = {
    "interface", "ntop", "flow", "host", "network",
};

static void cleanup() {
  if (vm) lua_close(vm);
  if (ctx) delete ctx;
  if (ntop) delete ntop; /* It deletes also the registered interface */
}

/*
 * A fresh context for each input, as LuaEngine creates one per script: the
 * bindings change it (e.g. interface.select() of a missing interface sets a
 * NULL interface), and a change left by an input must not affect the next
 * ones, or their crashes cannot be reproduced from the input alone.
 */
static void reset_context() {
  if (ctx) delete ctx;

  if ((ctx = new (std::nothrow) NtopngLuaContext()) == NULL) _exit(1);
  ctx->iface = iface;

  lua_pushlightuserdata(vm, ctx);
  lua_setglobal(vm, "userdata");
}

/**
 * Set the CLI args for prefs.
 *
 * The function must be called like this:
 * setCLIArgs(Prefs *prefs, int params, const char * ...)
 */
static void setCLIArgs(Prefs *prefs, int params...) {
  if (params == 0) return;

  va_list args;
  va_start(args, params);

  // Get path of the binary itself. This is needed to get the absolute path of
  // the required directories
  char exePath[MAX_PATH + 1];
  ssize_t pathLen = readlink("/proc/self/exe", exePath, MAX_PATH);
  if (pathLen == -1) {
    std::cerr << "Error while crafting the command line. Failed to "
      "retrieve the absolute path of the executable."
      << std::endl;
    exit(1);
  } else {
    exePath[pathLen] = '\0';
    ssize_t len = pathLen;
    while (len > 0 && exePath[len] != '/') len--;
    if (len == 0) {
      std::cerr << "Error while crafting the command line. Relative "
"have been used."
<< std::endl;
      exit(1);
    }
    exePath[len] = '\0';
    pathLen = len;
  }

  // Create the new argv
  std::vector<char *> new_argv(params);
  for (int i = 0; i < params; ++i) {
    const char *opt = va_arg(args, const char *);

    if (!strstr(opt, "_PATH_")) {
      new_argv[i] = strdup(opt);
    } else {
      // size = pathLen + / + opt - _PATH_ + \0
      size_t size = pathLen + 1 + strlen(opt) - 6 + 1;
      new_argv[i] = (char *)malloc(size);
      int len = snprintf(new_argv[i], size, "%s/%s", exePath, opt + 6);
      if (len <= 0) {
std::cerr << "Error while crafting the command line. Wrong "
  "buffer size."
  << std::endl;
exit(1);
      }
    }
  }

  prefs->loadFromCLI(params, new_argv.data());

  // Free arguments
  for (int k = 0; k < params; ++k) free(new_argv[k]);

  va_end(args);
}

const ndpi_protocol getConstNdpiUnknownProtocol() {
  return((const ndpi_protocol)ndpiUnknownProtocol);
}

extern "C" int LLVMFuzzerInitialize(int *argc, char ***argv) {
  // Final cleanup
  atexit(cleanup);

  /* No network: the HTTP bindings (ntop.httpGet() and the like) send their
   * requests to the HTTP_PROXY proxy, a closed local port, so they fail at
   * once instead of waiting for a remote server until the fuzzer timeout */
  setenv("HTTP_PROXY", "http://127.0.0.1:1", 1);
  unsetenv("HTTP_PROXY_PORT");
  unsetenv("NO_PROXY");
  unsetenv("no_proxy");

  /* No DNS queries: they are slow, not deterministic and reported by oss-fuzz
   * (SystemSan) as "Arbitrary domain name resolution". The names are searched
   * only in /etc/hosts, the numeric addresses still work */
  __nss_configure_lookup("hosts", "files");

  Prefs *prefs = NULL;

  if ((ntop = new (std::nothrow) Ntop(PROG_NAME)) == NULL) _exit(1);
  if ((prefs = new (std::nothrow) Prefs(ntop)) == NULL) _exit(1);

  ntop->getTrace()->set_trace_level(1);
  memset((void*)&ndpiUnknownProtocol, 0, sizeof(ndpiUnknownProtocol));

  setCLIArgs(prefs, 11, PROG_NAME, "-1", "_PATH_docs", "-2", "_PATH_scripts",
     "-3", "_PATH_scripts/callbacks", "-d", "_PATH_data-dir", "-t",
     "_PATH_install");

  ntop->registerPrefs(prefs, false);

  ntop->loadGeolocation();

  iface = new NetworkInterface("custom");
  iface->allocateStructures();

  /* As ntopng does: some bindings use the first registered interface */
  ntop->registerInterface(iface);

  /* A raw Lua state; the context the bindings read back through
   * getUserdata() (the global "userdata" light userdata) is set for each
   * input by reset_context(), mirroring what LuaEngine does before running
   * a script. */
  if ((vm = luaL_newstate()) == NULL) _exit(1);

  tables[0] = ntop_interface_reg;
  tables[1] = ntop_reg;
  tables[2] = ntop_flow_reg;
  tables[3] = ntop_host_reg;
  tables[4] = ntop_network_reg;

  return 0;
}

/* Push one fuzz-typed argument onto the Lua stack, consuming bytes
 * cyclically from the argument pool. Returns the number of stack slots
 * pushed (0 for a nil). */
static int push_fuzz_arg(lua_State *vm, u_char tag, const u_int8_t *pool,
                         size_t pool_len, size_t *off) {
  switch (tag % 6) {
    case 0: { /* string */
      char buf[128];
      size_t n = 0;

      while (n < sizeof(buf) - 1 && pool_len > 0) {
buf[n++] = (char)pool[*off % pool_len];
*off = (*off + 1) % (pool_len ? pool_len : 1);
if (buf[n - 1] == '\0') break; /* strings may embed a terminator */
      }
      buf[n] = '\0';
      lua_pushlstring(vm, buf, n);
      return 1;
    }

    case 1: { /* integer */
      u_int32_t v = 0;

      for (int i = 0; i < 4 && pool_len > 0; i++) {
v = (v << 8) | pool[*off % pool_len];
*off = (*off + 1) % (pool_len ? pool_len : 1);
      }
      lua_pushinteger(vm, (lua_Integer)(int32_t)v);
      return 1;
    }

    case 2: /* boolean */
      lua_pushboolean(vm, pool_len > 0 ? (pool[*off % pool_len] & 1) : 0);
      if (pool_len > 0) *off = (*off + 1) % (pool_len ? pool_len : 1);
      return 1;

    case 3: /* nil */
      lua_pushnil(vm);
      return 1;

    case 4: { /* table with two string entries */
      char kbuf[32], vbuf[64];
      size_t n = 0;

      while (n < sizeof(kbuf) - 1 && pool_len > 0) {
kbuf[n++] = (char)pool[*off % pool_len];
*off = (*off + 1) % (pool_len ? pool_len : 1);
      }
      kbuf[n] = '\0';
      n = 0;
      while (n < sizeof(vbuf) - 1 && pool_len > 0) {
vbuf[n++] = (char)pool[*off % pool_len];
*off = (*off + 1) % (pool_len ? pool_len : 1);
      }
      vbuf[n] = '\0';
      lua_createtable(vm, 0, 2);
      lua_pushlstring(vm, kbuf, strlen(kbuf) ? strlen(kbuf) : 1);
      lua_pushlstring(vm, vbuf, strlen(vbuf) ? strlen(vbuf) : 1);
      lua_settable(vm, -3);
      lua_pushlstring(vm, "count", 5);
      lua_pushinteger(vm, (lua_Integer)n);
      lua_settable(vm, -3);
      return 1;
    }

    default: { /* light userdata: fake pointer-shaped argument */
      u_int32_t v = 0;

      for (int i = 0; i < 4 && pool_len > 0; i++) {
v = (v << 8) | pool[*off % pool_len];
*off = (*off + 1) % (pool_len ? pool_len : 1);
      }
      lua_pushlightuserdata(vm, (void *)(uintptr_t)v);
      return 1;
    }
  }
}

extern "C" int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
  u_char table_idx, nargs;
  u_int16_t method_idx;
  luaL_Reg *reg;
  int count = 0, func_idx, rc;
  const u_int8_t *pool;
  size_t pool_len, off = 0;

  if (size < 5) return 0;

  table_idx = data[0] % 5;
  method_idx = (data[1] << 8) | data[2]; /* 2 bytes: ntop_reg has more than 256 functions */
  nargs = data[3] % 5; /* 0..4 arguments */
  pool = data + 4;
  pool_len = size - 4;

  reg = tables[table_idx];
  if (reg == NULL) return 0;

  while (reg[count].name != NULL && reg[count].func != NULL) count++;
  if (count == 0) return 0;

  func_idx = method_idx % count;

  /* ntop.msleep() only waits (up to 1 minute): longer than the fuzzer timeout */
  if (strcmp(reg[func_idx].name, "msleep") == 0) return 0;

  /* ntop.getAllPaths() walks the whole tree under the path (e.g. "/"): longer than the fuzzer timeout */
  if (strcmp(reg[func_idx].name, "getAllPaths") == 0) return 0;

  /* ntop.rmdir(), ntop.unlink() and ntop.deleteOldRRDs() (it removes the empty directories) delete fuzz
   * paths (e.g. "/"), also the directories the fuzzer needs at startup next to its binary */
  if ((strcmp(reg[func_idx].name, "rmdir") == 0) || (strcmp(reg[func_idx].name, "unlink") == 0) ||
      (strcmp(reg[func_idx].name, "deleteOldRRDs") == 0)) return 0;

  /* ntop.execCmd() and ntop.execCmdAsync() run their argument with /bin/sh by design:
   * a fuzz command is reported as shell corruption */
  if ((strcmp(reg[func_idx].name, "execCmd") == 0) || (strcmp(reg[func_idx].name, "execCmdAsync") == 0)) return 0;

  /* ntop.readModbusDeviceInfo() and ntop.readEthernetIPDeviceInfo() wait for the reply of a device, up to
   * a fuzz timeout: longer than the fuzzer timeout */
  if ((strcmp(reg[func_idx].name, "readModbusDeviceInfo") == 0) ||
      (strcmp(reg[func_idx].name, "readEthernetIPDeviceInfo") == 0)) return 0;

  /* ntop.startPollingBGPPrefixChanges() starts a thread that polls a ZMQ endpoint and survives the input */
  if (strcmp(reg[func_idx].name, "startPollingBGPPrefixChanges") == 0) return 0;

  /* ntop.registerRuntimeInterface() needs the flow and host checks, loaded only by Ntop::start(), and
   * starts a thread and registers an interface that survive the input */
  if (strcmp(reg[func_idx].name, "registerRuntimeInterface") == 0) return 0;

  /* ntop.allocMem() leaks the memory by design (it is a test function) */
  if (strcmp(reg[func_idx].name, "allocMem") == 0) return 0;

  /* ntop.shutdown(), ntop.poolsLock(), ntop.poolsUnlock() and ntop.toggleNewDeleteTrace() change a global
   * state (shutdown requested, lock held, debug traces) that would affect the next inputs */
  if ((strcmp(reg[func_idx].name, "shutdown") == 0) || (strcmp(reg[func_idx].name, "poolsLock") == 0) ||
      (strcmp(reg[func_idx].name, "poolsUnlock") == 0) ||
      (strcmp(reg[func_idx].name, "toggleNewDeleteTrace") == 0)) return 0;

  reset_context();

  lua_settop(vm, 0);
  lua_pushcfunction(vm, reg[func_idx].func);

  for (u_char i = 0; i < nargs; i++) {
    u_char tag = pool_len > 0 ? pool[off % pool_len] : (u_char)i;
    off = (off + 1) % (pool_len ? pool_len : 1);
    push_fuzz_arg(vm, tag, pool, pool_len, &off);
  }

  /* Protected call: luaL_error()/lua_error() from the bindings (e.g. via
   * ntop_lua_check) longjmp into the pcall instead of taking the process
   * down. */
  rc = lua_pcall(vm, nargs, LUA_MULTRET, 0);
  if (rc != LUA_OK) {
    /* The error message is on the stack; discard it. */
  }
  lua_settop(vm, 0);

  return 0;
}
