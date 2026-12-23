-- SPDX-License-Identifier: Apache-2.0
-- FSXZones: whether a point is inside a sphere, a box or a polygon, on the
-- server too. The core's client library tells a client script when its
-- player walks into a zone; a server should check the place again before it
-- pays or hands something out. Load it in your package:
--
--   shared_script '@fsx_lib/modules/zones/shared.lua'
--
--   local yard = FSXZones.new({ points = Config.yard, thickness = 6.0 })
--   if yard:has(GetEntityCoords(GetPlayerPed(source))) then ... end
--
-- A zone takes the same table as FSX.client.addSphereZone, addBoxZone and
-- addPolyZone, so one entry in config.lua serves both sides, and the zone
-- tool (/zone) writes it.

FSXZones = {}

local Zone = {}
Zone.__index = Zone

local function xyz(v)
    if v == nil then return nil end
    local ok, x, y, z = pcall(function() return v.x or v[1], v.y or v[2], v.z or v[3] end)
    if ok and type(x) == 'number' and type(y) == 'number' and type(z) == 'number' then return x + 0.0, y + 0.0, z + 0.0 end
end

local function positive(v) return type(v) == 'number' and v > 0 and v < math.huge end

local HAS = {
    sphere = function(s, x, y, z)
        local dx, dy, dz = x - s.x, y - s.y, z - s.z
        return dx * dx + dy * dy + dz * dz <= s.radius * s.radius
    end,
    box = function(s, x, y, z)
        local dx, dy = x - s.x, y - s.y
        return math.abs(dx * s.cos + dy * s.sin) <= s.hx and math.abs(dy * s.cos - dx * s.sin) <= s.hy and math.abs(z - s.z) <= s.hz
    end,
    poly = function(s, x, y, z)
        if z < s.low or z > s.high then return false end
        local inside, n = false, #s.xs
        local j = n
        for i = 1, n do
            local xi, yi, xj, yj = s.xs[i], s.ys[i], s.xs[j], s.ys[j]
            if (yi > y) ~= (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi then inside = not inside end
            j = i
        end
        return inside
    end,
}

--- Whether `point` (a vector, or a table with x, y, z) is inside.
function Zone:has(point)
    local x, y, z = xyz(point)
    return x ~= nil and HAS[self.kind](self, x, y, z)
end

--- Metres from `point` to the middle of the zone, or nil.
function Zone:distance(point)
    local x, y, z = xyz(point)
    if not x then return nil end
    return math.sqrt((x - self.x) ^ 2 + (y - self.y) ^ 2 + (z - self.z) ^ 2)
end

--- A random point on the zone's floor, as `{ x, y, z }`.
function Zone:random()
    if self.kind == 'sphere' then
        local a, r = math.random() * 2 * math.pi, self.radius * math.sqrt(math.random())
        return { x = self.x + math.cos(a) * r, y = self.y + math.sin(a) * r, z = self.z }
    elseif self.kind == 'box' then
        local lx, ly = (math.random() * 2 - 1) * self.hx, (math.random() * 2 - 1) * self.hy
        return { x = self.x + lx * self.cos - ly * self.sin, y = self.y + lx * self.sin + ly * self.cos, z = self.z - self.hz }
    end
    for _ = 1, 200 do
        local x = self.minX + math.random() * (self.maxX - self.minX)
        local y = self.minY + math.random() * (self.maxY - self.minY)
        if HAS.poly(self, x, y, self.z) then return { x = x, y = y, z = self.low } end
    end
    return { x = self.xs[1], y = self.ys[1], z = self.low }
end

--- A zone from its table:
---   sphere   { coords, radius }
---   box      { coords, size = { x, y, z }, rotation? }
---   polygon  { points = { at least 3 }, thickness? (4, half above and half
---            below the points' mean height) }
--- The zone, or nil and what is wrong with the table.
function FSXZones.new(def)
    if type(def) ~= 'table' then return nil, 'a zone must be a table' end
    if def.points ~= nil then
        if type(def.points) ~= 'table' or #def.points < 3 then return nil, 'points needs at least 3 places' end
        local thickness = def.thickness == nil and 4 or def.thickness
        if not positive(thickness) then return nil, 'thickness must be more than 0' end
        local s = { kind = 'poly', data = def.data, xs = {}, ys = {}, minX = math.huge, maxX = -math.huge, minY = math.huge, maxY = -math.huge }
        local sum = 0
        for i, p in ipairs(def.points) do
            local x, y, z = xyz(p)
            if not x then return nil, ('point %d needs x, y and z'):format(i) end
            s.xs[i], s.ys[i], sum = x, y, sum + z
            s.minX, s.maxX, s.minY, s.maxY = math.min(s.minX, x), math.max(s.maxX, x), math.min(s.minY, y), math.max(s.maxY, y)
        end
        s.x, s.y, s.z = (s.minX + s.maxX) / 2, (s.minY + s.maxY) / 2, sum / #s.xs
        s.low, s.high = s.z - thickness / 2, s.z + thickness / 2
        return setmetatable(s, Zone)
    end
    local x, y, z = xyz(def.coords)
    if not x then return nil, 'coords needs x, y and z' end
    if def.size ~= nil then
        local sx, sy, sz = xyz(def.size)
        if not positive(sx) or not positive(sy) or not positive(sz) then return nil, 'size needs x, y and z above 0' end
        local a = math.rad(type(def.rotation) == 'number' and def.rotation or 0)
        return setmetatable({ kind = 'box', data = def.data, x = x, y = y, z = z, cos = math.cos(a), sin = math.sin(a), hx = sx / 2, hy = sy / 2, hz = sz / 2 }, Zone)
    end
    if not positive(def.radius) then return nil, 'a zone needs radius, size or points' end
    return setmetatable({ kind = 'sphere', data = def.data, x = x, y = y, z = z, radius = def.radius + 0.0 }, Zone)
end

--- The first zone of a list that holds `point`, and its place in the list.
function FSXZones.find(zones, point)
    for i, zone in ipairs(zones) do
        if zone:has(point) then return zone, i end
    end
end
