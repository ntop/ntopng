--
-- (C) 2013-26 - ntop.org
--
-- Delete a tag
-- Example: curl -u admin:admin -H "Content-Type: application/json" -d '{"tag_id":1}' http://localhost:3000/lua/rest/v2/delete/tag/tag.lua
--
-- Params (POST JSON body):
--   tag_id  integer  required  Tag id
--
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "label_utils"
require "ntop_utils"
require "http_lint"

local rest_utils = require "rest_utils"
local tag_badge_utils = require "tag_badge_utils"

if not isAdministrator() then
    rest_utils.answer(rest_utils.consts.err.not_granted)
    return
end

local post_data = _POST or {}
local tag_id = post_data["tag_id"]

tag_badge_utils.deleteTag(tag_id, _SESSION and _SESSION["user"])

rest_utils.answer(rest_utils.consts.success.ok)
