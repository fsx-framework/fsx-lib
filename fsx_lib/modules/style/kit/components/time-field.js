// SPDX-License-Identifier: Apache-2.0
// <fsx-time-field value="18:30" min="08:00" max="22:00" step="15" clock="24">
// A time of day as two lists, hour and minute, always inside [min, max].
// `value` is `HH:MM` on the 24-hour clock whatever `clock` ("24" or "12")
// shows; each change emits `change` with `{ value }`.

import { hourLabel, hoursIn, minutesIn, parseTime, timeText } from '../lib/time.js';
import { define, emit, h, shadow } from './base.js';
import { SELECT_CSS } from './select.js';

const CSS = `
:host { display: block; }
.row { display: grid; grid-template-columns: 6rem auto 4.5rem; align-items: center; gap: var(--fsx-space-2); justify-content: start; }
${SELECT_CSS}
`;

export class FsxTimeField extends HTMLElement {
  static get observedAttributes() { return ['value', 'min', 'max', 'step', 'clock', 'disabled']; }

  constructor() {
    super();
    const root = shadow(this, CSS, { delegatesFocus: true });
    this.$hour = h('select', { 'aria-label': 'Hour', part: 'hour' });
    this.$minute = h('select', { 'aria-label': 'Minute', part: 'minute' });
    for (const s of [this.$hour, this.$minute]) s.addEventListener('change', () => this.pick());
    root.append(h('div', { class: 'row', role: 'group' }, [this.$hour, h('span', { 'aria-hidden': 'true' }, [':']), this.$minute]));
    this.render();
  }

  attributeChangedCallback() { this.render(); }

  get value() { return this.getAttribute('value') || ''; }

  set value(v) { this.setAttribute('value', v); }

  bounds() {
    return { min: parseTime(this.getAttribute('min')) ?? 0, max: parseTime(this.getAttribute('max')) ?? 1439 };
  }

  pick() {
    const { min, max } = this.bounds();
    const at = Number(this.$hour.value) * 60 + Number(this.$minute.value);
    const value = timeText(Math.min(max, Math.max(min, at)));
    if (value === this.value) return this.render();
    this.setAttribute('value', value);
    return emit(this, 'change', { value });
  }

  render() {
    const { min, max } = this.bounds();
    const at = Math.min(max, Math.max(min, parseTime(this.value) ?? min));
    const step = Math.min(30, Math.max(1, Number(this.getAttribute('step')) || 5));
    const hour = Math.floor(at / 60);
    const fill = (select, items, selected) => {
      select.replaceChildren(...items.map(([value, text]) => {
        const o = h('option', { value: String(value) }, [text]);
        o.selected = value === selected;
        return o;
      }));
      select.disabled = this.hasAttribute('disabled');
    };
    fill(this.$hour, hoursIn(min, max).map((v) => [v, hourLabel(v, this.getAttribute('clock') ?? '24')]), hour);
    fill(this.$minute, minutesIn(hour, min, max, step, at).map((v) => [v, String(v).padStart(2, '0')]), at % 60);
  }

  focus(options) { this.$hour.focus(options); }
}

define('fsx-time-field', FsxTimeField);
