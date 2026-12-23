// SPDX-License-Identifier: Apache-2.0
// Menu and confirmation state for <fsx-menu> and <fsx-dialog>. Pure and
// immutable. A menu offers values; the page sends back one of them, and
// the server accepts it only if it was offered (modules/ui/server.lua).

import { label } from './text.js';

/** @typedef {string|number} MenuValue */
/** @typedef {{ label: string, value: MenuValue, description: string|null, disabled: boolean }} MenuItem */
/** @typedef {{ id: number, kind: 'list'|'confirm', title: string, text: string|null, tone: 'default'|'danger', items: MenuItem[], timeoutMs: number }} Menu */
/** @typedef {{ items: ReadonlyArray<MenuItem>, index: number }} MenuState */

const WORD = /^[A-Za-z0-9_.:-]{1,64}$/;
const INT32 = 2147483647;

/**
 * A menu value: a word of letters, digits and `_ . : -`, or a 32-bit
 * integer. Returns the value or null.
 * @param {unknown} v
 * @returns {MenuValue|null}
 */
export function menuValue(v) {
  if (typeof v === 'string') return WORD.test(v) ? v : null;
  if (Number.isInteger(v) && v >= -INT32 - 1 && v <= INT32) return v;
  return null;
}

/**
 * A menu message from the client script, checked again: `{ id, kind,
 * title, text?, tone?, items, timeoutMs }`, or null.
 * @param {unknown} input
 * @returns {Menu|null}
 */
export function normalizeMenu(input, maxItems = 20) {
  if (input === null || typeof input !== 'object') return null;
  const { id, kind } = input;
  if (!Number.isInteger(id) || id < 1 || (kind !== 'list' && kind !== 'confirm')) return null;
  if (!Array.isArray(input.items) || input.items.length < 1 || input.items.length > maxItems) return null;
  const items = [];
  const seen = new Set();
  for (const raw of input.items) {
    if (raw === null || typeof raw !== 'object') return null;
    const text = label(raw.label, 64);
    const value = menuValue(raw.value);
    const key = `${typeof value}:${value}`;
    if (!text || value === null || seen.has(key)) return null;
    seen.add(key);
    items.push(Object.freeze({
      label: text,
      value,
      description: label(raw.description, 120),
      disabled: raw.disabled === true,
    }));
  }
  const text = label(input.text, 240);
  if (kind === 'confirm' && !text) return null;
  return Object.freeze({
    id,
    kind,
    title: label(input.title, 64) ?? '',
    text,
    tone: input.tone === 'danger' ? 'danger' : 'default',
    items: Object.freeze(items),
    timeoutMs: Number.isInteger(input.timeoutMs) && input.timeoutMs > 0 ? input.timeoutMs : 30000,
  });
}

/**
 * Focus starts on the first enabled item; -1 when nothing can be chosen.
 * @param {ReadonlyArray<MenuItem>} items
 * @returns {MenuState}
 */
export function createMenuState(items) {
  const index = items.findIndex((i) => !i.disabled);
  return { items, index };
}

/**
 * Move focus by `delta` (+1 down, -1 up), skipping disabled items and
 * wrapping around.
 * @param {MenuState} state
 * @returns {MenuState}
 */
export function moveFocus(state, delta) {
  const n = state.items.length;
  if (n === 0 || state.index < 0) return state;
  let i = state.index;
  for (let step = 0; step < n; step += 1) {
    i = (i + delta + n) % n;
    if (!state.items[i].disabled) return { ...state, index: i };
  }
  return state;
}

/** Focus the first (`end` false) or last enabled item. @param {MenuState} state */
export function focusEdge(state, end) {
  const order = state.items.map((item, i) => ({ item, i }));
  const pick = (end ? order.reverse() : order).find(({ item }) => !item.disabled);
  return pick ? { ...state, index: pick.i } : state;
}

/** Focus item `i` if it is enabled. @param {MenuState} state */
export function focusIndex(state, i) {
  const item = state.items[i];
  return item && !item.disabled ? { ...state, index: i } : state;
}

/**
 * The value of the focused item, or null when nothing can be chosen.
 * @param {MenuState} state
 * @returns {MenuValue|null}
 */
export function chosenValue(state) {
  const item = state.items[state.index];
  return item && !item.disabled ? item.value : null;
}

/** What a key press does in a menu: a focus move, choose, cancel or nothing. */
export function menuKey(key) {
  switch (key) {
    case 'ArrowDown': return { move: 1 };
    case 'ArrowUp': return { move: -1 };
    case 'Home': return { edge: 'first' };
    case 'End': return { edge: 'last' };
    case 'Enter':
    case ' ': return { choose: true };
    case 'Escape':
    case 'Backspace': return { cancel: true };
    default: return null;
  }
}
