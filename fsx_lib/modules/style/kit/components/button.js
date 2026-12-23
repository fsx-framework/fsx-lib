// SPDX-License-Identifier: Apache-2.0
// <fsx-button variant="primary|secondary|ghost|danger" disabled>Label</fsx-button>
// A native button inside, so keyboard and focus behave as usual. A
// disabled button swallows clicks before page listeners see them.

import { define, h, shadow } from './base.js';

const CSS = `
:host { display: inline-block; }
button {
  position: relative; min-height: 2.25rem; padding: 0 var(--fsx-space-4);
  border: var(--fsx-border); border-radius: var(--fsx-radius-s);
  background: var(--fsx-glass-raised); box-shadow: var(--fsx-highlight);
  font-size: var(--fsx-text-s); font-weight: var(--fsx-weight-bold);
  transition: transform var(--fsx-duration-fast) var(--fsx-ease);
}
button::after {
  content: ''; position: absolute; inset: 0; border-radius: inherit; pointer-events: none;
  background: rgb(255 255 255 / 0.07); opacity: 0;
  transition: opacity var(--fsx-duration-fast) var(--fsx-ease);
}
button:hover::after { opacity: 1; }
button:hover { border-color: var(--fsx-hairline-strong); }
button:active { transform: translateY(0.0625rem) scale(0.98); }
:host([variant="primary"]) button, :host([variant="danger"]) button {
  background: linear-gradient(180deg, var(--fsx-color-accent-top), var(--fsx-color-accent)); border-color: var(--fsx-color-accent-edge);
  color: var(--fsx-color-on-accent); box-shadow: inset 0 1px 0 rgb(255 255 255 / 0.18), 0 0.375rem 1rem -0.375rem var(--fsx-color-accent-glow);
}
:host([variant="primary"]) button::after, :host([variant="danger"]) button::after { background: rgb(0 0 0 / 0.2); }
:host([variant="ghost"]) button { background: transparent; border-color: transparent; box-shadow: none; }
:host([variant="ghost"]) button:hover { border-color: var(--fsx-hairline); }
:host([disabled]) button { opacity: 0.45; cursor: default; transform: none; }
:host([disabled]) button::after { opacity: 0; }
`;

export class FsxButton extends HTMLElement {
  static get observedAttributes() { return ['disabled']; }

  constructor() {
    super();
    const root = shadow(this, CSS, { delegatesFocus: true });
    this.$button = h('button', { part: 'button', type: 'button' }, [h('slot')]);
    root.append(this.$button);
    this.addEventListener('click', (event) => {
      if (this.hasAttribute('disabled')) {
        event.preventDefault();
        event.stopImmediatePropagation();
      }
    }, { capture: true });
    this.render();
  }

  attributeChangedCallback() { this.render(); }

  render() {
    const disabled = this.hasAttribute('disabled');
    this.$button.disabled = disabled;
    this.$button.setAttribute('aria-disabled', String(disabled));
  }

  focus(options) { this.$button.focus(options); }
}

define('fsx-button', FsxButton);
