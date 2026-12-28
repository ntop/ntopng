--
-- (C) 2013-26 - ntop.org
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"
local page_utils = require("page_utils")

sendHTTPContentTypeHeader('text/html')
page_utils.print_header_and_set_active_menu_entry(ntop.isnEdge() and page_utils.menu_entries.nedge_devices
	or page_utils.menu_entries.devices)
dofile(dirs.installdir .. "/scripts/lua/inc/menu.lua")


dofile(dirs.installdir .. "/scripts/lua/inc/footer.lua")
