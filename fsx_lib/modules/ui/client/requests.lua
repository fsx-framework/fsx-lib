-- SPDX-License-Identifier: Apache-2.0
-- UI that a server script asks for through the server module
-- (modules/ui/server.lua): a progress action, an input dialog or an alert. Each
-- request carries an ID and the event to answer on; the answer is
-- `(id, status, value)` with status ok, cancelled, busy, dead or
-- invalid. The server accepts an answer only from the player it asked,
-- only once and only before its timeout, and checks the value again.
-- `fsx_lib:requestEnd` (a timeout on the server) closes what is open.

local EVENT = FSXUI.RES .. ':'
local KINDS = { progress = true, input = true, alert = true }
local active = {} -- request ID -> { kind, handle }

local function valid(r)
    return type(r) == 'table' and KINDS[r.kind] and type(r.data) == 'table'
        and type(r.id) == 'string' and #r.id <= 48 and r.id:match('^[%w%-]+$') ~= nil
        and type(r.reply) == 'string' and #r.reply <= 96 and r.reply:match('^fsx_lib:reply:[%w_%-%.]+$') ~= nil
end

local REFUSED = { BUSY = 'busy', DEAD = 'dead' }

RegisterNetEvent(EVENT .. 'request', function(r)
    if not valid(r) or active[r.id] then
        return
    end
    local function reply(status, value)
        active[r.id] = nil
        TriggerServerEvent(r.reply, r.id, status, value)
    end
    local d = r.data
    local handle, why
    if r.kind == 'progress' then
        handle, why = FSXUI.progress.start(d, nil)
    elseif r.kind == 'input' then
        handle, why = FSXUI.inputDialog(d.title, d.fields, d.options)
    else
        handle, why = FSXUI.alertDialog(d)
    end
    if not handle then
        return reply(REFUSED[why] or 'invalid')
    end
    active[r.id] = { kind = r.kind, handle = handle }
    handle.promise:next(function(value)
        if value == nil then
            reply('cancelled')
        else
            reply('ok', value)
        end
    end)
end)

RegisterNetEvent(EVENT .. 'requestEnd', function(id)
    local a = type(id) == 'string' and active[id]
    if not a then
        return
    end
    if a.kind == 'progress' then
        FSXUI.progress.finish(a.handle, false)
    else
        FSXUI.closeDialog(a.handle)
    end
end)
