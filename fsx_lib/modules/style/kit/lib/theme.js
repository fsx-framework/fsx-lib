// SPDX-License-Identifier: Apache-2.0
// The owner's look as CSS custom properties. Every tint of a colour is
// worked out from it, so one setting changes all of them. Pure: no DOM.

export const DEFAULT_ACCENT = '#cb0219';
const COLOUR = /^#[0-9a-f]{6}$/i;
const SCROLLBAR = Object.freeze({ hidden: '0rem', thin: '0.4375rem' });
const OVERLAY = '#1e1f24'; // the overlay fill over a white scene: text is hardest to read there
const READABLE = 4.5; // WCAG contrast for text

const channels = (hex) => [1, 3, 5].map((i) => Number.parseInt(hex.slice(i, i + 2), 16));
const hexOf = (rgb) => `#${rgb.map((c) => Math.round(c).toString(16).padStart(2, '0')).join('')}`;
const alpha = (hex, a) => `rgb(${channels(hex).join(' ')} / ${a})`;

/** `value` as #rrggbb in lower case, or null. */
export const colour = (value) => (COLOUR.test(value ?? '') ? value.toLowerCase() : null);

/** `hex` moved towards `target` (0 black, 255 white) by `share`. */
export function mix(hex, target, share) {
  return hexOf(channels(hex).map((c) => c + (target - c) * share));
}

function luminance(hex) {
  const [r, g, b] = channels(hex).map((c) => {
    const v = c / 255;
    return v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4;
  });
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

/** The WCAG contrast of two colours, 1 to 21. */
export function contrast(a, b) {
  const [hi, lo] = [luminance(a), luminance(b)].sort((x, y) => y - x);
  return (hi + 0.05) / (lo + 0.05);
}

/** Whether black text reads better than white on `hex`. */
export function wantsDarkText(hex) {
  return contrast(hex, '#000000') > contrast(hex, '#ffffff');
}

/** `hex` with its HSL lightness set to `l`: the same hue, not a pastel. */
function withLightness(hex, l) {
  const rgb = channels(hex).map((c) => c / 255);
  const [hi, lo] = [Math.max(...rgb), Math.min(...rgb)];
  const chroma = hi - lo;
  if (chroma === 0) return hexOf([l, l, l].map((c) => c * 255));
  const saturation = chroma / (1 - Math.abs(hi + lo - 1));
  const next = saturation * (1 - Math.abs(2 * l - 1));
  return hexOf(rgb.map((c) => (l + ((c - (hi + lo) / 2) / chroma) * next) * 255));
}

/** `hex`, made lighter only as far as text of it needs on an overlay. */
export function readable(hex) {
  const rgb = channels(hex);
  let out = hex;
  for (let l = (Math.max(...rgb) + Math.min(...rgb)) / 510; contrast(out, OVERLAY) < READABLE && l < 1; l += 0.01) out = withLightness(hex, Math.min(1, l));
  return out;
}

/** Every accent property for the accent colour `hex`. */
export function accentProperties(hex) {
  const text = readable(hex);
  return {
    '--fsx-color-accent': hex,
    '--fsx-color-accent-top': mix(hex, 255, 0.06),
    '--fsx-color-accent-hover': mix(hex, 0, 0.2),
    '--fsx-color-accent-text': text,
    '--fsx-color-accent-glow': alpha(hex, 0.42),
    '--fsx-color-accent-edge': alpha(text, 0.55),
    '--fsx-color-accent-soft': alpha(hex, 0.2),
    '--fsx-color-on-accent': wantsDarkText(hex) ? '#0a0a0b' : '#f5f5f6',
  };
}

export const ACCENT_NAMES = Object.freeze(Object.keys(accentProperties(DEFAULT_ACCENT)));

/** The error colour's properties; null for each without a colour. */
function errorProperties(hex) {
  const text = hex && readable(hex);
  return {
    '--fsx-color-error': hex,
    '--fsx-color-error-text': text,
    '--fsx-color-error-edge': hex && alpha(text, 0.6),
    '--fsx-color-error-soft': hex && alpha(hex, 0.2),
  };
}

/**
 * The properties of `theme` ({ accent, scrollbar, info, success, warning,
 * error }); null means the token's own value. Values that make no sense
 * count as not set.
 */
export function themeProperties(theme) {
  return {
    '--fsx-scrollbar-size': SCROLLBAR[theme?.scrollbar] ?? SCROLLBAR.hidden,
    ...accentProperties(colour(theme?.accent) ?? DEFAULT_ACCENT),
    '--fsx-color-info': colour(theme?.info),
    '--fsx-color-success': colour(theme?.success),
    '--fsx-color-warning': colour(theme?.warning),
    ...errorProperties(colour(theme?.error)),
  };
}
