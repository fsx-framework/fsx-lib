// SPDX-License-Identifier: Apache-2.0
// <fsx-item-tile slot-number="3" item="water" label="Water" quantity="5"
//   weight="2500" hotkey="3" icon="water" note="$1.25"
//   image="nui://fsx_inventory/assets/items/water.svg"
//   state="empty|pending|picked|held|target|invalid|ghost">
// One inventory slot, a small glass cartridge: the quantity at the top
// left, the stack's weight at the top right, an optional hotbar key cap
// sitting on the top edge, the item's picture in the middle and its name
// at the bottom over a thin accent line. The picture is `image` when set
// (a realistic item picture), else a drawn FSX icon (lib/icons.js) chosen
// by `icon` then `item`; any other item gets a monogram of its name on a
// quiet tint. A `note` (a price, say) takes the weight's place at the top right.
// `condition="0-100"` draws a bar along the bottom edge, green to amber to
// red; `ammo="30"` shows a weapon's rounds in the quantity's place.
//
// States: `empty` is a faint recess; `picked` is the source of a drag
// (dimmed, the ghost carries it); `held` is a stack picked up by a click;
// `target` and `invalid` mark the slot under a drag; `pending` waits for
// the server; `ghost` is the copy that follows the pointer. Hover lifts a
// filled tile. Only transform and opacity animate.

import { initials, pattern } from '../lib/text.js';
import { tileText, wear } from '../lib/tile.js';
import { iconFor, TINTS } from '../lib/icons.js';
import { define, h, shadow } from './base.js';
import { ICON_CSS, iconElement } from './icon.js';

const CSS = `${ICON_CSS}
:host {
  position: relative; display: block; width: var(--fsx-tile-size); height: var(--fsx-tile-size);
  border-radius: var(--fsx-radius-m); outline: none; touch-action: none;
  transition: transform var(--fsx-duration) var(--fsx-ease-out);
}
.lift, .ring, .face { position: absolute; inset: 0; border-radius: inherit; }
.lift { box-shadow: var(--fsx-depth-2); opacity: 0; transition: opacity var(--fsx-duration) var(--fsx-ease); }
.ring {
  inset: -0.0625rem; opacity: 0; pointer-events: none;
  box-shadow: 0 0 0 0.0625rem var(--fsx-color-accent), 0 0 1.25rem var(--fsx-color-accent-glow), inset 0 0 1rem var(--fsx-color-accent-soft);
  transition: opacity var(--fsx-duration-fast) var(--fsx-ease);
}
.face {
  overflow: hidden; border: var(--fsx-border);
  background:
    linear-gradient(180deg, rgb(255 255 255 / 0.06), rgb(255 255 255 / 0.015) 40%, rgb(0 0 0 / 0.16)),
    var(--fsx-glass-sunken);
  box-shadow: var(--fsx-depth-1);
  transition: opacity var(--fsx-duration) var(--fsx-ease);
}
.qty, .mass { position: absolute; top: 0.375rem; font-family: var(--fsx-font-display); font-variant-numeric: tabular-nums; line-height: 1.2; white-space: nowrap; }
.qty { left: 0.5625rem; font-size: var(--fsx-text-s); font-weight: var(--fsx-weight-bold); }
.qty.ammo { display: inline-flex; align-items: center; gap: 0.25rem; }
.qty.ammo::before {
  content: ''; width: 0.1875rem; height: 0.5625rem; border-radius: 0.125rem 0.125rem 0 0;
  background: linear-gradient(180deg, #e8b04b 45%, #b9852f 45%);
}
.qty.ammo.none { color: var(--fsx-color-accent-text); }
.wear { position: absolute; left: 0; right: 0; bottom: 0; height: 0.1875rem; background: rgb(255 255 255 / 0.08); }
.wear[hidden] { display: none; }
.wear i { display: block; height: 100%; transform-origin: 0 50%; background: #45c47a; transition: transform var(--fsx-duration) var(--fsx-ease-out); }
.wear[data-look="worn"] i { background: #e8a33d; }
.wear[data-look="bad"] i { background: #ff4d6a; }
.mass { right: 0.5625rem; font-size: var(--fsx-text-2xs); color: var(--fsx-color-text-muted); font-stretch: semi-condensed; }
.mass.note {
  top: 0.3125rem; padding: 0.0625rem 0.375rem; border-radius: 999px; border: 0.0625rem solid var(--fsx-color-accent-edge);
  background: var(--fsx-color-accent-soft); color: var(--fsx-color-text); font-size: var(--fsx-text-xs); font-weight: var(--fsx-weight-bold);
}
.key {
  position: absolute; top: -0.5rem; left: 50%; z-index: 1; transform: translateX(-50%);
  min-width: 1.375rem; padding: 0.0625rem 0.375rem; border: 0.0625rem solid var(--fsx-hairline-strong);
  border-radius: 0.3125rem; background: linear-gradient(180deg, rgb(48 49 58), rgb(30 31 38));
  box-shadow: inset 0 1px 0 rgb(255 255 255 / 0.1), 0 2px 4px rgb(0 0 0 / 0.45);
  color: var(--fsx-color-text-muted); font-family: var(--fsx-font-display); font-size: var(--fsx-text-2xs);
  font-weight: var(--fsx-weight-bold); line-height: 1.2; text-align: center;
}
:host(:not([state="empty"])) .key { color: var(--fsx-color-text); }
.key:empty { display: none; }
.art {
  position: absolute; left: 22%; right: 22%; top: 23%; bottom: 31%; pointer-events: none;
  display: grid; place-items: center; color: rgb(245 245 246 / 0.94);
  transition: transform var(--fsx-duration) var(--fsx-ease-out), opacity var(--fsx-duration) var(--fsx-ease);
}
.pic {
  /* An img keeps its own size with left/right alone, so the box is set by
     width and height: centred above the name, the picture scaled inside. */
  position: absolute; left: 15%; top: 19%; width: 70%; height: 50%;
  object-fit: contain; object-position: center; opacity: 0.95;
  pointer-events: none; user-select: none; -webkit-user-drag: none;
  transition: opacity var(--fsx-duration) var(--fsx-ease);
}
.mono {
  display: grid; place-items: center; width: 2.625rem; height: 2.625rem; border-radius: var(--fsx-radius-m);
  border: var(--fsx-border); background: var(--tint, rgb(255 255 255 / 0.08)); box-shadow: var(--fsx-highlight);
  font-family: var(--fsx-font-display); font-size: var(--fsx-text-m); font-weight: var(--fsx-weight-bold); letter-spacing: 0.04em;
}
.name {
  position: absolute; left: 0.4375rem; right: 0.4375rem; bottom: 0.4375rem;
  font-size: var(--fsx-text-xs); font-weight: var(--fsx-weight-medium); line-height: 1.2;
  white-space: nowrap; overflow: hidden; text-overflow: ellipsis; text-align: center;
}
.accent {
  position: absolute; left: 1.25rem; right: 1.25rem; bottom: 0; height: 0.125rem;
  border-radius: 0.125rem 0.125rem 0 0; background: var(--accent, transparent); opacity: 0.8;
}
.sheen {
  position: absolute; inset: 0; opacity: 0; pointer-events: none;
  background: linear-gradient(105deg, transparent 30%, var(--fsx-color-accent-soft) 50%, transparent 70%);
  transform: translateX(-100%);
}

/* hover: a filled tile lifts towards the player */
:host(:hover:not([state])) { transform: var(--fsx-lift); }
:host(:hover:not([state])) .lift { opacity: 1; }
:host(:hover:not([state])) .face { border-color: var(--fsx-hairline-strong); }
:host(:focus-visible) .face { box-shadow: var(--fsx-depth-1), var(--fsx-focus-ring); }

/* an empty slot is a faint recess */
:host([state="empty"]) .face { background: var(--fsx-glass-faint); border-color: rgb(255 255 255 / 0.05); box-shadow: inset 0 1px 3px rgb(0 0 0 / 0.4); }
:host([state="empty"]) :is(.qty, .mass, .art, .pic, .name, .accent, .wear) { display: none; }

/* dragging */
:host([state="picked"]) .face { opacity: 0.35; }
:host([state="picked"]) .art { transform: scale(0.9); }
:host([state="held"]) { transform: var(--fsx-lift); }
:host([state="held"]) .lift, :host([state="held"]) .ring { opacity: 1; }
:host([state="target"]) { transform: scale(1.05); }
:host([state="target"]) .ring { opacity: 1; }
:host([state="target"]) .lift { opacity: 1; }
:host([state="target"]) .face { border-color: var(--fsx-color-accent-edge); }
:host([state="invalid"]) .face { opacity: 0.4; }
:host([state="invalid"]) { transform: scale(0.97); }

/* the copy that follows the pointer: the page moves it, so no transition */
:host([state="ghost"]) { transition: none; }
:host([state="ghost"]) .lift { opacity: 1; box-shadow: var(--fsx-depth-4); }
:host([state="ghost"]) .face { border-color: rgb(255 255 255 / 0.3); background: linear-gradient(180deg, rgb(255 255 255 / 0.12), rgb(255 255 255 / 0.03) 45%, rgb(0 0 0 / 0.1)), rgb(24 25 31 / 0.92); }

/* waiting for the server */
:host([state="pending"]) .face { border-color: var(--fsx-color-accent-edge); }
:host([state="pending"]) .art { opacity: 0.55; }
:host([state="pending"]) .sheen { opacity: 1; animation: sweep 1.2s linear infinite; }
@keyframes sweep { to { transform: translateX(100%); } }
@media (prefers-reduced-motion: reduce) {
  :host([state="pending"]) .sheen { animation: none; transform: none; opacity: 0.5; }
}
`;

// Pictures that failed to load (a missing <item>.png): the tile shows its
// drawn icon instead and never asks for that URL again.
const FAILED_IMAGES = new Set();

const ATTRS = ['slot-number', 'item', 'label', 'quantity', 'state', 'weight', 'hotkey', 'icon', 'note', 'image', 'condition', 'ammo'];

export class FsxItemTile extends HTMLElement {
  static get observedAttributes() { return ATTRS; }

  constructor() {
    super();
    const root = shadow(this, CSS);
    this.queued = false;
    this.artKey = null;
    this.$qty = h('span', { class: 'qty', part: 'quantity' });
    this.$mass = h('span', { class: 'mass', part: 'weight' });
    this.$key = h('span', { class: 'key', part: 'hotkey', 'aria-hidden': 'true' });
    this.$art = h('div', { class: 'art', part: 'art', 'aria-hidden': 'true' });
    // Not draggable and ignores the pointer: a press anywhere on the tile,
    // picture included, starts the inventory's own drag (an img would
    // otherwise start the browser's native image drag).
    this.$image = h('img', { class: 'pic', part: 'picture', 'aria-hidden': 'true', decoding: 'sync', loading: 'eager', draggable: 'false', alt: '' });
    this.$image.addEventListener('error', () => {
      const url = this.getAttribute('image');
      if (url) {
        FAILED_IMAGES.add(url);
        this.removeAttribute('image');
      }
    });
    this.$name = h('span', { class: 'name', part: 'name' });
    this.$accent = h('span', { class: 'accent', part: 'accent', 'aria-hidden': 'true' });
    this.$bar = h('i', {});
    this.$wear = h('span', { class: 'wear', part: 'condition', 'aria-hidden': 'true', hidden: '' }, [this.$bar]);
    this.$face = h('div', { class: 'face', part: 'face' }, [
      this.$qty, this.$mass, this.$art, this.$image, this.$name, this.$accent, this.$wear,
      h('span', { class: 'sheen', 'aria-hidden': 'true' }),
    ]);
    root.append(h('div', { class: 'lift', 'aria-hidden': 'true' }), this.$face, h('div', { class: 'ring', 'aria-hidden': 'true' }), this.$key);
  }

  connectedCallback() {
    if (!this.hasAttribute('role')) this.setAttribute('role', 'gridcell');
    if (!this.hasAttribute('tabindex')) this.setAttribute('tabindex', '-1');
    this.render();
  }

  // Several attributes usually change together: render once for them.
  attributeChangedCallback() {
    if (this.queued) return;
    this.queued = true;
    queueMicrotask(() => {
      this.queued = false;
      this.render();
    });
  }

  /** Settles once the picture can be painted (or there is none). */
  ready() {
    const url = this.getAttribute('image');
    if (!url || FAILED_IMAGES.has(url) || typeof this.$image.decode !== 'function') return Promise.resolve();
    this.render();
    return this.$image.decode().catch(() => {});
  }

  /** A short shake for a refused move: transform only, none for reduced motion. */
  flash() {
    if (typeof matchMedia === 'function' && matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    this.$face.animate([
      { transform: 'translateX(0)' }, { transform: 'translateX(-0.25rem)' }, { transform: 'translateX(0.25rem)' },
      { transform: 'translateX(-0.125rem)' }, { transform: 'translateX(0)' },
    ], { duration: 260, easing: 'ease-out' });
  }

  render() {
    const attrs = Object.fromEntries(ATTRS.map((name) => [name, this.getAttribute(name)]));
    const text = tileText(attrs);
    this.$qty.textContent = text.ammo === null ? text.quantity : String(text.ammo);
    this.$qty.classList.toggle('ammo', text.ammo !== null);
    this.$qty.classList.toggle('none', text.ammo === 0);
    this.$wear.hidden = text.condition === null;
    if (text.condition !== null) {
      this.$wear.dataset.look = wear(text.condition);
      this.$bar.style.transform = `scaleX(${text.condition / 100})`;
    }
    this.$mass.textContent = text.note || text.weight;
    this.$mass.classList.toggle('note', text.note !== '');
    this.$key.textContent = text.hotkey;
    this.$name.textContent = text.name;
    this.renderArt(text.empty ? null : attrs);
    const slot = attrs['slot-number'] ?? '';
    const where = text.hotkey ? `Slot ${slot}, key ${text.hotkey}` : `Slot ${slot}`;
    let spoken = text.empty ? `${where}, empty` : `${where}, ${text.name}, ${Number.parseInt(attrs.quantity ?? '0', 10)}`;
    if (!text.empty && text.note) spoken += `, ${text.note}`;
    else if (!text.empty && text.weight) spoken += `, ${text.weight}`;
    if (text.ammo !== null) spoken += `, ${text.ammo} rounds`;
    if (text.condition !== null) spoken += `, condition ${text.condition} %`;
    this.setAttribute('aria-label', attrs.state === 'pending' ? `${spoken}, waiting for the server` : spoken);
  }

  /** Rebuild the picture only when the item, icon, label or image changed. */
  renderArt(attrs) {
    const key = attrs ? `${attrs.item}\u0000${attrs.icon ?? ''}\u0000${attrs.label ?? ''}\u0000${attrs.image ?? ''}` : '';
    if (key === this.artKey) return;
    this.artKey = key;
    if (!attrs) {
      this.$art.replaceChildren();
      this.$image.src = '';
      this.$image.style.display = 'none';
      this.$face.style.removeProperty('--accent');
      return;
    }
    if (attrs.image && !FAILED_IMAGES.has(attrs.image)) {
      this.$art.style.display = 'none';
      this.$image.src = attrs.image;
      this.$image.style.display = '';
      this.$face.style.removeProperty('--accent');
      return;
    }
    this.$image.style.display = 'none';
    this.$art.style.display = '';
    const icon = iconFor(attrs.icon) ?? iconFor(attrs.item);
    if (icon) {
      this.$art.replaceChildren(iconElement(icon.name));
      this.$face.style.setProperty('--accent', icon.accent);
      return;
    }
    const tint = TINTS[pattern(attrs.item, TINTS.length)];
    const mono = h('span', { class: 'mono' }, [initials(attrs.label ?? attrs.item)]);
    mono.style.setProperty('--tint', tint.fill);
    this.$art.replaceChildren(mono);
    this.$face.style.setProperty('--accent', tint.accent);
  }
}

define('fsx-item-tile', FsxItemTile);
