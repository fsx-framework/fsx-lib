-- SPDX-License-Identifier: Apache-2.0
-- Context menus: registered by ID, shown one at a time, with nested
-- menus (an option's `menu` opens another; a menu's `menu` names its
-- parent for the back button), icons, descriptions, metadata shown on
-- hover, disabled and read-only options, progress bars in options and
-- option actions (onSelect(args), event, serverEvent with args).
--
-- Only labels and display fields reach the page; functions and args
-- stay here. A menu takes keyboard and mouse focus while it is shown.
-- Menus registered by a resource are dropped when it stops.

local FOCUS = 'context'
local MOST = 200 -- options in one menu
local contexts = {}
local shown = nil -- { ctx, token }
local token = 0

local function metadata(m)
    if m == nil then
        return nil
    end
    if type(m) == 'string' then
        m = { m }
    end
    if type(m) ~= 'table' then
        return nil
    end
    local rows, list = {}, m
    if #m == 0 then -- a map of label = value, in label order
        local keys = {}
        for k in pairs(m) do
            if type(k) == 'string' then keys[#keys + 1] = k end
        end
        table.sort(keys)
        list = {}
        for i, k in ipairs(keys) do
            list[i] = { label = k, value = m[k] }
        end
    end
    for _, row in ipairs(list) do
        if #rows >= 10 then break end
        local r = type(row) == 'table' and row or { label = row }
        local text = FSXText.label(type(r.label) == 'string' and r.label or tostring(r.label), 64)
        if text then
            local v = r.value
            rows[#rows + 1] = {
                label = text,
                value = v ~= nil and FSXText.label(tostring(v), 64) or nil,
                progress = FSXUI.percent(r.progress),
                progressColour = FSXUI.color(r.progressColour or r.progressColor),
            }
        end
    end
    return #rows > 0 and rows or nil
end

local function option(o, i)
    if type(o) ~= 'table' then
        return nil, ('option %d must be a table'):format(i)
    end
    local title = FSXText.label(o.title, 64)
    if not title then
        return nil, ('option %d needs a title'):format(i)
    end
    local description = FSXText.block(o.description, 240)
    return {
        title = title,
        description = description and description ~= '' and description or nil,
        icon = FSXText.icon(o.icon),
        iconColor = FSXUI.color(o.iconColor),
        iconAnimation = FSXText.motion(o.iconAnimation),
        image = FSXUI.image(o.image),
        progress = FSXUI.percent(o.progress),
        progressColour = FSXUI.color(o.progressColour or o.progressColor),
        arrow = o.arrow == true or nil,
        disabled = o.disabled == true or nil,
        readOnly = o.readOnly == true or nil,
        menu = FSXText.name(o.menu, 64),
        metadata = metadata(o.metadata),
        actions = FSXUI.actions(o),
    }
end

--- A context menu, checked, or nil and a reason. `options` is a list,
--- or a map of title = option shown in title order.
local function context(spec)
    if type(spec) ~= 'table' then
        return nil, 'a context menu must be a table'
    end
    local id = FSXText.name(spec.id, 64)
    if not id then
        return nil, 'id must be a name'
    end
    local list = type(spec.options) == 'table' and spec.options or {}
    if #list == 0 and next(list) then
        local titles = {}
        for k, o in pairs(list) do
            if type(k) == 'string' and type(o) == 'table' then titles[#titles + 1] = k end
        end
        table.sort(titles)
        local ordered = {}
        for i, k in ipairs(titles) do
            local o = {}
            for key, v in pairs(list[k]) do o[key] = v end
            o.title = o.title or k
            ordered[i] = o
        end
        list = ordered
    end
    if #list > MOST then
        return nil, ('at most %d options'):format(MOST)
    end
    local options = {}
    for i, o in ipairs(list) do
        local clean, why = option(o, i)
        if not clean then
            return nil, why
        end
        options[i] = clean
    end
    return FSXText.look({
        id = id,
        title = FSXText.label(spec.title, 64) or '',
        menu = FSXText.name(spec.menu, 64),
        canClose = spec.canClose ~= false,
        onExit = FSXText.callable(spec.onExit) and spec.onExit or nil,
        onBack = FSXText.callable(spec.onBack) and spec.onBack or nil,
        options = options,
        owner = FSXUI.caller(),
    }, spec)
end

local function hide(runExit)
    local s = shown
    if not s then
        return false
    end
    shown = nil
    FSXUI.focus(FOCUS, false)
    FSXUI.send({ type = 'contextClose' })
    if runExit then
        FSXUI.call(s.ctx.onExit, 'a context menu onExit')
    end
    return true
end

local function show(id)
    local ctx = contexts[id]
    if not ctx then
        print(('[fsx_lib] showContext: no context menu %s'):format(tostring(id)))
        return false
    end
    token = token + 1
    shown = { ctx = ctx, token = token }
    local options = {}
    for i, o in ipairs(ctx.options) do
        options[i] = {
            title = o.title, description = o.description, icon = o.icon, iconColor = o.iconColor,
            iconAnimation = o.iconAnimation, image = o.image, progress = o.progress, progressColour = o.progressColour,
            arrow = (o.arrow or o.menu ~= nil) or nil, disabled = o.disabled, readOnly = o.readOnly, metadata = o.metadata,
        }
    end
    FSXUI.send({
        type = 'context',
        context = { token = token, title = ctx.title, back = ctx.menu ~= nil, canClose = ctx.canClose, options = options, colour = ctx.colour, place = ctx.place },
    })
    FSXUI.focus(FOCUS, true, true)
    FSXUI.stay(FOCUS, ctx.distance, function() hide(true) end)
    return true
end

RegisterNUICallback('context', function(data, cb)
    local s = shown
    if not s or type(data) ~= 'table' or FSXText.int(data.token) ~= s.token then
        return cb({ ok = false })
    end
    local ctx = s.ctx
    if data.action == 'select' then
        local o = ctx.options[FSXText.int(data.index) or 0]
        if not o or o.disabled or o.readOnly then
            return cb({ ok = false })
        end
        if o.menu then
            return cb({ ok = show(o.menu) })
        end
        if not FSXUI.hasActions(o.actions) then
            return cb({ ok = false })
        end
        hide(false)
        cb({ ok = true })
        return FSXUI.runActions(o.actions, 'a context option', o.actions.args)
    elseif data.action == 'back' and ctx.menu then
        FSXUI.call(ctx.onBack, 'a context menu onBack')
        return cb({ ok = show(ctx.menu) })
    elseif data.action == 'close' and ctx.canClose then
        return cb({ ok = hide(true) })
    end
    cb({ ok = false })
end)

FSXUI.onDeath(function() hide(false) end)

FSXUI.onOwnerStop(function(resource)
    if shown and shown.ctx.owner == resource then
        hide(false)
    end
    for id, ctx in pairs(contexts) do
        if ctx.owner == resource then contexts[id] = nil end
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name == FSXUI.RES then shown = nil end
end)

--- Register one context menu or a list of them. Returns true, or false
--- and a reason. Registering an ID again replaces it.
exports('registerContext', function(spec)
    local list = type(spec) == 'table' and spec.id == nil and spec or { spec }
    local clean = {}
    for i, s in ipairs(list) do
        local ctx, why = context(s)
        if not ctx then
            print(('[fsx_lib] registerContext from %s refused: %s'):format(FSXUI.caller(), why))
            return false, why
        end
        clean[i] = ctx
    end
    for _, ctx in ipairs(clean) do
        contexts[ctx.id] = ctx
    end
    return #clean > 0
end)

exports('showContext', show)
exports('hideContext', function(runExit) return hide(runExit == true) end)
exports('getOpenContextMenu', function() return shown and shown.ctx.id or nil end)
