# Installation

## Requirements

| | |
|---|---|
| [FSX Core](https://github.com/fsx-framework/fsx-core) | 1.0 or newer, installed and running |
| FXServer | The build FSX Core needs, with OneSync enabled |

`fsx_lib` needs no database and no approval in the core's settings.

## Install

1. Copy the `fsx_lib` folder into your server's `resources`. Keep the folder name: packages load its files by that name.
2. Add it to `server.cfg` after the core and before every package:

   ```cfg
   exec settings.cfg

   ensure fsx_core
   ensure fsx_lib
   # show the core's messages to players as notifications
   set fsx_presentation fsx_lib

   ensure my_package
   ```

3. Create an empty `settings.cfg` beside `server.cfg`. Your colours, positions and other choices go there. [Configuration](configuration.md) lists them all.
4. Let your admins use the [zone tool](ui.md#zone-tool), if you want it:

   ```cfg
   add_ace group.admin command.zone allow
   ```

## Check that it works

Install the [courier example](../examples/fsx_example_courier). It uses most of the library.

1. Copy `examples/fsx_example_courier` into `resources`.
2. Approve what it asks for, then restart the core. `fsx.toml` needs the line `resource_policy = "resources.approved.toml"` for this. See [Resource access](https://github.com/fsx-framework/fsx-core/blob/main/docs/operations.md#resource-access).

   ```sh
   fsx-server resources sync --config fsx.toml --resources server-data/resources --apply --only fsx_example_courier
   ```

3. Add `ensure fsx_example_courier` after `fsx_lib` and join the server.
4. Go to the depot at `-424.3, -2789.8, 6.0`, in the docks. A marker and a "press E" prompt appear. The job lends you a van against a deposit of $500.

## Update

1. Read the [changelog](../CHANGELOG.md).
2. Replace the whole `fsx_lib` folder. Your settings stay in `settings.cfg`.
3. Restart the server. Restarting only `fsx_lib` also stops every package that depends on it. FiveM does not start those again by itself.

## Remove

Packages that declare `dependency 'fsx_lib'` do not start without it. Remove those first, then the `ensure` line, `fsx_presentation` and the folder.
