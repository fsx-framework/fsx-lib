# Screens

Notifications, prompts, menus, forms, progress bars and skill checks. All of them are on one page and share one look.

| Screen | Client | Server |
|---|---|---|
| [Notifications](#notifications) | `toast`, `hideToast` | `toast`, `FSXUI.notify` |
| [Progress](#progress) | `progress`, `progressCircle` | `FSXUI.progress`, `FSXUI.progressCircle` |
| [Key prompt](#key-prompt) | `showTextUI` | |
| [Forms](#forms) | `inputDialog` | `FSXUI.inputDialog` |
| [Questions](#questions) | `alertDialog` | `FSXUI.alertDialog`, `confirm` |
| [Context menu](#context-menu) | `registerContext`, `showContext` | |
| [List menu](#list-menu) | `registerMenu`, `showMenu` | |
| [Server menu](#server-menus-and-confirmations) | | `menu` |
| [Radial menu](#radial-menu) | `addRadialItem`, `registerRadial` | |
| [Skill check](#skill-check) | `skillCheck` | `FSXBase.skill` |

Client functions are exports: `exports.fsx_lib:toast(...)`. [From the server](#from-the-server) covers the server's.

**Look.** The owner sets colours, positions and sizes in [settings.cfg](configuration.md). A script can also choose them for one call, in the table that opens the screen:

- `colour = '#2f80ed'` wins over the owner's colour.
- `place = 'br 90 80 1'` counts only when the owner set no position for that item. The form is the same as [in the settings](configuration.md#positions).

**Walking away.** Menus, forms and questions close when the player gets too far from where they were opened, 5 metres unless the owner sets [another distance](configuration.md#features).

- `distance = 3` in the table that opens or registers the screen sets it for that screen. `distance = 0` keeps it open anywhere, such as an emote menu.
- A question answers `'cancel'` and a form `nil`. `onExit` of a context menu runs. `onClose` of a list menu gets `'Distance'`.
- In a vehicle, the screen stays open while the player sits in it.
- This happens on the player's computer. Check on the server that the player is near enough before it gives or sells something.

**Icons** are names from [this list](style.md#icons), or Font Awesome names such as `'fas fa-car'`. `iconColor` is `#rrggbb`, and `iconAnimation` is `spin`, `pulse`, `bounce` or `shake`.

## Notifications

```lua
-- server
exports.fsx_lib:toast(source, 'Saved.')
exports.fsx_lib:toast(source, { title = 'Shop', text = 'Paid 12.50', kind = 'success', duration = 4000 })
TriggerClientEvent('fsx_lib:toast', source, { text = 'Low on space', kind = 'warning' })

-- client
exports.fsx_lib:toast('Copied.')
exports.fsx_lib:notify({ title = 'Bank', description = 'Paid 50', type = 'success', icon = 'money', position = 'bottom-left' })
```

A toast is a string or a table:

| Field | Meaning |
|---|---|
| `text` (or `description`) | The message, plain text up to 240 bytes. Required |
| `title` | A bold first line |
| `kind` (or `type`) | `info` (default), `success`, `warning` or `error`. Each has its own glyph and sound |
| `icon` | An [icon name](style.md#icons) in place of the kind's glyph |
| `iconColor`, `iconAnimation` | `#rrggbb`, and `spin`, `pulse`, `bounce` or `shake` |
| `colour` | `#rrggbb` of the line at its side |
| `showTime` | `true` or `false`: a bar with the time left. Default: the owner's setting |
| `duration` | Milliseconds, clamped to 1500-15000 |
| `position` | `top-right`, `top-left`, `top-center`, `bottom-right`, `bottom-left`, `bottom-center`, `center-right` or `center-left`. Default: the player's setting |
| `sound` | `false` for silence, `true` to play one, or `{ name, set }` of the game's own sounds. Default: the player's setting |
| `id` | A word. A toast with the ID of a shown one replaces it |

- The same toast again (same kind, title, text and icon, no ID) groups with the shown one: it shows a ×2 badge and its time starts again.
- The server export returns `true`, or `false, 'INVALID_ARGUMENT'` for an absent player, a broadcast (`-1`) or missing text. The client exports `toast` and `notify` return `true` or `false`.
- Toasts never take focus.
- `exports.fsx_lib:hideToast(id)` takes one away. From the server: `FSXUI.hideNotify(source, id)`.

## Progress

```lua
-- client, in a thread (an event handler, a command or CreateThread)
local done = exports.fsx_lib:progress({
    label = 'Drinking water',
    duration = 5000,
    canCancel = true,
    disable = { move = true, car = true, combat = true },
    anim = { dict = 'mp_player_intdrink', clip = 'loop_bottle', flag = 49 },
    prop = { model = 'prop_ld_flow_bottle', bone = 18905, pos = vec3(0.12, 0.03, 0.03), rot = vec3(-90.0, 0.0, 0.0) },
})
if done then
    TriggerServerEvent('myscript:drank')
end

exports.fsx_lib:progressCircle({ label = 'Searching', duration = 4000, position = 'middle', anim = { scenario = 'PROP_HUMAN_BUM_BIN' } })

exports.fsx_lib:progressAsync({ label = 'Repairing', duration = 8000, canCancel = true }, function(completed) end)
exports.fsx_lib:cancelProgress()   -- true when one was running
exports.fsx_lib:isProgressActive() -- true or false
```

| Export | Returns |
|---|---|
| `progress(spec)` | Waits. `true` when it completed, `false` when cancelled. `false, reason` when it never started: `INVALID_ARGUMENT`, `BUSY` (one is running) or `DEAD` |
| `progressBar(spec)`, `progressCircle(spec)` | The same as a bar or as a circle (`progress` uses `spec.style`, `'bar'` or `'circle'`) |
| `progressAsync(spec, onDone)` | `true` at once, or `false, reason`. `onDone(completed)` is called at the end |
| `cancelProgress()`, `isProgressActive()` | `true` or `false` |

| Spec field | Meaning |
|---|---|
| `duration` | Milliseconds, required. Clamped to 100-600000 |
| `label` | Up to 64 bytes |
| `canCancel` | The cancel key (`X` by default) ends it as cancelled |
| `useWhileDead` | Runs and starts while the player is dead. Otherwise death cancels it |
| `position` | `'bottom'` (default) or `'middle'` |
| `disable` | `{ move, sprint, car, combat, mouse }`: controls held off every frame while it runs |
| `cancelWhen` | `{ ragdoll, falling, swimming, cuffed, vehicle, moved = metres }`: ends as cancelled when one of these happens |
| `anim` | `{ dict, clip, flag? = 49, blendIn?, blendOut?, playbackRate?, duration?, lock? = { x, y, z } }` or `{ scenario, playEnter? }`. With `duration` it plays once for that long |
| `prop` | `{ model, bone? = 60309, pos?, rot?, order? = 0 to 5 }` or a list of up to 3. `pos` and `rot` are vectors or `{ x, y, z }` |
| `shareProps` | `false`: only the player sees the prop |
| `showWeapon` | `true`: the drawn weapon stays in the hand. Otherwise it is out of sight while `anim` or `prop` plays |

- One action runs at a time.
- Assets load first, for at most `progress.assetMs` each. A missing dictionary or model is skipped, and the bar runs anyway.
- An action ends on completion, the cancel key, `cancelProgress()`, death, the calling resource stopping or fsx_lib stopping. The animation, the props and the held controls end with it.
- Props longer than 3 metres are shown to the player only.

## Key prompt

```lua
exports.fsx_lib:showTextUI('[E] Open the locker', { position = 'left-center', icon = 'lock' })
local open, text = exports.fsx_lib:isTextUIOpen() -- true, 'Open the locker'
exports.fsx_lib:hideTextUI()
```

- A leading `[KEY]` becomes the key cap. `options.key` sets the cap directly.
- The text is up to 240 bytes.
- `position` or `place` moves it. `position` is `right-center` (default), `left-center`, `top-center` or `bottom-center`. `icon` is a glyph name, with `iconColor` and `iconAnimation`.
- It can be called in a loop. The same text is sent once.
- It never takes focus, and it hides when the resource that showed it stops.

## Forms

```lua
local values = exports.fsx_lib:inputDialog('Register vehicle', {
    { type = 'input', label = 'Plate', required = true, minLength = 2, maxLength = 8, placeholder = 'FSX 001' },
    { type = 'number', label = 'Price', min = 1, max = 100000, precision = 2, icon = 'money' },
    { type = 'select', label = 'Colour', options = { { value = 'red', label = 'Red' }, 'blue' }, default = 'blue' },
    { type = 'multi-select', label = 'Extras', options = { 'tint', 'spoiler', 'horn' }, maxSelected = 2 },
    { type = 'textarea', label = 'Notes', description = 'Shown to the buyer' },
    { type = 'checkbox', label = 'Insured', checked = true },
    { type = 'date', label = 'Valid from', min = '2026-01-01', max = '2026-12-31' },
    { type = 'slider', label = 'Fuel', min = 0, max = 100, step = 5, default = 50 },
    { type = 'color', label = 'Paint', default = '#cb0219' },
    { type = 'time', label = 'Pick-up', min = '08:00', max = '20:00', step = 15 },
    { type = 'date-range', label = 'Days' },
    'Owner', -- a plain string is a text input with that label
}, { allowCancel = true })
if not values then return end -- cancelled or closed
local plate, price = values[1], values[2]
```

`inputDialog(title, fields, { allowCancel? = true, labels? = { confirm, cancel }, size?, distance?, colour?, place? })` waits and returns one value per field, or `nil` when the player cancelled or the dialog was closed. `closeInputDialog()` closes it. `size` is `s`, `m`, `l` or `xl`; `xl` has two columns.

| Type | Settings | Value |
|---|---|---|
| `input` | `minLength`, `maxLength` (characters, default 0 and 255), `password`, `default` | Trimmed text, or `nil` when empty |
| `textarea` | `minLength`, `maxLength` (default 1000), `default` | Trimmed text with its line breaks, or `nil` |
| `number` | `min`, `max`, `precision` (0-4 decimals, default 0), `default` | A number (an integer for precision 0), or `nil` |
| `slider` | `min` (0), `max` (100), `step` (1), `default` | A number on the step |
| `select` | `options` (strings, integers or `{ value, label }`, up to 200), `default`, `searchable` (the player types to find one) | One option's value, or `nil` |
| `multi-select` | `options`, `maxSelected`, `default` (a list) | A list of option values |
| `checkbox` | `checked` or `default` | `true` or `false`. `required` means it must be ticked |
| `date` | `min`, `max`, `default` (`YYYY-MM-DD`) | `YYYY-MM-DD`, or `nil` |
| `date-range` | `min`, `max`, `default` (`{ from, to }`) | `{ from, to }`, or `nil` |
| `time` | `min`, `max`, `default` (`HH:MM`), `step` (1-30 minutes, default 5) | `HH:MM` on the 24-hour clock, or `nil` |
| `color` | `default` (`#rrggbb`) | `#rrggbb` in lower case |

- Every field takes `label` (required), `description`, `placeholder`, `icon`, `iconColor`, `required` and `disabled`. A disabled field always returns its default.
- **Validation:** the page shows each field's problem in words once the player has touched it or tried to submit.
- **Keyboard:** Enter submits (Ctrl+Enter in a text area), Escape cancels when `allowCancel` is not false, and Tab stays inside the dialog.
- One dialog is open at a time. A second one returns `nil` at once. Death or your resource stopping closes it.

## Questions

```lua
local choice = exports.fsx_lib:alertDialog({
    header = 'Sell your car?',
    content = 'You get 4,000.\nThis cannot be undone.',
    centered = true,
    cancel = true,
    labels = { confirm = 'Sell', cancel = 'Keep' },
})
if choice == 'confirm' then ... end
```

- `alertDialog(spec)` waits and returns `'confirm'` or `'cancel'`.
- `size` is `s`, `m`, `l` or `xl`. With `timeout` (ms) it closes by itself and returns `'cancel', 'timeout'`.
- It needs a `header` or `content`. Content is plain text that keeps its line breaks, up to 2000 bytes.
- Without `cancel = true` it has only a confirm button, and Escape does nothing.
- A closed alert (`closeAlertDialog()`, death, your resource stopping) returns `'cancel'`.

## Context menu

```lua
exports.fsx_lib:registerContext({
    {
        id = 'garage',
        title = 'Garage',
        options = {
            { title = 'Vehicles', description = 'Your stored cars', icon = 'car', menu = 'garage_cars' },
            { title = 'Fuel 40 %', icon = 'fuel', iconColor = '#e0762b', progress = 40, readOnly = true },
            { title = 'Locked bay', disabled = true },
        },
    },
    {
        id = 'garage_cars',
        title = 'Vehicles',
        menu = 'garage', -- the parent: a back button
        onExit = function() end,
        options = {
            {
                title = 'Sedan',
                metadata = { Plate = 'FSX 001', Fuel = '40 %' },
                args = { plate = 'FSX 001' },
                onSelect = function(args) end,
                serverEvent = 'garage:takeOut', -- raised with args
            },
        },
    },
})
exports.fsx_lib:showContext('garage')
```

| Export | Meaning |
|---|---|
| `registerContext(menu or list)` | Register one or more menus. Registering an ID again replaces it. Returns `true`, or `false, reason` |
| `showContext(id)`, `hideContext(runOnExit?)` | Show or hide. `true` or `false` |
| `getOpenContextMenu()` | The shown menu's ID, or `nil` |

- **Menu fields:** `id`, `title`, `menu` (the parent, for the back button), `canClose` (default true), `distance`, `onExit`, `onBack`, and `options`. `options` is a list of up to 200, or a map of title = option shown in title order.
- **Option fields:**
  - `title` (required), `description` (line breaks kept), `icon`, `iconColor` (`#rrggbb`), `iconAnimation`, `progress` (0-100) and `progressColour`;
  - `image`: a picture beside the option, `nui://<package>/<file>` or an `https` address;
  - `arrow`, `disabled` (skipped) and `readOnly` (can be looked at, not chosen);
  - `metadata`: a string, a list, or a map of label = value, with `{ label, value, progress, progressColour }` rows. It is shown beside the option on hover or focus;
  - `menu`: opens that menu;
  - `onSelect(args)`, `event` and `serverEvent`, raised with `args`.
- **Behaviour:**
  - Choosing an action closes the menu first.
  - Functions and `args` stay in the client script. The page only sees labels.
  - Menus belong to the resource that registered them and are dropped when it stops.
- **Keyboard and pointer:**
  - Arrow keys, Home and End move. Enter, Space or → choose.
  - ← or Backspace goes back. Escape closes.
  - The menu takes the mouse and keyboard while shown.

## List menu

```lua
exports.fsx_lib:registerMenu({
    id = 'clothes',
    title = 'Clothes',
    position = 'top-right', -- top-left (default), top-right, bottom-left, bottom-right
    options = {
        { label = 'Hat', icon = 'shirt', values = { 'Cap', { label = 'Beanie', description = 'Warm' } }, defaultIndex = 1, args = { slot = 'hat' } },
        { label = 'Glasses', checked = false },
        { label = 'Done', description = 'Save the outfit' },
    },
    onSelected = function(selected, secondary, args) end, -- the highlight moved
    onSideScroll = function(selected, scrollIndex, args) end,
    onCheck = function(selected, checked, args) end,
    onClose = function(keyPressed) end, -- 'Escape', 'Backspace', or 'Distance' when the player walked away
}, function(selected, scrollIndex, args, checked)
    -- an option was chosen
end)
exports.fsx_lib:showMenu('clothes')
```

- **Exports:** `registerMenu(menu, cb)`, `showMenu(id, startIndex?)`, `hideMenu(runOnClose?)`, `getOpenMenu()` and `setMenuOptions(id, options, index?)`. `setMenuOptions` replaces one option or all of them, and redraws a shown menu.
- **Option fields:** `label`, `description`, `icon`, `iconColor`, `iconAnimation`, `progress`, `progressColour`, `values` (scrolled with ← →), `defaultIndex`, `checked` (a checkbox), `close` (default true: choosing closes the menu) and `args`.
- **Keyboard:**
  - ↑ ↓ Home End move, and ← → scroll.
  - Enter or Space ticks a checkbox or chooses.
  - Escape or Backspace closes, unless `canClose = false`.
- Indexes are 1-based. The menu takes the keyboard only, so the cursor stays hidden. With `walk = true` the player can walk while it is open, up to its `distance`.

## Radial menu

```lua
-- always there
exports.fsx_lib:addRadialItem({ id = 'emotes', label = 'Emotes', icon = 'user', menu = 'emote_ring' })
exports.fsx_lib:registerRadial({ id = 'emote_ring', items = {
    { label = 'Wave', onSelect = function(currentMenu, index) ExecuteCommand('e wave') end },
    { label = 'Sit', event = 'emotes:sit' },
} })

-- contextual: asked each time the menu opens
exports.fsx_lib:addRadialItem({
    id = 'shop', label = 'Shop', icon = 'cart', event = 'shops:open', args = 'pier',
    canInteract = function() return #(GetEntityCoords(PlayerPedId()) - PIER) < 3.0 end,
})
-- or added and removed as the player enters and leaves a place
exports.fsx_lib:removeRadialItem('shop')
```

| Export | Meaning |
|---|---|
| `addRadialItem(item or list, ring?)` | Add to the first ring, or to the one with that ID. Each item needs an `id`. The same ID replaces |
| `removeRadialItem(id, ring?)`, `clearRadialItems()` | Remove one or all |
| `registerRadial({ id, items })` | A ring that an item's `menu` opens |
| `showRadial(id?)`, `hideRadial()`, `isRadialOpen()`, `getCurrentRadialId()` | Open, close and read |
| `disableRadial(true or false)` | Turn the key off or on |

- **Opening:** players open the radial menu with `F1` (`radial.key`). They can rebind it in the game's key bindings, under FiveM. The same key closes it.
- **When it does not open:** while the player is dead, in the pause menu, or while another screen has NUI focus.
- **Item fields:** `label` (required), `icon`, `iconColor`, `iconAnimation`, `menu`, `keepOpen`, `canInteract()`, `onSelect(currentMenuId, index)`, `event`, `serverEvent` and `args`.
- **Behaviour:**
  - Choosing closes the menu unless `keepOpen` is set.
  - More than eight items page with a More slot.
  - The pointer picks the slot it points at, and the hub goes back or closes.
- **Ownership:** items and rings are dropped when the resource that added them stops.

## Skill check

```lua
local ok = exports.fsx_lib:skillCheck({ 'easy', 'medium', { areaSize = 30, speedMultiplier = 2 } }, { 'w', 'a', 's', 'd' })
```

- `skillCheck(difficulty, keys?, { colour?, place? })` waits and returns `true` when every stage was hit.
- **Difficulty:** `'easy'`, `'medium'`, `'hard'` or `{ areaSize = degrees (5-180), speedMultiplier (0.25-5) }`. A list gives up to 10 stages.
- **Keys:** single letters or digits (default `{ 'e' }`). Each stage asks for one of them.
- **How it is played:** a marker sweeps once round a ring, and the player presses the key while it is in the coloured zone.
- **It fails** on a press too early or too late, the wrong key, the marker passing the zone, Escape, `cancelSkillCheck()`, death or your resource stopping.
- `isSkillCheckActive()` tells whether one is running. A skill check takes the keyboard only.

## Clipboard

```lua
exports.fsx_lib:setClipboard('vec3(25.70, -1347.30, 29.50)') -- true or false
```

Up to 60,000 bytes.

## Zone tool

`/zone box`, `/zone sphere` or `/zone poly` draws a zone in the world and copies its code. Allow it for your admins:

```cfg
add_ace group.admin command.zone allow
```

Look at a place and press E. The keys for size, height and turning are at the bottom right. Enter copies the zone, Backspace closes. [Settings](configuration.md#features) change what it copies, rename the command or turn it off.

## Player UI settings

Players can choose where notifications appear and whether they play a sound. The choice stays on their computer. The server's defaults are [settings](configuration.md#notifications). A settings menu of your own reads and changes them like this:

```lua
exports.fsx_lib:getUISettings()                               -- { toastPosition = 'top-center', sound = true }
exports.fsx_lib:setUISettings({ toastPosition = 'bottom-left', sound = false })
```

`setUISettings` returns the new settings, or `false, reason` for a value that is not valid.

## From the server

Load the module in your resource and call it from a thread:

```lua
-- fxmanifest.lua
dependency 'fsx_lib'
server_script '@fsx_lib/modules/ui/server.lua'
```

```lua
RegisterNetEvent('mechanic:repair', function()
    local src = source
    local done, why = FSXUI.progress(src, { label = 'Repairing', duration = 8000, canCancel = true, anim = { scenario = 'PROP_HUMAN_BUM_BIN' } })
    if not done then return end -- why: cancelled, timeout, dropped, BUSY, DEAD, INVALID_REPLY ...

    local values = FSXUI.inputDialog(src, 'Invoice', {
        { type = 'number', label = 'Amount', min = 1, max = 5000, required = true },
        { type = 'select', label = 'Reason', options = { 'parts', 'labour' }, required = true },
    }, { timeout = 60000 })
    if not values then return end

    if FSXUI.alertDialog(src, { header = 'Send the invoice?', content = ('%d for %s'):format(values[1], values[2]), cancel = true }) == 'confirm' then
        FSXUI.notify(src, { text = 'Invoice sent.', kind = 'success' })
    end
end)
```

| Function | Returns |
|---|---|
| `FSXUI.notify(source, toast)` | `true`, or `nil, 'INVALID_ARGUMENT'`. Does not wait |
| `FSXUI.hideNotify(source, id)` | `true`, or `nil, 'INVALID_ARGUMENT'` |
| `FSXUI.progress(source, spec)`, `FSXUI.progressCircle(source, spec)` | `true`, or `false, reason` |
| `FSXUI.inputDialog(source, title, fields, { allowCancel?, labels?, timeout?, size?, colour?, place? })` | The values, or `nil, reason` |
| `FSXUI.alertDialog(source, spec)` (`spec.timeout` too) | `'confirm'` or `'cancel'`, or `nil, reason` |

- **Answers:** the server checks a form's values against its fields, and a progress action against its duration. An answer that does not fit gives `INVALID_REPLY`.
- **Timeouts:** a dialog times out after `timeout` ms (default 120000, 5000 to 600000). A progress action times out at its duration plus 5 s. A timeout closes the screen on the client.
- **Other reasons:** the player dropping gives `dropped`, and your resource stopping ends its requests.
- **Before you act on an answer,** check that the player may still do it.
- **fsx_lib exports the same calls:** `exports.fsx_lib:progress(source, spec)`, `progressCircle`, `inputDialog` and `alertDialog`, and `notify` as another name for `toast`. Call them from a thread too. They return `false` and the reason where the module returns `nil` and the reason. With the module, requests also end when your resource stops.

## Server menus and confirmations

```lua
exports.fsx_lib:menu(source, {
    title = 'Garage',
    timeout = 20000,
    items = {
        { label = 'Take out', value = 'take', description = 'Sedan, plate FSX 001' },
        { label = 'Store', value = 'store' },
        { label = 'Sell', value = 'sell', disabled = true },
    },
}, function(value, reason)
    if value == nil then return end -- reason: timeout, cancelled, dropped or stopped
    -- check here that the player may still do it
end)

exports.fsx_lib:confirm(source, { title = 'Sell car?', text = 'You get 4,000.', confirmLabel = 'Sell', tone = 'danger' },
    function(confirmed, reason) end) -- true, or false with declined, timeout, cancelled, dropped or stopped
```

- **Values.** A value is a word (letters, digits, `_ . : -`, up to 64 bytes) or a 32-bit integer. Your callback gets one of the values you offered.
- **Return values.** Both exports return the menu ID, or `false` and one of:
  - `INVALID_ARGUMENT`
  - `BUSY`: the player already has a menu open
  - `UNAVAILABLE`
- **Cancelling.** `exports.fsx_lib:cancel(id)` closes a menu your resource opened, without a callback. A menu also closes when the resource that opened it stops.
- **Focus.** fsx_lib takes keyboard and mouse focus only while a menu is open. It releases focus on an answer, on Escape, on timeout, when the player dies and when fsx_lib stops.
