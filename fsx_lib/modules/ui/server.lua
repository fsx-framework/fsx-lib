-- SPDX-License-Identifier: Apache-2.0
-- fsx_lib server module: show UI to one player from your server script
-- and wait for the result. Load it in your resource's manifest:
--
--   server_script '@fsx_lib/modules/ui/server.lua'
--
-- then, in a thread (an event handler, a command or CreateThread):
--
--   FSXUI.notify(source, { text = 'Saved.', kind = 'success' })
--   local done = FSXUI.progress(source, { label = 'Repairing', duration = 5000 })
--   local values = FSXUI.inputDialog(source, 'Fine', { { type = 'number', label = 'Amount', min = 1 } })
--   local choice = FSXUI.alertDialog(source, { header = 'Sure?', content = 'It cannot be undone.', cancel = true })
--
-- Each request goes to the player's fsx_lib client with an ID and the
-- event to answer on (`fsx_lib:reply:<this resource>`). An answer counts
-- only if it comes from that player, for a request still open, before
-- its timeout; the value is checked again here (an input dialog's
-- values against its fields, a progress action's "completed" against
-- its duration). Every other answer is ignored, so a client cannot
-- answer for another request or another player. Treat every value as a
-- request: check again that the player may do it now.

local RES = GetCurrentResourceName()
local UI = 'fsx_lib'
local REPLY = UI .. ':reply:' .. RES

--- Load one of fsx_lib's shared files into this resource, once.
local function need(global, file)
    if _ENV[global] ~= nil then
        return
    end
    local code = LoadResourceFile(UI, file)
    if not code then
        error(('fsx_lib ui: cannot read @fsx_lib/%s; is fsx_lib installed?'):format(file))
    end
    assert(load(code, '@@fsx_lib/' .. file, 't', _ENV))()
end
need('FSXText', 'modules/ui/shared/text.lua')
need('FSXSpec', 'modules/ui/shared/specs.lua')

FSXUI = FSXUI or {}

-- The same defaults as fsx_lib's config.lua.
local LIMITS = {
    toast = { defaultMs = 5000, minMs = 1500, maxMs = 15000 },
    progressGraceMs = 5000, -- loading the animation and props, and the network
    earlyMs = 100, -- "completed" this much before the duration is refused
    dialog = { defaultMs = 120000, minMs = 5000, maxMs = 600000 },
}

local pending = {} -- request ID -> entry
local seq = 0

--- The source of a connected player, or nil. Never a broadcast (-1).
local function player(source)
    local n = FSXText.int(source)
    if not n or n < 1 or GetPlayerName(n) == nil then
        return nil
    end
    return n
end

local function newId()
    seq = seq + 1
    return ('%x-%06x'):format(seq, math.random(0, 0xFFFFFF))
end

local function finish(entry, value, reason)
    if pending[entry.id] ~= entry then
        return
    end
    pending[entry.id] = nil
    entry.promise:resolve({ value, reason })
end

local function inThread()
    if not coroutine.isyieldable() then
        error('fsx_lib: call FSXUI functions that wait from a thread (an event handler, a command or CreateThread)', 3)
    end
end

--- Send a request and wait for its answer: the checked value, or the
--- `failed` value and a reason (timeout, cancelled, dropped, stopped,
--- BUSY, DEAD, INVALID_REPLY).
local function request(kind, target, data, timeoutMs, check, failed)
    local entry = {
        id = newId(), source = target, kind = kind, sentAt = GetGameTimer(),
        promise = promise.new(), check = check, failed = failed,
    }
    pending[entry.id] = entry
    TriggerClientEvent(UI .. ':request', target, { id = entry.id, kind = kind, reply = REPLY, data = data })
    SetTimeout(timeoutMs, function()
        if pending[entry.id] == entry then
            TriggerClientEvent(UI .. ':requestEnd', entry.source, entry.id)
            finish(entry, failed, 'timeout')
        end
    end)
    local out = Citizen.Await(entry.promise)
    return out[1], out[2]
end

local REFUSED = { busy = 'BUSY', dead = 'DEAD', invalid = 'INVALID_ARGUMENT' }

RegisterNetEvent(REPLY, function(id, status, value)
    local src = FSXText.int(source)
    local entry = type(id) == 'string' and pending[id]
    if not entry or entry.source ~= src then
        return -- unknown, already answered, timed out, or another player's
    end
    if REFUSED[status] then
        return finish(entry, entry.failed, REFUSED[status])
    elseif status == 'cancelled' then
        return finish(entry, entry.failed, 'cancelled')
    end
    local clean, why
    if status == 'ok' then
        clean, why = entry.check(entry, value)
    else
        why = 'unknown status'
    end
    if clean == nil then
        print(('[%s] fsx_lib: refused the answer of player %d to a %s: %s'):format(RES, src, entry.kind, tostring(why)))
        -- A client that answers wrongly may still show it: close it there.
        TriggerClientEvent(UI .. ':requestEnd', entry.source, entry.id)
        return finish(entry, entry.failed, 'INVALID_REPLY')
    end
    finish(entry, clean, clean == false and 'cancelled' or nil)
end)

AddEventHandler('playerDropped', function()
    local src = FSXText.int(source)
    for _, entry in pairs(pending) do
        if entry.source == src then
            finish(entry, entry.failed, 'dropped')
        end
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= RES then
        return
    end
    for _, entry in pairs(pending) do
        TriggerClientEvent(UI .. ':requestEnd', entry.source, entry.id)
        finish(entry, entry.failed, 'stopped')
    end
end)

local function clampMs(v, limits)
    local n = FSXText.int(v) or limits.defaultMs
    return math.max(limits.minMs, math.min(limits.maxMs, n))
end

--- Show a toast to one player: a string or `{ text, title?, kind?,
--- duration?, icon?, position?, sound? }`. Returns true, or nil and
--- INVALID_ARGUMENT. Does not wait.
function FSXUI.notify(source, toast)
    local target = player(source)
    local clean = FSXText.toast(toast, LIMITS.toast)
    if not target or not clean then
        return nil, 'INVALID_ARGUMENT'
    end
    TriggerClientEvent(UI .. ':toast', target, clean)
    return true
end


--- Take the toast with this ID away again.
function FSXUI.hideNotify(source, id)
    local target = player(source)
    if not target or FSXText.value(id) == nil then
        return nil, 'INVALID_ARGUMENT'
    end
    TriggerClientEvent(UI .. ':hideToast', target, id)
    return true
end

--- Run a progress action on one player's screen (the client export's
--- spec) and wait: true when it completed, false and a reason otherwise.
function FSXUI.progress(source, spec)
    local p, why = FSXSpec.progress(spec)
    local target = player(source)
    if not p or not target then
        if why then print(('[%s] fsx_lib: refused a progress action: %s'):format(RES, why)) end
        return false, 'INVALID_ARGUMENT'
    end
    inThread()
    local data = {}
    for k, v in pairs(p) do data[k] = v end
    data.prop, data.props = p.props, nil
    local check = function(entry, value)
        if type(value) ~= 'boolean' then
            return nil, 'not true or false'
        end
        if value and GetGameTimer() - entry.sentAt < p.duration - LIMITS.earlyMs then
            return nil, 'completed before its duration'
        end
        return value
    end
    return request('progress', target, data, p.duration + LIMITS.progressGraceMs, check, false)
end

--- The same with the circle style.
function FSXUI.progressCircle(source, spec)
    local copy = {}
    for k, v in pairs(type(spec) == 'table' and spec or {}) do copy[k] = v end
    copy.style = 'circle'
    return FSXUI.progress(source, copy)
end

--- Ask one player to fill an input dialog and wait: the values, one per
--- field, or nil and a reason. `options = { allowCancel?, labels?, timeout?,
--- size?, colour?, place? }` (timeout in ms, default 120000).
function FSXUI.inputDialog(source, title, fields, options)
    local list, choices = FSXSpec.fields(fields)
    local target = player(source)
    if not list or not target then
        if not list then print(('[%s] fsx_lib: refused an input dialog: %s'):format(RES, choices)) end
        return nil, 'INVALID_ARGUMENT'
    end
    inThread()
    options = type(options) == 'table' and options or {}
    local data = {
        title = FSXText.label(title, 64) or '',
        fields = list,
        options = FSXText.look({ allowCancel = options.allowCancel ~= false, labels = FSXText.labels(options.labels), size = FSXText.size(options.size) }, options),
    }
    local check = function(_, values)
        return FSXSpec.values(list, choices, values)
    end
    return request('input', target, data, clampMs(options.timeout, LIMITS.dialog), check, nil)
end

--- Ask one player to confirm and wait: 'confirm' or 'cancel', or nil
--- and a reason. `spec` is the client export's, plus `timeout` (ms).
function FSXUI.alertDialog(source, spec)
    local alert, why = FSXSpec.alert(spec)
    local target = player(source)
    if not alert or not target then
        if why then print(('[%s] fsx_lib: refused an alert dialog: %s'):format(RES, why)) end
        return nil, 'INVALID_ARGUMENT'
    end
    inThread()
    local check = function(_, value)
        -- 'cancel' even without a cancel button: death or a close ends it so
        if value == 'confirm' or value == 'cancel' then
            return value
        end
        return nil, 'not confirm or cancel'
    end
    alert.timeout = nil -- the request's own timeout ends it, with a reason
    return request('alert', target, alert, clampMs(spec.timeout, LIMITS.dialog), check, nil)
end
