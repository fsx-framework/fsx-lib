// SPDX-License-Identifier: Apache-2.0
// <fsx-radial-menu>: a ring of choices round a hub. Set
// `radial.menu = { back, items }`, each item `{ label, icon?, iconColor?,
// menu? }` (`menu` marks an item that opens another ring). More than
// eight items page with a "More" slot (lib/radial.js).
//
// The pointer picks the slot it points at from the hub; a click chooses
// it. Arrow keys turn round the ring, Enter or Space choose: `fsx-select`
// with `{ index }` (1-based, into the whole list). The hub, Backspace and
// a right click go back (`fsx-back`) or, on the first ring, close;
// Escape closes (`fsx-close`). Only transform and opacity move.

import { radialPage, ringPositions, sectorAt } from '../lib/radial.js';
import { define, emit, GLASS_CSS, h, shadow } from './base.js';
import { glyphElement, ICON_CSS } from './icon.js';

const RADIUS_REM = 8.25;

const CSS = `${GLASS_CSS}${ICON_CSS}
:host { display: block; width: 24rem; height: 24rem; position: relative; }
.ring {
  position: absolute; inset: 0; border-radius: 50%; border: var(--fsx-border); background:
  radial-gradient(circle, transparent 0 3.6rem, rgb(14 15 19 / 0.72) 3.65rem 11.4rem, transparent 11.45rem);
  box-shadow: var(--fsx-highlight), var(--fsx-depth-3);
  animation: fsx-ring var(--fsx-duration) var(--fsx-ease-out) both;
}
@keyframes fsx-ring { from { opacity: 0; transform: scale(0.94); } to { opacity: 1; transform: none; } }
.slot {
  position: absolute; left: 50%; top: 50%; width: 5rem; height: 5rem; margin: -2.5rem 0 0 -2.5rem;
  display: grid; place-items: center; align-content: center; gap: 0.25rem; padding: 0.375rem;
  border-radius: 50%; border: 0.0625rem solid transparent; background: transparent; text-align: center;
  transition: transform var(--fsx-duration-fast) var(--fsx-ease);
}
.slot[aria-current="true"] {
  background: var(--fsx-glass-raised); border-color: var(--fsx-hairline-strong);
  box-shadow: var(--fsx-highlight), 0 0 0 0.125rem var(--fsx-color-accent), 0 0 1rem var(--fsx-color-accent-glow);
}
.glyph { width: 1.75rem; height: 1.75rem; }
.mono { font-family: var(--fsx-font-display); font-size: var(--fsx-text-l); font-weight: var(--fsx-weight-bold); }
.name { max-width: 4.5rem; font-size: var(--fsx-text-2xs); line-height: 1.15; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.sub { position: absolute; right: 0.6rem; top: 0.6rem; width: 0.375rem; height: 0.375rem; border-radius: 50%; background: var(--fsx-color-accent); }
.hub {
  position: absolute; left: 50%; top: 50%; width: 6.5rem; height: 6.5rem; margin: -3.25rem 0 0 -3.25rem;
  display: grid; place-items: center; align-content: center; gap: 0.25rem; border-radius: 50%;
  border: var(--fsx-border); background: var(--fsx-overlay-fill); box-shadow: var(--fsx-highlight), var(--fsx-depth-2);
}
.hub .glyph { width: 1.25rem; height: 1.25rem; color: var(--fsx-color-text-muted); }
.hub .label { max-width: 5.5rem; font-family: var(--fsx-font-display); font-size: var(--fsx-text-s); font-weight: var(--fsx-weight-bold); text-align: center; }
`;

export class FsxRadialMenu extends HTMLElement {
  constructor() {
    super();
    const root = shadow(this, CSS);
    this.items = [];
    this.back = false;
    this.page = 0;
    this.focusAt = 0;
    this.$ring = h('div', { class: 'ring', part: 'ring', role: 'menu' });
    this.$hubLabel = h('span', { class: 'label' });
    this.$hubGlyph = h('span', { class: 'glyph', 'aria-hidden': 'true' });
    this.$hub = h('button', { type: 'button', class: 'hub', part: 'hub' }, [this.$hubGlyph, this.$hubLabel]);
    this.$hub.addEventListener('click', () => this.goBack());
    root.append(this.$ring, this.$hub);
    root.addEventListener('keydown', (event) => this.onKey(event));
    this.$ring.addEventListener('pointermove', (event) => this.point(event));
    this.$ring.addEventListener('contextmenu', (event) => {
      event.preventDefault();
      this.goBack();
    });
  }

  set menu(data) {
    this.items = Array.isArray(data?.items) ? data.items : [];
    this.back = data?.back === true;
    this.page = 0;
    this.focusAt = 0;
    this.render();
  }

  focus() { this.slots()[this.focusAt]?.focus(); }

  slots() { return [...this.$ring.querySelectorAll('.slot')]; }

  goBack() { emit(this, this.back ? 'fsx-back' : 'fsx-close'); }

  /** Choose the slot `at` on this page. */
  choose(at = this.focusAt) {
    const entry = this.view.entries[at];
    if (!entry) return;
    if (entry.more) {
      this.page += 1;
      this.focusAt = 0;
      this.render();
      this.focus();
      return;
    }
    emit(this, 'fsx-select', { index: entry.index + 1 });
  }

  highlight(at) {
    if (at < 0 || at === this.focusAt) return;
    this.focusAt = at;
    this.slots().forEach((s, i) => s.setAttribute('aria-current', String(i === at)));
    this.hubText();
  }

  point(event) {
    const box = this.$ring.getBoundingClientRect();
    const dead = box.width * 0.15;
    this.highlight(sectorAt(event.clientX - (box.left + box.width / 2), event.clientY - (box.top + box.height / 2), this.view.entries.length, dead));
  }

  onKey(event) {
    const n = this.view.entries.length;
    let handled = true;
    switch (event.key) {
      case 'ArrowRight':
      case 'ArrowDown': this.highlight((this.focusAt + 1) % n); this.focus(); break;
      case 'ArrowLeft':
      case 'ArrowUp': this.highlight((this.focusAt - 1 + n) % n); this.focus(); break;
      case 'Enter':
      case ' ': if (!event.repeat) this.choose(); break;
      case 'Backspace': this.goBack(); break;
      case 'Escape': emit(this, 'fsx-close'); break;
      default: handled = false;
    }
    if (handled) {
      event.preventDefault();
      event.stopPropagation();
    }
  }

  hubText() {
    const entry = this.view.entries[this.focusAt];
    const text = entry?.more ? 'More' : entry?.item?.label ?? (this.back ? 'Back' : 'Close');
    this.$hubLabel.textContent = String(text);
    this.$hubGlyph.replaceChildren(glyphElement(this.back ? 'back' : 'close'));
    this.$hub.setAttribute('aria-label', this.back ? 'Back' : 'Close');
  }

  render() {
    this.view = radialPage(this.items, this.page);
    this.page = this.view.page;
    const spots = ringPositions(this.view.entries.length, RADIUS_REM);
    const slots = this.view.entries.map((entry, at) => {
      const item = entry.more ? { label: 'More', icon: 'more' } : entry.item;
      const glyph = glyphElement(item.icon, item.iconColor, item.iconAnimation);
      const slot = h('button', {
        type: 'button', class: 'slot', role: 'menuitem', part: 'slot', 'aria-current': String(at === this.focusAt),
        'aria-label': String(item.label ?? ''), 'aria-haspopup': item.menu ? 'menu' : null,
      }, [
        glyph ? h('span', { class: 'glyph', 'aria-hidden': 'true' }, [glyph]) : h('span', { class: 'mono', 'aria-hidden': 'true' }, [String(item.label ?? '?').slice(0, 1).toUpperCase()]),
        h('span', { class: 'name' }, [String(item.label ?? '')]),
        item.menu ? h('span', { class: 'sub', 'aria-hidden': 'true' }) : null,
      ]);
      slot.style.setProperty('transform', `translate(${spots[at].x}rem, ${spots[at].y}rem)`);
      slot.addEventListener('click', () => this.choose(at));
      slot.addEventListener('pointerenter', () => this.highlight(at));
      return slot;
    });
    this.$ring.replaceChildren(...slots);
    this.hubText();
  }
}

define('fsx-radial-menu', FsxRadialMenu);
