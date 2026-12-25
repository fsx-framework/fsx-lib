-- SPDX-License-Identifier: Apache-2.0
-- fsx_lib server: toasts and menus for one player at a time, requested by
-- other server resources through exports. A player's answer reaches the
-- calling resource only if it is one of the values that resource offered,
-- from the player it was offered to, before the timeout. It is still only
-- a request: the calling resource validates it again before acting.
--
-- Nothing here runs while idle: a menu holds one timeout timer, and every
-- other piece of work is an event or an export call.

local RES = GetCurrentResourceName()
local EVENT = RES .. ':'

-- menu ID -> { id, source, owner, kind, values, callback }
local menus = {}
-- player source -> menu ID of their open menu
local bySource = {}
local nextId = 0
local stopped = false

--- The source of a connected player, or nil. Never a broadcast (-1).
local function player(source)
    local n = FSXText.int(source)
    if not n or n < 1 or GetPlayerName(n) == nil then
        return nil
    end
    return n
end

local callable = FSXText.callable

--- Close a menu and tell its owner, once. A failing callback is logged,
--- never passed to the player.
local function finish(entry, value, reason)
    if menus[entry.id] ~= entry then
        return
    end
    menus[entry.id] = nil
    if bySource[entry.source] == entry.id then
        bySource[entry.source] = nil
    end
    local ok, problem
    if entry.kind == 'confirm' then
        ok, problem = pcall(entry.callback, value == 'confirm', value == nil and reason or (value == 'cancel' and 'declined' or nil))
    else
        ok, problem = pcall(entry.callback, value, value == nil and reason or nil)
    end
    if not ok then
        print(('[fsx_lib] the menu callback of %s failed: %s'):format(entry.owner, tostring(problem)))
    end
end

--- Show a toast to one player. `toast` is a string or `{ text, title?,
--- kind? = info|success|warning|error, duration?, icon?, position?,
--- sound? }`.
--- Returns true, or false and INVALID_ARGUMENT. Exports refuse with false,
--- since FiveM drops what an export returns after a nil.
local function toast(source, input)
    local target = player(source)
    local clean = FSXText.toast(input, Config.toast)
    if stopped or not target or not clean then
        return false, 'INVALID_ARGUMENT'
    end
    TriggerClientEvent(EVENT .. 'toast', target, clean)
    return true
end

local function open(kind, source, spec, callback)
    if stopped then
        return false, 'UNAVAILABLE'
    end
    local target = player(source)
    if not target or type(spec) ~= 'table' or not callable(callback) then
        return false, 'INVALID_ARGUMENT'
    end
    if bySource[target] then
        return false, 'BUSY'
    end
    local request = {}
    for k, v in pairs(spec) do request[k] = v end
    request.kind, request.id = kind, nil
    local menu, why = FSXText.menu(request, Config.menu)
    if not menu then
        print(('[fsx_lib] refused a %s from %s: %s'):format(kind, GetInvokingResource() or RES, why))
        return false, 'INVALID_ARGUMENT'
    end
    nextId = nextId + 1
    menu.id = nextId
    local values = {}
    for _, item in ipairs(menu.items) do
        if not item.disabled then
            values[FSXText.valueKey(item.value)] = item.value
        end
    end
    local entry = {
        id = menu.id, source = target, owner = GetInvokingResource() or RES,
        kind = kind, values = values, callback = callback,
    }
    menus[entry.id], bySource[target] = entry, entry.id
    TriggerClientEvent(EVENT .. 'menu', target, menu)
    SetTimeout(menu.timeoutMs, function()
        if menus[entry.id] == entry then
            TriggerClientEvent(EVENT .. 'close', entry.source, entry.id)
            finish(entry, nil, 'timeout')
        end
    end)
    return entry.id
end

exports('toast', toast)
exports('notify', toast)

-- The server module's waiting calls (modules/ui/server.lua), as exports. Call
-- them from a thread. Loading the module in your own resource
-- (server_script '@fsx_lib/modules/ui/server.lua') does the same without an
-- export call, and its requests stop when your resource stops.
exports('progress', function(source, spec) return FSXUI.progress(source, spec) end)
exports('progressCircle', function(source, spec) return FSXUI.progressCircle(source, spec) end)
local function answer(value, reason)
    if value == nil and reason ~= nil then return false, reason end
    return value, reason
end
exports('inputDialog', function(source, title, fields, options) return answer(FSXUI.inputDialog(source, title, fields, options)) end)
exports('alertDialog', function(source, spec) return answer(FSXUI.alertDialog(source, spec)) end)

--- Offer a list of actions. `spec = { title?, timeout?, items = { {
--- label, value, description?, disabled? }, ... } }`, values being words
--- or integers. `callback(value)` gets the chosen value, or
--- `callback(nil, reason)` with timeout, cancelled, dropped or stopped.
--- Returns the menu ID, or false and INVALID_ARGUMENT, BUSY (the player
--- already has a menu open) or UNAVAILABLE.
exports('menu', function(source, spec, callback)
    return open('list', source, spec, callback)
end)

--- Ask a yes or no question. `spec = { title?, text, confirmLabel?,
--- cancelLabel?, tone? = 'danger', timeout? }`. `callback(true)` on
--- confirm, `callback(false, reason)` otherwise: declined, timeout,
--- cancelled, dropped or stopped.
exports('confirm', function(source, spec, callback)
    return open('confirm', source, spec, callback)
end)

--- Close a menu this resource opened, without calling its callback.
exports('cancel', function(id)
    local entry = menus[FSXText.int(id) or 0]
    if not entry or entry.owner ~= (GetInvokingResource() or RES) then
        return false
    end
    menus[entry.id] = nil
    bySource[entry.source] = nil
    TriggerClientEvent(EVENT .. 'close', entry.source, entry.id)
    return true
end)

--- The menu `id` of the player who sent this event, or nil.
local function mine(id)
    local src = FSXText.int(source)
    local entry = menus[FSXText.int(id) or 0]
    if not src or not entry or entry.source ~= src then
        return nil
    end
    return entry
end

RegisterNetEvent(EVENT .. 'answer', function(id, value)
    local entry = mine(id)
    local clean = entry and FSXText.value(value)
    if clean == nil then
        return
    end
    local offered = entry.values[FSXText.valueKey(clean)]
    if offered == nil then
        return -- not a value this menu offered
    end
    finish(entry, offered)
end)

RegisterNetEvent(EVENT .. 'cancel', function(id)
    local entry = mine(id)
    if entry then
        finish(entry, nil, 'cancelled')
    end
end)

AddEventHandler('playerDropped', function()
    local id = bySource[FSXText.int(source) or 0]
    if id and menus[id] then
        finish(menus[id], nil, 'dropped')
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name == RES then
        stopped = true
        for _, entry in pairs(menus) do
            TriggerClientEvent(EVENT .. 'close', entry.source, entry.id)
            finish(entry, nil, 'stopped')
        end
        return
    end
    -- The owner is gone: close its menus without calling into it.
    for id, entry in pairs(menus) do
        if entry.owner == name then
            menus[id] = nil
            bySource[entry.source] = nil
            TriggerClientEvent(EVENT .. 'close', entry.source, entry.id)
        end
    end
end)
