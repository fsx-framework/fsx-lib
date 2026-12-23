// SPDX-License-Identifier: Apache-2.0
// <fsx-meter label="Weight" value="1500" max="5000" format="mass|count|percent">
// A progress or weight bar. White while there is room; it shifts towards
// red from 80 % and is solid red at full, where the value turns
// bold (the text stays white: it must read over any scene). Only the
// fill's scale and its colour layers' opacity animate.

import { meterState } from '../lib/meter.js';
import { formatMass } from '../lib/text.js';
import { define, h, shadow } from './base.js';

const CSS = `
:host { display: block; }
.row { display: flex; align-items: baseline; justify-content: space-between; gap: var(--fsx-space-2); font-size: var(--fsx-text-xs); }
.label { color: var(--fsx-color-text-muted); font-weight: var(--fsx-weight-medium); }
.value {
  font-family: var(--fsx-font-display); font-variant-numeric: tabular-nums; font-size: var(--fsx-text-s);
  font-weight: var(--fsx-weight-medium);
}
.track {
  position: relative; margin-top: var(--fsx-space-1); height: 0.4375rem; border-radius: 999px; overflow: hidden;
  background: var(--fsx-glass-sunken); box-shadow: inset 0 0 0 1px var(--fsx-hairline), inset 0 1px 2px rgb(0 0 0 / 0.55);
}
.fill {
  position: absolute; inset: 0; border-radius: inherit;
  transform-origin: left center; transform: scaleX(var(--ratio, 0));
  transition: transform var(--fsx-duration-slow) var(--fsx-ease-out);
}
.fill::before, .fill::after { content: ''; position: absolute; inset: 0; border-radius: inherit; transition: opacity var(--fsx-duration) var(--fsx-ease); }
.fill::before { background: linear-gradient(180deg, #ffffff, #c9c9d0); }
.fill::after { background: linear-gradient(180deg, var(--fsx-color-error-text), var(--fsx-color-error)); opacity: 0; }
:host([level="warn"]) .fill::after { opacity: 0.75; }
:host([level="full"]) .fill::after, :host([level="over"]) .fill::after { opacity: 1; }
:host([level="full"]) .value, :host([level="over"]) .value { font-weight: var(--fsx-weight-bold); }
`;

/** The visible value text for a meter state and format. */
export function meterText(state, format) {
  if (format === 'mass') return `${formatMass(state.value)} / ${formatMass(state.max)}`;
  if (format === 'percent') return `${state.percent} %`;
  return `${state.value} / ${state.max}`;
}

export class FsxMeter extends HTMLElement {
  static get observedAttributes() { return ['label', 'value', 'max', 'format']; }

  constructor() {
    super();
    const root = shadow(this, CSS);
    this.$label = h('span', { class: 'label', part: 'label' });
    this.$value = h('span', { class: 'value', part: 'value' });
    this.$fill = h('div', { class: 'fill', part: 'fill' });
    this.$track = h('div', { class: 'track', part: 'track', role: 'meter', 'aria-valuemin': '0' }, [this.$fill]);
    root.append(h('div', { class: 'row' }, [this.$label, this.$value]), this.$track);
  }

  // The host's own `level` attribute is set here, never in the
  // constructor (a created element must not gain attributes there).
  connectedCallback() { this.render(); }

  attributeChangedCallback() { this.render(); }

  render() {
    const state = meterState(Number(this.getAttribute('value')), Number(this.getAttribute('max')));
    const text = meterText(state, this.getAttribute('format'));
    const name = this.getAttribute('label') ?? '';
    this.$label.textContent = name;
    this.$value.textContent = text;
    this.$fill.style.setProperty('--ratio', String(state.ratio));
    this.$track.setAttribute('aria-label', name);
    this.$track.setAttribute('aria-valuemax', String(state.max));
    this.$track.setAttribute('aria-valuenow', String(Math.min(state.value, state.max)));
    this.$track.setAttribute('aria-valuetext', text);
    if (this.getAttribute('level') !== state.level) this.setAttribute('level', state.level);
  }
}

define('fsx-meter', FsxMeter);
