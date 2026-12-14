--
-- (C) 2021-26 - ntop.org
--
-- Module to keep things in common across alert_store of various type
local dirs = ntop.getDirs()

-- Import the classes library.
local classes = require "classes"
require "lua_utils"
local json = require "dkjson"
local format_utils = require "format_utils"
local alert_consts = require "alert_consts"
local alert_utils = require "alert_utils"
local alert_severities = require "alert_severities"
local flowfilter_utils = require "flowfilter_utils"
local alert_entities = require "alert_entities"
local alert_category_utils = require "alert_category_utils"
local os_utils = require("os_utils")
local tag_badge_utils = require "tag_badge_utils"
local rest_utils = require "rest_utils"

-- ##############################################

local alert_store = classes.class()

-- ##############################################

local EARLIEST_AVAILABLE_EPOCH_CACHE_KEY = "ntopng.cache.alerts.ifid_%d.table_%s.status_%d.earliest_available_epoch"

-- Default number of time slots to be returned when aggregating by time
local NUM_TIME_SLOTS = 31
local TOP_LIMIT = 10
-- Alert timestamps are stored as 32 bit unsigned integers (e.g. DateTime in ClickHouse)
local MAX_EPOCH = 0xFFFFFFFF

-- Max length (bytes) of the user label stored with each acknowledged alert
-- (same limit as the label input of the acknowledge dialogs)
local MAX_USER_LABEL_LEN = 255

local CSV_SEPARATOR = "|"

-- Max number of comma-separated values of a filter
local MAX_FILTER_VALUES = 512
local ntop_http_prefix = ntop.getHttpPrefix()
local ntop_is_enterprise_l = (ntop.isEnterpriseL and ntop.isEnterpriseL()) or false
local ntop_clickhouse_enabled = ntop.isClickHouseEnabled()


-- ##############################################

function alert_store:init(args)
    self._group_by = nil
    self._top_limit = TOP_LIMIT

    -- Note: _where contains conditions for the where clause.
    -- Example:
    -- {
    --   -- List of items
    --   'alert_id' = {
    --     all = {
    --       -- List of AND conditions
    --       {
    --         field = 'alert_id',
    --         op = 'neq',
    --         value = 1,
    --         value_type = 'number', -- default: string
    --         sql = 'alert_id = 1', -- special conditions only
    --       }
    --     },
    --     any = {
    --       -- List of OR conditions
    --     }
    --   }
    -- }
    self._where = {}

    -- tprint(debug.traceback())
end

-- ##############################################

-- Get the table name
function alert_store:get_table_name()
    return self._table_name
end

-- ##############################################

-- Get the table name for write operations (this may differ from the
-- tabel name (e.g. flows on clickhouse)
function alert_store:get_write_table_name()
    if self._write_table_name then
        return self._write_table_name
    else
        return self._table_name
    end
end

-- ##############################################

-- Get the table name for write operations for engaged alerts (in-memory)
function alert_store:get_engaged_write_table_name()
    if self._engaged_write_table_name then
        return self._engaged_write_table_name
    else
        return nil
    end
end

-- ##############################################

function alert_store:_escape(str)
    if not str then
        return ""
    end

    if type(str) ~= "string" then
        str = tostring(str)
    end

    if ntop_clickhouse_enabled then
        -- ClickHouse use backslash escaping, not quote doubling
        str = str:gsub("\\", "\\\\"):gsub("'", "\\'")
    else
        str = str:gsub("'", "''")
    end

    return str
end

-- ##############################################

-- @brief Build the (quoted) LIKE pattern matching the values that contain str.
--        The LIKE wildcards in str (% and _) are escaped to match them literally:
--        str comes from the user and a pattern full of wildcards is orders of
--        magnitude slower to evaluate on every row (with the alerts db locked)
function alert_store:_like_contains(str)
    if not str then
        str = ""
    end

    -- Escape the wildcards (and the escape character itself) first, then the string
    local literal = tostring(str):gsub("[\\%%_]", "\\%0")
    local pattern = string.format("'%%%s%%'", self:_escape(literal))

    if ntop_clickhouse_enabled then
        -- Backslash is already the escape character of LIKE in ClickHouse
        return pattern
    else
        return pattern .. " ESCAPE '\\'"
    end
end

-- ##############################################

-- @brief Check if the submitted fields are avalid (i.e., they are not injection attempts)
function alert_store:_valid_fields(fields)
    local f = fields:split(",") or {fields}

    for _, field in pairs(f) do
        -- only allow alphanumeric characters and underscores
        if not string.match(field, "^[%w_(*) ]+$") then
            traceError(TRACE_ERROR, TRACE_CONSOLE, string.format("Invalid field found in query [%s]",
                field:gsub('%W', '') --[[ prevent stored injections --]] ))
            return false
        end
    end

    return true
end

-- ##############################################

-- @brief Check if the submitted sort column is a valid column name (i.e., it is not an injection attempt)
--        NOTE: unlike _valid_fields, which also accepts the SQL functions used by the presets, only a
--        plain column name is allowed here as the value comes straight from the request
function alert_store:_valid_sort_column(sort_column)
    -- only allow alphanumeric characters and underscores
    if not string.match(sort_column, "^[%w_]+$") then
        traceError(TRACE_ERROR, TRACE_CONSOLE, string.format("Invalid sort column found in query [%s]",
            sort_column:gsub('%W', '') --[[ prevent stored injections --]] ))
        return false
    end

    return true
end

-- ##############################################

-- @brief Converts interface IDs into their database type
--       Normal interface IDs are untouched.
--       The system interface ID is converted from -1 to (u_int16_t)-1 to handle everything as unsigned integer
function alert_store:_convert_ifid(ifid)
    -- The system interface ID becomes (u_int16_t)-1
    return 0xFFFF & tonumber(ifid)
end

-- ##############################################

-- @brief Get current ifid
function alert_store:get_ifid()
    local ifid = (_GET and _GET["ifid"]) or interface.getId()
    ifid = tonumber(ifid)
    return ifid
end

-- ##############################################

-- @bridf convert ifid to db notation of ifid
function alert_store:ifid_2_db_ifid(ifid)
    -- The System Interface has the id -1 and in u_int16_t is 65535
    if ifid == getSystemInterfaceId() then
        -- The System Interface has the id -1 and in u_int16_t is 65535
        ifid = 65535
    end

    return ifid
end

-- ##############################################

-- @brief Check if alerts from all interfaces should be returned (lightview).
-- Note: only supported with ClickHouse where alerts from all interfaces are in the same database.
function alert_store:is_lightview()
    return ntop_clickhouse_enabled and isLightView() and
        (self:get_ifid() ~= tonumber(getSystemInterfaceId()))
end

-- ##############################################

-- @brief Get engaged alerts (in memory) for the selected interface, or for all interfaces in case of lightview
function alert_store:_get_engaged_alerts(entity_id_filter, entity_value_filter, alert_id_filter, severity_filter, role_filter)
    local alerts = {}

    if not self:is_lightview() then
        return interface.getEngagedAlerts(entity_id_filter, entity_value_filter, alert_id_filter, severity_filter, role_filter)
    end

    local cur_ifid = interface.getId()
    for ifid, _ in pairs(interface.getIfNames() or {}) do
        interface.select(ifid)
        local iface_alerts = interface.getEngagedAlerts(entity_id_filter, entity_value_filter, alert_id_filter, severity_filter, role_filter) or {}
        for _, alert in ipairs(iface_alerts) do
            alerts[#alerts + 1] = alert
        end
    end
    interface.select(tostring(cur_ifid))

    return alerts
end

-- ##############################################

-- @brief Return the alert family name
function alert_store:get_family()
    local family_name

    if self._alert_entity then
        family_name = self._alert_entity.alert_store_name
    end

    return family_name
end

-- ##############################################

function alert_store:_build_alert_status_condition(status, is_write)
    local status_field = 'alert_status'
    local require_attention_field = 'require_attention'
    
    status_field = self:get_column_name(status_field, is_write)
    require_attention_field = self:get_column_name(require_attention_field, is_write)

    if status == "any" then
        return nil
    elseif status == 'historical' then -- 'Require Attention' alerts - also include engaged
        -- Note: alert_status for engaged is always engaged, acknowledged (historical) is hidden in that case
        return string.format(" (%s = 1 AND NOT %s = %u) ",
            require_attention_field,
            status_field, alert_consts.alert_status.acknowledged.alert_status_id)
    else
        return string.format(" %s = %u ", status_field, alert_consts.alert_status[status].alert_status_id)
    end
end

-- ##############################################

-- @brief Add filters on status/tab (any, engaged, historical, or acknowledged)
-- @param status A status key (one of those enumerated in `alert_consts.alert_status`)
-- @return True if set is successful, false otherwise
function alert_store:add_status_filter(status, is_write)
    if not self._status then
        if not status then
            status = "historical" -- "require attention" by default
        end

        if alert_consts.alert_status[status] then
            self._status = alert_consts.alert_status[status].alert_status_id

            if status == "engaged" then
                -- Engaged alerts don't add a database filter as they are in-memory only
            else
                local alert_status_cond = self:_build_alert_status_condition(status, is_write)
                if alert_status_cond then
                    self:add_filter_condition_raw('alert_status', alert_status_cond)
                end
            end
        end

        return true
    end

    return false
end

-- ##############################################

-- @brief Return the indexed tstamp column
function alert_store:_get_tstamp_column_name()
    return "tstamp"
end

-- ##############################################

-- @brief Convert an epoch coming from the request to an integer in [0, MAX_EPOCH].
-- Epochs are used to compute and iterate the time slots: with huge floats
-- (e.g. 9.2e18) adding the slot width is a no-op and the loops never end
local function normalize_epoch(epoch)
    return math.floor(math.max(0, math.min(tonumber(epoch), MAX_EPOCH)))
end

-- ##############################################

-- @brief Add filters on time
-- @param epoch_begin The start timestamp
-- @param epoch_end The end timestamp
-- @return True if set is successful, false otherwise
function alert_store:add_time_filter(epoch_begin, epoch_end, is_write)
    if not self._epoch_begin and tonumber(epoch_begin) and tonumber(epoch_end) then

        self._epoch_begin = normalize_epoch(epoch_begin)
        self._epoch_end = normalize_epoch(epoch_end)

        local tstamp_column = self:_get_tstamp_column_name()

        local field = tstamp_column
        field = self:get_column_name(field, is_write)

        -- Time interval confition (epoch_begin, epoch_end)
        local time_interval_cond = string.format("(%s >= %u AND %s <= %u)",
                field, self._epoch_begin,
                field, self._epoch_end)

        if self._alert_entity ~= alert_entities.flow then
            -- Include engaged alerts triggered before epoch_begin
            local ext_time_interval_cond = string.format("(%s OR (%s >= %u AND %s < %u AND alert_status = %u))",
                time_interval_cond,
                -- Note: condition on tstamp >= 1 day before (avoid full db scan - see also CONST_MAX_ALERT_ENGAGE_TIME in C++)
                field, self._epoch_begin - (24*60*60),
                field, self._epoch_begin,
                alert_consts.alert_status.engaged.alert_status_id)
            time_interval_cond = ext_time_interval_cond
        end

        self:add_filter_condition_raw(tstamp_column, time_interval_cond)
    end

    return true
end

-- ##############################################

-- Get the 'real' field name (used by flow alerts where the flow table is a view
-- and we write to the real table which has different column names)
function alert_store:get_column_name(field, is_write)
    return field
end

-- ##############################################

function alert_store:build_sql_cond(cond, is_write)
    if cond.sql then
        return cond.sql -- special condition
    end

    local real_field = self:get_column_name(cond.field, is_write, cond.value)

    -- Special case: description
    if cond.field == "description" then
        real_field = 'json'
    end

    local sql_cond

    local sql_op = flowfilter_utils.flowfilter_operators_sql[cond.op]

    -- Special case: l7proto
    if cond.field == 'l7proto' then
        local and_cond = 'neq'
        if tonumber(cond.value) == 0 --[[ Unknown --]] then
            and_cond = 'eq'
        end

        -- Search also in l7_master_proto, unless value is 0 (Unknown)
        sql_cond = string.format("(%s %s %u %s %s %s %u)", self:get_column_name('l7_proto', is_write), sql_op,
            cond.value, ternary(cond.op == and_cond, 'AND', 'OR'), self:get_column_name('l7_master_proto', is_write),
            sql_op, cond.value)

    elseif cond.field == 'alert_id' and tonumber(cond.value) ~= 0 then

        if self._alert_entity == alert_entities.flow then
            -- filter with the predominant alert_id and also search 
            -- the alert_id in the alerts_map where the other flow alerts are present.
            if ntop_clickhouse_enabled then
                local alert_id_bit = "bitShiftLeft(toUInt128('1'), " .. cond.value .. ")"
                local and_cond = 'neq'
                sql_cond = string.format(" (%s %s %u %s (bitAnd(%s,reinterpretAsUInt128(reverse(unhex(%s)))) %s %s) ) ",
                    self:get_column_name('alert_id', is_write), sql_op, cond.value,
                    ternary(cond.op == and_cond, 'AND', 'OR'), alert_id_bit, self:get_column_name('alerts_map', is_write),
                    sql_op, alert_id_bit)
            else
                -- using alerts_map_h/alerts_map_l for the lookup
                local alert_id_bit = cond.value
                local alerts_map_column = 'alerts_map_' .. ternary(alert_id_bit < 64, 'l', 'h')
                if alert_id_bit >= 64 then alert_id_bit = alert_id_bit - 64 end
                local and_cond = 'neq'
                sql_cond = string.format(" (%s %s %u %s (%s & (1 << %u) %s (1 << %u))) ",
                    self:get_column_name('alert_id', is_write), sql_op, cond.value,
                    ternary(cond.op == and_cond, 'AND', 'OR'), alerts_map_column, alert_id_bit, sql_op, alert_id_bit)

            end
        else
            sql_cond = string.format(" (%s %s %u) ", self:get_column_name('alert_id', is_write), sql_op, cond.value)
        end

        -- Special case: custom flow script title, any of the scripts of the custom alert
        -- (json alerts.<id>.custom_script.scripts.<file>.title, CustomFlowLuaScriptAlert.cpp),
        -- also when it is not the predominant alert of the flow
    elseif cond.field == 'custom_script' and self._alert_entity == alert_entities.flow then
        local json = self:get_column_name('json', is_write)
        local id = tostring(require("flow_alert_keys").flow_alert_custom_lua_script)
        local v = string.gsub(tostring(cond.value), "'", "''")
        local negate = (cond.op == 'neq' or cond.op == 'nin')

        if ntop_clickhouse_enabled then
            local titles = string.format(
                "arrayMap(k -> JSONExtractString(%s, 'alerts', '%s', 'custom_script', 'scripts', k, 'title'), " ..
                "JSONExtractKeys(%s, 'alerts', '%s', 'custom_script', 'scripts'))", json, id, json, id)

            if cond.op == 'in' or cond.op == 'nin' then
                sql_cond = string.format("arrayExists(t -> positionCaseInsensitive(t, '%s') > 0, %s)", v, titles)
            else
                sql_cond = string.format("has(%s, '%s')", titles, v)
            end
        else
            local title_cond = ternary(cond.op == 'in' or cond.op == 'nin',
                string.format("json_extract(j.value, '$.title') LIKE %s", self:_like_contains(cond.value)),
                string.format("json_extract(j.value, '$.title') = '%s'", v))

            sql_cond = string.format(
                "EXISTS (SELECT 1 FROM json_each(%s, '$.alerts.\"%s\".custom_script.scripts') j WHERE %s)",
                json, id, title_cond)
        end

        if negate then sql_cond = "NOT " .. sql_cond end
        sql_cond = "(" .. sql_cond .. ")"

        -- Special case: ip (with vlan)
    elseif cond.field == 'ip' or cond.field == 'cli_ip' or cond.field == 'srv_ip' then
        local host = hostkey2hostinfo(cond.value)
        if not isEmptyString(host["host"]) then
            -- Escape the values before placing them between quotes to prevent SQL injection
            local escaped_val = self:_escape(cond.value)
            local escaped_host = self:_escape(host["host"])
            if not host["vlan"] or host["vlan"] == 0 then
                if cond.field == 'ip' and self._alert_entity == alert_entities.flow then
                    sql_cond = string.format("(%s %s ('%s') %s %s %s ('%s'))",
                        self:get_column_name('cli_ip', is_write, cond.value), sql_op, escaped_val,
                        ternary(cond.op == 'neq', 'AND', 'OR'), self:get_column_name('srv_ip', is_write, cond.value),
                        sql_op, escaped_val)
                else
                    sql_cond = string.format("%s %s ('%s')", real_field, sql_op, escaped_val)
                end
            else
                if cond.field == 'ip' and self._alert_entity == alert_entities.flow then
                    sql_cond = string.format("((%s %s ('%s') %s %s %s ('%s')) %s %s %s %u)",
                        self:get_column_name('cli_ip', is_write, cond.value), sql_op, escaped_host,
                        ternary(cond.op == 'neq', 'AND', 'OR'), self:get_column_name('srv_ip', is_write, cond.value),
                        sql_op, escaped_host, self:get_column_name('vlan_id', is_write),
                        ternary(cond.op == 'neq', 'OR', 'AND'), sql_op, host["vlan"])
                else
                    sql_cond = string.format("(%s %s ('%s') %s %s %s %u)", real_field, sql_op, escaped_host,
                        ternary(cond.op == 'neq', 'OR', 'AND'), self:get_column_name('vlan_id', is_write), sql_op,
                        host["vlan"])
                end
            end
        end

        -- Special case: name (with vlan)
    elseif (cond.field == 'name' or cond.field == 'cli_name' or cond.field == 'srv_name') and
        (cond.op == 'eq' or cond.op == 'neq') then
        local host = hostkey2hostinfo(cond.value)
        if not isEmptyString(host["host"]) then
            -- Escape the name before placing it between quotes to prevent SQL injection
            local escaped_host = self:_escape(host["host"])
            if not host["vlan"] or host["vlan"] == 0 then
                if cond.field == 'name' and self._alert_entity == alert_entities.flow then
                    sql_cond = string.format("(%s %s '%s' %s %s %s '%s')", self:get_column_name('cli_name', is_write),
                        sql_op, escaped_host, ternary(cond.op == 'neq', 'AND', 'OR'),
                        self:get_column_name('srv_name', is_write), sql_op, escaped_host)
                else
                    sql_cond = string.format("%s %s '%s'", real_field, sql_op, escaped_host)
                end
            else
                if cond.field == 'name' and self._alert_entity == alert_entities.flow then
                    sql_cond = string.format("((%s %s '%s' %s %s %s '%s') %s %s %s %u)",
                        self:get_column_name('cli_name', is_write), sql_op, escaped_host,
                        ternary(cond.op == 'neq', 'AND', 'OR'), self:get_column_name('srv_name', is_write), sql_op,
                        escaped_host, ternary(cond.op == 'neq', 'OR', 'AND'), self:get_column_name('vlan_id', is_write),
                        sql_op, host["vlan"])
                else
                    sql_cond = string.format("(%s %s '%s' %s %s %s %u)", real_field, sql_op, escaped_host,
                        ternary(cond.op == 'neq', 'OR', 'AND'), self:get_column_name('vlan_id', is_write), sql_op,
                        host["vlan"])
                end
            end
        end

        -- Special case: snmp_interface
    elseif cond.field == 'snmp_interface' or cond.field == 'input_snmp' or cond.field == 'output_snmp' then

        local sql_val = cond.value

        local exporter_ip = nil
        local snmp_info = string.split(sql_val, "_")
        if #snmp_info == 2 then
            exporter_ip = self:_escape(snmp_info[1])
            sql_val = snmp_info[2]
        end

        -- Reject non-numeric interface IDs to prevent SQL injection
        local num_val = tonumber(sql_val)
        if not num_val then
            return "(1 = 0)"
        end
        sql_val = tostring(math.floor(num_val))

        if self._alert_entity == alert_entities.snmp_device then -- snmp entity

            sql_cond = self:get_column_name('port', is_write) .. sql_op .. sql_val

            if exporter_ip then
                sql_cond = " (" .. sql_cond .. ")" .. ternary(cond.op == 'neq', 'OR', 'AND') .. " " ..
                               self:get_column_name('ip', is_write) .. sql_op .. string.format("('%s')", exporter_ip)
            end

        else -- flow or other entities
            -- Look for input or output
            if cond.field == 'snmp_interface' then
                local input_snmp = self:get_column_name('input_snmp', is_write)
                local output_snmp = self:get_column_name('output_snmp', is_write)

                sql_cond = input_snmp .. sql_op .. sql_val .. " " .. ternary(cond.op == 'neq', 'AND', 'OR') .. " " ..
                               output_snmp .. sql_op .. sql_val
            else
                local k = self:get_column_name(cond.field, is_write)
                sql_cond = k .. sql_op .. sql_val
            end

            if exporter_ip then
                sql_cond = " (" .. sql_cond .. ")" .. ternary(cond.op == 'neq', 'OR', 'AND') .. " " ..
                               self:get_column_name('probe_ip', is_write) .. sql_op .. string.format("('%s')", exporter_ip)
            end
        end

        sql_cond = " (" .. sql_cond .. ")"

        -- Special case: role (host)
    elseif cond.field == 'host_role' then
        if cond.value == 'attacker' then
            sql_cond = string.format("%s = 1", self:get_column_name('is_attacker', is_write))
        elseif cond.value == 'victim' then
            sql_cond = string.format("%s = 1", self:get_column_name('is_victim', is_write))
        else -- 'no_attacker_no_victim'
            sql_cond = string.format("(%s = 0 AND %s = 0)", self:get_column_name('is_attacker', is_write),
                self:get_column_name('is_victim', is_write))
        end

        -- Special case: role (flow)
    elseif cond.field == 'flow_role' then
        if cond.value == 'attacker' then
            sql_cond = string.format("(%s = 1 OR %s = 1)", self:get_column_name('is_cli_attacker', is_write),
                self:get_column_name('is_srv_attacker', is_write))
        elseif cond.value == 'victim' then
            sql_cond = string.format("(%s = 1 OR %s = 1)", self:get_column_name('is_cli_victim', is_write),
                self:get_column_name('is_srv_victim', is_write))
        else -- 'no_attacker_no_victim'
            sql_cond = string.format("(%s = 0 AND %s = 0 AND %s = 0 AND %s = 0)",
                self:get_column_name('is_cli_attacker', is_write), self:get_column_name('is_srv_attacker', is_write),
                self:get_column_name('is_cli_victim', is_write), self:get_column_name('is_srv_victim', is_write))
        end

        -- Special case: role_cli_srv)
    elseif cond.field == 'role_cli_srv' then
        if cond.value == 'client' then
            sql_cond = string.format("%s = 1", self:get_column_name('is_client', is_write))
        else -- 'server'
            sql_cond = string.format("%s = 1", self:get_column_name('is_server', is_write))
        end

        -- Special case: tag (hex: use bit test)
    elseif cond.field == 'tag' then
        local bit_index = tonumber(cond.value) or 0
        if ntop_clickhouse_enabled then
            local is_set = ternary(cond.op == 'in', '= 1', '= 0')
            sql_cond = string.format(
                "(bitTest(reinterpretAsUInt64(reverse(unhex(leftPad(tags_map, 16, '0')))), %u) %s)",
                bit_index, is_set)
        else
            -- SQLite: cast hex TEXT to integer, then test the bit
            local is_set = ternary(cond.op == 'in', '!= 0', '= 0')
            sql_cond = string.format(
                "((CAST('0x' || COALESCE(tags_map, '0') AS INTEGER) & (1 << %u)) %s)",
                bit_index, is_set)
        end

        -- Number
    elseif cond.value_type == 'number' then
        if cond.op == 'in' then
            if cond.field == 'flow_risk' then
                sql_cond = string.format("(bitTest(%s, %u) = 1)", real_field, cond.value)
            else
                sql_cond = 'bitAnd(' .. real_field .. ', ' .. cond.value .. ') = ' .. cond.value
            end
        elseif cond.op == 'nin' then
            if cond.field == 'flow_risk' then
                sql_cond = string.format("(bitTest(%s, %u) = 0)", real_field, cond.value)
            else
                sql_cond = real_field .. '!=' .. cond.value .. '/' .. cond.value
            end
        else
            sql_cond = string.format("%s %s %u", real_field, sql_op, cond.value)
        end

        -- String
    else
        local escaped_val = self:_escape(cond.value)
        if cond.op == 'in' then
            sql_cond = real_field .. ' LIKE ' .. self:_like_contains(cond.value)
        elseif cond.op == 'nin' then
            sql_cond = real_field .. ' NOT LIKE ' .. self:_like_contains(cond.value)
        elseif cond.op == 'empty' then
            sql_cond = real_field .. ' = ' .. "''"
        elseif cond.op == 'nempty' then
            sql_cond = real_field .. ' <> ' .. "''"
        else
            -- Any other operator
            sql_cond = string.format("%s %s ('%s')", real_field, sql_op, escaped_val)
        end
    end

    return sql_cond
end

-- ##############################################

-- @brief Build where string from filters
-- @return the where condition in SQL syntax
function alert_store:build_where_clause(is_write)
    local where_clause = ""
    local and_clauses = {}
    local or_clauses = {}

    for name, groups in pairs(self._where) do
        -- Build AND clauses for all fields
        for _, cond in ipairs(groups.all) do
            local sql_cond = self:build_sql_cond(cond, is_write)

            if and_clauses[name] then
                and_clauses[name] = and_clauses[name] .. " AND " .. sql_cond
            else
                and_clauses[name] = sql_cond
            end
        end

        -- Build OR clauses for all fields
        for _, cond in ipairs(groups.any) do
            local sql_cond = self:build_sql_cond(cond, is_write)

            if or_clauses[name] then
                or_clauses[name] = or_clauses[name] .. " OR " .. sql_cond
            else
                or_clauses[name] = sql_cond
            end
        end
    end

    -- Join all groups

    -- AND groups
    for name, clause in pairs(and_clauses) do
        if isEmptyString(where_clause) then
            where_clause = "(" .. clause .. ")"
        else
            where_clause = where_clause .. " AND " .. "(" .. clause .. ")"
        end
    end

    -- OR groups
    for name, clause in pairs(or_clauses) do
        if isEmptyString(where_clause) then
            where_clause = "(" .. clause .. ")"
        else
            where_clause = where_clause .. " AND " .. "(" .. clause .. ")"
        end
    end

    if isEmptyString(where_clause) then
        where_clause = "1 = 1"
    end

    return where_clause
end

-- ##############################################

-- @brief Filter (engaged) alerts in lua) evaluating self:_where conditions
function alert_store:eval_alert_cond(alert, cond)
    -- Special case: l7proto
    if cond.field == 'l7proto' and cond.value ~= 0 then
        -- Search also in l7_master_proto, unless value is 0 (Unknown)
        local and_cond = 'neq'
        if tonumber(cond.value) == 0 --[[ Unknown --]] then
            and_cond = 'eq'
        end

        if cond.op == and_cond then
            return flowfilter_utils.eval_op(alert['l7_proto'], cond.op, cond.value) and
                       flowfilter_utils.eval_op(alert['l7_master_proto'], cond.op, cond.value)
        else
            return flowfilter_utils.eval_op(alert['l7_proto'], cond.op, cond.value) or
                       flowfilter_utils.eval_op(alert['l7_master_proto'], cond.op, cond.value)
        end

        -- Special case: ip (with vlan)
    elseif cond.field == 'ip' or cond.field == 'cli_ip' or cond.field == 'srv_ip' then
        local host = hostkey2hostinfo(cond.value)
        if not isEmptyString(host["host"]) then
            if not host["vlan"] or host["vlan"] == 0 then
                if cond.field == 'ip' and self._alert_entity == alert_entities.flow then
                    return flowfilter_utils.eval_op(alert['cli_ip'], cond.op, host["host"]) or
                               flowfilter_utils.eval_op(alert['srv_ip'], cond.op, host["host"])
                else
                    return flowfilter_utils.eval_op(alert[cond.field], cond.op, host["host"])
                end
            else
                if cond.op == 'neq' then
                    if cond.field == 'ip' and self._alert_entity == alert_entities.flow then
                        return flowfilter_utils.eval_op(alert['cli_ip'], cond.op, host["host"]) or
                                   flowfilter_utils.eval_op(alert['srv_ip'], cond.op, host["host"]) or
                                   flowfilter_utils.eval_op(alert['vlan_id'], cond.op, host["vlan"])
                    else
                        return flowfilter_utils.eval_op(alert[cond.field], cond.op, host["host"]) or
                                   flowfilter_utils.eval_op(alert['vlan_id'], cond.op, host["vlan"])
                    end
                else
                    if cond.field == 'ip' and self._alert_entity == alert_entities.flow then
                        return (flowfilter_utils.eval_op(alert['cli_ip'], cond.op, host["host"]) or
                                   flowfilter_utils.eval_op(alert['srv_ip'], cond.op, host["host"])) and
                                   flowfilter_utils.eval_op(alert['vlan_id'], cond.op, host["vlan"])
                    else
                        return flowfilter_utils.eval_op(alert[cond.field], cond.op, host["host"]) and
                                   flowfilter_utils.eval_op(alert['vlan_id'], cond.op, host["vlan"])
                    end
                end
            end
        end

        -- Special case: hostname (with vlan)
    elseif (cond.field == 'name' or cond.field == 'cli_name' or cond.field == 'srv_name') and
        (cond.op == 'eq' or cond.op == 'neq') then
        local host = hostkey2hostinfo(cond.value)
        if not isEmptyString(host["host"]) then
            if not host["vlan"] or host["vlan"] == 0 then
                if cond.field == 'name' and self._alert_entity == alert_entities.flow then
                    return (flowfilter_utils.eval_op(alert['cli_name'], cond.op, host["host"]) or
                               flowfilter_utils.eval_op(alert['srv_name'], cond.op, host["host"])) and
                               flowfilter_utils.eval_op(alert['vlan_id'], cond.op, host["vlan"])
                else
                    return flowfilter_utils.eval_op(alert[cond.field], cond.op, host["host"]) and
                               flowfilter_utils.eval_op(alert['vlan_id'], cond.op, host["vlan"])
                end
            else
                if cond.field == 'name' and self._alert_entity == alert_entities.flow then
                    return (flowfilter_utils.eval_op(alert['cli_name'], cond.op, host["host"]) or
                               flowfilter_utils.eval_op(alert['srv_name'], cond.op, host["host"])) and
                               flowfilter_utils.eval_op(alert['vlan_id'], cond.op, host["vlan"])
                else
                    return flowfilter_utils.eval_op(alert[cond.field], cond.op, host["host"]) and
                               flowfilter_utils.eval_op(alert['vlan_id'], cond.op, host["vlan"])
                end
            end
        end

        -- Special case: snmp_interface
    elseif cond.field == 'snmp_interface' then
        local splitted_engaged_condition = string.split(cond.value, "_")
        if (table.len(splitted_engaged_condition) > 1) then
            -- in engaged snmp alerts case the cond.value is made by <device_ip>_<port>
            local device_ip = splitted_engaged_condition[1]
            local port = tonumber(splitted_engaged_condition[2])
            return flowfilter_utils.eval_op(alert['port'], cond.op, port) and
                       flowfilter_utils.eval_op(alert['ip'], cond.op, device_ip)
        else
            return flowfilter_utils.eval_op(alert['input_snmp'], cond.op, cond.value) or
                       flowfilter_utils.eval_op(alert['output_snmp'], cond.op, cond.value)
        end

        -- Special case: role (host)
    elseif cond.field == 'host_role' then
        if cond.value == 'attacker' then
            return flowfilter_utils.eval_op(alert['is_attacker'], cond.op, 1)
        elseif cond.value == 'victim' then
            return flowfilter_utils.eval_op(alert['is_victim'], cond.op, 1)
        else -- 'no_attacker_no_victim'
            return flowfilter_utils.eval_op(alert['is_attacker'], cond.op, 0) and
                       flowfilter_utils.eval_op(alert['is_victim'], cond.op, 0)
        end

        -- Special case: role (flow)
    elseif cond.field == 'flow_role' then
        if cond.value == 'attacker' then
            return flowfilter_utils.eval_op(alert['is_cli_attacker'], cond.op, 1) or
                       flowfilter_utils.eval_op(alert['is_srv_attacker'], cond.op, 1)
        elseif cond.value == 'victim' then
            return flowfilter_utils.eval_op(alert['is_cli_victim'], cond.op, 1) or
                       flowfilter_utils.eval_op(alert['is_srv_victim'], cond.op, 1)
        else -- 'no_attacker_no_victim'
            return flowfilter_utils.eval_op(alert['is_cli_attacker'], cond.op, 0) and
                       flowfilter_utils.eval_op(alert['is_srv_attacker'], cond.op, 0) and
                       flowfilter_utils.eval_op(alert['is_cli_victim'], cond.op, 0) and
                       flowfilter_utils.eval_op(alert['is_srv_victim'], cond.op, 0)
        end

        -- Special case: role_cli_srv)
    elseif cond.field == 'role_cli_srv' then
        if cond.value == 'client' then
            return flowfilter_utils.eval_op(alert['is_client'], cond.op, 1)
        else -- 'server'
            return flowfilter_utils.eval_op(alert['is_server'], cond.op, 1)
        end
    end

    local field_value = alert[cond.field]

    if field_value == nil then
       local alert_json = json.decode(alert["json"]) or {}
       field_value = alert_json[cond.field]
    end

    return flowfilter_utils.eval_op(field_value, cond.op, cond.value)
end

-- ##############################################

-- @brief Filter (engaged) alerts in lua) evaluating self:_where conditions
function alert_store:filter_alerts(alerts)
    local result = {}

    -- For all alerts
    for _, alert in ipairs(alerts) do
        local pass = true

        -- For all fields
        for name, groups in pairs(self._where) do

            -- Eval AND conditions
            for _, cond in ipairs(groups.all) do
                if not self:eval_alert_cond(alert, cond) then
                    pass = false
                    break
                end
            end
            if not pass then
                break
            end

            -- Eval OR conditions
            if #groups.any > 0 then
                local or_pass = false
                for _, cond in ipairs(groups.any) do
                    if self:eval_alert_cond(alert, cond) then
                        or_pass = true
                        break
                    end
                end
                if not or_pass then
                    pass = false
                    break
                end
            end
        end

        if pass then
            result[#result + 1] = alert
        end
    end

    return result
end

-- ##############################################

-- @brief Add raw/sql condition to the 'where' filters
-- @param field The field name (e.g. 'alert_id')
-- @param sql_cond The raw sql condition
function alert_store:add_filter_condition_raw(field, sql_cond, any)
    local cond = {
        field = field,
        sql = sql_cond
    }

    if not self._where[field] then
        self._where[field] = {
            all = {},
            any = {}
        }
    end

    if any then
        self._where[field].any[#self._where[field].any + 1] = cond
    else
        self._where[field].all[#self._where[field].all + 1] = cond
    end
end

-- ##############################################

-- @brief Add condition to the 'where' filters
-- @param field The field name (e.g. 'alert_id')
-- @param op The operator (e.g. 'neq')
-- @param value The value
-- @param value_type The value type (e.g. 'number')
function alert_store:add_filter_condition(field, op, value, value_type)
    if not op or not flowfilter_utils.flowfilter_operators_sql[op] then
        op = 'eq'
    end

    if value_type == 'number' then
        value = tonumber(value)
    end

    local cond = {
        field = field,
        op = op,
        value = value,
        value_type = value_type
    }

    if not self._where[field] then
        self._where[field] = {
            all = {},
            any = {}
        }
    end

    if op == 'neq' or field == 'score' then
        self._where[field].all[#self._where[field].all + 1] = cond
    else
        self._where[field].any[#self._where[field].any + 1] = cond
    end
end

-- ##############################################

-- @brief Handle filter operator (eq, lt, gt, gte, lte)
function alert_store:strip_filter_operator(value)
    if isEmptyString(value) then
        return nil, nil
    end
    local filter = split(value, flowfilter_utils.SEPARATOR)
    local value = filter[1]
    local op = filter[2]
    return value, op
end

-- ##############################################

function alert_store:format_query_json_value(nested_field, field)
    local field_to_search = self:get_column_name('json', false)
    local json_formatted = "json"
    local dot_split = split(nested_field, '%.')
    for _, field in pairs(dot_split) do
        if string.ends(field, '%') then
            field = field:sub(1, -2)
        end
        if ntop_clickhouse_enabled then
            json_formatted = string.format("JSONExtractString(%s, '%s')", json_formatted, field)
        else
            json_formatted = string.format("json_extract(%s, '$.%s')", json_formatted, field)
        end
    end
    
    if not ntop_clickhouse_enabled then
        json_formatted = string.format("cast(%s as text)", json_formatted)
    end

    return json_formatted
end

-- ##############################################

-- @brief Add list of conditions to the 'where' filters
-- @param field The field name (e.g. 'alert_id')
-- @param values The comma-separated list of values and operators
-- @param value_type The value type (e.g. 'number')
-- @return True if set is successful, false otherwise
function alert_store:add_filter_condition_list(field, values, values_type, value_to_use)

    if not values or isEmptyString(values) then
        return false
    end

    local list = split(values, ',')

    if #list > MAX_FILTER_VALUES then
        traceError(TRACE_WARNING, TRACE_CONSOLE, string.format("Too many values (%u) for filter '%s'", #list, field))

        -- Match nothing: without the filter a delete/acknowledge would be extended to all the alerts
        self:add_filter_condition_raw(field, "1 = 0")
        return false
    end

    for _, value_op in ipairs(list) do
        local value, op = self:strip_filter_operator(value_op)

        -- Value conversion for exceptions
        if field == 'l7proto' then
            if not tonumber(value) then
                -- Try converting l7 proto name to number
                value = interface.getnDPIProtoId(value)
            end
        end

        if values_type == 'number' then
            value = tonumber(value)
        end

        if value_to_use then
            value = value_to_use
        end

        if value then
            self:add_filter_condition(field, op, value, values_type)
        end
    end

    return true
end

-- ##############################################

-- @brief Pagination options to fetch partial results
-- @param limit The number of results to be returned
-- @param offset The number of records to skip before returning results
-- @return True if set is successful, false otherwise
function alert_store:add_limit(limit, offset)
    if not self._limit and tonumber(limit) then
        self._limit = limit

        if not self._offset and tonumber(offset) then
            self._offset = offset
        end

        return true
    end

    return false
end

-- ##############################################

function alert_store:set_order_by(sort_column, sort_order)
    self._order_by = {
        sort_column = sort_column,
        sort_order = sort_order
    }
end

-- ##############################################

-- @brief Specify the sort criteria of the query
-- @param sort_column The column to be used for sorting
-- @param sort_order Order, either `asc` or `desc`
-- @return True if set is successful, false otherwise
function alert_store:add_order_by(sort_column, sort_order)
    -- Creating the order by if not defined and valid
    if not self._order_by and sort_column and self:_valid_sort_column(sort_column) and
        (sort_order == "asc" or sort_order == "desc") then
        self:set_order_by(sort_column, sort_order)
        return true
    end

    return false
end

-- ##############################################

function alert_store:group_by(fields)
    if not self._group_by and fields and self:_valid_fields(fields) then
        self._group_by = fields
        return true
    end

    return false
end

-- ##############################################

function alert_store:_build_insert_query(alert, write_table, engaged, rowid)
    traceError(TRACE_NORMAL, TRACE_CONSOLE, "alert_store: _build_insert_query not defined for " .. self:get_family())
    return ""
end

-- ##############################################

-- INSERTs queued while batching (see alert_store.begin_batch): ifid -> "INSERT ... VALUES " -> rows
local insert_batch = nil

local function write_insert_batch()
    for ifid, inserts in pairs(insert_batch) do
        for prefix, rows in pairs(inserts) do
            if not interface.alert_store_write(prefix .. table.concat(rows, ","), ifid) and (#rows > 1) then
                -- A bad row fails the whole INSERT: one by one, to lose only that one
                for _, row in ipairs(rows) do
                    interface.alert_store_write(prefix .. row, ifid)
                end
            end
        end
    end

    insert_batch = {}
end

-- @brief Queues the INSERTs of the alerts (in this VM) until alert_store.end_batch(): one INSERT
-- with many rows instead of one per alert (ClickHouse: ~10 ms each, SQLite: one transaction each)
function alert_store.begin_batch()
    insert_batch = {}
end

-- @brief Writes the INSERTs queued since alert_store.begin_batch()
function alert_store.end_batch()
    if insert_batch then
        write_insert_batch()
        insert_batch = nil
    end
end

-- @brief Writes an INSERT, queued when alert_store.begin_batch() was called
-- @param prefix "INSERT INTO <table> (<columns>) VALUES " as returned by _build_insert_query
-- @param row "(<values>)" as returned by _build_insert_query, nil if the alert is skipped
-- @param ifid The interface of the database, nil for the current one
function alert_store:_write_insert(prefix, row, ifid)
    if not row then
        return false
    end

    if not insert_batch then
        return interface.alert_store_write(prefix .. row, ifid)
    end

    -- The current interface when queued, not when written
    ifid = ifid or interface.getId()

    local inserts = insert_batch[ifid]
    if not inserts then
        inserts = {}
        insert_batch[ifid] = inserts
    end

    local rows = inserts[prefix]
    if not rows then
        rows = {}
        inserts[prefix] = rows
    end

    rows[#rows + 1] = row

    return true
end

-- @brief Writes any other statement, after the queued INSERTs (e.g. delete_engaged after insert_engaged)
-- @param ifid The interface of the database, nil for the current one
function alert_store:_write(stmt, ifid)
    if insert_batch then
        write_insert_batch()
    end

    return interface.alert_store_write(stmt, ifid)
end

-- ##############################################

function alert_store:insert(alert)
    local write_table = self:get_write_table_name()
    
    if write_table then

        local extra_columns = ""
        local extra_values = ""
        if ntop_clickhouse_enabled then
            local prefs = ntop.getPrefs()
            extra_columns = "rowid, ntopng_instance_name, "
            extra_values = string.format("generateUUIDv4(), '%s', ", self:_escape(prefs.instance_name))
        end

        -- Linked to an issue (set by the issue manager, Enterprise XXL+), else the column default (0)
        if (tonumber(alert.issue_id) or 0) > 0 then
            extra_columns = extra_columns .. "issue_id, "
            extra_values = extra_values .. string.format("%u, ", alert.issue_id)
        end

        -- Note: alert.require_attention depends on HostAlert::autoAck() for
        -- host alerts, for all other families the default is set to false in 
        -- OtherAlertableEntity::triggerAlert()

        local alert_status = alert_consts.alert_status.historical.alert_status_id
        if not alert.require_attention then
            alert_status = alert_consts.alert_status.acknowledged.alert_status_id
        end

        local prefix, row = self:_build_insert_query(alert, self:get_write_table_name(), alert_status, extra_columns, extra_values)
        local ifid = ternary(self:get_ifid() == getSystemInterfaceId(), getSystemInterfaceId(), nil)

        -- traceError(TRACE_NORMAL, TRACE_CONSOLE, prefix .. row)

        return self:_write_insert(prefix, row, ifid)
    end

    traceError(TRACE_NORMAL, TRACE_CONSOLE, "alert_store: write_table not defined for " .. self:get_family())
    return false
end

-- ##############################################

-- Convert a unsigned int to clickhouse UUID
local function int_to_uuid(num)
    local hex = string.format("%012x", num) -- 12 hex chars 0-padded
    local uuid = string.format("00000000-0000-0000-0000-%s", hex)
    return uuid
end

function alert_store:insert_engaged(alert)
    local engaged_write_table = self:get_engaged_write_table_name()

    if engaged_write_table then

        local extra_columns
        local extra_values
        if ntop_clickhouse_enabled then
            local prefs = ntop.getPrefs()
            extra_columns = "rowid, ntopng_instance_name, "
            extra_values = string.format("'%s', '%s', ", int_to_uuid(alert.rowid), self:_escape(prefs.instance_name))
        else
            extra_columns = "rowid, "
            extra_values = string.format("%u, ", alert.rowid)
        end

        -- Linked to an issue (set by the issue manager, Enterprise XXL+), else the column default (0)
        if (tonumber(alert.issue_id) or 0) > 0 then
            extra_columns = extra_columns .. "issue_id, "
            extra_values = extra_values .. string.format("%u, ", alert.issue_id)
        end

        local alert_status = alert_consts.alert_status.engaged.alert_status_id

        local prefix, row = self:_build_insert_query(alert, engaged_write_table, alert_status, extra_columns, extra_values)
        local ifid = ternary(self:get_ifid() == getSystemInterfaceId(), getSystemInterfaceId(), nil)
        -- traceError(TRACE_NORMAL, TRACE_CONSOLE, prefix .. row)
        return self:_write_insert(prefix, row, ifid)
    end

    traceError(TRACE_NORMAL, TRACE_CONSOLE, "alert_store: engaged_write_table not defined for " .. self:get_family())
    return false
end

-- ##############################################

function alert_store:delete_engaged(alert)
    local engaged_write_table = self:get_engaged_write_table_name()

    if alert.rowid == nil then
        -- rowid not defined, probably this comes from a store (not a release for an engaged)
        -- traceError(TRACE_NORMAL, TRACE_CONSOLE, "alert_store: rowid not defined for " .. self:get_family())
        return
    end

    if engaged_write_table then
        local delete_stmt

        if ntop_clickhouse_enabled then
            delete_stmt = string.format("ALTER TABLE %s DELETE WHERE rowid = '%s'", engaged_write_table, int_to_uuid(alert.rowid))
        else
            delete_stmt = string.format("DELETE FROM %s WHERE rowid = %u", engaged_write_table, alert.rowid)
        end
        -- traceError(TRACE_NORMAL, TRACE_CONSOLE, delete_stmt)
        local ifid = ternary(self:get_ifid() == getSystemInterfaceId(), getSystemInterfaceId(), nil)
        return self:_write(delete_stmt, ifid)
    end

    traceError(TRACE_NORMAL, TRACE_CONSOLE, "alert_store: engaged_write_table not defined for " .. self:get_family())
    return false
end

-- ##############################################

-- @brief Deletes data according to specified filters
function alert_store:delete()
    local table_name = self:get_write_table_name()
    local where_clause = self:build_where_clause(true)

    -- Prepare the final query
    local delete_stmt
    if ntop_clickhouse_enabled then
        delete_stmt = string.format("ALTER TABLE `%s` DELETE WHERE %s ", table_name, where_clause)
    else
        delete_stmt = string.format("DELETE FROM `%s` WHERE %s ", table_name, where_clause)
    end

    local ifid = ternary(self:get_ifid() == getSystemInterfaceId(), getSystemInterfaceId(), nil)
    local res = interface.alert_store_write(delete_stmt, ifid)

    return res
end

-- ##############################################

-- @brief Limit the length of a user label and escape it for the acknowledge query.
-- The label is stored once per matching alert, so its size must be bounded.
function alert_store:_escape_user_label(label)
    label = tostring(label or "")

    if #label > MAX_USER_LABEL_LEN then
        local len = MAX_USER_LABEL_LEN

        -- Do not cut in the middle of a (multi-byte) UTF-8 character
        while len > 0 and (label:byte(len + 1) & 0xC0) == 0x80 do
            len = len - 1
        end

        label = label:sub(1, len)
    end

    return self:_escape(label)
end

-- ##############################################

-- @brief Labels alerts according to specified filters
function alert_store:acknowledge(label)
    local table_name = self:get_write_table_name()
    local where_clause = self:build_where_clause(true)

    -- Prepare the final query
    local q
    if ntop_clickhouse_enabled then
        q = string.format(
            "ALTER TABLE `%s` UPDATE `alert_status` = %u, `user_label` = '%s', `user_label_tstamp` = %u WHERE %s",
            table_name, alert_consts.alert_status.acknowledged.alert_status_id, self:_escape_user_label(label), os.time(),
            where_clause)
    else
        q = string.format("UPDATE `%s` SET `alert_status` = %u, `user_label` = '%s', `user_label_tstamp` = %u WHERE %s",
            table_name, alert_consts.alert_status.acknowledged.alert_status_id, self:_escape_user_label(label), os.time(),
            where_clause)
    end

    local res = interface.alert_store_query(q)
    return res and table.len(res) == 0
end

-- ##############################################

-- NOTE parameter 'filter' is ignored

-- NOTE noLimit should be used only with small deltas between epoch_end - epoch_begin to not overload the db
function alert_store:select_historical(filter, fields, download --[[ Available only with ClickHouse ]], noLimit)
    local prefs = ntop.getPrefs()

    local table_name = self:get_table_name()
    local res = {}
    local where_clause = ''
    local group_by_clause = ''
    local order_by_clause = ''
    local limit_clause = ''
    local offset_clause = ''

    local begin_time = ntop.gettimemsec()

    -- TODO handle fields (e.g. add entity value to WHERE)

    -- Select everything by default
    fields = fields or '*'

    local select_all = false

    if fields == '*' then
        select_all = true
    else
        if not self:_valid_fields(fields) then
            return res
        end
    end

    if select_all then
        if self._alert_entity == alert_entities.flow then
            -- Compute total_bytes
            fields = fields .. ", (srv2cli_bytes + cli2srv_bytes) total_bytes"

            -- SQLite needs BLOB conversion to HEX
            if not ntop_clickhouse_enabled then
                fields = fields .. ", hex(alerts_map) alerts_map"
            end
        end
    end

    where_clause = self:build_where_clause()

    if ((filter ~= nil) and (string.len(filter) > 0)) then
        where_clause = where_clause .. " AND " .. filter
    end

    -- [OPTIONAL] Add the group by
    if self._group_by then
        group_by_clause = string.format("GROUP BY %s", self._group_by)
    end

    -- [OPTIONAL] Add sort criteria
    if self._order_by then
        if (self._order_by.sort_column == 'name' and ntop_clickhouse_enabled) then
            order_by_clause = string.format("ORDER BY %s %s COLLATE 'en'", self._order_by.sort_column,
                self._order_by.sort_order)
        else
            order_by_clause = string.format("ORDER BY %s %s", self._order_by.sort_column, self._order_by.sort_order)
        end
    end

    -- [OPTIONAL] Add limit for pagination
    if self._limit then
        limit_clause = string.format("LIMIT %u", self._limit)
    end

    -- Do not limit the query, to be used with telemetry and small difference between epoch_end - epoch_begin
    if (noLimit == true) then
        limit_clause = ""
    end
    -- [OPTIONAL] Add offset for pagination
    if self._offset then
        offset_clause = string.format("OFFSET %u", self._offset)
    end

    -- Prepare the final query
    -- NOTE: entity_id is necessary as alert_utils.formatAlertMessage assumes it to always be present inside the alert
    local q

    if ntop_clickhouse_enabled then
        if (isEmptyString(group_by_clause)) then
            q = string.format(
                " SELECT %u entity_id, (toUnixTimestamp(tstamp_end) - toUnixTimestamp(tstamp)) duration, toUnixTimestamp(tstamp) as tstamp_epoch, toUnixTimestamp(tstamp_end) as tstamp_end_epoch, %s FROM %s WHERE %s %s %s %s",
                self._alert_entity.entity_id, fields, table_name, where_clause, order_by_clause, limit_clause,
                offset_clause)
        else
            q = string.format(" SELECT %s FROM %s WHERE %s %s %s %s %s", fields, table_name, where_clause,
                group_by_clause, order_by_clause, limit_clause, offset_clause)
        end
    else
        if (isEmptyString(group_by_clause)) then
            q = string.format(" SELECT %u entity_id, (tstamp_end - tstamp) duration, %s FROM `%s` WHERE %s %s %s %s",
                self._alert_entity.entity_id, fields, table_name, where_clause, order_by_clause, limit_clause,
                offset_clause)
        else
            q = string.format(" SELECT %s FROM `%s` WHERE %s %s %s %s %s", fields, table_name, where_clause,
                group_by_clause, order_by_clause, limit_clause, offset_clause)
        end
    end

    if download --[[ Available only with ClickHouse ]] then
        interface.clickhouseExecCSVQuery(q)
        return ""
    end

    -- res = interface.alert_store_query(q, true)
    res = interface.alert_store_query(q, true, true) -- Limit results to the max set in the backend

    -- count records
    local count_res = 0
    local known_count = self._known_total_count
    self._known_total_count = nil -- Consume it, it is valid for a single select only

    if isEmptyString(group_by_clause) then
        if known_count and isEmptyString(filter) then
            -- select_request() has just counted the very same where clause, avoid running the same COUNT(*) twice
            count_res = known_count
        else
            local count_q = string.format("SELECT COUNT(*) AS totalRows FROM `%s` WHERE %s", table_name, where_clause)
            local count_r = interface.alert_store_query(count_q)
            if table.len(count_r) > 0 then
                count_res = tonumber(count_r[1]["totalRows"])
            end
        end
    else
        if res then
            count_res = #res
        else
            count_res = 0
        end
    end

    local end_time = ntop.gettimemsec() -- Format: 1637330701.5767
    local duration = (end_time - begin_time) * 1000
    local records_sec = round((count_res / duration) * 1000)

    local info = {
        query = q,
        query_duration_msec = duration,
        num_records_processed = i18n("db_search.processed_records", {
            records = formatValue(count_res),
            rps = formatValue(records_sec)
        })
    }

    return res, info
end

-- ##############################################

-- @brief Selects engaged alerts from memory
-- @return Selected engaged alerts, and the total number of engaged alerts
function alert_store:select_engaged(filter, debug)
    local entity_id_filter = tonumber(self._alert_entity and self._alert_entity.entity_id) -- Possibly set in subclasses constructor
    local entity_value_filter = filter
    -- The below filters are evaluated in Lua to support all operators
    local alert_id_filter = nil
    local severity_filter = nil
    local role_filter = nil

    local alerts = self:_get_engaged_alerts(entity_id_filter, entity_value_filter, alert_id_filter, severity_filter,
        role_filter)

    alerts = self:filter_alerts(alerts)

    local total_rows = 0
    local sort_2_col = {}

    -- Sort and filtering
    for idx, alert in pairs(alerts) do
        local tstamp = tonumber(alert.tstamp)

        -- Engaged alerts are currently active, ignore begin epoch
        -- if self._epoch_begin and tstamp < self._epoch_begin then goto continue end

        -- Exclude alerts falling outside requested time ranges
        if self._epoch_end and tstamp > self._epoch_end then
            if debug then
                tprint("Skip alert (alert.tstamp > filter.epoch_end)")
            end
            goto continue
        end

        if self._subtype and alert.subtype ~= self._subtype then
            if debug then
                tprint("Skip alert (alert.subtype ~= filter.subtype)")
            end
            goto continue
        end

        if debug then
            tprint(alert)
        end

        if self._order_by and self._order_by.sort_column and alert[self._order_by.sort_column] ~= nil then
            sort_2_col[#sort_2_col + 1] = {
                idx = idx,
                val = tonumber(alert[self._order_by.sort_column]) or
                    string.format("%s", string.lower(alert[self._order_by.sort_column]))
            }
        else
            sort_2_col[#sort_2_col + 1] = {
                idx = idx,
                val = tstamp
            }
        end

        total_rows = total_rows + 1

        ::continue::
    end

    -- Pagination
    local offset = self._offset or 0 -- The offset, or zero (start from the beginning) if no offset is set
    local limit = self._limit or total_rows -- The limit, or the actual number of records, ie., no limit

    local res = {}
    local i = 0

    for _, val in pairsByField(sort_2_col, "val", ternary(
        self._order_by and self._order_by.sort_order and self._order_by.sort_order == "asc", asc, rev)) do
        if i >= offset + limit then
            break
        end

        if i >= offset then
            res[#res + 1] = alerts[val.idx]
        end

        i = i + 1
    end

    return res, total_rows
end

-- ##############################################

-- @brief Performs a query and counts the number of records
function alert_store:count()
    local table_name = self:get_table_name()
    local where_clause = ''

    where_clause = self:build_where_clause()

    local q

    if isEmptyString(self._group_by) then
        q = string.format("SELECT count(*) as count FROM `%s` WHERE %s", table_name, where_clause)
    else
        q = string.format("SELECT count(*) as count FROM (SELECT 1 FROM `%s` WHERE %s GROUP BY  %s) g", table_name,
            where_clause, self._group_by)
    end

    local count_query = interface.alert_store_query(q)

    local num_results = 0
    if count_query then
        num_results = tonumber(count_query[1]["count"])
    end

    return num_results
end

-- ##############################################

-- @brief Returns minimum and maximum timestamps and the time slot width to
-- be used for queries performing group-by-time operations
function alert_store:_count_by_time_get_bounds()
    local now = os.time()
    local min_slot = self._epoch_begin or (now - 3600)
    local max_slot = self._epoch_end or now
    local slot_width

    -- Compute the width to obtain a fixed number of points
    local slot_span = max_slot - min_slot

    if slot_span < 0 or slot_span < NUM_TIME_SLOTS then
        -- Slot width is 1 second, can't be smaller than this
        slot_width = 1
    else
        -- Result is the floor to return an integer number
        slot_width = math.floor(slot_span / NUM_TIME_SLOTS)
    end

    -- Align the range using the width of the time slot to always return aligned data
    min_slot = min_slot - (min_slot % slot_width)
    max_slot = min_slot + slot_width * NUM_TIME_SLOTS

    return min_slot, max_slot, slot_width
end

-- ##############################################

-- @brief Pad missing points with zeroes and prepare the series
function alert_store:_prepare_count_by_severity_and_time_series(all_severities, min_slot, max_slot, time_slot_width)
    local res = {}

    if table.len(all_severities) == 0 then
        -- No series, add a placeholder series for "no alerts"
        local noalert_res = {}
        for slot = min_slot, max_slot + 1, time_slot_width do
            noalert_res[#noalert_res + 1] = {slot * 1000 --[[ In milliseconds --]] , 0}
        end
        res[0] = noalert_res
        return res
    end

    -- Pad missing points with zeroes
    for _, severity in pairs(alert_severities) do
        local severity_id = tonumber(severity.severity_id)

        -- Empty series for this severity, skip
        if not all_severities[severity_id] then
            goto skip_severity_pad
        end

        for slot = min_slot, max_slot + 1, time_slot_width do
            if not all_severities[severity_id].all_slots[slot] then
                all_severities[severity_id].all_slots[slot] = 0
            end
        end

        ::skip_severity_pad::
    end

    -- Prepare the result as a Lua array ordered by time slot
    for _, severity in pairs(alert_severities) do
        local severity_id = tonumber(severity.severity_id)

        -- Empty series for this severity, skip
        if not all_severities[severity_id] then
            goto skip_severity_prep
        end

        local severity_res = {}

        for slot, count in pairsByKeys(all_severities[severity_id].all_slots, asc) do
            severity_res[#severity_res + 1] = {slot * 1000 --[[ In milliseconds --]] , count}
        end

        res[severity_id] = severity_res

        ::skip_severity_prep::
    end

    return res
end

-- ##############################################

-- @brief Counts the number of engaged alerts in multiple time slots
function alert_store:count_by_severity_and_time_engaged(filter, severity)
    local min_slot, max_slot, time_slot_width = self:_count_by_time_get_bounds()
    local entity_id_filter = tonumber(self._alert_entity and self._alert_entity.entity_id) -- Possibly set in subclasses constructor
    local entity_value_filter = filter
    -- The below filters are evaluated in Lua to support all operators
    local alert_id_filter = nil
    local severity_filter = nil
    local role_filter = nil

    local alerts = self:_get_engaged_alerts(entity_id_filter, entity_value_filter, alert_id_filter, severity_filter)

    alerts = self:filter_alerts(alerts)

    local all_severities = {}
    local all_slots = {}

    -- Calculate minimum and maximum slots to make sure the response always returns consecutive time slots, possibly filled with zeroes
    for _, alert in ipairs(alerts) do
        -- Add point for the alert tstamp
        local tstamp = tonumber(alert.tstamp)
        local cur_slot = tstamp - (tstamp % time_slot_width)
        local severity_id = alert.severity

        -- Exclude alerts falling outside requested time ranges
        -- Note: do not skip alerts before the interval begin as they are engaged
        -- if self._epoch_begin and tstamp < self._epoch_begin then goto continue end
        if self._epoch_end and tstamp > self._epoch_end then
            goto continue
        end

        -- In case the alert is engaged way before the selected timeframe,
        -- without this check, all the slot from cur_slot to the current
        -- time, causing the front end to crash are going to be added.
        -- 
        -- e.g. a user is asking for the last 5 minutes but the alert was triggered 30 minutes ago,
        -- without the check all the slots from 30 minutes ago until now are going to be added.
        if (cur_slot < min_slot) then
            cur_slot = min_slot
        end

        if not all_severities[severity_id] then
            all_severities[severity_id] = {}
        end

        if not all_severities[severity_id].all_slots then
            all_severities[severity_id].all_slots = {}
        end

        all_severities[severity_id].all_slots[cur_slot] = (all_severities[severity_id].all_slots[cur_slot] or 0) + 1

        -- Add points for the whole duration of the engaged alert
        if self._epoch_end then
            while cur_slot < self._epoch_end do
                cur_slot = cur_slot + time_slot_width
                all_severities[severity_id].all_slots[cur_slot] =
                    (all_severities[severity_id].all_slots[cur_slot] or 0) + 1
            end
        end

        ::continue::
    end

    return self:_prepare_count_by_severity_and_time_series(all_severities, min_slot, max_slot, time_slot_width)
end

-- ##############################################

-- @brief Performs a query and counts the number of records in multiple time slots

-- Without duration support (use tstamp only)
function alert_store:count_by_severity_and_time_historical()
    local table_name = self:get_table_name()
    -- Preserve all the filters currently set
    local min_slot, max_slot, time_slot_width = self:_count_by_time_get_bounds()
    local where_clause = self:build_where_clause()
    local q

    -- Group by according to the timeslot, that is, the alert timestamp MODULO the slot width
    if (ntop_clickhouse_enabled) then
        q = string.format(
            "SELECT severity, (toUnixTimestamp(tstamp) - toUnixTimestamp(tstamp) %% %u) as slot, count(*) count FROM %s WHERE %s GROUP BY severity, slot ORDER BY severity, slot ASC",
            time_slot_width, table_name, where_clause)
    else
        q = string.format(
            "SELECT severity, (tstamp - tstamp %% %u) as slot, count(*) count FROM %s WHERE %s GROUP BY severity, slot ORDER BY severity, slot ASC",
            time_slot_width, table_name, where_clause)
    end

    local q_res = interface.alert_store_query(q) or {}

    local all_severities = {}

    -- Read points from the query
    for _, p in ipairs(q_res) do
        local severity_id = tonumber(p.severity)

        if not all_severities[severity_id] then
            all_severities[severity_id] = {}
        end
        if not all_severities[severity_id].all_slots then
            all_severities[severity_id].all_slots = {}
        end

        -- Make sure slots are within the requested bounds
        local cur_slot = tonumber(p.slot)
        local cur_count = tonumber(p.count)
        if cur_slot >= min_slot and cur_slot <= max_slot then
            all_severities[severity_id].all_slots[cur_slot] = cur_count + (all_severities[severity_id].all_slots[cur_slot] or 0)
        elseif cur_slot < min_slot then -- alerts engaged before the interval start time
            all_severities[severity_id].all_slots[min_slot] = cur_count + (all_severities[severity_id].all_slots[min_slot] or 0)
        end
    end

    return self:_prepare_count_by_severity_and_time_series(all_severities, min_slot, max_slot, time_slot_width)
end

-- With duration support (use tstamp and tstamp_end as interval)
-- TODO This should be extended to also show engaged alerts with tstamp < begin (note they have tstamp_end = 0) 
--[[
function alert_store:count_by_severity_and_time_historical()
   local table_name = self:get_table_name()
   -- Preserve all the filters currently set
   local min_slot, max_slot, time_slot_width = self:_count_by_time_get_bounds()
   local where_clause = self:build_where_clause()
   local q

   -- TODO
   -- In order to make this work properly the time filter generated by add_time_filter
   -- should handle tstamp_end, however this field is not indexed, thus such a filter
   -- can lead to performance degradation.

   -- Group by according to the timeslot, that is, the alert timestamp MODULO the slot width
   if(ntop_clickhouse_enabled) then
      q = string.format("SELECT severity, (toUnixTimestamp(tstamp) - toUnixTimestamp(tstamp) %% %u) as slot, (toUnixTimestamp(tstamp_end) - toUnixTimestamp(tstamp_end) %% %u) as slot_end, count(*) count FROM %s WHERE %s GROUP BY severity, slot, slot_end ORDER BY severity, slot ASC",
         time_slot_width, time_slot_width, table_name, where_clause)
   else
      q = string.format("SELECT severity, (tstamp - tstamp %% %u) as slot, (tstamp_end - tstamp_end %% %u) as slot_end, count(*) count FROM %s WHERE %s GROUP BY severity, slot, slot_end ORDER BY severity, slot ASC",
         time_slot_width, time_slot_width, table_name, where_clause)
   end

   local q_res = interface.alert_store_query(q) or {}

   local all_severities = {}

   -- Read points from the query
   for _, p in ipairs(q_res) do
      local severity_id = tonumber(p.severity)

      if not all_severities[severity_id] then all_severities[severity_id] = {} end
      if not all_severities[severity_id].all_slots then all_severities[severity_id].all_slots = {} end

      -- Make sure slots are within the requested bounds
      local cur_slot = tonumber(p.slot)
      local cur_slot_end = tonumber(p.slot_end)
      local cur_count = tonumber(p.count)
      if not (cur_slot > max_slot or cur_slot_end < min_slot) then -- engaged in the selected interval
         if not cur_slot_end or cur_slot_end == 0 then -- set end to begin if not set
            cur_slot_end = cur_slot
         end
         while cur_slot <= cur_slot_end do -- for all the slots in interval
            if cur_slot >= min_slot and cur_slot <= max_slot then -- check range
               all_severities[severity_id].all_slots[cur_slot] = (all_severities[severity_id].all_slots[cur_slot] or 0) + cur_count
            end
            cur_slot = cur_slot + time_slot_width
         end

      end
   end

   return self:_prepare_count_by_severity_and_time_series(all_severities, min_slot, max_slot, time_slot_width)
end
--]]

-- ##############################################

-- @brief Performs a query and counts the number of records in multiple time slots using the old response format (CheckMK integration)
function alert_store:count_by_24h_historical()
    local table_name = self:get_table_name()
    local group_by = "hour"
    local time_slot_width = "3600"
    local where_clause = self:build_where_clause()

    -- Group by according to the timeslot, that is, the alert timestamp MODULO the slot width
    local q
    if ntop_clickhouse_enabled then
        q = string.format(
            "SELECT (toUnixTimestamp(tstamp) - toUnixTimestamp(tstamp) %% %u) as hour, count(*) count FROM %s WHERE %s GROUP BY hour",
            time_slot_width, table_name, where_clause)
    else
        q = string.format("SELECT (tstamp - tstamp %% %u) as hour, count(*) count FROM %s WHERE %s GROUP BY hour",
            time_slot_width, table_name, where_clause)
    end

    local q_res = interface.alert_store_query(q) or {}

    local res = alert_utils.formatOldTimeseries(q_res, self._epoch_begin, self._epoch_end)

    return res
end

-- ##############################################

-- @brief Performs a query and counts the number of records in multiple time slots using the old response format (CheckMK integration)
function alert_store:count_by_24h_engaged(filter, severity)
    local group_by = "hour"
    local time_slot_width = "3600"
    local where_clause = self:build_where_clause()
    local entity_id_filter = tonumber(self._alert_entity and self._alert_entity.entity_id) -- Possibly set in subclasses constructor
    local entity_value_filter = filter
    local alert_id_filter = nil
    local severity_filter = nil
    local role_filter = nil

    local alerts = self:_get_engaged_alerts(entity_id_filter, entity_value_filter, alert_id_filter, severity_filter)

    q_res = self:filter_alerts(alerts)

    -- Query done, now format the array
    local res = alert_utils.formatOldTimeseries(q_res, self._epoch_begin, self._epoch_end)

    return res
end

-- ##############################################

-- Old timeseries --
-- @brief Count from memory (engaged) or database (historical)
-- @return Alert counters divided into severity and time slots
function alert_store:count_by_24h()
    -- Add filters
    self:add_request_filters()
    -- Add limits and sort criteria
    self:add_request_ranges()

    if self._status == alert_consts.alert_status.engaged.alert_status_id then -- Engaged
        return self:count_by_24h_engaged() or {}
    else -- Historical
        return self:count_by_24h_historical() or {}
    end
end

-- ##############################################

-- @brief Count from memory (engaged) or database (historical)
-- @return Alert counters divided into severity and time slots
function alert_store:count_by_severity_and_time()
    -- Add filters
    self:add_request_filters()
    -- Add limits and sort criteria
    self:add_request_ranges()

    -- old queries, integration with CheckMK
    if self._status == alert_consts.alert_status.engaged.alert_status_id then -- Engaged
        return self:count_by_severity_and_time_engaged() or 0
    else -- Historical
        return self:count_by_severity_and_time_historical() or 0
    end
end

-- ##############################################

-- @brief Performs a query for the top alerts by alert count
function alert_store:top_alert_id_historical_by_count()
    self:add_request_filters()
    local table_name = self:get_table_name()
    -- Preserve all the filters currently set
    local where_clause = self:build_where_clause()
    local limit = 10

    local q = string.format(
        "SELECT alert_id, sum(score), count(*) as count  FROM %s WHERE %s GROUP BY alert_id ORDER BY count DESC LIMIT %u",
        table_name, where_clause, limit)

    if not self._alert_entity then
        -- For the all view alert_entity is read from the database
        q = string.format(
            "SELECT entity_id, alert_id, sum(score), count(*) as count  FROM %s WHERE %s GROUP BY entity_id, alert_id ORDER BY count DESC LIMIT %u",
            table_name, where_clause, limit)
    end

    local q_res = interface.alert_store_query(q) or {}

    return q_res
end

-- ##############################################

-- @brief Child stats
function alert_store:_get_additional_stats()
    return {}
end

-- ##############################################

-- @brief Stats used by the dashboard
-- @param which (Optional) Stats to compute
function alert_store:get_stats(which)
    -- Add filters
    self:add_request_filters()

    -- Get child stats
    local stats = self:_get_additional_stats(which)

    stats.count = self:count()
    stats.top = stats.top or {}

    if not which or which == "alert_id" then
        stats.top.alert_id = self:top_alert_id_historical_by_count()
    end

    return stats
end

-- ##############################################

-- @brief Format top alerts returned by get_stats() for top.lua
function alert_store:format_top_alerts(stats, count)
    local top_alerts = {}

    for n, value in pairs(stats or {}) do
        if self._top_limit > 0 and n > self._top_limit then
            break
        end

        local entity_id
        if self._alert_entity then
            entity_id = self._alert_entity.entity_id
        else
            -- all view
            entity_id = value.entity_id
        end

        local label = alert_consts.alertTypeLabel(tonumber(value.alert_id), true, entity_id)

        local alert_info = {
            key = "alert_id",
            value = tonumber(value.alert_id),
            label = shortenString(label, s_len),
            title = label
        }

        if value.count and count then
            alert_info.count = math.floor((tonumber(value.count) * 100) / count)
        end
        if value.severity then
            alert_info.severity = value.severity
            alert_info.severity_label = i18n(alert_consts.alertSeverityById(value.severity).i18n_title)
        end

        top_alerts[#top_alerts + 1] = alert_info
    end

    return top_alerts
end

-- ##############################################

-- @brief Format generic top returned by get_stats() for top.lua
function alert_store:format_top_generic(stats, count, field, format_fcn)
    local top = {}

    for n, value in pairs(stats) do
        if self._top_limit > 0 and n > self._top_limit then
            break
        end

        local label = format_fcn(value[field])

        local info = {
            key = field,
            value = value[field],
            label = shortenString(label, s_len),
            title = label
        }

        if value.count and count then
            info.count = math.floor((tonumber(value.count) * 100) / count)
        end
        if value.severity then
            info.severity = value.severity
            info.severity_label = i18n(alert_consts.alertSeverityById(value.severity).i18n_title)
        end

        top[#top + 1] = info
    end

    return top
end

-- ##############################################

-- @brief Performs a query for the top by field count
function alert_store:top_generic_historical(field, excluded_field_values)
    -- Preserve all the filters currently set
    local where_clause = self:build_where_clause()

    -- Filter out fields
    for _, v in ipairs(excluded_field_values or {}) do
        where_clause = where_clause .. " AND " .. field .. " != "
        if type(v) == 'string' then
            where_clause = where_clause .. "'" .. v .. "'"
        else
            where_clause = where_clause .. v
        end
    end

    -- Run query
    local q_res = {}
    if ntop_clickhouse_enabled then
        local q = string.format(
            "SELECT %s, COUNT(*) AS count FROM %s WHERE %s GROUP BY %s ORDER BY count DESC LIMIT %u",
            field, self._table_name, where_clause, field, self._top_limit)

        q_res = interface.alert_store_query(q) or {}
    end

    return q_res
end


-- ##############################################

-- @brief Stats used by the dashboard
function alert_store:get_top_limit()
    return self._top_limit
end

-- ##############################################

-- @brief Stats used by the dashboard
function alert_store:set_top_limit(l)
    self._top_limit = l
end

-- ##############################################
-- REST API Utility Functions
-- ##############################################

-- @brief Handle count requests (GET) from memory (engaged) or database (historical)
-- @return Alert counters divided into severity and time slots
function alert_store:count_by_severity_and_time_request()
    local res = {
        series = {},
        colors = {}
    }

    local count_data = 0
    local by_24h = toboolean(_GET["by_24h"]) or false

    if by_24h then
        return self:count_by_24h()
    else
        count_data = self:count_by_severity_and_time()
    end

    for _, severity in pairsByField(alert_severities, "severity_id", rev) do
        if (count_data[severity.severity_id] ~= nil) then
            res.series[#res.series + 1] = {
                name = i18n(severity.i18n_title),
                data = count_data[severity.severity_id]
            }
            res.colors[#res.colors + 1] = severity.color
        end
    end

    if table.len(res.series) == 0 and count_data[0] ~= nil then
        res.series[#res.series + 1] = {
            name = i18n("alerts_dashboard.no_alerts"),
            data = count_data[0]
        }
        res.colors[#res.colors + 1] = "#ccc"
    end

    return res
end

-- ##############################################

-- @brief Handle alerts select request (GET) from memory (engaged) or database (historical)
-- @param filter A filter on the entity value (no filter by default)
-- @param select_fields The fields to be returned (all by default or in any case for engaged)
-- @return Selected alerts, and the total number of alerts
function alert_store:select_request(filter, select_fields, download --[[ Available only with ClickHouse ]] , debug, noLimit)

    -- Add filters
    self:add_request_filters()
    local is_engaged = self._status == alert_consts.alert_status.engaged.alert_status_id
    if is_engaged then -- Engaged
        -- Add limits and sort criteria
        self:add_request_ranges()
        self:limit_list_rows()

        local alerts, total_rows = self:select_engaged(filter, debug)

        return alerts, total_rows, {}, is_engaged
    else -- Historical

        -- Handle Custom Queries (query_preset)
        local p = _GET["query_preset"] -- Example: &query_preset=contacts
        if not isEmptyString(p) and ntop_is_enterprise_l then
            package.path = dirs.installdir .. "/scripts/lua/pro/modules/?.lua;" .. package.path
            local db_query_presets = require "db_query_presets"

            local query_presets = db_query_presets.get_presets(
                os_utils.fixPath(dirs.installdir .. "/scripts/historical/alerts/" .. self._alert_entity.alert_store_name))

            if query_presets[p] then
                local preset = query_presets[p]
                -- Select fields
                if not isEmptyString(preset.select.sql) then
                    select_fields = preset.select.sql
                end

                -- Filters
                if preset.filters and not isEmptyString(preset.filters.sql) then
                    filter = preset.filters.sql -- append to where
                end

                -- Group by fields
                if not isEmptyString(preset.groupby.sql) then
                    self:group_by(preset.groupby.sql)
                end

                -- Sort by field

                local sort_column = _GET["sort"]
                local sort_order = _GET["order"]
                self:add_order_by(sort_column, sort_order)

                -- Check if the selected sort column is valid, use the preset default otherwise
                if #preset.sortby.items > 0 then
                    if not self._order_by or not self._order_by.sort_column or
                        (not table.contains(preset.groupby.items, self._order_by.sort_column, (function(n)
                            return n.name == self._order_by.sort_column
                        end)) and not table.contains(preset.select.items, self._order_by.sort_column, (function(n)
                            return n.func and n.name == self._order_by.sort_column
                        end))) then
                        -- No order by column or invalid column, using default from preset
                        self:set_order_by(preset.sortby.items[1].name, preset.sortby.items[1].order)
                    end
                end
            end
        end

        -- Count
        local total_row = self:count()
        self._known_total_count = total_row -- Reused by select_historical to avoid counting twice

        -- Add limits and sort criteria only after the count has been done
        self:add_request_ranges()
        -- The CSV download is streamed by ClickHouse, noLimit is for the telemetry
        if not download and not noLimit then
            self:limit_list_rows()
        end

        local res, info =
            self:select_historical(filter, select_fields, download --[[ Available only with ClickHouse ]], noLimit )

        return res, total_row, info, is_engaged
    end
end

-- ##############################################

function alert_store:get_earliest_available_epoch(status)
    local table_name = self:get_table_name()
    -- Add filters (only needed for the status, must ignore all other filters)
    self:add_status_filter(status)
    local cached_epoch_key =
        string.format(EARLIEST_AVAILABLE_EPOCH_CACHE_KEY, self:ifid_2_db_ifid(self:get_ifid()), table_name, self._status)
    local earliest = 0

    -- Check if epoch has already been cached
    local cached_epoch = ntop.getCache(cached_epoch_key)
    if not isEmptyString(cached_epoch) then
        -- If found in cache, return it
        return tonumber(cached_epoch)
    end

    if status == "engaged" then
        local res = self:select_engaged()
        for k, v in pairsByField(res, "tstamp", asc) do
            -- Take the first
            earliest = v["tstamp"]
            break
        end
    else -- Historical
        local q
        local extra_cond = ""
        local alert_status_cond = self:_build_alert_status_condition(status)
        if alert_status_cond then
            extra_cond = " AND " .. alert_status_cond
        end
        if ntop_clickhouse_enabled then
            q = string.format(
                " SELECT toUnixTimestamp(tstamp) earliest_epoch FROM `%s` WHERE interface_id = %d %s ORDER BY tstamp ASC LIMIT 1",
                table_name, interface.getId(), extra_cond)
        else
            q = string.format(
                " SELECT tstamp earliest_epoch FROM `%s` WHERE interface_id = %d %s ORDER BY tstamp ASC LIMIT 1",
                table_name, interface.getId(), extra_cond)
        end

        local res = interface.alert_store_query(q)
        if res and res[1] and tonumber(res[1]["earliest_epoch"]) then
            -- Cache and return the number as read from the DB
            ntop.setCache(cached_epoch_key, res[1]["earliest_epoch"], 600 --[[ Cache for 5 mins --]] )
            earliest = tonumber(res[1]["earliest_epoch"])
        end
    end

    -- Cache the value
    ntop.setCache(cached_epoch_key, string.format("%u", earliest), earliest == 0 and 60 or 600)

    return earliest
end

-- ##############################################

-- @brief Possibly overridden in subclasses to add additional filters from the request
function alert_store:_add_additional_request_filters()
end

-- ##############################################

-- @brief Add ip filter
function alert_store:add_alert_id_filter(alert_id)
    self:add_filter_condition('alert_id', 'eq', alert_id, 'number');
end

-- ##############################################

-- @brief Add filters according to what is specified inside the REST API
function alert_store:add_request_filters(is_write)
    local ifid = self:ifid_2_db_ifid(self:get_ifid())
    local status = _GET["status"] -- Tab: engaged, require-attention (historical), all (any)
    local epoch_begin = tonumber(_GET["epoch_begin"])
    local epoch_end = tonumber(_GET["epoch_end"])
    local alert_id = _GET["alert_id"] or _GET["alert_type"] --[[ compatibility ]] --
    local alert_category = _GET["alert_category"]
    local alert_status = _GET["alert_status"]
    local alert_severity = _GET["severity"] or _GET["alert_severity"]
    local score = _GET["score"]
    local rowid = _GET["row_id"]
    local tstamp = _GET["tstamp"]
    local info = _GET["info"]
    local description = _GET["description"]
    local issue_id = _GET["issue_id"]

    self:add_status_filter(status, is_write)
    self:add_time_filter(epoch_begin, epoch_end, is_write)

    self:add_filter_condition_list('alert_id', alert_id, 'number')
    self:add_filter_condition_list('alert_category', alert_category, 'number')
    self:add_filter_condition_list('alert_status', alert_status, 'number')
    self:add_filter_condition_list('severity', alert_severity, 'number')
    self:add_filter_condition_list('score', score, 'number')
    self:add_filter_condition_list('tstamp', tstamp, 'number')
    self:add_filter_condition_list('info', info, 'string')

    self:add_filter_condition_list('description', description)

    if self:_has_issue_id_column() then
        self:add_filter_condition_list('issue_id', issue_id, 'number')
    end

    if (ntop_clickhouse_enabled) then
        -- Clickhouse db has the column 'interface_id', filter by that per interface
        -- (no filter in lightview: alerts of any interface)
        if ifid ~= self:ifid_2_db_ifid(getSystemInterfaceId()) and not self:is_lightview() then
            self:add_filter_condition_list('interface_id', ifid, 'number')
        end
        self:add_filter_condition_list('rowid', rowid, 'string')
    else
        self:add_filter_condition_list('rowid', rowid, 'number')
    end

    self:_add_additional_request_filters()
end

-- ##############################################

-- @brief Whether the alerts of this store are linked to issues with the issue_id column
--        Possibly overridden in subclasses
function alert_store:_has_issue_id_column()
    return true
end

-- ##############################################

-- @brief Possibly overridden in subclasses to get info about additional available filters
function alert_store:_get_additional_available_filters()
    return {}
end

-- ##############################################

-- @brief Get info about available filters
function alert_store:get_available_filters()
    local additional_filters = self:_get_additional_available_filters()

    local filters = {
        alert_id = flowfilter_utils.defined_filters.alert_id,
        alert_category = flowfilter_utils.defined_filters.alert_category,
        severity = flowfilter_utils.defined_filters.severity,
        score = flowfilter_utils.defined_filters.score,
        description = flowfilter_utils.defined_filters.description
    }

    -- Issues: Enterprise XXL+ with the issues enabled
    if self:_has_issue_id_column() and ntop.issuesIsEnabled and ntop.issuesIsEnabled() then
        filters.issue_id = flowfilter_utils.defined_filters.issue_id
    end

    return table.merge(filters, additional_filters)
end

-- ##############################################

-- @brief Rows of a list: rest_utils.consts.list_length.default without "length", at most .max
function alert_store:limit_list_rows()
    self:add_limit(rest_utils.consts.list_length.default, tonumber(_GET["start"]))
    self._limit = math.min(tonumber(self._limit), rest_utils.consts.list_length.max)
end

-- ##############################################

-- @brief Add offset, limit, and group by filters according to what is specified inside the REST API
function alert_store:add_request_ranges()
    local start = tonumber(_GET["start"]) --[[ The OFFSET: default no offset --]]
    local length = tonumber(_GET["length"]) --[[ The LIMIT: see limit_list_rows() --]]
    local sort_column = _GET["sort"]
    local sort_order = _GET["order"]

    if length then
        tablePreferences("rows_number", length)
    end

    self:add_limit(length, start)
    self:add_order_by(sort_column, sort_order)
end

-- ##############################################

-- define the base record names of the document, both json and csv
-- add a new record name here if you want to add a new base element
-- name: the actual record name
-- export: use only in csv export, true the record is included in the csv, false otherwise
-- in case an element is a table by default the 'value' key is exported, if you want to export multiple fields
-- add an 'element' array specifing the field names to export, for example:
-- MSG = { name = "msg", export = true, elements = {"name", "value"}}
local BASE_RNAME = {
    FAMILY = {
        name = "family",
        export = true
    },
    ROW_ID = {
        name = "row_id",
        export = false
    },
    TSTAMP = {
        name = "tstamp",
        export = true
    },
    ALERT_ID = {
        name = "alert_id",
        export = true
    },
    ALERT_CATEGORY = {
        name = "alert_category",
        export = true
    },
    SCORE = {
        name = "score",
        export = true
    },
    SEVERITY = {
        name = "severity",
        export = true
    },
    DURATION = {
        name = "duration",
        export = true
    },
    COUNT = {
        name = "count",
        export = true
    },
    SCRIPT_KEY = {
        name = "script_key",
        export = false
    },
    USER_LABEL = {
        name = "user_label",
        export = true
    }
}

-- @brief Convert a hex tags_map string from the DB into an array of {id, name, color} tag objects
function alert_store:format_tags_map(tags_hex)
    local tags_array = {}
    if not isEmptyString(tags_hex) then
        local tags_bitmap = tonumber(tags_hex, 16) or 0
        if tags_bitmap ~= 0 then
            for _, tag in ipairs(tag_badge_utils.getTags()) do
                if ((tags_bitmap >> tag.id) & 1) == 1 then
                    tags_array[#tags_array + 1] = { id = tag.id, name = tag.name, color = tag.color }
                end
            end
        end
    end
    return tags_array
end

-- @brief Convert an alert coming from the DB (value) to a record returned by the REST API
function alert_store:format_json_record_common(value, entity_id, no_html)
    local record = {}

    -- Note: this record is rendered by
    -- the alert tables (httpdocs/tables_config/alert_<family>.json)

    record[BASE_RNAME.FAMILY.name] = self:get_family()

    record[BASE_RNAME.ROW_ID.name] = value["rowid"]

    local score = tonumber(value["score"])
    local severity_id = map_score_to_severity(score)
    local severity = alert_consts.alertSeverityById(severity_id)

    local tstamp = tonumber(value["alert_tstamp"] or value["tstamp"])
    local tstamp_formatted = format_utils.formatPastEpochShort(tstamp)
    local tstamp_title = tstamp_formatted

    local tstamp_end = tonumber(value["tstamp_end"] or "0")
    if tstamp_end ~= 0 then
        tstamp_title = tstamp_title .. " - " .. format_utils.formatPastEpochShort(tstamp_end)
    end
    
    record[BASE_RNAME.TSTAMP.name] = {
        value = tstamp,
        label = tstamp_formatted,
        title = tstamp_title,
        highlight = severity.color
    }

    record[BASE_RNAME.ALERT_ID.name] = {
        value = value["alert_id"],
        label = alert_consts.alertTypeLabel(tonumber(value["alert_id"]), no_html, entity_id)
    }

    local category = alert_category_utils.getCategoryById(tonumber(value["alert_category"]))
    record[BASE_RNAME.ALERT_CATEGORY.name] = {
        value = value["alert_category"],
        label = i18n(category.i18n_title),
        icon = category.icon
    }

    record[BASE_RNAME.SCORE.name] = {
        value = score,
        label = format_utils.formatValue(score),
        color = severity.color
    }

    local severity_label = ""
    if severity then
        if no_html then
            severity_label = i18n(severity.i18n_title)
        else
            severity_label = "<i class='" .. severity.icon .. "' style='color: " .. severity.color ..
                                 "!important' title='" .. i18n(severity.i18n_title) .. "'></i> "
        end
    end

    record[BASE_RNAME.SEVERITY.name] = {
        value = severity_id,
        label = severity_label,
        color = severity.color
    }

    record[BASE_RNAME.USER_LABEL.name] = value["user_label"]

    if tonumber(value["duration"]) then
        record[BASE_RNAME.DURATION.name] = tonumber(value["duration"])
    elseif tonumber(value["tstamp_end"]) and tonumber(value["tstamp"]) then
        record[BASE_RNAME.DURATION.name] = (tonumber(value["tstamp_end"]) - tonumber(value["tstamp"]))
    else
        record[BASE_RNAME.DURATION.name] = 0 -- unable to compute
    end

    record[BASE_RNAME.COUNT.name] = tonumber(value["count"]) or 1

    local alert_json = {}
    if not isEmptyString(value["json"]) then
        alert_json = alert_utils.getSharedDecodedAlertJson(value)
    end

    record[BASE_RNAME.SCRIPT_KEY.name] = alert_json["alert_generation"] and alert_json["alert_generation"]["script_key"]

    if self._alert_entity ~= alert_entities.flow then
        local is_engaged = self._status == alert_consts.alert_status.engaged.alert_status_id or
           (value.alert_status and tonumber(value.alert_status) == alert_consts.alert_status.engaged.alert_status_id)
        record["is_engaged"] = is_engaged
    end

    return record
end

-- Convert from table to CSV string
function alert_store:to_csv(documents)
    -- rows are joined once at the end: appending each of them to a string
    -- copies the whole output at every row (quadratic in the number of alerts)
    local rows = {}

    local rnames = self:get_rnames_to_export()

    -- column heading output
    rows[#rows + 1] = self:build_csv_row_header(rnames)

    for _, document in ipairs(documents) do
        rows[#rows + 1] = self:build_csv_row(rnames, document)
    end

    rows[#rows + 1] = "" -- the last row ends with a newline too

    return table.concat(rows, '\n')
end

function alert_store:get_rnames_to_export()
    local rnames = {}

    for key, value in pairs(self:get_export_base_rnames()) do
        if value.export then
            rnames[key] = value
        end
    end

    for key, value in pairs(self:get_rnames()) do
        if value.export then
            rnames[key] = value
        end
    end

    return rnames
end

-- do not override in subclasses
function alert_store:get_export_base_rnames()
    return BASE_RNAME
end

-- to add new elements in subclasses define a RNAME table in subclass and returned it overring this function
function alert_store:get_rnames()
    return {}
end

-- do not override in subclasses
function alert_store:build_csv_row_header(rnames)
    local row = ""

    for _, value in pairsByKeys(rnames) do
        if value["elements"] == nil then
            row = row .. CSV_SEPARATOR .. value.name
        else
            for _, element in ipairs(value.elements) do
                row = row .. CSV_SEPARATOR .. value.name .. "_" .. string.gsub(element, "%.", "_")
            end
        end
    end

    row = string.sub(row, 2) -- remove first separator

    return row;
end

function alert_store:build_csv_row(rnames, document)
    local row = ""

    for _, rname in pairsByKeys(rnames) do
        local doc_value = document[rname.name]
        if type(doc_value) ~= "table" then
            row = row .. self:build_csv_row_single_element(doc_value)
        else
            if rname["elements"] ~= nil then
                row = row .. self:build_csv_row_multiple_elements(doc_value, rname.elements)
            else
                row = row .. self:build_csv_row_single_element(doc_value.value)
            end
        end
    end

    row = string.sub(row, 2) -- remove first separator

    return row
end

function alert_store:build_csv_row_single_element(value)
    return CSV_SEPARATOR .. self:escape_csv(tostring(value or ""))
end

function alert_store:build_csv_row_multiple_elements(value, elements)
    local row = ""
    for _, element in ipairs(elements) do
        local splitted = string.split(element, "%.")
        if (splitted == nil) then
            row = row .. CSV_SEPARATOR .. self:escape_csv(tostring(value[element]))
        else
            if #splitted > 2 then
                row = row ..
                          self:build_csv_row_multiple_elements(value[splitted[1]], self:rebuild_sub_elements(splitted))
            else
                row = row .. CSV_SEPARATOR .. self:escape_csv(tostring(value[splitted[1]][splitted[2]]))
            end
        end
    end
    return row
end

function alert_store:rebuild_sub_elements(splitted)
    local tmp_elements = {}
    for i = 2, #splitted, 1 do
        tmp_elements[#tmp_elements + 1] = splitted[i]
    end
    return {table.concat(tmp_elements, ".")}
end

-- Used to escape "'s by to_csv
function alert_store:escape_csv(s)
    -- Cells are filled with strings taken from the monitored traffic (URLs, names, ...):
    -- prefix with a ' the characters a spreadsheet evaluates as a formula (CSV injection).
    -- This is done at the beginning of the value and after any character a spreadsheet
    -- may split the file at, as quoting does not keep the value in one cell when the
    -- separator in use is not CSV_SEPARATOR. Plain numbers (e.g. -1) are left untouched.
    if not tonumber(s) then
        s = string.gsub(CSV_SEPARATOR .. s, '([,;|\t\r\n]["%s]*)([=+%-@])', "%1'%2")
        s = string.sub(s, #CSV_SEPARATOR + 1)
    end

    if string.find(s, '[,"|\r\n]') then
        s = '"' .. string.gsub(s, '"', '""') .. '"'
    end
    return s
end

-- ##############################################

function alert_store.get_label_link(label_info, tag, value_info, add_hyperlink)
   local label = label_info
   if type(label) == "table" then label = label.label or "" end

   if add_hyperlink then

      local value = value_info
      if type(value) == "table" then value = value.value or "" end

      return "<a href=\"" .. ntop_http_prefix ..
	 "/lua/alert_stats.lua?status=" .. _GET['status'] .. "&page=" ..
	 _GET['page'] .. "&" .. tag .. "=" .. value ..
	 flowfilter_utils.SEPARATOR .. "eq\" " .. ">" .. (label or "") ..
	 "</a>"
   else
      return label
   end
end

-- ##############################################

-- @brief Deletes old data according to the configuration or up to a safe limit
function alert_store:housekeeping(ifid)
    local table_name = self:get_write_table_name()
    local select_table_name = self:get_table_name()
    local prefs = ntop.getPrefs()

    -- By Number of records

    local max_entity_alerts = prefs.max_entity_alerts
    local limit = math.floor(max_entity_alerts * 0.8) -- deletes 20% more alerts than the maximum number

    local q
    if ntop_clickhouse_enabled then
        q = string.format(
            "ALTER TABLE `%s` DELETE WHERE %s = %d AND %s <= (SELECT %s FROM `%s` WHERE %s = %u ORDER BY %s DESC LIMIT 1 OFFSET %u)",
            table_name, self:get_column_name('interface_id', true), ifid, self:get_column_name('rowid', true),
            self:get_column_name('rowid'), table_name, self:get_column_name('interface_id'), ifid,
            self:get_column_name('rowid'), limit)
    else
        q = string.format(
            "DELETE FROM `%s` WHERE rowid <= (SELECT rowid FROM `%s` ORDER BY rowid DESC LIMIT 1 OFFSET %u)",
            table_name, table_name, limit)
    end

    local deleted = interface.alert_store_write(q)

    -- By Time

    local now = os.time()
    local max_time_sec = prefs.max_num_secs_before_delete_alert
    local expiration_epoch = now - max_time_sec

    if ntop_clickhouse_enabled then
        q = string.format("ALTER TABLE `%s` DELETE WHERE %s = %d AND tstamp < %u", table_name,
            self:get_column_name('interface_id', true), ifid,
            self:get_column_name(self:_get_tstamp_column_name(), true), expiration_epoch)
    else
        q = string.format("DELETE FROM `%s` WHERE tstamp < %u", table_name, expiration_epoch)
    end

    deleted = interface.alert_store_write(q)
end

-- ##############################################

return alert_store
