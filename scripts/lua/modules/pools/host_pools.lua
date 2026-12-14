--
-- (C) 2017-26 - ntop.org
--
-- Module to keep things in common across pools of various type
local dirs = ntop.getDirs()
package.path = dirs.installdir .. "/scripts/lua/modules/pools/?.lua;" .. package.path
package.path = dirs.installdir .. "/scripts/lua/modules/notifications/?.lua;" .. package.path

local clock_start = os.clock()

require "ntop_utils"
require "label_utils"
require "check_redis_prefs"
local pools = require "pools"

-- ##############################################

local host_pools = {}

-- ##############################################

-- A builtin jail for misbehaving hosts
host_pools.DROP_HOST_POOL_ID = 1                -- Keep in sync
host_pools.DROP_HOST_POOL_NAME = "Jailed Hosts" -- Keep in sync with ntop_defines.h DROP_HOST_POOL_NAME

-- ##############################################

function host_pools:create(args)
    -- Instance of the base class
    local _host_pools = pools:create()

    -- Subclass using the base class instance
    self.key = "host"
    -- self is passed as argument so it will be set as base class metatable
    -- and this will actually make it possible to override functions
    local _host_pools_instance = _host_pools:create(self)

    -- Initialize
    local locked = self:_lock()

    if locked then
       -- Init the jail, if not already initialized.
       -- By default, the jail has always empty members
       local jailed_hosts_pool = self:get_pool(host_pools.DROP_HOST_POOL_ID)

       if not jailed_hosts_pool then
	  -- Raw call to persist, no need to go through add_pool as here all the parameters are trusted and
	  -- there's no need to check.
	  self:_persist(host_pools.DROP_HOST_POOL_ID,
			host_pools.DROP_HOST_POOL_NAME,
			{} --[[ no members --]] ,
                        nil --[[ policy ]])

	  ntop.setMembersCache(self:_get_pool_ids_key(),
			       string.format("%d", host_pools.DROP_HOST_POOL_ID))

	  if ntop.isPro and ntop.isPro() and not (ntop.isnEdge and ntop.isnEdge()) then
	     -- Add the default drop policy to the pool
	     package.path = dirs.installdir .. "/pro/scripts/callbacks/system/?.lua;" .. package.path
	     package.path = dirs.installdir .. "/pro/scripts/lua/modules/?.lua;" .. package.path
	     local policy_utils = require "policy_utils"

	     -- Add the default drop policy to the pool
	     policy_utils.set_configuration(host_pools.DROP_HOST_POOL_ID, {
					       rules = {},
					       default_policy = 'drop',
					       pool_id = host_pools.DROP_HOST_POOL_ID,
	     })
	  end
       end

       self:_unlock()
    end

    -- Return the instance
    return _host_pools_instance
end

-- ##############################################

-- @brief Start a pool transaction.
--        See pools:start_transaction() for additional comments
function host_pools:start_transaction()
   -- OVERRIDE
   self.transaction_started = true
   self.transaction_assigned_members = nil
end

-- ##############################################

-- Overwrite the pool name, members
function host_pools:set_pool_policy(pool_id, new_policy)
   return self:edit_pool(pool_id, nil, nil, new_policy)
end
   
-- ##############################################

-- @brief Ends a pool transaction.
function host_pools:end_transaction()
    if self.transaction_started then
        -- Perform end-of-transaction operations. Basically all the operations
        -- that are needed when doing a _persist
        -- Reload pools
        ntop.reloadHostPools()
    end

    self.transaction_started = nil
    self.transaction_assigned_members = nil
end

-- ##############################################

-- @brief Returns a flattened table with pool_member->pool_id pairs
--        See pools:get_assigned_members() for additional comments
function host_pools:get_assigned_members()
    -- OVERRIDE
    -- Reading the members of all pools is expensive. During a transaction (e.g., when binding many members)
    -- they are read once, and then kept updated by _bind_member() and _unbind_member()
    if not self.transaction_started then
        return pools.get_assigned_members(self)
    end

    if not self.transaction_assigned_members then
        self.transaction_assigned_members = pools.get_assigned_members(self)
    end

    return self.transaction_assigned_members
end

-- ##############################################

-- @brief Bind a member to a pool
--        See pools:_bind_member() for additional comments
function host_pools:_bind_member(member, pool_id)
    -- OVERRIDE
    -- Pool members are kept in a set: just add the member which is being bound, without going through a
    -- _persist which would rewrite all the members of the pool
    pool_id = tonumber(pool_id)

    -- Note: If the pool_id is pools.DEFAULT_POOL_ID, then `member` is not associated to any pool, it's safe to just return
    if pool_id == pools.DEFAULT_POOL_ID then
        return true, pools.ERRORS.NO_ERROR
    end

    local pool_name = pool_id and self:_get_pool_detail(pool_id, "name")
    if not pool_name or pool_name == "" then
        return false, pools.ERRORS.GENERIC -- Pool not existing
    end

    local m = self:normalize_member(member)
    ntop.setMembersCache(self:_get_pool_members_key(pool_id), m)

    if self.transaction_assigned_members then
        self.transaction_assigned_members[m] = {pool_id = pool_id, name = pool_name}
    end

    -- The reload is just requested here (it is performed asynchronously), and a single member is written
    -- atomically: differently from _persist, request it even when a transaction is started, so that the
    -- change is applied also when the caller fails before calling end_transaction
    ntop.reloadHostPools()

    return true, pools.ERRORS.NO_ERROR
end

-- ##############################################

-- @brief Unbind a member from the pool it is bound to
--        See pools:_unbind_member() for additional comments
function host_pools:_unbind_member(member, pool_id)
    -- OVERRIDE
    -- Just remove the member which is being unbound, see _bind_member
    ntop.delMembersCache(self:_get_pool_members_key(pool_id), member)
    -- Members stored by older versions (before 86b07aee7f) were not normalized (e.g. lower case MACs)
    ntop.delMembersCache(self:_get_pool_members_key(pool_id), string.lower(member))

    if self.transaction_assigned_members then
        self.transaction_assigned_members[member] = nil
    end

    -- Request the reload even when a transaction is started, see _bind_member
    ntop.reloadHostPools()
end

-- ##############################################

-- @brief Given a member key, returns a table of member details such as member name.
function host_pools:get_member_details(member)

    local res = {}
    local member_name
    local member_type
    local host_info = poolkey2poolinfo(member)
    local address = host_info["host"]

    if isMacAddress(address) then
        member_name = address
        member_type = "mac"
    else
        local network, prefix = splitNetworkPrefix(address)

        if (((isIPv4(network)) and (prefix ~= 32)) or
            ((isIPv6(network)) and (prefix ~= 128))) then
            -- this is a network
            member_name = address
            member_type = "net"
        else
            -- this is an host
            member_name = network
            member_type = "ip"
        end
    end

    host_info["host"] = member_name
    res = {
        name = member_name,
        vlan = host_info["vlan"],
        member = member,
        type = member_type,
        hostkey = hostinfo2hostkey(host_info)
    }

    -- Only the name is relevant for hosts
    return res
end

-- ##############################################

-- @brief Returns a table of all possible host ids, both assigned and unassigned to pool members
function host_pools:get_all_members()
    -- There is not a fixed set of host members for host pools
    return
end

-- ##############################################

function host_pools:_get_pools_prefix_key()
    -- OVERRIDE
    -- Key name is in sync with include/ntop_defines.h
    -- and with former host_pools_nedge.lua
    local key = string.format("ntopng.prefs.host_pools")

    return key
end

-- ##############################################

function host_pools:_get_pool_ids_key()
    -- OVERRIDE
    -- Key name is in sync with include/ntop_defines.h
    -- and with former host_pools_nedge.lua method get_pool_ids_key()
    local key = string.format("%s.pool_ids", self:_get_pools_prefix_key())

    return key
end

-- ##############################################

function host_pools:_get_pool_details_key(pool_id)
    -- OVERRIDE
    -- Key name is in sync with include/ntop_defines.h
    -- and with former host_pools_nedge.lua method get_pool_details_key(pool_id)

    if not pool_id then
        -- A pool id is always needed
        return nil
    end

    local key = string.format("%s.details.%d", self:_get_pools_prefix_key(),
                              pool_id)

    return key
end

-- ##############################################

function host_pools:_get_pool_members_key(pool_id)
    -- Key name is in sync with include/ntop_defines.h
    -- and with former host_pools_nedge.lua method get_pool_members_key(pool_id)

    if not pool_id then
        -- A pool id is always needed
        return nil
    end

    local key = string.format("%s.members.%d", self:_get_pools_prefix_key(),
                              pool_id)

    return key
end

-- ##############################################

-- @brief Returns an array with the pool ids found in the allowed host pools of all the users
-- @note Ids of deleted pools are kept in the users' allowed host pools, so the array may
--       contain ids which are no longer assigned to any pool
function host_pools:_get_users_allowed_pool_ids()
    local res = {}

    for _, user in pairs(ntop.getUsers() or {}) do
        -- Comma-separated list of pool ids, see auth.allowed_host_pools
        for pool_id in string.gmatch(user["allowed_host_pools"] or "", "%d+") do
            res[#res + 1] = tonumber(pool_id)
        end
    end

    return res
end

-- ##############################################

function host_pools:_assign_pool_id()
    -- OVERRIDE
    -- To stay consistent with the old implementation host_pools_nedge.lua
    -- pool_ids are re-used. This means reading the set  of currently used pool
    -- ids, and chosing the minimum not available pool id
    -- This method is called from functions which perform locks so
    -- there's no risk to assign the same id multiple times
    local cur_pool_ids = self:_get_assigned_pool_ids()

    -- The id of a deleted pool is not re-used as long as it is still among the
    -- allowed host pools of a user: the user would silently be granted the new pool
    for _, pool_id in pairs(self:_get_users_allowed_pool_ids()) do
        cur_pool_ids[#cur_pool_ids + 1] = pool_id
    end

    local next_pool_id = pools.MIN_ASSIGNED_POOL_ID

    -- Find the first available pool id which is not in the set
    for _, pool_id in pairsByValues(cur_pool_ids, asc) do
        if pool_id > next_pool_id then break end

        next_pool_id = math.max(pool_id + 1, next_pool_id)
    end

    if next_pool_id >= self:get_max_num_pools() then
        -- Ids are not necessarily contiguous so the check on the number of
        -- pools done by the caller is not enough to guarantee a free id
        traceError(TRACE_ERROR, TRACE_CONSOLE,
                   "No host pool id available: ids still in the allowed host pools of users are not re-used")
        return nil
    end

    ntop.setMembersCache(self:_get_pool_ids_key(),
                         string.format("%d", next_pool_id))

    return next_pool_id
end

-- ##############################################

-- @brief Persist pool details to disk. Possibly assign a pool id
-- @param pool_id The pool_id of the pool which needs to be persisted. If nil, a new pool id is assigned
function host_pools:_persist(pool_id, name, members, policy)
    -- OVERRIDE
    -- Method must be overridden as host pool details and members are kept as hash caches, which are also used by the C++

    -- Default pool name and members cannot be modified
    if pool_id == pools.DEFAULT_POOL_ID then
        name = pools.DEFAULT_POOL_NAME
        members = {}
    end

    -- The cache for the pool
    local pool_details_key = self:_get_pool_details_key(pool_id)
    ntop.setHashCache(pool_details_key, "name", name)

    -- The cache for pool members
    local pool_members_key = self:_get_pool_members_key(pool_id)
    ntop.delCache(pool_members_key)
    for _, member in pairs(members) do
        local m = self:normalize_member(member)
        ntop.setMembersCache(pool_members_key, m)
    end

    -- Members have been rewritten, have them read again
    self.transaction_assigned_members = nil

    -- Policy
    -- NB: the policy is already a string
    ntop.setHashCache(pool_details_key, "policy", (policy or ""));

    -- Only reload if a transaction is not started. If a transaction is in progress
    -- no reload is performed: it is UP TO THE CALLER to call end_transaction and
    -- which will perform these operations
    if not self.transaction_started then
       -- Reload pools
       ntop.reloadHostPools()
    end

    -- Return the assigned pool_id
    return pool_id
end

-- ##############################################

function host_pools:delete_pool(pool_id)
    local ret = false

    local locked = self:_lock()

    if locked then
        -- Make sure the pool exists
        local cur_pool_details = self:get_pool(pool_id)

        if cur_pool_details then
            local ts_utils = require "ts_utils_core"
            -- Remove the key with all the pool details (e.g., with members)
            ntop.delCache(self:_get_pool_details_key(pool_id))

            -- Remove the key with all the pool member details
            ntop.delCache(self:_get_pool_members_key(pool_id))
            self.transaction_assigned_members = nil

            -- Remove the pool_id from the set of all currently existing pool ids
            ntop.delMembersCache(self:_get_pool_ids_key(),
                                 string.format("%d", pool_id))

            -- Delete serialized values and timeseries across all interfaces
            for ifid, ifname in pairs(interface.getIfNames()) do
                -- serialized key is in sync with include/ntop_defines.h constant HOST_POOL_SERIALIZED_KEY
                -- As host pools have stats which are kept on a per-interface basis, all the interfaces need to
                -- be iterated and their historical data deleted
                local serialized_key = "ntopng.serialized_host_pools.ifid_" ..
                                           ifid
                ntop.delHashCache(serialized_key, tostring(pool_id))
                ts_utils.delete("host_pool",
                                {ifid = tonumber(ifid), pool = pool_id})
            end

            -- Reload pools
            ntop.reloadHostPools()

            ret = true
        end

        self:_unlock()
    end

    -- No longer a filter of the notification policies (the default pool is re-created with the same id)
    if ret and pool_id ~= pools.DEFAULT_POOL_ID then
        require("notification_policies").remove_filter_id("host_pools", pool_id)
    end

    return ret
end

-- ##############################################

function host_pools:_get_pool_detail(pool_id, detail)
    local details_key = self:_get_pool_details_key(pool_id)

    return ntop.getHashCache(details_key, detail)
end

-- ##############################################

function host_pools:get_pool_policy(pool_id)
   return (self:_get_pool_detail(pool_id, "policy") or "")
end
   
-- ##############################################

function host_pools:get_pool(pool_id)
    local pool_name = self:_get_pool_detail(pool_id, "name")
    if pool_name == "" then
        return nil -- Pool not existing
    end

    -- Pool members
    local members = ntop.getMembersCache(self:_get_pool_members_key(pool_id))

    local member_details = {}
    if members then
        for _, member in pairs(members) do
            member_details[member] = self:get_member_details(member)
        end
    else
        members = {}
    end

    local policy = self:_get_pool_detail(pool_id, "policy")

    local pool_details = {
        pool_id = tonumber(pool_id),
        name = pool_name,
        members = members,
        member_details = member_details,
	policy = policy,
    }

    -- Upon success, pool details are returned, otherwise nil
    return pool_details
end

-- ##############################################

-- @brief returns the maximum number of pools that can be created
function host_pools:get_max_num_pools()
   local ntop_info = ntop.getInfo()
   return ntop_info["constants.max_num_host_pools"]
end

-- ##############################################

-- @param member a valid pool member
-- @return The pool_id found for the currently selected host.
function host_pools:get_pool_id(member, is_mac)
   local host_info = hostkey2hostinfo(member)
   local address = host_info['host']
   local vlan = host_info['vlan']
   local is_mac = is_mac or false

   local res = interface.findMemberPool(address, vlan, is_mac)

   if res and res.pool_id then return res.pool_id end

   return host_pools.DEFAULT_POOL_ID
end

-- ##############################################

-- @brief Returns an IPv4 network without host bits and without leading zeros, nil if it is not valid
local function normalize_ipv4_network(address, prefix)
    local octets = {address:match("^(%d+)%.(%d+)%.(%d+)%.(%d+)$")}
    local network = 0

    if #octets ~= 4 or prefix > 32 then return nil end

    for _, octet in ipairs(octets) do
        octet = tonumber(octet)
        if octet > 255 then return nil end
        network = (network << 8) | octet
    end

    network = network & (0xFFFFFFFF << (32 - prefix))

    return string.format("%d.%d.%d.%d", (network >> 24) & 0xFF, (network >> 16) & 0xFF,
                         (network >> 8) & 0xFF, network & 0xFF)
end

-- ##############################################

-- @brief Returns an IPv6 network without host bits, in upper case and with the longest run
--        of zero groups written as ::, nil if it is not valid
-- @param address A valid IPv6 address (see isIPv6)
local function normalize_ipv6_network(address, prefix)
    local function parse_groups(part)
        local groups = {}

        for group in part:gmatch("[^:]+") do
            local a, b, c, d = group:match("^(%d+)%.(%d+)%.(%d+)%.(%d+)$")

            if a then
                -- The last two groups in IPv4 notation (e.g. ::FFFF:1.2.3.4). They are written as all
                -- the other groups, as AddressTree::addAddress takes any member with a dot as an IPv4
                groups[#groups + 1] = (tonumber(a) << 8) | tonumber(b)
                groups[#groups + 1] = (tonumber(c) << 8) | tonumber(d)
            else
                groups[#groups + 1] = tonumber(group, 16)
            end
        end

        return groups
    end

    if prefix > 128 then return nil end

    -- NOTE: :: stands for all the groups which are not written
    local first_groups, last_groups = address:match("^(.-)::(.*)$")
    local groups = parse_groups(first_groups or address)
    last_groups = parse_groups(last_groups or "")

    while #groups + #last_groups < 8 do groups[#groups + 1] = 0 end
    for _, group in ipairs(last_groups) do groups[#groups + 1] = group end

    for i = 1, 8 do
        local network_bits = math.max(0, math.min(16, prefix - 16 * (i - 1)))
        groups[i] = string.format("%X", groups[i] & (0xFFFF << (16 - network_bits)) & 0xFFFF)
    end

    local network = ":" .. table.concat(groups, ":") .. ":"

    for num_groups = 8, 2, -1 do
        local from, to = network:find(":" .. string.rep("0:", num_groups), 1, true)

        if from then return network:sub(2, from - 1) .. "::" .. network:sub(to + 1, -2) end
    end

    return network:sub(2, -2)
end

-- ##############################################

-- @brief Returns the only way in which a member (MAC or CIDR@VLAN) is written, nil if it is not a member.
--        The same host can be written in many ways (e.g. 192.168.1.10/32@0 is also 192.168.1.10/32@00,
--        192.168.1.10/32@4096 and 192.168.001.10/032@0), which are all the same member for HostPools::reloadPool
local function get_normalized_member(member)
    -- A missing VLAN is VLAN 0 and a missing prefix is a host, see HostPools::reloadPool
    local address, vlan = member:match("^([^@]+)@(%d+)$")
    vlan = math.tointeger(tonumber(vlan or "0"))

    if not vlan then return nil end

    address = address or member
    vlan = vlan & 0xFFF -- VLANs are 12 bit, see VLANAddressTree::addAddress

    if address:match("^%x%x:%x%x:%x%x:%x%x:%x%x:%x%x$") then
        return string.upper(address) .. ((vlan ~= 0) and ("@" .. vlan) or "")
    end

    local network, prefix = address:match("^([^/]+)/(%d+)$")
    local is_ipv6 = isIPv6(network or address)
    prefix = math.tointeger(tonumber(prefix or (is_ipv6 and "128" or "32")))

    if not prefix then return nil end

    if is_ipv6 then
        network = normalize_ipv6_network(network or address, prefix)
    else
        network = normalize_ipv4_network(network or address, prefix)
    end

    if not network then return nil end

    return string.format("%s/%d@%d", network, prefix, vlan)
end

-- ##############################################

-- Normalize member, so that the same host or network is always written (and compared) in the same way
function host_pools:normalize_member(member)
    -- OVERRIDE
    -- NOTE: members which are not valid (see is_valid_member) are only converted to upper case
    return get_normalized_member(member) or pools.normalize_member(self, member)
end

-- ##############################################

-- @brief Returns a boolean indicating whether the member is a valid pool member
function host_pools:is_valid_member(member)
    -- A member which cannot be normalized would be stored as it is, and then loaded as another member
    -- (e.g. both 192.168.1.10/32_v4 and 192.168.1.10/32@0.5 are 192.168.1.10/32@0 for HostPools::reloadPool)
    local res = isValidPoolMember(member) and get_normalized_member(member) ~= nil

    return res
end

-- ##############################################

-- @brief Returns available members which don't already belong to any defined pool
function host_pools:get_available_members()
    -- Available host pool memebers is not a finite set
    return nil
end

-- ##############################################

-- Get from redis the throughput type bps or pps
local function getThroughputType()
  local throughput_type = ntop.getCache("ntopng.prefs.thpt_content")
  if throughput_type == "" then throughput_type = "bps" end
  
  return throughput_type
end

-- ##############################################

function host_pools:hostpool2record(ifid, pool_id, pool)
    local format_utils = require "format_utils"
    local record = {}
    local throughput_type = getThroughputType()
    record["key"] = tostring(pool_id)

    local pool_name = self:get_pool_name(pool_id)

    -- prevent error if no pool_name is found
    if not pool_name then
        return record
    end

    local pool_link = "<A HREF='" .. ntop.getHttpPrefix() ..
                          '/lua/hosts_stats.lua?pool=' .. pool_id .. "' title='" ..
                          pool_name .. "'>" .. pool_name .. '</A>'
    record["column_id"] = pool_link

    record["column_hosts"] = format_utils.format_high_num_value_for_tables(pool, "num_hosts")
    record["column_since"] = format_utils.secondsToTime(os.time() - pool["seen.first"] + 1)
    record["column_num_dropped_flows"] = (pool["flows.dropped"] or 0) .. ""

    local tot_bytes = (pool["bytes.sent"] or 0) + (pool["bytes.rcvd"] or 0)
    local delta = ((pool["bytes.sent"] * 100) / tot_bytes)
    local sent2rcvd_pctg = math.floor(delta + 0.5)
    local rcvd2sent_pctg = 100 - sent2rcvd_pctg
    if sent2rcvd_pctg ~= sent2rcvd_pctg then -- tot_bytes is 0
        sent2rcvd_pctg = 0
        rcvd2sent_pctg = 0
    end
    record["column_breakdown"] = format_utils.createBreakdown(sent2rcvd_pctg, rcvd2sent_pctg, "Sent", "Rcvd")

    if (throughput_type == "pps") then
        record["column_thpt"] = format_utils.pktsToSize(pool["throughput_pps"])
    else
        record["column_thpt"] = format_utils.bitsToSize(8 * pool["throughput_bps"])
    end

    record["column_traffic"] = format_utils.bytesToSize(
                                   pool["bytes.sent"] + pool["bytes.rcvd"])

    record["column_chart"] = ""

    if areHostPoolsTimeseriesEnabled(ifid) then
        record["column_chart"] = '<A HREF="' .. ntop.getHttpPrefix() ..
                                     '/lua/pool_details.lua?pool=' .. pool_id ..
                                     '&page=historical"><i class=\'fas fa-chart-area fa-lg\'></i></A>'
    end

    return record
end

-- ##############################################

function host_pools:updateRRDs(ifid, dump_ndpi, verbose, when)
    local ts_utils = require "ts_utils"
    require "ts_5min"

    -- NOTE: requires graph_utils
    for pool_id, pool_stats in pairs(interface.getHostPoolsStats() or {}) do
        ts_utils.append("host_pool:traffic", {
            ifid = ifid,
            pool = pool_id,
            bytes_sent = pool_stats["bytes.sent"],
            bytes_rcvd = pool_stats["bytes.rcvd"]
        }, when)

        ts_utils.append("host_pool:throughput_bps", {
            ifid = ifid,
            pool = pool_id,
            bps = pool_stats["throughput_bps"]
        }, when)

        if pool_id ~= tonumber(host_pools.DEFAULT_POOL_ID) then
            local flows_dropped = pool_stats["flows.dropped"] or 0

            ts_utils.append("host_pool:blocked_flows", {
                ifid = ifid,
                pool = pool_id,
                num_flows = flows_dropped
            }, when)
        end

        -- nDPI stats
        if dump_ndpi then
            for proto, v in pairs(pool_stats["ndpi"] or {}) do
                ts_utils.append("host_pool:ndpi", {
                    ifid = ifid,
                    pool = pool_id,
                    protocol = proto,
                    bytes_sent = v["bytes.sent"],
                    bytes_rcvd = v["bytes.rcvd"]
                }, when)
            end
        end
    end

    -- Also write info on the number of members per pool, both in terms of hosts and l2 devices
    local pools = interface.getHostPoolsInfo() or {}
    for pool, info in pairs(pools.num_members_per_pool or {}) do
        ts_utils.append("host_pool:hosts", {
            ifid = ifid,
            pool = pool,
            num_hosts = info["num_hosts"]
        }, when)
        ts_utils.append("host_pool:devices", {
            ifid = ifid,
            pool = pool,
            num_devices = info["num_l2_devices"]
        }, when)
    end
end

-- ##############################################

return host_pools
