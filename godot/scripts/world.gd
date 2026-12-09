class_name World
extends RefCounted
## Floors, rooms, tiles and grid collision (port of src/world.js).

const DIRS = {"N": Vector2i(0, -1), "S": Vector2i(0, 1), "E": Vector2i(1, 0), "W": Vector2i(-1, 0)}
const OPP = {"N": "S", "S": "N", "E": "W", "W": "E"}
## Rooms are joined by corridors CORR tiles long. Each room keeps its own coordinates; a corridor counts as floor
## from both ends, and the chef changes rooms halfway down it (game.check_exit), so there is no cut.
const CORR = 6

## From one room's origin to the next room's along the grid.
static func stride() -> Vector2:
	return Vector2(D.RW + CORR, D.RH + CORR) * D.TILE

class Room:
	var gx = 0
	var gy = 0
	var type = "combat"
	var doors = {}           # dir -> Room
	var tiles = PackedByteArray()
	var props = []           # {tx, ty, hp, kind, flash}
	var decals = []          # {x, y, r, col, seed}
	var seen = false
	var visited = false
	var cleared = false
	var locked = false
	var pending_lock = false
	var lock_t = 0.0
	var pickups = []
	var chest = null          # {x, y, open, t, tier}
	var hatch = null
	var npcs = []             # the lobby: the other chefs standing about (game.Player)
	var wave = 0
	var waves = 0
	var left = 0              # veggies still to come in this fight (game.lock_room, spawn_wave)
	var wave_t = 0.0
	var flow = PackedInt32Array()
	var idx = 0
	var vendor = null         # {x, y, say, say_t}
	var shop = null           # [{kind, id, price, x, y, sold}]
	var cloche = null         # {x, y, open, t}
	var ambush = false        # locked by a mimic in an already cleared room; opens when it's gone
	var secret = ""           # door direction still hidden behind a cracked wall ("" if none or already broken)
	var altar = null          # {x, y, pact, used}
	var challenge = null      # {x, y, kind, state: ready/running/won/lost, t, n, spawn}
	var slot = null           # shop slot machine {x, y, spin, reels}
	var stove = null          # exit rooms: {x, y, used} - cook one dish from the pantry
	var stations = []         # the lobby: {id, x, y} (D.STATIONS)
	var secret_hp = 0.0
	var lights = []           # grill grates: Vector2

	func at(x: int, y: int) -> int:
		if x < 0 or y < 0 or x >= D.RW or y >= D.RH: return D.T_FLOOR if hall(x, y) else D.T_WALL
		return tiles[y * D.RW + x]

	func solid(x: int, y: int) -> bool:
		if x < 0 or y < 0 or x >= D.RW or y >= D.RH: return not hall(x, y)
		var v = tiles[y * D.RW + x]
		if v == D.T_FLOOR: return false
		if v == D.T_DOOR: return locked
		return true

	## A tile outside the room on the floor of a corridor: 3 tiles wide, out of an open (not secret) doorway.
	func hall(x: int, y: int) -> bool:
		var d = ""
		if absi(y - D.CY) <= 1 and x >= D.RW and x < D.RW + World.CORR: d = "E"
		elif absi(y - D.CY) <= 1 and x < 0 and x >= -World.CORR: d = "W"
		elif absi(x - D.CX) <= 1 and y >= D.RH and y < D.RH + World.CORR: d = "S"
		elif absi(x - D.CX) <= 1 and y < 0 and y >= -World.CORR: d = "N"
		return d != "" and doors.has(d) and d != secret

## Which floor-tile variant a tile uses. On the grill, variant 1 is a glowing grate (vents erupt there).
static func floor_variant(theme_key: String, x: int, y: int, idx: int) -> int:
	var h = absi((x * 73856093) ^ (y * 19349663) ^ (idx * 83492791))
	if theme_key == "grill": return 1 if h % 7 == 0 else (0 if h % 2 == 0 else 2)
	return h % 3

## A floor of kitchen `fi`. Boss floors are bigger and end in the boss room; normal floors are small and end
## in an exit room with the hatch down. Every floor has a shop and a treasure room with a free chest.
static func make_floor(fi: int, rng: RandomNumberGenerator, boss_floor = true, opened = 99) -> Array:
	var want: int = D.MAX_FIGHTS + 4   # start, exit (or boss), treasure, shop and the fights (user: 4 at most)
	var map = {}
	var rooms: Array = []
	var add = func(gx: int, gy: int) -> Room:
		var r = Room.new(); r.gx = gx; r.gy = gy; r.idx = rooms.size()
		map[Vector2i(gx, gy)] = r; rooms.append(r); return r
	var start: Room = add.call(0, 0); start.type = "start"; start.cleared = true
	var guard = 0
	# first a corridor of D.EXIT_DIST rooms, so the exit (or the boss) is never closer than that to the start
	var tip: Room = start
	while rooms.size() <= D.EXIT_DIST and guard < 400:
		guard += 1
		var dk: String = DIRS.keys()[rng.randi_range(0, 3)]
		var n: Vector2i = Vector2i(tip.gx, tip.gy) + DIRS[dk]
		if map.has(n): continue
		var nr: Room = add.call(n.x, n.y)
		tip.doors[dk] = nr; nr.doors[OPP[dk]] = tip; tip = nr
	while rooms.size() < want and guard < 4000:
		guard += 1
		var base: Room = rooms[rng.randi_range(0, rooms.size() - 1)]
		if base == start: continue   # one way out of the start room: the chef lands and walks one way (user)
		var dk: String = DIRS.keys()[rng.randi_range(0, 3)]
		var n: Vector2i = Vector2i(base.gx, base.gy) + DIRS[dk]
		if map.has(n): continue
		var nb = 0
		for d in DIRS.values(): if map.has(n + d): nb += 1
		if nb > 1 and rng.randf() < 0.85: continue
		var nr: Room = add.call(n.x, n.y)
		base.doors[dk] = nr; nr.doors[OPP[dk]] = base
	# distance from start, farthest dead end becomes the boss room
	var dist = {start: 0}
	var q = [start]
	while q.size():
		var r: Room = q.pop_front()
		for d in r.doors:
			var o: Room = r.doors[d]
			if not dist.has(o): dist[o] = dist[r] + 1; q.append(o)
	var leaves = rooms.filter(func(r): return r != start and r.doors.size() == 1)
	leaves.sort_custom(func(a, b): return dist[a] > dist[b])
	var boss_room: Room = leaves[0] if leaves.size() > 0 else rooms[rooms.size() - 1]
	boss_room.type = "boss" if boss_floor else "exit"
	# the first room a chef walks into is always a fight: no shop or treasure right next to the start
	var side = leaves.slice(1).filter(func(r): return dist[r] >= 2)
	var tr = side[0] if side.size() > 0 else null
	if tr == null:
		for r in rooms: if r.type == "combat" and dist[r] >= 2: tr = r; break
	if tr: tr.type = "treasure"
	var sh = side[1] if side.size() > 1 else null
	if sh == null:
		for r in rooms:
			if r.type == "combat" and dist[r] >= 2 and r.doors.size() <= 2: sh = r; break
	if sh == null:
		for r in rooms:
			if r.type == "combat" and dist[r] >= 2: sh = r; break
	if sh: sh.type = "shop"
	# some floors hide a treasure room behind a cracked wall of an ordinary fight room
	if opened >= D.OPEN_AT.secret and rng.randf() < D.SECRET_CHANCE:
		var sr = _attach(rooms, map, rng, "secret")
		if sr != null:
			var back: String = sr.doors.keys()[0]
			var h: Room = sr.doors[back]
			h.secret = OPP[back]; h.secret_hp = D.SECRET_HP
	if opened >= D.OPEN_AT.altar and rng.randf() < D.ALTAR_CHANCE: _attach(rooms, map, rng, "altar")
	if opened >= D.OPEN_AT.challenge and rng.randf() < D.CHALLENGE_CHANCE: _attach(rooms, map, rng, "challenge")
	for r in rooms: build_room(r, rng)
	return rooms

## Hang one extra room of `type` off a random fight room, in a free grid cell; null if none fits.
static func _attach(rooms: Array, map: Dictionary, rng: RandomNumberGenerator, type: String) -> Room:
	var hosts = rooms.filter(func(r): return r.type == "combat")
	if hosts.is_empty(): return null
	for tries in 16:
		var h: Room = hosts[rng.randi_range(0, hosts.size() - 1)]
		var dk: String = DIRS.keys()[rng.randi_range(0, 3)]
		var n: Vector2i = Vector2i(h.gx, h.gy) + DIRS[dk]
		if map.has(n): continue
		var r = Room.new(); r.gx = n.x; r.gy = n.y; r.idx = rooms.size(); r.type = type
		map[n] = r; rooms.append(r)
		h.doors[dk] = r; r.doors[OPP[dk]] = h
		return r
	return null

## The three wall tiles a door in direction d opens.
static func door_tiles(d: String) -> Array:
	match d:
		"N": return [D.CX - 1, D.CX, D.CX + 1]
		"S": return [(D.RH - 1) * D.RW + D.CX - 1, (D.RH - 1) * D.RW + D.CX, (D.RH - 1) * D.RW + D.CX + 1]
		"W": return [(D.CY - 1) * D.RW, D.CY * D.RW, (D.CY + 1) * D.RW]
	return [(D.CY - 1) * D.RW + D.RW - 1, D.CY * D.RW + D.RW - 1, (D.CY + 1) * D.RW + D.RW - 1]

static func build_room(r: Room, rng: RandomNumberGenerator) -> void:
	var t = PackedByteArray(); t.resize(D.RW * D.RH)
	for y in D.RH:
		for x in D.RW:
			t[y * D.RW + x] = D.T_WALL if (x == 0 or y == 0 or x == D.RW - 1 or y == D.RH - 1) else D.T_FLOOR
	for d in r.doors:
		if d != r.secret:   # a secret door stays wall until it's broken
			for i in door_tiles(d): t[i] = D.T_DOOR
	r.tiles = t; r.props = []
	if r.type == "combat":
		var layouts = [
			[[4, 3], [5, 3], [13, 3], [14, 3], [4, 9], [5, 9], [13, 9], [14, 9]],
			[[8, 4], [9, 4], [10, 4], [8, 8], [9, 8], [10, 8]],
			[[5, 4], [5, 5], [13, 7], [13, 8], [9, 3], [9, 9]],
			[[6, 6], [7, 6], [11, 6], [12, 6], [9, 3], [9, 9]],
			[[4, 4], [14, 8], [14, 4], [4, 8]],
			[],
		]
		for p in layouts[rng.randi_range(0, layouts.size() - 1)]: r.tiles[p[1] * D.RW + p[0]] = D.T_COUNTER
		var n = rng.randi_range(3, 6)
		var i = 0
		var g = 0
		while i < n and g < 300:
			g += 1
			var x = rng.randi_range(2, D.RW - 3)
			var y = rng.randi_range(2, D.RH - 3)
			if r.tiles[y * D.RW + x] != D.T_FLOOR: continue
			if abs(x - D.CX) <= 1 or abs(y - D.CY) <= 1: continue
			r.tiles[y * D.RW + x] = D.T_PROP
			r.props.append({"tx": x, "ty": y, "hp": 3.0, "kind": "crate" if rng.randf() < 0.55 else "sack", "flash": 0.0})
			i += 1
	elif r.type == "boss":
		for p in [[3, 3], [15, 3], [3, 9], [15, 9]]: r.tiles[p[1] * D.RW + p[0]] = D.T_COUNTER
	elif r.type == "shop":
		# the snack machine fills a 3x2 block against the top wall
		var mx = 4 if r.doors.has("N") else D.CX
		for x in range(mx - 1, mx + 2):
			for y in range(1, 3): r.tiles[y * D.RW + x] = D.T_BLOCK
		r.vendor = {"x": (mx + 0.5) * D.TILE, "y": 3 * D.TILE, "say": "", "say_t": 0.0}
	if not connected(r):
		for k in r.tiles.size():
			if r.tiles[k] == D.T_COUNTER or r.tiles[k] == D.T_PROP: r.tiles[k] = D.T_FLOOR
		r.props = []

static func connected(r: Room) -> bool:
	var seen = PackedByteArray(); seen.resize(D.RW * D.RH)
	var q = [D.CY * D.RW + D.CX]; seen[q[0]] = 1
	var count = 1
	while q.size():
		var i: int = q.pop_back()
		var x = i % D.RW
		var y = i / D.RW
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = x + d.x
			var ny: int = y + d.y
			if nx < 0 or ny < 0 or nx >= D.RW or ny >= D.RH: continue
			var j = ny * D.RW + nx
			if seen[j] == 1 or (r.tiles[j] != D.T_FLOOR and r.tiles[j] != D.T_DOOR): continue
			seen[j] = 1; count += 1; q.append(j)
	var open = 0
	for v in r.tiles: if v == D.T_FLOOR or v == D.T_DOOR: open += 1
	return count == open

## The solid part of a crate's or sack's tile, in px from its top-left corner: they are drawn smaller than a tile
## and seen from above at an angle, so only their base blocks (a chef can tuck in behind one; it is drawn over them).
const PROP_FOOT = {"crate": Rect2(4, 20, 40, 28), "sack": Rect2(10, 26, 28, 20), "gas": Rect2(14, 24, 20, 24)}

## The solid rects (world px) a box of half-size rx x ry at p overlaps.
static func _solids(r: Room, p: Vector2, rx: float, ry: float) -> Array:
	var T = D.TILE
	var out = []
	for ty in range(int(floor((p.y - ry) / T)), int(floor((p.y + ry) / T)) + 1):
		for tx in range(int(floor((p.x - rx) / T)), int(floor((p.x + rx) / T)) + 1):
			if not r.solid(tx, ty): continue
			var s = Rect2(tx * T, ty * T, T, T)
			if r.at(tx, ty) == D.T_PROP:
				for pr in r.props:
					if pr.tx == tx and pr.ty == ty: s = Rect2(s.position + PROP_FOOT[pr.kind].position, PROP_FOOT[pr.kind].size); break
			if p.x + rx > s.position.x and p.x - rx < s.end.x and p.y + ry > s.position.y and p.y - ry < s.end.y: out.append(s)
	return out

## Axis-separated box-vs-obstacle movement. ry: the box's half-height when it differs from rad (a chef's feet are
## flatter than they are wide: D.FOOT_RY). Returns [new pos, whether something was hit].
static func move_box(r: Room, pos: Vector2, d: Vector2, rad: float, ry := -1.0) -> Array:
	if ry < 0: ry = rad
	var hit = false
	if d.x != 0.0:
		var x0 = pos.x
		pos.x += d.x
		for s in _solids(r, pos, rad, ry):   # anything reaching past the box's old leading edge stops it (or pushes it back out)
			if d.x > 0 and s.end.x > x0 + rad: pos.x = minf(pos.x, s.position.x - rad - 0.01); hit = true
			elif d.x < 0 and s.position.x < x0 - rad: pos.x = maxf(pos.x, s.end.x + rad + 0.01); hit = true
	if d.y != 0.0:
		var y0 = pos.y
		pos.y += d.y
		for s in _solids(r, pos, rad, ry):
			if d.y > 0 and s.end.y > y0 + ry: pos.y = minf(pos.y, s.position.y - ry - 0.01); hit = true
			elif d.y < 0 and s.position.y < y0 - ry: pos.y = maxf(pos.y, s.end.y + ry + 0.01); hit = true
	return [pos, hit]

static func box_free(r: Room, p: Vector2, rad: float, ry := -1.0) -> bool:
	return _solids(r, p, rad, rad if ry < 0 else ry).is_empty()

static func los(r: Room, a: Vector2, b: Vector2) -> bool:
	var n = int(ceil(a.distance_to(b) / 16.0))
	for i in range(1, n):
		var p = a.lerp(b, float(i) / n)
		if r.solid(int(floor(p.x / D.TILE)), int(floor(p.y / D.TILE))): return false
	return true

static func compute_flow(r: Room, p: Vector2) -> void:
	var n = D.RW * D.RH
	if r.flow.size() != n: r.flow.resize(n)
	r.flow.fill(-1)
	var sx = clampi(int(p.x / D.TILE), 0, D.RW - 1)
	var sy = clampi(int(p.y / D.TILE), 0, D.RH - 1)
	var q = [sy * D.RW + sx]; r.flow[q[0]] = 0
	var h = 0
	while h < q.size():
		var i: int = q[h]; h += 1
		var x = i % D.RW
		var y = i / D.RW
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = x + d.x
			var ny: int = y + d.y
			if nx < 0 or ny < 0 or nx >= D.RW or ny >= D.RH: continue
			var j = ny * D.RW + nx
			if r.flow[j] != -1 or r.solid(nx, ny): continue
			r.flow[j] = r.flow[i] + 1; q.append(j)

static func flow_dir(r: Room, p: Vector2):
	if r.flow.is_empty(): return null
	var tx = int(floor(p.x / D.TILE))
	var ty = int(floor(p.y / D.TILE))
	if tx < 0 or ty < 0 or tx >= D.RW or ty >= D.RH: return null
	var best = r.flow[ty * D.RW + tx]
	if best < 0: return null
	var bd = Vector2i.ZERO
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
		var nx: int = tx + d.x
		var ny: int = ty + d.y
		if r.solid(nx, ny): continue
		if d.x != 0 and d.y != 0 and (r.solid(tx + d.x, ty) or r.solid(tx, ty + d.y)): continue
		var v = r.flow[ny * D.RW + nx]
		if v >= 0 and v < best: best = v; bd = d
	if bd == Vector2i.ZERO: return null
	return (Vector2((tx + bd.x + 0.5) * D.TILE, (ty + bd.y + 0.5) * D.TILE) - p).angle()

static func random_floor_spot(r: Room, away: Vector2, min_d: float, rng: RandomNumberGenerator) -> Vector2:
	for g in 300:
		var tx = rng.randi_range(2, D.RW - 3)
		var ty = rng.randi_range(2, D.RH - 3)
		if r.tiles[ty * D.RW + tx] != D.T_FLOOR: continue
		var p = Vector2((tx + 0.5) * D.TILE, (ty + 0.5) * D.TILE)
		if p.distance_to(away) < min_d: continue
		return p
	return Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
