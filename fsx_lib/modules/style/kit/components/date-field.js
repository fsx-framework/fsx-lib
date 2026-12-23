// SPDX-License-Identifier: Apache-2.0
// <fsx-date-field label="Birth date" value="1990-12-10" min="1925-01-02" max="2008-01-01">
// A calendar date as three lists (day, month, year) on the glass look,
// always inside [min, max]: a choice outside is moved to the nearest
// valid day. `value` is `YYYY-MM-DD`; each change emits `change` with
// `{ value }`. Native selects, so keyboard and screen readers behave as
// usual; only opacity and transform animate.

import { clampDate, daysIn, fit, iso, MONTHS, parseIso } from '../lib/date.js';
import { define, emit, h, shadow } from './base.js';

const CSS = `
:host { display: block; }
.label { display: block; margin-bottom: var(--fsx-space-1); color: var(--fsx-color-text-muted); font-size: var(--fsx-text-xs); }
.row { display: grid; grid-template-columns: 4.5rem 1fr 5.5rem; gap: var(--fsx-space-2); }
select {
  width: 100%; min-height: 2.25rem; padding: 0 var(--fsx-space-3); appearance: none;
  border: var(--fsx-border); border-radius: var(--fsx-radius-s);
  background:
    linear-gradient(45deg, transparent 50%, var(--fsx-gray-300) 50%) right 0.9rem center / 0.3rem 0.3rem no-repeat,
    linear-gradient(-45deg, transparent 50%, var(--fsx-gray-300) 50%) right 0.6rem center / 0.3rem 0.3rem no-repeat,
    var(--fsx-glass-sunken);
  box-shadow: inset 0 1px 2px rgb(0 0 0 / 0.45);
  font-family: var(--fsx-font-display); font-variant-numeric: tabular-nums; color: var(--fsx-color-text); cursor: pointer;
}
select:hover { border-color: var(--fsx-hairline-strong); }
select:focus-visible { outline: none; box-shadow: var(--fsx-focus-ring); }
option { background: var(--fsx-ink-800); color: var(--fsx-white); }
`;

export class FsxDateField extends HTMLElement {
  static get observedAttributes() { return ['label', 'value', 'min', 'max']; }

  constructor() {
    super();
    const root = shadow(this, CSS, { delegatesFocus: true });
    this.$label = h('span', { class: 'label', part: 'label', id: 'label' });
    this.$day = h('select', { 'aria-label': 'Day', part: 'day' });
    this.$month = h('select', { 'aria-label': 'Month', part: 'month' });
    this.$year = h('select', { 'aria-label': 'Year', part: 'year' });
    for (const s of [this.$day, this.$month, this.$year]) s.addEventListener('change', () => this.pick());
    root.append(this.$label, h('div', { class: 'row', role: 'group', 'aria-labelledby': 'label' }, [this.$day, this.$month, this.$year]));
    this.render();
  }

  attributeChangedCallback() { this.render(); }

  get value() { return this.getAttribute('value') || ''; }

  set value(v) { this.setAttribute('value', v); }

  bounds() {
    const min = parseIso(this.getAttribute('min')) || { y: 1900, m: 1, d: 1 };
    const max = parseIso(this.getAttribute('max')) || { y: 2100, m: 12, d: 31 };
    return { min, max };
  }

  current() {
    const { min, max } = this.bounds();
    return clampDate(parseIso(this.value) || max, min, max);
  }

  /** The lists changed: the nearest valid date, then render. */
  pick() {
    const { min, max } = this.bounds();
    const date = clampDate(fit(Number(this.$year.value), Number(this.$month.value), Number(this.$day.value)), min, max);
    const value = iso(date);
    if (value !== this.value) {
      this.setAttribute('value', value);
      emit(this, 'change', { value });
    } else {
      this.render();
    }
  }

  render() {
    this.$label.textContent = this.getAttribute('label') || '';
    const { min, max } = this.bounds();
    const date = this.current();
    const fill = (select, items, selected) => {
      select.replaceChildren(...items.map(([value, text]) => {
        const o = h('option', { value: String(value) }, [text]);
        o.selected = value === selected;
        return o;
      }));
    };
    const years = [];
    for (let y = max.y; y >= min.y; y -= 1) years.push([y, String(y)]);
    const months = [];
    for (let m = 1; m <= 12; m += 1) {
      const outside = (date.y === min.y && m < min.m) || (date.y === max.y && m > max.m);
      if (!outside) months.push([m, MONTHS[m - 1]]);
    }
    const days = [];
    for (let d = 1; d <= daysIn(date.y, date.m); d += 1) {
      const t = { y: date.y, m: date.m, d };
      const k = t.y * 10000 + t.m * 100 + t.d;
      if (k >= min.y * 10000 + min.m * 100 + min.d && k <= max.y * 10000 + max.m * 100 + max.d) days.push([d, String(d)]);
    }
    fill(this.$year, years, date.y);
    fill(this.$month, months, date.m);
    fill(this.$day, days, date.d);
  }

  focus(options) { this.$day.focus(options); }
}

define('fsx-date-field', FsxDateField);
