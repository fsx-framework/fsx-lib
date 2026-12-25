# Changelog

## Unreleased

- Menus, forms and questions close when the player walks away from where they were opened. `leave.distance` sets how far, `distance` in a script for one screen. `0` leaves them open.
- Exports that refuse a call return `false` and the reason. They returned `nil`, and the reason never arrived. Check with `if not`, not with `== nil`. Changed: `notify`, `toast`, `menu`, `confirm`, `inputDialog` and `alertDialog` on the server, `setUISettings` on the client, `playerSettings` of each package.

## 0.1.1

- Points, zones and near checks take a `vec3`.
- Animations of a progress bar that the server starts play for its whole time.

## 0.1.0

First version. Needs FSX Core 1.0 or newer.

- **Screens:** notifications, key prompts, progress bars and circles, forms, questions, context, list, server and radial menus, and skill checks. Client and server scripts can use them.
- **Look:** one main colour, with a colour, position and size for each item. Marker types, sizes and colours for every package or for one. A design kit for a package's own page.
- **Jobs:** routes, pay with hourly limits, work vehicles against a deposit, experience and levels. Events let any key, fuel or dispatch script join in.
- **Helpers:** "press E" places, items, core calls, settings, keys, controls, zones, big messages, web pages in the world, and small tools.
- **For owners and developers:** the `/zone` tool, a version check and an example delivery job.
