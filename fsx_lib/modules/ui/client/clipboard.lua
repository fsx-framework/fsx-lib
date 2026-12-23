-- SPDX-License-Identifier: Apache-2.0
-- `exports.fsx_lib:setClipboard(text)`: put a text on the player's
-- clipboard, line breaks included. Returns true when it was sent, or false
-- when it is not a text. Reading the clipboard is not possible.

local MOST = 60000

function FSXUI.copy(text)
    if type(text) == 'number' then text = tostring(text) end
    local clean = FSXText.block(text, MOST)
    if not clean or clean == '' then return false end
    FSXUI.send({ type = 'copy', text = clean })
    return true
end

exports('setClipboard', FSXUI.copy)
