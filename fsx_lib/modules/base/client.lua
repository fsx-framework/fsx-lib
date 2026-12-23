-- SPDX-License-Identifier: Apache-2.0
-- FSXBase on the client: ask this package's server, show a toast, read a
-- text and answer the server's skill checks. Load it after the client SDK
-- and '@fsx_lib/modules/base/shared.lua':
--
--   client_script '@fsx_lib/modules/base/client.lua'

FSXBase = { RES = GetCurrentResourceName() }

--- Call `<this package>:<name>`, offered with FSXBase.offer. Runs in a
--- thread. Returns the answer, or nil and `{ code, message? }`.
function FSXBase.call(name, args, timeoutMs)
    return FSX.rpc.call(FSXBase.RES .. ':' .. name, args or {}, timeoutMs or 30000)
end

--- Show a toast: info, success, warning or error.
function FSXBase.toast(text, kind)
    pcall(function() exports.fsx_lib:toast({ text = text, kind = kind or 'info' }) end)
end

--- The text of `client.<key>` in the player's language.
function FSXBase.text(key, vars)
    return FSXKit.text('client.' .. key, vars)
end

--- Answer the server's skill checks (FSXBase.skill on the server), playing
--- `anim = { dict, clip, flag? }` meanwhile when given.
function FSXBase.handleSkill(anim)
    return FSX.rpc.handle('skill', function(args)
        args = type(args) == 'table' and args or {}
        if anim then CreateThread(function() FSX.client.playAnim(anim.dict, anim.clip, { flag = anim.flag or 49, wait = false }) end) end
        local ok, success = pcall(function() return exports.fsx_lib:skillCheck(args.difficulty, args.keys) end)
        if anim then ClearPedTasks(PlayerPedId()) end
        return { success = ok and success == true }
    end)
end
