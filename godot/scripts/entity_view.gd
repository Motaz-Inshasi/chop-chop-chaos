extends Node2D
## Chefs, veggies, bosses, props, pickups, chests, the shop, the vendor, the dish cloche, Nonna's pot,
## floor hazards and ultimates, drawn back-to-front.

const T = D.TILE
const INK = Color("#2b1d2e")
const CREAM = Color("#fff4e0")
const FLASH = Color(1.4, 1.4, 1.4)   # a hit: the white silhouette a little brighter (3.2 made bosses under fire a glowing blob)
const EDGE = Color(0.17, 0.11, 0.18)   # obstacles' outer dark edge (a silhouette drawn 1 art px out)
## Each veggie's wind-up state: it shows a blinking "!" over its head (entity_view._draw_enemy)
const WARN = {"tomato": "wind", "egg": "fuse", "onion": "cry", "broccoli": "flex", "carrot": "aim", "cone": "wind", "burger": "hop",
	"sausage": "wind", "mimic": "crouch", "bubbly": "shake", "shrimp": "curl", "octopus": "squirt", "puffer": "puff",
	"garlic": "wind", "cob": "heat", "lobster": "raise"}
const CROWN_Y = {"garlic": 2.6, "cob": 3.4, "lobster": 1.7, "tomato": 2.3, "onion": 3.3, "broccoli": 2.9, "carrot": 3.4, "egg": 2.5, "sausage": 1.9, "cone": 3.2, "pea": 1.9, "peaMini": 2.3,
	"jalapeno": 3.3, "burger": 2.6, "mouse": 2.3, "bubbly": 3.9,
	"croissant": 2.1, "bagel": 2.1, "muffin": 2.7, "donut": 2.6, "nacho": 2.4, "bean": 2.1, "grape": 3.0, "banana": 4.4, "strawberry": 2.9, "watermelon": 2.6, "gummy": 2.7, "lollipop": 3.7, "mushroom": 2.7, "anchovy": 4.3, "lentil": 2.4, "naan": 1.8, "samosa": 2.6, "pakora": 2.1, "tofu": 2.4, "fishcake": 2.6, "dumpling": 2.4, "bao": 1.7, "springroll": 3.1, "fortune": 1.8, "cupcake": 3.1, "macaron": 2.2, "jelly": 2.4, "cauli": 2.4}   # the new ones from their sprite's height
var game
var font: Font
var rigs = {}   # live puppet animation state, by "p<pid>" / "e<uid>"

func _ready() -> void:
	font = ThemeDB.fallback_font

func shadow(p: Vector2, rx: float, ry: float, a = 0.22) -> void:
	ellipse(p, rx, ry, Color(0.1, 0.04, 0.12, a))

func ellipse(p: Vector2, rx: float, ry: float, col: Color) -> void:
	Px.ellipse(self, p, rx, ry, col)

func ellipse_ring(p: Vector2, rx: float, ry: float, col: Color, w: float, dashed = false) -> void:
	Px.ring(self, p, rx, ry, 0.0, TAU, col, w, TAU / 36.0 if dashed else 0.0)

func text(p: Vector2, s: String, size: int, col: Color, outline = 4) -> void:
	size = Art.fs(size)
	var w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at = p + Vector2(-w / 2, size * 0.35)
	draw_string(Art.font_outlined if outline > 0 else font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

var draw_us = 0.0   # smoothed time spent drawing, read by the --perf test

var decor_only = ""   # set: this view draws just that golden decor piece at its origin (the Golden Cloche's prize card)

func _draw() -> void:
	if decor_only != "":
		_draw_gold_decor({"id": decor_only, "x": 0.0, "y": 50.0 if decor_only == "chandelier" else 0.0}); return
	var t0 = Time.get_ticks_usec()
	_draw_all()
	draw_us = lerpf(draw_us, Time.get_ticks_usec() - t0, 0.05)

func _draw_all() -> void:
	var g = game
	var r: World.Room = g.room
	if r == null or g.me == null: return
	if r.type == "start" and g.abs_floor() == 0 and g.state == "play" and g.tut_step < 0: _draw_hints()   # not behind the menus
	for h in g.hazards: _draw_flame(h)
	for b in g.pbul:   # Sauce Circle Brush: every dab's dark edge first, so the red tops join into one line
		if b.key == "brush": ellipse(b.pos, b.r + 3, (b.r + 3) * 0.62, Color(0.55, 0.1, 0.08, 0.75 * minf(1.0, b.life / 0.6)))
	for b in g.pbul:   # Squid Ink Pistol puddles
		if b.kind == "puddle" and b.key == "meteor_puddle":   # Chili Meteor Shower: a glowing lava pool
			var k = minf(1.0, b.life / 0.4)
			ellipse(b.pos, b.r + 6, (b.r + 6) * 0.45, Color(0.85, 0.22, 0.08, 0.65 * k))
			ellipse(b.pos, b.r * 0.6, b.r * 0.27, Color(1.0, 0.62, 0.15, (0.55 + 0.2 * sin(game.t * 6 + b.pos.x)) * k))
		elif b.kind == "puddle" and b.key == "fusion_pool":   # Fusion Cuisine Wok: a glowing pool of fire, ice or lightning
			var k = minf(1.0, b.life / 0.6) * minf(1.0, b.age / 0.15)
			ellipse(b.pos, b.r, b.r * 0.45, Color(b.col, 0.32 * k))
			ellipse(b.pos, b.r * 0.62, b.r * 0.27, Color(b.col.lightened(0.3), (0.35 + 0.15 * sin(game.t * 7 + b.pos.x)) * k))
		elif b.kind == "puddle" and b.key == "brush":   # Sauce Circle Brush: a glossy red dab, drying out at the end
			var k = minf(1.0, b.life / 0.6)
			ellipse(b.pos, b.r, b.r * 0.55, Color(0.91, 0.27, 0.16, 0.9 * k))
			ellipse(b.pos + Vector2(-b.r * 0.35, -2), b.r * 0.3, b.r * 0.1, Color(1.0, 0.7, 0.55, 0.7 * k))
		elif b.kind == "puddle":
			var k = minf(1.0, b.life / 0.4)
			ellipse(b.pos, b.r + 6, (b.r + 6) * 0.45, Color(0.16, 0.1, 0.24, 0.7 * k))
			ellipse(b.pos + Vector2(-b.r * 0.4, -2), b.r * 0.3, b.r * 0.1, Color(0.55, 0.45, 0.72, 0.55 * k))
		elif b.kind == "stink":   # Stinky Cheese Bomb: a lumpy yellow-green cloud, puffing
			var k = minf(1.0, b.life / 0.5) * minf(1.0, b.age / 0.2)
			ellipse(b.pos, b.r, b.r * 0.45, Color(0.7, 0.78, 0.25, 0.22 * k))
			for i in 6:
				var ca = i * TAU / 6 + game.t * 0.5
				Px.circle(self, b.pos + Vector2(cos(ca) * b.r * 0.6, sin(ca) * b.r * 0.25 - 12), b.r * 0.3 + sin(game.t * 3 + i) * 3, Color(0.76, 0.84, 0.32, 0.27 * k))
			for i in 3:   # stink lines rising
				var sx: float = b.pos.x + (i - 1) * b.r * 0.45
				var sy: float = b.pos.y - 20 - fmod(game.t * 30 + i * 13, 40)
				for j in 4: Px.circle(self, Vector2(sx + sin(sy * 0.15 + j) * 4, sy - j * 5), 2.0, Color(0.55, 0.65, 0.2, 0.6 * k))
	_draw_floor_hazards()
	for m in g.mortars:
		var k: float = m.t / m.dur
		ellipse_ring(m.e, 44, 16, Color(0.94, 0.29, 0.25, 0.8), 3, true)
		ellipse(m.e, 44 * k, 16 * k, Color(0.94, 0.29, 0.25, 0.22))
	for st in g.strikes:
		var k: float = 1.0 - st.t / st.dur
		ellipse_ring(st.pos, st.r, st.r * 0.4, Color(1, 0.42, 0.16, 0.5 + k * 0.5), 3, true)
		ellipse(st.pos, st.r * k, st.r * 0.4 * k, Color(1, 0.35, 0.1, 0.25))
	if r.hatch and r.type != "lobby": _draw_hatch(r.hatch)
	_draw_doors(r)
	if r.type == "lobby": _draw_runes(r.hatch); _draw_decor()
	var list = []
	for pr in r.props: list.append([(pr.ty + 1) * T - 4, 0, pr])
	for k in r.pickups: list.append([k.pos.y, 1, k])
	if r.chest: list.append([r.chest.y, 2, r.chest])
	if r.cloche: list.append([r.cloche.y, 6, r.cloche])
	if r.vendor: list.append([r.vendor.y, 7, r.vendor])
	if r.shop:
		for it in r.shop: list.append([it.y, 8, it])
	for e in g.enemies: list.append([e.pos.y, 3, e])
	for tt in g.turrets: list.append([tt.pos.y, 9, tt])
	for pt in g.pets: list.append([pt.pos.y, 13, pt])
	if r.altar: list.append([r.altar.y, 14, r.altar])
	if r.challenge: list.append([r.challenge.y, 16, r.challenge])
	if r.stove: list.append([r.stove.y, 17, r.stove])
	for s in r.stations: list.append([s.y, 19, s])
	if r.type == "lobby":
		var menu_ids: Array = Meta.cookbook.keys()
		var nt = 0 if menu_ids.is_empty() else clampi(ceili(menu_ids.size() / 3.0), 1, D.RESTO_TABLES.size())
		for i in nt: list.append([(D.RESTO_TABLES[i][1] + 0.3) * T, 20, {"i": i, "dish": menu_ids[i * 3 % menu_ids.size()]}])
		if Meta.resto.decor.has("plants"):
			for x in [4.6, 14.4]: list.append([10.2 * T, 21, {"x": x * T, "y": 10.2 * T}])
		list.append([r.hatch.y, 23, r.hatch])
		for id in GOLD_AT:
			if Meta.resto.decor.has(id): list.append([GOLD_AT[id].y * T, 25, {"id": id, "x": GOLD_AT[id].x * T, "y": GOLD_AT[id].y * T}])
		for n in r.npcs: list.append([n.pos.y, 24, n])
	for p in g.players:
		list.append([p.pos.y, 4, p])
		for gp in p.ghosts:   # Yesterday's Special: the ghosts walking the chef's path
			if not gp.dead: list.append([gp.pos.y, 22, gp])
		if p.ult_kind == "cleavers": list.append([p.pos.y + 0.6, 10, p])
		if p.ult_kind == "pan": list.append([p.pos.y + 0.7, 11, p])
		if p.pw.get("shield", 0.0) > 0 and p.shield_hits > 0 and not p.dead: list.append([p.pos.y + 0.5, 12, p])
	if g.boss and not g.boss.dead: list.append([g.boss.pos.y, 5, g.boss])
	list.sort_custom(_by_y)
	for it in list:
		match it[1]:
			0: _draw_prop(it[2])
			1: _draw_pickup(it[2])
			2: _draw_chest(it[2])
			3: _draw_enemy(it[2])
			4: _draw_chef(it[2])
			5: _draw_boss(it[2])
			6: _draw_cloche(it[2])
			7: _draw_vendor(it[2])
			8: _draw_shop_item(it[2])
			9:
				if it[2].get("kind", "") == "drone": _draw_drone(it[2])
				elif it[2].get("kind", "") == "tornado": _draw_tornado(it[2])
				elif it[2].get("kind", "") == "smoke": _draw_smoke(it[2])
				elif it[2].get("kind", "") == "helper": _draw_helper(it[2])
				elif it[2].get("kind", "") == "puppet": _draw_puppet(it[2])
				elif it[2].get("kind", "") == "shaker": _draw_shaker(it[2])
				elif it[2].get("kind", "") == "cooker": _draw_cooker(it[2])
				elif it[2].get("kind", "") == "decoy": _draw_decoy(it[2])
				else: _draw_pot(it[2])
			10: _draw_cleavers(it[2])
			11: _draw_pan(it[2])
			12: _draw_shield(it[2])
			13: _draw_pet(it[2])
			14: _draw_altar(it[2])
			16: _draw_challenge(it[2])
			17: _draw_stove(it[2])
			19: _draw_station(it[2])
			20: _draw_table(it[2])
			21: _draw_plant(it[2])
			22: _draw_ghost(it[2])
			23: _draw_fridge(it[2])
			24: _draw_npc(it[2])
			25: _draw_gold_decor(it[2])
	_draw_telegraphs()
	_draw_falling()
	for fd in g.fin_drops:   # an evolution finisher's things falling on the boss
		var fk: float = fd.t / fd.dur
		Px.ellipse(self, fd.pos, 16 * fd.s * (1.0 - fk), 6 * fd.s * (1.0 - fk), Color(0, 0, 0, 0.3))
		Art.draw(self, fd.key, fd.pos + Vector2(0, -12 - fk * 480), 0, false, g.t * 3.0, Vector2.ONE * fd.s)
	_draw_fin_fx()
	for st in g.strikes:
		var k: float = 1.0 - st.t / st.dur
		if k < 0.35: continue
		var h = (1.0 - (k - 0.35) / 0.65) * 420
		Art.draw(self, "pb_meteor", st.pos + Vector2(-0.35 * h, -10 - h), 0, false, Vector2(0.35, 1).angle(), Vector2.ONE * 1.7 * st.get("big", 1.0))
	for m in g.mortars:
		var k: float = m.t / m.dur
		var p: Vector2 = m.s.lerp(m.e, k) - Vector2(0, sin(k * PI) * 160)
		Px.circle(self, p, 11, m.col); Px.arc(self, p, 11, 0, TAU, 20, INK, 2.5)
		Px.circle(self, p + Vector2(-3, -4), 3, Color(1, 1, 1, 0.6))
	if r.vendor and r.vendor.say_t > 0: _draw_say(r.vendor)

func _by_y(a, b) -> bool:
	return a[0] < b[0]

func _draw_hints() -> void:
	var c = Vector2((D.CX + 0.5) * T, (D.CY + 0.5) * T)
	var touch = DisplayServer.is_touchscreen_available()
	text(c + Vector2(0, -58), "FIND THE BOSS. DON'T GET COOKED.", 20, CREAM, 5)
	text(c + Vector2(0, -26), "LEFT THUMB TO MOVE  ·  HOLD FIRE TO AUTO-AIM" if touch else "WASD TO MOVE  ·  MOUSE TO AIM  ·  CLICK TO SHOOT", 12, CREAM, 4)
	text(c + Vector2(0, -6), "DASH THROUGH BULLETS  ·  TAP BELT ITEMS TO USE THEM" if touch else "SPACE DASH  ·  Q SWAP  ·  E TAKE/BUY  ·  1-4 ITEMS  ·  R ULT", 12, CREAM, 4)

func _draw_prop(pr: Dictionary) -> void:
	var p = Vector2((pr.tx + 0.5) * T, (pr.ty + 1) * T)
	shadow(p + Vector2(5, -1), 25, 9, 0.42)   # a cast shadow down-right, so it stands off the floor
	var sh = randf_range(-1.5, 1.5) if pr.flash > 0 else 0.0
	var key = "prop_" + pr.kind
	var at = p + Vector2(sh, 0) + (Vector2(4, 9) if pr.kind == "sack" else Vector2.ZERO)   # the sack's art sits left and high in its frame
	for o in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]: Art.draw(self, key, at + o, 0, false, 0, Vector2.ONE, EDGE)
	Art.draw(self, key, at, 0, false, 0, Vector2.ONE, FLASH if pr.flash > 0 else Color.WHITE)

## Belt item icon: potions and pies have sprites; bottled power-ups are a flask in the power's colour.
func draw_item_icon(ci: CanvasItem, id: String, p: Vector2, s = 1.0) -> void:
	if id.begins_with("pw:") or id == "energy":
		var col = Color(D.item_info(id).col)
		ci.draw_rect(Rect2(p + Vector2(-4, -20) * s, Vector2(8, 8) * s), Color("#c9b8a8"))
		Px.circle(ci, p + Vector2(0, 2) * s, 13 * s, Color(col, 0.85))
		Px.arc(ci, p + Vector2(0, 2) * s, 13 * s, 0, TAU, 24, INK, 2.5 * s)
		Px.circle(ci, p + Vector2(-5, -3) * s, 3 * s, Color(1, 1, 1, 0.55))
		if id == "energy":   # a lightning bolt in a blue flask
			var bolt = PackedVector2Array()
			for q in [Vector2(2, -7), Vector2(-5, 4), Vector2(0, 4), Vector2(-2, 11), Vector2(5, 0), Vector2(0, 0)]: bolt.append(p + q * s)
			ci.draw_colored_polygon(bolt, Color("#fff3b0"))
			bolt.append(bolt[0]); ci.draw_polyline(bolt, INK, 1.5 * s)
		else: Art.draw(ci, "power_" + id.substr(3), p + Vector2(0, 3) * s, 0, false, 0, Vector2.ONE * 0.45 * s)
	else: Art.draw(ci, "item_" + id, p, 0, false, 0, Vector2.ONE * s)

func _draw_pickup(k: Dictionary) -> void:
	var t: float = game.t
	var p: Vector2 = k.pos
	match k.type:
		"coin":
			shadow(p, 7, 3)
			Art.draw(self, "coin", p + Vector2(0, -8 - k.z), int((t * 12 + k.seed * 3)) % 8)
		"ingredient":
			shadow(p, 6, 2.5)
			var at = p + Vector2(0, -10 - k.z + sin(t * 5 + k.seed) * 2)
			Art.draw(self, "ing_" + k.id.get_slice(":", 0), at)   # an old save's "veg:grilled" is just veg now
		"energy":
			shadow(p, 6, 2.5)
			var c = p + Vector2(0, -9 - k.z + sin(t * 5 + k.seed) * 2)
			Px.circle(self, c, 6, Color("#4fc3ff")); Px.arc(self, c, 6, 0, TAU, 16, INK, 2)
			Px.circle(self, c + Vector2(-2, -2), 2, Color(1, 1, 1, 0.75))
		"heart":
			shadow(p, 7, 3)
			var s = 1.0 + sin(t * 6) * 0.08
			Art.draw(self, "heart", p + Vector2(0, -8 - k.z), 0, false, 0, Vector2(s, s))
		"power":
			shadow(p, 12, 4)
			var blink = k.t > 9 and int(t * 10) % 2 == 0
			if not blink: Art.draw(self, "power_" + k.id, p + Vector2(0, -18 - k.z + sin(t * 4 + k.seed) * 3), 0, false, 0, Vector2.ONE * (1.0 + sin(t * 6) * 0.05))
		"item":
			shadow(p, 10, 4)
			draw_item_icon(self, k.id, p + Vector2(0, -16 - k.z + sin(t * 4 + k.seed) * 2))
		"weapon":
			var d: Dictionary = D.WEAPONS[k.id]
			var rc: Color = D.RARITY[d.tier].col
			var bob = sin(t * 3 + p.x) * 4
			shadow(p, 16, 5)
			var base = p + Vector2(0, -8 - k.z - bob)
			if d.tier >= 2:
				var bw = 10.0 + d.tier * 4
				var bh = 150.0 if d.tier < 4 else 300.0
				var a = 0.3 + 0.1 * sin(t * 4)
				draw_polygon(PackedVector2Array([base + Vector2(-bw / 2, -bh), base + Vector2(bw / 2, -bh), base + Vector2(bw / 2, 0), base + Vector2(-bw / 2, 0)]), PackedColorArray([Color(rc, 0), Color(rc, 0), Color(rc, a), Color(rc, a)]))
				if d.tier >= 4:   # sparkles rise up a legendary or mythic pillar
					for i in 4:
						var f = fmod(t * 0.6 + i * 0.25 + k.seed, 1.0)
						Px.sparkle(self, base + Vector2(sin(t * 3 + i * 2) * bw * 0.4, -f * bh), 3.0 + 2.0 * (1 - f), Color(rc.lightened(0.3), 1.0 - f))
			var wp = base + Vector2(0, -10) + Vector2(-14, 0).rotated(-0.35)
			Art.draw(self, "weapon_" + k.id, wp, 0, false, -0.35, Vector2(1.2, 1.2))
			text(base + Vector2(0, -46), d.name, 13, rc)

func _draw_chest(ch: Dictionary) -> void:
	var p = Vector2(ch.x, ch.y)
	shadow(p, 30 * (0.85 if ch.tier == "room" else 1.0), 8)
	if ch.open: Art.draw(self, "chest_%s_open" % ch.tier, p, mini(5, int(ch.t * 30)))
	else:
		var off = Vector2.ZERO
		var rot = 0.0
		var ph = fmod(game.t + ch.x * 0.013, 3.4)
		if ch.get("mimic", false) and ph < 0.35:   # the tell: every few seconds a mimic twitches
			rot = sin(ph * 60.0) * 0.07; off.y = -absf(sin(ph * 28.0)) * 3.0
		Art.draw(self, "chest_" + ch.tier, p + off, 0, false, rot)

func _draw_hatch(h: Dictionary) -> void:
	var p = Vector2(h.x, h.y)
	var k = clampf(h.t / 0.4, 0, 1)
	Art.draw(self, "hatch", p, 0, false, 0, Vector2(k, k))
	if k >= 1: text(p + Vector2(0, -44 + sin(game.t * 4) * 4), "START THE RUN" if game.room.type == "lobby" else "NEXT FLOOR", 14, Color("#ffdf5a"))

func _draw_cloche(cl: Dictionary) -> void:
	var p = Vector2(cl.x, cl.y)
	var t: float = game.t
	shadow(p, 40, 11, 0.3)
	if cl.open:
		Art.draw(self, "cloche_open", p)
		return
	var s = minf(1.0, cl.t / 0.35)
	var pulse = 1.0 + sin(t * 4) * 0.03
	Art.draw(self, "cloche", p + Vector2(0, -sin(t * 3) * 2), 0, false, 0, Vector2(s * pulse, s * pulse))
	if s >= 1: text(p + Vector2(0, -96 + sin(t * 4) * 3), "CHEF'S SPECIAL", 14, Color("#ffdf5a"))

func _draw_vendor(v: Dictionary) -> void:
	var t: float = game.t
	var fr = 0
	if v.say_t > 0: fr = 2
	elif sin(t * 1.7) > 0.95: fr = 1
	var hop = absf(sin(t * 2.6)) * 3.0 if v.say_t <= 0 else absf(sin(t * 9.0)) * 5.0   # bobs, and bounces while talking
	Art.draw(self, "vendor", Vector2(v.x, v.y - hop), fr)

func _draw_say(v: Dictionary) -> void:
	var s: String = v.say
	var size = 20
	var tw = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 22
	var b = Vector2(v.x + 30, v.y - 196)
	var a = minf(1.0, v.say_t * 4)
	var sb = Art.box()
	sb.bg_color = Color(CREAM, a); sb.border_color = Color(INK, a); sb.set_border_width_all(3); sb.set_corner_radius_all(6)
	draw_colored_polygon(PackedVector2Array([b + Vector2(-14, 12), b + Vector2(-4, 12), b + Vector2(-16, 26)]), Color(CREAM, a))
	draw_style_box(sb, Rect2(b.x - tw / 2, b.y - 18, tw, 36))
	draw_string(font, Vector2(b.x - tw / 2 + 11, b.y + 7), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(INK, a))

func _draw_shop_item(it: Dictionary) -> void:
	var t: float = game.t
	var p = Vector2(it.x, it.y)
	shadow(p + Vector2(0, 10), 24, 7, 0.28)
	Art.draw(self, "shop_stand", p)
	if it.sold:
		text(p + Vector2(0, -18), "SOLD", 13, Color("#b9aab0"), 3)
		return
	var ip = p + Vector2(0, -30 + sin(t * 3 + it.x) * 3)
	if it.kind == "weapon":   # a glow in its rarity's colour; rare and up sparkle too
		var tier: int = D.WEAPONS[it.id].tier
		var rc = Color(D.RARITY[tier].col)
		Px.circle(self, ip, 24 + sin(t * 4 + it.x) * 2, Color(rc, 0.22)); Px.circle(self, ip, 15, Color(rc, 0.25))
		if tier >= 2:
			for k in tier:
				var a = t * 1.4 + k * TAU / tier + it.x
				_star(ip + Vector2(cos(a) * 26, sin(a) * 14), 2.5 + sin(t * 6 + k) * 1.2, rc.lightened(0.4))
		Art.draw(self, "weapon_" + it.id, ip + Vector2(-14, 4).rotated(-0.3), 0, false, -0.3)
	else: draw_item_icon(self, it.id, ip, 1.1)
	var sb = Art.box()
	sb.bg_color = Color(0.09, 0.06, 0.11, 0.92); sb.border_color = INK; sb.set_border_width_all(2); sb.set_corner_radius_all(6)
	draw_style_box(sb, Rect2(p.x - 24, p.y + 15, 48, 18))
	Px.circle(self, p + Vector2(-13, 24), 5, Color("#ffc23d")); Px.arc(self, p + Vector2(-13, 24), 5, 0, TAU, 12, INK, 1.5)
	var afford: bool = game.stats.coins >= it.price
	text(p + Vector2(5, 24.5), str(it.price), 13, Color("#ffdf5a") if afford else Color("#ff6a5e"), 3)

func _draw_pot(tt: Dictionary) -> void:
	var p: Vector2 = tt.pos
	shadow(p, 26, 8)
	var s = 1.0 + tt.recoil * 0.12
	var fade = clampf(tt.t / 0.5, 0, 1)
	var key: String = D.skin_key(tt.get("skin", ""), "pot")   # Witch Nonna's skin sets down a cauldron instead
	Art.draw(self, key, p, Art.frame_at(key, game.t), false, 0, Vector2(s, 2.0 - s), Color(1, 1, 1, fade))
	var k: float = tt.t / tt.max
	Px.arc(self, p + Vector2(0, -78), 9, -PI / 2, -PI / 2 + TAU * k, 20, Color("#9b7fd1"), 3)

## One of Pip's Food Fight helpers: a tiny cook in a toque, hopping as it runs, leaning back as it throws.
func _draw_helper(tt: Dictionary) -> void:
	var t: float = game.t
	var p: Vector2 = tt.pos
	var a = clampf(tt.t / 0.3, 0, 1)
	shadow(p, 10, 3.5, 0.25 * a)
	var c = p + Vector2(-tt.recoil * 2.0, -absf(sin(t * 14.0 + p.x * 0.05)) * 3.0)
	var look: String = tt.get("look", "")
	if look == "gosling":   # Golden Goose Egg: a golden gosling, twinkling
		Pets.draw_icon(self, "peep", c, 1.4, t + p.x * 0.01)
		Px.sparkle(self, c + Vector2(sin(t * 3) * 10, -30), 2.5 + sin(t * 7), Color(1, 0.95, 0.6, a))
		return
	if look == "house":   # Gingerbread Squad: a little gingerbread house with icing on the roof
		draw_rect(Rect2(c + Vector2(-15, -24), Vector2(30, 24)), Color(INK, a)); draw_rect(Rect2(c + Vector2(-13, -22), Vector2(26, 21)), Color(Color("#c87a3a"), a))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-19, -22), c + Vector2(0, -40 - tt.recoil * 2), c + Vector2(19, -22)]), Color(INK, a))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-15, -24), c + Vector2(0, -37 - tt.recoil * 2), c + Vector2(15, -24)]), Color(Color("#f4ecd8"), a))
		draw_rect(Rect2(c + Vector2(-4, -12), Vector2(8, 11)), Color(Color("#7a3a1a"), a))
		for dx in [-9, 9]: draw_rect(Rect2(c + Vector2(dx - 3, -19), Vector2(6, 5)), Color(Color("#ff5a5a") if dx < 0 else Color("#5ad88a"), a))
		return
	if look != "":   # Ghost Pepper Spirits: the veggie's ghost, see-through and bobbing
		Art.draw(self, look, c + Vector2(0, -16 + sin(t * 3 + p.x) * 4), Art.frame_at(look, t * 2 + p.x * 0.01), false, 0, Vector2(1.5, 1.5), Color(0.85, 0.75, 1.0, 0.75 * a))
		return
	var key: String = D.skin_key(tt.get("skin", ""), "helper")
	if key != "helper":   # Robo Pip's mini robots
		Art.draw(self, key, c, Art.frame_at(key, t * 1.5 + p.x * 0.01), false, 0, Vector2(1.4, 1.4), Color(1, 1, 1, a))
		return
	Px.circle(self, c + Vector2(0, -8), 8.5, Color(INK, a)); Px.circle(self, c + Vector2(0, -8), 7, Color(1, 1, 1, a))
	draw_rect(Rect2(c.x - 5, c.y - 11, 10, 7), Color("#ffb020", a))
	Px.circle(self, c + Vector2(0, -20), 7, Color(INK, a)); Px.circle(self, c + Vector2(0, -20), 5.6, Color(0.97, 0.82, 0.71, a))
	draw_rect(Rect2(c.x - 5.5, c.y - 33, 11, 9), Color(INK, a)); draw_rect(Rect2(c.x - 4.3, c.y - 32, 8.6, 7.5), Color(1, 1, 1, a))
	Px.circle(self, c + Vector2(-2.2, -20.5), 1.2, Color(INK, a)); Px.circle(self, c + Vector2(2.2, -20.5), 1.2, Color(INK, a))

## Puppet Master Ladle: the veggie (tinted lilac) hanging from three strings on a little wooden cross, bobbing.
func _draw_puppet(tt: Dictionary) -> void:
	var a: Dictionary = Veggies._px_frames(tt.look)
	if a.is_empty(): return
	var t: float = game.t
	var fade = clampf(tt.t / 0.4, 0, 1)
	var k: float = Puppet.PX
	var f: Dictionary = a.idle
	var sz: Vector2 = f.size
	var c: Vector2 = (tt.pos + Vector2(0, -6 + sin(t * 4 + tt.pos.x * 0.05) * 3 - tt.recoil * 3)).round()
	shadow(tt.pos, 12, 4)
	draw_set_transform(c, 0, Vector2(k, k))
	draw_texture_rect(f.tex, Rect2(Vector2(-floor(sz.x / 2), -sz.y), sz), false, Color(1.1, 0.85, 1.3, fade))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var top: Vector2 = c + Vector2(0, -sz.y * k + 4)
	var bar: Vector2 = top + Vector2(sin(t * 2.0 + tt.pos.x) * 5, -30)
	for dx in [-14, 0, 14]: draw_line(bar + Vector2(dx, 0), top + Vector2(dx * 0.6, absf(dx) * 0.3), Color(1, 1, 1, 0.75 * fade), 1.0)
	draw_line(bar + Vector2(-16, 0), bar + Vector2(16, 0), Color(INK, fade), 6.0); draw_line(bar + Vector2(-15, 0), bar + Vector2(15, 0), Color(Color("#a8744a"), fade), 3.0)
	draw_line(bar + Vector2(0, -9), bar + Vector2(0, 9), Color(INK, fade), 6.0); draw_line(bar + Vector2(0, -8), bar + Vector2(0, 8), Color(Color("#a8744a"), fade), 3.0)

## Tex's Smoke Out: soft grey puffs drifting around him and a faint ring where the cloud ends.
func _draw_smoke(tt: Dictionary) -> void:
	var t: float = game.t
	var p: Vector2 = tt.pos
	var fade = clampf(tt.t / 0.5, 0, 1) * clampf((tt.max - tt.t) / 0.4, 0, 1)
	var sk: Dictionary = D.SKINS.get(tt.get("skin", ""), {})   # Phantom Tex's smoke is ghostly green, with ghosts in it
	var sc: Array = sk.get("smoke", [0.74, 0.72, 0.78])
	var smoke = Color(sc[0], sc[1], sc[2])
	draw_set_transform(p, 0, Vector2(1, 0.4))
	Px.arc(self, Vector2.ZERO, D.SMOKE_R, 0, TAU, 48, Color(smoke.lightened(0.3), 0.22 * fade), 3)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	for i in 14:
		var a = i * TAU / 14.0 + t * 0.5 * (1.0 if i % 2 == 0 else -1.0)
		var d = D.SMOKE_R * (0.3 + 0.6 * fmod(i * 0.37, 1.0))
		Px.circle(self, p + Vector2(cos(a) * d, sin(a) * d * 0.42 - 26), 32.0 + 9.0 * sin(t * 2.0 + i), Color(smoke, 0.15 * fade))
	var key: String = D.skin_key(tt.get("skin", ""), "smoke")
	if key != "smoke":
		for i in 4:
			var a = t * 0.9 + i * TAU / 4
			Art.draw(self, key, p + Vector2(cos(a) * D.SMOKE_R * 0.55, sin(a) * D.SMOKE_R * 0.24 - 40 + sin(t * 3.0 + i) * 6), Art.frame_at(key, t + i * 0.2), cos(a) > 0, 0, Vector2(1.5, 1.5), Color(1, 1, 1, 0.85 * fade))

## Mei's Wok Tornado: a ring of heat on the floor, a black wok at its foot and a funnel of fire spinning above it.
func _draw_tornado(tt: Dictionary) -> void:
	var t: float = game.t
	var p: Vector2 = tt.pos
	var fade = clampf(tt.t / 0.4, 0, 1) * clampf((tt.max - tt.t) / 0.3, 0, 1)
	var sk: Dictionary = D.SKINS.get(tt.get("skin", ""), {})   # Storm Mei's twister is blue and crackles with lightning
	var fn: Array = sk.get("funnel", ["#ff6a2a", "#ffd25a"])
	var c0 = Color(fn[0]); var c1 = Color(fn[1])
	var big: float = 1.35 if not sk.is_empty() else 1.0
	draw_set_transform(p, 0, Vector2(1, 0.34))
	Px.arc(self, Vector2.ZERO, D.TORNADO_R, 0, TAU, 56, Color(c0, 0.22 * fade), 3)
	Px.circle(self, Vector2.ZERO, 74, Color(c0, 0.12 * fade))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	ellipse(p + Vector2(0, -4), 32, 9, Color("#2a2a33", fade)); ellipse_ring(p + Vector2(0, -4), 32, 9, Color(INK, fade), 3)
	for i in 8:
		var k = i / 7.0
		var rx = (14.0 + k * 50.0) * big
		var a0 = t * (8.0 + i * 0.7) + i * 1.3
		draw_set_transform(p + Vector2(sin(t * 3.0 + i) * 7.0 * k, -12.0 - k * 118.0 * big), 0, Vector2(1, 0.3))
		var col = c0.lerp(c1, k)
		Px.arc(self, Vector2.ZERO, rx, a0, a0 + PI * 1.25, 18, Color(col, 0.85 * fade), 7.0 * big)
		Px.arc(self, Vector2.ZERO, rx, a0 + PI * 1.1, a0 + PI * 1.75, 10, Color(1, 0.95, 0.8, 0.6 * fade), 3.0)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if sk.get("bolts", false):   # two jagged bolts flicker down the funnel
		for j in 4:
			if int(t * 14.0 + j * 5) % 3 == 0: continue
			var pts = PackedVector2Array()
			for s in 7:
				pts.append(p + Vector2(sin(t * 37.0 + j * 2.1 + s * 1.7) * (12 + s * 9), -170 + s * 28))
			draw_polyline(pts, Color(c0, 0.7 * fade), 9.0)
			draw_polyline(pts, Color(1, 0.95, 0.6, fade), 4.0)
			draw_polyline(pts, Color(1, 1, 1, fade), 2.0)

## A challenge room's service bell on a pedestal: it hops while ready, shakes during the try, then goes gold or grey.
func _draw_challenge(ch: Dictionary) -> void:
	var t: float = game.t
	var p = Vector2(ch.x, ch.y)
	var col = Color(D.CHALLENGES[ch.kind].col)
	shadow(p, 32, 9, 0.3)
	Art.draw(self, "bell_stand", p)
	var hop = round(absf(sin(t * 3.0)) * 2.0) * 2.0 if ch.state == "ready" else 0.0
	var shake = (2.0 if int(t * 30.0) % 2 == 0 else -2.0) if ch.state == "running" else 0.0
	var b = p + Vector2(shake, -38 - hop)
	Art.draw(self, "bell_grey" if ch.state == "lost" else "bell_gold", b)
	if ch.state == "won":
		Px.arc(self, b + Vector2(0, -8), 26 + sin(t * 4.0) * 2, 0, TAU, 32, Color(1, 0.9, 0.4, 0.5), 3)
	elif ch.state == "offer":   # won: the prize waits in a gift box below; the bell glows for double or nothing
		Px.arc(self, b + Vector2(0, -8), 26 + sin(t * 6.0) * 3, 0, TAU, 32, Color(col, 0.7), 3)
		text(p + Vector2(0, -82 + sin(t * 2.0) * 2), "DOUBLE OR NOTHING?", 12, col)
		var g0 = p + Vector2(0, 80 - round(absf(sin(t * 3.0)) * 3.0))
		shadow(p + Vector2(0, 82), 16, 5, 0.3)
		draw_rect(Rect2(g0 + Vector2(-14, -24), Vector2(28, 22)), INK); draw_rect(Rect2(g0 + Vector2(-12, -22), Vector2(24, 18)), col)
		draw_rect(Rect2(g0 + Vector2(-16, -30), Vector2(32, 8)), INK); draw_rect(Rect2(g0 + Vector2(-14, -28), Vector2(28, 4)), col.lightened(0.25))
		draw_rect(Rect2(g0 + Vector2(-2, -30), Vector2(4, 28)), Color("#fff4d8"))
		text(g0 + Vector2(0, -40), D.PRIZES[D.CHALLENGES[ch.kind].prize], 11, Color("#fff4d8"))
	elif ch.state == "ready":
		text(p + Vector2(0, -82 + sin(t * 2.0) * 2), D.CHALLENGES[ch.kind].name, 13, col)

## A stone altar; its pact burns as a bobbing flame in the bowl until it's taken, then only smoke is left.
## The exit-room stove: the pot rattles and steams until you cook on it.
## The restaurant's tip jar on its stand, as full as the stars waiting in it (Meta.resto_waiting).
func _draw_jar(p: Vector2) -> void:
	var w = Meta.resto_waiting()
	var full = clampf(w / maxf(1.0, Meta.resto_rate() * D.RESTO_CAP), 0.0, 1.0)
	draw_rect(Rect2(p + Vector2(-22, -26), Vector2(44, 26)), Color("#8a5a3a")); draw_rect(Rect2(p + Vector2(-22, -26), Vector2(44, 26)), INK, false, 2.0)
	var jr = Rect2(p + Vector2(-16, -66), Vector2(32, 40))
	draw_rect(jr, Color(0.8, 0.93, 1.0, 0.45))
	if full > 0: draw_rect(Rect2(jr.position + Vector2(2, jr.size.y * (1.0 - full)), Vector2(jr.size.x - 4, jr.size.y * full - 2)), Color("#ffc23d"))
	draw_rect(jr, INK, false, 2.0)
	draw_rect(Rect2(p + Vector2(-19, -70), Vector2(38, 6)), Color("#cfd8e3")); draw_rect(Rect2(p + Vector2(-19, -70), Vector2(38, 6)), INK, false, 2.0)
	if w > 0: text(p + Vector2(0, -98 + sin(game.t * 3.0) * 2), "+%d ★" % w, 14, Color("#ffdf5a"))

## A dining table with a ghost customer eating a dish off the menu.
func _draw_table(tb: Dictionary) -> void:
	var t: float = game.t
	var p = Vector2(D.RESTO_TABLES[tb.i][0] * T, D.RESTO_TABLES[tb.i][1] * T)
	var g = p + Vector2(-30, -30 + sin(t * 2.0 + tb.i) * 3)   # the ghost sits on the table's left
	Px.ellipse(self, g, 13, 17, Color(0.95, 0.97, 1.0, 0.8))
	Px.circle(self, g + Vector2(-4, -4), 2.0, INK); Px.circle(self, g + Vector2(5, -4), 2.0, INK)
	Px.ellipse(self, g + Vector2(1, 5), 2.5, 1.5 + absf(sin(t * 5.0 + tb.i)) * 2, INK)   # chewing
	shadow(p + Vector2(0, 16), 26, 7, 0.25)
	draw_rect(Rect2(p + Vector2(-4, 0), Vector2(8, 16)), Color("#6b4a32"))
	var cloth = Meta.resto.decor.has("cloths")
	ellipse(p, 28, 12, INK)
	ellipse(p, 26, 10, Color("#e8463c") if cloth else Color("#c9a27a"))
	if cloth:
		for i in 3: ellipse(p + Vector2(-14 + i * 14, 0), 4, 4, Color("#fff4e0"))   # the checks
	Art.draw(self, "dish_" + tb.dish, p + Vector2(2, -6), 0, false, 0, Vector2(0.55, 0.55))

func _draw_plant(pl: Dictionary) -> void:
	var p = Vector2(pl.x, pl.y)
	shadow(p, 14, 4)
	draw_rect(Rect2(p + Vector2(-11, -18), Vector2(22, 18)), Color("#c0623a")); draw_rect(Rect2(p + Vector2(-11, -18), Vector2(22, 18)), INK, false, 2.0)
	for i in 5: Px.circle(self, p + Vector2(-10 + i * 5, -34 + absf(i - 2) * 4 + sin(game.t * 1.5 + i) * 1.5), 7, Color("#4caf50").lightened(0.1 * (i % 2)))

## Decor on the back wall: string lights and the neon OPEN sign; the Golden Cloche's royal carpet on the floor.
func _draw_decor() -> void:
	var t: float = game.t
	if Meta.resto.decor.has("carpet"):   # from the hatch down past the workbench
		var cr = Rect2(Vector2(8.7, 3.2) * T, Vector2(1.6, 2.1) * T)
		draw_rect(cr, Color("#b3243a")); draw_rect(cr.grow(-5), Color("#ffd23d"), false, 3.0)
		for i in 3: Px.sparkle(self, cr.position + Vector2(cr.size.x * 0.5, 22 + i * 30), 3 + 2 * absf(sin(t * 2.0 + i)), Color("#fff6b0"))
	if Meta.resto.decor.has("lights"):
		var cols = [Color("#ff5a5a"), Color("#ffd23d"), Color("#5ad1ff"), Color("#8be36a")]
		for i in 26:
			var x = (1.2 + i * 0.65) * T
			if absf(x - (D.CX + 0.5) * T) < 1.6 * T: continue   # not over the hatch
			var y = 1.15 * T + absf(sin(i * 0.9)) * 10
			Px.circle(self, Vector2(x, y), 4, cols[i % 4] if int(t * 2.0 + i) % 3 != 0 else cols[i % 4].lightened(0.5))
	if Meta.resto.decor.has("sign"):
		var on = 0.85 + 0.15 * sin(t * 9.0)
		text(Vector2(13.5 * T, 1.6 * T), "OPEN", 22, Color(1.0, 0.35, 0.6, on))

## Where each piece of golden decor stands in the lobby (tiles; the carpet lies on the floor in _draw_decor).
const GOLD_AT = {"chandelier": Vector2(5.4, 2.4), "fountain": Vector2(17.2, 4.2), "statue": Vector2(1.8, 4.2), "piano": Vector2(16.6, 11.9),
	"trophy": Vector2(7.3, 2.3)}

## Golden Cloche decor (D.GOLD_DECOR), drawn in shapes: gold with a slow shine.
func _draw_gold_decor(d: Dictionary) -> void:
	var p = Vector2(d.x, d.y)
	var t: float = game.t
	var gold = Color("#ffc23d"); var deep = Color("#c98a1a"); var shine = Color("#fff6b0")
	match d.id:
		"chandelier":   # hangs over the dining room
			var c = p + Vector2(0, -50)   # hangs off the back wall
			draw_line(c + Vector2(0, -40), c, deep, 3.0)
			Px.ellipse(self, c, 30, 9, INK); Px.ellipse(self, c, 27, 7, gold)
			for i in 5:
				var x = -24 + i * 12
				Px.circle(self, c + Vector2(x, -10), 3, shine)
				Px.flame(self, c + Vector2(x, -12), 5, 9 + sin(t * 8.0 + i) * 2, Color("#ffb52e"))
			ellipse(p, 40, 12, Color(1.0, 0.85, 0.4, 0.12 + 0.04 * sin(t * 3.0)))   # its warm light on the floor
		"fountain":
			shadow(p, 30, 8)
			Px.ellipse(self, p + Vector2(0, -8), 30, 12, INK); Px.ellipse(self, p + Vector2(0, -9), 27, 10, gold)
			Px.ellipse(self, p + Vector2(0, -11), 21, 7, Color("#5ad1ff"))
			draw_rect(Rect2(p + Vector2(-5, -40), Vector2(10, 30)), deep); Px.ellipse(self, p + Vector2(0, -40), 12, 5, gold)
			for i in 6:   # water arcs, and a coin now and then
				var k = fmod(t * 1.2 + i / 6.0, 1.0)
				var a = i * TAU / 6.0
				Px.circle(self, p + Vector2(cos(a) * 18 * k, -42 + 60 * k * k - 30 * k + sin(a) * 4 * k), 2.5, Color("#c8f4ff") if i % 3 else gold)
		"statue":   # a chef in gold on a plinth
			shadow(p, 20, 6)
			draw_rect(Rect2(p + Vector2(-16, -16), Vector2(32, 16)), INK); draw_rect(Rect2(p + Vector2(-14, -14), Vector2(28, 12)), Color("#8a7f8c"))
			Px.ellipse(self, p + Vector2(0, -36), 14, 19, INK); Px.ellipse(self, p + Vector2(0, -36), 12, 17, gold); Px.circle(self, p + Vector2(0, -60), 10, gold)
			Px.ellipse(self, p + Vector2(-4, -40), 4, 9, shine)
			Px.ellipse(self, p + Vector2(0, -74), 12, 8, shine); draw_rect(Rect2(p + Vector2(-8, -72), Vector2(16, 6)), gold)
			Px.sparkle(self, p + Vector2(8, -66), 3 + 2 * absf(sin(t * 2.5)), shine)
		"piano":
			shadow(p, 34, 8)
			draw_rect(Rect2(p + Vector2(-30, -36), Vector2(60, 30)), INK); draw_rect(Rect2(p + Vector2(-28, -34), Vector2(56, 26)), gold)
			draw_rect(Rect2(p + Vector2(-26, -18), Vector2(52, 7)), Color("#fff4e0"))
			for i in 7: draw_rect(Rect2(p + Vector2(-22 + i * 7, -18), Vector2(3, 4)), INK)
			for i in 4: draw_rect(Rect2(p + Vector2(-26 + i * 16, -6), Vector2(4, 8)), deep)
			var k = fmod(t * 0.7, 1.0)   # a note drifts up
			var nc = Color(shine, 1.0 - k); var np = p + Vector2(10 + k * 14, -44 - k * 26)
			Px.circle(self, np, 3, nc); draw_rect(Rect2(np + Vector2(2, -12), Vector2(2, 12)), nc)
		"trophy":   # a giant golden cloche on a stand
			shadow(p, 26, 7)
			draw_rect(Rect2(p + Vector2(-4, -22), Vector2(8, 22)), deep)
			Px.ellipse(self, p + Vector2(0, -22), 26, 6, INK)
			var dome = PackedVector2Array()
			for i in 13: dome.append(p + Vector2(0, -24) + Vector2(cos(PI + i * PI / 12.0) * 22, sin(PI + i * PI / 12.0) * 20))
			draw_colored_polygon(dome, gold); draw_polyline(dome, INK, 2.0); Px.circle(self, p + Vector2(0, -46), 4, shine)
			Px.sparkle(self, p + Vector2(-10, -38), 2 + 2 * absf(sin(t * 3.0)), shine)

## A lobby station with its name over it; the workbench shows the weapon waiting on it.
func _draw_station(s: Dictionary) -> void:
	var p = Vector2(s.x, s.y)
	shadow(p + Vector2(0, -3), 46 if s.id == "bench" else 26, 7)
	if s.id == "resto": _draw_jar(p)
	elif s.id == "cloche":   # the Golden Cloche: the dish cloche in gold, bobbing, sparkling
		var t: float = game.t
		draw_rect(Rect2(p + Vector2(-16, -14), Vector2(32, 14)), INK); draw_rect(Rect2(p + Vector2(-14, -12), Vector2(28, 10)), Color("#b3243a"))
		Art.draw(self, "cloche", p + Vector2(0, -12 - absf(sin(t * 2.4)) * 3), 0, false, 0, Vector2(0.75, 0.75), Color(1.2, 0.95, 0.42))
		for i in 3: Px.sparkle(self, p + Vector2(-22 + i * 22, -40 - i % 2 * 12), 2 + 3 * absf(sin(t * 3.0 + i * 2.0)), Color("#fff6b0"))
		if Meta.cloche_pull_ready():   # a free pull waits: a bouncing red dot
			var dp = p + Vector2(24, -50 - absf(sin(t * 4.0)) * 4)
			Px.circle(self, dp, 8, INK); Px.circle(self, dp, 6, Color("#ff3b3b")); Px.circle(self, dp + Vector2(-2, -2), 2, Color(1, 1, 1, 0.7))
	else: Art.draw(self, "station_" + s.id, p)
	var info: Dictionary = D.STATION_INFO[s.id]
	text(p + Vector2(0, -84 if s.id == "wardrobe" else -76), info.name.to_upper(), 12, Color(info.col), 3)

func _draw_stove(sv: Dictionary) -> void:
	var t: float = game.t
	var p = Vector2(sv.x, sv.y)
	shadow(p, 30, 8, 0.3)
	Art.draw(self, "stove", p, 0 if sv.used else int(t * 6.0) % 2)
	var od: Dictionary = game.stats.get("order", {})
	if not od.is_empty() and not od.done: _draw_customer(p + Vector2(70, -8), od.dish)
	if sv.used: return
	var k = fmod(t * 0.9, 1.0)
	Px.circle(self, p + Vector2(sin(t * 2.5) * 4, -50 - k * 26), 4 + k * 5, Color(1, 1, 1, 0.45 * (1.0 - k)))
	if game.pantry().values().reduce(func(a, b): return a + b, 0) >= 3: text(p + Vector2(0, -92 + sin(t * 2.0) * 2), "STOVE", 13, Color("#ffdf5a"))

## A ghost customer floating by the stove (game.stats.order), the 3 ingredients of its dish in a speech bubble.
func _draw_customer(p: Vector2, dish: String) -> void:
	var t: float = game.t
	var c = p + Vector2(0, -34 + sin(t * 2.2) * 4)
	shadow(p, 14, 4, 0.18)
	Px.ellipse(self, c, 16, 20, Color(0.95, 0.97, 1.0, 0.85))
	for i in 3: Px.circle(self, c + Vector2(-10 + i * 10, 18 + sin(t * 6 + i) * 2), 5, Color(0.95, 0.97, 1.0, 0.85))   # the wavy hem
	Px.circle(self, c + Vector2(-6, -4), 2.5, INK); Px.circle(self, c + Vector2(6, -4), 2.5, INK)
	Px.ellipse(self, c + Vector2(0, 5), 3, 2 + absf(sin(t * 3)) * 2, INK)   # it smacks its lips
	var combo: Array = D.DISHES.filter(func(d): return d.id == dish)[0].combo
	var b = c + Vector2(0, -50)
	draw_rect(Rect2(b - Vector2(38, 14), Vector2(76, 28)), Color("#fff4e0"))
	draw_rect(Rect2(b - Vector2(38, 14), Vector2(76, 28)), INK, false, 2.0)
	draw_colored_polygon(PackedVector2Array([b + Vector2(-6, 13), b + Vector2(6, 13), b + Vector2(0, 22)]), Color("#fff4e0"))
	for i in 3: Art.draw(self, "ing_" + combo[i], b + Vector2(-23 + i * 23, 6), 0, false, 0, Vector2(0.85, 0.85))

func _draw_altar(al: Dictionary) -> void:
	var t: float = game.t
	var p = Vector2(al.x, al.y)
	var col = Color(D.PACTS[al.pact].col)
	shadow(p, 38, 10, 0.3)
	Art.draw(self, "altar", p)
	Art.draw(self, "altar_runes", p, 0, false, 0, Vector2.ONE, Color(col, 0.25 if al.used else 0.85))
	if al.used:
		var k = fmod(t * 0.7, 1.0)
		Px.circle(self, p + Vector2(sin(t * 2.0) * 4, -52 - k * 30), 5 + k * 5, Color(0.8, 0.78, 0.85, 0.35 * (1.0 - k)))
		return
	Art.draw(self, "pact_flame", p + Vector2(0, -42 - round(absf(sin(t * 3.0)) * 2.0) * 2.0), int(t * 8.0) % 2, false, 0, Vector2.ONE, col.lightened(0.25))
	text(p + Vector2(0, -88 + sin(t * 2.0) * 2), D.PACTS[al.pact].name, 13, col)

func _draw_pet(pt: Dictionary) -> void:
	if pt.kind == "buzz": shadow(pt.pos, 6, 2, 0.12)
	else: shadow(pt.pos, 10, 3.5)
	var rg = _rig("pet%d" % pt.pid)
	Pets.animate(rg, pt, get_process_delta_time())
	Pets.draw(self, rg, pt, game.t, Color.WHITE)

## Pizza drone: a delivery box on two rotors, bobbing above its shadow.
## A planted Salt Shaker: a glass shaker with a steel cap that hops as it fires, and a ring for the time it has left.
func _draw_shaker(tt: Dictionary) -> void:
	var p: Vector2 = tt.pos
	var a = clampf(tt.t / 0.4, 0, 1)
	shadow(p, 12, 4, 0.22 * a)
	var c: Vector2 = p + Vector2(0, -tt.recoil * 3)
	var ink = Color(INK, a)
	draw_rect(Rect2(c + Vector2(-9, -26), Vector2(18, 26)), ink)
	draw_rect(Rect2(c + Vector2(-7, -24), Vector2(14, 22)), Color(Color("#f4f6f8"), a))
	draw_rect(Rect2(c + Vector2(-7, -12), Vector2(14, 10)), Color(Color("#dfe6ee"), a))
	draw_rect(Rect2(c + Vector2(-5, -22), Vector2(3, 14)), Color(1, 1, 1, a))
	draw_rect(Rect2(c + Vector2(-10, -34), Vector2(20, 9)), ink)
	draw_rect(Rect2(c + Vector2(-8, -32), Vector2(16, 5)), Color(Color("#aab4c0"), a))
	for x in [-4, 0, 4]: draw_rect(Rect2(c + Vector2(x - 1, -31), Vector2(2, 2)), ink)
	Px.arc(self, p + Vector2(0, -46), 6, -PI / 2, -PI / 2 + TAU * tt.t / tt.max, 16, Color(Color("#cfd8e0"), a), 2)

## Slow Cooker: a crock pot in a ring of steam (where veggies and their shots slow down).
func _draw_cooker(tt: Dictionary) -> void:
	var t: float = game.t
	var p: Vector2 = tt.pos
	var fade = clampf(tt.t / 0.5, 0, 1)
	var r: float = D.WEAPONS.cooker.cooker.r
	draw_set_transform(p, 0, Vector2(1, 0.45))
	Px.circle(self, Vector2.ZERO, r, Color(1, 0.6, 0.35, 0.1 * fade))
	Px.arc(self, Vector2.ZERO, r, 0, TAU, 48, Color(1, 0.78, 0.55, 0.5 * fade), 3)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	shadow(p, 17, 5, 0.3 * fade)
	Art.draw(self, "pb_cooker", p + Vector2(0, -10 + sin(t * 9) * 1.0), 0, false, 0, Vector2.ONE * 1.3, Color(1, 1, 1, fade))
	Px.arc(self, p + Vector2(0, -38), 6, -PI / 2, -PI / 2 + TAU * tt.t / tt.max, 16, Color(Color("#ffb070"), fade), 2)

## Cardboard Chef Cutout: a flat chef on a stand that wobbles when hit, with its time running out over it.
func _draw_decoy(tt: Dictionary) -> void:
	var p: Vector2 = tt.pos
	if tt.get("pot", false):   # Guard the Pot: a big soup pot, steaming, with its health in pips above
		var sh: float = sin(game.t * 40) * tt.recoil * 2.0
		shadow(p, 26, 7, 0.35)
		Px.ellipse(self, p + Vector2(sh, -18), 26, 20, INK); Px.ellipse(self, p + Vector2(sh, -18), 24, 18, Color("#6a6a78"))
		Px.ellipse(self, p + Vector2(sh, -34), 26, 8, INK); Px.ellipse(self, p + Vector2(sh, -34), 23, 6, Color("#e8702a"))
		Px.ellipse(self, p + Vector2(sh - 8, -35), 6, 2, Color("#ffb070"))
		for i in 2: Px.circle(self, p + Vector2(-14 + i * 22, -48 - fmod(game.t * 20 + i * 9, 18.0)), 4.0, Color(1, 1, 1, 0.35))
		var n: int = int(D.CHALLENGES.pot.hp)
		for i in n: draw_rect(Rect2(p + Vector2(-n * 3.5 + i * 7, -70), Vector2(5, 6)), Color("#ef4b3f") if i < tt.hp else Color(0.2, 0.15, 0.2, 0.7))
		return
	var a = clampf(tt.t / 0.3, 0, 1)
	shadow(p, 16, 5, 0.3 * a)
	Art.draw(self, "pb_cutout", p + Vector2(0, -30), 0, false, sin(game.t * 40) * tt.recoil * 0.2, Vector2.ONE, Color(1, 1, 1, a))
	Px.arc(self, p + Vector2(0, -76), 6, -PI / 2, -PI / 2 + TAU * tt.t / tt.max, 16, Color(Color("#ffdf5a"), a), 2)

## Kitchen Timer on a veggie or boss: the timer and its dial running out (k: share of the time left); it shakes near the end.
func _draw_timer(at: Vector2, k: float) -> void:
	if k < 0.25: at.x += sin(game.t * 60) * 1.5
	Art.draw(self, "pb_timer", at, 0, false, 0, Vector2.ONE * 1.4)
	Px.arc(self, at, 13, -PI / 2, -PI / 2 + TAU * k, 20, Color("#ffdf5a"), 2.5)

func _draw_drone(tt: Dictionary) -> void:
	var t: float = game.t
	var p: Vector2 = tt.pos
	var a = clampf(tt.t / 0.5, 0, 1)
	shadow(p, 16, 5, 0.16 * a)
	var c: Vector2 = p + Vector2(0, -66 + sin(t * 5 + tt.max) * 4 + tt.recoil * 2)
	var ink = Color(INK, a)
	for sx in [-1, 1]:
		draw_line(c + Vector2(sx * 10, -6), c + Vector2(sx * 22, -13), ink, 3)
		ellipse(c + Vector2(sx * 22, -15), 3 + 12 * absf(sin(t * 38 + sx)), 3, Color(0.86, 0.92, 1, 0.75 * a))
	var box = Rect2(c + Vector2(-16, -9), Vector2(32, 18))
	draw_rect(box, Color(Color("#e2b673"), a)); draw_rect(box, ink, false, 2.5)
	draw_line(c + Vector2(-16, -3), c + Vector2(16, -3), Color(Color("#b07f45"), a), 2)
	Px.circle(self, c + Vector2(0, 3), 4.5, Color(Color("#ef4b3f"), a))
	Px.circle(self, c + Vector2(-8, 4), 1.8, Color(Color("#ffd23d"), a)); Px.circle(self, c + Vector2(8, 4), 1.8, Color(Color("#ffd23d"), a))

func _draw_cleavers(p) -> void:
	for i in 4:
		var c = Ults.cleaver_pos(game, p, i)
		Art.draw(self, D.skin_art(p, "cleaver"), c, 0, false, game.t * 14 + i, Vector2.ONE * 1.4)

func _draw_pan(p) -> void:
	var k: float = p.ult_t
	var key: String = D.skin_art(p, "pan")
	if key != "pan":   # a skin's blade: raised overhead, then driven point-first into the floor in front
		if k > 0.2:
			var q = (0.55 - k) / 0.35
			Art.draw(self, key, p.pos + Vector2(0, -96 - q * 40), 0, false, -PI / 2 + p.facing * q * 0.25, Vector2(1.4, 1.4))
		else:
			Art.draw(self, key, p.pos + Vector2(p.facing * 38, -72), 0, false, PI / 2, Vector2(1.5, 1.5), Color(1, 1, 1, clampf(k / 0.08, 0, 1)))   # stays planted, then blinks out
		return
	if k > 0.2:
		var q = (0.55 - k) / 0.35
		Art.draw(self, "pan", p.pos + Vector2(0, -70 - q * 50), 0, p.facing < 0, -p.facing * q * 1.3, Vector2(1.6, 1.6))
	else:
		Art.draw(self, "pan", p.pos, 0, p.facing < 0, 0, Vector2(3.2, 1.3), Color(1, 1, 1, clampf(k / 0.2, 0, 1)))

func _draw_shield(p) -> void:
	for i in p.shield_hits:
		var a = game.t * 3 + i * TAU / p.shield_hits
		Art.draw(self, "power_shield", p.pos + Vector2(cos(a) * 34, -24 + sin(a) * 16), 0, false, 0, Vector2.ONE * 0.62)

func _draw_flame(h: Dictionary) -> void:
	var k = minf(1.0, h.life / 0.4)
	if h.get("ink", false):   # an octopus ink puddle with a glint
		ellipse(h.pos, h.r, h.r * 0.45, Color(0.14, 0.09, 0.2, 0.8 * k))
		ellipse(h.pos + Vector2(-h.r * 0.35, -3), h.r * 0.25, h.r * 0.09, Color(0.5, 0.42, 0.66, 0.6 * k))
		return
	if h.get("gold", false):   # a golden soup puddle, shimmering
		ellipse(h.pos, h.r, h.r * 0.45, Color(1.0, 0.78, 0.2, 0.55 * k))
		ellipse(h.pos, h.r * 0.7, h.r * 0.3, Color(1.0, 0.88, 0.45, 0.5 * k))
		Px.sparkle(self, h.pos + Vector2(sin(game.t * 2 + h.pos.x) * h.r * 0.5, -2), 2.5 + sin(game.t * 5 + h.pos.y), Color(1, 1, 0.85, 0.9 * k))
		return
	var t = game.t * 14 + h.pos.x
	var p: Vector2 = h.pos
	ellipse(p, h.r, h.r * 0.45, Color(1, 0.35, 0.12, 0.35 * k))
	for i in 3:   # three pixel tongues flickering in whole pixels
		var fh = snappedf(16 + sin(t + i * 2) * 6, Px.PX)
		var base = p + Vector2((i - 1) * 10, 0)
		Px.flame(self, base, 14, fh, Color(Color("#ff7a2f"), k))
		Px.flame(self, base, 6, fh * 0.6, Color(Color("#ffd24a"), k))

func _draw_floor_hazards() -> void:
	var g = game
	for ic in g.icicles:
		if ic.t < 0: continue
		var k: float = ic.t / ic.dur
		if ic.big:
			ellipse_ring(ic.pos, 44, 16, Color(1, 0.75, 0.27, 0.95), 3, true)
			ellipse(ic.pos, 44 * k, 16 * k, Color(0.16, 0.04, 0.12, 0.35))
		else:
			ellipse_ring(ic.pos, 26, 10, Color(0.31, 0.67, 0.9, 0.9), 2.5, true)
			ellipse(ic.pos, 26 * k, 10 * k, Color(0.31, 0.67, 0.9, 0.28))
	for v in g.vents:
		var k: float = v.t / v.warn
		ellipse_ring(v.pos, 26, 11, Color(1, 0.35, 0.16, 0.5 + k * 0.5), 3)
		ellipse(v.pos, 26 * k, 11 * k, Color(1, 0.4, 0.1, 0.3))

## The icicle or chandelier itself, dropping from above in the second half of its warning.
func _draw_falling() -> void:
	for ic in game.icicles:
		if ic.t < 0: continue
		var k: float = ic.t / ic.dur
		var p: Vector2 = ic.pos
		if ic.big:
			if k <= 0.5: continue
			var fy = p.y - (1 - (k - 0.5) / 0.5) * 360
			var c = Vector2(p.x, fy)
			draw_line(c + Vector2(0, -40), c + Vector2(0, -400), INK, 2)
			ellipse(c + Vector2(0, -14), 30, 9, Color("#ffcf5a")); ellipse_ring(c + Vector2(0, -14), 30, 9, INK, 3)
			for j in range(-2, 3):
				var cx = c.x + j * 12
				draw_rect(Rect2(cx - 3, c.y - 30, 6, 14), CREAM); draw_rect(Rect2(cx - 3, c.y - 30, 6, 14), INK, false, 1.5)
				ellipse(Vector2(cx, c.y - 33), 2.5, 4, Color(1.6, 1.0, 0.4))
				draw_colored_polygon(PackedVector2Array([Vector2(cx - 3, c.y - 6), Vector2(cx, c.y + 6), Vector2(cx + 3, c.y - 6)]), Color(0.86, 0.96, 1, 0.85))
		else:
			if k <= 0.55: continue
			var fy = p.y - (1 - (k - 0.55) / 0.45) * 320
			var pts = PackedVector2Array([Vector2(p.x - 8, fy - 26), Vector2(p.x + 8, fy - 26), Vector2(p.x, fy + 6)])
			draw_colored_polygon(pts, Color("#c9f0ff"))
			pts.append(pts[0])
			draw_polyline(pts, INK, 2.5)

func _draw_enemy(e) -> void:
	var t: float = game.t
	shadow(e.pos, e.r, e.r * 0.35)
	if e.etrait != "" and e.state != "spawn":   # an elite's aura, in its trait's colour
		ellipse(e.pos, e.r * 1.7, e.r * 0.65, Color(Color(D.ELITE_TRAITS[e.etrait].col), 0.28 + 0.1 * sin(t * 6 + e.wob)))
	if e.etrait == "boom" and e.state == "fuse":   # Volatile: the ring it is about to blow
		var k: float = 1.0 - clampf(e.st / D.ELITE_BOOM.warn, 0, 1)
		var R: float = D.ELITE_BOOM.r
		ellipse_ring(e.pos, R, R * 0.4, Color(1, 0.24, 0.16, 0.9) if int(t * 16) % 2 else Color.WHITE, 3, true)
		ellipse(e.pos, R * k, R * 0.4 * k, Color(1, 0.35, 0.1, 0.3))
	var sc =Vector2.ONE * (1.2 if e.elite else 1.0)
	sc *= e.r / (e.base_r * (1.2 if e.elite else 1.0))   # Reduction Sauce boils it down
	if e.hit_t > 0:
		var hk: float = e.hit_t / 0.12
		sc *= Vector2(1 + hk * 0.22, 1 - hk * 0.16)
	if e.pop_t > 0:
		var x: float = 1.0 - e.pop_t / 0.3
		var c1 = 1.70158
		var ob = 1 + (c1 + 1) * pow(x - 1, 3) + c1 * pow(x - 1, 2)
		sc *= 0.4 + 0.6 * ob
	var mod = FLASH if e.flash > 0 else Color.WHITE
	if e.flash <= 0:
		if e.frost_t > 0: mod = _tint("frost", Color(0.7, 0.92, 1.4))   # frozen solid
		elif e.glaze_t > 0: mod = _tint("glaze", Color(1.25, 0.85, 0.55))   # caramel
		elif e.charm_t > 0: mod = Color(1.15, 0.8, 1.4)
		elif e.melt_t > 0: mod = Color(1.35, 1.15, 0.55)   # coated in melted cheese
		if e.gold: mod = Color(1.7, 1.4, 0.4)   # Golden Veggie challenge
		elif e.spore_t > 0: mod = Color(0.85, 1.25, 0.65)   # spores
		elif e.burn_t > 0: mod = Color(1.35, 0.9, 0.7)
		elif e.slow_t > 0 or game.any_pw("freeze"): mod = Color(0.75, 0.95, 1.3)
		elif e.heat > 2: mod = Color(1 + e.heat * 0.025, 1, 1 - e.heat * 0.02)
	if e.state == "spawn":
		var k: float = 1.0 - e.st / 0.7
		draw_set_transform(e.pos, 0, Vector2(1, 0.32))
		Px.arc(self, Vector2.ZERO, e.r * (1.6 - k * 0.6), 0, TAU, 32, Color(1, 1, 1, 0.4 + 0.4 * sin(t * 20)), 3)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		mod.a = clampf(k, 0, 1)
	var rg = _rig("e%d" % e.uid)
	Veggies.update(rg, e, get_process_delta_time())
	var coat = Color(0, 0, 0, 0)
	if e.flash <= 0 and e.frost_t <= 0 and e.glaze_t > 0: coat = _coat("glaze")
	var lift = 0.0
	if e.air_t > 0:   # Pancake Flipper: up in the air, turning over (drawn lifted; put back at the end)
		var ak: float = 1.0 - e.air_t / D.WEAPONS.flipper.flip.t
		lift = sin(ak * PI) * 50.0; sc.x *= cos(ak * TAU)
		e.pos.y -= lift
	if e.bonk_t > 0:   # Bonk Baguette: squashed flat, springing back
		var bk: float = e.bonk_t / 0.4
		sc *= Vector2(1 + 0.45 * bk, 1 - 0.5 * bk)
	if e.rizz_t > 0 and e.flash <= 0: mod = Color(1.45, 0.85, 1.15)   # Rizz Ricotta: the crush glows pink
	elif e.spoil_t > 0 and e.flash <= 0: mod = Color(0.8, 1.15, 0.6)   # Spoiled Milk: gone green
	if e.type == "wheel": _draw_fake(e, mod)
	else: Veggies.draw(self, rg, e, t, sc, mod, coat)
	if e.melt_t > 0:   # Grilled Cheese Obama Sandwich: a cheese cap on its head, dripping
		var top: Vector2 = e.pos + Vector2(0, -e.r * 2 + 4)
		Px.ellipse(self, top, e.r * 0.8 + 2, 6, INK); Px.ellipse(self, top, e.r * 0.8, 4.5, Color("#ffc23d"))
		for i in 3: Px.circle(self, top + Vector2((i - 1) * e.r * 0.5, 5 + fmod(t * 6 + i * 2.1, 6.0)), 2.2, Color("#ffc23d"))
	if e.gum_t > 0:   # bubble gum: swells until it pops
		var c: Vector2 = e.pos + Vector2(0, -e.r)
		var br: float = e.r * (1.4 + (D.WEAPONS.gum.gum.t - e.gum_t) * 0.15)
		Px.circle(self, c, br, Color(1, 0.48, 0.78, 0.35)); Px.arc(self, c, br, 0, TAU, 32, Color(1, 0.62, 0.86, 0.9), 2.5)
		Px.circle(self, c + Vector2(-br * 0.4, -br * 0.45), br * 0.16, Color(1, 1, 1, 0.6))
	elif e.stun_t > 0 and e.glaze_t <= 0 and e.frost_t <= 0:   # dizzy stars (glazed veggies are just stuck)
		for i in 3:
			var a = t * 7 + i * TAU / 3
			_star(e.pos + Vector2(cos(a) * e.r * 0.9, -e.r * 2.3 + sin(a) * 4), 4.5, Color("#ffdf5a"))
	for i in mini(e.jelly, 10):   # jelly beans stuck on, waiting to pop
		var ja = i * 2.4 + e.uid
		var jq: Vector2 = e.pos + Vector2(cos(ja) * e.r * 0.75, -e.r + sin(ja) * e.r * 0.7)
		Px.circle(self, jq, 3.4, INK); Px.circle(self, jq, 2.4, Color(D.SPRINKLES[i % D.SPRINKLES.size()]))
	for i in e.salt:   # Salt & Pepper Duo: salt grains waiting for the pepper
		var sq: Vector2 = e.pos + Vector2((i - 1) * 7, -e.r * 2 - 8)
		draw_rect(Rect2(Px.snap(sq) - Vector2(3, 3), Vector2(6, 6)), INK); draw_rect(Rect2(Px.snap(sq) - Vector2(2, 2), Vector2(4, 4)), Color("#fffaf0"))
	if e.shred_t > 0:   # Cheese Grater: a cheese shred stuck on for every 8% extra it takes
		for i in roundi(e.shred / D.WEAPONS.grater.shred.step):
			var hq: Vector2 = Px.snap(e.pos + Vector2(-e.r * 0.7 + i * e.r * 0.35, -e.r * (1.2 + 0.3 * (i % 2))))
			draw_rect(Rect2(hq - Vector2(2, 2), Vector2(6, 10)), INK); draw_rect(Rect2(hq, Vector2(2, 6)), Color("#ffd34d"))
	if e.timer_t > 0: _draw_timer(e.pos + Vector2(0, -e.r * 2 - 30), e.timer_t / D.WEAPONS.timer.timer.t)
	if e.fear_t > 0:   # Stinky Cheese Bomb: a sweat drop
		var sq: Vector2 = e.pos + Vector2(e.r * 0.9, -e.r * 2.0 + sin(t * 12) * 2)
		draw_colored_polygon(PackedVector2Array([sq + Vector2(-5, 1), sq + Vector2(0, -9), sq + Vector2(5, 1)]), INK); Px.circle(self, sq + Vector2(0, 2), 5.0, INK)
		draw_colored_polygon(PackedVector2Array([sq + Vector2(-3, 1), sq + Vector2(0, -6), sq + Vector2(3, 1)]), Color("#9fe0ff")); Px.circle(self, sq + Vector2(0, 2), 3.5, Color("#9fe0ff"))
	if e.etrait != "" and e.state != "spawn":   # the trait's name over the crown, and a Shielded one's bubble
		var tcol = Color(D.ELITE_TRAITS[e.etrait].col)
		text(e.pos + Vector2(0, -e.base_r * CROWN_Y.get(e.type, 2.4) * 1.2 - 26 - rg.get("top", 0.0) * 0.05), D.ELITE_TRAITS[e.etrait].name, 11, tcol, 3)
		if e.shield > 0:
			var bc: Vector2 = e.pos + Vector2(0, -e.r)
			Px.circle(self, bc, e.r * 1.55, Color(tcol, 0.16)); Px.arc(self, bc, e.r * 1.55, 0, TAU, 24, Color(tcol, 0.85), 2.5)
			for i in e.shield: Px.circle(self, bc + Vector2((i - (e.shield - 1) / 2.0) * 9, e.r * 1.55 + 6), 3, tcol)   # one dot a hit left
	if e.elite and e.state != "spawn": Art.draw(self, "crown", e.pos + Vector2(0, -e.base_r * CROWN_Y.get(e.type, 2.4) * 1.2 - 4 + sin(t * 4) * 1.5 - rg.get("top", 0.0) * 0.05))
	if game.any_pw("freeze") and e.state != "spawn":
		_star(e.pos + Vector2(e.r * 0.6, -e.r * 1.8), 4 + sin(t * 6 + e.wob) * 2, Color.WHITE)
	if WARN.get(e.kind, "") == e.state:   # winding up an attack: a "!" that blinks faster as it comes
		if fmod(t, 0.16 if e.st < 0.25 else 0.3) < 0.2:
			text(e.pos + Vector2(0, -e.r * 3.0 - 4), "!", 22, Color("#ff5a3c") if e.kind in ["egg", "puffer"] else Color("#ffdf5a"), 5)
	if e.kind == "carrot" and e.state == "aim":   # the carrot's aim: a dotted line, solid red just before it fires
		var sp: Vector2 = e.pos + Vector2(0, -18)
		var u = Vector2.from_angle(e.aim_a)
		var col = Color(1, 0.25, 0.2, 0.85) if e.st < 0.3 else Color(1, 0.85, 0.3, 0.5)
		for i in range(2, 34):
			if i % 2 == 0 or e.st < 0.3: draw_rect(Rect2(Px.snap(sp + u * i * 18.0) - Vector2(2, 2), Vector2(4, 4)), col)
	e.pos.y += lift

func _rig(key: String) -> Dictionary:
	if not rigs.has(key):
		if rigs.size() > 300: rigs.clear()   # shortcut: rigs of dead veggies pile up until this; fine at room scale
		rigs[key] = {}
	return rigs[key]

## A legendary skin's 7x7 signature shape (FxView.ICONS), drawn small with an ink shadow.
func _icon(c: Vector2, shape: String, col: Color) -> void:
	var rows: Array = FxView.ICONS.get(shape, FxView.ICONS.star)
	var px: float = Px.PX
	var o: Vector2 = Px.snap(c) - Vector2(3.5, 3.5) * px
	for y in 7:
		for x in 7:
			if rows[y][x] == "#": draw_rect(Rect2(o + Vector2(x, y) * px + Vector2(px, px) * 0.5, Vector2(px, px)), Color(INK, col.a * 0.6))
	for y in 7:
		for x in 7:
			if rows[y][x] == "#": draw_rect(Rect2(o + Vector2(x, y) * px, Vector2(px, px)), col)

func _star(c: Vector2, r: float, col: Color) -> void:
	var pts = PackedVector2Array()
	for i in 8:
		var a = i * PI / 4 - PI / 2
		var rr = r if i % 2 == 0 else r * 0.38
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)

func _draw_chef(p) -> void:
	var g = game
	var hh = g.room.hatch
	if g.room.type == "lobby" and hh and hh.has("suck"):   # the cursed fridge pulls the chef in, shrinking
		var k: float = maxf(0.05, 1.0 - hh.suck / 0.6)
		draw_set_transform(p.pos * (1.0 - k), 0.0, Vector2.ONE * k)
	if g.holds_mythic(p) and not p.dead: _draw_mythic_aura(p)
	if not p.dead and p.wi < p.weapons.size() and D.WEAPONS[p.weapons[p.wi]].has("beat"): _draw_beat(p)
	shadow(p.pos, 17, 6)
	var mod = Color.WHITE
	if p.ult_kind == "sugar": mod = Color(1.3, 1.05, 1.2)
	if p.iframes > 0 and not p.dead and p.ult_seq == null and int(g.t * 20) % 2 == 0: mod.a = 0.45
	var rg = _rig("p%d" % p.pid)
	Puppet.chef_update(rg, p, g, get_process_delta_time())
	var pixies: bool = p.ult_kind == "sugar" and D.skin_art(p, "sugar") != "sugar"
	if pixies: _draw_pixies(p, true)
	var sw: float = 1.0 + 0.5 * clampf(p.swole_t * 4.0, 0.0, 1.0) if p.get("swole_t") != null else 1.0   # Protein Shaker: SWOLE
	if sw > 1.0:
		mod *= Color(1.2, 1.0, 0.92); draw_set_transform(p.pos * (1.0 - sw), 0.0, Vector2.ONE * sw)
	Puppet.chef_draw(self, rg, p, g.t, mod, func(b, _behind): _draw_weapon(p, b, mod))
	if sw > 1.0: draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if pixies: _draw_pixies(p, false)
	if g.players.size() > 1: _draw_tag(p)
	if not p.dead and p.wi < p.weapons.size() and D.WEAPONS[p.weapons[p.wi]].has("stars"): _draw_stars(p)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## The lobby's way out: the cursed fridge. It wakes as the chef comes near (shakes, glows, the door swings open on
## a vortex) and swallows whoever steps in (game: room.hatch.suck).
func _draw_fridge(h: Dictionary) -> void:
	var t: float = game.t
	var p = Vector2(h.x, h.y)
	var near: float = 1.0 if h.has("suck") else clampf(1.0 - (game.me.pos.distance_to(p) - 46.0) / 150.0, 0.0, 1.0)
	shadow(p, 34, 9, 0.35)
	Px.ellipse(self, p, 60 + 20 * near, 22 + 8 * near, Color(0.55, 0.25, 0.95, 0.18 + 0.25 * near + 0.08 * sin(t * 3)))
	var open: bool = near > 0.55 or int(t * 0.7) % 5 == 0
	Art.draw(self, "fridge", p + Vector2(sin(t * 47.0), 0) * 2.5 * near * near, 1 if open else 0)
	if open:   # a vortex in the doorway
		var spin: float = 4.0 + 8.0 * h.get("suck", 0.0)
		for i in 8:
			var a = t * spin + i * TAU / 8
			var rr = 6 + 12 * fmod(t * 1.5 + i * 0.37, 1.0)
			Px.circle(self, p + Vector2(-2, -32) + Vector2(cos(a), sin(a) * 1.3) * rr, 2.5, Color("#b8ff7a") if i % 2 == 0 else Color("#c08aff"))
	var near_c = Color("#b8ff7a") if near > 0.55 else Color("#c08aff")
	text(p + Vector2(0, -104 + sin(t * 4) * 4), "STEP IN!" if near > 0.55 else "THE CURSED FRIDGE", 14, near_c)

## The lobby floor: a rune circle under the fridge and magic motes drifting up through the kitchen.
func _draw_runes(h: Dictionary) -> void:
	var t: float = game.t
	draw_set_transform(Vector2(h.x, h.y + 6), 0, Vector2(1, 0.42))
	Px.arc(self, Vector2.ZERO, 86, 0, TAU, 48, Color(0.6, 0.3, 1.0, 0.35), 4)
	Px.arc(self, Vector2.ZERO, 70, 0, TAU, 48, Color(0.6, 0.3, 1.0, 0.25), 2)
	for i in 6:
		var a = t * 0.4 + i * TAU / 6
		Px.circle(self, Vector2(cos(a), sin(a)) * 78, 5, Color(0.72, 1.0, 0.48, 0.5 + 0.3 * sin(t * 3 + i)))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	for i in 14:
		var k = fmod(t * 0.12 + i * 0.137, 1.0)
		var x = (1.5 + fmod(i * 5.3, 16.0)) * T + sin(t + i) * 10
		Px.circle(self, Vector2(x, (11.5 - k * 10.0) * T), 2.5, Color(0.75, 0.55, 1.0, 0.5 * sin(k * PI)))

## The lobby's other chefs, turned to watch you, their cooking floating round them; a locked one is a dark shape.
## Walk up to one to play as it (game: "npc" act).
func _draw_npc(n) -> void:
	var t: float = game.t
	var open: bool = Meta.is_unlocked(n.ch)
	n.aim = (game.me.pos - n.pos).angle()
	shadow(n.pos, 17, 6)
	var rg = _rig("n%d" % n.pid)
	Puppet.chef_update(rg, n, game, get_process_delta_time())
	Puppet.chef_draw(self, rg, n, t, Color.WHITE if open else Color(0.1, 0.07, 0.16, 0.9), func(_b, _behind): pass)
	if not open:
		text(n.pos + Vector2(0, -74), "?", 22, Color("#c08aff"))
		return
	var dishes: Array = D.DISHES
	for i in 3:
		var a = t * 1.6 + i * TAU / 3 + n.pid
		var at: Vector2 = n.pos + Vector2(cos(a) * 34, -46 + sin(a) * 12 + sin(t * 3 + i) * 3)
		Px.circle(self, n.pos + Vector2(cos(a - 0.4) * 34, -46 + sin(a - 0.4) * 12), 2, Color(1, 0.9, 0.5, 0.6))
		Art.draw(self, "dish_" + dishes[(n.pid * 3 + i) % dishes.size()].id, at, 0, false, 0, Vector2(0.4, 0.4))
	text(n.pos + Vector2(0, -92), D.CHARS[n.ch].name.to_upper(), 11, Color(D.CHARS[n.ch].col), 3)

## Yesterday's Special: a see-through violet copy of the chef, where it was a moment ago.
func _draw_ghost(gp) -> void:
	shadow(gp.pos, 15, 5, 0.1)
	var rg = _rig("g%d" % gp.pid)
	Puppet.chef_update(rg, gp, game, get_process_delta_time())
	var mod = Color(0.78, 0.66, 1.0, 0.42 + 0.08 * sin(game.t * 7 + gp.pid))
	Puppet.chef_draw(self, rg, gp, game.t, mod, func(b, _behind): _draw_weapon(gp, b, mod))

## Michelin Star Wand: three little stars over the chef's head, gold for each one earned.
func _draw_stars(p) -> void:
	var n: int = p.stars
	var m: int = 4 if game.evolved(p, "michelin") else 3
	for i in m:
		var c: Vector2 = p.pos + Vector2((i - (m - 1) / 2.0) * 16, -86 + (sin(game.t * 5 + i) * 2 if i < n else 0.0))
		_star(c, 8.5, INK)
		_star(c, 6.5, Color("#ffd23d") if i < n else Color(0.35, 0.3, 0.36, 0.8))

## Pots & Pans Drum Kit: a ring closes in on the chef and meets the gold one on each beat (tap fire then).
func _draw_beat(p) -> void:
	var bt: Dictionary = D.WEAPONS[p.weapons[p.wi]].beat
	var per: float = 60.0 / bt.bpm
	var ph: float = fmod(game.t, per) / per
	var near: bool = minf(ph, 1.0 - ph) * per <= bt.win * (2.0 if game.evolved(p, "drum") else 1.0)
	ellipse_ring(p.pos, 30, 12, Color("#ffe28a") if near else Color(1, 0.96, 0.88, 0.45), 3 if near else 2)
	ellipse_ring(p.pos, lerpf(84, 30, ph), lerpf(84, 30, ph) * 0.4, Color(1, 0.89, 0.54, 0.25 + 0.6 * ph), 2)
	if p.beat_n > 0: text(p.pos + Vector2(0, 34), "%d" % p.beat_n, 14, Color("#ffe28a"))

## A mythic in hand: a red glow on the floor round the chef, and a ring that fills toward its evolution (full and
## pulsing once evolved, blinking when it's nearly there).
func _draw_mythic_aura(p) -> void:
	var t: float = game.t
	var red = Color("#ff3045")
	var k_id: String = p.weapons[p.wi]
	var evo: bool = p.evolved.has(k_id)
	var k: float = 0.5 + 0.5 * sin(t * (9.0 if evo else 4.0))
	Px.ellipse(self, p.pos, 30 + 4 * k, 12 + 1.5 * k, Color(red, 0.16 + 0.12 * k + (0.15 if evo else 0.0)))
	draw_set_transform(p.pos, 0, Vector2(1, 0.4))
	Px.arc(self, Vector2.ZERO, 34, 0, TAU, 32, Color(0.17, 0.11, 0.18, 0.55), 4)
	var fill: float = 1.0 if evo else float(p.evo.get(k_id, 0.0))
	var near: bool = not evo and fill >= 0.8 and int(t * 6) % 2 == 0
	if fill > 0.01: Px.arc(self, Vector2.ZERO, 34, -PI / 2, -PI / 2 + TAU * fill, 32, red.lightened(0.35 if near or evo else 0.0), 3)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

## A skin in the party can recolour what its ult leaves on veggies (Captain Coco's gold, Cosmo Fizz's space frost).
## shortcut: any frost or glaze takes the tint while that skin is in the room (also a freezer weapon's), fine while one chef wears it.
func _tint(kind: String, def: Color) -> Color:
	for p in game.players:
		var tn: Array = D.SKINS.get(p.skin, {}).get("tint", {}).get(kind, [])
		if not tn.is_empty(): return Color(tn[0], tn[1], tn[2])
	return def

## A skin's coat over veggies its ult left something on (clear when no skin in the room has one).
func _coat(kind: String) -> Color:
	for p in game.players:
		var c: String = D.SKINS.get(p.skin, {}).get("coat", {}).get(kind, "")
		if c != "": return Color(c)
	return Color(0, 0, 0, 0)

## Fairy Rosa's Fairy Dust: three pixies circle her, the far ones drawn behind her.
func _draw_pixies(p, behind: bool) -> void:
	var key: String = D.skin_art(p, "sugar")
	for i in 3:
		var a = game.t * 3.0 + i * TAU / 3
		if (sin(a) < 0) != behind: continue
		Art.draw(self, key, p.pos + Vector2(cos(a) * 46, -36 + sin(a) * 16 + sin(game.t * 9 + i) * 4), Art.frame_at(key, game.t * 2 + i * 0.3), cos(a) < 0, 0, Vector2(1.7, 1.7))

func _draw_weapon(p, bob: float, mod: Color) -> void:
	var o: Vector2 = p.pos + Puppet.grip(p, bob)
	var w: Dictionary = D.WEAPONS.get(p.weapons[p.wi], {})
	var a: float = p.aim
	if w.has("melee") and p.recoil > 0 and not w.has("flail") and not w.has("thrust"):   # a swing sweeps across the aim and settles back
		var s: float = 1.0 - clampf(p.recoil / w.kick, 0, 1)
		var arc: float = w.get("swing", {"arc": 1.6}).arc * 0.6 * (1.0 if cos(p.aim) >= 0 else -1.0)
		a += lerpf(-arc, arc, s / 0.6) if s < 0.6 else lerpf(arc, 0.0, (s - 0.6) / 0.4)
	if game.cine != null and game.cine.kind == "evolve" and game.cine.pid == p.pid:
		_draw_evolving(p, bob)
		return
	if not w.has("melee"): a -= minf(p.recoil, 10.0) * 0.03 * (1.0 if cos(p.aim) >= 0 else -1.0)   # the muzzle jumps up on each shot
	var wsc = Vector2(1, -1 if cos(p.aim) < 0 else 1)
	var themed: bool = p.skin != "" and p.weapons[p.wi] == D.CHARS[p.ch].weapon
	if themed:   # a legendary skin's own weapon: a glowing outline in its colour
		var gc: Color = D.skin_col(p, Color.WHITE)
		var ga: float = (0.3 + 0.12 * sin(game.t * 5.0)) * mod.a
		for i in 4: Px.circle(self, o + Vector2.from_angle(a) * (4 + i * 9), 13 - i, Color(gc, ga))
	Art.draw(self, game.wkey(p, p.weapons[p.wi]), o, 0, false, a, wsc, mod)
	if themed:
		var fx: Array = D.SKIN_FX.get(p.skin, [])
		if not fx.is_empty():
			for i in 2:
				var f = fmod(game.t * 0.8 + i * 0.5, 1.0)
				var q: Vector2 = o + Vector2.from_angle(a) * (8 + 18 * i) + Vector2(0, -6 - 14 * f)
				var c: Color = Color(fx[1][i % fx[1].size()], sin(f * PI) * mod.a)
				_icon(q, fx[0], c)
	if p.muzzle_t > 0 and not w.has("melee"):   # a flash at the muzzle in the shot's colour
		var fk: float = clampf(p.muzzle_t / 0.06, 0.0, 1.0)
		var m: Vector2 = o + Vector2.from_angle(a) * Puppet.MUZZLE
		var fc: Color = Color(w.get("col", "#ffd23d"))
		_star(m, 11.0 * fk + 3.0, Color(fc.lightened(0.3), 0.85 * mod.a))
		Px.circle(self, m, 4.5 * fk + 1.5, Color(1, 1, 0.9, 0.95 * mod.a))
	var gk: float = fmod(game.t + p.pid * 0.7, 2.6) / 0.3   # every few seconds a glint runs along the weapon's top
	if gk < 1.0:
		var up: Vector2 = Vector2.from_angle(a + (PI / 2 if cos(p.aim) < 0 else -PI / 2))
		Px.sparkle(self, o + Vector2.from_angle(a) * lerpf(2, 30, gk) + up * 5, 1.0 + 2.5 * sin(gk * PI), Color(1, 1, 1, 0.9 * sin(gk * PI) * mod.a))
	if game.evolved(p):   # an evolved mythic: red sparks swirl round the chef
		for i in 6:
			var f = fmod(game.t * 0.9 + i / 6.0, 1.0)
			var sa: float = game.t * 4.0 + i * TAU / 6
			Px.sparkle(self, p.pos + Vector2(cos(sa) * 30, -20 + sin(sa) * 12 - f * 30), 1.0 + 3.0 * sin(f * PI), Color(Color("#ff3045").lightened(0.3), sin(f * PI)))
	if w.get("tier", 0) >= 4:   # legendary and mythic weapons twinkle in the hand
		for i in 2:
			var f = fmod(game.t * 1.3 + i * 0.5, 1.0)
			Px.sparkle(self, o + Vector2.from_angle(a) * (6 + 14 * i) + Vector2(0, -4 - 10 * f), 0.5 + 2.5 * sin(f * PI), Color(D.RARITY[w.tier].col.lightened(0.4), sin(f * PI)))
	if w.has("flail") and p.recoil > 0:   # the links whirl round the chef
		var head: Vector2 = p.pos + Vector2(0, -16) + Vector2.from_angle(game.t * 14.0 * (1.0 if p.facing >= 0 else -1.0)) * w.flail.r
		for i in 5:
			var q: Vector2 = o.lerp(head, (i + 1) / 6.0)
			Px.circle(self, q, 5, INK); Px.circle(self, q, 3, Color("#d8705a"))
		Px.circle(self, head, 11, INK); Px.circle(self, head, 9, Color(w.col)); Px.circle(self, head + Vector2(-3, -3), 3, Color("#ffb0a0"))

## The evolution cutscene (game.start_evolve, D.EVO_SHOW s): the weapon rises over the chef spinning ever faster as
## light gathers into it, turns white hot and bursts into shards; the shards fly back together as its evolved self,
## which floats there in a ring of light and then drops back into the chef's hand.
func _draw_evolving(p, bob: float) -> void:
	var t: float = game.cine.t
	var k_id: String = game.cine.k
	var red = Color("#ff3045")
	var gold = Color("#ffd23d")
	var hand: Vector2 = p.pos + Puppet.grip(p, bob)
	var top: Vector2 = p.pos + Vector2(0, -130)
	var at: Vector2 = hand.lerp(top, 1.0 - pow(1.0 - minf(1.0, t / 0.8), 3))
	if t > 2.45: at = top.lerp(hand, clampf((t - 2.45) / 0.3, 0, 1))
	var glow: float = minf(1.0, t / 1.4)
	if t < 2.45:
		Px.circle(self, at, 24 + 40 * glow + 6 * sin(t * 14), Color(red, 0.18 + 0.14 * glow))
		Px.circle(self, at, 12 + 22 * glow, Color(gold, 0.22))
		for i in 12:   # light rays, longer as it charges, a burst of them once it's reforged
			var ra: float = t * (0.8 if t < 1.9 else 2.0) + i * TAU / 12
			var ln: float = (30 + 90 * glow) if t < 1.9 else 160.0 + 40 * sin(t * 6 + i)
			draw_line(at + Vector2.from_angle(ra) * 18, at + Vector2.from_angle(ra) * ln, Color(gold if i % 2 else red, 0.45 * glow), 4 if t >= 1.9 else 3)
	if t < 1.45:
		var spin: float = t * t * 7.0
		var sc0: float = 1.4 + 0.8 * glow
		Art.draw(self, "weapon_" + k_id, at - Vector2.from_angle(spin) * 24.0 * sc0, 0, false, spin, Vector2.ONE * sc0)   # turns about its middle, not its grip
		if t > 1.0: Px.circle(self, at, 26 + 10 * (t - 1.0), Color(1, 1, 1, clampf((t - 1.0) / 0.45, 0, 1) * 0.9))   # white hot
	elif t < 1.9:
		var f: float = (t - 1.45) / 0.45
		for i in 14:   # the shards fly out and are pulled back in
			var d: Vector2 = Vector2.from_angle(i * TAU / 14 + f * 2.0) * (110 * sin(f * PI) + 6)
			var c: Vector2 = at + d
			var r: float = 7.0 - 3.0 * f
			var rot: float = f * 9.0 + i
			var tri = PackedVector2Array([c + Vector2.from_angle(rot) * r, c + Vector2.from_angle(rot + 2.3) * r * 0.8, c + Vector2.from_angle(rot + 4.0) * r])
			draw_colored_polygon(tri, [red, gold, Color.WHITE][i % 3])
	else:
		var f: float = clampf((t - 1.9) / 0.55, 0, 1)
		var sc: float = 3.2 - 1.0 * f if t < 2.45 else lerpf(2.2, 1.0, clampf((t - 2.45) / 0.3, 0, 1))
		if t < 2.45:
			draw_set_transform(at, 0, Vector2(1, 0.45))
			Px.arc(self, Vector2.ZERO, 70 + 10 * sin(t * 8), 0, TAU, 40, Color(gold, 0.8), 4)
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		var rot: float = sin(t * 3) * 0.15 if t < 2.45 else p.aim * clampf((t - 2.45) / 0.3, 0, 1)
		Art.draw(self, "weapon_" + k_id + "_evo", at - Vector2.from_angle(rot) * 24.0 * sc * (1.0 if t < 2.45 else 0.0), 0, false, rot, Vector2.ONE * sc)

## Evolution finishers' big pictures (game.fin_fx): mirrors round the boss with the beam zigzagging between them,
## puppet strings, the sauce ring being painted, a giant book or drum over the chef, a star stamp, a cheese pool.
func _draw_fin_fx() -> void:
	var g = game
	for fx in g.fin_fx:
		var k: float = fx.t / fx.dur
		var fade: float = clampf(minf(fx.t / 0.15, (fx.dur - fx.t) / 0.3), 0, 1)
		match fx.type:
			"fusion":   # FUSION OVERDRIVE: an ice shell round the boss
				if g.boss != null:
					var bc: Vector2 = g.boss.pos + Vector2(0, -g.boss.r)
					ellipse_ring(bc, g.boss.r * 1.5, g.boss.r * 1.2, Color(0.62, 0.94, 1.0, 0.8 * fade), 5)
					ellipse_ring(bc, g.boss.r * 1.25, g.boss.r * 1.0, Color(1, 1, 1, 0.5 * fade), 2)
			"flex":   # FLEX: golden rays round the posing chef
				for i in 12:
					var a: float = i * TAU / 12 + fx.t * 0.8
					draw_line(fx.c + Vector2.from_angle(a) * 46, fx.c + Vector2.from_angle(a) * (96 + 18 * sin(fx.t * 9 + i)), Color(1, 0.82, 0.45, 0.65 * fade), 5)
			"mirrors":
				var pts = []
				for i in fx.n:
					var a: float = i * TAU / fx.n - PI / 2
					pts.append(fx.c + Vector2(cos(a) * fx.r, sin(a) * fx.r * 0.6))
				for i in 20:   # the beam, one segment per hit (game._fin_beam), each fading after it lands
					var age: float = fx.t - (0.2 + i * 0.06)
					if age < 0: break
					var al: float = clampf(1.0 - age / 0.5, 0, 1)
					if al <= 0: continue
					var a0: Vector2 = pts[(i * 3) % fx.n]
					var a1: Vector2 = pts[((i + 1) * 3) % fx.n]
					draw_line(a0, a1, Color(1, 0.6, 0.85, al * fade), 9); draw_line(a0, a1, Color(1, 1, 1, al * fade), 3)
				for i in fx.n:
					var a: float = i * TAU / fx.n - PI / 2
					draw_set_transform(pts[i], a + PI / 2, Vector2.ONE)
					draw_rect(Rect2(-24, -6, 48, 12), Color(1, 0.85, 0.95, 0.9 * fade)); draw_rect(Rect2(-24, -6, 48, 12), Color(1, 1, 1, fade), false, 2.0)
					draw_rect(Rect2(-18, -3, 14, 3), Color(1, 1, 1, 0.8 * fade))
					draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
			"strings":
				if g.boss == null: continue
				var c: Vector2 = g.boss.pos + Vector2(0, -g.boss.r * 1.6)
				var bar_y: float = c.y - 230
				var sway: float = sin(fx.t * 3) * 14
				draw_rect(Rect2(c.x - 90 + sway, bar_y - 7, 180, 14), Color(0.45, 0.28, 0.16, fade)); draw_rect(Rect2(c.x - 90 + sway, bar_y - 7, 180, 14), Color(INK, fade), false, 2.0)
				for i in 5:
					var x: float = (i - 2) * 40.0
					draw_line(Vector2(c.x + x + sway, bar_y), c + Vector2(x * 0.5, 10 + absf(i - 2) * 8), Color(0.85, 0.65, 1.0, 0.9 * fade), 2.5)
			"ring":
				var pr: float = clampf((fx.t - 0.1) / 0.8, 0, 1)
				draw_set_transform(fx.c, 0, Vector2(1, 0.5))
				Px.arc(self, Vector2.ZERO, fx.r, -PI / 2, -PI / 2 + TAU * pr, 48, Color(0.91, 0.27, 0.16, fade), 12)
				if fx.t > 1.1: Px.arc(self, Vector2.ZERO, fx.r, 0, TAU, 48, Color(1, 0.55 + 0.3 * sin(fx.t * 30), 0.15, fade), 6)
				draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
			"book", "drum":
				var pl = g.player_of(fx.pid)
				if pl == null: continue
				var at: Vector2 = pl.pos + Vector2(0, -170 + 6 * sin(fx.t * 5))
				var sc: float = 3.2
				if fx.type == "drum": sc = 3.0 + 1.2 * maxf(0.0, 1.0 - fmod(maxf(fx.t - 0.2, 0.0), 0.5) / 0.12)   # it swells on every beat
				else: sc = 3.0 + 0.3 * sin(fx.t * 9)
				Px.circle(self, at, 60 + 10 * sin(fx.t * 7), Color(1, 0.19, 0.27, 0.22 * fade))
				Art.draw(self, "weapon_" + fx.type.replace("book", "cookbook") + "_evo", at + Vector2(-40, 0), 0, false, 0, Vector2.ONE * sc, Color(1, 1, 1, fade))
			"stamp":
				var sc: float = 1.0 + 2.0 * maxf(0.0, 1.0 - fx.t / 0.15)
				_star(fx.c, 52 * sc, Color(INK, fade)); _star(fx.c, 45 * sc, Color(1, 0.82, 0.24, fade)); _star(fx.c, 22 * sc, Color(1, 0.95, 0.7, fade))
			"sring":   # Sauce Circle Brush: the ring being painted round its target, then closing in a flash
				var pr: float = clampf(fx.t / fx.paint, 0, 1)
				var cl: float = clampf((fx.t - fx.paint) / 0.35, 0, 1)
				draw_set_transform(fx.c, 0, Vector2(1, 0.55))
				Px.arc(self, Vector2.ZERO, fx.r, -PI / 2, -PI / 2 + TAU * pr, 40, Color(0.91, 0.27, 0.16, 1.0 - cl), 9)
				if cl > 0: Px.arc(self, Vector2.ZERO, fx.r * (1.0 + 0.15 * cl), 0, TAU, 40, Color(1, 0.7, 0.3, 1.0 - cl), 5)
				draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
			"goo":
				Px.ellipse(self, fx.c, 120, 46, Color(0.98, 0.76, 0.24, 0.55 * fade)); Px.ellipse(self, fx.c + Vector2(-20, -6), 60, 20, Color(1, 0.9, 0.5, 0.5 * fade))

func _draw_tag(p) -> void:
	var col = Color(D.CHARS[p.ch].col)
	if p.dead:
		var k = clampf(p.revive_t / 2.2, 0, 1)
		Px.arc(self, p.pos + Vector2(0, -64), 18, 0, TAU, 32, Color(0.11, 0.08, 0.13, 0.7), 5)
		if k > 0: Px.arc(self, p.pos + Vector2(0, -64), 18, -PI / 2, -PI / 2 + TAU * k, 32, Color("#8fdcc8"), 5)
		text(p.pos + Vector2(0, -92 + sin(game.t * 6) * 2), "REVIVING" if k > 0 else "HELP!", 14, Color("#8fdcc8") if k > 0 else Color("#ff6a5e"))
	elif p != game.me:
		text(p.pos + Vector2(0, -80), D.short_name(p.ch).to_upper(), 12, col)

func _draw_boss(b: Dictionary) -> void:
	var t: float = game.t
	if b.state == "melt" or b.state == "dive":   # Sundae a puddle, Kraken under his ink: two eyes peek out
		var ink = b.state == "dive"
		var c = Color(0.14, 0.09, 0.2, 0.85) if ink else Color(b.color)
		var w = b.r * (1.3 + sin(t * 3) * 0.06)
		ellipse(b.pos, w, w * 0.4, c)
		ellipse_ring(b.pos, w, w * 0.4, Color(c.darkened(0.4), 1), 3)
		ellipse(b.pos + Vector2(-w * 0.35, -4), w * 0.25, w * 0.08, Color(1, 1, 1, 0.35))
		for i in 2: Px.circle(self, b.pos + Vector2(-8 + i * 16, -2), 4, Color.WHITE); Px.circle(self, b.pos + Vector2(-7 + i * 16, -1), 2, INK)
		if ink: ellipse_ring(b.pos, w * (1 + fmod(t, 1.0) * 0.6), w * 0.4 * (1 + fmod(t, 1.0) * 0.6), Color(0.5, 0.42, 0.66, 1 - fmod(t, 1.0)), 2)
		return
	var zk = minf(1, b.z / 500.0)
	shadow(b.pos, b.r * 1.2 * (1 - zk * 0.6), b.r * 0.38 * (1 - zk * 0.6), 0.32 - zk * 0.15)
	var p: Vector2 = b.pos - Vector2(0, b.z)
	if b.roar_t > 0: p += Vector2(sin(t * 70) * 3, cos(t * 55) * 2)
	var land: float = b.land_t / 0.25 if b.land_t > 0 else 0.0
	var roar: float = sin(minf(1, b.roar_t) * PI) * 0.12 if b.roar_t > 0 else 0.0
	var mod = FLASH if b.flash > 0 else (Color(1.35, 0.9, 0.7) if b.get("burn_t", 0.0) > 0 else (_tint("glaze", Color(1.25, 0.85, 0.55)) if b.get("glaze_t", 0.0) > 0 else (_tint("frost", Color(0.7, 0.92, 1.4)) if b.get("chill_t", 0.0) > 0 else Color.WHITE)))
	var sc = Vector2(1 + land * 0.2 + roar, 1 - land * 0.2 + roar * 0.6)
	if b.get("ohio_t", 0.0) > 0: sc *= lerpf(1.0, 0.45, clampf((5.0 - b.ohio_t) * 4.0, 0, 1) * clampf(b.ohio_t * 4.0, 0, 1))   # OHIO FINAL BOSS: shrunk
	var rg = _rig("boss")
	BossPuppets.update(rg, b, get_process_delta_time())
	var look = (game.me.pos + Vector2(0, -30) - (p - Vector2(0, b.r * 1.3))).normalized() if game.me else Vector2(0, 1)
	if b.get("bare_t", 0.0) > 0 and b.flash <= 0: mod = Color(0.7, 0.92, 1.4) if b.kind == "sundae" else Color(1.25, 1.1, 0.85)   # peeled, frozen, dizzy
	if b.get("fuse_t", 0.0) > 0: mod = Color(0.75, 1.05, 1.7)   # FUSION OVERDRIVE: frozen solid
	BossPuppets.draw(self, rg, b, t, Transform2D(0.0, sc, 0.0, p), look, mod)
	if b.get("leaves", 0) > 0: _draw_leaves(b, p, t)
	if b.get("bare_t", 0.0) > 0:
		text(p + Vector2(0, -b.r * 2.9), "x2", 20, Color("#ffdf5a"), 4)
		if b.kind == "kraken":
			for i in 3: _star(p + Vector2(cos(t * 7 + i * TAU / 3) * b.r * 0.8, -b.r * 2.2 + sin(t * 7 + i * TAU / 3) * 5), 6, Color("#ffdf5a"))
	if b.get("resist_t", 0.0) > 0: text(p + Vector2(0, -b.r * 2.6), "RESISTING", 12, Color("#b9c4d0"), 3)
	if b.get("timer_t", 0.0) > 0: _draw_timer(p + Vector2(b.r * 0.8, -b.r * 2.4), b.timer_t / D.WEAPONS.timer.timer.t)

## Le Grand Fromage's decoy wheel: his own rolling picture (no mustache) under his hat.
func _draw_fake(e, mod: Color) -> void:
	var fr: Dictionary = BossPuppets._px_tex("fromage_%sfake" % ("p2" if game.boss != null and game.boss.phase2 else ""))
	var hat: Dictionary = BossPuppets._px_tex("fromage_hat")
	if fr.is_empty() or hat.is_empty(): return
	var k: float = Puppet.PX
	var root = Transform2D(0.0, Puppet._snap(e.pos)) * Transform2D(0.0, Vector2(-k if e.look.x < 0 else k, k), 0.0, Vector2.ZERO)
	var sz: Vector2 = fr.size
	draw_set_transform_matrix(root * Transform2D(round(e.dir / (PI / 2)) * (PI / 2), Vector2(0, -sz.y / 2)) * Transform2D(0.0, Vector2(0, sz.y / 2)))
	draw_texture_rect(fr.white if e.flash > 0 else fr.tex, Rect2(Vector2(-floor(sz.x / 2), -sz.y), sz), false, mod)
	draw_set_transform_matrix(root)
	draw_texture_rect(hat.white if e.flash > 0 else hat.tex, Rect2(Vector2(-floor(sz.x / 2) + 6, -sz.y - 9 - round(absf(sin(game.t * 14.0)) * 4.0)), hat.size), false, mod)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

## King Cabbage's armour: one leaf per layer left, wrapped round his front and flapping.
const LEAF_SPOTS = [[-0.85, -0.55, -0.5], [0.85, -0.55, 0.5], [-0.45, -0.15, -0.25], [0.45, -0.15, 0.25]]   # x, y (in r), tilt
func _draw_leaves(b: Dictionary, p: Vector2, t: float) -> void:
	var tex: Dictionary = BossPuppets._px_tex("cabbage_leaf")
	if tex.is_empty(): return
	var k: float = Puppet.PX
	for i in mini(b.leaves, LEAF_SPOTS.size()):
		var s: Array = LEAF_SPOTS[i]
		var at: Vector2 = (p + Vector2(s[0] * b.r, s[1] * b.r)).round()
		draw_set_transform(at, s[2] + sin(t * 5 + i) * 0.08, Vector2(k, k))
		draw_texture_rect(tex.white if b.flash > 0 else tex.tex, Rect2(-tex.size / 2, tex.size), false)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _draw_doors(r: World.Room) -> void:
	if not r.locked: return
	var k = clampf(r.lock_t / 0.18, 0, 1)
	for d in ["N", "S", "E", "W"]:
		if not r.doors.has(d): continue
		var vert: bool = d == "N" or d == "S"
		var x0 = 0.0
		var y0 = 0.0
		if d == "N": x0 = (D.CX - 1) * T
		elif d == "S":
			x0 = (D.CX - 1) * T; y0 = (D.RH - 1) * T
		elif d == "W": y0 = (D.CY - 1) * T
		else:
			x0 = (D.RW - 1) * T; y0 = (D.CY - 1) * T
		var w = 3 * T if vert else T
		var h = T if vert else 3 * T
		draw_rect(Rect2(x0, y0, w, h), Color(0.94, 0.29, 0.25, 0.25 + sin(game.t * 6) * 0.1))
		for i in 7:
			var rect: Rect2
			if vert: rect = Rect2(snappedf(x0 + (i + 0.5) * w / 7 - 4, 2), y0 + 2, 8, maxf(4, snappedf((h - 4) * k, 2)))
			else: rect = Rect2(x0 + 2, snappedf(y0 + (i + 0.5) * h / 7 - 4, 2), maxf(4, snappedf((w - 4) * k, 2)), 8)
			draw_rect(rect, INK); draw_rect(rect.grow(-2), Color("#c9d2dc"))   # pixel bars: ink edge, a light stripe
			draw_rect(Rect2(rect.position + Vector2(2, 2), Vector2(2, rect.size.y - 4) if vert else Vector2(rect.size.x - 4, 2)), Color("#f4f8fc"))

func _draw_telegraphs() -> void:
	var g = game
	for e in g.enemies:
		if e.kind == "carrot" and e.state == "aim":
			var from: Vector2 = e.pos + Vector2(0, -18)
			var L = game.ray_len(from, e.aim_a, 900)
			var locked: bool = e.st <= 0.3
			var col = (Color.WHITE if int(g.t * 30) % 2 else Color("#ff2a4a")) if locked else Color(1, 0.16, 0.29, 0.55)
			if locked: draw_line(from, from + Vector2.from_angle(e.aim_a) * L, col, 3)
			else: draw_dashed_line(from, from + Vector2.from_angle(e.aim_a) * L, col, 2, 10)
		elif e.kind == "sausage" and e.state == "wind":   # the lane it is about to zoom down
			var from: Vector2 = e.pos + Vector2(0, -8)
			var L = game.ray_len(from, e.dir, EnemyAI.ZOOM_SPEED * EnemyAI.ZOOM_T)
			draw_set_transform(from, e.dir, Vector2.ONE)
			draw_rect(Rect2(0, -e.r, L, e.r * 2), Color(1, 0.24, 0.16, 0.16 + sin(g.t * 30) * 0.08) if e.st > 0.15 else Color(1, 0.16, 0.29, 0.4))
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		elif e.type == "tentacle" and (e.state == "wind" or e.state == "lash"):   # Kraken's arm: the warning, then the slam
			draw_set_transform(e.pos, e.aim_a, Vector2.ONE)
			if e.state == "wind": draw_rect(Rect2(20, -15, EnemyAI.LASH, 30), Color(1, 0.24, 0.35, 0.2 + sin(g.t * 30) * 0.1))
			else:
				draw_rect(Rect2(10, -9, EnemyAI.LASH, 18), Color("#e0607a")); draw_rect(Rect2(10, -9, EnemyAI.LASH, 18), Px.INK, false, 2)
				for s in range(30, int(EnemyAI.LASH), 26): draw_rect(Rect2(s, -2, 6, 4), Color("#ffd0d8"))
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var b = g.boss
	if b == null or b.dead: return
	if b.atk == "dash" and b.sub == 0:
		var L = game.ray_len(b.pos, b.aim_a, 1000)
		draw_set_transform(b.pos + Vector2(0, -10), b.aim_a, Vector2.ONE)
		var rect = Rect2(0, -b.r * 0.7, L, b.r * 1.4)
		draw_rect(rect, Color(1, 0.24, 0.16, 0.18 + sin(g.t * 30) * 0.08))
		draw_rect(rect, Color(1, 0.24, 0.16, 0.8), false, 2)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if b.atk == "floor" and b.get("tile_t", 0.0) > 0 and b.get("tile_pat", -1) >= 0:   # Chili's floor tiles glowing hotter
		var k = 1.0 - b.tile_t / Bosses.TILE_WARN[1 if b.phase2 else 0]
		for c in Bosses.hot_tiles(b.tile_pat):
			var rect = Rect2(c - Vector2(T, T) + Vector2(3, 3), Vector2(T * 2 - 6, T * 2 - 6))
			draw_rect(rect, Color(1, 0.3 + 0.3 * k, 0.1, 0.15 + 0.3 * k + sin(g.t * 24) * 0.06))
			draw_rect(rect, Color(1, 0.45, 0.15, 0.6 + 0.4 * k), false, 3)
	if b.atk == "slam" and b.sub == 1:
		var k = clampf(b.at / 0.75, 0, 1)
		ellipse_ring(Vector2(b.tx, b.ty), b.r * 1.3, b.r * 0.45, Color("#ff2a4a"), 3)
		ellipse(Vector2(b.tx, b.ty), b.r * 1.3 * k, b.r * 0.45 * k, Color(1, 0.16, 0.29, 0.25))
	if b.kind == "kraken" and b.atk == "tentacles":   # warning lines, then the lash with its suckers
		var from: Vector2 = b.pos + Vector2(0, -12)
		for a in Bosses.tentacle_lines(b):
			var L = game.ray_len(from, a, 700)
			if b.sub == 0:
				draw_dashed_line(from, from + Vector2.from_angle(a) * L, Color(1, 0.35, 0.5, 0.45 + sin(g.t * 30) * 0.25), 4, 14)
			else:
				var w = snappedf(18.0 * (1.0 - clampf(b.at / 0.4, 0, 1) * 0.5), Px.PX)
				draw_set_transform(from, a, Vector2.ONE)
				draw_rect(Rect2(0, -w / 2, L, w), Color("#e0607a"))
				draw_rect(Rect2(0, -w / 2, L, w), Px.INK, false, 2)
				for s in range(36, int(L) - 8, 26): draw_rect(Rect2(s, -2, 6, 4), Color("#ffd0d8"))
				draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if b.atk == "roll" and b.sub == 0:
		var L = game.ray_len(b.pos, b.aim_a, 700)
		draw_dashed_line(b.pos + Vector2(0, -8), b.pos + Vector2(0, -8) + Vector2.from_angle(b.aim_a) * L, Color(1, 0.8, 0.29, 0.7), 4, 14)
