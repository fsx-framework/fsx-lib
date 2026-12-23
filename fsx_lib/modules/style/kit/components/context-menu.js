// SPDX-License-Identifier: Apache-2.0
// <fsx-context-menu>: a context menu on glass. Set `menu.menu = { title,
// back, canClose, options }`, each option `{ title, description?, icon?,
// iconColor?, iconAnimation?, image?, progress?, progressColour?, arrow?,
// disabled?, readOnly?, metadata? }`. The image and the metadata rows
// `{ label, value?, progress?, progressColour? }` show beside the option on
// hover or focus.
//
// Arrow keys, Home and End move; Enter, Space (or → on an option with an
// arrow) choose: `fsx-select` with `{ index }` (1-based). ← or Backspace
// goes back (`fsx-back`) when there is a parent menu; Escape closes
// (`fsx-close`) when it may. Disabled options are skipped; read-only
// ones can be looked at but not chosen.

import { createMenuState, focusEdge, focusIndex, moveFocus } from '../lib/menu.js';
import { define, emit, GLASS_CSS, h, shadow } from './base.js';
import { glyphElement, ICON_CSS } from './icon.js';

const CSS = `${GLASS_CSS}${ICON_CSS}
:host { display: block; position: relative; width: 20rem; max-width: calc(100vw - 2 * var(--fsx-space-5)); }
.head { display: flex; align-items: center; gap: var(--fsx-space-2); padding: var(--fsx-space-3) var(--fsx-space-3) var(--fsx-space-2); }
h2 { flex: 1; margin: 0; font-family: var(--fsx-font-display); font-size: var(--fsx-text-m); font-weight: var(--fsx-weight-bold); letter-spacing: var(--fsx-tracking-display); }
.nav { width: 1.75rem; height: 1.75rem; display: grid; place-items: center; padding: 0.25rem; border-radius: var(--fsx-radius-s); background: var(--fsx-glass-raised); border: var(--fsx-border); }
.nav[hidden] { display: none; }
ul { list-style: none; margin: 0; padding: 0 var(--fsx-space-2) var(--fsx-space-2); max-height: 70vh; overflow-y: auto; display: grid; gap: 0.25rem; }
.opt {
  position: relative; display: grid; grid-template-columns: auto 1fr auto; align-items: center; column-gap: var(--fsx-space-3);
  width: 100%; text-align: left; padding: var(--fsx-space-2) var(--fsx-space-3); border-radius: var(--fsx-radius-s);
  background: var(--fsx-glass-faint); border: 0.0625rem solid var(--fsx-hairline);
}
.opt[aria-current="true"] { background: var(--fsx-glass-raised); border-color: var(--fsx-hairline-strong); box-shadow: var(--fsx-highlight); }
.opt[aria-current="true"]::before {
  content: ''; position: absolute; left: -0.0625rem; top: 0.5rem; bottom: 0.5rem; width: 0.1875rem;
  border-radius: 0 0.1875rem 0.1875rem 0; background: var(--fsx-color-accent);
}
.opt[aria-disabled="true"] { opacity: 0.45; cursor: default; }
.opt.readonly { cursor: default; }
.glyph { width: 1.25rem; height: 1.25rem; color: var(--fsx-color-text-muted); }
.glyph:empty { display: none; }
.body { min-width: 0; display: grid; gap: 0.125rem; }
.title { font-weight: var(--fsx-weight-bold); font-size: var(--fsx-text-s); }
.desc { font-size: var(--fsx-text-xs); color: var(--fsx-color-text-muted); white-space: pre-line; overflow-wrap: anywhere; }
.arrow { width: 1rem; height: 1rem; color: var(--fsx-color-text-muted); }
.track { height: 0.25rem; margin-top: 0.25rem; border-radius: 999px; overflow: hidden; background: var(--fsx-glass-sunken); }
.fill { height: 100%; transform-origin: left center; background: var(--fsx-color-accent); }
.meta {
  position: absolute; top: 0; left: calc(100% + var(--fsx-space-3)); width: 15rem; padding: var(--fsx-space-3);
  display: grid; gap: var(--fsx-space-2); border-radius: var(--fsx-radius-m); pointer-events: none;
}
:host([side="left"]) .meta { left: auto; right: calc(100% + var(--fsx-space-3)); }
.meta[hidden] { display: none; }
.meta img { display: block; width: 100%; max-height: 12rem; object-fit: contain; border-radius: var(--fsx-radius-s); }
.meta img[hidden] { display: none; }
.row { display: grid; grid-template-columns: 1fr auto; gap: var(--fsx-space-2); font-size: var(--fsx-text-xs); }
.row .label { color: var(--fsx-color-text-muted); }
.row .value { font-family: var(--fsx-font-display); font-variant-numeric: tabular-nums; }
.row .track { grid-column: 1 / -1; margin: 0; }
`;

const NAV = 'nav';

export class FsxContextMenu extends HTMLElement {
  constructor() {
    super();
    const root = shadow(this, CSS);
    this.data = { title: '', back: false, canClose: true, options: [] };
    this.state = createMenuState([]);
    this.$title = h('h2', { part: 'heading' });
    this.$back = h('button', { type: 'button', class: NAV, 'aria-label': 'Back', part: 'back' }, [glyphElement('chevron-left')]);
    this.$close = h('button', { type: 'button', class: NAV, 'aria-label': 'Close', part: 'close' }, [glyphElement('close')]);
    this.$back.addEventListener('click', () => this.back());
    this.$close.addEventListener('click', () => this.close());
    this.$list = h('ul', { role: 'menu', part: 'list' });
    this.$meta = h('div', { class: 'meta glass overlay', part: 'metadata', role: 'tooltip', hidden: true });
    root.append(h('div', { class: 'box glass overlay brand pop', part: 'box' }, [
      h('div', { class: 'head' }, [this.$back, this.$title, this.$close]),
      this.$list,
    ]), this.$meta);
    root.addEventListener('keydown', (event) => this.onKey(event));
  }

  set menu(data) {
    const options = Array.isArray(data?.options) ? data.options : [];
    this.data = { title: String(data?.title ?? ''), back: data?.back === true, canClose: data?.canClose !== false, options };
    this.state = createMenuState(options.map((o) => ({ disabled: o.disabled === true })));
    this.render();
  }

  get menu() { return this.data; }

  focus() {
    const current = this.$list.querySelector('[aria-current="true"]');
    if (current) current.focus();
    this.showMeta(this.state.index);
  }

  choose(i = this.state.index) {
    const o = this.data.options[i];
    if (!o || o.disabled || o.readOnly) return false;
    emit(this, 'fsx-select', { index: i + 1 });
    return true;
  }

  back() { if (this.data.back) emit(this, 'fsx-back'); }

  close() { if (this.data.canClose) emit(this, 'fsx-close'); }

  onKey(event) {
    const o = this.data.options[this.state.index];
    let handled = true;
    switch (event.key) {
      case 'ArrowDown': this.move(moveFocus(this.state, 1)); break;
      case 'ArrowUp': this.move(moveFocus(this.state, -1)); break;
      case 'Home': this.move(focusEdge(this.state, false)); break;
      case 'End': this.move(focusEdge(this.state, true)); break;
      case 'Enter':
      case ' ': this.choose(); break;
      case 'ArrowRight': if (o?.arrow) this.choose(); break;
      case 'ArrowLeft':
      case 'Backspace': this.back(); break;
      case 'Escape': this.close(); break;
      default: handled = false;
    }
    if (handled) {
      event.preventDefault();
      event.stopPropagation();
    }
  }

  move(state) {
    this.state = state;
    for (const [i, b] of [...this.$list.querySelectorAll('.opt')].entries()) {
      b.setAttribute('aria-current', String(i === state.index));
      b.setAttribute('tabindex', i === state.index ? '0' : '-1');
    }
    this.focus();
  }

  /** Show option `i`'s picture and metadata beside it, or hide the panel. */
  showMeta(i) {
    const { metadata, image } = this.data.options[i] ?? {};
    const rows = Array.isArray(metadata) ? metadata : [];
    if (rows.length === 0 && !image) {
      this.$meta.hidden = true;
      return;
    }
    const picture = image ? h('img', { src: image, alt: '', part: 'image' }) : null;
    picture?.addEventListener('error', () => {
      picture.hidden = true;
      if (rows.length === 0) this.$meta.hidden = true;
    });
    this.$meta.replaceChildren(...(picture ? [picture] : []), ...rows.map((r) => h('div', { class: 'row' }, [
      h('span', { class: 'label' }, [String(r.label ?? '')]),
      r.value !== undefined && r.value !== null ? h('span', { class: 'value' }, [String(r.value)]) : null,
      Number.isFinite(r.progress) ? bar(r.progress, r.progressColour) : null,
    ])));
    const button = this.$list.querySelectorAll('.opt')[i];
    this.$meta.style.setProperty('transform', `translateY(${button ? button.offsetTop : 0}px)`);
    this.$meta.hidden = false;
  }

  render() {
    this.$title.textContent = this.data.title;
    this.$back.hidden = !this.data.back;
    this.$close.hidden = !this.data.canClose;
    const nodes = this.data.options.map((o, i) => {
      const button = h('button', {
        type: 'button', role: 'menuitem', class: `opt${o.readOnly ? ' readonly' : ''}`, part: 'option',
        tabindex: i === this.state.index ? '0' : '-1', 'aria-current': String(i === this.state.index),
        'aria-disabled': o.disabled ? 'true' : null, 'aria-haspopup': o.arrow ? 'menu' : null,
      }, [
        h('span', { class: 'glyph', 'aria-hidden': 'true' }, [glyphElement(o.icon, o.iconColor, o.iconAnimation)]),
        h('span', { class: 'body' }, [
          h('span', { class: 'title' }, [String(o.title ?? '')]),
          o.description ? h('span', { class: 'desc' }, [String(o.description)]) : null,
          Number.isFinite(o.progress) ? bar(o.progress, o.progressColour) : null,
        ]),
        o.arrow ? h('span', { class: 'arrow', 'aria-hidden': 'true' }, [glyphElement('chevron-right')]) : h('span'),
      ]);
      button.addEventListener('click', () => {
        if (o.disabled) return;
        this.state = focusIndex(this.state, i);
        this.choose(i);
      });
      button.addEventListener('pointerenter', () => {
        if (!o.disabled && i !== this.state.index) this.move(focusIndex(this.state, i));
        else this.showMeta(i);
      });
      return h('li', { role: 'none' }, [button]);
    });
    this.$list.replaceChildren(...nodes);
    this.$meta.hidden = true;
  }
}

/** A thin bar filled to `percent`, in its own `colour` when given. */
function bar(percent, colour) {
  const fill = h('div', { class: 'fill' });
  if (colour) fill.style.setProperty('background', colour);
  fill.style.setProperty('transform', `scaleX(${Math.max(0, Math.min(100, percent)) / 100})`);
  return h('div', { class: 'track', role: 'progressbar', 'aria-valuenow': String(Math.round(percent)), 'aria-valuemin': '0', 'aria-valuemax': '100' }, [fill]);
}

define('fsx-context-menu', FsxContextMenu);
