// SPDX-License-Identifier: Apache-2.0
// Times of day as `HH:MM`, always on the 24-hour clock; only the labels
// follow the player's clock. Pure functions: no DOM.

const two = (n) => String(n).padStart(2, '0');

/** Minutes since midnight of a `HH:MM` time, or null. */
export function parseTime(text) {
  const m = /^(\d{2}):(\d{2})$/.exec(typeof text === 'string' ? text : '');
  if (!m) return null;
  const [hour, minute] = [Number(m[1]), Number(m[2])];
  return hour < 24 && minute < 60 ? hour * 60 + minute : null;
}

/** `HH:MM` of minutes since midnight. */
export function timeText(minutes) {
  return `${two(Math.floor(minutes / 60))}:${two(minutes % 60)}`;
}

/** An hour as the player reads it: "13", or "1 PM" on a 12-hour clock. */
export function hourLabel(hour, clock = '24') {
  if (clock !== '12') return two(hour);
  return `${hour % 12 === 0 ? 12 : hour % 12} ${hour < 12 ? 'AM' : 'PM'}`;
}

/** The hours a time from `min` to `max` (minutes) can have. */
export function hoursIn(min, max) {
  const out = [];
  for (let hour = Math.floor(min / 60); hour <= Math.floor(max / 60); hour += 1) out.push(hour);
  return out;
}

/**
 * The minutes to offer in `hour`: each `step`, inside the range, and
 * `current` when it falls between two steps.
 */
export function minutesIn(hour, min, max, step, current = null) {
  const out = [];
  for (let minute = 0; minute < 60; minute += 1) {
    const at = hour * 60 + minute;
    if (at < min || at > max) continue;
    if (minute % step === 0 || at === current) out.push(minute);
  }
  // a range smaller than a step still has its first minute
  return out.length > 0 ? out : [Math.max(min, hour * 60) % 60];
}
