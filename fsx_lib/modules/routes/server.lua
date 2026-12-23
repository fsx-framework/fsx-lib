-- SPDX-License-Identifier: Apache-2.0
-- FSXRoutes on the server: one route of checkpoints per player, checked
-- here at every checkpoint. Load it after the SDK, ui and base, with
-- '@fsx_lib/modules/routes/client.lua' on the client:
--
--   server_script '@fsx_lib/modules/routes/server.lua'
--
--   FSXRoutes.define('courier', { label = 'Courier', cooldownMs = 60000 })
--   FSXRoutes.start(source, 'courier', { points = stops, vehicle = 'work', pay = { perPoint = 500 } })
--   FSXRoutes.on('ended', function(src, run) ... end)
--
-- The client only says "I am there". The server refuses it unless
--   * it names the run and its next checkpoint (a later one is forged: a
--     strike; an earlier one is a late repeat);
--   * the player is within the checkpoint's radius plus slack (else a strike);
--   * the leg took at least minLegMs and length / maxSpeed (under a quarter
--     of that is a strike);
--   * the player drives what the route asks for, with its cargo near.
-- A checkpoint with `progress` also plays a server-timed action, and then
-- everything is checked again. Too many strikes end the run without pay.
--
-- Load before it, when you use them: pay (a route that pays), levels (XP
-- per run), workvehicles (`vehicle = 'work'`). A player runs one route at a
-- time across every package. Core access: profile.read, and what those
-- modules need.

FSXKit.needs('routes', 'FSXUI', 'ui/server.lua')
FSXKit.needs('routes', 'FSXBase', 'base/server.lua')

FSXRoutes = {
    defaults = {
        runsPerHour = 12, -- finished runs per character
        cooldownMs = 30000, -- between two runs of the same route
        xpPerRun = 10,
        xpPerPoint = 0,
        route = {
            radius = 6.0, -- metres, measured on the server
            footRadius = 1.5, -- the same for a point reached on foot
            slack = 4.0, -- extra metres for network lag
            maxSpeed = 70.0, -- metres per second
            minLegMs = 1500, -- shortest time between two checkpoints
            strikes = 4, -- refused arrivals that end the run
            timeoutMs = 20 * 60 * 1000, -- a run with no checkpoint for this long ends
        },
    },
}

local RES = GetCurrentResourceName()
local EVENT = RES .. ':routes'
local CLAIM = 'route'
local MAX_POINTS = 64
local int, num = FSXKit.int, FSXKit.num

local defs, bySource, seq = {}, {}, 0
local listeners = { started = {}, point = {}, ended = {} }
local cooldowns, finished = FSXKit.cooldowns(), FSXKit.window(3600000)
local finish -- below

-- ------------------------------------------------------------ definitions

--- Set the rules of route `id` (1 to 32 of a-z 0-9 _ -): `{ label?,
--- runsPerHour?, cooldownMs?, xpPerRun?, xpPerPoint?, route? = { radius, footRadius,
--- slack, maxSpeed, minLegMs, strikes, timeoutMs } }`, and with the pay
--- module FSXPay.define's limits. true, or nil and why.
function FSXRoutes.define(id, def)
    if type(id) ~= 'string' or #id > 32 or not id:match('^[a-z0-9_%-]+$') then return nil, 'id must be 1-32 of a-z 0-9 _ -' end
    if type(def) ~= 'table' then return nil, 'def must be a table' end
    local D = FSXRoutes.defaults
    local clean = { id = id, label = type(def.label) == 'string' and def.label:sub(1, 64) or id, route = {} }
    for _, key in ipairs({ 'runsPerHour', 'cooldownMs', 'xpPerRun', 'xpPerPoint' }) do
        clean[key] = int(def[key] == nil and D[key] or def[key])
        if not clean[key] or clean[key] < 0 then return nil, key .. ' must be a non-negative integer' end
    end
    local route = type(def.route) == 'table' and def.route or {}
    for key, default in pairs(D.route) do
        local value = num(route[key] == nil and default or route[key])
        if not value or value < 0 or (key == 'maxSpeed' and value == 0) then return nil, 'route.' .. key .. ' must be a positive number' end
        clean.route[key] = value
    end
    if type(FSXPay) == 'table' then
        local ok, why = FSXPay.define(id, def)
        if not ok then return nil, why end
    end
    defs[id] = clean
    return true
end

local function text(v)
    return type(v) == 'string' and v:gsub('%c', ' '):sub(1, 64) or nil
end

local function cleanProgress(p, label)
    if type(p) ~= 'table' then return nil end
    local duration = int(p.duration)
    if not duration or duration < 500 or duration > 60000 then return nil, 'progress lasts 500 to 60000 ms' end
    return {
        label = text(p.label) or label, duration = duration,
        anim = type(p.anim) == 'table' and FSXKit.copy(p.anim) or nil,
        prop = type(p.prop) == 'table' and FSXKit.copy(p.prop) or nil,
    }
end

local function cleanPoint(p, def)
    local at = FSXKit.point(p)
    if not at then return nil, 'needs x, y and z' end
    local radius = num(p.radius) or (p.onFoot == true and def.route.footRadius) or def.route.radius
    if radius < 0.5 or radius > 50 then return nil, 'radius is 0.5 to 50' end
    local progress, why = cleanProgress(p.progress, def.label)
    if why then return nil, why end
    return {
        x = at.x, y = at.y, z = at.z, radius = radius, label = text(p.label), progress = progress,
        onFoot = p.onFoot == true, cargo = p.cargo, nearVehicle = p.nearVehicle == true,
    }
end

--- A clean copy of a route, or nil and why.
local function cleanRoute(spec, def)
    if type(spec) ~= 'table' or type(spec.points) ~= 'table' then return nil, 'points are required' end
    if #spec.points < 1 or #spec.points > MAX_POINTS then return nil, ('a route has 1 to %d points'):format(MAX_POINTS) end
    local points = {}
    for i, p in ipairs(spec.points) do
        local point, why = cleanPoint(p, def)
        if not point then return nil, ('point %d: %s'):format(i, why) end
        points[i] = point
    end
    if spec.vehicle ~= nil and spec.vehicle ~= 'work' and spec.vehicle ~= 'any' then return nil, 'vehicle is work or any' end
    if spec.vehicle == 'work' and type(FSXWorkVehicles) ~= 'table' then return nil, 'load the workvehicles module for vehicle = work' end
    local models
    if type(spec.models) == 'table' then
        models = {}
        for _, m in ipairs(spec.models) do models[FSXKit.joaat(m)] = true end
    end
    local pay = type(spec.pay) == 'table' and spec.pay or {}
    local perPoint, completion = int(pay.perPoint) or 0, int(pay.completion) or 0
    if perPoint < 0 or completion < 0 then return nil, 'pay must not be negative' end
    if perPoint + completion > 0 and type(FSXPay) ~= 'table' then return nil, 'load the pay module for a route that pays' end
    return {
        points = points, vehicle = spec.vehicle, models = models, cargo = spec.cargo == true, cargoNet = int(spec.cargoNet),
        cargoRange = num(spec.cargoRange) or 20.0, perPoint = perPoint, completion = completion,
        label = text(spec.label) or def.label, data = type(spec.data) == 'table' and FSXKit.copy(spec.data) or {},
        payOnQuit = spec.payOnQuit ~= false, blip = type(spec.blip) == 'table' and FSXKit.copy(spec.blip) or nil,
    }
end

-- ------------------------------------------------------------ what others see

--- Call `fn(src, run)` when a run has `started`, reached a `point` or
--- `ended`. `run` is `{ run, id, index, total, earned, data, characterId }`,
--- with `reached` for a point, and `result` (finished, quit, failed,
--- timeout, stopped or dropped), `paid` and `code` at the end.
function FSXRoutes.on(event, fn)
    local list = assert(listeners[event], 'FSXRoutes.on: started, point or ended')
    list[#list + 1] = fn
end

local function summary(run, extra)
    local s = {
        run = run.id, id = run.def.id, index = run.index - 1, total = #run.points,
        earned = run.earned, data = FSXKit.copy(run.data), characterId = run.characterId,
    }
    for k, v in pairs(extra or {}) do s[k] = v end
    return s
end

local function tell(event, src, run, extra)
    for _, fn in ipairs(listeners[event]) do
        local ok, problem = pcall(fn, src, summary(run, extra))
        if not ok then print(('[%s] a route listener failed: %s'):format(RES, tostring(problem))) end
    end
end

local function send(src, kind, payload)
    TriggerClientEvent(EVENT, src, kind, payload)
end

local function view(run)
    local points = {}
    for i, p in ipairs(run.points) do
        points[i] = { x = p.x, y = p.y, z = p.z, radius = p.radius, label = p.label, onFoot = p.onFoot }
    end
    return { id = run.id, label = run.label, index = run.index, points = points, vehicle = run.vehicle, blip = run.blip }
end

local function refusal(code)
    return { code = code, message = FSXBase.text('notice.' .. code) }
end

-- ------------------------------------------------------------ start and stop

local function keyOf(characterId, id)
    return characterId .. '|' .. id
end

--- Start route `id` for player `src`: `{ points, vehicle?, models?, cargo?,
--- cargoNet?, cargoRange?, pay? = { perPoint, completion }, payOnQuit?,
--- label?, blip?, data? }`. Returns the run's number, or nil and a code:
--- NO_ROUTE, NOT_READY, RUN_ACTIVE, COOLDOWN (and the ms left), RUN_LIMIT,
--- INVALID_ARGUMENT or NO_VEHICLE.
function FSXRoutes.start(src, id, spec)
    local def = defs[id]
    if not def then return nil, 'NO_ROUTE' end
    local characterId = FSXBase.character(src)
    if not characterId then return nil, 'NOT_READY' end
    if bySource[src] then return nil, 'RUN_ACTIVE' end
    local key = keyOf(characterId, id)
    local wait = cooldowns.left(key)
    if wait > 0 then return nil, 'COOLDOWN', wait end
    if def.runsPerHour > 0 and finished.sum(key) >= def.runsPerHour then return nil, 'RUN_LIMIT' end
    local run, why = cleanRoute(spec, def)
    if not run then
        print(('[%s] refused route %s: %s'):format(RES, id, why))
        return nil, 'INVALID_ARGUMENT'
    end
    if run.vehicle == 'work' and not FSXWorkVehicles.of(src) then return nil, 'NO_VEHICLE' end
    if not exports.fsx_lib:claim(src, CLAIM) then return nil, 'RUN_ACTIVE' end
    seq = seq + 1
    run.id, run.def, run.characterId = seq, def, characterId
    run.index, run.earned, run.strikes = 1, 0, 0
    run.lastAt, run.lastPos = GetGameTimer(), FSXBase.position(src)
    bySource[src] = run
    send(src, 'run', view(run))
    tell('started', src, run)
    return run.id
end

--- Player `src`'s run (see `on`), or nil.
function FSXRoutes.get(src)
    local run = bySource[src]
    return run and summary(run) or nil
end

--- How long player `src` waits before route `id` can start again, in ms.
function FSXRoutes.cooldownLeft(src, id)
    local characterId = FSXBase.character(src)
    return characterId and cooldowns.left(keyOf(characterId, id)) or 0
end

--- End player `src`'s run: `quit` or `stopped` (default) pay what its
--- checkpoints earned, `failed` pays nothing. Returns whether one ran.
function FSXRoutes.stop(src, result)
    local run = bySource[src]
    if not run then return false end
    return finish(src, run, (result == 'quit' or result == 'failed') and result or 'stopped')
end

local PAID_EARLY = { quit = true, timeout = true, stopped = true }

local function settle(src, run, result, amount)
    local paid, code = 0, nil
    if amount > 0 then
        paid, code = FSXPay.pay(src, run.def.id, amount)
        paid = paid or 0
    end
    if result == 'finished' and type(FSXLevels) == 'table' then
        FSXLevels.add(src, run.def.id, run.def.xpPerRun + run.def.xpPerPoint * #run.points)
    end
    if result ~= 'dropped' then
        send(src, 'end', { id = run.id })
        if paid > 0 then
            FSXBase.tell(src, 'paid', { amount = FSXBase.money(paid), label = run.label }, 'success')
        elseif code then
            FSXBase.tell(src, code == 'BUDGET_EXCEEDED' and 'noBudget' or 'notPaid', { code = code }, 'warning')
        elseif result ~= 'finished' then
            FSXBase.tell(src, 'ended.' .. result, { label = run.label }, 'info')
        end
    end
    tell('ended', src, run, { result = result, paid = paid, code = code })
end

--- End `run` once: release it, start its cooldown, pay and report.
finish = function(src, run, result)
    if bySource[src] ~= run then return false end
    bySource[src] = nil
    exports.fsx_lib:release(src, CLAIM)
    local key = keyOf(run.characterId, run.def.id)
    cooldowns.start(key, run.def.cooldownMs)
    if result == 'finished' then finished.add(key, 1) end
    local amount = 0
    if result == 'finished' then
        amount = run.earned + run.completion
    elseif PAID_EARLY[result] and run.payOnQuit then
        amount = run.earned
    end
    if coroutine.isyieldable() then
        settle(src, run, result, amount)
    else
        CreateThread(function() settle(src, run, result, amount) end)
    end
    return true
end

-- ------------------------------------------------------------ checkpoints

local function strike(src, run, code)
    run.strikes = run.strikes + 1
    if run.strikes < run.def.route.strikes then return nil, refusal(code) end
    finish(src, run, 'failed')
    return FSXBase.refuse(src, 'RUN_FAILED')
end

--- The player's vehicle against the route's: nil, or the refusal code.
local function vehicleProblem(src, run, point)
    local vehicle, driving = FSXBase.vehicleOf(src)
    if point.onFoot then return vehicle and 'ON_FOOT' or nil end
    if not run.vehicle and not run.models then return nil end
    if not vehicle or not driving then return 'WRONG_VEHICLE' end
    if run.vehicle == 'work' then
        local work = FSXWorkVehicles.of(src)
        if not work or work.entity ~= vehicle then return 'WRONG_VEHICLE' end
    end
    if run.models and not run.models[GetEntityModel(vehicle)] then return 'WRONG_VEHICLE' end
    return nil
end

--- The entity that must come along: the one `cargoNet` names, else the
--- work vehicle's trailer.
local function cargoOf(src, run)
    if run.cargoNet then return FSXBase.entity(run.cargoNet) end
    local work = type(FSXWorkVehicles) == 'table' and FSXWorkVehicles.of(src)
    return work and work.trailer
end

local function cargoProblem(src, run, point)
    local function far(entity)
        return not entity or not DoesEntityExist(entity) or FSXKit.distance(GetEntityCoords(entity), point) > run.cargoRange
    end
    if point.nearVehicle then
        local work = type(FSXWorkVehicles) == 'table' and FSXWorkVehicles.of(src)
        if far(work and work.entity) then return 'NO_WORK_VEHICLE' end
    end
    local needs = point.cargo == true or (run.cargo and point.cargo ~= false)
    return needs and far(cargoOf(src, run)) and 'NO_CARGO' or nil
end

--- Every rule of `point`: nil, or the code and whether it is a strike.
local function check(src, run, point)
    local here, rules = FSXBase.position(src), run.def.route
    if not here then return 'NOT_READY', false end
    if FSXKit.distance(here, point) > point.radius + rules.slack then return 'TOO_FAR', true end
    local leg = run.lastPos and FSXKit.distance(run.lastPos, point) or 0
    local least = math.max(rules.minLegMs, math.floor(leg / rules.maxSpeed * 1000))
    local took = GetGameTimer() - run.lastAt
    if took < least then return 'TOO_FAST', took < least / 4 end
    return vehicleProblem(src, run, point) or cargoProblem(src, run, point), false
end

--- Play the checkpoint's action and check it again: nil, or a code.
local function work(src, run, point)
    local p = point.progress
    run.busy = true
    local done = FSXUI.progress(src, {
        label = p.label, duration = p.duration, canCancel = true, anim = p.anim, prop = p.prop,
        disable = { move = true, car = true, combat = true },
    })
    run.busy = false
    if bySource[src] ~= run then return 'NO_RUN' end
    if done ~= true then return 'CANCELLED' end
    return (check(src, run, point))
end

--- Player `src` says they are at checkpoint `args.index` of run `args.run`.
local function reach(src, args)
    local run = bySource[src]
    local index = int(args.index)
    if not run or int(args.run) ~= run.id then return nil, refusal('NO_RUN') end
    if not index then return nil, { code = 'INVALID_ARGUMENT' } end
    if index < run.index then return { index = run.index, done = false } end -- a late repeat
    if index > run.index then return strike(src, run, 'OUT_OF_ORDER') end
    if run.busy then return nil, { code = 'BUSY' } end
    local point = run.points[index]
    local code, isStrike = check(src, run, point)
    if code and isStrike then return strike(src, run, code) end
    if not code and point.progress then code = work(src, run, point) end
    if code then return nil, refusal(code) end
    run.index = index + 1
    run.lastAt = GetGameTimer()
    run.lastPos = { x = point.x, y = point.y, z = point.z }
    run.earned = run.earned + run.perPoint
    tell('point', src, run, { reached = index })
    if bySource[src] ~= run then return { index = run.index, done = true } end -- a listener ended it
    if run.index > #run.points then
        finish(src, run, 'finished')
        return { index = run.index, done = true }
    end
    send(src, 'point', { id = run.id, index = run.index })
    return { index = run.index, done = false }
end

FSXBase.offer('route.reach', reach)
FSXBase.offer('route.quit', function(src)
    return { stopped = FSXRoutes.stop(src, 'quit') }
end)

-- ------------------------------------------------------------ lifecycle

if type(FSXWorkVehicles) == 'table' then
    FSXWorkVehicles.onReturned(function(src)
        local run = bySource[src]
        if run and run.vehicle == 'work' then finish(src, run, 'quit') end
    end)
end

FSXBase.keep(FSX.on('player.closed', function(e)
    local src = type(e) == 'table' and int(e.source)
    local run = src and bySource[src]
    if not run then return end
    if e.reason ~= 'dropped' then send(src, 'end', { id = run.id }) end -- a character change: the player is still here
    finish(src, run, 'dropped')
end), nil, 'watch player.closed')

AddEventHandler('playerDropped', function()
    local run = bySource[source]
    if run then finish(source, run, 'dropped') end
end)

-- Runs without a checkpoint for longer than their timeout end.
CreateThread(function()
    while true do
        Wait(5000)
        local now = GetGameTimer()
        for src, run in pairs(bySource) do
            if now - run.lastAt > run.def.route.timeoutMs and not run.busy then finish(src, run, 'timeout') end
        end
    end
end)
