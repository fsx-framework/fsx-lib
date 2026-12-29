// SPDX-License-Identifier: Apache-2.0
// <fsx-input-dialog>: a form in a glass dialog. Call
// `dialog.open({ title, fields, allowCancel, labels, size, clock })` with the
// fields the client script checked (modules/ui/shared/specs.lua): input,
// number, textarea, select (searchable or not), multi-select, checkbox,
// date, date-range, time, slider and color, each with a label, an optional
// description, placeholder, default, required and disabled. `size` is s, m,
// l or xl (two columns); `clock` is "24" or "12".
//
// Enter submits (Ctrl+Enter in a text area), Escape cancels when
// allowed, Tab stays inside. Each field shows its problem under it once
// the player has touched it or tried to submit (lib/form.js). A valid
// form emits `fsx-submit` with `{ values }`, one per field (null for an
// empty optional one); a cancel emits `fsx-cancel`. Set `problem` to
// show a message from the client script.

import { answer, fieldProblem, formProblems, initialValues, parseNumber, setValue, toggleChoice } from '../lib/form.js';
import { clampDate, iso, parseIso } from '../lib/date.js';
import { label } from '../lib/text.js';
import { define, emit, GLASS_CSS, h, shadow } from './base.js';
import { glyphElement, ICON_CSS } from './icon.js';
import { SELECT_CSS } from './select.js';
import './button.js';
import './date-field.js';
import './search-select.js';
import './time-field.js';

const SWATCHES = ['#f5f5f6', '#9aa0aa', '#1d1d22', '#cb0219', '#e0762b', '#e3c341', '#3fa65a', '#2f8fbf', '#3d5ccc', '#8a4fc7', '#c94f9b', '#7a5134'];

const CSS = `${GLASS_CSS}${ICON_CSS}
:host { display: block; width: 28rem; max-width: calc(100vw - 2 * var(--fsx-space-5)); }
:host([size="s"]) { width: 20rem; }
:host([size="l"]) { width: 40rem; }
:host([size="xl"]) { width: 56rem; }
:host([size="xl"]) .fields { grid-template-columns: 1fr 1fr; column-gap: var(--fsx-space-5); align-items: start; }
:host([size="xl"]) .wide { grid-column: 1 / -1; }
.box { padding: var(--fsx-space-5); display: grid; gap: var(--fsx-space-4); max-height: 86vh; }
h2 { margin: 0; font-family: var(--fsx-font-display); font-size: var(--fsx-text-l); font-weight: var(--fsx-weight-bold); letter-spacing: var(--fsx-tracking-display); }
h2:empty { display: none; }
.fields { display: grid; gap: var(--fsx-space-3); overflow-y: auto; padding: 0.25rem; margin: -0.25rem; }
.field { display: grid; gap: var(--fsx-space-1); }
.field.disabled { opacity: 0.55; }
.head { display: flex; align-items: center; gap: var(--fsx-space-2); color: var(--fsx-color-text-muted); font-size: var(--fsx-text-xs); }
.head .icon { width: 1rem; height: 1rem; }
.req { color: var(--fsx-color-error-text); }
.desc { font-size: var(--fsx-text-2xs); color: var(--fsx-color-text-muted); }
.problem { font-size: var(--fsx-text-xs); color: var(--fsx-color-error-text); }
.problem:empty, .desc:empty { display: none; }
input[type="text"], input[type="password"], input[type="number"], textarea {
  width: 100%; min-height: 2.25rem; padding: var(--fsx-space-2) var(--fsx-space-3); border: var(--fsx-border); border-radius: var(--fsx-radius-s);
  background: var(--fsx-glass-sunken); box-shadow: inset 0 1px 2px rgb(0 0 0 / 0.45); color: var(--fsx-color-text); font: inherit; user-select: text;
}
textarea { min-height: 4.5rem; resize: vertical; }
${SELECT_CSS}
input:hover, textarea:hover { border-color: var(--fsx-hairline-strong); }
input:focus-visible, textarea:focus-visible { outline: none; box-shadow: var(--fsx-focus-ring); }
.invalid input, .invalid textarea, .invalid select { border-color: var(--fsx-color-error-edge); }
.chips, .swatches, .row { display: flex; flex-wrap: wrap; gap: var(--fsx-space-2); align-items: center; }
.chip {
  padding: 0.3rem 0.7rem; border-radius: 999px; border: var(--fsx-border); background: var(--fsx-glass-raised); font-size: var(--fsx-text-s);
}
.chip[aria-pressed="true"] { background: var(--fsx-color-accent); border-color: var(--fsx-color-accent-edge); color: var(--fsx-color-on-accent); }
.check { display: flex; align-items: center; gap: var(--fsx-space-2); cursor: pointer; }
.check input { width: 1.125rem; height: 1.125rem; margin: 0; accent-color: var(--fsx-color-accent); }
.range { flex: 1; accent-color: var(--fsx-color-accent); cursor: pointer; }
.readout { min-width: 3rem; text-align: right; font-family: var(--fsx-font-display); font-variant-numeric: tabular-nums; }
.swatch { width: 1.5rem; height: 1.5rem; border-radius: 50%; border: 0.125rem solid var(--fsx-hairline-strong); padding: 0; }
.swatch[aria-pressed="true"] { box-shadow: 0 0 0 0.125rem var(--fsx-black), 0 0 0 0.25rem var(--fsx-white); }
.hex { width: 7rem !important; font-family: var(--fsx-font-mono) !important; }
.link { background: transparent; border: 0; padding: 0; color: var(--fsx-color-accent-text); font-size: var(--fsx-text-xs); text-decoration: underline; }
.formproblem { padding: var(--fsx-space-2) var(--fsx-space-3); border-radius: var(--fsx-radius-s); background: var(--fsx-color-error-soft); font-size: var(--fsx-text-s); }
.formproblem:empty { display: none; }
.actions { display: flex; justify-content: flex-end; gap: var(--fsx-space-2); }
fsx-button[hidden] { display: none; }
fsx-search-select { flex: 1; }
fsx-date-field { flex: 1; min-width: 18rem; }
.to { color: var(--fsx-color-text-muted); font-size: var(--fsx-text-s); }
`;

/** Today as a calendar date, kept inside the field's range. */
function todayIn(f) {
  const now = new Date();
  const today = { y: now.getFullYear(), m: now.getMonth() + 1, d: now.getDate() };
  const min = parseIso(f.min) ?? { y: 1900, m: 1, d: 1 };
  const max = parseIso(f.max) ?? { y: 2100, m: 12, d: 31 };
  return iso(clampDate(today, min, max));
}

export class FsxInputDialog extends HTMLElement {
  constructor() {
    super();
    const root = shadow(this, CSS);
    this.fields = [];
    this.values = [];
    this.touched = [];
    this.tried = false;
    this.allowCancel = true;
    this.$title = h('h2', { part: 'heading', id: 'heading' });
    this.$fields = h('div', { class: 'fields', part: 'fields' });
    this.$problem = h('div', { class: 'formproblem', role: 'alert', part: 'problem' });
    this.$cancel = h('fsx-button', { variant: 'secondary', part: 'cancel' }, ['Cancel']);
    this.$submit = h('fsx-button', { variant: 'primary', part: 'submit' }, ['Confirm']);
    this.$cancel.addEventListener('click', () => this.cancel());
    this.$submit.addEventListener('click', () => this.submit());
    root.append(h('div', { class: 'box glass overlay brand pop', part: 'box', role: 'dialog', 'aria-modal': 'true', 'aria-labelledby': 'heading' }, [
      this.$title, this.$fields, this.$problem, h('div', { class: 'actions' }, [this.$cancel, this.$submit]),
    ]));
    root.addEventListener('keydown', (event) => this.onKey(event));
  }

  /** Show a form: `{ title, fields, allowCancel, labels: { confirm, cancel }, size, clock }`. */
  open({ title, fields, allowCancel = true, labels = null, size = null, clock = '24' }) {
    if (size) this.setAttribute('size', size);
    else this.removeAttribute('size');
    this.clock = clock === '12' ? '12' : '24';
    this.fields = Array.isArray(fields) ? fields : [];
    this.values = initialValues(this.fields);
    this.touched = this.fields.map(() => false);
    this.tried = false;
    this.allowCancel = allowCancel !== false;
    this.$title.textContent = label(title, 64) ?? '';
    this.$cancel.hidden = !this.allowCancel;
    this.$cancel.textContent = label(labels?.cancel, 32) ?? 'Cancel';
    this.$submit.textContent = label(labels?.confirm, 32) ?? 'Confirm';
    this.problem = '';
    this.$rows = this.fields.map((f, i) => this.row(f, i));
    this.$fields.replaceChildren(...this.$rows.map((r) => r.node));
    this.showProblems();
  }

  set problem(text) { this.$problem.textContent = label(text, 240) ?? ''; }

  get problem() { return this.$problem.textContent; }

  /** Focus the first field that takes input. */
  focus() {
    const first = this.focusables()[0];
    if (first) first.focus();
  }

  focusables() {
    const controls = this.shadowRoot.querySelectorAll('input, textarea, select, button, fsx-date-field, fsx-time-field, fsx-search-select');
    return [...controls, this.$cancel, this.$submit].filter((el) => !el.hidden && !el.disabled && !el.closest?.('[hidden]'));
  }

  set(i, value) {
    this.values = setValue(this.values, i, value);
    this.touched = setValue(this.touched, i, true);
    this.problem = '';
    this.showProblems();
  }

  showProblems() {
    this.fields.forEach((f, i) => {
      const text = this.tried || this.touched[i] ? fieldProblem(f, this.values[i]) : null;
      const row = this.$rows[i];
      row.problem.textContent = text ?? '';
      row.node.classList.toggle('invalid', Boolean(text));
    });
  }

  submit() {
    this.tried = true;
    this.showProblems();
    const problems = formProblems(this.fields, this.values);
    const first = problems.findIndex((p) => p !== null);
    if (first >= 0) {
      this.$rows[first].focus?.();
      return false;
    }
    emit(this, 'fsx-submit', { values: answer(this.fields, this.values) });
    return true;
  }

  cancel() {
    if (this.allowCancel) emit(this, 'fsx-cancel');
  }

  onKey(event) {
    if (event.key === 'Escape') {
      event.preventDefault();
      event.stopPropagation();
      this.cancel();
    } else if (event.key === 'Enter' && !event.repeat) {
      const area = this.shadowRoot.activeElement?.localName === 'textarea';
      const onButton = ['button', 'fsx-button'].includes(this.shadowRoot.activeElement?.localName);
      if ((area && !event.ctrlKey) || onButton) return;
      event.preventDefault();
      event.stopPropagation();
      this.submit();
    } else if (event.key === 'Tab') {
      const order = this.focusables();
      const active = this.shadowRoot.activeElement;
      const at = order.findIndex((el) => el === active || el.contains?.(active));
      const next = order[(at + (event.shiftKey ? -1 : 1) + order.length) % order.length];
      event.preventDefault();
      next?.focus();
    }
  }

  /** One field's row: `{ node, problem, focus }`. */
  row(f, i) {
    const problem = h('div', { class: 'problem', role: 'alert', id: `problem-${i}` });
    const glyph = glyphElement(f.icon, f.iconColor);
    const head = h('label', { class: 'head', for: `field-${i}`, id: `label-${i}` }, [
      glyph, f.label, f.required ? h('span', { class: 'req', 'aria-hidden': 'true' }, [' *']) : null,
    ]);
    const { control, focus } = this.control(f, i);
    const node = h('div', { class: `field${f.disabled ? ' disabled' : ''}${f.type === 'textarea' ? ' wide' : ''}`, part: 'field' }, [
      f.type === 'checkbox' ? null : head,
      control,
      h('div', { class: 'desc' }, [f.description ?? '']),
      problem,
    ]);
    return { node, problem, focus };
  }

  control(f, i) {
    const common = { id: `field-${i}`, 'aria-labelledby': `label-${i}`, 'aria-describedby': `problem-${i}`, disabled: f.disabled === true };
    const blur = () => { this.touched = setValue(this.touched, i, true); this.showProblems(); };
    switch (f.type) {
      case 'input':
      case 'textarea': {
        const el = h(f.type === 'textarea' ? 'textarea' : 'input', {
          ...common, type: f.type === 'input' ? (f.password ? 'password' : 'text') : null, placeholder: f.placeholder ?? null,
          maxlength: f.maxLength ?? null, rows: f.type === 'textarea' ? '3' : null, autocomplete: 'off', spellcheck: 'false',
        });
        el.value = this.values[i] ?? '';
        el.addEventListener('input', () => this.set(i, el.value));
        el.addEventListener('blur', blur);
        return { control: el, focus: () => el.focus() };
      }
      case 'number': {
        const el = h('input', { ...common, type: 'number', placeholder: f.placeholder ?? null, min: f.min ?? null, max: f.max ?? null, step: String(10 ** -(f.precision ?? 0)) });
        el.value = this.values[i] === null ? '' : String(this.values[i]);
        el.addEventListener('input', () => this.set(i, parseNumber(el.value)));
        el.addEventListener('blur', blur);
        return { control: el, focus: () => el.focus() };
      }
      case 'slider': {
        const readout = h('span', { class: 'readout' }, [String(this.values[i])]);
        const el = h('input', { ...common, type: 'range', class: 'range', min: f.min ?? 0, max: f.max ?? 100, step: f.step ?? 1 });
        el.value = String(this.values[i]);
        el.addEventListener('input', () => {
          readout.textContent = el.value;
          this.set(i, Number(el.value));
        });
        return { control: h('div', { class: 'row' }, [el, readout]), focus: () => el.focus() };
      }
      case 'select': {
        if (f.searchable) return this.searchControl(f, i, common, blur);
        const el = h('select', common);
        const options = f.options ?? [];
        const blank = h('option', { value: '' }, [f.placeholder ?? 'Choose\u2026']);
        el.append(blank, ...options.map((o, k) => h('option', { value: String(k) }, [o.label])));
        const at = options.findIndex((o) => o.value === this.values[i]);
        el.value = at >= 0 ? String(at) : '';
        el.addEventListener('change', () => this.set(i, el.value === '' ? null : options[Number(el.value)].value));
        el.addEventListener('blur', blur);
        return { control: el, focus: () => el.focus() };
      }
      case 'multi-select': {
        const chips = (f.options ?? []).map((o) => {
          const chip = h('button', { type: 'button', class: 'chip', disabled: f.disabled === true, 'aria-pressed': String(this.values[i].includes(o.value)) }, [o.label]);
          chip.addEventListener('click', () => {
            this.set(i, toggleChoice(this.values[i], o.value, f.maxSelected));
            for (const [k, c] of chips.entries()) c.setAttribute('aria-pressed', String(this.values[i].includes(f.options[k].value)));
          });
          return chip;
        });
        return { control: h('div', { class: 'chips', role: 'group', 'aria-labelledby': `label-${i}` }, chips), focus: () => chips[0]?.focus() };
      }
      case 'checkbox': {
        const el = h('input', { ...common, type: 'checkbox' });
        el.checked = this.values[i] === true;
        el.addEventListener('change', () => this.set(i, el.checked));
        const box = h('label', { class: 'check', id: `label-${i}` }, [el, f.label, f.required ? h('span', { class: 'req' }, [' *']) : null]);
        return { control: box, focus: () => el.focus() };
      }
      case 'date':
        return this.pickControl(f, i, 'Choose a date', () => todayIn(f), () => [this.dateField(f, i, common, (v) => v, (_, v) => v)]);
      case 'date-range':
        return this.pickControl(f, i, 'Choose the dates', () => ({ from: todayIn(f), to: todayIn(f) }), () => [
          this.dateField(f, i, common, (v) => v.from, (v, from) => ({ from, to: v.to < from ? from : v.to })),
          h('span', { class: 'to' }, ['to']),
          this.dateField(f, i, common, (v) => v.to, (v, to) => ({ from: v.from > to ? to : v.from, to })),
        ]);
      case 'time':
        return this.pickControl(f, i, 'Choose a time', () => f.min ?? '12:00', () => {
          const el = h('fsx-time-field', { ...common, value: this.values[i], min: f.min ?? null, max: f.max ?? null, step: f.step ?? 5, clock: this.clock });
          el.addEventListener('change', (event) => this.set(i, event.detail.value));
          return [el];
        });
      case 'color': {
        const hex = h('input', { ...common, type: 'text', class: 'hex', maxlength: '7', spellcheck: 'false' });
        hex.value = this.values[i];
        const swatches = SWATCHES.map((c) => {
          const s = h('button', { type: 'button', class: 'swatch', disabled: f.disabled === true, 'aria-label': c, 'aria-pressed': String(c === this.values[i]) });
          s.style.setProperty('background', c);
          s.addEventListener('click', () => pick(c));
          return s;
        });
        const pick = (c) => {
          hex.value = c;
          this.set(i, c.toLowerCase());
          swatches.forEach((s, k) => s.setAttribute('aria-pressed', String(SWATCHES[k] === this.values[i])));
        };
        hex.addEventListener('input', () => this.set(i, hex.value.trim().toLowerCase()));
        hex.addEventListener('blur', blur);
        return { control: h('div', { class: 'swatches' }, [...swatches, hex]), focus: () => hex.focus() };
      }
      default:
        return { control: h('div'), focus: null };
    }
  }

  /** One date of field `i`: `read` takes it from the value, `write` gives the new value. */
  dateField(f, i, common, read, write) {
    const el = h('fsx-date-field', { ...common, id: null, value: read(this.values[i]), min: f.min ?? null, max: f.max ?? null });
    el.addEventListener('change', (event) => {
      this.set(i, write(this.values[i], event.detail.value));
      // the other date of a range may have moved with it
      for (const [k, other] of (el.parentNode?.querySelectorAll('fsx-date-field') ?? []).entries()) {
        const value = typeof this.values[i] === 'string' ? this.values[i] : this.values[i][k === 0 ? 'from' : 'to'];
        if (other.value !== value) other.value = value;
      }
    });
    return el;
  }

  /** A select with a field to search it. */
  searchControl(f, i, common, blur) {
    const el = h('fsx-search-select', { ...common, placeholder: f.placeholder ?? null });
    el.options = f.options ?? [];
    el.value = this.values[i];
    el.addEventListener('change', (event) => this.set(i, event.detail.value));
    el.addEventListener('focusout', blur);
    return { control: el, focus: () => el.focus() };
  }

  /**
   * A field that may be empty: a button (`text`) that starts it at `first()`,
   * then its controls (`draw`), with a way to clear an optional one.
   */
  pickControl(f, i, text, first, draw) {
    const wrap = h('div', { class: 'row' });
    const FIELDS = 'fsx-date-field, fsx-time-field';
    const show = () => {
      if (this.values[i] === null) {
        const pick = h('button', { type: 'button', class: 'chip', disabled: f.disabled === true }, [text]);
        pick.addEventListener('click', () => {
          this.set(i, first());
          show();
          wrap.querySelector(FIELDS)?.focus();
        });
        wrap.replaceChildren(pick);
        return;
      }
      const clear = f.required || f.disabled ? null : h('button', { type: 'button', class: 'link' }, ['Clear']);
      clear?.addEventListener('click', () => {
        this.set(i, null);
        show();
      });
      wrap.replaceChildren(...draw(), ...(clear ? [clear] : []));
    };
    show();
    return { control: wrap, focus: () => (wrap.querySelector(FIELDS) ?? wrap.querySelector('button'))?.focus() };
  }
}

define('fsx-input-dialog', FsxInputDialog);
