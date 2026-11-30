/* Runs inside the web game (injected by bake.mjs). Draws the game's own art into PNG sprite strips and renders its
   synth sounds to WAV, so the Godot version uses exactly the same characters and soundtrack.
   Every sprite is drawn at 2x. Each strip is `frames` cells of w x h world pixels; (ox, oy) is the anchor (feet). */
window.BAKE = (() => {
  const SC = 2;
  const out = {}, man = {};
  const noop = () => {};
  // the game's drop shadows, glows and floating "!" are added by Godot instead
  const swaps = { shadow: noop, glow: noop, otext: noop };
  const saved = {};
  function quiet(on) { for (const k in swaps) { if (on) { saved[k] = window[k]; window[k] = swaps[k]; } else window[k] = saved[k]; } }
  function sheet(name, n, w, h, ox, oy, fn, fps = 10) {
    const cv = document.createElement('canvas'); cv.width = n * w * SC; cv.height = h * SC;
    const c = cv.getContext('2d');
    for (let i = 0; i < n; i++) {
      c.save(); c.setTransform(SC, 0, 0, SC, i * w * SC, 0);
      c.beginPath(); c.rect(0, 0, w, h); c.clip(); c.translate(ox, oy);
      try { fn(c, i, n); } catch (e) { console.error('bake', name, e); }
      c.restore();
    }
    out[name] = cv.toDataURL('image/png').split(',')[1];
    man[name] = { frames: n, w, h, ox, oy, fps };
  }
  const per = (i, n, P) => (i / n) * P; // time for frame i of a loop of length P
  function chefs() {
    for (const id of Object.keys(CHARS)) {
      const body = (c, walk, ph, time, blink, ko) => {
        const p = { char: id, aim: 0 };
        const bob = walk ? Math.abs(Math.sin(ph)) * 3.5 : Math.sin(time * 2.6) * 0.8;
        const sq = walk ? 1 + Math.sin(ph * 2) * 0.035 : 1 + Math.sin(time * 2.6) * 0.02;
        const fa = walk ? Math.sin(ph) * 4 : 0;
        ell(c, -6 + fa, -3, 6, 4); fs(c, '#3b2a3f', 2.5);
        ell(c, 6 - fa, -3, 6, 4); fs(c, '#3b2a3f', 2.5);
        drawChefBody(c, p, time, 1, sq, bob, blink, ko);
      };
      const P = TAU / 2.6;
      sheet('chef_' + id + '_idle', 8, 72, 96, 36, 88, (c, i, n) => body(c, false, 0, per(i, n, P), false, false), 8 / P);
      sheet('chef_' + id + '_walk', 8, 72, 96, 36, 88, (c, i, n) => body(c, true, per(i, n, TAU), 0, false, false), 8 / (TAU / 16));
      sheet('chef_' + id + '_blink', 1, 72, 96, 36, 88, c => body(c, false, 0, 0, true, false));
      sheet('chef_' + id + '_ko', 1, 72, 96, 36, 88, c => body(c, false, 0, 0, false, true));
    }
  }
  function weapons() {
    for (const k of Object.keys(WEAPONS)) sheet('weapon_' + k, 1, 76, 40, 14, 20, c => { drawWeaponShape(c, k); circ(c, 0, 2, 4.5); fs(c, '#ffffff', 2.2); });
    sheet('pan', 1, 100, 40, 60, 20, c => drawPanShape(c));
    sheet('cleaver', 1, 60, 60, 30, 30, c => drawCleaverShape(c));
  }
  // [type, [[state, frames, period, timedStateLength]]]
  const ENEMY_ANIMS = {
    tomato: [['idle', 8, Math.PI / 7], ['wind', 8, 0.5, 0.5], ['charge', 1, 1], ['stun', 8, TAU / 6]],
    onion: [['idle', 8, TAU / 5], ['cry', 6, 0.5, 0.5]],
    egg: [['idle', 8, Math.PI / 9], ['fuse', 8, 0.7, 0.7]],
    sausage: [['idle', 8, TAU / 22], ['wind', 6, 0.45, 0.45]],
    cone: [['idle', 8, TAU / 3], ['wind', 6, 0.45, 0.45]],
    pea: [['idle', 8, TAU / 4]], peaMini: [['idle', 8, TAU / 6]],
    jalapeno: [['idle', 8, TAU / 10]],
    burger: [['idle', 8, TAU / 4], ['hop', 6, 0.55, 0.55]],
    broccoli: [['idle', 8, TAU / 6], ['flex', 4, 0.4, 0.4]],
    carrot: [['idle', 8, Math.PI / 8], ['aim', 4, 0.85, 0.85]],
    mouse: [['idle', 8, TAU / 22], ['pounce', 4, 0.3, 0.3]],
    bubbly: [['idle', 8, TAU / 3], ['shake', 8, 0.7, 0.7]],
  };
  function enemies() {
    for (const type in ENEMY_ANIMS) {
      const d = ENEMY[type];
      for (const [state, n, P, len] of ENEMY_ANIMS[type]) {
        sheet('enemy_' + type + '_' + state, n, 104, 112, 52, 100, (c, i) => {
          const t = per(i, n, P);
          const e = { type, x: 0, y: 0, r: d.r, baseR: d.r, state, st: len ? len * (1 - i / Math.max(1, n - 1)) : 0, t, wob: 0, lookX: 0.7, lookY: 0.7, flash: 0, dir: 0, aimA: 0, elite: false, hitT: 0, popT: 0 };
          ENEMY_DRAW[type](c, e, t);
        }, n / P);
      }
    }
    sheet('crown', 1, 28, 24, 14, 14, c => drawCrown(c, 0, 0, 0));
  }
  const BOSS_PER = { cabbage: TAU / 3, sundae: TAU / 4, chili: TAU / 3, fromage: TAU / 3 };
  function bosses() {
    BOSS_DEF.forEach(def => {
      for (const p2 of [false, true]) {
        const n = 8, P = BOSS_PER[def.kind];
        sheet('boss_' + def.kind + (p2 ? '_p2' : ''), n, 220, 220, 110, 196, (c, i) => {
          const t = per(i, n, P);
          const b = Object.assign({}, def, { x: 0, y: 0, z: 0, phase2: p2, flash: 0, look: [0.55, 0.83], landT: 0, roarT: 0, atk: null, sub: 0, rollSpin: 0, maxHp: def.hp });
          if (def.kind === 'cabbage') drawCabbage(c, b, t); else if (def.kind === 'sundae') drawSundae(c, b, t); else if (def.kind === 'chili') drawChili(c, b, t); else drawFromage(c, b, t);
        }, n / P);
      }
    });
    // the chili's fire aura and the cheese rolling frames are drawn from these
    sheet('boss_chili_dash', 8, 220, 220, 110, 196, (c, i) => { const t = per(i, 8, 1); drawChili(c, Object.assign({}, BOSS_DEF[2], { x: 0, y: 0, z: 0, phase2: false, flash: 0, look: [0.55, 0.83], atk: 'dash' }), t); }, 8);
  }
  function bullets() {
    const done = new Set();
    for (const k of Object.keys(WEAPONS)) {
      const w = WEAPONS[k], key = w.kind + '_' + (w.skin || '') + '_' + w.col + '_' + w.r;
      if (done.has(key)) continue; done.add(key);
      const long = w.kind === 'baguette', big = 64;
      sheet('pb_' + k, 1, long ? 170 : big, long ? 48 : big, long ? 140 : big / 2, long ? 24 : big / 2, c => drawPBullet(c, { x: 0, y: 0, vx: 1, vy: 0, r: w.r, r0: w.r, kind: w.kind, col: w.col, skin: w.skin, rot: 0, age: 0, life: 1 }));
      if (w.split) sheet('pb_' + k + '_split', 1, 40, 40, 20, 20, c => drawPBullet(c, { x: 0, y: 0, vx: 1, vy: 0, r: w.split.r, r0: w.split.r, kind: w.split.kind, col: w.split.col, rot: 0, age: 0, life: 1 }));
    }
    sheet('pb_meatball', 1, 40, 40, 20, 20, c => drawPBullet(c, { x: 0, y: 0, vx: 1, vy: 0, r: 7, r0: 7, kind: 'blob', col: '#9a5530', rot: 0, age: 0, life: 1 }));
    const EB = { tear: 6, floret: 8, dart: 5, leaf: 7, sprinkle: 5, scoop: 9, fire: 8, bomb: 12, drip: 5, sesame: 5, wedge: 9, crumb: 5, bubble: 7, cork: 6 };
    for (const kind in EB) sheet('eb_' + kind, 1, 56, 56, 28, 28, c => drawEBullet(c, { x: 0, y: 0, vx: 1, vy: 0, r: EB[kind], kind, rot: 0, spin: 0, seed: 1.2, col: '#ffffff' }, 0));
  }
  function pickups() {
    sheet('coin', 8, 24, 24, 12, 12, (c, i, n) => { c.scale(Math.max(0.25, Math.abs(Math.cos(per(i, n, Math.PI)))), 1); circ(c, 0, 0, 7); sfill(c, 0, 0, 7, '#ffc23d', 2.5); circ(c, 0, 0, 3.5); c.lineWidth = 1.8; c.strokeStyle = '#d99a1a'; c.stroke(); }, 12);
    sheet('heart', 1, 32, 32, 16, 16, c => { heartPath(c, 0, 0, 9); sfill(c, 0, -1, 10, '#ef4b3f', 2.5); hl(c, -4, -4, 2.5, 1.6); });
    sheet('heart_empty', 1, 32, 32, 16, 16, c => { heartPath(c, 0, 0, 9); fs(c, '#4a3446', 2.5); });
    for (const tier of ['room', 'treasure', 'boss']) {
      sheet('chest_' + tier, 1, 90, 80, 45, 70, c => drawChest(c, { x: 0, y: 0, open: false, t: 0, tier }, 0.3));
      sheet('chest_' + tier + '_open', 6, 90, 80, 45, 70, (c, i) => drawChest(c, { x: 0, y: 0, open: true, t: i * 0.04, tier }, 0), 30);
    }
    for (const id of Object.keys(POWERUPS)) sheet('power_' + id, 1, 48, 48, 24, 24, c => drawPowerIcon(c, id));
    for (const id of Object.keys(ITEMS)) sheet('item_' + id, 1, 48, 48, 24, 24, c => drawItemIcon(c, id));
    sheet('prop_crate', 1, 56, 60, 28, 56, c => drawProp(c, { tx: -0.5, ty: -1, kind: 'crate', flash: 0, hp: 3 }));
    sheet('prop_sack', 1, 56, 60, 28, 56, c => drawProp(c, { tx: -0.5, ty: -1, kind: 'sack', flash: 0, hp: 3 }));
    sheet('cloche', 1, 90, 90, 45, 80, c => drawCloche(c, { x: 0, y: 0, open: false, t: 0 }, 0));
    sheet('pot', 6, 70, 80, 35, 70, (c, i) => drawPot(c, { x: 0, y: 0, t: 0, max: 9, recoil: i === 0 ? 1 : 0 }, i * 0.1), 10);
  }
  function extras() {
    // the vending machine keeps its "SNACK-O-MAT" sign, so text drawing is switched back on for it
    const q = window.otext; window.otext = saved.otext;
    sheet('vendor', 3, 160, 180, 80, 170, (c, i) => drawVendor(c, { x: 0, y: 0, say: '', sayT: i === 2 ? 1 : 0 }, i === 1 ? Math.asin(0.97) / 1.7 : 0), 1);
    window.otext = q;
    sheet('shop_stand', 1, 64, 52, 32, 24, c => drawShopItem(c, { x: 0, y: 0, kind: 'item', id: 'heal', price: 0, sold: true }, 0, true));
    sheet('cloche_open', 1, 90, 90, 45, 80, c => drawCloche(c, { x: 0, y: 0, open: true, t: 1 }, 1));
    sheet('hatch', 1, 100, 70, 50, 35, c => drawHatch(c, { x: 0, y: 0, t: 2 }, 2));
    for (const id of Object.keys(CHARS)) sheet('ult_' + id, 1, 56, 56, 28, 28, c => drawUltIcon(c, id));
    for (const rc of RECIPES) sheet('dish_' + rc.id, 1, 160, 120, 0, 0, c => drawDish(c, rc.id));
  }
  function tiles() {
    const seq = vals => { let i = 0; return () => vals[i++ % vals.length]; };
    THEMES.forEach(th => {
      const T = th.key;
      // floor: two checker colours x three random detail variants
      for (const par of [0, 1]) for (const v of [0, 1, 2]) {
        const r = [[0.9, 0.9, 0.9, 0.9, 0.9, 0.9], [0.05, 0.5, 0.5, 0.9, 0.3, 0.3], [0.9, 0.08, 0.3, 0.6, 0.6, 0.6]][v];
        sheet('tile_' + T + '_floor' + par + '_' + v, 1, 48, 48, 0, 0, c => { c.translate(-par * 48, 0); floorTile(c, par, 0, th, seq(r), null); });
      }
      sheet('tile_' + T + '_wall', 1, 48, 48, 0, 0, c => wallTile(c, 0, 0, th, seq([0.9]), false, false, false, false));
      for (const v of [0, 1, 2, 3]) sheet('tile_' + T + '_wallfront_' + v, 1, 48, 48, 0, 0, c => wallTile(c, 0, 0, th, seq([[0.9, 0.5], [0.05, 0.4], [0.5, 0.9], [0.1, 0.1]][v]), true, false, false, false));
      for (const v of [0, 1, 2, 3]) sheet('tile_' + T + '_counter_' + v, 1, 48, 56, 0, 4, c => counterTile(c, 0, 0, th, seq([[0.1], [0.4], [0.6], [0.95]][v])));
    });
  }
  // ---- audio ----
  function wav(buf, trim) {
    const ch = buf.numberOfChannels, sr = buf.sampleRate;
    let len = buf.length;
    if (trim) { const d0 = buf.getChannelData(0); while (len > sr * 0.05 && Math.abs(d0[len - 1]) < 0.0015) len--; len = Math.min(buf.length, len + Math.floor(sr * 0.02)); }
    const start = trim === 'tail' ? 0 : 0;
    const bytes = 44 + len * ch * 2, ab = new ArrayBuffer(bytes), v = new DataView(ab);
    const s = (o, str) => { for (let i = 0; i < str.length; i++) v.setUint8(o + i, str.charCodeAt(i)); };
    s(0, 'RIFF'); v.setUint32(4, bytes - 8, true); s(8, 'WAVE'); s(12, 'fmt '); v.setUint32(16, 16, true); v.setUint16(20, 1, true); v.setUint16(22, ch, true);
    v.setUint32(24, sr, true); v.setUint32(28, sr * ch * 2, true); v.setUint16(32, ch * 2, true); v.setUint16(34, 16, true); s(36, 'data'); v.setUint32(40, len * ch * 2, true);
    const data = []; for (let c = 0; c < ch; c++) data.push(buf.getChannelData(c));
    let o = 44;
    for (let i = start; i < start + len; i++) for (let c = 0; c < ch; c++) { const x = Math.max(-1, Math.min(1, data[c][i])); v.setInt16(o, x < 0 ? x * 0x8000 : x * 0x7fff, true); o += 2; }
    let bin = ''; const u = new Uint8Array(ab);
    for (let i = 0; i < u.length; i += 0x8000) bin += String.fromCharCode.apply(null, u.subarray(i, i + 0x8000));
    return btoa(bin);
  }
  // take the second half of a buffer rendered twice as long, so reverb/echo tails wrap into the loop start
  function secondHalf(buf) {
    const half = Math.floor(buf.length / 2), ctx = new OfflineAudioContext(buf.numberOfChannels, half, buf.sampleRate), b = ctx.createBuffer(buf.numberOfChannels, half, buf.sampleRate);
    for (let c = 0; c < buf.numberOfChannels; c++) b.getChannelData(c).set(buf.getChannelData(c).subarray(half, half * 2));
    return b;
  }
  async function audio(which) {
    const res = {};
    const barLen = name => (60 / Sound.songInfo(name).bpm) * 4;
    if (which === 'sfx') {
      for (const n of Sound.sfxNames()) res['sfx_' + n] = wav(await Sound.renderOffline('sfx', n, 1.8), true);
      for (const n of ['win', 'lose', 'floor', 'boss']) res['jingle_' + n] = wav(await Sound.renderOffline('jingle', n, 3.5), true);
    } else {
      const n = which, info = Sound.songInfo(n), bar = barLen(n);
      if (!info.boss) res['music_' + n] = wav(secondHalf(await Sound.renderOffline('music', n, bar * 16)));
      else {
        res['music_' + n + '_intro'] = wav(await Sound.renderOffline('music', n, bar * 2, { sec: 'intro' }));
        res['music_' + n + '_loop'] = wav(secondHalf(await Sound.renderOffline('music', n, bar * 16, { sec: 'A' })));
        res['music_' + n + '_hit'] = wav(await Sound.renderOffline('music', n, bar, { sec: 'hit' }));
        res['music_' + n + '_p2loop'] = wav(secondHalf(await Sound.renderOffline('music', n, bar * 16, { sec: 'P2A' })));
        res['music_' + n + '_meta'] = btoa(JSON.stringify({ bpm: info.bpm, bar }));
      }
    }
    return res;
  }
  // icons and shots for the Godot weapon table (dump_weapons.gd), which has weapons the web game never had
  function bulletsFor(list) {
    const made = [];
    quiet(true);
    try {
      for (const k in list) {
        sheet('weapon_' + k, 1, 76, 40, 14, 20, c => { drawWeaponShape(c, k); circ(c, 0, 2, 4.5); fs(c, '#ffffff', 2.2); });
        made.push('weapon_' + k);
        const w = list[k], long = w.kind === 'baguette', big = w.r > 20 ? 128 : 64;
        sheet('pb_' + k, 1, long ? 170 : big, long ? 48 : big, long ? 140 : big / 2, long ? 24 : big / 2, c => drawPBullet(c, { x: 0, y: 0, vx: 1, vy: 0, r: w.r, r0: w.r, kind: w.kind, col: w.col, skin: w.skin || undefined, rot: 0, age: 0, life: 1 }));
        made.push('pb_' + k);
        if (w.split) { sheet('pb_' + k + '_split', 1, 40, 40, 20, 20, c => drawPBullet(c, { x: 0, y: 0, vx: 1, vy: 0, r: w.split.r, r0: w.split.r, kind: w.split.kind, col: w.split.col, rot: 0, age: 0, life: 1 })); made.push('pb_' + k + '_split'); }
      }
    } finally { quiet(false); }
    return made;
  }
  return {
    bulletsFor,
    art() { quiet(true); try { chefs(); weapons(); enemies(); bosses(); bullets(); pickups(); extras(); tiles(); } finally { quiet(false); } return { count: Object.keys(out).length }; },
    take(names) { const r = {}; for (const n of names) r[n] = out[n]; return r; },
    names: () => Object.keys(out),
    manifest: () => man,
    audio,
  };
})();
