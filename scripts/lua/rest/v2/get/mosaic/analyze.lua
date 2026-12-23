--
-- (C) 2026 - ntop.org
--
-- Everything ntop Mosaic knows about a public domain or IP: category, network, ASN reputation,
-- certificate, post-quantum posture, DNS, lookalikes, shared infrastructure, favicon and risk.
-- With mosaic_ip and port, the TLS of that server is added (post-quantum support, cipher, certificate).
-- status is "not_configured", "not_public", "rate_limited", "unavailable" or the Mosaic one.
-- Example: curl -u admin:admin "http://localhost:3000/lua/rest/v2/get/mosaic/analyze.lua?mosaic_target=ntop.org&mosaic_ip=116.203.142.127&port=443"
--
-- Params (GET query):
--   mosaic_target  string   required  A public domain or IP address
--   mosaic_ip      string             IP address of a TLS server: with port, rsp.tls reports its post-quantum support, cipher and certificate. For a domain without it, the main address of the domain on port 443 is used
--   port           integer            Port of the TLS server (with mosaic_ip)
--

local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/?.lua;" .. package.path

require "http_lint"
local rest_utils = require "rest_utils"
local mosaic = require "mosaic_connector"

local target = _GET["mosaic_target"]
local ip = _GET["mosaic_ip"]
local port = tonumber(_GET["port"])

if isEmptyString(target) then
   rest_utils.answer(rest_utils.consts.err.invalid_args)
   return
end

local answer, status = mosaic.analyze(target)

if answer == nil then
   rest_utils.answer(rest_utils.consts.success.ok, { status = status })
   return
end

-- A domain without a server asked: the TLS of its main address
if isEmptyString(ip) and answer.network and answer.network.primary_ip and not isIPv4(target) and not isIPv6(target) then
   ip = answer.network.primary_ip
   port = port or 443
end

if ip and port then
   -- The name asked for is the SNI when it is a domain
   answer.tls = mosaic.tls_host(ip, port, (not isIPv4(target) and not isIPv6(target)) and target or nil)
end

rest_utils.answer(rest_utils.consts.success.ok, answer)
