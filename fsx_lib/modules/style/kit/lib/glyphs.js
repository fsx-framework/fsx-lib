// SPDX-License-Identifier: Apache-2.0
// Interface glyphs for menus, toasts, prompts and the radial menu: line
// drawings made for FSX on the 24-unit grid of lib/icons.js, in the same
// pen (a 1.6-unit round stroke in the text colour). Pure data and
// lookups, no DOM; components/icon.js draws them. glyphFor() also finds
// the item and HUD icons, so `icon: 'water'` works in a menu too.

import { ICONS } from './icons.js';

const shape = (tag, paint, attrs) => Object.freeze({ tag, paint, attrs: Object.freeze(attrs) });
const line = (d, extra = {}) => shape('path', 'stroke', { d, ...extra });
const ring = (cx, cy, r) => shape('circle', 'stroke', { cx: String(cx), cy: String(cy), r: String(r) });
const dot = (cx, cy, r = 1) => shape('circle', 'solid', { cx: String(cx), cy: String(cy), r: String(r) });
const box = (x, y, width, height, rx) => shape('rect', 'stroke', { x: String(x), y: String(y), width: String(width), height: String(height), rx: String(rx) });
const fill = (d, extra = {}) => shape('path', 'solid', { d, ...extra });
const glyph = (name, shapes) => Object.freeze({ name, accent: '#b3b3ba', shapes: Object.freeze(shapes) });

const LIST = [
  glyph('info', [ring(12, 12, 9), line('M12 11v5.5'), dot(12, 7.75)]),
  glyph('check', [line('M5 12.5l4.5 4.5L19 7.5')]),
  glyph('warning', [line('M12 3.75l9 15.5H3Z'), line('M12 10v4.25'), dot(12, 16.75)]),
  glyph('error', [ring(12, 12, 9), line('M9 9l6 6M15 9l-6 6')]),
  glyph('close', [line('M6.5 6.5l11 11M17.5 6.5l-11 11')]),
  glyph('chevron-right', [line('M9.5 5.5L16 12l-6.5 6.5')]),
  glyph('chevron-left', [line('M14.5 5.5L8 12l6.5 6.5')]),
  glyph('back', [line('M10 6.5L4.5 12l5.5 5.5'), line('M5 12h14.5')]),
  glyph('more', [dot(6, 12, 1.4), dot(12, 12, 1.4), dot(18, 12, 1.4)]),
  glyph('plus', [line('M12 5v14M5 12h14')]),
  glyph('minus', [line('M5 12h14')]),
  glyph('search', [ring(10.5, 10.5, 6), line('M15 15l5.25 5.25')]),
  glyph('list', [line('M9 6.5h11M9 12h11M9 17.5h11'), dot(5, 6.5), dot(5, 12), dot(5, 17.5)]),
  glyph('car', [
    line('M3.75 16.5v-4l2.1-4.75a1.5 1.5 0 0 1 1.37-.9h9.56a1.5 1.5 0 0 1 1.37.9l2.1 4.75v4'),
    line('M3.75 12.5h16.5'), line('M3.75 16.5h16.5'), ring(7.5, 16.75, 1.75), ring(16.5, 16.75, 1.75),
  ]),
  glyph('house', [line('M3.75 11L12 4.25 20.25 11'), line('M6 9.5v10h12v-10'), line('M10 19.5v-5h4v5')]),
  glyph('user', [ring(12, 8, 3.75), line('M4.75 20.25c.9-3.9 3.7-6.1 7.25-6.1s6.35 2.2 7.25 6.1')]),
  glyph('users', [
    ring(9, 8.5, 3.25), line('M2.75 19.75c.75-3.4 3.2-5.35 6.25-5.35s5.5 1.95 6.25 5.35'),
    line('M15.25 5.6a3.25 3.25 0 0 1 0 5.8'), line('M17.5 14.6c1.9.7 3.2 2.45 3.75 5.15'),
  ]),
  glyph('gear', [
    ring(12, 12, 3), ring(12, 12, 6.75),
    line('M12 2.75v2.5M12 18.75v2.5M2.75 12h2.5M18.75 12h2.5M5.45 5.45l1.8 1.8M16.75 16.75l1.8 1.8M5.45 18.55l1.8-1.8M16.75 7.25l1.8-1.8'),
  ]),
  glyph('box', [line('M3.75 7.5L12 3.25l8.25 4.25v9L12 20.75 3.75 16.5Z'), line('M3.75 7.5L12 11.75l8.25-4.25'), line('M12 11.75v9')]),
  glyph('money', [box(2.75, 6.25, 18.5, 11.5, 2), ring(12, 12, 2.6), dot(6.25, 12, 0.9), dot(17.75, 12, 0.9)]),
  glyph('phone', [box(7, 2.75, 10, 18.5, 2.25), line('M10.5 18h3')]),
  glyph('key', [ring(7.75, 12, 3.75), line('M11.5 12h9M17.75 12v3.25M15 12v2.25')]),
  glyph('wrench', [line('M14.75 3.75a4.75 4.75 0 0 0-4.3 6.75L3.9 17.05a1.9 1.9 0 0 0 2.7 2.7l6.55-6.55a4.75 4.75 0 0 0 6.75-4.3l-2.85 2.85-2.85-.6-.6-2.85Z')]),
  glyph('pin', [line('M12 21s-6.75-6.3-6.75-11.25a6.75 6.75 0 0 1 13.5 0C18.75 14.7 12 21 12 21Z'), ring(12, 9.75, 2.4)]),
  glyph('map', [line('M3.5 6.25L9 3.75l6 2.5 5.5-2.5v14l-5.5 2.5-6-2.5-5.5 2.5Z'), line('M9 3.75v14M15 6.25v14')]),
  glyph('lock', [box(5, 10.5, 14, 10, 2), line('M8 10.5V8a4 4 0 0 1 8 0v2.5'), line('M12 14.25v2.5')]),
  glyph('bell', [line('M6 16.5V11a6 6 0 0 1 12 0v5.5l1.5 2h-15Z'), line('M10 20.75a2 2 0 0 0 4 0')]),
  glyph('star', [line('M12 3.5l2.6 5.35 5.9.85-4.25 4.15 1 5.85L12 16.95l-5.25 2.75 1-5.85L3.5 9.7l5.9-.85Z')]),
  glyph('cart', [line('M2.75 4.25h2.6l2.2 10.75h10.2l2-7.5H6.4'), ring(9.5, 19, 1.4), ring(16.75, 19, 1.4)]),
  glyph('briefcase', [box(3, 7.25, 18, 12.5, 2), line('M9 7.25v-2h6v2'), line('M3 12.5h18')]),
  glyph('clipboard', [box(5.25, 4.5, 13.5, 16.75, 2), box(9, 2.75, 6, 3.25, 1), line('M9 11h6M9 15h4')]),
  glyph('door', [line('M6 21V3.5h12V21'), line('M3.75 21h16.5'), dot(14.75, 12.5)]),
  glyph('fuel', [
    line('M5 21V5a1.5 1.5 0 0 1 1.5-1.5h7A1.5 1.5 0 0 1 15 5v16'), line('M3.5 21h13'), box(7.5, 6.5, 5, 4, 0.75),
    line('M15 9.5h1.25a1.5 1.5 0 0 1 1.5 1.5v5.25a1.5 1.5 0 0 0 3 0V8.25L18.25 5.75'),
  ]),
  glyph('shirt', [line('M8.5 3.75L3.75 6.5l1.9 4.1 2.35-1.1v11h8V9.5l2.35 1.1 1.9-4.1-4.75-2.75c-.6 1.45-1.9 2.25-3.5 2.25s-2.9-.8-3.5-2.25Z')]),
  glyph('chat', [line('M4 5.25h16v10.5H9.5L4 20Z'), line('M8 9.5h8M8 12.5h5')]),
  glyph('drop', [shape('path', 'both', { d: 'M12 3s6.5 6.9 6.5 11.4a6.5 6.5 0 0 1-13 0C5.5 9.9 12 3 12 3Z' }), line('M8.9 14.6a3.2 3.2 0 0 0 2.5 3', { opacity: '0.6' })]),
  glyph('bolt', [shape('path', 'both', { d: 'M13.25 2.75L5 13.75h5.75L9.75 21.25 19 9.75h-6Z' })]),
  glyph('brain', [
    shape('path', 'both', { d: 'M12 5.25C11.4 3.7 9.9 3 8.5 3.5 7 4 6.4 5.3 6.6 6.6 4.9 7 4 8.5 4.4 10.2 3 11.2 2.9 13.4 4.2 14.6 4 16.5 5.2 18 7 18.1 7.6 20 10.6 21 12 19Z' }),
    shape('path', 'both', { d: 'M12 5.25c.6-1.55 2.1-2.25 3.5-1.75 1.5.5 2.1 1.8 1.9 3.1 1.7.4 2.6 1.9 2.2 3.6 1.4 1 1.5 3.2.2 4.4.2 1.9-1 3.4-2.8 3.5-.6 1.9-3.6 2.9-5 .9Z' }),
    line('M7.75 9.5c1.3-.1 2.1.6 2.2 1.8M16.25 9.5c-1.3-.1-2.1.6-2.2 1.8M8 14.75c.9.4 1.8.2 2.3-.5M16 14.75c-.9.4-1.8.2-2.3-.5'),
  ]),
  glyph('mic', [shape('rect', 'both', { x: '8.75', y: '2.75', width: '6.5', height: '11.5', rx: '3.25' }), line('M5.5 11.25a6.5 6.5 0 0 0 13 0'), line('M12 17.75v3.5M8.75 21.25h6.5')]),
  glyph('air', [ring(9.5, 14.5, 5), ring(16.75, 8, 3), ring(9, 4.75, 1.75), line('M6.9 13.6a2.8 2.8 0 0 1 2-2', { opacity: '0.6' })]),
  glyph('engine', [line('M6.75 9.25h3l1.75-1.5h4l2 2.25v2h2V10.5h1.75v6.75H19.5V15.5h-2v2l-1.75 1.75h-7.5L6.75 17Z'), line('M9.25 5.25h5M11.75 5.25v2.5'), line('M4 10.5v5.5M4 13.25h2.75')]),
  glyph('belt', [ring(12, 5.25, 2.5), line('M6.5 20.5v-6.25a4.5 4.5 0 0 1 4.5-4.5h2a4.5 4.5 0 0 1 4.5 4.5v6.25'), line('M16.25 11L7 19.5')]),
  glyph('lights', [line('M10.5 6v12c-4 0-7-2.5-7-6s3-6 7-6Z'), line('M14 7.5l6-1M14 11l6.5-.25M14 14.25l6.5.5M14 17.5l6 1.25')]),
  glyph('id-card', [box(2.75, 5, 18.5, 14, 2), ring(8.25, 10.75, 2), line('M5.25 16c.55-1.55 1.6-2.35 3-2.35s2.45.8 3 2.35'), line('M14 10h4.75M14 13.5h3.5')]),
  // vehicle lamps and controls
  glyph('signal-left', [fill('M10.6 4.2v4.3h9.2a.9.9 0 0 1 .9.9v5.2a.9.9 0 0 1-.9.9h-9.2v4.3a.7.7 0 0 1-1.2.5L2 12.6a.85.85 0 0 1 0-1.2l7.4-7.7a.7.7 0 0 1 1.2.5Z')]),
  glyph('signal-right', [fill('M13.4 4.2v4.3H4.2a.9.9 0 0 0-.9.9v5.2a.9.9 0 0 0 .9.9h9.2v4.3a.7.7 0 0 0 1.2.5l7.4-7.7a.85.85 0 0 0 0-1.2l-7.4-7.7a.7.7 0 0 0-1.2.5Z')]),
  glyph('hazard', [line('M12 3.25l9.5 16.5h-19Z'), line('M12 9.25l4.25 7.25h-8.5Z')]),
  glyph('beam-high', [line('M13 5.25h2c4 0 6.75 2.9 6.75 6.75S19 18.75 15 18.75h-2c-1.35-1.9-2-4.15-2-6.75s.65-4.85 2-6.75Z'), line('M8.5 6.25H2.25M7.75 10.1h-5.5M7.75 13.9h-5.5M8.5 17.75H2.25')]),
  glyph('beam-low', [line('M13 5.25h2c4 0 6.75 2.9 6.75 6.75S19 18.75 15 18.75h-2c-1.35-1.9-2-4.15-2-6.75s.65-4.85 2-6.75Z'), line('M8.5 6l-6.25 2M7.75 9.9l-5.5 1.75M7.75 13.7l-5.5 1.75M8.5 17.25l-6.25 2')]),
  glyph('cruise', [line('M5.3 19a9 9 0 1 1 13.4 0'), line('M12 13.5l4-4.25'), dot(12, 13.75, 1.5), line('M12 4.25v1.9M4.4 13h1.9M17.7 13h1.9M6.6 7.6l1.3 1.3')]),
  glyph('anchor', [ring(12, 5, 2.25), line('M12 7.25v13.5M8.25 10.5h7.5'), line('M4 13.25c.4 4.4 3.6 7.5 8 7.5s7.6-3.1 8-7.5'), line('M2.5 15.25L4 13.25l2 1.5M21.5 15.25l-1.5-2-2 1.5')]),
  glyph('seat', [line('M8.25 4.75h5.5l1 8.5h-7.5Z'), line('M9.25 2.25h3.5v2.5h-3.5Z'), line('M6.25 13.25h9.75l1.25 4.5H6.25Z'), line('M8 17.75v3.5M15.25 17.75v3.5')]),
  glyph('car-door', [line('M3.75 20.25V11l6-7.25h10.5v16.5Z'), line('M7 11l3.9-4.75h6.6V11Z'), line('M14.5 14.25h3')]),
  glyph('car-window', [line('M3.75 20.25V11l6-7.25h10.5v16.5Z'), line('M12 9.5V17M9.5 11.75L12 9.25l2.5 2.5M9.5 14.75l2.5 2.5 2.5-2.5')]),
  glyph('hood', [line('M2.75 16.75v-3l4.5-1.5 2.75-4h6.25a2 2 0 0 1 1.75 1l1.75 3 1.5 1v3.5'), line('M2.75 16.75h18.5'), line('M7 12L3 5.75')]),
  glyph('trunk', [line('M21.25 16.75v-3l-4.5-1.5-2.75-4H7.75a2 2 0 0 0-1.75 1l-1.75 3-1.5 1v3.5'), line('M21.25 16.75H2.75'), line('M17 12l4-6.25')]),
  glyph('power', [line('M12 3.25v8.5'), line('M7.25 6.25a8 8 0 1 0 9.5 0')]),
  // facts, money and the editor
  glyph('hash', [line('M9.5 4L7.5 20M16.5 4l-2 16M4.5 9h16M3.5 15h16')]),
  glyph('clock', [fill('M12 2.75a9.25 9.25 0 1 0 0 18.5 9.25 9.25 0 0 0 0-18.5Zm.9 4.5v4.35l3 1.75-.9 1.55-3.9-2.3V7.25Z', { 'fill-rule': 'evenodd' })]),
  glyph('case', [fill('M9 4.25A1.75 1.75 0 0 0 7.25 6v1H4.5a1.75 1.75 0 0 0-1.75 1.75v3.4a22 22 0 0 0 7.5 1.95v-.85h3.5v.85a22 22 0 0 0 7.5-1.95v-3.4A1.75 1.75 0 0 0 19.5 7h-2.75V6A1.75 1.75 0 0 0 15 4.25Zm0 1.75h6v1H9ZM2.75 13.9v3.85c0 .97.78 1.75 1.75 1.75h15c.97 0 1.75-.78 1.75-1.75V13.9a24 24 0 0 1-7.5 1.8v.8h-3.5v-.8a24 24 0 0 1-7.5-1.8Z', { 'fill-rule': 'evenodd' })]),
  glyph('cash', [fill('M3.5 5.75h17c.7 0 1.25.55 1.25 1.25v10c0 .7-.55 1.25-1.25 1.25h-17c-.7 0-1.25-.55-1.25-1.25V7c0-.7.55-1.25 1.25-1.25ZM4.1 9.9v4.2a2.6 2.6 0 0 1 2.3 2.3h11.2a2.6 2.6 0 0 1 2.3-2.3V9.9a2.6 2.6 0 0 1-2.3-2.3H6.4a2.6 2.6 0 0 1-2.3 2.3Z', { 'fill-rule': 'evenodd' }), dot(12, 12, 2.6)]),
  glyph('bank', [fill('M12 2.5l9.5 4.9v1.85h-19V7.4ZM4.5 10.75h2.4v6.5H4.5Zm4.2 0h2.4v6.5H8.7Zm4.2 0h2.4v6.5h-2.4Zm4.2 0h2.4v6.5h-2.4ZM2.75 18.75h18.5v2.5H2.75Z')]),
  glyph('eye', [line('M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12Z'), ring(12, 12, 2.75)]),
  glyph('eye-off', [line('M4.5 9.2C3.2 10.6 2.5 12 2.5 12S6 18.5 12 18.5c1.1 0 2.1-.2 3-.6M9.2 5.95A8 8 0 0 1 12 5.5c6 0 9.5 6.5 9.5 6.5a16 16 0 0 1-2.4 3.2'), line('M4 4l16 16')]),
  glyph('unlink', [line('M9.5 14.5l-2 2a3.2 3.2 0 0 1-4.5-4.5l2.75-2.75M14.5 9.5l2-2a3.2 3.2 0 0 1 4.5 4.5l-2.75 2.75'), line('M8.5 3.5v2.25M3.5 8.5h2.25M15.5 20.5v-2.25M20.5 15.5h-2.25')]),
  // things, places and work
  glyph('hand', [line('M8 14V6.5a1.5 1.5 0 0 1 3 0V11'), line('M11 10.5V4.75a1.5 1.5 0 0 1 3 0v5.75'), line('M14 10.5V6.25a1.5 1.5 0 0 1 3 0V12'), line('M17 11.5a1.5 1.5 0 0 1 3 0V15c0 3.6-2.9 6.25-6.5 6.25H12c-2.3 0-3.9-1.1-5.1-2.8L4 14.25a1.55 1.55 0 0 1 2.55-1.75L8 14')]),
  glyph('card', [box(2.75, 5.5, 18.5, 13, 2), line('M2.75 9.75h18.5'), line('M6 14.75h4', { opacity: '0.6' })]),
  glyph('bag', [line('M5.25 8.25h13.5l-1 12.25H6.25Z'), line('M9 10.5V7a3 3 0 0 1 6 0v3.5')]),
  glyph('handcuffs', [ring(7, 14.5, 4.25), ring(17, 14.5, 4.25), line('M9.5 9.5l1.5-2h2l1.5 2M10.75 12.5h2.5')]),
  glyph('trash', [line('M4.5 6.75h15M9 6.75V4.5h6v2.25M6.5 6.75l.9 13h9.2l.9-13M10.25 10.5v5.5M13.75 10.5v5.5')]),
  glyph('food', [line('M7 3.5v6a2.25 2.25 0 0 0 4.5 0v-6M9.25 3.5v17M16.75 20.5v-7h-2.5c0-5 .75-8.5 2.5-10Z')]),
  glyph('medical', [box(3.5, 6.75, 17, 13, 2), line('M9 6.75V4.25h6v2.5M12 10v6.5M8.75 13.25h6.5')]),
  glyph('leaf', [line('M5 19C4 10.5 9 4.75 19.5 4.5 20 14 14.75 19.5 7.5 17.5M5 19.5c1.5-4 4.5-7 8.5-9')]),
  glyph('fire', [line('M12 3c.5 3.5 5.75 5.75 5.75 11a5.75 5.75 0 0 1-11.5 0c0-2 .9-3.4 2-4.5.25 1.4.9 2.2 1.75 2.5C9.75 8.5 10.5 5.25 12 3Z')]),
  glyph('gun', [line('M3 7h17.75v4.5H12.5l-.9 2.75H9L7.5 19.5H4l1.5-8H3Z'), line('M9.6 11.5l-.6 2.75M17.5 7V5.5')]),
  glyph('crosshair', [ring(12, 12, 6.5), line('M12 2.75v5M12 16.25v5M2.75 12h5M16.25 12h5')]),
  glyph('dice', [box(4, 4, 16, 16, 3), dot(8.75, 8.75, 1.25), dot(12, 12, 1.25), dot(15.25, 15.25, 1.25)]),
  glyph('bed', [line('M3 19V6M3 15.5h18M21 19v-5.5a3 3 0 0 0-3-3h-7.5v5'), ring(6.75, 12, 1.6)]),
  glyph('spray', [line('M8 21V11.5a3 3 0 0 1 3-3h2a3 3 0 0 1 3 3V21ZM10 8.5V5h4v3.5'), dot(17.25, 4.75, 0.8), dot(20, 3.25, 0.8), dot(20, 6.25, 0.8)]),
  glyph('hammer', [line('M4.5 8.75L9.25 4c2.6-.6 5 .1 6.75 1.75l-2.25 2.25 1.25 1.25-3 3-1.25-1.25L8.5 13.25Z'), line('M12.75 11.5l7 7a1.6 1.6 0 0 1-2.25 2.25l-7-7')]),
  glyph('truck', [box(2.5, 6, 11.5, 10.75, 1), line('M14 9.75h3.75L21.5 13v3.75H14'), ring(7, 17.5, 1.9), ring(17.25, 17.5, 1.9)]),
  glyph('bike', [ring(6, 16, 3.5), ring(18, 16, 3.5), line('M6 16l3.5-6.5h6L18 16M9.5 9.5L12.5 16H6M15.5 9.5L12.5 16M8 9.5h2.5M15.5 9.5l-1-3h2.25')]),
  glyph('ship', [line('M3.5 14h17l-2.25 5H5.75Z'), line('M6 14V9.5h9l2.5 4.5M9 9.5V5.75h3V9.5')]),
  glyph('plane', [line('M12 2.75c1 0 1.6 1.1 1.6 2.6v3.9l7.15 4.5v2l-7.15-2.25v4.25l2.15 1.6v1.4L12 19.75l-3.75 1v-1.4l2.15-1.6V13.5l-7.15 2.25v-2l7.15-4.5v-3.9c0-1.5.6-2.6 1.6-2.6Z')]),
  glyph('pen', [line('M4 20l1-4.5L16.25 4.25a2.1 2.1 0 0 1 3 0l.5.5a2.1 2.1 0 0 1 0 3L8.5 19ZM14.25 6.25l3.5 3.5')]),
  glyph('file', [line('M6 3.25h7.5L18.5 8v12.75H6Z'), line('M13.25 3.5v4.75h5M9 12.5h6.5M9 16h4.5')]),
  glyph('book', [line('M12 6.25C10 4.75 7 4.25 3.5 4.5v13.75c3.5-.25 6.5.25 8.5 1.75 2-1.5 5-2 8.5-1.75V4.5C17 4.25 14 4.75 12 6.25ZM12 6.25V20')]),
  glyph('camera', [line('M3 8h4l1.75-2.75h6.5L17 8h4v11H3Z'), ring(12, 13, 3.4)]),
  glyph('video', [box(2.75, 6.5, 12.5, 11, 2), line('M15.25 11l6-3.25v8.5l-6-3.25')]),
  glyph('music', [line('M9 17.5V5.25l10-2v12'), ring(6.5, 17.5, 2.5), ring(16.5, 15.25, 2.5)]),
  glyph('globe', [ring(12, 12, 9), line('M3 12h18M12 3c2.6 2.5 3.9 5.5 3.9 9s-1.3 6.5-3.9 9c-2.6-2.5-3.9-5.5-3.9-9S9.4 5.5 12 3Z')]),
  glyph('compass', [ring(12, 12, 9), line('M15.75 8.25l-2.25 5.25-5.25 2.25 2.25-5.25Z')]),
  glyph('flag', [line('M5.25 21V3.75M5.25 4.75c4-2 7 2 13.5 0v8.75c-6.5 2-9.5-2-13.5 0')]),
  glyph('tag', [line('M3.5 11.75V4h7.75l9.25 9.25-7.5 7.5Z'), dot(7.5, 8, 1.2)]),
  glyph('gem', [line('M7 4.5h10l4 5L12 20.5 3 9.5ZM3 9.5h18M9 9.5l3 11 3-11-2-5h-2Z')]),
  glyph('gift', [box(3.5, 8, 17, 4, 0.75), line('M5 12v8.5h14V12M12 8v12.5M12 8C9 8 7 7 7 5.25S10.5 2.5 12 8c1.5-5.5 5-4.5 5-2.75S15 8 12 8Z')]),
  glyph('skull', [line('M8.5 20.5v-3c-2.6-1.2-4.25-3.6-4.25-6.5C4.25 6.5 7.6 3.5 12 3.5s7.75 3 7.75 7.5c0 2.9-1.65 5.3-4.25 6.5v3ZM12 17.75v2.75'), dot(9, 11.75, 1.6), dot(15, 11.75, 1.6)]),
  glyph('bomb', [ring(10, 14.5, 6.25), line('M14.25 9.75l2-2M16.25 7.75c.5-2 2-2.75 3.5-1.75M19.75 3v.5M21.5 7.75h-.5')]),
  glyph('mask', [line('M3 8c3-1.5 6-1.75 9-.75 3-1 6-.75 9 .75 0 5.5-1.75 9-4.75 9-2 0-3-2-4.25-2s-2.25 2-4.25 2C4.75 17 3 13.5 3 8ZM6.5 11.25c1-.75 2.25-.75 3.25 0M14.25 11.25c1-.75 2.25-.75 3.25 0')]),
  glyph('paw', [line('M12 12c2.5 0 5 2.75 5 5.25 0 1.5-1 2.5-2.5 2.5-1 0-1.5-.5-2.5-.5s-1.5.5-2.5.5C8 19.75 7 18.75 7 17.25 7 14.75 9.5 12 12 12Z'), ring(5.5, 11.25, 1.5), ring(9.25, 6.75, 1.6), ring(14.75, 6.75, 1.6), ring(18.5, 11.25, 1.5)]),
  glyph('fish', [line('M3 12c2.5-4 5.5-5.75 9-5.75 2.5 0 4.5 1.75 5.75 4L21.5 7v10l-3.75-3.25c-1.25 2.25-3.25 4-5.75 4-3.5 0-6.5-1.75-9-5.75Z'), dot(8, 11, 1)]),
  glyph('cloud', [line('M7 18.5a4.25 4.25 0 0 1-.5-8.45 5.75 5.75 0 0 1 11.15 1.2A3.65 3.65 0 0 1 17.25 18.5Z')]),
  glyph('sun', [ring(12, 12, 4), line('M12 3v2M12 19v2M3 12h2M19 12h2M5.65 5.65l1.4 1.4M16.95 16.95l1.4 1.4M5.65 18.35l1.4-1.4M16.95 7.05l1.4-1.4')]),
  glyph('moon', [line('M19.5 14.5A8 8 0 0 1 9.5 4.5a8 8 0 1 0 10 10Z')]),
  glyph('calendar', [box(3.5, 5, 17, 15.5, 2), line('M3.5 9.75h17M8 3v4M16 3v4')]),
  glyph('chart', [line('M4 3.5V20h16.5M8.5 16.5v-5M12.5 16.5V7M16.5 16.5v-7.5')]),
  glyph('wifi', [line('M3 9.5c5.25-4.75 12.75-4.75 18 0M6 13c3.5-3 8.5-3 12 0M9 16.25c1.75-1.5 4.25-1.5 6 0'), dot(12, 19, 1.2)]),
  glyph('smile', [ring(12, 12, 9), dot(9, 10, 1.1), dot(15, 10, 1.1), line('M8 14.25c2 2.75 6 2.75 8 0')]),
  // signs
  glyph('circle', [ring(12, 12, 8)]),
  glyph('toggle-on', [box(2.75, 7, 18.5, 10, 5), dot(16.25, 12, 3)]),
  glyph('toggle-off', [box(2.75, 7, 18.5, 10, 5), ring(7.75, 12, 2.6)]),
  glyph('arrow-right', [line('M4.5 12h14.5M13.5 6.5L19 12l-5.5 5.5')]),
  glyph('arrow-up', [line('M12 19.5V5M6.5 10.5L12 5l5.5 5.5')]),
  glyph('arrow-down', [line('M12 4.5V19M6.5 13.5L12 19l5.5-5.5')]),
  glyph('move', [line('M12 3v18M3 12h18M9.5 5.5L12 3l2.5 2.5M9.5 18.5L12 21l2.5-2.5M5.5 9.5L3 12l2.5 2.5M18.5 9.5L21 12l-2.5 2.5')]),
  glyph('rotate', [line('M19.5 12a7.5 7.5 0 1 1-2.25-5.35L19.5 8.75M19.5 4v4.75h-4.75')]),
  glyph('link', [line('M10 14a4 4 0 0 0 5.65 0l3.25-3.25a4 4 0 0 0-5.65-5.65L12 6.35M14 10a4 4 0 0 0-5.65 0L5.1 13.25a4 4 0 0 0 5.65 5.65L12 17.65')]),
  glyph('play', [line('M7 4.5l12 7.5-12 7.5Z')]),
  glyph('pause', [line('M8.5 5v14M15.5 5v14')]),
];

/** Every interface glyph by name. */
export const GLYPHS = new Map(LIST.map((g) => [g.name, g]));

/** The default glyph of each toast kind. */
export const KIND_GLYPHS = Object.freeze({ info: 'info', success: 'check', warning: 'warning', error: 'error' });

/**
 * The glyph or item icon called `name`, or null.
 * @param {unknown} name
 */
export function glyphFor(name) {
  if (typeof name !== 'string') return null;
  return GLYPHS.get(name) ?? ICONS.get(name) ?? null;
}
