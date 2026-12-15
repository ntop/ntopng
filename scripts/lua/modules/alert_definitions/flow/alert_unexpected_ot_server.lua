--
-- (C) 2026 - ntop.org
--
-- ##############################################
local flow_alert_keys = require "flow_alert_keys"
-- Import the classes library.
local classes = require "classes"
-- Make sure to import the Superclass!
local alert = require "alert"

-- ##############################################

local alert_unexpected_ot_server = classes.class(alert)

-- ##############################################

alert_unexpected_ot_server.meta = {
    alert_key = flow_alert_keys.flow_alert_unexpected_ot_server,
    i18n_title = "flow_alerts_explorer.alert_unexpected_ot_title",
    icon = "fas fa-fw fa-exclamation",

    has_attacker = true,

    -- Triggered by the servers not in this list of the Network Configuration (network_config_utils.servers):
    -- the host of the alert is the OT server itself (blames_server)
    network_config_list = "ot_list",
    blames_server = true
}

-- ##############################################

function alert_unexpected_ot_server:init()
    -- Call the parent constructor
    self.super:init()
end

-- #######################################################

function alert_unexpected_ot_server.format(ifid, alert, alert_type_params)
    return (i18n("flow_alerts_explorer.status_unexpected_ot_description", {
        server = hostinfo2label({
            ip = alert.srv_ip,
            vlan = alert.vlan_id,
            name = alert.srv_name
        }, true, false, true)
    }))
end

-- #######################################################

return alert_unexpected_ot_server
