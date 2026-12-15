--
-- (C) 2026 - ntop.org
--
-- Example custom flow script: copy it to /etc/ntopng/custom_checks/flows/ and adapt it.
--
-- Alert when a device of a proprietary protocol is accessed too often (e.g. a register or
-- command polled much faster than the application does).
-- ntopng cannot read the payload of collected flows: an nProbe plugin counts the requests and
-- exports the total of the flow, ntopng gives it to the script in flow.json_info().
-- PROP_NUM_REQUESTS is a placeholder: use the name exported by your plugin
-- (print them once with: for k, v in pairs(flow.json_info()) do print(k, v) end).
--

-- Requests allowed per device per minute, from all its clients
local MAX_PER_MINUTE = 600

-- Per flow: the request total already counted (the plugin exports totals since the flow
-- start), removed when not updated for 10 minutes (the flow is gone)
local seen = {}
local calls = 0

local function forget_old_flows(now)
  for k, v in pairs(seen) do
    if now - v.when > 600 then seen[k] = nil end
  end
end

return {
  title = "Proprietary protocol access rate",
  score = 100,
  hooks = { "periodic", "end" },
  -- The protocol port and the network of the devices
  filter = { srv_port = 20000, l4_proto = "TCP", ip = "10.10.0.0/16" },

  check = function(flow)
    local total = tonumber(flow.json_info()["PROP_NUM_REQUESTS"])
    if not total then return end

    local now = os.time()
    local flow_key = flow.cli() .. ":" .. flow.cli_port() .. "-" .. flow.srv() .. ":" .. flow.srv_port()
    local delta = total - (seen[flow_key] and seen[flow_key].total or 0)

    calls = calls + 1
    if calls % 1000 == 0 then forget_old_flows(now) end
    seen[flow_key] = { total = total, when = now }

    if delta > 0 then
      local requests = counter.inc(flow.srv(), 60, delta)

      if requests > MAX_PER_MINUTE then
        flow.triggerAlert(string.format("%d requests in the last minute to %s (max %d)",
                                        requests, flow.srv(), MAX_PER_MINUTE))
      end
    end
  end,
}
