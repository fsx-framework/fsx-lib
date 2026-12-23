-- SPDX-License-Identifier: Apache-2.0
-- FSXCalls: send a change to the core exactly once and learn how it ended.
-- Load it after the SDK:
--
--   server_script '@fsx_lib/modules/calls/server.lua'
--
-- Each change gets one operation ID, kept until the answer is final. A
-- receipt (committed, declined or cancelled) is final, and so is an error
-- that proves nothing ran. After any other error, such as OUTCOME_UNKNOWN,
-- the same ID is asked again after the waits of `FSXCalls.delaysMs`: the
-- core returns the stored receipt, or cancels the operation for good.
-- Never repeat a change yourself after OUTCOME_UNKNOWN.
--
-- Every function runs in a thread. Core access of the package that loads
-- it: operation.read and operation.resolve, beside the changes' own.

FSXCalls = { delaysMs = { 500, 1000, 2000, 4000 } }

local RES = GetCurrentResourceName()

-- Errors that prove this attempt did not execute.
local DEFINITE = {
    INVALID_ARGUMENT = true, NOT_YIELDABLE = true, UNSUPPORTED = true, FORBIDDEN = true,
    ID_CONFLICT = true, NOT_READY = true, STALE_SESSION = true, OVERLOADED = true,
    UNAVAILABLE = true, DEADLINE_EXCEEDED = true,
}
-- Settlement errors that waiting cannot fix.
local GIVE_UP = { FORBIDDEN = true, INVALID_ARGUMENT = true, UNSUPPORTED = true, ID_CONFLICT = true, STALE_SESSION = true }

FSXCalls.stopped = false
AddEventHandler('onResourceStop', function(name)
    if name == RES then FSXCalls.stopped = true end
end)

function FSXCalls.sleep(ms)
    local p = promise.new()
    SetTimeout(math.max(0, ms), function() p:resolve(true) end)
    Citizen.Await(p)
end

--- Send `send(operationId)` with a fresh ID minted for `actor` (nil: a
--- resource-level write) and settle it. Returns the receipt, or nil and
--- an error code.
function FSXCalls.run(actor, send, what)
    local id, err = FSX.operation.new(actor)
    if not id then return nil, err and err.code or 'UNAVAILABLE' end
    local receipt
    receipt, err = send(id)
    if receipt then return receipt end
    local code = err and err.code or 'UNKNOWN'
    if DEFINITE[code] then return nil, code end
    for _, delay in ipairs(FSXCalls.delaysMs) do
        FSXCalls.sleep(delay)
        if FSXCalls.stopped then return nil, 'UNAVAILABLE' end
        receipt, err = FSX.operation.resolve(actor, id)
        if receipt then return receipt end
        code = err and err.code or 'UNKNOWN'
        if GIVE_UP[code] then break end
    end
    print(('[%s] %s %s: outcome unknown (%s); check it with the operator tools'):format(RES, what or 'call', id, code))
    return nil, 'OUTCOME_UNKNOWN'
end

--- A durable call reduced to success: true and the receipt, or nil and
--- the declined reason or error code.
function FSXCalls.commit(actor, send, what)
    local receipt, code = FSXCalls.run(actor, send, what)
    if not receipt then return nil, code end
    if receipt.status == 'committed' then return true, receipt end
    return nil, receipt.reason or string.upper(tostring(receipt.status))
end

--- `FSX.<area>.<name>(actor, input, id)` as a committed change: true and
--- the receipt's result, or nil and a code.
function FSXCalls.call(area, name, actor, input, what)
    local ok, receipt = FSXCalls.commit(actor, function(id) return FSX[area][name](actor, input, id) end, what or (area .. '.' .. name))
    if not ok then return nil, receipt end
    return true, receipt.result
end

--- A resource-level durable call (`FSX.data.setShared(input, id)`).
function FSXCalls.world(area, name, input, what)
    local ok, receipt = FSXCalls.commit(nil, function(id) return FSX[area][name](input, id) end, what or (area .. '.' .. name))
    if not ok then return nil, receipt end
    return true, receipt.result
end
