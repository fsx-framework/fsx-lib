-- SPDX-License-Identifier: Apache-2.0
-- Runs in fsx_lib on the client: seat the player in a vehicle the server
-- just made (FSXWorkVehicles.lend). An order from the server can get lost
-- and is never repeated. Here the game waits for the vehicle, and asks
-- again until the player sits in it.

local WAIT_MS = 10000 -- longest wait for the vehicle and the seat
local STEP_MS = 100
local latest = 0

RegisterNetEvent('fsx_lib:seat', function(netId)
    netId = FSXText.int(netId)
    if not netId or netId < 1 then return end
    latest = latest + 1
    local mine, stop = latest, GetGameTimer() + WAIT_MS
    CreateThread(function()
        while latest == mine and GetGameTimer() < stop do
            local ped = PlayerPedId()
            if IsEntityDead(ped) then return end
            local vehicle = NetworkDoesNetworkIdExist(netId) and NetworkGetEntityFromNetworkId(netId) or 0
            if vehicle ~= 0 and DoesEntityExist(vehicle) then
                if GetVehiclePedIsIn(ped, false) == vehicle or not IsVehicleSeatFree(vehicle, -1) then return end
                TaskWarpPedIntoVehicle(ped, vehicle, -1)
            end
            Wait(STEP_MS)
        end
    end)
end)
