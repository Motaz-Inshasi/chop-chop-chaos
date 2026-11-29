/* ---------- Co-op ----------
   Two phones, one kitchen. The host phone runs the whole game (both chefs, every veggie) and sends the guest
   about 20 snapshots a second, plus the effects and sounds it made. The guest draws those snapshots with the
   normal drawing code and sends its controls back. Pairing and play need no internet: see net.js. */
Object.assign(COOP, {
  guest: null, remote: null, myPid: 0, partnerChar: null, iAmReady: false, myCode: '', waiting: null,
  fx: [], sfx: [], shake: 0, snapT: 0, snapN: 0, lastSnap: 0, inT: 0, gotSnap: false,
  gPlayers: {}, gEnemies: new Map(), lastRi: -1,
});
const r1 = v => Math.round(v * 10) / 10;
const r0 = v => Math.round(v);
let _uid = 0;
const uidOf = o => o.uid || (o.uid = ++_uid);

/* ===== effects and sounds made on the host are replayed on the guest ===== */
(() => {
  const PP = ['x', 'y', 'z', 'vx', 'vy', 'vz', 'g', 'life', 'size', 'color', 'type', 'drag', 'rot', 'spin', 'x2', 'y2'];
  const streaming = () => COOP.role === 'host' && COOP.live;
  const _addPart = addPart;
  addPart = function (o) {
    _addPart(o);
    if (streaming() && !o.amb && COOP.fx.length < 260) { const a = {}; for (const k of PP) if (o[k] !== undefined) a[k] = typeof o[k] === 'number' ? r1(o[k]) : o[k]; COOP.fx.push(a); }
  };
  const _floatText = floatText;
  floatText = function (x, y, txt, color, life, size) {
    _floatText(x, y, txt, color, life, size);
    if (streaming()) COOP.fx.push({ T: 1, x: r0(x), y: r0(y), txt, color, life, size });
  };
  const _splat = splatDecal;
  splatDecal = function (x, y, r, color) {
    _splat(x, y, r, color);
    if (streaming() && R && R.decals && R.decals.length) { const d = R.decals[R.decals.length - 1]; COOP.fx.push({ D: 1, x: r0(d.x), y: r0(d.y), r: r1(d.r), color: d.color, seed: d.seed }); }
  };
  const _shake = addShake;
  addShake = function (v) { _shake(v); if (streaming()) COOP.shake = Math.max(COOP.shake, v); };
  const _sfx = Sound.sfx, _play = Sound.play, _stop = Sound.stop, _jingle = Sound.jingle, _p2 = Sound.bossPhase2;
  Sound.sfx = n => { _sfx(n); if (streaming() && COOP.sfx.length < 24 && !COOP.sfx.includes(n)) COOP.sfx.push(n); };
  Sound.play = n => { _play(n); if (streaming()) Net.send('ev', { e: 'music', n }); };
  Sound.stop = () => { _stop(); if (streaming()) Net.send('ev', { e: 'stop' }); };
  Sound.jingle = n => { _jingle(n); if (streaming()) Net.send('ev', { e: 'jingle', n }); };
  Sound.bossPhase2 = () => { _p2(); if (streaming()) Net.send('ev', { e: 'p2' }); };
})();

/* ===== host: what the guest needs ===== */
const PL_KEYS = ['pid', 'char', 'x', 'y', 'r', 'vx', 'vy', 'hp', 'maxHp', 'aim', 'facing', 'moving', 'walkT', 'blinkT', 'dashT', 'dashCd', 'dashCdMax', 'iframes',
  'recoil', 'muzzleT', 'koT', 'dead', 'reviveT', 'weapons', 'wi', 'belt', 'pw', 'shieldHits', 'ult', 'ultT', 'ultDur', 'ultKind', 'panDone', 'enterT'];
const BOSS_KEYS = ['name', 'title', 'kind', 'color', 'bullet', 'r', 'x', 'y', 'z', 'hp', 'maxHp', 'state', 'st', 'atk', 'sub', 'at', 'n', 'phase2', 'flash', 'landT',
  'roarT', 'look', 'aimA', 'tx', 'ty', 'rollSpin', 'resistT', 'dead', 'dying', 'spin', 'bounces', 't'];
function packObj(o, keys) { const a = {}; for (const k of keys) { const v = o[k]; if (v === undefined) continue; a[k] = typeof v === 'number' ? Math.round(v * 100) / 100 : v; } return a; }
function packPlayer(p) {
  const a = packObj(p, PL_KEYS);
  a.useq = p.ultSeq ? 1 : 0;
  if (p === COOP.remote) a.na = p.netAct || null;
  return a;
}
const b64tiles = t => btoa(String.fromCharCode(...t));
const unb64tiles = s => Uint8Array.from(atob(s), c => c.charCodeAt(0));
function coopSendStart() {
  Net.send('start', { players: PLAYERS.map(p => ({ pid: p.pid, char: p.char })), you: 1 });
}
function coopSendFloor() {
  if (!COOP.live) return;
  Net.send('floor', { fi: F.fi, start: F.rooms.indexOf(F.start), rooms: F.rooms.map(r => ({ gx: r.gx, gy: r.gy, type: r.type, d: Object.fromEntries(Object.keys(r.doors).map(k => [k, F.rooms.indexOf(r.doors[k])])) })) });
}
function coopSendRoom() {
  if (!COOP.live || !R) return;
  const r = R;
  Net.send('room', {
    i: F.rooms.indexOf(r), tiles: b64tiles(r.tiles), props: r.props.map(p => [p.tx, p.ty, p.hp, p.kind]),
    decals: (r.decals || []).map(d => [r0(d.x), r0(d.y), r1(d.r), d.color, d.seed]),
    vendor: r.vendor ? [r.vendor.x, r.vendor.y] : null, shop: r.shop ? r.shop.map(it => [it.kind, it.id, it.price, it.x, it.y, it.sold ? 1 : 0]) : null,
  });
}
function coopSendEnd(win) { Net.send('end', { win, stats: Object.assign({}, stats) }); }
function buildSnap() {
  const s = { n: ++COOP.snapN, st: G.state, ri: F ? F.rooms.indexOf(R) : -1 };
  s.pl = PLAYERS.map(packPlayer);
  s.en = enemies.map(e => [uidOf(e), e.type, r1(e.x), r1(e.y), r1(e.r), r1(e.baseR), e.state, r1(e.st), e.flash > 0 ? 1 : 0, r1(e.lookX), r1(e.lookY), r1(e.wob), e.elite ? 1 : 0, r1(e.hitT || 0), r1(e.popT || 0), r1(e.dir || 0), r1(e.aimA || 0), e.burnT > 0 ? 1 : 0, e.slowT > 0 ? 1 : 0]);
  s.pb = pbul.map(b => [r0(b.x), r0(b.y), r0(b.vx), r0(b.vy), r1(b.r), b.kind, b.col, b.skin || 0, r1(b.rot), r1(b.age), r1(b.life), b.ret ? 1 : 0]);
  s.eb = ebul.map(b => [r0(b.x), r0(b.y), r0(b.vx), r0(b.vy), r1(b.r), b.kind, r1(b.rot), b.spin || 0, r1(b.seed), b.col]);
  s.bo = boss ? packObj(boss, BOSS_KEYS) : null;
  s.pk = pickups.map(k => [uidOf(k), k.type, k.id || 0, r0(k.x), r0(k.y), r0(k.z || 0), r1(k.t), r1(k.seed || 0)]);
  s.mo = mortars.map(m => [r0(m.sx), r0(m.sy), r0(m.tx), r0(m.ty), r1(m.t), m.dur, m.col || 0]);
  s.hz = hazards.map(h => [r0(h.x), r0(h.y), h.r, r1(h.life), h.max]);
  s.ic = icicles.map(i => [r0(i.x), r0(i.y), r1(i.t), i.dur, i.big ? 1 : 0]);
  s.ve = vents.map(v => [r0(v.x), r0(v.y), r1(v.t), v.warn]);
  s.tu = turrets.map(t => [r0(t.x), r0(t.y), r1(t.t), t.max, r1(t.recoil)]);
  if (R) s.rm = {
    lk: R.locked ? 1 : 0, lt: r1(R.lockT || 0),
    ch: R.chest ? [R.chest.x, R.chest.y, R.chest.open ? 1 : 0, r1(R.chest.t), R.chest.tier] : 0,
    cl: R.cloche ? [R.cloche.x, R.cloche.y, R.cloche.open ? 1 : 0, r1(R.cloche.t)] : 0,
    ha: R.hatch ? [R.hatch.x, R.hatch.y, r1(R.hatch.t), R.hatch.used ? 1 : 0] : 0,
    pr: R.props.map(p => [p.tx, p.ty, p.hp, p.kind, r1(p.flash || 0)]),
    sh: R.shop ? R.shop.map(it => (it.sold ? 1 : 0)) : 0,
    vs: R.vendor ? [R.vendor.say, r1(R.vendor.sayT)] : 0,
  };
  if (F) s.mm = F.rooms.map(r => (r.seen ? 1 : 0) | (r.visited ? 2 : 0) | (r.cleared ? 4 : 0)).join('');
  s.co = stats.coins; s.fl = stats.floor; s.tm = r1(stats.time);
  s.bn = banner ? [banner.title, banner.sub, r1(banner.t), banner.dur] : 0;
  s.ci = cine ? [cine.kind, r1(cine.t), cine.dur] : 0;
  s.tr = trans ? [r1(trans.t), trans.dur] : 0;
  s.wf = r1(whiteFlash);
  s.fx = COOP.fx; COOP.fx = [];
  s.sx = COOP.sfx; COOP.sfx = [];
  s.sk = COOP.shake; COOP.shake = 0;
  return s;
}
function coopHostTick(dt) {
  const ni = COOP.remote && COOP.remote.net;
  if (ni && performance.now() - (ni.at || 0) > 600) { ni.mx = ni.my = 0; ni.fire = false; } // controls went quiet: stand still
  COOP.snapT -= dt;
  if (COOP.snapT > 0) return;
  COOP.snapT = 0.05;
  if (!Net.send('s', buildSnap(), true)) { COOP.fx = []; COOP.sfx = []; }
}

/* ===== guest: mirror the host's kitchen ===== */
function guestReset() {
  COOP.gPlayers = {}; COOP.gEnemies = new Map(); COOP.lastSnap = 0; COOP.gotSnap = false; COOP.lastRi = -1;
  PLAYERS = []; enemies = []; pbul = []; ebul = []; pickups = []; mortars = []; hazards = []; icicles = []; vents = []; turrets = [];
  boss = null; banner = null; trans = null; cine = null; parts = []; texts = []; toast = null; act = null;
  $('btn-again').textContent = 'Cook again';
}
function guestApply(s) {
  if (s.n <= COOP.lastSnap) return; // older snapshot arriving late
  COOP.lastSnap = s.n; COOP.gotSnap = true;
  // game state (pause / recipe / play)
  if (s.st !== G.state && ['play', 'pause', 'recipe'].includes(s.st) && ['play', 'pause', 'recipe'].includes(G.state)) {
    G.state = s.st; $('ov-pause').hidden = s.st !== 'pause'; syncUI();
  }
  // chefs
  const list = [];
  for (const o of s.pl) {
    let p = COOP.gPlayers[o.pid];
    const fresh = !p;
    if (!p) { p = newPlayer(o.char); COOP.gPlayers[o.pid] = p; }
    const px = p.x, py = p.y;
    Object.assign(p, o);
    p.tx = o.x; p.ty = o.y; p.ultSeq = o.useq ? {} : null;
    if (!fresh && dist2(px, py, o.x, o.y) < 160 * 160) { p.x = px; p.y = py; }
    list.push(p);
  }
  PLAYERS = list;
  ME = COOP.gPlayers[COOP.myPid] || list[0]; P = ME;
  const na = ME && ME.na;
  act = na ? { kind: na.kind, x: na.x, y: na.y, verb: na.verb, k: na.k, it: na.it } : null;
  // veggies (kept by id, so they glide between snapshots)
  const map = new Map(), en = [];
  for (const a of s.en) {
    const [uid, type, x, y, r, baseR, state, st, fl, lookX, lookY, wob, elite, hitT, popT, dir, aimA, burn, slow] = a;
    let e = COOP.gEnemies.get(uid);
    const fresh = !e;
    if (!e) e = { uid, t: rand(10), x, y };
    const px = e.x, py = e.y;
    Object.assign(e, { type, r, baseR, state, st, flash: fl ? 0.05 : 0, lookX, lookY, wob, elite: !!elite, hitT, popT, dir, aimA, burnT: burn, slowT: slow, tx: x, ty: y, dead: false });
    if (fresh || dist2(px, py, x, y) > 140 * 140) { e.x = x; e.y = y; }
    map.set(uid, e); en.push(e);
  }
  COOP.gEnemies = map; enemies = en;
  pbul = s.pb.map(([x, y, vx, vy, r, kind, col, skin, rot, age, life, ret]) => ({ x, y, vx, vy, r, r0: r, kind, col, skin: skin || undefined, rot, age, life, ret }));
  ebul = s.eb.map(([x, y, vx, vy, r, kind, rot, spin, seed, col]) => ({ x, y, vx, vy, r, kind, rot, spin, seed, col, life: 1 }));
  if (s.bo) {
    const fresh = !boss, px = boss && boss.x, py = boss && boss.y;
    if (!boss) boss = {};
    Object.assign(boss, s.bo); boss.tx2 = s.bo.x; boss.ty2 = s.bo.y;
    if (!fresh && dist2(px, py, s.bo.x, s.bo.y) < 200 * 200) { boss.x = px; boss.y = py; }
  } else boss = null;
  pickups = s.pk.map(([uid, type, id, x, y, z, t, seed]) => ({ uid, type, id: id || undefined, x, y, z, t, seed, r: 6, vx: 0, vy: 0, vz: 0 }));
  mortars = s.mo.map(([sx, sy, tx, ty, t, dur, col]) => ({ sx, sy, tx, ty, t, dur, col: col || undefined }));
  hazards = s.hz.map(([x, y, r, life, max]) => ({ x, y, r, life, max }));
  icicles = s.ic.map(([x, y, t, dur, big]) => ({ x, y, t, dur, big: !!big }));
  vents = s.ve.map(([x, y, t, warn]) => ({ x, y, t, warn }));
  turrets = s.tu.map(([x, y, t, max, recoil]) => ({ x, y, t, max, recoil }));
  // the room
  if (R && s.rm) {
    const m = s.rm;
    R.locked = !!m.lk; R.lockT = m.lt; R.pickups = pickups;
    R.chest = m.ch ? { x: m.ch[0], y: m.ch[1], open: !!m.ch[2], t: m.ch[3], tier: m.ch[4] } : null;
    R.cloche = m.cl ? { x: m.cl[0], y: m.cl[1], open: !!m.cl[2], t: m.cl[3] } : null;
    R.hatch = m.ha ? { x: m.ha[0], y: m.ha[1], t: m.ha[2], used: !!m.ha[3] } : null;
    R.props = m.pr.map(([tx, ty, hp, kind, flash]) => ({ tx, ty, hp, kind, flash }));
    if (R.shop && m.sh) R.shop.forEach((it, i) => { it.sold = !!m.sh[i]; });
    if (R.vendor && m.vs) { R.vendor.say = m.vs[0]; R.vendor.sayT = m.vs[1]; }
  }
  if (F && s.mm) F.rooms.forEach((r, i) => { const v = +s.mm[i] || 0; r.seen = !!(v & 1); r.visited = !!(v & 2); r.cleared = !!(v & 4); });
  stats.coins = s.co; stats.floor = s.fl; stats.time = s.tm;
  banner = s.bn ? { title: s.bn[0], sub: s.bn[1], t: s.bn[2], dur: s.bn[3] } : null;
  cine = s.ci ? { kind: s.ci[0], t: s.ci[1], dur: s.ci[2] } : null;
  trans = s.tr ? { t: s.tr[0], dur: s.tr[1], did: true, mid: () => {} } : null;
  whiteFlash = Math.max(whiteFlash, s.wf || 0);
  // effects, texts, splats and sounds made since the last snapshot
  for (const f of s.fx) {
    if (f.T) floatText(f.x, f.y, f.txt, f.color, f.life, f.size);
    else if (f.D) { if (R) { const d = { x: f.x, y: f.y, r: f.r, color: f.color, seed: f.seed }; (R.decals = R.decals || []).push(d); if (R.decals.length > 400) R.decals.shift(); if (R.bgc) drawDecal(R.bgc, d); } }
    else addPart(f);
  }
  for (const n of s.sx) Sound.sfx(n);
  if (s.sk) addShake(s.sk);
  if (s.ri !== COOP.lastRi && ME) { COOP.lastRi = s.ri; snapCamera(); }
}
function guestStep(dt) {
  G.t += dt;
  const k = 1 - Math.exp(-dt * 16);
  for (const p of PLAYERS) {
    if (p.tx === undefined) continue;
    if (p.moving && !p.dead) { p.tx += (p.vx || 0) * dt; p.ty += (p.vy || 0) * dt; } // keep gliding between snapshots
    p.x += (p.tx - p.x) * k; p.y += (p.ty - p.y) * k; p.walkT += p.moving ? dt : 0;
    p.muzzleT = (p.muzzleT || 0) - dt; p.blinkT -= dt; if (p.blinkT < -0.12) p.blinkT = rand(2, 4.5);
  }
  for (const e of enemies) { e.t += dt; e.x += (e.tx - e.x) * k; e.y += (e.ty - e.y) * k; }
  if (boss && boss.tx2 !== undefined) { boss.x += (boss.tx2 - boss.x) * k; boss.y += (boss.ty2 - boss.y) * k; }
  for (const b of pbul) { b.x += b.vx * dt; b.y += b.vy * dt; b.age += dt; b.life -= dt; b.rot += dt * (b.kind === 'wheel' ? 14 : 10); }
  for (const b of ebul) { b.x += b.vx * dt; b.y += b.vy * dt; b.rot += dt * (b.spin || 0); }
  for (const k2 of pickups) k2.t += dt;
  for (const m of mortars) m.t = Math.min(m.dur, m.t + dt);
  for (const i of icicles) i.t += dt;
  if (banner) banner.t += dt;
  if (cine) cine.t += dt;
  if (R && R.locked) R.lockT += dt;
  if (R && R.chest) R.chest.t += dt;
  updateFX(dt);
  if (P) updateCamera(dt);
  guestSendInput(dt);
}
function guestSendInput(dt) {
  if (G.state !== 'play' || !ME) return;
  if (wantDash) { coopGuestAction('dash'); wantDash = false; }
  if (wantSwap) { coopGuestAction('swap'); wantSwap = false; }
  if (wantAct) { coopGuestAction('act'); wantAct = false; }
  COOP.inT -= dt;
  if (COOP.inT > 0) return;
  COOP.inT = 1 / 30;
  const [mx, my] = moveInput();
  let aim = null;
  if (!touchMode && mouse.moved) { const Z = ZOOM * cam.zm, wx = (mouse.x - W / 2) / Z + cam.x, wy = (mouse.y - H / 2) / Z + cam.y; aim = r1(Math.atan2(wy - (ME.y - 18), wx - ME.x) * 10) / 10; }
  const fire = touchMode ? tbtn.fire : (mouse.down || keys.j);
  Net.send('in', { mx: r1(mx), my: r1(my), aim, auto: touchMode ? 1 : 0, fire: fire ? 1 : 0 }, true);
}
function coopGuestAction(a, i) { Net.send('a', { a, i }); }

/* ===== messages ===== */
Net.on('in', d => { const p = COOP.remote; if (!p) return; const ni = p.net || (p.net = {}); ni.mx = d.mx; ni.my = d.my; ni.aim = d.aim; ni.auto = d.auto; ni.fire = !!d.fire; ni.at = performance.now(); });
Net.on('a', d => {
  if (COOP.role !== 'host') return;
  const p = COOP.remote, ni = p ? (p.net || (p.net = {})) : null;
  if (d.a === 'pause') { if (G.state === 'play') togglePause(); return; }
  if (d.a === 'resume') { if (G.state === 'pause') togglePause(); return; }
  if (!ni) return;
  if (d.a === 'dash') ni.dash = true;
  else if (d.a === 'swap') ni.swap = true;
  else if (d.a === 'act') ni.act = true;
  else if (d.a === 'ult') ni.ult = true;
  else if (d.a === 'use') ni.use = d.i;
  else if (d.a === 'wi') ni.wi = d.i;
});
Net.on('ready', d => { if (COOP.role !== 'host') return; COOP.guest = d; COOP.partnerChar = d.char; updateCharSelect(); });
Net.on('pick', d => { if (COOP.role !== 'guest') return; COOP.partnerChar = d.char; if (!$('ov-chars').hidden) updateCharSelect(); });
Net.on('start', d => {
  if (COOP.role !== 'guest') return;
  guestReset();
  COOP.myPid = d.you; COOP.live = true;
  stats = { kills: 0, coins: 0, tipsEarned: 0, time: 0, floor: 1, bosses: 0 };
  G.runActive = true; lastReward = null;
  ['ov-title', 'ov-chars', 'ov-end', 'ov-coop', 'ov-pause', 'ov-recipe', 'ov-upgrades'].forEach(id => { $(id).hidden = true; });
  G.state = 'play'; syncUI(); phoneFullscreen();
});
Net.on('floor', d => {
  if (COOP.role !== 'guest') return;
  theme = THEMES[d.fi];
  const rooms = d.rooms.map(o => ({ gx: o.gx, gy: o.gy, type: o.type, doors: {}, seen: false, visited: false, cleared: false, pickups: [], props: [], decals: [], tiles: new Uint8Array(RW * RH) }));
  d.rooms.forEach((o, i) => { for (const k in o.d) rooms[i].doors[k] = rooms[o.d[k]]; });
  F = { fi: d.fi, rooms, start: rooms[d.start] };
  stats.floor = d.fi + 1;
});
Net.on('room', d => {
  if (COOP.role !== 'guest' || !F) return;
  const r = F.rooms[d.i];
  r.tiles = unb64tiles(d.tiles);
  r.props = d.props.map(([tx, ty, hp, kind]) => ({ tx, ty, hp, kind, flash: 0 }));
  r.decals = d.decals.map(([x, y, rr2, color, seed]) => ({ x, y, r: rr2, color, seed }));
  r.vendor = d.vendor ? { x: d.vendor[0], y: d.vendor[1], say: '', sayT: 0 } : null;
  r.shop = d.shop ? d.shop.map(([kind, id, price, x, y, sold]) => ({ kind, id, price, x, y, sold: !!sold })) : null;
  if (R && R !== r) { R.bg = null; R.bgc = null; }
  R = r; r.bg = null; r.bgc = null; r.lights = [];
  enemies = []; pbul = []; ebul = []; mortars = []; hazards = []; icicles = []; vents = []; turrets = []; COOP.gEnemies = new Map();
});
Net.on('s', d => { if (COOP.role === 'guest' && COOP.live && F && R) guestApply(d); });
Net.on('ev', d => {
  if (COOP.role !== 'guest') return;
  if (d.e === 'music') Sound.play(d.n);
  else if (d.e === 'stop') Sound.stop();
  else if (d.e === 'jingle') Sound.jingle(d.n);
  else if (d.e === 'p2') Sound.bossPhase2();
  else applyPlayerFx(d);
});
Net.on('end', d => {
  if (COOP.role !== 'guest') return;
  stats = d.stats;
  G.state = d.win ? 'win' : 'over'; syncUI(); $('ov-pause').hidden = true;
  if (ME && !d.win) ME.dead = true;
  saveBest(d.win); lastReward = settleRun(d.win);
  setTimeout(() => { if (COOP.role === 'guest') { showEnd(d.win); $('btn-again').textContent = 'Waiting for host…'; } }, 1100);
});
Net.on('bye', () => coopPartnerGone('Your partner left the kitchen.'));

/* ===== connection state ===== */
Net.onState = (s, why) => {
  if (s === 'connected') {
    Sound.init();
    coopSetMsg('Connected! Pick your chefs.');
    setTimeout(() => {
      $('ov-coop').hidden = true; Scanner.stop();
      COOP.partnerChar = null; COOP.iAmReady = false; COOP.guest = null; COOP.sentPick = null; COOP.sentReady = null;
      $('ov-title').hidden = true; buildCharSelect(); $('ov-chars').hidden = false;
      if (COOP.role === 'host') Net.send('pick', { char: selChar });
    }, 600);
  } else if (s === 'failed') {
    coopSetMsg('Could not connect. Make sure both phones are on the same Wi-Fi or hotspot, then try again.', true);
    coopShowChoose();
  } else if (s === 'lost') coopPartnerGone('Lost the connection to your partner.');
};
function coopPartnerGone(msg) {
  const wasHost = COOP.role === 'host', live = COOP.live;
  Net.close(); Scanner.stop();
  if (wasHost && live && G.state !== 'title') {
    // keep cooking alone
    PLAYERS = PLAYERS.filter(p => p === ME);
    COOP.on = false; COOP.role = null; COOP.live = false; COOP.remote = null; COOP.guest = null;
    toast = { title: 'PARTNER LEFT', sub: 'You are cooking solo now', col: '#ff6a5e', t: 0, dur: 2.6 };
    return;
  }
  COOP.on = false; COOP.role = null; COOP.live = false; COOP.remote = null; COOP.guest = null;
  ['ov-chars', 'ov-coop', 'ov-pause', 'ov-end', 'ov-recipe'].forEach(id => { $(id).hidden = true; });
  $('btn-again').textContent = 'Cook again';
  if (G.runActive && !wasHost) settleRun(false);
  G.state = 'title'; setupTitleScene(); syncUI(); Sound.play('menu');
  $('ov-title').hidden = false; updateTitleText();
  $('title-best').textContent = msg;
}
function coopLeave() {
  if (Net.connected) Net.send('bye', {});
  const wasGuest = COOP.role === 'guest';
  setTimeout(() => Net.close(), 120);
  Scanner.stop();
  COOP.on = false; COOP.role = null; COOP.live = false; COOP.remote = null; COOP.guest = null; COOP.iAmReady = false;
  $('ov-coop').hidden = true; $('btn-again').textContent = 'Cook again';
  if (wasGuest) { PLAYERS = []; }
}

/* ===== lobby: chef select in co-op ===== */
function coopCharsChanged() {
  const st = $('btn-start'), note = $('chars-stars');
  const partner = COOP.partnerChar ? CHARS[COOP.partnerChar].name : null;
  if (COOP.role === 'host') {
    if (COOP.sentPick !== selChar) { COOP.sentPick = selChar; Net.send('pick', { char: selChar }); }
    note.textContent = '★ ' + meta.stars + '  ·  Partner: ' + (COOP.guest ? partner + ' ✓' : 'choosing…');
    if (isUnlocked(selChar)) { st.textContent = COOP.guest ? 'COOK!' : 'WAITING…'; st.classList.toggle('off', !COOP.guest); }
  } else if (COOP.role === 'guest') {
    note.textContent = '★ ' + meta.stars + '  ·  Host: ' + (partner || 'choosing…');
    if (isUnlocked(selChar)) { st.textContent = COOP.iAmReady ? 'READY ✓' : 'READY!'; st.classList.remove('off'); }
    // changing chef after saying ready re-sends the pick (only when it actually changed)
    if (COOP.iAmReady && isUnlocked(selChar) && COOP.sentReady !== selChar) { COOP.sentReady = selChar; Net.send('ready', { char: selChar, up: meta.up }); }
  }
}
function coopStartPressed() {
  if (COOP.role === 'host') {
    if (!COOP.guest) { Sound.sfx('deny'); return; }
    $('ov-chars').hidden = true; newRun();
  } else if (COOP.role === 'guest') {
    COOP.iAmReady = true; Sound.sfx('buy');
    updateCharSelect();
  }
}

/* ===== lobby: pairing screen ===== */
const coopBase = () => location.origin + location.pathname;
function coopExtract(text) {
  const t = String(text || '').trim(), m = t.match(/[#&?]([ja])=([^&\s]+)/);
  return m ? decodeURIComponent(m[2]) : t;
}
function coopSetMsg(msg, bad) { const el = $('coop-msg'); el.textContent = msg; el.classList.toggle('bad', !!bad); }
function coopSteps(lines) { const ol = $('coop-steps'); ol.innerHTML = ''; lines.forEach(l => { const li = el('li'); li.textContent = l; ol.append(li); }); ol.hidden = !lines.length; }
function coopShowQR(text) { const c = $('coop-qr'); QR.draw(c, text); c.hidden = false; $('coop-cam').hidden = true; }
function coopShowChoose() {
  Scanner.stop();
  $('coop-qr').hidden = true; $('coop-cam').hidden = true; $('btn-scan').hidden = true;
  $('btn-host').hidden = false; $('btn-join').hidden = false;
  coopSteps([]);
}
function coopOpen() {
  Sound.init();
  if (!Net.supported()) { $('title-best').textContent = 'Co-op needs a newer browser (WebRTC).'; return; }
  $('ov-title').hidden = true; $('ov-coop').hidden = false;
  coopSetMsg('Two phones, one kitchen. Connect both phones to the same Wi-Fi or hotspot. No internet needed.');
  $('coop-code').value = ''; coopShowChoose();
}
async function coopHost() {
  Sound.init(); phoneFullscreen();
  COOP.on = true; COOP.role = 'host'; COOP.waiting = 'reply';
  $('btn-host').hidden = true; $('btn-join').hidden = true;
  coopSetMsg('Getting the kitchen ready…');
  await Net.warmCamera();
  try {
    const code = await Net.host();
    if (!code.split('.')[5]) { coopSetMsg('This phone is not on a Wi-Fi or hotspot. Connect it, then try again.', true); coopShowChoose(); return; }
    COOP.myCode = code;
    coopShowQR(coopBase() + '#j=' + code);
    coopSetMsg('You are the host.');
    coopSteps(['On the other phone: open Chop Chop Chaos, tap CO-OP, then JOIN, and scan this code.', 'Then tap SCAN REPLY here and scan the code on their screen.']);
    $('btn-scan').hidden = false;
  } catch (e) { coopSetMsg('Could not start hosting: ' + e.message, true); coopShowChoose(); }
}
async function coopJoin(code) {
  Sound.init(); phoneFullscreen();
  COOP.on = true; COOP.role = 'guest'; COOP.waiting = 'host';
  $('btn-host').hidden = true; $('btn-join').hidden = true;
  if (code) return coopJoinWith(code);
  coopSetMsg('Scan the code on the host phone.');
  coopSteps([]);
  coopScan(text => coopJoinWith(coopExtract(text)));
}
async function coopJoinWith(code) {
  try {
    coopSetMsg('Joining…');
    const ans = await Net.join(code);
    COOP.myCode = ans; COOP.waiting = null;
    coopShowQR(coopBase() + '#a=' + ans);
    coopSetMsg('Almost there!');
    coopSteps(['Now let the host tap SCAN REPLY and scan this code.', 'You will connect as soon as they do.']);
  } catch (e) { coopSetMsg('That code did not work (' + e.message + '). Try scanning again.', true); coopShowChoose(); }
}
async function coopAcceptReply(code) {
  try { coopSetMsg('Connecting…'); await Net.accept(code); COOP.waiting = null; }
  catch (e) { coopSetMsg('That reply did not work (' + e.message + '). Scan it again.', true); $('btn-scan').hidden = false; }
}
function coopScan(onCode) {
  if (!Scanner.supported()) {
    coopSetMsg('This browser cannot scan here. Open your phone camera app and point it at the code, or paste the code under "Can\'t scan?".', true);
    return;
  }
  const v = $('coop-cam');
  $('coop-qr').hidden = true; v.hidden = false;
  Scanner.start(v, text => { v.hidden = true; onCode(text); }).catch(() => { v.hidden = true; coopSetMsg('The camera is blocked. Allow camera access, or paste the code under "Can\'t scan?".', true); });
}
$('btn-coop').addEventListener('click', coopOpen);
$('btn-host').addEventListener('click', coopHost);
$('btn-join').addEventListener('click', () => coopJoin(null));
$('btn-scan').addEventListener('click', () => { $('btn-scan').hidden = true; coopSetMsg('Scan the code on your partner\'s screen.'); coopScan(text => coopAcceptReply(coopExtract(text))); });
$('btn-coop-back').addEventListener('click', () => { coopLeave(); $('ov-title').hidden = false; });
$('btn-code-use').addEventListener('click', () => {
  const code = coopExtract($('coop-code').value);
  if (!code) return;
  Scanner.stop(); $('coop-cam').hidden = true;
  if (COOP.role === 'host' && COOP.waiting === 'reply') coopAcceptReply(code);
  else if (!COOP.role || COOP.role === 'guest') { if (!COOP.role) { COOP.on = true; COOP.role = 'guest'; $('btn-host').hidden = true; $('btn-join').hidden = true; } coopJoinWith(code); }
});
$('btn-code-copy').addEventListener('click', () => {
  if (!COOP.myCode) return;
  const done = () => { $('btn-code-copy').textContent = 'Copied!'; setTimeout(() => { $('btn-code-copy').textContent = 'Copy my code'; }, 1500); };
  if (navigator.clipboard) navigator.clipboard.writeText(COOP.myCode).then(done, () => { $('coop-code').value = COOP.myCode; });
  else $('coop-code').value = COOP.myCode;
});
// A reply scanned with the phone's own camera app opens a second tab: hand the code to the game tab and stop.
const coopChannel = typeof BroadcastChannel === 'function' ? new BroadcastChannel('ccc-coop') : null;
if (coopChannel) coopChannel.onmessage = e => { if (e.data && e.data.a && COOP.role === 'host' && COOP.waiting === 'reply') { Scanner.stop(); $('coop-cam').hidden = true; coopAcceptReply(e.data.a); } };
(() => {
  const m = location.hash.match(/^#([ja])=(.+)$/);
  if (!m) return;
  history.replaceState(null, '', location.pathname + location.search);
  const code = decodeURIComponent(m[2]);
  if (m[1] === 'j') { coopOpen(); coopJoin(code); }
  else {
    if (coopChannel) coopChannel.postMessage({ a: code });
    coopOpen(); $('btn-host').hidden = true; $('btn-join').hidden = true;
    coopSetMsg('Reply sent to the game. Switch back to the Chop Chop Chaos tab that is hosting.');
  }
})();

/* ===== drawing helpers for co-op ===== */
function drawCoopTag(c, p) {
  const ch = CHARS[p.char];
  if (p.dead) {
    const k = clamp((p.reviveT || 0) / REVIVE_TIME, 0, 1);
    c.lineWidth = 5; c.strokeStyle = 'rgba(29,20,32,0.7)'; circ(c, p.x, p.y - 64, 18); c.stroke();
    if (k > 0) { c.beginPath(); c.arc(p.x, p.y - 64, 18, -Math.PI / 2, -Math.PI / 2 + TAU * k); c.strokeStyle = '#8fdcc8'; c.lineCap = 'round'; c.stroke(); }
    otext(c, k > 0 ? 'REVIVING' : 'HELP!', p.x, p.y - 92 + Math.sin(G.t * 6) * 2, 14, k > 0 ? '#8fdcc8' : '#ff6a5e', 'center', 4);
    return;
  }
  if (p === ME) return;
  otext(c, ch.name.split(' ')[0].toUpperCase(), p.x, p.y - 78, 12, ch.col, 'center', 4);
}
function drawPartnerHUD(c, L, T) {
  const o = PLAYERS.find(p => p !== P);
  if (!o) return;
  const ch = CHARS[o.char], hearts = Math.ceil(o.maxHp / 2), x0 = L + Math.ceil(P.maxHp / 2) * 30 + 30, y = T + 16;
  const w = 46 + hearts * 16;
  c.fillStyle = 'rgba(29,20,32,0.72)'; rr(c, x0 - 6, y - 14, w, 28, 14); c.fill(); c.lineWidth = 2.5; c.strokeStyle = ch.col; c.stroke();
  otext(c, ch.name.split(' ')[0].toUpperCase(), x0 + 2, y, 11, ch.col, 'left', 3);
  if (o.dead) otext(c, 'DOWN!', x0 + 46, y, 12, Math.floor(G.t * 4) % 2 ? '#ff6a5e' : '#fff4e0', 'left', 3);
  else for (let i = 0; i < hearts; i++) {
    const hx = x0 + 52 + i * 16, fill = clamp((o.hp - i * 2) / 2, 0, 1), s = 6;
    heartPath(c, hx, y, s); fs(c, '#4a3446', 2);
    if (fill > 0) { c.save(); heartPath(c, hx, y, s); c.clip(); c.fillStyle = '#ef4b3f'; c.fillRect(hx - s * 1.5, y - s * 1.5, s * 3 * fill, s * 3); c.restore(); heartPath(c, hx, y, s); c.lineWidth = 2; c.strokeStyle = INK; c.stroke(); }
  }
  // arrow at the screen edge when the partner is out of view
  const Z = ZOOM * cam.zm, sx = (o.x - cam.x) * Z + W / 2, sy = (o.y - 30 - cam.y) * Z + H / 2, m = 26;
  if (sx < m || sx > W - m || sy < m || sy > H - m) {
    const ax = clamp(sx, m, W - m), ay = clamp(sy, m + 40, H - m), a = Math.atan2(sy - ay, sx - ax);
    c.save(); c.translate(ax, ay); c.rotate(a);
    c.beginPath(); c.moveTo(14, 0); c.lineTo(-8, -10); c.lineTo(-8, 10); c.closePath(); fs(c, o.dead ? '#ff6a5e' : ch.col, 3);
    c.restore();
  }
}
function coopOverlay() {
  if (COOP.role !== 'guest' || !COOP.live) return;
  const c = X;
  c.setTransform(DPR, 0, 0, DPR, 0, 0);
  let msg = null;
  if (!COOP.gotSnap) msg = 'Waiting for the host…';
  else if (G.state === 'recipe') msg = 'Your partner is picking a dish for the team…';
  if (!msg) return;
  c.font = '18px ' + FONT_D; const mw = c.measureText(msg).width + 40, y = H * 0.32;
  c.fillStyle = 'rgba(24,16,28,0.88)'; rr(c, W / 2 - mw / 2, y - 22, mw, 44, 22); c.fill(); c.lineWidth = 3; c.strokeStyle = '#ffdf5a'; c.stroke();
  otext(c, msg, W / 2, y, 18, '#ffdf5a', 'center', 4);
}

/* test hooks for co-op */
window.CCC.coop = {
  get state() { return { on: COOP.on, role: COOP.role, live: COOP.live, connected: Net.connected, code: COOP.myCode, players: PLAYERS.length, partner: COOP.partnerChar, guestReady: !!COOP.guest, gotSnap: COOP.gotSnap, gstate: G.state }; },
  host: () => coopHost(),
  join: code => coopJoin(code),
  accept: code => coopAcceptReply(code),
  ready: () => coopStartPressed(),
  start: () => coopStartPressed(),
};
