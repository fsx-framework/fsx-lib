-- SPDX-License-Identifier: Apache-2.0
-- FSXBase on the server: texts and toasts to one player, distance checks
-- from the server's own positions, group and duty checks, alerts to the
-- police or medics, and requests from this package's client. Load it after
-- the SDK, '@fsx_lib/modules/ui/server.lua' and
-- '@fsx_lib/modules/base/shared.lua':
--
--   server_script '@fsx_lib/modules/base/server.lua'
--
-- Core access of the package that loads it: profile.read (group checks).

FSXKit.needs('base', 'FSXUI', 'ui/server.lua')

FSXBase = { disposers = {} }

local RES = GetCurrentResourceName()
FSXBase.RES = RES

-- ------------------------------------------------------------ text

function FSXBase.text(key, vars)
    return FSXKit.text(key, vars)
end

local KINDS = { success = true, info = true, warning = true, error = true }

--- A toast of `notice.<key>` (or "failed" with the code when the locale
--- has no such key) to player `src`.
function FSXBase.tell(src, key, vars, kind)
    local text = FSXBase.text('notice.' .. key, vars)
    if text == 'notice.' .. key then text = FSXBase.text('notice.failed', { code = key }) end
    local ok, sent = pcall(FSXUI.notify, src, { text = text, kind = KINDS[kind] and kind or 'error' })
    return ok and sent == true
end

--- Tell the player and answer an RPC with the code.
function FSXBase.refuse(src, code, vars)
    FSXBase.tell(src, code, vars)
    return nil, { code = code, message = FSXBase.text('notice.' .. code, vars) }
end

--- A message to this resource's client on one player.
function FSXBase.send(src, kind, payload)
    TriggerClientEvent(RES .. ':client', src, kind, payload == nil and {} or payload)
end

function FSXBase.money(minor)
    local digits = type(Config) == 'table' and type(Config.money) == 'table' and Config.money.digits or 2
    local symbol = type(Config) == 'table' and type(Config.money) == 'table' and Config.money.symbol or '$'
    return FSXKit.money(minor, digits, symbol)
end

-- ------------------------------------------------------------ characters

--- The character ID of a ready player and the actor for core calls, or nil.
function FSXBase.character(src)
    local actor = FSX.actor(src)
    if not actor then return nil end
    local profile = FSX.player(actor, 'profile')
    return profile and profile.characterId or nil, actor
end

-- ------------------------------------------------------------ world

--- Player `src`'s ped position as the server sees it, or nil.
function FSXBase.position(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    local c = GetEntityCoords(ped)
    return { x = c.x, y = c.y, z = c.z }
end

--- The distance from player `src` to `point` (`{ x, y, z }`), or nil.
function FSXBase.reach(src, point)
    local here = FSXBase.position(src)
    local p = FSXKit.point(point)
    if not here or not p then return nil end
    return FSXKit.distance(here, p)
end

--- Whether player `src` stands within `range` of `point`.
function FSXBase.near(src, point, range)
    local d = FSXBase.reach(src, point)
    return d ~= nil and d <= range, d
end

--- The entity of a network ID of `entityType` (1 ped, 2 vehicle, 3
--- object; nil any), or nil.
function FSXBase.entity(netId, entityType)
    local n = FSXKit.int(netId)
    if not n or n <= 0 then return nil end
    local entity = NetworkGetEntityFromNetworkId(n)
    if not entity or entity == 0 or not DoesEntityExist(entity) then return nil end
    if entityType and GetEntityType(entity) ~= entityType then return nil end
    return entity
end

--- The distance from player `src` to `entity` in the same bucket, or nil.
function FSXBase.entityReach(src, entity)
    local here = FSXBase.position(src)
    if not here or not DoesEntityExist(entity) then return nil end
    if GetEntityRoutingBucket(entity) ~= GetPlayerRoutingBucket(src) then return nil end
    return FSXKit.distance(here, GetEntityCoords(entity))
end

--- The vehicle player `src` sits in and whether they drive it, or nil.
function FSXBase.vehicleOf(src)
    local ped = GetPlayerPed(src)
    local vehicle = ped and ped ~= 0 and GetVehiclePedIsIn(ped, false) or 0
    if not vehicle or vehicle == 0 then return nil end
    return vehicle, GetPedInVehicleSeat(vehicle, -1) == ped
end

-- ------------------------------------------------------------ groups and duty

--- Whether `src` is in one of `groups` (a list or one ID) at `minGrade` or
--- above, and on duty when `duty` is true: fsx_jobs' duty when it runs
--- (the player's primary job), else the core's (FSX.players onDuty).
function FSXBase.member(src, groups, minGrade, duty)
    if type(groups) == 'string' then groups = { groups } end
    for _, groupId in ipairs(groups or {}) do
        local members = FSX.players({ group = groupId, minGrade = minGrade or 0, onDuty = duty == true and GetResourceState('fsx_jobs') ~= 'started' or nil })
        for _, p in ipairs(members or {}) do
            if p.source == src then
                if not duty or GetResourceState('fsx_jobs') ~= 'started' then return true, groupId end
                local ok, on = pcall(function() return exports.fsx_jobs:isOnDuty(src, groupId) end)
                if ok and on == true then return true, groupId end
            end
        end
    end
    return false
end

--- How many players are on duty in any of `groups`, each counted once.
function FSXBase.onDuty(groups)
    local seen, n = {}, 0
    for _, groupId in ipairs(groups or {}) do
        for _, p in ipairs(FSX.players({ group = groupId, onDuty = true }) or {}) do
            if not seen[p.source] then
                seen[p.source] = true
                n = n + 1
            end
        end
    end
    return n
end

--- A police alert: fsx_jobs' dispatch when it runs, and the local server
--- event `<resource>:alert` for any other dispatch script. `data = { x, y,
--- z, text, code? }`. Returns how many received it through fsx_jobs (0
--- without it).
function FSXBase.alert(service, data, kind, src)
    local n = 0
    if GetResourceState('fsx_jobs') == 'started' then
        local ok, sent = pcall(function() return exports.fsx_jobs:dispatch(service, data) end)
        if ok then n = FSXKit.int(sent) or 0 else print(('[%s] dispatch failed: %s'):format(RES, tostring(sent))) end
    end
    TriggerEvent(RES .. ':alert', { service = service, x = data.x, y = data.y, z = data.z, text = data.text, code = data.code, kind = kind, source = src })
    return n
end

--- A skill check on player `src`'s client (FSX.rpc.ask `skill`,
--- answered by FSXBase.handleSkill): true only for a success that took
--- at least `minStageMs` per stage. Runs in a coroutine.
function FSXBase.skill(src, difficulty, keys, minStageMs, timeoutMs)
    local started = GetGameTimer()
    local reply = FSX.rpc.ask(src, 'skill', { difficulty = difficulty, keys = keys }, { timeoutMs = timeoutMs or 20000 })
    local took = GetGameTimer() - started
    return type(reply) == 'table' and reply.success == true and took >= #difficulty * (minStageMs or 0)
end

-- ------------------------------------------------------------ RPC

local function keep(dispose, err, what)
    if dispose then
        FSXBase.disposers[#FSXBase.disposers + 1] = dispose
    else
        print(('[%s] cannot %s: %s'):format(RES, what, err and err.code or '?'))
    end
    return dispose
end
FSXBase.keep = keep

--- Offer `<resource>:<name>` to this resource's client. One request per
--- player runs at a time when `exclusive` (BUSY otherwise).
local running = {}
function FSXBase.offer(name, fn, exclusive)
    return keep(FSX.rpc.register(RES .. ':' .. name, function(src, args)
        if math.type(src) ~= 'integer' or src < 1 then return nil, { code = 'INVALID_ARGUMENT' } end
        if type(args) ~= 'table' then args = {} end
        if not exclusive then return fn(src, args) end
        if running[src] then return FSXBase.refuse(src, 'BUSY') end
        running[src] = true
        local ok, value, err = pcall(fn, src, args)
        running[src] = nil
        if not ok then error(value, 0) end
        return value, err
    end), nil, 'offer ' .. name)
end

function FSXBase.busy(src)
    return running[src] == true
end

AddEventHandler('playerDropped', function()
    running[source] = nil
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= RES then return end
    for _, dispose in ipairs(FSXBase.disposers) do pcall(dispose) end
end)
