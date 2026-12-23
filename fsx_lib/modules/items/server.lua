-- SPDX-License-Identifier: Apache-2.0
-- FSXItems: read a player's bag, take items and give items. Load it after
-- the SDK and '@fsx_lib/modules/calls/server.lua':
--
--   server_script '@fsx_lib/modules/items/server.lua'
--
-- Core access of the package that loads it: inventory.read to read,
-- inventory.take to take, and inventory.grant with a
-- `grant_items_per_hour` budget for each item to give. Every function runs
-- in a thread. `actor` is FSX.actor(source).

if type(FSXCalls) ~= 'table' then
    error("fsx_lib items: load '@fsx_lib/modules/calls/server.lua' before it in fxmanifest.lua", 0)
end

FSXItems = {}

local LIST_TRIES = 3

--- Every stack of the actor's bag and the bag's version: items, version;
--- or nil and an error code. A listing that changed between pages
--- (STALE_CURSOR) starts again.
function FSXItems.list(actor)
    for _ = 1, LIST_TRIES do
        local items, version, cursor, stale = {}, nil, nil, false
        repeat
            local page, err = FSX.inventory.list(actor, cursor)
            if not page then
                if err and err.code == 'STALE_CURSOR' then
                    stale = true
                    break
                end
                return nil, err and err.code or 'UNAVAILABLE'
            end
            version = page.version
            for _, it in ipairs(page.items or {}) do items[#items + 1] = it end
            cursor = page.nextCursor
        until not cursor
        if not stale then return items, version end
    end
    return nil, 'STATE_CHANGED'
end

--- Units of `itemId` in a listing.
function FSXItems.count(items, itemId)
    local n = 0
    for _, it in ipairs(items or {}) do
        if it.itemId == itemId then n = n + (it.quantity or 0) end
    end
    return n
end

--- Whether the actor holds every `{ [itemId] = quantity }`: true, or nil
--- and the first missing item ID (in key order) or an error code.
function FSXItems.holds(actor, needs)
    local items, err = FSXItems.list(actor)
    if not items then return nil, err end
    local ids = {}
    for itemId in pairs(needs or {}) do ids[#ids + 1] = itemId end
    table.sort(ids)
    for _, itemId in ipairs(ids) do
        if FSXItems.count(items, itemId) < needs[itemId] then return nil, itemId end
    end
    return true
end

--- Take `quantity` units of `itemId` from anywhere in the bag, in one
--- change: all of them, or none. `reason` is kept with the movement. true,
--- or nil and a code (OUT_OF_STOCK when the bag holds fewer).
function FSXItems.take(actor, itemId, quantity, reason)
    local ok, code = FSXCalls.call('inventory', 'takeItem', actor, {
        itemId = itemId, quantity = quantity, reason = reason,
    }, 'inventory.takeItem')
    if ok then return true end
    return nil, code
end

--- Take every `{ [itemId] = quantity }` after checking they are all there.
--- true, or nil, a code (the missing item ID when one is short) and what
--- was taken before it stopped, `{ [itemId] = quantity }`: give that back.
function FSXItems.takeAll(actor, needs, reason)
    local held, missing = FSXItems.holds(actor, needs)
    if not held then return nil, missing, {} end
    local ids, taken = {}, {}
    for itemId in pairs(needs) do ids[#ids + 1] = itemId end
    table.sort(ids)
    for _, itemId in ipairs(ids) do
        local ok, code = FSXItems.take(actor, itemId, needs[itemId], reason)
        if not ok then return nil, code, taken end
        taken[itemId] = needs[itemId]
    end
    return true
end

--- Grant `quantity` of `itemId` (the resource's budget applies): true and
--- the result, or nil and a code (BUDGET_EXCEEDED, NO_CAPACITY, ...).
function FSXItems.grant(actor, itemId, quantity, reason, metadata)
    return FSXCalls.call('inventory', 'grant', actor, {
        itemId = itemId, quantity = quantity, reason = reason, metadata = metadata,
    }, 'inventory.grant')
end

--- Give back what this resource took, `{ [itemId] = quantity }`, when the
--- other half of a trade was refused. Each item needs a
--- `grant_items_per_hour` budget. true, or false after logging what could
--- not be returned, for the operator. Not for OUTCOME_UNKNOWN: the other
--- half may have happened.
function FSXItems.giveBack(actor, items, reason)
    local all = true
    for itemId, quantity in pairs(items or {}) do
        local ok, code = FSXItems.grant(actor, itemId, quantity, reason)
        if not ok then
            all = false
            local profile = FSX.player(actor, 'profile')
            print(('[%s] %d %s could not be given back to character %s (%s)'):format(
                GetCurrentResourceName(), quantity, itemId, profile and profile.characterId or '?', tostring(code)))
        end
    end
    return all
end

--- Whether `quantity` of `itemId` fits now (advice; the core decides at
--- the write). true, false, or nil and a code.
function FSXItems.fits(actor, itemId, quantity)
    local fits, err = FSX.inventory.canCarry(actor, itemId, quantity)
    if fits == nil then return nil, err and err.code or 'UNAVAILABLE' end
    return fits == true
end
