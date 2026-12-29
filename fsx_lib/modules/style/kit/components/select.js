// SPDX-License-Identifier: Apache-2.0
// <fsx-select label="Gender" value="female" variant="segmented|list" placeholder="Choose">
// One value from a set of options on the glass look. Set `options` to
// strings or `{ value, label }` objects. `segmented` (for a few options)
// shows a row of buttons as a radio group, moved with the arrow keys;
// `list` (the default) a native select. Each change emits `change` with
// `{ value }`. Text always goes in as text.

import { normalizeOptions, pickOption, stepOption } from '../lib/select.js';
import { define, emit, h, shadow } from './base.js';

/** The look of a native list, for the other fields made of them too. */
export const SELECT_CSS = `
select {
  width: 100%; min-height: 2.25rem; padding: 0 var(--fsx-space-3); appearance: none;
  border: var(--fsx-border); border-radius: var(--fsx-radius-s);
  background:
    linear-gradient(45deg, transparent 50%, var(--fsx-gray-300) 50%) right 0.9rem center / 0.3rem 0.3rem no-repeat,
    linear-gradient(-45deg, transparent 50%, var(--fsx-gray-300) 50%) right 0.6rem center / 0.3rem 0.3rem no-repeat,
    var(--fsx-glass-sunken);
  box-shadow: inset 0 1px 2px rgb(0 0 0 / 0.45); color: var(--fsx-color-text); font: inherit; cursor: pointer;
}
select:hover { border-color: var(--fsx-hairline-strong); }
select:focus-visible, button:focus-visible { outline: none; box-shadow: var(--fsx-focus-ring); }
option { background: var(--fsx-ink-800); color: var(--fsx-white); }
`;

const CSS = `
:host { display: block; }
.label { display: block; margin-bottom: var(--fsx-space-1); color: var(--fsx-color-text-muted); font-size: var(--fsx-text-xs); }
${SELECT_CSS}
.seg {
  position: relative; display: grid; grid-auto-columns: 1fr; grid-auto-flow: column; padding: 0.1875rem;
  border: var(--fsx-border); border-radius: var(--fsx-radius-s); background: var(--fsx-glass-sunken);
}
.thumb {
  position: absolute; top: 0.1875rem; bottom: 0.1875rem; left: 0.1875rem; border-radius: calc(var(--fsx-radius-s) - 0.125rem);
  background: linear-gradient(180deg, var(--fsx-color-accent-top), var(--fsx-color-accent)); box-shadow: 0 0.25rem 0.75rem -0.25rem var(--fsx-color-accent-glow);
  transition: transform var(--fsx-duration) var(--fsx-ease-out), opacity var(--fsx-duration) var(--fsx-ease);
}
.seg button {
  position: relative; min-height: 2rem; padding: 0 var(--fsx-space-2); border: 0; background: transparent;
  font-size: var(--fsx-text-s); font-weight: var(--fsx-weight-medium); color: var(--fsx-color-text-muted);
}
.seg button[aria-checked="true"] { color: var(--fsx-color-on-accent); }
.seg button:hover { color: var(--fsx-color-text); }
`;

export class FsxSelect extends HTMLElement {
  static get observedAttributes() { return ['label', 'value', 'variant', 'placeholder']; }

  constructor() {
    super();
    this.root = shadow(this, CSS, { delegatesFocus: true });
    this.$label = h('span', { class: 'label', part: 'label', id: 'label' });
    this.$body = h('div', { part: 'body' });
    this.root.append(this.$label, this.$body);
    this._options = [];
    this.render();
  }

  attributeChangedCallback() { this.render(); }

  get options() { return this._options; }

  set options(list) {
    this._options = normalizeOptions(list);
    this.render();
  }

  get value() { return pickOption(this._options, this.getAttribute('value') || ''); }

  set value(v) { this.setAttribute('value', v); }

  choose(value) {
    if (value === this.value) return;
    this.setAttribute('value', value);
    emit(this, 'change', { value });
  }

  render() {
    this.$label.textContent = this.getAttribute('label') || '';
    const value = this.value;
    if (this.getAttribute('variant') === 'segmented') {
      const n = Math.max(1, this._options.length);
      const index = this._options.findIndex((o) => o.value === value);
      const thumb = h('span', { class: 'thumb', 'aria-hidden': 'true' });
      thumb.style.width = `calc((100% - 0.375rem) / ${n})`;
      thumb.style.transform = `translateX(${Math.max(0, index) * 100}%)`;
      thumb.style.opacity = index < 0 ? '0' : '1';
      const buttons = this._options.map((o) => {
        const b = h('button', { type: 'button', role: 'radio', 'aria-checked': String(o.value === value), tabindex: o.value === value || (index < 0 && o === this._options[0]) ? '0' : '-1' }, [o.label]);
        b.addEventListener('click', () => this.choose(o.value));
        b.addEventListener('keydown', (event) => {
          const step = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[event.key];
          if (!step) return;
          event.preventDefault();
          this.choose(stepOption(this._options, this.value, step));
          this.root.querySelector('[aria-checked="true"]')?.focus();
        });
        return b;
      });
      this.$body.replaceChildren(h('div', { class: 'seg', role: 'radiogroup', 'aria-labelledby': 'label' }, [thumb, ...buttons]));
      return;
    }
    const select = h('select', { 'aria-labelledby': 'label' });
    const placeholder = this.getAttribute('placeholder');
    const items = placeholder ? [h('option', { value: '' }, [placeholder])] : [];
    for (const o of this._options) items.push(h('option', { value: o.value }, [o.label]));
    select.replaceChildren(...items);
    select.value = value;
    select.addEventListener('change', () => this.choose(select.value));
    this.$body.replaceChildren(select);
  }
}

define('fsx-select', FsxSelect);
