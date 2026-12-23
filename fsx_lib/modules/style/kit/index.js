// SPDX-License-Identifier: Apache-2.0
// The FSX kit entry point. Importing it registers every component:
//   <fsx-panel> <fsx-button> <fsx-meter> <fsx-item-tile> <fsx-tooltip>
//   <fsx-toast-stack> <fsx-menu> <fsx-dialog> <fsx-progress> <fsx-prompt>
//   <fsx-hud-bar> <fsx-date-field> <fsx-select> <fsx-progress-circle>
//   <fsx-input-dialog> <fsx-context-menu> <fsx-list-menu>
//   <fsx-radial-menu> <fsx-skill-check> <fsx-time-field>
//   <fsx-search-select>
// and re-exports the pure helpers. From another resource's page:
//   <link rel="stylesheet" href="https://cfx-nui-fsx_lib/modules/style/kit/kit.css">
//   <script type="module">
//     import { post, listen } from 'https://cfx-nui-fsx_lib/modules/style/kit/index.js';
//   </script>
// fsx_lib serves these files to every resource's page (they are in its
// files list, and FiveM sends them with Access-Control-Allow-Origin: *).

import './components/panel.js';
import './components/button.js';
import './components/meter.js';
import './components/item-tile.js';
import './components/tooltip.js';
import './components/toast-stack.js';
import './components/menu.js';
import './components/dialog.js';
import './components/progress.js';
import './components/prompt.js';
import './components/hud-bar.js';
import './components/date-field.js';
import './components/select.js';
import './components/time-field.js';
import './components/search-select.js';
import './components/progress-circle.js';
import './components/input-dialog.js';
import './components/context-menu.js';
import './components/list-menu.js';
import './components/radial-menu.js';
import './components/skill-check.js';

export { cutBytes, formatMass, formatQuantity, initials, label, pattern, plain, utf8Length } from './lib/text.js';
export { addToast, createToasts, expireToasts, nextExpiry, normalizeToast, POSITIONS, removeToast, sameToast } from './lib/toasts.js';
export { chosenValue, createMenuState, focusEdge, focusIndex, menuKey, menuValue, moveFocus, normalizeMenu } from './lib/menu.js';
export { meterState, rangeFill } from './lib/meter.js';
export { isCloseKey, listen, post, PROTOCOL, readMessage, resourceName } from './lib/nui.js';
export { ICONS, iconFor, TINTS } from './lib/icons.js';
export { placeAt, placeBeside } from './lib/popover.js';
export { tileText } from './lib/tile.js';
export { CRITICAL, hudLevel, hudState, keyLabel, LOW, progressSpan } from './lib/hud.js';
export { addDay, ageOn, birthBounds, clampDate, compare, daysIn, fit, iso, MONTHS, parseIso } from './lib/date.js';
export { matching, normalizeOptions, pickOption, stepOption } from './lib/select.js';
export { hourLabel, hoursIn, minutesIn, parseTime, timeText } from './lib/time.js';
export { GLYPHS, glyphFor, KIND_GLYPHS } from './lib/glyphs.js';
export { answer, fieldProblem, FIELD_TYPES, formProblems, initialValues, parseNumber, setValue, toggleChoice } from './lib/form.js';
export { createListState, listDescription, listKey } from './lib/listmenu.js';
export { PAGE as RADIAL_PAGE, radialPage, ringPositions, sectorAt } from './lib/radial.js';
export { angleAt, BASE_PERIOD_MS, judge, makeZone, normalizeKeys, normalizeStages, periodMs, pickKey } from './lib/skill.js';
export const KIT_VERSION = '0.2.0';
