// SPDX-License-Identifier: Apache-2.0
// Where a HUD element sits: "<anchor> <x> <y> <scale>", for example
// "br 98.5 97.5 1". The anchor is the element's own corner, edge or middle
// (t, m or b, then l, c or r) that stays at x and y, in percent of the
// screen, so an element at the right edge grows to the left. Pure: no DOM.
// shared/options.lua checks the same format on the Lua side.

export const SCALE = Object.freeze({ min: 0.5, max: 2.5 });
const FORM = /^([tmb])([lcr]) (\d+(?:\.\d+)?) (\d+(?:\.\d+)?) (\d+(?:\.\d+)?)$/;
const PART = Object.freeze({ t: 0, m: 0.5, b: 1, l: 0, c: 0.5, r: 1 });

const round = (v, digits) => Number(v.toFixed(digits));
const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo, v));

/** The place as `{ v, h, x, y, scale }`, or null for "" and anything malformed. */
export function parsePlace(text) {
  const m = FORM.exec(typeof text === 'string' ? text : '');
  if (!m) return null;
  const [x, y, scale] = [Number(m[3]), Number(m[4]), Number(m[5])];
  if (x > 100 || y > 100 || scale < SCALE.min || scale > SCALE.max) return null;
  return Object.freeze({ v: m[1], h: m[2], x, y, scale });
}

export function placeText(p) {
  return `${p.v}${p.h} ${round(p.x, 2)} ${round(p.y, 2)} ${round(p.scale, 2)}`;
}

/** The CSS of a fixed element at `p`. */
export function placeCss(p) {
  const [fx, fy] = [PART[p.h] * 100, PART[p.v] * 100];
  return {
    left: `${p.x}vw`, top: `${p.y}vh`, right: 'auto', bottom: 'auto',
    transformOrigin: `${fx}% ${fy}%`, transform: `translate(${-fx}%, ${-fy}%) scale(${p.scale})`,
  };
}

/**
 * The place of an element now at `rect` ({ x, y, w, h } in pixels) on a
 * `view` ({ w, h }) screen. It hangs from the third of the screen its
 * middle is in, so it stays put when its content or the screen changes,
 * or from the edge `hang` names ({ h, v }, either may be left out).
 */
export function placeFrom(rect, scale, view, hang = {}) {
  const third = (at, names) => names[Math.min(2, Math.max(0, Math.floor(at * 3)))];
  const h = hang.h ?? third((rect.x + rect.w / 2) / view.w, ['l', 'c', 'r']);
  const v = hang.v ?? third((rect.y + rect.h / 2) / view.h, ['t', 'm', 'b']);
  return {
    v, h,
    x: clamp(((rect.x + rect.w * PART[h]) / view.w) * 100, 0, 100),
    y: clamp(((rect.y + rect.h * PART[v]) / view.h) * 100, 0, 100),
    scale: clamp(scale, SCALE.min, SCALE.max),
  };
}
