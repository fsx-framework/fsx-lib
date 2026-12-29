// SPDX-License-Identifier: Apache-2.0
// <fsx-search-select>: one choice from a long list, found by typing. Set
// `options` to `[{ value, label }]` and `value` to the chosen one (or
// null). The list opens under the field when it has focus; ↑ ↓ move, Enter
// or a click chooses, Escape closes the list. Each choice emits `change`
// with `{ value }`.

import { matching } from '../lib/select.js';
import { define, emit, h, shadow } from './base.js';

const SHOWN = 200;

const CSS = `
:host { display: block; }
input {
  width: 100%; min-height: 2.25rem; padding: var(--fsx-space-2) var(--fsx-space-3); border: var(--fsx-border); border-radius: var(--fsx-radius-s);
  background: var(--fsx-glass-sunken); box-shadow: inset 0 1px 2px rgb(0 0 0 / 0.45); color: var(--fsx-color-text); font: inherit; user-select: text;
}
input:hover { border-color: var(--fsx-hairline-strong); }
input:focus-visible { outline: none; box-shadow: var(--fsx-focus-ring); }
ul {
  list-style: none; margin: var(--fsx-space-1) 0 0; padding: 0.1875rem; max-height: 10rem; overflow-y: auto; display: grid; gap: 0.125rem;
  border: var(--fsx-border); border-radius: var(--fsx-radius-s); background: var(--fsx-glass-sunken);
}
ul[hidden] { display: none; }
li { padding: var(--fsx-space-1) var(--fsx-space-3); border-radius: var(--fsx-radius-s); font-size: var(--fsx-text-s); cursor: pointer; }
li[aria-selected="true"] { background: var(--fsx-color-accent); color: var(--fsx-color-on-accent); }
li.none { color: var(--fsx-color-text-muted); cursor: default; }
`;

export class FsxSearchSelect extends HTMLElement {
  static get observedAttributes() { return ['placeholder', 'disabled']; }

  constructor() {
    super();
    const root = shadow(this, CSS, { delegatesFocus: true });
    this.all = [];
    this.found = [];
    this.at = 0;
    this.chosen = null;
    this.$input = h('input', { type: 'text', role: 'combobox', autocomplete: 'off', spellcheck: 'false', 'aria-expanded': 'false', part: 'input' });
    this.$list = h('ul', { role: 'listbox', part: 'list', hidden: true });
    this.$input.addEventListener('focus', () => this.open(''));
    this.$input.addEventListener('click', () => { if (this.$list.hidden) this.open(''); });
    this.$input.addEventListener('input', () => this.open(this.$input.value));
    this.$input.addEventListener('blur', () => this.close());
    this.$input.addEventListener('keydown', (event) => this.onKey(event));
    root.append(this.$input, this.$list);
  }

  attributeChangedCallback() {
    this.$input.setAttribute('placeholder', this.getAttribute('placeholder') ?? 'Type to search\u2026');
    this.$input.disabled = this.hasAttribute('disabled');
  }

  set options(list) {
    this.all = Array.isArray(list) ? list : [];
    this.close();
  }

  get value() { return this.chosen; }

  set value(v) {
    this.chosen = this.all.some((o) => o.value === v) ? v : null;
    this.close();
  }

  open(text) {
    if (this.$input.disabled) return;
    this.found = matching(this.all, text).slice(0, SHOWN);
    this.at = Math.max(0, text === '' ? this.found.findIndex((o) => o.value === this.chosen) : 0);
    this.$list.hidden = false;
    this.$input.setAttribute('aria-expanded', 'true');
    this.render();
  }

  /** Close the list; the field shows the chosen option again. */
  close() {
    this.$list.hidden = true;
    this.$input.setAttribute('aria-expanded', 'false');
    this.$input.value = this.all.find((o) => o.value === this.chosen)?.label ?? '';
  }

  choose(option) {
    if (!option) return;
    this.chosen = option.value;
    this.close();
    emit(this, 'change', { value: option.value });
  }

  onKey(event) {
    if (this.$list.hidden) {
      if (event.key !== 'ArrowDown') return;
      this.open('');
    } else if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
      const n = this.found.length;
      if (n > 0) this.at = (this.at + (event.key === 'ArrowDown' ? 1 : n - 1)) % n;
      this.render();
    } else if (event.key === 'Enter') this.choose(this.found[this.at]);
    else if (event.key === 'Escape') this.close();
    else return;
    event.preventDefault();
    event.stopPropagation(); // Enter and Escape are the list's, not the form's
  }

  render() {
    const rows = this.found.map((o, i) => {
      const row = h('li', { role: 'option', 'aria-selected': String(i === this.at) }, [o.label]);
      // before the field loses focus, which closes the list
      row.addEventListener('pointerdown', (event) => {
        event.preventDefault();
        this.choose(o);
      });
      return row;
    });
    this.$list.replaceChildren(...(rows.length > 0 ? rows : [h('li', { class: 'none' }, ['Nothing found'])]));
    rows[this.at]?.scrollIntoView?.({ block: 'nearest' });
  }

  focus(options) { this.$input.focus(options); }
}

define('fsx-search-select', FsxSearchSelect);
