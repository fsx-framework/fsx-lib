// SPDX-License-Identifier: Apache-2.0
// <fsx-progress-circle label="Searching" hint="X to cancel">: a timed
// action as a ring that fills clockwise, the radial twin of
// <fsx-progress> with the same methods:
//
//   ring.start(durationMs, { label?, elapsed? })  fill from 0 (or the elapsed share)
//   ring.finish()                                  full: done
//   ring.cancel(text = 'Cancelled')                stop where it is: cancelled
//   ring.reset()                                   forget it
//
// The ring is a pie timer: a half disc turns once (transform), and two
// half covers swap at the half way mark (opacity), all as animations for
// the whole duration, so no timer or frame callback runs while it fills.
// A solid core on top leaves a ring. The host's `state` is `running`,
// `done` or `cancelled`. It never takes the pointer or focus.

import { progressSpan } from '../lib/hud.js';
import { label as plainLabel } from '../lib/text.js';
import { define, GLASS_CSS, h, shadow } from './base.js';

const CSS = `${GLASS_CSS}
:host { display: inline-block; pointer-events: none; }
.card { display: grid; justify-items: center; gap: var(--fsx-space-2); padding: var(--fsx-space-4) var(--fsx-space-5); border-radius: var(--fsx-radius-l); }
.card::before { left: var(--fsx-space-4); right: var(--fsx-space-4); }
.dial { position: relative; width: 5rem; height: 5rem; border-radius: 50%; overflow: hidden; background: #26272e; box-shadow: inset 0 0 0 1px var(--fsx-hairline); }
.spinner, .filler, .mask { position: absolute; top: 0; width: 50%; height: 100%; }
.spinner { left: 0; transform-origin: 100% 50%; background: var(--fsx-color-accent); }
.filler { left: 50%; background: var(--fsx-color-accent); opacity: 0; }
.mask { left: 0; background: #26272e; }
.core {
  position: absolute; inset: 0.4375rem; border-radius: 50%; background: #121317;
  box-shadow: inset 0 1px 0 rgb(255 255 255 / 0.06), 0 0 0 1px rgb(0 0 0 / 0.4);
}
:host([state="done"]) .spinner, :host([state="done"]) .filler { background: var(--fsx-white); }
:host([state="cancelled"]) .dial { opacity: 0.45; }
.label {
  max-width: 12rem; overflow: hidden; white-space: nowrap; text-overflow: ellipsis;
  font-family: var(--fsx-font-display); font-size: var(--fsx-text-s); font-weight: var(--fsx-weight-bold);
  letter-spacing: var(--fsx-tracking-display);
}
:host([state="cancelled"]) .label { color: var(--fsx-color-text-muted); }
.hint { font-size: var(--fsx-text-2xs); color: var(--fsx-color-text-muted); }
.label:empty, .hint:empty { display: none; }
`;

export class FsxProgressCircle extends HTMLElement {
  static get observedAttributes() { return ['label', 'hint']; }

  constructor() {
    super();
    const root = shadow(this, CSS);
    this.runs = [];
    this.$spinner = h('div', { class: 'spinner', part: 'fill' });
    this.$filler = h('div', { class: 'filler' });
    this.$mask = h('div', { class: 'mask' });
    this.$dial = h('div', { class: 'dial', part: 'dial', role: 'progressbar', 'aria-valuemin': '0', 'aria-valuemax': '100' },
      [this.$spinner, this.$filler, this.$mask, h('div', { class: 'core' })]);
    this.$label = h('span', { class: 'label', part: 'label' });
    this.$hint = h('span', { class: 'hint', part: 'hint' });
    this.$card = h('div', { class: 'card glass overlay brand', part: 'card' }, [this.$dial, this.$label, this.$hint]);
    root.append(this.$card);
  }

  connectedCallback() {
    this.setAttribute('role', 'status');
    this.render();
  }

  attributeChangedCallback() { this.render(); }

  render() {
    const text = this.getAttribute('label') ?? '';
    this.$label.textContent = text;
    this.$hint.textContent = this.getAttribute('hint') ?? '';
    this.$dial.setAttribute('aria-label', text);
  }

  /** Fill over `duration` ms, `elapsed` ms of which may have passed. */
  start(duration, { label, elapsed = 0 } = {}) {
    this.stop();
    const name = plainLabel(label, 48);
    if (name) this.setAttribute('label', name);
    const { from, remaining } = progressSpan(duration, elapsed);
    const total = Math.max(1, remaining / Math.max(0.0001, 1 - from));
    const timing = { duration: total, delay: -from * total, easing: 'linear', fill: 'forwards' };
    this.setAttribute('state', 'running');
    this.$dial.setAttribute('aria-valuenow', String(Math.round(from * 100)));
    // The covers swap at the half way mark: both steps sit at offset 0.5.
    this.runs = [
      this.$spinner.animate([{ transform: 'rotate(0turn)' }, { transform: 'rotate(1turn)' }], timing),
      this.$filler.animate([{ opacity: 0 }, { opacity: 0, offset: 0.5 }, { opacity: 1, offset: 0.5 }, { opacity: 1 }], timing),
      this.$mask.animate([{ opacity: 1 }, { opacity: 1, offset: 0.5 }, { opacity: 0, offset: 0.5 }, { opacity: 0 }], timing),
    ];
    this.$card.animate([{ opacity: 0, transform: 'scale(0.96)' }, { opacity: 1, transform: 'none' }], { duration: 160, easing: 'ease-out' });
    return this.runs[0];
  }

  stop() {
    for (const run of this.runs) run.cancel();
    this.runs = [];
  }

  finish() {
    for (const run of this.runs) run.finish();
    this.setAttribute('state', 'done');
    this.$dial.setAttribute('aria-valuenow', '100');
  }

  cancel(text = 'Cancelled') {
    for (const run of this.runs) run.pause();
    this.setAttribute('state', 'cancelled');
    const name = plainLabel(text, 48);
    if (name) this.setAttribute('label', name);
  }

  reset() {
    this.stop();
    this.removeAttribute('state');
  }
}

define('fsx-progress-circle', FsxProgressCircle);
