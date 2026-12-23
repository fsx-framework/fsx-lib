-- SPDX-License-Identifier: Apache-2.0
-- For a package with its own NUI page: gives the page the owner's look
-- and passes on live changes. In the manifest:
--   client_script '@fsx_lib/modules/style/theme.lua'
-- and in the page's module:
--   import 'fsx-lib/theme.js';
-- The owner can give this package a colour of its own in settings.cfg:
--   setr fsx:<package>:theme.accent "#2f80ed"

local OWN = ('fsx:%s:theme.accent'):format(GetCurrentResourceName())

local function look(theme)
    local own = GetConvar(OWN, '')
    if not own:match('^#%x%x%x%x%x%x$') then return theme end
    local out = {}
    for key, value in pairs(theme) do out[key] = value end
    out.accent = own:lower()
    return out
end

local function shared()
    local ok, theme = pcall(function() return exports.fsx_lib:getTheme() end)
    return ok and type(theme) == 'table' and theme or {}
end

RegisterNUICallback('fsx_theme', function(_, cb)
    cb(look(shared()))
end)

AddEventHandler('fsx_lib:theme', function(theme)
    SendNUIMessage({ fsx = 1, type = 'theme', theme = look(theme) })
end)

if type(AddConvarChangeListener) == 'function' then
    AddConvarChangeListener(OWN, function()
        SendNUIMessage({ fsx = 1, type = 'theme', theme = look(shared()) })
    end)
end
