# Changelog

## 0.2.0

- Menus, forms and questions close when the player walks away from where they were opened. `leave.distance` sets how far, `distance` in a script for one screen. `0` leaves them open.
- Exports that refuse a call return `false` and the reason. They returned `nil`, and the reason never arrived. Check with `if not`, not with `== nil`. Changed: `notify`, `toast`, `menu`, `confirm`, `inputDialog` and `alertDialog` on the server, `setUISettings` on the client, `playerSettings` of each package.
- The key prompt of a point hides while a page has the mouse, and its arrow while the player stands on it.
- A drawn weapon is out of sight while a progress bar plays an animation or shows a prop. `showWeapon = true` keeps it in the hand.
- Lists in forms show an arrow.
- Amounts of money in messages are easier to read: `$12,345` instead of `$12345.00`. Cents show when there are any.
- A point whose label is a function changes its key prompt while the player stands there.
- Menus and lists in forms take 200 options, forms 40 fields, and a key prompt 240 bytes.
- More icons, and Font Awesome names such as `'fas fa-car'` show the nearest one.
- Text that was cut inside a character shows without that character. The menu or form was refused.
- Forms can have their own words on the buttons: `labels = { confirm = 'Order', cancel = 'Back' }`.
- A point can have its own icon beside the key prompt: `icon = 'lock'`.
- Key prompts show `Alt`, `Ctrl`, `Shift`, `Caps` and `PgUp` for keys such as Left Alt. The name was cut off.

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
