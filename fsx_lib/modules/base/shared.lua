-- SPDX-License-Identifier: Apache-2.0
-- FSXKit: small helpers for both sides, and the library's own texts. Load
-- it first, right after the SDK of each side:
--
--   server_script '@fsx_lib/modules/base/shared.lua'
--   client_script '@fsx_lib/modules/base/shared.lua'

FSXKit = {}

--- Stop with a clear message when a module this one builds on is not
--- loaded: `FSXKit.needs('items', 'FSXCalls', 'calls/server.lua')`.
function FSXKit.needs(module, global, file)
    if type(_ENV[global]) ~= 'table' then
        error(("fsx_lib %s: load '@fsx_lib/modules/%s' before it in fxmanifest.lua"):format(module, file), 0)
    end
end

-- ------------------------------------------------------------ values

--- An integer from a number or a decimal string, else nil.
function FSXKit.int(v)
    if type(v) == 'string' then v = tonumber(v) end
    if type(v) ~= 'number' or v ~= v or v == math.huge or v == -math.huge then return nil end
    if math.type(v) == 'integer' then return v end
    if v == math.floor(v) then return math.tointeger(v) end
    return nil
end

--- A finite number, else nil.
function FSXKit.num(v)
    if type(v) ~= 'number' or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end

--- `{ x, y, z }` (numbers) from a table or vector, else nil.
function FSXKit.point(p)
    local t = type(p)
    if t ~= 'table' and t ~= 'vector3' and t ~= 'vector4' then return nil end
    local x, y, z = FSXKit.num(p.x or p[1]), FSXKit.num(p.y or p[2]), FSXKit.num(p.z or p[3])
    if not x or not y or not z then return nil end
    -- a vector3 has no fourth number: asking for it is an error
    return { x = x, y = y, z = z, h = FSXKit.num(p.h or p.w or p.heading or t ~= 'vector3' and p[4]) }
end

function FSXKit.distance(a, b)
    return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
end

--- Distance on the ground plane, for checkpoints a player passes at
--- another height (a ramp, a bridge).
function FSXKit.flat(a, b)
    return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
end

function FSXKit.clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

--- GTA's one-at-a-time hash of a name, as GetHashKey returns it (signed).
function FSXKit.joaat(text)
    if type(text) ~= 'string' then return FSXKit.int(text) or 0 end
    local h = 0
    text = text:lower()
    for i = 1, #text do
        h = (h + text:byte(i)) & 0xFFFFFFFF
        h = (h + (h << 10)) & 0xFFFFFFFF
        h = h ~ (h >> 6)
    end
    h = (h + (h << 3)) & 0xFFFFFFFF
    h = h ~ (h >> 11)
    h = (h + (h << 15)) & 0xFFFFFFFF
    if h >= 0x80000000 then h = h - 0x100000000 end
    return h
end

--- A key of the rules the core gives reasons and item IDs: 1-48 of
--- a-z 0-9 . _ - .
function FSXKit.key(v, max)
    return type(v) == 'string' and #v >= 1 and #v <= (max or 48) and v:match('^[a-z0-9._%-]+$') ~= nil
end

--- A copy of a plain table (no functions, no cycles).
function FSXKit.copy(v)
    if type(v) ~= 'table' then return v end
    local out = {}
    for k, x in pairs(v) do out[k] = FSXKit.copy(x) end
    return out
end

--- Money as text from minor units: 1234500 -> "$12,345". Cents show only
--- when there are any: 1234550 -> "$12,345.50".
function FSXKit.money(minor, digits, symbol)
    minor = FSXKit.int(minor) or 0
    digits = digits or 2
    local sign = minor < 0 and '-' or ''
    minor = math.abs(minor)
    local unit = math.tointeger(10 ^ digits)
    local text = tostring(minor // unit):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')
    if minor % unit ~= 0 then text = ('%s.%0' .. digits .. 'd'):format(text, minor % unit) end
    return sign .. (symbol or '$') .. text
end

--- A weighted pick from `{ { weight = n, ... }, ... }` with a roll in
--- [0, 1): the entry, or nil for an empty list.
function FSXKit.pick(list, roll)
    local total = 0
    for _, e in ipairs(list or {}) do total = total + math.max(0, e.weight or 1) end
    if total <= 0 then return nil end
    local at = roll * total
    for _, e in ipairs(list) do
        at = at - math.max(0, e.weight or 1)
        if at < 0 then return e end
    end
    return list[#list]
end

-- ------------------------------------------------------------ windows and cooldowns

--- A rolling counter of amounts over `spanMs`, for hourly limits.
---   sum(key)            what was added within the span
---   add(key, n)         adds n; returns a handle
---   cancel(handle)      takes that amount back
---   fits(key, n, cap)   whether n more stays within cap (nil: always)
function FSXKit.window(spanMs, clock)
    clock = clock or GetGameTimer
    local w = { span = spanMs, entries = {} }
    local function recent(key)
        local list, now, keep = w.entries[key] or {}, clock(), {}
        for _, e in ipairs(list) do
            if now - e.at < w.span and e.n ~= 0 then keep[#keep + 1] = e end
        end
        w.entries[key] = keep[1] and keep or nil
        return keep
    end
    function w.sum(key)
        local n = 0
        for _, e in ipairs(recent(key)) do n = n + e.n end
        return n
    end
    function w.add(key, n)
        local list, entry = recent(key), { at = clock(), n = n }
        list[#list + 1] = entry
        w.entries[key] = list
        return entry
    end
    function w.cancel(entry)
        entry.n = 0
    end
    function w.fits(key, n, cap)
        return cap == nil or w.sum(key) + n <= cap
    end
    return w
end

--- Cooldowns by key: `left(key)` in ms (0 when free), `start(key, ms)`,
--- `clear(key)`.
function FSXKit.cooldowns(clock)
    clock = clock or GetGameTimer
    local c = { until_ = {} }
    function c.left(key)
        local t = c.until_[key]
        if not t then return 0 end
        local left = t - clock()
        if left <= 0 then
            c.until_[key] = nil
            return 0
        end
        return left
    end
    function c.start(key, ms)
        if (ms or 0) > 0 then c.until_[key] = clock() + ms end
    end
    function c.clear(key)
        c.until_[key] = nil
    end
    return c
end

--- Minutes and seconds from ms, "4:05".
function FSXKit.clock(ms)
    local s = math.max(0, math.ceil((ms or 0) / 1000))
    return ('%d:%02d'):format(s // 60, s % 60)
end

-- ------------------------------------------------------------ texts

local texts = {} -- language -> the library's strings, or false

local function libraryText(lang, key)
    if texts[lang] == nil then
        local raw = LoadResourceFile('fsx_lib', ('locales/%s.json'):format(lang))
        local ok, value = pcall(json.decode, raw or '')
        texts[lang] = ok and type(value) == 'table' and value or false
    end
    local at = texts[lang]
    for step in key:gmatch('[^.]+') do
        if type(at) ~= 'table' then return nil end
        at = at[step]
    end
    return type(at) == 'string' and at or nil
end

--- The text of `key` from the package's own locales (FSX.locale), else
--- from the library's, else `key` itself. A package changes any library
--- text by giving the same key in its own locales.
function FSXKit.text(key, vars)
    local own = FSX.locale(key, vars)
    if own ~= key then return own end
    local lang = tostring(GetConvar('fsx_locale', 'en')):match('^[%a_%-]+$') or 'en'
    local text = libraryText(lang, key) or libraryText('en', key)
    if not text then return key end
    return (text:gsub('{([%w_]+)}', function(name)
        local v = type(vars) == 'table' and vars[name]
        return v ~= nil and v ~= false and tostring(v) or nil
    end))
end

-- What a marker looks like when neither fsx_lib nor the owner says so.
local SHAPES = {
    point = { type = 2, width = 0.3, height = 0.25 },
    foot = { type = 1, width = 1.2, height = 0.5 },
    vehicle = { type = 1, width = 4.0, height = 0.8 },
}
local LIMITS = { type = { 0, 43 }, width = { 0.1, 20 }, height = { 0.05, 10 } }
local FLAT = { [23] = true, [25] = true, [27] = true } -- rings that lie on the ground
local theme, colour, shapes -- kept until the owner changes something

local function look()
    if not theme then
        local ok, got = pcall(function() return exports.fsx_lib:getTheme() end)
        theme = ok and type(got) == 'table' and got or {}
    end
    return theme
end

--- This package's own value: `setr fsx:<package>:marker.<key>`.
local function own(key)
    local value = GetConvar(('fsx:%s:marker.%s'):format(GetCurrentResourceName(), key), '')
    return value ~= '' and value or nil
end

local function within(field, value)
    local n, limit = tonumber(value), LIMITS[field]
    if not n or n ~= n or n < limit[1] or n > limit[2] then return nil end
    if field == 'type' then return math.tointeger(n) end
    return n + 0.0
end

--- Client: the owner's colour for markers in the world as `{ r, g, b,
--- alpha }`: this package's own (`setr fsx:<package>:marker.accent`), else
--- fsx_lib's.
function FSXKit.markerColour(alpha)
    if not colour then
        local r, g, b = tostring(own('accent') or look().marker or ''):match('^#(%x%x)(%x%x)(%x%x)$')
        if not r then r, g, b = 'cb', '02', '19' end
        colour = { tonumber(r, 16), tonumber(g, 16), tonumber(b, 16) }
    end
    return { colour[1], colour[2], colour[3], alpha or 170 }
end

--- Client: the shape of the marker of a `kind` ('point', 'foot' or
--- 'vehicle') as `{ type, width, height }`. The first that is set wins:
--- `mine` (from the script), `setr fsx:<package>:marker.<kind>.<field>`,
--- the same for fsx_lib, the default.
function FSXKit.marker(kind, mine)
    shapes = shapes or {}
    if not shapes[kind] then
        local owner, shape = type(look().markers) == 'table' and look().markers[kind] or {}, {}
        for field, default in pairs(SHAPES[kind]) do
            shape[field] = within(field, own(kind .. '.' .. field)) or within(field, owner[field]) or default
        end
        shapes[kind] = shape
    end
    if type(mine) ~= 'table' then return shapes[kind] end
    local out = {}
    for field, value in pairs(shapes[kind]) do out[field] = within(field, mine[field]) or value end
    return out
end

--- Client: the height to draw marker `m` at above the ground at `z`: the
--- cylinder (1) stands on it, rings lie on it, any other floats over it.
function FSXKit.markerZ(m, z)
    if m.type == 1 then return z end
    return z + (FLAT[m.type] and 0.05 or m.height / 2 + 0.1)
end

if not IsDuplicityVersion() then
    local function forget() theme, colour, shapes = nil, nil, nil end
    AddEventHandler('fsx_lib:theme', forget)
    if type(AddConvarChangeListener) == 'function' then
        AddConvarChangeListener(('fsx:%s:marker.*'):format(GetCurrentResourceName()), forget)
    end
end
