-- SPDX-License-Identifier: Apache-2.0
-- /zone [box | sphere | poly]: opens the zone tool (client.lua) for the
-- player who types it. Only for those the owner allows:
--
--   add_ace group.admin command.zone allow
--
-- Another name, or "" for no command: setr fsx:fsx_lib:zonetool.command

local name = Config.zonetool.command

if name:match('^[%w_%-]+$') then
    RegisterCommand(name, function(source, args)
        if not source or source < 1 then return print('[fsx_lib] the zone tool runs in the game') end
        TriggerClientEvent('fsx_lib:zonetool', source, args[1])
    end, true)
elseif name ~= '' then
    print('[fsx_lib] zonetool.command must be one word; the command is off')
end
