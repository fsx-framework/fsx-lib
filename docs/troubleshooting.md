# Troubleshooting

## Nothing works, or a package does not start

| You see | Cause and fix |
|---|---|
| `Could not find dependency fsx_lib` | The folder has another name, or `ensure fsx_lib` is missing or comes later |
| `fsx_lib items: load '@fsx_lib/modules/calls/server.lua' before it in fxmanifest.lua` | The modules are in the wrong order. See the [order](modules.md#load-order) |
| "You cannot do that right now." on everything | The player has no character yet, or the core is not running |
| Code `FORBIDDEN` | The package was not approved, or the core was not restarted after it. Run `fsx-server resources sync` |
| Code `BUDGET_EXCEEDED` at once | The package has no budget for that payment or item in the core's configuration |
| Packages are gone after `restart fsx_lib` | FiveM stops every package that depends on it. `ensure` them again, or restart the server |

## Settings

| You see | Cause and fix |
|---|---|
| `... does not accept its settings.cfg value; using the default` | The value has the wrong form or is outside its limits. See [Configuration](configuration.md) |
| A line in `settings.cfg` has no effect | Use `setr`, not `set`. A `;` in the line ends it, also in a comment |
| A new default key has no effect for you | The game kept your old key. Change it under Key Bindings > FiveM |
| A script's position is ignored | You set one for that item, and yours wins |

## Screens

| You see | Cause and fix |
|---|---|
| A menu or form does not open | Another one is open, the player is dead, or the spec is wrong. The call returns the reason |
| The radial menu does not open | It has no items, `radial.enabled` is `false`, or another screen has the keyboard |
| No picture in a context menu | Only `nui://<package>/<file>` and `https` addresses work, and the file must be in that package's `files` |
| The zone tool says nothing | The player lacks `command.zone`. See [Installation](installation.md#install) |
| A black screen with your own page | The page sets `color-scheme` or a background. Keep `html` and `body` transparent |

## Codes

Functions return `nil` and a code when something is refused. `FSXBase.refuse(src, code)` tells the player in words.

| Code | Meaning |
|---|---|
| `INVALID_ARGUMENT` | The call itself is wrong. Fix the script |
| `NOT_READY` | No character yet, or the core is not available |
| `BUSY` | Something else of the same kind is still running |
| `DEAD` | The player is dead |
| `UNAVAILABLE` | The screen or service is not running |
| `TOO_FAR` | Too far away, measured on the server |
| `INSUFFICIENT_FUNDS` | Not enough money |
| `OUT_OF_STOCK` | Not enough of the item |
| `NO_CAPACITY` | The bag is full |
| `BUDGET_EXCEEDED` | The hourly limit is reached |
| `FORBIDDEN` | The owner has not approved this right |
| `OUTCOME_UNKNOWN` | The change may have happened. Never repeat it; the server log has its ID |
| `VEHICLE_OUT`, `NO_VEHICLE`, `SPOT_TAKEN`, `SPAWN_FAILED` | [Work vehicles](modules.md#work-vehicles) |
| `NO_ROUTE`, `RUN_ACTIVE`, `COOLDOWN`, `RUN_LIMIT` | [Starting a route](modules.md#routes) |
| `NO_RUN`, `OUT_OF_ORDER`, `TOO_FAST`, `WRONG_VEHICLE`, `ON_FOOT`, `NO_CARGO`, `NO_WORK_VEHICLE`, `RUN_FAILED` | [At a checkpoint](modules.md#routes) |
| `cancelled`, `timeout`, `dropped`, `INVALID_REPLY` | How a [question from the server](ui.md#from-the-server) ended |

## Ask for help

Ask on [Discord](https://discord.gg/6qzN7UUNaG). Include the version from `fxmanifest.lua` and the lines from the server console. Remove licenses and IP addresses first.
