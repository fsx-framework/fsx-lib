-- SPDX-License-Identifier: Apache-2.0
-- FSXTools for client scripts: what is on a line between two points, and
-- what the player looks at. Load it after the shared file:
--
--   shared_script '@fsx_lib/modules/tools/shared.lua'
--   client_script '@fsx_lib/modules/tools/client.lua'

-- What a ray can hit, for `flags`: add them up.
FSXTools.HIT = { world = 1, vehicles = 2, peds = 4, ragdolls = 8, objects = 16, water = 32, glass = 64, plants = 256 }

local EVERYTHING = 1 + 2 + 4 + 8 + 16 + 256

--- What lies between `from` and `to`: `{ coords, normal, entity, material }`
--- with `entity` 0 for the world, or nil when nothing does. `o` may give
--- `flags` (FSXTools.HIT, everything but water and glass by default) and
--- `ignore`, an entity to look through (the player by default). Call it in
--- a thread; the answer comes within a frame or two.
function FSXTools.ray(from, to, o)
    o = o or {}
    local handle = StartShapeTestLosProbe(from.x + 0.0, from.y + 0.0, from.z + 0.0, to.x + 0.0, to.y + 0.0, to.z + 0.0,
        o.flags or EVERYTHING, o.ignore or PlayerPedId(), 7)
    for _ = 1, 30 do
        local status, hit, coords, normal, material, entity = GetShapeTestResultIncludingMaterial(handle)
        if status ~= 1 then
            if status ~= 2 or not hit or hit == 0 then return nil end
            -- the ground and buildings have a number too, but are of no type
            if not entity or entity == 0 or GetEntityType(entity) == 0 then entity = 0 end
            return { coords = coords, normal = normal, entity = entity, material = material }
        end
        Wait(0)
    end
    return nil
end

--- What is in the middle of the screen, up to `distance` metres (10) from
--- the camera. The answer of ray(), plus `distance`; nil when nothing is.
function FSXTools.aim(distance, o)
    local from, rot = GetGameplayCamCoord(), GetGameplayCamRot(2)
    local pitch, yaw = math.rad(rot.x), math.rad(rot.z)
    local flat, reach = math.cos(pitch), distance or 10.0
    local to = { x = from.x - math.sin(yaw) * flat * reach, y = from.y + math.cos(yaw) * flat * reach, z = from.z + math.sin(pitch) * reach }
    local found = FSXTools.ray(from, to, o)
    if not found then return nil end
    local dx, dy, dz = found.coords.x - from.x, found.coords.y - from.y, found.coords.z - from.z
    found.distance = math.sqrt(dx * dx + dy * dy + dz * dz)
    return found
end
