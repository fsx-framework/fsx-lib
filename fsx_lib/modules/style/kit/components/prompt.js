// SPDX-License-Identifier: Apache-2.0
// <fsx-prompt key="E" text="Open the pier locker" icon="lock">: a help
// prompt, a small glass pill with a key cap, an optional glyph and an
// action. It never takes the pointer or focus; the page shows and hides
// it. `key` takes a key name ("E", "KeyE", "Escape") and shows a short
// cap; without a key there is no cap. `icon-color` and `icon-animation`
// change the glyph. It is also the text UI.

import { keyLabel } from '../lib/hud.js';
import { label } from '../lib/text.js';
import { define, GLASS_CSS, h, shadow } from './base.js';
import { glyphElement, ICON_CSS } from './icon.js';

const CSS = `${GLASS_CSS}${ICON_CSS}
:host { display: inline-block; pointer-events: none; }
.pill {
  display: flex; align-items: center; gap: var(--fsx-space-3);
  padding: var(--fsx-space-2) var(--fsx-space-4) var(--fsx-space-2) var(--fsx-space-2);
  border-radius: 999px;
}
.pill::before { display: none; }
.key {
  display: inline-grid; place-items: center; min-width: 1.875rem; height: 1.875rem; padding: 0 0.5rem;
  border: 0.0625rem solid var(--fsx-color-accent-edge); border-bottom-width: 0.125rem; border-radius: var(--fsx-radius-s);
  background: linear-gradient(180deg, var(--fsx-color-accent-top), var(--fsx-color-accent)); color: var(--fsx-color-on-accent);
  box-shadow: inset 0 1px 0 rgb(255 255 255 / 0.18), 0 0.25rem 0.75rem -0.25rem var(--fsx-color-accent-glow);
  font-family: var(--fsx-font-display); font-size: var(--fsx-text-s); font-weight: var(--fsx-weight-bold); line-height: 1;
}
.key[hidden], .glyph[hidden] { display: none; }
.glyph { width: 1.25rem; height: 1.25rem; color: var(--fsx-color-text-muted); }
:host(:not([key])) .pill { padding-left: var(--fsx-space-4); }
.text { font-size: var(--fsx-text-s); font-weight: var(--fsx-weight-medium); width: max-content; max-width: 56rem; }
`;

export class FsxPrompt extends HTMLElement {
  static get observedAttributes() { return ['key', 'text', 'icon', 'icon-color', 'icon-animation']; }

  constructor() {
    super();
    const root = shadow(this, CSS);
    this.$key = h('kbd', { class: 'key', part: 'key' });
    this.$text = h('span', { class: 'text', part: 'text' });
    this.$glyph = h('span', { class: 'glyph', part: 'icon', 'aria-hidden': 'true' });
    this.$pill = h('div', { class: 'pill glass overlay pop', part: 'pill' }, [this.$key, this.$glyph, this.$text]);
    root.append(this.$pill);
  }

  connectedCallback() {
    this.setAttribute('role', 'status');
    this.render();
  }

  attributeChangedCallback() { this.render(); }

  render() {
    const hasKey = this.hasAttribute('key');
    const key = hasKey ? keyLabel(this.getAttribute('key')) : '';
    const text = label(this.getAttribute('text'), 240) ?? '';
    this.$key.textContent = key;
    this.$key.hidden = !hasKey;
    const glyph = glyphElement(this.getAttribute('icon'), this.getAttribute('icon-color'), this.getAttribute('icon-animation'));
    this.$glyph.replaceChildren(...(glyph ? [glyph] : []));
    this.$glyph.hidden = !glyph;
    this.$text.textContent = text;
    this.setAttribute('aria-label', hasKey && text ? `${key}: ${text}` : text || key);
  }
}

define('fsx-prompt', FsxPrompt);
