# Modules

A module is a file your package loads from `fsx_lib`. It runs inside your package and uses your package's core rights.

New here? Start with [your first package](first-package.md).

## Load order

Load only what you use, in this order. On the server, after `@fsx_core/server/sdk.lua`:

| Order | File | Needs | Core rights (`fsx_grants`) |
|---|---|---|---|
| 1 | `@fsx_lib/modules/ui/server.lua` | | |
| 2 | `@fsx_lib/modules/base/shared.lua` | | |
| 3 | `@fsx_lib/modules/base/server.lua` | ui, base/shared | `profile.read`; `groups.read` for `member` and `onDuty` |
| 4 | `@fsx_lib/modules/calls/server.lua` | | `operation.read`, `operation.resolve` |
| 5 | `@fsx_lib/modules/items/server.lua` | calls | `profile.read`, `inventory.read`; `inventory.take` and `inventory.grant` as used |
| 6 | `@fsx_lib/modules/levels/server.lua` | base, calls | `data.read`, `data.write` |
| 7 | `@fsx_lib/modules/pay/server.lua` | base, calls; levels for level bonuses | `money.pay` |
| 8 | `@fsx_lib/modules/workvehicles/server.lua` | base, calls | `money.charge`, `money.pay` |
| 9 | `@fsx_lib/modules/routes/server.lua` | ui, base; pay, levels and workvehicles when used | |

On the client, after `@fsx_core/client/sdk.lua` and `@fsx_core/client/lib.lua`:

| Order | File | Needs |
|---|---|---|
| 1 | `@fsx_lib/modules/base/shared.lua` | |
| 2 | `@fsx_lib/modules/base/client.lua` | base/shared |
| 3 | `@fsx_lib/modules/points/client.lua` | base/shared |
| 4 | `@fsx_lib/modules/routes/client.lua` | base/client |

[`keys`](#keys), [`controls`](#controls), [`tools`](#tools), [`zones`](#zones), [`scaleform`](#scaleform) and [`dui`](#dui) need nothing before them. They work in any resource, also one that does not use the core.

**Threads.** A function that asks the core or the player waits for the answer. Call it in a thread: an event handler, a command, an `offer` or `CreateThread`.

**Results.** Functions return a value, or `nil` and a [code](troubleshooting.md#codes).

**Amounts** are in cents: `1250` is $12.50.

## base

### On the server: `FSXBase`

| Function | Result |
|---|---|
| `offer(name, fn, exclusive?)` | Lets your client call `fn(src, args)`. With `exclusive`, one runs at a time per player and a second gets `BUSY` |
| `busy(src)` | Whether an exclusive request of this player is running |
| `tell(src, key, vars?, kind?)` | Shows the text `notice.<key>` as a notification |
| `refuse(src, code, vars?)` | Tells the player why not, and returns the refusal for an `offer` |
| `send(src, kind, payload)` | Sends a message to your client on one player, as the event `<package>:<kind>` |
| `text(key, vars?)` | A text from your locales, else the library's |
| `money(cents)` | `"$12.50"`. Set `Config.money = { symbol, digits }` for another currency |
| `character(src)` | The character ID and the actor for core calls, or `nil` |
| `position(src)` | Where the player is, as the server sees it |
| `reach(src, point)` | Metres from the player to a point |
| `near(src, point, range)` | Whether the player stands within `range` |
| `entity(netId, entityType?)` | The entity of a network ID (1 person, 2 vehicle, 3 object), or `nil` |
| `entityReach(src, entity)` | Metres from the player to an entity in the same bucket |
| `vehicleOf(src)` | The vehicle the player sits in, and whether they drive it |
| `member(src, groups, minGrade?, duty?)` | Whether the player is in one of the groups, and on duty in it as their primary job when `duty` is true |
| `onDuty(groups)` | How many players are on duty in those groups |
| `alert(service, data, kind?, src?)` | Tells dispatch scripts: `data = { x, y, z, text, code? }`. See [Events for other scripts](#events-for-other-scripts) |
| `skill(src, difficulty, keys?, minStageMs?, timeoutMs?)` | Whether the player passed a skill check. The client needs `handleSkill` |
| `keep(...)` | For the SDK's `on` and `register`: stops it with the package |

### On the client: `FSXBase`

| Function | Result |
|---|---|
| `call(name, args?, timeoutMs?)` | Calls what the server offered. The answer, or `nil` and `{ code, message? }` |
| `toast(text, kind?)` | A notification |
| `text(key, vars?)` | The text `client.<key>` |
| `handleSkill(anim?)` | Answers the server's skill checks, playing `anim = { dict, clip, flag? }` meanwhile |

### On both sides: `FSXKit`

| Function | Result |
|---|---|
| `int(v)`, `num(v)`, `point(v)` | A checked integer, number or `{ x, y, z, h? }`, or `nil`. For values from a client |
| `key(v, max?)` | A checked item ID or reason: 1 to 48 of `a-z 0-9 . _ -` |
| `distance(a, b)`, `flat(a, b)` | Metres between two points; `flat` ignores height |
| `clamp(v, lo, hi)`, `copy(t)`, `joaat(text)` | A number in range, a copy of a plain table, a model hash |
| `money(cents, digits?, symbol?)`, `clock(ms)` | `"$12.50"`, `"$1,200"`, `"4:05"` |
| `pick(list, roll)` | A weighted pick from `{ { weight = 3, ... }, ... }`, with `roll` from 0 to 1 |
| `window(spanMs)` | Counts amounts over a time: `sum(key)`, `add(key, n)`, `cancel(handle)`, `fits(key, n, cap)` |
| `cooldowns()` | `left(key)`, `start(key, ms)`, `clear(key)` |
| `text(key, vars?)` | A text by its full key |
| `marker(kind, mine?)`, `markerColour(alpha)`, `markerZ(marker, z)` | Client: the owner's marker look, for a marker you draw yourself |
| `needs(module, global, file)` | Stops with a clear message when a module is not loaded |

## points

A place in the world with a marker and a "press E" prompt.

```lua
FSXPoints.key('E', 'Use a shop')
local remove = FSXPoints.add({ coords = vec3(25.7, -1347.3, 29.5), label = 'Open the shop', use = openShop })
```

| Function | Result |
|---|---|
| `FSXPoints.key(key, label)` | Sets the key, once at start. Players can change it in the game's settings |
| `FSXPoints.add(point)` | Adds a place and returns the function that removes it |
| `FSXPoints.clear()` | Removes every place of your package |
| `FSXPoints.current()`, `FSXPoints.use()` | The place the player can use now; uses it, as the key does |

| Field of a point | Meaning |
|---|---|
| `coords`, `label`, `use(point)` | Where, the text of the prompt (or a function that returns it), and what happens |
| `radius` | Metres in which it can be used. Default 1.6 |
| `draw` | Metres from which the marker shows. Default 12 |
| `visible(point)` | Return `false` to hide it for now |
| `marker` | `false` for none, or `{ type?, width?, height? }` |
| `icon` | The picture beside the prompt, such as `lock`. A pin without it |
| `data` | Anything of yours |

- When two places overlap, only the nearest shows its prompt.
- `FSXPoints.look = { type?, width?, height?, colour? = { r, g, b, alpha }, rotate? }` changes every marker of your package. Otherwise [the owner's settings](configuration.md#markers) count.
- On the server, check the distance with `FSXBase.near`.

## calls

Changes to money, items or data.

```lua
local ok, result = FSXCalls.call('money', 'charge', actor, { kind = 'bank', amount = '500', reason = 'shop.buy' })
```

| Function | Result |
|---|---|
| `FSXCalls.call(area, name, actor, input, what?)` | Runs `FSX.<area>.<name>` as one change: `true` and the result, or `nil` and a code. `what` names it in the log |
| `FSXCalls.world(area, name, input, what?)` | The same for a change that belongs to no player |
| `FSXCalls.commit(actor, send, what?)` | `true` and the receipt for your own `send(operationId)` |
| `FSXCalls.run(actor, send, what?)` | The receipt itself |
| `FSXCalls.sleep(ms)` | Waits, in a thread |

If the answer gets lost, `FSXCalls` asks the core again with the same operation ID, so the change is not applied twice. If there is still no answer, the code is `OUTCOME_UNKNOWN` and the server log has the ID. Do not repeat the change.

## items

```lua
local actor = FSX.actor(source)
local ok, code = FSXItems.take(actor, 'bread', 2, 'cook')       -- both, or none
local ok, code, taken = FSXItems.takeAll(actor, { bread = 1, ham = 2 }, 'cook')
if not ok and taken and code ~= 'OUTCOME_UNKNOWN' then FSXItems.giveBack(actor, taken, 'cook-refund') end
FSXItems.grant(actor, 'sandwich', 1, 'cook')
```

| Function | Result |
|---|---|
| `FSXItems.list(actor)` | Every stack in the bag, and the bag's version |
| `FSXItems.count(items, itemId)` | How many a listing has |
| `FSXItems.holds(actor, needs)` | `true` when all of `{ [itemId] = quantity }` are there, else `nil` and the first missing one |
| `FSXItems.fits(actor, itemId, quantity)` | Whether that fits now. The core decides when you grant |
| `FSXItems.take(actor, itemId, quantity, reason)` | Takes from any slot: all, or nothing |
| `FSXItems.takeAll(actor, needs, reason)` | Takes several items. On a failure, the third result is what was taken before it |
| `FSXItems.grant(actor, itemId, quantity, reason, metadata?)` | Gives an item. Needs a `grant_items_per_hour` budget |
| `FSXItems.giveBack(actor, items, reason)` | Returns what you took. Needs a budget for each item |

## levels

Experience and levels per skill, stored with the character in your package's own data.

```lua
FSXLevels.steps = { 0, 100, 250, 500 } -- experience that level 1, 2, 3 and 4 need
local xp, level = FSXLevels.add(source, 'cooking', 10)
```

| Function | Result |
|---|---|
| `FSXLevels.add(src, skill, n)` | Adds experience. The new total and level |
| `FSXLevels.get(src, skill)` | Experience and level |
| `FSXLevels.all(src)` | `{ [skill] = { xp, level, next? } }` |
| `FSXLevels.level(xp)` | The level, and the experience the next one needs |

## pay

Pays for work, with limits per hour and per player.

```lua
FSXPay.define('fishing', { budgetPerHour = 500000, playerPerHour = 60000, maxPay = 5000, levelBonus = 0.05 })
local paid, code = FSXPay.pay(source, 'fishing', 1200)
```

| Function | Result |
|---|---|
| `FSXPay.define(id, limits)` | Sets the limits of one kind of work: `true`, or `nil` and why |
| `FSXPay.pay(src, id, amount)` | Pays up to `amount`. What was paid, or `nil` and a code |
| `FSXPay.left(id, src?)` | What can still be paid this hour: to everyone, and to this player |

| Limit | Default | Meaning |
|---|---|---|
| `budgetPerHour` | 2000000 | For all players together |
| `playerPerHour` | 250000 | For one character |
| `maxPay` | none | For one payment |
| `levelBonus` | 0 | Extra share for each level above the first. `0.05` is 5 % |

The pay goes to the `bank` account. `FSXPay.kind` names another account of [your core's configuration](https://github.com/fsx-framework/fsx-core/blob/main/docs/configuration.md). The package's budget in the core applies on top.

## work vehicles

Lends a vehicle against a deposit.

```lua
local lent, code = FSXWorkVehicles.lend(source, { model = 'mule', at = { x = 0.0, y = 0.0, z = 70.0, h = 90.0 }, deposit = 50000 })
local refund, code = FSXWorkVehicles.giveBack(source, returnSpot)
```

| Function | Result |
|---|---|
| `FSXWorkVehicles.lend(src, spec)` | `spec = { model, at, deposit?, plate?, trailer? = { model, at } }`. Its record, or `nil` and a code |
| `FSXWorkVehicles.giveBack(src, at)` | Takes it back near `at`. The deposit paid back, or `nil` and a code |
| `FSXWorkVehicles.of(src)` | The record `{ entity, netId, trailer?, trailerNetId?, deposit, model, plate, fuel, characterId }`, or `nil` |
| `FSXWorkVehicles.forget(src)` | Takes it away and keeps the deposit |
| `FSXWorkVehicles.onReturned(fn)` | Calls `fn(src)` after a return |

- A player has one work vehicle at a time across every package.
- A player who leaves, or whose vehicle is destroyed, loses the deposit. So does a player whose vehicle is out when the package stops.
- `FSXWorkVehicles.defaults` holds `deposit` (50000), `returnRange` (25 m), `clearance` (3 m that must be free), `plate`, `warp` (seat the player in it) and `fuel` (the level for a fuel script, 0 to 100).
- The deposit is paid back with `money.pay`, so the package needs a pay budget of at least the deposit.
- Key and fuel scripts follow it with [events](#events-for-other-scripts).

## routes

Jobs with checkpoints. The server checks distance, speed and order.

```lua
FSXRoutes.define('courier', { label = 'Courier', cooldownMs = 60000, playerPerHour = 150000 })
FSXRoutes.start(source, 'courier', {
    points = { { x = 100.0, y = 0.0, z = 30.0 }, { x = 200.0, y = 0.0, z = 30.0, onFoot = true, nearVehicle = true } },
    vehicle = 'work',
    pay = { perPoint = 2500, completion = 5000 },
})
FSXRoutes.on('ended', function(src, run) print(run.result, run.paid) end)
```

| Function | Result |
|---|---|
| `FSXRoutes.define(id, rules)` | Sets the rules of a route: `true`, or `nil` and why |
| `FSXRoutes.start(src, id, spec)` | Starts it. The run's number, or `nil` and a code |
| `FSXRoutes.stop(src, result?)` | Ends it. `'failed'` pays nothing; `'quit'` and `'stopped'` pay what was earned |
| `FSXRoutes.get(src)` | The player's run, or `nil` |
| `FSXRoutes.cooldownLeft(src, id)` | Milliseconds until the player can start again |
| `FSXRoutes.on(event, fn)` | Calls `fn(src, run)` on `started`, `point` or `ended` |
| Client: `FSXRoutes.quit()`, `FSXRoutes.active()` | Gives the route up; whether one is running |

**Rules** (`define`):

| Rule | Default | Meaning |
|---|---|---|
| `label` | the ID | The name the player reads |
| `runsPerHour` | 12 | Finished runs per character. 0 for no limit |
| `cooldownMs` | 30000 | Between two runs |
| `xpPerRun`, `xpPerPoint` | 10, 0 | Experience for a finished run, with `levels` loaded |
| `route.radius`, `route.footRadius` | 6, 1.5 | Metres that count as "there", driving and on foot |
| `route.slack` | 4 | Extra metres for network delay |
| `route.maxSpeed`, `route.minLegMs` | 70, 1500 | Faster than this (metres per second, milliseconds) is refused |
| `route.strikes` | 4 | Refused arrivals that end the run |
| `route.timeoutMs` | 1200000 | A run without a checkpoint for this long ends |

The limits of [`pay`](#pay) go in the same table.

**Run** (`start`):

| Field | Meaning |
|---|---|
| `points` | 1 to 64 checkpoints |
| `vehicle` | `'work'` (the lent one), `'any'`, or nothing |
| `models` | A list of models that count |
| `pay` | `{ perPoint?, completion? }` |
| `payOnQuit` | `false`: giving up pays nothing |
| `cargo`, `cargoNet`, `cargoRange` | The work vehicle's trailer, or the entity with this network ID, must come along within 20 m |
| `label`, `blip`, `data` | The name, the look on the map, and anything of yours |

**Checkpoint:** `x, y, z`, `radius?`, `label?`, `onFoot?`, `nearVehicle?` (the work vehicle must be close), `cargo?` and `progress? = { label, duration, anim?, prop? }` for something to do there.

**What a listener gets:** `run`, `id`, `index`, `total`, `earned`, `data` and `characterId`, with `reached` for a point. At the end also `result` (`finished`, `quit`, `failed`, `timeout`, `stopped` or `dropped`), `paid` and `code`.

- A checkpoint is where a player stands, about a metre above the ground. Its marker lies on the ground, with [the owner's look](configuration.md#markers).
- `FSXRoutes.look` on the client changes the marker and the blip for your package. `FSXRoutes.reportEveryMs` (750) is how often the client reports.
- A player runs one route at a time across every package.

## options

Settings the owner and the players can change without code.

```lua
-- fxmanifest.lua
fsx_settings 'settings.json'
shared_script 'config.lua'
shared_script '@fsx_lib/modules/options/shared.lua'
files { 'settings.json' }
```

`settings.json` has `{ "label", "groups": [{ "label", "settings": [...] }] }`. Each setting:

| Field | Meaning |
|---|---|
| `key` | Its path in `Config`: `"shop.price"` is `Config.shop.price` |
| `type`, `default`, `label` | Required |
| `help` | A longer explanation |
| `player` | `true`: players may change it for themselves |
| `auto` | `true`: a colour or place may be empty |

| Type | Limits | In `settings.cfg` |
|---|---|---|
| `boolean` | | `"true"` or `"false"` |
| `number` | `min`, `max`, `step`, `integer`, `unit` | `"12.5"` |
| `text` | `max` (up to 200 bytes) | any text |
| `select` | `options`: `{ value, label }` | one of the values |
| `colour` | | `"#2f80ed"` |
| `place` | | `"br 96 92 0.8"` |

The owner writes `setr fsx:<package>:<key> "<value>"`. Your code reads `Config`, which always holds the value that counts.

```lua
FSXOptions.onChange(function(changed) if changed['shop.price'] then refreshPrices() end end)
local price = FSXOptions.get('shop.price')
```

A package with this module also has the export `playerSettings`, through which one settings menu can show every package's settings.

For a settings menu of your own, `FSXOptions.view()` lists what the player may change, and `FSXOptions.choose(key, value)` stores a choice (`nil` for the server's value).

## keys

Keys that every player can change in the game's settings, under Key Bindings > FiveM.

```lua
-- client_script '@fsx_lib/modules/keys/client.lua'
local lock = FSXKeys.add({
    name = 'lock', label = 'Lock the car', key = 'L',
    onPress = function() end, onRelease = function() end,
    onHold = function() end, holdMs = 500,
})
print(lock:text(), lock:isDown())
lock:disable()
lock:enable()
```

| Field | Meaning |
|---|---|
| `name`, `label` | One word, once per package; what the player reads |
| `key`, `mapper` | The default key, and its device: `'keyboard'` (default), `'MOUSE_BUTTON'`, `'PAD_DIGITALBUTTON'` |
| `second` | `{ key, mapper? }`: another default, such as a gamepad button |
| `onPress`, `onRelease`, `onHold` | Functions. `onHold` runs after `holdMs` (500) |
| `when` | A function that says whether a press counts now |
| `cooldown` | Milliseconds between two presses |
| `inMenus`, `inPause` | `true`: it also works in a menu, or in the pause menu |
| `enabled` | `false`: it waits for `enable()` |

`FSXKeys.get(name)` returns a key added before. `FSXKeys.nameOf(command, fallback?)` names the player's key for any mapped command. The owner sets another default with `setr fsx:<package>:key.<name> "K"`.

## controls

Turns the game's own controls off for a while.

```lua
-- client_script '@fsx_lib/modules/controls/client.lua'
local release = FSXControls.hold('move', 'combat')
Wait(3000)
release()
```

- **Groups:** `move`, `sprint`, `jump`, `car`, `combat`, `mouse`, `enter`, `phone` and `pause`. `FSXControls.GROUPS` has their numbers.
- **Single controls:** `hold({ 'move', controls = { 38 } })`.
- **Everything:** `hold({ all = true, except = { 1, 2 } })`. Without `except`, looking around and push to talk stay on.
- A control stays off until its last holder lets go. `FSXControls.active()` says whether anything is off.
- `FSXControls.apply(groups, player)` turns groups off for one frame, in a loop of your own.

## zones

Shapes in the world, for the client and the server.

```lua
-- shared_script '@fsx_lib/modules/zones/shared.lua'
local shop = FSXZones.new({ coords = vec3(25.7, -1347.3, 29.5), size = vec3(10.0, 8.0, 4.0), rotation = 0.0 })
if not shop:has(GetEntityCoords(GetPlayerPed(source))) then return end
```

| Shape | Table |
|---|---|
| Sphere | `{ coords, radius }` |
| Box | `{ coords, size, rotation? }` |
| Polygon | `{ points, thickness? }`: at least 3 points; thickness 4 by default, half above and half below |

| Function | Result |
|---|---|
| `FSXZones.new(table)` | The zone, or `nil` and what is wrong |
| `FSXZones.find(zones, point)` | The first zone of a list that holds the point, and its place in the list |
| `zone:has(point)` | Whether the point is inside |
| `zone:distance(point)` | Metres to its middle |
| `zone:random()` | A random point on its floor |

The [zone tool](ui.md#zone-tool) writes these tables for you. For enter and leave events on the client, use the core's `FSX.client.addBoxZone`, `addSphereZone` and `addPolyZone`. They take the same tables.

## tools

Small helpers for both sides, in `@fsx_lib/modules/tools/shared.lua`.

| For | Functions of `FSXTools` |
|---|---|
| Waiting | `waitFor(fn, ms?, everyMs?)`: waits until `fn` returns something, or `nil, 'timeout'` |
| | `timer(ms, onEnd)`: `:pause()`, `:resume()`, `:restart(ms?)`, `:stop(quiet?)`, `:left()` and `.state`. `onEnd(finished)` runs once |
| Tables | `copy(t)`, `merge(a, b)`, `same(a, b)`, `has(t, value)`, `count(t)`, `keys(t)` |
| | `map(list, fn)` (`nil` leaves an entry out), `shuffle(list)`, `freeze(t)` (nobody can change it) |
| Numbers | `round(n, digits?)`, `clamp(n, lo, hi)`, `lerp(a, b, t)`, `remap(n, a1, a2, b1, b2)`, `group(n, separator?)` (1,234,567) |
| Texts | `trim(s)`, `split(s, separator?)`, `title(s)`, `startsWith(s, part)` |
| | `random(pattern)`: `A` a letter, `1` a digit, `.` either, `^` keeps the next character. `uuid()` |
| Colours | `rgb('#cb0219')` gives `203, 2, 25`; `hex(203, 2, 25)` gives `#cb0219` |
| Places | `coords(value)` reads `"vec3(1, 2, 3)"`, `"1, 2, 3"`, lists and tables. `offset(at, heading, right, forward, up?)` |
| Log | `log(level, ...)`: `error`, `warn`, `info` or `debug`. [The owner chooses](configuration.md#logging) how much shows |

`random` and `uuid` are for names and plates, not for secrets.

On the client, `@fsx_lib/modules/tools/client.lua` after it adds:

| Function | Result |
|---|---|
| `FSXTools.ray(from, to, options?)` | What lies between two points: `{ coords, normal, entity, material }`, or `nil`. `entity` is 0 for the ground and buildings |
| `FSXTools.aim(distance?, options?)` | What is in the middle of the screen, with its `distance` |

`options` are `flags` (add up `FSXTools.HIT`) and `ignore`, an entity to look through.

## scaleform

The game's own big messages and key hints.

```lua
-- client_script '@fsx_lib/modules/scaleform/client.lua'
FSXScaleform.banner({ title = 'Race won', text = 'First place', ms = 5000 })
local hints = FSXScaleform.keys({ { control = 38, label = 'Place' }, { command = '+my_package_lock', label = 'Lock' } })
hints:remove()
```

| Function | Result |
|---|---|
| `FSXScaleform.banner({ title, text?, ms?, colour? })` | A big message across the screen |
| `FSXScaleform.keys(hints)` | A row of key hints at the bottom right, until `hide()` or `remove()` |
| `FSXScaleform.new(name, ms?)` | Any other movie of the game, or `nil, 'timeout'` |
| `movie:call(method, ...)`, `movie:ask(kind, method, ...)` | Calls its function; `ask` waits for an `integer`, `string` or `boolean` |
| `movie:show(ms?, where?)`, `movie:hide()` | Draws it each frame |
| `movie:draw(where?)` | Draws it for this frame, in a loop of your own |
| `movie:remove()` | Gives it back to the game |

`where` is `{ x, y, width, height }` on the screen, from 0 to 1, or `{ coords, rotation, scale }` in the world. Without it the movie fills the screen.

## dui

A web page on something in the world, such as a cinema screen or a shop sign.

```lua
-- client_script '@fsx_lib/modules/dui/client.lua'
local page = FSXDui.new({ url = 'web/sign.html', width = 1280, height = 720 })
page:replace('texture_dict', 'texture')              -- on an object of the game
page:panel(coords, { width = 3.0, heading = 90.0 })  -- or a panel of its own, each frame
page:send({ text = 'Open' })                         -- window.addEventListener('message', ...)
page:remove()
```

| Function | Result |
|---|---|
| `FSXDui.new({ url, width?, height? })` | The page. `url` is a file of your package (in its `files`), `nui://...` or an `https` address |
| `page:replace(dict, texture)` | Shows it in place of a texture of the game |
| `page:panel(coords, { width?, height?, heading?, both? })` | Draws it upright in the world for this frame. `both` makes it readable from behind |
| `page:draw(x, y, width, height)` | Draws it on the screen for this frame, from 0 to 1 |
| `page:send(message)`, `page:ready()` | Sends it a table; whether it can hear one already |
| `page:click(x, y, button?)` | Moves its mouse there and presses `left`, `middle` or `right` |
| `page:go(url)` | Another address |
| `page:remove()` | Closes it and gives the textures back |

Only this player sees it, and it costs memory like a browser tab. Make it when the player is near, and remove it after.

## New versions

```lua
exports.fsx_lib:checkVersion('owner/repository') -- server
```

Compares your package's `version` with the latest release on GitHub and prints one line in the server console when there is a newer one. The owner turns it off with `setr fsx:fsx_lib:updates.check "false"`.

## Claims

```lua
if not exports.fsx_lib:claim(source, 'fishing') then return end -- server
exports.fsx_lib:release(source, 'fishing')
```

Something a player has only once across every package. `claim` returns `true`, or `false` and the package that holds it. It ends with `release`, when your package stops or when the player leaves.

## Events for other scripts

Any key, fuel or dispatch script can follow what packages do. The library raises these events on the server:

| Event | When | Data |
|---|---|---|
| `fsx_lib:workVehicleLent` | A player got a work vehicle | `{ source, entity, netId, trailer?, model, plate, fuel, package }` |
| `fsx_lib:workVehicleRemoved` | Just before the vehicle is deleted, or later if it was destroyed | The same and `returned`: `false` when the player did not give it back |
| `fsx_lib:alert` | A package called `FSXBase.alert` | `{ service, x, y, z, text, code?, kind?, source?, package }` |

`<package>:alert` has the same data as `fsx_lib:alert`, for one package alone. Listen to one of the two.

This connects a key and a fuel script. Put your scripts' own functions in it:

```lua
-- server
AddEventHandler('fsx_lib:workVehicleLent', function(v)
    exports.my_keys:give(v.source, v.plate)
    exports.my_fuel:set(v.entity, v.fuel)
end)

AddEventHandler('fsx_lib:workVehicleRemoved', function(v)
    exports.my_keys:take(v.source, v.plate)
end)
```

- Use `AddEventHandler`, not `RegisterNetEvent`. With `RegisterNetEvent`, a player could send these events too.
- When the vehicle was destroyed, `entity` no longer exists. Use `plate` or `netId` then.
