-- SPDX-License-Identifier: Apache-2.0
-- The zone tool: draw a zone in the world and get its code on the
-- clipboard, ready for FSX.client.addBoxZone, addSphereZone, addPolyZone
-- and FSXZones.new. An admin opens it with /zone (server.lua). The player
-- looks at a place and presses E; the row of keys at the bottom right says
-- the rest. Nothing is saved on the server and nothing changes in the world.

local tool = nil
local FAST, SLOW = 0.5, 0.1

local KEYS = {
    place = 38, faster = 21, up = 172, down = 173, left = 174, right = 175, taller = 10, lower = 11,
    wheelUp = 15, wheelDown = 14, raise = 19, done = 191, back = 177,
}
-- Off while the tool is open, so its keys do nothing else.
local OFF = { 14, 15, 16, 17, 24, 25, 27, 37, 38, 44, 45, 140, 141, 142, 172, 173, 174, 175, 10, 11, 19, 191, 201, 177, 199, 200, 257 }

local function vec(x, y, z) return { x = x + 0.0, y = y + 0.0, z = z + 0.0 } end

-- ------------------------------------------------------------ the shape

local SHAPES = {}

SHAPES.box = {
    hints = {
        { control = KEYS.done, label = 'Copy' }, { control = KEYS.back, label = 'Close' },
        { control = KEYS.taller, label = 'Height' }, { control = KEYS.wheelUp, label = 'Turn' },
        { control = KEYS.up, label = 'Length' }, { control = KEYS.left, label = 'Width' },
        { control = KEYS.faster, label = 'Bigger steps' }, { control = KEYS.place, label = 'Put it here' },
    },
    new = function(at) return { at = at, x = 2.0, y = 2.0, z = 2.0, turn = 0.0 } end,
    place = function(s, at) s.at = at end,
    size = function(s, dx, dy, dz)
        s.x, s.y, s.z = math.max(0.2, s.x + dx), math.max(0.2, s.y + dy), math.max(0.2, s.z + dz)
    end,
    turn = function(s, by) s.turn = (s.turn + by) % 360 end,
    zone = function(s)
        return { coords = vec(s.at.x, s.at.y, s.at.z + s.z / 2), size = vec(s.x, s.y, s.z), rotation = s.turn + 0.0 }
    end,
}

SHAPES.sphere = {
    hints = {
        { control = KEYS.done, label = 'Copy' }, { control = KEYS.back, label = 'Close' },
        { control = KEYS.up, label = 'Radius' }, { control = KEYS.faster, label = 'Bigger steps' }, { control = KEYS.place, label = 'Put it here' },
    },
    new = function(at) return { at = at, radius = 2.0 } end,
    place = function(s, at) s.at = at end,
    size = function(s, _, dy) s.radius = math.max(0.2, s.radius + dy) end,
    zone = function(s) return { coords = vec(s.at.x, s.at.y, s.at.z), radius = s.radius } end,
}

SHAPES.poly = {
    hints = {
        { control = KEYS.done, label = 'Copy' }, { control = KEYS.back, label = 'Take the last corner back, or close' },
        { control = KEYS.taller, label = 'Height' }, { control = KEYS.faster, label = 'Bigger steps' }, { control = KEYS.place, label = 'Add a corner' },
    },
    new = function() return { points = {}, height = 3.0, lift = 0.0 } end,
    place = function(s, at)
        if #s.points < 60 then s.points[#s.points + 1] = at end
    end,
    size = function(s, _, _, dz) s.height = math.max(0.5, s.height + dz) end,
    undo = function(s) return table.remove(s.points) ~= nil end,
    zone = function(s)
        if #s.points < 3 then return nil end
        local out = {}
        for i, p in ipairs(s.points) do out[i] = vec(p.x, p.y, p.z + s.height / 2) end
        return { points = out, thickness = s.height }
    end,
}

local function raise(s, by)
    if s.at then s.at = vec(s.at.x, s.at.y, s.at.z + by) end
    for i, p in ipairs(s.points or {}) do s.points[i] = vec(p.x, p.y, p.z + by) end
end

-- ------------------------------------------------------------ as text

local function v3(p) return ('vec3(%.2f, %.2f, %.2f)'):format(p.x, p.y, p.z) end

local CALLS = { box = 'addBoxZone', sphere = 'addSphereZone', poly = 'addPolyZone' }

--- The zone as Lua: a call of the core's client library, or only its table.
local function code(kind, zone, format)
    local body
    if kind == 'box' then
        body = ('{ coords = %s, size = %s, rotation = %.1f }'):format(v3(zone.coords), v3(zone.size), zone.rotation)
    elseif kind == 'sphere' then
        body = ('{ coords = %s, radius = %.2f }'):format(v3(zone.coords), zone.radius)
    else
        local lines = {}
        for i, p in ipairs(zone.points) do lines[i] = '        ' .. v3(p) .. ',' end
        body = ('{\n    points = {\n%s\n    },\n    thickness = %.2f,\n}'):format(table.concat(lines, '\n'), zone.thickness)
    end
    return format == 'table' and body or ('FSX.client.%s(%s)'):format(CALLS[kind], body)
end

-- ------------------------------------------------------------ drawing

local function wall(a, b, low, high, c)
    for _, t in ipairs({ { a, low, b, low, b, high }, { b, high, a, high, a, low }, { b, low, a, low, a, high }, { a, high, b, high, b, low } }) do
        DrawPoly(t[1].x, t[1].y, t[2], t[3].x, t[3].y, t[4], t[5].x, t[5].y, t[6], c[1], c[2], c[3], 70)
    end
    DrawLine(a.x, a.y, low, b.x, b.y, low, c[1], c[2], c[3], 230)
    DrawLine(a.x, a.y, high, b.x, b.y, high, c[1], c[2], c[3], 230)
    DrawLine(a.x, a.y, low, a.x, a.y, high, c[1], c[2], c[3], 230)
end

local function draw(t, colour)
    local s = t.shape
    if t.kind == 'sphere' then
        DrawMarker(28, s.at.x + 0.0, s.at.y + 0.0, s.at.z + 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, s.radius, s.radius, s.radius,
            colour[1], colour[2], colour[3], 90, false, false, 2, false, nil, nil, false)
        return
    end
    local corners, low, high = {}, nil, nil
    if t.kind == 'box' then
        for i, k in ipairs({ { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } }) do
            corners[i] = FSXTools.offset(s.at, s.turn, k[1] * s.x / 2, k[2] * s.y / 2)
        end
        low, high = s.at.z + 0.0, s.at.z + s.z + 0.0
    else
        local sum = 0
        for i, p in ipairs(s.points) do corners[i], sum = p, sum + p.z end
        if #corners == 0 then return end
        low = sum / #corners + 0.0
        high = low + s.height
        if t.aim and #corners < 60 then corners[#corners + 1] = t.aim end
    end
    if #corners < 2 then return end
    for i = 1, #corners do wall(corners[i], corners[i % #corners + 1], low, high, colour) end
end

local function cross(at, colour)
    DrawLine(at.x - 0.2, at.y + 0.0, at.z + 0.02, at.x + 0.2, at.y + 0.0, at.z + 0.02, colour[1], colour[2], colour[3], 255)
    DrawLine(at.x + 0.0, at.y - 0.2, at.z + 0.02, at.x + 0.0, at.y + 0.2, at.z + 0.02, colour[1], colour[2], colour[3], 255)
end

-- ------------------------------------------------------------ keys

local function yes(v) return v == true or v == 1 end
local function pressed(key) return yes(IsDisabledControlJustPressed(0, KEYS[key])) end

--- A key held down counts again every 60 ms.
local function held(t, key)
    if not yes(IsDisabledControlPressed(0, KEYS[key])) then return 0 end
    local now = GetGameTimer()
    if now - (t.last[key] or 0) < 60 then return 0 end
    t.last[key] = now
    return 1
end

local function copyOut(t)
    local zone = SHAPES[t.kind].zone(t.shape)
    if not zone then
        FSXUI.toast({ text = 'A polygon needs at least three corners.', kind = 'warning' })
        return false
    end
    local text = code(t.kind, zone, Config.zonetool.format)
    FSXUI.copy(text)
    print(text)
    FSXUI.toast({ title = 'Zone copied', text = 'Paste it into your script. It is in the F8 console too.', kind = 'success' })
    return true
end

--- One frame's keys. False when the tool is done.
local function input(t)
    local def, s = SHAPES[t.kind], t.shape
    local step = yes(IsControlPressed(0, KEYS.faster)) and FAST or SLOW
    if t.aim and pressed('place') then def.place(s, t.aim) end
    def.size(s, (held(t, 'right') - held(t, 'left')) * step, (held(t, 'up') - held(t, 'down')) * step, 0)
    local rise = (held(t, 'taller') - held(t, 'lower')) * step
    if rise ~= 0 then
        if yes(IsDisabledControlPressed(0, KEYS.raise)) then raise(s, rise) else def.size(s, 0, 0, rise) end
    end
    if def.turn then
        local by = step == FAST and 15 or 3
        if pressed('wheelUp') then def.turn(s, by) elseif pressed('wheelDown') then def.turn(s, -by) end
    end
    if pressed('done') then return not copyOut(t) end
    if pressed('back') then return def.undo ~= nil and def.undo(s) end
    return true
end

-- ------------------------------------------------------------ the tool

local function stop()
    local t = tool
    if not t then return false end
    tool = nil
    t.release()
    if t.hints then t.hints:remove() end
    return true
end

--- What the player looks at, asked for ten times a second.
local function aimLoop(t)
    while tool == t do
        local found = FSXTools.aim(60.0)
        t.aim = found and vec(found.coords.x, found.coords.y, found.coords.z) or nil
        Wait(100)
    end
end

local function start(kind)
    stop()
    if not SHAPES[kind] then
        FSXUI.toast({ text = 'Choose box, sphere or poly.', kind = 'warning' })
        return false
    end
    local at = GetEntityCoords(PlayerPedId())
    local t = { kind = kind, last = {}, shape = SHAPES[kind].new(vec(at.x, at.y, at.z - 1.0)), release = FSXControls.hold({ controls = OFF }) }
    tool = t
    CreateThread(function() aimLoop(t) end)
    CreateThread(function()
        local hints = FSXScaleform.keys(SHAPES[kind].hints)
        if tool == t then t.hints = hints elseif hints then hints:remove() end
    end)
    CreateThread(function()
        local colour = { FSXTools.rgb(Config.marker.accent ~= '' and Config.marker.accent or Config.theme.accent) }
        while tool == t do
            draw(t, colour)
            if t.aim then cross(t.aim, colour) end
            if not input(t) then
                -- the closing key stays off until it is up again
                Wait(150)
                if tool == t then stop() end
            end
            Wait(0)
        end
    end)
    return true
end

RegisterNetEvent('fsx_lib:zonetool', function(kind)
    kind = type(kind) == 'string' and kind:lower() or 'box'
    start(kind == 'polygon' and 'poly' or kind)
end)

FSXUI.onDeath(stop)

AddEventHandler('onResourceStop', function(name)
    if name == FSXUI.RES then stop() end
end)
