// SPDX-License-Identifier: Apache-2.0
// <fsx-hud-bar icon="heart" label="Health" value="150" max="200" show-value>
// One bar of a HUD: an icon in a small glass socket and a thin track that
// fills to value / max. The fill takes the icon's accent colour; at 20 %
// and below (`level="low"`) it turns red, and at 10 % and below
// (`level="critical"`) the icon pulses three times. Only the fill's scale
// and opacity move. It never takes the pointer or focus.

import { hudState } from '../lib/hud.js';
import { iconFor } from '../lib/icons.js';
import { define, h, shadow } from './base.js';
import { ICON_CSS, iconElement } from './icon.js';

const CSS = `${ICON_CSS}
:host { display: flex; align-items: center; gap: var(--fsx-space-2); pointer-events: none; }
.socket {
  flex: none; display: grid; place-items: center; width: 1.75rem; height: 1.75rem; padding: 0.3rem;
  border: var(--fsx-border); border-radius: var(--fsx-radius-s);
  background: var(--fsx-surface-fill); box-shadow: var(--fsx-highlight), var(--fsx-depth-1);
  color: rgb(245 245 246 / 0.94);
}
.track {
  position: relative; flex: 1; height: 0.4375rem; border-radius: 999px; overflow: hidden;
  background: var(--fsx-glass-sunken); box-shadow: inset 0 0 0 1px var(--fsx-hairline), inset 0 1px 2px rgb(0 0 0 / 0.55);
}
.fill {
  position: absolute; inset: 0; border-radius: inherit; transform-origin: left center; transform: scaleX(var(--ratio, 0));
  transition: transform var(--fsx-duration-slow) var(--fsx-ease-out);
}
.fill::before, .fill::after { content: ''; position: absolute; inset: 0; border-radius: inherit; transition: opacity var(--fsx-duration) var(--fsx-ease); }
.fill::before { background: var(--accent, #d9d9de); box-shadow: inset 0 1px 0 rgb(255 255 255 / 0.45); }
.fill::after { background: linear-gradient(180deg, var(--fsx-color-error-text), var(--fsx-color-error)); opacity: 0; }
:host([level="low"]) .fill::after, :host([level="critical"]) .fill::after { opacity: 1; }
.value {
  flex: none; min-width: 2.25rem; text-align: right; font-family: var(--fsx-font-display); font-variant-numeric: tabular-nums;
  font-size: var(--fsx-text-xs); font-weight: var(--fsx-weight-medium); color: var(--fsx-color-text-muted);
  text-shadow: 0 1px 2px rgb(0 0 0 / 0.8);
}
:host(:not([show-value])) .value { display: none; }
:host([level="critical"]) .value { color: var(--fsx-color-error-text); font-weight: var(--fsx-weight-bold); }
:host([level="critical"]) .socket { border-color: var(--fsx-color-error-edge); }
.pulse { animation: fsx-hud-pulse 0.9s var(--fsx-ease) 3; }
@keyframes fsx-hud-pulse { 50% { opacity: 0.4; } }
@media (prefers-reduced-motion: reduce) { .pulse { animation: none; } }
`;

export class FsxHudBar extends HTMLElement {
  static get observedAttributes() { return ['icon', 'label', 'value', 'max']; }

  constructor() {
    super();
    const root = shadow(this, CSS);
    this.iconName = null;
    this.$socket = h('span', { class: 'socket', part: 'socket', 'aria-hidden': 'true' });
    this.$fill = h('div', { class: 'fill', part: 'fill' });
    this.$track = h('div', { class: 'track', part: 'track' }, [this.$fill]);
    this.$value = h('span', { class: 'value', part: 'value', 'aria-hidden': 'true' });
    root.append(this.$socket, this.$track, this.$value);
  }

  // The host's own attributes are set here, never in the constructor.
  connectedCallback() {
    this.setAttribute('role', 'meter');
    this.setAttribute('aria-valuemin', '0');
    this.setAttribute('aria-valuemax', '100');
    this.render();
  }

  attributeChangedCallback() {
    if (this.isConnected) this.render();
  }

  render() {
    const name = this.getAttribute('icon');
    if (name !== this.iconName) {
      this.iconName = name;
      const icon = iconFor(name);
      this.$socket.replaceChildren(...(icon ? [iconElement(name)] : []));
      if (icon) this.$fill.style.setProperty('--accent', icon.accent);
      else this.$fill.style.removeProperty('--accent');
    }
    const state = hudState(this.getAttribute('value'), this.getAttribute('max'));
    this.$fill.style.setProperty('--ratio', String(state.ratio));
    this.$value.textContent = `${state.percent}`;
    this.setAttribute('aria-label', this.getAttribute('label') ?? '');
    this.setAttribute('aria-valuenow', String(state.percent));
    const before = this.getAttribute('level');
    if (before !== state.level) {
      this.setAttribute('level', state.level);
      if (state.level === 'critical') this.pulse();
    }
  }

  /** Three soft pulses of the icon, once, when the bar turns critical. */
  pulse() {
    this.$socket.classList.remove('pulse');
    // Restart the animation: a class toggle in the next frame.
    requestAnimationFrame(() => this.$socket.classList.add('pulse'));
  }
}

define('fsx-hud-bar', FsxHudBar);
