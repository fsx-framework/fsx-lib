-- SPDX-License-Identifier: Apache-2.0
-- Plain text and request shapes for fsx_lib, shared by the server (which
-- checks what other resources ask for) and the client (which checks what
-- arrives, since any server script can trigger fsx_lib's client events).
-- The page renders every string with textContent, never as markup.

FSXText = {}

local MAX_TEXT = 240
local INT_MIN, INT_MAX = -2147483648, 2147483647

--- `text` as plain text, or nil if it is not a string of valid UTF-8.
--- Control characters (C0, DEL, C1), line and paragraph separators and
--- bidirectional overrides become spaces, as the SDK's presentation
--- channel does; long text is cut at a character boundary.
local function cutBytes(text, maxBytes)
    if #text > maxBytes then
        local cut = maxBytes
        while cut > 0 and (text:byte(cut + 1) & 0xC0) == 0x80 do
            cut = cut - 1
        end
        text = text:sub(1, cut)
    end
    return text
end

local function unsafeToSpaces(text, controls)
    return (text:gsub(controls, ' ')
        :gsub('\xC2[\x80-\x9F]', ' ')
        :gsub('\xE2\x80[\xA8-\xAE]', ' ')
        :gsub('\xE2\x81[\xA6-\xA9]', ' '))
end

--- `text` as valid UTF-8, or nil. A character that is cut off at the end,
--- as `text:sub(1, 60)` leaves it, is dropped.
local function whole(text)
    if type(text) ~= 'string' then
        return nil
    end
    if utf8.len(text) then
        return text
    end
    local at = #text
    while at > 1 and #text - at < 3 and (text:byte(at) & 0xC0) == 0x80 do
        at = at - 1
    end
    if at < 1 or text:byte(at) < 0xC2 then
        return nil
    end
    text = text:sub(1, at - 1)
    return utf8.len(text) and text or nil
end

function FSXText.plain(text, maxBytes)
    text = whole(text)
    if not text then
        return nil
    end
    return cutBytes(unsafeToSpaces(text, '%c'), maxBytes or MAX_TEXT)
end

--- `text` as plain text that keeps its line breaks, for dialog content
--- and text areas: CR LF and CR become LF, and every other unsafe
--- character becomes a space as in plain(). nil if not UTF-8.
function FSXText.block(text, maxBytes)
    text = whole(text)
    if not text then
        return nil
    end
    text = text:gsub('\r\n?', '\n')
    return cutBytes(unsafeToSpaces(text, '[\0-\9\11-\31\127]'), maxBytes or MAX_TEXT)
end

--- Lua functions and FiveM function references (tables with __call,
--- which other resources pass through exports) both count as callable.
function FSXText.callable(fn)
    if type(fn) == 'function' then
        return true
    end
    local mt = type(fn) == 'table' and getmetatable(fn)
    return mt ~= nil and mt ~= false and mt.__call ~= nil
end

--- A name such as an icon, an event, an animation dictionary or a model:
--- letters, digits and `_ - . : @ /`, 1 to `maxBytes` (64) bytes, or nil.
function FSXText.name(v, maxBytes)
    if type(v) == 'string' and #v >= 1 and #v <= (maxBytes or 64) and v:match('^[%w_%-%.:@/]+$') then
        return v
    end
    return nil
end

--- An icon: a name, or a class list such as 'fas fa-car' (up to 96 bytes),
--- or nil. The page draws the nearest icon it has.
function FSXText.icon(v)
    return type(v) == 'string' and #v >= 1 and #v <= 96 and v:match('^[%w_%-][%w_%- ]*$') or nil
end

--- A non-empty plain string after trimming, or nil.
local function label(text, maxBytes)
    local clean = FSXText.plain(text, maxBytes)
    if not clean then
        return nil
    end
    clean = clean:match('^%s*(.-)%s*$')
    return clean ~= '' and clean or nil
end
FSXText.label = label

--- An integer, accepting a float with an integral value (JSON numbers
--- from a page may arrive as floats), or nil.
function FSXText.int(v)
    if type(v) ~= 'number' then
        return nil
    end
    return math.tointeger(v)
end

local function clamp(v, lo, hi, default)
    v = FSXText.int(v) or default
    return math.max(lo, math.min(hi, v))
end

--- A menu value: a word of letters, digits and `_ . : -` (at most 64
--- bytes) or a 32-bit integer. Returns the normalized value or nil.
function FSXText.value(v)
    if type(v) == 'string' then
        if #v >= 1 and #v <= 64 and v:match('^[%w_%.:%-]+$') then
            return v
        end
        return nil
    end
    local n = FSXText.int(v)
    if n and n >= INT_MIN and n <= INT_MAX then
        return n
    end
    return nil
end

--- A key that tells a string value from an integer with the same digits.
function FSXText.valueKey(v)
    return (type(v) == 'string' and 's:' or 'i:') .. tostring(v)
end

--- A colour as '#rrggbb' (lower case), or nil.
function FSXText.colour(v)
    return type(v) == 'string' and v:match('^#%x%x%x%x%x%x$') and v:lower() or nil
end

--- A place on the screen, "<corner> <x> <y> <size>" as in settings.cfg, or
--- nil. Where the options module is loaded it comes back in full.
function FSXText.place(v)
    if type(v) ~= 'string' or #v > 32 or not v:match('^[tmb][lcr][%d%. ]*$') then
        return nil
    end
    if FSXOptions then return FSXOptions.place(v) end
    return v
end

local MOTIONS = { spin = true, pulse = true, bounce = true, shake = true }
local SIZES = { s = true, m = true, l = true, xl = true }

--- How an icon moves: spin, pulse, bounce or shake, or nil.
function FSXText.motion(v) return MOTIONS[v] and v or nil end

--- The width of a dialog: s, m, l or xl, or nil for its normal one.
function FSXText.size(v) return SIZES[v] and v or nil end

--- Give `out` the look a script chose for one call: `colour` (or `color`)
--- and `place`.
function FSXText.look(out, spec)
    out.colour = FSXText.colour(spec.colour or spec.color)
    out.place = FSXText.place(spec.place)
    out.distance = FSXText.metres(spec.distance)
    return out
end

--- The texts of the two buttons of a question or a form.
function FSXText.labels(v)
    v = type(v) == 'table' and v or {}
    return { confirm = FSXText.label(v.confirm, 32) or 'Confirm', cancel = FSXText.label(v.cancel, 32) or 'Cancel' }
end

--- A distance from 0 to 1000 metres, or nil.
function FSXText.metres(v)
    return type(v) == 'number' and v >= 0 and v <= 1000 and v or nil
end

local KINDS = { info = true, success = true, warning = true, error = true }

--- Where toasts, the text UI and list menus may sit on the screen.
FSXText.POSITIONS = {
    ['top-right'] = true, ['top-left'] = true, ['top-center'] = true, ['center'] = true,
    ['bottom-right'] = true, ['bottom-left'] = true, ['bottom-center'] = true,
    ['center-right'] = true, ['center-left'] = true,
}

--- true, false, a game sound as `{ name, set }`, or nil.
local function toastSound(v)
    if type(v) == 'boolean' then return v end
    local name = type(v) == 'table' and FSXText.name(v.name, 64)
    return name and { name = name, set = FSXText.name(v.set, 64) or 'HUD_FRONTEND_DEFAULT_SOUNDSET' } or nil
end

--- A toast from a string or `{ text, title?, kind?, duration?, icon?,
--- iconColor?, iconAnimation?, colour?, position?, showTime?, sound?, id? }`
--- (`description` and `type` are accepted for text and kind), checked, or
--- nil when there is no text. `sound` and `showTime` stay nil unless the
--- caller set them: nil means the settings decide.
function FSXText.toast(input, limits)
    if type(input) == 'string' then
        input = { text = input }
    end
    if type(input) ~= 'table' then
        return nil
    end
    local text = label(input.text, MAX_TEXT) or (input.text == nil and label(input.description, MAX_TEXT))
    if not text then
        return nil
    end
    local kind = input.kind or input.type
    local showTime = nil
    if type(input.showTime) == 'boolean' then showTime = input.showTime end
    return {
        text = text,
        title = label(input.title, 64),
        kind = KINDS[kind] and kind or 'info',
        duration = clamp(input.duration, limits.minMs, limits.maxMs, limits.defaultMs),
        icon = FSXText.icon(input.icon),
        iconColor = FSXText.colour(input.iconColor),
        iconAnimation = FSXText.motion(input.iconAnimation),
        colour = FSXText.colour(input.colour or input.color),
        position = FSXText.POSITIONS[input.position] and input.position or nil,
        showTime = showTime,
        sound = toastSound(input.sound),
        id = FSXText.value(input.id) and tostring(input.id) or nil,
    }
end

--- A list menu or a confirmation, checked and made plain:
--- `{ id?, kind, title, text?, tone?, items = { { label, value,
--- description?, disabled? } }, timeoutMs, colour?, place? }`, or nil and
--- a reason.
--- `spec.kind` is 'list' (spec.items) or 'confirm' (spec.text, and
--- optional confirmLabel, cancelLabel and tone = 'danger').
function FSXText.menu(spec, limits)
    if type(spec) ~= 'table' then
        return nil, 'spec must be a table'
    end
    local out = {
        kind = spec.kind,
        title = FSXText.plain(spec.title or '', 64),
        timeoutMs = clamp(spec.timeout or spec.timeoutMs, limits.minTimeoutMs, limits.maxTimeoutMs, limits.defaultTimeoutMs),
        items = {},
    }
    if not out.title then
        return nil, 'title must be text'
    end
    FSXText.look(out, spec)
    if spec.id ~= nil then
        out.id = FSXText.int(spec.id)
        if not out.id or out.id < 1 then
            return nil, 'id must be a positive integer'
        end
    end
    if spec.kind == 'confirm' then
        out.text = label(spec.text, MAX_TEXT)
        if not out.text then
            return nil, 'a confirmation needs text'
        end
        out.tone = spec.tone == 'danger' and 'danger' or 'default'
        -- The labels travel as fields too, so the client's second check
        -- of the server's menu keeps them.
        out.confirmLabel = label(spec.confirmLabel, 32) or 'Confirm'
        out.cancelLabel = label(spec.cancelLabel, 32) or 'Cancel'
        out.items[1] = { label = out.confirmLabel, value = 'confirm' }
        out.items[2] = { label = out.cancelLabel, value = 'cancel' }
        return out
    end
    if spec.kind ~= 'list' then
        return nil, 'kind must be list or confirm'
    end
    local items = spec.items
    if type(items) ~= 'table' or #items < 1 or #items > limits.maxItems then
        return nil, ('items must list 1 to %d entries'):format(limits.maxItems)
    end
    local seen = {}
    for i, item in ipairs(items) do
        if type(item) ~= 'table' then
            return nil, ('items[%d] must be a table'):format(i)
        end
        local text = label(item.label, 64)
        local value = FSXText.value(item.value)
        if not text or value == nil then
            return nil, ('items[%d] needs a label and a value'):format(i)
        end
        local key = FSXText.valueKey(value)
        if seen[key] then
            return nil, ('items[%d] repeats a value'):format(i)
        end
        seen[key] = true
        out.items[i] = {
            label = text,
            value = value,
            description = item.description ~= nil and label(item.description, 120) or nil,
            -- a list with every item disabled is fine: it informs
            disabled = item.disabled == true or nil,
        }
    end
    return out
end
