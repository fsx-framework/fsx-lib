// SPDX-License-Identifier: Apache-2.0
// State of a progress or weight bar (<fsx-meter>). Pure.

/** @typedef {'ok'|'warn'|'full'|'over'} MeterLevel */
/** @typedef {{ value: number, max: number, ratio: number, percent: number, level: MeterLevel }} MeterState */

/**
 * `value` against `max`: the bar's fill ratio (0..1), a whole percentage
 * for screen readers, and a level for colour: warn from `warnAt`, full at
 * max, over beyond it. A missing or non-positive max reads as empty.
 * @param {number} value
 * @param {number} max
 * @returns {MeterState}
 */
export function meterState(value, max, warnAt = 0.8) {
  const v = Number.isFinite(value) ? Math.max(0, value) : 0;
  const m = Number.isFinite(max) && max > 0 ? max : 0;
  const raw = m === 0 ? 0 : v / m;
  let level = 'ok';
  if (raw > 1) level = 'over';
  else if (m > 0 && raw === 1) level = 'full';
  else if (raw >= warnAt) level = 'warn';
  return {
    value: v,
    max: m,
    ratio: Math.min(1, raw),
    percent: Math.round(Math.min(1, raw) * 100),
    level,
  };
}

/**
 * Where `value` sits between `min` and `max`, 0 to 1: the fill of a range
 * input's track (the --fill property of .fsx-range).
 */
export function rangeFill(value, min, max) {
  const v = Number(value);
  const lo = Number(min);
  const hi = Number(max);
  if (!Number.isFinite(v) || !Number.isFinite(lo) || !Number.isFinite(hi)) return 0;
  if (hi <= lo) return v >= hi ? 1 : 0; // a range of one value is full
  return Math.min(1, Math.max(0, (v - lo) / (hi - lo)));
}
