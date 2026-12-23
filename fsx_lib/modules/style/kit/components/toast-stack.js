// SPDX-License-Identifier: Apache-2.0
// <fsx-toast-stack max="5" position="top-center">: short notices at one
// screen position (top-center by default; center, top-right, top-left,
// bottom-right, bottom-left, bottom-center, center-right, center-left).
// Call `stack.push(toast)` with a string or `{ text, title?, kind?,
// duration?, icon?, iconColor?, iconAnimation?, colour?, showTime? }`. Each toast shows its kind's glyph or its own icon.
// The same toast again groups with the shown one: a ×2 badge, and its
// time starts again. It renders nothing and holds no timer while empty;
// while toasts show, one timer waits for the next expiry.

import { KIND_GLYPHS } from '../lib/glyphs.js';
import { addToast, createToasts, expireToasts, nextExpiry, removeToast } from '../lib/toasts.js';
import { define, h, shadow } from './base.js';
import { glyphElement, ICON_CSS } from './icon.js';

const CSS = `${ICON_CSS}
:host {
  position: fixed; top: var(--fsx-space-5); left: 50%; transform: translateX(-50%); z-index: var(--fsx-z-toast);
  display: flex; flex-direction: column; gap: var(--fsx-space-2); width: 22rem; pointer-events: none;
}
:host([position^="top-"]) { top: var(--fsx-space-5); bottom: auto; }
:host([position^="bottom-"]) { top: auto; bottom: var(--fsx-space-5); flex-direction: column-reverse; }
:host([position$="-left"]) { left: var(--fsx-space-5); right: auto; transform: none; }
:host([position$="-right"]) { right: var(--fsx-space-5); left: auto; transform: none; }
:host([position$="-center"]) { left: 50%; right: auto; transform: translateX(-50%); }
:host([position="center"]) { top: 50%; left: 50%; right: auto; bottom: auto; transform: translate(-50%, -50%); }
:host([position^="center-"]) { top: 50%; bottom: auto; transform: translateY(-50%); }
:host(:not([active])) { display: none; }
.toast {
  position: relative; display: grid; grid-template-columns: 0.1875rem 1.25rem 1fr auto; column-gap: var(--fsx-space-3);
  padding: var(--fsx-space-3) var(--fsx-space-4) var(--fsx-space-3) var(--fsx-space-3);
  background: var(--fsx-overlay-fill); border: var(--fsx-border); border-radius: var(--fsx-radius-m);
  box-shadow: var(--fsx-highlight), var(--fsx-depth-2); font-size: var(--fsx-text-s);
  animation: enter var(--fsx-duration-slow) var(--fsx-ease-out) both;
}
.bar { grid-row: 1 / span 2; border-radius: 999px; background: var(--fsx-color-info); }
.glyph { grid-row: 1 / span 2; width: 1.25rem; height: 1.25rem; align-self: center; color: var(--fsx-color-text-muted); }
.warning .glyph { color: var(--fsx-color-warning); }
.error .glyph { color: var(--fsx-color-error-text); }
.title, .text { grid-column: 3; }
.count {
  grid-column: 4; grid-row: 1 / span 2; align-self: center; padding: 0 0.4rem; border-radius: 999px;
  background: var(--fsx-glass-raised); border: var(--fsx-border); font-family: var(--fsx-font-display);
  font-size: var(--fsx-text-xs); font-variant-numeric: tabular-nums;
}
.count:empty { display: none; }
.title { font-family: var(--fsx-font-display); font-weight: var(--fsx-weight-bold); font-size: var(--fsx-text-s); letter-spacing: var(--fsx-tracking-display); }
.text { overflow-wrap: anywhere; }
.success .bar { background: var(--fsx-color-success); }
.warning .bar { background: var(--fsx-color-warning); }
.error .bar { background: var(--fsx-color-error); box-shadow: 0 0 0.5rem var(--fsx-color-error-edge); }
.error { border-color: var(--fsx-color-error-edge); }
.life { position: absolute; left: var(--fsx-space-3); right: var(--fsx-space-3); bottom: 0; height: 0.125rem; border-radius: 999px; background: var(--toast-colour, var(--fsx-color-text-muted)); opacity: 0.7; transform-origin: left center; }
.toast.own .bar { background: var(--toast-colour); box-shadow: none; }
@keyframes enter { from { opacity: 0; transform: translateY(-0.375rem) scale(0.98); } to { opacity: 1; transform: none; } }
`;

const now = () => performance.now();

export class FsxToastStack extends HTMLElement {
  constructor() {
    super();
    this.state = createToasts();
    this.timer = null;
    this.nodes = new Map();
    this.root = shadow(this, CSS);
    this.$list = h('div', { part: 'list' });
    this.root.append(this.$list);
  }

  connectedCallback() {
    const max = Number.parseInt(this.getAttribute('max') ?? '', 10);
    if (Number.isInteger(max) && max > 0) this.state = { ...this.state, max };
    this.setAttribute('aria-live', 'polite');
    this.setAttribute('role', 'region');
    this.setAttribute('aria-label', 'Notifications');
  }

  disconnectedCallback() {
    clearTimeout(this.timer);
    this.timer = null;
  }

  /** The most toasts at a time; the oldest go first. */
  set max(n) {
    this.setAttribute('max', String(n));
    this.state = { ...this.state, max: n, toasts: this.state.toasts.slice(-n) };
    this.render();
  }

  /** Show a toast. Returns its ID, or null when it had no text. */
  push(toast) {
    const before = this.state;
    this.state = addToast(this.state, toast, now());
    if (this.state === before) return null;
    this.render();
    return this.state.toasts[this.state.toasts.length - 1].id;
  }

  dismiss(id) {
    this.state = removeToast(this.state, id);
    this.render();
  }

  clear() {
    this.state = { ...this.state, toasts: [] };
    this.render();
  }

  expire() {
    this.state = expireToasts(this.state, now());
    this.render();
  }

  render() {
    // Shown toasts keep their nodes, so only a new one plays its entrance.
    const nodes = new Map();
    const list = this.state.toasts.map((t) => {
      const key = `${t.id}\u0000${t.kind}\u0000${t.title ?? ''}\u0000${t.text}\u0000${t.icon ?? ''}\u0000${t.iconColor ?? ''}\u0000${t.iconAnimation ?? ''}\u0000${t.colour ?? ''}\u0000${t.showTime}`;
      const node = this.nodes.get(key) ?? this.toast(t);
      node.$count.textContent = t.count > 1 ? `\u00d7${t.count}` : '';
      if (node.$life && node.expires !== t.expires) {
        node.expires = t.expires;
        node.$run?.cancel?.();
        node.$run = node.$life.animate([{ transform: 'scaleX(1)' }, { transform: 'scaleX(0)' }], { duration: t.duration, easing: 'linear', fill: 'forwards' });
      }
      nodes.set(key, node);
      return node;
    });
    for (const [key, node] of this.nodes) {
      if (!nodes.has(key)) node.remove();
    }
    this.nodes = nodes;
    list.forEach((node, i) => {
      const at = this.$list.children[i] ?? null;
      if (at !== node) this.$list.insertBefore(node, at);
    });
    this.toggleAttribute('active', list.length > 0);
    clearTimeout(this.timer);
    this.timer = null;
    const next = nextExpiry(this.state);
    if (next !== null) this.timer = setTimeout(() => this.expire(), Math.max(0, next - now()) + 16);
  }

  toast(t) {
    const role = t.kind === 'error' || t.kind === 'warning' ? 'alert' : 'status';
    const glyph = glyphElement(t.icon, t.iconColor, t.iconAnimation) ?? glyphElement(KIND_GLYPHS[t.kind], t.iconColor, t.iconAnimation);
    const node = h('div', { class: `toast ${t.kind}${t.colour ? ' own' : ''}`, part: `toast ${t.kind}`, role }, [
      h('span', { class: 'bar', 'aria-hidden': 'true' }),
      h('span', { class: 'glyph', 'aria-hidden': 'true' }, [glyph]),
      t.title ? h('span', { class: 'title' }, [t.title]) : null,
      h('span', { class: 'text' }, [t.text]),
    ]);
    node.$count = h('span', { class: 'count', part: 'count' });
    node.append(node.$count);
    if (t.colour) node.style.setProperty('--toast-colour', t.colour);
    if (t.showTime) {
      node.$life = h('span', { class: 'life', part: 'life', 'aria-hidden': 'true' });
      node.append(node.$life);
    }
    return node;
  }
}

define('fsx-toast-stack', FsxToastStack);
