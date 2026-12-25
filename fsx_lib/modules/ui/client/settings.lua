-- SPDX-License-Identifier: Apache-2.0
-- Where this player's toasts appear and whether they play a sound: the
-- player's choice in a settings menu, else the server's (settings.json,
-- settings.cfg). Scripts read and change them with the exports
-- getUISettings and setUISettings.

FSXSettings = {}

local PLACE, SOUND = 'toast.place', 'toast.sound'
local ROWS = { t = 'top', m = 'center', b = 'bottom' }
local COLUMNS = { l = 'left', c = 'center', r = 'right' }
local LOCKED = 'the server decides this setting'

--- The player's settings: `{ toastPosition, sound }` (a copy).
function FSXSettings.get()
    local row, column = Config.toast.place:match('^(.)(.)')
    local position = row == 'm' and column == 'c' and 'center' or ROWS[row] .. '-' .. COLUMNS[column]
    return { toastPosition = position, sound = Config.toast.sound == true }
end

--- Change some settings: `{ toastPosition?, sound? }`. Returns the new
--- settings, or nil and a reason when a value is not valid.
function FSXSettings.set(changes)
    if type(changes) ~= 'table' then
        return nil, 'changes must be a table'
    end
    local position, sound = changes.toastPosition, changes.sound
    if position ~= nil and not FSXText.POSITIONS[position] then
        return nil, 'toastPosition must be a screen position'
    end
    if sound ~= nil and type(sound) ~= 'boolean' then
        return nil, 'sound must be true or false'
    end
    if position ~= nil then
        local row, column = position:match('^(%a)%a*%-(%a)')
        local place = row and ((row == 'c' and 'm' or row) .. column) or 'mc'
        if not FSXOptions.choose(PLACE, place) then return nil, LOCKED end
    end
    if sound ~= nil and not FSXOptions.choose(SOUND, sound) then return nil, LOCKED end
    return FSXSettings.get()
end

--- Where the page puts the toasts that name no position of their own.
local function sendPlace()
    FSXUI.send({ type = 'toastPlace', place = Config.toast.place, max = Config.toast.max })
end

RegisterNUICallback('fsx_ready', function(_, cb)
    sendPlace()
    FSXUI.sendItems()
    cb({ ok = true })
end)

-- While a settings menu is open, a sample shows each change.
local menuOpen = false

AddEventHandler('fsx_lib:settingsShown', function(on)
    menuOpen = on == true
end)

FSXOptions.onChange(function(changed)
    if changed[PLACE] or changed['toast.max'] then sendPlace() end
    if menuOpen and (changed[SOUND] or changed['toast.defaultMs']) then
        FSXUI.toast({ text = 'Notifications appear here.' })
    end
end)

exports('getUISettings', FSXSettings.get)
exports('setUISettings', function(change)
    local now, why = FSXSettings.set(change)
    if not now then return false, why end -- FiveM drops what follows a nil
    return now
end)
