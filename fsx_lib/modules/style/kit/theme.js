// SPDX-License-Identifier: Apache-2.0
// Gives this page the owner's accent colour and scrollbars, and follows
// live changes: `import 'fsx-lib/theme.js'`, with
// `client_script '@fsx_lib/modules/style/theme.lua'` in the manifest.

import { listen, post } from './lib/nui.js';
import { themeProperties } from './lib/theme.js';

let owner = {}; // the owner's look, as it came last
let accent = ''; // this page's own accent

function set() {
  const { style } = document.documentElement;
  for (const [name, value] of Object.entries(themeProperties(accent ? { ...owner, accent } : owner))) {
    if (value === null) style.removeProperty(name);
    else style.setProperty(name, value);
  }
}

function apply(theme) {
  owner = theme && typeof theme === 'object' ? theme : {};
  set();
}

/** Give this page an accent of its own, #rrggbb; "" goes back to the owner's. */
export function pageAccent(colour) {
  accent = colour;
  set();
}

listen((m) => {
  if (m.type === 'theme') apply(m.theme);
});

post('fsx_theme').then((theme) => {
  if (theme.ok) apply(theme);
});
