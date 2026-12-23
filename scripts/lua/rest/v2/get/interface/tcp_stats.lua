--
-- (C) 2013-26 - ntop.org
--
-- @internal: used only by the ntopng GUI, not part of the REST API documentation
--
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/interface/tcp_stats.lua?ifid=0"
--
-- Params (GET query):
--   ifid  number  required  An ntopng interface ID
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

local rest_utils = require "rest_utils"
local graph_utils = require "graph_utils"

local ifid = _GET["ifid"]

if isEmptyString(ifid) then
  rest_utils.answer(rest_utils.consts.err.invalid_interface)
  return
end

interface.select(ifid)

local ifstats = interface.getFlowsStatus()

local function add_entry(t, label_key, val)
  if val ~= 0 then
    t[#t + 1] = { label = i18n(label_key), value = val }
  end
end

local data = {}
add_entry(data, 'established',  ifstats["Established"])
add_entry(data, 'syn',          ifstats["SYN"])
add_entry(data, 'rst',          ifstats["RST"])
add_entry(data, 'fin',          ifstats["FIN"])

rest_utils.answer(rest_utils.consts.success.ok, data)
