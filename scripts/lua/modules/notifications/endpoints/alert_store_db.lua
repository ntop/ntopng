--
-- (C) 2021 - ntop.org
--

local dirs = ntop.getDirs()

package.path = dirs.installdir .. "/scripts/lua/modules/alert_store/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/alert_keys/?.lua;" .. package.path

require "lua_utils"
local alerts_api = require "alerts_api"
local alert_consts = require "alert_consts"
local other_alert_keys = require "other_alert_keys"
local alert_entities = require "alert_entities"
local base_alert_store = require "alert_store"

local alert_store_db = {
   name = "DataBase",
   builtin = true, -- Whether this endpoint can be configured from the UI. Disabled for the builtin alert store

   endpoint_params = {
      -- No params, alert store is builtin
   },
   endpoint_template = {
      script_key = "alert_store_db",
      template_name = "alert_store_db_endpoint.template"
   },
   recipient_params = {
   },
   recipient_template = {
      script_key = "alert_store_db",
      template_name = "alert_store_db_recipient.template"
   },
}

alert_store_db.EXPORT_FREQUENCY = 1
alert_store_db.prio = 400

-- ##############################################

local function recipient2sendMessageSettings(recipient)
   local settings = {
      -- builtin
  }

   return settings
end

local debugme = false

-- ##############################################

-- Cache alert store to avoid always allocating new instances
local cached_alert_store = {}

local function get_alert_store(entity_id)
   local alert_entity = alert_consts.alertEntityById(entity_id)
   if not alert_entity then
      return nil
   end

   local alert_store_name = alert_entity.alert_store_name
   if not cached_alert_store[alert_store_name] then
      local alert_store = require(alert_store_name.."_alert_store").new()
      cached_alert_store[alert_store_name] = alert_store
   end

   return cached_alert_store[alert_store_name]
end

-- ##############################################

-- Issue manager (Enterprise XXL+): groups the alerts into issues, nil if not available.
-- Used only while the issues are enabled (preference, ntop.issuesIsEnabled)
local issue_manager = nil
local last_issue_error = 0

if ntop.isEnterpriseXXL and ntop.isEnterpriseXXL() then
   package.path = dirs.installdir .. "/pro/scripts/lua/modules/issues/?.lua;" .. package.path
   issue_manager = require "issue_manager"
end

-- @brief Call an issue manager function: errors must not prevent alerts from being stored
local function call_issue_manager(fn, ...)
   local ok, err = pcall(fn, ...)

   if not ok and (os.time() - last_issue_error >= 60) then
      traceError(TRACE_ERROR, TRACE_CONSOLE, "Issue manager error: " .. tostring(err))
      last_issue_error = os.time()
   end
end

-- ##############################################

-- @brief Stores one dequeued alert (a module function, not a closure created for each alert)
-- @param transactions ifid -> true if the SQLite transaction is open, false if BEGIN failed
-- @return true if delivered to an alert store
local function store_alert(json_message, transactions, use_transactions, issues_on)
   local alert = ntop.jsonDecode(json_message)
   if alert then
      local alert_store = get_alert_store(alert.entity_id)
      if alert_store then
         local ifid = alert.ifid or 0

         interface.select(string.format("%d", ifid))

         if use_transactions and (transactions[ifid] == nil) then
            transactions[ifid] = interface.alert_store_write("BEGIN", ifid)
         end

         if issues_on then
            -- Sets alert.issue_id, stored with the alert
            call_issue_manager(issue_manager.process, alert, json_message)
         end

         if alert.action == "engage" then
            -- Add to the in-memory table (in addition to the C++ data structures)
            alert_store:insert_engaged(alert)

         else -- alert.action == "release"
            -- Remove from the in-memory table if previously engaged
            if alert.alert_id ~= 4 then -- Not alert_entity_flow (historical only)
               alert_store:delete_engaged(alert)
            end

            -- Add to the historical table
            alert_store:insert(alert)

            if(debugme) then io.write("Stored alert in alert.entity_id "..alert.entity_id) end
         end

         return true

      else
         if(debugme) then io.write("Unable to find alert.entity_id "..alert.entity_id) end
      end
   end

   return false
end

-- ##############################################

function alert_store_db.dequeueRecipientAlerts(recipient, budget)
   local more_available = true
   local budget_used = 0

   local success = true
   local error_message = nil
   local delivered = 0
   local discarded = 0
   local failures = 0
   -- Issues preference (read once per call: changes apply at the next one)
   local issues_on = (issue_manager ~= nil) and ntop.issuesIsEnabled()
   -- SQLite only (ClickHouse has no transactions): one transaction per interface
   -- database for each batch, instead of one (with its fsync) per alert
   local use_transactions = not ntop.isClickHouseEnabled()

   -- Now also check for alerts pushed by checks from Lua
   -- Dequeue alerts up to budget
   -- Note: in this case budget is the number of alert_store_db alerts to insert into the queue
   while budget_used <= budget and more_available do
      local notifications = {}

      for i=1, budget do
         local notification = ntop.recipient_dequeue(recipient.recipient_id)

         if(debugme) then tprint(notification) end
         
         if notification then
            notifications[#notifications + 1] = notification.alert
         else
            break
         end
      end

      if not notifications or #notifications == 0 then
         more_available = false
         break
      end

      -- ifid -> true if the transaction is open, false if BEGIN failed
      local transactions = {}

      base_alert_store.begin_batch()

      for _, json_message in ipairs(notifications) do
         -- The notifications are already out of the queue: a failure with one of them must not
         -- discard the ones that follow
         local ok, res = pcall(store_alert, json_message, transactions, use_transactions, issues_on)

         if not ok then
            failures = failures + 1
            traceError(TRACE_ERROR, TRACE_CONSOLE, "Failure storing alert: " .. tostring(res))
         elseif res then
            delivered = delivered + 1
         end
      end

      -- Outside of the pcall: always reached
      base_alert_store.end_batch()

      for ifid, open in pairs(transactions) do
         if open then interface.alert_store_write("COMMIT", ifid) end
      end

      -- Remove the processed messages from the queue
      budget_used = budget_used + #notifications
   end

 ::done::
   if issues_on then
      call_issue_manager(issue_manager.flush)
   elseif issue_manager and ntop.issuesIsLoaded() then
      -- Issues just disabled: write the pending changes and free the memory
      call_issue_manager(issue_manager.unload)
   end

   return {
      success = success,
      error_message = error_message,
      delivered = delivered,
      discarded = discarded,
      failures  = failures,
      more_available = more_available,
  }
end

-- ##############################################

function alert_store_db.runTest(recipient)
  local alert_store = get_alert_store(alert_entities.system.entity_id)

  local dummy_alert = {
    alert_id = other_alert_keys.alert_test,
    tstamp = os.time(),
    tstamp_end = os.time(),
    score = 100,
    entity_val = "",
    granularity = 0,
    json = "{}",
    require_attention = true
  }

  local success = alert_store:insert(dummy_alert)

  local msg
  if success then
    msg = i18n("alert_messages.database_test_success")
  else
    msg = i18n("alert_messages.database_test_failure")
  end

  return success, msg
end

-- ##############################################

return alert_store_db
