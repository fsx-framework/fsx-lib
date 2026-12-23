# fsx_lib

<p>
  <a href="https://github.com/fsx-framework/fsx-lib/releases/latest"><img src="https://img.shields.io/github/v/release/fsx-framework/fsx-lib?style=flat-square&labelColor=000000&color=CB0219&label=Version" alt="Latest version"></a>
  <a href="https://github.com/fsx-framework/fsx-core"><img src="https://img.shields.io/badge/FSX_Core-1.0+-CB0219?style=flat-square&labelColor=000000" alt="FSX Core: 1.0+"></a>
  <a href="https://docs.fivem.net/docs/"><img src="https://img.shields.io/badge/FiveM-cerulean-F40552?style=flat-square&labelColor=000000&logo=fivem&logoColor=white" alt="FiveM: cerulean"></a>
  <a href="docs/modules.md"><img src="https://img.shields.io/badge/Lua-5.4-2C2D72?style=flat-square&labelColor=000000&logo=lua&logoColor=white" alt="Lua: 5.4"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-Apache_2.0-555555?style=flat-square&labelColor=000000" alt="License: Apache 2.0"></a>
  <a href="https://discord.gg/6qzN7UUNaG"><img src="https://img.shields.io/badge/Discord-join-5865F2?style=flat-square&labelColor=000000&logo=discord&logoColor=white" alt="Discord: join"></a>
</p>

The shared library of the FSX packages: menus, prompts and progress bars, one look for every screen, and helpers for the things most packages do, such as "press E" places, taking items, paying for work, routes and work vehicles.

Every FSX package needs `fsx_core` and `fsx_lib`. Other packages are optional.

Colours, positions, sizes, keys and markers are lines in `settings.cfg`.

## Requirements

| | |
|---|---|
| [FSX Core](https://github.com/fsx-framework/fsx-core) | 1.0 or newer |
| FXServer | The build FSX Core needs, with OneSync enabled |

## Quick start

Copy the `fsx_lib` folder into `resources`, keep its name, and add it to `server.cfg` after the core and before the packages:

```cfg
ensure fsx_core
ensure fsx_lib
# show the core's messages to players as notifications
set fsx_presentation fsx_lib
```

Then, in any client script:

```lua
exports.fsx_lib:toast({ title = 'Shop', text = 'Paid $12.50', kind = 'success' })

if exports.fsx_lib:progress({ label = 'Drinking', duration = 5000, canCancel = true }) then
    TriggerServerEvent('my_package:drank')
end
```

[Your first package](docs/first-package.md) goes on from here.

## Documentation

| Guide | For |
|---|---|
| [Installation](docs/installation.md) | Installing, testing, updating and removing |
| [Configuration](docs/configuration.md) | Every setting: colours, positions, keys, markers, languages |
| [Your first package](docs/first-package.md) | A small shop, step by step |
| [Screens](docs/ui.md) | Notifications, prompts, menus, forms, progress bars, skill checks |
| [Modules](docs/modules.md) | Every helper function and what it returns |
| [Style](docs/style.md) | Your own page in the FSX look |
| [Troubleshooting](docs/troubleshooting.md) | Common problems and every code |

## Modules

| Module | What it does | Runs in |
|---|---|---|
| [`ui`](docs/ui.md) | Notifications, prompts, menus, forms, progress bars, skill checks | `fsx_lib` |
| [`style`](docs/style.md) | Colours, sizes and components for a package's own page | the page that loads it |
| [`options`](docs/modules.md#options) | Reads, checks and saves a package's settings | the package |
| [`base`](docs/modules.md#base) | Texts, distance and duty checks, requests from the client | the package |
| [`points`](docs/modules.md#points) | Places with a marker and a "press E" prompt | the package |
| [`calls`](docs/modules.md#calls) | Sends a change to the core once and finds out how it ended | the package |
| [`items`](docs/modules.md#items) | Reads the bag, takes items and gives them | the package |
| [`levels`](docs/modules.md#levels) | Experience and levels per skill | the package |
| [`pay`](docs/modules.md#pay) | Pays for work within hourly limits | the package |
| [`routes`](docs/modules.md#routes) | Jobs with checkpoints | the package |
| [`workvehicles`](docs/modules.md#work-vehicles) | Lends a vehicle against a deposit | the package |
| [`keys`](docs/modules.md#keys), [`controls`](docs/modules.md#controls) | Keys players can change; turns game controls off for a while | the package |
| [`zones`](docs/modules.md#zones), [`tools`](docs/modules.md#tools) | Zones on the server too; small helpers for tables, texts and places | the package |
| [`scaleform`](docs/modules.md#scaleform), [`dui`](docs/modules.md#dui) | The game's big messages; web pages in the world | the package |

## Repository layout

| Path | Contents |
|---|---|
| `fsx_lib/` | The resource to install |
| `fsx_lib/settings.example.cfg` | Every setting, ready to copy |
| `examples/fsx_example_courier/` | An example delivery job |
| `docs/` | The guides |

## Contributing and security

See [CONTRIBUTING.md](CONTRIBUTING.md). Report vulnerabilities privately, as described in [SECURITY.md](SECURITY.md). For questions, join the [Discord](https://discord.gg/6qzN7UUNaG).

## License

[Apache License 2.0](LICENSE).

FSX is an independent project. It is not affiliated with Rockstar Games, Take-Two Interactive or Cfx.re.
