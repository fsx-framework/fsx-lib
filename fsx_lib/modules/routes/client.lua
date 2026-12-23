-- SPDX-License-Identifier: Apache-2.0
-- FSXRoutes on the client: shows the player's route (a blip with a GPS
-- line, a marker, a prompt with the count) and tells the server when the
-- player is at the checkpoint. The server checks every report. Load it
-- after the client SDK, '@fsx_core/client/lib.lua' and base:
--
--   client_script '@fsx_lib/modules/routes/client.lua'
--
--   RegisterCommand('quitjob', FSXRoutes.quit, false)

FSXKit.needs('routes', 'FSXBase', 'base/client.lua')

FSXRoutes = {
    look = {
        -- The owner sets the marker (marker.foot.*, marker.vehicle.* and
        -- marker.accent). A script may replace it for its routes with
        -- `foot` or `vehicle = { type?, width?, height? }` and
        -- `colour = { r, g, b, alpha }`. A marker is never wider than the
        -- area that counts.
        marker = { drawDistance = 120.0 },
        blip = { sprite = 1, colour = 1, scale = 0.9, routeColour = 1 },
    },
    reportEveryMs = 750, -- how often to ask while inside the checkpoint
}

local GROUND_REACH = 2.0 -- metres
local GROUND_EVERY_MS = 500 -- between two tries to find the ground
local RES = GetCurrentResourceName()
local C = FSX.client
local current, blip, removePoint, asking

local function prompt(message)
    pcall(function()
        if message then exports.fsx_lib:showTextUI(message, { icon = 'flag' }) else exports.fsx_lib:hideTextUI() end
    end)
end

local function clearPoint()
    if blip then C.removeBlip(blip) end
    if removePoint then removePoint() end
    blip, removePoint = nil, nil
end

--- Whether the player is placed as the route asks for at point `p`.
local function placed(run, p)
    local vehicle = C.cache.vehicle
    if p.onFoot then return not vehicle end
    if not run.vehicle then return true end
    return vehicle and C.cache.seat == -1
end

local show

local function report(run, index)
    if asking then return end
    asking = true
    CreateThread(function()
        local answer = FSXBase.call('route.reach', { run = run.id, index = index }, 70000)
        asking = false
        if type(answer) == 'table' and current == run and answer.index and answer.index > run.index then
            run.index = answer.index
            if not answer.done then show() end
        end
    end)
end

--- The ground under point `p`, or nil while the game has not loaded it. A
--- point is a player's position, so its ground is about a metre below; one
--- set a little too high or low is corrected up to GROUND_REACH.
local function groundOf(p)
    local found, z = GetGroundZFor_3dCoord(p.x + 0.0, p.y + 0.0, p.z + 1.0, false)
    if (found == true or found == 1) and math.abs(p.z - 1.0 - z) <= GROUND_REACH then return z end
end

local function near(run, p)
    local lastAsk, lastLook, ground = 0, -GROUND_EVERY_MS, nil
    local m = FSXRoutes.look.marker
    local kind = p.onFoot and 'foot' or 'vehicle'
    return function()
        local now = GetGameTimer()
        if not ground and now - lastLook >= GROUND_EVERY_MS then
            lastLook, ground = now, groundOf(p)
        end
        local z = ground or p.z - 1.0
        local shape = FSXKit.marker(kind, m[kind])
        local width = math.min(p.radius * 2, shape.width) + 0.0
        C.drawMarker({ coords = { x = p.x, y = p.y, z = FSXKit.markerZ(shape, z) }, type = shape.type, size = { width, width, shape.height }, colour = m.colour or FSXKit.markerColour(140) })
        local here = GetEntityCoords(PlayerPedId())
        if FSXKit.distance(here, { x = p.x, y = p.y, z = z + 1.0 }) > p.radius or not placed(run, p) then return end
        if now - lastAsk < FSXRoutes.reportEveryMs then return end
        lastAsk = now
        report(run, run.index)
    end
end

--- Show the current checkpoint.
show = function()
    clearPoint()
    local run = current
    local p = run and run.points[run.index]
    if not p then return prompt(nil) end
    local look, own = FSXRoutes.look.blip, run.blip or {}
    blip = C.addBlip({
        coords = p, sprite = own.sprite or look.sprite, colour = own.colour or look.colour, scale = look.scale,
        name = p.label or run.label, shortRange = false, route = true, routeColour = look.routeColour,
    })
    prompt(FSXKit.text('client.route', { label = run.label, index = run.index, total = #run.points }))
    removePoint = C.addPoint({ coords = p, distance = FSXRoutes.look.marker.drawDistance, nearby = near(run, p) })
end

local function clear()
    if not current then return end
    current = nil
    clearPoint()
    prompt(nil)
end

RegisterNetEvent(RES .. ':routes', function(kind, payload)
    payload = type(payload) == 'table' and payload or {}
    if kind == 'run' then
        current = payload
        show()
    elseif not current or current.id ~= payload.id then
        return
    elseif kind == 'point' and payload.index ~= current.index then
        current.index = payload.index
        show()
    elseif kind == 'end' then
        clear()
    end
end)

--- Whether a route is running.
function FSXRoutes.active()
    return current ~= nil
end

--- Give the route up; the server pays what its checkpoints earned.
function FSXRoutes.quit()
    if not current then return end
    CreateThread(function() FSXBase.call('route.quit') end)
end

AddEventHandler('onClientResourceStop', function(name)
    if name == RES then clear() end
end)
