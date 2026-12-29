// SPDX-License-Identifier: Apache-2.0
// State of a HUD bar (<fsx-hud-bar>), a progress bar (<fsx-progress>) and
// a key hint (<fsx-prompt>). Pure: no DOM.

/** @typedef {'ok'|'low'|'critical'} HudLevel */

export const LOW = 0.2;
export const CRITICAL = 0.1;

/**
 * The level of a bar at `ratio` (0..1): `critical` at or below 10 %,
 * `low` at or below 20 %, otherwise `ok`. Thresholds can be changed.
 * @param {number} ratio
 * @returns {HudLevel}
 */
export function hudLevel(ratio, low = LOW, critical = CRITICAL) {
  const r = Number.isFinite(ratio) ? ratio : 0;
  if (r <= critical) return 'critical';
  if (r <= low) return 'low';
  return 'ok';
}

/**
 * `value` against `max` for a HUD bar: the fill ratio (0..1), a whole
 * percentage and the level. A missing or non-positive max reads as empty.
 * @returns {{ ratio: number, percent: number, level: HudLevel }}
 */
export function hudState(value, max, low = LOW, critical = CRITICAL) {
  const v = Number(value);
  const m = Number(max);
  const ratio = Number.isFinite(v) && Number.isFinite(m) && m > 0 ? Math.min(1, Math.max(0, v / m)) : 0;
  return { ratio, percent: Math.round(ratio * 100), level: hudLevel(ratio, low, critical) };
}

/**
 * Where a timed progress bar starts and how long it still runs, for an
 * action of `duration` ms of which `elapsed` ms have passed: `from` is
 * the fill (0..1), `remaining` the milliseconds left. Bad input reads as
 * an action that has not started.
 * @returns {{ from: number, remaining: number }}
 */
export function progressSpan(duration, elapsed = 0) {
  const d = Number.isFinite(duration) && duration > 0 ? duration : 0;
  const e = Number.isFinite(elapsed) && elapsed > 0 ? Math.min(elapsed, d) : 0;
  return { from: d === 0 ? 1 : e / d, remaining: d - e };
}

const NAMES = new Map([
  ['escape', 'Esc'], ['esc', 'Esc'], ['control', 'Ctrl'], ['ctrl', 'Ctrl'], ['shift', 'Shift'], ['alt', 'Alt'],
  ['menu', 'Alt'], ['enter', 'Enter'], ['return', 'Enter'], ['space', 'Space'], ['tab', 'Tab'], ['backspace', 'Back'],
  ['capslock', 'Caps'], ['capital', 'Caps'], ['pageup', 'PgUp'], ['pagedown', 'PgDn'], ['insert', 'Ins'], ['delete', 'Del'],
  ['arrowup', '\u2191'], ['arrowdown', '\u2193'], ['arrowleft', '\u2190'], ['arrowright', '\u2192'],
]);

/**
 * A short key cap for a key name: "e" and "KeyE" become "E", "Digit1"
 * becomes "1", "F2" stays, "Escape" is "Esc", "Left Alt" and "LMENU" are
 * "Alt". Anything else is cut to 6 letters, digits or symbols; nothing
 * usable gives "?".
 * @param {unknown} key
 * @returns {string}
 */
export function keyLabel(key) {
  if (typeof key !== 'string') return '?';
  if (key === ' ') return 'Space';
  const raw = key.trim();
  const plain = raw.toLowerCase().replace(/[\s_]/g, '').replace(/^(?:left|right|l|r)(?=(?:alt|menu|ctrl|control|shift)$)/, '');
  const named = NAMES.get(plain);
  if (named) return named;
  const code = /^(?:Key|Digit|Numpad)([A-Za-z0-9])$/.exec(raw);
  if (code) return code[1].toUpperCase();
  const clean = [...raw].filter((ch) => /[\p{L}\p{N}+\-]/u.test(ch)).slice(0, 6).join('');
  if (!clean) return '?';
  return clean.length === 1 ? clean.toUpperCase() : clean;
}
