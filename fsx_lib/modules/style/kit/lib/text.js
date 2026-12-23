// SPDX-License-Identifier: Apache-2.0
// Plain text and number formatting for FSX pages. Pure functions: no DOM.
// Every string a component shows goes through textContent; plain() also
// removes characters that could reorder or hide text.

const MAX_TEXT = 240;
const encoder = new TextEncoder();

// C0 and DEL, C1, line and paragraph separators, bidirectional embeddings
// and overrides (U+202A-U+202E) and isolates (U+2066-U+2069): the same
// set the FSX SDK replaces before text reaches a presentation resource.
const UNSAFE = /[\u0000-\u001f\u007f-\u009f\u2028-\u202e\u2066-\u2069]/g;

/** Bytes of `text` in UTF-8. */
export function utf8Length(text) {
  return encoder.encode(text).length;
}

/** `text` cut to at most `maxBytes` UTF-8 bytes on a character boundary. */
export function cutBytes(text, maxBytes) {
  if (utf8Length(text) <= maxBytes) return text;
  let out = '';
  let used = 0;
  for (const ch of text) {
    const size = utf8Length(ch);
    if (used + size > maxBytes) break;
    out += ch;
    used += size;
  }
  return out;
}

/**
 * `value` as plain text, or null if it is not a string. Unsafe characters
 * become spaces; lone surrogates become U+FFFD; long text is cut.
 */
export function plain(value, maxBytes = MAX_TEXT) {
  if (typeof value !== 'string') return null;
  const wellFormed = typeof value.toWellFormed === 'function' ? value.toWellFormed() : value;
  return cutBytes(wellFormed.replace(UNSAFE, ' '), maxBytes);
}

/** A trimmed, non-empty plain string, or null. */
export function label(value, maxBytes = MAX_TEXT) {
  const text = plain(value, maxBytes);
  if (text === null) return null;
  const trimmed = text.trim();
  return trimmed === '' ? null : trimmed;
}

/**
 * One or two letters or digits for a tile monogram: "Water Bottle" -> "WB",
 * "Radio" -> "RA". Punctuation and symbols never become the picture.
 * @param {unknown} name
 * @returns {string}
 */
export function initials(name) {
  const text = label(name, 64);
  if (!text) return '?';
  const words = text
    .split(/[\s_.\-]+/u)
    .map((w) => [...w].filter((ch) => /[\p{L}\p{N}]/u.test(ch)))
    .filter((chars) => chars.length > 0);
  if (words.length === 0) return '?';
  const letters = words.length > 1 ? [words[0][0], words[1][0]] : words[0].slice(0, 2);
  return letters.join('').toLocaleUpperCase('en');
}

/**
 * Grams as "750 g", "1.25 kg" or "12 kg".
 * @param {number} grams
 * @returns {string}
 */
export function formatMass(grams) {
  const g = Number.isFinite(grams) ? Math.max(0, Math.round(grams)) : 0;
  if (g < 1000) return `${g} g`;
  const kg = Number((g / 1000).toFixed(g >= 10000 ? 0 : 2));
  return `${kg} kg`;
}

/** A quantity badge: "" for one, "×12" otherwise. */
export function formatQuantity(n) {
  return Number.isInteger(n) && n > 1 ? `\u00d7${n}` : '';
}

/** A stable pattern number 0..count-1 for an item ID (FNV-1a hash). */
export function pattern(id, count = 6) {
  let h = 0x811c9dc5;
  for (const byte of encoder.encode(String(id ?? ''))) {
    h ^= byte;
    h = Math.imul(h, 0x01000193) >>> 0;
  }
  return h % count;
}
