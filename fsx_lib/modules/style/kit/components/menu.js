// SPDX-License-Identifier: Apache-2.0
// <fsx-menu heading="Garage" compact>: a list of actions (`compact` for a
// context menu at the pointer). Set `menu.items` to
// `[{ label, value, description?, disabled? }]`. Arrow keys, Home and End
// move, Enter or Space chooses (`fsx-choose` with `{ value }`), Escape or
// Backspace cancels (`fsx-cancel`). A chosen value is only a request.

import { chosenValue, createMenuState, focusEdge, focusIndex, menuKey, moveFocus } from '../lib/menu.js';
import { define, emit, GLASS_CSS, h, shadow } from './base.js';

const CSS = `${GLASS_CSS}
:host { display: block; width: 24rem; max-width: calc(100vw - 2 * var(--fsx-space-5)); }
:host([compact]) { width: auto; min-width: 12rem; max-width: 20rem; }
:host([compact]) .box { border-radius: var(--fsx-radius-m); }
:host([compact]) .box::before { left: var(--fsx-space-3); right: var(--fsx-space-3); }
h2 {
  margin: 0; padding: var(--fsx-space-4) var(--fsx-space-4) var(--fsx-space-2);
  font-family: var(--fsx-font-display); font-size: var(--fsx-text-m); font-weight: var(--fsx-weight-bold);
  letter-spacing: var(--fsx-tracking-display);
}
:host([compact]) h2 { padding: var(--fsx-space-3) var(--fsx-space-3) var(--fsx-space-1); font-size: var(--fsx-text-s); color: var(--fsx-color-text-muted); }
h2:empty { display: none; }
ul { list-style: none; margin: 0; padding: var(--fsx-space-2); max-height: 60vh; overflow-y: auto; }
:host([compact]) ul { padding: var(--fsx-space-1); }
button {
  position: relative; display: block; width: 100%; text-align: left; padding: var(--fsx-space-2) var(--fsx-space-3);
  background: transparent; border: 0.0625rem solid transparent; border-radius: var(--fsx-radius-s);
}
button[aria-current="true"] { background: var(--fsx-glass-raised); border-color: var(--fsx-hairline-strong); box-shadow: var(--fsx-highlight); }
button[aria-current="true"]::before {
  content: ''; position: absolute; left: -0.0625rem; top: 0.5rem; bottom: 0.5rem; width: 0.1875rem;
  border-radius: 0 0.1875rem 0.1875rem 0; background: var(--fsx-color-accent);
}
.box { outline: none; }
button:disabled { opacity: 0.45; cursor: default; }
.label { display: block; font-weight: var(--fsx-weight-bold); }
:host([compact]) .label { font-size: var(--fsx-text-s); }
.description { display: block; font-size: var(--fsx-text-xs); color: var(--fsx-color-text-muted); }
.hint { padding: var(--fsx-space-2) var(--fsx-space-4) var(--fsx-space-3); font-size: var(--fsx-text-xs); color: var(--fsx-color-text-muted); border-top: var(--fsx-border); }
:host([compact]) .hint { display: none; }
`;

export class FsxMenu extends HTMLElement {
  static get observedAttributes() { return ['heading']; }

  constructor() {
    super();
    this.state = createMenuState([]);
    const root = shadow(this, CSS);
    this.$heading = h('h2', { part: 'heading' });
    this.$list = h('ul', { role: 'menu', part: 'list' });
    const hint = h('div', { class: 'hint', part: 'hint' }, ['Arrow keys to move, Enter to choose, Esc to cancel']);
    this.$box = h('div', { class: 'box glass overlay brand pop', part: 'box', tabindex: '-1' }, [this.$heading, this.$list, hint]);
    root.append(this.$box);
    root.addEventListener('keydown', (event) => this.onKey(event));
  }

  attributeChangedCallback() { this.$heading.textContent = this.getAttribute('heading') ?? ''; }

  set items(items) {
    this.state = createMenuState(Array.isArray(items) ? items : []);
    this.render();
  }

  get items() { return this.state.items; }

  /** Focus the current item, for keyboard use; the box when every item is disabled, so Escape still closes. */
  focus() {
    const current = this.$list.querySelector('[aria-current="true"]');
    (current ?? this.$box).focus();
  }

  choose() {
    const value = chosenValue(this.state);
    if (value !== null) emit(this, 'fsx-choose', { value });
  }

  onKey(event) {
    const action = menuKey(event.key);
    if (!action) return;
    event.preventDefault();
    event.stopPropagation();
    if (action.cancel) return emit(this, 'fsx-cancel');
    if (action.choose) return this.choose();
    this.state = action.move ? moveFocus(this.state, action.move) : focusEdge(this.state, action.edge === 'last');
    this.render();
    this.focus();
  }

  render() {
    const nodes = this.state.items.map((item, i) => {
      const button = h('button', {
        type: 'button', role: 'menuitem', part: 'item', tabindex: i === this.state.index ? '0' : '-1',
        'aria-current': String(i === this.state.index), disabled: item.disabled,
      }, [
        h('span', { class: 'label' }, [item.label]),
        item.description ? h('span', { class: 'description' }, [item.description]) : null,
      ]);
      button.addEventListener('click', () => {
        this.state = focusIndex(this.state, i);
        this.choose();
      });
      button.addEventListener('pointerenter', () => {
        if (i === this.state.index || item.disabled) return;
        this.state = focusIndex(this.state, i);
        for (const b of this.$list.querySelectorAll('button')) b.setAttribute('aria-current', 'false');
        button.setAttribute('aria-current', 'true');
      });
      return h('li', { role: 'none' }, [button]);
    });
    this.$list.replaceChildren(...nodes);
  }
}

define('fsx-menu', FsxMenu);
