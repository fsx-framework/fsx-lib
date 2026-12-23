-- SPDX-License-Identifier: Apache-2.0
-- FSXLevels: experience and levels per skill, kept with the character in
-- this package's own core data (key `xp`). Load it after the SDK, base and
-- calls:
--
--   server_script '@fsx_lib/modules/levels/server.lua'
--
--   FSXLevels.steps = { 0, 100, 250 }          -- XP that level 1, 2, 3 needs
--   local xp, level = FSXLevels.add(source, 'fishing', 25)
--
-- Every function that takes a player runs in a thread. Core access of the
-- package that loads it: profile.read, data.read, data.write,
-- operation.read, operation.resolve.

FSXKit.needs('levels', 'FSXBase', 'base/server.lua')
FSXKit.needs('levels', 'FSXCalls', 'calls/server.lua')

FSXLevels = { steps = { 0, 100, 250, 500, 900, 1400, 2000, 2800, 3800, 5000 } }

local KEY = 'xp'
local cache, locks = {}, {} -- by character ID
local playing = {} -- player source -> character ID, to forget it with the session
local int = FSXKit.int

--- The level of `xp`, and the XP the next level needs (nil at the last).
function FSXLevels.level(xp)
    local level = 1
    for i, need in ipairs(FSXLevels.steps) do
        if (int(xp) or 0) >= need then level = i end
    end
    return level, FSXLevels.steps[level + 1]
end

local function character(src)
    local characterId, actor = FSXBase.character(src)
    if characterId then playing[src] = characterId end
    return characterId, actor
end

--- The character's record `{ values = { [skill] = xp }, version }`, read
--- once from the core, or nil and a code.
local function load(actor, characterId, fresh)
    local held = cache[characterId]
    if held and not fresh then return held end
    local page, err = FSX.data.get(actor, { keys = { KEY } })
    if not page then return nil, err and err.code or 'UNAVAILABLE' end
    local record = { values = {}, version = '0' }
    for _, item in ipairs(page.items or {}) do
        if item.key == KEY and type(item.value) == 'table' then
            for skill, xp in pairs(item.value) do
                if type(skill) == 'string' and int(xp) then record.values[skill] = int(xp) end
            end
            record.version = item.version
        end
    end
    cache[characterId] = record
    return record
end

--- XP and level of player `src` in `skill`, or nil and a code.
function FSXLevels.get(src, skill)
    local characterId, actor = character(src)
    if not characterId then return nil, 'NOT_READY' end
    local record, err = load(actor, characterId)
    if not record then return nil, err end
    local xp = record.values[skill] or 0
    return xp, (FSXLevels.level(xp))
end

--- Every skill of player `src`: `{ [skill] = { xp, level, next? } }`, or
--- nil and a code.
function FSXLevels.all(src)
    local characterId, actor = character(src)
    if not characterId then return nil, 'NOT_READY' end
    local record, err = load(actor, characterId)
    if not record then return nil, err end
    local out = {}
    for skill, xp in pairs(record.values) do
        local level, nextStep = FSXLevels.level(xp)
        out[skill] = { xp = xp, level = level, next = nextStep }
    end
    return out
end

--- Store `n` more XP. A newer version in the core is read and added to once.
local function store(actor, characterId, skill, n)
    local code
    for attempt = 1, 2 do
        local record, err = load(actor, characterId, attempt > 1)
        if not record then return nil, err end
        local values = FSXKit.copy(record.values)
        values[skill] = (values[skill] or 0) + n
        local ok, out = FSXCalls.call('data', 'set', actor, { key = KEY, value = values, expectedVersion = record.version }, 'data.set xp')
        if ok then
            cache[characterId] = { values = values, version = out and out.version or record.version }
            return values[skill]
        end
        code = out
        cache[characterId] = nil -- read it again before the next change
        if code ~= 'STATE_CHANGED' then break end
    end
    return nil, code
end

--- Add `n` XP in `skill` for player `src`. Returns the new XP and level, or
--- nil and a code.
function FSXLevels.add(src, skill, n)
    n = int(n)
    if type(skill) ~= 'string' or not FSXKit.key(skill, 32) then return nil, 'INVALID_ARGUMENT' end
    if not n or n <= 0 then return FSXLevels.get(src, skill) end
    local characterId, actor = character(src)
    if not characterId then return nil, 'NOT_READY' end
    while locks[characterId] do FSXCalls.sleep(25) end -- one change at a time
    locks[characterId] = true
    local ran, xp, code = pcall(store, actor, characterId, skill, n)
    locks[characterId] = nil
    if not ran then error(xp, 0) end
    if not xp then return nil, code end
    return xp, (FSXLevels.level(xp))
end

FSXBase.keep(FSX.on('player.closed', function(e)
    local src = type(e) == 'table' and int(e.source)
    if not src or not playing[src] then return end
    cache[playing[src]] = nil
    playing[src] = nil
end), nil, 'watch player.closed')
