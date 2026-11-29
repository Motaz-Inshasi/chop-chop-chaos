/* ---------- Game ---------- */
const RARITY = [
  { name: 'Common', col: '#c9c2cc', price: 12 },
  { name: 'Uncommon', col: '#6fdc6a', price: 25 },
  { name: 'Rare', col: '#4fb3ff', price: 40 },
  { name: 'Epic', col: '#c06bff', price: 62 },
  { name: 'Legendary', col: '#ffb52e', price: 95 },
];
const SPRINKLES = ['#ef4b3f', '#ffc23d', '#7fd0ff', '#8fdcc8', '#ff8ad8', '#b48cff'];
const WEAPONS = {
  // Common
  ketchup: { name: 'Ketchup Blaster', tier: 0, rate: 7, dmg: 1, speed: 560, spread: 0.07, count: 1, life: 0.9, kind: 'blob', col: '#e8392f', r: 6, sfx: 'squirt', kick: 3, trait: 'Reliable rapid squirts.' },
  mustard: { name: 'Mustard Squirter', tier: 0, rate: 4, dmg: 1.8, speed: 520, spread: 0.05, count: 1, life: 0.9, kind: 'blob', col: '#ffcf2e', r: 7.5, sfx: 'squirt', kick: 4, trait: 'Thicker, slower, punchier.' },
  fork: { name: 'Fork Flinger', tier: 0, rate: 2.6, dmg: 1.7, speed: 640, spread: 0.03, count: 3, fan: 0.24, life: 0.85, kind: 'fork', col: '#dfe5ec', r: 6, sfx: 'tink', kick: 5, trait: 'Three forks in a fan.' },
  pepper: { name: 'Pepper Mill Shotgun', tier: 0, rate: 1.5, dmg: 1, speed: 660, spread: 0.06, count: 7, fan: 0.6, life: 0.34, kind: 'pellet', col: '#3a2a2a', r: 4, sfx: 'crack', kick: 9, shake: 3, trait: 'Close-range spice blast.' },
  // Uncommon
  cheese: { name: 'Cheese Wheel', tier: 1, rate: 1.15, dmg: 3.5, speed: 400, spread: 0, count: 1, life: 2.4, kind: 'wheel', skin: 'cheese', col: '#ffd23d', r: 13, pierce: 99, bounce: 2, sfx: 'bonk', kick: 7, trait: 'Bounces off walls and rolls through crowds.' },
  egg: { name: 'Egg Grenade', tier: 1, rate: 1.3, dmg: 2, speed: 380, spread: 0.03, count: 1, life: 0.9, kind: 'egg', col: '#ffd23d', r: 8, explode: { r: 72, dmg: 3 }, sfx: 'pop', kick: 6, trait: 'Cracks into an explosive yolk splash.' },
  chopstick: { name: 'Chopstick Darts', tier: 1, rate: 3.5, dmg: 1.6, speed: 900, spread: 0.02, count: 2, fan: 0.07, life: 0.7, kind: 'dart', col: '#d9a066', r: 4, pierce: 2, sfx: 'tink', kick: 3, trait: 'Lightning fast. Pierces 2 veggies.' },
  peas: { name: 'Frozen Pea Gatling', tier: 1, rate: 12, dmg: 0.55, speed: 600, spread: 0.14, count: 1, life: 0.8, kind: 'pea', col: '#8fe06a', r: 4, slow: 1.5, sfx: 'pip', kick: 2, trait: 'Every pea chills its target.' },
  // Rare
  flamer: { name: 'Hot Sauce Flamer', tier: 2, rate: 16, dmg: 0.45, speed: 380, spread: 0.22, count: 1, life: 0.38, kind: 'flame', col: '#ff6a2a', r: 8, pierce: 99, burn: { dps: 1.6, t: 2.5 }, sfx: 'fwoosh', kick: 1, trait: 'Short range. Sets veggies ablaze.' },
  pizza: { name: 'Pizza Cutter Boomerang', tier: 2, rate: 1.4, dmg: 2.6, speed: 560, spread: 0, count: 1, life: 1.1, kind: 'wheel', skin: 'pizza', col: '#ffb04a', r: 12, pierce: 99, boomerang: true, sfx: 'whir', kick: 4, trait: 'Slices out and comes back for seconds.' },
  corn: { name: 'Corn Cob Minigun', tier: 2, rate: 15, dmg: 0.75, speed: 700, spread: 0.18, count: 1, life: 0.75, kind: 'kernel', col: '#ffe27a', r: 4.5, crit: 0.1, sfx: 'pip', kick: 2, trait: 'Kernels at blistering speed. 10% crits.' },
  honey: { name: 'Honey Dipper', tier: 2, rate: 3, dmg: 1.6, speed: 420, spread: 0.05, count: 2, fan: 0.3, life: 1.4, kind: 'honey', col: '#ffb52e', r: 7, homing: 4.5, slow: 1, sfx: 'squirt', kick: 3, trait: 'Sticky homing drops that slow.' },
  // Epic
  melon: { name: 'Watermelon Seed Storm', tier: 3, rate: 2.2, dmg: 1.3, speed: 650, spread: 0.04, count: 9, fan: 0.9, life: 0.7, kind: 'seed', col: '#2a1a1a', r: 4, crit: 0.2, sfx: 'tink', kick: 6, trait: 'A wide fan of seeds. 20% crits.' },
  whisk: { name: 'Electric Whisk', tier: 3, rate: 2.5, dmg: 2.2, speed: 620, spread: 0.03, count: 1, life: 0.9, kind: 'spark', col: '#7fe8ff', r: 7, chain: { n: 3, r: 170, mul: 0.75 }, sfx: 'zap', kick: 4, trait: 'Zaps arc between up to 3 more veggies.' },
  popper: { name: 'Popcorn Popper', tier: 3, rate: 2, dmg: 2, speed: 480, spread: 0.05, count: 1, life: 0.6, kind: 'kernel', col: '#fff3c4', r: 8, split: { n: 6, dmg: 1, speed: 420, life: 0.4, r: 4.5, kind: 'kernel', col: '#fff3c4' }, sfx: 'pop', kick: 5, trait: 'Pops into a burst of popcorn.' },
  baguette: { name: 'Baguette Railgun', tier: 3, rate: 0.9, dmg: 12, speed: 1500, spread: 0, count: 1, life: 0.7, kind: 'baguette', col: '#e9b46a', r: 9, pierce: 99, sfx: 'rail', kick: 14, shake: 6, trait: 'One crusty shot through everything.' },
  // Legendary
  ladle: { name: 'Golden Ladle Cannon', tier: 4, rate: 1.6, dmg: 4, speed: 520, spread: 0.03, count: 1, life: 0.8, kind: 'orb', col: '#ffd23d', r: 11, explode: { r: 92, dmg: 4 }, split: { n: 6, dmg: 1.2, speed: 380, life: 0.45, r: 5, kind: 'blob', col: '#ffd23d' }, sfx: 'bonk', kick: 8, shake: 3, trait: 'Golden soup bombs that burst and splash.' },
  dragon: { name: 'Dragon Chili Breath', tier: 4, rate: 18, dmg: 0.8, speed: 470, spread: 0.3, count: 1, life: 0.5, kind: 'flame', col: '#ff3d6e', r: 11, pierce: 99, burn: { dps: 3, t: 3 }, sfx: 'fwoosh', kick: 1, trait: 'A roaring torrent of spice. Burns hard.' },
  blender: { name: 'Bottomless Blender', tier: 4, rate: 0.7, dmg: 0, speed: 170, spread: 0, count: 1, life: 2.8, kind: 'vortex', col: '#b48cff', r: 16, pierce: 99, vortex: { r: 150, pull: 230, tick: 0.2, dmg: 1.4 }, explode: { r: 110, dmg: 6 }, sfx: 'whir', kick: 6, trait: 'A vortex that drags veggies in, then bursts.' },
  sprinkle: { name: 'Rainbow Sprinkle Storm', tier: 4, rate: 9, dmg: 1.1, speed: 560, spread: 0.1, count: 2, fan: 0.25, life: 1.3, kind: 'sprinkle', col: '#ff8ad8', r: 5, homing: 6, crit: 0.15, sfx: 'pip', kick: 2, trait: 'Homing rainbow sprinkles. 15% crits.' },
};
WEAPONS.cream = { name: 'Cream Piper', tier: 0, rate: 8, dmg: 0.8, speed: 560, spread: 0.1, count: 1, life: 0.85, kind: 'blob', col: '#fff3e6', r: 6, sfx: 'squirt', kick: 2, trait: 'Quick puffs of whipped cream.' };
WEAPONS.cleaver = { name: 'Cleaver Toss', tier: 0, rate: 1.8, dmg: 2.6, speed: 520, spread: 0.03, count: 1, life: 0.8, kind: 'cleaver', col: '#cfd8e3', r: 10, pierce: 1, sfx: 'whir', kick: 6, trait: 'Heavy spinning cleavers. Pierces 1 veggie.' };
const CHARS = {
  gusto: { name: 'Gusto', title: 'The Head Chef', col: '#ef4b3f', hp: 6, speed: 230, weapon: 'ketchup', ultCost: 170,
    passive: 'Head Chef: carries 4 weapons instead of 3.', ult: 'Order Up!', ultDesc: 'Slams a giant frying pan. Huge damage all around him and nearby bullets are wiped away.' },
  rosa: { name: 'Rosa', title: 'The Pastry Ace', col: '#ff6fa8', hp: 6, speed: 245, weapon: 'cream', ultCost: 180,
    passive: 'Sweet Tooth: power-ups last 50% longer.', ult: 'Sugar Rush', ultDesc: '6 seconds of triple fire rate, extra speed, and nothing can hurt her.' },
  brutus: { name: 'Brutus', title: 'The Butcher', col: '#b8363a', hp: 8, speed: 205, dmgMul: 1.2, weapon: 'cleaver', ultCost: 200,
    passive: 'Thick Skin: +1 heart and +20% damage, but a little slower.', ult: 'Cleaver Storm', ultDesc: 'Four giant cleavers spin around him for 7 seconds, shredding veggies and blocking bullets.' },
  yuki: { name: 'Yuki', title: 'The Sushi Master', col: '#3a6ad6', hp: 4, speed: 255, dashCd: 0.45, weapon: 'chopstick', ultCost: 150,
    passive: 'Shadow Step: a quicker dash that slices veggies you pass through.', ult: 'Omakase', ultDesc: 'Blinks between up to 8 enemies, slicing each one, then reappears where she started.' },
  nonna: { name: 'Nonna Pepa', title: 'The Grandma', col: '#9b7fd1', hp: 6, speed: 220, weapon: 'pepper', ultCost: 190, belt: ['heal'],
    passive: "Grandma's Remedy: health potions heal twice as much. Starts with one.", ult: 'Sunday Feast', ultDesc: 'Heals 1 heart and sets down a pot that fires meatballs at veggies for 9 seconds.' },
};
/* ----- meta progression: stars, unlocks, permanent upgrades (saved between runs) ----- */
const UNLOCKS = {
  rosa: { cost: 40, goal: 'boss1', text: 'Beat King Cabbage' },
  brutus: { cost: 60, goal: 'boss2', text: 'Beat Sundae Supreme' },
  yuki: { cost: 80, goal: 'kills', text: 'Chop 250 veggies in total' },
  nonna: { cost: 100, goal: 'boss3', text: 'Beat Chili Con Carnage' },
};
const UPGRADES = [
  { id: 'heart', name: 'Hearty Breakfast', desc: 'Start every run with +1 max heart.', costs: [120] },
  { id: 'tips', name: 'Tip Jar Savings', desc: 'Start every run with +15 tips per level.', costs: [30, 60, 100] },
  { id: 'luck', name: 'Lucky Apron', desc: 'Chests roll rarer weapons.', costs: [60, 120] },
  { id: 'ult', name: 'Warm Up', desc: 'Start every run with your ultimate 70% charged.', costs: [70] },
  { id: 'potion', name: 'Packed Lunch', desc: 'Start every run with a Health Potion.', costs: [50] },
];
const meta = (() => {
  const saved = store.get('ccc_meta', null);
  const m = Object.assign({ stars: store.get('ccc_best', null) ? 100 : 40, unlocked: {}, up: {}, totalKills: 0 }, saved || {});
  m.unlocked = Object.assign({ gusto: true }, m.unlocked); m.up = m.up || {};
  return m;
})();
const saveMeta = () => store.set('ccc_meta', meta);
saveMeta();
const isUnlocked = id => !!meta.unlocked[id];
const upLv = id => meta.up[id] || 0;
let selChar = store.get('ccc_char', 'gusto');
if (!CHARS[selChar] || !isUnlocked(selChar)) selChar = 'gusto';
let lastReward = null;
function checkUnlocks(win, announce) {
  const goals = { boss1: stats.bosses >= 1, boss2: stats.bosses >= 2, boss3: stats.bosses >= 3, kills: meta.totalKills + (G.runActive ? stats.kills : 0) >= 250, win: !!win };
  const newly = [];
  for (const id in UNLOCKS) if (!meta.unlocked[id] && goals[UNLOCKS[id].goal]) { meta.unlocked[id] = true; newly.push(id); }
  if (newly.length) {
    saveMeta();
    if (announce) { const ch = CHARS[newly[0]]; later(2.2, () => { toast = { title: 'NEW CHEF UNLOCKED!', sub: ch.name + ' · ' + ch.title, col: ch.col, t: 0, dur: 2.6 }; Sound.sfx('buff'); }); }
  }
  return newly;
}
function settleRun(win) {
  if (!G.runActive) return null;
  G.runActive = false;
  const parts = [['Tips earned', Math.floor(stats.tipsEarned / 4)], ['Bosses', stats.bosses * 8], ['Veggies', Math.floor(stats.kills / 10)], ['Victory', win ? 40 : 0]];
  const earned = parts.reduce((a, p) => a + p[1], 0);
  meta.stars += earned;
  const newly = checkUnlocks(win, false);
  meta.totalKills += stats.kills;
  newly.push(...checkUnlocks(win, false));
  saveMeta();
  return { earned, parts, newly };
}
const maxW = () => (P && P.char === 'gusto' ? 4 : 3);
const MEATBALL = { kind: 'blob', col: '#9a5530', r: 7, life: 1.3, homing: 3.5 };
let turrets = [], ultFlash = 0;
const BELT_MAX = 4;
const ITEMS = {
  heal: { name: 'Health Potion', desc: 'Restores 1 heart. Use any time.', price: 15, col: '#ff4a5a' },
  bigheal: { name: 'Grand Health Potion', desc: 'Restores all hearts. Use any time.', price: 35, col: '#ff2a6a' },
  heart: { name: 'Heart Pie', desc: '+1 max heart, right away.', price: 60, col: '#ff8a9a', instant: true },
};
const PW_PRICE = { rapid: 20, power: 22, spread: 22, speed: 18, shield: 25, freeze: 28, magnet: 18 };
function itemInfo(id) {
  if (id.startsWith('pw:')) { const k = id.slice(3), p = POWERUPS[k]; return { name: 'Bottled ' + p.name, desc: p.desc + ' for ' + p.dur + 's. Use any time.', price: PW_PRICE[k], col: p.col }; }
  return ITEMS[id];
}
const TIER_W = [[55, 30, 12, 3, 0.6], [35, 34, 20, 9, 2], [18, 30, 28, 17, 7], [10, 24, 30, 23, 13]];
function rollWeapon(minTier = 0, bonus = 0, avoid) {
  const fi = F ? Math.min(TIER_W.length - 1, F.fi) : 0;
  const wts = TIER_W[fi].map((v, i) => (i < minTier ? 0 : v * (1 + bonus * i)));
  let r = Math.random() * wts.reduce((a, b) => a + b, 0), tier = minTier;
  for (let i = 0; i < wts.length; i++) { r -= wts[i]; if (r <= 0) { tier = i; break; } }
  const taken = new Set(P ? P.weapons : []);
  pickups.forEach(k => { if (k.type === 'weapon') taken.add(k.id); });
  if (avoid) avoid.forEach(a => taken.add(a));
  let pool = Object.keys(WEAPONS).filter(k => WEAPONS[k].tier === tier && !taken.has(k));
  if (!pool.length) pool = Object.keys(WEAPONS).filter(k => WEAPONS[k].tier === tier);
  return pick(pool);
}
const fmtN = v => String(Math.round(v * 10) / 10);
const ENEMY = {
  tomato: { hp: 3, r: 15, speed: 75, juice: '#d8342a', body: '#ef4b3f', bit: '#3fae4a' },
  onion: { hp: 4, r: 14, speed: 60, juice: '#e6c6ef', body: '#c98ad6', bit: '#f3e3f7' },
  broccoli: { hp: 7, r: 19, speed: 48, juice: '#74c463', body: '#4fa34a', bit: '#b4dc84' },
  carrot: { hp: 3, r: 13, speed: 90, juice: '#ffb15a', body: '#ff8a2a', bit: '#3fae4a' },
  egg: { hp: 2, r: 13, speed: 85, juice: '#ffd23d', body: '#fff8e8', bit: '#ffd23d' },
  sausage: { hp: 4, r: 14, speed: 260, juice: '#d8644a', body: '#c8553a', bit: '#e9b46a' },
  cone: { hp: 6, r: 15, speed: 0, juice: '#ffa6c4', body: '#ffa6c4', bit: '#e9b46a' },
  pea: { hp: 5, r: 16, speed: 45, juice: '#8fe06a', body: '#6cc456', bit: '#8fe06a' },
  peaMini: { hp: 1.2, r: 8, speed: 120, juice: '#8fe06a', body: '#7ddc5a', bit: '#b4e88a' },
  jalapeno: { hp: 4, r: 13, speed: 108, juice: '#7cc96b', body: '#3fae4a', bit: '#ef4b3f' },
  burger: { hp: 12, r: 21, speed: 40, juice: '#9a5530', body: '#d39a5a', bit: '#7cc96b' },
  mouse: { hp: 2, r: 11, speed: 150, juice: '#d9c7cf', body: '#a39aa6', bit: '#ffb3c7' },
  bubbly: { hp: 6, r: 15, speed: 55, juice: '#fff3b0', body: '#2f6b3a', bit: '#ffcf5a' },
};
const FLOOR_POOL = [
  ['tomato', 'tomato', 'onion', 'egg', 'sausage'],
  ['tomato', 'onion', 'broccoli', 'cone', 'pea', 'pea'],
  ['onion', 'broccoli', 'carrot', 'jalapeno', 'jalapeno', 'burger', 'egg'],
  ['mouse', 'mouse', 'bubbly', 'bubbly', 'burger', 'carrot', 'onion', 'cone', 'broccoli'],
];
const ELITE_CHANCE = [0.06, 0.1, 0.14, 0.18];
const BOSS_DEF = [
  { name: 'King Cabbage', title: 'Ruler of the Salad Bar', kind: 'cabbage', hp: 260, r: 44, speed: 70, attacks: ['spiral', 'summon', 'slam', 'aimed', 'slam'], color: '#86cf6a', bullet: 'leaf' },
  { name: 'Sundae Supreme', title: 'The Brain Freeze', kind: 'sundae', hp: 420, r: 44, speed: 80, attacks: ['ring', 'mortar', 'spiral2', 'summon', 'aimed'], color: '#ffa6c4', bullet: 'sprinkle' },
  { name: 'Chili Con Carnage', title: 'Too Hot To Handle', kind: 'chili', hp: 600, r: 42, speed: 90, attacks: ['dash', 'ring', 'split', 'spiral', 'dash'], color: '#ff5a3c', bullet: 'fire' },
  { name: 'Le Grand Fromage', title: 'The Big Cheese', kind: 'fromage', hp: 800, r: 46, speed: 75, attacks: ['roll', 'aimed', 'mice', 'swiss', 'mortar', 'roll'], color: '#ffcf4a', bullet: 'wedge' },
];
const RECIPES = [
  { id: 'chili', name: 'Ghost Pepper Chili', desc: '+30% damage. Your eyes will water.', apply: p => { p.dmgMul *= 1.3; } },
  { id: 'espresso', name: 'Triple Espresso', desc: '+18% move speed and a faster dash.', apply: p => { p.speed *= 1.18; p.dashCdMax *= 0.7; } },
  { id: 'soup', name: "Grandma's Soup", desc: '+1 heart and a full heal.', apply: p => { p.maxHp += 2; p.hp = p.maxHp; } },
  { id: 'garlic', name: 'Garlic Bread', desc: 'Shots pierce through one more veggie.', apply: p => { p.pierce += 1; } },
  { id: 'pancakes', name: 'Pancake Stack', desc: '+1 extra projectile on every shot.', apply: p => { p.multishot += 1; } },
  { id: 'sushi', name: 'Sushi Platter', desc: '+25% fire rate.', apply: p => { p.rateMul *= 1.25; } },
  { id: 'casserole', name: 'Mystery Casserole', desc: 'Bigger, juicier shots. Probably safe.', apply: p => { p.bulletScale *= 1.35; p.dmgMul *= 1.1; } },
];
const QUIPS = {
  clear: ['CLEAN PLATE!', 'ORDER UP!', "CHEF'S KISS!", 'NICE CHOP!'],
  hurt: ['OUCH!', 'YIKES!', 'HOT HOT!', 'OOF!'],
  kill: ['SPLAT!', 'SQUISH!', 'DICED!', 'MASHED!'],
  lose: ['The broccoli sends its regards.', 'Back to dish duty.', 'Even the onion is crying for you.', 'Tough crowd tonight.'],
};

const POWERUPS = {
  rapid: { name: 'Hot Sauce', desc: 'Fire rate x2', dur: 10, col: '#ff4a3a', w: 3 },
  power: { name: 'Spicy Meatball', desc: 'Double damage', dur: 8, col: '#ff9a2a', w: 2 },
  spread: { name: 'Popcorn Party', desc: '+2 shots per trigger', dur: 10, col: '#ffe27a', w: 2 },
  speed: { name: 'Green Smoothie', desc: 'Faster feet, quicker dash', dur: 10, col: '#7dff6a', w: 2 },
  shield: { name: 'Pot Lid Shield', desc: 'Blocks the next 3 hits', dur: 15, col: '#cfd8e3', w: 2 },
  freeze: { name: 'Ice Cube Tray', desc: 'Enemies slowed to a crawl', dur: 7, col: '#7fd8ff', w: 1.5 },
  magnet: { name: 'Tip Jar', desc: 'Coins fly to you and count double', dur: 15, col: '#ffd23d', w: 1.5 },
};
function rollPower() {
  const ids = Object.keys(POWERUPS); let tot = 0; ids.forEach(k => { tot += POWERUPS[k].w; });
  let r = Math.random() * tot; for (const k of ids) { r -= POWERUPS[k].w; if (r <= 0) return k; } return ids[0];
}
const pw = id => !!(P && P.pw && P.pw[id] > 0);
const $ = id => document.getElementById(id);
const cv = $('game');
const X = cv.getContext('2d');
let W = 0, H = 0, DPR = 1, ZOOM = 1;
const SAFE = { t: 0, r: 0, b: 0, l: 0 };
const G = { state: 'title', t: 0 };
let P = null, F = null, R = null, theme = THEMES[0];
let enemies = [], pbul = [], ebul = [], parts = [], pickups = [], texts = [], mortars = [], hazards = [], timers = [];
let boss = null, banner = null, trans = null, stats = null;
/* ----- co-op support: every chef in the run. P is "the chef being processed right now"; ME is this phone's chef. ----- */
const COOP = { on: false, role: null, live: false };
let PLAYERS = [], ME = null;
function withPlayer(pl, fn) { const sv = P; P = pl; try { return fn(); } finally { P = sv; } }
function nearestPlayer(x, y) {
  let best = null, bd = Infinity;
  for (const p of PLAYERS) { if (p.dead) continue; const d = dist2(x, y, p.x, p.y); if (d < bd) { bd = d; best = p; } }
  return best || P;
}
// Hurt every standing chef within `rad` of (x, y); yOff shifts the chef's hit point up from the feet.
function hurtNear(x, y, rad, dmg, yOff = 0) {
  for (const pl of PLAYERS) if (!pl.dead && Math.hypot(pl.x - x, pl.y - yOff - y) < rad) withPlayer(pl, () => hurtPlayer(dmg, x, y));
}
// Screen effects that belong to one chef (hurt flash, toast, ultimate flash, vibration): shown on that chef's phone.
function playerFx(p, ev) {
  if (!p || p === ME || !COOP.on) applyPlayerFx(ev);
  else if (COOP.role === 'host' && COOP.live) Net.send('ev', ev);
}
function applyPlayerFx(ev) {
  if (ev.e === 'toast') toast = { title: ev.title, sub: ev.sub, col: ev.col, t: 0, dur: ev.dur };
  else if (ev.e === 'hurt') { addShake(9); hurtFlash = 0.35; Haptics.buzz(ev.low ? [70, 40, 90] : 70); }
  else if (ev.e === 'ult') { ultFlash = 0.7; cam.zm = Math.max(cam.zm, 1.12); Haptics.buzz([40, 30, 90]); }
  else if (ev.e === 'buzz') Haptics.buzz(ev.p);
}
// Vibration everyone should feel (boss down, chest, the end of the run).
function buzzAll(pattern) { Haptics.buzz(pattern); if (COOP.role === 'host' && COOP.live) Net.send('ev', { e: 'buzz', p: pattern }); }
let hitstop = 0, slowmo = 0, hurtFlash = 0, flowT = 0, cine = null, whiteFlash = 0, coinPop = 0, toast = null;
const cam = { x: RW * TILE / 2, y: RH * TILE / 2, shake: 0, zm: 1 };
const lightCv = document.createElement('canvas'), LX = lightCv.getContext('2d');
const BTN_ULT = $('btn-ult'), BTN_ACT = $('btn-act'), BTN_DASH = $('btn-dash');
// Render scale drops automatically if frames take too long (very large or high-DPI screens).
let renderScale = 1;
const perf = { acc: 0, n: 0 };
// Pre-drawn soft spot used to cut light holes (one drawImage instead of a new gradient per light).
let _spot = null, _vig = null, _vigKey = '';
function lightSprite() {
  if (_spot) return _spot;
  const s = document.createElement('canvas'); s.width = s.height = 128;
  const g = s.getContext('2d'), gr = g.createRadialGradient(64, 64, 0, 64, 64, 64);
  gr.addColorStop(0, 'rgba(0,0,0,1)'); gr.addColorStop(0.5, 'rgba(0,0,0,0.6)'); gr.addColorStop(1, 'rgba(0,0,0,0)');
  g.fillStyle = gr; g.fillRect(0, 0, 128, 128);
  const drop = () => { if (_spot === s) _spot = null; };
  s.addEventListener('contextlost', drop); s.addEventListener('contextrestored', drop);
  return (_spot = s);
}
// The screen-edge vignette only changes with window size and floor, so it is drawn once and reused.
function drawVignette(c) {
  const key = W + 'x' + H + theme.vig;
  if (!_vig || _vigKey !== key) {
    const v = document.createElement('canvas'); v.width = Math.ceil(W / 2); v.height = Math.ceil(H / 2);
    const g = v.getContext('2d'); g.scale(0.5, 0.5);
    const vg = g.createRadialGradient(W / 2, H / 2, Math.min(W, H) * 0.35, W / 2, H / 2, Math.max(W, H) * 0.75);
    vg.addColorStop(0, 'rgba(0,0,0,0)'); vg.addColorStop(1, theme.vig); g.fillStyle = vg; g.fillRect(0, 0, W, H);
    const drop = () => { if (_vig === v) _vig = null; };
    v.addEventListener('contextlost', drop); v.addEventListener('contextrestored', drop);
    _vig = v; _vigKey = key;
  }
  c.drawImage(_vig, 0, 0, W, H);
}
// After a graphics reset the browser clears every canvas; forget all cached drawings so they are rebuilt.
function resetGraphicsCaches() {
  if (R) { R.bg = null; R.bgc = null; }
  for (const k in _glow) delete _glow[k];
  _spot = null; _vig = null; _dark = null;
  document.querySelectorAll('.ccard canvas').forEach((cnv, i) => drawPortrait(cnv, Object.keys(CHARS)[i]));
}
cv.addEventListener('contextrestored', resetGraphicsCaches);
cv.addEventListener('contextlost', e => { e.preventDefault(); });
let touchMode = false, wantDash = false, wantSwap = false;
const keys = {};
const mouse = { x: 0, y: 0, down: false, moved: false };
const joy = { id: null, ox: 0, oy: 0, x: 0, y: 0 };
const tbtn = { fire: false };

/* ----- helpers ----- */
const later = (s, fn) => timers.push({ t: s, fn });
function addShake(v) { cam.shake = Math.max(cam.shake, v); }
function addPart(o) {
  if (parts.length > 520) parts.splice(0, 40);
  const p = Object.assign({ x: 0, y: 0, z: 0, vx: 0, vy: 0, vz: 0, g: 0, life: 0.5, size: 4, color: '#fff', type: 'dot', drag: 3, seed: Math.random() * 10 }, o);
  p.max = p.life; parts.push(p);
}
const puff = (x, y, color, s = 1) => addPart({ x, y, vx: rand(-40, 40), vy: rand(-40, 40), type: 'puff', size: rand(5, 9) * s, life: rand(0.35, 0.6), color });
function juice(x, y, color, n, power = 1) {
  for (let i = 0; i < n; i++) { const a = rand(TAU), s = rand(60, 220) * power; addPart({ x, y, z: rand(6, 20), vx: Math.cos(a) * s, vy: Math.sin(a) * s * 0.7, vz: rand(120, 320) * power, g: 900, type: 'dot', size: rand(2.5, 5.5), life: rand(0.5, 0.9), color, drag: 1.5 }); }
}
function floatText(x, y, txt, color, life = 0.8, size = 16) { texts.push({ x, y, txt, color, life, max: life, size, vy: -50 }); }
// Splats are kept as data on the room, so the floor can be redrawn at any time without losing them.
function splatDecal(x, y, r, color) {
  if (!R) return;
  const d = { x, y, r, color, seed: (Math.random() * 1e9) | 0 };
  (R.decals = R.decals || []).push(d);
  if (R.decals.length > 400) R.decals.shift();
  if (R.bgc) drawDecal(R.bgc, d);
}

/* ----- run / floors / rooms ----- */
function newPlayer(cid) {
  const id = CHARS[cid] ? cid : 'gusto', ch = CHARS[id];
  return Object.assign(basePlayer(), { char: id, hp: ch.hp, maxHp: ch.hp, speed: ch.speed, dmgMul: ch.dmgMul || 1, dashCdMax: ch.dashCd || 0.8, weapons: [ch.weapon], belt: (ch.belt || []).slice(), ult: 0.3, ultT: 0, ultDur: 0, ultKind: null, ultSeq: null });
}
function basePlayer() {
  return { x: (CX + 0.5) * TILE, y: (CY + 0.5) * TILE + 20, r: 13, vx: 0, vy: 0, hp: 6, maxHp: 6, speed: 230, dmgMul: 1, rateMul: 1, pierce: 0, multishot: 0, bulletScale: 1, dashCd: 0, dashCdMax: 0.8, dashT: 0, dashDir: [1, 0], iframes: 0, facing: 1, aim: 0, walkT: 0, moving: false, blinkT: 3, weapons: ['ketchup'], wi: 0, fireCd: 0, recoil: 0, buffs: [], koT: 0, dead: false, pw: {}, shieldHits: 0, belt: [] };
}
function newRun() {
  P = newPlayer(selChar); turrets = []; timers = []; parts = []; texts = []; boss = null; banner = null; trans = null; cine = null; cam.zm = 1; hitstop = slowmo = hurtFlash = whiteFlash = 0;
  stats = { kills: 0, coins: 15 * upLv('tips'), tipsEarned: 0, time: 0, floor: 1, bosses: 0 };
  applyUpgrades(P, meta.up);
  P.pid = 0; ME = P; PLAYERS = [P];
  if (COOP.role === 'host' && COOP.guest) {
    // the partner's chef, with the partner's own kitchen upgrades
    const P2 = newPlayer(COOP.guest.char); P2.pid = 1; P2.net = {};
    applyUpgrades(P2, COOP.guest.up || {});
    stats.coins += 15 * ((COOP.guest.up || {}).tips || 0);
    PLAYERS.push(P2); COOP.remote = P2; COOP.live = true;
    coopSendStart();
  }
  G.runActive = true; lastReward = null;
  startFloor(0);
  G.state = 'play'; syncUI();
}
function applyUpgrades(p, up) {
  if (up.heart) { p.maxHp += 2; p.hp += 2; }
  if (up.ult) p.ult = Math.max(p.ult, 0.7);
  if (up.potion && p.belt.length < BELT_MAX) p.belt.push('heal');
}
// Keep the team together: everyone else appears next to P (after a door, a floor change or a room lock).
function placeTeam() {
  let n = 0;
  for (const pl of PLAYERS) {
    if (pl === P) continue;
    n++;
    const ed = P.enterDir || [0, -1], off = Math.ceil(n / 2) * 36 * (n % 2 ? 1 : -1);
    let x = P.x - ed[1] * off, y = P.y + ed[0] * off;
    if (!boxFree(R, x, y, pl.r)) { x = P.x; y = P.y; }
    pl.x = x; pl.y = y; pl.vx = P.vx; pl.vy = P.vy; pl.enterT = P.enterT; pl.enterDir = P.enterDir;
  }
}
function startFloor(fi) {
  theme = THEMES[fi]; F = makeFloor(fi); stats.floor = fi + 1;
  for (const r of F.rooms) {
    if (r.type === 'treasure') r.chest = { x: (CX + 0.5) * TILE, y: (CY + 0.5) * TILE + 14, open: false, t: 0, tier: 'treasure' };
    if (r.type === 'shop') r.shop = makeShopStock(fi);
  }
  P.x = (CX + 0.5) * TILE; P.y = (CY + 0.5) * TILE + 86; P.vx = P.vy = 0; P.enterDir = null; P.enterT = 0;
  boss = null; cine = null;
  if (COOP.role === 'host') coopSendFloor();
  enterRoom(F.start, null);
  Sound.play(theme.song);
  banner = { title: 'FLOOR ' + (fi + 1), sub: theme.name, t: 0, dur: 2.6 };
  snapCamera();
}
function enterRoom(room, movedDir) {
  // keep only the current room's floor image in memory; others are redrawn (with their splats) on return
  if (R && R !== room) { R.bg = null; R.bgc = null; }
  R = room; room.visited = true; room.seen = true;
  for (const d in room.doors) room.doors[d].seen = true;
  if (!room.bg) room.bg = renderRoomBG(room, theme);
  enemies = []; pbul = []; ebul = []; mortars = []; hazards = []; turrets = []; icicles = []; vents = []; hazardT = 2;
  pickups = room.pickups;
  if (movedDir) {
    const ent = OPP[movedDir];
    if (ent === 'E') { P.x = RW * TILE - 26; P.y = (CY + 0.5) * TILE + 8; P.vx = -260; P.vy = 0; }
    if (ent === 'W') { P.x = 26; P.y = (CY + 0.5) * TILE + 8; P.vx = 260; P.vy = 0; }
    if (ent === 'N') { P.x = (CX + 0.5) * TILE; P.y = 30; P.vx = 0; P.vy = 260; }
    if (ent === 'S') { P.x = (CX + 0.5) * TILE; P.y = RH * TILE - 26; P.vx = 0; P.vy = -260; }
    P.enterT = 0.32; P.enterDir = [-DIR[ent][0], -DIR[ent][1]];
  }
  placeTeam();
  if (COOP.role === 'host') coopSendRoom();
  if (!room.cleared && (room.type === 'combat' || room.type === 'boss')) room.pendingLock = true;
  if (room.type === 'shop') { Sound.play('menu'); if (room.vendor) { room.vendor.say = pick(['Welcome, chef!', 'Fresh deals inside!', 'Tips accepted here!']); room.vendor.sayT = 2.6; } }
  else if (room.type !== 'boss' || room.cleared) Sound.play(theme.song);
  computeFlow(room, P.x, P.y);
}
function lockRoom() {
  R.pendingLock = false; R.locked = true; R.lockT = 0;
  // nobody gets shut outside (or inside a doorway) when the doors slam
  for (const pl of PLAYERS) if (pl !== P && (pl.x - pl.r < TILE || pl.x + pl.r > (RW - 1) * TILE || pl.y - pl.r < TILE || pl.y + pl.r > (RH - 1) * TILE)) { pl.x = P.x + rand(-20, 20); pl.y = P.y + rand(-10, 10); if (!boxFree(R, pl.x, pl.y, pl.r)) { pl.x = P.x; pl.y = P.y; } }
  Sound.sfx('slam'); addShake(4); computeFlow(R, P.x, P.y);
  if (R.type === 'combat') { R.wave = 0; R.waves = [randi(1, 2), 2, randi(2, 3), randi(2, 3)][F.fi] || 3; R.waveT = 0.35; }
  else if (R.type === 'boss') { Sound.play(BOSS_DEF[F.fi].kind); pbul = []; spawnBoss(); }
}
function spawnWave() {
  const n = 3 + F.fi + randi(0, 1) + R.wave;
  let cones = 0;
  for (let i = 0; i < n; i++) {
    let type = pick(FLOOR_POOL[F.fi]);
    if (type === 'cone' && ++cones > 2) type = 'tomato';
    const [x, y] = randomFloorSpot(R, P.x, P.y, 220);
    spawnEnemy(type, x, y, Math.random() < ELITE_CHANCE[F.fi]);
    // mice come in packs of three (the pack takes two slots of the wave)
    if (type === 'mouse') {
      for (let k = 0; k < 2; k++) { const mx = x + rand(-30, 30), my = y + rand(-24, 24), ok = boxFree(R, mx, my, 12); spawnEnemy('mouse', ok ? mx : x, ok ? my : y); }
      i++;
    }
  }
  R.wave++;
}
function roomCleared() {
  R.locked = false; R.cleared = true; icicles.length = 0; vents.length = 0;
  Sound.sfx('open'); computeFlow(R, P.x, P.y);
  reviveAll();
  floatText(P.x, P.y - 84, pick(QUIPS.clear), '#ffdf5a', 1.2, 24);
  dropCoins((CX + 0.5) * TILE, (CY + 0.5) * TILE, randi(2, 4));
  if (Math.random() < 0.18) pickups.push({ type: 'heart', x: (CX + 0.5) * TILE, y: (CY + 0.5) * TILE, z: 0, vx: 0, vy: 0, vz: 200, t: 0, r: 6, seed: 0 });
  const room = R;
  later(0.5, () => {
    room.chest = { x: (CX + 0.5) * TILE, y: (CY + 0.5) * TILE + 14, open: false, t: 0, tier: 'room' };
    if (R === room) { Sound.sfx('pop'); for (let i = 0; i < 10; i++) puff(room.chest.x + rand(-30, 30), room.chest.y - 10 + rand(-10, 10), '#ffffff', 1.2); }
  });
  for (const d of ['N', 'S', 'E', 'W']) if (R.doors[d]) { const [x, y] = doorCenter(d); for (let i = 0; i < 4; i++) puff(x + rand(-30, 30), y + rand(-10, 10), '#ffffff', 1.2); }
}
function doorCenter(d) {
  if (d === 'N') return [(CX + 0.5) * TILE, TILE * 0.5];
  if (d === 'S') return [(CX + 0.5) * TILE, (RH - 0.5) * TILE];
  if (d === 'W') return [TILE * 0.5, (CY + 0.5) * TILE];
  return [(RW - 0.5) * TILE, (CY + 0.5) * TILE];
}
function checkExit() {
  if (R.locked || trans) return;
  const p = P, m = TILE * 0.45; let dir = null;
  if (p.x < m && R.doors.W) dir = 'W';
  else if (p.x > RW * TILE - m && R.doors.E) dir = 'E';
  else if (p.y < m && R.doors.N) dir = 'N';
  else if (p.y > RH * TILE - m && R.doors.S) dir = 'S';
  if (dir) { const next = R.doors[dir]; startTransition(() => enterRoom(next, dir), 0.4); }
}
function startTransition(mid, dur) { trans = { t: 0, dur, mid, did: false }; }
function nextFloor() { Sound.jingle('floor'); Sound.sfx('jump'); startTransition(() => startFloor(F.fi + 1), 1.0); }

/* ----- player ----- */
function moveInput() {
  let mx = 0, my = 0;
  if (keys.a || keys.arrowleft) mx -= 1; if (keys.d || keys.arrowright) mx += 1;
  if (keys.w || keys.arrowup) my -= 1; if (keys.s || keys.arrowdown) my += 1;
  if (joy.id !== null) {
    let dx = joy.x - joy.ox, dy = joy.y - joy.oy; const L = Math.hypot(dx, dy), R0 = 56;
    if (L > R0) { joy.ox = joy.x - dx / L * R0; joy.oy = joy.y - dy / L * R0; dx = dx / L * R0; dy = dy / L * R0; }
    if (L > 6) { mx = dx / R0; my = dy / R0; }
  }
  const L = Math.hypot(mx, my); if (L > 1) { mx /= L; my /= L; }
  return [mx, my];
}
function nearestTarget(maxD) {
  let best = null, bd = maxD * maxD;
  const consider = (e, ey) => { const d = dist2(P.x, P.y - 18, e.x, ey); if (d < bd && los(R, P.x, P.y - 18, e.x, ey)) { bd = d; best = { x: e.x, y: ey }; } };
  for (const e of enemies) if (e.state !== 'spawn' && !e.dead) consider(e, e.y - e.r);
  if (boss && !boss.dead && !boss.dying && boss.z < 30 && boss.state !== 'intro' && boss.state !== 'drop') consider(boss, boss.y - boss.r);
  return best;
}
// ni = controls received from the partner's phone (co-op host only); without it, this phone's keys/touch are read.
function updatePlayer(dt, ni) {
  const p = P;
  if (p.dead) { p.moving = false; p.vx = p.vy = 0; if (!ni) act = null; else { p.netAct = null; ni.dash = ni.swap = ni.act = ni.ult = false; ni.use = ni.wi = null; } return; }
  if (p.ultSeq) { omakaseTick(dt); if (ni) ni.dash = ni.swap = ni.act = false; else wantDash = wantSwap = wantAct = false; return; }
  let [mx, my] = ni ? [ni.mx || 0, ni.my || 0] : moveInput();
  if (p.enterT > 0) { p.enterT -= dt; mx = p.enterDir[0]; my = p.enterDir[1]; }
  p.moving = Math.hypot(mx, my) > 0.1;
  if (ni) {
    if (ni.auto) { const tg = nearestTarget(560); if (tg) p.aim = Math.atan2(tg.y - (p.y - 18), tg.x - p.x); else if (p.moving) p.aim = Math.atan2(my, mx); }
    else if (typeof ni.aim === 'number') p.aim = ni.aim;
    else if (p.moving) p.aim = Math.atan2(my, mx);
  } else if (touchMode) {
    const tg = nearestTarget(560);
    if (tg) p.aim = Math.atan2(tg.y - (p.y - 18), tg.x - p.x); else if (p.moving) p.aim = Math.atan2(my, mx);
  } else if (mouse.moved) {
    const Z = ZOOM * cam.zm, wx = (mouse.x - W / 2) / Z + cam.x, wy = (mouse.y - H / 2) / Z + cam.y;
    p.aim = Math.atan2(wy - (p.y - 18), wx - p.x);
  } else if (p.moving) p.aim = Math.atan2(my, mx);
  p.facing = Math.cos(p.aim) >= 0 ? 1 : -1;
  p.dashCd -= dt;
  if ((ni ? ni.dash : wantDash) && p.dashCd <= 0) {
    const dl = Math.hypot(mx, my);
    p.dashDir = dl > 0.1 ? [mx / dl, my / dl] : [Math.cos(p.aim), Math.sin(p.aim)];
    p.dashT = 0.17; p.dashCd = p.dashCdMax * (pw('speed') ? 0.5 : 1); p.iframes = Math.max(p.iframes, 0.24); p.dashHit = new Set();
    Sound.sfx('dash'); playerFx(p, { e: 'buzz', p: 12 }); for (let i = 0; i < 6; i++) puff(p.x, p.y - 4, theme.dust, 0.9);
  }
  if (ni) ni.dash = false; else wantDash = false;
  if (p.dashT > 0) {
    p.dashT -= dt; p.vx = p.dashDir[0] * 720; p.vy = p.dashDir[1] * 720;
    addPart({ x: p.x, y: p.y, type: 'ghost', life: 0.25, size: 1, color: p.char === 'yuki' ? '#9fc0ff' : '#bfe9ff' });
    if (p.char === 'yuki' && p.dashHit) {
      for (const e of enemies) if (!e.dead && e.state !== 'spawn' && !p.dashHit.has(e) && dist2(p.x, p.y - 14, e.x, e.y - e.r) < (e.r + 18) * (e.r + 18)) {
        p.dashHit.add(e); damageEnemy(e, 2.2 * p.dmgMul, p.dashDir[0], p.dashDir[1]); Sound.sfx('slice');
        addPart({ x: e.x, y: e.y - e.r, type: 'slash', size: e.r * 3, life: 0.22, rot: Math.atan2(p.dashDir[1], p.dashDir[0]), color: '#ffffff' });
      }
    }
  } else {
    const k = 1 - Math.exp(-(theme.ice ? 4.5 : 16) * dt), spd = p.speed * (pw('speed') ? 1.4 : 1) * (p.ultKind === 'sugar' ? 1.5 : 1);
    p.vx += (mx * spd - p.vx) * k; p.vy += (my * spd - p.vy) * k;
  }
  moveBox(p, p.vx * dt, p.vy * dt, R);
  if (p.moving) { p.walkT += dt; if (Math.random() < dt * 7) puff(p.x + rand(-6, 6), p.y, theme.dust, 0.5); }
  p.iframes -= dt; p.recoil = Math.max(0, p.recoil - dt * 40); p.muzzleT = (p.muzzleT || 0) - dt;
  updateUlt(dt);
  for (const id in p.pw) {
    if (p.pw[id] <= 0) continue;
    p.pw[id] -= dt;
    if (p.pw[id] <= 0) { p.pw[id] = 0; if (id === 'shield') p.shieldHits = 0; Sound.sfx('expire'); floatText(p.x, p.y - 84, POWERUPS[id].name + ' wore off', '#d8cfe0', 1.1, 13); }
  }
  if (pw('speed') && p.moving && Math.random() < dt * 18) addPart({ x: p.x, y: p.y, type: 'ghost', life: 0.25, size: 1, color: '#9dff7a' });
  if (pw('power') && Math.random() < dt * 10) addPart({ x: p.x + rand(-12, 12), y: p.y - rand(10, 50), vy: rand(-80, -30), type: 'ember', size: rand(2, 3), life: 0.5, color: '#ff9a2a', drag: 0.5 });
  p.blinkT -= dt; if (p.blinkT < -0.12) p.blinkT = rand(2, 4.5);
  if ((ni ? ni.swap : wantSwap) && p.weapons.length > 1) { p.wi = (p.wi + 1) % p.weapons.length; Sound.sfx('swap'); floatText(p.x, p.y - 84, WEAPONS[p.weapons[p.wi]].name, '#ffffff', 0.9, 16); }
  if (ni) ni.swap = false; else wantSwap = false;
  if (ni && typeof ni.wi === 'number') { if (ni.wi < p.weapons.length && ni.wi !== p.wi) { p.wi = ni.wi; Sound.sfx('swap'); } ni.wi = null; }
  if (ni && typeof ni.use === 'number') { useItem(ni.use); ni.use = null; }
  if (ni && ni.ult) { ni.ult = false; activateUlt(); }
  p.fireCd -= dt;
  const firing = ni ? !!ni.fire : (touchMode ? tbtn.fire : (mouse.down || keys.j));
  if (firing && p.fireCd <= 0 && p.dashT <= 0) fireWeapon(p);
  findInteract();
  if ((ni ? ni.act : wantAct) && act) doInteract(act);
  if (ni) { ni.act = false; p.netAct = packAct(act); act = null; } else wantAct = false;
  checkExit();
}
// The partner's phone needs to know what its chef could pick up or buy (for its button and tooltip).
function packAct(a) {
  if (!a) return null;
  return { kind: a.kind, x: Math.round(a.x), y: Math.round(a.y), verb: a.verb, k: a.k ? { id: a.k.id } : null, it: a.it ? { kind: a.it.kind, id: a.it.id, price: a.it.price } : null };
}
function fireWeapon(p) {
  const w = WEAPONS[p.weapons[p.wi]];
  p.fireCd = 1 / (w.rate * p.rateMul * (pw('rapid') ? 2 : 1) * (p.ultKind === 'sugar' ? 3 : 1));
  const extra = pw('spread') ? 2 : 0;
  const n = w.count + p.multishot + extra, fan = (w.fan || 0) + p.multishot * 0.12 + extra * 0.16;
  const dmgMul = p.dmgMul * (pw('power') ? 2 : 1), rMul = p.bulletScale * (pw('power') ? 1.25 : 1);
  const hx = p.x + Math.cos(p.aim) * 26, hy = p.y - 18 + Math.sin(p.aim) * 26;
  for (let i = 0; i < n; i++) {
    const a = p.aim + (n > 1 ? fan * (i / (n - 1) - 0.5) : 0) + rand(-w.spread, w.spread), sp = w.speed * rand(0.92, 1.05);
    pbul.push({ x: hx, y: hy, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp, r: w.r * rMul, r0: w.r * rMul, dmg: w.dmg * dmgMul, dmgMul, life: w.life * rand(0.9, 1.1), kind: w.kind, col: w.kind === 'sprinkle' ? pick(SPRINKLES) : w.col, skin: w.skin, w, pierce: (w.pierce || 0) + p.pierce, bounce: w.bounce || 0, hits: new Set(), rot: a, age: 0, owner: p });
  }
  p.recoil = w.kick; p.muzzleT = 0.06; if (w.shake && p === ME) addShake(w.shake);
  if (pw('rapid')) addPart({ x: hx, y: hy, vx: Math.cos(p.aim) * 60 + rand(-30, 30), vy: -rand(40, 90), type: 'ember', size: rand(2, 3.5), life: 0.35, color: '#ff7a2f', drag: 1 });
  for (let i = 0; i < 3; i++) addPart({ x: hx, y: hy, vx: Math.cos(p.aim) * rand(40, 140) + rand(-30, 30), vy: Math.sin(p.aim) * rand(40, 140) + rand(-30, 30), type: 'dot', size: rand(2, 4), life: 0.2, color: w.col });
  Sound.sfx(w.sfx);
}
/* ----- co-op: knocked-down chefs and revives ----- */
// In co-op, a chef at 0 hearts goes down instead of ending the run; the partner revives them by standing close.
function playerDown(p) {
  p.dead = true; p.hp = 0; p.koT = 0; p.reviveT = 0; p.moving = false; p.ultT = 0; p.ultKind = null; p.ultSeq = null;
  floatText(p.x, p.y - 84, 'CHEF DOWN!', '#ff6a5e', 1.4, 22); Sound.sfx('bossdie');
  playerFx(p, { e: 'buzz', p: [120, 60, 200] });
  if (!PLAYERS.some(o => !o.dead)) gameOver();
}
function revivePlayer(d, hp = 2) {
  d.dead = false; d.hp = Math.min(d.maxHp, hp); d.iframes = 2; d.reviveT = 0; d.koT = 0;
  Sound.sfx('heal'); floatText(d.x, d.y - 86, 'BACK ON THE LINE!', '#8fdcc8', 1.4, 18);
  addPart({ x: d.x, y: d.y, type: 'wave', size: 120, life: 0.45, color: '#8fdcc8' });
  for (let i = 0; i < 12; i++) addPart({ x: d.x + rand(-20, 20), y: d.y - rand(10, 40), vy: rand(-90, -40), type: 'star', size: rand(3, 6), life: 0.7, color: '#8fdcc8' });
}
function reviveAll() { for (const p of PLAYERS) if (p.dead && G.state === 'play') revivePlayer(p); }
const REVIVE_TIME = 2.2;
function updateRevive(dt) {
  for (const d of PLAYERS) {
    if (!d.dead) continue;
    d.koT += dt;
    const helper = PLAYERS.some(o => !o.dead && dist2(o.x, o.y, d.x, d.y) < 64 * 64);
    if (helper) { d.reviveT = (d.reviveT || 0) + dt; if (Math.random() < dt * 12) addPart({ x: d.x + rand(-16, 16), y: d.y - rand(0, 30), vy: -60, type: 'star', size: rand(2, 4), life: 0.4, color: '#8fdcc8' }); if (d.reviveT >= REVIVE_TIME) revivePlayer(d); }
    else d.reviveT = Math.max(0, (d.reviveT || 0) - dt * 0.5);
  }
}
function hurtPlayer(dmg, sx, sy) {
  const p = P;
  if (p.iframes > 0 || p.dashT > 0 || G.state !== 'play' || p.dead) return false;
  if (p.ultKind === 'sugar' || p.ultSeq) return false;
  if (pw('shield') && p.shieldHits > 0) {
    p.shieldHits--; p.iframes = 0.7; Sound.sfx('clang'); if (p === ME) addShake(4); playerFx(p, { e: 'buzz', p: 25 });
    floatText(p.x, p.y - 70, 'BLOCKED!', '#cfe8ff', 0.7, 16);
    for (let i = 0; i < 8; i++) addPart({ x: p.x, y: p.y - 24, vx: rand(-160, 160), vy: rand(-160, 160), type: 'star', size: rand(3, 6), life: 0.35, color: '#ffffff' });
    if (p.shieldHits <= 0) p.pw.shield = 0;
    return true;
  }
  p.hp -= dmg; p.iframes = 1.0; Sound.sfx('hurt');
  if (p === ME) hitstop = 0.06;
  playerFx(p, p.hp > 0 ? { e: 'hurt', low: p.hp <= 2 } : { e: 'hurt', low: true });
  const a = Math.atan2(p.y - sy, p.x - sx); p.vx += Math.cos(a) * 320; p.vy += Math.sin(a) * 320;
  floatText(p.x, p.y - 70, pick(QUIPS.hurt), '#ff6a5e', 0.8, 18);
  juice(p.x, p.y - 20, '#ffffff', 6, 0.7);
  if (p.hp <= 0) { if (PLAYERS.length > 1) playerDown(p); else gameOver(); }
  return true;
}

/* ----- enemies ----- */
function spawnEnemy(type, x, y, elite) {
  const d = ENEMY[type], f = F ? F.fi : 0;
  const e = { type, x, y, r: d.r, baseR: d.r, hp: d.hp * (1 + 0.3 * f), speed: d.speed * (1 + 0.06 * f), state: 'spawn', st: 0.7, t: rand(10), flash: 0, kx: 0, ky: 0, cd: rand(1, 2.2), lookX: 0, lookY: 1, wob: rand(TAU), dir: rand(TAU), aimA: 0, dead: false, elite: !!elite };
  if (e.elite) { e.r = d.r * 1.2; e.hp *= 2.2; }
  e.maxHp = e.hp; enemies.push(e); return e;
}
function eShoot(x, y, a, sp, kind, extra) {
  const sizes = { tear: 6, floret: 8, dart: 5, leaf: 7, sprinkle: 5, scoop: 9, fire: 8, bomb: 12, drip: 5, sesame: 5, wedge: 9, crumb: 5, bubble: 7, cork: 6 };
  const cols = ['#ef4b3f', '#ffc23d', '#7fd0ff', '#8fdcc8', '#ffffff', '#ff8ad8'];
  const spin = kind === 'leaf' || kind === 'sprinkle' || kind === 'crumb' ? 8 : kind === 'wedge' ? 6 : 0;
  ebul.push(Object.assign({ x, y, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp, r: sizes[kind] || 6, kind, life: 6, rot: a, spin, seed: rand(10), col: pick(cols) }, extra || {}));
}
function chase(e, dt, mul = 1) {
  let a;
  if (!los(R, e.x, e.y - 6, P.x, P.y - 6)) { const fd = flowDir(R, e.x, e.y); a = fd === null ? Math.atan2(P.y - e.y, P.x - e.x) : fd; }
  else a = Math.atan2(P.y - e.y, P.x - e.x);
  moveBox(e, Math.cos(a) * e.speed * mul * dt, Math.sin(a) * e.speed * mul * dt, R);
}
function strafe(e, dt, pref) {
  const dx = P.x - e.x, dy = P.y - e.y, d = Math.hypot(dx, dy) || 1;
  if (d > pref + 50 || !los(R, e.x, e.y - 6, P.x, P.y - 6)) { chase(e, dt); return; }
  let ax = 0, ay = 0;
  if (d < pref - 40) { ax -= dx / d; ay -= dy / d; }
  const s = Math.sin(e.t * 0.9 + e.wob) > 0 ? 1 : -1; ax += -dy / d * s * 0.8; ay += dx / d * s * 0.8;
  const L = Math.hypot(ax, ay) || 1;
  moveBox(e, ax / L * e.speed * dt, ay / L * e.speed * dt, R);
}
const AI = {
  egg(e, dt, dx, dy, d) {
    if (e.state === 'idle') { chase(e, dt); if (d < 72) { e.state = 'fuse'; e.st = 0.7; Sound.sfx('hiss'); } }
    else if (e.state === 'fuse') { e.st -= dt; if (e.st <= 0) killEnemy(e); }
  },
  sausage(e, dt, dx, dy, d) {
    if (e.state === 'idle') {
      const sx = Math.cos(e.dir) * e.speed * dt, sy = Math.sin(e.dir) * e.speed * dt, ox = e.x, oy = e.y;
      e.hitWall = false; moveBox(e, sx, sy, R);
      if (e.hitWall) {
        if (Math.abs(e.x - (ox + sx)) > 0.5) e.dir = Math.PI - e.dir;
        if (Math.abs(e.y - (oy + sy)) > 0.5) e.dir = -e.dir;
        e.dir += rand(-0.25, 0.25); Sound.sfx('boing'); puff(e.x, e.y, '#ffffff', 0.7);
      }
      if (Math.random() < dt * 10) puff(e.x - Math.cos(e.dir) * 10, e.y, '#ffffff', 0.4);
      e.cd -= dt; if (e.cd <= 0 && d < 420) { e.state = 'wind'; e.st = 0.45; }
    } else if (e.state === 'wind') { e.st -= dt; e.dir = Math.atan2(dy, dx); if (e.st <= 0) { e.state = 'idle'; e.cd = rand(2.2, 3.4); Sound.sfx('whoosh'); } }
  },
  cone(e, dt, dx, dy, d) {
    if (e.state === 'idle') { e.cd -= dt; if (e.cd <= 0 && d < 560 && los(R, e.x, e.y - 30, P.x, P.y - 14)) { e.state = 'wind'; e.st = 0.45; } }
    else if (e.state === 'wind') {
      e.st -= dt;
      if (e.st <= 0) {
        const base = Math.atan2(P.y - 14 - (e.y - 34), P.x - e.x), n = F.fi >= 2 ? 5 : 3;
        for (let i = 0; i < n; i++) eShoot(e.x, e.y - 34, base + (i - (n - 1) / 2) * 0.16, 210, 'scoop');
        Sound.sfx('eshoot'); e.state = 'idle'; e.cd = rand(1.8, 2.6);
      }
    }
  },
  pea(e, dt) { chase(e, dt); },
  peaMini(e, dt) { chase(e, dt); },
  jalapeno(e, dt, dx, dy, d) {
    chase(e, dt, 1 + Math.sin(e.t * 3 + e.wob) * 0.25);
    e.cd -= dt;
    if (e.cd <= 0) { e.cd = 0.35; hazards.push({ x: e.x, y: e.y, r: 18, life: 1.6, max: 1.6 }); }
  },
  burger(e, dt, dx, dy, d) {
    if (e.state === 'idle') { chase(e, dt); e.cd -= dt; if (e.cd <= 0 && d < 420) { e.state = 'hop'; e.st = 0.55; Sound.sfx('jump'); } }
    else if (e.state === 'hop') {
      e.st -= dt;
      if (e.st <= 0) {
        const n = F.fi >= 2 ? 14 : 10, off = rand(TAU);
        for (let i = 0; i < n; i++) eShoot(e.x, e.y - 10, off + i / n * TAU, 170, 'sesame');
        addPart({ x: e.x, y: e.y, type: 'wave', size: 110, life: 0.35, color: '#ffffff' });
        Sound.sfx('slam'); addShake(4); e.state = 'idle'; e.cd = rand(2.4, 3.4);
      }
    }
  },
  tomato(e, dt, dx, dy, d) {
    if (e.state === 'idle') {
      chase(e, dt); e.st -= dt;
      if (e.st <= 0) { if (d < 300 && los(R, e.x, e.y - 10, P.x, P.y - 10)) { e.state = 'wind'; e.st = 0.5; } else e.st = 0.5; }
    } else if (e.state === 'wind') {
      e.st -= dt; e.dir = Math.atan2(dy, dx);
      if (e.st <= 0) { e.state = 'charge'; e.st = 0.55; Sound.sfx('whoosh'); }
    } else if (e.state === 'charge') {
      e.st -= dt; e.hitWall = false;
      moveBox(e, Math.cos(e.dir) * 400 * dt, Math.sin(e.dir) * 400 * dt, R);
      if (Math.random() < 0.5) puff(e.x, e.y, '#ffd9d0', 0.5);
      if (e.hitWall) { e.state = 'stun'; e.st = 0.7; addShake(3); Sound.sfx('bonk'); }
      else if (e.st <= 0) { e.state = 'idle'; e.st = rand(1.2, 2); }
    } else if (e.state === 'stun') { e.st -= dt; if (e.st <= 0) { e.state = 'idle'; e.st = rand(1, 1.8); } }
  },
  onion(e, dt, dx, dy, d) {
    if (e.state === 'idle') { strafe(e, dt, 200); e.cd -= dt; if (e.cd <= 0 && d < 480) { e.state = 'cry'; e.st = 0.5; } }
    else if (e.state === 'cry') {
      e.st -= dt;
      if (e.st <= 0) {
        const n = 8 + F.fi * 2, off = rand(TAU);
        for (let i = 0; i < n; i++) eShoot(e.x, e.y - 14, off + i / n * TAU, 150 + F.fi * 15, 'tear');
        Sound.sfx('sob'); e.state = 'idle'; e.cd = rand(2.2, 3.2);
      }
    }
  },
  broccoli(e, dt, dx, dy, d) {
    if (e.state === 'idle') { chase(e, dt); e.cd -= dt; if (e.cd <= 0 && d < 520 && los(R, e.x, e.y - 20, P.x, P.y - 14)) { e.state = 'flex'; e.st = 0.4; } }
    else if (e.state === 'flex') {
      e.st -= dt;
      if (e.st <= 0) {
        const n = F.fi >= 2 ? 5 : 3, base = Math.atan2(P.y - 14 - (e.y - 20), P.x - e.x);
        for (let i = 0; i < n; i++) eShoot(e.x, e.y - 20, base + (i - (n - 1) / 2) * 0.22, 200 + F.fi * 20, 'floret');
        Sound.sfx('eshoot'); e.state = 'idle'; e.cd = rand(1.8, 2.6);
      }
    }
  },
  // Kitchen mouse: scurries at you in a zig-zag, then pounces in a straight line when close.
  mouse(e, dt, dx, dy, d) {
    if (e.state === 'idle') {
      const see = los(R, e.x, e.y - 6, P.x, P.y - 6);
      let a = Math.atan2(dy, dx);
      if (!see) { const fd = flowDir(R, e.x, e.y); if (fd !== null) a = fd; }
      else a += Math.sin(e.t * 9 + e.wob) * 0.55;
      moveBox(e, Math.cos(a) * e.speed * dt, Math.sin(a) * e.speed * dt, R);
      e.cd -= dt;
      if (e.cd <= 0 && d < 170 && see) { e.state = 'pounce'; e.st = 0.3; e.dir = Math.atan2(dy, dx); Sound.sfx('squeak'); }
    } else if (e.state === 'pounce') {
      e.st -= dt; moveBox(e, Math.cos(e.dir) * 430 * dt, Math.sin(e.dir) * 430 * dt, R);
      if (e.st <= 0) { e.state = 'idle'; e.cd = rand(1.3, 2.3); }
    }
  },
  // Champagne bottle: keeps its distance, shakes, then pops a fast cork at you plus a ring of fizz.
  bubbly(e, dt, dx, dy, d) {
    if (e.state === 'idle') { strafe(e, dt, 260); e.cd -= dt; if (e.cd <= 0 && d < 560 && los(R, e.x, e.y - 40, P.x, P.y - 14)) { e.state = 'shake'; e.st = 0.7; Sound.sfx('fizz'); } }
    else if (e.state === 'shake') {
      e.st -= dt;
      if (e.st <= 0) {
        const sx = e.x, sy = e.y - e.r * 3.4, a = Math.atan2(P.y - 14 - sy, P.x - sx);
        eShoot(sx, sy, a, 470, 'cork');
        const n = e.elite ? 10 : 7, off = rand(TAU);
        for (let i = 0; i < n; i++) eShoot(sx, sy, off + i / n * TAU, 115, 'bubble', { life: 3.2 });
        for (let i = 0; i < 8; i++) addPart({ x: sx, y: sy, vx: rand(-80, 80), vy: rand(-180, -60), type: 'dot', size: rand(2, 3.5), life: 0.5, color: '#e8fbff' });
        Sound.sfx('cork'); e.state = 'idle'; e.cd = rand(2.2, 3.2);
      }
    }
  },
  carrot(e, dt, dx, dy, d) {
    if (e.state === 'idle') { strafe(e, dt, 300); e.cd -= dt; if (e.cd <= 0 && d < 620 && los(R, e.x, e.y - 18, P.x, P.y - 14)) { e.state = 'aim'; e.st = 0.85; } }
    else if (e.state === 'aim') {
      e.st -= dt;
      if (e.st > 0.3) e.aimA = Math.atan2(P.y - 14 - (e.y - 18), P.x - e.x);
      if (e.st <= 0) { eShoot(e.x, e.y - 18, e.aimA, 560, 'dart'); Sound.sfx('pew'); e.state = 'idle'; e.cd = rand(2.2, 3.2); }
    }
  },
};
function updateEnemies(dt) {
  const sv = P;
  for (const e of enemies) {
    P = PLAYERS.length > 1 ? nearestPlayer(e.x, e.y) : sv; // each veggie goes after the closest chef still standing
    e.t += dt; e.flash -= dt; e.hitT = (e.hitT || 0) - dt; e.popT = (e.popT || 0) - dt;
    if (e.kx || e.ky) { moveBox(e, e.kx * dt, e.ky * dt, R); const k = Math.exp(-10 * dt); e.kx *= k; e.ky *= k; if (Math.abs(e.kx) + Math.abs(e.ky) < 5) e.kx = e.ky = 0; }
    if (e.state === 'spawn') { e.st -= dt; if (e.st <= 0) { e.state = 'idle'; e.st = rand(0.3, 0.9); e.popT = 0.3; for (let i = 0; i < 6; i++) puff(e.x, e.y - e.r, '#ffffff'); } continue; }
    const dx = P.x - e.x, dy = P.y - e.y, d = Math.hypot(dx, dy) || 1;
    e.lookX = dx / d; e.lookY = dy / d;
    if (e.burnT > 0) {
      e.burnT -= dt; e.burnTick = (e.burnTick || 0) - dt;
      if (Math.random() < dt * 14) addPart({ x: e.x + rand(-e.r, e.r), y: e.y - rand(0, e.r * 2), vy: rand(-90, -40), type: 'ember', size: rand(2, 3.5), life: 0.45, color: '#ff8a2a', drag: 0.5 });
      if (e.burnTick <= 0) { e.burnTick = 0.4; damageEnemy(e, e.burnDps * 0.4, 0, 0, false, true); if (e.dead) continue; }
    }
    e.slowT = (e.slowT || 0) - dt;
    AI[e.type](e, e.slowT > 0 ? dt * 0.5 : dt, dx, dy, d);
    if (e.dead) continue;
    hurtNear(e.x, e.y - e.r, e.r * 0.8 + 9, 1, 14);
    if (e.type === 'onion' && Math.random() < dt * 4) addPart({ x: e.x + rand(-6, 6), y: e.y - 12, z: 0, vy: 20, type: 'dot', size: 2, life: 0.4, color: '#7fd0ff' });
  }
  P = sv;
  for (let i = 0; i < enemies.length; i++) for (let j = i + 1; j < enemies.length; j++) {
    const a = enemies[i], b = enemies[j], dx = b.x - a.x, dy = b.y - a.y, d = Math.hypot(dx, dy), m = a.r + b.r;
    if (d > 0 && d < m) { const push = (m - d) / 2, ux = dx / d, uy = dy / d; moveBox(a, -ux * push, -uy * push, R); moveBox(b, ux * push, uy * push, R); }
  }
  enemies = enemies.filter(e => !e.dead);
}
function damageEnemy(e, dmg, vx, vy, crit, dot) {
  if (e.dead) return;
  e.hp -= dmg; e.flash = dot ? Math.max(e.flash, 0.04) : 0.09; addUlt(dmg);
  if (!dot) {
    e.hitT = 0.12;
    const L = Math.hypot(vx, vy);
    if (L > 0) { const kb = e.type === 'cone' ? 0 : (e.type === 'broccoli' || e.type === 'burger' || e.elite) ? 90 : 170; e.kx += vx / L * kb; e.ky += vy / L * kb; }
    Sound.sfx('hit'); juice(e.x, e.y - e.r, ENEMY[e.type].juice, 3, 0.6);
  }
  if (crit) floatText(e.x + rand(-8, 8), e.y - e.r * 2 - 12, 'CRIT ' + fmtN(dmg), '#ffdf5a', 0.7, 19);
  else if (dmg >= 1 || Math.random() < 0.3) floatText(e.x + rand(-8, 8), e.y - e.r * 2 - 10, fmtN(dmg), dot ? '#ffa04a' : '#ffffff', 0.5, dot ? 12 : 14);
  if (e.hp <= 0) killEnemy(e);
}
function killEnemy(e, quiet) {
  if (e.dead) return;
  e.dead = true; stats.kills++;
  const col = ENEMY[e.type].juice;
  splatDecal(e.x, e.y - 4, e.r * 1.2, col);
  juice(e.x, e.y - e.r, col, 14, 1.1);
  chunks(e.x, e.y - e.r, ENEMY[e.type].body, 6); chunks(e.x, e.y - e.r * 1.6, ENEMY[e.type].bit, 3, 0.8);
  glowBurst(e.x, e.y - e.r);
  for (let i = 0; i < 5; i++) puff(e.x, e.y - e.r, '#ffffff', 0.8);
  addPart({ x: e.x, y: e.y - e.r, type: 'ring', size: e.r * 3, life: 0.3, color: '#ffffff' });
  if (quiet) return;
  if (e.type === 'egg') eggBoom(e);
  if (e.type === 'bubbly') { for (let i = 0; i < 12; i++) addPart({ x: e.x + rand(-10, 10), y: e.y - e.r * 2, vx: rand(-120, 120), vy: rand(-220, -40), type: 'dot', size: rand(2, 4), life: rand(0.4, 0.8), color: '#e8fbff', drag: 1 }); Sound.sfx('cork'); }
  if (e.type === 'mouse') Sound.sfx('squeak');
  if (e.type === 'pea') for (let i = 0; i < 3; i++) { const a = i / 3 * TAU + rand(0.3), m = spawnEnemy('peaMini', e.x + Math.cos(a) * 14, e.y + Math.sin(a) * 10); m.state = 'idle'; m.popT = 0.3; m.kx = Math.cos(a) * 220; m.ky = Math.sin(a) * 160; }
  if (e.elite) { dropCoins(e.x, e.y, 3); dropPower(e.x, e.y, 0.5); floatText(e.x, e.y - e.r * 2.6, 'ELITE DOWN!', '#ffdf5a', 1.1, 20); }
  Sound.sfx('splat'); addShake(2);
  if (Math.random() < 0.3) floatText(e.x, e.y - e.r * 2 - 14, pick(QUIPS.kill), '#ffdf5a', 0.7, 18);
  dropCoins(e.x, e.y, randi(1, 2));
  dropPower(e.x, e.y, e.type === 'broccoli' ? 0.2 : 0.13);
  if (Math.random() < 0.05) pickups.push({ type: 'heart', x: e.x, y: e.y, z: 0, vx: 0, vy: 0, vz: 220, t: 0, r: 6, seed: 0 });
}
/* ----- ultimates ----- */
function addUlt(v) {
  if (!P || !P.char || P.ultT > 0 || P.ultSeq || G.state !== 'play' || P.ult >= 1) return;
  P.ult = Math.min(1, P.ult + v / CHARS[P.char].ultCost);
  if (P.ult >= 1) { Sound.sfx('ready'); floatText(P.x, P.y - 92, 'ULTIMATE READY!', CHARS[P.char].col, 1.4, 20); }
}
function ultTargets() {
  const list = enemies.filter(e => !e.dead && e.state !== 'spawn').sort((a, b) => dist2(P.x, P.y, a.x, a.y) - dist2(P.x, P.y, b.x, b.y)).slice(0, 8);
  if (bossHittable()) for (let i = 0; list.length < 8 && i < 4; i++) list.push(boss);
  return list;
}
function activateUlt() {
  if (COOP.role === 'guest' && COOP.live) { coopGuestAction('ult'); return; }
  if (!P || P.ult < 1 || P.ultT > 0 || P.ultSeq || G.state !== 'play' || cine || trans || P.dead) return;
  const ch = CHARS[P.char];
  let targets = null;
  if (P.char === 'yuki') { targets = ultTargets(); if (!targets.length) { Sound.sfx('deny'); floatText(P.x, P.y - 84, 'NO TARGETS', '#d8cfe0', 0.9, 15); return; } }
  P.ult = 0;
  playerFx(P, { e: 'toast', title: ch.ult.toUpperCase(), sub: ch.name + ' · ' + ch.title, col: ch.col, dur: 1.6 });
  playerFx(P, { e: 'ult' });
  Sound.sfx('ult'); if (P === ME) hitstop = 0.06;
  addPart({ x: P.x, y: P.y, type: 'wave', size: 170, life: 0.45, color: ch.col });
  for (let i = 0; i < 16; i++) { const a = i / 16 * TAU; addPart({ x: P.x, y: P.y - 24, vx: Math.cos(a) * 240, vy: Math.sin(a) * 170, type: 'star', size: rand(4, 7), life: 0.5, color: ch.col, drag: 4 }); }
  if (P.char === 'gusto') { P.ultKind = 'pan'; P.ultT = 0.55; P.ultDur = 0.55; P.panDone = false; Sound.sfx('jump'); }
  else if (P.char === 'rosa') { P.ultKind = 'sugar'; P.ultT = 6; P.ultDur = 6; }
  else if (P.char === 'brutus') { P.ultKind = 'cleavers'; P.ultT = 7; P.ultDur = 7; }
  else if (P.char === 'yuki') P.ultSeq = { targets, i: 0, t: 0, sx: P.x, sy: P.y, fx: P.x, fy: P.y, back: false };
  else if (P.char === 'nonna') {
    P.hp = Math.min(P.maxHp, P.hp + 2); Sound.sfx('heal');
    const tx = clamp(P.x + P.facing * 46, TILE * 1.6, (RW - 1.6) * TILE), ty = clamp(P.y, TILE * 1.8, (RH - 1.3) * TILE);
    turrets.push({ x: tx, y: ty, t: 9, max: 9, cd: 0.4, recoil: 0, owner: P });
    for (let i = 0; i < 12; i++) puff(tx + rand(-24, 24), ty + rand(-10, 10), '#ffffff', 1.2);
  }
}
function updateUlt(dt) {
  const p = P;
  if (p.ultT > 0) {
    p.ultT -= dt;
    if (p.ultKind === 'pan' && !p.panDone && p.ultT <= 0.2) { p.panDone = true; panSlam(); }
    if (p.ultKind === 'cleavers') cleaverTick(dt);
    if (p.ultKind === 'sugar' && Math.random() < dt * 30) addPart({ x: p.x + rand(-16, 16), y: p.y - rand(5, 50), vx: rand(-40, 40), vy: rand(-80, -20), type: 'star', size: rand(3, 6), life: 0.6, color: pick(SPRINKLES), drag: 2 });
    if (p.ultT <= 0) { p.ultT = 0; p.ultKind = null; }
  } else addUlt(dt * 0.006 * CHARS[p.char].ultCost);
}
function panSlam() {
  const x = P.x, y = P.y, R0 = 230;
  for (const e of enemies) {
    if (e.dead || e.state === 'spawn' || dist2(x, y, e.x, e.y) > R0 * R0) continue;
    damageEnemy(e, 14 * P.dmgMul, e.x - x, e.y - y);
    const d = Math.hypot(e.x - x, e.y - y) || 1; e.kx += (e.x - x) / d * 420; e.ky += (e.y - y) / d * 420; e.slowT = Math.max(e.slowT || 0, 1.5);
  }
  if (bossHittable() && dist2(x, y, boss.x, boss.y) < (R0 + boss.r) * (R0 + boss.r)) damageBoss(boss, 30 * P.dmgMul);
  for (const pr of R.props.slice()) if (dist2(x, y, (pr.tx + 0.5) * TILE, (pr.ty + 0.5) * TILE) < R0 * R0) hitProp(pr, 99);
  ebul = ebul.filter(b => { const keep = dist2(b.x, b.y, x, y) > 330 * 330; if (!keep) puff(b.x, b.y, '#ffffff', 0.6); return keep; });
  for (let i = 0; i < 3; i++) addPart({ x, y, type: 'wave', size: 200 + i * 90, life: 0.45 + i * 0.12, color: i === 1 ? '#ffdf5a' : '#ffffff' });
  for (let i = 0; i < 28; i++) { const a = rand(TAU), s = rand(150, 420); addPart({ x, y, vx: Math.cos(a) * s, vy: Math.sin(a) * s * 0.5, type: 'puff', size: rand(8, 15), life: rand(0.4, 0.8), color: theme.dust, drag: 4 }); }
  addPart({ x, y: y - 20, type: 'flare', size: 220, life: 0.3, color: '#fff1b0' });
  splatDecal(x, y + 4, 60, 'rgba(40,20,30,0.3)');
  Sound.sfx('bigslam'); addShake(18); hitstop = 0.08;
}
function cleaverPos(i) { const a = G.t * 6 + i * TAU / 4; return [P.x + Math.cos(a) * 76, P.y - 20 + Math.sin(a) * 46, a]; }
function cleaverTick(dt) {
  for (const e of enemies) e.cleaveCd = (e.cleaveCd || 0) - dt;
  if (boss) boss.cleaveCd = (boss.cleaveCd || 0) - dt;
  for (let i = 0; i < 4; i++) {
    const [cx, cy] = cleaverPos(i);
    for (const e of enemies) if (!e.dead && e.state !== 'spawn' && e.cleaveCd <= 0 && dist2(cx, cy, e.x, e.y - e.r) < (e.r + 22) * (e.r + 22)) { e.cleaveCd = 0.2; damageEnemy(e, 2.5 * P.dmgMul, e.x - P.x, e.y - P.y); Sound.sfx('slice'); }
    if (bossHittable() && boss.cleaveCd <= 0 && dist2(cx, cy, boss.x, boss.y - boss.r) < (boss.r + 22) * (boss.r + 22)) { boss.cleaveCd = 0.2; damageBoss(boss, 2.5 * P.dmgMul); Sound.sfx('slice'); }
    for (let j = ebul.length - 1; j >= 0; j--) if (dist2(cx, cy, ebul[j].x, ebul[j].y) < 28 * 28) { puff(ebul[j].x, ebul[j].y, '#ffffff', 0.6); ebul.splice(j, 1); }
  }
}
function omakaseTick(dt) {
  const s = P.ultSeq; s.t += dt;
  P.iframes = Math.max(P.iframes, 0.3); P.moving = true; P.walkT += dt;
  addPart({ x: P.x, y: P.y, type: 'ghost', life: 0.3, size: 1, color: '#9fc0ff' });
  if (!s.back) {
    let tg = s.targets[s.i];
    while (tg && (tg === boss ? !bossHittable() : tg.dead)) { s.i++; tg = s.targets[s.i]; s.t = 0; s.fx = P.x; s.fy = P.y; }
    if (!tg) { s.back = true; s.t = 0; s.fx = P.x; s.fy = P.y; return; }
    const k = Math.min(1, s.t / 0.085), tx = tg.x, ty = tg.y + 4;
    P.x = lerp(s.fx, tx, easeOutCubic(k)); P.y = lerp(s.fy, ty, easeOutCubic(k));
    P.facing = tx >= s.fx ? 1 : -1; P.aim = P.facing > 0 ? 0 : Math.PI;
    if (k >= 1) {
      if (tg === boss) damageBoss(boss, 14 * P.dmgMul); else damageEnemy(tg, 9 * P.dmgMul, tx - s.fx, ty - s.fy);
      addPart({ x: tx, y: tg.y - (tg.r || 15), type: 'slash', size: (tg.r || 15) * 3.4, life: 0.25, rot: rand(-0.8, 0.8), color: '#ffffff' });
      Sound.sfx('slice'); addShake(4); hitstop = Math.max(hitstop, 0.03);
      s.i++; s.t = 0; s.fx = P.x; s.fy = P.y;
      if (s.i >= s.targets.length) s.back = true;
    }
  } else {
    const k = Math.min(1, s.t / 0.14);
    P.x = lerp(s.fx, s.sx, easeOutCubic(k)); P.y = lerp(s.fy, s.sy, easeOutCubic(k));
    if (k >= 1) { P.ultSeq = null; P.moving = false; P.iframes = Math.max(P.iframes, 0.5); addPart({ x: P.x, y: P.y, type: 'wave', size: 120, life: 0.35, color: '#3a6ad6' }); }
  }
}
function updateTurrets(dt) {
  for (let i = turrets.length - 1; i >= 0; i--) {
    const t = turrets[i]; t.t -= dt; t.cd -= dt; t.recoil = Math.max(0, t.recoil - dt * 6);
    if (t.t <= 0) { for (let k = 0; k < 8; k++) puff(t.x + rand(-20, 20), t.y - 10 + rand(-10, 10), '#ffffff', 1); turrets.splice(i, 1); continue; }
    if (t.cd > 0) continue;
    const tg = nearestFoe(t.x, t.y - 30, 560);
    if (!tg) { t.cd = 0.15; continue; }
    t.cd = 0.22; t.recoil = 1;
    const a = Math.atan2(tg.y - (t.y - 30), tg.x - t.x), sp = 520, o = t.owner || P;
    pbul.push({ x: t.x, y: t.y - 30, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp, r: 7, r0: 7, dmg: 1.6 * o.dmgMul, dmgMul: o.dmgMul, life: 1.3, kind: 'blob', col: '#9a5530', w: MEATBALL, pierce: 0, bounce: 0, hits: new Set(), rot: a, age: 0, owner: o });
    Sound.sfx('pop');
  }
}
function drawCleavers(c) {
  for (let i = 0; i < 4; i++) {
    const [x, y] = cleaverPos(i);
    glow(c, x, y, 34, '#ff5a5a', 0.35);
    c.save(); c.translate(x, y); c.rotate(G.t * 14 + i); drawCleaverShape(c); c.restore();
  }
}
function drawPanUlt(c) {
  const T = P.ultT;
  if (T > 0.2) { const q = (0.55 - T) / 0.35; c.save(); c.translate(P.x, P.y - 70 - q * 50); c.rotate(-P.facing * q * 1.3); c.scale(P.facing * 1.6, 1.6); drawPanShape(c); c.restore(); }
  else { c.save(); c.globalAlpha = clamp(T / 0.2, 0, 1); c.translate(P.x, P.y); c.scale(3.2, 1.3); drawPanShape(c); c.restore(); c.globalAlpha = 1; }
}
function grantPower(id) {
  const d = POWERUPS[id];
  P.pw[id] = d.dur * (P.char === 'rosa' ? 1.5 : 1); if (id === 'shield') P.shieldHits = 3;
  Sound.sfx('powerup'); if (id === 'freeze') Sound.sfx('freeze');
  playerFx(P, { e: 'toast', title: d.name.toUpperCase() + '!', sub: d.desc + '  ·  ' + d.dur + 's', col: d.col, dur: 2.2 });
  for (let i = 0; i < 16; i++) { const a = i / 16 * TAU; addPart({ x: P.x, y: P.y - 24, vx: Math.cos(a) * 220, vy: Math.sin(a) * 160, type: 'star', size: rand(4, 7), life: 0.5, color: d.col, drag: 4 }); }
  addPart({ x: P.x, y: P.y, type: 'wave', size: 130, life: 0.45, color: d.col });
}
function dropPower(x, y, chance) {
  if (Math.random() > chance) return;
  if (pickups.filter(k => k.type === 'power').length >= 2) return;
  pickups.push({ type: 'power', id: rollPower(), x, y, z: 10, vx: rand(-60, 60), vy: rand(-60, 60), vz: 300, t: 0, r: 8, seed: rand(10) });
}
function eggBoom(e) {
  const x = e.x, y = e.y - e.r, R0 = 78 * (e.elite ? 1.25 : 1);
  hurtNear(x, y, R0, 1, 14);
  for (const o of enemies) if (o !== e && !o.dead && o.state !== 'spawn' && dist2(x, y, o.x, o.y - o.r) < (R0 + o.r) * (R0 + o.r)) damageEnemy(o, 3, o.x - x, o.y - y);
  addPart({ x, y, type: 'flare', size: R0 * 1.4, life: 0.3, color: '#fff1b0' });
  addPart({ x, y: y + 12, type: 'wave', size: R0 * 1.6, life: 0.35, color: '#ffd23d' });
  juice(x, y, '#ffd23d', 14, 1.2); splatDecal(x, y + 12, 22, '#ffd23d');
  Sound.sfx('boom'); addShake(6);
}
/* ----- floor hazards: falling icicles (pantry) and flame vents (grill) ----- */
let icicles = [], vents = [], hazardT = 2;
function updateFloorHazards(dt) {
  if (!R.locked || R.type !== 'combat') return;
  hazardT -= dt;
  if (theme.key === 'pantry' && hazardT <= 0) {
    hazardT = rand(2.4, 3.8);
    const n = F.fi >= 1 ? 2 : 1;
    for (let i = 0; i < n; i++) {
      const tx = clamp(P.x + rand(-90, 90), TILE * 1.5, (RW - 1.5) * TILE), ty = clamp(P.y + rand(-70, 70), TILE * 1.8, (RH - 1.4) * TILE);
      icicles.push({ x: tx, y: ty, t: -i * 0.35, dur: 1.15 });
    }
  }
  if (theme.key === 'grill' && hazardT <= 0 && R.lights && R.lights.length) {
    hazardT = rand(2.6, 3.6);
    const near = R.lights.filter(l => dist2(l.x, l.y, P.x, P.y) < 380 * 380);
    shuffle(near).slice(0, 3).forEach(l => vents.push({ x: l.x, y: l.y, t: 0, warn: 0.9 }));
  }
  // Banquet: chandeliers crash down where you're standing (bigger and slower to fall than icicles).
  if (theme.key === 'banquet' && hazardT <= 0) {
    hazardT = rand(3.0, 4.4);
    const tx = clamp(P.x + rand(-60, 60), TILE * 2, (RW - 2) * TILE), ty = clamp(P.y + rand(-50, 50), TILE * 2.2, (RH - 1.6) * TILE);
    icicles.push({ x: tx, y: ty, t: 0, dur: 1.45, big: true });
  }
  for (let i = icicles.length - 1; i >= 0; i--) {
    const ic = icicles[i]; ic.t += dt;
    if (ic.t >= ic.dur) {
      icicles.splice(i, 1);
      hurtNear(ic.x, ic.y, ic.big ? 44 : 30, 1);
      if (ic.big) {
        for (let k = 0; k < 16; k++) addPart({ x: ic.x, y: ic.y - 8, z: 4, vx: rand(-200, 200), vy: rand(-110, 110), vz: rand(140, 320), g: 900, type: 'chunk', size: rand(2, 4), life: 0.7, color: k % 3 ? '#e8fbff' : '#ffcf5a', drag: 1.5, rot: rand(TAU), spin: rand(-12, 12) });
        addPart({ x: ic.x, y: ic.y, type: 'ring', size: 90, life: 0.3, color: '#ffcf5a' }); puff(ic.x, ic.y, '#fff4e0', 1.5);
        splatDecal(ic.x, ic.y, 20, 'rgba(255,207,90,0.45)');
        Sound.sfx('glass'); addShake(6);
      } else {
        for (let k = 0; k < 10; k++) addPart({ x: ic.x, y: ic.y - 8, z: 4, vx: rand(-140, 140), vy: rand(-80, 80), vz: rand(120, 260), g: 900, type: 'chunk', size: rand(2.5, 4.5), life: 0.6, color: '#c9f0ff', drag: 1.5, rot: rand(TAU), spin: rand(-10, 10) });
        puff(ic.x, ic.y, '#ffffff', 1.2); Sound.sfx('crack');
      }
    }
  }
  for (let i = vents.length - 1; i >= 0; i--) {
    const v = vents[i]; v.t += dt;
    if (Math.random() < dt * 20) addPart({ x: v.x + rand(-14, 14), y: v.y, vy: rand(-90, -40), type: 'ember', size: rand(2, 3.5), life: 0.5, color: '#ffb04a', drag: 0.5 });
    if (v.t >= v.warn) {
      vents.splice(i, 1);
      hazards.push({ x: v.x, y: v.y, r: 26, life: 1.3, max: 1.3 });
      addPart({ x: v.x, y: v.y - 10, type: 'flare', size: 70, life: 0.25, color: '#ffb04a' }); Sound.sfx('fwoosh');
    }
  }
}
function drawFloorHazards(c) {
  for (const ic of icicles) {
    if (ic.t < 0) continue;
    const k = ic.t / ic.dur;
    if (ic.big) {
      c.strokeStyle = 'rgba(255,190,70,0.95)'; c.lineWidth = 3; c.setLineDash([8, 6]); ell(c, ic.x, ic.y, 44, 16); c.stroke(); c.setLineDash([]);
      c.fillStyle = 'rgba(40,10,30,0.35)'; ell(c, ic.x, ic.y, 44 * k, 16 * k); c.fill();
      if (k > 0.5) {
        const fy = ic.y - (1 - (k - 0.5) / 0.5) * 360;
        c.save(); c.translate(ic.x, fy);
        c.strokeStyle = INK; c.lineWidth = 2; c.beginPath(); c.moveTo(0, -40); c.lineTo(0, -400); c.stroke();
        ell(c, 0, -14, 30, 9); fs(c, '#ffcf5a', 3);
        for (let j = -2; j <= 2; j++) { const cx = j * 12; rr(c, cx - 3, -30, 6, 14, 2); fs(c, '#fff4e0', 1.5); c.fillStyle = '#ffb04a'; ell(c, cx, -33, 2.5, 4); c.fill(); }
        c.fillStyle = 'rgba(220,245,255,0.85)'; for (let j = -2; j <= 2; j++) { c.beginPath(); c.moveTo(j * 12 - 3, -6); c.lineTo(j * 12, 6); c.lineTo(j * 12 + 3, -6); c.closePath(); c.fill(); }
        glow(c, 0, -26, 40, '#ffcf5a', 0.5);
        c.restore();
      }
      continue;
    }
    c.strokeStyle = 'rgba(80,170,230,0.9)'; c.lineWidth = 2.5; c.setLineDash([6, 5]); ell(c, ic.x, ic.y, 26, 10); c.stroke(); c.setLineDash([]);
    c.fillStyle = 'rgba(80,170,230,0.28)'; ell(c, ic.x, ic.y, 26 * k, 10 * k); c.fill();
    if (k > 0.55) {
      const fy = ic.y - (1 - (k - 0.55) / 0.45) * 320;
      c.save(); c.translate(ic.x, fy);
      c.beginPath(); c.moveTo(-8, -26); c.lineTo(8, -26); c.lineTo(0, 6); c.closePath(); sfill(c, 0, -14, 12, '#c9f0ff', 2.5);
      c.restore();
    }
  }
  for (const v of vents) {
    const k = v.t / v.warn;
    glow(c, v.x, v.y, 30 + k * 18, '#ff7a2f', 0.4 + 0.4 * Math.abs(Math.sin(v.t * 18)));
    c.strokeStyle = 'rgba(255,90,40,' + (0.5 + k * 0.5) + ')'; c.lineWidth = 3; ell(c, v.x, v.y, 26, 11); c.stroke();
  }
}
function dropCoins(x, y, n) { for (let i = 0; i < n; i++) pickups.push({ type: 'coin', x, y, z: 2, vx: rand(-130, 130), vy: rand(-130, 130), vz: rand(160, 280), t: 0, r: 6, seed: rand(10) }); }

/* ----- boss ----- */
function spawnBoss() {
  const d = BOSS_DEF[F.fi];
  const by = P.y > (CY + 0.5) * TILE ? (CY - 0.5) * TILE : (CY + 1.5) * TILE;
  boss = Object.assign({}, d, { x: (CX + 0.5) * TILE, y: by, cr: d.r * 0.8, maxHp: d.hp, state: 'drop', st: 0.7, vz: 0, t: 0, flash: 0, z: 620, queue: [], atk: null, at: 0, n: 0, sub: 0, phase2: false, look: [0, 1], aimA: 0, spin: 0, cool: 0, landT: 0, roarT: 0, dead: false, dying: false });
  cine = { kind: 'intro', t: 0, dur: 3.6 };
  banner = null;
  later(0.5, () => Sound.sfx('fall'));
}
function bossLand(b) {
  b.state = 'intro'; b.z = 0; b.landT = 0.25; b.roarT = 1.1;
  addShake(20); hitstop = 0.08; Sound.sfx('bigslam'); later(0.15, () => Sound.sfx('roar'));
  for (let i = 0; i < 26; i++) { const a = rand(TAU), s = rand(120, 380); addPart({ x: b.x, y: b.y, vx: Math.cos(a) * s, vy: Math.sin(a) * s * 0.5, type: 'puff', size: rand(8, 16), life: rand(0.5, 0.9), color: theme.dust, drag: 4 }); }
  for (let i = 0; i < 3; i++) addPart({ x: b.x, y: b.y, type: 'wave', size: 160 + i * 90, life: 0.45 + i * 0.15, color: i ? '#ffffff' : theme.accent });
  splatDecal(b.x, b.y, 46, 'rgba(40,20,30,0.35)');
  juice(b.x, b.y - b.r, b.color, 18, 1.4);
}
function updateCine(dt) {
  const b = boss, k = cine.kind;
  cine.t += dt;
  if (b) { b.t += dt; b.flash -= dt; b.landT = Math.max(0, b.landT - dt); b.roarT = Math.max(0, b.roarT - dt); const dx = P.x - b.x, dy = P.y - b.y, d = Math.hypot(dx, dy) || 1; b.look = [dx / d, dy / d]; }
  if (k === 'intro' && b) {
    if (b.state === 'drop') {
      b.st -= dt;
      if (b.st <= 0) { b.vz -= 3200 * dt; b.z = Math.max(0, b.z + b.vz * dt); if (b.z === 0) bossLand(b); }
    }
  } else if (k === 'enrage' && b) {
    b.flash = Math.floor(cine.t * 14) % 2 ? 0.05 : 0;
    if (cine.t > 0.1 && !cine.w1) { cine.w1 = true; addPart({ x: b.x, y: b.y, type: 'wave', size: 260, life: 0.5, color: '#ff4a3a' }); }
    if (cine.t > 0.45 && !cine.w2) { cine.w2 = true; addPart({ x: b.x, y: b.y, type: 'wave', size: 340, life: 0.55, color: '#ffffff' }); addShake(12); }
    if (Math.random() < dt * 30) addPart({ x: b.x + rand(-b.r, b.r), y: b.y - rand(0, b.r * 2), vy: rand(-140, -60), type: 'ember', size: rand(2, 4), life: 0.7, color: '#ff6a3a', drag: 0.5 });
  } else if (k === 'death' && b) {
    cine.boomT = (cine.boomT || 0) - dt;
    if (cine.t < 1.7 && cine.boomT <= 0) {
      cine.boomT = 0.13;
      const x = b.x + rand(-b.r, b.r), y = b.y - b.r + rand(-b.r, b.r);
      juice(x, y, b.color, 8, 0.9); addPart({ x, y, type: 'ring', size: 60, life: 0.3, color: '#ffffff' }); glowBurst(x, y);
      addShake(6); Sound.sfx(Math.random() < 0.5 ? 'boom' : 'splat'); b.flash = 0.06;
    }
    if (cine.t >= 1.7 && !b.dead) {
      b.dead = true; whiteFlash = 1; addShake(24);
      Sound.sfx('bossdie'); Sound.jingle('boss'); buzzAll([90, 50, 220]);
      for (let i = 0; i < 7; i++) splatDecal(b.x + rand(-70, 70), b.y + rand(-34, 34), rand(22, 40), b.color);
      for (let i = 0; i < 4; i++) juice(b.x, b.y - b.r, b.color, 18, 1.7);
      chunks(b.x, b.y - b.r, b.color, 16, 1.6);
      for (let i = 0; i < 3; i++) addPart({ x: b.x, y: b.y, type: 'wave', size: 220 + i * 120, life: 0.5 + i * 0.15, color: i === 1 ? theme.accent : '#ffffff' });
      for (let i = 0; i < 50; i++) addPart({ x: b.x + rand(-60, 60), y: b.y - b.r * 2, z: rand(20, 80), vx: rand(-260, 260), vy: rand(-200, 120), vz: rand(200, 520), g: 700, type: 'confetti', size: rand(4, 7), life: rand(1.4, 2.4), color: pick(['#ffdf5a', '#ef4b3f', '#8fdcc8', '#ffffff', '#ff8ad8']), drag: 1.2 });
      dropCoins(b.x, b.y, 15);
      floatText(b.x, b.y - b.r * 2.4, 'BOSS COOKED!', '#ffdf5a', 2, 34);
    }
  }
  updateFX(dt); updateCamera(dt);
  if (cine.t >= cine.dur) {
    const done = cine.kind; cine = null;
    if (done === 'intro' && b) { b.state = 'idle'; b.st = 0.5; }
    else if (done === 'enrage' && b) {
      b.state = 'idle'; b.st = 0.3; b.flash = 0; b.recent = 0;
      for (let i = 0; i < 2 + F.fi; i++) { const [x, y] = randomFloorSpot(R, P.x, P.y, 200); spawnEnemy(pick(FLOOR_POOL[F.fi].filter(t => t !== 'cone')), x, y); }
      Sound.sfx('summon');
    }
    else if (done === 'death') afterBoss();
  }
}
function glowBurst(x, y) { addPart({ x, y, type: 'flare', size: 70, life: 0.25, color: '#fff1b0' }); }
function chunks(x, y, col, n, power = 1) {
  for (let i = 0; i < n; i++) { const a = rand(TAU), s = rand(80, 260) * power; addPart({ x, y, z: rand(4, 20), vx: Math.cos(a) * s, vy: Math.sin(a) * s * 0.6, vz: rand(160, 380) * power, g: 950, type: 'chunk', size: rand(3.5, 6.5) * Math.min(1.6, power), life: rand(0.7, 1.1), color: col, drag: 1.4, rot: rand(TAU), spin: rand(-12, 12) }); }
}
function startAttack(b) {
  if (!b.queue.length) b.queue = shuffle(BOSS_DEF[F.fi].attacks.slice());
  let a = b.queue.pop();
  if (a === 'summon' && enemies.length >= 3) a = 'aimed';
  if (a === 'mice' && enemies.length >= 4) a = 'swiss';
  if (a === 'roll') b.roarT = Math.max(b.roarT, 0.55);
  b.atk = a; b.at = 0; b.n = 0; b.sub = 0; b.cool = 0; b.state = 'attack';
}
function endAttack(b, rest = 0.9) { b.state = 'idle'; b.st = rest * (b.phase2 ? 0.45 : 1); b.atk = null; b.z = 0; }
function bossShootPoint(b) { return [b.x, b.y - b.r - b.z]; }
function runAttack(b, dt) {
  const P2 = b.phase2, kind = b.bullet; b.at += dt;
  const [sx, sy] = bossShootPoint(b);
  const aimAt = () => Math.atan2(P.y - 14 - sy, P.x - sx);
  switch (b.atk) {
    case 'spiral': case 'spiral2': {
      b.cool -= dt;
      if (b.cool <= 0) {
        b.cool = P2 ? 0.07 : 0.09;
        const arms = P2 ? 3 : 2;
        for (let i = 0; i < arms; i++) {
          eShoot(sx, sy, b.spin + i * TAU / arms, 165, kind);
          if (b.atk === 'spiral2') eShoot(sx, sy, -b.spin + i * TAU / arms + 0.4, 145, kind);
        }
        b.spin += 0.23; if (b.n++ % 3 === 0) Sound.sfx('eshoot');
      }
      if (b.at > 2.6) endAttack(b);
      break;
    }
    case 'ring':
      if (b.n < (P2 ? 4 : 3) && b.at > 0.3 + b.n * 0.5) {
        const n = P2 ? 20 : 16, off = b.n * (Math.PI / n);
        for (let i = 0; i < n; i++) eShoot(sx, sy, off + i * TAU / n, 160, kind);
        b.n++; b.landT = 0.15; Sound.sfx('eshoot');
      }
      if (b.at > 2.3) endAttack(b);
      break;
    case 'aimed':
      if (b.n < (P2 ? 4 : 3) && b.at > 0.35 + b.n * 0.45) {
        const base = aimAt(), k = P2 ? 7 : 5;
        for (let i = 0; i < k; i++) eShoot(sx, sy, base + (i - (k - 1) / 2) * 0.16, 240, b.kind === 'sundae' ? 'scoop' : kind);
        b.n++; Sound.sfx('eshoot');
      }
      if (b.at > 2.1) endAttack(b);
      break;
    case 'summon':
      if (b.n === 0) {
        b.n = 1;
        for (let i = 0; i < (P2 ? 3 : 2); i++) { const [x, y] = randomFloorSpot(R, P.x, P.y, 200); spawnEnemy(pick(FLOOR_POOL[F.fi]), x, y); }
        Sound.sfx('summon');
      }
      if (b.at > 1.0) endAttack(b, 1.2);
      break;
    case 'slam': {
      if (b.sub === 0) {
        b.sub = 1; b.sx = b.x; b.sy = b.y;
        let tx = clamp(P.x, TILE * 2.5, (RW - 2.5) * TILE), ty = clamp(P.y, TILE * 2.5, (RH - 2) * TILE);
        if (!boxFree(R, tx, ty, b.cr)) { tx = (CX + 0.5) * TILE; ty = (CY + 0.5) * TILE; }
        b.tx = tx; b.ty = ty; Sound.sfx('jump');
      }
      const T1 = 0.75;
      if (b.at < T1) {
        const k = b.at / T1;
        b.x = lerp(b.sx, b.tx, easeOutCubic(k)); b.y = lerp(b.sy, b.ty, easeOutCubic(k)); b.z = Math.sin(k * Math.PI) * 170;
      } else if (b.sub === 1) {
        b.sub = 2; b.z = 0; b.x = b.tx; b.y = b.ty; b.landT = 0.25;
        Sound.sfx('slam'); addShake(14);
        const n = P2 ? 26 : 20;
        for (let i = 0; i < n; i++) eShoot(b.x, b.y - 16, i * TAU / n, 190, kind);
        for (let i = 0; i < 12; i++) puff(b.x + rand(-60, 60), b.y + rand(-14, 14), theme.dust, 1.6);
        addPart({ x: b.x, y: b.y, type: 'ring', size: 160, life: 0.4, color: '#ffffff' });
        hurtNear(b.x, b.y, b.r + 34, 2);
        splatDecal(b.x, b.y, 30, 'rgba(60,40,40,0.5)');
      } else if (b.at > T1 + 0.6) {
        if (P2 && b.n < 1) { b.n++; b.at = 0; b.sub = 0; } else endAttack(b);
      }
      break;
    }
    case 'mortar':
      if (b.n < (P2 ? 7 : 5) && b.at > 0.2 + b.n * 0.35) {
        const tx = clamp(P.x + (b.n ? rand(-70, 70) : 0), TILE * 1.5, (RW - 1.5) * TILE), ty = clamp(P.y + (b.n ? rand(-60, 60) : 0), TILE * 1.5, (RH - 1.5) * TILE);
        const fondue = b.kind === 'fromage';
        mortars.push({ sx, sy, tx, ty, t: 0, dur: 1.0, col: fondue ? '#ffd23d' : '#ffa6c4', drip: fondue ? 'crumb' : 'drip' }); b.n++; Sound.sfx('pop');
      }
      if (b.at > 3.0) endAttack(b);
      break;
    case 'dash': {
      if (b.sub === 0) {
        if (b.at < 0.4) b.aimA = Math.atan2(P.y - b.y, P.x - b.x);
        if (b.at > (P2 ? 0.45 : 0.65)) { b.sub = 1; b.at = 0; b.trailT = 0; Sound.sfx('whoosh'); }
      } else {
        b.hitWall = false;
        moveBox(b, Math.cos(b.aimA) * 620 * dt, Math.sin(b.aimA) * 620 * dt, R);
        b.trailT -= dt;
        if (b.trailT <= 0) { hazards.push({ x: b.x, y: b.y, r: 24, life: 3.2, max: 3.2 }); b.trailT = 0.06; }
        if (b.hitWall || b.at > 1.2) {
          addShake(8); Sound.sfx('slam');
          if (P2) for (let i = 0; i < 10; i++) eShoot(sx, sy, i * TAU / 10, 170, 'fire');
          b.n++;
          if (b.n < (P2 ? 4 : 3)) { b.sub = 0; b.at = 0; } else endAttack(b, 1.1);
        }
      }
      break;
    }
    case 'split':
      if (b.n < (P2 ? 5 : 3) && b.at > 0.3 + b.n * 0.4) { eShoot(sx, sy, aimAt() + rand(-0.35, 0.35), 200, 'bomb', { life: 0.85, split: 8 }); b.n++; Sound.sfx('pop'); }
      if (b.at > 2.4) endAttack(b);
      break;
    // Le Grand Fromage rolls like a runaway wheel, bouncing off the walls (nudging toward you on each bounce)
    // and spraying cheese crumbs at every impact.
    case 'roll': {
      if (b.sub === 0) {
        if (b.at < 0.5) b.aimA = Math.atan2(P.y - b.y, P.x - b.x);
        b.rollSpin = (b.rollSpin || 0) + dt * 10 * Math.min(1, b.at / 0.6) * (Math.cos(b.aimA) < 0 ? -1 : 1);
        if (Math.random() < dt * 25) puff(b.x + rand(-b.r, b.r), b.y, theme.dust, 0.6);
        if (b.at > (P2 ? 0.5 : 0.7)) { b.sub = 1; b.at = 0; b.bounces = 0; Sound.sfx('whoosh'); }
      } else {
        const sp = P2 ? 560 : 470, mx = Math.cos(b.aimA) * sp * dt, my = Math.sin(b.aimA) * sp * dt, ox = b.x, oy = b.y;
        b.hitWall = false; moveBox(b, mx, my, R);
        b.rollSpin = (b.rollSpin || 0) + dt * sp / b.r * (Math.cos(b.aimA) < 0 ? -1 : 1);
        b.bounceCd = Math.max(0, (b.bounceCd || 0) - dt);
        if (Math.random() < dt * 22) puff(b.x - Math.cos(b.aimA) * b.r, b.y, theme.dust, 0.7);
        if (b.hitWall) {
          const hx = Math.abs(b.x - (ox + mx)) > 0.5, hy = Math.abs(b.y - (oy + my)) > 0.5;
          if (hx) b.aimA = Math.PI - b.aimA;
          if (hy) b.aimA = -b.aimA;
          // steer a little toward the chef, but never back into the wall just hit
          let diff = Math.atan2(P.y - b.y, P.x - b.x) - b.aimA;
          diff = Math.atan2(Math.sin(diff), Math.cos(diff));
          const na = b.aimA + clamp(diff, -0.6, 0.6) * 0.5;
          const keepX = !hx || Math.sign(Math.cos(na)) === Math.sign(Math.cos(b.aimA)), keepY = !hy || Math.sign(Math.sin(na)) === Math.sign(Math.sin(b.aimA));
          if (keepX && keepY) b.aimA = na;
          // a glancing scrape along a wall shouldn't count as several bounces
          if (b.bounceCd > 0) break;
          b.bounceCd = 0.3;
          b.bounces++; b.landT = 0.2; addShake(9); Sound.sfx('slam');
          const n = P2 ? 12 : 8, off = rand(TAU);
          for (let i = 0; i < n; i++) eShoot(b.x, b.y - b.r, off + i * TAU / n, 150, 'crumb');
          if (b.bounces >= (P2 ? 5 : 3)) endAttack(b, 1.0);
        }
        if (b.atk === 'roll' && b.at > 4.5) endAttack(b, 1.0);
      }
      break;
    }
    // Rings of cheese wedges with "holes" in them: slip through a gap.
    case 'swiss':
      if (b.n < (P2 ? 4 : 3) && b.at > 0.3 + b.n * 0.6) {
        const gaps = P2 ? 3 : 4, n = P2 ? 27 : 28, seg = n / gaps, off = rand(TAU);
        for (let i = 0; i < n; i++) if (i % seg >= 3) eShoot(sx, sy, off + i * TAU / n, 150, kind);
        b.n++; b.landT = 0.15; Sound.sfx('eshoot');
      }
      if (b.at > 2.8) endAttack(b);
      break;
    // "Mes souris!" - mice pour in from the edges of the room.
    case 'mice':
      if (b.n === 0) {
        b.n = 1;
        const cnt = P2 ? 6 : 4;
        for (let i = 0; i < cnt; i++) { const [x, y] = randomFloorSpot(R, P.x, P.y, 240); spawnEnemy('mouse', x, y); }
        floatText(b.x, b.y - b.r * 2.8, 'MES SOURIS!', '#ffcf5a', 1.2, 22);
        Sound.sfx('summon'); later(0.25, () => Sound.sfx('squeak'));
      }
      if (b.at > 1.0) endAttack(b, 1.1);
      break;
    default: endAttack(b);
  }
}
function updateBoss(dt) {
  const b = boss; if (!b || b.dead || b.dying) return;
  b.t += dt; b.flash -= dt; b.landT = Math.max(0, b.landT - dt); b.roarT = Math.max(0, b.roarT - dt);
  b.recent = (b.recent || 0) * Math.exp(-dt); b.resistT = Math.max(0, (b.resistT || 0) - dt);
  const dx = P.x - b.x, dy = P.y - b.y, d = Math.hypot(dx, dy) || 1;
  b.look = [dx / d, dy / d];
  // after a roll, the cheese wheel settles back upright
  if (b.rollSpin && b.atk !== 'roll') { const up = Math.round(b.rollSpin / TAU) * TAU; b.rollSpin += (up - b.rollSpin) * Math.min(1, dt * 7); if (Math.abs(up - b.rollSpin) < 0.01) b.rollSpin = 0; }
  if (b.burnT > 0) {
    b.burnT -= dt; b.burnTick = (b.burnTick || 0) - dt;
    if (Math.random() < dt * 14) addPart({ x: b.x + rand(-b.r, b.r), y: b.y - b.z - rand(0, b.r * 2), vy: rand(-90, -40), type: 'ember', size: rand(2, 4), life: 0.5, color: '#ff8a2a', drag: 0.5 });
    if (b.burnTick <= 0) { b.burnTick = 0.4; damageBoss(b, b.burnDps * 0.4, false, true); if (b.dying) return; }
  }
  if (!b.phase2 && b.hp < b.maxHp * 0.5) {
    b.phase2 = true; b.roarT = 1.2; b.z = 0; b.atk = null; b.state = 'idle';
    ebul.length = 0; mortars.length = 0; pbul.length = 0;
    Sound.sfx('roar'); Sound.bossPhase2(); addShake(14); whiteFlash = 0.5;
    cine = { kind: 'enrage', t: 0, dur: 1.6 };
    return;
  }
  if (b.phase2 && Math.random() < dt * 10) addPart({ x: b.x + rand(-b.r, b.r), y: b.y - b.z - rand(0, b.r * 2), vy: rand(-110, -50), type: 'ember', size: rand(2, 3.5), life: 0.6, color: '#ff6a3a', drag: 0.5 });
  if (b.state === 'intro') { b.st -= dt; if (b.st <= 0) { b.state = 'idle'; b.st = 0.8; } }
  else if (b.state === 'idle') {
    b.st -= dt;
    const s = d > 220 ? 1 : -0.6;
    moveBox(b, dx / d * b.speed * s * dt, dy / d * b.speed * s * dt, R);
    if (b.st <= 0) startAttack(b);
  } else runAttack(b, dt * (b.phase2 ? 1.15 : 1));
  if (b.z < 20 && b.state !== 'intro') hurtNear(b.x, b.y - b.r, b.r * 0.85 + 8, 2, 14);
}
// Boss armor: a boss can lose only about 5.5% of its max health per second, however strong the build.
// Damage above that rate is scaled down, and phase 1 cannot be skipped (health stops at the halfway mark).
const BOSS_DPS_CAP = 0.055;
function damageBoss(b, dmg, crit, dot) {
  if (b.dead || b.dying) return;
  const cap = b.maxHp * BOSS_DPS_CAP;
  b.recent = (b.recent || 0) + dmg;
  const mult = b.recent > cap ? cap / b.recent : 1;
  let eff = dmg * mult;
  if (!b.phase2 && b.hp - eff < b.maxHp * 0.5) eff = Math.max(0, b.hp - b.maxHp * 0.5 + 0.01);
  if (mult < 0.6) b.resistT = 1.2;
  b.hp -= eff; b.flash = dot ? Math.max(b.flash, 0.03) : 0.07; addUlt(eff);
  if (!dot) Sound.sfx(mult < 0.6 ? 'tink' : 'hit');
  const col = mult < 0.6 ? '#b9c4d0' : dot ? '#ffa04a' : '#ffffff';
  if (crit) floatText(b.x + rand(-20, 20), b.y - b.r * 2.3, 'CRIT ' + fmtN(eff), '#ffdf5a', 0.7, 20);
  else if (eff >= 1 || Math.random() < 0.3) floatText(b.x + rand(-20, 20), b.y - b.r * 2.3, fmtN(eff), col, 0.5, mult < 0.6 ? 13 : 15);
  if (b.hp <= 0) killBoss(b);
}
function killBoss(b) {
  if (b.dying) return;
  b.dying = true; b.hp = 0; b.z = 0; b.atk = null; b.roarT = 1.7; stats.bosses++;
  // clear in place: this can run in the middle of the bullet loop
  ebul.length = 0; mortars.length = 0; hazards.length = 0; pbul.length = 0;
  enemies.forEach(e => killEnemy(e, true)); enemies.length = 0;
  Sound.stop(); Sound.sfx('roar'); hitstop = 0.12;
  cine = { kind: 'death', t: 0, dur: 3.0 };
}
function afterBoss() {
  R.cleared = true; R.locked = false;
  reviveAll();
  if (F.fi >= THEMES.length - 1) later(0.6, victory);
  else {
    later(1.6, () => Sound.play(theme.song));
    checkUnlocks(false, true);
    const room = R;
    later(0.4, () => {
      room.cloche = { x: (CX + 0.5) * TILE, y: (CY + 0.5) * TILE, open: false, t: 0 };
      room.chest = { x: (CX - 2.5) * TILE, y: (CY + 0.5) * TILE + 14, open: false, t: 0, tier: 'boss' };
      Sound.sfx('chest');
      for (let i = 0; i < 12; i++) puff((CX + 0.5) * TILE + rand(-40, 40), (CY + 0.5) * TILE + rand(-14, 14), '#ffffff', 1.4);
      for (let i = 0; i < 10; i++) puff(room.chest.x + rand(-30, 30), room.chest.y - 10 + rand(-10, 10), '#ffdf5a', 1.2);
    });
  }
}

/* ----- projectiles & pickups ----- */
const bossHittable = () => !!(boss && !boss.dead && !boss.dying && boss.z < 30 && boss.state !== 'intro' && boss.state !== 'drop');
function nearestFoe(x, y, maxD) {
  let best = null, bd = maxD * maxD;
  for (const e of enemies) { if (e.dead || e.state === 'spawn') continue; const d = dist2(x, y, e.x, e.y - e.r); if (d < bd) { bd = d; best = { x: e.x, y: e.y - e.r }; } }
  if (bossHittable()) { const d = dist2(x, y, boss.x, boss.y - boss.r); if (d < bd) best = { x: boss.x, y: boss.y - boss.r }; }
  return best;
}
function updatePBullets(dt) {
  const sv = P;
  for (let i = pbul.length - 1; i >= 0; i--) {
    const b = pbul[i];
    if (!b) continue;
    P = b.owner || sv; // boomerangs return to, and ultimate charge goes to, whoever fired
    const w = b.w;
    b.age += dt;
    if (w.homing) {
      const tg = nearestFoe(b.x, b.y, 380);
      if (tg) {
        const cur = Math.atan2(b.vy, b.vx), s = Math.hypot(b.vx, b.vy);
        let da = Math.atan2(tg.y - b.y, tg.x - b.x) - cur; da = Math.atan2(Math.sin(da), Math.cos(da));
        const na = cur + clamp(da, -w.homing * dt, w.homing * dt); b.vx = Math.cos(na) * s; b.vy = Math.sin(na) * s;
      }
    }
    if (w.boomerang) {
      if (!b.ret && b.age > w.life * 0.5) { b.ret = true; b.hits.clear(); }
      if (b.ret) {
        const hx = P.x, hy = P.y - 18, a = Math.atan2(hy - b.y, hx - b.x), s = Math.min(950, Math.hypot(b.vx, b.vy) + 1400 * dt);
        b.vx = Math.cos(a) * s; b.vy = Math.sin(a) * s;
        if (dist2(b.x, b.y, hx, hy) < 28 * 28 || b.age > 3) { pbul.splice(i, 1); continue; }
      }
    }
    if (w.vortex) { const f = Math.exp(-2.2 * dt); b.vx *= f; b.vy *= f; vortexTick(b, dt); }
    if (b.kind === 'flame') b.r = b.r0 * (1 + b.age * 3);
    const ox = b.x, oy = b.y;
    b.x += b.vx * dt; b.y += b.vy * dt; b.rot += dt * (b.kind === 'wheel' ? 14 : 10);
    if (!b.ret) b.life -= dt;
    let dead = b.life <= 0;
    const tx = Math.floor(b.x / TILE), ty = Math.floor(b.y / TILE);
    if (!dead && !b.ret && solidAt(R, tx, ty)) {
      const pr = R.props.find(q => q.tx === tx && q.ty === ty);
      if (pr) hitProp(pr, Math.max(1, b.dmg));
      if (w.vortex) { b.x = ox; b.y = oy; b.vx = b.vy = 0; }
      else if (b.bounce > 0 && !pr) {
        b.bounce--;
        if (solidAt(R, Math.floor(b.x / TILE), Math.floor(oy / TILE))) b.vx = -b.vx;
        if (solidAt(R, Math.floor(ox / TILE), Math.floor(b.y / TILE))) b.vy = -b.vy;
        b.x = ox; b.y = oy; Sound.sfx('bonk');
      } else if (w.boomerang) { b.ret = true; b.hits.clear(); b.x = ox; b.y = oy; }
      else {
        dead = true;
        if (b.kind !== 'flame') { juice(ox, oy, b.kind === 'blob' ? b.col : '#dddddd', 3, 0.4); if (b.kind === 'blob') splatDecal(ox, oy + 16, 5, b.col); }
      }
    }
    if (!dead) {
      for (const e of enemies) {
        if (e.state === 'spawn' || e.dead || b.hits.has(e)) continue;
        if (dist2(b.x, b.y, e.x, e.y - e.r) < (e.r + b.r) * (e.r + b.r)) {
          b.hits.add(e); bulletHit(b, e, false);
          if (b.pierce-- <= 0) { dead = true; break; }
        }
      }
    }
    if (!dead && bossHittable() && !b.hits.has(boss) && dist2(b.x, b.y, boss.x, boss.y - boss.r) < (boss.r * 0.9 + b.r) ** 2) {
      b.hits.add(boss); bulletHit(b, boss, true); juice(b.x, b.y, boss.color, 3, 0.5);
      if (b.pierce-- <= 0) dead = true;
    }
    if (dead) { pbul.splice(i, 1); bulletEnd(b); }
  }
  P = sv;
}
function bulletHit(b, t, isBoss) {
  const w = b.w;
  let dmg = b.dmg, crit = false;
  if (w.crit && Math.random() < w.crit) { dmg *= 2; crit = true; }
  if (dmg > 0) { if (isBoss) damageBoss(t, dmg, crit); else damageEnemy(t, dmg, b.vx, b.vy, crit); }
  if (w.burn) { t.burnT = w.burn.t; t.burnDps = Math.max(t.burnDps || 0, w.burn.dps * b.dmgMul); }
  if (w.slow && !isBoss) t.slowT = Math.max(t.slowT || 0, w.slow);
  if (w.chain) chainZap(t, b.dmg * w.chain.mul, w.chain.n, w.chain.r);
}
function bulletEnd(b) {
  const w = b.w;
  if (w.explode) explodeAt(b.x, b.y, w.explode.r, w.explode.dmg * b.dmgMul, b.col);
  if (w.split) {
    const s = w.split, sd = w.splitDef || (w.splitDef = { kind: s.kind, col: s.col, r: s.r, life: s.life });
    for (let k = 0; k < s.n; k++) {
      const a = k / s.n * TAU + rand(-0.2, 0.2), sp = s.speed * rand(0.85, 1.1);
      pbul.push({ x: b.x, y: b.y, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp, r: s.r, r0: s.r, dmg: s.dmg * b.dmgMul, dmgMul: b.dmgMul, life: s.life * rand(0.8, 1.1), kind: s.kind, col: s.col, w: sd, pierce: 0, bounce: 0, hits: new Set(b.hits), rot: a, age: 0, owner: b.owner });
    }
    if (!w.explode) Sound.sfx('pop');
  }
}
function explodeAt(x, y, r, dmg, col) {
  for (const e of enemies) if (!e.dead && e.state !== 'spawn' && dist2(x, y, e.x, e.y - e.r) < (r + e.r) * (r + e.r)) damageEnemy(e, dmg, e.x - x, e.y - y);
  if (bossHittable() && dist2(x, y, boss.x, boss.y - boss.r) < (r + boss.r) * (r + boss.r)) damageBoss(boss, dmg);
  for (const pr of R.props.slice()) if (dist2(x, y, (pr.tx + 0.5) * TILE, (pr.ty + 0.5) * TILE) < r * r) hitProp(pr, dmg);
  addPart({ x, y, type: 'flare', size: r * 1.3, life: 0.3, color: '#fff1b0' });
  addPart({ x, y: y + 12, type: 'wave', size: r * 1.5, life: 0.35, color: col });
  for (let i = 0; i < 8; i++) puff(x + rand(-r, r) * 0.5, y + rand(-r, r) * 0.4, '#ffffff', 1.3);
  juice(x, y, col, 10, 1.1);
  splatDecal(x, y + 12, r * 0.35, col);
  Sound.sfx('boom'); addShake(5);
}
function chainZap(from, dmg, n, r) {
  let cur = from; const done = new Set([from]);
  for (let k = 0; k < n; k++) {
    let best = null, bd = r * r;
    const cy = cur.y - (cur.r || 0);
    for (const e of enemies) { if (e.dead || e.state === 'spawn' || done.has(e)) continue; const d = dist2(cur.x, cy, e.x, e.y - e.r); if (d < bd) { bd = d; best = e; } }
    if (bossHittable() && !done.has(boss)) { const d = dist2(cur.x, cy, boss.x, boss.y - boss.r); if (d < bd) best = boss; }
    if (!best) break;
    addPart({ type: 'bolt', x: cur.x, y: cy, x2: best.x, y2: best.y - best.r, life: 0.18, color: '#9ff0ff' });
    done.add(best);
    if (best === boss) damageBoss(boss, dmg); else damageEnemy(best, dmg, best.x - cur.x, best.y - cur.y);
    cur = best;
  }
  if (done.size > 1) Sound.sfx('zap');
}
function vortexTick(b, dt) {
  const v = b.w.vortex;
  for (const e of enemies) {
    if (e.dead || e.state === 'spawn') continue;
    const dx = b.x - e.x, dy = b.y - (e.y - e.r), d = Math.hypot(dx, dy);
    if (d < v.r && d > 6) moveBox(e, dx / d * v.pull * dt, dy / d * v.pull * dt, R);
  }
  b.tickT = (b.tickT || 0) - dt;
  if (b.tickT <= 0) {
    b.tickT = v.tick;
    const rr2 = (v.r * 0.55) * (v.r * 0.55);
    for (const e of enemies) if (!e.dead && e.state !== 'spawn' && dist2(b.x, b.y, e.x, e.y - e.r) < rr2) damageEnemy(e, v.dmg * b.dmgMul, 0, 0, false, true);
    if (bossHittable() && dist2(b.x, b.y, boss.x, boss.y - boss.r) < (v.r * 0.55 + boss.r * 0.5) ** 2) damageBoss(boss, v.dmg * b.dmgMul, false, true);
  }
  if (Math.random() < dt * 40) { const a = rand(TAU), rd = rand(40, v.r); addPart({ x: b.x + Math.cos(a) * rd, y: b.y + Math.sin(a) * rd * 0.6, vx: -Math.cos(a) * 120 - Math.sin(a) * 90, vy: -Math.sin(a) * 80 + Math.cos(a) * 60, type: 'dot', size: rand(2, 3.5), life: 0.4, color: pick(['#b48cff', '#e0c8ff', '#ffffff']), drag: 0 }); }
}
function hitProp(pr, dmg) {
  pr.hp -= dmg; pr.flash = 0.1; Sound.sfx('hit');
  if (pr.hp <= 0) {
    R.tiles[pr.ty * RW + pr.tx] = T_FLOOR;
    R.props.splice(R.props.indexOf(pr), 1);
    const x = (pr.tx + 0.5) * TILE, y = (pr.ty + 0.7) * TILE;
    Sound.sfx('breakit');
    if (pr.kind === 'sack') { for (let i = 0; i < 12; i++) puff(x + rand(-16, 16), y - 16 + rand(-10, 10), '#ffffff', 1.5); splatDecal(x, y, 18, 'rgba(255,255,255,0.8)'); }
    else { juice(x, y - 16, '#a86d36', 10, 1); juice(x, y - 16, '#ef4b3f', 4, 0.8); splatDecal(x, y, 14, 'rgba(120,70,30,0.45)'); }
    if (Math.random() < 0.4) dropCoins(x, y, randi(1, 2));
    dropPower(x, y, 0.06);
    computeFlow(R, P.x, P.y);
  }
}
function updateEBullets(dt) {
  for (let i = ebul.length - 1; i >= 0; i--) {
    const b = ebul[i];
    if (!b) continue;
    b.x += b.vx * dt; b.y += b.vy * dt; b.life -= dt; b.rot += dt * (b.spin || 0);
    let dead = b.life <= 0;
    if (!dead && solidAt(R, Math.floor(b.x / TILE), Math.floor(b.y / TILE))) { dead = true; puff(b.x, b.y, '#ffffff', 0.5); }
    if (!dead) for (const pl of PLAYERS) if (!pl.dead && dist2(b.x, b.y, pl.x, pl.y - 14) < (b.r + 8) * (b.r + 8) && withPlayer(pl, () => hurtPlayer(1, b.x, b.y))) { dead = true; break; }
    if (dead) {
      if (b.split) { for (let k = 0; k < b.split; k++) eShoot(b.x, b.y, k / b.split * TAU, 170, 'fire'); Sound.sfx('pop'); addPart({ x: b.x, y: b.y, type: 'ring', size: 60, life: 0.3, color: '#ffb04a' }); }
      ebul.splice(i, 1);
    }
  }
}
function updateMortars(dt) {
  for (let i = mortars.length - 1; i >= 0; i--) {
    const m = mortars[i]; m.t += dt;
    if (m.t >= m.dur) {
      mortars.splice(i, 1);
      const mc = m.col || '#ffa6c4';
      for (let k = 0; k < 8; k++) eShoot(m.tx, m.ty - 8, k / 8 * TAU + 0.2, 140, m.drip || 'drip');
      splatDecal(m.tx, m.ty, 22, mc); juice(m.tx, m.ty, mc, 10, 1); Sound.sfx('splat'); addShake(4);
      hurtNear(m.tx, m.ty, 44, 1);
    }
  }
}
function updateHazards(dt) {
  for (let i = hazards.length - 1; i >= 0; i--) {
    const h = hazards[i]; h.life -= dt;
    if (h.life <= 0) { hazards.splice(i, 1); continue; }
    if (Math.random() < dt * 3) addPart({ x: h.x + rand(-10, 10), y: h.y, vy: -30, type: 'ember', size: rand(2, 3.5), life: 0.6, color: '#ffb04a', drag: 0.5 });
    if (h.life < h.max - 0.25) hurtNear(h.x, h.y, h.r * 0.8 + 6, 1);
  }
}
function updatePickups(dt) {
  const sv = P;
  for (let i = pickups.length - 1; i >= 0; i--) {
    const k = pickups[i]; k.t += dt;
    if (PLAYERS.length > 1) P = nearestPlayer(k.x, k.y); // whoever is closest collects it
    if (k.vz || k.z > 0) { k.vz -= 900 * dt; k.z += k.vz * dt; if (k.z <= 0) { k.z = 0; k.vz = Math.abs(k.vz) > 90 ? -k.vz * 0.45 : 0; } }
    moveBox(k, k.vx * dt, k.vy * dt, R);
    const fr = Math.exp(-4 * dt); k.vx *= fr; k.vy *= fr;
    const d = Math.hypot(P.x - k.x, P.y - k.y);
    if (k.type === 'power') {
      if (k.t > 12) { pickups.splice(i, 1); for (let j = 0; j < 5; j++) puff(k.x, k.y - 14, '#ffffff', 0.8); continue; }
      if (k.t > 0.5 && d < 30) { pickups.splice(i, 1); grantPower(k.id); }
      continue;
    }
    if (k.type === 'coin') {
      const mag = pw('magnet');
      if (k.t > 0.45 && (d < 110 || mag)) { const f = Math.min(1, dt * (mag ? 5 : 9)); k.x += (P.x - k.x) * f; k.y += (P.y - k.y) * f; }
      if (k.t > 0.45 && d < 20) { pickups.splice(i, 1); stats.coins += mag ? 2 : 1; stats.tipsEarned += mag ? 2 : 1; coinPop = 0.25; Sound.sfx('coin'); addPart({ x: k.x, y: k.y - 10, type: 'star', size: 6, life: 0.3, color: '#ffdf5a' }); }
    } else if (k.type === 'heart') {
      if (k.t > 0.4 && d < 24 && P.hp < P.maxHp) { pickups.splice(i, 1); P.hp = Math.min(P.maxHp, P.hp + 2); Sound.sfx('heal'); floatText(P.x, P.y - 80, 'YUM!', '#ff8a9a', 0.9, 20); }
    } else if (k.type === 'item') {
      if (k.t > 0.5 && d < 28 && P.belt.length < BELT_MAX) { pickups.splice(i, 1); P.belt.push(k.id); Sound.sfx('equip'); const inf = itemInfo(k.id); floatText(P.x, P.y - 84, '+ ' + inf.name, inf.col, 1.2, 15); }
    }
  }
  P = sv;
}
const anyPw = id => PLAYERS.some(p => p.pw && p.pw[id] > 0);
function selectWeapon(idx) { if (COOP.role === 'guest' && COOP.live) { coopGuestAction('wi', idx); return; } P.wi = idx; Sound.sfx('swap'); }
// The boss focuses one chef at a time, re-picking every few seconds (and right away if that chef goes down).
function bossTarget(dt) {
  if (!boss || PLAYERS.length < 2) return P;
  boss.tgtT = (boss.tgtT || 0) - dt;
  if (!boss.tgt || boss.tgt.dead || boss.tgtT <= 0) {
    const alive = PLAYERS.filter(p => !p.dead);
    boss.tgt = alive.length ? (Math.random() < 0.65 ? nearestPlayer(boss.x, boss.y) : pick(alive)) : P;
    boss.tgtT = rand(3.5, 5.5);
  }
  return boss.tgt;
}
function openChest(ch) {
  ch.open = true; ch.t = 0; Sound.sfx('chest'); buzzAll(25);
  const col = ch.tier === 'boss' ? '#ffb52e' : '#ffdf5a';
  for (let i = 0; i < (ch.tier === 'room' ? 10 : 20); i++) addPart({ x: ch.x + rand(-20, 20), y: ch.y - 30, vx: rand(-80, 80), vy: rand(-140, -40), type: 'star', size: rand(4, 7), life: 0.8, color: col });
  const spawnW = min => pickups.push({ type: 'weapon', id: rollWeapon(min, (ch.tier === 'boss' ? 0.5 : 0) + 0.3 * upLv('luck')), x: ch.x, y: ch.y + 48, z: 30, vx: 0, vy: 0, vz: 260, t: 0, r: 8, seed: rand(10) });
  if (ch.tier === 'boss') { spawnW(3); dropCoins(ch.x, ch.y + 30, 10); }
  else if (ch.tier === 'treasure') { spawnW(2); dropCoins(ch.x, ch.y + 30, 4); }
  else {
    const r = Math.random();
    if (r < 0.5) spawnW(0);
    else if (r < 0.8) { dropCoins(ch.x, ch.y + 30, randi(5, 9)); if (Math.random() < 0.35) dropPower(ch.x, ch.y + 40, 1); }
    else { pickups.push({ type: 'item', id: 'heal', x: ch.x, y: ch.y + 44, z: 20, vx: rand(-40, 40), vy: 30, vz: 240, t: 0, r: 7, seed: rand(10) }); dropCoins(ch.x, ch.y + 30, 3); }
  }
}
function equipWeapon(id) {
  const d = WEAPONS[id], col = RARITY[d.tier].col;
  if (P.weapons.includes(id)) P.wi = P.weapons.indexOf(id);
  else if (P.weapons.length < maxW()) { P.weapons.push(id); P.wi = P.weapons.length - 1; }
  else {
    const old = P.weapons[P.wi]; P.weapons[P.wi] = id;
    pickups.push({ type: 'weapon', id: old, x: P.x + rand(-10, 10), y: P.y + 12, z: 8, vx: rand(-80, 80), vy: rand(40, 90), vz: 220, t: 0, r: 8, seed: rand(10) });
  }
  Sound.sfx('equip'); floatText(P.x, P.y - 88, d.name.toUpperCase() + '!', col, 1.5, 20);
  for (let i = 0; i < 12; i++) addPart({ x: P.x, y: P.y - 24, vx: rand(-150, 150), vy: rand(-150, 60), type: 'star', size: rand(3, 6), life: 0.5, color: col, drag: 3 });
}
function makeShopStock(fi) {
  const mul = 1 + 0.15 * fi, xs = [4, 6, 8, 10, 12, 14], y = (CY + 1) * TILE + 6;
  const pws = shuffle(Object.keys(POWERUPS).slice());
  const w1 = rollWeapon(1, 0.3 + 0.2 * fi), w2 = rollWeapon(1, 0.3 + 0.2 * fi, [w1]);
  const goods = [['item', 'heal'], ['item', Math.random() < 0.5 ? 'bigheal' : 'heart'], ['item', 'pw:' + pws[0]], ['item', 'pw:' + pws[1]], ['weapon', w1], ['weapon', w2]];
  return goods.map(([kind, id], i) => ({ kind, id, price: Math.round((kind === 'weapon' ? RARITY[WEAPONS[id].tier].price : itemInfo(id).price) * mul), x: (xs[i] + 0.5) * TILE, y, sold: false }));
}
function vendorSay(s) { if (R.vendor) { R.vendor.say = s; R.vendor.sayT = 2.2; } }
function buyItem(it) {
  if (stats.coins < it.price) { Sound.sfx('deny'); vendorSay(pick(['Need more tips!', 'Cash only, chef!', 'Come back richer!'])); floatText(it.x, it.y - 64, 'NOT ENOUGH TIPS', '#ff6a5e', 1, 15); return; }
  const inf = it.kind === 'item' ? itemInfo(it.id) : null;
  if (inf && !inf.instant && P.belt.length >= BELT_MAX) { Sound.sfx('deny'); vendorSay('Your belt is full!'); floatText(it.x, it.y - 64, 'BELT FULL', '#ff6a5e', 1, 15); return; }
  stats.coins -= it.price; it.sold = true; coinPop = 0.25;
  Sound.sfx('buy'); vendorSay(pick(['Thanks, chef!', 'Enjoy!', 'Great choice!', 'Pleasure doing business!']));
  for (let i = 0; i < 10; i++) addPart({ x: it.x + rand(-14, 14), y: it.y - 30, vx: rand(-90, 90), vy: rand(-160, -60), type: 'star', size: rand(3, 6), life: 0.6, color: '#ffdf5a', drag: 2 });
  if (it.kind === 'weapon') equipWeapon(it.id);
  else if (it.id === 'heart') { P.maxHp += 2; P.hp = Math.min(P.maxHp, P.hp + 2); Sound.sfx('heal'); floatText(P.x, P.y - 84, '+1 MAX HEART!', '#ff8a9a', 1.4, 20); }
  else { P.belt.push(it.id); floatText(P.x, P.y - 84, '+ ' + inf.name, inf.col, 1.2, 15); }
}
function useItem(i) {
  if (COOP.role === 'guest' && COOP.live) { coopGuestAction('use', i); return; }
  const id = P && P.belt[i];
  if (!id || G.state !== 'play' || cine) return;
  if ((id === 'heal' || id === 'bigheal') && P.hp >= P.maxHp) { Sound.sfx('deny'); floatText(P.x, P.y - 80, 'ALREADY FULL', '#d8cfe0', 0.9, 14); return; }
  P.belt.splice(i, 1); Sound.sfx('drink');
  if (id === 'heal' || id === 'bigheal') {
    const amt = P.char === 'nonna' ? 4 : 2;
    P.hp = id === 'heal' ? Math.min(P.maxHp, P.hp + amt) : P.maxHp;
    Sound.sfx('heal'); floatText(P.x, P.y - 84, id === 'heal' ? '+' + amt / 2 + (amt > 2 ? ' HEARTS' : ' HEART') : 'FULLY HEALED!', '#ff8a9a', 1.2, 18);
    addPart({ x: P.x, y: P.y, type: 'wave', size: 110, life: 0.4, color: '#ff6a8a' });
    for (let k = 0; k < 10; k++) addPart({ x: P.x + rand(-20, 20), y: P.y - rand(10, 40), vy: rand(-90, -40), type: 'star', size: rand(3, 6), life: 0.7, color: '#ff8a9a' });
  } else if (id.startsWith('pw:')) grantPower(id.slice(3));
}
let act = null, wantAct = false, hudRects = [];
function findInteract() {
  act = null; let bd = Infinity;
  const consider = (x, y, rad, o) => { const d = dist2(P.x, P.y, x, y); if (d < rad * rad && d < bd) { bd = d; act = o; } };
  for (const k of pickups) if (k.type === 'weapon' && k.t > 0.6) consider(k.x, k.y, 50, { kind: 'weapon', k, x: k.x, y: k.y - 46, verb: P.weapons.length < maxW() ? 'TAKE' : 'SWAP' });
  if (R.shop) for (const it of R.shop) if (!it.sold) consider(it.x, it.y + 14, 52, { kind: 'buy', it, x: it.x, y: it.y - 52, verb: 'BUY ' + it.price });
}
function doInteract(a) {
  if (a.kind === 'weapon') { const i = pickups.indexOf(a.k); if (i >= 0) pickups.splice(i, 1); equipWeapon(a.k.id); }
  else if (a.kind === 'buy') buyItem(a.it);
}
function updateInteract(dt) {
  const near = (x, y, r) => PLAYERS.some(p => !p.dead && dist2(p.x, p.y, x, y) < r * r);
  const ch = R.chest;
  if (ch) { ch.t += dt; if (!ch.open && near(ch.x, ch.y, 54)) openChest(ch); }
  if (R.vendor) R.vendor.sayT -= dt;
  const cl = R.cloche;
  if (cl) { cl.t += dt; if (!cl.open && near(cl.x, cl.y, 50)) { cl.open = true; later(0.4, openRecipes); Sound.sfx('open'); } }
  const h = R.hatch;
  if (h) { h.t += dt; if (h.t > 0.8 && !h.used && near(h.x, h.y, 34)) { h.used = true; nextFloor(); } }
}
function updateFX(dt) {
  for (let i = parts.length - 1; i >= 0; i--) {
    const p = parts[i]; p.life -= dt;
    if (p.life <= 0) { parts.splice(i, 1); continue; }
    const dr = Math.exp(-p.drag * dt); p.vx *= dr; p.vy *= dr; p.x += p.vx * dt; p.y += p.vy * dt;
    if (p.g) { p.vz -= p.g * dt; p.z += p.vz * dt; if (p.z < 0) { p.z = 0; p.vz = 0; p.vx *= 0.4; p.vy *= 0.4; } }
  }
  for (let i = texts.length - 1; i >= 0; i--) { const t = texts[i]; t.life -= dt; t.y += t.vy * dt; t.vy *= Math.exp(-3 * dt); if (t.life <= 0) texts.splice(i, 1); }
  const vw = W / ZOOM, vh = H / ZOOM;
  if (theme.key === 'pantry' && Math.random() < dt * 8) addPart({ amb: 1, x: cam.x + rand(-vw / 2, vw / 2), y: cam.y - vh / 2 + rand(vh), vy: rand(15, 35), vx: rand(-10, 10), type: 'snow', size: rand(1.5, 3), life: rand(2, 4), drag: 0 });
  if (theme.key === 'banquet' && Math.random() < dt * 4) addPart({ amb: 1, x: cam.x + rand(-vw / 2, vw / 2), y: cam.y - vh / 2 + rand(vh), vy: rand(-25, -10), vx: rand(-8, 8), type: 'ember', size: rand(1.2, 2.4), life: rand(1.4, 2.6), color: '#ffdf8a', drag: 0 });
  if (theme.key === 'grill' && Math.random() < dt * 7) addPart({ amb: 1, x: cam.x + rand(-vw / 2, vw / 2), y: cam.y - vh / 2 + rand(vh), vy: rand(-45, -20), vx: rand(-10, 10), type: 'ember', size: rand(1.5, 3), life: rand(1.2, 2.4), color: '#ff9a3c', drag: 0 });
  hurtFlash = Math.max(0, hurtFlash - dt); whiteFlash = Math.max(0, whiteFlash - dt * 1.6); coinPop = Math.max(0, coinPop - dt);
  if (toast) { toast.t += dt; if (toast.t > toast.dur) toast = null; }
  ultFlash = Math.max(0, ultFlash - dt * 1.4);
  for (const p of parts) if (p.spin) p.rot += p.spin * dt * (p.z > 0 ? 1 : 0.1);
}
function updateCamera(dt) {
  const zt = cine ? (cine.kind === 'death' ? 1.2 : 1.32) : 1;
  cam.zm += (zt - cam.zm) * (1 - Math.exp(-4 * dt));
  const Z = ZOOM * cam.zm;
  let tx = P.x, ty = P.y - 24;
  if (cine && boss) { tx = lerp(P.x, boss.x, 0.85); ty = lerp(P.y - 24, boss.y - boss.r - Math.min(boss.z, 160), 0.85); }
  else if (!touchMode && mouse.moved && G.state === 'play') { tx += Math.cos(P.aim) * 40; ty += Math.sin(P.aim) * 30; }
  const vw = W / Z, vh = H / Z, rw = RW * TILE, rh = RH * TILE;
  tx = vw >= rw ? rw / 2 : clamp(tx, vw / 2, rw - vw / 2);
  ty = vh >= rh ? rh / 2 : clamp(ty, vh / 2, rh - vh / 2);
  const k = 1 - Math.exp(-8 * dt); cam.x += (tx - cam.x) * k; cam.y += (ty - cam.y) * k;
  cam.shake = Math.max(0, cam.shake - dt * 30);
}
function snapCamera() { cam.x = P.x; cam.y = P.y; updateCamera(10); }

/* ----- main update ----- */
function update(dt) {
  if (ME) P = ME;
  G.t += dt; stats.time += dt;
  for (let i = timers.length - 1; i >= 0; i--) { const tm = timers[i]; tm.t -= dt; if (tm.t <= 0) { timers.splice(i, 1); tm.fn(); if (G.state !== 'play') return; } }
  if (cine) {
    for (const p of PLAYERS) { p.moving = false; p.blinkT -= dt; if (p.blinkT < -0.12) p.blinkT = rand(2, 4.5); if (boss && !p.dead) p.aim = Math.atan2(boss.y - boss.r - boss.z - (p.y - 18), boss.x - p.x); p.facing = Math.cos(p.aim) >= 0 ? 1 : -1; }
    updateCine(dt); return;
  }
  if (trans) {
    trans.t += dt;
    if (!trans.did && trans.t >= trans.dur / 2) { trans.did = true; trans.mid(); snapCamera(); }
    if (trans.t >= trans.dur) trans = null;
    updateFX(dt); return;
  }
  // the partner's chef first, this phone's chef last (so the pick-up prompt on screen is ours)
  for (const pl of PLAYERS) if (pl !== ME) { withPlayer(pl, () => updatePlayer(dt, pl.net || {})); if (G.state !== 'play') return; }
  updatePlayer(dt);
  if (G.state !== 'play') return;
  if (PLAYERS.length > 1) updateRevive(dt);
  flowT -= dt; if (flowT <= 0) { computeFlow(R, P.x, P.y - 4); flowT = 0.25; }
  if (R.pendingLock && P.x - P.r >= TILE && P.x + P.r <= (RW - 1) * TILE && P.y - P.r >= TILE && P.y + P.r <= (RH - 1) * TILE) lockRoom();
  if (R.locked) R.lockT += dt;
  if (R.locked && R.type === 'combat' && enemies.length === 0) {
    R.waveT -= dt;
    if (R.waveT <= 0) { if (R.wave < R.waves) { spawnWave(); R.waveT = 0.7; } else roomCleared(); }
  }
  const frz = anyPw('freeze'), edt = frz ? dt * 0.4 : dt;
  updateEnemies(edt);
  if (boss) withPlayer(bossTarget(dt), () => updateBoss(frz ? dt * 0.6 : dt));
  updatePBullets(dt); updateTurrets(dt); updateEBullets(edt); updateMortars(edt); updateFloorHazards(edt); updateHazards(dt);
  updatePickups(dt); updateInteract(dt);
  for (const pr of R.props) pr.flash -= dt;
  updateFX(dt); updateCamera(dt);
  if (banner) { banner.t += dt; if (banner.t > banner.dur) banner = null; }
}

/* ----- render ----- */
function render() {
  const c = X;
  c.setTransform(DPR, 0, 0, DPR, 0, 0);
  c.fillStyle = theme.void; c.fillRect(0, 0, W, H);
  if (!R) return;
  const sh = cam.shake;
  c.save();
  c.translate(Math.round(W / 2 + (sh ? rand(-sh, sh) : 0)), Math.round(H / 2 + (sh ? rand(-sh, sh) : 0)));
  const Z = ZOOM * cam.zm;
  c.scale(Z, Z); c.translate(-cam.x, -cam.y);
  if (R.bgc && R.bgc.isContextLost && (G.t % 1) < 0.02 && R.bgc.isContextLost()) { R.bg = null; R.bgc = null; }
  if (!R.bg) R.bg = renderRoomBG(R, theme);
  c.drawImage(R.bg, 0, 0, RW * TILE, RH * TILE);
  if (R.type === 'start' && F && F.fi === 0 && G.state !== 'title') drawHints(c);
  for (const h of hazards) drawFlame(c, h);
  drawFloorHazards(c);
  for (const m of mortars) { const k = m.t / m.dur; c.strokeStyle = 'rgba(239,75,63,0.8)'; c.lineWidth = 3; c.setLineDash([8, 6]); ell(c, m.tx, m.ty, 44, 16); c.stroke(); c.setLineDash([]); c.fillStyle = 'rgba(239,75,63,0.22)'; ell(c, m.tx, m.ty, 44 * k, 16 * k); c.fill(); }
  if (R.hatch) drawHatch(c, R.hatch, G.t);
  drawDoors(c);
  const list = [];
  for (const pr of R.props) list.push([(pr.ty + 1) * TILE - 4, () => drawProp(c, pr)]);
  for (const k of pickups) list.push([k.y, () => drawPickup(c, k, G.t)]);
  if (R.chest) list.push([R.chest.y, () => drawChest(c, R.chest, G.t)]);
  if (R.cloche) list.push([R.cloche.y, () => drawCloche(c, R.cloche, G.t)]);
  const frozen = anyPw('freeze');
  if (R.vendor) list.push([R.vendor.y, () => drawVendor(c, R.vendor, G.t)]);
  if (R.shop) for (const it of R.shop) list.push([it.y, () => drawShopItem(c, it, G.t, stats.coins >= it.price)]);
  for (const e of enemies) list.push([e.y, () => { drawEnemy(c, e, G.t); if (e.burnT > 0) glow(c, e.x, e.y - e.r, e.r * 1.9, '#ff7a2f', 0.5); if (e.slowT > 0 && !frozen) glow(c, e.x, e.y - e.r, e.r * 1.9, '#9be7ff', 0.45); if (frozen && e.state !== 'spawn') { glow(c, e.x, e.y - e.r, e.r * 2.3, '#9be7ff', 0.5); star(c, e.x + e.r * 0.6, e.y - e.r * 1.8, 4 + Math.sin(G.t * 6 + e.wob) * 2, '#ffffff'); } }]);
  for (const t of turrets) list.push([t.y, () => drawPot(c, t, G.t)]);
  for (const pl of (PLAYERS.length ? PLAYERS : (P ? [P] : []))) {
    if (pl.ultKind === 'sugar') list.push([pl.y - 0.6, () => { glow(c, pl.x, pl.y - 26, 66 + Math.sin(G.t * 10) * 6, SPRINKLES[Math.floor(G.t * 8) % SPRINKLES.length], 0.6); }]);
    if (pl.ultKind === 'cleavers') list.push([pl.y + 0.6, () => withPlayer(pl, () => drawCleavers(c))]);
    if (pl.ultKind === 'pan') list.push([pl.y + 0.7, () => withPlayer(pl, () => drawPanUlt(c))]);
    if (pl.pw && !pl.dead) {
      const on = Object.keys(pl.pw).filter(k => pl.pw[k] > 0);
      if (on.length) list.push([pl.y - 0.5, () => on.forEach((id, i) => glow(c, pl.x, pl.y - 26, 50 + Math.sin(G.t * 6 + i * 2) * 5, POWERUPS[id].col, 0.3))]);
      if (pl.pw.shield > 0 && pl.shieldHits > 0) list.push([pl.y + 0.5, () => { for (let i = 0; i < pl.shieldHits; i++) { const a = G.t * 3 + i * TAU / pl.shieldHits; c.save(); c.translate(pl.x + Math.cos(a) * 34, pl.y - 24 + Math.sin(a) * 16); c.scale(0.62, 0.62); drawPowerIcon(c, 'shield'); c.restore(); } }]);
    }
    list.push([pl.y, () => { drawChef(c, pl, G.t, pl.dead, pl.koT); if (PLAYERS.length > 1) drawCoopTag(c, pl); }]);
  }
  if (boss && !boss.dead) list.push([boss.y, () => drawBoss(c, boss, G.t)]);
  list.sort((a, b) => a[0] - b[0]); list.forEach(o => o[1]());
  drawTelegraphs(c);
  for (const b of pbul) drawPBullet(c, b);
  for (const b of ebul) drawEBullet(c, b, G.t);
  for (const m of mortars) { const k = m.t / m.dur, x = lerp(m.sx, m.tx, k), y = lerp(m.sy, m.ty, k) - Math.sin(k * Math.PI) * 160; circ(c, x, y, 11); fs(c, m.col || '#ffa6c4', 2.5); hl(c, x - 3, y - 4, 3.5, 2); }
  drawParts(c);
  for (const pl of (PLAYERS.length ? PLAYERS : [P])) if (pl.muzzleT > 0) { c.globalCompositeOperation = 'lighter'; glow(c, pl.x + Math.cos(pl.aim) * 30, pl.y - 18 + Math.sin(pl.aim) * 30, 60, '#ffd86b', 0.4); c.globalCompositeOperation = 'source-over'; }
  for (const t of texts) { const k = t.life / t.max, pop = k > 0.85 ? 1 + (k - 0.85) * 3 : 1; c.globalAlpha = Math.min(1, k * 3); otext(c, t.txt, t.x, t.y, t.size * pop, t.color, 'center'); c.globalAlpha = 1; }
  c.restore();
  if (G.state !== 'title') drawLighting(c, Z);
  if (ultFlash > 0 && P) {
    const ug = c.createRadialGradient(W / 2, H / 2, Math.min(W, H) * 0.25, W / 2, H / 2, Math.max(W, H) * 0.7);
    ug.addColorStop(0, hexA(CHARS[P.char].col, 0)); ug.addColorStop(1, hexA(CHARS[P.char].col, ultFlash * 0.7));
    c.fillStyle = ug; c.fillRect(0, 0, W, H);
  }
  if (P && P.ultKind === 'sugar' && G.state === 'play') {
    const sg = c.createRadialGradient(W / 2, H / 2, Math.min(W, H) * 0.35, W / 2, H / 2, Math.max(W, H) * 0.75);
    sg.addColorStop(0, 'rgba(255,140,200,0)'); sg.addColorStop(1, hexA(SPRINKLES[Math.floor(G.t * 4) % SPRINKLES.length], 0.25));
    c.fillStyle = sg; c.fillRect(0, 0, W, H);
  }
  if (anyPw('freeze') && G.state === 'play') {
    const fg = c.createRadialGradient(W / 2, H / 2, Math.min(W, H) * 0.3, W / 2, H / 2, Math.max(W, H) * 0.72);
    fg.addColorStop(0, 'rgba(150,220,255,0.05)'); fg.addColorStop(1, 'rgba(205,240,255,' + (0.38 + Math.sin(G.t * 3) * 0.05) + ')');
    c.fillStyle = fg; c.fillRect(0, 0, W, H);
  }
  drawVignette(c);
  if (hurtFlash > 0 || (P && P.hp <= 2 && G.state === 'play')) {
    const a = hurtFlash > 0 ? hurtFlash : 0.12 + Math.sin(G.t * 6) * 0.06;
    const hg = c.createRadialGradient(W / 2, H / 2, Math.min(W, H) * 0.3, W / 2, H / 2, Math.max(W, H) * 0.7);
    hg.addColorStop(0, 'rgba(255,0,40,0)'); hg.addColorStop(1, 'rgba(255,0,40,' + a + ')'); c.fillStyle = hg; c.fillRect(0, 0, W, H);
  }
  if (cine) drawCine(c);
  if (G.state === 'play' && !cine) drawTooltip(c, Z);
  if (G.state !== 'title' && P && !(cine && cine.kind === 'intro')) drawHUD(c);
  const bu = BTN_ULT;
  if (touchMode && P && P.char && G.state === 'play') {
    const k = Math.round((P.ultT > 0 ? P.ultT / (P.ultDur || 1) : P.ult) * 50) / 50, ready = P.ult >= 1 && !P.ultT && !P.ultSeq;
    if (bu._k !== k) { bu._k = k; bu.style.setProperty('--ult', String(k)); }
    if (bu._r !== ready) { bu._r = ready; bu.classList.toggle('ready', ready); }
    if (bu._c !== P.char) { bu._c = P.char; bu.style.setProperty('--ultc', CHARS[P.char].col); }
  }
  const ba = BTN_ACT, showAct = !!(touchMode && G.state === 'play' && act && !cine);
  if (ba.hidden === showAct) ba.hidden = !showAct;
  if (showAct && ba.textContent !== act.verb) ba.textContent = act.verb;
  if (toast && G.state === 'play') {
    const a = clamp(Math.min(toast.t / 0.15, (toast.dur - toast.t) / 0.35), 0, 1), s = toast.t < 0.22 ? easeOutBack(toast.t / 0.22) : 1;
    const big = clamp(W / 22, 22, 38);
    c.globalAlpha = a; c.save(); c.translate(W / 2, H * 0.24); c.scale(s, s);
    otext(c, toast.title, 0, 0, big, toast.col, 'center');
    otext(c, toast.sub, 0, big * 0.85, 15, '#fff4e0', 'center', 4);
    c.restore(); c.globalAlpha = 1;
  }
  if (G.state === 'play' && !touchMode && !cine && !document.hasFocus()) {
    const msg = 'CLICK THE GAME TO USE THE KEYBOARD', fy = SAFE.t + (W >= 700 ? 92 : 150);
    c.font = '15px ' + FONT_D; const mw = c.measureText(msg).width + 32;
    c.globalAlpha = 0.75 + Math.sin(G.t * 5) * 0.2;
    c.fillStyle = 'rgba(24,16,28,0.9)'; rr(c, W / 2 - mw / 2, fy - 16, mw, 32, 16); c.fill(); c.lineWidth = 2.5; c.strokeStyle = '#ffdf5a'; c.stroke();
    otext(c, msg, W / 2, fy, 15, '#ffdf5a', 'center', 3); c.globalAlpha = 1;
  }
  if (whiteFlash > 0) { c.fillStyle = 'rgba(255,250,235,' + Math.min(1, whiteFlash) + ')'; c.fillRect(0, 0, W, H); }
  if (touchMode && joy.id !== null && G.state === 'play') {
    c.globalAlpha = 0.55; circ(c, joy.ox, joy.oy, 56); c.fillStyle = 'rgba(255,244,224,0.18)'; c.fill(); c.lineWidth = 3; c.strokeStyle = 'rgba(255,244,224,0.6)'; c.stroke();
    c.globalAlpha = 0.9; circ(c, joy.x, joy.y, 26); fs(c, '#fff4e0', 3); c.globalAlpha = 1;
  }
  if (banner) drawBanner(c);
  if (trans) { const h = trans.dur / 2, a = trans.t < h ? trans.t / h : 1 - (trans.t - h) / h; c.fillStyle = theme.void; c.globalAlpha = clamp(a, 0, 1); c.fillRect(0, 0, W, H); c.globalAlpha = 1; }
}
function drawLighting(c, Z) {
  const bossFight = R.type === 'boss' && boss && !boss.dead;
  const amb = theme.amb + (bossFight ? 0.26 : 0);
  if (amb <= 0.01) return;
  // Darkness: one pre-drawn sprite with a soft hole around the chef, plus solid fill around it.
  const a = Math.min(0.85, amb), [r, g, b] = rgbOf(theme.shade);
  // the lit area follows this chef; in co-op it widens to take in the partner too
  let lx = P.x, ly = P.y, lr = 300;
  const others = PLAYERS.filter(p => p !== P);
  if (others.length) { const o = others[0], d = Math.hypot(o.x - P.x, o.y - P.y); if (d < 700) { lx = (P.x + o.x) / 2; ly = (P.y + o.y) / 2; lr = 300 + d / 2; } }
  const px = (lx - cam.x) * Z + W / 2, py = (ly - 20 - cam.y) * Z + H / 2, rad = lr * Z;
  const x0 = px - rad, y0 = py - rad, x1 = px + rad, y1 = py + rad;
  c.globalAlpha = a;
  c.drawImage(darkSprite(theme.shade), x0, y0, rad * 2, rad * 2);
  c.fillStyle = 'rgb(' + r + ',' + g + ',' + b + ')';
  if (y0 > 0) c.fillRect(0, 0, W, y0);
  if (y1 < H) c.fillRect(0, y1, W, H - y1);
  const top = Math.max(0, y0), bot = Math.min(H, y1);
  if (bot > top) { if (x0 > 0) c.fillRect(0, top, x0, bot - top); if (x1 < W) c.fillRect(x1, top, W - x1, bot - top); }
  c.globalAlpha = 1;
  // Warm light from fire, grates, the boss and treasure: a limited number of additive glows on top.
  let budget = 40;
  const Lg = (x, y, rr, col, al) => {
    if (budget <= 0) return;
    const sx = (x - cam.x) * Z + W / 2, sy = (y - cam.y) * Z + H / 2, sr = rr * Z;
    if (sx < -sr || sy < -sr || sx > W + sr || sy > H + sr) return;
    budget--; glow(c, sx, sy, sr, col, al);
  };
  c.globalCompositeOperation = 'lighter';
  if (boss && !boss.dead) Lg(boss.x, boss.y - boss.r - boss.z, boss.r * 3.4, boss.phase2 ? '#ff4a2a' : boss.color, 0.3);
  for (const o of [R.chest, R.cloche, R.hatch]) if (o) Lg(o.x, o.y - 20, 120, '#ffdf5a', 0.28);
  for (let i = 0; i < hazards.length && i < 12; i++) Lg(hazards[i].x, hazards[i].y - 8, 90, '#ff7a2f', 0.32 * Math.min(1, hazards[i].life / 0.4));
  if (R.lights) for (const l of R.lights) Lg(l.x, l.y, 70, '#ff7a2f', 0.18 + 0.06 * Math.sin(G.t * 3 + l.x));
  let fl = 0;
  for (const bl of ebul) if ((bl.kind === 'fire' || bl.kind === 'bomb') && fl++ < 10) Lg(bl.x, bl.y, 50, '#ff7a2f', 0.25);
  for (const k of pickups) if (k.type !== 'coin') Lg(k.x, k.y - 10, 60, k.type === 'weapon' ? RARITY[WEAPONS[k.id].tier].col : '#ffdf5a', 0.22);
  const stepB = Math.max(1, Math.ceil(pbul.length / 10));
  for (let i = 0; i < pbul.length; i += stepB) Lg(pbul[i].x, pbul[i].y, 34, pbul[i].col || '#fff1b0', 0.16);
  c.globalCompositeOperation = 'source-over';
}
let _dark = null, _darkCol = '';
function darkSprite(col) {
  if (_dark && _darkCol === col) return _dark;
  const s = document.createElement('canvas'); s.width = s.height = 256;
  const g = s.getContext('2d'), [r, gg, b] = rgbOf(col), rgb = r + ',' + gg + ',' + b;
  const gr = g.createRadialGradient(128, 128, 0, 128, 128, 128);
  gr.addColorStop(0, 'rgba(' + rgb + ',0)'); gr.addColorStop(0.45, 'rgba(' + rgb + ',0.3)'); gr.addColorStop(1, 'rgba(' + rgb + ',1)');
  g.fillStyle = gr; g.fillRect(0, 0, 256, 256);
  const drop = () => { if (_dark === s) _dark = null; };
  s.addEventListener('contextlost', drop); s.addEventListener('contextrestored', drop);
  _dark = s; _darkCol = col; return s;
}
function drawCine(c) {
  const t = cine.t, d = cine.dur;
  const inK = clamp(t / 0.35, 0, 1), outK = clamp((d - t) / 0.35, 0, 1), k = Math.min(inK, outK);
  const bar = H * 0.1 * easeOutCubic(k);
  c.fillStyle = '#0c070e'; c.fillRect(0, 0, W, bar); c.fillRect(0, H - bar, W, bar);
  if (!boss) return;
  let title = null, sub = null, col = boss.color, t0 = 0, t1 = 0;
  if (cine.kind === 'intro') { title = boss.name.toUpperCase(); sub = boss.title; t0 = 1.25; t1 = d - 0.15; }
  else if (cine.kind === 'enrage') { title = 'ENRAGED!'; sub = boss.name + ' is seeing red'; col = '#ff3a2a'; t0 = 0.15; t1 = d - 0.1; }
  if (!title || t < t0 || t > t1) return;
  const lt = t - t0, ld = t1 - t0;
  const sIn = easeOutCubic(clamp(lt / 0.3, 0, 1)), sOut = clamp((lt - (ld - 0.25)) / 0.25, 0, 1);
  const off = (1 - sIn) * -W + sOut * W + lt * 18;
  const big = clamp(W / 11, 34, 84), bandH = big * 1.9, cy = H * 0.66;
  c.save(); c.translate(off, 0);
  c.beginPath(); c.moveTo(-40, cy - bandH / 2 + 18); c.lineTo(W + 40, cy - bandH / 2 - 18); c.lineTo(W + 40, cy + bandH / 2 - 18); c.lineTo(-40, cy + bandH / 2 + 18); c.closePath();
  c.fillStyle = tint(col, -0.55); c.fill();
  c.lineWidth = 6; c.strokeStyle = INK; c.stroke();
  c.beginPath(); c.moveTo(-40, cy - bandH / 2 + 30); c.lineTo(W + 40, cy - bandH / 2 - 6); c.lineWidth = 4; c.strokeStyle = col; c.stroke();
  c.beginPath(); c.moveTo(-40, cy + bandH / 2 + 6); c.lineTo(W + 40, cy + bandH / 2 - 30); c.stroke();
  if (cine.kind === 'intro') otext(c, 'BOSS', W / 2, cy - big * 0.78, big * 0.3, '#ffdf5a', 'center', 4);
  otext(c, title, W / 2, cy - big * 0.08, big, '#fff4e0', 'center', big * 0.16);
  otext(c, sub, W / 2, cy + big * 0.62, big * 0.32, col, 'center', 5);
  c.restore();
}
function wrapLines(c, text, maxW) {
  const words = text.split(' '), out = []; let line = '';
  for (const w of words) { const t = line ? line + ' ' + w : w; if (c.measureText(t).width > maxW && line) { out.push(line); line = w; } else line = t; }
  if (line) out.push(line); return out;
}
function drawTooltip(c, Z) {
  if (!act) return;
  let title, tcol, tag = '', body = [], foot, footCol = '#ffdf5a';
  const weaponInfo = id => { const d = WEAPONS[id]; title = d.name; tcol = RARITY[d.tier].col; tag = RARITY[d.tier].name.toUpperCase(); body.push('DMG ' + fmtN(d.dmg) + (d.count > 1 ? ' x' + d.count : '') + '   ·   RATE ' + d.rate + '/s'); body.push(d.trait); };
  const key = touchMode ? 'TAP ' : '[E] ';
  if (act.kind === 'weapon') {
    weaponInfo(act.k.id);
    foot = key + act.verb + (act.verb === 'SWAP' ? ' for your ' + WEAPONS[P.weapons[P.wi]].name : '');
  } else {
    const it = act.it;
    if (it.kind === 'weapon') weaponInfo(it.id);
    else { const inf = itemInfo(it.id); title = inf.name; tcol = inf.col; tag = it.id === 'heart' ? 'INSTANT' : 'BELT ITEM'; body.push(inf.desc); }
    const afford = stats.coins >= it.price;
    foot = key + 'BUY  ·  ' + it.price + ' tips' + (afford ? '' : '  (you have ' + stats.coins + ')');
    if (!afford) footCol = '#ff6a5e';
  }
  const w = 264;
  c.font = "800 12px 'Nunito', 'Segoe UI', sans-serif";
  const lines = []; body.forEach(b => wrapLines(c, b, w - 24).forEach(l => lines.push(l)));
  const h = 46 + lines.length * 16 + 26;
  const sx = (act.x - cam.x) * Z + W / 2, sy = (act.y - cam.y) * Z + H / 2;
  const x = clamp(sx - w / 2, 8, W - w - 8), y = clamp(sy - h - 8, 8, H - h - 8);
  c.fillStyle = 'rgba(24,16,28,0.92)'; rr(c, x, y, w, h, 14); c.fill(); c.lineWidth = 3; c.strokeStyle = tcol; c.stroke();
  otext(c, title, x + 12, y + 18, 17, tcol, 'left', 3);
  c.font = "900 10px 'Nunito', 'Segoe UI', sans-serif"; c.textAlign = 'left'; c.textBaseline = 'middle'; c.fillStyle = tcol; c.fillText(tag, x + 12, y + 37);
  c.font = "800 12px 'Nunito', 'Segoe UI', sans-serif"; c.fillStyle = '#fff4e0';
  lines.forEach((l, i) => c.fillText(l, x + 12, y + 56 + i * 16));
  c.font = "900 12px 'Nunito', 'Segoe UI', sans-serif"; c.fillStyle = footCol; c.fillText(foot, x + 12, y + h - 15);
}
function drawHints(c) {
  const x = (CX + 0.5) * TILE, y = (CY + 0.5) * TILE;
  const l1 = touchMode ? 'LEFT THUMB TO MOVE  ·  HOLD FIRE TO AUTO-AIM' : 'WASD TO MOVE  ·  MOUSE TO AIM  ·  CLICK TO SHOOT';
  const l2 = touchMode ? 'DASH THROUGH BULLETS  ·  TAP BELT ITEMS TO USE THEM' : 'SPACE DASH  ·  Q SWAP  ·  E PICK UP / BUY  ·  1-4 USE ITEMS';
  c.save(); c.globalAlpha = 0.85;
  otext(c, 'FIND THE BOSS. DON’T GET COOKED.', x, y - 58, 20, '#fff4e0', 'center', 5);
  otext(c, l1, x, y - 24, 12, '#fff4e0', 'center', 4);
  otext(c, l2, x, y - 4, 12, '#fff4e0', 'center', 4);
  c.restore();
}
function drawFlame(c, h) {
  const k = Math.min(1, h.life / 0.4), t = G.t * 14 + h.x;
  c.globalAlpha = k;
  c.fillStyle = 'rgba(255,90,30,0.35)'; ell(c, h.x, h.y, h.r, h.r * 0.45); c.fill();
  for (let i = 0; i < 3; i++) {
    const fx = h.x + (i - 1) * 10, fh = 16 + Math.sin(t + i * 2) * 6;
    c.beginPath(); c.moveTo(fx - 7, h.y); c.quadraticCurveTo(fx - 4, h.y - fh * 0.6, fx, h.y - fh); c.quadraticCurveTo(fx + 4, h.y - fh * 0.6, fx + 7, h.y); c.closePath();
    c.fillStyle = i === 1 ? '#ffd24a' : '#ff7a2f'; c.fill();
  }
  c.globalAlpha = 1;
}
function drawDoors(c) {
  if (!R.locked) return;
  const k = clamp((R.lockT || 0) / 0.18, 0, 1);
  for (const d of ['N', 'S', 'E', 'W']) {
    if (!R.doors[d]) continue;
    const vert = d === 'N' || d === 'S';
    let x0, y0;
    if (d === 'N') { x0 = (CX - 1) * TILE; y0 = 0; } else if (d === 'S') { x0 = (CX - 1) * TILE; y0 = (RH - 1) * TILE; }
    else if (d === 'W') { x0 = 0; y0 = (CY - 1) * TILE; } else { x0 = (RW - 1) * TILE; y0 = (CY - 1) * TILE; }
    const w = vert ? 3 * TILE : TILE, h = vert ? TILE : 3 * TILE;
    c.fillStyle = 'rgba(239,75,63,' + (0.25 + Math.sin(G.t * 6) * 0.1) + ')'; c.fillRect(x0, y0, w, h);
    const n = 7;
    for (let i = 0; i < n; i++) {
      if (vert) { const bx = x0 + (i + 0.5) * w / n; rr(c, bx - 4, y0 + 2, 8, (h - 4) * k, 4); }
      else { const by = y0 + (i + 0.5) * h / n; rr(c, x0 + 2, by - 4, (w - 4) * k, 8, 4); }
      fs(c, '#c9d2dc', 2.5);
    }
  }
}
function drawTelegraphs(c) {
  for (const e of enemies) {
    if (e.type === 'carrot' && e.state === 'aim') {
      const L = rayLen(R, e.x, e.y - 18, e.aimA, 900), locked = e.st <= 0.3;
      c.strokeStyle = locked ? (Math.floor(G.t * 30) % 2 ? '#ffffff' : '#ff2a4a') : 'rgba(255,42,74,0.55)';
      c.lineWidth = locked ? 3 : 2; c.setLineDash(locked ? [] : [10, 8]);
      c.beginPath(); c.moveTo(e.x, e.y - 18); c.lineTo(e.x + Math.cos(e.aimA) * L, e.y - 18 + Math.sin(e.aimA) * L); c.stroke(); c.setLineDash([]);
    }
    if (e.type === 'tomato' && e.state === 'wind') { otext(c, '!', e.x, e.y - e.r * 2.8, 22, '#ffdf5a', 'center', 5); }
  }
  const b = boss;
  if (b && !b.dead && b.atk === 'dash' && b.sub === 0) {
    const L = rayLen(R, b.x, b.y, b.aimA, 1000);
    c.save(); c.translate(b.x, b.y - 10); c.rotate(b.aimA);
    c.fillStyle = 'rgba(255,60,40,' + (0.18 + Math.sin(G.t * 30) * 0.08) + ')'; c.fillRect(0, -b.r * 0.7, L, b.r * 1.4);
    c.strokeStyle = 'rgba(255,60,40,0.8)'; c.lineWidth = 2; c.setLineDash([12, 8]); c.strokeRect(0, -b.r * 0.7, L, b.r * 1.4); c.setLineDash([]);
    c.restore();
  }
  if (b && !b.dead && b.atk === 'slam' && b.sub === 1) {
    const k = clamp(b.at / 0.75, 0, 1);
    c.strokeStyle = '#ff2a4a'; c.lineWidth = 3; ell(c, b.tx, b.ty, b.r * 1.3, b.r * 0.45); c.stroke();
    c.fillStyle = 'rgba(255,42,74,0.25)'; ell(c, b.tx, b.ty, b.r * 1.3 * k, b.r * 0.45 * k); c.fill();
  }
}
function drawParts(c) {
  for (const p of parts) {
    const k = p.life / p.max;
    switch (p.type) {
      case 'dot': c.fillStyle = p.color; circ(c, p.x, p.y - p.z, p.size * (0.4 + 0.6 * k)); c.fill(); break;
      case 'puff': c.globalAlpha = k * 0.8; c.fillStyle = p.color; circ(c, p.x, p.y, p.size * (1.6 - k * 0.8)); c.fill(); c.globalAlpha = 1; break;
      case 'ring': c.globalAlpha = k; c.lineWidth = 5 * k; c.strokeStyle = p.color; circ(c, p.x, p.y, p.size * (1 - k) + 4); c.stroke(); c.globalAlpha = 1; break;
      case 'star': star(c, p.x, p.y, p.size * k, p.color); break;
      case 'snow': c.globalAlpha = Math.min(1, k * 3) * 0.85; c.fillStyle = '#ffffff'; circ(c, p.x + Math.sin(p.life * 3 + p.seed) * 6, p.y, p.size); c.fill(); c.globalAlpha = 1; break;
      case 'ember': c.globalAlpha = k; c.fillStyle = p.color; circ(c, p.x + Math.sin(p.life * 4 + p.seed) * 4, p.y, p.size); c.fill(); c.globalAlpha = 1; break;
      case 'ghost': c.globalAlpha = k * 0.35; c.fillStyle = p.color; ell(c, p.x, p.y - 26, 14, 24); c.fill(); c.globalAlpha = 1; break;
      case 'chunk': c.save(); c.translate(p.x, p.y - p.z); c.rotate(p.rot); c.globalAlpha = Math.min(1, k * 2.5); rr(c, -p.size, -p.size * 0.7, p.size * 2, p.size * 1.4, p.size * 0.5); fs(c, p.color, 1.8); c.restore(); c.globalAlpha = 1; break;
      case 'confetti': c.save(); c.translate(p.x, p.y - p.z); c.rotate(p.rot || p.life * 9); c.globalAlpha = Math.min(1, k * 3); c.fillStyle = p.color; c.fillRect(-p.size / 2, -p.size / 4, p.size, p.size / 2); c.restore(); c.globalAlpha = 1; break;
      case 'wave': c.globalAlpha = k; c.lineWidth = 10 * k + 1; c.strokeStyle = p.color; ell(c, p.x, p.y, p.size * (1 - k) + 10, (p.size * (1 - k) + 10) * 0.42); c.stroke(); c.globalAlpha = 1; break;
      case 'slash': {
        c.save(); c.translate(p.x, p.y); c.rotate(p.rot || 0); c.globalAlpha = k;
        const Ls = p.size * (1.25 - k * 0.25);
        c.beginPath(); c.moveTo(-Ls / 2, 0); c.quadraticCurveTo(0, -Ls * 0.2, Ls / 2, 0); c.quadraticCurveTo(0, -Ls * 0.05, -Ls / 2, 0); c.closePath();
        c.fillStyle = '#ffffff'; c.fill(); c.lineWidth = 2; c.strokeStyle = 'rgba(127,200,255,0.85)'; c.stroke();
        c.restore(); c.globalAlpha = 1; break;
      }
      case 'bolt': {
        c.globalAlpha = k; c.beginPath(); c.moveTo(p.x, p.y);
        for (let i = 1; i < 6; i++) { const f = i / 6; c.lineTo(lerp(p.x, p.x2, f) + Math.sin(i * 12.9 + p.seed + G.t * 40) * 8, lerp(p.y, p.y2, f) + Math.cos(i * 7.1 + p.seed + G.t * 40) * 8); }
        c.lineTo(p.x2, p.y2); c.lineCap = 'round'; c.lineJoin = 'round';
        c.lineWidth = 7; c.strokeStyle = 'rgba(127,232,255,0.45)'; c.stroke(); c.lineWidth = 2.4; c.strokeStyle = '#ffffff'; c.stroke(); c.globalAlpha = 1; break;
      }
      case 'flare': c.globalCompositeOperation = 'lighter'; glow(c, p.x, p.y, p.size * (0.6 + 0.4 * k), p.color, k); c.globalCompositeOperation = 'source-over'; break;
    }
  }
}
function drawHUD(c) {
  const L = SAFE.l + 14, T = SAFE.t + 10;
  const hearts = Math.ceil(P.maxHp / 2);
  for (let i = 0; i < hearts; i++) {
    const fill = clamp((P.hp - i * 2) / 2, 0, 1), x = L + 14 + i * 30, y = T + 16;
    const s = 12 * (P.hp <= 2 && fill > 0 ? 1 + Math.sin(G.t * 10) * 0.08 : 1);
    heartPath(c, x, y, s); fs(c, '#4a3446', 3);
    if (fill > 0) { c.save(); heartPath(c, x, y, s); c.clip(); c.fillStyle = '#ef4b3f'; c.fillRect(x - s * 1.5, y - s * 1.5, s * 3 * fill, s * 3); c.restore(); heartPath(c, x, y, s); c.lineWidth = 3; c.strokeStyle = INK; c.stroke(); hl(c, x - s * 0.4, y - s * 0.35, s * 0.25, s * 0.15); }
  }
  c.save(); c.translate(L + 12, T + 46); circ(c, 0, 0, 9); fs(c, '#ffc23d', 2.5); circ(c, 0, 0, 4.5); c.lineWidth = 2; c.strokeStyle = '#d99a1a'; c.stroke(); c.restore();
  otext(c, String(stats.coins), L + 28, T + 47, 20 * (1 + coinPop * 1.2), coinPop > 0 ? '#ffdf5a' : '#fff4e0', 'left');
  hudRects = [];
  if (!touchMode && P.char) {
    const ch = CHARS[P.char], ux = W - SAFE.r - 58, uy = H - SAFE.b - 58, ur = 32;
    const ready = P.ult >= 1 && !P.ultT && !P.ultSeq, k = P.ultT > 0 ? P.ultT / (P.ultDur || 1) : P.ult;
    if (ready) glow(c, ux, uy, 72 + Math.sin(G.t * 6) * 6, ch.col, 0.6);
    circ(c, ux, uy, ur); fs(c, 'rgba(29,20,32,0.84)', 3);
    c.beginPath(); c.arc(ux, uy, ur - 5, -Math.PI / 2, -Math.PI / 2 + TAU * clamp(k, 0, 1)); c.lineWidth = 6; c.lineCap = 'round'; c.strokeStyle = ch.col; c.stroke();
    c.save(); c.translate(ux, uy); if (!ready && !P.ultT) c.globalAlpha = 0.55; drawUltIcon(c, P.char); c.restore(); c.globalAlpha = 1;
    otext(c, ready ? '[R] ' + ch.ult.toUpperCase() : P.ultT > 0 ? ch.ult.toUpperCase() + '!' : ch.ult.toUpperCase() + '  ' + Math.floor(P.ult * 100) + '%', ux - ur - 10, uy, 14, ready || P.ultT > 0 ? ch.col : '#fff4e0', 'right', 3);
    hudRects.push({ x: ux - ur, y: uy - ur, w: ur * 2, h: ur * 2, fn: activateUlt });
  }
  const wk = P.weapons[P.wi], wd = WEAPONS[wk], rc = RARITY[wd.tier].col;
  if (wk !== wLabel.key) { wLabel.key = wk; wLabel.at = G.t; }
  if (touchMode) drawWeaponSlotsCompact(c, L, T + 62, wk, wd, rc);
  else {
    const wx = L, wy = H - SAFE.b - 64;
    c.fillStyle = 'rgba(29,20,32,0.74)'; rr(c, wx, wy, 232, 50, 14); c.fill(); c.lineWidth = 3; c.strokeStyle = rc; c.stroke();
    glow(c, wx + 24, wy + 25, 26, rc, 0.35);
    c.save(); c.translate(wx + 10, wy + 25); drawWeaponShape(c, wk); c.restore();
    otext(c, wd.name, wx + 52, wy + 17, 15, rc, 'left', 3);
    c.font = "800 11px 'Nunito', 'Segoe UI', sans-serif"; c.textAlign = 'left'; c.textBaseline = 'middle'; c.fillStyle = 'rgba(255,244,224,0.85)';
    c.fillText(RARITY[wd.tier].name.toUpperCase() + (P.weapons.length > 1 ? '  ·  Q to swap' : '  ·  open chests for more'), wx + 52, wy + 35);
    let si = 0;
    P.weapons.forEach((id, idx) => {
      if (idx === P.wi) return;
      const d = WEAPONS[id], sx = wx + si * 46, sy = wy - 48;
      c.fillStyle = 'rgba(29,20,32,0.74)'; rr(c, sx, sy, 40, 40, 10); c.fill(); c.lineWidth = 2.5; c.strokeStyle = RARITY[d.tier].col; c.stroke();
      c.save(); c.translate(sx + 6, sy + 20); c.scale(0.8, 0.8); drawWeaponShape(c, id); c.restore();
      hudRects.push({ x: sx, y: sy, w: 40, h: 40, fn: () => selectWeapon(idx) });
      si++;
    });
  }
  const bsz = 44, bgap = 8, bw = BELT_MAX * bsz + (BELT_MAX - 1) * bgap, bx = W / 2 - bw / 2, by = touchMode && H > W ? H - SAFE.b - 250 : H - SAFE.b - 58;
  for (let i = 0; i < BELT_MAX; i++) {
    const x = bx + i * (bsz + bgap), id = P.belt[i];
    c.fillStyle = id ? 'rgba(29,20,32,0.78)' : 'rgba(29,20,32,0.35)'; rr(c, x, by, bsz, bsz, 12); c.fill();
    c.lineWidth = 2.5; c.strokeStyle = id ? itemInfo(id).col : 'rgba(255,244,224,0.22)'; c.stroke();
    if (id) {
      c.save(); c.translate(x + bsz / 2, by + bsz / 2 + 3); c.scale(0.9, 0.9); drawItemIcon(c, id); c.restore();
      hudRects.push({ x, y: by, w: bsz, h: bsz, fn: () => useItem(i) });
    }
    if (!touchMode) otext(c, String(i + 1), x + 7, by + 8, 11, '#fff4e0', 'center', 3);
  }
  const act = Object.keys(P.pw).filter(k => P.pw[k] > 0), byy = touchMode ? T + 132 : T + 86;
  act.forEach((id, i) => {
    const d = POWERUPS[id], left = P.pw[id], x = L + 20 + i * 46, y = byy;
    c.globalAlpha = left < 2 && Math.floor(G.t * 8) % 2 ? 0.45 : 1;
    glow(c, x, y, 30, d.col, 0.35);
    circ(c, x, y, 19); fs(c, 'rgba(29,20,32,0.78)', 3);
    c.beginPath(); c.arc(x, y, 19, -Math.PI / 2, -Math.PI / 2 + TAU * clamp(left / d.dur, 0, 1)); c.lineWidth = 4.5; c.lineCap = 'round'; c.strokeStyle = d.col; c.stroke();
    c.save(); c.translate(x, y + 1); c.scale(0.8, 0.8); drawPowerIcon(c, id); c.restore();
    otext(c, id === 'shield' ? 'x' + P.shieldHits : String(Math.ceil(left)), x + 14, y + 15, 12, '#fff4e0', 'center', 3);
    c.globalAlpha = 1;
  });
  if (W >= 700) otext(c, 'FLOOR ' + (F.fi + 1) + '  ·  ' + theme.name.toUpperCase(), W / 2, T + 16, 16, '#fff4e0', 'center', 4);
  drawMinimap(c, W - SAFE.r - 68, T + 8);
  if (boss && !boss.dead) {
    const bw = Math.min(480, W * 0.62), bx = W / 2 - bw / 2, by = W >= 700 ? T + 46 : T + 112;
    otext(c, boss.name.toUpperCase(), W / 2, by, 17, boss.phase2 ? '#ff8a6a' : '#fff4e0', 'center', 4);
    rr(c, bx, by + 12, bw, 20, 10); fs(c, '#2a1a28', 3);
    const k = clamp(boss.hp / boss.maxHp, 0, 1);
    boss.barK = boss.barK === undefined ? k : Math.max(k, boss.barK - 0.004);
    if (boss.barK > k) { rr(c, bx + 3, by + 15, (bw - 6) * boss.barK, 14, 7); c.fillStyle = '#fff4e0'; c.fill(); }
    if (k > 0) {
      rr(c, bx + 3, by + 15, (bw - 6) * k, 14, 7);
      const bg = c.createLinearGradient(0, by + 15, 0, by + 29); const base = boss.phase2 ? '#ff4a2a' : boss.color;
      bg.addColorStop(0, tint(base, 0.45)); bg.addColorStop(0.5, base); bg.addColorStop(1, tint(base, -0.35)); c.fillStyle = bg; c.fill();
    }
    c.fillStyle = INK; c.fillRect(bx + bw / 2 - 1.5, by + 13, 3, 18);
    if (boss.resistT > 0) {
      c.globalAlpha = Math.min(1, boss.resistT * 2);
      c.strokeStyle = '#b9c4d0'; c.lineWidth = 2; rr(c, bx - 2, by + 10, bw + 4, 24, 12); c.stroke();
      otext(c, 'ARMOR UP', bx + bw - 6, by + 44, 12, '#cfe0ee', 'right', 3);
      c.globalAlpha = 1;
    }
  }
  if (touchMode) { const cd = Math.round(clamp(1 - P.dashCd / P.dashCdMax, 0, 1) * 40) / 40; if (BTN_DASH._cd !== cd) { BTN_DASH._cd = cd; BTN_DASH.style.setProperty('--cd', String(cd)); } }
  if (PLAYERS.length > 1) drawPartnerHUD(c, L, T);
}
// Phone weapon bar: the held weapon in a bigger square, the others as small tap-to-switch squares.
// The name only shows for a moment after a switch or pickup, so the corner stays clear for play.
const wLabel = { key: null, at: -99 };
function drawWeaponSlotsCompact(c, x, y, wk, wd, rc) {
  const big = 44, sm = 36, gap = 6;
  c.fillStyle = 'rgba(29,20,32,0.72)'; rr(c, x, y, big, big, 12); c.fill(); c.lineWidth = 3; c.strokeStyle = rc; c.stroke();
  glow(c, x + big / 2, y + big / 2, 24, rc, 0.3);
  c.save(); c.translate(x + 6, y + big / 2); c.scale(0.86, 0.86); drawWeaponShape(c, wk); c.restore();
  let sx = x + big + gap;
  const sy = y + (big - sm) / 2;
  P.weapons.forEach((id, idx) => {
    if (idx === P.wi) return;
    const d = WEAPONS[id];
    c.fillStyle = 'rgba(29,20,32,0.55)'; rr(c, sx, sy, sm, sm, 10); c.fill(); c.lineWidth = 2; c.strokeStyle = RARITY[d.tier].col; c.stroke();
    c.save(); c.globalAlpha = 0.85; c.translate(sx + 5, sy + sm / 2); c.scale(0.7, 0.7); drawWeaponShape(c, id); c.restore();
    hudRects.push({ x: sx - 3, y: sy - 4, w: sm + 6, h: sm + 8, fn: () => selectWeapon(idx) });
    sx += sm + gap;
  });
  const age = G.t - wLabel.at;
  if (age < 2.4) {
    c.globalAlpha = clamp((2.4 - age) / 0.5, 0, 1);
    otext(c, wd.name, sx + 6, y + 15, 14, rc, 'left', 3);
    otext(c, RARITY[wd.tier].name.toUpperCase(), sx + 6, y + 32, 10, '#fff4e0', 'left', 3);
    c.globalAlpha = 1;
  }
}
function drawMinimap(c, x1, y1) {
  const cw = 18, ch = 13, gap = 6;
  const seen = F.rooms.filter(r => r.seen);
  let minX = Infinity, maxX = -Infinity, minY = Infinity, maxY = -Infinity;
  seen.forEach(r => { minX = Math.min(minX, r.gx); maxX = Math.max(maxX, r.gx); minY = Math.min(minY, r.gy); maxY = Math.max(maxY, r.gy); });
  const mw = (maxX - minX + 1) * (cw + gap) - gap, mh = (maxY - minY + 1) * (ch + gap) - gap;
  const ox = x1 - mw, oy = y1;
  c.fillStyle = 'rgba(29,20,32,0.6)'; rr(c, ox - 8, oy - 8, mw + 16, mh + 16, 10); c.fill();
  const pos = r => [ox + (r.gx - minX) * (cw + gap), oy + (r.gy - minY) * (ch + gap)];
  c.strokeStyle = 'rgba(255,244,224,0.5)'; c.lineWidth = 3;
  seen.forEach(r => { const [ax, ay] = pos(r); for (const d in r.doors) { const n = r.doors[d]; if (!n.seen) continue; const [bx, by] = pos(n); c.beginPath(); c.moveTo(ax + cw / 2, ay + ch / 2); c.lineTo(bx + cw / 2, by + ch / 2); c.stroke(); } });
  seen.forEach(r => {
    const [x, y] = pos(r);
    rr(c, x, y, cw, ch, 3);
    fs(c, r === R ? theme.accent : r.visited ? '#fff4e0' : 'rgba(255,244,224,0.35)', 2);
    if (r.type === 'boss') { c.fillStyle = '#ef4b3f'; c.beginPath(); c.moveTo(x + 4, y + 10); c.lineTo(x + 4, y + 4); c.lineTo(x + 7, y + 7); c.lineTo(x + 9, y + 3); c.lineTo(x + 11, y + 7); c.lineTo(x + 14, y + 4); c.lineTo(x + 14, y + 10); c.closePath(); c.fill(); }
    if (r.type === 'treasure' && !(r.chest && r.chest.open)) { c.fillStyle = '#c98a4b'; c.fillRect(x + 5, y + 4, 8, 6); }
    if (r.type === 'shop') { circ(c, x + cw / 2, y + ch / 2, 4.5); fs(c, '#ffc23d', 1.5); }
  });
}
function drawBanner(c) {
  const b = banner, k = b.t / b.dur;
  const inK = Math.min(1, b.t / 0.35), outK = k > 0.8 ? (k - 0.8) / 0.2 : 0;
  const y = H * 0.3 - (1 - easeOutBack(inK)) * 40 - outK * 30;
  c.globalAlpha = clamp(inK * (1 - outK), 0, 1);
  const big = clamp(W / 14, 30, 60);
  otext(c, b.title, W / 2, y, big, b.boss ? '#ff6a5e' : '#ffc23d', 'center', big * 0.2);
  otext(c, b.sub, W / 2, y + big * 0.75, big * 0.42, '#fff4e0', 'center', 5);
  c.globalAlpha = 1;
}

/* ----- states & menus ----- */
function setupTitleScene() {
  theme = THEMES[0];
  const r = { gx: 0, gy: 0, doors: { N: 1, S: 1, E: 1, W: 1 }, type: 'start', pickups: [] };
  buildRoom(r); r.bg = renderRoomBG(r, theme);
  F = { fi: 0, rooms: [r] }; R = r; pickups = r.pickups;
  P = newPlayer(selChar); P.x = (CX + 0.5) * TILE; P.y = (CY + 0.5) * TILE + 34; P.pid = 0; ME = P; PLAYERS = [P];
  enemies = []; pbul = []; ebul = []; mortars = []; hazards = []; boss = null; banner = null; trans = null;
  [['tomato', -190, -40], ['onion', 200, -70], ['broccoli', -250, 120], ['carrot', 260, 110]].forEach(([k, dx, dy]) => { const e = spawnEnemy(k, P.x + dx, P.y + dy); e.state = 'idle'; });
  cam.x = RW * TILE / 2; cam.y = RH * TILE / 2 - 10;
}
function updateTitle(dt) {
  G.t += dt;
  P.aim = Math.sin(G.t * 0.7) * Math.PI; P.facing = Math.cos(P.aim) >= 0 ? 1 : -1;
  P.blinkT -= dt; if (P.blinkT < -0.12) P.blinkT = rand(2, 4);
  for (const e of enemies) { e.t += dt; const dx = P.x - e.x, dy = P.y - e.y, d = Math.hypot(dx, dy) || 1; e.lookX = dx / d; e.lookY = dy / d; }
  if (Math.random() < dt * 1.5) { const e = pick(enemies); if (e) juice(e.x, e.y - e.r, ENEMY[e.type].juice, 3, 0.5); }
  updateFX(dt);
}
function gameOver() {
  P.dead = true; P.koT = 0; G.state = 'over'; syncUI();
  Sound.stop(); Sound.jingle('lose'); addShake(12); buzzAll([120, 60, 260]);
  if (COOP.role === 'host' && COOP.live) coopSendEnd(false);
  saveBest(false); lastReward = settleRun(false);
  setTimeout(() => showEnd(false), 1100);
}
function victory() {
  G.state = 'win'; syncUI(); Sound.stop(); Sound.jingle('win'); buzzAll([50, 40, 50, 40, 160]);
  if (COOP.role === 'host' && COOP.live) coopSendEnd(true);
  saveBest(true); lastReward = settleRun(true);
  for (let i = 0; i < 40; i++) addPart({ x: P.x + rand(-120, 120), y: P.y - rand(40, 160), vx: rand(-60, 60), vy: rand(-60, 20), type: 'star', size: rand(5, 9), life: rand(0.8, 1.6), color: pick(['#ffdf5a', '#ef4b3f', '#8fdcc8', '#ffffff']) });
  setTimeout(() => showEnd(true), 900);
}
function saveBest(win) {
  const b = store.get('ccc_best', { floor: 0, wins: 0, fastest: 0 });
  b.floor = Math.max(b.floor, stats.floor);
  if (win) { b.wins++; b.fastest = b.fastest ? Math.min(b.fastest, stats.time) : stats.time; }
  store.set('ccc_best', b);
}
function showEnd(win) {
  $('end-title').textContent = win ? 'Dinner is served!' : 'You got cooked!';
  $('end-sub').textContent = win ? 'Five stars. The critics are speechless.' : pick(QUIPS.lose);
  const rows = [['Chef', CHARS[P.char].name], ['Floor reached', String(stats.floor)], ['Veggies chopped', String(stats.kills)], ['Bosses beaten', String(stats.bosses)], ['Tips left', String(stats.coins)], ['Time', fmtTime(stats.time)]];
  const dl = $('end-stats'); dl.innerHTML = '';
  rows.forEach(([k, v]) => { const d = document.createElement('div'); const dt = document.createElement('dt'); dt.textContent = k; const dd = document.createElement('dd'); dd.textContent = v; d.append(dt, dd); dl.append(d); });
  const rw = $('end-reward'); rw.textContent = '';
  if (lastReward) {
    const big = el('b'); big.textContent = '+' + lastReward.earned + ' ★';
    const sub = el('span'); sub.textContent = lastReward.parts.filter(p => p[1] > 0).map(p => p[0] + ' ' + p[1]).join('  ·  ') + '   —   total ' + meta.stars + ' ★';
    rw.append(big, sub);
    lastReward.newly.forEach(id => { const u = el('span', 'unlock'); u.textContent = 'New chef unlocked: ' + CHARS[id].name + '!'; u.style.color = CHARS[id].col; rw.append(u); });
  }
  $('ov-end').hidden = false; $('btn-again').focus({ preventScroll: true });
}
function openRecipes() {
  G.state = 'recipe'; syncUI(); tbtn.fire = false; mouse.down = false;
  const opts = shuffle(RECIPES.slice()).slice(0, 3);
  const box = $('cards'); box.innerHTML = '';
  opts.forEach(rc => {
    const b = document.createElement('button'); b.className = 'card'; b.type = 'button';
    const cnv = document.createElement('canvas'); cnv.width = 320; cnv.height = 240;
    const cx = cnv.getContext('2d'); cx.scale(2, 2); drawDish(cx, rc.id);
    const nm = document.createElement('b'); nm.textContent = rc.name;
    const ds = document.createElement('span'); ds.textContent = rc.desc;
    b.append(cnv, nm, ds);
    b.addEventListener('click', () => chooseRecipe(rc));
    box.append(b);
  });
  $('ov-recipe').hidden = false;
  const first = box.querySelector('button'); if (first) first.focus({ preventScroll: true });
}
function chooseRecipe(rc) {
  // in co-op the whole team eats the same dish
  for (const pl of PLAYERS) { rc.apply(pl); pl.buffs.push(rc.id); }
  $('ov-recipe').hidden = true; G.state = 'play'; syncUI();
  Sound.sfx('buff');
  for (const pl of PLAYERS) {
    floatText(pl.x, pl.y - 86, rc.name.toUpperCase() + '!', '#ffdf5a', 1.6, 22);
    for (let i = 0; i < 14; i++) addPart({ x: pl.x + rand(-30, 30), y: pl.y - 30 + rand(-30, 20), vx: rand(-80, 80), vy: rand(-120, -20), type: 'star', size: rand(4, 7), life: 0.8, color: '#ffdf5a' });
  }
  if (COOP.role === 'host' && COOP.live) playerFx(COOP.remote, { e: 'toast', title: rc.name.toUpperCase() + '!', sub: rc.desc, col: '#ffdf5a', dur: 2.6 });
  const cl = R.cloche; R.cloche = null;
  R.hatch = { x: cl ? cl.x : (CX + 0.5) * TILE, y: cl ? cl.y : (CY + 0.5) * TILE, t: 0 };
}
function togglePause() {
  if (COOP.role === 'guest' && COOP.live) { if (G.state === 'play' || G.state === 'pause') coopGuestAction(G.state === 'play' ? 'pause' : 'resume'); return; }
  if (G.state === 'play') { G.state = 'pause'; $('ov-pause').hidden = false; syncUI(); $('btn-resume').focus({ preventScroll: true }); }
  else if (G.state === 'pause') { G.state = 'play'; $('ov-pause').hidden = true; syncUI(); }
}
function toTitle() {
  if (COOP.on) coopLeave();
  if (G.runActive) settleRun(false);
  ['ov-pause', 'ov-end', 'ov-recipe', 'ov-chars', 'ov-upgrades'].forEach(id => { $(id).hidden = true; });
  G.state = 'title'; setupTitleScene(); syncUI(); Sound.play('menu');
  $('ov-title').hidden = false; updateTitleText();
}
function syncUI() {
  $('touch').hidden = !(touchMode && G.state === 'play');
  $('btn-pause').hidden = G.state !== 'play';
}
function setTouchMode(v) { if (touchMode === v) return; touchMode = v; joy.id = null; tbtn.fire = false; syncUI(); syncChips(); updateTitleText(); }
function updateTitleText() {
  $('title-hint').textContent = touchMode ? 'Turn your phone sideways. Left thumb moves, FIRE auto-aims, DASH dodges, ULT unleashes your chef.' : 'WASD move · Mouse aim · Click shoot · Space dash · R ultimate · Q swap · E pick up / buy · 1-4 items';
  $('title-stars').textContent = '★ ' + meta.stars;
  const b = store.get('ccc_best', null);
  $('title-best').textContent = b ? (b.wins ? 'Best: cleared the kitchen ' + b.wins + (b.wins > 1 ? ' times' : ' time') + ' · fastest ' + fmtTime(b.fastest) : 'Best: reached floor ' + b.floor + ' of ' + THEMES.length) : '';
}
// Phone vibration (Android browsers; iPhones ignore it). Off-switch lives next to Music/Sound.
const Haptics = {
  on: store.get('ccc_vib', true) !== false,
  can: () => touchMode && typeof navigator.vibrate === 'function',
  buzz(pattern) { if (!this.on || !this.can()) return; try { navigator.vibrate(pattern); } catch (err) { /* blocked until the first tap */ } },
};
function syncChips() {
  ['chip-vib', 'chip-vib2'].forEach(id => { const el = $(id); el.hidden = !Haptics.can(); el.setAttribute('aria-pressed', String(Haptics.on)); el.textContent = Haptics.on ? 'Vibration on' : 'Vibration off'; });
  ['chip-music', 'chip-music2'].forEach(id => { const el = $(id); el.setAttribute('aria-pressed', String(Sound.musicOn)); el.textContent = Sound.musicOn ? 'Music on' : 'Music off'; });
  ['chip-sfx', 'chip-sfx2'].forEach(id => { const el = $(id); el.setAttribute('aria-pressed', String(Sound.sfxOn)); el.textContent = Sound.sfxOn ? 'Sound on' : 'Sound off'; });
}

/* ----- input ----- */
// Read the physical key (e.code), so WASD works on any keyboard language (Arabic, French AZERTY, ...).
const CODE_KEYS = {
  KeyW: 'w', KeyA: 'a', KeyS: 's', KeyD: 'd', KeyQ: 'q', KeyE: 'e', KeyF: 'f', KeyR: 'r', KeyJ: 'j', KeyP: 'p',
  Digit1: '1', Digit2: '2', Digit3: '3', Digit4: '4', Numpad1: '1', Numpad2: '2', Numpad3: '3', Numpad4: '4',
  Space: ' ', ShiftLeft: 'shift', ShiftRight: 'shift', Escape: 'escape',
  ArrowUp: 'arrowup', ArrowDown: 'arrowdown', ArrowLeft: 'arrowleft', ArrowRight: 'arrowright',
};
const keyName = e => CODE_KEYS[e.code] || (e.key || '').toLowerCase();
window.addEventListener('keydown', e => {
  const k = keyName(e); keys[k] = true;
  if ([' ', 'arrowup', 'arrowdown', 'arrowleft', 'arrowright'].includes(k) && G.state === 'play') e.preventDefault();
  if (G.state === 'play') {
    if (k === ' ' || k === 'shift') wantDash = true;
    if (k === 'q' && !e.repeat) wantSwap = true;
    if ((k === 'e' || k === 'f') && !e.repeat) wantAct = true;
    if (k >= '1' && k <= '4' && !e.repeat) useItem(+k - 1);
    if (k === 'r' && !e.repeat) activateUlt();
  }
  if ((k === 'escape' || k === 'p') && !e.repeat) togglePause();
  if (G.state !== 'title' || !e.repeat) setTouchMode(false);
});
window.addEventListener('keyup', e => { keys[keyName(e)] = false; });
window.addEventListener('blur', () => { for (const k in keys) keys[k] = false; mouse.down = false; tbtn.fire = false; joy.id = null; });
cv.addEventListener('pointerdown', e => {
  try { window.focus(); } catch (err) { /* embedded frames may refuse */ }
  if (G.state === 'play') {
    for (const h of hudRects) if (e.clientX >= h.x && e.clientX <= h.x + h.w && e.clientY >= h.y && e.clientY <= h.y + h.h) { if (e.pointerType !== 'mouse') setTouchMode(true); h.fn(); return; }
  }
  if (e.pointerType === 'touch' || e.pointerType === 'pen') {
    setTouchMode(true);
    if (G.state === 'play' && joy.id === null && e.clientX < W * 0.6) { joy.id = e.pointerId; joy.ox = joy.x = e.clientX; joy.oy = joy.y = e.clientY; try { cv.setPointerCapture(e.pointerId); } catch (err) { /* ignore */ } }
  } else {
    setTouchMode(false); mouse.x = e.clientX; mouse.y = e.clientY; mouse.moved = true;
    if (e.button === 0) mouse.down = true; else if (e.button === 2 && G.state === 'play') wantDash = true;
  }
});
cv.addEventListener('pointermove', e => {
  if (e.pointerId === joy.id) { joy.x = e.clientX; joy.y = e.clientY; }
  else if (e.pointerType === 'mouse') { mouse.x = e.clientX; mouse.y = e.clientY; mouse.moved = true; }
});
const endPointer = e => { if (e.pointerId === joy.id) joy.id = null; if (e.pointerType === 'mouse' && e.button === 0) mouse.down = false; };
cv.addEventListener('pointerup', endPointer); cv.addEventListener('pointercancel', endPointer);
cv.addEventListener('contextmenu', e => e.preventDefault());
cv.addEventListener('wheel', () => { if (G.state === 'play') wantSwap = true; }, { passive: true });
function holdBtn(el, on, off) {
  el.addEventListener('pointerdown', e => { e.preventDefault(); try { el.setPointerCapture(e.pointerId); } catch (err) { /* ignore */ } el.classList.add('down'); on(); });
  const up = () => { el.classList.remove('down'); if (off) off(); };
  el.addEventListener('pointerup', up); el.addEventListener('pointercancel', up); el.addEventListener('lostpointercapture', up);
  el.addEventListener('contextmenu', e => e.preventDefault());
}
holdBtn($('btn-fire'), () => { tbtn.fire = true; }, () => { tbtn.fire = false; });
holdBtn($('btn-dash'), () => { wantDash = true; });
holdBtn($('btn-swap'), () => { wantSwap = true; });
holdBtn($('btn-act'), () => { wantAct = true; });
holdBtn($('btn-ult'), () => activateUlt());
$('btn-pause').addEventListener('click', togglePause);
$('btn-resume').addEventListener('click', togglePause);
$('btn-quit').addEventListener('click', toTitle);
$('btn-menu').addEventListener('click', toTitle);
$('btn-again').addEventListener('click', () => {
  if (COOP.role === 'guest') { Sound.sfx('deny'); return; } // the host restarts a co-op run
  $('ov-end').hidden = true; newRun();
});
// Phones playing from a browser tab: go fullscreen and hold landscape, so it feels like the installed app.
function phoneFullscreen() {
  if (!touchMode || document.fullscreenElement || document.webkitFullscreenElement) return;
  if (window.matchMedia && matchMedia('(display-mode: fullscreen), (display-mode: standalone)').matches) return;
  const el = document.documentElement, req = el.requestFullscreen || el.webkitRequestFullscreen;
  if (!req) return;
  const lock = () => { try { const p = screen.orientation && screen.orientation.lock && screen.orientation.lock('landscape'); if (p && p.catch) p.catch(() => {}); } catch (err) { /* not allowed here */ } };
  try { const p = req.call(el, { navigationUI: 'hide' }); if (p && p.then) p.then(lock, () => {}); else lock(); } catch (err) { /* browser refused */ }
}
$('btn-play').addEventListener('click', () => { phoneFullscreen(); Sound.init(); Sound.play('menu'); $('ov-title').hidden = true; buildCharSelect(); $('ov-chars').hidden = false; });
$('btn-start').addEventListener('click', () => {
  if (!isUnlocked(selChar)) {
    const u = UNLOCKS[selChar];
    if (meta.stars >= u.cost) { meta.stars -= u.cost; meta.unlocked[selChar] = true; saveMeta(); store.set('ccc_char', selChar); Sound.sfx('buy'); Sound.sfx('buff'); updateCharSelect(); }
    else Sound.sfx('deny');
    return;
  }
  phoneFullscreen();
  if (COOP.on) { coopStartPressed(); return; }
  $('ov-chars').hidden = true; newRun();
});
$('btn-upgrades').addEventListener('click', () => { Sound.init(); Sound.play('menu'); $('ov-title').hidden = true; buildUpgrades(); $('ov-upgrades').hidden = false; });
$('btn-up-back').addEventListener('click', () => { $('ov-upgrades').hidden = true; $('ov-title').hidden = false; updateTitleText(); });
function buildUpgrades() {
  const box = $('ups'); box.textContent = '';
  $('up-stars').textContent = '★ ' + meta.stars + ' stars  ·  earn more at the end of every run';
  UPGRADES.forEach(u => {
    const lv = upLv(u.id), max = u.costs.length, cost = u.costs[lv];
    const card = el('div', 'upcard'), nm = el('b'), ds = el('span'), pips = el('div', 'pips');
    nm.textContent = u.name; ds.textContent = u.desc;
    for (let i = 0; i < max; i++) { const p = el('i'); if (i < lv) p.className = 'on'; pips.append(p); }
    const btn = el('button', 'chip'); btn.type = 'button';
    if (lv >= max) { btn.textContent = 'Maxed'; btn.disabled = true; }
    else {
      btn.textContent = 'Buy · ' + cost + ' ★'; btn.disabled = meta.stars < cost;
      btn.addEventListener('click', () => { if (meta.stars < cost) return; meta.stars -= cost; meta.up[u.id] = lv + 1; saveMeta(); Sound.sfx('buy'); buildUpgrades(); });
    }
    card.append(nm, ds, pips, btn); box.append(card);
  });
}
$('btn-back').addEventListener('click', () => { if (COOP.on) coopLeave(); $('ov-chars').hidden = true; $('ov-title').hidden = false; setupTitleScene(); });
function el(tag, cls) { const e = document.createElement(tag); if (cls) e.className = cls; return e; }
function drawPortrait(cnv, id) {
  const c = cnv.getContext('2d'); c.setTransform(1, 0, 0, 1, 0, 0); c.clearRect(0, 0, cnv.width, cnv.height);
  c.scale(cnv.width / 120, cnv.width / 120);
  glow(c, 60, 58, 56, CHARS[id].col, 0.45);
  c.save(); c.translate(56, 103); c.scale(1.32, 1.32); c.translate(-56, -103);
  drawChef(c, { x: 58, y: 102, moving: false, walkT: 0, blinkT: 1, aim: 0.25, facing: 1, iframes: 0, recoil: 0, muzzleT: 0, weapons: [CHARS[id].weapon], wi: 0, char: id }, 0, false, 0);
  c.restore();
}
function buildCharSelect() {
  const box = $('chars');
  if (!box.childElementCount) {
    Object.keys(CHARS).forEach(id => {
      const ch = CHARS[id], b = el('button', 'ccard');
      b.type = 'button'; b.dataset.id = id; b.style.setProperty('--sel', ch.col);
      const cnv = el('canvas'); cnv.width = 240; cnv.height = 210; drawPortrait(cnv, id);
      const nm = el('b'); nm.textContent = ch.name;
      const lk = el('span', 'lock'); lk.textContent = 'LOCKED';
      b.append(cnv, nm, lk);
      b.addEventListener('click', () => { selChar = id; if (isUnlocked(id)) store.set('ccc_char', id); Sound.sfx('swap'); updateCharSelect(); });
      box.append(b);
    });
  }
  updateCharSelect();
}
function updateCharSelect() {
  document.querySelectorAll('.ccard').forEach(b => { b.setAttribute('aria-pressed', String(b.dataset.id === selChar)); b.classList.toggle('locked', !isUnlocked(b.dataset.id)); });
  $('chars-stars').textContent = '★ ' + meta.stars + ' stars';
  const locked = !isUnlocked(selChar), u = UNLOCKS[selChar], st = $('btn-start');
  st.textContent = locked ? 'UNLOCK · ' + u.cost + ' ★' : 'COOK!';
  st.classList.toggle('off', locked && meta.stars < u.cost);
  const ch = CHARS[selChar], info = $('cinfo'); info.textContent = '';
  if (locked) {
    const p0 = el('p', 'locknote'), e0 = el('em'); e0.textContent = 'Locked  ';
    p0.append(e0, document.createTextNode(u.text + ', or spend ' + u.cost + ' ★ (you have ' + meta.stars + ').'));
    info.append(p0);
  }
  const speed = ch.speed >= 250 ? 'Very fast' : ch.speed >= 235 ? 'Fast' : ch.speed >= 220 ? 'Normal speed' : 'Slow but sturdy';
  const head = el('div', 'cname'), nb = el('b'), ts = el('span');
  nb.textContent = ch.name; nb.style.color = ch.col; ts.textContent = ch.title; head.append(nb, ts);
  const tags = el('div', 'ctags');
  ['♥'.repeat(ch.hp / 2) + '  ' + ch.hp / 2 + ' hearts', speed, 'Starts with ' + WEAPONS[ch.weapon].name].forEach(t => { const s = el('span'); s.textContent = t; tags.append(s); });
  const p1 = el('p'), e1 = el('em'); e1.textContent = 'Passive  '; p1.append(e1, document.createTextNode(ch.passive));
  const p2 = el('p'), e2 = el('em'); e2.textContent = 'Ultimate · ' + ch.ult + '  '; e2.style.color = ch.col; p2.append(e2, document.createTextNode(ch.ultDesc));
  info.append(head, tags, p1, p2);
  if (COOP.on) coopCharsChanged();
}
$('ov-title').addEventListener('pointerdown', () => { Sound.init(); Sound.play('menu'); }, { once: true });
['chip-music', 'chip-music2'].forEach(id => $(id).addEventListener('click', () => { Sound.init(); Sound.setMusic(!Sound.musicOn); syncChips(); if (G.state === 'title') Sound.play('menu'); }));
['chip-sfx', 'chip-sfx2'].forEach(id => $(id).addEventListener('click', () => { Sound.init(); Sound.setSfx(!Sound.sfxOn); syncChips(); }));
['chip-vib', 'chip-vib2'].forEach(id => $(id).addEventListener('click', () => { Haptics.on = !Haptics.on; store.set('ccc_vib', Haptics.on); syncChips(); Haptics.buzz(40); }));
document.addEventListener('visibilitychange', () => { if (document.hidden && G.state === 'play') togglePause(); });

function resize() {
  DPR = Math.max(0.75, Math.min(2, window.devicePixelRatio || 1) * renderScale); W = window.innerWidth; H = window.innerHeight;
  cv.width = Math.round(W * DPR); cv.height = Math.round(H * DPR);
  ZOOM = H > W ? clamp(W / (10 * TILE), 0.5, 1.6) : clamp(Math.min(W / (14 * TILE), H / (9.5 * TILE)), 0.5, 1.6);
  const cs = getComputedStyle($('safe'));
  SAFE.t = parseFloat(cs.paddingTop) || 0; SAFE.r = parseFloat(cs.paddingRight) || 0; SAFE.b = parseFloat(cs.paddingBottom) || 0; SAFE.l = parseFloat(cs.paddingLeft) || 0;
}
window.addEventListener('resize', resize);

let lastT = performance.now();
function frame(now) {
  // schedule first, so one bad frame can never stop the game for good
  requestAnimationFrame(frame);
  try { step(now); } catch (err) { console.error('frame error', err); }
}
function step(now) {
  const frameMs = now - lastT;
  let dt = Math.min(0.05, frameMs / 1000); lastT = now;
  // adaptive quality: if gameplay frames average slower than ~50 fps, render at a lower resolution
  if (G.state === 'play' && frameMs > 0 && frameMs < 120) {
    perf.acc += frameMs; perf.n++;
    if (perf.n >= 120) {
      const avg = perf.acc / perf.n; perf.acc = 0; perf.n = 0;
      if (avg > 20 && renderScale > 0.6) { renderScale = Math.max(0.6, renderScale - 0.15); resize(); }
    }
  }
  // co-op guest: the partner's phone runs the kitchen; this phone mirrors it and sends its controls
  if (COOP.role === 'guest' && COOP.live) { guestStep(dt); render(); coopOverlay(); return; }
  if (COOP.role === 'host' && COOP.live) coopHostTick(dt);
  if (G.state === 'play') {
    // brief slow-motion on big hits (was a full freeze, which read as stutter)
    if (hitstop > 0) { hitstop -= dt; dt *= 0.15; }
    if (slowmo > 0) { slowmo -= dt; dt *= 0.35; }
    if (cine && cine.kind === 'death' && cine.t < 1.9) dt *= 0.6;
    if (dt > 0) update(dt);
  } else if (G.state === 'over') { P.koT += dt; G.t += dt; updateFX(dt); cam.shake = Math.max(0, cam.shake - dt * 30); }
  else if (G.state === 'win') { G.t += dt; updateFX(dt); }
  else if (G.state === 'title') updateTitle(dt);
  render();
  if (COOP.on) coopOverlay();
}

/* ----- boot ----- */
resize();
touchMode = window.matchMedia && window.matchMedia('(pointer: coarse)').matches;
setupTitleScene(); syncUI(); syncChips(); updateTitleText();
if (document.fonts && document.fonts.ready) document.fonts.ready.then(() => { if (G.state === 'title' && R) R.bg = renderRoomBG(R, theme); });
requestAnimationFrame(frame);
// test hooks
window.CCC = {
  get state() { return G.state; },
  god() { P.maxHp = P.hp = 99; },
  give(id) { grantPower(id); },
  ult() { P.ult = 1; },
  stars(n) { meta.stars += n; saveMeta(); updateTitleText(); },
  meta() { return JSON.parse(JSON.stringify(meta)); },
  weapon(id) { equipWeapon(id); },
  coins(n) { stats.coins += n; },
  toShop() { const s = F.rooms.find(r => r.type === 'shop'); if (s) { P.x = (CX + 0.5) * TILE; P.y = (RH - 2) * TILE; enterRoom(s, null); snapCamera(); } },
  drop() { const id = rollPower(); pickups.push({ type: 'power', id, x: P.x + 70, y: P.y, z: 10, vx: 0, vy: 0, vz: 300, t: 0, r: 8, seed: 1 }); return id; },
  floor(fi) { startFloor(fi); },
  toBoss() { const b = F.rooms.find(r => r.type === 'boss'); for (const r of F.rooms) r.seen = true; P.x = (CX + 0.5) * TILE; P.y = (RH - 2) * TILE; enterRoom(b, null); snapCamera(); },
  killAll() { enemies.forEach(e => killEnemy(e)); if (boss && !boss.dead) damageBoss(boss, 9999); },
  info() { return { room: R && R.type, enemies: enemies.length, boss: boss && { hp: boss.hp, state: boss.state, atk: boss.atk }, hp: P && P.hp, floor: F && F.fi, parts: parts.length }; },
};
