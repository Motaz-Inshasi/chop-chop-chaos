/* ---------- Art: every sprite is drawn with canvas paths ---------- */
const INK = '#2b1d2e';
const FONT_D = "'Lilita One', 'Arial Rounded MT Bold', 'Trebuchet MS', sans-serif";
function circ(c, x, y, r) { c.beginPath(); c.arc(x, y, Math.max(0.1, r), 0, TAU); }
function ell(c, x, y, rx, ry, rot) { c.beginPath(); c.ellipse(x, y, Math.max(0.1, rx), Math.max(0.1, ry), rot || 0, 0, TAU); }
function fs(c, fill, lw) { c.fillStyle = fill; c.fill(); lw = lw === undefined ? 3 : lw; if (lw) { c.lineWidth = lw; c.strokeStyle = INK; c.lineJoin = 'round'; c.stroke(); } }
/* shading: light from the top-left, plum-tinted core shadow */
const _rgb = {}, _tones = {}, _glow = {};
function rgbOf(h) {
  if (_rgb[h]) return _rgb[h];
  let s = h.slice(1); if (s.length === 3) s = s.replace(/./g, ch => ch + ch);
  const n = parseInt(s, 16); return (_rgb[h] = [(n >> 16) & 255, (n >> 8) & 255, n & 255]);
}
function tint(h, k) {
  const a = rgbOf(h), b = k > 0 ? [255, 255, 255] : [48, 18, 58], m = Math.abs(k);
  return 'rgb(' + Math.round(a[0] + (b[0] - a[0]) * m) + ',' + Math.round(a[1] + (b[1] - a[1]) * m) + ',' + Math.round(a[2] + (b[2] - a[2]) * m) + ')';
}
function tones(h) { return _tones[h] || (_tones[h] = [tint(h, 0.55), h, tint(h, -0.42)]); }
// Shaded gradients are cached by colour, position and size, so a frame reuses them instead of building hundreds.
const _grad = new Map();
function sfill(c, cx, cy, r, base, lw) {
  const key = base + '|' + Math.round(cx * 2) + '|' + Math.round(cy * 2) + '|' + Math.round(r * 2);
  let g = _grad.get(key);
  if (!g) {
    if (_grad.size > 4000) _grad.clear();
    const tn = tones(base);
    g = c.createRadialGradient(cx - r * 0.38, cy - r * 0.48, r * 0.06, cx, cy, r * 1.22);
    g.addColorStop(0, tn[0]); g.addColorStop(0.45, tn[1]); g.addColorStop(1, tn[2]);
    _grad.set(key, g);
  }
  c.fillStyle = g; c.fill();
  lw = lw === undefined ? 3 : lw;
  if (lw) { c.lineWidth = lw; c.strokeStyle = INK; c.lineJoin = 'round'; c.stroke(); }
}
function hexA(h, a) { const [r, g, b] = rgbOf(h); return 'rgba(' + r + ',' + g + ',' + b + ',' + a + ')'; }
function glow(c, x, y, R, col, a) {
  let s = _glow[col];
  if (!s) {
    s = document.createElement('canvas'); s.width = s.height = 64;
    const g = s.getContext('2d'), [r, gg, b] = rgbOf(col);
    const gr = g.createRadialGradient(32, 32, 0, 32, 32, 32);
    gr.addColorStop(0, 'rgba(' + r + ',' + gg + ',' + b + ',0.85)'); gr.addColorStop(0.35, 'rgba(' + r + ',' + gg + ',' + b + ',0.35)'); gr.addColorStop(1, 'rgba(' + r + ',' + gg + ',' + b + ',0)');
    g.fillStyle = gr; g.fillRect(0, 0, 64, 64); _glow[col] = s;
    const drop = () => { if (_glow[col] === s) delete _glow[col]; };
    s.addEventListener('contextlost', drop); s.addEventListener('contextrestored', drop);
  }
  c.globalAlpha = a === undefined ? 1 : a; c.drawImage(s, x - R, y - R, R * 2, R * 2); c.globalAlpha = 1;
}
function rr(c, x, y, w, h, r) {
  r = Math.max(0, Math.min(r, w / 2, h / 2));
  c.beginPath(); c.moveTo(x + r, y);
  c.arcTo(x + w, y, x + w, y + h, r); c.arcTo(x + w, y + h, x, y + h, r);
  c.arcTo(x, y + h, x, y, r); c.arcTo(x, y, x + w, y, r); c.closePath();
}
function shadow(c, x, y, rx, ry, a) { c.fillStyle = 'rgba(25,10,30,' + (a || 0.22) + ')'; ell(c, x, y, rx, ry); c.fill(); }
function hl(c, x, y, rx, ry, rot, a) { c.fillStyle = 'rgba(255,255,255,' + (a || 0.55) + ')'; ell(c, x, y, rx, ry, rot === undefined ? -0.5 : rot); c.fill(); }
function eye(c, x, y, r, lx, ly, closed) {
  if (closed) { c.beginPath(); c.moveTo(x - r, y); c.quadraticCurveTo(x, y + r * 0.7, x + r, y); c.lineWidth = 2.5; c.lineCap = 'round'; c.strokeStyle = INK; c.stroke(); return; }
  circ(c, x, y, r); fs(c, '#fff', 2.2);
  const px = x + lx * r * 0.42, py = y + ly * r * 0.42;
  circ(c, px, py, r * 0.52); c.fillStyle = INK; c.fill();
  circ(c, px - r * 0.18, py - r * 0.2, r * 0.17); c.fillStyle = '#fff'; c.fill();
}
function xEye(c, x, y, s) { c.beginPath(); c.moveTo(x - s, y - s); c.lineTo(x + s, y + s); c.moveTo(x + s, y - s); c.lineTo(x - s, y + s); c.lineWidth = 2.6; c.lineCap = 'round'; c.strokeStyle = INK; c.stroke(); }
function brow(c, x, y, w, ang) { c.save(); c.translate(x, y); c.rotate(ang); c.beginPath(); c.moveTo(-w / 2, 0); c.lineTo(w / 2, 0); c.lineWidth = 3.5; c.lineCap = 'round'; c.strokeStyle = INK; c.stroke(); c.restore(); }
function heartPath(c, x, y, s) {
  c.beginPath(); c.moveTo(x, y + s * 0.9);
  c.bezierCurveTo(x - s * 1.4, y - s * 0.1, x - s * 0.75, y - s * 1.25, x, y - s * 0.45);
  c.bezierCurveTo(x + s * 0.75, y - s * 1.25, x + s * 1.4, y - s * 0.1, x, y + s * 0.9); c.closePath();
}
function star(c, x, y, r, col) { c.beginPath(); for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4, k = i % 2 ? r * 0.35 : r; c.lineTo(x + Math.cos(a) * k, y + Math.sin(a) * k); } c.closePath(); c.fillStyle = col; c.fill(); }
function otext(c, s, x, y, size, fill, align, lw) {
  c.font = size + 'px ' + FONT_D; c.textAlign = align || 'left'; c.textBaseline = 'middle'; c.lineJoin = 'round';
  c.lineWidth = lw === undefined ? Math.max(3, size * 0.24) : lw; c.strokeStyle = INK; c.strokeText(s, x, y);
  c.fillStyle = fill; c.fillText(s, x, y);
}

/* ----- the chef ----- */
function drawChef(c, p, time, ko, koT) {
  const walk = p.moving && !ko;
  const ph = p.walkT * 16;
  const bob = walk ? Math.abs(Math.sin(ph)) * 3.5 : Math.sin(time * 2.6) * 0.8;
  const sq = walk ? 1 + Math.sin(ph * 2) * 0.035 : 1 + Math.sin(time * 2.6) * 0.02;
  shadow(c, p.x, p.y, 17, 6);
  const blink = p.blinkT < 0;
  const aimUp = Math.sin(p.aim) < -0.25;
  const f = p.facing;
  c.save(); c.translate(p.x, p.y);
  if (p.iframes > 0 && !ko && Math.floor(time * 20) % 2 === 0) c.globalAlpha = 0.45;
  if (ko) c.rotate(-f * Math.PI / 2 * Math.min(1, koT * 4));
  if (aimUp && !ko) drawHeldWeapon(c, p, -bob);
  const fa = walk ? Math.sin(ph) * 4 : 0;
  ell(c, -6 + fa, -3, 6, 4); fs(c, '#3b2a3f', 2.5);
  ell(c, 6 - fa, -3, 6, 4); fs(c, '#3b2a3f', 2.5);
  drawChefBody(c, p, time, f, sq, bob, blink, ko);
  if (!aimUp && !ko) drawHeldWeapon(c, p, -bob);
  c.restore();
}
const CHAR_LOOK = {
  gusto: { coat: '#fbf7ff', skin: '#ffd2b0', w: 1 },
  rosa: { coat: '#ffd6e6', skin: '#f5c7a0', w: 0.95 },
  brutus: { coat: '#efe6d8', skin: '#e0a27a', w: 1.22 },
  yuki: { coat: '#2b3a67', skin: '#f2d2b6', w: 0.92 },
  nonna: { coat: '#b7a2d9', skin: '#f0c8a8', w: 1.02 },
};
function drawChefBody(c, p, time, f, sq, bob, blink, ko) {
  const id = CHAR_LOOK[p.char] ? p.char : 'gusto', L = CHAR_LOOK[id];
  c.save(); c.translate(0, -bob); c.scale(f * (2 - sq) * L.w, sq);
  // body
  ell(c, 0, -16, 15, 14); sfill(c, 0, -16, 15, L.coat);
  if (id === 'brutus') {
    rr(c, -10, -25, 20, 23, 6); sfill(c, 0, -14, 14, '#b8363a', 2.2);
    c.strokeStyle = 'rgba(255,255,255,0.35)'; c.lineWidth = 1.5; c.beginPath(); c.moveTo(-6, -20); c.lineTo(6, -20); c.moveTo(-6, -12); c.lineTo(6, -12); c.stroke();
  } else if (id === 'nonna') {
    rr(c, -9, -23, 18, 21, 6); sfill(c, 0, -13, 13, '#fff8ee', 2.2);
    c.fillStyle = '#ff8a9a'; [[-4, -17], [3, -11], [-2, -7], [5, -19]].forEach(([x, y]) => { circ(c, x, y, 1.6); c.fill(); });
  } else if (id === 'yuki') {
    c.beginPath(); c.moveTo(-9, -27); c.lineTo(2, -14); c.moveTo(9, -27); c.lineTo(-2, -16); c.lineWidth = 3; c.strokeStyle = '#ffffff'; c.stroke();
    rr(c, -15, -14, 30, 4, 2); fs(c, '#b8363a', 1.8);
  } else {
    c.fillStyle = INK; [[-3, -20], [-3, -13], [4, -20], [4, -13]].forEach(([x, y]) => { circ(c, x, y, 1.6); c.fill(); });
  }
  if (id === 'gusto' || id === 'rosa') { c.beginPath(); c.moveTo(-9, -27); c.quadraticCurveTo(0, -21, 9, -27); c.lineTo(3, -22); c.lineTo(0, -17); c.lineTo(-3, -22); c.closePath(); fs(c, id === 'rosa' ? '#ff6fa8' : '#ef4b3f', 2.2); }
  // hair behind the head
  if (id === 'rosa') { ell(c, -12, -38, 5.5, 9, 0.5); sfill(c, -12, -38, 8, '#6b3b23', 2.2); }
  if (id === 'nonna') { circ(c, -4, -49, 6); sfill(c, -4, -49, 6, '#dcd7e0', 2.2); }
  if (id === 'yuki') { const w = Math.sin(time * 8) * 3; c.beginPath(); c.moveTo(-12, -41); c.quadraticCurveTo(-20, -40 + w, -25, -36 - w); c.moveTo(-12, -40); c.quadraticCurveTo(-19, -36 - w, -23, -31 + w); c.lineWidth = 5; c.strokeStyle = INK; c.lineCap = 'round'; c.stroke(); c.lineWidth = 2.6; c.strokeStyle = '#ffffff'; c.stroke(); }
  if (id === 'brutus') { const w = Math.sin(time * 6) * 2; c.beginPath(); c.moveTo(-12, -42); c.lineTo(-20, -44 + w); c.lineTo(-19, -38 + w); c.closePath(); fs(c, '#3a2a3f', 2); }
  // head
  circ(c, 0, -36, 12.5); sfill(c, 0, -36, 12.5, L.skin);
  // hair / headwear on top
  if (id === 'rosa') { c.beginPath(); c.arc(0, -37, 13.2, Math.PI, 0); c.lineTo(11, -38); c.quadraticCurveTo(3, -45, -5, -40); c.quadraticCurveTo(-10, -38, -12.5, -33); c.closePath(); sfill(c, 0, -44, 12, '#6b3b23', 2.2); }
  else if (id === 'nonna') { c.beginPath(); c.arc(0, -37, 13.2, Math.PI * 1.02, Math.PI * 1.98); c.quadraticCurveTo(4, -45, -2, -44); c.quadraticCurveTo(-8, -44, -13, -38); c.closePath(); sfill(c, 0, -44, 12, '#e4e0e8', 2.2); }
  else if (id === 'yuki') {
    c.beginPath(); c.moveTo(-13, -37); c.lineTo(-12, -46); c.lineTo(-7, -44); c.lineTo(-4, -51); c.lineTo(1, -46); c.lineTo(5, -52); c.lineTo(8, -46); c.lineTo(13, -47); c.lineTo(12.8, -37); c.quadraticCurveTo(0, -44, -13, -37); c.closePath(); sfill(c, 0, -46, 12, '#262033', 2.2);
    rr(c, -13.5, -45, 27, 5, 2); fs(c, '#ffffff', 2);
  } else if (id === 'brutus') {
    c.beginPath(); c.arc(0, -37, 13.2, Math.PI * 1.02, Math.PI * 1.98); c.closePath(); sfill(c, 0, -44, 12, '#3a2a3f', 2.2);
  }
  c.fillStyle = 'rgba(255,110,110,0.45)'; ell(c, -7.5, -32, 3.2, 2.2); c.fill(); ell(c, 8.5, -32, 3.2, 2.2); c.fill();
  const lx = Math.cos(p.aim) * f, ly = Math.sin(p.aim);
  const er = id === 'yuki' ? 3.4 : 4;
  if (ko) { xEye(c, -4, -38, 3); xEye(c, 5.5, -38, 3); }
  else { eye(c, -4, -38.5, er, lx, ly, blink); eye(c, 5.5, -38.5, er, lx, ly, blink); }
  if (id === 'rosa' && !ko && !blink) { c.beginPath(); c.moveTo(-7.5, -41); c.lineTo(-9.5, -43); c.moveTo(9, -41); c.lineTo(11, -43); c.lineWidth = 1.8; c.strokeStyle = INK; c.stroke(); }
  if (id === 'brutus') { brow(c, -4, -43.5, 8, 0.3); brow(c, 5.5, -43.5, 8, -0.3); }
  if (id === 'yuki') { brow(c, -4, -43, 6, 0.1); brow(c, 5.5, -43, 6, -0.1); }
  if (id === 'nonna') { c.lineWidth = 1.8; c.strokeStyle = '#5c4033'; circ(c, -4, -38.5, 5.3); c.stroke(); circ(c, 5.5, -38.5, 5.3); c.stroke(); c.beginPath(); c.moveTo(1.3, -38.5); c.lineTo(0.2, -38.5); c.stroke(); }
  circ(c, 1.5 + lx * 1.2, -33.5, id === 'brutus' ? 3.5 : 3); fs(c, id === 'yuki' ? '#f0b898' : '#ffb08a', 2);
  // mouth and facial hair
  if (id === 'gusto') {
    c.beginPath(); c.moveTo(1.5, -31);
    c.bezierCurveTo(-3, -34, -10, -31, -12, -26.5); c.bezierCurveTo(-7, -28.5, -3, -28, 1.5, -29.5);
    c.bezierCurveTo(6, -28, 10, -28.5, 15, -26.5); c.bezierCurveTo(13, -31, 6, -34, 1.5, -31); c.closePath(); fs(c, '#6b3b23', 2);
  } else if (id === 'brutus') {
    c.beginPath(); c.moveTo(-12, -33); c.quadraticCurveTo(-12, -20, 0.5, -19); c.quadraticCurveTo(13, -20, 12.5, -33); c.quadraticCurveTo(6, -29, 0.5, -29.5); c.quadraticCurveTo(-5, -29, -12, -33); c.closePath(); sfill(c, 0, -26, 10, '#2a1a1a', 2);
    rr(c, -2.5, -28, 7, 3, 1.2); fs(c, '#ffffff', 1.2);
  } else {
    c.beginPath(); c.arc(1, -30.5, id === 'nonna' ? 3.6 : 3, 0.25, Math.PI - 0.25); c.lineWidth = 2; c.strokeStyle = INK; c.lineCap = 'round'; c.stroke();
    if (id === 'rosa') { c.fillStyle = '#e8325a'; ell(c, 1, -28.3, 2, 1.1); c.fill(); }
  }
  // hats
  if (id === 'gusto') {
    c.beginPath(); c.moveTo(-10, -49);
    c.bezierCurveTo(-21, -55, -17, -72, -6, -67); c.bezierCurveTo(-4, -77, 9, -77, 8, -67);
    c.bezierCurveTo(19, -71, 21, -55, 10, -49); c.closePath(); sfill(c, 0, -62, 16, '#ffffff', 2.5);
    rr(c, -10.5, -52, 21, 7, 2.5); sfill(c, 0, -48.5, 11, '#f4eefa', 2.5);
  } else if (id === 'rosa') {
    c.beginPath(); c.moveTo(-8, -52); c.bezierCurveTo(-15, -56, -10, -66, -2, -62); c.bezierCurveTo(1, -68, 10, -66, 8, -60); c.bezierCurveTo(14, -60, 13, -53, 8, -52); c.closePath(); sfill(c, 0, -58, 12, '#ffffff', 2.4);
    rr(c, -9, -54, 18, 5, 2); sfill(c, 0, -51.5, 9, '#ff6fa8', 2.2);
  }
  c.restore();
}
function drawPanShape(c) {
  rr(c, -46, -4, 28, 8, 4); sfill(c, -32, 0, 14, '#5c341f', 2.5);
  circ(c, 0, 0, 22); sfill(c, 0, 0, 22, '#4a4450', 3);
  circ(c, 0, 0, 15.5); c.fillStyle = '#2a2430'; c.fill();
  hl(c, -7, -8, 6, 3, -0.6, 0.35);
}
function drawCleaverShape(c) {
  rr(c, -28, -3.5, 14, 7, 3); sfill(c, -21, 0, 8, '#5c341f', 2.2);
  rr(c, -15, -12, 32, 24, 3); sfill(c, 0, -2, 18, '#dfe5ec', 2.5);
  c.fillStyle = 'rgba(255,255,255,0.8)'; c.fillRect(-13, 8, 28, 2.5);
  circ(c, -8, -6, 2.6); c.fillStyle = INK; c.fill();
}
function drawPot(c, t, time) {
  c.save(); c.translate(t.x, t.y);
  shadow(c, 0, 0, 28, 7);
  const s = 1 + (t.recoil || 0) * 0.08;
  c.scale(s, 2 - s);
  for (let i = 0; i < 3; i++) { const x = -10 + i * 10, h = 10 + Math.sin(time * 4 + i * 2) * 3; c.beginPath(); c.moveTo(x, -44); c.quadraticCurveTo(x - 5, -50 - h * 0.5, x, -52 - h); c.lineWidth = 2.5; c.lineCap = 'round'; c.strokeStyle = 'rgba(255,255,255,0.6)'; c.stroke(); }
  rr(c, -27, -31, 7, 7, 2); fs(c, '#5c4033', 2); rr(c, 20, -31, 7, 7, 2); fs(c, '#5c4033', 2);
  rr(c, -22, -36, 44, 34, 10); sfill(c, 0, -20, 26, '#c9d2dc', 3);
  ell(c, 0, -36, 22, 6); sfill(c, 0, -36, 22, '#e8322a', 2.5);
  c.strokeStyle = '#ffd86b'; c.lineWidth = 2;
  for (let i = 0; i < 3; i++) { c.beginPath(); c.moveTo(-14 + i * 9, -36); c.quadraticCurveTo(-10 + i * 9, -42, -6 + i * 9, -36); c.stroke(); }
  [[-8, -39], [6, -40], [0, -37]].forEach(([x, y]) => { circ(c, x, y, 3.6); sfill(c, x, y, 3.6, '#9a5530', 1.6); });
  rr(c, -18, 5, 36, 5, 2.5); c.fillStyle = 'rgba(29,20,32,0.7)'; c.fill();
  rr(c, -18, 5, 36 * clamp(t.t / t.max, 0, 1), 5, 2.5); c.fillStyle = '#9b7fd1'; c.fill();
  c.restore();
}
function drawUltIcon(c, id) {
  if (id === 'gusto') { c.save(); c.rotate(-0.5); c.scale(0.55, 0.55); c.translate(8, 0); drawPanShape(c); c.restore(); }
  else if (id === 'rosa') {
    c.beginPath(); c.moveTo(-9, 0); c.lineTo(-18, -7); c.lineTo(-17, 7); c.closePath(); fs(c, '#ff6fa8', 2);
    c.beginPath(); c.moveTo(9, 0); c.lineTo(18, -7); c.lineTo(17, 7); c.closePath(); fs(c, '#ff6fa8', 2);
    ell(c, 0, 0, 11, 8); sfill(c, 0, 0, 11, '#ff9ac4', 2.5);
    c.strokeStyle = '#ffffff'; c.lineWidth = 2; c.beginPath(); c.moveTo(-5, -6); c.lineTo(-1, 6); c.moveTo(2, -6); c.lineTo(6, 6); c.stroke();
  }
  else if (id === 'brutus') { c.save(); c.rotate(-0.4); c.scale(0.65, 0.65); drawCleaverShape(c); c.restore(); }
  else if (id === 'yuki') {
    c.save(); c.rotate(-0.7);
    rr(c, -16, -3, 10, 6, 2); sfill(c, -11, 0, 6, '#262033', 2);
    c.beginPath(); c.moveTo(-6, -3.5); c.lineTo(18, -2); c.lineTo(20, 0); c.lineTo(-6, 3.5); c.closePath(); sfill(c, 6, -1, 12, '#e4ecf5', 2);
    c.restore(); star(c, 10, -10, 4, '#9fc0ff');
  }
  else { c.save(); c.scale(0.5, 0.5); c.translate(0, 20); drawPot(c, { x: 0, y: 0, t: 1, max: 1 }, 0); c.restore(); }
}
function drawHeldWeapon(c, p, yoff) {
  c.save(); c.translate(p.facing * 6, -17 + yoff); c.rotate(p.aim);
  if (Math.cos(p.aim) < 0) c.scale(1, -1);
  c.translate(6 - p.recoil, 0);
  drawWeaponShape(c, p.weapons[p.wi]);
  circ(c, 0, 2, 4.5); fs(c, '#ffffff', 2.2);
  if (p.muzzleT > 0) { const k = p.muzzleT / 0.06; glow(c, 36, 0, 26 * k + 8, '#ffd86b', 0.9); star(c, 36, 0, 12 * k + 4, '#fffbe6'); }
  c.restore();
}
function drawWeaponShape(c, k) {
  if (k === 'ketchup') {
    rr(c, 0, -6, 22, 12, 5); fs(c, '#e8392f', 2.5);
    rr(c, 5, -3, 10, 6, 2); fs(c, '#ffd23d', 1.5);
    c.beginPath(); c.moveTo(22, -4); c.lineTo(31, -1.5); c.lineTo(31, 1.5); c.lineTo(22, 4); c.closePath(); fs(c, '#fff', 2.2);
  } else if (k === 'fork') {
    rr(c, -2, -2.5, 20, 5, 2.5); fs(c, '#d8dee6', 2.2);
    rr(c, 17, -7, 4, 14, 2); fs(c, '#d8dee6', 2);
    for (const y of [-7, -1.2, 4.6]) { rr(c, 20, y, 13, 2.6, 1.3); fs(c, '#d8dee6', 1.6); }
  } else if (k === 'pepper') {
    rr(c, -2, -6, 26, 12, 6); fs(c, '#8a5232', 2.5);
    c.fillStyle = 'rgba(255,255,255,0.25)'; c.fillRect(4, -4, 14, 2.5);
    rr(c, 22, -4.5, 7, 9, 2); fs(c, '#c9d2dc', 2);
    circ(c, -4, 0, 4); fs(c, '#5c341f', 2);
  } else if (k === 'cream') {
    c.beginPath(); c.moveTo(-2, -8); c.lineTo(22, -3); c.lineTo(22, 3); c.lineTo(-2, 8); c.closePath(); sfill(c, 8, 0, 12, '#fff3e6', 2.5);
    c.strokeStyle = '#ff9ac4'; c.lineWidth = 2; c.beginPath(); c.moveTo(4, -6); c.lineTo(4, 6); c.moveTo(11, -4.5); c.lineTo(11, 4.5); c.stroke();
    c.beginPath(); c.moveTo(22, -3.5); c.lineTo(30, 0); c.lineTo(22, 3.5); c.closePath(); fs(c, '#c9d2dc', 2);
  } else if (k === 'cleaver') {
    c.save(); c.translate(16, 0); c.scale(0.7, 0.7); drawCleaverShape(c); c.restore();
  } else if (k === 'mustard') {
    rr(c, 0, -6.5, 22, 13, 5); sfill(c, 11, 0, 12, '#ffcf2e', 2.5);
    rr(c, 6, -3, 9, 6, 2); fs(c, '#ef4b3f', 1.5);
    c.beginPath(); c.moveTo(22, -4); c.lineTo(32, -1.5); c.lineTo(32, 1.5); c.lineTo(22, 4); c.closePath(); fs(c, '#ef4b3f', 2.2);
  } else if (k === 'egg') {
    rr(c, -2, -4, 18, 8, 3); sfill(c, 7, 0, 10, '#ff8a2a', 2.2);
    ell(c, 24, 0, 9, 7); sfill(c, 22, -2, 9, '#fff8e8', 2.5);
  } else if (k === 'chopstick') {
    for (const y of [-4.5, 1.5]) { rr(c, -2, y, 34, 3, 1.5); fs(c, '#d9a066', 1.8); c.fillStyle = '#ef4b3f'; c.fillRect(-1, y + 0.5, 6, 2); }
  } else if (k === 'peas') {
    for (const y of [-4.5, 0, 4.5]) { rr(c, 16, y - 1.5, 15, 3, 1.5); fs(c, '#9aa6b3', 1.6); }
    rr(c, -2, -8, 20, 16, 5); sfill(c, 8, 0, 12, '#bfe9ff', 2.5);
    c.fillStyle = '#7ddc5a'; [[3, -3], [8, 2], [12, -3], [4, 4]].forEach(([x, y]) => { circ(c, x, y, 2); c.fill(); });
  } else if (k === 'flamer') {
    rr(c, 17, -3, 12, 6, 2); fs(c, '#9aa6b3', 2);
    rr(c, -2, -6, 20, 12, 5); sfill(c, 8, 0, 12, '#e8322a', 2.5);
    c.beginPath(); c.moveTo(29, -3); c.quadraticCurveTo(36, 0, 29, 3); c.closePath(); c.fillStyle = '#ffb04a'; c.fill();
  } else if (k === 'pizza') {
    rr(c, -2, -3, 18, 6, 3); fs(c, '#5c341f', 2.2); rr(c, 14, -2, 8, 4, 2); fs(c, '#9aa6b3', 1.6);
    circ(c, 26, 0, 8.5); sfill(c, 26, 0, 8.5, '#dfe5ec', 2.2); circ(c, 26, 0, 2.5); fs(c, '#9aa6b3', 1.5);
  } else if (k === 'corn') {
    c.beginPath(); c.moveTo(-2, 0); c.quadraticCurveTo(6, -12, 14, -5); c.quadraticCurveTo(6, 0, 14, 5); c.quadraticCurveTo(6, 12, -2, 0); c.closePath(); fs(c, '#6cc456', 2);
    ell(c, 18, 0, 14, 6.5); sfill(c, 18, 0, 14, '#ffd23d', 2.5);
    c.fillStyle = '#e3a91c'; for (let x = 9; x < 30; x += 4) for (const y of [-2.5, 1.5]) { c.fillRect(x, y, 2, 2); }
  } else if (k === 'honey') {
    rr(c, -2, -2, 20, 4, 2); fs(c, '#c98a4b', 2);
    ell(c, 25, 0, 8, 7); sfill(c, 25, 0, 8, '#ffb52e', 2.5);
    c.strokeStyle = 'rgba(140,80,0,0.6)'; c.lineWidth = 1.5; for (const x of [21, 25, 29]) { c.beginPath(); c.moveTo(x, -6); c.lineTo(x, 6); c.stroke(); }
  } else if (k === 'melon') {
    c.beginPath(); c.moveTo(-2, 0); c.arc(-2, 0, 32, -0.42, 0.42); c.closePath(); sfill(c, 14, 0, 18, '#ff5a6a', 2.5);
    c.beginPath(); c.arc(-2, 0, 30, -0.4, 0.4); c.lineWidth = 4; c.strokeStyle = '#3fae4a'; c.stroke();
    c.fillStyle = '#2a1a1a'; [[12, -3], [18, 3], [22, -5], [24, 1]].forEach(([x, y]) => { ell(c, x, y, 1.4, 2.2, 0.4); c.fill(); });
  } else if (k === 'whisk') {
    rr(c, -2, -3, 14, 6, 3); fs(c, '#5c341f', 2.2);
    for (const ry of [8, 4]) { ell(c, 22, 0, 11, ry); c.lineWidth = 4.5; c.strokeStyle = INK; c.stroke(); c.lineWidth = 2; c.strokeStyle = '#e4e9ef'; c.stroke(); }
    star(c, 34, -5, 4, '#7fe8ff'); star(c, 30, 6, 3, '#7fe8ff');
  } else if (k === 'popper') {
    [[2, -9], [8, -11], [13, -8]].forEach(([x, y]) => { circ(c, x, y, 4); sfill(c, x, y, 4, '#fff3c4', 1.8); });
    rr(c, 15, -3, 14, 6, 2); fs(c, '#9aa6b3', 2);
    rr(c, -2, -7, 18, 14, 4); sfill(c, 7, 0, 12, '#ef4b3f', 2.5);
    c.fillStyle = '#ffffff'; c.fillRect(2, -6, 3, 12); c.fillRect(9, -6, 3, 12);
  } else if (k === 'baguette') {
    rr(c, -4, -5, 40, 10, 5); sfill(c, 16, 0, 20, '#e9b46a', 2.5);
    c.strokeStyle = '#b97a3d'; c.lineWidth = 2; c.lineCap = 'round';
    for (const x of [4, 12, 20, 28]) { c.beginPath(); c.moveTo(x - 2, 2); c.lineTo(x + 3, -2); c.stroke(); }
  } else if (k === 'ladle') {
    rr(c, -2, -2, 22, 4, 2); sfill(c, 10, 0, 12, '#ffd23d', 2);
    circ(c, 26, 0, 8.5); sfill(c, 26, 0, 9, '#ffd23d', 2.5); ell(c, 26, -1, 5.5, 3.2); c.fillStyle = '#ff9a2a'; c.fill();
    star(c, 30, -8, 4, '#ffffff');
  } else if (k === 'dragon') {
    c.beginPath(); c.moveTo(0, -6); c.bezierCurveTo(14, -9, 28, -6, 34, 0); c.bezierCurveTo(28, 6, 14, 9, 0, 6); c.closePath(); sfill(c, 16, -1, 18, '#c81e3a', 2.5);
    rr(c, -5, -3, 7, 6, 2); fs(c, '#3fae4a', 2);
    circ(c, 9, -2, 2.2); c.fillStyle = '#ffdf5a'; c.fill();
    glow(c, 35, 0, 12, '#ff7a2f', 0.8);
  } else if (k === 'blender') {
    rr(c, -2, -7, 11, 14, 3); fs(c, '#3a3440', 2.2);
    c.beginPath(); c.moveTo(8, -6); c.lineTo(31, -10); c.lineTo(31, 10); c.lineTo(8, 6); c.closePath(); c.fillStyle = 'rgba(205,240,255,0.7)'; c.fill(); c.lineWidth = 2.5; c.strokeStyle = INK; c.stroke();
    c.beginPath(); c.arc(20, 0, 5, 0.3, 4.6); c.lineWidth = 2.5; c.strokeStyle = '#b48cff'; c.stroke();
  } else if (k === 'sprinkle') {
    rr(c, -2, -3, 10, 6, 2); fs(c, '#9aa6b3', 2);
    circ(c, 19, 0, 11); sfill(c, 19, 0, 11, '#ffa6c4', 2.5); circ(c, 19, 0, 3.8); fs(c, '#d39a5a', 2);
    SPRINKLES.forEach((col, i) => { const a = i * 1.05; c.save(); c.translate(19 + Math.cos(a) * 7.5, Math.sin(a) * 7.5); c.rotate(a + 1); c.fillStyle = col; c.fillRect(-2, -0.8, 4, 1.6); c.restore(); });
  } else if (k === 'cheese') {
    rr(c, -2, -3, 9, 6, 2); fs(c, '#8a5232', 2);
    circ(c, 16, 0, 11); fs(c, '#ffd23d', 2.5);
    c.fillStyle = '#e3a91c'; circ(c, 13, -4, 2.6); c.fill(); circ(c, 20, 3, 2.2); c.fill(); circ(c, 14, 5, 1.6); c.fill();
  } else if (WEAPON_ART2[k]) WEAPON_ART2[k](c);
}
/* Icons for the Godot version's second weapon menu (the web game never uses these keys). Same frame as the
   ones above: grip at the origin, pointing right, about 34 x 20. */
function nozzle(c, x, col) { c.beginPath(); c.moveTo(x, -4); c.lineTo(x + 9, -1.5); c.lineTo(x + 9, 1.5); c.lineTo(x, 4); c.closePath(); fs(c, col, 2.2); }
function handle(c, len, col) { rr(c, -2, -2.5, len, 5, 2.5); fs(c, col || '#5c341f', 2.2); }
const WEAPON_ART2 = {
  foam: c => { handle(c, 9, '#6d7680'); circ(c, 15, 0, 8.5); sfill(c, 15, 0, 8.5, '#bfefff', 2.5); rr(c, 21, -3, 12, 6, 2); fs(c, '#e4f6ff', 2); circ(c, 13, -2.5, 1.8); c.fillStyle = '#ffffff'; c.fill(); circ(c, 17.5, 3, 1.4); c.fill(); circ(c, 35, -1, 2.6); fs(c, '#ffffff', 1.2); circ(c, 38, -5, 1.8); fs(c, '#ffffff', 1); },
  stirfry: c => { handle(c, 12); ell(c, 22, 0, 12, 6.5); sfill(c, 22, 0, 12, '#3a3440', 2.5); ell(c, 22, -3, 8.5, 2.6); c.fillStyle = '#e8a23a'; c.fill(); circ(c, 25, -9.5, 2.4); fs(c, '#6cc456', 1.2); circ(c, 18.5, -10.5, 2.1); fs(c, '#ef4b3f', 1.2); circ(c, 29, -6.5, 1.8); fs(c, '#ffd23d', 1.1); },
  cocoa: c => { rr(c, -2, -7, 24, 14, 5); sfill(c, 10, 0, 13, '#6b3a22', 2.5); rr(c, 5, -7, 5, 14, 1.5); fs(c, '#fff3e6', 1.6); nozzle(c, 22, '#3b2418'); rr(c, 9, -12.5, 8, 6, 2.5); fs(c, '#ffffff', 1.8); },
  bbq: c => { rr(c, 0, -6.5, 22, 13, 5); sfill(c, 11, 0, 12, '#7a3a1e', 2.5); rr(c, 5, -3, 10, 6, 2); fs(c, '#ff9a2a', 1.5); nozzle(c, 22, '#2a1d2e'); },
  olive: c => { rr(c, -2, -5, 24, 10, 4); sfill(c, 10, 0, 12, '#5d6e2a', 2.5); ell(c, 27, 0, 6, 4.5); sfill(c, 27, 0, 6, '#3d4a1a', 2.2); circ(c, 29, -0.5, 1.8); c.fillStyle = '#ef4b3f'; c.fill(); },
  spatula: c => { handle(c, 17); rr(c, 14, -8, 19, 16, 3); sfill(c, 23, 0, 12, '#c9d2dc', 2.5); c.fillStyle = INK; for (const y of [-4, 0, 4]) c.fillRect(19, y - 0.8, 10, 1.6); },
  salt: c => { rr(c, -2, -7, 20, 14, 6); sfill(c, 8, 0, 12, '#f4f4f4', 2.5); rr(c, 17, -6, 9, 12, 3); fs(c, '#9aa6b3', 2.2); c.fillStyle = INK; for (const [x, y] of [[21, -3], [23, 0], [21, 3]]) { circ(c, x, y, 1); c.fill(); } },
  sprout: c => { rr(c, -2, -4, 22, 8, 3); fs(c, '#4e7d35', 2.2); circ(c, 26, 0, 6.5); sfill(c, 26, 0, 6.5, '#7fbf4d', 2.2); ell(c, 26, -6, 2, 3.5, 0.4); fs(c, '#4e9a3a', 1.6); },
  noodle: c => { for (const y of [-3.5, 1.5]) { rr(c, -2, y, 30, 2.6, 1.3); fs(c, '#d9a066', 1.6); } c.beginPath(); c.moveTo(18, 0); for (let x = 18; x <= 34; x += 2) c.lineTo(x, Math.sin(x * 0.9) * 3); c.lineWidth = 4.5; c.strokeStyle = INK; c.lineCap = 'round'; c.stroke(); c.lineWidth = 2.2; c.strokeStyle = '#ffe3a0'; c.stroke(); },
  garlic: c => { handle(c, 14); c.beginPath(); c.moveTo(18, 0); c.bezierCurveTo(18, -11, 34, -11, 34, 0); c.bezierCurveTo(34, 9, 18, 9, 18, 0); c.closePath(); sfill(c, 26, -1, 9, '#f3dfa8', 2.5); c.strokeStyle = 'rgba(140,110,60,0.6)'; c.lineWidth = 1.4; for (const x of [22, 26, 30]) { c.beginPath(); c.moveTo(26, -7); c.quadraticCurveTo(x, 0, 26, 6); c.stroke(); } },
  jelly: c => { rr(c, -2, -8, 22, 16, 5); sfill(c, 9, 0, 12, '#d8f2ff', 2.5); SPRINKLES.forEach((col, i) => { ell(c, 3 + (i % 3) * 5, -3 + Math.floor(i / 3) * 5, 2.4, 1.6, i); c.fillStyle = col; c.fill(); }); nozzle(c, 20, '#9aa6b3'); },
  lemon: c => { handle(c, 13, '#e8c13a'); ell(c, 24, 0, 10, 7.5); sfill(c, 23, -1, 10, '#ffe23a', 2.5); ell(c, 34, 0, 2.5, 2); fs(c, '#ffe23a', 1.6); c.strokeStyle = 'rgba(200,160,0,0.6)'; c.lineWidth = 1.4; for (const a of [-0.6, 0, 0.6]) { c.beginPath(); c.moveTo(18, 0); c.lineTo(18 + Math.cos(a) * 9, Math.sin(a) * 6); c.stroke(); } },
  kebab: c => { rr(c, -2, -1.3, 36, 2.6, 1.3); fs(c, '#c98a4a', 1.4); [['#8a4a2a', 9], ['#6cc456', 17], ['#f4efe6', 25]].forEach(([col, x]) => { rr(c, x - 3.5, -4.5, 7, 9, 2); sfill(c, x, 0, 5, col, 2); }); },
  dumpling: c => { rr(c, -2, -6, 18, 12, 3); sfill(c, 7, 0, 10, '#d9a066', 2.3); c.strokeStyle = 'rgba(120,80,30,0.6)'; c.lineWidth = 1.4; for (const x of [3, 8, 13]) { c.beginPath(); c.moveTo(x, -5); c.lineTo(x, 5); c.stroke(); } c.beginPath(); c.moveTo(15, 5); c.quadraticCurveTo(25, -14, 34, 5); c.closePath(); sfill(c, 24, 0, 10, '#f6e7cc', 2.5); c.beginPath(); c.moveTo(21, -2); c.lineTo(24, -6); c.lineTo(27, -2); c.lineWidth = 1.5; c.strokeStyle = INK; c.stroke(); },
  rocket: c => { rr(c, -2, -5, 18, 10, 3); fs(c, '#9aa6b3', 2.3); c.beginPath(); c.moveTo(14, -5); c.lineTo(34, 0); c.lineTo(14, 5); c.closePath(); sfill(c, 20, 0, 10, '#ff8a2a', 2.3); for (const a of [-0.5, 0.5]) { ell(c, 12 + Math.cos(a + Math.PI) * 4, Math.sin(a) * 6, 3, 1.6, a); fs(c, '#3fae4a', 1.5); } },
  ice: c => { rr(c, -2, -7, 32, 14, 3); sfill(c, 14, 0, 16, '#7fb8e6', 2.5); for (const x of [2, 10, 18]) { rr(c, x, -4, 6, 8, 1.5); fs(c, '#e8fbff', 1.5); } },
  spoon: c => { handle(c, 20, '#c9d2dc'); ell(c, 26, 0, 8, 6); sfill(c, 25, -1, 8, '#e4e9ef', 2.5); ell(c, 26, 0, 4.5, 3); c.fillStyle = 'rgba(120,130,145,0.5)'; c.fill(); },
  nacho: c => { handle(c, 12, '#ef4b3f'); [[-0.35, '#e8a92a'], [0.35, '#e8a92a'], [0, '#ffc23d']].forEach(([a, col]) => { c.save(); c.translate(12, 0); c.rotate(a); c.beginPath(); c.moveTo(0, -5); c.lineTo(20, 0); c.lineTo(0, 5); c.closePath(); fs(c, col, 2); c.restore(); }); },
  sushi: c => { handle(c, 14, '#262033'); circ(c, 25, 0, 9); fs(c, '#1f3a2a', 2.5); circ(c, 25, 0, 6.5); fs(c, '#fbf8ef', 1.2); circ(c, 25, 0, 3); fs(c, '#ff7a6e', 1.2); },
  wasabi: c => { c.beginPath(); c.moveTo(-2, -6); c.lineTo(22, -4); c.lineTo(22, 4); c.lineTo(-2, 6); c.closePath(); sfill(c, 10, 0, 12, '#8fd14f', 2.5); rr(c, 22, -3, 7, 6, 2); fs(c, '#e8fbe0', 2); star(c, 34, -5, 4, '#c8ff8a'); },
  coffee: c => { handle(c, 14, '#2a1d2e'); rr(c, 12, -6, 14, 12, 4); sfill(c, 19, 0, 9, '#c9d2dc', 2.5); circ(c, 28, 0, 3.5); fs(c, '#5a3420', 1.8); c.strokeStyle = 'rgba(255,255,255,0.8)'; c.lineWidth = 1.6; c.beginPath(); c.moveTo(30, -6); c.quadraticCurveTo(33, -9, 31, -12); c.stroke(); },
  pretzel: c => { handle(c, 12); c.lineWidth = 6; c.strokeStyle = INK; c.lineCap = 'round'; const loops = () => { c.beginPath(); c.arc(20, -2, 5, 0, Math.PI * 2); c.moveTo(33, -2); c.arc(28, -2, 5, 0, Math.PI * 2); c.moveTo(14, 5); c.lineTo(34, 5); }; loops(); c.stroke(); c.lineWidth = 3.4; c.strokeStyle = '#b8732e'; loops(); c.stroke(); c.fillStyle = '#fff4d0'; for (const [x, y] of [[18, -6], [30, -6], [24, 5]]) { circ(c, x, y, 0.9); c.fill(); } },
  flakes: c => { rr(c, -2, -7, 22, 14, 5); sfill(c, 9, 0, 12, '#d43a1e', 2.5); rr(c, 19, -5.5, 8, 11, 3); fs(c, '#c9d2dc', 2); c.fillStyle = '#ffcf5a'; for (const [x, y] of [[4, -2], [9, 3], [13, -3]]) { c.fillRect(x, y, 2.5, 1.5); } },
  mortar: c => { rr(c, -4, -1.5, 24, 3, 1.5); fs(c, '#c9b8a0', 1.6); c.beginPath(); c.moveTo(14, -7); c.lineTo(34, -7); c.quadraticCurveTo(34, 8, 24, 8); c.quadraticCurveTo(14, 8, 14, -7); c.closePath(); sfill(c, 24, 0, 11, '#9a8c7a', 2.5); },
  tea: c => { handle(c, 10, '#2b4a5a'); ell(c, 20, 1, 10, 7.5); sfill(c, 19, 0, 10, '#6fc6c0', 2.5); c.beginPath(); c.moveTo(28, -1); c.lineTo(35, -6); c.lineTo(36, -3); c.lineTo(29, 3); c.closePath(); fs(c, '#6fc6c0', 2); rr(c, 17, -9, 6, 3, 1.5); fs(c, '#2b4a5a', 1.6); },
  cherry: c => { c.beginPath(); c.moveTo(-2, -6); c.lineTo(16, -8); c.lineTo(18, 8); c.lineTo(-2, 7); c.closePath(); sfill(c, 8, 0, 11, '#e9c48a', 2.3); for (const [x, y] of [[24, -3], [29, 3]]) { circ(c, x, y, 4.5); sfill(c, x, y, 4.5, '#d81e3b', 2); } c.beginPath(); c.moveTo(24, -7); c.quadraticCurveTo(26, -12, 31, -11); c.moveTo(29, -1); c.quadraticCurveTo(29, -8, 31, -11); c.lineWidth = 1.6; c.strokeStyle = '#3d8a3a'; c.stroke(); },
  skewer: c => { for (const y of [-6, -2, 2, 6]) { rr(c, -2, y - 1, 36, 2.2, 1.1); fs(c, '#e9b46a', 1.2); } rr(c, -2, -8, 7, 16, 2); fs(c, '#ef4b3f', 1.8); },
  cane: c => { c.lineCap = 'round'; const path = () => { c.beginPath(); c.moveTo(34, 0); c.lineTo(4, 0); c.arc(4, -6, 6, Math.PI / 2, Math.PI * 1.6, false); }; path(); c.lineWidth = 8; c.strokeStyle = INK; c.stroke(); path(); c.lineWidth = 5; c.strokeStyle = '#ffffff'; c.stroke(); c.save(); c.setLineDash([3, 3]); path(); c.strokeStyle = '#ff4a6a'; c.stroke(); c.restore(); },
  pomegranate: c => { handle(c, 13); circ(c, 25, 0, 9); sfill(c, 24, -1, 9, '#b3123a', 2.5); c.beginPath(); c.moveTo(32, -3); c.lineTo(36, -5); c.lineTo(35, 0); c.lineTo(36, 5); c.lineTo(32, 3); c.closePath(); fs(c, '#8a0f2c', 1.8); c.fillStyle = '#ff9aa8'; for (const [x, y] of [[21, -3], [25, 2], [28, -4]]) { circ(c, x, y, 1.2); c.fill(); } },
  ramen: c => { for (const y of [-9, -5.5]) { rr(c, 6, y, 26, 2.4, 1.2); fs(c, '#d9a066', 1.4); } c.beginPath(); c.moveTo(-2, -1); c.lineTo(30, -1); c.quadraticCurveTo(28, 10, 14, 10); c.quadraticCurveTo(0, 10, -2, -1); c.closePath(); sfill(c, 14, 3, 14, '#ef4b3f', 2.5); ell(c, 14, -1, 16, 3); fs(c, '#ffd890', 2); },
  cloves: c => { handle(c, 12); for (let i = 0; i < 5; i++) { const a = i / 5 * Math.PI * 2; ell(c, 24 + Math.cos(a) * 6, Math.sin(a) * 6, 3.2, 4, a + 1.57); sfill(c, 24 + Math.cos(a) * 6, Math.sin(a) * 6, 4, '#f3ead0', 1.8); } },
  tesla: c => { rr(c, -2, -8, 26, 16, 5); sfill(c, 11, 0, 14, '#c9d2dc', 2.5); rr(c, 4, -8, 6, 3, 1); fs(c, '#2a1d2e', 1.4); rr(c, 13, -8, 6, 3, 1); fs(c, '#2a1d2e', 1.4); c.beginPath(); c.moveTo(27, -8); c.lineTo(31, -1); c.lineTo(28, -1); c.lineTo(33, 8); c.lineTo(26, 0); c.lineTo(29, 0); c.closePath(); fs(c, '#ffb84a', 1.8); },
  grinder: c => { rr(c, -2, -1.5, 10, 3, 1.5); fs(c, '#5c341f', 1.6); circ(c, -3, -6, 3); fs(c, '#5c341f', 1.6); rr(c, 6, -7, 18, 14, 4); sfill(c, 15, 0, 11, '#9aa6b3', 2.5); rr(c, 23, -4, 6, 8, 2); fs(c, '#c9d2dc', 2); circ(c, 33, 0, 3.5); sfill(c, 33, 0, 3.5, '#9a5530', 1.6); },
  boba: c => { c.beginPath(); c.moveTo(2, -8); c.lineTo(26, -8); c.lineTo(23, 8); c.lineTo(5, 8); c.closePath(); sfill(c, 14, 0, 12, '#f0d9b5', 2.5); c.fillStyle = '#3a2418'; for (const [x, y] of [[8, 5], [12, 4], [16, 5], [20, 4]]) { circ(c, x, y, 1.8); c.fill(); } rr(c, 24, -2, 11, 3, 1.5); fs(c, '#ff6fa8', 1.6); },
  hive: c => { handle(c, 10); c.beginPath(); c.moveTo(10, 6); c.quadraticCurveTo(10, -10, 22, -10); c.quadraticCurveTo(34, -10, 34, 6); c.closePath(); sfill(c, 22, -2, 12, '#ffb52e', 2.5); c.strokeStyle = 'rgba(140,80,0,0.6)'; c.lineWidth = 1.6; for (const y of [-5, -1, 3]) { c.beginPath(); c.moveTo(12, y); c.lineTo(32, y); c.stroke(); } circ(c, 22, 3, 2.4); c.fillStyle = INK; c.fill(); },
  phoenix: c => { c.beginPath(); c.moveTo(0, -6); c.bezierCurveTo(14, -9, 28, -6, 34, 0); c.bezierCurveTo(28, 6, 14, 9, 0, 6); c.closePath(); sfill(c, 16, -1, 18, '#ffcf3a', 2.5); rr(c, -5, -3, 7, 6, 2); fs(c, '#e8322a', 2); star(c, 26, -7, 4, '#ffffff'); star(c, 12, 6, 3, '#fff3b0'); },
  caviar: c => { handle(c, 12, '#c9a23a'); ell(c, 25, 0, 10, 8); sfill(c, 25, 0, 10, '#d8b84a', 2.5); ell(c, 25, -1, 7.5, 5.5); fs(c, '#1a1a2a', 1.4); c.fillStyle = 'rgba(255,255,255,0.5)'; for (const [x, y] of [[22, -3], [26, -2], [29, 0], [24, 1]]) { circ(c, x, y, 0.9); c.fill(); } },
  wok: c => { handle(c, 16, '#2a1d2e'); c.beginPath(); c.moveTo(14, -6); c.lineTo(36, -6); c.quadraticCurveTo(34, 8, 25, 8); c.quadraticCurveTo(16, 8, 14, -6); c.closePath(); sfill(c, 25, 0, 12, '#4a4450', 2.5); c.beginPath(); c.moveTo(18, 9); c.quadraticCurveTo(22, 15, 25, 9); c.quadraticCurveTo(28, 15, 32, 9); c.fillStyle = '#ff7a2f'; c.fill(); },
  fondue: c => { rr(c, -2, -1.5, 16, 3, 1.5); fs(c, '#c9d2dc', 1.4); rr(c, 10, -4, 3, 8, 1); fs(c, '#c9d2dc', 1.4); c.beginPath(); c.moveTo(16, -6); c.lineTo(34, -6); c.quadraticCurveTo(34, 8, 25, 8); c.quadraticCurveTo(16, 8, 16, -6); c.closePath(); sfill(c, 25, 0, 11, '#8a5232', 2.5); ell(c, 25, -6, 9, 2.5); fs(c, '#ffd23d', 1.8); },
  crepe: c => { handle(c, 10, '#c9d2dc'); c.beginPath(); c.moveTo(10, -9); c.lineTo(34, 0); c.lineTo(10, 9); c.quadraticCurveTo(15, 0, 10, -9); c.closePath(); sfill(c, 20, -1, 13, '#f2d29a', 2.5); c.strokeStyle = 'rgba(150,90,30,0.5)'; c.lineWidth = 1.5; c.beginPath(); c.moveTo(14, -4); c.lineTo(28, 0); c.stroke(); circ(c, 20, 3, 1.8); c.fillStyle = '#8a3a1a'; c.fill(); },
  goldegg: c => { handle(c, 12, '#c9a23a'); ell(c, 24, 0, 9.5, 7.5); sfill(c, 22, -2, 10, '#ffd23d', 2.5); star(c, 30, -7, 4, '#ffffff'); star(c, 18, 7, 2.5, '#fff3b0'); },
  meteor: c => { handle(c, 10); rr(c, 6, -7, 20, 14, 4); sfill(c, 16, 0, 11, '#5a4a5e', 2.5); c.fillStyle = '#ff7a2f'; c.fillRect(9, -1.5, 13, 3); c.beginPath(); c.moveTo(24, -4); c.quadraticCurveTo(34, -6, 37, 2); c.quadraticCurveTo(31, 1, 24, 4); c.closePath(); sfill(c, 30, -1, 7, '#e8302a', 2); rr(c, 21, -2, 4, 4, 1); fs(c, '#4e9a3a', 1.4); },
  soda: c => { handle(c, 8, '#c9d2dc'); rr(c, 4, -6, 18, 12, 4); sfill(c, 13, 0, 10, '#e8402a', 2.5); c.fillStyle = '#ffffff'; c.fillRect(9, -2, 9, 4); rr(c, 21, -3.5, 8, 7, 2); fs(c, '#c9d2dc', 2); for (const [x, y] of [[33, -5], [35, 1], [32, 5]]) { circ(c, x, y, 1.6); fs(c, '#e8fbff', 1); } },
  banana: c => { handle(c, 9, '#6a4a1a'); c.beginPath(); c.moveTo(4, -2); c.quadraticCurveTo(20, -14, 34, -4); c.quadraticCurveTo(22, -6, 6, 5); c.closePath(); sfill(c, 18, -5, 13, '#ffe14a', 2.5); rr(c, 32, -6.5, 4, 4, 1); fs(c, '#6a4a1a', 1.5); },
  gravy: c => { handle(c, 8, '#c9d2dc'); c.beginPath(); c.moveTo(4, -4); c.lineTo(30, -6); c.lineTo(36, -9); c.lineTo(32, -2); c.quadraticCurveTo(26, 9, 14, 8); c.quadraticCurveTo(5, 7, 4, -4); c.closePath(); sfill(c, 18, 1, 14, '#f4f4f4', 2.5); ell(c, 18, -4.5, 11, 2); c.fillStyle = '#8a4a22'; c.fill(); },
  microwave: c => { handle(c, 6, '#3a3440'); rr(c, 2, -8, 22, 16, 3); sfill(c, 13, 0, 13, '#e4e9ef', 2.5); rr(c, 5, -5, 12, 10, 2); fs(c, '#3a3a4a', 1.8); c.fillStyle = '#ffd84a'; c.fillRect(7, -3, 8, 6); c.fillStyle = INK; circ(c, 20.5, -3, 1.4); c.fill(); circ(c, 20.5, 2, 1.4); c.fill(); c.lineWidth = 2.5; c.strokeStyle = '#ffd84a'; c.lineCap = 'round'; c.beginPath(); c.arc(25, 0, 6, -1, 1); c.stroke(); c.beginPath(); c.arc(25, 0, 10, -0.9, 0.9); c.stroke(); },
  gum: c => { handle(c, 8); rr(c, 2, -6, 26, 12, 5); sfill(c, 15, 0, 13, '#ff7ac8', 2.5); rr(c, 8, -9, 6, 3, 1.5); fs(c, '#c9d2dc', 1.5); circ(c, 32, 0, 6); sfill(c, 32, 0, 6, '#ffb3e0', 2); hl(c, 30, -2.5, 2, 1.2, -0.5, 0.8); },
  chicken: c => { c.lineCap = 'round'; c.strokeStyle = '#e8902a'; c.lineWidth = 2.5; c.beginPath(); c.moveTo(-2, -3); c.lineTo(6, 0); c.moveTo(-2, 3); c.lineTo(6, 0); c.stroke(); ell(c, 14, 0, 9, 6); sfill(c, 14, 0, 9, '#ffd23d', 2.5); rr(c, 21, -2, 8, 4, 2); fs(c, '#ffd23d', 2); circ(c, 31, -1, 4.5); sfill(c, 31, -1, 4.5, '#ffd23d', 2); for (const x of [29, 31.5, 34]) { circ(c, x, -5.5, 1.6); fs(c, '#ef4b3f', 1); } c.beginPath(); c.moveTo(35, -2); c.lineTo(39, 0); c.lineTo(35, 1.5); c.closePath(); fs(c, '#ff9a2a', 1.2); circ(c, 32, -2, 0.9); c.fillStyle = INK; c.fill(); },
  lasso: c => { handle(c, 16, '#c9d2dc'); rr(c, 13, -5, 4, 10, 1.5); fs(c, '#c9d2dc', 1.6); for (const y of [-4, 0, 4]) { rr(c, 16, y - 0.8, 7, 1.6, 0.8); fs(c, '#c9d2dc', 1); } const noodle = () => { c.lineWidth = 4.5; c.strokeStyle = INK; c.stroke(); c.lineWidth = 2.2; c.strokeStyle = '#ffd27a'; c.stroke(); }; c.lineCap = 'round'; c.beginPath(); c.moveTo(20, 0); c.quadraticCurveTo(22, -7, 26, -6); noodle(); ell(c, 30, 0, 6, 7); noodle(); },
  pressure: c => { handle(c, 8, '#3a3440'); rr(c, 4, -8, 22, 16, 4); sfill(c, 15, 0, 13, '#c9d2dc', 2.5); rr(c, 3, -10, 24, 4, 2); fs(c, '#9aa6b3', 2); rr(c, 13, -15, 4, 5, 1.5); fs(c, '#ef4b3f', 1.6); nozzle(c, 26, '#9aa6b3'); c.fillStyle = 'rgba(255,255,255,0.85)'; for (const [x, y] of [[18.5, -16], [21.5, -18]]) { circ(c, x, y, 1.5); c.fill(); } },
  ghost: c => { handle(c, 8, '#5c341f'); rr(c, 5, -9, 20, 18, 5); c.fillStyle = 'rgba(200,180,255,0.35)'; c.fill(); c.lineWidth = 2.5; c.strokeStyle = INK; c.stroke(); c.beginPath(); c.moveTo(10, 5); c.lineTo(10, -1); c.arc(15, -1, 5, Math.PI, 0); c.lineTo(20, 5); c.quadraticCurveTo(17.5, 3, 15, 5); c.quadraticCurveTo(12.5, 3, 10, 5); c.closePath(); fs(c, '#f4eeff', 1.6); c.fillStyle = INK; circ(c, 13.3, -1, 0.9); c.fill(); circ(c, 16.7, -1, 0.9); c.fill(); rr(c, 24, -5, 4, 10, 1.5); fs(c, '#9aa6b3', 1.6); c.beginPath(); c.moveTo(28, -3); c.quadraticCurveTo(36, -4, 37, 1); c.quadraticCurveTo(32, 1, 28, 3); c.closePath(); sfill(c, 32, -1, 5, '#e8302a', 1.8); },
  fortune: c => { handle(c, 10); rr(c, 6, -6, 18, 12, 5); sfill(c, 15, 0, 11, '#c0392b', 2.5); c.fillStyle = '#ffd23d'; c.fillRect(9, -1.5, 12, 3); c.beginPath(); c.moveTo(23, 4); c.quadraticCurveTo(25, -8, 31, -6); c.quadraticCurveTo(37, -4, 35, 5); c.quadraticCurveTo(31, 2, 29, 6); c.quadraticCurveTo(27, 2, 23, 4); c.closePath(); sfill(c, 29, -1, 8, '#e8b25a', 2); c.fillStyle = '#ffffff'; c.fillRect(29, 3, 8, 2.5); c.lineWidth = 1; c.strokeStyle = INK; c.strokeRect(29, 3, 8, 2.5); },
  drone: c => { rr(c, -2, -7, 18, 14, 3); sfill(c, 7, 0, 10, '#3a3440', 2.5); circ(c, 4, -2, 2); fs(c, '#ef4b3f', 1.2); circ(c, 10, 2, 2); fs(c, '#7ddc5a', 1.2); c.beginPath(); c.moveTo(14, -5); c.lineTo(22, -12); c.lineWidth = 2; c.strokeStyle = INK; c.stroke(); circ(c, 22, -12, 1.8); c.fillStyle = '#ef4b3f'; c.fill(); c.fillStyle = 'rgba(220,235,255,0.85)'; ell(c, 24, -7, 5, 1.3); c.fill(); ell(c, 36, -7, 5, 1.3); c.fill(); rr(c, 23, -5, 14, 9, 1.5); fs(c, '#e2b673', 2); circ(c, 30, -0.5, 2); c.fillStyle = '#ef4b3f'; c.fill(); },
};

/* ----- enemies ----- */
function enemyColor(e, base) { return e.flash > 0 ? '#ffffff' : base; }
function spawnRing(c, e, t) {
  const k = 1 - e.st / 0.7;
  c.strokeStyle = 'rgba(255,255,255,' + (0.4 + 0.4 * Math.sin(t * 20)) + ')'; c.lineWidth = 3;
  ell(c, e.x, e.y, e.r * (1.6 - k * 0.6), e.r * 0.5 * (1.6 - k * 0.6)); c.stroke();
}
function drawEnemy(c, e, t) {
  if (e.state === 'spawn') spawnRing(c, e, t);
  c.save();
  if (e.state === 'spawn') c.globalAlpha = Math.max(0, 1 - e.st / 0.7);
  let sx = 1, sy = 1;
  if (e.hitT > 0) { const k = e.hitT / 0.12; sx = 1 + k * 0.22; sy = 1 - k * 0.16; }
  if (e.popT > 0) { const k = easeOutBack(1 - e.popT / 0.3); sx *= 0.4 + 0.6 * k; sy *= 0.4 + 0.6 * k; }
  if (sx !== 1 || sy !== 1) { c.translate(e.x, e.y); c.scale(sx, sy); c.translate(-e.x, -e.y); }
  const realR = e.r;
  if (e.elite) {
    e.r = e.baseR;
    glow(c, e.x, e.y - e.r, e.r * 3.2 + Math.sin(t * 5) * 3, '#ffc23d', 0.45);
    c.translate(e.x, e.y); c.scale(1.2, 1.2); c.translate(-e.x, -e.y);
  }
  (ENEMY_DRAW[e.type] || drawCarrot)(c, e, t);
  if (e.elite && e.state !== 'spawn') drawCrown(c, e.x, e.y - e.r * (CROWN_Y[e.type] || 2.4) - 4, t);
  e.r = realR;
  c.restore();
}
const CROWN_Y = { tomato: 2.3, onion: 3.3, broccoli: 2.9, carrot: 3.4, egg: 2.5, sausage: 1.9, cone: 3.2, pea: 1.9, peaMini: 2.3, jalapeno: 3.3, burger: 2.6, mouse: 2.3, bubbly: 3.9 };
function drawCrown(c, x, y, t) {
  c.save(); c.translate(x, y + Math.sin(t * 4) * 1.5);
  c.beginPath(); c.moveTo(-9, 4); c.lineTo(-10, -6); c.lineTo(-5, -1); c.lineTo(0, -9); c.lineTo(5, -1); c.lineTo(10, -6); c.lineTo(9, 4); c.closePath();
  sfill(c, 0, -2, 9, '#ffc23d', 2.2);
  circ(c, 0, 1, 1.8); c.fillStyle = '#ef4b3f'; c.fill();
  c.restore();
}
function enemyFace(c, x, y, s, e, mood) {
  const lx = e.lookX, ly = e.lookY;
  eye(c, x - 5 * s, y, 4.6 * s, lx, ly); eye(c, x + 5.5 * s, y, 4.8 * s, lx, ly);
  if (mood === 'angry') { brow(c, x - 5 * s, y - 6.5 * s, 8 * s, 0.45); brow(c, x + 5.5 * s, y - 7 * s, 8 * s, -0.45); }
}
function drawEgg(c, e, t) {
  const r = e.r, fuse = e.state === 'fuse';
  const hop = e.state === 'idle' ? Math.abs(Math.sin(t * 9 + e.wob)) * 3 : 0;
  shadow(c, e.x, e.y, r, r * 0.35);
  c.save(); c.translate(e.x + (fuse ? Math.sin(t * 70) * 2 : 0), e.y - hop);
  if (fuse) { const k = 1 - e.st / 0.7; c.scale(1 + k * 0.18, 1 + k * 0.18); }
  const step = Math.sin(t * 14 + e.wob) * 2;
  ell(c, -5, -1 + step * 0.3, 4.5, 2.6); fs(c, '#ff8a2a', 2); ell(c, 5, -1 - step * 0.3, 4.5, 2.6); fs(c, '#ff8a2a', 2);
  const flashRed = fuse && Math.floor(t * 18) % 2;
  c.beginPath(); c.moveTo(0, -r * 2.35);
  c.bezierCurveTo(r * 1.05, -r * 2.3, r * 1.1, -r * 0.15, 0, -r * 0.1); c.bezierCurveTo(-r * 1.1, -r * 0.15, -r * 1.05, -r * 2.3, 0, -r * 2.35); c.closePath();
  sfill(c, 0, -r * 1.2, r * 1.15, enemyColor(e, flashRed ? '#ffb0a0' : '#fff8e8'));
  c.strokeStyle = 'rgba(120,80,40,0.6)'; c.lineWidth = 1.8; c.beginPath();
  c.moveTo(-r * 0.55, -r * 1.9); c.lineTo(-r * 0.2, -r * 1.7); c.lineTo(-r * 0.35, -r * 1.5); c.lineTo(0, -r * 1.35);
  if (fuse) { c.moveTo(r * 0.5, -r * 1.8); c.lineTo(r * 0.2, -r * 1.55); c.lineTo(r * 0.45, -r * 1.3); }
  c.stroke();
  enemyFace(c, 0, -r * 1.05, 0.9, e, 'angry');
  rr(c, -4, -r * 0.6, 9, 3.5, 1.5); fs(c, '#ffffff', 1.6);
  c.restore();
  if (fuse) otext(c, '!', e.x, e.y - r * 3, 20, '#ff5a3c', 'center', 5);
}
function drawSausage(c, e, t) {
  const r = e.r, f = Math.cos(e.dir) >= 0 ? 1 : -1, run = Math.sin(t * 22 + e.wob);
  shadow(c, e.x, e.y, r * 1.6, r * 0.4);
  c.save(); c.translate(e.x, e.y - Math.abs(run) * 2); c.scale(f, 1);
  ell(c, -8 + run * 3, -2, 4, 2.6); fs(c, '#3b2a3f', 2); ell(c, 8 - run * 3, -2, 4, 2.6); fs(c, '#3b2a3f', 2);
  rr(c, -r * 1.5, -r * 1.2, r * 3, r * 1.15, r * 0.55); sfill(c, 0, -r * 0.7, r * 1.6, enemyColor(e, '#e9b46a'));
  rr(c, -r * 1.75, -r * 1.65, r * 3.5, r * 0.95, r * 0.48); sfill(c, 0, -r * 1.2, r * 1.8, enemyColor(e, '#c8553a'));
  c.beginPath(); for (let i = 0; i <= 6; i++) { const x = -r * 1.3 + i * r * 0.43, y = -r * 1.25 + (i % 2 ? -3 : 0); if (i) c.lineTo(x, y); else c.moveTo(x, y); }
  c.lineWidth = 3; c.lineCap = 'round'; c.lineJoin = 'round'; c.strokeStyle = '#ffcf2e'; c.stroke();
  eye(c, r * 0.65, -r * 1.35, 4.3, 1, e.lookY); eye(c, r * 1.2, -r * 1.35, 4.3, 1, e.lookY);
  brow(c, r * 0.65, -r * 1.75, 7, 0.4); brow(c, r * 1.2, -r * 1.75, 7, -0.3);
  if (e.state === 'wind') { c.fillStyle = 'rgba(255,255,255,0.8)'; for (let i = 0; i < 3; i++) { c.fillRect(-r * 2.4 - i * 6, -r * 1.4 + i * 5, 7, 2.5); } }
  c.restore();
}
function drawCone(c, e, t) {
  const r = e.r, wind = e.state === 'wind', k = wind ? 1 - e.st / 0.45 : 0;
  shadow(c, e.x, e.y, r * 0.8, r * 0.3);
  c.save(); c.translate(e.x + (wind ? Math.sin(t * 60) * 1.5 : 0), e.y); c.scale(1 + k * 0.1, 1 - k * 0.08);
  c.beginPath(); c.moveTo(-r * 0.85, -r * 1.6); c.lineTo(r * 0.85, -r * 1.6); c.lineTo(0, 0); c.closePath(); sfill(c, 0, -r, r * 1.1, enemyColor(e, '#e9b46a'));
  c.save(); c.beginPath(); c.moveTo(-r * 0.85, -r * 1.6); c.lineTo(r * 0.85, -r * 1.6); c.lineTo(0, 0); c.closePath(); c.clip();
  c.strokeStyle = 'rgba(140,80,30,0.55)'; c.lineWidth = 1.6; for (let i = -3; i <= 3; i++) { c.beginPath(); c.moveTo(i * 7 - 12, -r * 1.7); c.lineTo(i * 7 + 12, 0); c.stroke(); c.beginPath(); c.moveTo(i * 7 + 12, -r * 1.7); c.lineTo(i * 7 - 12, 0); c.stroke(); }
  c.restore();
  circ(c, 0, -r * 2.05, r * 0.95); sfill(c, 0, -r * 2.05, r * 0.95, enemyColor(e, '#ffa6c4'));
  ell(c, -r * 0.55, -r * 1.55, 4, 6); c.fillStyle = enemyColor(e, '#ffa6c4'); c.fill(); ell(c, r * 0.5, -r * 1.5, 3.5, 7); c.fill();
  circ(c, 0, -r * 3, 4.5); sfill(c, 0, -r * 3, 4.5, '#e8203a', 2);
  enemyFace(c, 0, -r * 2.1, 0.85, e, 'angry');
  c.restore();
}
function drawPea(c, e, t) {
  const r = e.r, sway = Math.sin(t * 4 + e.wob) * 0.08;
  shadow(c, e.x, e.y, r * 1.3, r * 0.38);
  c.save(); c.translate(e.x, e.y); c.rotate(sway);
  ell(c, 0, -r * 0.9, r * 1.5, r * 0.85); sfill(c, 0, -r * 0.9, r * 1.4, enemyColor(e, '#6cc456'));
  ell(c, 0, -r * 1.0, r * 1.2, r * 0.45); c.fillStyle = enemyColor(e, '#3d8a3a'); c.fill();
  [-r * 0.7, 0, r * 0.7].forEach((x, i) => { circ(c, x, -r * 1.0, r * 0.38); sfill(c, x, -r * 1.0, r * 0.38, enemyColor(e, '#9be07a'), 1.8); eye(c, x, -r * 1.02, 2.4, e.lookX, e.lookY); });
  c.beginPath(); c.moveTo(r * 1.4, -r * 1.1); c.quadraticCurveTo(r * 1.9, -r * 1.6, r * 1.6, -r * 2.0); c.lineWidth = 3; c.strokeStyle = '#3d8a3a'; c.stroke();
  c.restore();
}
function drawPeaMini(c, e, t) {
  const r = e.r, hop = Math.abs(Math.sin(t * 12 + e.wob)) * 3;
  shadow(c, e.x, e.y, r, r * 0.35);
  c.save(); c.translate(e.x, e.y - hop);
  circ(c, 0, -r, r); sfill(c, 0, -r, r, enemyColor(e, '#7ddc5a'), 2.2);
  eye(c, -3, -r * 1.1, 2.8, e.lookX, e.lookY); eye(c, 3.5, -r * 1.1, 2.8, e.lookX, e.lookY);
  brow(c, -3, -r * 1.65, 5, 0.5); brow(c, 3.5, -r * 1.65, 5, -0.5);
  c.restore();
}
function drawJalapeno(c, e, t) {
  const r = e.r, run = Math.sin(t * 16 + e.wob);
  shadow(c, e.x, e.y, r * 0.9, r * 0.32);
  for (let i = 0; i < 3; i++) { const fx = (i - 1) * 6, h = 10 + Math.sin(t * 20 + i * 2) * 4; c.beginPath(); c.moveTo(e.x + fx - 4, e.y - r * 2.7); c.quadraticCurveTo(e.x + fx, e.y - r * 2.7 - h * 1.5, e.x + fx + 4, e.y - r * 2.7); c.closePath(); c.fillStyle = i === 1 ? '#ffd24a' : '#ff7a2f'; c.fill(); }
  c.save(); c.translate(e.x, e.y - Math.abs(run) * 2); c.rotate(run * 0.08);
  c.beginPath(); c.moveTo(-r * 0.7, -r * 2.5); c.bezierCurveTo(-r * 1.0, -r * 1.2, -r * 0.6, -r * 0.1, r * 0.2, 0); c.bezierCurveTo(r * 0.3, -r * 0.3, r * 0.8, -r * 1.4, r * 0.7, -r * 2.5); c.bezierCurveTo(r * 0.4, -r * 2.75, -r * 0.4, -r * 2.75, -r * 0.7, -r * 2.5); c.closePath();
  sfill(c, 0, -r * 1.4, r * 1.3, enemyColor(e, '#3fae4a'));
  c.beginPath(); c.moveTo(-3, -r * 2.6); c.quadraticCurveTo(0, -r * 3.0, 5, -r * 3.1); c.lineWidth = 3.5; c.strokeStyle = '#2e7a33'; c.stroke();
  enemyFace(c, 0, -r * 1.75, 0.85, e, 'angry');
  c.beginPath(); c.moveTo(-5, -r * 1.15); c.quadraticCurveTo(0, -r * 0.95, 5, -r * 1.15); c.closePath(); fs(c, '#ffffff', 1.8);
  c.restore();
}
function drawBurger(c, e, t) {
  const r = e.r, hop = e.state === 'hop', k = hop ? 1 - e.st / 0.55 : 0, up = hop ? Math.sin(k * Math.PI) * 16 : Math.abs(Math.sin(t * 5 + e.wob)) * 2;
  shadow(c, e.x, e.y, r * 1.2 * (1 - up / 60), r * 0.4);
  c.save(); c.translate(e.x, e.y - up);
  if (hop && k > 0.85) c.scale(1.15, 0.85);
  rr(c, -r * 1.05, -r * 0.55, r * 2.1, r * 0.55, r * 0.25); sfill(c, 0, -r * 0.3, r * 1.1, enemyColor(e, '#d39a5a'));
  rr(c, -r * 1.12, -r * 0.95, r * 2.24, r * 0.45, r * 0.2); sfill(c, 0, -r * 0.75, r * 1.1, enemyColor(e, '#7a3f22'));
  c.beginPath(); c.moveTo(-r * 1.1, -r * 1.0); c.lineTo(r * 1.1, -r * 1.0); c.lineTo(r * 0.5, -r * 0.7); c.lineTo(0, -r * 0.95); c.lineTo(-r * 0.6, -r * 0.65); c.closePath(); fs(c, enemyColor(e, '#ffcf2e'), 2);
  c.beginPath(); c.moveTo(-r * 1.15, -r * 1.05); for (let i = 0; i <= 8; i++) c.lineTo(-r * 1.15 + i * r * 0.29, -r * 1.05 + (i % 2 ? 5 : -1)); c.lineWidth = 5; c.strokeStyle = enemyColor(e, '#6cc456'); c.stroke();
  c.beginPath(); c.moveTo(-r * 1.05, -r * 1.1); c.bezierCurveTo(-r * 1.1, -r * 2.3, r * 1.1, -r * 2.3, r * 1.05, -r * 1.1); c.closePath(); sfill(c, 0, -r * 1.6, r * 1.2, enemyColor(e, '#e09a4a'));
  c.fillStyle = '#fff4d0'; [[-0.5, -1.75], [0.1, -1.9], [0.55, -1.6], [-0.15, -1.45], [0.75, -1.35]].forEach(([x, y]) => { ell(c, x * r, y * r, 2.2, 1.3, 0.4); c.fill(); });
  enemyFace(c, 0, -r * 1.45, 1, e, 'angry');
  c.restore();
}
const ENEMY_DRAW = {};
function drawTomato(c, e, t) {
  const st = e.state, r = e.r;
  let sx = 1, sy = 1, ox = 0;
  const bounce = Math.abs(Math.sin(t * 7 + e.wob));
  if (st === 'wind') { const k = 1 - e.st / 0.5; sx = 1 + k * 0.25; sy = 1 - k * 0.18; ox = Math.sin(t * 80) * 2; }
  else if (st === 'charge') { sx = 0.86; sy = 1.14; }
  else { sy = 1 + bounce * 0.08; sx = 1 - bounce * 0.05; }
  const hop = st === 'idle' ? bounce * 4 : 0;
  shadow(c, e.x, e.y, r, r * 0.35);
  c.save(); c.translate(e.x + ox, e.y - hop); c.scale(sx, sy);
  const col = enemyColor(e, st === 'wind' && Math.floor(t * 20) % 2 ? '#ff7a6e' : '#ef4b3f');
  ell(c, 0, -r, r * 1.08, r); sfill(c, 0, -r, r * 1.05, col);
  hl(c, -r * 0.45, -r * 1.45, r * 0.32, r * 0.18, -0.5, 0.7);
  c.save(); c.translate(0, -r * 1.95);
  for (let i = 0; i < 5; i++) { c.rotate(TAU / 5); ell(c, 0, -5, 3, 7); fs(c, '#3fae4a', 2); }
  circ(c, 0, 0, 3); fs(c, '#2e8a3a', 2); c.restore();
  const lx = e.lookX, ly = e.lookY;
  eye(c, -6, -r * 1.05, 5, lx, ly); eye(c, 7, -r * 1.05, 5.5, lx, ly);
  brow(c, -6, -r * 1.05 - 7, 9, 0.45); brow(c, 7, -r * 1.05 - 7.5, 9, -0.45);
  if (st === 'charge' || st === 'wind') { ell(c, 1, -r * 0.5, 5, 4); fs(c, '#6b1a1a', 2); }
  else { c.beginPath(); c.moveTo(-5, -r * 0.48); c.quadraticCurveTo(1, -r * 0.66, 7, -r * 0.48); c.lineWidth = 2.5; c.lineCap = 'round'; c.strokeStyle = INK; c.stroke(); }
  c.restore();
  if (st === 'stun') for (let i = 0; i < 3; i++) { const a = t * 6 + i * TAU / 3; star(c, e.x + Math.cos(a) * 16, e.y - r * 2.4 + Math.sin(a) * 5, 5, '#ffdf5a'); }
}
function drawOnion(c, e, t) {
  const r = e.r, cry = e.state === 'cry';
  shadow(c, e.x, e.y, r, r * 0.35);
  c.save(); c.translate(e.x, e.y); c.rotate(Math.sin(t * 5 + e.wob) * 0.06);
  if (cry) { c.translate(Math.sin(t * 60) * 1.5, 0); c.scale(1.1, 0.92); }
  c.beginPath(); c.moveTo(0, -r * 2.3);
  c.bezierCurveTo(r * 0.5, -r * 1.7, r * 1.25, -r * 1.4, r * 1.15, -r * 0.7); c.bezierCurveTo(r * 1.05, -r * 0.05, r * 0.5, 0, 0, 0);
  c.bezierCurveTo(-r * 0.5, 0, -r * 1.05, -r * 0.05, -r * 1.15, -r * 0.7); c.bezierCurveTo(-r * 1.25, -r * 1.4, -r * 0.5, -r * 1.7, 0, -r * 2.3);
  c.closePath(); sfill(c, 0, -r * 1.1, r * 1.25, enemyColor(e, '#c98ad6'));
  c.strokeStyle = 'rgba(90,30,100,0.4)'; c.lineWidth = 1.8; c.beginPath();
  c.moveTo(0, -r * 2.1); c.quadraticCurveTo(-r * 0.95, -r * 1.1, -r * 0.4, -r * 0.1);
  c.moveTo(0, -r * 2.1); c.quadraticCurveTo(r * 0.95, -r * 1.1, r * 0.4, -r * 0.1); c.stroke();
  hl(c, -r * 0.55, -r * 1.35, r * 0.15, r * 0.3, 0.3, 0.45);
  c.beginPath(); c.moveTo(0, -r * 2.25); c.quadraticCurveTo(-5, -r * 2.8, -2, -r * 3.15); c.lineWidth = 5; c.strokeStyle = INK; c.lineCap = 'round'; c.stroke(); c.lineWidth = 2.5; c.strokeStyle = '#3fae4a'; c.stroke();
  const ey = -r * 1.05;
  eye(c, -6, ey, 5, e.lookX * 0.5, 0.6); eye(c, 6, ey, 5, e.lookX * 0.5, 0.6);
  brow(c, -6, ey - 7, 8, -0.4); brow(c, 6, ey - 7, 8, 0.4);
  const tt = (t * 2 + e.wob) % 1;
  c.fillStyle = '#7fd0ff';
  ell(c, -7, ey + 6 + tt * 10, 2, 3); c.fill(); ell(c, 7, ey + 6 + ((tt + 0.5) % 1) * 10, 2, 3); c.fill();
  c.beginPath(); c.moveTo(-5, -r * 0.42); c.quadraticCurveTo(0, -r * 0.72, 5, -r * 0.42); c.lineWidth = 2.5; c.strokeStyle = INK; c.stroke();
  c.restore();
}
function drawBroccoli(c, e, t) {
  const r = e.r, flex = e.state === 'flex', step = Math.sin(t * 6 + e.wob);
  shadow(c, e.x, e.y, r * 1.1, r * 0.4);
  c.save(); c.translate(e.x, e.y - Math.abs(step) * 2); if (flex) c.scale(1.12, 0.92);
  const g1 = enemyColor(e, '#4fa34a'), g2 = enemyColor(e, '#3d8a3a'), stalk = enemyColor(e, '#b4dc84');
  c.lineCap = 'round';
  c.beginPath(); c.moveTo(-9, -14); c.lineTo(-17, -8 + (flex ? -12 : step * 3)); c.moveTo(9, -14); c.lineTo(17, -8 + (flex ? -12 : -step * 3));
  c.lineWidth = 7; c.strokeStyle = INK; c.stroke(); c.lineWidth = 3.5; c.strokeStyle = stalk; c.stroke();
  rr(c, -9, -24, 18, 24, 6); sfill(c, 0, -12, 14, stalk);
  const fl = [[-14, -30, 11], [14, -30, 11], [0, -41, 14], [-8, -25, 9], [8, -25, 9]];
  c.lineWidth = 6; c.strokeStyle = INK; fl.forEach(([x, y, k]) => { circ(c, x, y, k); c.stroke(); });
  fl.forEach(([x, y, k]) => { circ(c, x, y, k); sfill(c, x, y, k, g1, 0); });
  c.fillStyle = g2; fl.forEach(([x, y, k]) => { circ(c, x + k * 0.35, y + k * 0.3, k * 0.28); c.fill(); circ(c, x - k * 0.4, y + k * 0.1, k * 0.2); c.fill(); });
  eye(c, -6, -33, 5, e.lookX, e.lookY); eye(c, 6, -33, 5, e.lookX, e.lookY);
  brow(c, -6, -40, 9, 0.5); brow(c, 6, -40, 9, -0.5);
  rr(c, -5, -17, 10, 5, 2); fs(c, '#fff', 2);
  c.restore();
}
function drawCarrot(c, e, t) {
  const r = e.r, hop = Math.abs(Math.sin(t * 8 + e.wob)) * 3;
  shadow(c, e.x, e.y, r * 0.8, r * 0.3);
  c.save(); c.translate(e.x, e.y - hop - 4);
  [-0.45, 0, 0.45].forEach(a => { c.save(); c.translate(0, -r * 2.3); c.rotate(a); ell(c, 0, -7, 3.5, 8); fs(c, '#3fae4a', 2); c.restore(); });
  c.beginPath(); c.moveTo(-r * 0.95, -r * 2.3); c.quadraticCurveTo(0, -r * 2.6, r * 0.95, -r * 2.3);
  c.quadraticCurveTo(r * 0.6, -r * 0.8, 0, 0); c.quadraticCurveTo(-r * 0.6, -r * 0.8, -r * 0.95, -r * 2.3); c.closePath();
  sfill(c, 0, -r * 1.6, r * 1.3, enemyColor(e, '#ff8a2a'));
  c.strokeStyle = 'rgba(150,60,0,0.45)'; c.lineWidth = 2; c.lineCap = 'round';
  c.beginPath(); c.moveTo(-r * 0.5, -r * 1.2); c.lineTo(-r * 0.15, -r * 1.25); c.moveTo(r * 0.2, -r * 0.7); c.lineTo(r * 0.45, -r * 0.75); c.stroke();
  const gy = -r * 1.85;
  rr(c, -11, gy - 4, 9.5, 7, 3); fs(c, '#1a1420', 2); rr(c, 1.5, gy - 4, 9.5, 7, 3); fs(c, '#1a1420', 2);
  c.beginPath(); c.moveTo(-2, gy - 1); c.lineTo(2, gy - 1); c.lineWidth = 2; c.strokeStyle = INK; c.stroke();
  c.strokeStyle = 'rgba(255,255,255,0.8)'; c.lineWidth = 1.5; c.beginPath(); c.moveTo(-9, gy - 2); c.lineTo(-6, gy - 2); c.moveTo(3.5, gy - 2); c.lineTo(6.5, gy - 2); c.stroke();
  c.beginPath(); c.moveTo(-3, -r * 1.3); c.quadraticCurveTo(1, -r * 1.12, 5, -r * 1.42); c.lineWidth = 2.2; c.strokeStyle = INK; c.stroke();
  c.restore();
}

// Floor 4: a kitchen mouse (scurries, then pounces) and a champagne bottle (shakes, then pops its cork).
function drawMouse(c, e, t) {
  const r = e.r, pounce = e.state === 'pounce', f = e.lookX < 0 ? -1 : 1, run = Math.sin(t * 22 + e.wob);
  shadow(c, e.x, e.y, r * 1.15, r * 0.32);
  c.save(); c.translate(e.x, e.y - Math.abs(run) * 1.5); c.scale(f * (pounce ? 1.25 : 1), pounce ? 0.85 : 1);
  c.beginPath(); c.moveTo(-r * 0.95, -r * 0.55); c.bezierCurveTo(-r * 1.8, -r * 0.4 + run * 3, -r * 1.55, -r * 1.6, -r * 2.2, -r * 1.35 + run * 2);
  c.lineCap = 'round'; c.lineWidth = 4.5; c.strokeStyle = INK; c.stroke(); c.lineWidth = 2; c.strokeStyle = '#ffb3c7'; c.stroke();
  c.fillStyle = '#ffb3c7'; ell(c, -r * 0.45 + run * 2, -1, 3.5, 2.4); c.fill(); ell(c, r * 0.45 - run * 2, -1, 3.5, 2.4); c.fill();
  ell(c, 0, -r * 0.8, r * 1.15, r * 0.82); sfill(c, 0, -r * 0.8, r * 1.1, enemyColor(e, '#a39aa6'));
  hl(c, -r * 0.3, -r * 1.25, r * 0.35, r * 0.14, -0.3, 0.55);
  [[r * 0.05, -r * 1.55, r * 0.5], [r * 0.7, -r * 1.45, r * 0.44]].forEach(([x, y, k]) => { circ(c, x, y, k); fs(c, enemyColor(e, '#a39aa6'), 2.2); circ(c, x, y, k * 0.55); c.fillStyle = '#ffb3c7'; c.fill(); });
  circ(c, r * 0.6, -r * 0.95, 2.8); c.fillStyle = INK; c.fill(); circ(c, r * 0.6 - 0.8, -r * 0.95 - 1, 0.9); c.fillStyle = '#fff'; c.fill();
  brow(c, r * 0.58, -r * 1.2, 6, -0.5);
  circ(c, r * 1.12, -r * 0.72, 3.2); fs(c, '#ff7aa0', 1.6);
  c.strokeStyle = 'rgba(43,29,46,0.7)'; c.lineWidth = 1; c.beginPath();
  c.moveTo(r * 1.0, -r * 0.66); c.lineTo(r * 1.5, -r * 0.5); c.moveTo(r * 1.0, -r * 0.72); c.lineTo(r * 1.55, -r * 0.78); c.stroke();
  if (pounce) { c.beginPath(); c.moveTo(r * 0.75, -r * 0.45); c.lineTo(r * 0.95, -r * 0.45); c.lineWidth = 2; c.strokeStyle = '#fff'; c.stroke(); }
  c.restore();
}
function drawBubbly(c, e, t) {
  const r = e.r, sh = e.state === 'shake', k = sh ? clamp(1 - e.st / 0.7, 0, 1) : 0;
  shadow(c, e.x, e.y, r * 0.9, r * 0.3);
  c.save(); c.translate(e.x, e.y); c.rotate(sh ? Math.sin(t * 60) * 0.12 * (0.4 + k) : Math.sin(t * 3 + e.wob) * 0.05);
  const g = enemyColor(e, '#2f6b3a');
  c.beginPath(); c.moveTo(-r * 0.8, -r * 0.3); c.lineTo(-r * 0.8, -r * 1.75); c.quadraticCurveTo(-r * 0.75, -r * 2.35, -r * 0.3, -r * 2.55); c.lineTo(-r * 0.3, -r * 3.0);
  c.lineTo(r * 0.3, -r * 3.0); c.lineTo(r * 0.3, -r * 2.55); c.quadraticCurveTo(r * 0.75, -r * 2.35, r * 0.8, -r * 1.75); c.lineTo(r * 0.8, -r * 0.3);
  c.quadraticCurveTo(r * 0.8, 0, r * 0.5, 0); c.lineTo(-r * 0.5, 0); c.quadraticCurveTo(-r * 0.8, 0, -r * 0.8, -r * 0.3); c.closePath();
  sfill(c, 0, -r * 1.4, r * 1.5, g);
  hl(c, -r * 0.55, -r * 1.5, r * 0.1, r * 0.45, 0, 0.45);
  rr(c, -r * 0.36, -r * 3.2, r * 0.72, r * 0.7, 3); sfill(c, 0, -r * 2.85, r * 0.5, enemyColor(e, '#ffcf5a'), 2);
  rr(c, -r * 0.22, -r * 3.62 - k * 7, r * 0.44, r * 0.48, 3); fs(c, '#d9a066', 2);
  rr(c, -r * 0.62, -r * 1.5, r * 1.24, r * 0.92, 4); fs(c, '#fff4e0', 2);
  c.fillStyle = '#ffcf5a'; c.fillRect(-r * 0.62 + 1.5, -r * 0.7, r * 1.24 - 3, 3);
  eye(c, -r * 0.26, -r * 1.12, 4.2, e.lookX, e.lookY); eye(c, r * 0.26, -r * 1.12, 4.2, e.lookX, e.lookY);
  brow(c, -r * 0.26, -r * 1.42, 7, sh ? 0.5 : -0.3); brow(c, r * 0.26, -r * 1.42, 7, sh ? -0.5 : 0.3);
  if (sh) { ell(c, 0, -r * 0.88, 3.5, 3); fs(c, '#6b1a2a', 1.5); }
  else { c.beginPath(); c.moveTo(-4, -r * 0.9); c.quadraticCurveTo(1, -r * 0.8, 5, -r * 0.95); c.lineWidth = 2; c.lineCap = 'round'; c.strokeStyle = INK; c.stroke(); }
  c.restore();
  if (sh && Math.random() < 0.5) { c.globalAlpha = 0.7; circ(c, e.x + rand(-6, 6), e.y - r * 3.4 - rand(0, 14), rand(1.5, 3)); c.fillStyle = '#e8fbff'; c.fill(); c.globalAlpha = 1; }
}
Object.assign(ENEMY_DRAW, { tomato: drawTomato, onion: drawOnion, broccoli: drawBroccoli, carrot: drawCarrot, egg: drawEgg, sausage: drawSausage, cone: drawCone, pea: drawPea, peaMini: drawPeaMini, jalapeno: drawJalapeno, burger: drawBurger, mouse: drawMouse, bubbly: drawBubbly });
/* ----- bosses ----- */
function drawBoss(c, b, t) {
  const zk = Math.min(1, b.z / 500);
  shadow(c, b.x, b.y, b.r * 1.2 * (1 - zk * 0.6), b.r * 0.38 * (1 - zk * 0.6), 0.32 - zk * 0.15);
  const pulse = 1 + Math.sin(t * 4) * 0.06;
  glow(c, b.x, b.y - b.r - b.z, b.r * 2.5 * pulse, b.phase2 ? '#ff3020' : b.color, b.phase2 ? 0.65 : 0.4);
  c.save(); c.translate(b.x, b.y - b.z);
  if (b.roarT > 0) c.translate(Math.sin(t * 70) * 3, Math.cos(t * 55) * 2);
  const land = b.landT > 0 ? b.landT / 0.25 : 0;
  const roar = b.roarT > 0 ? Math.sin(Math.min(1, b.roarT) * Math.PI) * 0.12 : 0;
  c.scale(1 + land * 0.2 + roar, 1 - land * 0.2 + roar * 0.6);
  if (b.kind === 'cabbage') drawCabbage(c, b, t);
  else if (b.kind === 'sundae') drawSundae(c, b, t);
  else if (b.kind === 'fromage') drawFromage(c, b, t);
  else drawChili(c, b, t);
  c.restore();
}
// Le Grand Fromage: a haughty wheel of cheese with a monocle, waxed moustache and top hat.
// While rolling, the whole wheel (face and all) spins; the hat bobs along on top.
function drawFromage(c, b, t) {
  const r = b.r, fl = b.flash > 0, col = k => (fl ? '#ffffff' : k);
  const rolling = b.atk === 'roll' && b.sub === 1, spin = b.rollSpin || 0;
  const rolledFace = spin !== 0;
  const cy = -r * 1.05;
  if (b.phase2) {
    for (let i = 0; i < 6; i++) {
      const dx = -r * 0.75 + i * r * 0.3, len = 10 + ((i * 37) % 11) + Math.sin(t * 3 + i) * 4;
      c.beginPath(); c.moveTo(dx - 6, cy + r * 0.7); c.quadraticCurveTo(dx - 5, cy + r * 0.7 + len, dx, cy + r * 0.7 + len + 4); c.quadraticCurveTo(dx + 5, cy + r * 0.7 + len, dx + 6, cy + r * 0.7);
      c.closePath(); fs(c, col('#ffc93a'), 2.5);
    }
  }
  // rind depth (the wheel's edge peeking out behind)
  circ(c, r * 0.14, cy + 3, r * 1.02); fs(c, col(b.phase2 ? '#e08a1a' : '#e8a92a'), 4);
  c.save(); c.translate(0, cy); if (rolledFace) c.rotate(spin);
  circ(c, 0, 0, r); sfill(c, 0, 0, r, col(b.phase2 ? '#ffd65a' : '#ffe07a'), 4);
  c.strokeStyle = col('#f0b83a'); c.lineWidth = 5; circ(c, 0, 0, r * 0.88); c.stroke();
  const holes = [[-0.55, -0.45, 0.13], [0.6, -0.15, 0.1], [-0.2, 0.62, 0.12], [0.45, 0.55, 0.08], [-0.7, 0.25, 0.07], [0.1, -0.72, 0.07]];
  c.fillStyle = col('#e3a91c'); holes.forEach(([hx, hy, hr]) => { ell(c, hx * r, hy * r, hr * r, hr * r * 0.85); c.fill(); });
  hl(c, -r * 0.4, -r * 0.55, r * 0.3, r * 0.14, -0.6, 0.6);
  // face
  const [lx, ly] = b.look;
  eye(c, -r * 0.3, -r * 0.12, 9, lx, ly); eye(c, r * 0.3, -r * 0.12, 9, lx, ly);
  c.lineWidth = 3.5; c.strokeStyle = col('#ffcf5a'); circ(c, r * 0.3, -r * 0.12, 13); c.stroke(); c.lineWidth = 1.5; c.strokeStyle = INK; circ(c, r * 0.3, -r * 0.12, 15); c.stroke();
  c.beginPath(); c.moveTo(r * 0.3 + 13, -r * 0.05); c.quadraticCurveTo(r * 0.75, r * 0.3, r * 0.62, r * 0.62); c.lineWidth = 1.5; c.strokeStyle = col('#ffcf5a'); c.stroke();
  brow(c, -r * 0.3, -r * 0.38, 16, b.phase2 ? 0.55 : -0.25); brow(c, r * 0.3, -r * 0.42, 16, b.phase2 ? -0.55 : 0.15);
  const mx = 0, my = r * 0.2;
  c.beginPath(); c.moveTo(mx, my - 2);
  c.bezierCurveTo(mx - r * 0.2, my - 10, mx - r * 0.42, my + 6, mx - r * 0.5, my - 8); c.bezierCurveTo(mx - r * 0.56, my - 16, mx - r * 0.42, my - 18, mx - r * 0.38, my - 10);
  c.bezierCurveTo(mx - r * 0.42, my + 2, mx - r * 0.2, my + 4, mx, my + 3);
  c.bezierCurveTo(mx + r * 0.2, my + 4, mx + r * 0.42, my + 2, mx + r * 0.38, my - 10); c.bezierCurveTo(mx + r * 0.42, my - 18, mx + r * 0.56, my - 16, mx + r * 0.5, my - 8);
  c.bezierCurveTo(mx + r * 0.42, my + 6, mx + r * 0.2, my - 10, mx, my - 2); c.closePath(); fs(c, col('#5a3420'), 2);
  if (b.state === 'attack' || b.roarT > 0) { ell(c, 0, my + 14, 9, 7); fs(c, '#6b1a2a', 2.5); }
  else { c.beginPath(); c.moveTo(-8, my + 12); c.quadraticCurveTo(2, my + 18, 10, my + 10); c.lineWidth = 3; c.lineCap = 'round'; c.strokeStyle = INK; c.stroke(); }
  c.restore();
  // top hat, tipped at a jaunty angle; it hops while the wheel rolls
  const hop = rolling ? Math.abs(Math.sin(t * 14)) * 8 : 0;
  c.save(); c.translate(-r * 0.12, cy - r * 0.92 - hop); c.rotate(-0.18 + (rolling ? Math.sin(t * 14) * 0.1 : 0));
  ell(c, 0, 0, r * 0.62, r * 0.14); fs(c, col('#2a1d2e'), 3);
  rr(c, -r * 0.38, -r * 0.78, r * 0.76, r * 0.78, 6); sfill(c, 0, -r * 0.4, r * 0.5, col('#3a2a40'), 3);
  c.fillStyle = col(b.phase2 ? '#ff4a3a' : '#b8363a'); c.fillRect(-r * 0.38 + 1.5, -r * 0.24, r * 0.76 - 3, r * 0.16);
  hl(c, -r * 0.22, -r * 0.6, r * 0.05, r * 0.18, 0, 0.35);
  c.restore();
}
function drawCabbage(c, b, t) {
  const r = b.r, fl = b.flash > 0;
  const g1 = fl ? '#fff' : (b.phase2 ? '#a4e27a' : '#86cf6a'), g2 = fl ? '#fff' : '#5aa84a';
  const br = 1 + Math.sin(t * 3) * 0.03;
  c.save(); c.translate(0, -r); c.scale(br, 2 - br);
  const leaves = []; for (let i = 0; i < 8; i++) { const a = i / 8 * TAU + 0.2; leaves.push([Math.cos(a) * r * 0.55, Math.sin(a) * r * 0.5, a]); }
  c.lineWidth = 6; c.strokeStyle = INK; leaves.forEach(([x, y, a]) => { ell(c, x, y, r * 0.62, r * 0.42, a); c.stroke(); });
  leaves.forEach(([x, y, a]) => { ell(c, x, y, r * 0.62, r * 0.42, a); sfill(c, x, y, r * 0.6, g2, 0); });
  c.strokeStyle = 'rgba(40,90,40,0.5)'; c.lineWidth = 2;
  leaves.forEach(([x, y, a]) => { c.beginPath(); c.moveTo(x * 0.5, y * 0.5); c.lineTo(x + Math.cos(a) * r * 0.45, y + Math.sin(a) * r * 0.35); c.stroke(); });
  circ(c, 0, 0, r * 0.78); sfill(c, 0, 0, r * 0.78, g1, 3);
  hl(c, -r * 0.35, -r * 0.42, r * 0.25, r * 0.14, -0.6, 0.55);
  c.strokeStyle = 'rgba(40,90,40,0.4)'; c.lineWidth = 2.2;
  c.beginPath(); c.arc(-r * 0.1, r * 0.15, r * 0.55, 3.6, 5.2); c.stroke(); c.beginPath(); c.arc(r * 0.2, r * 0.2, r * 0.45, 4.2, 5.9); c.stroke();
  const [lx, ly] = b.look;
  eye(c, -r * 0.28, -r * 0.06, 9, lx, ly); eye(c, r * 0.28, -r * 0.06, 9, lx, ly);
  brow(c, -r * 0.28, -r * 0.32, 18, 0.45); brow(c, r * 0.28, -r * 0.32, 18, -0.45);
  c.beginPath(); c.moveTo(-r * 0.25, r * 0.34); c.quadraticCurveTo(0, r * 0.18, r * 0.25, r * 0.34); c.lineWidth = 3.5; c.lineCap = 'round'; c.strokeStyle = INK; c.stroke();
  c.save(); c.translate(0, -r * 0.74);
  c.beginPath(); c.moveTo(-r * 0.38, 4); c.lineTo(-r * 0.44, -r * 0.3); c.lineTo(-r * 0.2, -r * 0.1); c.lineTo(0, -r * 0.42); c.lineTo(r * 0.2, -r * 0.1); c.lineTo(r * 0.44, -r * 0.3); c.lineTo(r * 0.38, 4); c.closePath();
  sfill(c, 0, -r * 0.15, r * 0.4, fl ? '#ffffff' : '#ffc23d', 3);
  circ(c, 0, -r * 0.05, 4); fs(c, '#ef4b3f', 2); circ(c, -r * 0.24, -r * 0.02, 3); fs(c, '#7fd0ff', 2); circ(c, r * 0.24, -r * 0.02, 3); fs(c, '#7fd0ff', 2);
  c.restore(); c.restore();
}
function drawSundae(c, b, t) {
  const r = b.r, fl = b.flash > 0, col = k => (fl ? '#fff' : k);
  c.save(); c.rotate(Math.sin(t * 4) * 0.04);
  c.beginPath(); c.moveTo(-r * 0.95, -r * 0.95); c.lineTo(r * 0.95, -r * 0.95); c.lineTo(r * 0.45, -r * 0.27); c.lineTo(-r * 0.45, -r * 0.27); c.closePath(); fs(c, col('#bfe9ff'), 3);
  rr(c, -r * 0.1, -r * 0.29, r * 0.2, r * 0.24, 3); fs(c, col('#bfe9ff'), 3);
  ell(c, 0, -r * 0.05, r * 0.45, r * 0.1); fs(c, col('#bfe9ff'), 3);
  hl(c, -r * 0.55, -r * 0.7, r * 0.08, r * 0.2, 0.5, 0.7);
  const sc = [[-r * 0.38, -r * 1.2, r * 0.5, '#8a5232'], [r * 0.38, -r * 1.2, r * 0.5, '#fff1d6'], [0, -r * 1.75, r * 0.58, b.phase2 ? '#ff6f9a' : '#ffa6c4']];
  c.lineWidth = 6; c.strokeStyle = INK; sc.forEach(([x, y, k]) => { circ(c, x, y, k); c.stroke(); });
  sc.forEach(([x, y, k, cc]) => { circ(c, x, y, k); sfill(c, x, y, k, col(cc), 0); });
  c.fillStyle = col('#8a5232'); ell(c, -r * 0.55, -r * 0.88, 5, 9); c.fill(); c.fillStyle = col('#fff1d6'); ell(c, r * 0.5, -r * 0.86, 5, 10); c.fill();
  hl(c, -r * 0.18, -r * 2.05, r * 0.16, r * 0.08, -0.3, 0.5);
  const cols = ['#ef4b3f', '#ffc23d', '#7fd0ff', '#8fdcc8', '#ffffff'];
  for (let i = 0; i < 9; i++) { const a = i * 2.4, d = ((i % 3) + 1) * r * 0.13; c.save(); c.translate(Math.cos(a) * d * 1.6, -r * 2.08 + Math.sin(a) * d * 0.4); c.rotate(a); rr(c, -3, -1.2, 6, 2.4, 1.2); c.fillStyle = fl ? '#fff' : cols[i % cols.length]; c.fill(); c.restore(); }
  c.beginPath(); c.moveTo(0, -r * 2.3); c.quadraticCurveTo(4, -r * 2.65, 11, -r * 2.7); c.lineWidth = 3; c.strokeStyle = INK; c.stroke();
  circ(c, 0, -r * 2.32, 8); sfill(c, 0, -r * 2.32, 8, col('#e8203a'), 3); hl(c, -3, -r * 2.36, 2.5, 1.5);
  const [lx, ly] = b.look;
  eye(c, -r * 0.2, -r * 1.7, 8, lx, ly); eye(c, r * 0.2, -r * 1.7, 8, lx, ly);
  brow(c, -r * 0.2, -r * 1.92, 14, 0.45); brow(c, r * 0.2, -r * 1.92, 14, -0.45);
  ell(c, 0, -r * 1.42, 7, 5); fs(c, '#6b1a2a', 2.5);
  c.restore();
}
function drawChili(c, b, t) {
  const r = b.r, fl = b.flash > 0;
  if (b.phase2 || b.atk === 'dash') {
    for (let i = 0; i < 7; i++) {
      const a = i / 7 * TAU + t * 2, fx = Math.cos(a) * r * 0.75, fy = -r + Math.sin(a) * r * 0.9, h = 18 + Math.sin(t * 15 + i) * 6;
      c.beginPath(); c.moveTo(fx - 8, fy); c.quadraticCurveTo(fx, fy - h * 1.4, fx + 8, fy); c.closePath();
      c.fillStyle = i % 2 ? 'rgba(255,200,60,0.85)' : 'rgba(255,110,40,0.85)'; c.fill();
    }
  }
  c.save(); c.rotate(Math.sin(t * 3) * 0.06);
  c.beginPath(); c.moveTo(-r * 0.55, -r * 1.9);
  c.bezierCurveTo(-r * 1.05, -r * 1.1, -r * 0.75, -r * 0.05, r * 0.2, r * 0.02);
  c.bezierCurveTo(r * 0.85, r * 0.05, r * 1.05, -r * 0.2, r * 0.8, -r * 0.3);
  c.bezierCurveTo(r * 0.3, -r * 0.42, r * 0.62, -r * 1.25, r * 0.55, -r * 1.9);
  c.bezierCurveTo(r * 0.3, -r * 2.15, -r * 0.3, -r * 2.15, -r * 0.55, -r * 1.9); c.closePath();
  sfill(c, -r * 0.1, -r * 1.0, r * 1.15, fl ? '#ffffff' : (b.phase2 ? '#ff3b2a' : '#e8322a'), 3.5);
  hl(c, -r * 0.45, -r * 1.3, r * 0.12, r * 0.4, 0.2, 0.45);
  c.beginPath(); c.moveTo(-r * 0.5, -r * 1.95); c.quadraticCurveTo(0, -r * 2.3, r * 0.5, -r * 1.95); c.quadraticCurveTo(0, -r * 2.05, -r * 0.5, -r * 1.95); fs(c, '#3fae4a', 3);
  c.beginPath(); c.moveTo(0, -r * 2.12); c.quadraticCurveTo(-4, -r * 2.5, 8, -r * 2.65); c.lineCap = 'round'; c.lineWidth = 7; c.strokeStyle = INK; c.stroke(); c.lineWidth = 4; c.strokeStyle = '#3fae4a'; c.stroke();
  const [lx, ly] = b.look;
  eye(c, -r * 0.22, -r * 1.35, 8, lx, ly); eye(c, r * 0.22, -r * 1.35, 8, lx, ly);
  brow(c, -r * 0.22, -r * 1.58, 15, 0.5); brow(c, r * 0.22, -r * 1.58, 15, -0.5);
  c.beginPath(); c.moveTo(-r * 0.3, -r * 1.05); c.quadraticCurveTo(0, -r * 0.78, r * 0.3, -r * 1.05); c.closePath(); fs(c, '#fff', 3);
  c.beginPath(); c.moveTo(-r * 0.1, -r * 1.0); c.lineTo(-r * 0.1, -r * 0.9); c.moveTo(r * 0.1, -r * 1.0); c.lineTo(r * 0.1, -r * 0.9); c.lineWidth = 2; c.strokeStyle = INK; c.stroke();
  c.restore();
}

/* ----- projectiles ----- */
const PGLOW = { fork: '#cfe8ff', pellet: '#ffb070', egg: '#fff2b0', dart: '#ffd9a0', pea: '#9dff7a', kernel: '#fff3c4', seed: '#ff5a6a', spark: '#7fe8ff', baguette: '#ffd08a', vortex: '#b48cff' };
const EGLOW = { tear: '#4fc3ff', floret: '#7dff6a', dart: '#ff8a2a', leaf: '#9dff7a', scoop: '#ff7ab0', fire: '#ff7a2f', bomb: '#ff3a2a', drip: '#ff9ac4', sesame: '#ffe9a0', wedge: '#ffc93a', crumb: '#ffd85a', bubble: '#9fe6ff', cork: '#ffb070' };
/* Shots of the weird weapons; drawn without a glow (the user asked for far less glow). */
const PBULLET2 = {
  meteor: (c, b, a) => { const r = b.r; c.rotate(a);
    c.beginPath(); c.moveTo(r * 0.2, -r * 0.8); c.quadraticCurveTo(-r * 1.6, -r * 0.9, -r * 2.5, 0); c.quadraticCurveTo(-r * 1.6, r * 0.9, r * 0.2, r * 0.8); c.closePath(); c.fillStyle = 'rgba(255,140,40,0.85)'; c.fill();
    c.beginPath(); c.moveTo(r * 0.2, -r * 0.45); c.quadraticCurveTo(-r, -r * 0.5, -r * 1.6, 0); c.quadraticCurveTo(-r, r * 0.5, r * 0.2, r * 0.45); c.closePath(); c.fillStyle = '#ffe680'; c.fill();
    c.beginPath(); c.moveTo(-r * 0.6, -r * 0.5); c.quadraticCurveTo(r * 0.6, -r * 0.7, r * 1.3, r * 0.1); c.quadraticCurveTo(r * 0.5, r * 0.1, -r * 0.6, r * 0.5); c.quadraticCurveTo(-r * 0.9, 0, -r * 0.6, -r * 0.5); c.closePath(); sfill(c, 0, -r * 0.1, r, '#e8302a', 2);
    rr(c, -r, -r * 0.22, r * 0.45, r * 0.44, r * 0.15); fs(c, '#4e9a3a', 1.5); hl(c, r * 0.2, -r * 0.3, r * 0.4, r * 0.12, -0.2, 0.6); },
  can: (c, b, a) => { const r = b.r; c.rotate(a); rr(c, -r * 1.2, -r * 0.8, r * 2.4, r * 1.6, r * 0.35); sfill(c, 0, 0, r * 1.3, '#e8402a', 2); c.fillStyle = '#ffffff'; c.fillRect(-r * 0.3, -r * 0.8 + 1.5, r * 0.6, r * 1.6 - 3); rr(c, r * 1.05, -r * 0.7, r * 0.3, r * 1.4, r * 0.12); fs(c, '#c9d2dc', 1.5); hl(c, -r * 0.5, -r * 0.45, r * 0.5, r * 0.12, 0, 0.5); },
  peel: (c, b) => { const r = b.r;
    for (const an of [-2.2, -0.4, 1.4]) { c.save(); c.rotate(an); c.beginPath(); c.moveTo(0, -r * 0.35); c.quadraticCurveTo(r * 1.3, -r * 0.6, r * 1.6, 0); c.quadraticCurveTo(r * 1.3, r * 0.6, 0, r * 0.35); c.closePath(); sfill(c, r * 0.8, 0, r, '#ffe14a', 2); c.restore(); }
    circ(c, 0, 0, r * 0.55); sfill(c, 0, 0, r * 0.55, '#fff3b0', 2); circ(c, 0, 0, r * 0.15); c.fillStyle = '#6a4a1a'; c.fill(); },
  gravy: (c, b, a) => { const r = b.r; c.rotate(a);
    c.beginPath(); c.moveTo(-r * 0.3, -r); c.bezierCurveTo(r * 0.6, -r * 0.9, r * 0.75, r * 0.9, -r * 0.3, r); c.bezierCurveTo(-r * 0.05, r * 0.4, -r * 0.05, -r * 0.4, -r * 0.3, -r); c.closePath(); sfill(c, r * 0.2, 0, r, '#8a4a22', 2.5);
    c.beginPath(); c.moveTo(r * 0.05, -r * 0.75); c.bezierCurveTo(r * 0.5, -r * 0.5, r * 0.55, r * 0.5, r * 0.05, r * 0.75); c.lineWidth = 3; c.lineCap = 'round'; c.strokeStyle = 'rgba(255,220,170,0.7)'; c.stroke();
    for (const [x, y, s] of [[-0.55, -0.5, 0.14], [-0.7, 0.15, 0.11], [-0.5, 0.6, 0.12]]) { circ(c, x * r, y * r, s * r); fs(c, '#8a4a22', 1.5); } },
  ray: (c, b) => { const r = b.r; circ(c, 0, 0, r * 0.6); c.fillStyle = '#fff3b0'; c.fill(); c.lineWidth = 2.5; c.strokeStyle = '#ffd84a'; for (const k of [1, 1.6]) { c.beginPath(); c.arc(0, 0, r * k, -1, 1); c.stroke(); } },
  gum: (c, b) => { const r = b.r; circ(c, 0, 0, r); sfill(c, 0, 0, r, '#ff7ac8', 2.2); hl(c, -r * 0.35, -r * 0.4, r * 0.35, r * 0.2, -0.5, 0.75); c.strokeStyle = 'rgba(200,60,140,0.5)'; c.lineWidth = 1.4; c.beginPath(); c.arc(r * 0.1, r * 0.1, r * 0.5, 0.3, 2.2); c.stroke(); },
  chicken: (c, b) => { const r = b.r; c.rotate(b.rot);
    c.lineCap = 'round'; c.strokeStyle = '#e8902a'; c.lineWidth = 2; for (const x of [-0.9, -0.5]) { c.beginPath(); c.moveTo(x * r, r * 0.4); c.lineTo(x * r - r * 0.3, r); c.stroke(); }
    ell(c, -r * 0.3, 0, r * 1.1, r * 0.6); sfill(c, -r * 0.3, 0, r * 1.1, '#ffd23d', 2);
    rr(c, r * 0.5, -r * 0.25, r * 0.8, r * 0.4, r * 0.2); sfill(c, r * 0.9, 0, r * 0.5, '#ffd23d', 1.8);
    circ(c, r * 1.4, -r * 0.1, r * 0.48); sfill(c, r * 1.4, -r * 0.1, r * 0.48, '#ffd23d', 1.8);
    for (const x of [1.2, 1.45, 1.7]) { circ(c, x * r, -r * 0.55, r * 0.17); fs(c, '#ef4b3f', 1); }
    c.beginPath(); c.moveTo(r * 1.8, -r * 0.2); c.lineTo(r * 2.25, -r * 0.02); c.lineTo(r * 1.8, r * 0.12); c.closePath(); fs(c, '#ff9a2a', 1.4);
    circ(c, r * 1.5, -r * 0.2, r * 0.08); c.fillStyle = INK; c.fill(); },
  lasso: (c, b, a) => { const r = b.r; c.rotate(a); ell(c, 0, 0, r * 1.1, r * 0.8); c.lineWidth = 5; c.strokeStyle = INK; c.stroke(); c.lineWidth = 2.6; c.strokeStyle = '#ffd27a'; c.stroke(); },
  steam: (c, b) => { const r = b.r, blobs = [[-0.45, 0.1, 0.6], [0.42, 0.12, 0.62], [0, -0.35, 0.7], [0, 0.3, 0.62]];
    c.lineWidth = 4; c.strokeStyle = INK; for (const [x, y, s] of blobs) { circ(c, x * r, y * r, s * r); c.stroke(); }
    c.fillStyle = '#f4f8fa'; for (const [x, y, s] of blobs) { circ(c, x * r, y * r, s * r); c.fill(); }
    hl(c, -r * 0.2, -r * 0.5, r * 0.3, r * 0.15, -0.3, 0.8); circ(c, 0, r * 0.05, r * 0.25); c.fillStyle = 'rgba(255,150,120,0.5)'; c.fill(); },
  ghost: (c, b) => { const r = b.r;
    c.globalAlpha = 0.45; ell(c, -r * 1.4, r * 0.4, r * 0.4, r * 0.22); c.fillStyle = '#e4d4ff'; c.fill(); c.globalAlpha = 1;
    c.beginPath(); c.moveTo(-r, r * 0.9); c.lineTo(-r, -r * 0.1); c.arc(0, -r * 0.1, r, Math.PI, 0); c.lineTo(r, r * 0.9);
    for (let i = 0; i < 4; i++) { const x0 = r - i * r * 0.5; c.quadraticCurveTo(x0 - r * 0.25, r * 0.5, x0 - r * 0.5, r * 0.9); }
    c.closePath(); sfill(c, 0, -r * 0.2, r * 1.1, '#efe6ff', 2);
    rr(c, -r * 0.2, -r * 1.45, r * 0.4, r * 0.4, r * 0.15); fs(c, '#4e9a3a', 1.4);
    c.fillStyle = INK; ell(c, -r * 0.32, -r * 0.15, r * 0.14, r * 0.22); c.fill(); ell(c, r * 0.38, -r * 0.15, r * 0.14, r * 0.22); c.fill(); circ(c, r * 0.05, r * 0.28, r * 0.12); c.fill();
    c.fillStyle = 'rgba(255,120,170,0.5)'; ell(c, -r * 0.6, r * 0.12, r * 0.16, r * 0.1); c.fill(); ell(c, r * 0.68, r * 0.12, r * 0.16, r * 0.1); c.fill(); },
  cookie: (c, b) => { const r = b.r; c.rotate(b.rot);
    c.beginPath(); c.moveTo(-r * 1.2, r * 0.3); c.quadraticCurveTo(-r * 0.9, -r * 1.1, 0, -r * 0.9); c.quadraticCurveTo(r * 0.9, -r * 1.1, r * 1.2, r * 0.3); c.quadraticCurveTo(r * 0.3, r * 0.1, 0, r * 0.7); c.quadraticCurveTo(-r * 0.3, r * 0.1, -r * 1.2, r * 0.3); c.closePath(); sfill(c, 0, -r * 0.3, r * 1.2, '#e8b25a', 2);
    c.strokeStyle = 'rgba(150,90,30,0.6)'; c.lineWidth = 1.4; c.beginPath(); c.moveTo(0, -r * 0.85); c.lineTo(0, r * 0.6); c.stroke();
    c.save(); c.rotate(0.2); c.fillStyle = '#ffffff'; c.fillRect(r * 0.2, r * 0.2, r * 1.2, r * 0.35); c.lineWidth = 1; c.strokeStyle = INK; c.strokeRect(r * 0.2, r * 0.2, r * 1.2, r * 0.35); c.restore(); },
  slice: (c, b, a) => { const r = b.r; c.rotate(a);
    c.beginPath(); c.moveTo(r * 1.4, 0); c.lineTo(-r * 0.9, -r); c.quadraticCurveTo(-r * 1.25, 0, -r * 0.9, r); c.closePath(); sfill(c, 0, 0, r * 1.2, '#ffd23d', 2);
    c.beginPath(); c.moveTo(-r * 0.9, -r); c.quadraticCurveTo(-r * 1.25, 0, -r * 0.9, r); c.lineWidth = r * 0.45; c.lineCap = 'round'; c.strokeStyle = '#c98a4a'; c.stroke();
    for (const [x, y, s] of [[-0.2, -0.3, 0.22], [0.4, 0.1, 0.18], [-0.4, 0.45, 0.18]]) { circ(c, x * r, y * r, s * r); fs(c, '#ef4b3f', 1.2); } },
};
function drawPBullet(c, b) {
  if (PBULLET2[b.kind]) { c.save(); c.translate(b.x, b.y); PBULLET2[b.kind](c, b, Math.atan2(b.vy, b.vx)); c.restore(); return; }
  if (b.kind === 'flame') {
    const fade = clamp(b.life / 0.15, 0, 1);
    glow(c, b.x, b.y, b.r * 2.4, b.col, 0.55 * fade);
    c.globalAlpha = 0.85 * fade; circ(c, b.x, b.y, b.r * 0.9); c.fillStyle = b.col; c.fill();
    circ(c, b.x, b.y, b.r * 0.45); c.fillStyle = '#ffe680'; c.fill(); c.globalAlpha = 1;
    return;
  }
  glow(c, b.x, b.y, b.r * (b.kind === 'vortex' ? 5 : 3.2), PGLOW[b.kind] || b.col || '#ffffff', b.kind === 'vortex' ? 0.7 : 0.45);
  c.save(); c.translate(b.x, b.y);
  const a = Math.atan2(b.vy, b.vx);
  if (b.kind === 'blob') { c.rotate(a); ell(c, 0, 0, b.r * 1.6, b.r); fs(c, b.col, 2); hl(c, b.r * 0.2, -b.r * 0.35, b.r * 0.5, b.r * 0.25, 0, 0.6); }
  else if (b.kind === 'fork') { c.rotate(a); c.scale(b.r / 6, b.r / 6); rr(c, -12, -1.6, 15, 3.2, 1.6); fs(c, '#e4e9ef', 1.8); rr(c, 2, -5, 3, 10, 1.2); fs(c, '#e4e9ef', 1.6); for (const y of [-5, -1, 3]) { rr(c, 4, y, 9, 2, 1); fs(c, '#e4e9ef', 1.4); } }
  else if (b.kind === 'pellet') { circ(c, 0, 0, b.r); fs(c, b.col, 1.5); hl(c, -1, -1, b.r * 0.4, b.r * 0.25, 0, 0.5); }
  else if (b.kind === 'wheel' && b.skin === 'pizza') {
    c.rotate(b.rot); circ(c, 0, 0, b.r); sfill(c, 0, 0, b.r, '#dfe5ec', 2.5);
    c.strokeStyle = '#9aa6b3'; c.lineWidth = 2; for (let i = 0; i < 4; i++) { c.beginPath(); c.moveTo(0, 0); c.lineTo(Math.cos(i * Math.PI / 2) * b.r * 0.8, Math.sin(i * Math.PI / 2) * b.r * 0.8); c.stroke(); }
    circ(c, 0, 0, b.r * 0.25); fs(c, '#5c341f', 1.5);
  }
  else if (b.kind === 'cleaver') { c.rotate(b.rot * 1.6); c.scale(b.r / 14, b.r / 14); drawCleaverShape(c); }
  else if (b.kind === 'egg') { c.rotate(b.rot); ell(c, 0, 0, b.r * 1.1, b.r * 0.85); sfill(c, 0, 0, b.r, '#fff8e8', 2.2); }
  else if (b.kind === 'dart') { c.rotate(a); rr(c, -b.r * 3.2, -b.r * 0.35, b.r * 6.4, b.r * 0.7, b.r * 0.35); fs(c, b.col, 1.4); c.fillStyle = '#ef4b3f'; c.fillRect(-b.r * 3.2, -b.r * 0.35, b.r * 1.2, b.r * 0.7); }
  else if (b.kind === 'pea') { circ(c, 0, 0, b.r); sfill(c, 0, 0, b.r, '#7ddc5a', 1.5); }
  else if (b.kind === 'kernel') { c.rotate(b.rot); [[-0.4, -0.3], [0.4, -0.2], [0, 0.4]].forEach(([x, y]) => { circ(c, x * b.r, y * b.r, b.r * 0.7); sfill(c, x * b.r, y * b.r, b.r * 0.7, '#fff3c4', 1.2); }); circ(c, 0, 0, b.r * 0.3); c.fillStyle = '#ffc23d'; c.fill(); }
  else if (b.kind === 'honey') { c.rotate(a); c.beginPath(); c.moveTo(-b.r * 2, 0); c.quadraticCurveTo(-b.r * 0.6, -b.r * 1.1, 0, -b.r); c.arc(0, 0, b.r, -Math.PI / 2, Math.PI / 2); c.quadraticCurveTo(-b.r * 0.6, b.r * 1.1, -b.r * 2, 0); c.closePath(); sfill(c, 0, 0, b.r, '#ffb52e', 2); }
  else if (b.kind === 'seed') { c.rotate(a); ell(c, 0, 0, b.r * 1.4, b.r * 0.85); fs(c, '#2a1a1a', 1.5); hl(c, b.r * 0.2, -b.r * 0.3, b.r * 0.4, b.r * 0.2, 0, 0.6); }
  else if (b.kind === 'spark') {
    circ(c, 0, 0, b.r); c.fillStyle = '#ffffff'; c.fill();
    c.strokeStyle = '#7fe8ff'; c.lineWidth = 2; c.lineCap = 'round';
    for (let i = 0; i < 4; i++) { const an = b.rot * 3 + i * Math.PI / 2; c.beginPath(); c.moveTo(Math.cos(an) * b.r, Math.sin(an) * b.r); c.lineTo(Math.cos(an + 0.4) * b.r * 1.9, Math.sin(an + 0.4) * b.r * 1.9); c.stroke(); }
  }
  else if (b.kind === 'baguette') {
    c.rotate(a);
    c.strokeStyle = 'rgba(255,220,150,0.45)'; c.lineWidth = b.r; c.lineCap = 'round'; c.beginPath(); c.moveTo(-b.r * 12, 0); c.lineTo(-b.r * 3, 0); c.stroke();
    rr(c, -b.r * 3.2, -b.r * 0.6, b.r * 6.4, b.r * 1.2, b.r * 0.6); sfill(c, 0, 0, b.r * 3, '#e9b46a', 2.2);
    c.strokeStyle = '#b97a3d'; c.lineWidth = 1.6; for (let x = -b.r * 2; x <= b.r * 2; x += b.r) { c.beginPath(); c.moveTo(x - 2, 2); c.lineTo(x + 2, -2); c.stroke(); }
  }
  else if (b.kind === 'orb') { circ(c, 0, 0, b.r); sfill(c, 0, 0, b.r, '#ffd23d', 2.5); hl(c, -b.r * 0.35, -b.r * 0.4, b.r * 0.35, b.r * 0.2, -0.5, 0.75); star(c, b.r * 0.4, -b.r * 0.5, b.r * 0.4, '#ffffff'); }
  else if (b.kind === 'vortex') {
    const rr2 = b.r * (0.9 + 0.1 * Math.sin(b.age * 12));
    circ(c, 0, 0, rr2 * 0.55); c.fillStyle = '#2a1a3a'; c.fill();
    c.lineCap = 'round';
    for (let i = 0; i < 3; i++) { c.beginPath(); c.arc(0, 0, rr2 * (0.6 + i * 0.22), b.rot * 2 + i * 2.1, b.rot * 2 + i * 2.1 + 2.2); c.lineWidth = 4 - i; c.strokeStyle = i === 1 ? '#ffffff' : '#b48cff'; c.stroke(); }
  }
  else if (b.kind === 'sprinkle') { c.rotate(b.rot); rr(c, -b.r * 1.3, -b.r * 0.55, b.r * 2.6, b.r * 1.1, b.r * 0.55); fs(c, b.col, 1.6); }
  else if (b.kind === 'wheel') {
    c.rotate(b.rot); circ(c, 0, 0, b.r); fs(c, '#ffd23d', 2.5);
    c.strokeStyle = '#e3a91c'; c.lineWidth = 2; circ(c, 0, 0, b.r * 0.72); c.stroke();
    c.fillStyle = '#e3a91c'; circ(c, b.r * 0.3, -b.r * 0.2, b.r * 0.2); c.fill(); circ(c, -b.r * 0.35, b.r * 0.15, b.r * 0.15); c.fill(); circ(c, 0, b.r * 0.4, b.r * 0.1); c.fill();
  }
  c.restore();
}
function drawEBullet(c, b, t) {
  const pulse = 0.5 + 0.5 * Math.sin(t * 18 + b.seed);
  glow(c, b.x, b.y, (b.r + 12) * (1 + pulse * 0.2), b.kind === 'sprinkle' ? b.col : EGLOW[b.kind] || '#ff3d7a', 0.8);
  c.strokeStyle = 'rgba(255,40,120,' + (0.45 + pulse * 0.35) + ')'; c.lineWidth = 2;
  circ(c, b.x, b.y, b.r + 4 + pulse * 1.5); c.stroke();
  c.save(); c.translate(b.x, b.y);
  const a = Math.atan2(b.vy, b.vx), r = b.r;
  switch (b.kind) {
    case 'tear':
      c.rotate(a); c.beginPath(); c.moveTo(-r * 2.1, 0); c.quadraticCurveTo(-r * 0.6, -r * 1.1, 0, -r); c.arc(0, 0, r, -Math.PI / 2, Math.PI / 2); c.quadraticCurveTo(-r * 0.6, r * 1.1, -r * 2.1, 0); c.closePath();
      fs(c, '#7fd0ff', 2); hl(c, r * 0.2, -r * 0.3, r * 0.35, r * 0.2, 0, 0.7); break;
    case 'floret':
      circ(c, 0, 0, r); fs(c, '#5bbf4e', 2.2); c.fillStyle = '#3d8a3a'; circ(c, r * 0.3, r * 0.2, r * 0.3); c.fill(); circ(c, -r * 0.35, -r * 0.1, r * 0.22); c.fill(); break;
    case 'dart':
      c.rotate(a); c.beginPath(); c.moveTo(r * 2.4, 0); c.lineTo(-r * 1.6, -r * 0.85); c.lineTo(-r * 1.6, r * 0.85); c.closePath(); fs(c, '#ff8a2a', 2);
      c.fillStyle = '#3fae4a'; c.fillRect(-r * 2.4, -r * 0.5, r * 0.9, r); break;
    case 'leaf':
      c.rotate(b.rot); ell(c, 0, 0, r * 1.4, r * 0.8); fs(c, '#6cc456', 2); c.beginPath(); c.moveTo(-r * 1.2, 0); c.lineTo(r * 1.2, 0); c.lineWidth = 1.5; c.strokeStyle = '#3d8a3a'; c.stroke(); break;
    case 'sprinkle':
      c.rotate(b.rot); rr(c, -r * 1.3, -r * 0.6, r * 2.6, r * 1.2, r * 0.6); fs(c, b.col || '#ffc23d', 2); break;
    case 'sesame':
      c.rotate(b.rot); ell(c, 0, 0, r * 1.3, r * 0.8); fs(c, '#fff4d0', 2); break;
    case 'scoop':
      circ(c, 0, 0, r); fs(c, '#ffa6c4', 2.5); hl(c, -r * 0.3, -r * 0.35, r * 0.35, r * 0.2, -0.5, 0.7); break;
    case 'fire': {
      const f = 1 + Math.sin(t * 30 + b.seed) * 0.12;
      circ(c, 0, 0, r * f); fs(c, '#ff7a2f', 2); circ(c, 0, 0, r * 0.5 * f); c.fillStyle = '#ffe066'; c.fill(); break;
    }
    case 'bomb':
      circ(c, 0, 0, r); fs(c, '#b3261e', 2.5); circ(c, -r * 0.3, -r * 0.3, r * 0.3 * (0.6 + pulse * 0.6)); c.fillStyle = '#ffe066'; c.fill(); break;
    case 'wedge':
      c.rotate(b.rot); c.beginPath(); c.moveTo(-r * 1.1, r * 0.75); c.lineTo(r * 1.2, r * 0.75); c.lineTo(-r * 0.55, -r * 1.1); c.closePath(); fs(c, '#ffd23d', 2.2);
      c.fillStyle = '#e3a91c'; circ(c, -r * 0.35, r * 0.2, r * 0.22); c.fill(); circ(c, r * 0.3, r * 0.45, r * 0.14); c.fill(); break;
    case 'crumb':
      c.rotate(b.rot); rr(c, -r, -r * 0.8, r * 2, r * 1.6, r * 0.4); fs(c, '#ffd23d', 1.8); break;
    case 'bubble':
      circ(c, 0, 0, r); c.fillStyle = 'rgba(210,245,255,0.35)'; c.fill(); c.lineWidth = 2; c.strokeStyle = '#d8f6ff'; c.stroke();
      hl(c, -r * 0.35, -r * 0.35, r * 0.3, r * 0.18, -0.6, 0.9); break;
    case 'cork':
      c.rotate(a); rr(c, -r * 1.3, -r * 0.8, r * 2.6, r * 1.6, r * 0.5); fs(c, '#d9a066', 2);
      c.strokeStyle = 'rgba(120,70,30,0.6)'; c.lineWidth = 1; c.beginPath(); c.moveTo(-r * 0.4, -r * 0.6); c.lineTo(-r * 0.4, r * 0.6); c.moveTo(r * 0.4, -r * 0.6); c.lineTo(r * 0.4, r * 0.6); c.stroke(); break;
    default:
      circ(c, 0, 0, r); fs(c, '#ffd0e0', 2);
  }
  c.restore();
}

/* ----- props, pickups, room furniture ----- */
function drawProp(c, pr) {
  const fl = pr.flash > 0, sh = fl ? (Math.random() - 0.5) * 3 : 0;
  c.save(); c.translate(pr.tx * TILE + TILE / 2 + sh, pr.ty * TILE + TILE);
  shadow(c, 0, -3, 22, 6);
  if (pr.kind === 'crate') {
    circ(c, -9, -36, 8); fs(c, '#ef4b3f', 2.5); circ(c, 4, -38, 9); fs(c, '#7cc96b', 2.5); circ(c, 13, -34, 7); fs(c, '#ffc23d', 2.5);
    rr(c, -21, -36, 42, 34, 5); fs(c, fl ? '#fff' : '#c98a4b');
    c.strokeStyle = 'rgba(80,40,10,0.5)'; c.lineWidth = 2; c.beginPath(); c.moveTo(-21, -24); c.lineTo(21, -24); c.moveTo(-21, -13); c.lineTo(21, -13); c.stroke();
    rr(c, -21, -36, 7, 34, 3); fs(c, fl ? '#fff' : '#a86d36', 2); rr(c, 14, -36, 7, 34, 3); fs(c, fl ? '#fff' : '#a86d36', 2);
  } else {
    c.beginPath(); c.moveTo(-18, -4); c.quadraticCurveTo(-25, -26, -12, -38); c.lineTo(-6, -45); c.lineTo(6, -45); c.lineTo(12, -38); c.quadraticCurveTo(25, -26, 18, -4); c.quadraticCurveTo(0, 2, -18, -4); c.closePath();
    fs(c, fl ? '#fff' : '#f1e4cf');
    c.beginPath(); c.moveTo(-8, -38); c.lineTo(8, -38); c.lineWidth = 3; c.strokeStyle = '#c28b54'; c.stroke();
    c.font = '11px ' + FONT_D; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillStyle = '#c28b54'; c.fillText('FLOUR', 0, -18);
  }
  c.restore();
}
function drawPickup(c, k, t) {
  const isW = k.type === 'weapon';
  const bob = isW ? Math.sin(t * 3 + k.x) * 4 : 0;
  shadow(c, k.x, k.y, isW ? 16 : 7, isW ? 5 : 3);
  if (k.type === 'coin') glow(c, k.x, k.y - 8 - k.z, 16, '#ffd23d', 0.45);
  else if (k.type === 'heart') glow(c, k.x, k.y - 8 - k.z, 22, '#ff5a6a', 0.55);
  c.save(); c.translate(k.x, k.y - 8 - k.z - bob);
  if (k.type === 'coin') {
    c.scale(Math.max(0.25, Math.abs(Math.cos(t * 6 + k.seed))), 1);
    circ(c, 0, 0, 7); sfill(c, 0, 0, 7, '#ffc23d', 2.5); circ(c, 0, 0, 3.5); c.lineWidth = 1.8; c.strokeStyle = '#d99a1a'; c.stroke();
  } else if (k.type === 'heart') {
    const s = 1 + Math.sin(t * 6) * 0.08; c.scale(s, s); heartPath(c, 0, 0, 9); sfill(c, 0, -1, 10, '#ef4b3f', 2.5); hl(c, -4, -4, 2.5, 1.6);
  } else if (k.type === 'power') {
    const d = POWERUPS[k.id], fade = k.t > 9 && Math.floor(t * 10) % 2 ? 0.35 : 1;
    c.translate(0, -12 + Math.sin(t * 4 + k.seed) * 4);
    c.globalAlpha = fade;
    glow(c, 0, 0, 34 + Math.sin(t * 6) * 4, d.col, 0.75);
    for (let i = 0; i < 3; i++) { const a = t * 2.5 + i * TAU / 3; star(c, Math.cos(a) * 22, Math.sin(a) * 12, 3 + Math.sin(t * 8 + i) * 1.5, '#ffffff'); }
    c.save(); c.scale(1.35, 1.35); drawPowerIcon(c, k.id); c.restore();
    c.globalAlpha = 1;
  } else if (k.type === 'item') {
    const col = itemInfo(k.id).col;
    c.translate(0, -8 + Math.sin(t * 4 + k.seed) * 3);
    glow(c, 0, 0, 28, col, 0.6);
    c.save(); c.scale(1.1, 1.1); drawItemIcon(c, k.id); c.restore();
  } else {
    const d = WEAPONS[k.id], rc = RARITY[d.tier].col;
    if (d.tier >= 2) {
      const bw = 10 + d.tier * 4, g = c.createLinearGradient(0, -150, 0, 0);
      g.addColorStop(0, hexA(rc, 0)); g.addColorStop(1, hexA(rc, 0.3 + 0.1 * Math.sin(t * 4)));
      c.fillStyle = g; c.fillRect(-bw / 2, -150, bw, 150);
    }
    c.translate(0, -10);
    glow(c, 0, 0, 30 + d.tier * 3, rc, 0.75);
    if (d.tier >= 3) for (let i = 0; i < 3; i++) { const a = t * 2 + i * TAU / 3; star(c, Math.cos(a) * 26, Math.sin(a) * 12, 3.5 + Math.sin(t * 8 + i) * 1.5, rc); }
    c.save(); c.rotate(-0.35); c.translate(-14, 0); c.scale(1.2, 1.2); drawWeaponShape(c, k.id); c.restore();
    otext(c, d.name, 0, -36, 14, rc, 'center', 4);
  }
  c.restore();
}
/* ----- power-up icons (about 28px tall, centered) ----- */
function drawPowerIcon(c, id) {
  switch (id) {
    case 'rapid':
      rr(c, -7.5, -5, 15, 18, 5); sfill(c, 0, 3, 11, '#e8322a', 2.5);
      rr(c, -3.5, -12, 7, 8, 2); sfill(c, 0, -8, 5, '#e8322a', 2.2);
      rr(c, -4.5, -17, 9, 6, 2); sfill(c, 0, -14, 5, '#3fae4a', 2.2);
      c.beginPath(); c.moveTo(0, 9); c.quadraticCurveTo(-5.5, 4, -1.5, -2); c.quadraticCurveTo(-0.5, 2.5, 1.5, 0.5); c.quadraticCurveTo(5.5, 4.5, 0, 9); c.closePath(); c.fillStyle = '#ffd23d'; c.fill();
      hl(c, -4, -1, 1.5, 4, 0, 0.6);
      break;
    case 'power':
      circ(c, 0, 3, 10.5); sfill(c, 0, 3, 10.5, '#9a5530', 2.5);
      c.beginPath(); c.moveTo(-9.5, 0); c.quadraticCurveTo(-6, -8, 0, -7.5); c.quadraticCurveTo(7, -8, 9.5, 0); c.quadraticCurveTo(7, 2, 6, 6); c.quadraticCurveTo(4, 1, 1.5, 3); c.quadraticCurveTo(-1.5, 7, -3.5, 2); c.quadraticCurveTo(-7, 4, -9.5, 0); c.closePath();
      sfill(c, 0, -3, 9, '#e8322a', 2);
      c.fillStyle = '#3fae4a'; circ(c, -2, -4, 1.6); c.fill(); circ(c, 3, -5, 1.4); c.fill();
      c.beginPath(); c.moveTo(-3, -12); c.quadraticCurveTo(-6, -15, -3, -19); c.moveTo(3, -12); c.quadraticCurveTo(0, -15, 3, -19); c.lineWidth = 2; c.lineCap = 'round'; c.strokeStyle = 'rgba(255,255,255,0.8)'; c.stroke();
      break;
    case 'spread':
      [[-6, -8, 5], [0, -11, 5.5], [6, -8, 5], [-3, -4, 4.5], [4, -4, 4.5]].forEach(([x, y, r]) => { circ(c, x, y, r); sfill(c, x, y, r, '#fff3c4', 2); });
      c.beginPath(); c.moveTo(-9.5, -3); c.lineTo(9.5, -3); c.lineTo(7, 14); c.lineTo(-7, 14); c.closePath(); c.fillStyle = '#ffffff'; c.fill();
      c.save(); c.clip(); c.fillStyle = '#ef4b3f'; for (let x = -9; x < 10; x += 6) c.fillRect(x, -3, 3, 17); c.restore();
      c.beginPath(); c.moveTo(-9.5, -3); c.lineTo(9.5, -3); c.lineTo(7, 14); c.lineTo(-7, 14); c.closePath(); c.lineWidth = 2.5; c.strokeStyle = INK; c.stroke();
      break;
    case 'speed':
      c.beginPath(); c.moveTo(2, -6); c.lineTo(7, -17); c.lineCap = 'round'; c.lineWidth = 5; c.strokeStyle = INK; c.stroke(); c.lineWidth = 2.5; c.strokeStyle = '#ff5a8a'; c.stroke();
      c.beginPath(); c.moveTo(-8, -5); c.lineTo(8, -5); c.lineTo(6, 13); c.lineTo(-6, 13); c.closePath(); sfill(c, 0, 3, 11, '#7ddc5a', 2.5);
      rr(c, -9.5, -8, 19, 4.5, 2); fs(c, '#f4f8fb', 2);
      c.fillStyle = 'rgba(255,255,255,0.7)'; circ(c, -2, 4, 1.6); c.fill(); circ(c, 2.5, 8, 1.2); c.fill();
      break;
    case 'shield':
      ell(c, 0, 5, 13, 4.5); fs(c, '#8a96a3', 2.5);
      c.beginPath(); c.moveTo(-13, 5); c.quadraticCurveTo(0, -16, 13, 5); c.closePath(); sfill(c, 0, -1, 12, '#cfd8e3', 2.5);
      rr(c, -3.5, -10, 7, 5, 2); fs(c, '#5c4033', 2);
      hl(c, -5, -2, 2, 4, 0.6, 0.7);
      break;
    case 'freeze':
      rr(c, -10, -10, 20, 20, 5); sfill(c, 0, 0, 12, '#9be7ff', 2.5);
      c.strokeStyle = 'rgba(255,255,255,0.85)'; c.lineWidth = 2; c.lineCap = 'round'; c.beginPath(); c.moveTo(-6, -4); c.lineTo(-6, -6); c.lineTo(-3, -6); c.stroke();
      circ(c, 4, 4, 2); c.fillStyle = 'rgba(255,255,255,0.7)'; c.fill();
      star(c, 8, -9, 4, '#ffffff');
      break;
    case 'magnet':
      rr(c, -9, -8, 18, 21, 5); c.fillStyle = 'rgba(205,240,255,0.55)'; c.fill();
      [[-3, 8], [3, 6], [0, 2], [-4, -1], [4, -2]].forEach(([x, y]) => { circ(c, x, y, 3); sfill(c, x, y, 3, '#ffc23d', 1.4); });
      rr(c, -9, -8, 18, 21, 5); c.lineWidth = 2.5; c.strokeStyle = INK; c.stroke();
      rr(c, -10, -13, 20, 6, 2); sfill(c, 0, -10, 9, '#c98a4b', 2.2);
      hl(c, -6, 0, 1.4, 5, 0, 0.7);
      break;
  }
}
/* ----- shop: bottles, vending machine, display tables ----- */
function flask(c, col, big) {
  const s = big ? 1.18 : 1;
  c.save(); c.scale(s, s);
  rr(c, -3.5, -15, 7, 9, 2); fs(c, '#e6f4fb', 2);
  rr(c, -5, -19, 10, 5, 2); fs(c, '#a8744a', 2);
  circ(c, 0, 2, 10.5); c.fillStyle = 'rgba(225,245,255,0.85)'; c.fill();
  c.save(); circ(c, 0, 2, 10.5); c.clip(); c.fillStyle = col; c.fillRect(-12, -1, 24, 16); c.fillStyle = 'rgba(255,255,255,0.35)'; ell(c, 0, -1, 10.5, 2.2); c.fill(); c.restore();
  circ(c, 0, 2, 10.5); c.lineWidth = 2.5; c.strokeStyle = INK; c.stroke();
  hl(c, -4.5, -1, 1.8, 3.5, 0.3, 0.75);
  c.restore();
}
function drawItemIcon(c, id) {
  if (id === 'heal') { flask(c, '#ff3a4a'); heartPath(c, 0, 5, 4); fs(c, '#ffffff', 1.2); }
  else if (id === 'bigheal') { flask(c, '#ff2a6a', true); heartPath(c, 0, 5.5, 5); fs(c, '#ffffff', 1.4); star(c, 10, -16, 5, '#ffdf5a'); }
  else if (id === 'heart') {
    circ(c, 0, 2, 13); sfill(c, 0, 2, 13, '#e9b46a', 2.5);
    c.strokeStyle = '#b97a3d'; c.lineWidth = 1.6; for (let i = 0; i < 10; i++) { const a = i / 10 * TAU; c.beginPath(); c.moveTo(Math.cos(a) * 10, 2 + Math.sin(a) * 10); c.lineTo(Math.cos(a) * 12.5, 2 + Math.sin(a) * 12.5); c.stroke(); }
    heartPath(c, 0, 2, 7); sfill(c, 0, 0, 8, '#ef4b3f', 1.8);
  } else if (id.startsWith('pw:')) {
    const k = id.slice(3); flask(c, POWERUPS[k].col);
    c.save(); c.translate(0, 4); c.scale(0.42, 0.42); drawPowerIcon(c, k); c.restore();
  }
}
function drawVendor(c, v, t) {
  c.save(); c.translate(v.x, v.y);
  shadow(c, 0, -2, 78, 12, 0.32);
  glow(c, 0, -80, 110, '#8fdcc8', 0.25);
  rr(c, -70, -132, 140, 130, 14); sfill(c, 0, -80, 100, '#2fb39a', 3.5);
  rr(c, -62, -158, 124, 30, 10); sfill(c, 0, -143, 62, '#ef4b3f', 3);
  otext(c, 'SNACK-O-MAT', 0, -143, 15, '#fff4e0', 'center', 3);
  rr(c, -60, -120, 80, 96, 8); c.fillStyle = 'rgba(215,245,255,0.6)'; c.fill(); c.lineWidth = 3; c.strokeStyle = INK; c.stroke();
  const snacks = ['#ffc23d', '#ef4b3f', '#8fdcc8', '#c98ad6', '#ff8a2a', '#7cc96b'];
  for (let r = 0; r < 3; r++) {
    c.fillStyle = '#9aa6b3'; c.fillRect(-58, -92 + r * 30, 76, 3);
    for (let i = 0; i < 4; i++) { rr(c, -54 + i * 18, -110 + r * 30, 13, 16, 3); fs(c, snacks[(r * 4 + i) % snacks.length], 1.6); }
  }
  hl(c, -40, -96, 5, 24, 0.3, 0.35);
  rr(c, 28, -120, 34, 28, 6); fs(c, '#15202a', 2.5);
  const blink = Math.sin(t * 1.7) > 0.95, happy = v.sayT > 0;
  c.fillStyle = '#7fe8ff';
  if (blink) { c.fillRect(34, -107, 8, 2); c.fillRect(48, -107, 8, 2); }
  else { rr(c, 35, -114, 6, 9, 2); c.fill(); rr(c, 49, -114, 6, 9, 2); c.fill(); }
  c.beginPath(); if (happy) { c.moveTo(38, -100); c.quadraticCurveTo(45, -94, 52, -100); } else { c.moveTo(39, -98); c.lineTo(51, -98); }
  c.lineWidth = 2; c.strokeStyle = '#7fe8ff'; c.lineCap = 'round'; c.stroke();
  for (let r = 0; r < 3; r++) for (let i = 0; i < 2; i++) { circ(c, 37 + i * 16, -78 + r * 14, 4.5); fs(c, ['#ffc23d', '#ef4b3f', '#8fdcc8'][r], 1.8); }
  rr(c, 40, -38, 10, 14, 3); fs(c, '#15202a', 2); c.fillStyle = '#ffc23d'; c.fillRect(44, -35, 2, 8);
  rr(c, -56, -18, 72, 12, 4); fs(c, '#15202a', 2.5);
  c.restore();
  if (v.sayT > 0) {
    c.font = "900 13px 'Nunito', 'Segoe UI', sans-serif";
    const tw = c.measureText(v.say).width + 22, bx = v.x + 30, by = v.y - 196;
    c.globalAlpha = Math.min(1, v.sayT * 4);
    rr(c, bx - tw / 2, by - 15, tw, 30, 12); fs(c, '#fff4e0', 2.5);
    c.beginPath(); c.moveTo(bx - 14, by + 13); c.lineTo(bx - 4, by + 13); c.lineTo(bx - 16, by + 26); c.closePath(); c.fillStyle = '#fff4e0'; c.fill(); c.lineWidth = 2.5; c.strokeStyle = INK; c.stroke();
    c.fillStyle = '#fff4e0'; c.fillRect(bx - 15, by + 10, 12, 4);
    c.fillStyle = INK; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText(v.say, bx, by);
    c.globalAlpha = 1;
  }
}
function drawShopItem(c, it, t, afford) {
  c.save(); c.translate(it.x, it.y);
  shadow(c, 0, 10, 24, 7, 0.28);
  rr(c, -20, -2, 40, 13, 4); sfill(c, 0, 4, 20, '#8a5232', 2.5);
  ell(c, 0, -2, 23, 7.5); sfill(c, 0, -2, 23, '#fff4e0', 2.5);
  c.fillStyle = '#ef4b3f'; for (let i = -2; i <= 2; i++) { circ(c, i * 8, -2, 2); c.fill(); }
  if (!it.sold) {
    const col = it.kind === 'weapon' ? RARITY[WEAPONS[it.id].tier].col : itemInfo(it.id).col;
    c.save(); c.translate(0, -30 + Math.sin(t * 3 + it.x) * 3);
    glow(c, 0, 0, 30, col, 0.6);
    if (it.kind === 'weapon') { c.rotate(-0.3); c.translate(-15, 0); drawWeaponShape(c, it.id); }
    else { c.scale(1.1, 1.1); drawItemIcon(c, it.id); }
    c.restore();
    rr(c, -24, 15, 48, 18, 9); fs(c, 'rgba(24,16,28,0.92)', 2);
    circ(c, -13, 24, 5); fs(c, '#ffc23d', 1.5);
    otext(c, String(it.price), 5, 24.5, 13, afford ? '#ffdf5a' : '#ff6a5e', 'center', 3);
  } else otext(c, 'SOLD', 0, -18, 13, '#b9aab0', 'center', 3);
  c.restore();
}
function drawChest(c, ch, t) {
  const tier = ch.tier || 'treasure', gold = tier === 'boss', S = gold ? 1.15 : tier === 'room' ? 0.85 : 1;
  if (!ch.open && tier !== 'room') glow(c, ch.x, ch.y - 16, 60 * S, gold ? '#ffb52e' : '#ffdf5a', 0.45 + 0.1 * Math.sin(t * 4));
  c.save(); c.translate(ch.x, ch.y); c.scale(S, S);
  shadow(c, 0, 0, 30, 8);
  const lidA = ch.open ? -Math.min(1, ch.t * 5) * 1.9 : 0;
  if (!ch.open) { c.beginPath(); c.arc(0, -36, 16, Math.PI, 0); c.lineWidth = 7; c.strokeStyle = INK; c.stroke(); c.lineWidth = 3.5; c.strokeStyle = gold ? '#e3a91c' : '#b97a3d'; c.stroke(); }
  rr(c, -26, -30, 52, 30, 7); sfill(c, 0, -15, 30, gold ? '#ffd23d' : '#d39a5a', 3);
  c.save(); rr(c, -26, -30, 52, 30, 7); c.clip(); c.strokeStyle = 'rgba(110,60,20,0.45)'; c.lineWidth = 2;
  for (let i = -36; i < 30; i += 8) { c.beginPath(); c.moveTo(i, -30); c.lineTo(i + 10, 0); c.stroke(); c.beginPath(); c.moveTo(i + 10, -30); c.lineTo(i, 0); c.stroke(); }
  c.restore(); rr(c, -26, -30, 52, 30, 7); c.lineWidth = 3; c.strokeStyle = INK; c.stroke();
  c.beginPath(); c.moveTo(-18, -30); c.lineTo(-4, -30); c.lineTo(-12, -18); c.closePath(); fs(c, '#ef4b3f', 2);
  c.save(); c.translate(-26, -30); c.rotate(lidA); rr(c, 0, -10, 52, 12, 6); sfill(c, 26, -4, 26, gold ? '#e3a91c' : '#b97a3d', 3); c.restore();
  if (!ch.open) { const s = Math.sin((t * 1.3 % 1) * Math.PI); star(c, 20, -44, 7 * s, '#ffffff'); star(c, -22, -12, 4 * (1 - s), '#ffffff'); }
  c.restore();
}
function drawCloche(c, o, t) {
  c.save(); c.translate(o.x, o.y);
  shadow(c, 0, 0, 36, 9); ell(c, 0, -6, 38, 10); fs(c, '#f7f7f7');
  const lift = o.open ? 40 : Math.sin(t * 3) * 1.5;
  c.translate(0, -lift);
  c.beginPath(); c.moveTo(-31, -10); c.bezierCurveTo(-31, -50, 31, -50, 31, -10); c.closePath(); c.fillStyle = '#d9e1e8'; c.fill();
  c.save(); c.clip(); const gx = ((t * 0.6) % 1.6 - 0.3) * 70 - 35; c.fillStyle = 'rgba(255,255,255,0.75)';
  c.beginPath(); c.moveTo(gx, -52); c.lineTo(gx + 10, -52); c.lineTo(gx - 6, -8); c.lineTo(gx - 16, -8); c.fill(); c.restore();
  c.beginPath(); c.moveTo(-31, -10); c.bezierCurveTo(-31, -50, 31, -50, 31, -10); c.closePath(); c.lineWidth = 3; c.strokeStyle = INK; c.stroke();
  rr(c, -34, -13, 68, 6, 3); fs(c, '#b8c3ce', 2.5); circ(c, 0, -44, 5); fs(c, '#b8c3ce', 2.5);
  c.restore();
  if (!o.open) otext(c, "CHEF'S SPECIAL", o.x, o.y - 70 + Math.sin(t * 3) * 3, 16, '#ffdf5a', 'center', 4);
}
function drawHatch(c, h, t) {
  c.save(); c.translate(h.x, h.y);
  rr(c, -34, -26, 68, 52, 8); fs(c, '#ffc23d', 3);
  c.save(); rr(c, -34, -26, 68, 52, 8); c.clip(); c.fillStyle = INK;
  for (let i = -80; i < 80; i += 16) { c.beginPath(); c.moveTo(i, -26); c.lineTo(i + 8, -26); c.lineTo(i + 8 + 52, 26); c.lineTo(i + 52, 26); c.closePath(); c.fill(); }
  c.restore();
  rr(c, -26, -18, 52, 36, 5); fs(c, '#15101a', 3);
  const k = (t * 1.5) % 1;
  c.globalAlpha = 1 - k; c.beginPath(); c.moveTo(-10, -8 + k * 10); c.lineTo(10, -8 + k * 10); c.lineTo(0, 4 + k * 10); c.closePath(); c.fillStyle = '#ffdf5a'; c.fill(); c.globalAlpha = 1;
  c.restore();
  otext(c, 'NEXT FLOOR', h.x, h.y - 44 + Math.sin(t * 3) * 3, 16, '#ffdf5a', 'center', 4);
}

/* ----- room background (cached per room) ----- */
function renderRoomBG(room, th) {
  const S = 2, w = RW * TILE, h = RH * TILE;
  const cv = document.createElement('canvas'); cv.width = w * S; cv.height = h * S;
  const c = cv.getContext('2d'); c.scale(S, S);
  const rnd = mulberry32((room.gx + 50) * 7919 + (room.gy + 50) * 104729 + th.key.length * 31);
  const at = (x, y) => (x < 0 || y < 0 || x >= RW || y >= RH) ? T_WALL : room.tiles[y * RW + x];
  const open = (x, y) => at(x, y) !== T_WALL;
  c.fillStyle = th.void; c.fillRect(0, 0, w, h);
  room.lights = [];
  for (let y = 0; y < RH; y++) for (let x = 0; x < RW; x++) if (open(x, y)) floorTile(c, x, y, th, rnd, room.lights);
  for (let i = 0; i < 2600; i++) { c.fillStyle = rnd() < 0.5 ? 'rgba(40,10,40,0.05)' : 'rgba(255,255,255,0.07)'; c.fillRect(rnd() * w, rnd() * h, 2, 2); }
  const lg = c.createRadialGradient(w / 2, h / 2, h * 0.2, w / 2, h / 2, w * 0.62);
  lg.addColorStop(0, 'rgba(255,240,220,0.08)'); lg.addColorStop(1, 'rgba(30,10,30,0.18)'); c.fillStyle = lg; c.fillRect(0, 0, w, h);
  for (let y = 0; y < RH; y++) for (let x = 0; x < RW; x++) if (at(x, y) === T_DOOR) { c.fillStyle = 'rgba(43,29,46,0.16)'; c.fillRect(x * TILE + 4, y * TILE + 4, TILE - 8, TILE - 8); }
  if (room.type === 'start') {
    const cx = (CX + 0.5) * TILE, cy = (CY + 0.5) * TILE;
    c.save(); c.globalAlpha = 0.5; rr(c, cx - 150, cy - 86, 300, 172, 40); c.fillStyle = th.accent; c.fill();
    c.setLineDash([10, 8]); c.lineWidth = 4; c.strokeStyle = '#ffffff'; rr(c, cx - 138, cy - 74, 276, 148, 32); c.stroke(); c.setLineDash([]); c.restore();
  }
  if (room.type === 'shop') {
    c.save(); c.globalAlpha = 0.7;
    rr(c, 3.2 * TILE, (CY + 0.4) * TILE, 12.6 * TILE, 1.7 * TILE, 18); c.fillStyle = '#b8363a'; c.fill();
    c.setLineDash([10, 7]); c.lineWidth = 3; c.strokeStyle = '#ffc23d'; rr(c, 3.4 * TILE, (CY + 0.5) * TILE, 12.2 * TILE, 1.5 * TILE, 14); c.stroke(); c.setLineDash([]);
    c.restore();
  }
  if (room.type === 'boss') {
    const cx = (CX + 0.5) * TILE, cy = (CY + 0.5) * TILE;
    c.save(); c.globalAlpha = 0.35; c.lineWidth = 10; c.strokeStyle = '#ef4b3f'; circ(c, cx, cy, 170); c.stroke();
    c.lineWidth = 4; circ(c, cx, cy, 140); c.stroke(); c.restore();
  }
  for (let y = 0; y < RH; y++) for (let x = 0; x < RW; x++) {
    if (!open(x, y)) continue;
    const px = x * TILE, py = y * TILE;
    if (at(x, y - 1) === T_WALL) { const g = c.createLinearGradient(0, py, 0, py + 18); g.addColorStop(0, 'rgba(20,5,20,0.34)'); g.addColorStop(1, 'rgba(20,5,20,0)'); c.fillStyle = g; c.fillRect(px, py, TILE, 18); }
    if (at(x - 1, y) === T_WALL) { const g = c.createLinearGradient(px, 0, px + 10, 0); g.addColorStop(0, 'rgba(20,5,20,0.25)'); g.addColorStop(1, 'rgba(20,5,20,0)'); c.fillStyle = g; c.fillRect(px, py, 10, TILE); }
  }
  for (let y = 0; y < RH; y++) for (let x = 0; x < RW; x++) if (at(x, y) === T_WALL) wallTile(c, x, y, th, rnd, open(x, y + 1), open(x, y - 1), open(x - 1, y), open(x + 1, y));
  for (let y = 0; y < RH; y++) for (let x = 0; x < RW; x++) if (at(x, y) === T_COUNTER) counterTile(c, x, y, th, rnd);
  if (room.decals) for (const d of room.decals) drawDecal(c, d);
  room.bgc = c;
  // If the browser drops this canvas (graphics memory pressure or a GPU reset), redraw it on the next frame.
  const drop = () => { if (room.bg === cv) { room.bg = null; room.bgc = null; } };
  cv.addEventListener('contextlost', drop); cv.addEventListener('contextrestored', drop);
  return cv;
}
function drawDecal(c, d) {
  const rnd = mulberry32(d.seed), r = d.r;
  c.save(); c.globalAlpha = 0.75; c.fillStyle = d.color;
  for (let i = 0; i < 5; i++) { circ(c, d.x + (rnd() * 2 - 1) * r * 0.5, d.y + (rnd() * 2 - 1) * r * 0.35, r * (0.4 + rnd() * 0.35)); c.fill(); }
  for (let i = 0; i < 6; i++) { const a = rnd() * TAU, dd = r * (0.9 + rnd() * 0.8); circ(c, d.x + Math.cos(a) * dd, d.y + Math.sin(a) * dd * 0.7, 1.5 + rnd() * 2); c.fill(); }
  c.restore();
}
function floorTile(c, x, y, th, rnd, lights) {
  const px = x * TILE, py = y * TILE;
  if (th.key === 'diner') {
    c.fillStyle = (x + y) & 1 ? th.floorB : th.floorA; c.fillRect(px, py, TILE, TILE);
    c.fillStyle = 'rgba(255,255,255,0.14)'; c.fillRect(px + 3, py + 3, TILE - 6, 4);
  } else if (th.key === 'pantry') {
    c.fillStyle = th.floorA; c.fillRect(px, py, TILE, TILE);
    c.strokeStyle = th.floorB; c.lineWidth = 2; c.strokeRect(px + 1, py + 1, TILE - 2, TILE - 2);
    if (rnd() < 0.35) { const sx = px + rnd() * 36 + 6, sy = py + rnd() * 36 + 6; star(c, sx, sy, 4, 'rgba(255,255,255,0.9)'); }
    if (rnd() < 0.12) { c.strokeStyle = 'rgba(120,170,210,0.6)'; c.lineWidth = 1.5; c.beginPath(); c.moveTo(px + 8, py + 10); c.lineTo(px + 20, py + 22); c.lineTo(px + 18, py + 34); c.stroke(); }
  } else if (th.key === 'banquet') {
    // cream marble and wine-red tiles, gold seams, a gold diamond inlay every few corners
    const dark = (x + y) & 1;
    c.fillStyle = dark ? th.floorB : th.floorA; c.fillRect(px, py, TILE, TILE);
    if (!dark) {
      c.strokeStyle = 'rgba(160,125,105,0.32)'; c.lineWidth = 1.2; c.beginPath();
      const y0 = py + 6 + rnd() * (TILE - 12); c.moveTo(px, y0); c.quadraticCurveTo(px + TILE * 0.5, y0 + (rnd() - 0.5) * 30, px + TILE, y0 + (rnd() - 0.5) * 22); c.stroke();
    } else { c.fillStyle = 'rgba(255,255,255,0.07)'; c.fillRect(px + 3, py + 3, TILE - 6, 3); }
    c.strokeStyle = 'rgba(255,207,90,0.4)'; c.lineWidth = 1; c.strokeRect(px + 0.5, py + 0.5, TILE - 1, TILE - 1);
    if ((x + y * 3) % 4 === 0) { c.save(); c.translate(px, py); c.rotate(Math.PI / 4); c.fillStyle = '#ffcf5a'; c.fillRect(-4, -4, 8, 8); c.strokeStyle = INK; c.lineWidth = 1.5; c.strokeRect(-4, -4, 8, 8); c.restore(); }
  } else {
    c.fillStyle = (x + y) & 1 ? th.floorA : th.floorB; c.fillRect(px, py, TILE, TILE);
    c.strokeStyle = 'rgba(0,0,0,0.35)'; c.lineWidth = 2; c.strokeRect(px + 1, py + 1, TILE - 2, TILE - 2);
    if (rnd() < 0.14) {
      const g = c.createRadialGradient(px + 24, py + 24, 2, px + 24, py + 24, 30); g.addColorStop(0, 'rgba(255,140,40,0.6)'); g.addColorStop(1, 'rgba(255,140,40,0)');
      c.fillStyle = g; c.fillRect(px, py, TILE, TILE);
      if (lights) lights.push({ x: px + 24, y: py + 24, r: 90 });
      c.strokeStyle = 'rgba(20,10,10,0.85)'; c.lineWidth = 3;
      for (let i = 10; i < TILE - 4; i += 8) { c.beginPath(); c.moveTo(px + i, py + 8); c.lineTo(px + i, py + TILE - 8); c.stroke(); }
    }
  }
}
function wallTile(c, x, y, th, rnd, below, above, left, right) {
  const px = x * TILE, py = y * TILE;
  c.fillStyle = th.wallTop; c.fillRect(px, py, TILE, TILE);
  c.fillStyle = 'rgba(255,255,255,0.07)'; c.fillRect(px, py, TILE, 4);
  if (below) {
    const fh = 22, fy = py + TILE - fh;
    c.fillStyle = th.wallFront; c.fillRect(px, fy, TILE, fh);
    c.fillStyle = 'rgba(0,0,0,0.25)'; c.fillRect(px, py + TILE - 3, TILE, 3);
    decorFront(c, px, fy, fh, th, rnd);
    c.fillStyle = INK; c.fillRect(px, fy - 2, TILE, 2.5);
  }
  c.fillStyle = INK;
  if (above) c.fillRect(px, py, TILE, 2.5);
  if (left) c.fillRect(px, py, 2.5, TILE);
  if (right) c.fillRect(px + TILE - 2.5, py, 2.5, TILE);
}
function decorFront(c, px, fy, fh, th, rnd) {
  if (th.key === 'diner') {
    c.fillStyle = th.trim; c.fillRect(px, fy + 5, TILE, 4);
    c.fillStyle = 'rgba(0,0,0,0.18)'; c.fillRect(px, fy + 9, TILE, 1.5);
    if (rnd() < 0.16) { rr(c, px + 9, fy + 2, 30, 16, 3); fs(c, '#ffc23d', 2); c.font = '11px ' + FONT_D; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillStyle = INK; c.fillText('EAT', px + 24, fy + 10.5); }
  } else if (th.key === 'pantry') {
    c.fillStyle = '#c99b6b'; c.fillRect(px, fy + 15, TILE, 4);
    const jars = ['#ffb3c7', '#ffe08a', '#b9f0d8', '#ffc9a0'];
    for (let i = 0; i < 2; i++) if (rnd() < 0.7) { const jx = px + 6 + i * 22; rr(c, jx, fy + 3, 13, 12, 3); fs(c, jars[Math.floor(rnd() * 4)], 1.6); c.fillStyle = INK; c.fillRect(jx + 1, fy + 2, 11, 3); }
    c.fillStyle = 'rgba(255,255,255,0.85)'; for (let i = 0; i < 3; i++) { const dx = px + rnd() * 40 + 4; ell(c, dx, fy, 3, 3 + rnd() * 4); c.fill(); }
  } else if (th.key === 'banquet') {
    // velvet drapes with gold trim, and the odd candle sconce
    c.fillStyle = 'rgba(0,0,0,0.2)'; for (let i = 6; i < TILE; i += 12) c.fillRect(px + i, fy, 3, fh);
    c.fillStyle = th.trim; c.fillRect(px, fy + 2, TILE, 3); c.fillRect(px, fy + fh - 5, TILE, 2);
    if (rnd() < 0.22) {
      const sx = px + 24, g = c.createRadialGradient(sx, fy + 2, 1, sx, fy + 2, 22);
      g.addColorStop(0, 'rgba(255,210,120,0.55)'); g.addColorStop(1, 'rgba(255,210,120,0)'); c.fillStyle = g; c.fillRect(sx - 22, fy - 20, 44, 40);
      rr(c, sx - 3, fy + 5, 6, 10, 2); fs(c, '#fff4e0', 1.5);
      c.fillStyle = '#ffcf5a'; ell(c, sx, fy + 2, 2.5, 4.5); c.fill();
    }
  } else {
    c.strokeStyle = 'rgba(0,0,0,0.35)'; c.lineWidth = 1.5;
    c.beginPath(); c.moveTo(px, fy + 11); c.lineTo(px + TILE, fy + 11); c.moveTo(px + 12, fy); c.lineTo(px + 12, fy + 11); c.moveTo(px + 36, fy); c.lineTo(px + 36, fy + 11); c.moveTo(px + 24, fy + 11); c.lineTo(px + 24, fy + fh); c.stroke();
    if (rnd() < 0.16) { rr(c, px + 10, fy + 4, 28, 14, 3); fs(c, '#1a1010', 2); c.fillStyle = '#ff8a2a'; for (let i = 0; i < 3; i++) c.fillRect(px + 14 + i * 8, fy + 8, 4, 6); }
  }
}
function counterTile(c, x, y, th, rnd) {
  const px = x * TILE, py = y * TILE, cx = px + TILE / 2, cy = py + 16;
  shadow(c, cx, py + TILE - 2, 26, 6, 0.25);
  rr(c, px + 2, py + 4, TILE - 4, TILE - 6, 6); fs(c, th.cFront, 2.5);
  rr(c, px + 2, py + 2, TILE - 4, TILE - 18, 6); fs(c, th.cTop, 2.5);
  c.fillStyle = 'rgba(255,255,255,0.4)'; c.fillRect(px + 8, py + 6, TILE - 22, 3);
  const r = rnd();
  if (r < 0.28) { ell(c, cx, cy + 5, 12, 4); fs(c, '#7d8894', 2); rr(c, cx - 11, cy - 7, 22, 12, 4); fs(c, '#9aa6b3', 2); rr(c, cx - 15, cy - 4, 4, 3, 1); fs(c, '#555', 1.5); rr(c, cx + 11, cy - 4, 4, 3, 1); fs(c, '#555', 1.5); }
  else if (r < 0.52) { for (let i = 0; i < 3; i++) { ell(c, cx, cy + 4 - i * 3, 11, 4.5); fs(c, '#ffffff', 1.8); } }
  else if (r < 0.74) { rr(c, cx - 13, cy - 5, 26, 12, 3); fs(c, '#d9a066', 2); c.fillStyle = '#e4e9ef'; c.fillRect(cx - 8, cy - 1, 14, 3); c.fillStyle = INK; c.fillRect(cx + 6, cy - 1, 5, 3); }
}

/* ----- recipe card icons ----- */
function drawDish(c, id) {
  c.save(); c.translate(80, 70);
  shadow(c, 0, 30, 52, 9, 0.18);
  const steam = x => { c.lineWidth = 3; c.lineCap = 'round'; c.strokeStyle = 'rgba(43,29,46,0.35)'; c.beginPath(); c.moveTo(x, -24); c.bezierCurveTo(x - 7, -34, x + 7, -42, x, -54); c.stroke(); };
  const bowl = (col, liquid) => { c.beginPath(); c.moveTo(-46, -6); c.quadraticCurveTo(0, 62, 46, -6); c.closePath(); fs(c, col); ell(c, 0, -6, 46, 11); fs(c, liquid); };
  switch (id) {
    case 'chili':
      steam(-14); steam(12); bowl('#3d6fb6', '#b8361f');
      c.fillStyle = '#7a1f12'; [[-18, -6], [6, -8], [20, -4], [-4, -3]].forEach(([x, y]) => { ell(c, x, y, 4, 2.5); c.fill(); });
      c.save(); c.translate(-4, -16); c.rotate(-0.4); c.beginPath(); c.moveTo(-14, 0); c.quadraticCurveTo(0, 10, 16, 2); c.quadraticCurveTo(0, -4, -14, 0); fs(c, '#ef2b1f', 2.5); c.fillStyle = '#3fae4a'; c.fillRect(-18, -3, 6, 5); c.restore();
      break;
    case 'espresso':
      steam(-12); steam(0); steam(12); ell(c, 0, 24, 46, 9); fs(c, '#ffffff');
      c.beginPath(); c.arc(28, 4, 9, -1.3, 1.3); c.lineWidth = 7; c.strokeStyle = INK; c.stroke(); c.lineWidth = 3.5; c.strokeStyle = '#ffffff'; c.stroke();
      rr(c, -26, -16, 52, 40, 12); fs(c, '#ffffff'); ell(c, 0, -16, 26, 7); fs(c, '#5b3216', 2.5);
      otext(c, 'x3', 0, 6, 20, '#ef4b3f', 'center', 4); break;
    case 'soup':
      steam(-10); steam(14); bowl('#f7f7f7', '#f2c14e');
      c.strokeStyle = '#fff3c0'; c.lineWidth = 3; c.beginPath(); c.moveTo(-30, -6); c.bezierCurveTo(-20, -14, -10, 2, 0, -6); c.bezierCurveTo(10, -14, 20, 2, 30, -6); c.stroke();
      [[-16, -4, '#ff8a2a'], [14, -8, '#ff8a2a'], [2, -2, '#3fae4a']].forEach(([x, y, cc]) => { circ(c, x, y, 4); fs(c, cc, 1.8); }); break;
    case 'garlic':
      rr(c, -48, -12, 72, 32, 15); fs(c, '#c7863b'); rr(c, -44, -9, 64, 24, 12); fs(c, '#f1c27a', 0);
      c.fillStyle = '#3fae4a'; [[-30, -2], [-16, 4], [-4, -4], [8, 3], [-24, 8]].forEach(([x, y]) => { circ(c, x, y, 2.2); c.fill(); });
      ell(c, 32, 4, 18, 19); fs(c, '#fbf3e4'); c.beginPath(); c.moveTo(32, -15); c.lineTo(32, 22); c.moveTo(22, -8); c.quadraticCurveTo(26, 4, 22, 18); c.moveTo(42, -8); c.quadraticCurveTo(38, 4, 42, 18); c.lineWidth = 1.8; c.strokeStyle = 'rgba(43,29,46,0.4)'; c.stroke();
      c.beginPath(); c.moveTo(30, -15); c.quadraticCurveTo(32, -24, 36, -26); c.lineWidth = 3; c.strokeStyle = INK; c.stroke(); break;
    case 'pancakes':
      ell(c, 0, 24, 52, 10); fs(c, '#ffffff');
      for (const y of [14, 2, -10]) { rr(c, -40, y - 6, 80, 14, 7); fs(c, '#d8914a'); ell(c, 0, y - 6, 40, 7); fs(c, '#f2b56b', 2.5); }
      c.beginPath(); c.moveTo(-26, -16); c.quadraticCurveTo(-30, -4, -26, 4); c.quadraticCurveTo(-22, -4, -18, -14); c.closePath(); fs(c, '#a55a1a', 2);
      rr(c, -8, -24, 16, 10, 2); fs(c, '#ffe27a', 2.5); break;
    case 'sushi':
      rr(c, -54, 8, 108, 18, 5); fs(c, '#c98a4b');
      [[-32, '#ff8c69'], [0, '#7cc96b'], [32, '#ff8c69']].forEach(([x, cc]) => { circ(c, x, -6, 15); fs(c, '#1f3b2c'); circ(c, x, -6, 11); fs(c, '#fffaf0', 0); circ(c, x, -6, 5); fs(c, cc, 2); }); break;
    default: {
      c.strokeStyle = 'rgba(120,200,90,0.8)'; c.lineWidth = 3; c.lineCap = 'round';
      [-14, 4, 20].forEach(x => { c.beginPath(); c.moveTo(x, -24); c.bezierCurveTo(x - 8, -34, x + 8, -42, x, -54); c.stroke(); });
      rr(c, -46, -4, 92, 32, 10); fs(c, '#e9673c'); rr(c, -54, 2, 10, 8, 3); fs(c, '#e9673c', 2.5); rr(c, 44, 2, 10, 8, 3); fs(c, '#e9673c', 2.5);
      ell(c, 0, -6, 44, 12); fs(c, '#f08a5d'); circ(c, 0, -16, 5); fs(c, '#f08a5d', 2.5);
      otext(c, '?', 0, 12, 24, '#ffdf5a', 'center', 4);
    }
  }
  c.restore();
}
