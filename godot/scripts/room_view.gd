extends Node2D
## Floor, walls, counters, wall shadows and splats of the current room, its corridors and the rooms next door.

const T = D.TILE
const INK = Color("#2b1d2e")
var game
var kid = false            # a child view drawing one room next door at its offset (Art.draw resets draw offsets)
var only: World.Room = null
var bg = false             # the child view behind everything that fills the void
var _kids = []
var _laid = []

## When the room changes, the child views move to the rooms next door.
func _process(_dt: float) -> void:
	if kid or game == null or game.room == null: return
	var r: World.Room = game.room
	if [r, r.secret] == _laid: return
	_laid = [r, r.secret]
	if _kids.is_empty():
		for i in 5:   # the void, then up to 4 rooms next door; all behind this room's own drawing
			var k = get_script().new(); k.kid = true; k.bg = i == 0; k.game = game; k.show_behind_parent = true; add_child(k)
			if i > 0: _kids.append(k)
		get_child(0).queue_redraw()
	get_child(0).queue_redraw()   # a new floor can mean a new kitchen colour
	var n = 0
	for d in r.doors:
		if d == r.secret: continue
		var k = _kids[n]; n += 1
		k.only = r.doors[d]; k.position = Vector2(World.DIRS[d]) * World.stride(); k.visible = true; k.queue_redraw()
	for i in range(n, _kids.size()): _kids[i].visible = false

func _vh(x: int, y: int, idx: int, m: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663) ^ (idx * 83492791)) % m

func _draw() -> void:
	if bg:
		var s = World.stride()
		draw_rect(Rect2(-s - Vector2(600, 600), Vector2(D.RW, D.RH) * T + 2 * s + Vector2(1200, 1200)), Color(game.theme.void))
		return
	if kid:
		if only: _room(only, game.theme, false)
		return
	if game.room: _room(game.room, game.theme, true)

## World tile of a room's tile: corridors and the floor checker line up seen from either room.
func _world(r: World.Room, x: int, y: int) -> Vector2i:
	return Vector2i(r.gx * (D.RW + World.CORR) + x, r.gy * (D.RH + World.CORR) + y)

func _room(r: World.Room, thd: Dictionary, halls: bool) -> void:
	var th: String = thd.key
	var open = func(x: int, y: int) -> bool: return r.at(x, y) != D.T_WALL
	for y in D.RH:
		for x in D.RW:
			if r.at(x, y) == D.T_WALL: continue
			var w = _world(r, x, y)
			Art.draw(self, "tile_%s_floor%d_%d" % [th, (w.x + w.y) & 1, World.floor_variant(th, x, y, r.idx)], Vector2(x * T, y * T))
	# doorways look worn
	for y in D.RH:
		for x in D.RW:
			if r.at(x, y) == D.T_DOOR: draw_rect(Rect2(x * T + 4, y * T + 4, T - 8, T - 8), Color(0.17, 0.11, 0.18, 0.16))
	if r.type == "start" or r.type == "lobby":
		var sb = Art.box()
		sb.bg_color = Color(Color(thd.accent), 0.45); sb.set_corner_radius_all(6); sb.border_color = Color(1, 1, 1, 0.6); sb.set_border_width_all(4)
		draw_style_box(sb, Rect2((D.CX + 0.5) * T - 150, (D.CY + 0.5) * T - 86, 300, 172))
	if r.type == "secret":   # a golden rug under the treasure
		var sb3 = Art.box()
		sb3.bg_color = Color(1.0, 0.85, 0.3, 0.2); sb3.set_corner_radius_all(6); sb3.border_color = Color(1, 0.87, 0.35, 0.6); sb3.set_border_width_all(4)
		draw_style_box(sb3, Rect2((D.CX + 0.5) * T - 120, (D.CY + 0.5) * T - 70, 240, 150))
	if r.type == "shop": _draw_market(thd)
	if r.type == "boss":
		var c = Vector2((D.CX + 0.5) * T, (D.CY + 0.5) * T)
		Px.arc(self, c, 170, 0, TAU, 64, Color(0.94, 0.29, 0.25, 0.35), 10)
		Px.arc(self, c, 140, 0, TAU, 64, Color(0.94, 0.29, 0.25, 0.35), 4)
	# soft shadows thrown by walls onto the floor
	for y in D.RH:
		for x in D.RW:
			if not open.call(x, y): continue
			var px = x * T
			var py = y * T
			if r.at(x, y - 1) == D.T_WALL:
				draw_polygon(PackedVector2Array([Vector2(px, py), Vector2(px + T, py), Vector2(px + T, py + 34), Vector2(px, py + 34)]), PackedColorArray([Color(0.08, 0.02, 0.08, 0.45), Color(0.08, 0.02, 0.08, 0.45), Color(0.08, 0.02, 0.08, 0), Color(0.08, 0.02, 0.08, 0)]))
			if r.at(x - 1, y) == D.T_WALL:
				draw_polygon(PackedVector2Array([Vector2(px, py), Vector2(px + 20, py), Vector2(px + 20, py + T), Vector2(px, py + T)]), PackedColorArray([Color(0.08, 0.02, 0.08, 0.34), Color(0.08, 0.02, 0.08, 0), Color(0.08, 0.02, 0.08, 0), Color(0.08, 0.02, 0.08, 0.34)]))
			if r.at(x + 1, y) == D.T_WALL:
				draw_polygon(PackedVector2Array([Vector2(px + T - 14, py), Vector2(px + T, py), Vector2(px + T, py + T), Vector2(px + T - 14, py + T)]), PackedColorArray([Color(0.08, 0.02, 0.08, 0), Color(0.08, 0.02, 0.08, 0.26), Color(0.08, 0.02, 0.08, 0.26), Color(0.08, 0.02, 0.08, 0)]))
	_draw_decals(r)
	for y in D.RH:
		for x in D.RW:
			if r.at(x, y) == D.T_WALL: _wall(r, x, y, th, _vh(x, y, r.idx, 4))
	if r.secret != "" and r.tiles[World.door_tiles(r.secret)[0]] == D.T_WALL: _draw_cracks(r)   # over the wall tiles
	for pass_n in 2:   # counters: first a cast shadow down-right and a dark edge 1 art px out, then the counters over them
		for y in D.RH:
			for x in D.RW:
				if r.at(x, y) != D.T_COUNTER: continue
				var key = "tile_%s_counter_%d" % [th, _vh(x, y, r.idx, 4)]
				if pass_n == 1:
					Art.draw(self, key, Vector2(x * T, y * T), 0, false, 0, Vector2.ONE, Color(1.45, 1.45, 1.45) if th == "grill" else Color.WHITE)   # the grill's dark steel lost in its dark floor
					continue
				draw_rect(Rect2(x * T + 6, y * T + 10, T, T), Color(0.1, 0.04, 0.12, 0.4))
				for o in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]: Art.draw(self, key, Vector2(x * T, y * T) + o, 0, false, 0, Vector2.ONE, Color(0.17, 0.11, 0.18))
	if halls:
		for d in r.doors:
			if d != r.secret: _hall(r, d, th)

## Walls are blocks a tile high seen from above at an angle: the top sits one tile up, and the wall's face shows
## below it wherever the tile in front (south) is open or empty. A wall with open floor right behind it (the near,
## south side of a room or corridor) is cut down to the floor, so it never hides a chef.
func _wall(r: World.Room, x: int, y: int, th: String, v: int) -> void:
	var p = Vector2(x, y) * T
	var top = "tile_%s_wall" % th
	if r.at(x, y - 1) != D.T_WALL:
		Art.draw(self, top, p)
		draw_rect(Rect2(p.x, p.y, T, 2.5), INK)
		if r.at(x - 1, y) != D.T_WALL: draw_rect(Rect2(p.x, p.y, 2.5, T), INK)
		if r.at(x + 1, y) != D.T_WALL: draw_rect(Rect2(p.x + T - 2.5, p.y, 2.5, T), INK)
		return
	if r.at(x, y + 1) != D.T_WALL: Art.draw(self, "tile_%s_wallfront_%d" % [th, v], p)
	elif not _raised(r, x, y + 1): Art.draw(self, "tile_%s_wallface" % th, p)   # the end of a wall run
	var q = p - Vector2(0, T)
	Art.draw(self, top, q)
	if not _raised(r, x, y - 1): draw_rect(Rect2(q.x, q.y, T, 2.5), INK)
	if not _raised(r, x - 1, y): draw_rect(Rect2(q.x, q.y, 2.5, T), INK)
	if not _raised(r, x + 1, y): draw_rect(Rect2(q.x + T - 2.5, q.y, 2.5, T), INK)
	if not _raised(r, x, y + 1): draw_rect(Rect2(q.x, q.y + T - 4, T, 4), Color(1, 1, 1, 0.16))   # a lit edge over the face

func _raised(r: World.Room, x: int, y: int) -> bool:
	return r.at(x, y) == D.T_WALL and r.at(x, y - 1) == D.T_WALL and _real(r, x, y)

## A wall of the room or of a corridor's walls (one tile past its far end too), not the empty void.
func _real(r: World.Room, x: int, y: int) -> bool:
	if x >= 0 and y >= 0 and x < D.RW and y < D.RH: return true
	for d in r.doors:
		if d == r.secret: continue
		match d:
			"E": if x >= D.RW and x <= D.RW + World.CORR and absi(y - D.CY) <= 2: return true
			"W": if x < 0 and x >= -World.CORR - 1 and absi(y - D.CY) <= 2: return true
			"S": if y >= D.RH and y <= D.RH + World.CORR and absi(x - D.CX) <= 2: return true
			"N": if y < 0 and y >= -World.CORR - 1 and absi(x - D.CX) <= 2: return true
	return false

## The corridor out of door d: 3 floor tiles between two walls, up to the next room's door.
func _hall(r: World.Room, d: String, th: String) -> void:
	var across = d == "N" or d == "S"
	for k in World.CORR:
		for s in range(-2, 3):
			var c: Vector2i
			match d:
				"E": c = Vector2i(D.RW + k, D.CY + s)
				"W": c = Vector2i(-1 - k, D.CY + s)
				"S": c = Vector2i(D.CX + s, D.RH + k)
				_: c = Vector2i(D.CX + s, -1 - k)
			var p = Vector2(c) * T
			var w = _world(r, c.x, c.y)
			if absi(s) <= 1:
				Art.draw(self, "tile_%s_floor%d_%d" % [th, (w.x + w.y) & 1, World.floor_variant(th, w.x, w.y, 0)], p)
				if s == -1 and not across: draw_polygon(PackedVector2Array([p, p + Vector2(T, 0), p + Vector2(T, 34), p + Vector2(0, 34)]), PackedColorArray([Color(0.08, 0.02, 0.08, 0.45), Color(0.08, 0.02, 0.08, 0.45), Color(0.08, 0.02, 0.08, 0), Color(0.08, 0.02, 0.08, 0)]))
				if s == -1 and across: draw_polygon(PackedVector2Array([p, p + Vector2(20, 0), p + Vector2(20, T), p + Vector2(0, T)]), PackedColorArray([Color(0.08, 0.02, 0.08, 0.34), Color(0.08, 0.02, 0.08, 0), Color(0.08, 0.02, 0.08, 0), Color(0.08, 0.02, 0.08, 0.34)]))
				if s == 1 and across: draw_polygon(PackedVector2Array([p + Vector2(T - 14, 0), p + Vector2(T, 0), p + Vector2(T, T), p + Vector2(T - 14, T)]), PackedColorArray([Color(0.08, 0.02, 0.08, 0), Color(0.08, 0.02, 0.08, 0.26), Color(0.08, 0.02, 0.08, 0.26), Color(0.08, 0.02, 0.08, 0)]))
	for k in World.CORR:   # the walls after all the floor, so raised tops stand over it
		for s in [-2, 2]:
			var c: Vector2i
			match d:
				"E": c = Vector2i(D.RW + k, D.CY + s)
				"W": c = Vector2i(-1 - k, D.CY + s)
				"S": c = Vector2i(D.CX + s, D.RH + k)
				_: c = Vector2i(D.CX + s, -1 - k)
			var w = _world(r, c.x, c.y)
			_wall(r, c.x, c.y, th, _vh(w.x, w.y, 0, 4))

func _shadow(p: Vector2, rx: float, ry: float, a: float) -> void:
	Px.ellipse(self, p, rx, ry, Color(0.1, 0.04, 0.12, a))

## A cracked stretch of wall where a secret door hides; more cracks as it takes damage.
func _draw_cracks(r: World.Room) -> void:
	var dmg = 1.0 - clampf(r.secret_hp / D.SECRET_HP, 0.0, 1.0) if r.secret_hp > 0 else 0.0
	var ink = Color(0.16, 0.1, 0.12, 0.85)
	var rng = RandomNumberGenerator.new(); rng.seed = r.idx * 7 + 3   # the same cracks every redraw
	for i in World.door_tiles(r.secret):
		var c = Vector2((i % D.RW + 0.5) * T, (i / D.RW + 0.5) * T - (T if r.secret == "E" or r.secret == "W" else 0.0))
		for n in 2 + int(dmg * 4):
			var p = c + Vector2(rng.randf_range(-T * 0.35, T * 0.35), rng.randf_range(-T * 0.35, T * 0.35))
			var pts = PackedVector2Array([p])
			for s in 3:
				p += Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(6, 12); pts.append(p)
			draw_polyline(pts, Color(1, 0.93, 0.8, 0.45), 4.0 + dmg * 1.5)   # a pale edge so it reads on dark walls
			draw_polyline(pts, ink, 2.0 + dmg * 1.5)

## The shop's market stall: a red carpet with a gold border, a wooden counter behind the wares, and a striped
## awning on two posts with a string of lights and a sign.
func _draw_market(thd: Dictionary) -> void:
	var x0 = 2.3 * T
	var x1 = 16.7 * T
	var ink = Color("#1b1420")
	# carpet
	var cy0 = (D.CY - 0.2) * T
	var cy1 = (D.CY + 2.6) * T
	draw_rect(Rect2(x0, cy0, x1 - x0, cy1 - cy0), Color("#7a2230"))
	draw_rect(Rect2(x0 + 6, cy0 + 6, x1 - x0 - 12, cy1 - cy0 - 12), Color("#e8b84a"), false, 4.0)
	var i = 0
	for x in range(int(x0 + 18), int(x1 - 18), 16):   # a row of gold diamonds along the inner border
		for y in [cy0 + 18, cy1 - 18]:
			draw_colored_polygon(PackedVector2Array([Vector2(x, y - 4), Vector2(x + 4, y), Vector2(x, y + 4), Vector2(x - 4, y)]), Color("#c8963a") if i % 2 else Color("#e8b84a"))
		i += 1
	# counter (the wares stand in front of it)
	var ky = (D.CY - 0.1) * T
	draw_rect(Rect2(x0 + 8, ky, x1 - x0 - 16, 0.5 * T), Color("#9a6a3a"))
	draw_rect(Rect2(x0 + 8, ky, x1 - x0 - 16, 6), Color("#c8925a"))
	draw_rect(Rect2(x0 + 8, ky + 0.5 * T - 5, x1 - x0 - 16, 5), Color("#6a4424"))
	for x in range(int(x0 + 60), int(x1 - 20), 84): draw_rect(Rect2(x, ky + 8, 3, 0.5 * T - 14), Color("#7a5030"))
	draw_rect(Rect2(x0 + 8, ky, x1 - x0 - 16, 0.5 * T), ink, false, 3.0)
	# posts and awning
	var ay = (D.CY - 1.6) * T
	for px in [x0 + 14, x1 - 24]:
		draw_rect(Rect2(px, ay, 10, ky - ay + 4), Color("#6a4424")); draw_rect(Rect2(px, ay, 10, ky - ay + 4), ink, false, 2.0)
	var stripe = 0.6 * T
	var n = int(ceil((x1 - x0) / stripe))
	var ah = 0.75 * T
	for k in n:
		var sx = x0 + k * stripe
		var w = minf(stripe, x1 - sx)
		var c = Color("#e0402f") if k % 2 == 0 else Color("#fff3dc")
		draw_rect(Rect2(sx, ay, w, ah), c)
		Px.circle(self, Vector2(sx + w / 2, ay + ah), w / 2, c)   # scalloped edge
		Px.arc(self, Vector2(sx + w / 2, ay + ah), w / 2, 0, PI, 10, ink, 2)
	draw_rect(Rect2(x0, ay, x1 - x0, ah), ink, false, 3.0)
	draw_rect(Rect2(x0, ay - 8, x1 - x0, 10), Color("#c8302a")); draw_rect(Rect2(x0, ay - 8, x1 - x0, 10), ink, false, 2.0)
	var cols = [Color("#ffdf5a"), Color("#6cd0ff"), Color("#ff7ab0"), Color("#8fe06a")]
	for k in n:   # a string of lights under the scallops
		var lp = Vector2(x0 + (k + 0.5) * stripe, ay + ah + stripe / 2 + 6)
		Px.circle(self, lp, 4.5, ink); Px.circle(self, lp, 3, cols[k % cols.size()])
	# sign
	var sw = 150.0
	var sx0 = (x0 + x1) / 2 - sw / 2
	draw_rect(Rect2(sx0, ay - 40, sw, 34), Color("#3a2418")); draw_rect(Rect2(sx0, ay - 40, sw, 34), Color("#e8b84a"), false, 3.0)
	var f = Art.font_outlined
	var fs = Art.fs(22)
	var tw = f.get_string_size("SHOP", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, Vector2((x0 + x1) / 2 - tw / 2, ay - 15), "SHOP", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#ffdf5a"))

func _draw_decals(r: World.Room) -> void:
	var g = RandomNumberGenerator.new()
	for d in r.decals:
		g.seed = d.seed
		var c: Color = d.col
		c.a *= 0.75
		var rr: float = d.r
		for i in 5: Px.circle(self, Vector2(d.x + (g.randf() * 2 - 1) * rr * 0.5, d.y + (g.randf() * 2 - 1) * rr * 0.35), rr * (0.4 + g.randf() * 0.35), c)
		for i in 6:
			var a = g.randf() * TAU
			var dd = rr * (0.9 + g.randf() * 0.8)
			Px.circle(self, Vector2(d.x + cos(a) * dd, d.y + sin(a) * dd * 0.7), 1.5 + g.randf() * 2, c)
