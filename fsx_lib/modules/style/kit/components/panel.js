// SPDX-License-Identifier: Apache-2.0
// <fsx-panel heading="Bag" closable>: a glass surface with a heading, an
// optional close button (emits `fsx-close`) and slots for header actions,
// a `summary` row under the heading, the body and a `footer`.

import { define, emit, GLASS_CSS, h, shadow } from './base.js';

const CSS = `${GLASS_CSS}
:host { display: block; width: var(--fsx-panel-width); max-width: calc(100vw - 2 * var(--fsx-space-5)); }
header {
  display: flex; align-items: center; gap: var(--fsx-space-3);
  padding: var(--fsx-space-4) var(--fsx-space-5) var(--fsx-space-3);
}
h2 {
  flex: 1; min-width: 0; margin: 0;
  font-family: var(--fsx-font-display); font-size: var(--fsx-text-l); font-weight: var(--fsx-weight-bold);
  letter-spacing: var(--fsx-tracking-display); line-height: 1.2;
  white-space: nowrap; overflow: hidden; text-overflow: ellipsis;
}
.close {
  display: grid; place-items: center; width: 2rem; height: 2rem; padding: 0;
  border: var(--fsx-border); border-radius: var(--fsx-radius-s); background: var(--fsx-glass-faint);
  font-size: var(--fsx-text-l); line-height: 1; color: var(--fsx-color-text-muted);
  transition: transform var(--fsx-duration-fast) var(--fsx-ease), opacity var(--fsx-duration-fast) var(--fsx-ease);
}
.close[hidden] { display: none; }
.close:hover { color: var(--fsx-color-text); border-color: var(--fsx-color-accent); }
.close:active { transform: scale(0.94); }
.summary { padding: 0 var(--fsx-space-5); }
.body { padding: var(--fsx-space-4) var(--fsx-space-5) var(--fsx-space-5); }
.footer {
  padding: var(--fsx-space-3) var(--fsx-space-5);
  border-top: var(--fsx-border); background: rgb(0 0 0 / 0.18);
  border-radius: 0 0 calc(var(--fsx-radius-l) - 0.0625rem) calc(var(--fsx-radius-l) - 0.0625rem);
  font-size: var(--fsx-text-xs); color: var(--fsx-color-text-muted);
}
.footer.empty { display: none; }
`;

export class FsxPanel extends HTMLElement {
  static get observedAttributes() { return ['heading', 'closable']; }

  constructor() {
    super();
    const root = shadow(this, CSS);
    this.$heading = h('h2', { part: 'heading' });
    this.$close = h('button', { class: 'close', part: 'close', type: 'button', 'aria-label': 'Close' }, ['\u00d7']);
    this.$close.addEventListener('click', () => emit(this, 'fsx-close'));
    const header = h('header', { part: 'header' }, [this.$heading, h('slot', { name: 'actions' }), this.$close]);
    const footerSlot = h('slot', { name: 'footer' });
    this.$footer = h('div', { class: 'footer empty', part: 'footer' }, [footerSlot]);
    footerSlot.addEventListener('slotchange', () => {
      this.$footer.classList.toggle('empty', footerSlot.assignedNodes().length === 0);
    });
    root.append(h('section', { class: 'glass brand', part: 'panel', role: 'group' }, [
      header,
      h('div', { class: 'summary', part: 'summary' }, [h('slot', { name: 'summary' })]),
      h('div', { class: 'body', part: 'body' }, [h('slot')]),
      this.$footer,
    ]));
    this.render();
  }

  attributeChangedCallback() { this.render(); }

  render() {
    const heading = this.getAttribute('heading') ?? '';
    this.$heading.textContent = heading;
    this.$heading.title = heading;
    this.$close.hidden = !this.hasAttribute('closable');
  }
}

define('fsx-panel', FsxPanel);
