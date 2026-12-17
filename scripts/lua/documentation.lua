--
-- (C) 2013-26 - ntop.org
--
-- Developer > Documentation: tabs REST API (pro/http_src/vue/page-rest-api.vue)
-- and MCP (pro/http_src/vue/page-mcp.vue)
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"
local page_utils = require "page_utils"

sendHTTPContentTypeHeader('text/html')

page_utils.print_header_and_set_active_menu_entry(page_utils.menu_entries.documentation)

dofile(dirs.installdir .. "/scripts/lua/inc/menu.lua")

dofile(dirs.installdir .. "/scripts/lua/inc/footer.lua")
