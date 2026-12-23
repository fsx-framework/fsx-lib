-- SPDX-License-Identifier: Apache-2.0
-- fsx_lib: the shared library of the FSX packages. It holds one folder per
-- module under modules/.
--
-- These modules have parts that run here:
--   ui     every toast, menu, dialog and progress bar on one page, with
--          exports for client and server scripts
--   style  the design kit other pages load from
--          https://cfx-nui-fsx_lib/modules/style/kit/
--   workvehicles  seats a player in a vehicle the server made
--   props  shows other players the prop in someone's hands
--   zonetool  /zone, for the owner and the developers
--   updates   says when a newer version of a package is out
-- The others run inside the package that loads their files with
-- '@fsx_lib/modules/...', with that package's own core access.
--
-- Core access: none. fsx_lib never calls the core, stores nothing on the
-- server and has no gameplay of its own. The only address it contacts is
-- GitHub's, for the version check, which the owner can turn off.
fx_version 'cerulean'
game 'gta5'

version '0.1.0'
fsx_sdk '>=1.0.0 <2.0.0'
description 'FSX library: interface, style and shared helpers for FSX packages'

-- fsx_core cannot be a `dependency` here: it is server only, and this
-- resource has client scripts. Ensure fsx_core first in server.cfg.
nui_callback_strict_mode 'true'

fsx_settings 'settings.json'
shared_script 'config.lua'
shared_script 'modules/options/shared.lua'
shared_script 'modules/ui/shared/text.lua'
shared_script 'modules/ui/shared/specs.lua'
server_script 'modules/ui/server.lua'
server_script 'modules/ui/service.lua'
server_script 'server/claims.lua'
server_script 'modules/props/server.lua'
server_script 'modules/zonetool/server.lua'
server_script 'modules/updates/server.lua'
client_scripts {
    'modules/tools/shared.lua',
    'modules/tools/client.lua',
    'modules/controls/client.lua',
    'modules/keys/client.lua',
    'modules/scaleform/client.lua',
    'modules/ui/client/core.lua',
    'modules/ui/client/settings.lua',
    'modules/ui/client/themes.lua',
    'modules/style/layout.lua',
    'modules/ui/client/toasts.lua',
    'modules/ui/client/clipboard.lua',
    'modules/props/client.lua',
    'modules/ui/client/progress.lua',
    'modules/ui/client/textui.lua',
    'modules/ui/client/dialogs.lua',
    'modules/ui/client/context.lua',
    'modules/ui/client/listmenu.lua',
    'modules/ui/client/radial.lua',
    'modules/ui/client/skillcheck.lua',
    'modules/ui/client/requests.lua',
    'modules/workvehicles/seat.lua',
    'modules/zonetool/client.lua',
}

ui_page 'modules/ui/page/index.html'

files {
    'settings.json',
    'locales/*.json',
    -- client code that other packages load
    'modules/base/shared.lua',
    'modules/base/client.lua',
    'modules/points/client.lua',
    'modules/routes/client.lua',
    'modules/controls/client.lua',
    'modules/keys/client.lua',
    'modules/tools/shared.lua',
    'modules/tools/client.lua',
    'modules/scaleform/client.lua',
    'modules/dui/client.lua',
    'modules/zones/shared.lua',
    'modules/style/theme.lua',
    'modules/style/layout.lua',
    -- the page and the design kit
    'modules/ui/page/index.html',
    'modules/ui/page/app.js',
    'modules/ui/page/app.css',
    'modules/style/kit/*.css',
    'modules/style/kit/*.js',
    'modules/style/kit/lib/*.js',
    'modules/style/kit/components/*.js',
}
