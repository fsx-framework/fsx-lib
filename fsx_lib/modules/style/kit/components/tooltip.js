// SPDX-License-Identifier: Apache-2.0
// <fsx-tooltip>: a small glass card that describes the thing under the
// pointer. Set `tip.content = { heading, rows: [[label, value], ...] }`
// and place it with `tip.moveTo(x, y)` (a transform, so placing it never
// lays out the page). It never takes the pointer or focus. Text goes in
// with textContent only.

import { define, GLASS_CSS, h, shadow } from './base.js';
import { label } from '../lib/text.js';

const CSS = `${GLASS_CSS}
:host {
  position: fixed; top: 0; left: 0; z-index: var(--fsx-z-popover);
  display: block; min-width: 11rem; max-width: 18rem; pointer-events: none;
}
.card { padding: var(--fsx-space-3) var(--fsx-space-4); border-radius: var(--fsx-radius-m); }
.card::before { left: var(--fsx-space-3); right: var(--fsx-space-3); }
h3 {
  margin: 0 0 var(--fsx-space-2); font-family: var(--fsx-font-display); font-size: var(--fsx-text-m);
  font-weight: var(--fsx-weight-bold); letter-spacing: var(--fsx-tracking-display); overflow-wrap: anywhere;
}
dl { display: grid; grid-template-columns: auto 1fr; gap: var(--fsx-space-1) var(--fsx-space-4); margin: 0; font-size: var(--fsx-text-xs); }
dt { color: var(--fsx-color-text-muted); }
dd { margin: 0; text-align: right; font-family: var(--fsx-font-display); font-variant-numeric: tabular-nums; font-size: var(--fsx-text-s); }
`;

export class FsxTooltip extends HTMLElement {
  constructor() {
    super();
    const root = shadow(this, CSS);
    this.$heading = h('h3', { part: 'heading' });
    this.$rows = h('dl', { part: 'rows' });
    this.$card = h('div', { class: 'card glass overlay brand pop', part: 'card' }, [this.$heading, this.$rows]);
    root.append(this.$card);
  }

  connectedCallback() {
    this.setAttribute('role', 'tooltip');
  }

  /** @param {{ heading?: unknown, rows?: Array<[unknown, unknown]> }} content */
  set content(content) {
    const value = content && typeof content === 'object' ? content : {};
    this.$heading.textContent = label(value.heading, 96) ?? '';
    const rows = Array.isArray(value.rows) ? value.rows.slice(0, 8) : [];
    this.$rows.replaceChildren(...rows.flatMap((row) => {
      const [name, text] = Array.isArray(row) ? row : [];
      return [h('dt', {}, [label(name, 48) ?? '']), h('dd', {}, [label(String(text ?? ''), 64) ?? ''])];
    }));
  }

  /** Put the card's top left corner at (x, y), in viewport pixels. */
  moveTo(x, y) {
    this.style.transform = `translate3d(${Math.round(x)}px, ${Math.round(y)}px, 0)`;
  }
}

define('fsx-tooltip', FsxTooltip);
