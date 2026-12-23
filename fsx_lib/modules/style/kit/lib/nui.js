// SPDX-License-Identifier: Apache-2.0
// The NUI bridge every FSX page uses. Messages from the client script are
// `{ fsx: 1, type, ... }` (SendNUIMessage); the page answers through NUI
// callbacks with a JSON POST to https://<resource>/<callback>. A callback
// always answers `{ ok: true|false, ... }`.

export const PROTOCOL = 1;

/**
 * The resource that owns this page, from FiveM's GetParentResourceName,
 * or `fallback` in a plain browser.
 */
export function resourceName(win = globalThis, fallback = 'fsx-dev') {
  return typeof win.GetParentResourceName === 'function' ? win.GetParentResourceName() : fallback;
}

/**
 * Post `data` to the NUI callback `name` of this page's resource. Never
 * throws: a failed request resolves `{ ok: false, code: 'NUI_FAILED' }`
 * (in NUI callback strict mode a blocked request resolves not-ok too).
 * @param {string} name
 * @param {unknown} data
 * @returns {Promise<{ ok: boolean, [key: string]: unknown }>}
 */
export async function post(name, data = {}, { fetch = globalThis.fetch, win = globalThis } = {}) {
  try {
    const response = await fetch(`https://${resourceName(win)}/${name}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json; charset=UTF-8' },
      body: JSON.stringify(data),
    });
    if (!response.ok) return { ok: false, code: 'NUI_FAILED' };
    const text = await response.text();
    const body = text ? JSON.parse(text) : {};
    return body !== null && typeof body === 'object' ? { ok: true, ...body } : { ok: true };
  } catch {
    return { ok: false, code: 'NUI_FAILED' };
  }
}

/**
 * The FSX message in a window `message` event, or null for anything else
 * (another protocol version, a foreign frame's message, a malformed one).
 */
export function readMessage(event) {
  const data = event && event.data;
  if (data === null || typeof data !== 'object') return null;
  if (data.fsx !== PROTOCOL || typeof data.type !== 'string') return null;
  return data;
}

/**
 * Call `handler(message)` for each FSX message. Returns a function that
 * stops listening.
 */
export function listen(handler, win = globalThis) {
  const onMessage = (event) => {
    const message = readMessage(event);
    if (message) handler(message);
  };
  win.addEventListener('message', onMessage);
  return () => win.removeEventListener('message', onMessage);
}

/**
 * Whether a keyboard event closes the page: Escape, or one of `keys`
 * (KeyboardEvent.key or .code values such as 'F2' or 'KeyI').
 */
export function isCloseKey(event, keys = []) {
  if (!event || event.repeat) return false;
  if (event.key === 'Escape') return true;
  return keys.some((k) => k === event.key || k === event.code);
}
