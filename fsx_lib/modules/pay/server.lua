-- SPDX-License-Identifier: Apache-2.0
-- FSXPay: pay players for work, within limits an exploit cannot pass: per
-- hour for everyone together, per hour for each character, and per payment.
-- The package's own core budget (pay_per_call, pay_per_hour) applies on top.
-- Load it after the SDK, base and calls:
--
--   server_script '@fsx_lib/modules/pay/server.lua'
--
--   FSXPay.define('fishing', { budgetPerHour = 500000, playerPerHour = 60000 })
--   local paid, code = FSXPay.pay(source, 'fishing', 1200)
--
-- Amounts are in minor units (cents). With '@fsx_lib/modules/levels' loaded
-- too, each level above the first adds `levelBonus` to the pay. The hourly
-- counts start again when the package restarts; the core's budget does not
-- depend on them. Core access of the package that loads it: profile.read,
-- money.pay, operation.read, operation.resolve.

FSXKit.needs('pay', 'FSXBase', 'base/server.lua')
FSXKit.needs('pay', 'FSXCalls', 'calls/server.lua')

FSXPay = {
    kind = 'bank', -- the account kind that receives the pay
    defaults = { budgetPerHour = 2000000, playerPerHour = 250000, levelBonus = 0.0 },
}

local HOUR = 3600000
local int, num = FSXKit.int, FSXKit.num
local defs = {}
local everyone, each = FSXKit.window(HOUR), FSXKit.window(HOUR)

--- Set the limits of work `id` (1 to 32 of a-z 0-9 _ -): `{
--- budgetPerHour?, playerPerHour?, maxPay?, levelBonus? }`, levelBonus
--- being a fraction from 0 to 1. true, or nil and why.
function FSXPay.define(id, def)
    if type(id) ~= 'string' or #id > 32 or not id:match('^[a-z0-9_%-]+$') then return nil, 'id must be 1-32 of a-z 0-9 _ -' end
    if type(def) ~= 'table' then return nil, 'def must be a table' end
    local clean = { levelBonus = num(def.levelBonus == nil and FSXPay.defaults.levelBonus or def.levelBonus) }
    if not clean.levelBonus or clean.levelBonus < 0 or clean.levelBonus > 1 then return nil, 'levelBonus must be 0 to 1' end
    for _, key in ipairs({ 'budgetPerHour', 'playerPerHour', 'maxPay' }) do
        local value = def[key]
        if value == nil then value = FSXPay.defaults[key] end
        if value ~= nil then
            clean[key] = int(value)
            if not clean[key] or clean[key] < 0 then return nil, key .. ' must be a non-negative integer' end
        end
    end
    defs[id] = clean
    return true
end

--- What work `id` can still pay this hour: everyone together, and player
--- `src` when given.
function FSXPay.left(id, src)
    local def = defs[id]
    if not def then return 0, 0 end
    local characterId = src and FSXBase.character(src)
    return math.max(0, def.budgetPerHour - everyone.sum(id)),
        characterId and math.max(0, def.playerPerHour - each.sum(characterId .. '|' .. id)) or 0
end

--- Pay player `src` up to `amount` for work `id`: raised by their level,
--- then cut to what the limits leave. Runs in a thread. Returns the amount
--- paid, or nil and a code (BUDGET_EXCEEDED when nothing is left).
function FSXPay.pay(src, id, amount)
    local def = defs[id]
    amount = int(amount)
    if not def or not amount or amount <= 0 then return nil, 'INVALID_ARGUMENT' end
    if def.levelBonus > 0 and type(FSXLevels) == 'table' then
        local xp, level = FSXLevels.get(src, id)
        if xp then amount = math.floor(amount * (1 + (level - 1) * def.levelBonus)) end
    end
    local characterId, actor = FSXBase.character(src)
    if not characterId then return nil, 'NOT_READY' end
    local key = characterId .. '|' .. id
    amount = math.min(amount, def.maxPay or amount, def.budgetPerHour - everyone.sum(id), def.playerPerHour - each.sum(key))
    if amount <= 0 then return nil, 'BUDGET_EXCEEDED' end
    -- Count it first, so two payments at once cannot both pass the limits.
    local a, b = everyone.add(id, amount), each.add(key, amount)
    local ok, code = FSXCalls.call('money', 'pay', actor, {
        kind = FSXPay.kind, amount = tostring(amount), reason = 'work.' .. id,
    }, 'money.pay ' .. id)
    if ok then return amount end
    if code ~= 'OUTCOME_UNKNOWN' then -- it may have been paid: that stays counted
        everyone.cancel(a)
        each.cancel(b)
    end
    return nil, code
end
