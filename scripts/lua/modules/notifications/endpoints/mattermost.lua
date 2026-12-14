require "lua_utils"
local json = require "dkjson"
local alert_utils = require "alert_utils"
local format_utils = require "format_utils"

local endpoint_key = "mattermost"

local mattermost = {
  name = "Mattermost",
  endpoint_params = {
    -- Define here the endpoint parameters used in the endpoint GUI
    { param_name = "mattermost_url" },
    { param_name = "mattermost_token" },
  },
  endpoint_template = {
    script_key = endpoint_key, -- Unique string key
    template_name = "mattermost_endpoint.template"
  },
  recipient_params = {
    { param_name = "mattermost_channelname" }
  },
  recipient_template = {
    script_key = endpoint_key,
    template_name = "mattermost_recipient.template"
  }
}

-- dequeueRecipientAlerts will be invoked every 60 seconds
mattermost.EXPORT_FREQUENCY = 60
mattermost.prio = 500

-- ##############################################

local function readSettings(recipient)
  local settings = {
    -- Endpoint
    url = recipient.endpoint_conf.mattermost_url,
    mattermost_token = recipient.endpoint_conf.mattermost_token,           -- this information is coming from the endpoint configuration recipient.endpoint_conf.
    -- Recipient
    mattermost_channel = recipient.recipient_params
    .mattermost_channelname                                                -- (**) this information is coming from the recipient configuration recipient.recipient_params.
  }
  return settings
end

-- ##############################################

function mattermost.isAvailable()
  -- ntop.httpPost is not available on some platforms (e.g. Windows),
  -- so on such platforms this endpoint should be disabled.
  return (ntop.postHTTPJsonData ~= nil)
end

-- ##############################################

-- This is a custom function defined public with the purpose of allowing
-- other code to call it.
function mattermost.sendMattermost(message_body, settings)
  local rc = false
  local retry_attempts = 3

  if (isEmptyString(settings.mattermost_channel) or isEmptyString(settings.mattermost_token) or isEmptyString(settings.url))
  then
    return rc
  end

  while retry_attempts > 0 do
    local msg = message_body
    local body = json.encode({ channel_id = settings.mattermost_channel, message = msg })
    if (body ~= nil)
    then
      -- Only if a custom alert is thrown this script will be run
      local post_rc = ntop.postHTTPJsonData("", "", settings.url, body, nil, settings.mattermost_token)
      if post_rc
      then
        -- Success
        rc = true
        break
      end

      retry_attempts = retry_attempts - 1
    end
  end


  return rc
end

-- ##############################################

-- @brief Escapes a plain text for the message of a Mattermost post.
--        Mattermost renders the message as Markdown and notifies the users
--        mentioned in it, and alerts include strings of the monitored traffic
--        (URLs, host names, user names, ...): unescaped, a [label](http://url),
--        an image, a heading or a table in them would be rendered, and @channel,
--        @all, @here or @user would notify the members of the channel.
--        Mentions have no escape: a zero width space after the '@' defuses them.
--        '_' is left alone: it can only emphasise, and a '\' would break the
--        URLs ntopng puts in its own messages (e.g. the active scan report).
local function escapeMattermostText(text)
  text = string.gsub(text, "[\\`*%[%]#~|]", "\\%0")

  return (string.gsub(text, "@", "@\u{200B}"))
end

-- ##############################################

local function formatMattermostMessage(alert)
  local msg = format_utils.formatMessage(alert,
    { nohtml = true, add_cr = true, no_bracket_around_date = true, emoji = true, show_entity = true })

  return (escapeMattermostText(msg))
end

-- The function in charge of dequeuing alerts. Some code is boilerplate and
-- can be copied to new endpoints.
function mattermost.dequeueRecipientAlerts(recipient, budget)
  local start_time = os.time()
  local sent = 0
  local more_available = true

  local budget_used = 0
  local max_alerts_per_request = 1 -- collapse up to X alerts per request
  local settings = readSettings(recipient)

  local success = true
  local error_message = nil
  local delivered = 0
  local discarded = 0
  local failures = 0

  -- Dequeue alerts up to budget x max_alerts_per_request
  -- Note: in this case budget is the number of email to send
  while budget_used <= budget and more_available do
    local diff = os.time() - start_time
    if diff >= 5 then
      break
    end

    -- Dequeue max_alerts_per_request notifications
    local notifications = {}
    local i = 0
    while i < max_alerts_per_request do
      local notification = ntop.recipient_dequeue(recipient.recipient_id)
      if notification then
        notifications[#notifications + 1] = notification.alert
        i = i + 1
      else
        break
      end
    end

    if #notifications == 0 then
      more_available = false
      break
    end

    local alerts = {}

    for _, json_message in ipairs(notifications) do
      alerts[#alerts + 1] = formatMattermostMessage(json.decode(json_message))
    end

    local res, msg = mattermost.sendMattermost(table.concat(alerts, "\n"), settings)
    if not res then
      success = false
      error_message = msg or "Unable to send alerts to the mattermost"
      failures = failures + #notifications
      goto done
    else
      delivered = delivered + #notifications
    end

    -- Remove the processed messages from the queue
    budget_used = budget_used + #notifications
    sent = sent + 1
  end

 ::done::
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

return mattermost
