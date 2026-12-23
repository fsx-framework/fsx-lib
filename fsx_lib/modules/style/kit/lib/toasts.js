// SPDX-License-Identifier: Apache-2.0
// Toast queue state for <fsx-toast-stack>. Pure and immutable: every
// function returns a new state. Times are milliseconds on any clock the
// caller chooses (the component uses performance.now()).

import { label } from './text.js';

/** @typedef {'info'|'success'|'warning'|'error'} ToastKind */
/** @typedef {{ id: string, text: string, title: string|null, kind: ToastKind, duration: number, icon: string|null, position: string|null, count: number }} Toast */
/** @typedef {{ toasts: ReadonlyArray<Toast & { expires: number }>, max: number, seq: number }} ToastState */

export const KINDS = Object.freeze(['info', 'success', 'warning', 'error']);
export const POSITIONS = Object.freeze(['top-center', 'center', 'top-right', 'top-left', 'bottom-right', 'bottom-left', 'bottom-center', 'center-right', 'center-left']);
export const LIMITS = Object.freeze({ minMs: 1500, maxMs: 15000, defaultMs: 5000 });

const COLOUR = /^#[0-9a-fA-F]{6}$/;
const colour = (v) => (typeof v === 'string' && COLOUR.test(v) ? v : null);
const NAME = /^[\w\-.:@/]{1,32}$/;

/**
 * A toast from a string or `{ id?, text, title?, kind?, duration?, icon?,
 * iconColor?, iconAnimation?, colour?, showTime?, position? }`, or null when there is no text.
 * @param {unknown} input
 * @returns {Omit<Toast, 'id'|'count'> & { id: string|null } | null}
 */
export function normalizeToast(input, limits = LIMITS) {
  const value = typeof input === 'string' ? { text: input } : input;
  if (value === null || typeof value !== 'object') return null;
  const text = label(value.text, 240);
  if (!text) return null;
  const ms = Number.isInteger(value.duration) ? value.duration : limits.defaultMs;
  return {
    id: typeof value.id === 'string' && value.id.length <= 64 ? value.id : null,
    text,
    title: label(value.title, 64),
    kind: KINDS.includes(value.kind) ? value.kind : 'info',
    duration: Math.min(limits.maxMs, Math.max(limits.minMs, ms)),
    icon: typeof value.icon === 'string' && NAME.test(value.icon) ? value.icon : null,
    position: POSITIONS.includes(value.position) ? value.position : null,
    iconColor: colour(value.iconColor),
    iconAnimation: typeof value.iconAnimation === 'string' ? value.iconAnimation : null,
    colour: colour(value.colour),
    showTime: value.showTime === true,
  };
}

/** Whether two toasts say the same thing (and so group as one). */
export function sameToast(a, b) {
  return a.kind === b.kind && a.title === b.title && a.text === b.text && a.icon === b.icon && a.colour === b.colour;
}

/** @returns {ToastState} */
export function createToasts(max = 5) {
  return { toasts: [], max: Math.max(1, max), seq: 0 };
}

/**
 * Add a toast at time `now`. A toast with the ID of a shown one replaces
 * it. A toast without an ID that says the same as a shown one groups
 * with it: its count goes up and its time starts again, in place. Past
 * `max`, the oldest goes first.
 * @param {ToastState} state
 * @returns {ToastState}
 */
export function addToast(state, input, now) {
  const toast = normalizeToast(input);
  if (!toast) return state;
  if (toast.id === null) {
    const twin = state.toasts.find((t) => sameToast(t, toast));
    if (twin) {
      const grouped = Object.freeze({ ...twin, count: twin.count + 1, duration: toast.duration, expires: now + toast.duration });
      return { ...state, toasts: state.toasts.map((t) => (t === twin ? grouped : t)) };
    }
  }
  const seq = state.seq + 1;
  const id = toast.id ?? `t${seq}`;
  const entry = Object.freeze({ ...toast, id, count: 1, expires: now + toast.duration });
  const rest = state.toasts.filter((t) => t.id !== id);
  const toasts = [...rest, entry].slice(-state.max);
  return { ...state, toasts, seq };
}

/** @param {ToastState} state @returns {ToastState} */
export function removeToast(state, id) {
  const toasts = state.toasts.filter((t) => t.id !== id);
  return toasts.length === state.toasts.length ? state : { ...state, toasts };
}

/** Drop every toast that expired by `now`. @param {ToastState} state */
export function expireToasts(state, now) {
  const toasts = state.toasts.filter((t) => t.expires > now);
  return toasts.length === state.toasts.length ? state : { ...state, toasts };
}

/** When the next toast expires, or null when none is shown. */
export function nextExpiry(state) {
  if (state.toasts.length === 0) return null;
  return Math.min(...state.toasts.map((t) => t.expires));
}
