// SPDX-License-Identifier: Apache-2.0
// <fsx-list-menu>: a keyboard menu for a screen corner. Set
// `menu.menu = { title, index, options }` (1-based), each option
// `{ label, description?, icon?, iconColor?, iconAnimation?, progress?,
// progressColour?, values?, scrollIndex?, checked? }`. ↑ ↓ Home End move (`fsx-move`), ← → scroll
// through an option's values (`fsx-scroll`), Enter or Space ticks a
// checkbox (`fsx-check`) or chooses the option (`fsx-select`), Escape or
// Backspace closes (`fsx-close` with `{ key }`). Every event carries a
// 1-based `index`. The description of the highlighted option (or of its
// value) shows under the list.

import { createListState, listDescription, listKey } from '../lib/listmenu.js';
import { define, emit, GLASS_CSS, h, shadow } from './base.js';
import { glyphElement, ICON_CSS } from './icon.js';

const CSS = `${GLASS_CSS}${ICON_CSS}
:host { display: block; width: 21rem; max-width: calc(100vw - 2 * var(--fsx-space-5)); }
h2 { margin: 0; padding: var(--fsx-space-3) var(--fsx-space-4) var(--fsx-space-2); font-family: var(--fsx-font-display); font-size: var(--fsx-text-m); font-weight: var(--fsx-weight-bold); }
h2:empty { display: none; }
ul { list-style: none; margin: 0; padding: 0 var(--fsx-space-2) var(--fsx-space-2); max-height: 22rem; overflow-y: auto; display: grid; gap: 0.125rem; }
li {
  position: relative; display: grid; grid-template-columns: auto 1fr auto; align-items: center; gap: var(--fsx-space-3);
  padding: var(--fsx-space-2) var(--fsx-space-3); border-radius: var(--fsx-radius-s); border: 0.0625rem solid transparent;
}
li[aria-selected="true"] { background: var(--fsx-glass-raised); border-color: var(--fsx-hairline-strong); box-shadow: var(--fsx-highlight); }
li[aria-selected="true"]::before {
  content: ''; position: absolute; left: -0.0625rem; top: 0.45rem; bottom: 0.45rem; width: 0.1875rem;
  border-radius: 0 0.1875rem 0.1875rem 0; background: var(--fsx-color-accent);
}
.glyph { width: 1.125rem; height: 1.125rem; color: var(--fsx-color-text-muted); }
.glyph:empty { display: none; }
.label { font-size: var(--fsx-text-s); font-weight: var(--fsx-weight-medium); min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.side { display: flex; align-items: center; gap: var(--fsx-space-1); font-size: var(--fsx-text-s); color: var(--fsx-color-text-muted); }
.side .chev { width: 0.875rem; height: 0.875rem; }
li[aria-selected="true"] .side { color: var(--fsx-color-text); }
.box-check { width: 1rem; height: 1rem; border-radius: 0.25rem; border: 0.125rem solid var(--fsx-hairline-strong); display: grid; place-items: center; }
.box-check[data-on="true"] { background: var(--fsx-color-accent); border-color: var(--fsx-color-accent-edge); }
.box-check svg { width: 0.75rem; height: 0.75rem; color: var(--fsx-color-on-accent); }
.track { grid-column: 2 / -1; height: 0.25rem; border-radius: 999px; overflow: hidden; background: var(--fsx-glass-sunken); }
.fill { height: 100%; transform-origin: left center; background: var(--fsx-color-accent); }
.desc { padding: var(--fsx-space-2) var(--fsx-space-4) var(--fsx-space-3); border-top: var(--fsx-border); font-size: var(--fsx-text-xs); color: var(--fsx-color-text-muted); }
.desc:empty { display: none; }
.foot { padding: 0 var(--fsx-space-4) var(--fsx-space-2); font-size: var(--fsx-text-2xs); color: var(--fsx-color-text-muted); text-align: right; font-variant-numeric: tabular-nums; }
`;

export class FsxListMenu extends HTMLElement {
  constructor() {
    super();
    const root = shadow(this, CSS);
    this.options = [];
    this.state = createListState({ options: [] });
    this.$title = h('h2', { part: 'heading' });
    this.$list = h('ul', { role: 'listbox', part: 'list', tabindex: '0' });
    this.$desc = h('div', { class: 'desc', part: 'description' });
    this.$foot = h('div', { class: 'foot' });
    root.append(h('div', { class: 'box glass overlay brand pop', part: 'box' }, [this.$title, this.$list, this.$desc, this.$foot]));
    root.addEventListener('keydown', (event) => this.onKey(event));
  }

  set menu(data) {
    this.options = Array.isArray(data?.options) ? data.options : [];
    this.$title.textContent = String(data?.title ?? '');
    this.state = createListState({ index: data?.index, options: this.options });
    this.render();
  }

  focus() { this.$list.focus(); }

  /** Apply a key as the keyboard would; returns the event it raised. */
  press(key) {
    const { state, event } = listKey(this.state, this.options, key);
    this.state = state;
    if (!event) return null;
    const { type, ...detail } = event;
    if (type !== 'select' && type !== 'close') this.render();
    emit(this, `fsx-${type}`, detail);
    return event;
  }

  onKey(event) {
    if (event.repeat && (event.key === 'Enter' || event.key === ' ' || event.key === 'Escape')) return;
    if (this.press(event.key)) {
      event.preventDefault();
      event.stopPropagation();
    }
  }

  render() {
    const { index, scroll, checked } = this.state;
    const rows = this.options.map((o, i) => {
      let side = null;
      if (scroll[i] !== null && Array.isArray(o.values)) {
        side = h('span', { class: 'side' }, [
          h('span', { class: 'chev' }, [glyphElement('chevron-left')]),
          String(o.values[scroll[i]]?.label ?? ''),
          h('span', { class: 'chev' }, [glyphElement('chevron-right')]),
        ]);
      } else if (checked[i] !== null) {
        side = h('span', { class: 'box-check', 'data-on': String(checked[i]), role: 'checkbox', 'aria-checked': String(checked[i]) },
          [checked[i] ? glyphElement('check') : null]);
      }
      const row = h('li', { role: 'option', 'aria-selected': String(i === index), part: 'option' }, [
        h('span', { class: 'glyph', 'aria-hidden': 'true' }, [glyphElement(o.icon, o.iconColor, o.iconAnimation)]),
        h('span', { class: 'label' }, [String(o.label ?? '')]),
        side ?? h('span'),
      ]);
      if (Number.isFinite(o.progress)) {
        const fill = h('div', { class: 'fill' });
        fill.style.setProperty('transform', `scaleX(${Math.max(0, Math.min(100, o.progress)) / 100})`);
        if (o.progressColour) fill.style.setProperty('background', o.progressColour);
        row.append(h('div', { class: 'track' }, [fill]));
      }
      return row;
    });
    this.$list.replaceChildren(...rows);
    rows[index]?.scrollIntoView?.({ block: 'nearest' });
    this.$desc.textContent = listDescription(this.state, this.options);
    this.$foot.textContent = this.options.length > 0 ? `${index + 1} / ${this.options.length}` : '';
  }
}

define('fsx-list-menu', FsxListMenu);
