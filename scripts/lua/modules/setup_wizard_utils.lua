--
-- (C) 2026 - ntop.org
--
-- Setup Wizard: state kept in Redis and read/write of the ntopng configuration file
-- (the options that need a restart: -i -m -F).
--

local json = require "dkjson"
require "ntop_utils" -- isEmptyString()

local setup_wizard_utils = {}

local STATE_KEY = "ntopng.prefs.setup_wizard.state"
local DEFAULT_CONF_PATH = "/etc/ntopng/ntopng.conf"
local WIZARD_MARKER = "# Written by the Setup Wizard"

-- Short option of the configuration file for every wizard field
local CONF_OPTIONS = {
   interfaces = { short = "i", long = "interface" },
   local_networks = { short = "m", long = "local-networks" },
   dump_flows = { short = "F", long = "dump-flows" },
}

local CONF_FIELDS_ORDER = { "interfaces", "local_networks", "dump_flows" }

-- Preferences applied at runtime (no restart): wizard field -> Redis key, default and accepted values
setup_wizard_utils.RUNTIME_PREFS = {
   timeseries_driver = { redis_key = "ntopng.prefs.timeseries_driver", default = "rrd", values = { "rrd", "clickhouse" } },
}

function setup_wizard_utils.isValidRuntimeValue(definition, value)
   if definition.values then
      for _, accepted in ipairs(definition.values) do
         if accepted == value then
            return true
         end
      end

      return false
   end

   local number = tonumber(value)

   return number ~= nil and number == math.floor(number) and number >= definition.range[1] and number <= definition.range[2]
end

function setup_wizard_utils.getRuntimePrefs()
   local prefs = {}

   for field, definition in pairs(setup_wizard_utils.RUNTIME_PREFS) do
      local value = ntop.getPref(definition.redis_key)

      prefs[field] = isEmptyString(value) and definition.default or value
   end

   return prefs
end

-- ##############################################

function setup_wizard_utils.getState()
   local state = json.decode(ntop.getPref(STATE_KEY) or "") or {}

   state.steps = state.steps or {}
   state.finished = state.finished == true

   return state
end

function setup_wizard_utils.setStepStatus(step_id, status)
   local state = setup_wizard_utils.getState()

   state.steps[step_id] = status
   ntop.setPref(STATE_KEY, json.encode(state))
end

function setup_wizard_utils.setFinished()
   local state = setup_wizard_utils.getState()

   state.finished = true
   ntop.setPref(STATE_KEY, json.encode(state))
end

-- Forgets the steps done (Preferences > Demo Tours > Reset), the wizard does not open again by itself
function setup_wizard_utils.resetState()
   ntop.setPref(STATE_KEY, json.encode({ steps = {}, finished = false }))
end

-- The wizard opens by itself at the first login of an administrator until it is finished or skipped
function setup_wizard_utils.mustRun()
   if ntop.isWindows() or not isEmptyString(ntop.getPref(STATE_KEY)) then
      return false
   end

   -- Something is already set up (configuration file edited by hand): nothing to ask
   for _, is_configured in pairs(setup_wizard_utils.getConfigured(setup_wizard_utils.readConf())) do
      if is_configured then
         return false
      end
   end

   return true
end

-- Steps of the wizard whose options are already in the configuration file: the wizard skips them.
-- An interface like tcp://... or kafka://... is the endpoint of an nProbe, the others are ntopng interfaces.
function setup_wizard_utils.getConfigured(conf)
   local configured = { interfaces = false, nprobe = false }

   for _, name in ipairs(conf.values.interfaces or {}) do
      configured[name:find("^%a+://") and "nprobe" or "interfaces"] = true
   end

   configured.local_networks = not isEmptyString(conf.values.local_networks)
   -- ClickHouse can also be enabled by the command line, not only by the file
   configured.flows_dump = not isEmptyString(conf.values.dump_flows) or ntop.isClickHouseEnabled()

   return configured
end

-- ##############################################

function setup_wizard_utils.getConfPath()
   local config_file = ntop.getPrefs().config_file

   if not isEmptyString(config_file) then
      return config_file
   end

   return DEFAULT_CONF_PATH
end

local function readLines(path)
   local file = io.open(path, "r")

   if not file then
      return nil
   end

   local lines = {}

   for line in file:lines() do
      lines[#lines + 1] = line
   end

   file:close()

   return lines
end

-- Returns the option (key of CONF_OPTIONS) and the value of an active line, nil for comments and other lines
local function parseLine(line)
   local trimmed = line:match("^%s*(.-)%s*$")
   local name, value = trimmed:match("^%-%-?([%w%-]+)=(.*)$")

   if not name then
      return nil
   end

   for field, option in pairs(CONF_OPTIONS) do
      if name == option.short or name == option.long then
         return field, value
      end
   end

   return nil
end

function setup_wizard_utils.readConf()
   local path = setup_wizard_utils.getConfPath()
   local lines = readLines(path)
   local values = { interfaces = {} }

   for _, line in ipairs(lines or {}) do
      local field, value = parseLine(line)

      if field == "interfaces" then
         values.interfaces[#values.interfaces + 1] = value
      elseif field then
         values[field] = value
      end
   end

   return {
      path = path,
      exists = lines ~= nil,
      values = values,
      -- The file is rewritten through a temporary file in the same directory
      writable = lines ~= nil and setup_wizard_utils.isWritable(path),
   }
end

function setup_wizard_utils.isWritable(path)
   local dir = path:match("^(.*)/[^/]*$") or "."
   local probe_path = dir .. "/.ntopng_setup_wizard_probe"
   local probe = io.open(probe_path, "w")

   if not probe then
      return false
   end

   probe:close()
   os.remove(probe_path)

   return true
end

-- Rewrites the options present in values: their active lines are removed and the new values are
-- appended in a block at the end of the file. Comments and every other option are kept.
-- values: { interfaces = {"eth0", ...}, local_networks = "...", ... }, an empty value removes the option.
function setup_wizard_utils.writeConf(values)
   local path = setup_wizard_utils.getConfPath()
   local lines = readLines(path)

   if not lines then
      return false, "conf_not_found"
   end

   local kept = {}

   for _, line in ipairs(lines) do
      local field = parseLine(line)

      if line ~= WIZARD_MARKER and not (field and values[field] ~= nil) then
         kept[#kept + 1] = line
      end
   end

   -- Keep the original once
   local backup_path = path .. ".wizard.bak"

   if not ntop.exists(backup_path) then
      local backup = io.open(backup_path, "w")

      if backup then
         backup:write(table.concat(lines, "\n"), "\n")
         backup:close()
      end
   end

   local block = {}

   for _, field in ipairs(CONF_FIELDS_ORDER) do
      local value = values[field]
      local short = CONF_OPTIONS[field].short

      if field == "interfaces" then
         for _, interface_name in ipairs(value or {}) do
            block[#block + 1] = string.format("-%s=%s", short, interface_name)
         end
      elseif not isEmptyString(value) then
         block[#block + 1] = string.format("-%s=%s", short, value)
      end
   end

   if #block > 0 then
      kept[#kept + 1] = WIZARD_MARKER

      for _, line in ipairs(block) do
         kept[#kept + 1] = line
      end
   end

   local temp_path = path .. ".wizard.tmp"
   local temp_file = io.open(temp_path, "w")

   if not temp_file then
      return false, "conf_not_writable"
   end

   temp_file:write(table.concat(kept, "\n"), "\n")
   temp_file:close()

   if not os.rename(temp_path, path) then
      os.remove(temp_path)
      return false, "conf_not_writable"
   end

   return true
end

return setup_wizard_utils
