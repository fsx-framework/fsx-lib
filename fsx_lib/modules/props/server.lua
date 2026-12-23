-- SPDX-License-Identifier: Apache-2.0
-- Lets the other players see the prop in someone's hands during a progress
-- action. The player's game asks; this file checks the request, keeps it to
-- a few a second and puts it in the player's state, which FiveM sends to the
-- others. It ends with the action, or by itself after its time. The owner
-- turns it off with: setr fsx:fsx_lib:progress.shareProps "false"

local KEY = 'fsx_lib:props'
local WINDOW_MS, MOST = 10000, 15
local shown = {} -- player source -> { token, from, count }

local function clear(src, entry)
    if entry.on then
        entry.on = false
        Player(src).state:set(KEY, nil, true)
    end
end

RegisterNetEvent('fsx_lib:props', function(props, ms)
    local src = FSXText.int(source)
    if not src or src < 1 then return end
    local now = GetGameTimer()
    local entry = shown[src] or { token = 0, from = now, count = 0 }
    shown[src] = entry
    entry.token = entry.token + 1
    if not props then return clear(src, entry) end
    if now - entry.from > WINDOW_MS then entry.from, entry.count = now, 0 end
    entry.count = entry.count + 1
    local clean = Config.progress.shareProps and entry.count <= MOST and FSXSpec.props(props)
    if not clean or #clean == 0 then return clear(src, entry) end
    entry.on = true
    Player(src).state:set(KEY, clean, true)
    local mine = entry.token
    local stay = math.max(100, math.min(Config.progress.maxMs, FSXText.int(ms) or 0)) + 2000
    SetTimeout(stay, function()
        if shown[src] == entry and entry.token == mine then clear(src, entry) end
    end)
end)

AddEventHandler('playerDropped', function()
    shown[FSXText.int(source) or 0] = nil
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    for src, entry in pairs(shown) do clear(src, entry) end
end)
