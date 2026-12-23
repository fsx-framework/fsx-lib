// SPDX-License-Identifier: Apache-2.0
// <fsx-progress label="Drinking" hint="X cancel">: a timed action's bar, a
// small glass card with a label, an optional key hint and a thin track.
//
//   bar.start(durationMs, { label?, elapsed? })  fill from 0 (or from the
//                                                 elapsed share) to full
//   bar.finish()                                  fill to full: done
//   bar.cancel(text = 'Cancelled')                stop where it is: cancelled
//
// The fill is one linear transform animation for the whole duration, so
// no timer or frame callback runs while it fills. The host's `state` is
// `running`, `done` or `cancelled`; the page hides the bar when it likes.
// It never takes the pointer or focus.

import { progressSpan } from '../lib/hud.js';
import { label as plainLabel } from '../lib/text.js';
import { define, GLASS_CSS, h, shadow } from './base.js';

const CSS = `${GLASS_CSS}
:host { display: block; width: 20rem; pointer-events: none; }
.card { padding: var(--fsx-space-3) var(--fsx-space-4) var(--fsx-space-3); border-radius: var(--fsx-radius-m); }
.card::before { left: var(--fsx-space-3); right: var(--fsx-space-3); }
.row { display: flex; align-items: baseline; justify-content: space-between; gap: var(--fsx-space-3); }
.label {
  min-width: 0; overflow: hidden; white-space: nowrap; text-overflow: ellipsis;
  font-family: var(--fsx-font-display); font-size: var(--fsx-text-s); font-weight: var(--fsx-weight-bold);
  letter-spacing: var(--fsx-tracking-display);
}
.hint { flex: none; font-size: var(--fsx-text-2xs); color: var(--fsx-color-text-muted); white-space: nowrap; }
.hint:empty { display: none; }
.track {
  position: relative; margin-top: var(--fsx-space-2); height: 0.375rem; border-radius: 999px; overflow: hidden;
  background: var(--fsx-glass-sunken); box-shadow: inset 0 0 0 1px var(--fsx-hairline), inset 0 1px 2px rgb(0 0 0 / 0.55);
}
.fill {
  position: absolute; inset: 0; border-radius: inherit; transform-origin: left center; transform: scaleX(0);
  background: linear-gradient(90deg, var(--fsx-color-accent-hover), var(--fsx-color-accent) 70%, var(--fsx-color-accent-text));
  box-shadow: 0 0 0.75rem var(--fsx-color-accent-glow);
}
:host([state="done"]) .fill { background: linear-gradient(180deg, #ffffff, #c9c9d0); box-shadow: none; }
:host([state="cancelled"]) .fill { opacity: 0.35; }
:host([state="cancelled"]) .label { color: var(--fsx-color-text-muted); }
`;

export class FsxProgress extends HTMLElement {
  static get observedAttributes() { return ['label', 'hint']; }

  constructor() {
    super();
    const root = shadow(this, CSS);
    this.run = null;
    this.$label = h('span', { class: 'label', part: 'label' });
    this.$hint = h('span', { class: 'hint', part: 'hint' });
    this.$fill = h('div', { class: 'fill', part: 'fill' });
    this.$track = h('div', { class: 'track', part: 'track', role: 'progressbar', 'aria-valuemin': '0', 'aria-valuemax': '100' }, [this.$fill]);
    this.$card = h('div', { class: 'card glass overlay brand', part: 'card' }, [
      h('div', { class: 'row' }, [this.$label, this.$hint]),
      this.$track,
    ]);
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
    this.$track.setAttribute('aria-label', text);
  }

  /**
   * Fill over `duration` ms; `elapsed` ms may already have passed (a page
   * that loads mid-action). Returns the fill animation.
   */
  start(duration, { label, elapsed = 0 } = {}) {
    this.run?.cancel();
    const name = plainLabel(label, 48);
    if (name) this.setAttribute('label', name);
    const { from, remaining } = progressSpan(duration, elapsed);
    this.setAttribute('state', 'running');
    this.$track.setAttribute('aria-valuenow', String(Math.round(from * 100)));
    this.run = this.$fill.animate(
      [{ transform: `scaleX(${from})` }, { transform: 'scaleX(1)' }],
      { duration: Math.max(1, remaining), easing: 'linear', fill: 'forwards' },
    );
    this.$card.animate([{ opacity: 0, transform: 'translateY(0.375rem)' }, { opacity: 1, transform: 'none' }],
      { duration: 160, easing: 'ease-out' });
    return this.run;
  }

  /** The action completed: the bar is full. */
  finish() {
    this.run?.finish();
    this.setAttribute('state', 'done');
    this.$track.setAttribute('aria-valuenow', '100');
  }

  /** The action was cancelled: the fill stops where it is. */
  cancel(text = 'Cancelled') {
    this.run?.pause();
    this.setAttribute('state', 'cancelled');
    const name = plainLabel(text, 48);
    if (name) this.setAttribute('label', name);
  }

  /** Stop the fill and forget it (before hiding the bar). */
  reset() {
    this.run?.cancel();
    this.run = null;
    this.removeAttribute('state');
  }
}

define('fsx-progress', FsxProgress);
