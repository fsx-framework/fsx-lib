-- SPDX-License-Identifier: Apache-2.0
-- FSXKeys: key bindings every player can change in the game's settings
-- (Key Bindings > FiveM). Load it in your package:
--
--   client_script '@fsx_lib/modules/keys/client.lua'
--
--   local lock = FSXKeys.add({
--       name = 'lock', label = 'Lock the car', key = 'L',
--       onPress = function() ... end,
--   })
--
-- `key` is only the default: the game remembers each player's own choice.
-- The server owner can give another default without code, for players who
-- have not joined yet ("" for no key at all):
--
--   setr fsx:<package>:key.lock "K"

FSXKeys = {}

local RES = GetCurrentResourceName()
local UNSET = '\1unset'
local all = {}

-- What the game calls keys that have no letter.
local NAMES = {
    b_100 = 'Left mouse', b_101 = 'Right mouse', b_102 = 'Middle mouse', b_115 = 'Wheel up', b_116 = 'Wheel down',
    b_1000 = 'Left Shift', b_1002 = 'Tab', b_1003 = 'Enter', b_1004 = 'Backspace', b_1009 = 'Page Up', b_1010 = 'Page Down',
    b_1012 = 'Caps Lock', b_1013 = 'Left Ctrl', b_1015 = 'Left Alt', b_2000 = 'Space',
}
for i = 1, 12 do NAMES['b_' .. 169 + i] = 'F' .. i end

--- The key the player has now for a mapped command, in words ("E"), or
--- `fallback` when the game gives no name for it.
function FSXKeys.nameOf(command, fallback)
    local raw = GetControlInstructionalButton(2, GetHashKey(command) | 0x80000000, true)
    if type(raw) ~= 'string' or raw == '' then return fallback end
    local text = raw:match('^t_(.+)$')
    if text then return text:upper() end
    return NAMES[raw] or fallback
end

local function callable(fn)
    local mt = type(fn) == 'table' and getmetatable(fn)
    return type(fn) == 'function' or (mt and mt.__call ~= nil) or false
end

local function run(k, what)
    if not k[what] then return end
    local ok, problem = pcall(k[what], k)
    if not ok then print(('[%s] key %s, %s: %s'):format(RES, k.name, what, tostring(problem))) end
end

--- Whether a press counts now.
local function allowed(k)
    if not k.enabled then return false end
    if not k.inPause and IsPauseMenuActive() then return false end
    if not k.inMenus and IsNuiFocused() then return false end
    if k.cooldown > 0 and k.last and GetGameTimer() - k.last < k.cooldown then return false end
    return not k.when or k.when(k) == true
end

local function press(k)
    if k.down or not allowed(k) then return end
    k.down, k.last, k.press = true, GetGameTimer(), k.press + 1
    run(k, 'onPress')
    if not k.onHold then return end
    local mine = k.press
    SetTimeout(k.holdMs, function()
        if k.down and k.press == mine then run(k, 'onHold') end
    end)
end

--- A key that went down always comes up, also when a menu opened meanwhile.
local function release(k)
    if not k.down then return end
    k.down = false
    run(k, 'onRelease')
end

local Key = {}
Key.__index = Key

function Key:isDown() return self.down end
function Key:enable() self.enabled = true end
function Key:disable()
    self.enabled = false
    release(self)
end
--- The player's own key for it now, in words.
function Key:text() return FSXKeys.nameOf(self.command, self.key) end

--- Add a key:
---   name      a word, once per package: the game remembers the key by it
---   label     what the player reads in the key bindings
---   key       the default key ('E', 'F5', 'LMENU'); '' or nil for none
---   mapper    'keyboard' (default), 'MOUSE_BUTTON', 'PAD_DIGITALBUTTON', ...
---   second    { key, mapper? }: another default, such as a gamepad button
---   onPress, onRelease, onHold    functions; onHold after `holdMs` (500)
---   when      a function that says whether a press counts now
---   cooldown  ms between two presses that count
---   inPause, inMenus    true: it also works in the pause menu, or while a
---             menu has the keyboard
---   enabled   false: it waits for key:enable()
--- Returns the key: `:isDown()`, `:text()`, `:enable()`, `:disable()`.
function FSXKeys.add(o)
    if type(o) ~= 'table' or type(o.name) ~= 'string' or not o.name:match('^[%w_]+$') or #o.name > 32 then
        error('FSXKeys.add: name must be a word of letters, digits and _', 2)
    end
    if all[o.name] then error(('FSXKeys.add: %s is there already'):format(o.name), 2) end
    if type(o.label) ~= 'string' or o.label == '' then error('FSXKeys.add: a key needs a label', 2) end
    for _, what in ipairs({ 'onPress', 'onRelease', 'onHold', 'when' }) do
        if o[what] ~= nil and not callable(o[what]) then error(('FSXKeys.add: %s must be a function'):format(what), 2) end
    end
    local own = GetConvar(('fsx:%s:key.%s'):format(RES, o.name), UNSET)
    local k = setmetatable({
        name = o.name, label = o.label, key = own ~= UNSET and own or o.key or '', command = ('+%s_%s'):format(RES, o.name),
        onPress = o.onPress, onRelease = o.onRelease, onHold = o.onHold, when = o.when,
        holdMs = math.max(50, math.tointeger(o.holdMs) or 500), cooldown = math.max(0, math.tointeger(o.cooldown) or 0),
        inPause = o.inPause == true, inMenus = o.inMenus == true, enabled = o.enabled ~= false, down = false, press = 0,
    }, Key)
    all[k.name] = k
    RegisterCommand(k.command, function() press(k) end, false)
    RegisterCommand('-' .. k.command:sub(2), function() release(k) end, false)
    RegisterKeyMapping(k.command, k.label, o.mapper or 'keyboard', k.key)
    if type(o.second) == 'table' and type(o.second.key) == 'string' then
        RegisterKeyMapping('~!' .. k.command, k.label, o.second.mapper or 'PAD_DIGITALBUTTON', o.second.key)
    end
    return k
end

--- A key added before, by its name.
function FSXKeys.get(name) return all[name] end
