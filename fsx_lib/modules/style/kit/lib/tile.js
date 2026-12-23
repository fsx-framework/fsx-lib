// SPDX-License-Identifier: Apache-2.0
// The words an item tile shows, from its attributes. Pure: the
// <fsx-item-tile> component renders them with textContent.

import { formatMass, formatQuantity, label } from './text.js';

const AMMO_MAX = 9999;

/** A whole number from min to max in an attribute string, or null. */
function count(value, min, max) {
  if (value === null || value === undefined || value === '') return null;
  const n = Number(value);
  return Number.isInteger(n) && n >= min && n <= max ? n : null;
}

/** How worn an item is: `good` from 60 %, `worn` from 25 %, else `bad`. */
export function wear(condition) {
  if (condition >= 60) return 'good';
  return condition >= 25 ? 'worn' : 'bad';
}

/**
 * `attrs` holds the tile's attribute strings (or null): item, label,
 * quantity, weight (grams for the whole stack), hotkey and note (a short
 * text such as a price, shown where the weight goes), condition (0-100) and
 * ammo (rounds in a weapon, shown where the quantity goes). Returns
 * `{ empty, quantity, weight, note, hotkey, name }` as display strings, and
 * `condition` and `ammo` as numbers or null;
 * an unknown or negative weight shows nothing rather than a guess.
 * @param {Record<string, string|null|undefined>} attrs
 */
export function tileText(attrs) {
  const empty = !attrs.item;
  const quantity = Number.parseInt(attrs.quantity ?? '0', 10);
  const grams = Number(attrs.weight ?? Number.NaN);
  const key = Number(attrs.hotkey ?? Number.NaN);
  return {
    empty,
    quantity: empty ? '' : formatQuantity(quantity),
    weight: empty || attrs.weight === '' || !Number.isInteger(grams) || grams < 0 ? '' : formatMass(grams),
    note: empty ? '' : (label(attrs.note, 24) ?? ''),
    hotkey: Number.isInteger(key) && key >= 1 && key <= 9 ? String(key) : '',
    name: empty ? '' : (attrs.label ?? ''),
    condition: empty ? null : count(attrs.condition, 0, 100),
    ammo: empty ? null : count(attrs.ammo, 0, AMMO_MAX),
  };
}
