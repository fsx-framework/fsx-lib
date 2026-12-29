# Style

The design kit: colours, sizes and web components for a package's own page.

For the owner's accent colour and scrollbars, add `client_script '@fsx_lib/modules/style/theme.lua'` to the manifest and `import 'fsx-lib/theme.js'` to the page. `pageAccent(colour)` from the same file gives the page a colour of its own. In Lua, `exports.fsx_lib:getTheme()` returns the owner's colours.

For parts of a HUD that a layout editor of yours can move and resize, add `client_script '@fsx_lib/modules/style/layout.lua'`. In the page, import from `fsx-lib/layout.js`: `applyPlace(el, place)` puts an element at a [position](configuration.md#positions), and `watchLayout(list, onEdit)` tells that editor where the elements are.

## Using the kit in your package's page

fsx_lib serves its kit to every NUI page. Every file is in its `files` list, and FiveM sends resource files with `Access-Control-Allow-Origin: *`, so ES modules load across resources.

- Use the `https://cfx-nui-fsx_lib/...` address. `nui://` is not a secure context.
- Declare `dependency 'fsx_lib'` in your manifest so the files are there when your page loads.

```html
<!DOCTYPE html>
<!-- SPDX-License-Identifier: Apache-2.0 -->
<html lang="en">
<head>
  <meta charset="utf-8">
  <link rel="stylesheet" href="https://cfx-nui-fsx_lib/modules/style/kit/kit.css">
  <script type="importmap">{ "imports": { "fsx-lib/": "https://cfx-nui-fsx_lib/modules/style/kit/" } }</script>
  <script type="module">
    import { listen, post } from 'fsx-lib/index.js'; // also registers every component
    listen((message) => { /* { fsx: 1, type, ... } from your client script */ });
  </script>
</head>
<body>
  <fsx-panel heading="Bag" closable>
    <fsx-meter label="Weight" value="1500" max="5000" format="mass"></fsx-meter>
    <fsx-item-tile slot-number="1" item="water" label="Water" quantity="3"></fsx-item-tile>
    <fsx-button variant="primary">Use</fsx-button>
  </fsx-panel>
</body>
</html>
```

| Component | Use |
|---|---|
| `<fsx-panel heading closable>` | A glass surface. Emits `fsx-close`. Slots: default (body), `actions` (header right), `summary` (under the heading), `footer` |
| `<fsx-button variant="primary\|secondary\|ghost\|danger" disabled>` | A button |
| `<fsx-meter label value max format="mass\|count\|percent">` | A progress or weight bar: white while there is room, shifting to red from 80 % and solid red at full |
| `<fsx-item-tile slot-number item label quantity weight hotkey icon state>` | An inventory slot (see below) |
| `<fsx-tooltip>` | A glass card beside the thing it describes: `tip.content = { heading, rows: [[label, value]] }`, `tip.moveTo(x, y)` |
| `<fsx-toast-stack max position>` | Toasts at one screen position: `stack.push({ text, title, kind, duration, icon, iconColor, iconAnimation, colour, showTime })`. The same toast again shows a ×2 badge |
| `<fsx-menu heading compact>` | An action list: set `.items`. Emits `fsx-choose` `{ value }` and `fsx-cancel`. `compact` is the context-menu size |
| `<fsx-dialog heading text confirm-label cancel-label tone size hide-cancel>` | A confirmation or an alert. Emits `fsx-choose` `{ value: 'confirm'\|'cancel' }` and `fsx-cancel` (not with `hide-cancel`, which leaves only the confirm button). Line breaks in `text` show. Slotted fields join its Tab order |
| `<fsx-progress label hint>` | A timed action's bar: `start(ms, { label, elapsed })` fills it in one linear transform animation, `finish()` fills it, `cancel(text)` stops it, `reset()` forgets it. The host's `state` is `running`, `done` or `cancelled` |
| `<fsx-prompt key text icon icon-color icon-animation>` | A help prompt: a key cap in the accent colour, an optional glyph and the action, for example `key="E" text="Open the pier locker"`. `key` takes a key name or code (`E`, `KeyE`, `Escape`); without one there is no cap |
| `<fsx-progress-circle label hint>` | The progress ring, with the same `start`, `finish`, `cancel` and `reset` as `<fsx-progress>`. A pie timer of transform and opacity animations |
| `<fsx-input-dialog>` | A form: `open({ title, fields, allowCancel, labels, size, clock })` (field types as in [Forms](ui.md#forms)). Emits `fsx-submit` `{ values }` and `fsx-cancel`; set `problem` to show a message. `lib/form.js` has its rules |
| `<fsx-context-menu>` | `menu = { title, back, canClose, options }`. Emits `fsx-select` `{ index }` (1-based), `fsx-back`, `fsx-close` |
| `<fsx-list-menu>` | `menu = { title, index, options }` with values and checkboxes. Emits `fsx-move`, `fsx-scroll`, `fsx-check`, `fsx-select` and `fsx-close` (`lib/listmenu.js`) |
| `<fsx-radial-menu>` | `menu = { back, items }`. Emits `fsx-select` `{ index }`, `fsx-back`, `fsx-close`. Paging and pointer sectors in `lib/radial.js` |
| `<fsx-skill-check>` | `start({ stages, keys })`, `stop()`. Emits `fsx-done` `{ success }` once (`lib/skill.js`) |
| `<fsx-hud-bar icon label value max show-value>` | One HUD bar: an icon in a small socket and a thin track in the icon's accent. The host's `level` is `low` at 20 % and below (red) and `critical` at 10 % and below (the icon pulses three times) |
| `<fsx-date-field label value min max>` | A calendar date as day, month and year lists, kept inside `[min, max]` (`YYYY-MM-DD`). Emits `change` `{ value }`. `lib/date.js` has the pure helpers, including `birthBounds(today, minAge, maxAge)` and `ageOn` |
| `<fsx-time-field value min max step clock>` | A time of day as hour and minute lists, kept inside `[min, max]` (`HH:MM`). `clock="12"` shows AM and PM. Emits `change` `{ value }` |
| `<fsx-search-select placeholder>` | One value from a long list, found by typing. Set `.options` and `.value`. Emits `change` `{ value }` |
| `<fsx-select label value variant="segmented\|list" placeholder>` | One value from `.options` (strings or `{ value, label }`): a radio row of buttons (`segmented`, arrow keys move) or a native list. Emits `change` `{ value }` |

`<fsx-item-tile>` shows the quantity at the top left, the stack's `weight` (grams) at the top right, a `hotkey` (1-9) as a key cap on its top edge, the item's picture in the middle and its name at the bottom over a thin accent line. A `note`, such as a price, takes the weight's place in a small chip in the accent colour.

- **Picture:** an FSX icon chosen by `icon`, else by `item` (`water`, `bread` and `bandage`, in `lib/icons.js`). Any other item gets a monogram of its name. The HUD icons `heart`, `shield`, `hunger` and `thirst` are in the same file.
- **States:** `empty` (a faint recess), `pending` (waiting for the server), `picked` (the source of a drag), `held` (picked up by a click), `target` and `invalid` (the slot under a drag), `ghost` (the copy that follows the pointer).
- **Hover** lifts a filled tile, and `tile.flash()` gives it a short shake for a refused action.

### Icons

Menus, toasts, prompts and the radial menu take a glyph name as `icon`. They are in `lib/glyphs.js`:

`info`, `check`, `warning`, `error`, `close`, `chevron-right`, `chevron-left`, `back`, `more`, `plus`, `minus`, `search`, `list`, `car`, `house`, `user`, `users`, `gear`, `box`, `money`, `phone`, `key`, `wrench`, `pin`, `map`, `lock`, `bell`, `star`, `cart`, `briefcase`, `clipboard`, `door`, `fuel`, `shirt`, `chat`, `id-card`, `drop`, `bolt`, `power`, `hash`, `clock`, `cash`, `bank`, `eye`, `eye-off`, `anchor`, `mic`, `hand`, `card`, `bag`, `handcuffs`, `trash`, `food`, `medical`, `leaf`, `fire`, `gun`, `crosshair`, `dice`, `bed`, `spray`, `hammer`, `truck`, `bike`, `ship`, `plane`, `pen`, `file`, `book`, `camera`, `video`, `music`, `globe`, `compass`, `flag`, `tag`, `gem`, `gift`, `skull`, `bomb`, `mask`, `paw`, `fish`, `cloud`, `sun`, `moon`, `calendar`, `chart`, `wifi`, `smile`, `circle`, `toggle-on`, `toggle-off`, `arrow-right`, `arrow-up`, `arrow-down`, `move`, `rotate`, `link`, `play` and `pause`.

The item and HUD icons (`water`, `bread`, `bandage`, `heart`, `shield`, `hunger`, `thirst`) work as well. So do Font Awesome names, alone or as a class list: `'fas fa-car'` shows `car`, and `'fa-solid fa-screwdriver-wrench'` shows `wrench`. They are in `lib/names.js`. An unknown name shows no glyph; the radial menu shows the label's first letter instead.

### The look

`tokens.css` holds every value, and `kit.css` adds page helpers.

- **Glass.** Surfaces are translucent smoke with a hairline edge, a faint top highlight and a long shadow:
  - `--fsx-glass*` at an alpha of 0.55 to 0.75;
  - `--fsx-overlay-fill`, denser, for menus, tooltips, dialogs and toasts that float over other glass.
  - The page scrim (`.fsx-backdrop`) is darkest at the centre.
- **Depth.** `--fsx-depth-1` to `--fsx-depth-4` step from a tile to an overlay. `--fsx-perspective` is the perspective of a `.fsx-stage`, and `--fsx-lift` is the hover lift.
- **Motion.** `--fsx-duration-fast`, `--fsx-duration` and `--fsx-duration-slow` are 120, 180 and 220 ms, with `--fsx-ease`, `--fsx-ease-out` and `--fsx-ease-in`.
  - With `prefers-reduced-motion`, every duration is 0 and nothing lifts.
- **Type.** Bahnschrift (`--fsx-font-display`) is for titles, numbers and key caps, with tabular figures. Segoe UI is for text. Labels are in sentence case.
- **Pure helpers** for pages: `hudState` and `hudLevel` (HUD bars), `progressSpan` (a bar that starts mid-action) and `keyLabel` (key caps), in `lib/hud.js`.
- **Helpers:**
  - `.fsx-glass` and `.fsx-stage`;
  - `.fsx-key` for a key cap;
  - `.fsx-range` for a range input (set `--fill`, 0 to 1, as it moves; `rangeFill` computes it);
  - `.fsx-num` for numbers.

In your page:

- Style the components through the tokens in `tokens.css` and their `part` names.
- Keep your page's root `hidden` while idle.
- Never set `color-scheme`, and keep `html` and `body` transparent.
