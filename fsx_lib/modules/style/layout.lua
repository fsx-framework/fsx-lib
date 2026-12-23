-- SPDX-License-Identifier: Apache-2.0
-- For a package whose NUI page holds HUD elements the player may move and
-- resize in the /settings editor (fsx_settings). In the manifest:
--   client_script '@fsx_lib/modules/style/layout.lua'
-- and in the page's module, with a `place` setting for each element:
--   import { applyPlace, watchLayout } from 'fsx-lib/layout.js';
-- The editor asks where each element is; the page answers while it is open.

local RES = GetCurrentResourceName()

-- While it is open the page also draws, dimmed, what the player hid.
AddEventHandler('fsx_lib:layoutEditing', function(on)
    SendNUIMessage({ fsx = 1, type = 'layout', on = on == true })
end)

-- Parts of this package pop in the editor: they do here too.
AddEventHandler('fsx_lib:layoutPop', function(parts, out)
    local keys = type(parts) == 'table' and parts[RES]
    if keys then SendNUIMessage({ fsx = 1, type = 'layoutPop', keys = keys, out = out == true }) end
end)

RegisterNUICallback('fsx_layout', function(data, cb)
    if type(data) == 'table' and type(data.elements) == 'table' then
        TriggerEvent('fsx_lib:layoutRects', RES, data.elements)
    end
    cb({ ok = true })
end)
