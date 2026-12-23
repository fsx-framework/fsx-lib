-- SPDX-License-Identifier: Apache-2.0
-- Skill checks: a marker sweeps once round a ring; the player presses
-- the key shown while it is inside the target zone. Several stages may
-- run in a row; all must pass. `skillCheck(difficulty, keys)` blocks and
-- returns true or false. A difficulty is 'easy', 'medium', 'hard' or
-- `{ areaSize = degrees, speedMultiplier }`, or a list of them, one per
-- stage. `keys` lists the keys a stage may ask for (default { 'e' }).
--
-- It takes keyboard focus while it runs. cancelSkillCheck(), death and
-- the calling resource stopping end it as a failure.

local FOCUS = 'skill'
local PRESETS = {
    easy = { area = 60, speed = 1.0 },
    medium = { area = 40, speed = 1.4 },
    hard = { area = 25, speed = 1.9 },
}

local active = nil
local nextId = 0

local function stage(d)
    if type(d) == 'string' then
        local p = PRESETS[d]
        return p and { area = p.area, speed = p.speed } or nil
    end
    if type(d) ~= 'table' then
        return nil
    end
    local area, speed = d.areaSize, d.speedMultiplier or 1
    if type(area) ~= 'number' or area ~= area or area < 5 or area > 180 then
        return nil
    end
    if type(speed) ~= 'number' or speed ~= speed or speed < 0.25 or speed > 5 then
        return nil
    end
    return { area = area, speed = speed }
end

--- The stages and keys of a skill check, or nil and a reason.
local function check(difficulty, keys)
    local list = (type(difficulty) == 'table' and difficulty.areaSize == nil) and difficulty or { difficulty }
    if #list < 1 or #list > 10 then
        return nil, 'give 1 to 10 difficulties'
    end
    local stages = {}
    for i, d in ipairs(list) do
        stages[i] = stage(d)
        if not stages[i] then
            return nil, ('difficulty %d must be easy, medium, hard or { areaSize, speedMultiplier }'):format(i)
        end
    end
    keys = keys == nil and { 'e' } or keys
    if type(keys) ~= 'table' or #keys < 1 or #keys > 8 then
        return nil, 'keys must list 1 to 8 keys'
    end
    local clean = {}
    for i, k in ipairs(keys) do
        if type(k) ~= 'string' or not k:match('^[%w]$') then
            return nil, ('key %d must be one letter or digit'):format(i)
        end
        clean[i] = k:lower()
    end
    return stages, clean
end

local function settle(s, success)
    if s.done then
        return false
    end
    s.done = true
    if active == s then
        active = nil
        FSXUI.focus(FOCUS, false)
        FSXUI.send({ type = 'skillClose', id = s.id })
    end
    s.promise:resolve(success)
    return true
end

RegisterNUICallback('skill', function(data, cb)
    local s = active
    if not s or type(data) ~= 'table' or FSXText.int(data.id) ~= s.id or type(data.success) ~= 'boolean' then
        return cb({ ok = false })
    end
    cb({ ok = settle(s, data.success) })
end)

FSXUI.onDeath(function()
    if active then settle(active, false) end
end)

FSXUI.onOwnerStop(function(resource)
    if active and active.owner == resource then settle(active, false) end
end)

AddEventHandler('onResourceStop', function(name)
    if name == FSXUI.RES then active = nil end
end)

--- `exports.fsx_lib:skillCheck(difficulty, keys?, { colour?, place? })`:
--- whether the player hit every stage.
exports('skillCheck', function(difficulty, keys, options)
    local stages, clean = check(difficulty, keys)
    if not stages then
        print(('[fsx_lib] refused a skill check from %s: %s'):format(FSXUI.caller(), clean))
        return false
    end
    if active or FSXUI.dead() then
        return false
    end
    nextId = nextId + 1
    local s = { id = nextId, promise = promise.new(), owner = FSXUI.caller() }
    active = s
    FSXUI.send({ type = 'skill', skill = FSXText.look({ id = s.id, stages = stages, keys = clean }, type(options) == 'table' and options or {}) })
    FSXUI.focus(FOCUS, true, false)
    return FSXUI.await(s.promise)
end)

exports('cancelSkillCheck', function()
    return active ~= nil and settle(active, false)
end)

exports('isSkillCheckActive', function()
    return active ~= nil
end)
