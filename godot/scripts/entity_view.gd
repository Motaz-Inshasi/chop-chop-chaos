extends Node2D
## Chefs, veggies, the boss, props, pickups and chests, drawn back-to-front.

const T = D.TILE
const INK = Color("#2b1d2e")
const FLASH = Color(3.2, 3.2, 3.2)   # HDR white: a hit makes sprites blaze (and bloom)
const TIMED = {"tomato_wind": 0.5, "onion_cry": 0.5, "egg_fuse": 0.7, "sausage_wind": 0.45}
const CROWN_Y = {"tomato": 2.3, "onion": 3.3, "egg": 2.5, "sausage": 1.9}
var game
var font: Font

func _ready() -> void:
	font = ThemeDB.fallback_font

func shadow(p: Vector2, rx: float, ry: float, a = 0.22) -> void:
	draw_set_transform(p, 0, Vector2(1, ry / maxf(rx, 0.1)))
	draw_circle(Vector2.ZERO, rx, Color(0.1, 0.04, 0.12, a))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func text(p: Vector2, s: String, size: int, col: Color, outline = 4) -> void:
	var w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at = p + Vector2(-w / 2, size * 0.35)
	draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline * 2, INK)
	draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _draw() -> void:
	var g = game
	var r: World.Room = g.room
	if r == null or g.me == null: return
	_draw_doors(r)
	if r.hatch: _draw_hatch(r.hatch)
	var list = []
	for pr in r.props: list.append([(pr.ty + 1) * T - 4, 0, pr])
	for k in r.pickups: list.append([k.pos.y, 1, k])
	if r.chest: list.append([r.chest.y, 2, r.chest])
	for e in g.enemies: list.append([e.pos.y, 3, e])
	for p in g.players: list.append([p.pos.y, 4, p])
	if g.boss and not g.boss.dead: list.append([g.boss.pos.y, 5, g.boss])
	list.sort_custom(func(a, b): return a[0] < b[0])
	for it in list:
		match it[1]:
			0: _draw_prop(it[2])
			1: _draw_pickup(it[2])
			2: _draw_chest(it[2])
			3: _draw_enemy(it[2])
			4: _draw_chef(it[2])
			5: _draw_boss(it[2])
	_draw_telegraphs()

func _draw_prop(pr: Dictionary) -> void:
	var p = Vector2((pr.tx + 0.5) * T, (pr.ty + 1) * T)
	shadow(p + Vector2(0, -3), 22, 6)
	var sh = randf_range(-1.5, 1.5) if pr.flash > 0 else 0.0
	Art.draw(self, "prop_" + pr.kind, p + Vector2(sh, 0), 0, false, 0, Vector2.ONE, FLASH if pr.flash > 0 else Color.WHITE)

func _draw_pickup(k: Dictionary) -> void:
	var t: float = game.t
	var p: Vector2 = k.pos
	if k.type == "coin":
		shadow(p, 7, 3)
		Art.draw(self, "coin", p + Vector2(0, -8 - k.z), int((t * 12 + k.seed * 3)) % 8)
	elif k.type == "heart":
		shadow(p, 7, 3)
		var s = 1.0 + sin(t * 6) * 0.08
		Art.draw(self, "heart", p + Vector2(0, -8 - k.z), 0, false, 0, Vector2(s, s))
	elif k.type == "weapon":
		var d: Dictionary = D.WEAPONS[k.id]
		var rc: Color = D.RARITY[d.tier].col
		var bob = sin(t * 3 + p.x) * 4
		shadow(p, 16, 5)
		var base = p + Vector2(0, -8 - k.z - bob)
		if d.tier >= 2:
			var bw = 10.0 + d.tier * 4
			var a = 0.3 + 0.1 * sin(t * 4)
			draw_polygon(PackedVector2Array([base + Vector2(-bw / 2, -150), base + Vector2(bw / 2, -150), base + Vector2(bw / 2, 0), base + Vector2(-bw / 2, 0)]), PackedColorArray([Color(rc, 0), Color(rc, 0), Color(rc, a), Color(rc, a)]))
		var wp = base + Vector2(0, -10) + Vector2(-14, 0).rotated(-0.35)
		Art.draw(self, "weapon_" + k.id, wp, 0, false, -0.35, Vector2(1.2, 1.2))
		text(base + Vector2(0, -46), d.name, 13, rc)

func _draw_chest(ch: Dictionary) -> void:
	var p = Vector2(ch.x, ch.y)
	shadow(p, 30 * (0.85 if ch.tier == "room" else 1.0), 8)
	if ch.open: Art.draw(self, "chest_%s_open" % ch.tier, p, mini(5, int(ch.t * 30)))
	else: Art.draw(self, "chest_" + ch.tier, p)

func _draw_hatch(h: Dictionary) -> void:
	var p = Vector2(h.x, h.y)
	var k = clampf(h.t / 0.4, 0, 1)
	draw_set_transform(p, 0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 34 * k, Color("#1a0f1c"))
	draw_arc(Vector2.ZERO, 34 * k, 0, TAU, 40, Color("#ffcf5a"), 5)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if k >= 1: text(p + Vector2(0, -40 + sin(game.t * 4) * 4), "NEXT FLOOR", 14, Color("#ffdf5a"))

func _draw_enemy(e) -> void:
	var t: float = game.t
	shadow(e.pos, e.r, e.r * 0.35)
	var anim = "idle"
	if e.state != "spawn" and e.state != "idle" and Art.has("enemy_%s_%s" % [e.type, e.state]): anim = e.state
	var key = "enemy_%s_%s" % [e.type, anim]
	var fi = 0
	var tk: String = e.type + "_" + anim
	if TIMED.has(tk): fi = int((1.0 - clampf(e.st / TIMED[tk], 0, 1)) * (Art.frames(key) - 1))
	else: fi = Art.frame_at(key, e.t)
	var sc = Vector2.ONE * (1.2 if e.elite else 1.0)
	if e.hit_t > 0: var hk: float = e.hit_t / 0.12; sc *= Vector2(1 + hk * 0.22, 1 - hk * 0.16)
	if e.pop_t > 0:
		var x: float = 1.0 - e.pop_t / 0.3
		var c1 = 1.70158
		var ob = 1 + (c1 + 1) * pow(x - 1, 3) + c1 * pow(x - 1, 2)
		sc *= 0.4 + 0.6 * ob
	var mod = FLASH if e.flash > 0 else Color.WHITE
	if e.state == "spawn":
		var k: float = 1.0 - e.st / 0.7
		draw_set_transform(e.pos, 0, Vector2(1, 0.32))
		draw_arc(Vector2.ZERO, e.r * (1.6 - k * 0.6), 0, TAU, 32, Color(1, 1, 1, 0.4 + 0.4 * sin(t * 20)), 3)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		mod.a = clampf(k, 0, 1)
	var flip: bool = cos(e.dir) < 0 if e.type == "sausage" else e.look.x < 0
	Art.draw(self, key, e.pos, fi, flip, 0, sc, mod)
	if e.elite and e.state != "spawn": Art.draw(self, "crown", e.pos + Vector2(0, -e.base_r * CROWN_Y.get(e.type, 2.4) * 1.2 - 4 + sin(t * 4) * 1.5))
	if (e.type == "tomato" and e.state == "wind") or (e.type == "egg" and e.state == "fuse"):
		text(e.pos + Vector2(0, -e.r * 3.0), "!", 22, Color("#ffdf5a") if e.type == "tomato" else Color("#ff5a3c"), 5)

func _draw_chef(p) -> void:
	var g = game
	var pre: String = "chef_%s_" % p.ch
	var bob = 0.0
	var key = pre + "idle"
	var fi = 0
	var rot = 0.0
	if p.dead:
		key = pre + "ko"; rot = -p.facing * PI / 2 * minf(1, p.ko_t * 4)
	elif p.moving:
		key = pre + "walk"; fi = int(p.walk_t * 16 / TAU * 8) % 8; bob = absf(sin(p.walk_t * 16)) * 3.5
	elif p.blink_t < 0: key = pre + "blink"
	else: fi = Art.frame_at(key, g.t)
	shadow(p.pos, 17, 6)
	var mod = Color.WHITE
	if p.iframes > 0 and not p.dead and int(g.t * 20) % 2 == 0: mod.a = 0.45
	var aim_up: bool = sin(p.aim) < -0.25
	if aim_up and not p.dead: _draw_weapon(p, bob, mod)
	Art.draw(self, key, p.pos, fi, p.facing < 0, rot, Vector2.ONE, mod)
	if not aim_up and not p.dead: _draw_weapon(p, bob, mod)
	if g.players.size() > 1: _draw_tag(p)

func _draw_weapon(p, bob: float, mod: Color) -> void:
	var base: Vector2 = p.pos + Vector2(p.facing * 6, -17 - bob)
	var o: Vector2 = base + Vector2(6 - p.recoil, 0).rotated(p.aim)
	Art.draw(self, "weapon_" + p.weapons[p.wi], o, 0, false, p.aim, Vector2(1, -1 if cos(p.aim) < 0 else 1), mod)

func _draw_tag(p) -> void:
	var col = Color(D.CHARS[p.ch].col)
	if p.dead:
		var k = clampf(p.revive_t / 2.2, 0, 1)
		draw_arc(p.pos + Vector2(0, -64), 18, 0, TAU, 32, Color(0.11, 0.08, 0.13, 0.7), 5)
		if k > 0: draw_arc(p.pos + Vector2(0, -64), 18, -PI / 2, -PI / 2 + TAU * k, 32, Color("#8fdcc8"), 5)
		text(p.pos + Vector2(0, -92 + sin(game.t * 6) * 2), "REVIVING" if k > 0 else "HELP!", 14, Color("#8fdcc8") if k > 0 else Color("#ff6a5e"))
	elif p != game.me:
		text(p.pos + Vector2(0, -80), D.CHARS[p.ch].name.split(" ")[0].to_upper(), 12, col)

func _draw_boss(b: Dictionary) -> void:
	var t: float = game.t
	var zk = minf(1, b.z / 500.0)
	shadow(b.pos, b.r * 1.2 * (1 - zk * 0.6), b.r * 0.38 * (1 - zk * 0.6), 0.32 - zk * 0.15)
	var key = "boss_%s%s" % [b.kind, "_p2" if b.phase2 else ""]
	var p: Vector2 = b.pos - Vector2(0, b.z)
	if b.roar_t > 0: p += Vector2(sin(t * 70) * 3, cos(t * 55) * 2)
	var land: float = b.land_t / 0.25 if b.land_t > 0 else 0.0
	var roar: float = sin(minf(1, b.roar_t) * PI) * 0.12 if b.roar_t > 0 else 0.0
	Art.draw(self, key, p, Art.frame_at(key, b.t), false, 0, Vector2(1 + land * 0.2 + roar, 1 - land * 0.2 + roar * 0.6), FLASH if b.flash > 0 else Color.WHITE)

func _draw_doors(r: World.Room) -> void:
	if not r.locked: return
	var k = clampf(r.lock_t / 0.18, 0, 1)
	for d in ["N", "S", "E", "W"]:
		if not r.doors.has(d): continue
		var vert: bool = d == "N" or d == "S"
		var x0 = 0.0
		var y0 = 0.0
		if d == "N": x0 = (D.CX - 1) * T
		elif d == "S": x0 = (D.CX - 1) * T; y0 = (D.RH - 1) * T
		elif d == "W": y0 = (D.CY - 1) * T
		else: x0 = (D.RW - 1) * T; y0 = (D.CY - 1) * T
		var w = 3 * T if vert else T
		var h = T if vert else 3 * T
		draw_rect(Rect2(x0, y0, w, h), Color(0.94, 0.29, 0.25, 0.25 + sin(game.t * 6) * 0.1))
		for i in 7:
			var rect: Rect2
			if vert: rect = Rect2(x0 + (i + 0.5) * w / 7 - 4, y0 + 2, 8, (h - 4) * k)
			else: rect = Rect2(x0 + 2, y0 + (i + 0.5) * h / 7 - 4, (w - 4) * k, 8)
			draw_rect(rect, Color("#c9d2dc")); draw_rect(rect, INK, false, 2.0)

func _draw_telegraphs() -> void:
	var b = game.boss
	if b and not b.dead and b.atk == "slam" and b.sub == 1:
		var k = clampf(b.at / 0.75, 0, 1)
		draw_set_transform(Vector2(b.tx, b.ty), 0, Vector2(1, 0.35))
		draw_arc(Vector2.ZERO, b.r * 1.3, 0, TAU, 40, Color("#ff2a4a"), 4)
		draw_circle(Vector2.ZERO, b.r * 1.3 * k, Color(1, 0.16, 0.29, 0.25))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
