// SPDX-License-Identifier: Apache-2.0
// Where a floating element goes: a tooltip beside the thing it describes,
// a context menu at the pointer. Pure: the page measures once and applies
// the result as a transform, so nothing here touches layout.

/** @typedef {{ left: number, top: number, right: number, bottom: number }} Box */
/** @typedef {{ width: number, height: number }} Size */

/**
 * Place a floating box of `size` beside `anchor`, inside a viewport of
 * `view`, keeping `margin` pixels from every edge. It prefers the right
 * side, then the left, then below, then above; when none fits it is
 * clamped into the viewport.
 * @param {Box} anchor
 * @param {Size} size
 * @param {Size} view
 * @returns {{ x: number, y: number, side: 'right'|'left'|'below'|'above' }}
 */
export function placeBeside(anchor, size, view, gap = 12, margin = 8) {
  const fitsX = (x) => x >= margin && x + size.width <= view.width - margin;
  const fitsY = (y) => y >= margin && y + size.height <= view.height - margin;
  const clampX = (x) => clamp(x, margin, view.width - margin - size.width);
  const clampY = (y) => clamp(y, margin, view.height - margin - size.height);
  const middleY = clampY(anchor.top);
  if (fitsX(anchor.right + gap)) return { x: anchor.right + gap, y: middleY, side: 'right' };
  if (fitsX(anchor.left - gap - size.width)) return { x: anchor.left - gap - size.width, y: middleY, side: 'left' };
  const x = clampX(anchor.left);
  if (fitsY(anchor.bottom + gap)) return { x, y: anchor.bottom + gap, side: 'below' };
  return { x, y: clampY(anchor.top - gap - size.height), side: 'above' };
}

/**
 * Place a menu of `size` with its corner at the point (x, y), flipped to
 * the other side of the point when it would leave the viewport.
 * @param {{ x: number, y: number }} point
 * @param {Size} size
 * @param {Size} view
 * @returns {{ x: number, y: number }}
 */
export function placeAt(point, size, view, margin = 8) {
  let x = point.x;
  let y = point.y;
  if (x + size.width > view.width - margin) x = point.x - size.width;
  if (y + size.height > view.height - margin) y = point.y - size.height;
  return {
    x: clamp(x, margin, view.width - margin - size.width),
    y: clamp(y, margin, view.height - margin - size.height),
  };
}

function clamp(v, lo, hi) {
  return hi < lo ? lo : Math.min(hi, Math.max(lo, v));
}
