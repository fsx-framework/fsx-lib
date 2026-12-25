-- SPDX-License-Identifier: Apache-2.0
-- Request shapes for fsx_lib's blocking UI: progress actions, input
-- dialogs and their answers, and alert dialogs. Shared by the client,
-- which checks what any script asks for, and by the server module
-- (modules/ui/server.lua), which checks a request before it leaves and checks
-- the player's answer when it comes back. Pure Lua: no natives.

FSXSpec = {}

local label, int, name = FSXText.label, FSXText.int, FSXText.name

FSXSpec.LIMITS = {
    progress = { minMs = 100, maxMs = 600000, props = 3 },
    input = { fields = 20, options = 50, textBytes = 1000, areaBytes = 4000 },
}

FSXSpec.FIELD_TYPES = {
    input = true, number = true, textarea = true, select = true, ['multi-select'] = true,
    checkbox = true, date = true, ['date-range'] = true, time = true, slider = true, color = true,
}

--- A finite number in [lo, hi], or nil.
local function num(v, lo, hi)
    if type(v) ~= 'number' or v ~= v or v < lo or v > hi then
        return nil
    end
    return v
end

--- `{ x, y, z }` from a vector3 or a table (`{ x =, y =, z = }` or
--- `{ 1, 2, 3 }`), each within ±bound, or nil.
local function vec3(v, bound)
    local t = type(v)
    if t ~= 'table' and t ~= 'vector3' and t ~= 'userdata' then
        return nil
    end
    local x, y, z = v.x or v[1], v.y or v[2], v.z or v[3]
    x, y, z = num(x, -bound, bound), num(y, -bound, bound), num(z, -bound, bound)
    if not (x and y and z) then
        return nil
    end
    return { x = x, y = y, z = z }
end

local function prop(p, i)
    if type(p) ~= 'table' then
        return nil, ('prop %d must be a table'):format(i)
    end
    local model = type(p.model) == 'number' and int(p.model) or name(p.model, 64)
    if not model then
        return nil, ('prop %d needs a model name or hash'):format(i)
    end
    local bone = p.bone == nil and 60309 or int(p.bone)
    if not bone or bone < 0 or bone > 65535 then
        return nil, ('prop %d: bone must be a bone ID'):format(i)
    end
    local pos = p.pos == nil and { x = 0.0, y = 0.0, z = 0.0 } or vec3(p.pos, 5)
    local rot = p.rot == nil and { x = 0.0, y = 0.0, z = 0.0 } or vec3(p.rot, 360)
    if not pos or not rot then
        return nil, ('prop %d: pos and rot must be vectors'):format(i)
    end
    local order = p.order == nil and 1 or int(p.order)
    if not order or order < 0 or order > 5 then
        return nil, ('prop %d: order must be a rotation order, 0 to 5'):format(i)
    end
    return { model = model, bone = bone, pos = pos, rot = rot, order = order }
end

--- One prop `{ model, bone?, pos?, rot?, order? }` or a list of them,
--- checked, or nil and a reason.
function FSXSpec.props(list, max)
    max = max or FSXSpec.LIMITS.progress.props
    if type(list) ~= 'table' then
        return nil, 'prop must be a table or a list of them'
    end
    if list.model ~= nil then
        list = { list }
    end
    if #list > max then
        return nil, ('at most %d props'):format(max)
    end
    local out = {}
    for i, p in ipairs(list) do
        local clean, why = prop(p, i)
        if not clean then
            return nil, why
        end
        out[i] = clean
    end
    return out
end

local function anim(a)
    if type(a) ~= 'table' then
        return nil, 'anim must be a table'
    end
    if a.scenario ~= nil then
        local scenario = name(a.scenario, 64)
        if not scenario then
            return nil, 'anim.scenario must be a scenario name'
        end
        return { scenario = scenario, playEnter = a.playEnter ~= false }
    end
    local dict, clip = name(a.dict, 128), name(a.clip, 128)
    if not dict or not clip then
        return nil, 'anim needs dict and clip, or a scenario'
    end
    local flag = a.flag == nil and 49 or int(a.flag)
    if not flag or flag < 0 or flag > 0x7FFFFFFF then
        return nil, 'anim.flag must be a non-negative integer'
    end
    local lock = type(a.lock) == 'table' and a.lock or {}
    local ms = int(a.duration) or -1 -- -1: as long as the action. Checked again on the client
    return {
        dict = dict,
        duration = ms == -1 and -1 or math.max(1, math.min(600000, ms)),
        lock = { x = lock.x == true, y = lock.y == true, z = lock.z == true },
        clip = clip,
        flag = flag,
        blendIn = num(a.blendIn, 0.1, 1000) or 3.0,
        blendOut = num(a.blendOut, 0.1, 1000) or 1.0,
        playbackRate = num(a.playbackRate, 0, 1) or 0.0,
    }
end

--- What ends a progress action by itself: `{ ragdoll, falling, swimming,
--- cuffed, vehicle, moved = metres }`, or nil when nothing does.
local function cancelWhen(v)
    if type(v) ~= 'table' then
        return nil
    end
    local out = { moved = num(v.moved, 0.2, 100) }
    for _, key in ipairs({ 'ragdoll', 'falling', 'swimming', 'cuffed', 'vehicle' }) do
        out[key] = v[key] == true or nil
    end
    return next(out) ~= nil and out or nil
end

--- A progress action, checked:
--- `{ label?, duration, canCancel, useWhileDead, position, style, colour?,
--- place?, disable = { move, sprint, car, combat, mouse }, cancelWhen?,
--- anim?, props, shareProps }` or nil and a reason. `duration` (ms) is
--- required and clamped into the limits.
function FSXSpec.progress(spec, limits)
    limits = limits or FSXSpec.LIMITS.progress
    if type(spec) ~= 'table' then
        return nil, 'spec must be a table'
    end
    local duration = int(spec.duration)
    if not duration or duration < 1 then
        return nil, 'duration must be a positive integer of milliseconds'
    end
    local disable = type(spec.disable) == 'table' and spec.disable or {}
    local out = {
        label = label(spec.label, 64),
        duration = math.max(limits.minMs, math.min(limits.maxMs, duration)),
        canCancel = spec.canCancel == true,
        useWhileDead = spec.useWhileDead == true,
        position = spec.position == 'middle' and 'middle' or 'bottom',
        style = spec.style == 'circle' and 'circle' or 'bar',
        disable = {
            move = disable.move == true,
            sprint = disable.sprint == true,
            car = disable.car == true,
            combat = disable.combat == true,
            mouse = disable.mouse == true,
        },
        cancelWhen = cancelWhen(spec.cancelWhen),
        props = {},
        shareProps = spec.shareProps ~= false,
    }
    FSXText.look(out, spec)
    if spec.anim ~= nil then
        local why
        out.anim, why = anim(spec.anim)
        if not out.anim then
            return nil, why
        end
    end
    local list = spec.prop
    if list == nil then
        list = spec.props -- a checked spec, sent on by the server module
    end
    if list ~= nil then
        local props, why = FSXSpec.props(list, limits.props)
        if not props then
            return nil, why
        end
        out.props = props
    end
    return out
end

-- ------------------------------------------------------------ input fields

local function leap(y)
    return (y % 4 == 0 and y % 100 ~= 0) or y % 400 == 0
end

local DAYS = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }

--- `YYYY-MM-DD` as a sortable number (YYYYMMDD), or nil.
local function dateKey(text)
    if type(text) ~= 'string' then
        return nil
    end
    local y, m, d = text:match('^(%d%d%d%d)%-(%d%d)%-(%d%d)$')
    y, m, d = tonumber(y), tonumber(m), tonumber(d)
    if not y or y < 1 or m < 1 or m > 12 or d < 1 then
        return nil
    end
    if d > (m == 2 and leap(y) and 29 or DAYS[m]) then
        return nil
    end
    return y * 10000 + m * 100 + d
end
FSXSpec.dateKey = dateKey

--- `HH:MM` as minutes since midnight, or nil.
local function timeKey(text)
    if type(text) ~= 'string' then
        return nil
    end
    local h, m = text:match('^(%d%d):(%d%d)$')
    h, m = tonumber(h), tonumber(m)
    if not h or h > 23 or m > 59 then
        return nil
    end
    return h * 60 + m
end
FSXSpec.timeKey = timeKey

--- An option value: a 32-bit integer or plain text up to 64 bytes.
local function optionValue(v)
    if type(v) == 'number' then
        local n = int(v)
        return n and n >= -2147483648 and n <= 2147483647 and n or nil
    end
    return label(v, 64)
end

local function options(list, max)
    if type(list) ~= 'table' or #list < 1 or #list > max then
        return nil, ('options must list 1 to %d entries'):format(max)
    end
    local out, byKey = {}, {}
    for i, o in ipairs(list) do
        local raw = type(o) == 'table' and o or { value = o }
        local value = optionValue(raw.value)
        if value == nil then
            return nil, ('option %d needs a value'):format(i)
        end
        local key = FSXText.valueKey(value)
        if byKey[key] then
            return nil, ('option %d repeats a value'):format(i)
        end
        byKey[key] = value
        out[i] = { value = value, label = label(raw.label, 64) or tostring(value) }
    end
    return out, byKey
end

--- The option of `byKey` that `v` names, or nil.
local function pick(byKey, v)
    local value = optionValue(v)
    return value ~= nil and byKey[FSXText.valueKey(value)] or nil
end

local function bounded(v, lo, hi, default)
    if v == nil then
        return default
    end
    return num(v, -1e12, 1e12)
end

--- Give `out` the `min` and `max` of a date or time field, `key` turning
--- each into a number. False when they do not fit.
local function range(out, f, key)
    out.min = key(f.min) and f.min or nil
    out.max = key(f.max) and f.max or nil
    return not ((f.min ~= nil and not out.min) or (f.max ~= nil and not out.max)
        or (out.min and out.max and key(out.min) > key(out.max)))
end

--- Whether `v` is a date or time inside the range of `f`.
local function within(f, v, key)
    local k = key(v)
    return k ~= nil and (not f.min or k >= key(f.min)) and (not f.max or k <= key(f.max))
end

--- Whether `v` is `{ from, to }`, both dates in the range of `f`, in order.
local function dates(f, v)
    return type(v) == 'table' and within(f, v.from, dateKey) and within(f, v.to, dateKey) and dateKey(v.from) <= dateKey(v.to)
end

--- Field `f` of an input dialog, checked: a table with `type`, `label`,
--- `required`, `disabled` and the type's own settings, or nil and a
--- reason. The options table (`byKey`) stays out of what is sent.
local function field(f, limits)
    if type(f) == 'string' then
        f = { type = 'input', label = f }
    end
    if type(f) ~= 'table' then
        return nil, 'must be a table'
    end
    local kind = f.type or 'input'
    if not FSXSpec.FIELD_TYPES[kind] then
        return nil, 'unknown type'
    end
    local out = {
        type = kind,
        label = label(f.label, 64),
        description = label(f.description, 160),
        placeholder = label(f.placeholder, 64),
        icon = name(f.icon, 32),
        iconColor = FSXText.colour(f.iconColor),
        required = f.required == true,
        disabled = f.disabled == true,
    }
    if not out.label then
        return nil, 'needs a label'
    end
    if kind == 'input' or kind == 'textarea' then
        local cap = kind == 'input' and limits.textBytes or limits.areaBytes
        out.password = kind == 'input' and f.password == true or nil
        out.minLength = int(f.minLength) or 0
        out.maxLength = int(f.maxLength) or (kind == 'input' and 255 or 1000)
        if out.minLength < 0 or out.maxLength < 1 or out.maxLength > cap or out.minLength > out.maxLength then
            return nil, 'minLength and maxLength must fit 0 <= min <= max <= ' .. cap
        end
        local text = kind == 'input' and FSXText.plain(f.default, cap) or FSXText.block(f.default, cap)
        out.default = text ~= '' and text or nil
    elseif kind == 'number' or kind == 'slider' then
        local slider = kind == 'slider'
        out.min = bounded(f.min, -1e12, 1e12, slider and 0 or nil)
        out.max = bounded(f.max, -1e12, 1e12, slider and 100 or nil)
        if (f.min ~= nil and out.min == nil) or (f.max ~= nil and out.max == nil)
            or (out.min and out.max and out.min > out.max) or (slider and out.min == out.max) then
            return nil, 'min and max must be numbers with min below max'
        end
        if slider then
            out.step = f.step == nil and 1 or num(f.step, 1e-6, out.max - out.min)
            if not out.step then
                return nil, 'step must be a positive number'
            end
        else
            out.precision = f.precision == nil and 0 or int(f.precision)
            if not out.precision or out.precision < 0 or out.precision > 4 then
                return nil, 'precision must be 0 to 4 decimals'
            end
        end
        local default = num(f.default, out.min or -1e12, out.max or 1e12)
        out.default = default or (slider and out.min or nil)
    elseif kind == 'select' or kind == 'multi-select' then
        local list, byKey = options(f.options, limits.options)
        if not list then
            return nil, byKey
        end
        out.options = list
        out.searchable = kind == 'select' and f.searchable == true or nil
        if kind == 'select' then
            out.default = pick(byKey, f.default)
        else
            out.maxSelected = f.maxSelected == nil and #list or int(f.maxSelected)
            if not out.maxSelected or out.maxSelected < 1 or out.maxSelected > #list then
                return nil, 'maxSelected must be 1 to the number of options'
            end
            local chosen, seen = {}, {}
            for _, v in ipairs(type(f.default) == 'table' and f.default or {}) do
                local value = pick(byKey, v)
                if value ~= nil and not seen[FSXText.valueKey(value)] and #chosen < out.maxSelected then
                    seen[FSXText.valueKey(value)] = true
                    chosen[#chosen + 1] = value
                end
            end
            out.default = chosen
        end
        return out, byKey
    elseif kind == 'checkbox' then
        out.default = f.checked == true or f.default == true
    elseif kind == 'date' then
        if not range(out, f, dateKey) then
            return nil, 'min and max must be YYYY-MM-DD dates, min first'
        end
        out.default = within(out, f.default, dateKey) and f.default or nil
    elseif kind == 'date-range' then
        if not range(out, f, dateKey) then
            return nil, 'min and max must be YYYY-MM-DD dates, min first'
        end
        out.default = dates(out, f.default) and { from = f.default.from, to = f.default.to } or nil
    elseif kind == 'time' then
        if not range(out, f, timeKey) then
            return nil, 'min and max must be HH:MM times, min first'
        end
        out.step = f.step == nil and 5 or int(f.step)
        if not out.step or out.step < 1 or out.step > 30 then
            return nil, 'step must be 1 to 30 minutes'
        end
        out.default = within(out, f.default, timeKey) and f.default or nil
    elseif kind == 'color' then
        out.default = type(f.default) == 'string' and f.default:match('^#%x%x%x%x%x%x$') and f.default:lower() or '#ffffff'
    end
    return out
end

--- The fields of an input dialog, checked: a list of fields (see
--- field()) for the page, or nil and a reason naming the field. The
--- second result maps each select field's index to its options by key,
--- for values().
function FSXSpec.fields(list, limits)
    limits = limits or FSXSpec.LIMITS.input
    if type(list) ~= 'table' or #list < 1 or #list > limits.fields then
        return nil, ('fields must list 1 to %d entries'):format(limits.fields)
    end
    local out, choices = {}, {}
    for i, f in ipairs(list) do
        local clean, extra = field(f, limits)
        if not clean then
            return nil, ('field %d: %s'):format(i, extra)
        end
        out[i], choices[i] = clean, type(extra) == 'table' and extra or nil
    end
    return out, choices
end

local function text(f, v, block)
    if v == nil or v == '' then
        return nil, f.required and 'is required' or nil
    end
    local clean = block and FSXText.block(v, 1e6) or FSXText.plain(v, 1e6)
    clean = clean and clean:match('^%s*(.-)%s*$')
    if not clean then
        return nil, 'must be text'
    end
    local n = utf8.len(clean)
    if n == 0 then
        return nil, f.required and 'is required' or nil
    end
    if n < f.minLength or n > f.maxLength then
        return nil, ('must be %d to %d characters'):format(f.minLength, f.maxLength)
    end
    return clean
end

local CHECK = {}
CHECK.input = function(f, v) return text(f, v, false) end
CHECK.textarea = function(f, v) return text(f, v, true) end

CHECK.number = function(f, v)
    if v == nil then
        return nil, f.required and 'is required' or nil
    end
    if not num(v, f.min or -1e12, f.max or 1e12) then
        return nil, 'must be a number in range'
    end
    local scale = 10 ^ f.precision
    local r = math.floor(v * scale + 0.5) / scale
    return f.precision == 0 and math.tointeger(r) or r
end

CHECK.slider = function(f, v)
    if v == nil then
        return f.default
    end
    if not num(v, f.min, f.max) then
        return nil, 'must be a number in range'
    end
    local r = f.min + math.floor((v - f.min) / f.step + 0.5) * f.step
    r = math.min(f.max, r)
    return math.tointeger(r) or r
end

CHECK.select = function(f, v, byKey)
    if v == nil or v == '' then
        return nil, f.required and 'is required' or nil
    end
    local value = pick(byKey, v)
    if value == nil then
        return nil, 'must be one of the options'
    end
    return value
end

CHECK['multi-select'] = function(f, v, byKey)
    if v == nil then
        v = {}
    end
    if type(v) ~= 'table' or #v > f.maxSelected then
        return nil, ('must list at most %d options'):format(f.maxSelected)
    end
    local out, seen = {}, {}
    for _, item in ipairs(v) do
        local value = pick(byKey, item)
        if value == nil or seen[FSXText.valueKey(value)] then
            return nil, 'must list distinct options'
        end
        seen[FSXText.valueKey(value)] = true
        out[#out + 1] = value
    end
    if #out == 0 and f.required then
        return nil, 'is required'
    end
    return out
end

CHECK.checkbox = function(f, v)
    if v ~= nil and type(v) ~= 'boolean' then
        return nil, 'must be true or false'
    end
    if f.required and v ~= true then
        return nil, 'must be checked'
    end
    return v == true
end

CHECK.date = function(f, v)
    if v == nil or v == '' then
        return nil, f.required and 'is required' or nil
    end
    if not within(f, v, dateKey) then
        return nil, 'must be a date in range'
    end
    return v
end

CHECK['date-range'] = function(f, v)
    if v == nil or v == '' then
        return nil, f.required and 'is required' or nil
    end
    if not dates(f, v) then
        return nil, 'must be two dates in range, the first one first'
    end
    return { from = v.from, to = v.to }
end

CHECK.time = function(f, v)
    if v == nil or v == '' then
        return nil, f.required and 'is required' or nil
    end
    if not within(f, v, timeKey) then
        return nil, 'must be a time in range'
    end
    return v
end

CHECK.color = function(f, v)
    if v == nil then
        return f.default
    end
    if type(v) ~= 'string' or not v:match('^#%x%x%x%x%x%x$') then
        return nil, 'must be a #rrggbb colour'
    end
    return v:lower()
end

--- The answer to an input dialog, checked against its fields: a list of
--- values (nil for an empty optional field), or nil and a reason. A
--- disabled field keeps its default whatever was sent.
function FSXSpec.values(fields, choices, values)
    if type(values) ~= 'table' then
        return nil, 'values must be a list'
    end
    for k in pairs(values) do
        if math.type(k) ~= 'integer' or k < 1 or k > #fields then
            return nil, 'values must have one entry per field'
        end
    end
    local out = {}
    for i, f in ipairs(fields) do
        local v = values[i]
        if f.disabled then
            v = f.default
        end
        local clean, why = CHECK[f.type](f, v, choices and choices[i])
        if why then
            return nil, ('field %d %s'):format(i, why)
        end
        out[i] = clean
    end
    return out
end

-- ------------------------------------------------------------ alert

--- An alert dialog, checked: `{ header, content, centered, cancel,
--- labels = { confirm, cancel }, size?, timeout?, colour?, place? }`, or nil and a reason. It needs a
--- header or content; content keeps its line breaks.
function FSXSpec.alert(spec)
    if type(spec) ~= 'table' then
        return nil, 'spec must be a table'
    end
    local content = FSXText.block(spec.content, 2000)
    content = content and content:match('^%s*(.-)%s*$')
    local out = {
        header = label(spec.header, 64) or '',
        content = content ~= '' and content or nil,
        centered = spec.centered == true,
        cancel = spec.cancel == true,
        size = FSXText.size(spec.size),
        timeout = int(spec.timeout) and math.max(1000, math.min(600000, int(spec.timeout))) or nil,
    }
    FSXText.look(out, spec)
    if out.header == '' and not out.content then
        return nil, 'an alert needs a header or content'
    end
    local labels = type(spec.labels) == 'table' and spec.labels or {}
    out.labels = { confirm = label(labels.confirm, 32) or 'Confirm', cancel = label(labels.cancel, 32) or 'Cancel' }
    return out
end
