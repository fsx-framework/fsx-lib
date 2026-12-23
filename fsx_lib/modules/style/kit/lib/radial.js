// SPDX-License-Identifier: Apache-2.0
// The radial menu's geometry: which items a page of the ring shows,
// where each sits, and which one the pointer points at. Pure: no DOM.
// Angles run clockwise from the top, in radians.

/** Most slots on one ring; a longer list pages with a "More" slot. */
export const PAGE = 8;

/**
 * The slots of page `page` of `items`: `{ entries, pages, page }`, each
 * entry `{ index, item }` (index into items) or `{ index: null, more:
 * true }` for the slot that turns the page.
 */
export function radialPage(items, page = 0) {
  if (items.length <= PAGE) {
    return { entries: items.map((item, index) => ({ index, item })), pages: 1, page: 0 };
  }
  const per = PAGE - 1;
  const pages = Math.ceil(items.length / per);
  const p = ((page % pages) + pages) % pages;
  const entries = items.slice(p * per, p * per + per).map((item, k) => ({ index: p * per + k, item }));
  entries.push({ index: null, more: true });
  return { entries, pages, page: p };
}

/**
 * Where `n` slots sit on a ring of `radius`: `{ x, y, angle }` each,
 * the first at the top, then clockwise. x grows right, y grows down.
 */
export function ringPositions(n, radius = 1) {
  return Array.from({ length: n }, (_, i) => {
    const angle = (2 * Math.PI * i) / Math.max(1, n);
    const x = Math.round(Math.sin(angle) * radius * 1000) / 1000;
    const y = Math.round(-Math.cos(angle) * radius * 1000) / 1000;
    return { x: x === 0 ? 0 : x, y: y === 0 ? 0 : y, angle };
  });
}

/**
 * The slot (0 to n-1) whose direction is nearest the pointer at (dx, dy)
 * from the centre, or -1 inside the dead zone of radius `dead`.
 */
export function sectorAt(dx, dy, n, dead = 0) {
  if (n < 1 || Math.hypot(dx, dy) <= dead) return -1;
  const turn = 2 * Math.PI;
  const angle = (Math.atan2(dx, -dy) + turn) % turn;
  return Math.round(angle / (turn / n)) % n;
}
