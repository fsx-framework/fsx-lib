-- SPDX-License-Identifier: Apache-2.0
-- FSXControls: keep game controls off for a while, by name instead of by
-- number. Load it in your package:
--
--   client_script '@fsx_lib/modules/controls/client.lua'
--
--   local release = FSXControls.hold('move', 'combat')
--   ...
--   release()
--
-- Several parts of a package may hold controls at the same time: each
-- gives back only its own, and a control stays off until the last holder
-- releases it. One loop runs while anything is held, and none otherwise.

FSXControls = {}

-- The controls of each group (input group 0).
FSXControls.GROUPS = {
    move = { 21, 22, 30, 31, 36 }, -- sprint, jump, move left/right, up/down, duck
    sprint = { 21 },
    jump = { 22 },
    car = { 59, 60, 63, 64, 71, 72, 75 }, -- steer, accelerate, brake, leave
    combat = { 24, 25, 37, 44, 45, 47, 58, 140, 141, 142, 143, 257, 263, 264 }, -- attack, aim, weapon wheel, cover, reload, melee
    mouse = { 1, 2, 106 }, -- look, vehicle mouse control
    enter = { 23, 75 }, -- get in, get out
    phone = { 27 },
    pause = { 199, 200 }, -- the map key and Escape
}

local GROUPS = FSXControls.GROUPS
local KEEP = { 1, 2, 249 } -- looking around and push to talk, with `all`

--- Hold off this frame's controls of every group named in `flags`
--- (`{ move = true }`). `player` is the local player's index.
function FSXControls.apply(flags, player)
    for name, list in pairs(GROUPS) do
        if flags[name] then
            for _, control in ipairs(list) do
                DisableControlAction(0, control, true)
            end
        end
    end
    if flags.combat then
        DisablePlayerFiring(player, true)
    end
end

local held, count, running = {}, 0, false

local function each()
    local player = PlayerId()
    while count > 0 do
        for _, h in pairs(held) do
            if h.all then
                DisableAllControlActions(0)
                for _, control in ipairs(h.except) do EnableControlAction(0, control, true) end
            end
        end
        for _, h in pairs(held) do
            FSXControls.apply(h.groups, player)
            for _, control in ipairs(h.controls) do DisableControlAction(0, control, true) end
        end
        Wait(0)
    end
    running = false
end

local function integers(list)
    local out = {}
    for _, v in ipairs(type(list) == 'table' and list or {}) do
        local n = math.tointeger(v)
        if not n or n < 0 or n > 360 then error(('FSXControls.hold: %s is not a control number'):format(tostring(v)), 3) end
        out[#out + 1] = n
    end
    return out
end

--- Hold controls off until the returned function is called. Give group
--- names (`hold('move', 'car')`), or one table:
---   { 'move', 'combat', controls = { 38, 47 } }     groups and single controls
---   { all = true, except = { 1, 2, 249 } }          everything but these
function FSXControls.hold(...)
    local what = ...
    if type(what) ~= 'table' then what = { ... } end
    local h = { groups = {}, controls = integers(what.controls), all = what.all == true, except = what.except and integers(what.except) or KEEP }
    for _, name in ipairs(what) do
        if not GROUPS[name] then error(('FSXControls.hold: no group %s'):format(tostring(name)), 2) end
        h.groups[name] = true
    end
    if not h.all and next(h.groups) == nil and #h.controls == 0 then
        error('FSXControls.hold: name a group, a control or all = true', 2)
    end
    local key = {}
    held[key], count = h, count + 1
    if not running then
        running = true
        CreateThread(each)
    end
    return function()
        if not held[key] then return false end
        held[key], count = nil, count - 1
        return true
    end
end

--- Whether anything is held off now.
function FSXControls.active()
    return count > 0
end
