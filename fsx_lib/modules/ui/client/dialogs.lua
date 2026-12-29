-- SPDX-License-Identifier: Apache-2.0
-- Input and alert dialogs, one at a time. Each resolves exactly once:
-- input with the checked values (or nil when cancelled or closed), alert
-- with 'confirm' or 'cancel'. The page checks the form as the player
-- types; this file checks the answer again against the same rules
-- (FSXSpec.values) before the caller sees it. Focus (keyboard and mouse)
-- is held only while a dialog is open; death, closeInputDialog or
-- closeAlertDialog, and the calling resource stopping close it.

local FOCUS = 'dialog'
local modal = nil
local nextId = 0

--- Resolve `m` once with `value` and close it if it is on screen.
local function settle(m, value)
    if m.done then
        return false
    end
    m.done = true
    if modal == m then
        modal = nil
        FSXUI.focus(FOCUS, false)
        FSXUI.send({ type = 'modalClose', id = m.id })
    end
    m.promise:resolve(value)
    return true
end

--- What a dialog resolves with when it is closed without an answer.
local function closedValue(m)
    return m.kind == 'alert' and 'cancel' or nil
end

local function open(kind, payload, state)
    if modal then
        return nil, 'BUSY'
    end
    nextId = nextId + 1
    local m = state
    m.id, m.kind, m.promise, m.owner = nextId, kind, promise.new(), FSXUI.caller()
    payload.id = m.id
    modal = m
    FSXUI.send({ type = kind, [kind] = payload })
    FSXUI.focus(FOCUS, true, true)
    FSXUI.stay(FOCUS, payload.distance, function() settle(m, closedValue(m)) end)
    return m
end

--- Open an input dialog. Returns the dialog (await `m.promise`), or nil
--- and INVALID_ARGUMENT or BUSY.
function FSXUI.inputDialog(title, fields, options)
    local list, choices = FSXSpec.fields(fields, Config.input)
    if not list then
        print(('[fsx_lib] refused an input dialog from %s: %s'):format(FSXUI.caller(), choices))
        return nil, 'INVALID_ARGUMENT'
    end
    options = type(options) == 'table' and options or {}
    local allowCancel = options.allowCancel ~= false
    local form = {
        title = FSXText.label(title, 64) or '', fields = list, allowCancel = allowCancel,
        labels = FSXText.labels(options.labels), size = FSXText.size(options.size), clock = Config.dialog.clock,
    }
    return open('input', FSXText.look(form, options), { fields = list, choices = choices, allowCancel = allowCancel })
end

--- Open an alert dialog. Returns the dialog, or nil and a reason.
function FSXUI.alertDialog(spec)
    local alert, why = FSXSpec.alert(spec)
    if not alert then
        print(('[fsx_lib] refused an alert dialog from %s: %s'):format(FSXUI.caller(), why))
        return nil, 'INVALID_ARGUMENT'
    end
    local m, busy = open('alert', alert, { cancel = alert.cancel })
    if m and alert.timeout then
        SetTimeout(alert.timeout, function()
            if not m.done then
                m.reason = 'timeout'
                settle(m, closedValue(m))
            end
        end)
    end
    return m, busy
end

--- Close dialog `m` (or the open one) without an answer.
function FSXUI.closeDialog(m, kind)
    m = m or modal
    if not m or (kind and m.kind ~= kind) then
        return false
    end
    return settle(m, closedValue(m))
end

RegisterNUICallback('input', function(data, cb)
    local m = modal
    if not m or m.kind ~= 'input' or type(data) ~= 'table' or FSXText.int(data.id) ~= m.id then
        return cb({ ok = false })
    end
    if data.cancel == true then
        return cb({ ok = m.allowCancel and settle(m, nil) })
    end
    local values, why = FSXSpec.values(m.fields, m.choices, data.values)
    if not values then
        return cb({ ok = false, problem = why }) -- the page shows it; the dialog stays open
    end
    cb({ ok = settle(m, values) })
end)

RegisterNUICallback('alert', function(data, cb)
    local m = modal
    if not m or m.kind ~= 'alert' or type(data) ~= 'table' or FSXText.int(data.id) ~= m.id then
        return cb({ ok = false })
    end
    if data.result == 'confirm' or (data.result == 'cancel' and m.cancel) then
        return cb({ ok = settle(m, data.result) })
    end
    cb({ ok = false })
end)

FSXUI.onDeath(function()
    if modal then
        settle(modal, closedValue(modal))
    end
end)

FSXUI.onOwnerStop(function(resource)
    if modal and modal.owner == resource then
        settle(modal, closedValue(modal))
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name == FSXUI.RES then
        modal = nil
    end
end)

--- `exports.fsx_lib:inputDialog(title, fields, { allowCancel?, labels = {
--- confirm, cancel }?, size?, colour?, place? })`: the values, one per field, or nil when the player cancelled.
exports('inputDialog', function(title, fields, options)
    local m = FSXUI.inputDialog(title, fields, options)
    if not m then
        return nil
    end
    return FSXUI.await(m.promise)
end)

exports('closeInputDialog', function()
    return FSXUI.closeDialog(nil, 'input')
end)

--- `exports.fsx_lib:alertDialog({ header, content, centered, cancel,
--- labels, size?, timeout?, colour?, place? })`: 'confirm' or 'cancel',
--- with 'timeout' as the second value when its time ran out.
exports('alertDialog', function(spec)
    local m = FSXUI.alertDialog(spec)
    if not m then
        return 'cancel'
    end
    local choice = FSXUI.await(m.promise)
    return choice, m.reason
end)

exports('closeAlertDialog', function()
    return FSXUI.closeDialog(nil, 'alert')
end)
