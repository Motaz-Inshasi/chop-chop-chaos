/* ---------- World: floors, rooms, tiles, collision ---------- */
const TILE = 48, RW = 19, RH = 13, CX = 9, CY = 6;
const T_FLOOR = 0, T_WALL = 1, T_COUNTER = 2, T_PROP = 3, T_DOOR = 4, T_BLOCK = 5;
const DIR = { N: [0, -1], S: [0, 1], E: [1, 0], W: [-1, 0] };
const OPP = { N: 'S', S: 'N', E: 'W', W: 'E' };

const THEMES = [
  { key: 'diner', name: 'The Greasy Spoon', song: 'diner', floorA: '#fbeedd', floorB: '#a9dccd', wallTop: '#d9474a', wallFront: '#a8303a', trim: '#e9eef3', void: '#26151d', accent: '#ffc23d', cTop: '#e6ebf0', cFront: '#9aa6b3', dust: '#ffffff', vig: 'rgba(70,20,30,0.42)', ice: false, amb: 0, shade: '#2a0f22' },
  { key: 'pantry', name: 'The Frozen Pantry', song: 'pantry', floorA: '#e6f2f8', floorB: '#c4dceb', wallTop: '#6b8bb5', wallFront: '#48668f', trim: '#f2fbff', void: '#121a2b', accent: '#9be7ff', cTop: '#f3fbff', cFront: '#9cc0d8', dust: '#ffffff', vig: 'rgba(20,40,90,0.42)', ice: true, amb: 0.16, shade: '#0a1836' },
  { key: 'grill', name: 'The Inferno Grill', song: 'grill', floorA: '#4a3a3b', floorB: '#3d2f31', wallTop: '#7b3628', wallFront: '#4f1f17', trim: '#ff9a3c', void: '#120909', accent: '#ff7a2f', cTop: '#5e5559', cFront: '#2f2a2d', dust: '#9b8a88', vig: 'rgba(90,15,0,0.5)', ice: false, amb: 0.5, shade: '#120303' },
  { key: 'banquet', name: 'The Grand Banquet', song: 'banquet', floorA: '#f4e8d2', floorB: '#7c2a3e', wallTop: '#5c2138', wallFront: '#3e1426', trim: '#ffcf5a', void: '#170a12', accent: '#ffcf5a', cTop: '#fffaf0', cFront: '#e6d8bf', dust: '#fff4e0', vig: 'rgba(60,10,30,0.46)', ice: false, amb: 0.24, shade: '#1c0714' },
];

function makeFloor(fi) {
  const want = [7, 9, 10, 11][fi] || 11;
  const map = new Map(); const key = (x, y) => x + ',' + y;
  const rooms = [];
  const add = (gx, gy) => { const r = { gx, gy, doors: {}, type: 'combat', cleared: false, visited: false, seen: false, pickups: [] }; map.set(key(gx, gy), r); rooms.push(r); return r; };
  const start = add(0, 0); start.type = 'start'; start.cleared = true;
  let guard = 0;
  while (rooms.length < want && guard++ < 4000) {
    const base = rooms[Math.floor(Math.random() * rooms.length)];
    const dk = pick(['N', 'S', 'E', 'W']); const [dx, dy] = DIR[dk];
    const nx = base.gx + dx, ny = base.gy + dy;
    if (map.has(key(nx, ny))) continue;
    let nb = 0;
    for (const d of Object.values(DIR)) if (map.has(key(nx + d[0], ny + d[1]))) nb++;
    if (nb > 1 && Math.random() < 0.85) continue;
    const nr = add(nx, ny); base.doors[dk] = nr; nr.doors[OPP[dk]] = base;
  }
  // distances from the start room
  const dist = new Map([[start, 0]]); const q = [start];
  while (q.length) { const r = q.shift(); for (const d in r.doors) { const n = r.doors[d]; if (!dist.has(n)) { dist.set(n, dist.get(r) + 1); q.push(n); } } }
  const leaves = rooms.filter(r => r !== start && Object.keys(r.doors).length === 1).sort((a, b) => dist.get(b) - dist.get(a));
  const bossRoom = leaves[0] || rooms[rooms.length - 1];
  bossRoom.type = 'boss';
  const tr = leaves[1] || rooms.find(r => r.type === 'combat');
  if (tr) tr.type = 'treasure';
  const sh = leaves[2] || rooms.find(r => r.type === 'combat' && Object.keys(r.doors).length <= 2) || rooms.find(r => r.type === 'combat');
  if (sh) sh.type = 'shop';
  for (const r of rooms) buildRoom(r);
  return { rooms, start, fi };
}

function buildRoom(r) {
  const t = new Uint8Array(RW * RH);
  for (let y = 0; y < RH; y++) for (let x = 0; x < RW; x++) t[y * RW + x] = (x === 0 || y === 0 || x === RW - 1 || y === RH - 1) ? T_WALL : T_FLOOR;
  const setT = (x, y, v) => { t[y * RW + x] = v; };
  if (r.doors.N) for (let x = CX - 1; x <= CX + 1; x++) setT(x, 0, T_DOOR);
  if (r.doors.S) for (let x = CX - 1; x <= CX + 1; x++) setT(x, RH - 1, T_DOOR);
  if (r.doors.W) for (let y = CY - 1; y <= CY + 1; y++) setT(0, y, T_DOOR);
  if (r.doors.E) for (let y = CY - 1; y <= CY + 1; y++) setT(RW - 1, y, T_DOOR);
  r.tiles = t; r.props = []; r.locked = false;
  if (r.type === 'combat') {
    const layouts = [
      [[4, 3], [5, 3], [13, 3], [14, 3], [4, 9], [5, 9], [13, 9], [14, 9]],
      [[8, 4], [9, 4], [10, 4], [8, 8], [9, 8], [10, 8]],
      [[5, 4], [5, 5], [13, 7], [13, 8], [9, 3], [9, 9]],
      [[6, 6], [7, 6], [11, 6], [12, 6], [9, 3], [9, 9]],
      [[4, 4], [14, 8], [14, 4], [4, 8]],
      [],
    ];
    for (const [x, y] of pick(layouts)) setT(x, y, T_COUNTER);
    const n = randi(3, 6);
    for (let i = 0, g = 0; i < n && g < 300; g++) {
      const x = randi(2, RW - 3), y = randi(2, RH - 3);
      if (t[y * RW + x] !== T_FLOOR) continue;
      if (Math.abs(x - CX) <= 1 || Math.abs(y - CY) <= 1) continue;
      setT(x, y, T_PROP); r.props.push({ tx: x, ty: y, hp: 3, kind: Math.random() < 0.55 ? 'crate' : 'sack', flash: 0 }); i++;
    }
  } else if (r.type === 'boss') {
    for (const [x, y] of [[3, 3], [15, 3], [3, 9], [15, 9]]) setT(x, y, T_COUNTER);
  } else if (r.type === 'shop') {
    const mx = r.doors.N ? 4 : CX;
    for (let x = mx - 1; x <= mx + 1; x++) for (let y = 1; y <= 2; y++) setT(x, y, T_BLOCK);
    r.vendor = { x: (mx + 0.5) * TILE, y: 3 * TILE, say: '', sayT: 0 };
  }
  if (!roomConnected(r)) { for (let i = 0; i < t.length; i++) if (t[i] === T_COUNTER || t[i] === T_PROP) t[i] = T_FLOOR; r.props = []; }
}

function roomConnected(r) {
  const t = r.tiles, seen = new Uint8Array(RW * RH);
  const q = [CY * RW + CX]; seen[q[0]] = 1; let count = 1;
  while (q.length) {
    const i = q.pop(), x = i % RW, y = (i / RW) | 0;
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const nx = x + dx, ny = y + dy;
      if (nx < 0 || ny < 0 || nx >= RW || ny >= RH) continue;
      const j = ny * RW + nx;
      if (seen[j] || (t[j] !== T_FLOOR && t[j] !== T_DOOR)) continue;
      seen[j] = 1; count++; q.push(j);
    }
  }
  let open = 0;
  for (let i = 0; i < t.length; i++) if (t[i] === T_FLOOR || t[i] === T_DOOR) open++;
  return count === open;
}

function solidAt(r, tx, ty) {
  if (tx < 0 || ty < 0 || tx >= RW || ty >= RH) return true;
  const v = r.tiles[ty * RW + tx];
  return v === T_FLOOR ? false : v === T_DOOR ? r.locked : true;
}

// Axis-separated box-vs-tile movement. Sets e.hitWall when blocked.
function moveBox(e, dx, dy, r) {
  const rad = e.cr || e.r;
  if (dx) {
    e.x += dx;
    const y0 = Math.floor((e.y - rad) / TILE), y1 = Math.floor((e.y + rad - 0.01) / TILE);
    if (dx > 0) { const tx = Math.floor((e.x + rad) / TILE); for (let ty = y0; ty <= y1; ty++) if (solidAt(r, tx, ty)) { e.x = tx * TILE - rad - 0.01; e.hitWall = true; break; } }
    else { const tx = Math.floor((e.x - rad) / TILE); for (let ty = y0; ty <= y1; ty++) if (solidAt(r, tx, ty)) { e.x = (tx + 1) * TILE + rad + 0.01; e.hitWall = true; break; } }
  }
  if (dy) {
    e.y += dy;
    const x0 = Math.floor((e.x - rad) / TILE), x1 = Math.floor((e.x + rad - 0.01) / TILE);
    if (dy > 0) { const ty = Math.floor((e.y + rad) / TILE); for (let tx = x0; tx <= x1; tx++) if (solidAt(r, tx, ty)) { e.y = ty * TILE - rad - 0.01; e.hitWall = true; break; } }
    else { const ty = Math.floor((e.y - rad) / TILE); for (let tx = x0; tx <= x1; tx++) if (solidAt(r, tx, ty)) { e.y = (ty + 1) * TILE + rad + 0.01; e.hitWall = true; break; } }
  }
}

function boxFree(r, x, y, rad) {
  const x0 = Math.floor((x - rad) / TILE), x1 = Math.floor((x + rad) / TILE), y0 = Math.floor((y - rad) / TILE), y1 = Math.floor((y + rad) / TILE);
  for (let ty = y0; ty <= y1; ty++) for (let tx = x0; tx <= x1; tx++) if (solidAt(r, tx, ty)) return false;
  return true;
}

function los(r, ax, ay, bx, by) {
  const d = Math.hypot(bx - ax, by - ay), n = Math.ceil(d / 16);
  for (let i = 1; i < n; i++) { const x = ax + (bx - ax) * i / n, y = ay + (by - ay) * i / n; if (solidAt(r, Math.floor(x / TILE), Math.floor(y / TILE))) return false; }
  return true;
}

function rayLen(r, x, y, a, max) {
  const dx = Math.cos(a) * 12, dy = Math.sin(a) * 12;
  let d = 0;
  while (d < max) { x += dx; y += dy; d += 12; if (solidAt(r, Math.floor(x / TILE), Math.floor(y / TILE))) break; }
  return d;
}

function computeFlow(r, px, py) {
  const n = RW * RH;
  if (!r.flow) r.flow = new Int16Array(n);
  r.flow.fill(-1);
  const sx = clamp(Math.floor(px / TILE), 0, RW - 1), sy = clamp(Math.floor(py / TILE), 0, RH - 1);
  const q = new Int16Array(n); let h = 0, tl = 0;
  q[tl++] = sy * RW + sx; r.flow[sy * RW + sx] = 0;
  while (h < tl) {
    const i = q[h++], x = i % RW, y = (i / RW) | 0, d = r.flow[i];
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const nx = x + dx, ny = y + dy;
      if (nx < 0 || ny < 0 || nx >= RW || ny >= RH) continue;
      const j = ny * RW + nx;
      if (r.flow[j] !== -1 || solidAt(r, nx, ny)) continue;
      r.flow[j] = d + 1; q[tl++] = j;
    }
  }
}

function flowDir(r, x, y) {
  if (!r.flow) return null;
  const tx = Math.floor(x / TILE), ty = Math.floor(y / TILE);
  if (tx < 0 || ty < 0 || tx >= RW || ty >= RH) return null;
  let best = r.flow[ty * RW + tx], bx = 0, by = 0;
  if (best < 0) return null;
  for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [1, -1], [-1, 1], [-1, -1]]) {
    const nx = tx + dx, ny = ty + dy;
    if (solidAt(r, nx, ny)) continue;
    if (dx && dy && (solidAt(r, tx + dx, ty) || solidAt(r, tx, ty + dy))) continue;
    const v = r.flow[ny * RW + nx];
    if (v >= 0 && v < best) { best = v; bx = dx; by = dy; }
  }
  if (!bx && !by) return null;
  return Math.atan2((ty + by + 0.5) * TILE - y, (tx + bx + 0.5) * TILE - x);
}

function randomFloorSpot(r, awayX, awayY, minD) {
  for (let g = 0; g < 300; g++) {
    const tx = randi(2, RW - 3), ty = randi(2, RH - 3);
    if (r.tiles[ty * RW + tx] !== T_FLOOR) continue;
    const x = (tx + 0.5) * TILE, y = (ty + 0.5) * TILE;
    if (dist2(x, y, awayX, awayY) < minD * minD) continue;
    return [x, y];
  }
  return [(CX + 0.5) * TILE, (CY + 0.5) * TILE];
}
