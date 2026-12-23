-- SPDX-License-Identifier: Apache-2.0
-- FSXWorkVehicles: lend a player one work vehicle against a deposit, and
-- pay the deposit back when it returns. Load it after the SDK, base and
-- calls:
--
--   server_script '@fsx_lib/modules/workvehicles/server.lua'
--
--   local lent, code = FSXWorkVehicles.lend(source, { model = 'mule', at = spot, deposit = 50000 })
--   local refund, code = FSXWorkVehicles.giveBack(source, spot)
--
-- The vehicle is not registered to anyone. It is deleted when it comes
-- back, when the player leaves or changes character, and when the package
-- stops. A vehicle that is gone keeps the deposit. A trailer comes and goes
-- with it. A player has one work vehicle at a time across every package.
-- Core access of the package that loads it: profile.read, money.charge,
-- money.pay, operation.read, operation.resolve.
--
-- Key, fuel and other scripts follow it with two server events:
--   fsx_lib:workVehicleLent     { source, entity, netId, trailer?, model,
--                                 plate, fuel, package }
--   fsx_lib:workVehicleRemoved  the same and `returned`, just before the
--                               vehicle is deleted; `returned` is false
--                               when the player did not give it back

FSXKit.needs('workvehicles', 'FSXBase', 'base/server.lua')
FSXKit.needs('workvehicles', 'FSXCalls', 'calls/server.lua')

FSXWorkVehicles = {
    kind = 'bank', -- the account kind deposits come from and go back to
    defaults = {
        deposit = 50000, -- minor units, when lend names none
        returnRange = 25.0, -- metres between the vehicle, the player and the return spot
        clearance = 3.0, -- metres around the spot that must be free
        plate = 'WORK', -- up to 4 letters before the player's number
        warp = true, -- seat the player in it
        fuel = 100.0, -- the level for a fuel script, 0 to 100
    },
}

local RES = GetCurrentResourceName()
local CLAIM = 'workvehicle'
local int = FSXKit.int
local bySource, returned = {}, {}

local function spotTaken(at, radius)
    for _, entity in ipairs(GetAllVehicles()) do
        if DoesEntityExist(entity) and FSXKit.distance(GetEntityCoords(entity), at) < radius then return true end
    end
    return false
end

local function create(model, at, kind)
    local entity = CreateVehicleServerSetter(FSXKit.joaat(model), kind or 'automobile', at.x + 0.0, at.y + 0.0, at.z + 0.0, (at.h or 0.0) + 0.0)
    return entity and entity ~= 0 and entity or nil
end

--- Raise `fsx_lib:<name>` about a record for other server scripts.
local function announce(name, src, record, returnedIt)
    TriggerEvent('fsx_lib:' .. name, {
        source = src, entity = record.entity, netId = record.netId, trailer = record.trailer, model = record.model,
        plate = record.plate, fuel = record.fuel, package = RES, returned = returnedIt,
    })
end

local function remove(src, record, returnedIt)
    announce('workVehicleRemoved', src, record, returnedIt == true)
    for _, entity in ipairs({ record.entity, record.trailer }) do
        if DoesEntityExist(entity) then DeleteEntity(entity) end
    end
end

local function release(src)
    bySource[src] = nil
    exports.fsx_lib:release(src, CLAIM)
end

--- Player `src`'s work vehicle: `{ entity, netId, trailer?, trailerNetId?,
--- deposit, model, plate, fuel, characterId }`, or nil. One that no longer exists is
--- forgotten and its deposit kept.
function FSXWorkVehicles.of(src)
    local record = bySource[src]
    if not record or record.pending then return nil end
    if DoesEntityExist(record.entity) then return record end
    release(src)
    remove(src, record)
    return nil
end

--- Call `fn(src)` after a player gave their vehicle back.
function FSXWorkVehicles.onReturned(fn)
    returned[#returned + 1] = fn
end

local function refund(actor, amount)
    if amount <= 0 then return true end
    local ok, code = FSXCalls.call('money', 'pay', actor, {
        kind = FSXWorkVehicles.kind, amount = tostring(amount), reason = 'work.deposit-refund',
    }, 'money.pay deposit refund')
    if not ok then print(('[%s] a deposit of %d was not paid back: %s'):format(RES, amount, tostring(code))) end
    return ok, code
end

local function spawn(src, spec, at)
    local entity = create(spec.model, at)
    if not entity then return nil end
    local trailer
    local spot = type(spec.trailer) == 'table' and FSXKit.point(spec.trailer.at)
    if spot and type(spec.trailer.model) == 'string' then trailer = create(spec.trailer.model, spot, 'trailer') end
    local plate = type(spec.plate) == 'string' and spec.plate or ('%s%04d'):format(FSXWorkVehicles.defaults.plate:sub(1, 4), src % 10000)
    plate = plate:sub(1, 8)
    SetVehicleNumberPlateText(entity, plate)
    Entity(entity).state:set('fsx:work', RES, true)
    return {
        entity = entity, netId = NetworkGetNetworkIdFromEntity(entity), model = spec.model,
        plate = plate, fuel = FSXWorkVehicles.defaults.fuel,
        trailer = trailer, trailerNetId = trailer and NetworkGetNetworkIdFromEntity(trailer) or nil,
    }
end

--- Lend player `src` a vehicle: `spec = { model, at = { x, y, z, h },
--- deposit?, plate?, trailer? = { model, at } }`. Runs in a thread. Returns
--- its record (see `of`), or nil and a code: INVALID_ARGUMENT, NOT_READY,
--- VEHICLE_OUT, SPOT_TAKEN, SPAWN_FAILED, or why the deposit failed.
function FSXWorkVehicles.lend(src, spec)
    spec = type(spec) == 'table' and spec or {}
    local at, D = FSXKit.point(spec.at), FSXWorkVehicles.defaults
    local deposit = spec.deposit == nil and D.deposit or int(spec.deposit)
    if type(spec.model) ~= 'string' or not at or not deposit or deposit < 0 then return nil, 'INVALID_ARGUMENT' end
    if FSXWorkVehicles.of(src) or bySource[src] then return nil, 'VEHICLE_OUT' end
    local characterId, actor = FSXBase.character(src)
    if not characterId then return nil, 'NOT_READY' end
    if spotTaken(at, D.clearance) then return nil, 'SPOT_TAKEN' end
    if not exports.fsx_lib:claim(src, CLAIM) then return nil, 'VEHICLE_OUT' end
    -- Hold the place while the deposit is charged, so a second request waits.
    local pending = { pending = true }
    bySource[src] = pending
    if deposit > 0 then
        local ok, code = FSXCalls.call('money', 'charge', actor, {
            kind = FSXWorkVehicles.kind, amount = tostring(deposit), reason = 'work.deposit',
        }, 'money.charge deposit')
        if not ok then
            if bySource[src] == pending then release(src) end
            return nil, code
        end
        if bySource[src] ~= pending then -- the player left meanwhile
            refund(actor, deposit)
            return nil, 'NOT_READY'
        end
    end
    local record = spawn(src, spec, at)
    if not record then
        release(src)
        refund(actor, deposit)
        return nil, 'SPAWN_FAILED'
    end
    record.deposit, record.characterId = deposit, characterId
    bySource[src] = record
    announce('workVehicleLent', src, record)
    -- the player's game does it once it has loaded the vehicle: seat.lua
    if D.warp then TriggerClientEvent('fsx_lib:seat', src, record.netId) end
    return record
end

--- Player `src` gives the vehicle back at `at`; both must be within
--- `defaults.returnRange` of it. Runs in a thread. Returns the deposit paid
--- back (0 when there was none), or nil and a code.
function FSXWorkVehicles.giveBack(src, at)
    local record = FSXWorkVehicles.of(src)
    if not record then return nil, 'NO_VEHICLE' end
    at = FSXKit.point(at)
    if not at then return nil, 'INVALID_ARGUMENT' end
    local range = FSXWorkVehicles.defaults.returnRange
    if FSXKit.distance(GetEntityCoords(record.entity), at) > range or not FSXBase.near(src, at, range) then return nil, 'TOO_FAR' end
    local actor = FSX.actor(src)
    if not actor then return nil, 'NOT_READY' end
    release(src)
    remove(src, record, true)
    local ok, code = refund(actor, record.deposit)
    for _, fn in ipairs(returned) do fn(src) end
    if not ok then return nil, code end
    return record.deposit
end

--- Take the vehicle away and keep the deposit.
function FSXWorkVehicles.forget(src)
    local record = bySource[src]
    if not record then return end
    release(src)
    if not record.pending then remove(src, record) end
end

FSXBase.keep(FSX.on('player.closed', function(e)
    local src = type(e) == 'table' and int(e.source)
    if src then FSXWorkVehicles.forget(src) end
end), nil, 'watch player.closed')

AddEventHandler('playerDropped', function()
    FSXWorkVehicles.forget(source)
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= RES then return end
    for src, record in pairs(bySource) do
        if not record.pending then remove(src, record) end
    end
    bySource = {}
end)
