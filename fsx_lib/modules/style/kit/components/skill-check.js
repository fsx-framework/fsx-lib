// SPDX-License-Identifier: Apache-2.0
// <fsx-skill-check>: a marker sweeps once round a ring; press the key in
// the centre while it is inside the coloured zone. `check.start({ stages,
// keys })` runs the stages in a row (each `{ area, speed }`, area in
// degrees); the check emits `fsx-done` with `{ success }` once: true
// when every stage was hit, false on a press too early or too late, the
// wrong key, the marker passing the zone, or Escape. `stop()` ends it
// without an event. The marker turns by one transform animation per
// stage; one timer waits for the end of the zone.

import { angleAt, judge, makeZone, normalizeKeys, normalizeStages, periodMs, pickKey } from '../lib/skill.js';
import { define, emit, GLASS_CSS, h, shadow } from './base.js';

const NS = 'http://www.w3.org/2000/svg';
const R = 42;

const CSS = `${GLASS_CSS}
:host { display: block; width: 9rem; }
.card { position: relative; width: 9rem; height: 9rem; border-radius: 50%; display: grid; place-items: center; }
.card::before { display: none; }
svg { position: absolute; inset: 0.625rem; width: calc(100% - 1.25rem); height: calc(100% - 1.25rem); overflow: visible; }
.track { fill: none; stroke: rgb(255 255 255 / 0.12); stroke-width: 6; }
.zone { fill: none; stroke: var(--fsx-color-accent); stroke-width: 7; stroke-linecap: round; filter: drop-shadow(0 0 3px var(--fsx-color-accent-glow)); }
.needle { position: absolute; inset: 0.625rem; transform-origin: 50% 50%; }
.needle::before {
  content: ''; position: absolute; left: 50%; top: -0.2rem; width: 0.25rem; height: 1.1rem; margin-left: -0.125rem;
  border-radius: 999px; background: var(--fsx-white); box-shadow: 0 0 0.5rem rgb(255 255 255 / 0.6);
}
.key {
  display: grid; place-items: center; min-width: 2.375rem; height: 2.375rem; padding: 0 0.5rem; border-radius: var(--fsx-radius-m);
  border: 0.0625rem solid var(--fsx-color-accent-edge); border-bottom-width: 0.1875rem;
  background: linear-gradient(180deg, var(--fsx-color-accent-top), var(--fsx-color-accent)); color: var(--fsx-color-on-accent);
  font-family: var(--fsx-font-display); font-size: var(--fsx-text-l); font-weight: var(--fsx-weight-bold); text-transform: uppercase;
}
.steps { position: absolute; bottom: -1.5rem; left: 0; right: 0; display: flex; justify-content: center; gap: 0.35rem; }
.step { width: 0.5rem; height: 0.5rem; border-radius: 50%; background: rgb(255 255 255 / 0.2); }
.step.done { background: var(--fsx-white); }
.step.now { background: var(--fsx-color-accent); }
:host([state="failed"]) .card { animation: fsx-shake 300ms var(--fsx-ease) both; }
:host([state="passed"]) .key { background: var(--fsx-white); color: var(--fsx-black); }
@keyframes fsx-shake { 0%, 100% { transform: none; } 25% { transform: translateX(-0.4rem); } 75% { transform: translateX(0.4rem); } }
`;

/** An SVG arc path on the ring from `a` to `b` degrees (clockwise from the top). */
function arc(a, b) {
  const point = (deg) => {
    const rad = (deg * Math.PI) / 180;
    return `${(50 + R * Math.sin(rad)).toFixed(2)} ${(50 - R * Math.cos(rad)).toFixed(2)}`;
  };
  return `M ${point(a)} A ${R} ${R} 0 ${b - a > 180 ? 1 : 0} 1 ${point(b)}`;
}

export class FsxSkillCheck extends HTMLElement {
  constructor() {
    super();
    const root = shadow(this, CSS);
    this.done = true;
    this.timer = null;
    this.svg = document.createElementNS(NS, 'svg');
    this.svg.setAttribute('viewBox', '0 0 100 100');
    this.svg.setAttribute('aria-hidden', 'true');
    const track = document.createElementNS(NS, 'circle');
    for (const [k, v] of Object.entries({ cx: '50', cy: '50', r: String(R), class: 'track' })) track.setAttribute(k, v);
    this.$zone = document.createElementNS(NS, 'path');
    this.$zone.setAttribute('class', 'zone');
    this.svg.append(track, this.$zone);
    this.$needle = h('div', { class: 'needle', part: 'needle' });
    this.$key = h('kbd', { class: 'key', part: 'key' });
    this.$steps = h('div', { class: 'steps' });
    this.$card = h('div', { class: 'card glass overlay', part: 'card', role: 'application', 'aria-label': 'Skill check', tabindex: '0' },
      [this.svg, this.$needle, this.$key, this.$steps]);
    root.append(this.$card);
    root.addEventListener('keydown', (event) => this.onKey(event));
  }

  focus() { this.$card.focus(); }

  /** Run a check. `options.random` and `options.now` replace Math.random and the clock. */
  start({ stages, keys }, { random = Math.random, now = () => performance.now() } = {}) {
    this.stop();
    this.stages = normalizeStages(stages);
    this.keys = normalizeKeys(keys);
    this.random = random;
    this.now = now;
    this.at = 0;
    this.done = false;
    this.removeAttribute('state');
    if (this.stages.length === 0) return this.end(false);
    this.runStage();
    return true;
  }

  runStage() {
    const stage = this.stages[this.at];
    this.zone = makeZone(stage.area, this.random);
    this.key = pickKey(this.keys, this.random);
    this.period = periodMs(stage.speed);
    this.startedAt = this.now();
    this.$zone.setAttribute('d', arc(this.zone.start, this.zone.end));
    this.$key.textContent = this.key;
    this.$card.setAttribute('aria-label', `Press ${this.key.toUpperCase()} in the zone`);
    this.$steps.replaceChildren(...this.stages.map((_, i) => h('span', { class: `step${i < this.at ? ' done' : i === this.at ? ' now' : ''}` })));
    this.run?.cancel();
    this.run = this.$needle.animate([{ transform: 'rotate(0turn)' }, { transform: 'rotate(1turn)' }], { duration: this.period, easing: 'linear', fill: 'forwards' });
    clearTimeout(this.timer);
    this.timer = setTimeout(() => this.end(false), (this.period * this.zone.end) / 360 + 40);
  }

  /** A key press: the stage's key inside the zone passes it. */
  press(key) {
    if (this.done) return null;
    if (String(key).toLowerCase() !== this.key) return this.end(false);
    const result = judge(angleAt(this.now() - this.startedAt, this.period), this.zone);
    if (result !== 'hit') return this.end(false);
    this.at += 1;
    if (this.at >= this.stages.length) return this.end(true);
    this.runStage();
    return 'next';
  }

  end(success) {
    if (this.done && this.hasAttribute('state')) return null;
    this.stop();
    this.setAttribute('state', success ? 'passed' : 'failed');
    emit(this, 'fsx-done', { success });
    return success ? 'passed' : 'failed';
  }

  /** End without an event. */
  stop() {
    this.done = true;
    clearTimeout(this.timer);
    this.timer = null;
    this.run?.pause();
  }

  onKey(event) {
    if (event.repeat || event.ctrlKey || event.altKey || event.metaKey) return;
    if (event.key === 'Escape') {
      event.preventDefault();
      this.end(false);
    } else if (typeof event.key === 'string' && event.key.length === 1) {
      event.preventDefault();
      this.press(event.key);
    }
  }
}

define('fsx-skill-check', FsxSkillCheck);
