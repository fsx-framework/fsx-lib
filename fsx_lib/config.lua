-- SPDX-License-Identifier: Apache-2.0
-- fsx_lib settings, shared by the server and the client. Times are in
-- milliseconds. Requests outside a range are clamped into it.
Config = {
    toast = {
        -- place, sound, max, showTime and defaultMs (how long a toast stays
        -- without its own duration) are settings: settings.json
        minMs = 1500,
        maxMs = 15000,
    },
    leave = {
        -- distance, how far a player may go from an open menu, is a setting:
        -- settings.json
    },
    menu = {
        defaultTimeoutMs = 30000, -- a menu or confirmation without its own timeout
        minTimeoutMs = 3000,
        maxTimeoutMs = 120000,
        maxItems = 20,
        -- The client releases focus on its own this long after the
        -- timeout if the server's close never arrives.
        graceMs = 2000,
    },
    progress = {
        minMs = 100, -- shortest and longest progress action
        maxMs = 600000,
        props = 3, -- most props one action holds
        assetMs = 1500, -- longest wait for an animation or a prop model to load
        cancelCommand = 'fsxui_cancel', -- the key mapping that cancels an action
        -- cancelKey (each player can change it in the game's key bindings) and
        -- shareProps are settings: settings.json
        cancelLabel = 'Cancel the current action',
    },
    input = {
        fields = 40, -- most fields in one input dialog
        options = 200, -- most options in a select
        textBytes = 1000, -- longest input and text area
        areaBytes = 4000,
    },
    radial = {
        command = 'fsxui_radial',
        -- key and enabled are settings: settings.json
        label = 'Open the radial menu',
    },
}
