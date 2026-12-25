# Configuration

Everything here goes in `settings.cfg`, one line for each setting. No code to change.

```cfg
setr fsx:fsx_lib:theme.accent "#2f80ed"
setr fsx:fsx_lib:skillcheck.place "br 96 92 0.8"
```

- **Copy from the example.** [`settings.example.cfg`](../fsx_lib/settings.example.cfg) has every line ready.
- **Apply a change at once** with `exec settings.cfg` in the server console. Only the default keys and the zone tool's command need a restart.
- **A wrong value is ignored.** The default stays, and the server console names the setting.
- **To go back to the default,** remove the line and restart. For a colour, a position or a number, `""` does it at once.

## Colours

A colour is `#rrggbb`. Hover, glow, borders and text are worked out from it and stay readable. An item without its own colour has the main one.

| Setting | Default | Meaning |
|---|---|---|
| `theme.accent` | `#cb0219` | The main colour of every FSX screen |
| `prompt.accent` | main colour | Key prompt |
| `progress.accent` | main colour | Progress bar |
| `circle.accent` | main colour | Progress circle |
| `skillcheck.accent` | main colour | Skill check |
| `radial.accent` | main colour | Radial menu |
| `contextmenu.accent` | main colour | Context menu |
| `listmenu.accent` | main colour | List menu |
| `menu.accent` | main colour | Server menu |
| `dialog.accent` | main colour | Forms, questions and confirmations |
| `marker.accent` | main colour | Markers in the world |
| `toast.info` | kit colour | Notification: information |
| `toast.success` | kit colour | Notification: success |
| `toast.warning` | kit colour | Notification: warning |
| `toast.error` | main colour | Notification: error |

One package in its own colour: `setr fsx:<package>:theme.accent` for its page, `setr fsx:<package>:marker.accent` for its markers.

## Positions

A position is `"<corner> <x> <y> <size>"`:

- **Corner:** `t`, `m` or `b` (top, middle, bottom), then `l`, `c` or `r` (left, centre, right).
- **x and y:** where that corner of the item sits, in percent of the screen.
- **Size:** 0.5 to 2.5, where 1 is normal.

`"br"` alone is the bottom right corner at normal size.

| Setting | Default | Meaning |
|---|---|---|
| `toast.place` | `tc` | Notifications without a position of their own |
| `prompt.place` | the item's own | Key prompt. Its usual place is about `mr 98.5 50 1` |
| `progress.place` | the item's own | Progress bar. Its usual place is about `bc 50 90 1` |
| `circle.place` | the item's own | Progress circle. Its usual place is about `mc 50 50 1` |
| `skillcheck.place` | the item's own | Skill check. Its usual place is about `mc 50 50 1` |
| `radial.place` | the item's own | Radial menu. Its usual place is about `mc 50 50 1` |
| `contextmenu.place` | the item's own | Context menu. Its usual place is about `tr 82 14 1` |
| `listmenu.place` | the item's own | List menu. Its usual place is about `tl 1.5 2.5 1` |
| `menu.place` | the item's own | Server menu. Its usual place is about `mc 50 50 1` |
| `dialog.place` | the item's own | Forms, questions and confirmations. Its usual place is about `mc 50 50 1` |

A position you set wins over the one a script asks for. Notifications are the exception: a script that names a position keeps it.

## Notifications

| Setting | Default | Meaning |
|---|---|---|
| `toast.defaultMs` | `5000` | Milliseconds on the screen, 1500 to 15000 |
| `toast.sound` | `true` | Play a sound |
| `toast.showTime` | `false` | Show a bar with the time left |
| `toast.max` | `5` | Most at a time in one place, 1 to 10 |

Players can have their own value for these four and `toast.place`, through a [settings menu](modules.md#options) in one of your packages. See [Players' own choices](#players-own-choices).

## Keys

| Setting | Default | Meaning |
|---|---|---|
| `progress.cancelKey` | `X` | Cancels an action that can be cancelled |
| `radial.key` | `F1` | Opens the radial menu |

These are defaults for players who have not joined yet. The game remembers every other player's key. Players change theirs in the game's settings, under Key Bindings > FiveM.

A package that uses the [`keys` module](modules.md#keys) takes a default the same way: `setr fsx:<package>:key.<name> "K"`.

## Features

| Setting | Default | Meaning |
|---|---|---|
| `radial.enabled` | `true` | The radial menu. `false` turns it off for every package |
| `progress.shareProps` | `true` | Other players see the bottle or the tool in someone's hands |
| `leave.distance` | `5` | Menus, forms and questions close when the player is this many metres from where they were opened, 0 to 50. `0` leaves them open. A script can choose its own [distance](ui.md) |
| `dialog.clock` | `24` | Times in forms: `24`, or `12` for AM and PM |
| `zonetool.command` | `zone` | The [zone tool](ui.md#zone-tool)'s command. `""` turns it off |
| `zonetool.format` | `call` | What the zone tool copies: `call`, or `table` for only the table |
| `updates.check` | `true` | Print a line in the server console when a package has a newer version. `false` stops every request to GitHub |
| `theme.scrollbar` | `hidden` | Scrollbars: `hidden` or `thin` |

## Markers

Type, size and colour of the markers in the world, for every package at once.

| Setting | Default | Meaning |
|---|---|---|
| `marker.point.type` | `2` | "Press E" places: type, 0 to 43 |
| `marker.point.width` | `0.3` | "Press E" places: width in metres |
| `marker.point.height` | `0.25` | "Press E" places: height in metres |
| `marker.foot.type` | `1` | Checkpoints on foot: type, 0 to 43 |
| `marker.foot.width` | `1.2` | Checkpoints on foot: width in metres |
| `marker.foot.height` | `0.5` | Checkpoints on foot: height in metres |
| `marker.vehicle.type` | `1` | Checkpoints in a vehicle: type, 0 to 43 |
| `marker.vehicle.width` | `4.0` | Checkpoints in a vehicle: width in metres |
| `marker.vehicle.height` | `0.8` | Checkpoints in a vehicle: height in metres |

- **Type:** a [FiveM marker number](https://docs.fivem.net/docs/game-references/markers/).
- **Colour:** `marker.accent`, under [Colours](#colours).
- **One package only:** put its name in place of `fsx_lib`: `setr fsx:fsx_example_courier:marker.foot.type "27"`.
- **Checkpoints:** a marker is never wider than the area that counts.
- **Where a marker stands** is part of the package that puts it there, usually in its `config.lua`.

## Players' own choices

Some settings are open to players through a settings menu in one of your packages. Their choice stays on their computer and wins over yours. To keep one for the server:

```cfg
setr fsx:fsx_lib:locked "toast.place, toast.max"
```

`"*"` locks all of them.

## Texts and language

`setr fsx_locale "de"` sets the language of the core, the library and the packages. The library comes in English. For another language, copy `fsx_lib/locales/en.json` to `fsx_lib/locales/<language>.json` and translate it. A text that is missing there stays English.

A package can replace any library text for itself with the same key in its own `locales/en.json`.

## Logging

`setr fsx:<package>:log "debug"` shows more from a package that logs with [`FSXTools.log`](modules.md#tools). The levels are `error`, `warn`, `info` (default) and `debug`.

## Limits in config.lua

`fsx_lib/config.lua` holds limits that few servers need to change. An update replaces the file, so note your changes. Times are in milliseconds.

| Key | Default | Meaning |
|---|---|---|
| `toast.minMs`, `maxMs` | 1500, 15000 | Shortest and longest notification |
| `menu.defaultTimeoutMs`, `minTimeoutMs`, `maxTimeoutMs` | 30000, 3000, 120000 | How long a server menu or confirmation stays open |
| `menu.maxItems` | 20 | Most items in a server menu |
| `menu.graceMs` | 2000 | How long the player's game waits past the timeout before it closes a menu itself |
| `progress.minMs`, `maxMs` | 100, 600000 | Shortest and longest action |
| `progress.props` | 3 | Most props in one action |
| `progress.assetMs` | 1500 | Longest wait for an animation or a prop to load |
| `progress.cancelCommand`, `cancelLabel` | `fsxui_cancel` | The key binding that cancels an action, and its name in the game's settings |
| `radial.command`, `label` | `fsxui_radial` | The same for the radial menu |
| `input.fields`, `options` | 20, 50 | Most fields in a form, and options in a list |
| `input.textBytes`, `areaBytes` | 1000, 4000 | Longest text in a field and in a text area |
