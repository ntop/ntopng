--
-- (C) 2013-26 - ntop.org
--
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "lua_utils"
local page_utils = require("page_utils")

-- interface.select(ifname)
local ifid = interface.getId()
local ifstats = interface.getStats()

-- ######################################

-- TODO: first login of an administrator should open the Setup Wizard, disabled until the empty page is fixed
-- if isAdministrator() and require("setup_wizard_utils").mustRun() then
--     print(ntop.httpRedirect(ntop.getHttpPrefix() .. "/lua/admin/setup_wizard.lua"))
--     return
-- end

-- ######################################

local template = _GET["template"]
local view = _GET["view"]

-- ######################################

local infrastructure_view = view and view == 'infrastructure' and
                                ntop.isEnterpriseL and ntop.isEnterpriseL()
local lightview = isLightView()

local is_system_interface = page_utils.is_system_view()
if is_system_interface and not infrastructure_view and not lightview then
    print(ntop.httpRedirect(ntop.getHttpPrefix() .. "/lua/system_stats.lua"))
    return
end

-- ######################################

if (ntop.isnEdge and ntop.isnEdge()) or ntop.isAppliance() then
    local sys_config
    local first_start_page

    if ntop.isnEdge and ntop.isnEdge() then
        package.path = dirs.installdir ..
                           "/pro/scripts/lua/nedge/modules/system_config/?.lua;" ..
                           package.path
        sys_config = require("nf_config"):create()
        first_start_page = "interfaces.lua"
    else -- ntop.isAppliance()
        package.path = dirs.installdir ..
                           "/scripts/lua/modules/system_config/?.lua;" ..
                           package.path
        sys_config = require("appliance_config"):create()
        first_start_page = "mode.lua"
    end

    if sys_config.isFirstStart() then
        print(ntop.httpRedirect(
                  ntop.getHttpPrefix() .. "/lua/system_setup_ui/" ..
                      first_start_page))
        return
    end
end

-- ######################################

if interface.isPcapDumpInterface() then
    -- it doesn't make sense to show the dashboard for pcap files...
    print(ntop.httpRedirect(ntop.getHttpPrefix() .. "/lua/if_stats.lua?ifid=" ..
                                getInterfaceId(ifname)))
    return
end

-- ######################################

sendHTTPContentTypeHeader('text/html')

-- ######################################

local default_template = "community"

if ntop.isnEdge and ntop.isnEdge() then
    if ntop.isnEdgeEnterprise and ntop.isnEdgeEnterprise() then
        default_template = "nedge-enterprise"
    else
        default_template = "nedge"
    end
else
    if ntop.isEnterprise and ntop.isEnterprise() then
        default_template = "enterprise"
        if isASNModeEnabled() then
            default_template = "enterprise_as_mode"
        end
    elseif ntop.isPro and ntop.isPro() then
        default_template = "pro"
    end
end

template = template or default_template

if infrastructure_view then template = "infrastructure" end
if lightview then template = "lightview" end

-- ######################################


-- ######################################

local context = {
    ifid = ifid,
    page = "dashboard",
    template = template,
    is_infrastructure = infrastructure_view,
    is_lightview = lightview,
    csrf = ntop.getRandomCSRFValue(),
    template_endpoint = ntop.getHttpPrefix() ..
        "/lua/rest/v2/get/dashboard/template/data.lua",
    template_list_endpoint = ntop.getHttpPrefix() ..
        "/lua/rest/v2/get/dashboard/template/list.lua"
}

-- The dashboard (Dashboard Vue component) is the SPA route of this page
-- (router.js), mounted by AppShell with this context: the redirects above
-- and this template choice are also in router.js for the SPA navigations
page_route_context = context

page_utils.print_header_and_set_active_menu_entry(
    page_utils.menu_entries.traffic_dashboard)
dofile(dirs.installdir .. "/scripts/lua/inc/menu.lua")

dofile(dirs.installdir .. "/scripts/lua/inc/footer.lua")
