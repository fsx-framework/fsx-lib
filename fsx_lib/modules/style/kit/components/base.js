// SPDX-License-Identifier: Apache-2.0
// Shared helpers for FSX web components. Each component keeps its markup
// in an open shadow root and styles it with the tokens of tokens.css,
// which custom properties carry into the shadow tree. Text always goes
// in with textContent, never innerHTML.

/** Shadow styles every component starts from. */
export const BASE_CSS = `
:host { box-sizing: border-box; font-family: var(--fsx-font); color: var(--fsx-color-text); }
:host([hidden]) { display: none !important; }
*, *::before, *::after { box-sizing: border-box; }
button { font: inherit; color: inherit; cursor: pointer; }
::-webkit-scrollbar { width: var(--fsx-scrollbar-size); height: var(--fsx-scrollbar-size); }
::-webkit-scrollbar-track, ::-webkit-scrollbar-corner { background: transparent; }
::-webkit-scrollbar-thumb {
  border: 0.0625rem solid rgb(255 255 255 / 0.28); border-radius: 999px; background: rgb(255 255 255 / 0.12);
}
::-webkit-scrollbar-thumb:hover { background: rgb(255 255 255 / 0.22); }
button:focus-visible, [tabindex]:focus-visible { outline: none; box-shadow: var(--fsx-focus-ring); }
`;

/**
 * The glass surface components share: smoke fill, hairline, a highlight
 * on the top edge and a long shadow. `.brand` adds the accent rule on
 * the top edge that marks an FSX surface. `.pop` fades and lifts it in;
 * only opacity and transform move, and not at all for reduced motion.
 */
export const GLASS_CSS = `
.glass {
  position: relative;
  border: var(--fsx-border);
  border-radius: var(--fsx-radius-l);
  background: var(--fsx-surface-fill);
  box-shadow: var(--fsx-highlight), var(--fsx-depth-3);
}
.glass.overlay { background: var(--fsx-overlay-fill); box-shadow: var(--fsx-highlight), var(--fsx-depth-4); }
.glass.brand::before {
  content: ''; position: absolute; top: 0; left: var(--fsx-space-5); right: var(--fsx-space-5);
  height: 0.125rem; border-radius: 0 0 0.125rem 0.125rem; background: var(--fsx-color-accent);
  box-shadow: 0 0 0.75rem var(--fsx-color-accent-glow);
}
.pop { animation: fsx-pop var(--fsx-duration) var(--fsx-ease-out) both; }
@keyframes fsx-pop {
  from { opacity: 0; transform: translateY(0.375rem) scale(0.98); }
  to { opacity: 1; transform: none; }
}
`;

/**
 * Create an element with attributes and children. Strings become text
 * nodes, so nothing here parses markup.
 * @param {string} tag
 * @param {Record<string, string|boolean|null|undefined>} [attrs]
 * @param {Array<Node|string|null|undefined>} [children]
 * @returns {HTMLElement}
 */
export function h(tag, attrs = {}, children = []) {
  const el = document.createElement(tag);
  for (const [name, value] of Object.entries(attrs)) {
    if (value === true) el.setAttribute(name, '');
    else if (value !== false && value !== null && value !== undefined) el.setAttribute(name, String(value));
  }
  for (const child of children) {
    if (child === null || child === undefined) continue;
    el.append(typeof child === 'string' ? document.createTextNode(child) : child);
  }
  return el;
}

/** Attach an open shadow root with the base and component styles. */
export function shadow(host, css, options = {}) {
  const root = host.attachShadow({ mode: 'open', ...options });
  const style = document.createElement('style');
  style.textContent = BASE_CSS + css;
  root.append(style);
  return root;
}

/** Register a custom element once (several bundles may import the kit). */
export function define(name, cls) {
  if (!customElements.get(name)) customElements.define(name, cls);
}

/** Dispatch a composed, bubbling event from a component. */
export function emit(host, type, detail) {
  host.dispatchEvent(new CustomEvent(type, { detail, bubbles: true, composed: true }));
}
