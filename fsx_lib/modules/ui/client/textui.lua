-- SPDX-License-Identifier: Apache-2.0
-- The text UI: one help prompt (the kit's <fsx-prompt>) at a screen
-- edge, such as "[E] Open the locker". A leading "[KEY]" becomes the key
-- cap. Scripts often call showTextUI every frame or tick: the same text
-- again sends nothing. It never takes focus, and it hides when the
-- resource that showed it stops.

local shown = nil -- the prompt as sent
local owner = nil
local EDGES = { ['right-center'] = true, ['left-center'] = true, ['top-center'] = true, ['bottom-center'] = true }

local PARTS = { 'text', 'key', 'icon', 'position', 'iconColor', 'iconAnimation', 'colour', 'place' }

local function same(a, b)
    if not a or not b then return false end
    for _, part in ipairs(PARTS) do
        if a[part] ~= b[part] then return false end
    end
    return true
end

--- Show `text` with `{ position?, icon?, iconColor?, iconAnimation?, key?,
--- colour?, place? }`. Returns true when shown.
local function show(text, options)
    options = type(options) == 'table' and options or {}
    local clean = FSXText.label(text, 120)
    if not clean then
        return false
    end
    local key, rest = clean:match('^%[([^%]]+)%]%s*(.*)$')
    if key and #key <= 12 and rest ~= '' then
        clean = rest
    else
        key = nil
    end
    local view = {
        text = clean,
        key = FSXText.label(options.key, 12) or key,
        icon = FSXText.name(options.icon, 32),
        position = EDGES[options.position] and options.position or 'right-center',
        iconColor = FSXText.colour(options.iconColor),
        iconAnimation = FSXText.motion(options.iconAnimation),
    }
    FSXText.look(view, options)
    owner = FSXUI.caller()
    if same(view, shown) then
        return true
    end
    shown = view
    FSXUI.send({ type = 'textui', textui = view })
    return true
end

local function hide()
    if not shown then
        return false
    end
    shown = nil
    FSXUI.send({ type = 'textui', textui = false })
    return true
end

AddEventHandler('onResourceStop', function(name)
    if name == FSXUI.RES then shown = nil end
end)

FSXUI.onOwnerStop(function(resource)
    if owner == resource then hide() end
end)

exports('showTextUI', show)
exports('hideTextUI', hide)
exports('isTextUIOpen', function()
    return shown ~= nil, shown and shown.text or nil
end)
