-- SPDX-License-Identifier: Apache-2.0
-- FSXDui: a web page on something in the world: a cinema screen, a shop
-- sign, a laptop. Load it in your package:
--
--   client_script '@fsx_lib/modules/dui/client.lua'
--
--   local page = FSXDui.new({ url = 'web/sign.html', width = 1280, height = 720 })
--   page:replace('prop_tv_dict', 'texture')      -- every object with that texture
--   page:panel(coords, { width = 3.0, heading = 90.0 })   -- or a panel of its own, each frame
--   page:send({ text = 'Open' })                 -- window.addEventListener('message', ...)
--   page:remove()
--
-- Only this player's game sees it. A page costs memory and time like a
-- browser tab: make it when the player is near and remove it after.

FSXDui = {}

local RES = GetCurrentResourceName()
local TEXTURE = 'page'
local open, made = {}, 0
local Page = {}
Page.__index = Page

--- A page of this package ("web/sign.html"), of another one ("nui://...")
--- or an https address, or nil.
local function address(url)
    if type(url) ~= 'string' or url == '' or #url > 2000 or url:find('[%s%c]') then return nil end
    if url:match('^https://') or url:match('^nui://') then return url end
    if url:find(':', 1, true) or url:sub(1, 1) == '/' then return nil end
    return ('nui://%s/%s'):format(RES, url)
end

--- Make a page: `{ url, width? (1280), height? (720) }`. The page, or nil
--- and INVALID_ARGUMENT.
function FSXDui.new(o)
    local url = type(o) == 'table' and address(o.url)
    local w, h = 1280, 720
    if url then w, h = math.tointeger(o.width or w), math.tointeger(o.height or h) end
    if not url or not w or not h or w < 16 or h < 16 or w > 4096 or h > 4096 then return nil, 'INVALID_ARGUMENT' end
    made = made + 1
    local page = setmetatable({ url = url, width = w, height = h, dict = ('fsx_dui_%s_%d'):format(RES, made), texture = TEXTURE, replaced = {} }, Page)
    page.dui = CreateDui(url, w, h)
    page.txd = CreateRuntimeTxd(page.dict)
    CreateRuntimeTextureFromDuiHandle(page.txd, TEXTURE, GetDuiHandle(page.dui))
    open[page] = true
    return page
end

--- Whether the page can hear messages already.
function Page:ready()
    local v = self.dui and IsDuiAvailable(self.dui)
    return v == true or v == 1
end

--- Send the page a message (a table), once it can hear it.
function Page:send(message)
    if not self.dui then return false end
    CreateThread(function()
        local giveUp = GetGameTimer() + 5000
        while self.dui and not self:ready() and GetGameTimer() < giveUp do Wait(50) end
        if self.dui then SendDuiMessage(self.dui, json.encode(message)) end
    end)
    return true
end

--- Go to another address.
function Page:go(url)
    local clean = address(url)
    if not clean or not self.dui then return false end
    self.url = clean
    SetDuiUrl(self.dui, clean)
    return true
end

--- Show it in place of a texture of the game, on every object that has it.
function Page:replace(dict, texture)
    if not self.dui then return false end
    AddReplaceTexture(dict, texture, self.dict, TEXTURE)
    self.replaced[#self.replaced + 1] = { dict, texture }
    return true
end

--- Draw it on the screen for this frame, its middle at `x`, `y`, all from
--- 0 to 1.
function Page:draw(x, y, width, height)
    if self.dui then DrawSprite(self.dict, TEXTURE, x + 0.0, y + 0.0, width + 0.0, height + 0.0, 0.0, 255, 255, 255, 255) end
end

--- Draw it upright in the world for this frame, its middle at `coords`:
--- `{ width? (2.0 m), height? (by the page's shape), heading?, both? }`. It
--- faces `heading`; with `both` it can be read from behind too.
function Page:panel(coords, o)
    if not self.dui then return end
    o = o or {}
    local half = (o.width or 2.0) / 2
    local up = (o.height or half * 2 * self.height / self.width) / 2
    local a = math.rad(o.heading or 0.0)
    local dx, dy = math.cos(a) * half, math.sin(a) * half
    local low, high = coords.z - up + 0.0, coords.z + up + 0.0
    local function side(sx)
        -- as its reader sees it: 1 is the left edge, 2 the right one
        local x1, y1, x2, y2 = coords.x + dx * sx + 0.0, coords.y + dy * sx + 0.0, coords.x - dx * sx + 0.0, coords.y - dy * sx + 0.0
        DrawSpritePoly(x2, y2, low, x2, y2, high, x1, y1, high, 255, 255, 255, 255, self.dict, TEXTURE, 1.0, 1.0, 1.0, 1.0, 0.0, 1.0, 0.0, 0.0, 1.0)
        DrawSpritePoly(x1, y1, high, x1, y1, low, x2, y2, low, 255, 255, 255, 255, self.dict, TEXTURE, 0.0, 0.0, 1.0, 0.0, 1.0, 1.0, 1.0, 1.0, 1.0)
    end
    side(1)
    if o.both then side(-1) end
end

--- Move the page's mouse to `x`, `y` (pixels), and press it there with
--- `button` left, middle or right.
function Page:click(x, y, button)
    if not self.dui then return false end
    SendDuiMouseMove(self.dui, math.floor(x), math.floor(y))
    if button then
        SendDuiMouseDown(self.dui, button)
        SendDuiMouseUp(self.dui, button)
    end
    return true
end

--- Close the page and give every replaced texture back.
function Page:remove()
    if not self.dui then return false end
    for _, r in ipairs(self.replaced) do RemoveReplaceTexture(r[1], r[2]) end
    DestroyDui(self.dui)
    self.dui, self.replaced, open[self] = nil, {}, nil
    return true
end

AddEventHandler('onResourceStop', function(name)
    if name ~= RES then return end
    local list = {}
    for page in pairs(open) do list[#list + 1] = page end
    for _, page in ipairs(list) do page:remove() end
end)
