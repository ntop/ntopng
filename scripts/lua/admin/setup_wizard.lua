--
-- (C) 2013-26 - ntop.org
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"
local page_utils = require "page_utils"

if ntop.isWindows() then
   print(ntop.httpRedirect(ntop.getHttpPrefix() .. "/"))
   return
end

sendHTTPContentTypeHeader('text/html')

if not isAdministratorOrPrintErr() then
   return
end

page_utils.print_header_and_set_active_menu_entry(page_utils.menu_entries.setup_wizard)

dofile(dirs.installdir .. "/scripts/lua/inc/menu.lua")

-- pro/http_src/vue/page-setup-wizard.vue (SPA route, see router.js),
-- its data comes from rest/v2/get/ntopng/setup_wizard.lua

dofile(dirs.installdir .. "/scripts/lua/inc/footer.lua")
