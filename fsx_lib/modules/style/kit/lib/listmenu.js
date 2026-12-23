// SPDX-License-Identifier: Apache-2.0
// The list menu's keyboard state: the highlighted option, each option's
// scroll position through its values and each checkbox. Pure and
// immutable; listKey() returns the next state and the event the key
// raised. Indexes in events are 1-based, as the client script counts.

/** @typedef {{ label: string, values?: { label: string }[], scrollIndex?: number, checked?: boolean }} ListOption */
/** @typedef {{ index: number, scroll: (number|null)[], checked: (boolean|null)[] }} ListState */

const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));

/**
 * The state for a menu `{ index, options }` from the client script
 * (index and scrollIndex 1-based).
 * @returns {ListState}
 */
export function createListState(menu) {
  const options = Array.isArray(menu?.options) ? menu.options : [];
  const n = options.length;
  return {
    index: n === 0 ? 0 : clamp((Number.isInteger(menu.index) ? menu.index : 1) - 1, 0, n - 1),
    scroll: options.map((o) => (Array.isArray(o.values) && o.values.length > 0
      ? clamp((Number.isInteger(o.scrollIndex) ? o.scrollIndex : 1) - 1, 0, o.values.length - 1) : null)),
    checked: options.map((o) => (typeof o.checked === 'boolean' ? o.checked : null)),
  };
}

/**
 * What `key` does: `{ state, event }`, event being `{ type: 'move'|
 * 'scroll'|'check'|'select'|'close', index, scrollIndex?, checked?,
 * key? }` or null for a key the menu ignores.
 * @param {ListState} state
 * @param {ListOption[]} options
 */
export function listKey(state, options, key) {
  const n = options.length;
  const i = state.index;
  const none = { state, event: null };
  if (n === 0) return key === 'Escape' || key === 'Backspace' ? { state, event: { type: 'close', key } } : none;
  switch (key) {
    case 'ArrowDown':
    case 'ArrowUp': {
      const index = (i + (key === 'ArrowDown' ? 1 : -1) + n) % n;
      return { state: { ...state, index }, event: { type: 'move', index: index + 1 } };
    }
    case 'Home':
    case 'End': {
      const index = key === 'Home' ? 0 : n - 1;
      return index === i ? none : { state: { ...state, index }, event: { type: 'move', index: index + 1 } };
    }
    case 'ArrowLeft':
    case 'ArrowRight': {
      const values = options[i].values;
      if (state.scroll[i] === null || !values) return none;
      const at = (state.scroll[i] + (key === 'ArrowRight' ? 1 : -1) + values.length) % values.length;
      const scroll = state.scroll.map((s, j) => (j === i ? at : s));
      return { state: { ...state, scroll }, event: { type: 'scroll', index: i + 1, scrollIndex: at + 1 } };
    }
    case 'Enter':
    case ' ': {
      if (state.checked[i] !== null) {
        const value = !state.checked[i];
        const checked = state.checked.map((c, j) => (j === i ? value : c));
        return { state: { ...state, checked }, event: { type: 'check', index: i + 1, checked: value } };
      }
      return { state, event: { type: 'select', index: i + 1 } };
    }
    case 'Escape':
    case 'Backspace':
      return { state, event: { type: 'close', key } };
    default:
      return none;
  }
}

/** The description to show: the scrolled value's, else the option's. */
export function listDescription(state, options) {
  const o = options[state.index];
  if (!o) return '';
  const value = state.scroll[state.index] !== null ? o.values?.[state.scroll[state.index]] : null;
  return value?.description || o.description || '';
}
