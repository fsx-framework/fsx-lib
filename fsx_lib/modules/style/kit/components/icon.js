// SPDX-License-Identifier: Apache-2.0
// SVG nodes for an item picture from lib/icons.js. Built element by
// element with createElementNS from fixed data: no markup is parsed.

import { iconFor } from '../lib/icons.js';
import { glyphOf } from '../lib/names.js';

const NS = 'http://www.w3.org/2000/svg';

/** Shadow styles for a drawn icon: the pen, and the accent as a tint. */
export const ICON_CSS = `
svg.icon { width: 100%; height: 100%; overflow: visible; }
svg.icon .stroke, svg.icon .both { fill: none; stroke: currentColor; stroke-width: 1.6; stroke-linecap: round; stroke-linejoin: round; }
svg.icon .tint { fill: var(--icon-accent, currentColor); fill-opacity: 0.3; stroke: none; }
svg.icon .both { fill: var(--icon-accent, currentColor); fill-opacity: 0.16; }
svg.icon .solid { fill: currentColor; stroke: none; }
svg.spin { animation: icon-spin 1.4s linear infinite; }
svg.pulse { animation: icon-pulse 1.4s var(--fsx-ease) infinite; }
svg.bounce { animation: icon-bounce 1s var(--fsx-ease-out) infinite alternate; }
svg.shake { animation: icon-shake 0.9s var(--fsx-ease) infinite; }
@keyframes icon-spin { to { transform: rotate(360deg); } }
@keyframes icon-pulse { 50% { transform: scale(0.8); opacity: 0.55; } }
@keyframes icon-bounce { from { transform: translateY(8%); } to { transform: translateY(-14%); } }
@keyframes icon-shake { 0%, 60%, 100% { transform: none; } 10%, 30%, 50% { transform: rotate(-12deg); } 20%, 40% { transform: rotate(12deg); } }
@media (prefers-reduced-motion: reduce) { svg.icon { animation: none !important; } }
`;

/** How an icon may move. */
export const MOTIONS = Object.freeze(['spin', 'pulse', 'bounce', 'shake']);

/**
 * An <svg> for the icon `name`, or null when there is none. The accent
 * colour travels as the --icon-accent custom property.
 * @param {unknown} name
 * @returns {SVGSVGElement|null}
 */
export function iconElement(name) {
  return draw(iconFor(name));
}

/**
 * An <svg> for an interface glyph, an item icon or another name for one
 * (lib/names.js), with
 * `color` ('#rrggbb') as its pen and `motion` (MOTIONS) when given, or null
 * when there is none.
 * @param {unknown} name
 * @param {unknown} [color]
 * @param {unknown} [motion]
 * @returns {SVGSVGElement|null}
 */
export function glyphElement(name, color, motion) {
  const svg = draw(glyphOf(name));
  if (svg && typeof color === 'string' && /^#[0-9a-fA-F]{6}$/.test(color)) svg.style.setProperty('color', color);
  if (svg && MOTIONS.includes(motion)) svg.setAttribute('class', `icon ${motion}`);
  return svg;
}

function draw(icon) {
  if (!icon) return null;
  const svg = document.createElementNS(NS, 'svg');
  svg.setAttribute('viewBox', '0 0 24 24');
  svg.setAttribute('class', 'icon');
  svg.setAttribute('aria-hidden', 'true');
  svg.setAttribute('focusable', 'false');
  svg.style.setProperty('--icon-accent', icon.accent);
  for (const part of icon.shapes) {
    const node = document.createElementNS(NS, part.tag);
    for (const [key, value] of Object.entries(part.attrs)) node.setAttribute(key, value);
    node.setAttribute('class', part.paint);
    svg.append(node);
  }
  return svg;
}
