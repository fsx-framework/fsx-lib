-- SPDX-License-Identifier: Apache-2.0
-- List menus: a keyboard menu at a screen corner. An option may scroll
-- through values (left and right), carry a checkbox (Space or Enter),
-- show a description and a progress bar. Callbacks: onSelected when the
-- highlight moves, onSideScroll, onCheck, onClose (with the key) and
-- the menu's `cb(selected, scrollIndex, args, checked)` when an option
-- is chosen. Indexes are 1-based.
--
-- It takes keyboard focus only (no cursor) while shown. Only labels
-- reach the page; args and callbacks stay here.

local FOCUS = 'listmenu'
local CORNERS = { ['top-left'] = true, ['top-right'] = true, ['bottom-left'] = true, ['bottom-right'] = true }
local menus = {}
local shown = nil -- { menu, token, index, scroll = {}, checked = {} }
local token = 0

local function values(list, i)
    if list == nil then
        return true, nil
    end
    if type(list) ~= 'table' or #list < 1 or #list > 30 then
        return false, ('option %d: values must list 1 to 30 entries'):format(i)
    end
    local out = {}
    for j, v in ipairs(list) do
        local raw = type(v) == 'table' and v or { label = v }
        local text = FSXText.label(raw.label, 64)
        if not text then
            return false, ('option %d: value %d needs a label'):format(i, j)
        end
        out[j] = { label = text, description = FSXText.label(raw.description, 160) }
    end
    return true, out
end

local function option(o, i)
    if type(o) ~= 'table' then
        return nil, ('option %d must be a table'):format(i)
    end
    local text = FSXText.label(o.label, 64)
    if not text then
        return nil, ('option %d needs a label'):format(i)
    end
    local ok, list = values(o.values, i)
    if not ok then
        return nil, list
    end
    local default = FSXText.int(o.defaultIndex) or 1
    local checked = nil
    if type(o.checked) == 'boolean' then
        checked = o.checked
    end
    return {
        label = text,
        description = FSXText.label(o.description, 160),
        icon = FSXText.name(o.icon, 32),
        iconColor = FSXUI.color(o.iconColor),
        iconAnimation = FSXText.motion(o.iconAnimation),
        progress = FSXUI.percent(o.progress),
        progressColour = FSXUI.color(o.progressColour or o.progressColor),
        values = list,
        defaultIndex = list and math.max(1, math.min(#list, default)) or nil,
        checked = checked,
        close = o.close ~= false,
        args = o.args,
    }
end

local function optionList(list)
    if type(list) ~= 'table' or #list < 1 or #list > 50 then
        return nil, 'options must list 1 to 50 entries'
    end
    local out = {}
    for i, o in ipairs(list) do
        local clean, why = option(o, i)
        if not clean then
            return nil, why
        end
        out[i] = clean
    end
    return out
end

local function fn(f)
    return FSXText.callable(f) and f or nil
end

local function send()
    local s = shown
    local options = {}
    for i, o in ipairs(s.menu.options) do
        options[i] = {
            label = o.label, description = o.description, icon = o.icon, iconColor = o.iconColor,
            iconAnimation = o.iconAnimation, progress = o.progress, progressColour = o.progressColour, values = o.values, scrollIndex = s.scroll[i], checked = s.checked[i],
        }
    end
    FSXUI.send({
        type = 'listMenu',
        menu = {
            token = s.token, title = s.menu.title, position = s.menu.position, index = s.index, options = options,
            colour = s.menu.colour, place = s.menu.place,
        },
    })
end

local function hide(key)
    local s = shown
    if not s then
        return false
    end
    shown = nil
    FSXUI.focus(FOCUS, false)
    FSXUI.send({ type = 'listMenuClose' })
    if key then
        FSXUI.call(s.menu.onClose, 'a list menu onClose', key)
    end
    return true
end

local function show(id, startIndex)
    local menu = menus[id]
    if not menu then
        print(('[fsx_lib] showMenu: no menu %s'):format(tostring(id)))
        return false
    end
    token = token + 1
    local index = FSXText.int(startIndex) or 1
    shown = { menu = menu, token = token, index = math.max(1, math.min(#menu.options, index)), scroll = {}, checked = {} }
    for i, o in ipairs(menu.options) do
        shown.scroll[i] = o.defaultIndex
        shown.checked[i] = o.checked
    end
    send()
    FSXUI.focus(FOCUS, true, false, menu.walk)
    FSXUI.stay(FOCUS, menu.distance, function() hide('Distance') end)
    return true
end

--- The second value a callback gets for option `i`: its scroll index or
--- its checkbox.
local function secondary(s, i)
    if s.scroll[i] ~= nil then
        return s.scroll[i]
    end
    return s.checked[i]
end

RegisterNUICallback('listMenu', function(data, cb)
    local s = shown
    if not s or type(data) ~= 'table' or FSXText.int(data.token) ~= s.token then
        return cb({ ok = false })
    end
    local menu = s.menu
    if data.action == 'close' then
        if not menu.canClose then
            return cb({ ok = false })
        end
        local key = (data.key == 'Backspace') and 'Backspace' or 'Escape'
        return cb({ ok = hide(key) })
    end
    local i = FSXText.int(data.index) or 0
    local o = menu.options[i]
    if not o then
        return cb({ ok = false })
    end
    if data.action == 'move' then
        s.index = i
        cb({ ok = true })
        return FSXUI.call(menu.onSelected, 'a list menu onSelected', i, secondary(s, i), o.args)
    elseif data.action == 'scroll' and o.values then
        local at = FSXText.int(data.scrollIndex)
        if not at or at < 1 or at > #o.values then
            return cb({ ok = false })
        end
        s.index, s.scroll[i] = i, at
        cb({ ok = true })
        return FSXUI.call(menu.onSideScroll, 'a list menu onSideScroll', i, at, o.args)
    elseif data.action == 'check' and s.checked[i] ~= nil and type(data.checked) == 'boolean' then
        s.index, s.checked[i] = i, data.checked
        cb({ ok = true })
        return FSXUI.call(menu.onCheck, 'a list menu onCheck', i, data.checked, o.args)
    elseif data.action == 'select' then
        if o.close then
            hide(nil)
        end
        cb({ ok = true })
        return FSXUI.call(menu.cb, 'a list menu callback', i, s.scroll[i], o.args, s.checked[i])
    end
    cb({ ok = false })
end)

FSXUI.onDeath(function() hide(nil) end)

FSXUI.onOwnerStop(function(resource)
    if shown and shown.menu.owner == resource then
        hide(nil)
    end
    for id, menu in pairs(menus) do
        if menu.owner == resource then menus[id] = nil end
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name == FSXUI.RES then shown = nil end
end)

--- `registerMenu({ id, title, position?, place?, colour?, canClose?, walk?,
--- distance?, options, onSelected?, onSideScroll?, onCheck?, onClose? }, cb?)`. With
--- `walk` the player can keep moving while it is open. Returns true, or
--- false and a reason.
exports('registerMenu', function(spec, cb)
    local id = type(spec) == 'table' and FSXText.name(spec.id, 64)
    local options, why = optionList(type(spec) == 'table' and spec.options)
    if not id or not options then
        why = not id and 'id must be a name' or why
        print(('[fsx_lib] registerMenu from %s refused: %s'):format(FSXUI.caller(), why))
        return false, why
    end
    menus[id] = FSXText.look({
        id = id,
        title = FSXText.label(spec.title, 64) or '',
        position = CORNERS[spec.position] and spec.position or 'top-left',
        canClose = spec.canClose ~= false,
        walk = spec.walk == true,
        options = options,
        onSelected = fn(spec.onSelected), onSideScroll = fn(spec.onSideScroll), onCheck = fn(spec.onCheck),
        onClose = fn(spec.onClose), cb = fn(cb),
        owner = FSXUI.caller(),
    }, spec)
    return true
end)

exports('showMenu', show)
exports('hideMenu', function(runClose) return hide(runClose == true and 'Escape' or nil) end)
exports('getOpenMenu', function() return shown and shown.menu.id or nil end)

--- Replace a menu's options, or the option at `index`. A shown menu is
--- drawn again.
exports('setMenuOptions', function(id, options, index)
    local menu = menus[id]
    if not menu then
        return false
    end
    if index ~= nil then
        local i = FSXText.int(index)
        local clean = i and i >= 1 and i <= #menu.options + 1 and i <= 50 and option(options, i)
        if not clean then
            return false
        end
        menu.options[i] = clean
    else
        local clean = optionList(options)
        if not clean then
            return false
        end
        menu.options = clean
    end
    if shown and shown.menu == menu then
        show(id, math.min(shown.index, #menu.options))
    end
    return true
end)
