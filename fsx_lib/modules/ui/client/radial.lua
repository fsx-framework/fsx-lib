-- SPDX-License-Identifier: Apache-2.0
-- The radial menu, on a key mapping (Config.radial.key, F1 by default;
-- each player can rebind it). Its first ring holds the items added with
-- addRadialItem (or to a named ring, with its ID): global ones stay until removed; contextual ones carry
-- `canInteract()`, asked each time the menu opens, or are added and
-- removed as the player enters and leaves a place. An item's `menu`
-- opens a ring registered with registerRadial; the centre goes back.
--
-- An item's actions are onSelect(currentMenuId, index), event and
-- serverEvent with args. The menu closes after a choice unless the item
-- says keepOpen. It takes keyboard and mouse focus while open and drops
-- the items and rings of a resource that stops.

local R = Config.radial
local FOCUS = 'radial'
local MAX_ITEMS = 40

local items = {} -- the first ring, in the order added
local rings = {} -- id -> { id, items, owner }
local disabled = false
local shown = nil -- { token, stack = { ring IDs }, items = { visible items } }
local token = 0

local function item(i, spec, needId)
    if type(spec) ~= 'table' then
        return nil, ('item %d must be a table'):format(i)
    end
    local id = FSXText.name(spec.id, 64)
    local text = FSXText.label(spec.label, 32)
    if (needId and not id) or not text then
        return nil, ('item %d needs %s'):format(i, needId and 'an id and a label' or 'a label')
    end
    return {
        id = id,
        label = text,
        icon = FSXText.name(spec.icon, 32),
        iconColor = FSXUI.color(spec.iconColor),
        iconAnimation = FSXText.motion(spec.iconAnimation),
        menu = FSXText.name(spec.menu, 64),
        keepOpen = spec.keepOpen == true,
        canInteract = FSXText.callable(spec.canInteract) and spec.canInteract or nil,
        actions = FSXUI.actions(spec),
        owner = FSXUI.caller(),
    }
end

--- One item or a list of them, checked.
local function itemList(spec, needId)
    local list = type(spec) == 'table' and (spec.label ~= nil and { spec } or spec) or nil
    if type(list) ~= 'table' or #list < 1 or #list > MAX_ITEMS then
        return nil, ('give 1 to %d items'):format(MAX_ITEMS)
    end
    local out = {}
    for i, s in ipairs(list) do
        local clean, why = item(i, s, needId)
        if not clean then
            return nil, why
        end
        out[i] = clean
    end
    return out
end

--- The items of a ring the player may see now.
local function visible(list)
    local out = {}
    for _, it in ipairs(list) do
        if not it.canInteract or FSXUI.call(it.canInteract, 'a radial canInteract') == true then
            out[#out + 1] = it
        end
    end
    return out
end

local function hide()
    if not shown then
        return false
    end
    shown = nil
    FSXUI.focus(FOCUS, false)
    FSXUI.send({ type = 'radialClose' })
    return true
end

--- Show ring `id` (nil: the first ring) with the stack of rings above it.
local function showRing(id, stack)
    local ring = id and rings[id]
    if id and not ring then
        print(('[fsx_lib] radial: no ring %s'):format(id))
        return false
    end
    local list = visible(ring and ring.items or items)
    if #list == 0 and not id then
        return hide()
    end
    token = token + 1
    shown = { token = token, stack = stack, items = list }
    local out = {}
    for i, it in ipairs(list) do
        out[i] = { label = it.label, icon = it.icon, iconColor = it.iconColor, iconAnimation = it.iconAnimation, menu = it.menu ~= nil or nil }
    end
    FSXUI.send({ type = 'radial', radial = { token = token, id = id, back = #stack > 0, items = out } })
    if not FSXUI.holds(FOCUS) then
        FSXUI.focus(FOCUS, true, true)
        FSXUI.stay(FOCUS, nil, hide)
        if SetCursorLocation then SetCursorLocation(0.5, 0.5) end
    end
    return true
end

--- Open the first ring, or ring `id`. False when it has nothing to show.
local function open(id)
    if disabled or not R.enabled or FSXUI.dead() or IsPauseMenuActive() then
        return false
    end
    return showRing(id, {})
end

RegisterNUICallback('radial', function(data, cb)
    local s = shown
    if not s or type(data) ~= 'table' or FSXText.int(data.token) ~= s.token then
        return cb({ ok = false })
    end
    if data.action == 'close' then
        return cb({ ok = hide() })
    elseif data.action == 'back' then
        if #s.stack == 0 then
            return cb({ ok = hide() })
        end
        local stack = { table.unpack(s.stack, 1, #s.stack - 1) }
        return cb({ ok = showRing(stack[#stack], stack) })
    elseif data.action == 'select' then
        local i = FSXText.int(data.index) or 0
        local it = s.items[i]
        if not it then
            return cb({ ok = false })
        end
        local here = s.stack[#s.stack]
        if it.menu then
            local stack = { table.unpack(s.stack) }
            stack[#stack + 1] = it.menu
            return cb({ ok = showRing(it.menu, stack) })
        end
        if not it.keepOpen then
            hide()
        end
        cb({ ok = true })
        return FSXUI.runActions(it.actions, 'a radial item', here, i)
    end
    cb({ ok = false })
end)

RegisterCommand(R.command, function()
    if not hide() and not IsNuiFocused() then
        open(nil)
    end
end, false)
RegisterKeyMapping(R.command, R.label, 'keyboard', R.key)

FSXUI.onDeath(hide)

FSXUI.onOwnerStop(function(resource)
    local kept = {}
    for _, it in ipairs(items) do
        if it.owner ~= resource then kept[#kept + 1] = it end
    end
    items = kept
    for id, ring in pairs(rings) do
        if ring.owner == resource then
            rings[id] = nil
        else
            local rest = {}
            for _, it in ipairs(ring.items) do
                if it.owner ~= resource then rest[#rest + 1] = it end
            end
            ring.items = rest
        end
    end
    if shown then hide() end
end)

AddEventHandler('onResourceStop', function(name)
    if name == FSXUI.RES then shown = nil end
end)

--- The items of the first ring (nil) or of ring `id`, made when it is new.
local function ringItems(id)
    if id == nil then return items end
    local ring = rings[id] or { id = id, items = {}, owner = FSXUI.caller() }
    rings[id] = ring
    return ring.items
end

--- Draw the ring shown now again when it is `id`.
local function redraw(id)
    if shown and shown.stack[#shown.stack] == id then showRing(id, shown.stack) end
end

--- Add items (one or a list, each with an id) to the first ring, or to ring
--- `ringId`. An item with the ID of one already there replaces it. Returns
--- true, or false and a reason.
exports('addRadialItem', function(spec, ringId)
    local list, why = itemList(spec, true)
    if list and ringId ~= nil and not FSXText.name(ringId, 64) then
        list, why = nil, 'the ring ID must be a name'
    end
    if not list then
        print(('[fsx_lib] addRadialItem from %s refused: %s'):format(FSXUI.caller(), why))
        return false, why
    end
    local ring = ringItems(ringId)
    for _, it in ipairs(list) do
        local at = #ring + 1
        for i, old in ipairs(ring) do
            if old.id == it.id then at = i break end
        end
        if at > MAX_ITEMS then
            return false, 'the radial menu is full'
        end
        ring[at] = it
    end
    redraw(ringId)
    return true
end)

--- Take an item out of the first ring, or out of ring `ringId`.
exports('removeRadialItem', function(id, ringId)
    local ring = items
    if ringId ~= nil then ring = rings[ringId] and rings[ringId].items or {} end
    for i, it in ipairs(ring) do
        if it.id == id then
            table.remove(ring, i)
            redraw(ringId)
            return true
        end
    end
    return false
end)

exports('clearRadialItems', function()
    items = {}
    if shown and #shown.stack == 0 then hide() end
end)

--- Register a ring for items to open: `{ id, items }`.
exports('registerRadial', function(spec)
    local id = type(spec) == 'table' and FSXText.name(spec.id, 64)
    local list, why = itemList(type(spec) == 'table' and spec.items, false)
    if not id or not list then
        why = not id and 'id must be a name' or why
        print(('[fsx_lib] registerRadial from %s refused: %s'):format(FSXUI.caller(), why))
        return false, why
    end
    rings[id] = { id = id, items = list, owner = FSXUI.caller() }
    return true
end)

exports('showRadial', function(id) return open(id ~= nil and FSXText.name(id, 64) or nil) end)
exports('hideRadial', hide)
exports('disableRadial', function(state)
    disabled = state ~= false
    if disabled then hide() end
end)
exports('getCurrentRadialId', function()
    return shown and shown.stack[#shown.stack] or nil
end)
exports('isRadialOpen', function() return shown ~= nil end)
