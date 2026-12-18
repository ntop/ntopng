--
-- (C) 2013-26 - ntop.org
--
-- Builds the indexes that the nAnalyst tools find_page and explain_alert search, from the user guide:
--   httpdocs/ai_knowledge/pages.json   one entry for each page of doc/src/ui_guide (menu path, URL, license, sections)
--   httpdocs/ai_knowledge/alerts.json  one entry for each check of doc/src/checks_guide (what it is, when it triggers)
-- Run from the ntopng root (autogen.sh does it): lua5.4 tools/build_ai_docs_index.lua

package.path = "scripts/lua/modules/?.lua;" .. package.path
local json = require("dkjson")

local DOC_DIR       = "doc/src"
local OUTPUT_DIR    = "httpdocs/ai_knowledge"
local MAX_TRIGGERS  = 8
local MAX_TEXT      = 600
local CHECK_FILES   = { "flow", "host", "interface", "network", "snmp", "system", "syslog", "as", "active_monitoring" }

local function read_file(path)
   local file = io.open(path, "r")
   if not file then return nil end
   local text = file:read("a")
   file:close()
   return text
end

local function list_files(directory)
   local files = {}
   local pipe = io.popen("find '" .. directory .. "' -name '*.md' -type f | sort")
   for path in pipe:lines() do files[#files + 1] = path end
   pipe:close()
   return files
end

-- Plain text of a Markdown fragment: no links, bold or code marks
local function plain(text)
   text = text:gsub("%[([^%]]*)%]%([^%)]*%)", "%1")
   text = text:gsub("[`*]", "")
   text = text:gsub("%s+", " ")
   return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function cut(text)
   if #text <= MAX_TEXT then return text end
   return text:sub(1, MAX_TEXT):gsub("%s+%S*$", "") .. "..."
end

-- The value of a "key: "value"" line of the front matter
local function front_matter(text, key)
   local header = text:match("^%-%-%-\n(.-)\n%-%-%-") or ""
   return header:match(key .. ': *"(.-)" *\n') or header:match(key .. ': *"(.-)" *$')
end

-- The tabs of a page: `tab_param: page` and `tabs: ["id|Label", ...]` in the front matter, written by
-- pro/.claude/scripts/doc-tabs.mjs from the routes of the GUI
local function front_matter_tabs(text)
   local header = text:match("^%-%-%-\n(.-)\n%-%-%-") or ""
   local tabs, labels = {}, {}

   for item in (header:match("\ntabs: %[(.-)%]") or ""):gmatch('"([^"]+)"') do
      local id, label = item:match("^([^|]+)|(.+)$")
      if id then
         tabs[#tabs + 1] = { id = id, label = label }
         labels[#labels + 1] = label
      end
   end

   return header:match("\ntab_param: *(%S+)") or "page", tabs, labels
end

-- The filters of a page, "name|Label|extra|tabs": extra is the list of operators or of "value=Label" options
local function front_matter_filters(text)
   local header = text:match("^%-%-%-\n(.-)\n%-%-%-") or ""
   local filters = {}

   for item in ((header .. "\n"):match("\nfilters: %[(.-)%]\n") or ""):gmatch('"([^"]+)"') do
      local name, label, extra, tabs = item:match("^([^|]*)|([^|]*)|([^|]*)|?(.*)$")
      if name then
         local filter = { name = name, label = label, tabs = tabs ~= "" and tabs or nil }
         if extra:find("=", 1, true) then
            filter.values = extra:gsub(";", ", ")
         elseif extra ~= "" then
            filter.operators = extra
         end
         filters[#filters + 1] = filter
      end
   end

   return header:match("\nfilter_syntax: *(%S+)"), filters
end

-- The row "| **Name** | value |" of the table at the top of a page
local function table_row(text, name)
   return text:match("\n|%s*%*%*" .. name .. "%*%*%s*|%s*(.-)%s*|%s*\n")
end

-- ##############################################
-- Pages

local function index_pages()
   local pages = {}

   for _, path in ipairs(list_files(DOC_DIR .. "/ui_guide")) do
      local text = read_file(path)
      local url = text and table_row(text, "URL")
      url = url and url:match("`([^`]+)`")

      if url and not path:match("/index%.md$") then
         local headings = {}
         for level, heading in text:gmatch("\n(##+) ([^\n]+)") do
            if #level <= 3 then headings[#headings + 1] = plain((heading:gsub("%s*{#[^}]*}%s*$", ""))) end
         end

         local tab_param, tabs, tab_labels = front_matter_tabs(text)
         local filter_syntax, filters = front_matter_filters(text)

         pages[#pages + 1] = {
            tab_param    = tab_param,
            tabs         = tabs,
            tab_labels   = tab_labels,
            filter_syntax = filter_syntax,
            filters      = filters,
            title        = plain((text:match("\n# ([^\n]+)") or ""):gsub("%s*{#[^}]*}%s*$", "")),
            description  = front_matter(text, "description") or "",
            menu         = plain(table_row(text, "Menu") or ""),
            url          = url,
            license      = plain(table_row(text, "License") or ""),
            requirements = plain(table_row(text, "Requirements") or ""),
            sections     = headings,
            doc          = path:gsub("^" .. DOC_DIR, ""),
         }
      end
   end

   return pages
end

-- ##############################################
-- Checks: "### Title {#key}", a table (Category | Default | License | Interfaces), the description,
-- "**Triggered when:**" with bullets, "**Configure:**"

local function index_checks()
   local checks = {}

   for _, category in ipairs(CHECK_FILES) do
      local path = DOC_DIR .. "/checks_guide/" .. category .. ".md"
      local text = read_file(path)

      if text then
         local position = 1
         while true do
            local start, header_end, title, key = text:find("\n### ([^\n]-)%s*{#([^}]+)}[^\n]*\n", position)
            if not start then break end
            local next_start = text:find("\n##+ ", header_end) or (#text + 1)
            local body = text:sub(header_end + 1, next_start - 1)
            position = next_start

            local row = body:match("|%-%-%-[^\n]*\n(|[^\n]+|)")
            local cells = {}
            for cell in (row or ""):gmatch("([^|]+)") do cells[#cells + 1] = cell end

            local description = body:gsub("^.-|%-%-%-[^\n]*\n|[^\n]+|\n", "", 1):match("^%s*(.-)\n\n") or ""
            local triggers = {}
            local trigger_block = body:match("%*%*Triggered when:%*%*\n(.-)\n\n") or body:match("%*%*Triggered when:%*%*\n(.*)$") or ""
            for item in trigger_block:gmatch("\n?%- ([^\n]+)") do
               if #triggers < MAX_TRIGGERS then triggers[#triggers + 1] = cut(plain(item)) end
            end

            checks[#checks + 1] = {
               key         = key,
               title       = plain(title),
               kind        = category,
               group       = plain(cells[1] or ""),
               default     = plain(cells[2] or ""),
               license     = plain(cells[3] or ""),
               interfaces  = plain(cells[4] or ""),
               description = cut(plain(description)),
               triggers    = triggers,
               configure   = cut(plain(body:match("%*%*Configure:%*%*%s*([^\n]+)") or "")),
               doc         = "/checks_guide/" .. category .. ".md#" .. key,
            }
         end
      end
   end

   return checks
end

-- ##############################################

local function write_json(name, entries)
   os.execute("mkdir -p '" .. OUTPUT_DIR .. "'")
   local file = assert(io.open(OUTPUT_DIR .. "/" .. name, "w"))
   file:write(json.encode(entries))
   file:close()
   print(string.format("%s: %d entries", name, #entries))
end

if not read_file(DOC_DIR .. "/ui_guide/index.md") then
   print("build_ai_docs_index: no " .. DOC_DIR .. ", the nAnalyst indexes are not generated")
   os.exit(0)
end

write_json("pages.json", index_pages())
write_json("alerts.json", index_checks())
