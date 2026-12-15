--
-- (C) 2026 - ntop.org
--
-- Client of ntop Mosaic (domain and network intelligence).
-- The URL and the API key are the "ntop Mosaic" preferences. Only public targets are queried:
-- private addresses and internal names never leave ntopng. Answers are cached in Redis.
--

require "lua_utils"
local json = require "dkjson"

local mosaic = {}

local PREF_URL = "ntopng.prefs.mosaic.mosaic_url"
local DEFAULT_URL = "https://api.mosaic.ntop.org"
local PREF_API_KEY = "ntopng.prefs.mosaic.mosaic_api_key"
local CACHE_PREFIX = "ntopng.cache.mosaic."
local HTTP_TIMEOUT_SEC = 5
local MAX_CALLS_PER_MINUTE = 120

-- Seconds an answer stays in the cache: Mosaic may not know a domain yet (queued), a failure is
-- retried soon to not hammer the service
local CACHE_TTL = { known = 7 * 86400, pending = 3600, failed = 300, summary = 86400, summary_pending = 300 }
local MAX_BULK_DOMAINS = 100
local PENDING_STATUSES = { queued = true, already_queued = true, no_data = true }

local INTERNAL_DOMAIN_SUFFIXES = { "local", "lan", "internal", "home", "corp", "localdomain", "intranet" }

-- ##############################################

function mosaic.is_configured()
   return not isEmptyString(ntop.getPref(PREF_API_KEY))
end

-- ##############################################

local function is_public_ipv4(ip)
   local a, b = ip:match("^(%d+)%.(%d+)%.")
   a, b = tonumber(a), tonumber(b)

   return not (a == 0 or a == 10 or a == 127 or a >= 224
               or (a == 100 and b >= 64 and b <= 127)
               or (a == 169 and b == 254)
               or (a == 172 and b >= 16 and b <= 31)
               or (a == 192 and b == 168))
end

local function is_public_ipv6(ip)
   ip = ip:lower()

   return not (ip == "::" or ip == "::1" or ip:match("^f[cd]") or ip:match("^fe[89ab]") or ip:match("^ff"))
end

-- True for a public IP address or a domain name with a public suffix
function mosaic.is_public_target(target)
   if isIPv4(target) then
      return is_public_ipv4(target)
   elseif isIPv6(target) then
      return is_public_ipv6(target)
   end

   local suffix = target:lower():match("%.([^.]+)%.?$")

   if suffix == nil then
      return false
   end

   for _, internal in ipairs(INTERNAL_DOMAIN_SUFFIXES) do
      if suffix == internal then
         return false
      end
   end

   return true
end

-- ##############################################

-- At most MAX_CALLS_PER_MINUTE requests to Mosaic per minute (the service bills the lookups)
local function within_budget()
   local key = CACHE_PREFIX .. "calls." .. math.floor(os.time() / 60)
   local calls = tonumber(ntop.getCache(key)) or 0

   if calls >= MAX_CALLS_PER_MINUTE then
      return false
   end

   ntop.setCache(key, tostring(calls + 1), 120)
   return true
end

local function get_base_url()
   local base_url = ntop.getPref(PREF_URL)

   return (isEmptyString(base_url) and DEFAULT_URL or base_url):gsub("/+$", "")
end

-- GET <mosaic url><path>. Returns the decoded answer, or nil and the reason ("pending" when
-- cached_only is set and the answer is not in the cache yet)
local function get(path, cached_only)
   local cache_key = CACHE_PREFIX .. path
   local cached = ntop.getCache(cache_key)

   if not isEmptyString(cached) then
      local answer = json.decode(cached)

      if answer.failed then
         return nil, "unavailable"
      end

      return answer
   end

   if not mosaic.is_configured() then
      return nil, "not_configured"
   end

   if cached_only then
      return nil, "pending"
   end

   if not within_budget() then
      return nil, "rate_limited"
   end

   local rc = ntop.httpGet(get_base_url() .. path, nil, nil, HTTP_TIMEOUT_SEC, true, false, false, 0, nil,
                           ntop.getPref(PREF_API_KEY))

   if rc == nil or rc.RESPONSE_CODE ~= 200 then
      ntop.setCache(cache_key, json.encode({ failed = true }), CACHE_TTL.failed)
      return nil, "unavailable"
   end

   local answer = json.decode(rc.CONTENT)

   if answer == nil then
      return nil, "unavailable"
   end

   ntop.setCache(cache_key, rc.CONTENT, PENDING_STATUSES[answer.status] and CACHE_TTL.pending or CACHE_TTL.known)

   return answer
end

-- GET a path made on a target (domain or public IP): refused when the target is not public
local function get_public(path_format, target, cached_only)
   if not mosaic.is_public_target(target) then
      return nil, "not_public"
   end

   return get(string.format(path_format, target), cached_only)
end

-- ##############################################

-- Everything known about a domain or a public IP: category, network, ASN reputation, certificate,
-- post-quantum posture, DNS, lookalikes, shared infrastructure, favicon and risk.
-- cached_only: never calls ntop Mosaic (lists of many targets ask the missing ones one by one)
function mosaic.analyze(target, cached_only)
   local answer, err = get_public("/analyze/%s", target, cached_only)

   if answer and answer.asn_reputation then
      -- Not used and the biggest part of the answer
      answer.asn_reputation.category_mix = nil
   end

   return answer, err
end

-- Summary of many domains in one call (POST /summary/bulk): category, risk, post-quantum posture,
-- certificate and favicon URL. Returns { [domain] = entry } with entry.status as in analyze();
-- the entries are cached one by one, only the domains not in the cache are asked.
function mosaic.summary_bulk(domains)
   local entries = {}
   local missing = {}

   for _, domain in ipairs(domains) do
      if not mosaic.is_public_target(domain) then
         entries[domain] = { domain = domain, status = "not_public" }
      else
         local cached = ntop.getCache(CACHE_PREFIX .. "summary." .. domain)

         if not isEmptyString(cached) then
            entries[domain] = json.decode(cached)
         else
            missing[#missing + 1] = domain
         end
      end
   end

   if #missing == 0 then
      return entries
   end

   if not mosaic.is_configured() then
      return entries, "not_configured"
   end

   if not within_budget() then
      return entries, "rate_limited"
   end

   local base_url = get_base_url()

   for first = 1, #missing, MAX_BULK_DOMAINS do
      local rc = ntop.httpPost(base_url .. "/summary/bulk",
         json.encode({ domains = { table.unpack(missing, first, math.min(first + MAX_BULK_DOMAINS - 1, #missing)) }, favicon = "url" }),
         { timeout = HTTP_TIMEOUT_SEC, return_content = true, x_api_key = ntop.getPref(PREF_API_KEY),
           extra_header = "Content-Type: application/json" })
      local answer = type(rc) == "table" and rc.RESPONSE_CODE == 200 and json.decode(rc.CONTENT) or nil

      if answer == nil then
         return entries, "unavailable"
      end

      for _, entry in ipairs(answer.results or {}) do
         if entry.favicon_url then
            entry.favicon_url = base_url .. entry.favicon_url
         end

         entries[entry.domain] = entry
         ntop.setCache(CACHE_PREFIX .. "summary." .. entry.domain, json.encode(entry),
            PENDING_STATUSES[entry.status] and CACHE_TTL.summary_pending or CACHE_TTL.summary)
      end
   end

   return entries
end

-- Category and favicon of a domain (tables)
function mosaic.classify(domain)
   return get_public("/classify/%s", domain)
end

function mosaic.favicon(domain)
   return get_public("/favicon/%s", domain)
end

-- TLS of a public server: negotiated group, post-quantum support, cipher and certificate
function mosaic.tls_host(ip, port, sni)
   if not mosaic.is_public_target(ip) then
      return nil, "not_public"
   end

   local path = string.format("/tls/host?ip=%s&port=%d", ip, port)

   if sni and mosaic.is_public_target(sni) then
      path = path .. "&sni=" .. sni
   end

   return get(path)
end

-- Domains and certificates sharing infrastructure with a domain (multi-hop graph)
function mosaic.graph(domain)
   return get_public("/graph/%s?depth=1", domain)
end

-- ##############################################

return mosaic
