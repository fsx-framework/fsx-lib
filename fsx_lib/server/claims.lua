-- SPDX-License-Identifier: Apache-2.0
-- Claims: things a player has only one of across every package, such as a
-- running route or a work vehicle. The module code runs inside each
-- package, so fsx_lib keeps the one list they share. A claim ends when its
-- package releases it or stops, or when the player leaves.

local RES = GetCurrentResourceName()
local held = {} -- player source -> { [what] = resource }

local function valid(src, what)
    return math.type(src) == 'integer' and src > 0 and type(what) == 'string' and what:match('^[a-z0-9_]+$') ~= nil and #what <= 32
end

--- Claim `what` for player `src`: true, or false and the package holding it.
exports('claim', function(src, what)
    if not valid(src, what) then return false end
    local owner = GetInvokingResource() or RES
    local mine = held[src] or {}
    if mine[what] and mine[what] ~= owner then return false, mine[what] end
    mine[what] = owner
    held[src] = mine
    return true
end)

--- Give a claim of the calling package back.
exports('release', function(src, what)
    local mine = held[src]
    if not mine or mine[what] ~= (GetInvokingResource() or RES) then return false end
    mine[what] = nil
    if next(mine) == nil then held[src] = nil end
    return true
end)

AddEventHandler('playerDropped', function()
    held[math.tointeger(tonumber(source)) or 0] = nil
end)

AddEventHandler('onResourceStop', function(name)
    for src, mine in pairs(held) do
        for what, owner in pairs(mine) do
            if owner == name then mine[what] = nil end
        end
        if next(mine) == nil then held[src] = nil end
    end
end)
