-- SPDX-License-Identifier: Apache-2.0
-- The owner's look, from settings.json and settings.cfg: the main colour,
-- the colours of the notification kinds and the scrollbars for every FSX
-- page, the markers' colour and shape, and for each item of fsx_lib's own page its
-- colour (<item>.accent) and place (<item>.place). Other pages get theirs
-- through modules/style/theme.lua.

local ITEMS = { 'prompt', 'progress', 'circle', 'skillcheck', 'radial', 'contextmenu', 'listmenu', 'menu', 'dialog' }

local function theme()
    local look, toast = Config.theme, Config.toast
    return {
        accent = look.accent, scrollbar = look.scrollbar,
        info = toast.info, success = toast.success, warning = toast.warning, error = toast.error,
        marker = Config.marker.accent ~= '' and Config.marker.accent or look.accent,
    }
end

--- What exports.fsx_lib:getTheme() and fsx_lib:theme give other packages:
--- the look and the shape of the markers (see FSXKit.marker).
local function shared()
    local out, markers = theme(), Config.marker
    out.markers = { point = markers.point, foot = markers.foot, vehicle = markers.vehicle }
    return out
end

local function sendItems()
    local items = {}
    for _, name in ipairs(ITEMS) do
        items[name] = { accent = Config[name].accent, place = Config[name].place }
    end
    FSXUI.send({ type = 'items', items = items })
end
FSXUI.sendItems = sendItems

RegisterNUICallback('fsx_theme', function(_, cb)
    cb(theme())
end)

local KINDS = { ['toast.info'] = true, ['toast.success'] = true, ['toast.warning'] = true, ['toast.error'] = true }

FSXOptions.onChange(function(changed)
    local look, items = false, false
    for key in pairs(changed) do
        if KINDS[key] or key:find('^theme%.') or key:find('^marker%.') then
            look = true
        elseif key:find('%.accent$') or key:find('%.place$') then
            items = true
        end
    end
    if look then
        FSXUI.send({ type = 'theme', theme = theme() })
        TriggerEvent('fsx_lib:theme', shared())
    end
    if items then sendItems() end
end)

exports('getTheme', shared)
