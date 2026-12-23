-- SPDX-License-Identifier: Apache-2.0
-- Money is in minor units (cents), distances in metres.
Config = {
    depot = { x = -424.3, y = -2789.8, z = 6.0 },
    vehicle = { model = 'boxville2', at = { x = -412.6, y = -2796.5, z = 6.0, h = 315.0 }, deposit = 50000 },
    route = { label = 'Courier', cooldownMs = 60000, levelBonus = 0.05, budgetPerHour = 1000000, playerPerHour = 150000 },
    pay = { perPoint = 2500, completion = 5000 },
    -- Where a player stands, about a metre above the ground.
    stops = {
        { x = -326.0, y = -1531.0, z = 27.6 },
        { x = 26.4, y = -1345.6, z = 29.5 },
        { x = 374.7, y = 327.0, z = 103.6 },
    },
}
