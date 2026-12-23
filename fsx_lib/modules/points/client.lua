-- SPDX-License-Identifier: Apache-2.0
-- FSXPoints: places in the world with a marker and a "press E" prompt. Load
-- it after the client SDK, '@fsx_core/client/lib.lua' and base/shared:
--
--   client_script '@fsx_lib/modules/points/client.lua'
--
--   FSXPoints.key('E', 'Use a shop')
--   local remove = FSXPoints.add({ coords = vec3(25.7, -1347.3, 29.5), label = 'Open the shop', use = openShop })
--
-- A point is `{ coords, radius? = 1.6, draw?, label, use = fn(point),
-- visible? = fn(point), marker?, data? }`; `marker` is false for none, or
-- `{ type?, width?, height? }` for this point alone; `label` may be a
-- function. Only the nearest point in reach shows its prompt. A point only
-- decides what the player is offered: the server checks the distance again.

FSXKit.needs('points', 'FSXKit', 'base/shared.lua')

-- The owner sets the marker (marker.point.* and marker.accent). A script
-- may replace it for its points: `look.type`, `look.width`, `look.height`
-- and `look.colour = { r, g, b, alpha }`.
FSXPoints = { look = { rotate = true } }

local RES = GetCurrentResourceName()
local keyName = 'E'
local current, currentDistance
local removers = {}

local function prompt(text)
    pcall(function()
        if text then exports.fsx_lib:showTextUI(text, { icon = 'pin' }) else exports.fsx_lib:hideTextUI() end
    end)
end

local function setCurrent(p, distance)
    currentDistance = distance
    if current == p then return end
    current = p
    if not p then return prompt(nil) end
    local label = p.label
    if type(label) == 'function' then label = label(p) end
    prompt(('[%s] %s'):format(keyName, tostring(label or '')))
end

local function near(p, radius, distance)
    local visible = not p.visible or p.visible(p)
    if visible and p.marker ~= false then
        local look = FSXPoints.look
        local m = FSXKit.marker('point', type(p.marker) == 'table' and p.marker or look)
        local c = FSXKit.point(p.coords)
        -- The arrow and the like float at the player's height; a cylinder or ring lies on the ground.
        local z = m.type == 2 and c.z or FSXKit.markerZ(m, c.z - 1.0)
        FSX.client.drawMarker({ coords = { x = c.x, y = c.y, z = z }, type = m.type, size = { m.width, m.width, m.height }, colour = look.colour or FSXKit.markerColour(170), rotate = look.rotate })
    end
    if visible and distance <= radius then
        if not current or current == p or distance < currentDistance then setCurrent(p, distance) end
    elseif current == p then
        setCurrent(nil)
    end
end

--- Add a point; returns the function that removes it.
function FSXPoints.add(p)
    local radius = p.radius or 1.6
    local drop = FSX.client.addPoint({
        coords = p.coords, distance = p.draw or math.max(12.0, radius + 4.0), data = p.data,
        onExit = function()
            if current == p then setCurrent(nil) end
        end,
        nearby = function(point) near(p, radius, point.currentDistance or math.huge) end,
    })
    if not drop then return nil end
    local function remove()
        if not removers[p] then return end
        removers[p] = nil
        drop()
        if current == p then setCurrent(nil) end
    end
    removers[p] = remove
    return remove
end

--- Remove every point of this package.
function FSXPoints.clear()
    for _, remove in pairs(removers) do remove() end
end

--- The point the player can use now, or nil.
function FSXPoints.current()
    return current
end

--- Use the point the player is at, as the key does.
function FSXPoints.use()
    local p = current
    if p and p.use then CreateThread(function() p.use(p) end) end
end

--- Set the key, once at start. Players can change it in the game's own key
--- settings, where `label` names it.
function FSXPoints.key(key, label)
    keyName = key or keyName
    local command = RES .. '_interact'
    RegisterCommand(command, FSXPoints.use, false)
    RegisterKeyMapping(command, label or RES, 'keyboard', keyName)
end

AddEventHandler('onClientResourceStop', function(name)
    if name == RES and current then prompt(nil) end
end)
