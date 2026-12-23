-- SPDX-License-Identifier: Apache-2.0
-- `exports.fsx_lib:checkVersion('owner/repository')`: say in the server
-- console when a newer release of the calling package is on GitHub. It asks
-- GitHub once for the latest public release, sends nothing about the server
-- and never installs anything. No answer, no message. The owner turns every
-- check off with: setr fsx:fsx_lib:updates.check "false"

local RES = GetCurrentResourceName()
local asked = {}

--- "v1.12.3" as { 1, 12, 3 }, or nil. A pre-release ("1.0.0-beta") is not one.
local function numbers(text)
    local a, b, c, rest = tostring(text):match('^v?(%d+)%.(%d+)%.(%d+)(.*)$')
    if not a or rest:find('^%-') then return nil end
    return { tonumber(a), tonumber(b), tonumber(c) }
end

local function newer(a, b)
    for i = 1, 3 do
        if a[i] ~= b[i] then return a[i] > b[i] end
    end
    return false
end

--- Returns true when it asks, or false and why it does not.
local function check(repository)
    local package = GetInvokingResource() or RES
    if type(repository) ~= 'string' or not repository:match('^[%w%-]+/[%w_%.%-]+$') or #repository > 140 then
        return false, 'INVALID_ARGUMENT'
    end
    if not Config.updates.check then return false, 'off' end
    if asked[package] then return false, 'asked already' end
    local mine = numbers(GetResourceMetadata(package, 'version', 0))
    if not mine then return false, 'the package has no version such as 1.2.3' end
    asked[package] = true
    PerformHttpRequest(('https://api.github.com/repos/%s/releases/latest'):format(repository), function(status, body)
        if status ~= 200 then return end
        local ok, release = pcall(json.decode, body or '')
        local tag = ok and type(release) == 'table' and type(release.tag_name) == 'string' and release.tag_name or ''
        local latest = numbers(tag)
        if not latest or not newer(latest, mine) then return end
        print(('^3[%s] version %d.%d.%d is out; this server has %d.%d.%d: https://github.com/%s/releases^7'):format(
            package, latest[1], latest[2], latest[3], mine[1], mine[2], mine[3], repository))
    end, 'GET', '', { ['User-Agent'] = 'fsx_lib', Accept = 'application/vnd.github+json' })
    return true
end

exports('checkVersion', check)
