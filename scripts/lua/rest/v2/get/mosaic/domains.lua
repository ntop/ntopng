--
-- (C) 2026 - ntop.org
--
-- Category and favicon of the public domains of the rows of a table (comma separated, at most
-- MAX_DOMAINS): the domains Mosaic does not know yet or that are not public are left out.
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/mosaic/domains.lua?mosaic_domains=ntop.org,google.com"
--
-- Params (GET query):
--   mosaic_domains  string  required  Comma separated list of domains (at most 50)
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "http_lint"
local rest_utils = require "rest_utils"
local mosaic = require "mosaic_connector"

local MAX_DOMAINS = 50
-- Bigger icons are left out: the icons travel inside the answer (base64) for every row
local MAX_FAVICON_LENGTH = 24000

local domains = split(_GET["mosaic_domains"] or "", ",")
local rsp = {}

if isEmptyString(_GET["mosaic_domains"]) or #domains > MAX_DOMAINS then
   rest_utils.answer(rest_utils.consts.err.invalid_args)
   return
end

-- The icon is usually known for the main domain only (api.example.com -> example.com)
local function get_favicon(domain)
   local favicon = mosaic.favicon(domain)

   if favicon and favicon.favicon then
      return favicon.favicon.data_uri
   end

   local main_domain = domain:match("([^.]+%.[^.]+)$")

   if main_domain and main_domain ~= domain then
      favicon = mosaic.favicon(main_domain)
      return favicon and favicon.favicon and favicon.favicon.data_uri
   end
end

for _, domain in ipairs(domains) do
   local classification = mosaic.classify(domain)

   if classification and not isEmptyString(classification.category) then
      local data_uri = get_favicon(domain)

      rsp[#rsp + 1] = {
         domain = domain,
         category = classification.category,
         favicon = (data_uri and #data_uri <= MAX_FAVICON_LENGTH) and data_uri or nil,
      }
   end
end

rest_utils.answer(rest_utils.consts.success.ok, rsp)
