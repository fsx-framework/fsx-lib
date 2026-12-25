-- SPDX-License-Identifier: Apache-2.0
-- Settings for any package, without editing code. A package lists its
-- settings in settings.json, names it in its manifest and loads this file
-- after its config.lua, on both sides:
--
--   fsx_settings 'settings.json'
--   shared_script 'config.lua'
--   shared_script '@fsx_lib/modules/options/shared.lua'
--   files { 'settings.json' }
--
-- Each setting's key is a path in the package's Config table, and its
-- value is, from weakest to strongest:
--   1. `default` in settings.json
--   2. the server's file, settings.cfg:
--        setr fsx:<resource>:<key> "<value>"
--   3. on a client, the player's own choice in a settings menu, for
--      settings with `"player": true` only. It is kept on the player's
--      computer and never reaches the server.
-- The owner keeps a player setting for the server with
--   setr fsx:<resource>:locked "<key>, <key>"     ("*" locks every one)
-- The result is written into Config when the package starts and again when
-- it changes, so the package just reads Config. A value of the wrong type
-- or outside its limits is ignored.
--
-- FSXOptions.onChange(fn) hears each live change with the changed keys.

FSXOptions = {}

local UNSET = '\1unset'
local MAX_TEXT = 200

-- ------------------------------------------------------------ pure

--- The settings of a decoded settings.json as a flat list, malformed
--- ones left out.
function FSXOptions.list(spec)
    local out, seen = {}, {}
    for _, group in ipairs(type(spec) == 'table' and type(spec.groups) == 'table' and spec.groups or {}) do
        for _, def in ipairs(type(group.settings) == 'table' and group.settings or {}) do
            if type(def.key) == 'string' and def.key:match('^[%a][%w_]*[%w_.]*$') and #def.key <= 64 and not seen[def.key]
                and FSXOptions.check(def, def.default) ~= nil then
                seen[def.key] = true
                out[#out + 1] = def
            end
        end
    end
    return out
end

local ROWS, COLUMNS = { t = 2.5, m = 50, b = 97.5 }, { l = 1.5, c = 50, r = 98.5 }

local function short(n)
    return ('%.2f'):format(n):gsub('0+$', ''):gsub('%.$', '')
end

--- A HUD element's place, "<anchor> <x> <y> <scale>", in full: "br" is
--- "br 98.5 97.5 1". Nil when malformed. The anchor is the element's own
--- corner, edge or middle (t, m or b, then l, c or r) that stays at x and
--- y, in percent of the screen. modules/style/kit/lib/place.js reads the result.
function FSXOptions.place(text)
    local row, column, rest = tostring(text):match('^([tmb])([lcr])(.*)$')
    if not row then return nil end
    local n = {}
    for word in rest:gmatch('%S+') do
        n[#n + 1] = word:match('^%d+%.?%d*$') and tonumber(word) or -1
    end
    if #n > 3 or (rest ~= '' and not rest:find('^%s')) then return nil end
    local x, y, scale = n[1] or COLUMNS[column], n[2] or ROWS[row], n[3] or 1
    if x < 0 or x > 100 or y < 0 or y > 100 or scale < 0.5 or scale > 2.5 then return nil end
    return ('%s%s %s %s %s'):format(row, column, short(x), short(y), short(scale))
end

--- `value` as setting `def` stores it, or nil when it does not fit.
function FSXOptions.check(def, value)
    local kind = def.type
    if kind == 'boolean' then
        if type(value) == 'boolean' then return value end
    elseif kind == 'number' then
        if type(value) == 'number' and value == value and value >= (def.min or 0) and value <= (def.max or 1000000) then
            if def.integer then return math.tointeger(value) end
            -- three decimals, as a slider sets
            local rounded = math.floor(value * 1000 + 0.5) / 1000
            return math.tointeger(rounded) or rounded
        end
    elseif kind == 'select' then
        for _, option in ipairs(type(def.options) == 'table' and def.options or {}) do
            if option.value == value then return value end
        end
    elseif kind == 'place' then
        if value == '' and def.auto == true then return '' end
        if type(value) == 'string' then return FSXOptions.place(value) end
    elseif kind == 'colour' then
        if value == '' and def.auto == true then return '' end
        if type(value) == 'string' and value:match('^#%x%x%x%x%x%x$') then return value:lower() end
    elseif kind == 'text' then
        if type(value) == 'string' and #value <= math.min(def.max or MAX_TEXT, MAX_TEXT) and not value:find('%c') then return value end
    end
    return nil
end

--- A settings.cfg value (always text) as setting `def`, or nil.
function FSXOptions.parse(def, text)
    if type(text) ~= 'string' then
        return nil
    end
    if def.type == 'boolean' then
        if text == 'true' or text == '1' then return true end
        if text == 'false' or text == '0' then return false end
        return nil
    elseif def.type == 'number' then
        return FSXOptions.check(def, tonumber(text))
    end
    return FSXOptions.check(def, text)
end

--- Write `value` at the dotted `key` of `root`, creating tables on the
--- way. Nothing happens when a step on the way is another kind of value.
function FSXOptions.write(root, key, value)
    local at, last = root, nil
    for step in key:gmatch('[^.]+') do
        if last then
            if at[last] == nil then at[last] = {} end
            at = at[last]
            if type(at) ~= 'table' then return false end
        end
        last = step
    end
    at[last] = value
    return true
end

function FSXOptions.convar(resource, key)
    return ('fsx:%s:%s'):format(resource, key)
end

--- What the server's file gives: the convar when it holds a value that
--- fits, else the default. The second result says that a convar was there
--- but did not fit; an empty one counts as not set.
function FSXOptions.base(resource, def)
    local raw = GetConvar(FSXOptions.convar(resource, def.key), UNSET)
    if raw ~= UNSET then
        local value = FSXOptions.parse(def, raw)
        if value ~= nil then return value, false end
    end
    return FSXOptions.check(def, def.default), raw ~= UNSET and raw ~= ''
end

--- The keys in a `locked` convar as a set.
function FSXOptions.locks(text)
    local out = {}
    for key in tostring(text or ''):gmatch('[^%s,]+') do out[key] = true end
    return out
end

-- ------------------------------------------------------------ this resource

local RES = GetCurrentResourceName()
local KVP = 'fsx:settings'
local CLIENT = not IsDuplicityVersion()
local spec, defs, byKey = nil, {}, {}
local listeners, current, base, locked, chosen = {}, {}, {}, {}, {}

--- Call `fn(changed)` after each live change; `changed` maps the changed
--- keys to true.
function FSXOptions.onChange(fn)
    listeners[#listeners + 1] = fn
end

--- The value of `key` now.
function FSXOptions.get(key)
    return current[key]
end

local function isOpen(def)
    return CLIENT and def.player == true and not locked['*'] and not locked[def.key]
end

--- Read the server's file: every convar and the locks.
local function readFile()
    locked = FSXOptions.locks(GetConvar(FSXOptions.convar(RES, 'locked'), ''))
    for _, def in ipairs(defs) do
        local value, misfit = FSXOptions.base(RES, def)
        base[def.key] = value
        if misfit then
            print(('[%s] %s does not accept its settings.cfg value; using the default'):format(RES, def.key))
        end
    end
end

--- Read the player's choices; what no longer fits is left out.
local function readChoices()
    local ok, raw = pcall(json.decode, GetResourceKvpString(KVP) or '{}')
    for key, value in pairs(ok and type(raw) == 'table' and raw or {}) do
        local def = byKey[key]
        if def and def.player == true then chosen[key] = FSXOptions.check(def, value) end
    end
end

--- Write every value that changed into Config. The changed keys, or nil.
local function apply()
    local changed, any = {}, false
    for _, def in ipairs(defs) do
        local value = base[def.key]
        if isOpen(def) and chosen[def.key] ~= nil then value = chosen[def.key] end
        if current[def.key] ~= value then
            current[def.key] = value
            changed[def.key], any = true, true
            FSXOptions.write(Config, def.key, value)
        end
    end
    return any and changed or nil
end

local function refresh()
    local changed = apply()
    if changed then
        for _, fn in ipairs(listeners) do fn(changed) end
    end
end

--- What the player may set, for the menu: groups of settings, each with
--- its value now, whether the player chose it and what a reset gives.
function FSXOptions.view()
    local groups = {}
    for _, group in ipairs(spec and spec.groups or {}) do
        local rows = {}
        for _, def in ipairs(type(group.settings) == 'table' and group.settings or {}) do
            if byKey[def.key] == def and isOpen(def) then
                rows[#rows + 1] = {
                    key = def.key, type = def.type, label = def.label, help = def.help, options = def.options,
                    min = def.min, max = def.max, step = def.step, unit = def.unit, auto = def.auto,
                    value = current[def.key], base = base[def.key], changed = chosen[def.key] ~= nil,
                }
            end
        end
        if #rows > 0 then
            groups[#groups + 1] = { label = group.label, settings = rows }
        end
    end
    return { name = RES, label = spec and spec.label or RES, groups = groups }
end

--- The player's choice for `key`; nil goes back to the server's value, and
--- a nil key drops every choice. True, or nil and a reason.
function FSXOptions.choose(key, value)
    if key == nil then
        chosen = {}
    else
        local def = byKey[key]
        if not def or not isOpen(def) then return nil, 'NOT_FOUND' end
        if value ~= nil then
            value = FSXOptions.check(def, value)
            if value == nil then return nil, 'INVALID_ARGUMENT' end
        end
        chosen[key] = value
    end
    if next(chosen) == nil then DeleteResourceKvp(KVP) else SetResourceKvp(KVP, json.encode(chosen)) end
    refresh()
    return true
end

local function start()
    local text = LoadResourceFile(RES, 'settings.json')
    if type(text) ~= 'string' or type(Config) ~= 'table' then
        return
    end
    local ok, decoded = pcall(json.decode, text)
    if not ok then
        print(('[%s] settings.json is not valid JSON; its settings are not loaded'):format(RES))
        return
    end
    spec, defs = decoded, FSXOptions.list(decoded)
    for _, def in ipairs(defs) do byKey[def.key] = def end
    readFile()
    if CLIENT then
        readChoices()
        -- A settings menu's way in: nil reads, { key, value } chooses,
        -- { key } goes back to the server's value, { all = true } drops all.
        -- Refused: false and why (FiveM drops what an export returns after nil).
        exports('playerSettings', function(change)
            if type(change) == 'table' and (change.all == true or type(change.key) == 'string') then
                local done, reason = FSXOptions.choose(change.all ~= true and change.key or nil, change.value)
                if not done then return false, reason end
            end
            return FSXOptions.view()
        end)
    end
    apply()
    -- The owner ran `exec settings.cfg` again: one refresh for all its lines.
    if type(AddConvarChangeListener) == 'function' then
        local pending = false
        AddConvarChangeListener(FSXOptions.convar(RES, '*'), function()
            if pending then return end
            pending = true
            SetTimeout(100, function()
                pending = false
                readFile()
                refresh()
            end)
        end)
    end
end

start()
