// SPDX-License-Identifier: Apache-2.0
// fsx_lib page controller: one layer per screen, all hidden while idle.
// Messages from the client scripts (`{ fsx: 1, type, ... }`):
//   toast { toast }                      a toast at its position (never takes focus)
//   toastHide { id }                     takes the toast with that ID away
//   toastPlace { place, max }            where toasts without a position go, and how many
//   items { items }                      each item's own colour and place, from the settings
//   menu { menu } / close { id }         a server menu or confirmation
//   progress { progress } / progressEnd  a progress bar or circle
//   textui { textui | false }            the text UI
//   input { input } / alert { alert }    a dialog; modalClose { id } closes it
//   context { context } / contextClose   a context menu
//   listMenu { menu } / listMenuClose    a list menu
//   radial { radial } / radialClose      the radial menu
//   skill { skill } / skillClose { id }  a skill check
//   copy { text }                        a text for the player's clipboard
// Answers go back through the NUI callbacks answer, cancel, input,
// alert, context, listMenu, radial and skill. The client scripts check
// every answer again; a stale ID or token is ignored there.

import '../../style/kit/index.js';
import '../../style/kit/theme.js';
import { applyPlace, parsePlace, watchLayout } from '../../style/kit/layout.js';
import { h } from '../../style/kit/components/base.js';
import { normalizeMenu } from '../../style/kit/lib/menu.js';
import { listen, post } from '../../style/kit/lib/nui.js';
import { ACCENT_NAMES, accentProperties, colour } from '../../style/kit/lib/theme.js';
import { POSITIONS } from '../../style/kit/lib/toasts.js';

const layer = (id) => document.getElementById(id);
const L = {
  toasts: layer('toasts'), menu: layer('menu'), progress: layer('progress'), textui: layer('textui'), modal: layer('modal'),
  context: layer('context'), listmenu: layer('listmenu'), radial: layer('radial'), skill: layer('skill'),
};

// The owner's colour and place for each item (settings.json: <item>.accent
// and <item>.place). `dressed` holds what each layer shows now, so a change
// reaches an open screen too.
let items = {};
const dressed = new Map();

/**
 * Give `el` the look of `item`, and put `box` (its frame) at its place.
 * `asked` is what the script chose for this one: its colour wins over the
 * owner's, its place only counts where the owner chose none.
 */
function dress(layerEl, item, el, box = null, asked = {}) {
  dressed.set(layerEl, { item, el, box, asked });
  const own = colour(asked.colour) ?? colour(items[item]?.accent);
  const properties = own ? accentProperties(own) : {};
  for (const name of ACCENT_NAMES) {
    if (own) el.style.setProperty(name, properties[name]);
    else el.style.removeProperty(name);
  }
  if (!box) return;
  const place = parsePlace(items[item]?.place) ? items[item].place : asked.place;
  const placed = applyPlace(box, place);
  box.style.position = placed ? 'fixed' : '';
  // a context menu near the right edge shows its details on the left
  if (item !== 'contextmenu') return;
  if (placed && parsePlace(place).x > 60) el.setAttribute('side', 'left');
  else el.removeAttribute('side');
}

function setItems(next) {
  items = next && typeof next === 'object' ? next : {};
  for (const [layerEl, d] of dressed) dress(layerEl, d.item, d.el, d.box, d.asked);
}

/** Put `view` alone in `el`, show it, and focus it on the next frame when asked. */
function show(el, view, focus) {
  if (view.parentNode !== el) el.replaceChildren(view);
  el.hidden = false;
  if (focus) requestAnimationFrame(() => view.focus());
}

function hide(el) {
  el.replaceChildren();
  el.hidden = true;
}

/** A view element kept while its layer shows, so updates keep focus. */
function viewIn(el, tag) {
  const current = el.firstElementChild ?? el.children?.[0];
  return current && current.localName === tag ? current : h(tag);
}

/** Put `text` on the clipboard. The game gives pages no clipboard API. */
function copy(text) {
  const before = document.activeElement;
  const box = h('textarea', { class: 'copy', 'aria-hidden': 'true' });
  box.value = String(text ?? '');
  document.body.append(box);
  box.focus();
  box.select();
  document.execCommand('copy');
  box.remove();
  if (before && before !== document.body) before.focus?.();
}

// ------------------------------------------------------------ toasts

const stacks = new Map();
let most = 5;

function stackFor(position) {
  const at = POSITIONS.includes(position) ? position : 'top-center';
  if (!stacks.has(at)) {
    const stack = h('fsx-toast-stack', { max: String(most), position: at });
    L.toasts.append(stack);
    stacks.set(at, stack);
  }
  return stacks.get(at);
}

// The player's own spot: every toast that names no position.
const ROWS = { t: 'top', m: 'center', b: 'bottom' };
const own = h('fsx-toast-stack', { max: '5', position: 'top-center' });
L.toasts.append(own);

const everyStack = () => [own, ...stacks.values()];

function placeToasts(place, max) {
  if (Number.isInteger(max) && max >= 1 && max !== most) {
    most = max;
    for (const stack of everyStack()) stack.max = max;
  }
  if (!applyPlace(own, place)) return;
  // the row says which way the stack grows; applyPlace sets the rest
  own.setAttribute('position', `${ROWS[parsePlace(place).v]}-center`);
}

function hideToast(id) {
  for (const stack of everyStack()) stack.dismiss(id);
}

function toast(t) {
  // the same ID again may have moved to another place
  if (t?.id) for (const stack of everyStack()) if (stack !== (t.position ? stackFor(t.position) : own)) stack.dismiss(t.id);
  (t?.position ? stackFor(t.position) : own).push(t);
}

let sample = null;
watchLayout(() => [{ key: 'toast.place', el: own }], (on) => {
  clearInterval(sample);
  own.clear();
  if (!on) return;
  // the same ID replaces the sample, so its time starts again
  const show = () => own.push({ id: 'sample', text: 'Notifications appear here.', duration: 15000 });
  show();
  sample = setInterval(show, 10000);
});
post('fsx_ready');

// ------------------------------------------------------------ server menus

let menuId = null;

function closeMenu() {
  menuId = null;
  hide(L.menu);
}

function answerMenu(id, value) {
  if (menuId !== id) return;
  closeMenu();
  post('answer', { id, value });
}

function cancelMenu(id) {
  if (menuId !== id) return;
  closeMenu();
  post('cancel', { id });
}

function showMenu(input) {
  const menu = normalizeMenu(input);
  if (!menu) return;
  let view;
  if (menu.kind === 'confirm') {
    const yes = menu.items.find((i) => i.value === 'confirm');
    const no = menu.items.find((i) => i.value === 'cancel');
    view = h('fsx-dialog', {
      heading: menu.title, text: menu.text, tone: menu.tone,
      'confirm-label': yes ? yes.label : 'Confirm', 'cancel-label': no ? no.label : 'Cancel',
    });
  } else {
    view = h('fsx-menu', { heading: menu.title });
    view.items = menu.items;
  }
  view.addEventListener('fsx-choose', (event) => answerMenu(menu.id, event.detail.value));
  view.addEventListener('fsx-cancel', () => cancelMenu(menu.id));
  menuId = menu.id;
  dress(L.menu, menu.kind === 'confirm' ? 'dialog' : 'menu', view, view, input);
  show(L.menu, view, true);
}

// ------------------------------------------------------------ progress

let progressToken = null;

function startProgress(p) {
  if (!p || !Number.isInteger(p.token) || !Number.isFinite(p.duration)) return;
  const view = h(p.style === 'circle' ? 'fsx-progress-circle' : 'fsx-progress', { label: p.label ?? '', hint: p.hint ?? '' });
  L.progress.className = `fsx-layer progress-layer at-${p.position === 'middle' ? 'middle' : 'bottom'}`;
  progressToken = p.token;
  dress(L.progress, p.style === 'circle' ? 'circle' : 'progress', view, view, p);
  show(L.progress, view, false);
  view.start(p.duration, { label: p.label });
}

function endProgress(token, state) {
  if (token !== progressToken) return;
  const view = L.progress.firstChild;
  if (state === 'done') view?.finish();
  else view?.cancel('Cancelled');
  setTimeout(() => {
    if (progressToken === token) {
      progressToken = null;
      hide(L.progress);
    }
  }, 450);
}

// ------------------------------------------------------------ text UI

function textUI(view) {
  if (!view || typeof view !== 'object') return hide(L.textui);
  const prompt = viewIn(L.textui, 'fsx-prompt');
  for (const [name, value] of [['key', view.key], ['icon', view.icon], ['icon-color', view.iconColor], ['icon-animation', view.iconAnimation]]) {
    if (typeof value === 'string' && value !== '') prompt.setAttribute(name, value);
    else prompt.removeAttribute(name);
  }
  prompt.setAttribute('text', String(view.text ?? ''));
  L.textui.setAttribute('data-position', ['right-center', 'left-center', 'top-center', 'bottom-center'].includes(view.position) ? view.position : 'right-center');
  dress(L.textui, 'prompt', prompt, L.textui, view);
  return show(L.textui, prompt, false);
}

// ------------------------------------------------------------ dialogs

let modalId = null;

function openInput(input) {
  if (!input || !Number.isInteger(input.id)) return;
  const view = h('fsx-input-dialog');
  const id = input.id;
  view.open(input);
  view.addEventListener('fsx-submit', async (event) => {
    const reply = await post('input', { id, values: event.detail.values });
    if (!reply.ok && modalId === id) view.problem = reply.problem ? `Not accepted: ${reply.problem}.` : 'Not accepted. Check the form.';
  });
  view.addEventListener('fsx-cancel', () => post('input', { id, cancel: true }));
  modalId = id;
  L.modal.classList.toggle('top', false);
  dress(L.modal, 'dialog', view, view, input);
  show(L.modal, view, true);
}

function openAlert(alert) {
  if (!alert || !Number.isInteger(alert.id)) return;
  const id = alert.id;
  const view = h('fsx-dialog', {
    heading: alert.header ?? '', text: alert.content ?? '', 'confirm-label': alert.labels?.confirm ?? 'Confirm',
    'cancel-label': alert.labels?.cancel ?? 'Cancel', 'hide-cancel': alert.cancel !== true, size: alert.size ?? null,
  });
  view.addEventListener('fsx-choose', (event) => post('alert', { id, result: event.detail.value }));
  view.addEventListener('fsx-cancel', () => post('alert', { id, result: 'cancel' }));
  modalId = id;
  L.modal.classList.toggle('top', alert.centered !== true);
  dress(L.modal, 'dialog', view, view, alert);
  show(L.modal, view, true);
}

function closeModal(id) {
  if (id !== modalId) return;
  modalId = null;
  hide(L.modal);
}

// ------------------------------------------------------------ menus

const tokens = { context: null, listMenu: null, radial: null };

function context(m) {
  if (!m || !Number.isInteger(m.token)) return;
  const view = viewIn(L.context, 'fsx-context-menu');
  if (!view.wired) {
    view.wired = true;
    view.addEventListener('fsx-select', (e) => post('context', { token: tokens.context, action: 'select', index: e.detail.index }));
    view.addEventListener('fsx-back', () => post('context', { token: tokens.context, action: 'back' }));
    view.addEventListener('fsx-close', () => post('context', { token: tokens.context, action: 'close' }));
  }
  tokens.context = m.token;
  view.menu = m;
  dress(L.context, 'contextmenu', view, L.context, m);
  show(L.context, view, true);
}

function listMenu(m) {
  if (!m || !Number.isInteger(m.token)) return;
  const view = viewIn(L.listmenu, 'fsx-list-menu');
  if (!view.wired) {
    view.wired = true;
    const send = (action) => (e) => post('listMenu', { token: tokens.listMenu, action, ...e.detail });
    for (const action of ['move', 'scroll', 'check', 'select', 'close']) view.addEventListener(`fsx-${action}`, send(action));
  }
  tokens.listMenu = m.token;
  L.listmenu.setAttribute('data-position', ['top-left', 'top-right', 'bottom-left', 'bottom-right'].includes(m.position) ? m.position : 'top-left');
  view.menu = m;
  dress(L.listmenu, 'listmenu', view, L.listmenu, m);
  show(L.listmenu, view, true);
}

function radial(m) {
  if (!m || !Number.isInteger(m.token)) return;
  const view = viewIn(L.radial, 'fsx-radial-menu');
  if (!view.wired) {
    view.wired = true;
    view.addEventListener('fsx-select', (e) => post('radial', { token: tokens.radial, action: 'select', index: e.detail.index }));
    view.addEventListener('fsx-back', () => post('radial', { token: tokens.radial, action: 'back' }));
    view.addEventListener('fsx-close', () => post('radial', { token: tokens.radial, action: 'close' }));
  }
  tokens.radial = m.token;
  view.menu = m;
  dress(L.radial, 'radial', view, view);
  show(L.radial, view, true);
}

// ------------------------------------------------------------ skill check

let skillId = null;

function skill(s) {
  if (!s || !Number.isInteger(s.id)) return;
  const view = h('fsx-skill-check');
  const id = s.id;
  view.addEventListener('fsx-done', (e) => post('skill', { id, success: e.detail.success === true }));
  skillId = id;
  dress(L.skill, 'skillcheck', view, view, s);
  show(L.skill, view, true);
  view.start({ stages: s.stages, keys: s.keys });
}

function closeSkill(id) {
  if (id !== skillId) return;
  skillId = null;
  L.skill.firstChild?.stop?.();
  setTimeout(() => {
    if (skillId === null) hide(L.skill);
  }, 300);
}

// ------------------------------------------------------------ routing

const ROUTES = {
  toast: (m) => toast(m.toast),
  toastHide: (m) => hideToast(m.id),
  toastPlace: (m) => placeToasts(m.place, m.max),
  copy: (m) => copy(m.text),
  items: (m) => setItems(m.items),
  menu: (m) => showMenu(m.menu),
  close: (m) => { if (m.id === menuId) closeMenu(); },
  progress: (m) => startProgress(m.progress),
  progressEnd: (m) => endProgress(m.token, m.state),
  textui: (m) => textUI(m.textui),
  input: (m) => openInput(m.input),
  alert: (m) => openAlert(m.alert),
  modalClose: (m) => closeModal(m.id),
  context: (m) => context(m.context),
  contextClose: () => { tokens.context = null; hide(L.context); },
  listMenu: (m) => listMenu(m.menu),
  listMenuClose: () => { tokens.listMenu = null; hide(L.listmenu); },
  radial: (m) => radial(m.radial),
  radialClose: () => { tokens.radial = null; hide(L.radial); },
  skill: (m) => skill(m.skill),
  skillClose: (m) => closeSkill(m.id),
};

listen((message) => {
  const route = Object.hasOwn(ROUTES, message.type) ? ROUTES[message.type] : null;
  if (route) route(message);
});

// Escape when focus fell to the page (a click beside a screen) still
// reaches the top screen, as its own Escape would.
window.addEventListener('keydown', (event) => {
  if (event.key !== 'Escape' || event.defaultPrevented) return;
  const top = [L.modal, L.menu, L.context, L.listmenu, L.radial, L.skill].find((el) => !el.hidden);
  const view = top?.firstChild;
  if (!view) return;
  if (top === L.menu) cancelMenu(menuId);
  else if (top === L.modal && view.localName === 'fsx-input-dialog') view.cancel();
  else if (top === L.modal && !view.hasAttribute('hide-cancel')) post('alert', { id: modalId, result: 'cancel' });
  else if (top === L.context) view.close();
  else if (top === L.listmenu) view.press('Escape');
  else if (top === L.radial) post('radial', { token: tokens.radial, action: 'close' });
  else if (top === L.skill) view.end(false);
});
