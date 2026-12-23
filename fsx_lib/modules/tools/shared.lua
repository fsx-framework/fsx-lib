-- SPDX-License-Identifier: Apache-2.0
-- FSXTools: small helpers for any script, on both sides. Load it in your
-- package:
--
--   shared_script '@fsx_lib/modules/tools/shared.lua'
--
-- Tables are never changed in place: a helper returns a new one.

FSXTools = {}

local RES = GetCurrentResourceName()

-- ------------------------------------------------------------ waiting

--- Call `fn` every `everyMs` (a frame by default) until it returns
--- something other than nil or false, and return that. After `ms` (1000)
--- it returns nil and 'timeout'. Call it in a thread.
function FSXTools.waitFor(fn, ms, everyMs)
    local giveUp = GetGameTimer() + (ms or 1000)
    while true do
        local value = fn()
        if value then return value end
        if GetGameTimer() >= giveUp then return nil, 'timeout' end
        Wait(everyMs or 0)
    end
end

local Timer = {}
Timer.__index = Timer

local function arm(t)
    t.token = t.token + 1
    local mine = t.token
    t.from = GetGameTimer()
    SetTimeout(t.rest, function()
        if t.token ~= mine or t.state ~= 'running' then return end
        t.state, t.rest = 'done', 0
        if t.onEnd then t.onEnd(true) end
    end)
end

--- Milliseconds left.
function Timer:left()
    if self.state ~= 'running' then return self.rest end
    return math.max(0, self.rest - (GetGameTimer() - self.from))
end

function Timer:pause()
    if self.state ~= 'running' then return false end
    self.rest, self.state, self.token = self:left(), 'paused', self.token + 1
    return true
end

function Timer:resume()
    if self.state ~= 'paused' then return false end
    self.state = 'running'
    arm(self)
    return true
end

--- End it early. `onEnd(false)` runs, unless `quiet` is true.
function Timer:stop(quiet)
    if self.state ~= 'running' and self.state ~= 'paused' then return false end
    self.rest, self.state, self.token = self:left(), 'stopped', self.token + 1
    if self.onEnd and not quiet then self.onEnd(false) end
    return true
end

--- Start again from the full time, or from `ms`.
function Timer:restart(ms)
    self.full = ms or self.full
    self.rest, self.state = self.full, 'running'
    arm(self)
end

--- A timer of `ms`. `onEnd(finished)` runs once, with false when it was
--- stopped. It has `:pause()`, `:resume()`, `:stop()`, `:restart(ms?)`,
--- `:left()` and `state` (running, paused, stopped or done).
function FSXTools.timer(ms, onEnd)
    if math.type(ms) ~= 'integer' or ms < 0 then error('FSXTools.timer: ms must be a whole number', 2) end
    local t = setmetatable({ full = ms, rest = ms, onEnd = onEnd, state = 'running', token = 0 }, Timer)
    arm(t)
    return t
end

-- ------------------------------------------------------------ tables

local function copy(v, seen)
    if type(v) ~= 'table' then return v end
    if seen[v] then return seen[v] end
    local out = {}
    seen[v] = out
    for k, item in pairs(v) do out[k] = copy(item, seen) end
    return setmetatable(out, getmetatable(v))
end

--- A deep copy.
function FSXTools.copy(t) return copy(t, {}) end

--- A deep copy of `a` with the values of `b` over it. Tables inside are
--- merged too; lists are replaced.
function FSXTools.merge(a, b)
    local out = FSXTools.copy(a)
    for k, v in pairs(b) do
        if type(v) == 'table' and type(out[k]) == 'table' and #v == 0 and #out[k] == 0 then
            out[k] = FSXTools.merge(out[k], v)
        else
            out[k] = FSXTools.copy(v)
        end
    end
    return out
end

--- Whether two values are the same, tables by their contents.
function FSXTools.same(a, b)
    if a == b then return true end
    if type(a) ~= 'table' or type(b) ~= 'table' then return false end
    for k, v in pairs(a) do
        if not FSXTools.same(v, b[k]) then return false end
    end
    for k in pairs(b) do
        if a[k] == nil then return false end
    end
    return true
end

--- Whether a table holds `value`, and its key.
function FSXTools.has(t, value)
    for k, v in pairs(t) do
        if FSXTools.same(v, value) then return true, k end
    end
    return false
end

--- How many entries a table has, with any kind of key.
function FSXTools.count(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

--- The keys, sorted by their text.
function FSXTools.keys(t)
    local out = {}
    for k in pairs(t) do out[#out + 1] = k end
    table.sort(out, function(a, b) return tostring(a) < tostring(b) end)
    return out
end

--- A list of `fn(value, index)` for each entry; entries it answers nil for
--- are left out, so it also filters.
function FSXTools.map(list, fn)
    local out = {}
    for i, v in ipairs(list) do
        local mapped = fn(v, i)
        if mapped ~= nil then out[#out + 1] = mapped end
    end
    return out
end

--- The same list in a random order.
function FSXTools.shuffle(list)
    local out = { table.unpack(list) }
    for i = #out, 2, -1 do
        local j = math.random(i)
        out[i], out[j] = out[j], out[i]
    end
    return out
end

--- A table nobody can change, tables inside it too. Reading a name that is
--- not there raises an error, so a typing mistake shows at once.
function FSXTools.freeze(t)
    local inner = {}
    for k, v in pairs(t) do inner[k] = type(v) == 'table' and FSXTools.freeze(v) or v end
    return setmetatable({}, {
        __index = function(_, k)
            if inner[k] == nil and type(k) == 'string' then error(('there is no %s here'):format(tostring(k)), 2) end
            return inner[k]
        end,
        __newindex = function(_, k) error(('%s cannot be changed'):format(tostring(k)), 2) end,
        __pairs = function() return next, inner, nil end,
        __len = function() return #inner end,
    })
end

-- ------------------------------------------------------------ numbers

--- `n` with `digits` decimals (0): a whole number when digits is 0.
function FSXTools.round(n, digits)
    local scale = 10 ^ (digits or 0)
    local r = math.floor(n * scale + 0.5) / scale
    return (digits or 0) == 0 and math.tointeger(r) or r
end

function FSXTools.clamp(n, lo, hi) return math.max(lo, math.min(hi, n)) end

--- The value `t` (0 to 1) of the way from `a` to `b`.
function FSXTools.lerp(a, b, t) return a + (b - a) * t end

--- `n` of the range `a1..a2` moved to the range `b1..b2`.
function FSXTools.remap(n, a1, a2, b1, b2) return b1 + (n - a1) * (b2 - b1) / (a2 - a1) end

--- 1234567 as "1,234,567", or with another separator.
function FSXTools.group(n, separator)
    local sign, whole, rest = tostring(n):match('^(%-?)(%d+)(.*)$')
    if not whole then return tostring(n) end
    local spaced = whole:reverse():gsub('(%d%d%d)', '%1 '):reverse():gsub('^ ', '')
    local by = (separator or ','):gsub('%%', '%%%%')
    return sign .. spaced:gsub(' ', by) .. rest
end

-- ------------------------------------------------------------ text

function FSXTools.trim(s) return (s:match('^%s*(.-)%s*$')) end

--- The parts of `s` between `separator` (a plain text, "," by default),
--- each trimmed.
function FSXTools.split(s, separator)
    separator = separator or ','
    local out, from = {}, 1
    while true do
        local a, b = s:find(separator, from, true)
        out[#out + 1] = FSXTools.trim(s:sub(from, a and a - 1 or nil))
        if not a then return out end
        from = b + 1
    end
end

--- "police officer" as "Police Officer".
function FSXTools.title(s)
    return (s:gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b:lower() end))
end

--- Whether `s` starts with `part`, as plain text.
function FSXTools.startsWith(s, part) return s:sub(1, #part) == part end

local LETTERS, DIGITS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', '0123456789'

--- A random text from a pattern: A is a letter, 1 a digit, . either one,
--- and ^ keeps the next character as it is. "AA 111" may give "KD 408".
--- Not for passwords or tokens: its randomness is the game's.
function FSXTools.random(pattern)
    local out, keep = {}, false
    for ch in pattern:gmatch('.') do
        local from = ch == 'A' and LETTERS or ch == '1' and DIGITS or ch == '.' and LETTERS .. DIGITS
        if keep or not from then
            if ch ~= '^' or keep then out[#out + 1] = ch end
            keep = not keep and ch == '^'
        else
            local i = math.random(#from)
            out[#out + 1] = from:sub(i, i)
        end
    end
    return table.concat(out)
end

--- A random ID such as "3f0c1a52-8d6e-4b7a-9c21-5e08d4f7a6b3". Not a secret.
function FSXTools.uuid()
    return (('xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'):gsub('[xy]', function(c)
        return ('%x'):format(c == 'x' and math.random(0, 15) or math.random(8, 11))
    end))
end

--- "#cb0219" as 203, 2, 25, or nil.
function FSXTools.rgb(hex)
    local r, g, b = tostring(hex):match('^#(%x%x)(%x%x)(%x%x)$')
    if r then return tonumber(r, 16), tonumber(g, 16), tonumber(b, 16) end
end

--- 203, 2, 25 as "#cb0219".
function FSXTools.hex(r, g, b)
    local function part(n) return math.floor(FSXTools.clamp(n, 0, 255) + 0.5) end
    return ('#%02x%02x%02x'):format(part(r), part(g), part(b))
end

-- ------------------------------------------------------------ places

--- Coordinates from what people write in a config or paste from a tool:
--- "1.0, 2.0, 3.0", "vec3(1, 2, 3)", { 1, 2, 3 } or { x =, y =, z = }.
--- `{ x, y, z, w? }` with decimals, or nil.
function FSXTools.coords(v)
    local n = {}
    if type(v) == 'string' then
        local inner = v:match('%((.*)%)') or v
        for word in inner:gmatch('[^,%s]+') do n[#n + 1] = tonumber(word) or 'no' end
    elseif v ~= nil then
        local ok, x, y, z, w = pcall(function() return v.x, v.y, v.z, v.w end)
        if ok and x then
            n = { x, y, z, w }
        elseif type(v) == 'table' then
            n = { v[1], v[2], v[3], v[4] }
        end
    end
    for i = 1, 4 do
        if n[i] ~= nil and type(n[i]) ~= 'number' then return nil end
    end
    if not n[3] then return nil end
    return { x = n[1] + 0.0, y = n[2] + 0.0, z = n[3] + 0.0, w = n[4] and n[4] + 0.0 or nil }
end

--- The point `right`, `forward` and `up` metres from `at` for someone who
--- faces `heading` there.
function FSXTools.offset(at, heading, right, forward, up)
    local a = math.rad(heading)
    local c, s = math.cos(a), math.sin(a)
    return {
        x = at.x + right * c - forward * s,
        y = at.y + right * s + forward * c,
        z = at.z + (up or 0),
    }
end

-- ------------------------------------------------------------ console

local LEVELS = { error = 1, warn = 2, info = 3, debug = 4 }
local COLOURS = { error = '^1', warn = '^3', info = '^5', debug = '^6' }

--- Print a line of a level: error, warn, info or debug. The owner chooses
--- how much a package says (info by default):
---   setr fsx:<package>:log "debug"
--- Tables are written as JSON.
function FSXTools.log(level, ...)
    local mine = LEVELS[level]
    if not mine then error(('FSXTools.log: no level %s'):format(tostring(level)), 2) end
    if mine > (LEVELS[GetConvar(('fsx:%s:log'):format(RES), 'info')] or LEVELS.info) then return false end
    local parts = table.pack(...)
    for i = 1, parts.n do
        local v = parts[i]
        parts[i] = type(v) == 'table' and json.encode(v) or tostring(v)
    end
    print(('%s[%s] %s^7'):format(COLOURS[level], level, table.concat(parts, ' ')))
    return true
end
