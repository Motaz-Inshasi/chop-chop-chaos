/* ---------- Sound: a small synth orchestra + step sequencer (every note is generated live) ---------- */
const Sound = (() => {
  let ctx = null, master, musicBus, sfxBus, echoIn, echoDelay, noiseBuf, revSend, distIn;
  const MUSIC_VOL = 0.5, SFX_VOL = 0.8;
  const prefs = store.get('ccc_audio', {});
  let musicOn = prefs.music !== false, sfxOn = prefs.sfx !== false;
  const save = () => store.set('ccc_audio', { music: musicOn, sfx: sfxOn });
  const mtof = m => 440 * Math.pow(2, (m - 69) / 12);

  function makeImpulse(sec, decay) {
    const len = Math.floor(ctx.sampleRate * sec), b = ctx.createBuffer(2, len, ctx.sampleRate);
    for (let ch = 0; ch < 2; ch++) { const d = b.getChannelData(ch); for (let i = 0; i < len; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / len, decay); }
    return b;
  }
  function makeCurve(k) { const n = 1024, c = new Float32Array(n); for (let i = 0; i < n; i++) { const x = i / (n - 1) * 2 - 1; c[i] = Math.tanh(k * x) / Math.tanh(k); } return c; }

  function init() {
    if (ctx) { if (ctx.state === 'suspended') ctx.resume(); return; }
    const AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return;
    try { ctx = new AC(); } catch (e) { ctx = null; return; }
    buildGraph();
    setInterval(tick, 25);
    document.addEventListener('visibilitychange', () => { if (!ctx) return; if (document.hidden) ctx.suspend(); else ctx.resume(); });
  }
  function buildGraph() {
    const comp = ctx.createDynamicsCompressor();
    comp.threshold.value = -14; comp.knee.value = 12; comp.ratio.value = 5; comp.attack.value = 0.003; comp.release.value = 0.25;
    master = ctx.createGain(); master.gain.value = 0.9;
    musicBus = ctx.createGain(); musicBus.gain.value = musicOn ? MUSIC_VOL : 0;
    sfxBus = ctx.createGain(); sfxBus.gain.value = sfxOn ? SFX_VOL : 0;
    // echo (floor themes)
    echoIn = ctx.createGain(); echoIn.gain.value = 0.22;
    echoDelay = ctx.createDelay(1); echoDelay.delayTime.value = 0.27;
    const fb = ctx.createGain(); fb.gain.value = 0.3;
    const lp = ctx.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 2600;
    echoIn.connect(echoDelay); echoDelay.connect(lp); lp.connect(fb); fb.connect(echoDelay); lp.connect(musicBus);
    // big hall reverb
    const verb = ctx.createConvolver(); verb.buffer = makeImpulse(1.7, 2.6);
    revSend = ctx.createGain(); revSend.gain.value = 0.4;
    const revOut = ctx.createGain(); revOut.gain.value = 0.55;
    revSend.connect(verb); verb.connect(revOut); revOut.connect(musicBus);
    // distortion bus (power chords, guitar)
    distIn = ctx.createGain(); distIn.gain.value = 1;
    const shaper = ctx.createWaveShaper(); shaper.curve = makeCurve(10); shaper.oversample = '2x';
    const dLP = ctx.createBiquadFilter(); dLP.type = 'lowpass'; dLP.frequency.value = 3400;
    const dHP = ctx.createBiquadFilter(); dHP.type = 'highpass'; dHP.frequency.value = 90;
    const dOut = ctx.createGain(); dOut.gain.value = 0.16;
    const dRev = ctx.createGain(); dRev.gain.value = 0.05;
    distIn.connect(shaper); shaper.connect(dHP); dHP.connect(dLP); dLP.connect(dOut); dOut.connect(musicBus); dLP.connect(dRev); dRev.connect(revSend);
    musicBus.connect(master); sfxBus.connect(master); master.connect(comp); comp.connect(ctx.destination);
    noiseBuf = ctx.createBuffer(1, ctx.sampleRate, ctx.sampleRate);
    const d = noiseBuf.getChannelData(0);
    for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
  }

  function tone(o) {
    if (!ctx) return;
    const t = o.t ?? ctx.currentTime, dur = o.dur ?? 0.1, v = o.vol ?? 0.2, a = o.a ?? 0.004, dec = o.d ?? 0.08, s = o.s ?? 0.5, r = o.r ?? 0.05;
    const osc = ctx.createOscillator();
    osc.type = o.type || 'square';
    osc.frequency.setValueAtTime(o.f, t);
    if (o.slide) osc.frequency.exponentialRampToValueAtTime(Math.max(20, o.slide), t + (o.slideT ?? dur));
    if (o.detune) osc.detune.setValueAtTime(o.detune, t);
    let node = osc;
    if (o.vib) {
      const l = ctx.createOscillator(), lg = ctx.createGain();
      l.frequency.value = o.vib; lg.gain.value = o.vibAmt ?? 8;
      l.connect(lg); lg.connect(osc.frequency); l.start(t); l.stop(t + dur + r * 6 + 0.1);
    }
    if (o.cut) {
      const fl = ctx.createBiquadFilter();
      fl.type = o.ft || 'lowpass'; fl.Q.value = o.q ?? 1;
      fl.frequency.setValueAtTime(o.cut, t);
      if (o.cutTo) fl.frequency.exponentialRampToValueAtTime(o.cutTo, t + (o.cutT ?? dur));
      if (o.cut2) fl.frequency.exponentialRampToValueAtTime(o.cut2, t + (o.cutT2 ?? dur));
      node.connect(fl); node = fl;
    }
    const g = ctx.createGain();
    g.gain.setValueAtTime(0.0001, t);
    g.gain.linearRampToValueAtTime(v, t + a);
    g.gain.setTargetAtTime(v * s, t + a, dec);
    g.gain.setTargetAtTime(0.0001, t + dur, r);
    node.connect(g); g.connect(o.dest || sfxBus);
    if (o.echo) g.connect(echoIn);
    if (o.rev) { const sg = ctx.createGain(); sg.gain.value = o.rev; g.connect(sg); sg.connect(revSend); }
    osc.start(t); osc.stop(t + dur + r * 6 + 0.05);
  }

  function noise(o) {
    if (!ctx) return;
    const t = o.t ?? ctx.currentTime, dur = o.dur ?? 0.1, v = o.vol ?? 0.2, a = o.a ?? 0.002;
    const src = ctx.createBufferSource(); src.buffer = noiseBuf; src.loop = dur > 0.9;
    const fl = ctx.createBiquadFilter(); fl.type = o.ft || 'bandpass'; fl.Q.value = o.q ?? 1;
    fl.frequency.setValueAtTime(o.f ?? 1000, t);
    if (o.fTo) fl.frequency.exponentialRampToValueAtTime(o.fTo, t + dur);
    const g = ctx.createGain();
    g.gain.setValueAtTime(0.0001, t);
    if (o.swell) { g.gain.exponentialRampToValueAtTime(v, t + dur); g.gain.setTargetAtTime(0.0001, t + dur, 0.03); }
    else { g.gain.linearRampToValueAtTime(v, t + a); g.gain.setTargetAtTime(0.0001, t + a, o.d ?? dur / 3); }
    src.connect(fl); fl.connect(g); g.connect(o.dest || sfxBus);
    if (o.rev) { const sg = ctx.createGain(); sg.gain.value = o.rev; g.connect(sg); sg.connect(revSend); }
    src.start(t, Math.random() * 0.3); src.stop(t + dur + (o.swell ? 0.2 : 1.2));
  }

  /* ----- drum kit & instruments (music bus) ----- */
  const M = () => musicBus;
  const kick = (t, v = 0.9) => { tone({ t, f: 160, slide: 42, slideT: 0.13, dur: 0.16, vol: v, a: 0.002, d: 0.09, s: 0.2, r: 0.05, type: 'sine', dest: M() }); noise({ t, f: 3000, dur: 0.015, vol: 0.12 * v, dest: M() }); };
  const snare = (t, v = 0.42, rv = 0) => { noise({ t, f: 1900, q: 0.8, dur: 0.16, vol: v, d: 0.05, dest: M(), rev: rv }); tone({ t, f: 210, slide: 150, dur: 0.06, vol: v * 0.5, type: 'triangle', d: 0.03, s: 0.1, dest: M() }); };
  const hat = (t, v = 0.1, open = false) => noise({ t, f: 8000, ft: 'highpass', q: 0.5, dur: open ? 0.18 : 0.04, vol: v, d: open ? 0.07 : 0.015, dest: M() });
  const clap = (t, v = 0.3) => { for (let i = 0; i < 3; i++) noise({ t: t + i * 0.011, f: 1300, q: 1.2, dur: 0.06, vol: v * (i === 2 ? 1 : 0.6), d: i === 2 ? 0.05 : 0.008, dest: M(), rev: i === 2 ? 0.3 : 0 }); };
  const shaker = (t, v = 0.05) => noise({ t, f: 6000, q: 1.5, dur: 0.05, vol: v, d: 0.02, dest: M() });
  const crash = (t, v = 1) => { noise({ t, f: 5000, ft: 'highpass', q: 0.4, dur: 1.6, vol: 0.14 * v, d: 0.55, dest: M(), rev: 0.5 }); noise({ t, f: 9000, q: 0.8, dur: 0.8, vol: 0.06 * v, d: 0.3, dest: M() }); };
  const tom = (t, f, v = 1) => tone({ t, f, slide: f * 0.55, slideT: 0.25, dur: 0.28, vol: 0.4 * v, type: 'sine', a: 0.002, d: 0.12, s: 0.2, r: 0.08, dest: M(), rev: 0.35 });
  function timp(t, m, v = 1) {
    const f = mtof(m);
    tone({ t, f: f * 1.06, slide: f, slideT: 0.06, dur: 0.55, vol: 0.32 * v, type: 'sine', a: 0.003, d: 0.25, s: 0.25, r: 0.3, dest: M(), rev: 0.6 });
    tone({ t, f: f * 1.5, dur: 0.2, vol: 0.06 * v, type: 'triangle', a: 0.003, d: 0.08, s: 0.1, r: 0.1, dest: M() });
    noise({ t, f: 260, ft: 'lowpass', dur: 0.08, vol: 0.18 * v, dest: M() });
  }
  function riser(t, dur, v = 1) { noise({ t, f: 300, fTo: 7000, q: 2, dur, vol: 0.2 * v, swell: true, dest: M(), rev: 0.4 }); }
  function impact(t) {
    kick(t, 1.3); crash(t, 1.3);
    tone({ t, f: 70, slide: 28, slideT: 1.0, dur: 1.1, vol: 0.55, type: 'sine', a: 0.002, d: 0.5, s: 0.4, r: 0.3, dest: M(), rev: 0.4 });
    noise({ t, f: 400, ft: 'lowpass', dur: 0.6, vol: 0.35, d: 0.2, dest: M(), rev: 0.6 });
  }
  function bassNote(t, m, dur) {
    const f = mtof(m);
    tone({ t, f, dur, vol: 0.16, type: 'sawtooth', cut: 900, cutTo: 240, cutT: Math.min(0.25, dur), q: 4, d: 0.12, s: 0.5, r: 0.04, dest: M() });
    tone({ t, f, dur, vol: 0.2, type: 'triangle', d: 0.2, s: 0.6, r: 0.04, dest: M() });
  }
  function brass(t, m, dur, v = 1) {
    const f = mtof(m);
    [-10, 0, 9].forEach(dt => tone({ t, f, dur, vol: 0.042 * v, type: 'sawtooth', detune: dt, a: 0.025, d: 0.3, s: 0.8, r: 0.14, cut: 420, cutTo: 3000, cutT: 0.06, cut2: 1500, cutT2: 0.35, q: 1.4, dest: M(), rev: 0.45 }));
  }
  function power(t, m, dur, v = 1) { [0, 7, 12].forEach((iv, i) => tone({ t, f: mtof(m + iv), dur, vol: 0.05 * v, type: i ? 'square' : 'sawtooth', detune: i * 5 - 4, a: 0.003, d: 0.12, s: 0.55, r: 0.04, dest: distIn })); }
  function guitar(t, m, dur, v = 1) { tone({ t, f: mtof(m), dur, vol: 0.05 * v, type: 'sawtooth', a: 0.003, d: 0.08, s: 0.65, r: 0.03, detune: 6, vib: 6, vibAmt: 3, dest: distIn }); tone({ t, f: mtof(m), dur, vol: 0.025 * v, type: 'square', a: 0.003, d: 0.08, s: 0.6, r: 0.03, detune: -6, dest: distIn }); }
  function choir(t, ms, dur, v = 1) {
    ms.forEach(m => { const f = mtof(m); [-7, 7].forEach(dt => tone({ t, f, dur, vol: 0.024 * v, type: 'sawtooth', detune: dt, a: 0.3, d: 0.6, s: 0.9, r: 0.45, cut: 1050, q: 3.5, ft: 'bandpass', dest: M(), rev: 0.9 })); });
  }
  const strings = (t, m, dur, v = 1) => tone({ t, f: mtof(m), dur, vol: 0.03 * v, type: 'sawtooth', a: 0.006, d: 0.06, s: 0.4, r: 0.04, cut: 2200, q: 0.8, dest: M(), rev: 0.25 });
  const arp = (t, m, dur, v = 1) => tone({ t, f: mtof(m), dur, vol: 0.035 * v, type: 'square', cut: 4200, cutTo: 900, cutT: 0.12, q: 2, d: 0.06, s: 0.2, r: 0.05, dest: M(), rev: 0.35 });
  function leadNote(t, m, dur, inst, vol) {
    const f = mtof(m);
    if (inst === 'pluck') tone({ t, f, dur, vol: 0.12 * vol, type: 'square', cut: 4200, cutTo: 700, cutT: 0.18, q: 2, d: 0.09, s: 0.25, r: 0.06, echo: true, dest: M() });
    else if (inst === 'organ') { tone({ t, f, dur, vol: 0.075 * vol, type: 'square', cut: 2400, q: 0.7, d: 0.3, s: 0.8, r: 0.05, echo: true, vib: 5.5, vibAmt: 4, dest: M() }); tone({ t, f: f * 2, dur, vol: 0.045 * vol, type: 'sine', d: 0.3, s: 0.8, r: 0.05, dest: M() }); }
    else if (inst === 'harpsi') { tone({ t, f, dur: Math.min(dur, 0.5), vol: 0.07 * vol, type: 'sawtooth', cut: 6000, cutTo: 1400, cutT: 0.09, q: 1.5, d: 0.12, s: 0.12, r: 0.12, echo: true, detune: 4, dest: M(), rev: 0.2 }); tone({ t, f: f * 2, dur: Math.min(dur, 0.3), vol: 0.035 * vol, type: 'square', cut: 5000, cutTo: 1800, cutT: 0.06, d: 0.06, s: 0.08, r: 0.08, detune: -5, dest: M() }); }
    else if (inst === 'bell') { tone({ t, f, dur: dur + 0.25, vol: 0.13 * vol, type: 'sine', d: 0.25, s: 0.15, r: 0.3, echo: true, dest: M(), rev: 0.2 }); tone({ t, f: f * 2.01, dur, vol: 0.055 * vol, type: 'sine', d: 0.08, s: 0.05, r: 0.2, dest: M() }); tone({ t, f: f * 3.98, dur: 0.1, vol: 0.025 * vol, type: 'sine', d: 0.03, s: 0, r: 0.1, dest: M() }); }
    else { tone({ t, f, dur, vol: 0.07 * vol, type: 'sawtooth', cut: 3000, cutTo: 1200, cutT: 0.2, q: 3, d: 0.15, s: 0.6, r: 0.05, echo: true, detune: 6, dest: M() }); tone({ t, f, dur, vol: 0.045 * vol, type: 'square', cut: 2000, d: 0.15, s: 0.6, r: 0.05, detune: -8, dest: M() }); }
  }
  const padChord = (t, ms, dur, vol) => ms.forEach(m => tone({ t, f: mtof(m), dur, vol, type: 'sawtooth', a: 0.06, cut: 1100, q: 0.5, d: 0.6, s: 0.7, r: 0.2, detune: Math.random() * 14 - 7, dest: M() }));

  /* ----- floor themes: chord loops + a melody composed from a seed ----- */
  const CH = { maj: [0, 4, 7], min: [0, 3, 7], maj7: [0, 4, 7, 11], min7: [0, 3, 7, 10], dom7: [0, 4, 7, 10] };
  const SC = { major: [0, 2, 4, 5, 7, 9, 11], dorian: [0, 2, 3, 5, 7, 9, 10], phryg: [0, 1, 3, 5, 7, 8, 10] };
  const BASS = {
    bounce: [[0, 'r', 3], [4, 'o', 1], [6, 'r', 2], [8, 'f', 3], [12, 'o', 1], [14, 'f', 2]],
    walk: [[0, 'r', 4], [4, 't', 4], [8, 'f', 4], [12, 'a', 4]],
    bossa: [[0, 'r', 3], [3, 'f', 3], [6, 'f', 2], [8, 'r', 3], [11, 'f', 3], [14, 'f', 2]],
    drive: [[0, 'r', 2], [2, 'r', 2], [4, 'o', 2], [6, 'r', 2], [8, 'r', 2], [10, 'r', 2], [12, 'o', 2], [14, 'f', 2]],
  };
  const KITS = {
    pop: { k: 'x.......x.......', s: '....x.......x...', h: '..x...x...x...x.' },
    shuffle: { k: 'x.....x...x.....', s: '....x.......x...', h: 'x.x.x.x.x.x.x.x.', c: '....x.......x...' },
    bossa: { k: 'x.....x.x.....x.', r: 'x..x..x...x..x..', sh: 'xxxxxxxxxxxxxxxx' },
    rock: { k: 'x...x...x...x...', s: '....x.......x...', h: 'x.x.x.x.x.x.x.x.', o: '..............x.' },
    gala: { k: 'x.......x..x....', c: '....x.......x...', h: 'x..xx..xx..xx..x', r: '..............x.' },
  };
  const SONGS = {
    menu: { bpm: 108, swing: 0.16, root: 60, scale: 'major', prog: [[0, 'maj'], [9, 'min'], [5, 'maj'], [7, 'dom7']], lead: 'pluck', bass: 'bounce', kit: 'pop', seed: 11, dens: 0.5, pad: 0.02 },
    diner: { bpm: 124, swing: 0.22, root: 65, scale: 'major', prog: [[0, 'maj7'], [5, 'maj7'], [2, 'min7'], [7, 'dom7']], lead: 'organ', bass: 'walk', kit: 'shuffle', seed: 23, dens: 0.62, pad: 0.016 },
    pantry: { bpm: 98, swing: 0.1, root: 62, scale: 'dorian', prog: [[0, 'min7'], [5, 'dom7'], [3, 'maj7'], [10, 'maj7']], lead: 'bell', bass: 'bossa', kit: 'bossa', seed: 5, dens: 0.45, pad: 0.02 },
    grill: { bpm: 146, swing: 0, root: 64, scale: 'phryg', prog: [[0, 'min'], [1, 'maj'], [0, 'min'], [10, 'maj']], lead: 'saw', bass: 'drive', kit: 'rock', seed: 42, dens: 0.7, pad: 0.014 },
    // Floor 4: a swanky ballroom swing - harpsichord lead, walking bass, finger snaps.
    banquet: { bpm: 132, swing: 0.2, root: 67, scale: 'major', prog: [[2, 'min7'], [7, 'dom7'], [0, 'maj7'], [9, 'min7']], lead: 'harpsi', bass: 'walk', kit: 'gala', seed: 77, dens: 0.66, pad: 0.018 },
  };

  /* ----- boss themes: hand-written riffs, intro build-up, and a phase-2 key change ----- */
  // melodies: [bar, step, length in 16ths, semitones above root]
  const BOSS_SONGS = {
    cabbage: {
      bpm: 136, root: 62, lead: 'brass', arps: false,
      prog: [[0, 'min'], [8, 'maj'], [10, 'maj'], [7, 'maj']],
      kick: 'x.......x.x.....', stab: 'x..x..x.x.......',
      melA: [[0, 0, 3, 0], [0, 3, 1, 0], [0, 4, 2, 3], [0, 6, 2, 7], [0, 8, 6, 12], [0, 14, 2, 10],
        [1, 0, 3, 12], [1, 3, 1, 10], [1, 4, 4, 8], [1, 8, 4, 3], [1, 12, 2, 8], [1, 14, 2, 10],
        [2, 0, 3, 10], [2, 3, 1, 10], [2, 4, 2, 12], [2, 6, 2, 14], [2, 8, 6, 17], [2, 14, 2, 14],
        [3, 0, 2, 11], [3, 2, 2, 14], [3, 4, 2, 11], [3, 6, 2, 7], [3, 8, 8, 7]],
      melB: [[0, 0, 8, 7], [0, 8, 8, 3], [1, 0, 8, 3], [1, 8, 8, 0], [2, 0, 8, 2], [2, 8, 8, 5], [3, 0, 8, -1], [3, 8, 8, 2]],
    },
    sundae: {
      bpm: 150, root: 64, lead: 'bell', arps: true,
      prog: [[0, 'min'], [8, 'maj'], [3, 'maj'], [10, 'maj']],
      kick: 'x...x...x...x...', stab: 'x.....x.....x...',
      melA: [[0, 0, 2, 7], [0, 2, 2, 12], [0, 4, 2, 10], [0, 6, 2, 7], [0, 8, 4, 3], [0, 12, 2, 5], [0, 14, 2, 7],
        [1, 0, 4, 8], [1, 4, 2, 12], [1, 6, 2, 15], [1, 8, 4, 14], [1, 12, 4, 12],
        [2, 0, 2, 10], [2, 2, 2, 15], [2, 4, 2, 14], [2, 6, 2, 10], [2, 8, 6, 7], [2, 14, 2, 10],
        [3, 0, 4, 14], [3, 4, 2, 12], [3, 6, 2, 10], [3, 8, 8, 14]],
      melB: [[0, 0, 8, 3], [0, 8, 8, 7], [1, 0, 8, 8], [1, 8, 8, 12], [2, 0, 8, 7], [2, 8, 8, 10], [3, 0, 8, 5], [3, 8, 8, 2]],
    },
    chili: {
      bpm: 168, root: 64, lead: 'guitar', arps: false,
      prog: [[5, 'min'], [3, 'maj'], [1, 'maj'], [0, 'maj']],
      kick: 'x.x...x.x.x...x.', stab: 'x.xxx.xxx.xxx.x.',
      melA: [[0, 0, 4, 12], [0, 4, 2, 10], [0, 6, 2, 8], [0, 8, 4, 8], [0, 12, 4, 5],
        [1, 0, 4, 10], [1, 4, 2, 8], [1, 6, 2, 7], [1, 8, 4, 7], [1, 12, 4, 3],
        [2, 0, 4, 8], [2, 4, 2, 7], [2, 6, 2, 5], [2, 8, 4, 5], [2, 12, 4, 1],
        [3, 0, 2, 4], [3, 2, 2, 5], [3, 4, 2, 4], [3, 6, 2, 1], [3, 8, 8, 0]],
      melB: [[0, 0, 8, 17], [0, 8, 8, 15], [1, 0, 8, 15], [1, 8, 8, 10], [2, 0, 8, 13], [2, 8, 8, 12], [3, 0, 8, 16], [3, 8, 8, 12]],
    },
    // Le Grand Fromage: a baroque-metal minuet in D minor (i - VII - VI - V), harpsichord arps over brass.
    fromage: {
      bpm: 158, root: 62, lead: 'brass', arps: true,
      prog: [[0, 'min'], [10, 'maj'], [8, 'maj'], [7, 'maj']],
      kick: 'x...x..xx...x...', stab: 'x..x..x...x.x...',
      melA: [[0, 0, 3, 12], [0, 3, 1, 10], [0, 4, 2, 8], [0, 6, 2, 7], [0, 8, 4, 3], [0, 12, 2, 5], [0, 14, 2, 7],
        [1, 0, 3, 10], [1, 3, 1, 8], [1, 4, 2, 7], [1, 6, 2, 5], [1, 8, 4, 2], [1, 12, 2, 5], [1, 14, 2, 7],
        [2, 0, 3, 8], [2, 3, 1, 7], [2, 4, 2, 5], [2, 6, 2, 3], [2, 8, 4, 2], [2, 12, 4, 5],
        [3, 0, 2, 7], [3, 2, 2, 11], [3, 4, 2, 14], [3, 6, 2, 11], [3, 8, 8, 7]],
      melB: [[0, 0, 8, 3], [0, 8, 8, 7], [1, 0, 8, 5], [1, 8, 8, 2], [2, 0, 8, 3], [2, 8, 8, 0], [3, 0, 8, -1], [3, 8, 8, 2]],
    },
  };

  function genMelody(song) {
    const rnd = mulberry32(song.seed);
    const sc = SC[song.scale];
    const pool = [];
    for (let o = -1; o <= 2; o++) sc.forEach(s => pool.push(song.root + o * 12 + s));
    const rhythm = dens => {
      const r = []; let s = 0;
      while (s < 16) {
        const strong = s % 4 === 0;
        if (rnd() < (strong ? 0.85 : dens * 0.7)) {
          const ch = strong ? [2, 2, 3, 4, 1] : [1, 1, 2, 2];
          const len = Math.min(ch[Math.floor(rnd() * ch.length)], 16 - s);
          r.push([s, len]); s += len;
        } else s += 1;
      }
      return r;
    };
    const rA = rhythm(song.dens), rB = rhythm(song.dens), rC = rhythm(Math.min(1, song.dens * 1.15));
    const rEnd = [[0, 2], [2, 2], [4, 2], [8, 6]];
    const form = [['A', rA], ['B', rB], ['A', rA], ['C', rC], ['A', rA], ['B', rB], ['C', rC], ['E', rEnd]];
    const memo = {}; const notes = [];
    let prev = song.root + 7;
    form.forEach(([id, rh], bar) => {
      const ci = bar % song.prog.length;
      const [cr, ct] = song.prog[ci];
      const key = id + ci;
      if (memo[key]) { memo[key].forEach(n => notes.push({ step: bar * 16 + n.st, len: n.len, m: n.m })); prev = memo[key][memo[key].length - 1].m; return; }
      const pcs = CH[ct].map(i => (cr + i) % 12);
      const lift = bar >= 4 ? 2 : 0;
      const out = [];
      rh.forEach(([st, len], idx) => {
        const strong = st % 4 === 0 || len >= 3;
        let c = pool.filter(n => n >= song.root - 3 + lift && n <= song.root + 16 + lift);
        if (strong) c = c.filter(n => pcs.includes(((n - song.root) % 12 + 12) % 12));
        c.sort((a, b) => Math.abs(a - prev) - Math.abs(b - prev));
        let n = c[Math.min(c.length - 1, Math.floor(Math.pow(rnd(), 1.8) * 4))];
        if (id === 'E' && idx === rh.length - 1) n = song.root + 12;
        out.push({ st, len, m: n }); prev = n;
      });
      memo[key] = out;
      out.forEach(n => notes.push({ step: bar * 16 + n.st, len: n.len, m: n.m }));
    });
    return notes;
  }

  let song = null, step = 0, nextT = 0, pending = null, wantKey = null;
  function tick() {
    if (!ctx || !song) return;
    const spb = 60 / song.bpm / 4;
    if (nextT < ctx.currentTime - 0.2) nextT = ctx.currentTime + 0.05;
    while (nextT < ctx.currentTime + 0.12) {
      if (song.boss) bossStep(nextT, spb);
      else { playStep(step, nextT + (step % 2 === 1 ? spb * song.swing : 0), spb); step = (step + 1) % 128; }
      nextT += spb;
    }
  }
  function playStep(st, t, spb) {
    const s16 = st % 16, bar = Math.floor(st / 16);
    const [cr, ct] = song.prog[bar % song.prog.length];
    const kit = KITS[song.kit];
    const on = p => p && p[s16] === 'x';
    if (on(kit.k)) kick(t);
    if (on(kit.s)) snare(t, 0.4);
    if (on(kit.c)) clap(t);
    if (on(kit.r)) snare(t, 0.12);
    if (on(kit.h)) hat(t, s16 % 4 === 2 ? 0.12 : 0.08);
    if (on(kit.o)) hat(t, 0.09, true);
    if (on(kit.sh)) shaker(t, s16 % 4 === 0 ? 0.06 : 0.04);
    for (const [bs, deg, len] of BASS[song.bass]) {
      if (bs !== s16) continue;
      let m = song.root - 24 + cr;
      if (deg === 'f') m += 7; else if (deg === 'o') m += 12; else if (deg === 't') m += CH[ct][1];
      else if (deg === 'a') { m = song.root - 24 + song.prog[(bar + 1) % song.prog.length][0] - 1; if (m < song.root - 24 + cr - 6) m += 12; }
      bassNote(t, m, len * spb * 0.9);
    }
    if (s16 === 0 && song.pad) padChord(t, CH[ct].map(i => song.root - 12 + cr + i), spb * 16 * 0.95, song.pad);
    const ns = song.melIdx[st];
    if (ns) ns.forEach(n => leadNote(t, n.m, n.len * spb * 0.92, song.lead, 1));
  }

  function bossLead(kind, t, m, len, spb, v) {
    if (kind === 'brass') brass(t, m, len * spb * 0.95, v);
    else if (kind === 'bell') { leadNote(t, m, len * spb * 0.95, 'bell', v); tone({ t, f: mtof(m), dur: len * spb * 0.9, vol: 0.03 * v, type: 'sawtooth', a: 0.02, cut: 1800, d: 0.2, s: 0.7, r: 0.08, dest: M(), rev: 0.3 }); }
    else for (let i = 0; i < len; i++) guitar(t + i * spb, m, spb * 0.92, v * (i === 0 ? 1.1 : 0.85));
  }
  function bossStep(t, spb) {
    const S = song, s16 = S.s16, sec = S.sec;
    const P2 = sec === 'hit' || sec === 'P2A' || sec === 'P2B';
    const root = S.root + (P2 ? 1 : 0);
    const bi = S.bar % 4;
    const [cr, ct] = S.prog[bi];
    const ch = CH[ct];
    const low = root - 24 + cr;
    const melAt = (mel, oct, fn) => { for (const n of mel) if (n[0] === bi && n[1] === s16) fn(root + n[3] + oct, n[2]); };
    if (sec === 'intro') {
      const k = (S.bar * 16 + s16) / 32;
      if (S.bar === 1 || s16 % 2 === 0) timp(t, root - 24, 0.2 + k * 0.9);
      if (S.bar === 0 && s16 === 0) { choir(t, ch.map(i => root - 12 + cr + i), spb * 32, 1); riser(t, spb * 32); bassNote(t, low, spb * 30); }
      if (S.bar === 1 && s16 >= 12) snare(t, 0.2 + (s16 - 12) * 0.1, 0.3);
    } else if (sec === 'hit') {
      if (s16 === 0) { impact(t); choir(t, ch.map(i => root - 12 + cr + i), spb * 16, 1.3); ch.forEach(i => brass(t, root + cr + i, spb * 7, 1.1)); }
      if (s16 >= 8) timp(t, root - 24, 0.3 + (s16 - 8) * 0.1);
      if (s16 === 8) riser(t, spb * 8, 0.8);
    } else if (sec === 'A' || sec === 'P2A') {
      if (S.kick[s16] === 'x' || (P2 && s16 % 4 === 0)) kick(t, 1);
      if (s16 === 4 || s16 === 12) { snare(t, 0.5, 0.25); if (P2) clap(t, 0.3); }
      if (P2 || s16 % 2 === 0) hat(t, s16 % 4 === 2 ? 0.1 : 0.06);
      if (s16 === 0 && (bi === 0 || P2)) crash(t, bi === 0 ? 1 : 0.6);
      if (s16 % 2 === 0) bassNote(t, low + (s16 % 4 === 2 ? 12 : 0), spb * 1.8);
      if (S.stab[s16] === 'x') power(t, low + 12, spb * 1.5, 1);
      strings(t, root - 12 + cr + (s16 % 2 ? ch[2] : ch[0]), spb * 0.8, P2 ? 1.2 : 1);
      melAt(S.melA, 0, (m, len) => bossLead(S.lead, t, m, len, spb, 1));
      if (P2) melAt(S.melA, 12, (m, len) => leadNote(t, m, len * spb * 0.9, 'bell', 0.6));
      if (P2 || S.arps) arp(t, root + cr + ch[s16 % ch.length] + (s16 >= 8 ? 12 : 0), spb * 0.9, P2 ? 1.1 : 0.8);
      if (S.lead === 'guitar' && bi === 3 && s16 >= 12) tom(t, 220 - (s16 - 12) * 30, 0.9);
    } else {
      if (s16 === 0 || s16 === 10 || (P2 && s16 === 6)) kick(t, 1.1);
      if (s16 === 8) { snare(t, 0.6, 0.45); clap(t, 0.32); }
      if (s16 % 4 === 2) hat(t, 0.08, s16 === 14);
      if (s16 === 0) { crash(t, 0.8); choir(t, ch.map(i => root - 12 + cr + i), spb * 16, 1); bassNote(t, low, spb * 7.5); }
      if (s16 === 8) bassNote(t, low + 12, spb * 7.5);
      if (s16 === 0 || s16 === 3 || s16 === 6) ch.forEach(i => brass(t, root - 12 + cr + i, spb * 1.4, 0.55));
      if (S.lead === 'guitar' && S.stab[s16] === 'x') power(t, low + 12, spb * 1.2, 0.7);
      melAt(S.melB, S.lead === 'guitar' ? 0 : 12, (m, len) => bossLead(S.lead === 'guitar' ? 'guitar' : 'brass', t, m, len, spb, 0.9));
      if (P2) melAt(S.melA, 12, (m, len) => leadNote(t, m, len * spb * 0.9, 'bell', 0.6));
      if (P2 || S.arps) arp(t, root + cr + ch[(s16 >> 1) % ch.length] + 12, spb * 0.9, 0.8);
      if (bi === 3 && s16 >= 8 && s16 % 2 === 0) tom(t, 230 - (s16 - 8) * 18);
    }
    S.s16++;
    if (S.s16 === 16) {
      S.s16 = 0; S.bar++;
      if (S.want2 && !S.p2) { S.p2 = true; S.sec = 'hit'; S.bar = 0; return; }
      const len = S.sec === 'intro' ? 2 : S.sec === 'hit' ? 1 : 4;
      if (S.bar < len) return;
      S.bar = 0;
      S.sec = { intro: 'A', A: 'B', B: 'A', hit: 'P2A', P2A: 'P2B', P2B: 'P2A' }[S.sec];
    }
  }

  function start(name, intense) {
    if (BOSS_SONGS[name]) {
      song = Object.assign({}, BOSS_SONGS[name], { name, boss: true, sec: 'intro', bar: 0, s16: 0, want2: false, p2: false });
    } else {
      const def = SONGS[name];
      if (!def._mel) def._mel = genMelody(def);
      song = Object.assign({}, def, { name, melIdx: {} });
      def._mel.forEach(n => (song.melIdx[n.step] = song.melIdx[n.step] || []).push(n));
      step = 0;
      echoDelay.delayTime.setValueAtTime((60 / def.bpm / 4) * 3, ctx.currentTime);
    }
    nextT = ctx.currentTime + 0.08;
  }
  function play(name) {
    if (!ctx || !(SONGS[name] || BOSS_SONGS[name])) return;
    if (wantKey === name) return;
    wantKey = name;
    clearTimeout(pending);
    const g = musicBus.gain, now = ctx.currentTime;
    g.cancelScheduledValues(now); g.setValueAtTime(g.value, now); g.linearRampToValueAtTime(0, now + 0.25);
    pending = setTimeout(() => {
      start(name);
      const n2 = ctx.currentTime;
      g.cancelScheduledValues(n2); g.setValueAtTime(0, n2); g.linearRampToValueAtTime(musicOn ? MUSIC_VOL : 0, n2 + 0.3);
    }, 260);
  }
  function bossPhase2() { if (song && song.boss) song.want2 = true; }
  function stop() {
    if (!ctx) return;
    wantKey = null; clearTimeout(pending);
    const g = musicBus.gain, now = ctx.currentTime;
    g.cancelScheduledValues(now); g.setValueAtTime(g.value, now); g.linearRampToValueAtTime(0, now + 0.25);
    pending = setTimeout(() => {
      song = null;
      const n2 = ctx.currentTime;
      g.cancelScheduledValues(n2); g.setValueAtTime(0, n2); g.linearRampToValueAtTime(musicOn ? MUSIC_VOL : 0, n2 + 0.05);
    }, 260);
  }

  /* ----- sound effects ----- */
  const S = {
    squirt: () => { noise({ f: 1100, fTo: 260, q: 2.5, dur: 0.09, vol: 0.2, d: 0.035 }); tone({ f: 420, slide: 160, dur: 0.06, vol: 0.05, type: 'sine', d: 0.03, s: 0.2 }); },
    tink: () => { tone({ f: 1900, dur: 0.05, vol: 0.07, type: 'triangle', d: 0.04, s: 0.1 }); tone({ f: 2850, dur: 0.05, vol: 0.04, type: 'sine', d: 0.03, s: 0.1 }); noise({ f: 5000, dur: 0.03, vol: 0.06 }); },
    crack: () => { noise({ f: 1500, fTo: 350, q: 0.7, dur: 0.18, vol: 0.36, d: 0.06 }); tone({ f: 130, slide: 50, dur: 0.1, vol: 0.24, type: 'sine', d: 0.06, s: 0.1 }); },
    bonk: () => { tone({ f: 300, slide: 110, dur: 0.12, vol: 0.22, type: 'triangle', d: 0.06, s: 0.2 }); noise({ f: 800, dur: 0.05, vol: 0.1 }); },
    hit: () => { noise({ f: 2600, q: 1.2, dur: 0.05, vol: 0.12, d: 0.018 }); tone({ f: 520 + Math.random() * 160, slide: 260, dur: 0.05, vol: 0.05, type: 'square', d: 0.03, s: 0.1 }); },
    splat: () => { noise({ f: 800, fTo: 140, q: 1.4, dur: 0.24, vol: 0.36, d: 0.08 }); tone({ f: 320, slide: 70, dur: 0.18, vol: 0.15, type: 'sine', d: 0.08, s: 0.2 }); },
    hurt: () => { tone({ f: 560, slide: 170, dur: 0.24, vol: 0.16, type: 'square', cut: 2200, d: 0.12, s: 0.5 }); noise({ f: 900, dur: 0.12, vol: 0.14 }); },
    coin: () => { const t = ctx.currentTime; tone({ t, f: 1319, dur: 0.05, vol: 0.065, type: 'square', cut: 6000, d: 0.04, s: 0.3 }); tone({ t: t + 0.055, f: 1976, dur: 0.12, vol: 0.065, type: 'square', cut: 6000, d: 0.07, s: 0.3 }); },
    dash: () => noise({ f: 500, fTo: 3200, q: 1.3, dur: 0.18, vol: 0.2, a: 0.03, d: 0.09 }),
    whoosh: () => noise({ f: 300, fTo: 1400, q: 1, dur: 0.25, vol: 0.13, a: 0.05, d: 0.12 }),
    slam: () => { tone({ f: 120, slide: 38, dur: 0.28, vol: 0.5, type: 'sine', d: 0.14, s: 0.2 }); noise({ f: 320, q: 0.7, dur: 0.22, vol: 0.34, d: 0.08 }); },
    bigslam: () => { tone({ f: 90, slide: 26, dur: 0.9, vol: 0.7, type: 'sine', d: 0.4, s: 0.3, r: 0.2 }); noise({ f: 260, q: 0.6, dur: 0.6, vol: 0.5, d: 0.2 }); noise({ f: 3000, ft: 'highpass', dur: 0.6, vol: 0.12, d: 0.25 }); },
    open: () => { const t = ctx.currentTime; [0, 4, 7, 12].forEach((s, i) => tone({ t: t + i * 0.06, f: mtof(72 + s), dur: 0.12, vol: 0.07, type: 'triangle', d: 0.08, s: 0.3 })); },
    chest: () => { const t = ctx.currentTime; [0, 4, 7, 11, 14, 19].forEach((s, i) => tone({ t: t + i * 0.05, f: mtof(67 + s), dur: 0.14, vol: 0.055, type: 'square', cut: 4000, d: 0.08, s: 0.3 })); },
    buff: () => { const t = ctx.currentTime; [0, 7, 12, 16, 19, 24].forEach((s, i) => tone({ t: t + i * 0.045, f: mtof(72 + s), dur: 0.2, vol: 0.05, type: 'triangle', d: 0.1, s: 0.4 })); },
    heal: () => { const t = ctx.currentTime; [0, 4, 7].forEach((s, i) => tone({ t: t + i * 0.07, f: mtof(76 + s), dur: 0.12, vol: 0.07, type: 'sine', d: 0.08, s: 0.4 })); },
    swap: () => tone({ f: 600, slide: 900, dur: 0.06, vol: 0.06, type: 'square', cut: 3000, d: 0.04, s: 0.2 }),
    eshoot: () => tone({ f: 760, slide: 330, dur: 0.07, vol: 0.045, type: 'sine', d: 0.03, s: 0.2 }),
    pew: () => tone({ f: 1400, slide: 300, dur: 0.12, vol: 0.06, type: 'square', cut: 3000, d: 0.06, s: 0.2 }),
    sob: () => tone({ f: 500, slide: 380, dur: 0.3, vol: 0.06, type: 'triangle', vib: 9, vibAmt: 25, d: 0.15, s: 0.5 }),
    pop: () => tone({ f: 900, slide: 200, dur: 0.06, vol: 0.06, type: 'sine', d: 0.03, s: 0.1 }),
    breakit: () => { noise({ f: 1200, q: 0.8, dur: 0.15, vol: 0.24, d: 0.05 }); tone({ f: 200, slide: 90, dur: 0.1, vol: 0.12, type: 'triangle', d: 0.05, s: 0.2 }); },
    jump: () => tone({ f: 160, slide: 420, dur: 0.3, vol: 0.16, type: 'square', cut: 1200, d: 0.15, s: 0.4 }),
    fall: () => tone({ f: 1400, slide: 160, dur: 0.7, vol: 0.08, type: 'square', cut: 2500, d: 0.4, s: 0.6 }),
    summon: () => { const t = ctx.currentTime; [0, 3, 6, 9].forEach((s, i) => tone({ t: t + i * 0.06, f: mtof(55 + s), dur: 0.1, vol: 0.06, type: 'sawtooth', cut: 1500, d: 0.06, s: 0.3 })); },
    roar: () => { tone({ f: 95, slide: 62, dur: 0.9, vol: 0.3, type: 'sawtooth', cut: 800, q: 5, vib: 9, vibAmt: 14, d: 0.4, s: 0.8, r: 0.15 }); tone({ f: 142, slide: 90, dur: 0.9, vol: 0.18, type: 'square', cut: 600, q: 3, vib: 7, vibAmt: 10, d: 0.4, s: 0.8, r: 0.15 }); noise({ f: 450, q: 0.6, dur: 0.8, vol: 0.17, d: 0.3 }); },
    bossdie: () => { const t = ctx.currentTime; tone({ t, f: 300, slide: 40, dur: 1.2, vol: 0.28, type: 'sawtooth', cut: 1400, d: 0.5, s: 0.6 }); for (let i = 0; i < 6; i++) noise({ t: t + i * 0.12, f: 600 - i * 60, q: 0.8, dur: 0.25, vol: 0.28, d: 0.08 }); },
    ult: () => { const t = ctx.currentTime; noise({ t, f: 400, fTo: 6000, q: 1, dur: 0.32, vol: 0.2, swell: true }); [0, 7, 12, 16, 19, 24].forEach((s, i) => tone({ t: t + 0.04 + i * 0.03, f: mtof(60 + s), dur: 0.5, vol: 0.055, type: 'sawtooth', cut: 3200, d: 0.2, s: 0.5 })); tone({ t: t + 0.32, f: 95, slide: 40, dur: 0.5, vol: 0.4, type: 'sine', d: 0.2, s: 0.3 }); noise({ t: t + 0.32, f: 5000, ft: 'highpass', dur: 0.6, vol: 0.12, d: 0.2 }); },
    ready: () => { const t = ctx.currentTime; [0, 4, 7, 12].forEach((s, i) => tone({ t: t + i * 0.05, f: mtof(79 + s), dur: 0.15, vol: 0.05, type: 'square', cut: 5000, d: 0.08, s: 0.3 })); },
    slice: () => { noise({ f: 5000, fTo: 1500, q: 1.5, dur: 0.12, vol: 0.18, d: 0.05 }); tone({ f: 2200, slide: 900, dur: 0.08, vol: 0.04, type: 'sawtooth', cut: 6000, d: 0.04, s: 0.2 }); },
    hiss: () => noise({ f: 5000, ft: 'highpass', q: 0.6, dur: 0.6, vol: 0.07, a: 0.05, d: 0.25 }),
    boing: () => tone({ f: 260, slide: 620, slideT: 0.08, dur: 0.14, vol: 0.06, type: 'square', cut: 2200, d: 0.06, s: 0.3 }),
    pip: () => tone({ f: 1500 + Math.random() * 300, slide: 900, dur: 0.04, vol: 0.04, type: 'square', cut: 4000, d: 0.02, s: 0.2 }),
    fwoosh: () => noise({ f: 700, fTo: 300, q: 0.8, dur: 0.12, vol: 0.09, d: 0.05 }),
    rail: () => { tone({ f: 220, slide: 60, dur: 0.35, vol: 0.3, type: 'sawtooth', cut: 2500, cutTo: 300, d: 0.15, s: 0.3 }); noise({ f: 3000, fTo: 500, q: 0.7, dur: 0.3, vol: 0.25, d: 0.1 }); },
    whir: () => tone({ f: 300, slide: 700, dur: 0.18, vol: 0.06, type: 'sawtooth', cut: 1800, d: 0.1, s: 0.4 }),
    zap: () => { tone({ f: 1800, slide: 400, dur: 0.1, vol: 0.06, type: 'square', cut: 5000, d: 0.05, s: 0.3 }); noise({ f: 4000, q: 2, dur: 0.08, vol: 0.12, d: 0.03 }); },
    buy: () => { const t = ctx.currentTime; noise({ t, f: 3000, ft: 'highpass', dur: 0.05, vol: 0.12, d: 0.02 }); tone({ t: t + 0.05, f: 2093, dur: 0.12, vol: 0.07, type: 'triangle', d: 0.1, s: 0.3, r: 0.2 }); tone({ t: t + 0.14, f: 2637, dur: 0.3, vol: 0.07, type: 'triangle', d: 0.15, s: 0.3, r: 0.3 }); },
    deny: () => tone({ f: 140, dur: 0.25, vol: 0.12, type: 'square', cut: 900, d: 0.1, s: 0.7 }),
    equip: () => { noise({ f: 1500, fTo: 5000, q: 2, dur: 0.12, vol: 0.12, d: 0.05 }); tone({ f: 600, slide: 1100, dur: 0.1, vol: 0.06, type: 'square', cut: 3000, d: 0.06, s: 0.3 }); },
    drink: () => { const t = ctx.currentTime; for (let i = 0; i < 3; i++) tone({ t: t + i * 0.09, f: 320 + i * 60, slide: 520 + i * 60, dur: 0.07, vol: 0.09, type: 'sine', d: 0.04, s: 0.3 }); },
    powerup: () => { const t = ctx.currentTime; [0, 4, 7, 12, 16, 19].forEach((s, i) => tone({ t: t + i * 0.04, f: mtof(72 + s), dur: 0.12, vol: 0.06, type: 'triangle', d: 0.08, s: 0.3 })); tone({ t, f: 300, slide: 1200, dur: 0.25, vol: 0.05, type: 'square', cut: 3000, d: 0.12, s: 0.4 }); noise({ t: t + 0.12, f: 7000, ft: 'highpass', dur: 0.3, vol: 0.08, d: 0.12 }); },
    expire: () => { const t = ctx.currentTime; tone({ t, f: mtof(76), dur: 0.1, vol: 0.05, type: 'triangle', d: 0.06, s: 0.3 }); tone({ t: t + 0.1, f: mtof(69), dur: 0.16, vol: 0.05, type: 'triangle', d: 0.08, s: 0.3 }); },
    clang: () => { tone({ f: 880, dur: 0.25, vol: 0.1, type: 'square', cut: 5000, d: 0.08, s: 0.3, r: 0.1 }); tone({ f: 1347, dur: 0.3, vol: 0.07, type: 'triangle', d: 0.1, s: 0.3, r: 0.1 }); noise({ f: 6000, ft: 'highpass', dur: 0.1, vol: 0.15, d: 0.03 }); },
    freeze: () => { noise({ f: 6000, fTo: 1200, q: 2, dur: 0.45, vol: 0.14, d: 0.15 }); tone({ f: 2400, slide: 1200, dur: 0.3, vol: 0.05, type: 'sine', d: 0.15, s: 0.3 }); },
    boom: () => { tone({ f: 110, slide: 40, dur: 0.3, vol: 0.35, type: 'sine', d: 0.12, s: 0.2 }); noise({ f: 700, fTo: 200, q: 0.7, dur: 0.25, vol: 0.3, d: 0.08 }); },
    squeak: () => { const t = ctx.currentTime; tone({ t, f: 2300, slide: 3100, slideT: 0.05, dur: 0.07, vol: 0.05, type: 'sine', vib: 30, vibAmt: 60, d: 0.04, s: 0.3 }); tone({ t: t + 0.08, f: 2600, slide: 2100, dur: 0.06, vol: 0.04, type: 'sine', d: 0.03, s: 0.2 }); },
    cork: () => { tone({ f: 620, slide: 1500, slideT: 0.02, dur: 0.06, vol: 0.2, type: 'sine', d: 0.03, s: 0.1 }); noise({ f: 2400, q: 1.4, dur: 0.05, vol: 0.2, d: 0.02 }); noise({ f: 7000, ft: 'highpass', dur: 0.4, vol: 0.06, a: 0.02, d: 0.2 }); },
    fizz: () => noise({ f: 7000, ft: 'highpass', q: 0.8, dur: 0.5, vol: 0.06, a: 0.08, d: 0.2 }),
    glass: () => { const t = ctx.currentTime; noise({ t, f: 4200, q: 0.6, dur: 0.35, vol: 0.28, d: 0.1 }); [2637, 3520, 4186, 3136].forEach((f, i) => tone({ t: t + i * 0.03, f, dur: 0.25, vol: 0.04, type: 'triangle', d: 0.1, s: 0.2, r: 0.15 })); tone({ t, f: 140, slide: 50, dur: 0.2, vol: 0.25, type: 'sine', d: 0.1, s: 0.2 }); },
  };
  const last = {};
  function sfx(name) {
    if (!ctx || !sfxOn || !S[name]) return;
    const now = performance.now();
    if (last[name] && now - last[name] < 40) return;
    last[name] = now;
    try { S[name](); } catch (e) { /* ignore a dropped sound */ }
  }
  function jingle(kind) {
    if (!ctx || !sfxOn) return;
    const t = ctx.currentTime + 0.05;
    if (kind === 'win') {
      [60, 64, 67, 72, 67, 72, 76, 79].forEach((m, i) => tone({ t: t + i * 0.12, f: mtof(m), dur: i === 7 ? 0.8 : 0.11, vol: 0.09, type: 'square', cut: 3500, d: 0.1, s: 0.5 }));
      [60, 64, 67, 72].forEach(m => tone({ t: t + 0.96, f: mtof(m), dur: 1.0, vol: 0.05, type: 'triangle', d: 0.4, s: 0.6 }));
    } else if (kind === 'lose') {
      [67, 66, 65].forEach((m, i) => tone({ t: t + i * 0.42, f: mtof(m - 12), dur: 0.38, vol: 0.13, type: 'sawtooth', cut: 1100, q: 2, d: 0.2, s: 0.7 }));
      tone({ t: t + 1.26, f: mtof(52), dur: 1.1, vol: 0.13, type: 'sawtooth', cut: 1100, q: 2, vib: 6, vibAmt: 10, d: 0.4, s: 0.7 });
    } else if (kind === 'floor') {
      [72, 76, 79, 84].forEach((m, i) => tone({ t: t + i * 0.08, f: mtof(m), dur: 0.16, vol: 0.07, type: 'square', cut: 4000, d: 0.08, s: 0.4 }));
    } else if (kind === 'boss') {
      // victory fanfare on the music bus: timpani roll, brass chord, choir, crash
      for (let i = 0; i < 10; i++) timp(t + i * 0.05, 38, 0.3 + i * 0.07);
      const T = t + 0.55;
      impact(T);
      [50, 57, 62, 66, 69].forEach(m => brass(T, m + 12, 1.8, 1.2));
      choir(T, [62, 66, 69, 74], 2.2, 1.4);
      [74, 78, 81, 86].forEach((m, i) => leadNote(T + 0.9 + i * 0.09, m, 0.5, 'bell', 0.8));
    }
  }
  function setMusic(on) {
    musicOn = on; save();
    if (!ctx) return;
    const g = musicBus.gain, n = ctx.currentTime;
    g.cancelScheduledValues(n); g.setValueAtTime(g.value, n); g.linearRampToValueAtTime(on ? MUSIC_VOL : 0, n + 0.15);
  }
  function setSfx(on) { sfxOn = on; save(); if (ctx) sfxBus.gain.setValueAtTime(on ? SFX_VOL : 0, ctx.currentTime); }
  /* ----- offline rendering: turn a sound effect, jingle or song section into an audio buffer (used to export
     the soundtrack as files for the Godot version) ----- */
  async function renderOffline(kind, name, seconds, opts = {}) {
    const saved = { ctx, master, musicBus, sfxBus, echoIn, echoDelay, noiseBuf, revSend, distIn, song, step, nextT, musicOn, sfxOn };
    ctx = new OfflineAudioContext(2, Math.ceil(44100 * seconds), 44100);
    musicOn = true; sfxOn = true;
    try {
      buildGraph();
      if (kind === 'sfx') S[name]();
      else if (kind === 'jingle') jingle(name);
      else {
        start(name);
        if (song.boss) { song.sec = opts.sec || 'A'; song.bar = 0; song.s16 = 0; }
        const spb = 60 / song.bpm / 4;
        nextT = 0;
        while (nextT < seconds - 0.001) {
          if (song.boss) bossStep(nextT, spb);
          else { playStep(step, nextT + (step % 2 === 1 ? spb * song.swing : 0), spb); step = (step + 1) % 128; }
          nextT += spb;
        }
      }
      return await ctx.startRendering();
    } finally {
      ({ ctx, master, musicBus, sfxBus, echoIn, echoDelay, noiseBuf, revSend, distIn, song, step, nextT, musicOn, sfxOn } = saved);
    }
  }
  const songInfo = name => { const d = SONGS[name] || BOSS_SONGS[name]; return d ? { bpm: d.bpm, boss: !!BOSS_SONGS[name] } : null; };
  return { init, play, stop, sfx, jingle, setMusic, setSfx, bossPhase2, renderOffline, songInfo, sfxNames: () => Object.keys(S), get musicOn() { return musicOn; }, get sfxOn() { return sfxOn; }, get debug() { return song && { name: song.name, sec: song.sec, bar: song.bar }; } };
})();
