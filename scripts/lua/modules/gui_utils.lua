--
-- (C) 2014-26 - ntop.org
--
--

-- IMPORTANT: keep this file without require, otherwise it might cause circular dependencies
-- ##############################################

-- Constants and helpers are created once, not at every call (these functions are called for every cell of the tables)
local noHtmlEntityMap = {
   lt = "<",
   gt = ">",
   amp = "&",
   quot = '"',
   apos = "'"
}

local function noHtmlEntitySwap(orig, n, s)
   local code = (n == "#" and tonumber(s, 10)) or (n == "#x" and tonumber(s, 16))

   if code then
      -- Printable ASCII only: the text may include strings of the monitored traffic, and a
      -- decoded control character (e.g. &#10;) would add lines to the notification of an alert.
      -- NOTE: string.char() also raises an error with values that do not fit a byte
      return (code >= 32 and code <= 126) and string.char(code) or orig
   end

   return (n == '' and noHtmlEntityMap[s]) or orig
end

-- Finds the tag whose head (e.g. "<a ", "</a>", "<") matches the pattern: it ends at the first '>' after the head
local function findTag(str, head, init)
   local first, last = string.find(str, head, init)

   return first, last and string.find(str, ">", last, true)
end

-- Same as str:gsub(open .. ".->(.-)" .. close .. ".->", "%1") in linear time: with no closing tag the pattern
-- backtracks into both ".-", with a time cubic in the length (minutes for a few KB of "<><>..." in an alert).
-- With blanks_before also the blanks before the opening tag are dropped, as with "%s*" .. open
local function stripTags(str, open, close, blanks_before)
   local chunks, pos = {}, 1

   while true do
      local open_first, open_last = findTag(str, open, pos)
      if not open_last then
         break
      end

      local close_first, close_last = findTag(str, close, open_last + 1)
      if not close_last then
         break
      end

      if blanks_before then
         while open_first > pos and string.find(str, "^%s", open_first - 1) do
            open_first = open_first - 1
         end
      end

      chunks[#chunks + 1] = string.sub(str, pos, open_first - 1)
      chunks[#chunks + 1] = string.sub(str, open_last + 1, close_first - 1)
      pos = close_last + 1
   end

   if pos == 1 then
      return str
   end

   chunks[#chunks + 1] = string.sub(str, pos)

   return table.concat(chunks)
end

function noHtml(s)
   if s == nil then
       return nil
   end

   -- callers may pass numbers (e.g. formatSNMPInterface returns the bare index when there is no name)
   local cleaned = tostring(s)

   -- Most of the values have no tags
   if string.find(cleaned, "<", 1, true) then
      cleaned = stripTags(cleaned, "<[aA] ", "</[aA]>")
      cleaned = stripTags(cleaned, "<abbr ", "</abbr>")
      cleaned = stripTags(cleaned, "<span ", "</span>")
      cleaned = stripTags(cleaned, "<button ", "</button>")
      cleaned = stripTags(cleaned, "<[iI]", "</[iI]>", true)
      cleaned = stripTags(cleaned, "<", "</") -- note: keep as last as this does not handle nested tags
   end

   -- The frontier trims the trailing blanks at once: "(.-)%s*$" would try again from each character
   cleaned = cleaned:gsub("^%s+", ""):gsub("%f[%s]%s+$", ""):gsub('&nbsp;', " ")

   return (string.gsub(cleaned, '(&(#?x?)([%d%a]+);)', noHtmlEntitySwap))
end

-- ##############################################

-- @brief Encode the HTML entities in a string.
--        Useful when printing dissected data which may result in XSS
--        e.g., curl -u admin:admin1 "http://devel:3000/</a><script>alert(1);</script><a>"
-- @param s The string to escape.
-- @return The string with HTML entities properly escaped
local safeHtmlReplacements = {
   ["&"] = "&amp;",
   ["<"] = "&lt;",
   [">"] = "&gt;",
   ['"'] = "&quot;",
   ["'"] = "&#39;",
   ["/"] = "&#47;"
}

function safeHtml(s)
   if not s then
      return ''
   end

   local ret = string.gsub(s, "[\">/<'&]", safeHtmlReplacements)

   return ret
end

-- ##############################################

local score_to_severity_cache = {}

function map_score_to_severity(score)
   score = score or 0

   local severity = score_to_severity_cache[score]

   if severity == nil then
      severity = ntop.mapScoreToSeverity(score)
      score_to_severity_cache[score] = severity
   end

   return severity
end

