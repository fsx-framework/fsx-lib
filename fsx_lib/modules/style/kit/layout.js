// SPDX-License-Identifier: Apache-2.0
// HUD elements the player can move and resize in the /settings editor:
//   applyPlace(el, place)      put `el` where its `place` setting says
//   watchLayout(list, onEdit)  tell the editor where the elements are
//   glide(els, change)        let elements glide to where `change` puts them
// with `client_script '@fsx_lib/modules/style/layout.lua'` in the manifest. Outside
// the editor nothing runs.

import { listen, post } from './lib/nui.js';
import { parsePlace, placeCss } from './lib/place.js';
import { POP, popFrames } from './lib/pop.js';

export { parsePlace } from './lib/place.js';

const REPORT_MS = 120;
const DIMMED = '0.6';
const PROPERTIES = ['left', 'top', 'right', 'bottom', 'transformOrigin', 'transform'];

/** Put `el` at `place`; "" gives it back to its stylesheet. True when placed. */
export function applyPlace(el, place) {
  const p = parsePlace(place);
  const css = p ? placeCss(p) : {};
  for (const name of PROPERTIES) el.style[name] = css[name] ?? '';
  return p !== null;
}

const GLIDE_MS = 220;

/**
 * Run `change`, which moves some of `els`, and let them glide from where
 * they were to where they are now: a row makes room, or closes up.
 */
export function glide(els, change) {
  const from = new Map(els.map((el) => [el, el.isConnected ? el.getBoundingClientRect() : null]));
  change();
  if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
  for (const [el, was] of from) {
    if (!was || was.width < 1 || !el.isConnected) continue;
    for (const old of el.getAnimations()) if (old.id === 'glide') old.cancel();
    const now = el.getBoundingClientRect();
    const scale = el.offsetWidth ? now.width / el.offsetWidth : 1;
    const [dx, dy] = [(was.left - now.left) / scale, (was.top - now.top) / scale];
    if (now.width < 1 || Math.abs(dx) + Math.abs(dy) < 1) continue;
    el.animate([{ transform: `translate(${dx}px, ${dy}px)`, offset: 0 }], { id: 'glide', duration: GLIDE_MS, easing: 'cubic-bezier(0.22, 1, 0.36, 1)', composite: 'add' });
  }
}

/**
 * `list()` gives the parts, each `{ key, el, ... }`: its `place` setting
 * and its element, and when they apply
 *   show      the setting that hides it (a boolean, or a select with "never")
 *   hidden    whether the player hid it: the page draws it while the editor
 *             is open, and this file dims it, so it can be shown again
 *   scale     its scale while it has no place of its own
 *   live      false for one that should move only when it is dropped
 *   group     true for a row that holds other parts
 *   home      the key of the row it belongs to
 * `onEdit(on)` hears the editor open and close.
 */
export function watchLayout(list, onEdit = () => {}) {
  let timer = null;
  let sent = '';
  const dimmed = new Set();
  const dim = (el, hidden) => {
    if (hidden) dimmed.add(el);
    else if (!dimmed.delete(el)) return;
    el.style.opacity = hidden ? DIMMED : '';
  };
  const report = () => {
    const elements = [];
    const parts = list();
    const away = parts.filter((p) => p.hidden && p.el).map((p) => p.el);
    for (const { key, el, scale = 1, live = true, group = false, show = '', hidden = false, home = '' } of parts) {
      if (el) dim(el, hidden && !away.some((row) => row !== el && row.contains(el))); // a hidden row dims what is in it
      const r = el && !el.hidden ? el.getBoundingClientRect() : null;
      if (!r || r.width < 1 || r.height < 1) continue;
      const [x, y, w, height] = [r.left, r.top, r.width, r.height].map(Math.round);
      elements.push({ key, x, y, w, h: height, scale, live, group, show, hidden, home });
    }
    const text = JSON.stringify(elements);
    if (text === sent) return;
    sent = text;
    post('fsx_layout', { elements });
  };
  return listen((m) => {
    if (m.type === 'layoutPop') {
      const keys = Array.isArray(m.keys) ? m.keys : [];
      for (const { key, el } of list()) if (el && !el.hidden && keys.includes(key)) el.animate(popFrames(m.out === true), POP);
      return;
    }
    if (m.type !== 'layout') return;
    clearInterval(timer);
    timer = null;
    sent = '';
    onEdit(m.on === true);
    if (m.on !== true) {
      for (const el of [...dimmed]) dim(el, false);
      return;
    }
    report();
    timer = setInterval(report, REPORT_MS);
  });
}
