-- SPDX-License-Identifier: Apache-2.0
-- Progress actions: a bar or a circle for a timed action, with an
-- optional animation or scenario, props in the hands and controls held
-- off while it runs. One runs at a time. It ends once, as completed
-- (true) or cancelled (false): by the cancel key when it can be
-- cancelled, cancelProgress(), the player's death (unless useWhileDead),
-- something named in `cancelWhen` (falling, swimming, moving away), the
-- calling resource stopping or fsx_lib stopping. Every end stops the
-- animation, deletes the props and releases the controls.
--
-- Assets load first (at most Config.progress.assetMs each); the bar and
-- the timer start once they are in place. A per-frame loop runs only
-- while an action that disables controls or plays an animation runs.

local P = Config.progress
local current = nil
local token = 0

--- A native's BOOL answer: true and 1 mean yes.
local function yes(v) return v == true or v == 1 end

-- What each `cancelWhen` flag looks at.
local CHECKS = {
    ragdoll = function(ped) return yes(IsPedRagdoll(ped)) end,
    falling = function(ped) return yes(IsPedFalling(ped)) end,
    swimming = function(ped) return yes(IsPedSwimming(ped)) end,
    cuffed = function(ped) return yes(IsPedCuffed(ped)) end,
    vehicle = function(ped) return yes(IsPedInAnyVehicle(ped, true)) end,
}

local function loadDict(dict)
    if not DoesAnimDictExist(dict) then
        return false
    end
    RequestAnimDict(dict)
    return FSXProps.waitFor(function() return HasAnimDictLoaded(dict) end, P.assetMs)
end

local function playAnim(ped, a)
    TaskPlayAnim(ped, a.dict, a.clip, a.blendIn, a.blendOut, a.duration, a.flag, a.playbackRate, a.lock.x, a.lock.y, a.lock.z)
end

--- The hands are busy: the drawn weapon is out of sight until the end.
local function hideWeapon(cur, ped)
    if cur.spec.showWeapon then return end
    cur.hidden = true
    SetPedCurrentWeaponVisible(ped, false, false, true, true)
end

--- Stop the animation or scenario and delete the props.
local function cleanup(cur)
    local ped = PlayerPedId()
    if cur.hidden then
        SetPedCurrentWeaponVisible(ped, true, false, true, true)
        cur.hidden = false
    end
    if cur.anim then
        StopAnimTask(ped, cur.anim.dict, cur.anim.clip, 1.0)
        RemoveAnimDict(cur.anim.dict)
        cur.anim = nil
    end
    if cur.scenario then
        ClearPedTasks(ped)
        cur.scenario = nil
    end
    FSXProps.remove(cur.props)
    cur.props = {}
    if cur.shared then
        cur.shared = false
        FSXProps.share(nil)
    end
end

--- End `cur` once: true when it completed, false when cancelled.
local function finish(cur, completed)
    if cur.ended then
        return false
    end
    cur.ended = true
    if current == cur then
        current = nil
    end
    cleanup(cur)
    FSXUI.send({ type = 'progressEnd', token = cur.token, state = completed and 'done' or 'cancelled' })
    cur.promise:resolve(completed)
    FSXUI.call(cur.onDone, 'a progress callback', completed)
    return true
end

--- Whether something the action does not survive happened to `ped`.
local function interrupted(when, ped, from)
    for flag, check in pairs(CHECKS) do
        if when[flag] and check(ped) then return true end
    end
    if not when.moved then return false end
    local at = GetEntityCoords(ped)
    local dx, dy, dz = at.x - from.x, at.y - from.y, at.z - from.z
    return dx * dx + dy * dy + dz * dz > when.moved * when.moved
end

--- Load the assets, play, show the bar and run the timer. In a thread.
local function run(cur)
    local p = cur.spec
    local ped = PlayerPedId()
    local a = p.anim
    if a and a.scenario then
        TaskStartScenarioInPlace(ped, a.scenario, 0, a.playEnter)
        cur.scenario = true
    elseif a and loadDict(a.dict) then
        if cur.ended then
            return RemoveAnimDict(a.dict)
        end
        playAnim(ped, a)
        cur.anim = a
    end
    if cur.anim or cur.scenario or #p.props > 0 then hideWeapon(cur, ped) end
    for _, prop in ipairs(p.props) do
        if cur.ended then break end
        cur.props[#cur.props + 1] = FSXProps.attach(ped, prop, function() return not cur.ended end)
    end
    if cur.ended then
        return cleanup(cur)
    end
    if #cur.props > 0 and p.shareProps and P.shareProps then
        cur.shared = true
        FSXProps.share(p.props, p.duration)
    end
    FSXUI.send({
        type = 'progress',
        progress = {
            token = cur.token, style = p.style, label = p.label, duration = p.duration, position = p.position,
            colour = p.colour, place = p.place,
            hint = p.canCancel and ('%s to cancel'):format(FSXKeys.nameOf(P.cancelCommand, P.cancelKey)) or nil,
        },
    })
    SetTimeout(p.duration, function() finish(cur, true) end)
    local d, when = p.disable, p.cancelWhen
    if not (d.move or d.sprint or d.car or d.combat or d.mouse or cur.anim or when) then
        return
    end
    -- An animation that plays once, or for its own time, is not started again.
    local again = cur.anim and a.duration == -1
    local from = GetEntityCoords(ped)
    local player = PlayerId() -- fixed for the session: read once, not per frame
    while not cur.ended do
        FSXControls.apply(d, player)
        if when and interrupted(when, ped, from) then
            return finish(cur, false)
        end
        if again and not IsEntityPlayingAnim(ped, cur.anim.dict, cur.anim.clip, 3) then
            playAnim(ped, cur.anim) -- something stopped it: play it again
        end
        Wait(0)
    end
end

--- Start a progress action from `spec` (see FSXSpec.progress); `style`
--- 'circle' overrides spec.style. `onDone(completed)` is called at the
--- end. Returns the action, or nil and INVALID_ARGUMENT, BUSY or DEAD.
local function start(spec, style, onDone)
    local p, why = FSXSpec.progress(spec, P)
    if not p then
        print(('[fsx_lib] refused a progress action from %s: %s'):format(FSXUI.caller(), why))
        return nil, 'INVALID_ARGUMENT'
    end
    p.style = style or p.style
    if current then
        return nil, 'BUSY'
    end
    if not p.useWhileDead and FSXUI.dead() then
        return nil, 'DEAD'
    end
    token = token + 1
    local cur = { token = token, spec = p, promise = promise.new(), props = {}, owner = FSXUI.caller(), onDone = onDone }
    current = cur
    CreateThread(function() run(cur) end)
    return cur
end

FSXUI.progress = { start = start, finish = finish, current = function() return current end }

--- Run an action and wait for its end: true when it completed, false
--- when it was cancelled (or false and a reason when it never started).
local function blocking(spec, style)
    local cur, why = start(spec, style)
    if not cur then
        return false, why
    end
    return FSXUI.await(cur.promise)
end

RegisterCommand(P.cancelCommand, function()
    if current and current.spec.canCancel then
        finish(current, false)
    end
end, false)
RegisterKeyMapping(P.cancelCommand, P.cancelLabel, 'keyboard', P.cancelKey)

FSXUI.onDeath(function()
    if current and not current.spec.useWhileDead then
        finish(current, false)
    end
end)

FSXUI.onOwnerStop(function(resource)
    if current and current.owner == resource then
        finish(current, false)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name == FSXUI.RES and current then
        local cur = current
        current = nil
        cur.ended = true
        cleanup(cur)
    end
end)

exports('progress', function(spec) return blocking(spec, nil) end)
exports('progressBar', function(spec) return blocking(spec, 'bar') end)
exports('progressCircle', function(spec) return blocking(spec, 'circle') end)

--- Start without waiting: `onDone(completed)` is called at the end.
--- Returns true, or false and a reason.
exports('progressAsync', function(spec, onDone)
    local cur, why = start(spec, nil, onDone)
    return cur ~= nil, why
end)

exports('cancelProgress', function()
    return current ~= nil and finish(current, false)
end)

exports('isProgressActive', function()
    return current ~= nil
end)
