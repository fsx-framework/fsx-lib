-- SPDX-License-Identifier: Apache-2.0
-- fsx_lib client core: the page bridge, shared NUI focus, the player's
-- death, the resources that own an open screen, and safe callbacks. The
-- other client files (progress, dialogs, menus, radial, skill check,
-- text UI, settings, server requests) build on it.
--
-- Focus is shared: each screen holds it under its own name, and the
-- page keeps keyboard focus while any screen holds it and the mouse
-- while any holder wants the mouse. Releasing one screen never takes
-- focus from another.

FSXUI = {
    RES = GetCurrentResourceName(),
}

local holders = {}

--- Send a message to this resource's page: `{ fsx = 1, type, ... }`.
function FSXUI.send(message)
    message.fsx = 1
    SendNUIMessage(message)
end

--- Hold (`keyboard` true) or release (false) NUI focus for `owner`.
--- `mouse` also shows the cursor. With `walk` the game hears the keys too,
--- so the player can keep moving, unless another screen needs them alone.
function FSXUI.focus(owner, keyboard, mouse, walk)
    holders[owner] = keyboard and { mouse = mouse == true, walk = walk == true } or nil
    local anyKeyboard, anyMouse, allWalk = false, false, true
    for _, h in pairs(holders) do
        anyKeyboard = true
        anyMouse = anyMouse or h.mouse
        allWalk = allWalk and h.walk
    end
    SetNuiFocus(anyKeyboard, anyMouse)
    SetNuiFocusKeepInput(anyKeyboard and allWalk)
end

--- Whether `owner` holds focus.
function FSXUI.holds(owner)
    return holders[owner] ~= nil
end

--- Call `fn(...)` if it is callable, logging (never raising) a failure.
--- Returns what it returned on success.
function FSXUI.call(fn, what, ...)
    if not FSXText.callable(fn) then
        return
    end
    local out = table.pack(pcall(fn, ...))
    if not out[1] then
        print(('[fsx_lib] %s failed: %s'):format(what, tostring(out[2])))
        return
    end
    return table.unpack(out, 2, out.n)
end

--- Wait for promise `p` in the calling thread. Exports that block must be
--- called from a thread (an event handler, a command or CreateThread).
function FSXUI.await(p)
    if not coroutine.isyieldable() then
        error('fsx_lib: call this export from a thread (CreateThread, an event or a command)', 3)
    end
    return Citizen.Await(p)
end

--- Whether the player is dead.
function FSXUI.dead()
    return IsEntityDead(PlayerPedId())
end

-- ------------------------------------------------------------ menu parts

FSXUI.color = FSXText.colour

--- A picture for a menu: a file of a resource (`nui://package/web/car.png`)
--- or an https address, or nil.
function FSXUI.image(v)
    if type(v) ~= 'string' or #v > 400 or v:find('[%s%c"\'<>\\]') then
        return nil
    end
    return (v:match('^nui://[%w_%-]+/.+') or v:match('^https://[%w%-%.]+[:/].+')) and v or nil
end

--- A percentage 0 to 100 (rounded), or nil.
function FSXUI.percent(v)
    if type(v) ~= 'number' or v ~= v then
        return nil
    end
    return math.floor(math.max(0, math.min(100, v)) + 0.5)
end

--- What choosing a menu option does: `onSelect` (a function), a client
--- `event` and a `serverEvent` raised with `args`. Kept on the client;
--- the page only ever sees labels.
function FSXUI.actions(o)
    return {
        onSelect = FSXText.callable(o.onSelect) and o.onSelect or nil,
        event = FSXText.name(o.event, 128),
        serverEvent = FSXText.name(o.serverEvent, 128),
        args = o.args,
    }
end

--- Whether `actions` does anything.
function FSXUI.hasActions(actions)
    return actions.onSelect ~= nil or actions.event ~= nil or actions.serverEvent ~= nil
end

--- Run `actions`: onSelect(...), then the events with `args`.
function FSXUI.runActions(actions, what, ...)
    FSXUI.call(actions.onSelect, what, ...)
    if actions.event then
        TriggerEvent(actions.event, actions.args)
    end
    if actions.serverEvent then
        TriggerServerEvent(actions.serverEvent, actions.args)
    end
end

-- ------------------------------------------------------------ hooks

local deathHooks, stopHooks = {}, {}

--- Run `fn()` when the player dies. The game raises a damage event for
--- every hit; the death check runs only then, never per frame.
function FSXUI.onDeath(fn)
    deathHooks[#deathHooks + 1] = fn
end

--- Run `fn(resource)` when another resource stops, so screens it opened
--- close and its callbacks are dropped.
function FSXUI.onOwnerStop(fn)
    stopHooks[#stopHooks + 1] = fn
end

--- The resource calling an export of fsx_lib, or fsx_lib itself.
function FSXUI.caller()
    return GetInvokingResource() or FSXUI.RES
end

AddEventHandler('gameEventTriggered', function(eventName, args)
    if eventName ~= 'CEventNetworkEntityDamage' or type(args) ~= 'table' then
        return
    end
    local ped = PlayerPedId()
    if args[1] == ped and IsEntityDead(ped) then
        for _, fn in ipairs(deathHooks) do
            FSXUI.call(fn, 'a death hook')
        end
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource == FSXUI.RES then
        holders = {}
        SetNuiFocus(false, false)
        SetNuiFocusKeepInput(false)
        return
    end
    for _, fn in ipairs(stopHooks) do
        FSXUI.call(fn, 'a resource stop hook', resource)
    end
end)
