class_name Ults
extends RefCounted
## The five chefs' ultimates: Gusto's pan slam, Rosa's sugar rush, Brutus's cleaver storm,
## Yuki's omakase blink-slices and Nonna's meatball pot (port of src/game.js).

static func _targets(g, p) -> Array:
	var list = []
	for e in g.enemies:
		if not e.dead and e.state != "spawn": list.append(e)
	list.sort_custom(func(a, b): return p.pos.distance_squared_to(a.pos) < p.pos.distance_squared_to(b.pos))
	list = list.slice(0, 8)
	if g.boss_hittable():
		var i = 0
		while list.size() < 8 and i < 4:
			list.append("boss"); i += 1
	return list

static func activate(g, p) -> void:
	if p.ult < 1 or p.ult_t > 0 or p.ult_seq != null or g.state != "play" or g.cine or g.trans != null or p.dead: return
	var ch: Dictionary = D.CHARS[p.ch]
	g.stats.ults += 1
	var targets = []
	if p.ch == "yuki":
		targets = _targets(g, p)
		if targets.is_empty():
			g.sfx("deny"); g.float_text(p.pos + Vector2(0, -84), "NO TARGETS", Color("#d8cfe0"), 0.9, 15)
			return
	p.ult = 0.0
	var col = Color(ch.col)
	var sk: Dictionary = D.SKINS.get(p.skin, {})   # a legendary skin calls its ult by its own name
	g.toast_for(p, D.ult_name(p).to_upper(), sk.get("name", ch.name) + " · " + sk.get("title", ch.title), col, 1.6)
	if p == g.me:
		g.hitstop = 0.06
	elif Lan.role == "host" and Lan.is_live(): Lan.send(["fx", "ult", ch.col])
	g.sfx("ult")
	g.add_part({"pos": p.pos, "type": "wave", "size": 170.0, "life": 0.45, "col": col})
	for i in 16:
		var a = i / 16.0 * TAU
		g.add_part({"pos": p.pos + Vector2(0, -24), "vel": Vector2(cos(a) * 240, sin(a) * 170), "type": "star", "size": g.rng.randf_range(4, 7), "life": 0.5, "col": col, "drag": 4.0})
	if p.skin != "":   # a legendary skin's cast: its own colours and shapes, twice the show
		col = D.skin_col(p, col)
		g.add_part({"pos": p.pos, "type": "wave", "size": 300.0, "life": 0.7, "col": col})
		g.skin_burst(p.skin, p.pos + Vector2(0, -24), 30, 320.0, true)
		g.flash_light(p.pos, col, 1.4, 2.0); g.add_shake(6)
	match p.ch:
		"gusto":
			p.ult_kind = "pan"; p.ult_t = 0.55; p.ult_dur = 0.55; p.pan_done = false; g.sfx("jump")
		"rosa":
			p.ult_kind = "sugar"; p.ult_t = 6.0; p.ult_dur = 6.0
		"brutus":
			p.ult_kind = "cleavers"; p.ult_t = 7.0; p.ult_dur = 7.0
		"yuki":
			p.ult_seq = {"targets": targets, "i": 0, "t": 0.0, "start": p.pos, "from": p.pos, "back": false}
		"pip":
			p.ult_kind = "helpers"; p.ult_t = 8.0; p.ult_dur = 8.0
			for i in 3:
				var hpos: Vector2 = World.move_box(g.room, p.pos, Vector2.from_angle(i * TAU / 3) * 40, 8.0)[0]
				g.turrets.append({"kind": "helper", "pos": hpos, "t": 8.0, "max": 8.0, "cd": 0.3 + i * 0.15, "recoil": 0.0, "owner": p, "ang": i * TAU / 3, "skin": p.skin})
				for j in 4: g.puff(hpos + Vector2(g.rng.randf_range(-10, 10), -g.rng.randf_range(0, 20)), Color.WHITE, 1.0)
			g.sfx("pop")
		"fizz":
			p.ult_kind = "nitro"; p.ult_t = 0.6; p.ult_dur = 0.6
			freeze_all(g, p)
		"tex":
			p.ult_kind = "smoke"; p.ult_t = 6.0; p.ult_dur = 6.0
			g.turrets.append({"kind": "smoke", "pos": p.pos, "t": 6.0, "max": 6.0, "cd": 0.0, "recoil": 0.0, "owner": p, "ang": 0.0, "skin": p.skin})
			g.sfx("fizz")
		"mei":
			p.ult_kind = "tornado"; p.ult_t = 6.0; p.ult_dur = 6.0   # active while it spins, so it can't charge the next one
			var wp = Vector2(clampf(p.pos.x + cos(p.aim) * 90, D.TILE * 2, (D.RW - 2) * D.TILE), clampf(p.pos.y + sin(p.aim) * 70, D.TILE * 2, (D.RH - 1.5) * D.TILE))
			g.turrets.append({"kind": "tornado", "pos": wp, "t": 6.0, "max": 6.0, "cd": 0.0, "recoil": 0.0, "owner": p, "ang": 0.0, "skin": p.skin})
			g.sfx("whoosh")
		"coco":
			p.ult_kind = "glaze"; p.ult_t = 0.6; p.ult_dur = 0.6
			glaze_all(g, p)
		"nonna":
			p.ult_kind = "pot"; p.ult_t = 9.0; p.ult_dur = 9.0   # counts as active, so the pot can't charge her next ult
			p.hp = mini(p.max_hp, p.hp + 2); g.sfx("heal")
			var tp = Vector2(clampf(p.pos.x + p.facing * 46, D.TILE * 1.6, (D.RW - 1.6) * D.TILE), clampf(p.pos.y, D.TILE * 1.8, (D.RH - 1.3) * D.TILE))
			g.turrets.append({"pos": tp, "t": 9.0, "max": 9.0, "cd": 0.4, "recoil": 0.0, "owner": p, "skin": p.skin})
			for i in 12: g.puff(tp + Vector2(g.rng.randf_range(-24, 24), g.rng.randf_range(-10, 10)), Color.WHITE, 1.2)

## Coco's Caramel Glaze: every veggie in the room sticks in place (D.GLAZE_T) and takes D.GLAZE_DMG x damage;
## a boss can't be held, but takes the extra damage too.
static func glaze_all(g, p) -> void:
	g.sfx("slam"); g.add_shake(6)
	var gc: Color = D.skin_col(p, Color("#c0703a"))   # Captain Coco's glaze is cursed gold
	g.add_part({"pos": p.pos, "type": "wave", "size": 900.0, "life": 0.7, "col": gc})
	for e in g.enemies:
		if e.dead or e.state == "spawn": continue
		e.stun_t = maxf(e.stun_t, D.GLAZE_T); e.glaze_t = D.GLAZE_T
		if p.skin != "": g.skin_burst(p.skin, e.pos + Vector2(0, -e.r), 4, 120.0, true)
		for i in 4: g.puff(e.pos + Vector2(g.rng.randf_range(-e.r, e.r), -g.rng.randf_range(0, e.r * 2)), gc, 1.0)
	if g.boss != null and not g.boss.dead: g.boss.glaze_t = D.GLAZE_T

## Runs every frame for each chef: the active ultimate, or slow passive charging.
static func update(g, p, dt: float) -> void:
	if p.ult_t > 0:
		p.ult_t -= dt
		if p.ult_kind == "pan" and not p.pan_done and p.ult_t <= 0.2:
			p.pan_done = true; pan_slam(g, p)
		if p.ult_kind == "cleavers": _cleaver_tick(g, p, dt)
		if p.skin != "" and g.rng.randf() < dt * 16:
			if p.ult_kind == "cleavers": g.skin_burst(p.skin, cleaver_pos(g, p, g.rng.randi() % 4), 1, 60.0, true)
			else: g.skin_burst(p.skin, p.pos + Vector2.from_angle(g.rng.randf() * TAU) * Vector2(40, 22) + Vector2(0, -22), 1, 70.0, true)
		if p.ult_kind == "sugar" and g.rng.randf() < dt * 30:
			g.add_part({"pos": p.pos + Vector2(g.rng.randf_range(-16, 16), -g.rng.randf_range(5, 50)), "vel": Vector2(g.rng.randf_range(-40, 40), g.rng.randf_range(-80, -20)), "type": "star", "size": g.rng.randf_range(3, 6), "life": 0.6, "col": Color(D.SKINS.get(p.skin, {}).get("dust", D.SPRINKLES).pick_random()), "drag": 2.0})
		if p.ult_t <= 0:
			p.ult_t = 0.0; p.ult_kind = ""
	else: g.add_ult(p, dt * D.ULT_FIGHT)   # time alone charges it, fight or no fight (user's choice)

static func pan_slam(g, p) -> void:
	var c: Vector2 = p.pos
	var R0 = 230.0
	for e in g.enemies:
		if e.dead or e.state == "spawn" or c.distance_to(e.pos) > R0: continue
		g.damage_enemy(e, 14 * p.dmg_mul, e.pos - c, false, p)
		if e.dead: g.story_add("pan")
		e.kb += (e.pos - c).normalized() * 420; e.slow_t = maxf(e.slow_t, 1.5)
	if g.boss_hittable() and c.distance_to(g.boss.pos) < R0 + g.boss.r: Bosses.damage(g, 30 * p.dmg_mul, false, false, p)
	for pr in g.room.props.duplicate():
		if c.distance_to(Vector2((pr.tx + 0.5) * D.TILE, (pr.ty + 0.5) * D.TILE)) < R0: g.hit_prop(pr, 99)
	for i in range(g.ebul.size() - 1, -1, -1):
		if g.ebul[i].pos.distance_to(c) < 330:
			g.puff(g.ebul[i].pos, Color.WHITE, 0.6); g.ebul.remove_at(i)
	for i in 3: g.add_part({"pos": c, "type": "wave", "size": 200.0 + i * 90, "life": 0.45 + i * 0.12, "col": D.skin_col(p, Color("#ffdf5a")) if i == 1 else Color.WHITE})
	for i in 28:
		var a = g.rng.randf() * TAU
		var s = g.rng.randf_range(150, 420)
		g.add_part({"pos": c, "vel": Vector2(cos(a) * s, sin(a) * s * 0.5), "type": "puff", "size": g.rng.randf_range(8, 15), "life": g.rng.randf_range(0.4, 0.8), "col": Color(g.theme.dust), "drag": 4.0})
	g.add_part({"pos": c + Vector2(0, -20), "type": "flare", "size": 110.0, "life": 0.3, "col": D.skin_col(p, Color("#fff1b0"))})
	if p.skin != "":
		var fx: Array = D.SKIN_FX.get(p.skin, ["star", ["#ffffff"]])
		for i in 28:
			var a = i / 28.0 * TAU
			g.add_part({"pos": c, "vel": Vector2(cos(a) * 520, sin(a) * 300), "type": "icon", "size": 6.0, "life": 0.7, "col": Color(fx[1][i % fx[1].size()]), "drag": 2.2, "p2": Vector2(FxView.ICON_ORDER.find(fx[0]), 0)})
	g.splat(c + Vector2(0, 4), 60, Color(0.16, 0.08, 0.12, 0.3))
	g.flash_light(c, D.skin_col(p, Color(1, 0.9, 0.6)), 1.2, 1.6)   # a local light, not a whole-screen wash
	g.sfx("bigslam"); g.add_shake(18); g.hitstop = 0.08

## Brutus's four orbiting cleavers (also used by the renderer).
static func cleaver_pos(g, p, i: int) -> Vector2:
	var a = g.t * 6 + i * TAU / 4
	return p.pos + Vector2(cos(a) * 76, -20 + sin(a) * 46)

static func _cleaver_tick(g, p, dt: float) -> void:
	if g.boss: g.boss.cleave_cd = g.boss.get("cleave_cd", 0.0) - dt
	for i in 4:
		var c = cleaver_pos(g, p, i)
		for e in g.enemies:
			if not e.dead and e.state != "spawn" and e.cleave_cd <= 0 and c.distance_to(e.pos + Vector2(0, -e.r)) < e.r + 22:
				e.cleave_cd = 0.2; g.damage_enemy(e, 2.5 * p.dmg_mul, e.pos - p.pos, false, p); g.sfx("slice")
		if g.boss_hittable() and g.boss.cleave_cd <= 0 and c.distance_to(Vector2(g.boss.pos.x, g.boss.pos.y - g.boss.r)) < g.boss.r + 22:
			g.boss.cleave_cd = 0.2; Bosses.damage(g, 2.5 * p.dmg_mul, false, false, p); g.sfx("slice")
		for j in range(g.ebul.size() - 1, -1, -1):
			if c.distance_to(g.ebul[j].pos) < 28:
				g.puff(g.ebul[j].pos, Color.WHITE, 0.6); g.ebul.remove_at(j); g.story_add("swat")

static func _ease(k: float) -> float:
	return 1.0 - pow(1.0 - k, 3)

static func _target_ok(g, tg) -> bool:
	if tg is String: return g.boss_hittable()
	return not tg.dead

## Yuki blinks from veggie to veggie, slicing each, then returns to where she started.
static func omakase_tick(g, p, dt: float) -> void:
	var s: Dictionary = p.ult_seq
	s.t += dt
	p.iframes = maxf(p.iframes, 0.3); p.moving = true; p.walk_t += dt
	var fc: Color = D.skin_col(p, Color("#9fc0ff"))   # Kitsune Yuki dances in blue foxfire
	g.add_part({"pos": p.pos, "type": "ghost", "life": 0.45 if p.skin != "" else 0.3, "size": 1.0, "col": fc})
	if p.skin != "": g.skin_burst(p.skin, p.pos + Vector2(0, -22), 1, 50.0, true)
	if not s.back:
		var tg = s.targets[s.i] if s.i < s.targets.size() else null
		while tg != null and not _target_ok(g, tg):
			s.i += 1; s.t = 0.0; s.from = p.pos
			tg = s.targets[s.i] if s.i < s.targets.size() else null
		if tg == null:
			s.back = true; s.t = 0.0; s.from = p.pos
			return
		var is_boss = tg is String
		var tpos: Vector2 = g.boss.pos if is_boss else tg.pos
		var tr: float = g.boss.r if is_boss else tg.r
		var k = minf(1.0, s.t / 0.085)
		var dest = tpos + Vector2(0, 4)
		p.pos = s.from.lerp(dest, _ease(k))
		p.facing = 1 if dest.x >= s.from.x else -1
		p.aim = 0.0 if p.facing > 0 else PI
		if k >= 1:
			if is_boss: Bosses.damage(g, 14 * p.dmg_mul, false, false, p)
			else: g.damage_enemy(tg, 9 * p.dmg_mul, dest - s.from, false, p)
			g.add_part({"pos": tpos + Vector2(0, -tr), "type": "slash", "size": tr * 3.4, "life": 0.25, "rot": g.rng.randf_range(-0.8, 0.8), "col": Color.WHITE if p.skin == "" else fc})
			if p.skin != "":
				g.add_part({"pos": tpos + Vector2(0, -tr), "type": "slash", "size": tr * 4.2, "life": 0.3, "rot": g.rng.randf_range(0.8, 2.3), "col": Color.WHITE})
				g.skin_burst(p.skin, tpos + Vector2(0, -tr), 10, 220.0, true)
				g.flash_light(tpos, fc, 0.6, 0.9)
				for j in 5: g.add_part({"pos": tpos + Vector2(g.rng.randf_range(-tr, tr), -g.rng.randf_range(0, tr * 2)), "vel": Vector2(0, -g.rng.randf_range(30, 90)), "type": "star", "size": g.rng.randf_range(4, 7), "life": 0.5, "col": fc, "drag": 2.0})
			g.sfx("slice"); g.add_shake(4); g.hitstop = maxf(g.hitstop, 0.03)
			s.i += 1; s.t = 0.0; s.from = p.pos
			if s.i >= s.targets.size(): s.back = true
	else:
		var k = minf(1.0, s.t / 0.14)
		p.pos = s.from.lerp(s.start, _ease(k))
		if k >= 1:
			p.ult_seq = null; p.moving = false; p.iframes = maxf(p.iframes, 0.5); p.warp += 1; p.remote_t = 0.0   # a guest picks up from here
			g.add_part({"pos": p.pos, "type": "wave", "size": 120.0, "life": 0.35, "col": D.skin_col(p, Color("#3a6ad6"))})
			if p.skin != "": g.skin_burst(p.skin, p.pos + Vector2(0, -24), 24, 280.0, true)

## Nonna's pot: fires homing meatballs at the nearest veggie.
## Dr. Fizz's Liquid Nitrogen: every veggie in the room freezes solid (D.NITRO_T), enemy shots shatter, and a
## boss slows to half speed for as long.
static func freeze_all(g, p) -> void:
	g.sfx("freeze"); g.add_shake(5)
	var ic: Color = D.skin_col(p, Color("#dff6ff"))   # Cosmo Fizz freezes in violet space cold
	g.add_part({"pos": p.pos, "type": "wave", "size": 900.0, "life": 0.7, "col": D.skin_col(p, Color("#9fe6ff"))})
	for e in g.enemies:
		if e.dead or e.state == "spawn": continue
		e.stun_t = maxf(e.stun_t, D.NITRO_T); e.frost_t = D.NITRO_T
		if p.skin != "": g.skin_burst(p.skin, e.pos + Vector2(0, -e.r), 4, 120.0, true)
		for i in 3: g.puff(e.pos + Vector2(g.rng.randf_range(-e.r, e.r), -g.rng.randf_range(0, e.r * 2)), ic, 1.0)
	for b in g.ebul: g.puff(b.pos, ic, 0.7)
	g.ebul.clear()
	if g.boss != null and not g.boss.dead: g.boss["chill_t"] = D.NITRO_T

## Pip's Food Fight helpers: run at the nearest veggie, stop a throw away and pelt it with meatballs;
## with nothing to chase they trot around Pip.
static func _helper_tick(g, tt: Dictionary, dt: float) -> void:
	var o = tt.owner
	var hand: Vector2 = tt.pos + Vector2(0, -14)
	var tg = g.nearest_foe(hand, 600)
	tt.ang += dt * 1.5
	var goal: Vector2 = tg if tg != null else o.pos + Vector2.from_angle(tt.ang) * 50
	var d: Vector2 = goal - tt.pos
	if d.length() > (130.0 if tg != null else 12.0) and not tt.get("still", false):
		tt.pos = World.move_box(g.room, tt.pos, d.normalized() * 210.0 * dt, 8.0)[0]
	if tg == null or tt.cd > 0 or hand.distance_to(tg) > 420: return
	tt.cd = tt.get("rate", 0.5); tt.recoil = 1.0
	var a = (tg - hand).angle()
	var b = Game.Bullet.new()
	var sh: Dictionary = tt.get("shot", {})   # a legendary weapon's helper fires its own shot (Game.ally)
	b.vel = Vector2.from_angle(a) * 480; b.r = 6.0; b.dmg = sh.get("dmg", 1.2) * o.dmg_mul
	b.life = 1.0; b.kind = sh.get("kind", "blob"); b.key = sh.get("key", "meatball"); b.col = Color(sh.get("col", "#9a5530")); b.w = sh if sh.size() else D.MEATBALL
	b.pos = hand; b.r0 = b.r; b.dmg_mul = o.dmg_mul; b.rot = a; b.owner = o
	g.pbul.append(b)

## Tex's Smoke Out: the cloud trails him; veggies inside forget the chefs and turn on each other while they
## smolder, and enemy shots that drift in fizzle out.
static func _smoke_tick(g, tt: Dictionary, dt: float) -> void:
	var o = tt.owner
	tt.pos = tt.pos.lerp(o.pos, 1 - exp(-6 * dt))
	for e in g.enemies:
		if e.dead or e.state == "spawn" or e.pos.distance_to(tt.pos) > D.SMOKE_R: continue
		e.charm_t = maxf(e.charm_t, 0.8)
		if e.burn_t < 0.3:
			e.burn_t = 1.0; e.burn_dps = maxf(e.burn_dps, 0.8 * o.dmg_mul)
	for i in range(g.ebul.size() - 1, -1, -1):
		if g.ebul[i].pos.distance_to(tt.pos) < D.SMOKE_R:
			g.puff(g.ebul[i].pos, Color(0.72, 0.7, 0.76), 0.8); g.ebul.remove_at(i)
	if g.rng.randf() < dt * 8:
		g.puff(tt.pos + Vector2.from_angle(g.rng.randf() * TAU) * g.rng.randf_range(20, D.SMOKE_R * 0.85), Color(0.75, 0.73, 0.78), 1.6)

## Mei's Wok Tornado: drags every veggie in D.TORNADO_R toward its eye and scorches what's close (a boss too).
static func _tornado_tick(g, tt: Dictionary, dt: float) -> void:
	var o = tt.owner
	for e in g.enemies:
		if e.dead or e.state == "spawn" or e.kind == "cone": continue
		var d: Vector2 = tt.pos - e.pos
		var L = d.length()
		if L < D.TORNADO_R and L > 10: e.kb += d / L * 1500.0 * dt
	if tt.cd <= 0:
		tt.cd = 0.3
		for e in g.enemies.duplicate():
			if e.dead or e.state == "spawn" or e.pos.distance_to(tt.pos) > 74: continue
			g.damage_enemy(e, 1.3 * o.dmg_mul, Vector2.ZERO, false, o)
			e.burn_t = maxf(e.burn_t, 1.5); e.burn_dps = maxf(e.burn_dps, 1.0 * o.dmg_mul)
			if tt.get("skin", "") != "" and g.rng.randf() < 0.5:
				var sc: Color = Color(D.SKINS[tt.skin].col)
				g.add_part({"pos": e.pos + Vector2(0, -60), "type": "slash", "size": 130.0, "life": 0.18, "rot": PI / 2 + g.rng.randf_range(-0.2, 0.2), "col": Color.WHITE if D.SKINS[tt.skin].get("bolts", false) else sc})
				g.skin_burst(tt.skin, e.pos + Vector2(0, -e.r), 3, 140.0, true)
		if g.boss_hittable() and g.boss.pos.distance_to(tt.pos) < 74 + g.boss.r: Bosses.damage(g, 1.3 * o.dmg_mul, false, false, o)
	if g.rng.randf() < dt * 24:
		var a = g.rng.randf() * TAU
		g.add_part({"pos": tt.pos + Vector2(cos(a) * 40, -g.rng.randf_range(10, 90)), "vel": Vector2(-sin(a) * 160, g.rng.randf_range(-120, -40)), "type": "ember", "size": g.rng.randf_range(2, 4), "life": 0.5, "col": Color(D.SKINS[tt.skin].funnel[1]) if D.SKINS.has(tt.get("skin", "")) and D.SKINS[tt.skin].has("funnel") else Color("#ff8a2a"), "drag": 1.0})

## A planted Salt Shaker: a little fan of salt at the nearest veggie in range.
static func _shaker_tick(g, tt: Dictionary) -> void:
	if tt.cd > 0: return
	var w: Dictionary = D.WEAPONS.salt
	var muzzle: Vector2 = tt.pos + Vector2(0, -30)
	var tg = g.nearest_foe(muzzle, w.turret.range)
	if tg == null:
		tt.cd = 0.15
		return
	tt.cd = 1.0 / w.turret.rate; tt.recoil = 1.0
	var o = tt.owner
	var dm: float = o.dmg_mul * (1.0 + D.LV_DMG * int(o.wlv.get("salt", 0)))
	var a0 = (tg - muzzle).angle()
	for i in w.count:
		var a = a0 + w.fan * (float(i) / (w.count - 1) - 0.5) + g.rng.randf_range(-w.spread, w.spread)
		var b = Game.Bullet.new()
		b.pos = muzzle; b.vel = Vector2.from_angle(a) * w.speed; b.r = w.r; b.r0 = w.r; b.dmg = w.dmg * dm; b.dmg_mul = dm
		b.life = w.life; b.kind = w.kind; b.key = "salt"; b.col = Color(w.col); b.w = w; b.rot = a; b.owner = o
		g.pbul.append(b)
	g.sfx(w.sfx)

## Slow Cooker: every cooker.tick s it simmers each veggie in its steam (the slowing is game._stew_k).
static func _cooker_tick(g, tt: Dictionary, dt: float) -> void:
	var w: Dictionary = D.WEAPONS.cooker
	if g.rng.randf() < dt * 6: g.puff(tt.pos + Vector2.from_angle(g.rng.randf() * TAU) * g.rng.randf_range(10, w.cooker.r * 0.8) + Vector2(0, -10), Color(1, 0.95, 0.9), 1.2)
	if tt.cd > 0: return
	tt.cd = w.cooker.tick
	var o = tt.owner
	var dm: float = o.dmg_mul * (1.0 + D.LV_DMG * int(o.wlv.get("cooker", 0)))
	for e in g.enemies.duplicate():
		if not e.dead and e.state != "spawn" and e.pos.distance_to(tt.pos) < w.cooker.r: g.damage_enemy(e, w.dmg * dm, Vector2.ZERO, false, o, true)

## Cardboard Chef Cutout: broken or out of time, it bursts into confetti that dazes the veggies around it.
static func _decoy_burst(g, tt: Dictionary) -> void:
	var c: Vector2 = tt.pos + Vector2(0, -26)
	var dc: Dictionary = D.WEAPONS.cutout.decoy
	g.explode_at(c, dc.r, tt.dmg, Color("#ffdf5a"), tt.owner, dc.stun, false)
	for i in 24: g.add_part({"pos": c, "vel": Vector2.from_angle(g.rng.randf() * TAU) * g.rng.randf_range(120, 320), "type": "confetti", "size": g.rng.randf_range(5, 9), "life": 0.9, "col": Color(D.SPRINKLES.pick_random()), "drag": 2.0})
	g.add_part({"pos": c, "type": "ring", "size": dc.r, "life": 0.35, "col": Color("#ffdf5a")})
	g.sfx("pop"); g.float_text(c + Vector2(0, -44), "TA-DA!", Color("#ffdf5a"), 0.9, 18)

static func update_turrets(g, dt: float) -> void:
	for i in range(g.turrets.size() - 1, -1, -1):
		var tt: Dictionary = g.turrets[i]
		tt.t -= dt; tt.cd -= dt; tt.recoil = maxf(0, tt.recoil - dt * 6)
		if tt.t <= 0:
			if tt.get("kind", "") == "decoy" and not tt.get("pot", false): _decoy_burst(g, tt)
			if tt.get("kind", "") == "puppet": g.puppet_pop(tt)
			for k in 8: g.puff(tt.pos + Vector2(g.rng.randf_range(-20, 20), -10 + g.rng.randf_range(-10, 10)), Color.WHITE, 1.0)
			g.turrets.remove_at(i)
			continue
		if tt.get("skin", "") != "" and g.rng.randf() < dt * (30.0 if tt.get("kind", "") == "tornado" else 8.0):
			var h = g.rng.randf()
			var a = g.rng.randf() * TAU
			var up: bool = tt.get("kind", "") == "tornado"
			var at: Vector2 = tt.pos + (Vector2(cos(a) * (16 + h * 60), -12 - h * 150) if up else Vector2(cos(a) * 26, sin(a) * 12 - 16))
			var fx: Array = D.SKIN_FX.get(tt.skin, ["star", ["#ffffff"]])
			g.add_part({"pos": at, "vel": Vector2(-sin(a) * 200, -60) if up else Vector2(0, -50), "type": "icon", "size": 6.0, "life": 0.6, "col": Color(fx[1].pick_random()), "drag": 1.5, "p2": Vector2(FxView.ICON_ORDER.find(fx[0]), 0)})
		if tt.get("kind", "") == "helper":
			_helper_tick(g, tt, dt)
			continue
		if tt.get("kind", "") == "puppet":   # Puppet Master Ladle: dangles in a slow ring around its chef (it only fires with the ladle)
			if not tt.owner.weapons.has("puppet"): tt.t = 0.0   # the ladle was dropped or traded: its puppets go (user: they trailed along doing nothing)
			tt.ang += dt * 0.9
			tt.pos = tt.pos.lerp(tt.owner.pos + Vector2(cos(tt.ang) * 72, sin(tt.ang) * 34 + 6), 1 - exp(-4 * dt))
			continue
		if tt.get("kind", "") == "smoke":
			_smoke_tick(g, tt, dt)
			continue
		if tt.get("kind", "") == "tornado":
			_tornado_tick(g, tt, dt)
			continue
		if tt.get("kind", "") == "shaker":
			_shaker_tick(g, tt)
			continue
		if tt.get("kind", "") == "cooker":
			_cooker_tick(g, tt, dt)
			continue
		if tt.get("kind", "") == "decoy":   # Cardboard Chef Cutout: just stands there, soaking up veggie attention
			tt.inv -= dt
			continue
		var drone = tt.get("kind", "") == "drone"
		if drone:   # pizza drone: circles its chef
			tt.ang += dt * 1.6
			var spot: Vector2 = tt.owner.pos + Vector2(cos(tt.ang) * 46, sin(tt.ang) * 20 + 8)
			tt.pos = tt.pos.lerp(spot, 1 - exp(-5 * dt))
		if tt.cd > 0: continue
		var muzzle: Vector2 = tt.pos + Vector2(0, -66 if drone else -30)
		var tg = g.nearest_foe(muzzle, 560)
		if tg == null:
			tt.cd = 0.15
			continue
		tt.recoil = 1.0
		var a = (tg - muzzle).angle()
		var o = tt.owner
		var b = Game.Bullet.new()
		if drone:
			var w: Dictionary = D.WEAPONS.drone
			tt.cd = 1.0 / w.drone.rate
			b.vel = Vector2.from_angle(a) * w.speed; b.r = w.r; b.dmg = w.dmg * o.dmg_mul * (1.0 + D.LV_DMG * int(o.wlv.get("drone", 0))); b.life = w.life; b.kind = w.kind; b.key = "drone"; b.col = Color(w.col); b.w = w
		else:
			tt.cd = 0.22
			b.vel = Vector2.from_angle(a) * 520; b.r = 7.0; b.dmg = 1.6 * o.dmg_mul
			b.life = 1.3; b.kind = "blob"; b.key = "meatball"; b.col = Color("#9a5530"); b.w = D.MEATBALL
		b.pos = muzzle; b.r0 = b.r; b.dmg_mul = o.dmg_mul; b.rot = a; b.owner = o
		g.pbul.append(b)
		g.sfx("pop")
