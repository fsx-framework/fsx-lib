-- SPDX-License-Identifier: Apache-2.0
-- fsx_lib client: toasts, and the menus and confirmations the server asks
-- for (exports.fsx_lib:menu and :confirm on the server). Toasts never take
-- focus. A server menu takes keyboard and mouse focus only while it is
-- open and releases it on an answer, Escape, the server's close or
-- timeout, the player's death and resource stop.
--
-- No thread or per-frame loop runs here: every function is an event, an
-- NUI callback or one timer armed while a menu is open.
--
-- Messages to the page are `{ fsx = 1, type = ..., ... }`; the page
-- answers through the NUI callbacks `answer` and `cancel`.

local EVENT = FSXUI.RES .. ':'
local FOCUS = 'menu'

-- The open server menu: { id, token }, or nil.
local current = nil
local token = 0

--- Close the open menu if it is `id`. With `tellServer`, the server
--- hears that the player cancelled it.
local function close(id, tellServer)
    if not current or current.id ~= id then
        return false
    end
    current = nil
    FSXUI.focus(FOCUS, false)
    FSXUI.send({ type = 'close', id = id })
    if tellServer then
        TriggerServerEvent(EVENT .. 'cancel', id)
    end
    return true
end

-- Frontend sounds per toast kind (sound set, sound name).
local SOUNDS = {
    info = { 'HUD_FRONTEND_DEFAULT_SOUNDSET', 'NAV_UP_DOWN' },
    success = { 'HUD_FRONTEND_DEFAULT_SOUNDSET', 'SELECT' },
    warning = { 'HUD_FRONTEND_DEFAULT_SOUNDSET', 'ERROR' },
    error = { 'HUD_FRONTEND_DEFAULT_SOUNDSET', 'ERROR' },
}

--- Show a toast from a string or a toast table. The player's settings
--- say whether it plays a sound when the toast does not, and the page puts
--- one without a position where the player wants them. Returns true when shown.
local function showToast(input)
    local toast = FSXText.toast(input, Config.toast)
    if not toast then
        return false
    end
    local settings = FSXSettings.get()
    local sound = toast.sound
    if sound == nil then
        sound = settings.sound
    end
    toast.sound = nil
    if toast.showTime == nil then toast.showTime = Config.toast.showTime end
    toast.showTime = toast.showTime or nil
    if type(sound) == 'table' then
        PlaySoundFrontend(-1, sound.name, sound.set, true)
    elseif sound then
        local s = SOUNDS[toast.kind]
        PlaySoundFrontend(-1, s[2], s[1], true)
    end
    FSXUI.send({ type = 'toast', toast = toast })
    return true
end
FSXUI.toast = showToast

-- A toast from the server (exports.fsx_lib:toast or TriggerClientEvent)
-- or from a client script (TriggerEvent). Checked again here: any server
-- script can trigger this event.
RegisterNetEvent(EVENT .. 'toast', showToast)

--- Take the toast with this ID away.
local function hideToast(id)
    id = FSXText.value(id)
    if id == nil then return false end
    FSXUI.send({ type = 'toastHide', id = tostring(id) })
    return true
end
RegisterNetEvent(EVENT .. 'hideToast', hideToast)

-- The FSX presentation channel: one plain string from the SDK,
-- shown as a toast and in the F8 console.
RegisterNetEvent(EVENT .. 'text', function(text)
    local clean = FSXText.label(text, 240)
    if not clean then
        return
    end
    print('[fsx] ' .. clean)
    showToast({ text = clean, kind = 'info', sound = false })
end)

RegisterNetEvent(EVENT .. 'menu', function(spec)
    local menu = FSXText.menu(spec, Config.menu)
    if not menu or not menu.id then
        return
    end
    if current then
        close(current.id, true) -- one menu at a time: the older one is cancelled
    end
    if FSXUI.dead() then
        TriggerServerEvent(EVENT .. 'cancel', menu.id)
        return
    end
    token = token + 1
    local mine = token
    current = { id = menu.id, token = mine }
    FSXUI.send({ type = 'menu', menu = menu })
    FSXUI.focus(FOCUS, true, true)
    FSXUI.stay(FOCUS, menu.distance, function() close(menu.id, true) end)
    -- Release focus even if the server's close never arrives.
    SetTimeout(menu.timeoutMs + Config.menu.graceMs, function()
        if current and current.token == mine then
            close(current.id, true)
        end
    end)
end)

RegisterNetEvent(EVENT .. 'close', function(id)
    close(FSXText.int(id), false)
end)

RegisterNUICallback('answer', function(data, cb)
    local id = type(data) == 'table' and FSXText.int(data.id) or nil
    local value = type(data) == 'table' and FSXText.value(data.value) or nil
    if not current or id ~= current.id or value == nil then
        return cb({ ok = false })
    end
    current = nil
    FSXUI.focus(FOCUS, false)
    FSXUI.send({ type = 'close', id = id })
    TriggerServerEvent(EVENT .. 'answer', id, value)
    cb({ ok = true })
end)

RegisterNUICallback('cancel', function(data, cb)
    local id = type(data) == 'table' and FSXText.int(data.id) or nil
    cb({ ok = close(id, true) })
end)

-- Death closes an open server menu.
FSXUI.onDeath(function()
    if current then
        close(current.id, true)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name == FSXUI.RES then
        current = nil
    end
end)

--- For client scripts: `exports.fsx_lib:toast('Saved.')` or a toast table
--- (`{ text, title?, kind?, duration?, icon?, iconColor?, iconAnimation?,
--- colour?, position?, showTime?, sound?, id? }`). Alias `notify`, for
--- scripts that know that name. `hideToast(id)` takes one away early.
exports('toast', showToast)
exports('notify', showToast)
exports('hideToast', hideToast)
