--
-- (C) 2020-26 - ntop.org
--
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils_get"

-- The hosts map is now the "Geo Map" tab of the hosts (page-hosts-geomap.vue):
-- old links and bookmarks keep the interface and the local / remote hosts
local HOSTS_CATEGORY_MODE = { ["2"] = "local", ["3"] = "remote" }

print(ntop.httpRedirect(getPageUrl(ntop.getHttpPrefix() .. "/lua/hosts_stats.lua", {
   page = "geomap",
   ifid = _GET["ifid"],
   mode = HOSTS_CATEGORY_MODE[_GET["hosts_category"]],
})))
