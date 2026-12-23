// SPDX-License-Identifier: Apache-2.0
// Calendar dates as `YYYY-MM-DD` for date fields. Pure functions: no DOM,
// no time zone (a date is a day, not an instant). Ages count whole years;
// a 29 February birthday counts on 1 March in a common year, as the FSX
// core counts them.

export const MONTHS = Object.freeze([
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
]);

const leap = (y) => (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0;

/** Days in month `m` (1-12) of year `y`. */
export function daysIn(y, m) {
  return [31, leap(y) ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1];
}

/** `{ y, m, d }` of a `YYYY-MM-DD` calendar date (years 1-9999), or null. */
export function parseIso(text) {
  if (typeof text !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(text)) return null;
  const [y, m, d] = text.split('-').map(Number);
  if (y < 1 || m < 1 || m > 12 || d < 1 || d > daysIn(y, m)) return null;
  return { y, m, d };
}

/** `YYYY-MM-DD` of `{ y, m, d }`. */
export function iso({ y, m, d }) {
  return `${String(y).padStart(4, '0')}-${String(m).padStart(2, '0')}-${String(d).padStart(2, '0')}`;
}

const key = ({ y, m, d }) => y * 10000 + m * 100 + d;

/** Negative, zero or positive as `a` is before, on or after `b`. */
export function compare(a, b) {
  return key(a) - key(b);
}

/** The next (`step` 1) or previous (-1) day. */
export function addDay({ y, m, d }, step) {
  if (step > 0) {
    if (d < daysIn(y, m)) return { y, m, d: d + 1 };
    return m < 12 ? { y, m: m + 1, d: 1 } : { y: y + 1, m: 1, d: 1 };
  }
  if (d > 1) return { y, m, d: d - 1 };
  if (m > 1) return { y, m: m - 1, d: daysIn(y, m - 1) };
  return { y: y - 1, m: 12, d: 31 };
}

/** Whole years from `birth` to `today`, or null before birth. */
export function ageOn(birth, today) {
  if (compare(today, birth) < 0) return null;
  const had = today.m * 100 + today.d >= birth.m * 100 + birth.d;
  return today.y - birth.y - (had ? 0 : 1);
}

/**
 * The birth dates whose age on `today` is from `minAge` to `maxAge`:
 * `{ min, max }` as `{ y, m, d }` (min is the oldest).
 */
export function birthBounds(today, minAge, maxAge) {
  const near = (y) => ({ y, m: today.m, d: Math.min(today.d, daysIn(y, today.m)) });
  let max = near(today.y - minAge);
  while (ageOn(max, today) < minAge) max = addDay(max, -1);
  while (ageOn(addDay(max, 1), today) >= minAge) max = addDay(max, 1);
  let min = near(today.y - maxAge - 1);
  while (ageOn(min, today) > maxAge) min = addDay(min, 1);
  while (ageOn(addDay(min, -1), today) <= maxAge) min = addDay(min, -1);
  return { min, max };
}

/** `date` moved inside `[min, max]`. */
export function clampDate(date, min, max) {
  if (min && compare(date, min) < 0) return { ...min };
  if (max && compare(date, max) > 0) return { ...max };
  return { ...date };
}

/** `{ y, m, d }` with the day cut to the month's length. */
export function fit(y, m, d) {
  return { y, m, d: Math.min(d, daysIn(y, m)) };
}
