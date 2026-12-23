// SPDX-License-Identifier: Apache-2.0
// Options of a select: plain values and labels. Pure functions: no DOM.

import { label } from './text.js';

/**
 * `[{ value, label }]` from strings or `{ value, label? }` objects: values
 * are non-empty strings, labels plain text (the value when missing), and
 * each value appears once. At most `max` options.
 * @param {unknown} list
 * @returns {{ value: string, label: string }[]}
 */
export function normalizeOptions(list, max = 200) {
  if (!Array.isArray(list)) return [];
  const out = [];
  const seen = new Set();
  for (const item of list) {
    const raw = typeof item === 'string' ? { value: item } : item;
    if (raw === null || typeof raw !== 'object') continue;
    const value = label(raw.value, 96);
    if (!value || seen.has(value)) continue;
    seen.add(value);
    out.push({ value, label: label(raw.label, 96) || value });
    if (out.length >= max) break;
  }
  return out;
}

/**
 * The options whose label holds every word of `text`, in their own order;
 * those that start with it come first.
 */
export function matching(options, text) {
  const words = String(text ?? '').toLowerCase().split(/\s+/).filter(Boolean);
  if (words.length === 0) return [...options];
  const found = options.filter((o) => words.every((w) => o.label.toLowerCase().includes(w)));
  const first = (o) => o.label.toLowerCase().startsWith(words[0]);
  return [...found.filter(first), ...found.filter((o) => !first(o))];
}

/** `value` when it is one of the options, else `fallback` (or ''). */
export function pickOption(options, value, fallback = '') {
  return options.some((o) => o.value === value) ? value : fallback;
}

/** The value one step from `value` (`step` 1 or -1), wrapping around. */
export function stepOption(options, value, step) {
  if (options.length === 0) return '';
  const i = options.findIndex((o) => o.value === value);
  const next = i < 0 ? 0 : (i + step + options.length) % options.length;
  return options[next].value;
}
