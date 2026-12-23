-- SPDX-License-Identifier: Apache-2.0
-- FSXScaleform: the game's own animated screens ("scaleform movies"): the
-- big message, the row of key hints and every other one the game has. Load
-- it in your package:
--
--   client_script '@fsx_lib/modules/scaleform/client.lua'
--
--   FSXScaleform.banner({ title = 'Race won', text = 'First place', ms = 5000 })
--
--   local hints = FSXScaleform.keys({ { control = 38, label = 'Place' }, { control = 177, label = 'Stop' } })
--   ... hints:hide()
--
-- Call these in a thread: a movie takes a moment to load.

FSXScaleform = {}

local RES = GetCurrentResourceName()
local open = {}
local Movie = {}
Movie.__index = Movie

local function push(v)
    local t = math.type(v) or type(v)
    if t == 'integer' then
        ScaleformMovieMethodAddParamInt(v)
    elseif t == 'float' then
        ScaleformMovieMethodAddParamFloat(v)
    elseif t == 'boolean' then
        ScaleformMovieMethodAddParamBool(v)
    elseif t == 'string' and v:match('^[bt]_') then
        ScaleformMovieMethodAddParamPlayerNameString(v) -- a key's picture
    elseif t == 'string' then
        ScaleformMovieMethodAddParamTextureNameString(v)
    else
        error(('a movie takes numbers, texts and true or false, not a %s'):format(t), 3)
    end
end

local function begin(movie, method, ...)
    if not movie.handle then return false end
    BeginScaleformMovieMethod(movie.handle, method)
    for i = 1, select('#', ...) do push((select(i, ...))) end
    return true
end

--- Call one of the movie's functions.
function Movie:call(method, ...)
    if not begin(self, method, ...) then return false end
    EndScaleformMovieMethod()
    return true
end

local READ = {
    integer = function(id) return GetScaleformMovieMethodReturnValueInt(id) end,
    string = function(id) return GetScaleformMovieMethodReturnValueString(id) end,
    boolean = function(id)
        local v = GetScaleformMovieMethodReturnValueBool(id)
        return v == true or v == 1
    end,
}

--- Call a function and wait for its answer, of `kind` integer, string or
--- boolean. Nil when none comes within a second.
function Movie:ask(kind, method, ...)
    if not READ[kind] then error('kind must be integer, string or boolean', 2) end
    if not begin(self, method, ...) then return nil end
    local id = EndScaleformMovieMethodReturnValue()
    local giveUp = GetGameTimer() + 1000
    while true do
        local ready = IsScaleformMovieMethodReturnValueReady(id)
        if ready and ready ~= 0 then return READ[kind](id) end
        if GetGameTimer() > giveUp then return nil end
        Wait(0)
    end
end

--- Draw it for this frame. Without `o` it fills the screen. On the screen:
--- `{ x, y, width, height }`, from 0 to 1. In the world: `{ coords,
--- rotation = { x, y, z }, scale = { x, y, z } }`.
function Movie:draw(o)
    if not self.handle then return end
    if not o or (o.coords == nil and o.x == nil) then
        return DrawScaleformMovieFullscreen(self.handle, 255, 255, 255, 255, 0)
    end
    if o.coords then
        local c, r, s = o.coords, o.rotation or { x = 0, y = 0, z = 0 }, o.scale or { x = 1, y = 1, z = 1 }
        return DrawScaleformMovie_3dSolid(self.handle, c.x + 0.0, c.y + 0.0, c.z + 0.0, r.x + 0.0, r.y + 0.0, r.z + 0.0,
            2.0, 2.0, 1.0, s.x + 0.0, s.y + 0.0, s.z + 0.0, 2)
    end
    DrawScaleformMovie(self.handle, o.x + 0.0, o.y + 0.0, (o.width or 1) + 0.0, (o.height or 1) + 0.0, 255, 255, 255, 255, 0)
end

--- Draw it each frame until hide(), or for `ms`. `o` as in draw().
function Movie:show(ms, o)
    self.token = self.token + 1
    local mine, till = self.token, ms and GetGameTimer() + ms
    CreateThread(function()
        while self.handle and self.token == mine and (not till or GetGameTimer() < till) do
            self:draw(o)
            Wait(0)
        end
        if till and self.token == mine then self:remove() end
    end)
    return self
end

function Movie:hide()
    self.token = self.token + 1
end

--- Give the movie back to the game. It cannot be used after that.
function Movie:remove()
    if not self.handle then return false end
    self:hide()
    SetScaleformMovieAsNoLongerNeeded(self.handle)
    self.handle, open[self] = nil, nil
    return true
end

--- Load a movie by its name, waiting up to `ms` (5000). The movie, or nil
--- and 'timeout'.
function FSXScaleform.new(name, ms)
    local handle = RequestScaleformMovie(name)
    local giveUp = GetGameTimer() + (ms or 5000)
    while true do
        local ready = HasScaleformMovieLoaded(handle)
        if ready and ready ~= 0 then break end
        if GetGameTimer() > giveUp then
            SetScaleformMovieAsNoLongerNeeded(handle)
            return nil, 'timeout'
        end
        Wait(0)
    end
    local movie = setmetatable({ name = name, handle = handle, token = 0 }, Movie)
    open[movie] = true
    return movie
end

--- The game's big message across the screen: `{ title, text?, ms? (5000),
--- colour? (a HUD colour number) }`. The movie, or nil and a reason.
function FSXScaleform.banner(o)
    local movie, why = FSXScaleform.new('MP_BIG_MESSAGE_FREEMODE')
    if not movie then return nil, why end
    movie:call('SHOW_SHARD_WASTED_MP_MESSAGE', tostring(o.title or ''), tostring(o.text or ''), math.tointeger(o.colour) or 5)
    return movie:show(o.ms or 5000)
end

--- A row of key hints at the bottom right, until hide() or remove(). Each
--- hint is `{ label, control = number }` for a game control, or `{ label,
--- command = '+name' }` for a key mapping. The first is the rightmost.
function FSXScaleform.keys(hints)
    local movie, why = FSXScaleform.new('INSTRUCTIONAL_BUTTONS')
    if not movie then return nil, why end
    movie:call('CLEAR_ALL')
    movie:call('SET_CLEAR_SPACE', 200)
    for i, hint in ipairs(hints) do
        local id = hint.command and GetHashKey(hint.command) | 0x80000000 or hint.control
        movie:call('SET_DATA_SLOT', i - 1, tostring(GetControlInstructionalButton(2, id, true)), tostring(hint.label))
    end
    movie:call('DRAW_INSTRUCTIONAL_BUTTONS')
    movie:call('SET_BACKGROUND_COLOUR', 0, 0, 0, 80)
    return movie:show()
end

AddEventHandler('onResourceStop', function(name)
    if name ~= RES then return end
    local list = {}
    for movie in pairs(open) do list[#list + 1] = movie end
    for _, movie in ipairs(list) do movie:remove() end
end)
