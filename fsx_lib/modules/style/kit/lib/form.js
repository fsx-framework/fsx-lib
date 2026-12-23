// SPDX-License-Identifier: Apache-2.0
// The input dialog's form: starting values, the problem with a field as
// the player types, and the answer that is posted. The same rules as
// modules/ui/shared/specs.lua, which checks the answer again on the client script
// and, for a server request, on the server. Pure: no DOM.

/** @typedef {{ type: string, label: string, required?: boolean, disabled?: boolean, default?: unknown,
 *  min?: number|string, max?: number|string, step?: number, precision?: number, minLength?: number,
 *  maxLength?: number, options?: { value: string|number, label: string }[], maxSelected?: number }} Field */

export const FIELD_TYPES = Object.freeze(['input', 'number', 'textarea', 'select', 'multi-select', 'checkbox', 'date', 'date-range', 'time', 'slider', 'color']);

const COLOR = /^#[0-9a-fA-F]{6}$/;
const DATE = /^\d{4}-\d{2}-\d{2}$/;
const TIME = /^\d{2}:\d{2}$/;
const isRange = (v) => v !== null && typeof v === 'object' && DATE.test(v.from) && DATE.test(v.to);

const chars = (text) => [...text].length;
const clean = (text, area) => String(text ?? '').replace(area ? /\r\n?/g : /[\r\n]+/g, area ? '\n' : ' ').trim();

/**
 * The value each field starts with: text '' for input and text area,
 * null for an empty number, select, date or time, a list for a
 * multi-select, `{ from, to }` for a date range.
 * @param {Field[]} fields
 */
export function initialValues(fields) {
  return fields.map((f) => {
    switch (f.type) {
      case 'input':
      case 'textarea': return typeof f.default === 'string' ? f.default : '';
      case 'number': return typeof f.default === 'number' ? f.default : null;
      case 'slider': return typeof f.default === 'number' ? f.default : Number(f.min ?? 0);
      case 'select': return f.default ?? null;
      case 'multi-select': return Array.isArray(f.default) ? [...f.default] : [];
      case 'checkbox': return f.default === true;
      case 'date': return typeof f.default === 'string' && DATE.test(f.default) ? f.default : null;
      case 'date-range': return isRange(f.default) ? { from: f.default.from, to: f.default.to } : null;
      case 'time': return typeof f.default === 'string' && TIME.test(f.default) ? f.default : null;
      case 'color': return typeof f.default === 'string' && COLOR.test(f.default) ? f.default.toLowerCase() : '#ffffff';
      default: return null;
    }
  });
}

const empty = (v) => v === null || v === undefined || v === '' || (Array.isArray(v) && v.length === 0);

/**
 * What is wrong with `value` for field `f`, in words for the player, or
 * null when it is fine.
 * @param {Field} f
 */
export function fieldProblem(f, value) {
  if (f.disabled) return null;
  if (f.type === 'checkbox') return f.required && value !== true ? 'Check this to go on.' : null;
  if (empty(value) || (typeof value === 'string' && clean(value, f.type === 'textarea') === '')) {
    return f.required ? 'Required.' : null;
  }
  switch (f.type) {
    case 'input':
    case 'textarea': {
      const n = chars(clean(value, f.type === 'textarea'));
      if (n < (f.minLength ?? 0)) return `At least ${f.minLength} characters.`;
      if (n > (f.maxLength ?? Infinity)) return `At most ${f.maxLength} characters.`;
      return null;
    }
    case 'number':
    case 'slider': {
      if (typeof value !== 'number' || !Number.isFinite(value)) return 'Enter a number.';
      const lo = f.min ?? -Infinity;
      const hi = f.max ?? Infinity;
      if (value < lo || value > hi) {
        if (Number.isFinite(lo) && Number.isFinite(hi)) return `Between ${lo} and ${hi}.`;
        return Number.isFinite(lo) ? `At least ${lo}.` : `At most ${hi}.`;
      }
      return null;
    }
    case 'select':
      return (f.options ?? []).some((o) => o.value === value) ? null : 'Choose one of the options.';
    case 'multi-select':
      if (!Array.isArray(value) || value.some((v) => !(f.options ?? []).some((o) => o.value === v))) return 'Choose from the options.';
      return value.length > (f.maxSelected ?? Infinity) ? `Choose at most ${f.maxSelected}.` : null;
    case 'date':
      if (typeof value !== 'string' || !DATE.test(value)) return 'Pick a date.';
      if ((f.min && value < f.min) || (f.max && value > f.max)) return `Pick a date from ${f.min ?? 'any day'} to ${f.max ?? 'any day'}.`;
      return null;
    case 'date-range':
      if (!isRange(value)) return 'Pick two dates.';
      if (value.from > value.to) return 'The first date must be before the second.';
      if ((f.min && value.from < f.min) || (f.max && value.to > f.max)) return `Pick dates from ${f.min ?? 'any day'} to ${f.max ?? 'any day'}.`;
      return null;
    case 'time':
      if (typeof value !== 'string' || !TIME.test(value)) return 'Pick a time.';
      if ((f.min && value < f.min) || (f.max && value > f.max)) return `Pick a time from ${f.min ?? '00:00'} to ${f.max ?? '23:59'}.`;
      return null;
    case 'color':
      return typeof value === 'string' && COLOR.test(value) ? null : 'Use a colour like #cb0219.';
    default:
      return null;
  }
}

/** The problem of each field, null where there is none. */
export function formProblems(fields, values) {
  return fields.map((f, i) => fieldProblem(f, values[i]));
}

/**
 * The answer to post, one value per field: trimmed text, a number rounded
 * to the field's precision or slider step, null for an empty optional
 * field. Call it once formProblems() finds nothing.
 * @param {Field[]} fields
 */
export function answer(fields, values) {
  return fields.map((f, i) => {
    const v = f.disabled ? f.default ?? null : values[i];
    switch (f.type) {
      case 'input':
      case 'textarea': {
        const text = clean(v, f.type === 'textarea');
        return text === '' ? null : text;
      }
      case 'number': {
        if (typeof v !== 'number') return null;
        const scale = 10 ** (f.precision ?? 0);
        return Math.round(v * scale) / scale;
      }
      case 'slider': {
        const step = f.step ?? 1;
        const lo = Number(f.min ?? 0);
        return Math.min(Number(f.max ?? 100), lo + Math.round((Number(v) - lo) / step) * step);
      }
      case 'checkbox': return v === true;
      case 'multi-select': return Array.isArray(v) ? [...v] : [];
      case 'color': return typeof v === 'string' ? v.toLowerCase() : null;
      default: return empty(v) ? null : v;
    }
  });
}

/** `values` with field `i` set to `value` (a new list). */
export function setValue(values, i, value) {
  return values.map((v, j) => (j === i ? value : v));
}

/**
 * A multi-select's chosen values after toggling `value`: added at the
 * end, or removed; never past `max`.
 */
export function toggleChoice(chosen, value, max = Infinity) {
  if (chosen.includes(value)) return chosen.filter((v) => v !== value);
  return chosen.length >= max ? chosen : [...chosen, value];
}

/** A number typed into a field: a finite number, or null for none. */
export function parseNumber(text) {
  const t = String(text ?? '').trim().replace(',', '.');
  if (t === '') return null;
  const n = Number(t);
  return Number.isFinite(n) ? n : Number.NaN;
}
