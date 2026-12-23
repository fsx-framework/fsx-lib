// SPDX-License-Identifier: Apache-2.0
// The pop of a HUD part that joins others or comes loose in Edit Mode, the
// same in the editor and on the part itself. Pure: no DOM.

export const POP = Object.freeze({ id: 'pop', duration: 380, easing: 'ease-out', composite: 'add' });

/** Out of a shape a part swells and settles; into one everything dips, then springs back. */
export function popFrames(out) {
  const scales = out ? [1, 1.16, 0.97, 1] : [1, 0.86, 1.07, 1];
  return scales.map((s, i) => ({ transform: `scale(${s})`, offset: [0, 0.35, 0.7, 1][i] }));
}
