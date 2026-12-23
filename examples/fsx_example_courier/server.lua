-- SPDX-License-Identifier: Apache-2.0
-- Answers the client's requests to start and to bring the van back.

assert(FSXRoutes.define('courier', Config.route))

--- Leave the van and knock: each stop is reached on foot, with the van near.
local function stops()
    local points = {}
    for i, at in ipairs(Config.stops) do
        points[i] = {
            x = at.x, y = at.y, z = at.z, onFoot = true, nearVehicle = true,
            progress = { label = FSXBase.text('server.deliver'), duration = 3000 },
        }
    end
    return points
end

FSXBase.offer('start', function(src)
    if not FSXBase.near(src, Config.depot, 5.0) then return FSXBase.refuse(src, 'TOO_FAR') end
    if not FSXWorkVehicles.of(src) then
        local lent, code = FSXWorkVehicles.lend(src, Config.vehicle)
        if not lent then return FSXBase.refuse(src, code) end
    end
    local run, code = FSXRoutes.start(src, 'courier', { points = stops(), vehicle = 'work', pay = Config.pay })
    if not run then return FSXBase.refuse(src, code) end
    return { run = run }
end, true)

FSXBase.offer('return', function(src)
    local refund, code = FSXWorkVehicles.giveBack(src, Config.vehicle.at)
    if not refund then return FSXBase.refuse(src, code) end
    FSXBase.tell(src, 'returned', { amount = FSXBase.money(refund) }, 'success')
    return { refund = refund }
end, true)
