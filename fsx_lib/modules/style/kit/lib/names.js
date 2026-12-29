// SPDX-License-Identifier: Apache-2.0
// Other names for the glyphs of lib/glyphs.js. Scripts often name an icon
// by its Font Awesome class, such as 'fas fa-car': glyphOf() draws the
// nearest glyph made for FSX. Only names are known here, no drawings.

import { glyphFor } from './glyphs.js';

/** Our name -> other names for much the same thing. */
const OTHERS = {
  info: 'circle-info info-circle question circle-question question-circle lightbulb',
  check: 'circle-check check-circle check-double square-check check-square thumbs-up user-check box-circle-check',
  warning: 'triangle-exclamation exclamation-triangle exclamation circle-exclamation exclamation-circle radiation biohazard',
  error: 'circle-xmark times-circle',
  close: 'xmark times x ban window-close rectangle-xmark user-xmark user-times user-slash user-large-slash eraser thumbs-down',
  'chevron-right': 'angle-right angles-right circle-chevron-right caret-right forward forward-step',
  'chevron-left': 'angle-left angles-left circle-chevron-left caret-left backward backward-step',
  back: 'arrow-left arrow-left-long long-arrow-left arrow-alt-circle-left circle-arrow-left reply arrow-rotate-left rotate-left undo',
  more: 'ellipsis ellipsis-h ellipsis-vertical',
  plus: 'circle-plus plus-circle square-plus add',
  minus: 'circle-minus minus-circle square-minus',
  search: 'magnifying-glass magnifying-glass-plus binoculars magnifying-glass-location',
  list: 'list-ul list-ol list-check tasks bars table-list align-left table',
  car: 'car-side car-rear car-on taxi van-shuttle car-burst car-crash cab car-tunnel car-wash shuttle-van',
  truck: 'truck-pickup truck-monster truck-fast truck-moving truck-front caravan bus trailer truck-ramp-box truck-loading tractor',
  bike: 'motorcycle bicycle person-biking',
  ship: 'boat sailboat ferry',
  plane: 'plane-departure plane-arrival helicopter jet-fighter',
  house: 'home house-user house-chimney building city hotel warehouse igloo tent industry',
  user: 'person male female user-tie user-large user-alt user-plus user-minus user-secret user-ninja user-doctor user-astronaut user-clock circle-user user-circle child person-walking person-running person-hiking person-dress person-half-dress person-walking-with-cane walking running',
  users: 'user-group user-friends people-group people-carry-box people-carry people-pulling people-arrows people-line',
  gear: 'cog gears cogs sliders sliders-h',
  box: 'box-open boxes-stacked boxes dolly cube cubes box-archive archive pallet boxes-packing jar bucket inbox',
  money: 'money-bill money-bill-wave money-bills money-bill-1 dollar-sign sack-dollar coins piggy-bank euro-sign hand-holding-dollar hand-holding-usd comment-dollar cash-register',
  card: 'credit-card money-check money-check-dollar money-check-alt',
  bank: 'building-columns landmark university',
  phone: 'phone-alt phone-flip phone-volume mobile mobile-alt mobile-screen mobile-screen-button headset whatsapp square-phone tablet',
  mic: 'microphone microphone-lines walkie-talkie tower-broadcast radio',
  key: 'keyboard',
  wrench: 'screwdriver-wrench screwdriver tools toolbox',
  hammer: 'gavel trowel person-digging helmet-safety hard-hat',
  pin: 'location-dot location-pin map-marker map-marker-alt map-pin location-crosshairs location-arrow thumbtack',
  map: 'map-location map-location-dot route road signs-post',
  lock: 'unlock lock-open vault user-lock unlock-alt unlock-keyhole fingerprint',
  bell: 'concierge-bell bell-concierge',
  star: 'certificate award trophy medal crown ranking-star ring',
  bag: 'bag-shopping shopping-bag basket-shopping shopping-basket store shop suitcase-rolling backpack sack-xmark',
  cart: 'cart-shopping shopping-cart cart-plus cart-flatbed cart-arrow-down',
  briefcase: 'wallet suitcase',
  clipboard: 'clipboard-list clipboard-check clipboard-user clipboard-question paste scroll',
  door: 'door-open door-closed dungeon right-to-bracket right-from-bracket sign-in-alt sign-out-alt sign-in sign-out arrow-right-to-bracket arrow-right-from-bracket person-booth',
  fuel: 'gas-pump charging-station oil-can',
  shirt: 'tshirt t-shirt vest vest-patches socks clothes-hanger hat-cowboy hat-cowboy-side shoe-prints user-shirt',
  chat: 'comment comments comment-dots comment-alt message envelope envelope-open envelope-open-text bullhorn sms ad rectangle-ad',
  'id-card': 'address-card id-badge id-card-clip id-card-alt passport address-book',
  hand: 'hand-holding hand-paper hand-pointer hand-point-up hand-point-down hand-point-right hand-point-left handshake handshake-simple hands hand-back-fist hand-rock hand-fist fist-raised hand-holding-hand hands-holding hand-sparkles hand-holding-heart hand-holding-medical',
  handcuffs: 'cuffs link-lock',
  trash: 'trash-can trash-alt trash-arrow-up dumpster dumpster-fire',
  food: 'utensils burger hamburger pizza-slice hotdog ice-cream bowl-food bowl-rice drumstick-bite apple-whole carrot egg cheese candy-cane',
  drop: 'droplet tint faucet faucet-drip water-ladder person-swimming',
  water: 'bottle-water glass-water glass-water-droplet mug-hot mug-saucer coffee wine-glass wine-bottle beer-mug-empty beer martini-glass whiskey-glass champagne-glasses bong',
  bread: 'bread-slice cookie cookie-bite',
  bandage: 'band-aid',
  medical: 'kit-medical first-aid briefcase-medical suitcase-medical syringe pills capsules hospital hospital-user stethoscope notes-medical truck-medical ambulance house-medical cross scalpel bed-pulse',
  heart: 'heart-pulse heartbeat',
  shield: 'shield-halved shield-alt user-shield shield-heart',
  leaf: 'cannabis seedling tree plant-wilt wheat-awn clover spa',
  fire: 'fire-flame-curved fire-flame-simple fire-burner fire-extinguisher fire-alt burn smog',
  gun: 'person-rifle person-military-rifle khanda',
  crosshair: 'crosshairs bullseye',
  dice: 'dice-d6 dice-d20 dice-five dice-six gamepad puzzle-piece chess',
  bed: 'couch chair chair-office',
  spray: 'spray-can spray-can-sparkles soap broom shower sink pump-soap',
  pen: 'pencil pen-to-square pen-alt edit file-pen signature file-signature paintbrush paint-brush paint-roller palette fill fill-drip brush highlighter',
  file: 'file-lines file-alt file-invoice file-invoice-dollar file-contract file-circle-plus receipt newspaper note-sticky copy sheet-plastic',
  book: 'book-open book-bookmark book-atlas bookmark',
  camera: 'camera-retro image images photo-film',
  video: 'video-camera film tv television desktop laptop computer display window-maximize',
  music: 'headphones guitar volume-high volume-up compact-disc record-vinyl',
  globe: 'earth-americas earth-europe globe-americas globe-europe earth-asia',
  compass: 'compass-drafting drafting-compass',
  flag: 'flag-checkered',
  tag: 'tags ticket ticket-simple barcode percent',
  gem: 'diamond',
  gift: 'gifts',
  skull: 'skull-crossbones ghost',
  bomb: 'burst explosion',
  mask: 'mask-face masks-theater theater-masks user-mask',
  paw: 'dog cat horse hippo crow dove feather bone',
  fish: 'fish-fins shrimp',
  cloud: 'cloud-sun cloud-rain cloud-bolt cloud-showers-heavy snowflake icicles wind',
  calendar: 'calendar-days calendar-alt calendar-check calendar-plus calendar-day',
  chart: 'chart-line chart-bar chart-simple chart-column chart-pie chart-area arrow-trend-up gauge gauge-high tachometer-alt square-poll-vertical',
  wifi: 'signal satellite-dish satellite bluetooth rss usb server microchip',
  smile: 'face-smile face-laugh face-angry face-grin grin laugh',
  hood: 'car-battery',
  bolt: 'plug lightning bolt-lightning plug-circle-bolt battery-full',
  hash: 'hashtag',
  clock: 'stopwatch hourglass hourglass-half hourglass-start clock-rotate-left history business-time',
  'eye-off': 'eye-slash low-vision eye-low-vision',
  eye: 'glasses',
  unlink: 'link-slash chain-broken',
  link: 'chain paperclip share share-nodes',
  circle: 'dot circle-dot square ring-alt genderless',
  'arrow-right': 'arrow-right-long long-arrow-right arrow-alt-circle-right circle-arrow-right share-from-square',
  'arrow-up': 'arrow-up-long chevron-up angle-up caret-up circle-up arrow-circle-up upload cloud-arrow-up elevator stairs',
  'arrow-down': 'arrow-down-long chevron-down angle-down caret-down circle-down arrow-circle-down download cloud-arrow-down parachute-box',
  move: 'up-down-left-right arrows-up-down-left-right arrows-alt expand maximize ruler ruler-combined',
  rotate: 'arrows-rotate rotate-right sync sync-alt refresh arrow-rotate-right redo repeat recycle spinner shuffle random right-left exchange-alt',
  play: 'circle-play play-circle',
  pause: 'circle-pause stop circle-stop',
  power: 'power-off',
  brain: 'lungs',
  anchor: 'life-ring',
};

const ALIASES = new Map(Object.entries(OTHERS).flatMap(([ours, names]) => names.split(' ').map((name) => [name, ours])));

/** Words of a class list that say how to draw, not what. */
const STYLE = new Set(['fas', 'far', 'fab', 'fal', 'fad', 'fat', 'fa', 'solid', 'regular', 'light', 'thin', 'duotone', 'brands', 'sharp', 'fw']);

/**
 * The glyph for a name of glyphFor(), or for a class list such as
 * 'fa-solid fa-car', or null.
 * @param {unknown} name
 */
export function glyphOf(name) {
  const exact = glyphFor(name);
  if (exact || typeof name !== 'string') return exact;
  for (const word of name.toLowerCase().split(/\s+/)) {
    const bare = word.startsWith('fa-') ? word.slice(3) : word;
    if (bare === '' || STYLE.has(bare)) continue;
    const found = glyphFor(bare) ?? glyphFor(ALIASES.get(bare));
    if (found) return found;
  }
  return null;
}

/** Every other name that is known, for checks. */
export const OTHER_NAMES = ALIASES;
