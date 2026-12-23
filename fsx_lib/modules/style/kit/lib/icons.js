// SPDX-License-Identifier: Apache-2.0
// Item pictures for FSX screens: a small set of line icons drawn for FSX
// on a 24-unit grid, plus monogram tints for items without one, and the
// HUD's icons (heart, shield, hunger, thirst). Pure data and lookups, no
// DOM; components/icon.js turns an icon into SVG nodes.
//
// Every icon uses the same pen: a 1.6-unit round stroke in the text
// colour, and an optional tint fill in the item's accent colour. Shapes
// are only path, rect and circle, so nothing here can carry markup.

/** @typedef {{ tag: 'path'|'rect'|'circle', attrs: Readonly<Record<string, string>>, paint: 'stroke'|'tint'|'both'|'solid' }} IconShape */
/** @typedef {{ name: string, accent: string, shapes: ReadonlyArray<IconShape> }} Icon */

const shape = (tag, paint, attrs) => Object.freeze({ tag, paint, attrs: Object.freeze(attrs) });
const icon = (name, accent, shapes) => Object.freeze({ name, accent, shapes: Object.freeze(shapes) });

const WATER = icon('water', '#86a9c9', [
  shape('path', 'tint', { d: 'M7.5 13.25c1.5 1 3 1 4.5 0s3-1 4.5 0v6.25a2.25 2.25 0 0 1-2.25 2.25h-4.5A2.25 2.25 0 0 1 7.5 19.5Z' }),
  shape('rect', 'both', { x: '9.75', y: '1.75', width: '4.5', height: '2.5', rx: '0.75' }),
  shape('path', 'stroke', { d: 'M10.25 4.25v1.5c0 .9-.6 1.5-1.3 2.1-.85.75-1.45 1.75-1.45 3.05v8.6a2.25 2.25 0 0 0 2.25 2.25h4.5a2.25 2.25 0 0 0 2.25-2.25v-8.6c0-1.3-.6-2.3-1.45-3.05-.7-.6-1.3-1.2-1.3-2.1v-1.5' }),
  shape('path', 'stroke', { d: 'M7.5 13.25c1.5 1 3 1 4.5 0s3-1 4.5 0' }),
  shape('path', 'stroke', { d: 'M9.9 15.75v2.75', opacity: '0.55' }),
]);

const BREAD = icon('bread', '#cfa66d', [
  shape('path', 'both', { d: 'M5 18.5h14a2 2 0 0 0 2-2v-3.25C21 9.3 17 6.75 12 6.75S3 9.3 3 13.25v3.25a2 2 0 0 0 2 2Z' }),
  shape('path', 'stroke', { d: 'M8.1 9.5l1.6 2.7' }),
  shape('path', 'stroke', { d: 'M11.4 8.8l1.6 2.9' }),
  shape('path', 'stroke', { d: 'M14.7 9.5l1.6 2.7' }),
  shape('path', 'stroke', { d: 'M5.5 15.75h13', opacity: '0.45' }),
]);

const BANDAGE = icon('bandage', '#ff4d6a', [
  shape('rect', 'both', { x: '2', y: '8.25', width: '20', height: '7.5', rx: '3.75', transform: 'rotate(-45 12 12)' }),
  shape('rect', 'both', { x: '8.5', y: '8.25', width: '7', height: '7.5', transform: 'rotate(-45 12 12)' }),
  shape('circle', 'solid', { cx: '10.4', cy: '10.6', r: '0.6', transform: 'rotate(-45 12 12)' }),
  shape('circle', 'solid', { cx: '13.6', cy: '10.6', r: '0.6', transform: 'rotate(-45 12 12)' }),
  shape('circle', 'solid', { cx: '10.4', cy: '13.4', r: '0.6', transform: 'rotate(-45 12 12)' }),
  shape('circle', 'solid', { cx: '13.6', cy: '13.4', r: '0.6', transform: 'rotate(-45 12 12)' }),
]);

// HUD icons: health, armour, hunger and thirst, in the same pen.
const HEART = icon('heart', '#ff4d6a', [
  shape('path', 'both', { d: 'M12 20.25s-7.75-4.5-7.75-10.4A4.1 4.1 0 0 1 12 7.6a4.1 4.1 0 0 1 7.75 2.25c0 5.9-7.75 10.4-7.75 10.4Z' }),
  shape('path', 'stroke', { d: 'M7.25 12.5h2.5l1.25-2.25 2 4.5 1.25-2.25h2.5', opacity: '0.7' }),
]);

const SHIELD = icon('shield', '#9fb3c8', [
  shape('path', 'both', { d: 'M12 2.75l7.25 2.75v5.6c0 4.75-3.1 8.45-7.25 10.15-4.15-1.7-7.25-5.4-7.25-10.15V5.5Z' }),
  shape('path', 'stroke', { d: 'M12 6.25v12', opacity: '0.5' }),
  shape('path', 'stroke', { d: 'M8 10.25h8', opacity: '0.5' }),
]);

const HUNGER = icon('hunger', '#cfa66d', [
  shape('path', 'tint', { d: 'M3.75 12.25h16.5a8.25 7 0 0 1-16.5 0Z' }),
  shape('path', 'stroke', { d: 'M3.75 12.25h16.5a8.25 7 0 0 1-16.5 0Z' }),
  shape('path', 'stroke', { d: 'M8.5 21.25h7' }),
  shape('path', 'stroke', { d: 'M9.25 3.25c-1 1.25.9 2.25 0 3.75', opacity: '0.6' }),
  shape('path', 'stroke', { d: 'M13 3.25c-1 1.25.9 2.25 0 3.75', opacity: '0.6' }),
  shape('path', 'stroke', { d: 'M16.75 3.25c-1 1.25.9 2.25 0 3.75', opacity: '0.6' }),
]);

const THIRST = icon('thirst', '#86a9c9', [
  shape('path', 'both', { d: 'M12 2.75c3.4 4.4 6 7.6 6 11.4a6 6 0 0 1-12 0c0-3.8 2.6-7 6-11.4Z' }),
  shape('path', 'stroke', { d: 'M9.1 14.75a3 3 0 0 0 2.65 2.85', opacity: '0.6' }),
]);

/** Every drawn icon by name. A Map, so names such as `constructor` find nothing. */
export const ICONS = new Map([WATER, BREAD, BANDAGE, HEART, SHIELD, HUNGER, THIRST].map((i) => [i.name, i]));

/**
 * Quiet tints for monograms, one per item ID (see text.js pattern()): a
 * fill and an accent line, all low in saturation so no item shouts.
 */
export const TINTS = Object.freeze([
  Object.freeze({ fill: 'rgb(120 132 150 / 0.22)', accent: '#8d9bb0' }),
  Object.freeze({ fill: 'rgb(150 128 112 / 0.22)', accent: '#b39a86' }),
  Object.freeze({ fill: 'rgb(116 140 122 / 0.22)', accent: '#8fa996' }),
  Object.freeze({ fill: 'rgb(144 118 140 / 0.22)', accent: '#ad91a8' }),
  Object.freeze({ fill: 'rgb(150 144 112 / 0.22)', accent: '#b0a982' }),
  Object.freeze({ fill: 'rgb(112 136 146 / 0.22)', accent: '#89a5b0' }),
]);

/**
 * The icon called `name`, or null.
 * @param {unknown} name
 * @returns {Icon|null}
 */
export function iconFor(name) {
  return typeof name === 'string' ? ICONS.get(name) ?? null : null;
}
