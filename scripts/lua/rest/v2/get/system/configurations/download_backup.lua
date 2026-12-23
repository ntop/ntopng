--
-- (C) 2013-26 - ntop.org
--
-- Get system configuration automatic backup
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/system/configurations/download_backup.lua?epoch=1&download=true"
--
-- Params (GET query):
--   epoch     integer  required  The epoch of the backup
--   download  boolean  required  Download the backup or just retrive info
--
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/system_config/?.lua;" .. package.path

-- ##############################################
require "lua_utils"
local rest_utils = require("rest_utils")
local backup_config = require("backup_config")

-- ##############################################

if not isAdministrator() then
    rest_utils.answer(rest_utils.consts.err.not_granted)
    return
end

local download = _GET["download"]
local epoch = _GET["epoch"]

local success, response = backup_config.export_backup(epoch)

if (not success) then
    rest_utils.answer(rest_utils.consts.err.bad_content)
    return
end

-- Download the file  
if download then
    sendHTTPContentTypeHeader('application/json', 'attachment; filename="ntopng_backup_' .. epoch .. '.json"')
    print(response)
else
    rest_utils.answer(rest_utils.consts.success.ok, rsp)
end
-- ##############################################
