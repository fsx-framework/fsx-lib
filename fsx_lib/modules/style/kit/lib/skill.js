// SPDX-License-Identifier: Apache-2.0
// The skill check's rules: a marker sweeps once round a ring from the
// top; the player presses the stage's key while it is inside the target
// zone. Too early, too late or the wrong key fails the check. Pure: the
// component passes in the clock and the random source.

/** Milliseconds one sweep takes at speed 1. */
export const BASE_PERIOD_MS = 1800;

/** Milliseconds one sweep takes at `speed` (0.25 to 5). */
export function periodMs(speed) {
  const s = Number.isFinite(speed) ? Math.min(5, Math.max(0.25, speed)) : 1;
  return Math.round(BASE_PERIOD_MS / s);
}

/**
 * A target zone of `area` degrees (5 to 180), never at the very start of
 * the sweep: `{ start, end }` in degrees from the top, clockwise.
 */
export function makeZone(area, random = Math.random) {
  const size = Math.min(180, Math.max(5, Number(area) || 40));
  const lo = 100;
  const hi = 345 - size;
  const start = Math.round(lo + random() * Math.max(0, hi - lo));
  return { start, end: start + size };
}

/** Where the marker is `elapsed` ms into a sweep of `period` ms, in degrees. */
export function angleAt(elapsed, period) {
  return Math.max(0, (360 * elapsed) / period);
}

/** 'early', 'hit' or 'late' for the marker at `angle` and `zone`. */
export function judge(angle, zone) {
  if (angle < zone.start) return 'early';
  return angle <= zone.end ? 'hit' : 'late';
}

/** The key a stage asks for, from `keys`. */
export function pickKey(keys, random = Math.random) {
  return keys[Math.min(keys.length - 1, Math.floor(random() * keys.length))];
}

/**
 * The stages from the client script, checked: `[{ area, speed }]`, at
 * most 10, or [] when there is nothing usable.
 */
export function normalizeStages(stages) {
  if (!Array.isArray(stages)) return [];
  return stages.slice(0, 10)
    .filter((s) => s && Number.isFinite(s.area) && Number.isFinite(s.speed))
    .map((s) => ({ area: Math.min(180, Math.max(5, s.area)), speed: Math.min(5, Math.max(0.25, s.speed)) }));
}

/** Keys from the client script: single lower-case letters or digits, else ['e']. */
export function normalizeKeys(keys) {
  const out = Array.isArray(keys) ? keys.filter((k) => typeof k === 'string' && /^[a-z0-9]$/i.test(k)).map((k) => k.toLowerCase()) : [];
  return out.length > 0 ? out.slice(0, 8) : ['e'];
}
