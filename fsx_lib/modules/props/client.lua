-- SPDX-License-Identifier: Apache-2.0
-- Props in the hands during a progress action. Each player's game makes its
-- own copy (never a networked object, which a strict server refuses): the
-- player's own at once, and other players' from the state the server set
-- (modules/props/server.lua). Loaded by fsx_lib only.

FSXProps = {}

local KEY = 'fsx_lib:props'
local MAX_SIZE = 3.0 -- metres: a longer model of another player is not shown
local others = {} -- server ID -> { props, ped, objects }
local watching = false

--- Wait in this thread until `ready()` or `ms` pass. True when ready.
function FSXProps.waitFor(ready, ms)
    local giveUp = GetGameTimer() + ms
    while not ready() do
        if GetGameTimer() > giveUp then
            return false
        end
        Wait(50)
    end
    return true
end

local function loadModel(hash)
    if not IsModelInCdimage(hash) then
        return false
    end
    RequestModel(hash)
    return FSXProps.waitFor(function() return HasModelLoaded(hash) end, Config.progress.assetMs)
end

local function tooBig(hash)
    local lo, hi = GetModelDimensions(hash)
    if not lo or not hi then return false end
    return hi.x - lo.x > MAX_SIZE or hi.y - lo.y > MAX_SIZE or hi.z - lo.z > MAX_SIZE
end

--- Put `prop` (see FSXSpec.props) in the hands of `ped`, in a thread. The
--- object, or nil when its model does not load or `wanted()` says no by then.
function FSXProps.attach(ped, prop, wanted, limited)
    local hash = type(prop.model) == 'number' and prop.model or GetHashKey(prop.model)
    if not loadModel(hash) then return nil end
    if not wanted() or (limited and tooBig(hash)) then
        SetModelAsNoLongerNeeded(hash)
        return nil
    end
    local at = GetEntityCoords(ped)
    local obj = CreateObject(hash, at.x + 0.0, at.y + 0.0, at.z + 0.2, false, false, false)
    SetModelAsNoLongerNeeded(hash)
    AttachEntityToEntity(obj, ped, GetPedBoneIndex(ped, prop.bone), prop.pos.x + 0.0, prop.pos.y + 0.0, prop.pos.z + 0.0,
        prop.rot.x + 0.0, prop.rot.y + 0.0, prop.rot.z + 0.0, true, true, false, true, prop.order, true)
    return obj
end

--- Delete objects made by attach().
function FSXProps.remove(objects)
    for _, obj in ipairs(objects) do
        if DoesEntityExist(obj) then
            DetachEntity(obj, true, false)
            DeleteEntity(obj)
        end
    end
end

--- Tell the server what to show the others, for `ms` at most; nil ends it.
function FSXProps.share(props, ms)
    TriggerServerEvent('fsx_lib:props', props or false, ms or 0)
end

-- ------------------------------------------------------------ other players

local function drop(id)
    local o = others[id]
    if not o then return end
    others[id] = nil
    FSXProps.remove(o.objects)
end

local function pedOf(id)
    local player = GetPlayerFromServerId(id)
    if not player or player == -1 then return nil end
    local ped = GetPlayerPed(player)
    return ped and ped ~= 0 and DoesEntityExist(ped) and ped or nil
end

--- Make the props when the player is near enough to exist here, and again
--- when their ped changes.
local function follow(id, o)
    local ped = pedOf(id)
    if ped == o.ped then return end
    FSXProps.remove(o.objects)
    o.ped, o.objects = ped, {}
    if not ped then return end
    for _, prop in ipairs(o.props) do
        local obj = FSXProps.attach(ped, prop, function() return others[id] == o and o.ped == ped end, true)
        if obj then o.objects[#o.objects + 1] = obj end
    end
end

local function watch()
    if watching then return end
    watching = true
    CreateThread(function()
        while next(others) do
            local now = {}
            for id, o in pairs(others) do now[id] = o end
            for id, o in pairs(now) do
                if others[id] == o then follow(id, o) end
            end
            Wait(500)
        end
        watching = false
    end)
end

local function heard(id, value)
    drop(id)
    local props = value and FSXSpec.props(value)
    if not props or #props == 0 or id == GetPlayerServerId(PlayerId()) then return end
    others[id] = { props = props, objects = {} }
    watch()
end

AddStateBagChangeHandler(KEY, nil, function(bag, _, value)
    local id = math.tointeger(tonumber(tostring(bag):match('^player:(%d+)$')))
    if id then heard(id, value) end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= FSXUI.RES then return end
    for id in pairs(others) do drop(id) end
end)
