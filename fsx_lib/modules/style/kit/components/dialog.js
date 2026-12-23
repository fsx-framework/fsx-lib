// SPDX-License-Identifier: Apache-2.0
// <fsx-dialog heading="Sell?" text="..." confirm-label="Sell" cancel-label="Keep"
//   tone="danger" size="s|m|l|xl" hide-cancel>optional extra content</fsx-dialog>
// A confirmation, and the alert dialog. The buttons emit `fsx-choose`
// with `{ value: 'confirm' }` or `{ value: 'cancel' }`; Escape emits
// `fsx-cancel`, except with `hide-cancel` (only a confirm button). Line
// breaks in `text` show. Focus starts on Cancel for a danger tone and on
// Confirm otherwise. Tab stays inside.

import { define, emit, GLASS_CSS, h, shadow } from './base.js';
import './button.js';

const CSS = `${GLASS_CSS}
:host { display: block; width: 26rem; max-width: calc(100vw - 2 * var(--fsx-space-5)); }
:host([size="s"]) { width: 20rem; }
:host([size="l"]) { width: 40rem; }
:host([size="xl"]) { width: 56rem; }
.box { padding: var(--fsx-space-5); }
h2 {
  margin: 0 0 var(--fsx-space-2); font-family: var(--fsx-font-display); font-size: var(--fsx-text-l);
  font-weight: var(--fsx-weight-bold); letter-spacing: var(--fsx-tracking-display); line-height: 1.2;
}
h2:empty { display: none; }
p { margin: 0 0 var(--fsx-space-4); color: var(--fsx-color-text-muted); overflow-wrap: anywhere; white-space: pre-line; max-height: 50vh; overflow-y: auto; }
fsx-button[hidden] { display: none; }
p:empty { display: none; }
.extra { margin-bottom: var(--fsx-space-5); }
.actions { display: flex; justify-content: flex-end; gap: var(--fsx-space-2); }
`;

export class FsxDialog extends HTMLElement {
  static get observedAttributes() { return ['heading', 'text', 'confirm-label', 'cancel-label', 'tone', 'hide-cancel']; }

  constructor() {
    super();
    const root = shadow(this, CSS);
    this.$heading = h('h2', { part: 'heading', id: 'heading' });
    this.$text = h('p', { part: 'text', id: 'text' });
    this.$cancel = h('fsx-button', { variant: 'secondary', part: 'cancel' });
    this.$confirm = h('fsx-button', { variant: 'primary', part: 'confirm' });
    this.$cancel.addEventListener('click', () => emit(this, 'fsx-choose', { value: 'cancel' }));
    this.$confirm.addEventListener('click', () => emit(this, 'fsx-choose', { value: 'confirm' }));
    root.append(h('div', { class: 'box glass overlay brand pop', part: 'box', role: 'alertdialog', 'aria-modal': 'true', 'aria-labelledby': 'heading', 'aria-describedby': 'text' }, [
      this.$heading,
      this.$text,
      h('div', { class: 'extra' }, [h('slot')]),
      h('div', { class: 'actions', part: 'actions' }, [this.$cancel, this.$confirm]),
    ]));
    root.addEventListener('keydown', (event) => this.onKey(event));
    this.render();
  }

  attributeChangedCallback() { this.render(); }

  render() {
    this.$heading.textContent = this.getAttribute('heading') ?? '';
    this.$text.textContent = this.getAttribute('text') ?? '';
    this.$confirm.textContent = this.getAttribute('confirm-label') ?? 'Confirm';
    this.$cancel.textContent = this.getAttribute('cancel-label') ?? 'Cancel';
    this.$confirm.setAttribute('variant', this.getAttribute('tone') === 'danger' ? 'danger' : 'primary');
    this.$cancel.hidden = this.hasAttribute('hide-cancel');
  }

  /** Put focus on the safe default button. */
  focus() {
    const safe = this.getAttribute('tone') === 'danger' && !this.$cancel.hidden;
    (safe ? this.$cancel : this.$confirm).focus();
  }

  onKey(event) {
    if (event.key === 'Escape') {
      event.preventDefault();
      event.stopPropagation();
      if (!this.$cancel.hidden) emit(this, 'fsx-cancel');
    } else if (event.key === 'Tab') {
      // Two buttons and any slotted field: keep Tab inside the dialog.
      const order = [...this.querySelectorAll('input, select, textarea, button'), this.$cancel, this.$confirm].filter((el) => !el.hidden);
      const active = this.shadowRoot.activeElement ?? document.activeElement;
      const at = order.findIndex((el) => el === active || el.contains?.(active));
      const next = order[(at + (event.shiftKey ? -1 : 1) + order.length) % order.length];
      event.preventDefault();
      next.focus();
    }
  }
}

define('fsx-dialog', FsxDialog);
