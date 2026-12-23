-- SPDX-License-Identifier: Apache-2.0
FSXPoints.key('E', 'Courier: use the depot')

FSXPoints.add({
    coords = Config.depot, radius = 2.0, label = FSXBase.text('start'),
    visible = function() return not FSXRoutes.active() end,
    use = function() FSXBase.call('start') end,
})

FSXPoints.add({
    coords = Config.vehicle.at, radius = 5.0, label = FSXBase.text('return'),
    visible = function() return FSX.client.cache.vehicle and FSX.client.cache.seat == -1 end,
    use = function() FSXBase.call('return') end,
})

RegisterCommand('quitcourier', FSXRoutes.quit, false)
