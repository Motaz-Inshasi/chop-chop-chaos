class_name Pets
extends RefCounted
## Pets: a little helper at each chef's heels, picked on the Pets screen (D.PETS, bought with stars).
## Peep the chick fetches loot, Whisk the cat pounces, Buzz the bee shoots stingers, Shelly the turtle blocks bullets.
## The logic runs where the game simulates (solo / co-op host); the drawing is a live puppet like the veggies,
## so a co-op guest animates the pets from the host's snapshots.

const INK = Color("#2b1d2e")

static func make(p) -> Dictionary:
	return {"kind": p.pet, "owner": p, "pid": p.pid, "pos": p.pos + Vector2(-30, 12), "face": 1.0, "state": "follow",
		"cd": 0.0, "target": null, "carry": null, "act": 0.0}

## A new room: everyone back at their chef's heels.
static func regroup(g) -> void:
	for pt in g.pets:
		if not pt.has("owner"): continue
		pt.pos = pt.owner.pos + Vector2(-30 * pt.owner.facing, 12); pt.state = "follow"; pt.target = null; pt.carry = null; pt.cd = 0.0

static func update(g, dt: float) -> void:
	for pt in g.pets:
		var o = pt.owner
		pt.cd -= dt * (1 + g.perk("treats")); pt.act = maxf(0.0, pt.act - dt * 3.0)
		var home: Vector2 = o.pos + Vector2(-30 * o.facing, 12)
		match pt.kind:
			"peep": _peep_tick(g, pt, o, home, dt)
			"whisk": _whisk_tick(g, pt, o, home, dt)
			"buzz": _buzz_tick(g, pt, o, dt)
			"shelly": _shelly_tick(g, pt, o, dt)

## Step toward `to`; true once there.
static func _go(pt: Dictionary, to: Vector2, speed: float, dt: float) -> bool:
	var d: Vector2 = to - pt.pos
	var L = d.length()
	if L < 6: return true
	pt.pos += d / L * minf(L, speed * dt)
	if absf(d.x) > 2: pt.face = signf(d.x)
	return false

static func _follow(pt: Dictionary, home: Vector2, dt: float) -> void:
	var L = pt.pos.distance_to(home)
	if L > 12: _go(pt, home, maxf(230.0, L * 4.0), dt)   # never left far behind
	else: pt.face = float(pt.owner.facing)

## Peep: spots loot lying away from the chef, runs over, scoops up what's there (up to 3) and brings it back.
static func _peep_tick(g, pt: Dictionary, o, home: Vector2, dt: float) -> void:
	if pt.state == "fetch":
		if pt.target == null or not g.room.pickups.has(pt.target): pt.state = "follow"
		elif _go(pt, pt.target.pos, 380.0, dt):
			pt.carry = [pt.target]
			for k in g.room.pickups:
				if pt.carry.size() < 3 and k != pt.target and _loot(k) and k.pos.distance_to(pt.pos) < 60: pt.carry.append(k)
			pt.state = "back"; g.sfx("pip")
	elif pt.state == "back":
		var held = pt.carry.filter(func(k): return g.room.pickups.has(k))
		for i in held.size():
			held[i].pos = pt.pos + Vector2(7 * pt.face, -2 - i * 5); held[i].vel = Vector2.ZERO
		if held.is_empty() or _go(pt, o.pos + Vector2(0, 6), 340.0, dt):
			pt.carry = null; pt.state = "follow"; pt.cd = 0.2
	else:
		_follow(pt, home, dt)
		if pt.cd > 0: return
		pt.cd = 0.3
		var best = null
		var bd = 330.0 * 330.0
		for k in g.room.pickups:
			if not _loot(k) or o.pos.distance_to(k.pos) < 90: continue
			var d = o.pos.distance_squared_to(k.pos)
			if d < bd:
				bd = d; best = k
		if best != null:
			pt.target = best; pt.state = "fetch"

static func _loot(k: Dictionary) -> bool:
	return k.type in ["coin", "energy", "heart"] and k.t >= 0.3

## Whisk: every couple of seconds pounces on the nearest veggie for a bite, then trots back.
static func _whisk_tick(g, pt: Dictionary, o, home: Vector2, dt: float) -> void:
	if pt.state == "pounce":
		var e = pt.target
		if e == null or e.dead or not g.enemies.has(e): pt.state = "back"
		elif _go(pt, e.pos, 540.0, dt) or pt.pos.distance_to(e.pos) < e.r + 8:
			g.damage_enemy(e, 2.0 * o.dmg_mul, e.pos - o.pos, false, o); g.sfx("slice"); pt.act = 1.0
			g.add_part({"pos": e.pos + Vector2(0, -e.r), "type": "slash", "size": e.r * 2.6, "life": 0.2, "rot": 0.6, "col": Color.WHITE})
			pt.state = "back"; pt.cd = 2.2
	elif pt.state == "back":
		if _go(pt, home, 360.0, dt): pt.state = "follow"
	else:
		_follow(pt, home, dt)
		if pt.cd > 0: return
		pt.cd = 0.3
		var best = null
		var bd = 240.0 * 240.0
		for e in g.enemies:
			if e.dead or e.state == "spawn": continue
			var d = o.pos.distance_squared_to(e.pos)
			if d < bd:
				bd = d; best = e
		if best != null:
			pt.target = best; pt.state = "pounce"; g.sfx("whoosh")

## Buzz: hovers by the chef's shoulder and stings the nearest veggie.
static func _buzz_tick(g, pt: Dictionary, o, dt: float) -> void:
	_follow(pt, o.pos + Vector2(-26 * o.facing, 4), dt)
	if pt.cd > 0: return
	pt.cd = 0.25
	var m: Vector2 = pt.pos + Vector2(0, -44)
	var tg = g.nearest_foe(m, 380)
	if tg == null: return
	pt.cd = 0.9; pt.act = 1.0
	var b = Game.Bullet.new()
	b.pos = m; b.vel = (tg - m).normalized() * 620; b.r = 4.0; b.r0 = 4.0; b.dmg = 0.8 * o.dmg_mul; b.dmg_mul = o.dmg_mul
	b.life = 0.9; b.kind = "dart"; b.key = "chopstick"; b.col = Color("#ffc23d"); b.w = {"col": "#ffc23d"}; b.rot = b.vel.angle(); b.owner = o
	g.pbul.append(b); g.sfx("pip")

## Shelly: stays tight to the chef and swats away a bullet that gets close, then needs a breather.
static func _shelly_tick(g, pt: Dictionary, o, dt: float) -> void:
	_follow(pt, o.pos + Vector2(-22 * o.facing, 10), dt)
	if pt.cd > 0: return
	var c: Vector2 = o.pos + Vector2(0, -14)
	for i in range(g.ebul.size() - 1, -1, -1):
		if g.ebul[i].pos.distance_to(c) < 70:
			g.puff(g.ebul[i].pos, Color.WHITE, 0.8); g.ebul.remove_at(i)
			g.sfx("clang"); pt.act = 1.0; pt.cd = 3.5
			g.add_part({"pos": c, "type": "ring", "size": 60.0, "life": 0.3, "col": Color("#8fdc7a")})
			return

# ------------------------------------------------------------------ drawing (live puppets)

## Per-frame animation state in the view's rig: hop phase, lean, tail spring, blinking.
static func animate(r: Dictionary, pt: Dictionary, dt: float) -> void:
	var v = Puppet.track(r, pt.pos, dt)
	var spd = v.length()
	r["spd"] = spd
	r["phase"] = r.get("phase", 0.0) + dt * (5.0 + minf(spd, 300.0) / 300.0 * 9.0) * (1.0 if spd > 20 else 0.3)
	Puppet.spring(r, "lean", clampf(v.x * 0.0012, -0.25, 0.25), 160.0, 9.0, dt)
	Puppet.spring(r, "tail", -v.x * 0.01, 110.0, 4.0, dt)
	var bt: float = r.get("blink", 2.0) - dt
	if bt < -0.12: bt = randf_range(1.5, 4.0)
	r["blink"] = bt

static func draw(ci: CanvasItem, r: Dictionary, pt: Dictionary, t: float, mod: Color) -> void:
	var bt: float = r.get("blink", 1.0)
	var k = {"closed": clampf(1.0 - absf(bt + 0.06) / 0.06, 0.0, 1.0) if bt < 0 else 0.0, "moving": r.get("spd", 0.0) > 20,
		"ph": r.get("phase", 0.0), "s": pt.get("s", 1.0) * 1.25}   # a touch bigger than art scale, so they read next to a chef
	match pt.kind:
		"peep": _peep(ci, r, pt, t, k, mod)
		"whisk": _whisk(ci, r, pt, t, k, mod)
		"buzz": _buzz(ci, r, pt, t, k, mod)
		"shelly": _shelly(ci, r, pt, t, k, mod)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

## A pet for menus: idling in place at `at`, scaled by s.
static func draw_icon(ci: CanvasItem, id: String, at: Vector2, s: float, t: float) -> void:
	var r = {"phase": t * 2.0, "spd": 0.0, "lean": 0.0, "tail": sin(t * 1.7) * 0.4, "blink": -0.05 if fmod(t, 3.3) < 0.1 else 1.0}
	draw(ci, r, {"kind": id, "pos": at, "face": 1.0, "state": "follow", "act": 0.0, "s": s, "icon": true}, t, Color.WHITE)

static func _root(ci: CanvasItem, pos: Vector2, rot: float, scl: Vector2) -> Transform2D:
	var m = Transform2D(rot, pos) * Transform2D(0.0, scl, 0.0, Vector2.ZERO)
	ci.draw_set_transform_matrix(m)
	return m

static func _curve(a: Vector2, b: Vector2, c: Vector2) -> PackedVector2Array:
	var pts = PackedVector2Array([a])
	Puppet.quad(pts, a, b, c)
	return pts

static func _tri(a: Vector2, b: Vector2, c: Vector2) -> PackedVector2Array:
	return PackedVector2Array([a, b, c])

## Peep: a round chick that hops, flaps when it runs and leans back while carrying.
static func _peep(ci: CanvasItem, r: Dictionary, pt: Dictionary, t: float, k: Dictionary, mod: Color) -> void:
	var hop = absf(sin(k.ph)) * (6.0 if k.moving else 1.2)
	var sq = Veggies._squash(k.ph, 1.0 if k.moving else 0.4)
	var lean: float = r.get("lean", 0.0) - (0.25 if pt.state == "back" else 0.0) * pt.face
	var base = _root(ci, pt.pos + Vector2(0, -hop), lean, Vector2(pt.face, 1) * sq * k.s)
	var fk = sin(k.ph) * 3.0 if k.moving else 0.0
	var foot = Color(Color("#ff9a2a"), mod.a)
	Puppet.stroke(ci, PackedVector2Array([Vector2(-3 + fk, -4), Vector2(-3 + fk, 0), Vector2(0 + fk, 0)]), 2.2, foot)
	Puppet.stroke(ci, PackedVector2Array([Vector2(3 - fk, -4), Vector2(3 - fk, 0), Vector2(6 - fk, 0)]), 2.2, foot)
	Puppet.shade(ci, Puppet.ell(Vector2(0, -12), 11, 10), Vector2(0, -12), 11, Color("#ffe25a"), mod, 2.0)
	Puppet.fill(ci, Puppet.ell(Vector2(5, -8), 2.2, 1.4), Color(1, 0.45, 0.55, 0.5), mod, 0)
	var wing = (-0.5 + sin(t * 32.0) * 0.6) if k.moving else (-0.2 + sin(t * 3.0) * 0.1)
	ci.draw_set_transform_matrix(base * Transform2D(wing, Vector2(-3, -12)))
	Puppet.shade(ci, Puppet.ell(Vector2(-3, 1), 5.5, 3.8), Vector2(-3, 1), 5.5, Color("#f5bf28"), mod, 1.5)
	ci.draw_set_transform_matrix(base)
	Puppet.stroke(ci, _curve(Vector2(-1, -21), Vector2(-2, -26), Vector2(1, -27)), 1.6, Color(INK, mod.a))
	Puppet.stroke(ci, _curve(Vector2(1, -21), Vector2(2, -25), Vector2(5, -25)), 1.6, Color(INK, mod.a))
	Puppet.fill(ci, _tri(Vector2(9, -15.5), Vector2(16, -13), Vector2(9, -10.5)), Color("#ff9a2a"), mod, 1.4)
	Puppet.eye(ci, Vector2(4, -15), 4.0, Vector2(0.6, 0.0), k.closed, mod)

## Whisk: a ginger cat whose tail swings on a spring; stretches long and leaps when pouncing.
static func _whisk(ci: CanvasItem, r: Dictionary, pt: Dictionary, t: float, k: Dictionary, mod: Color) -> void:
	var pounce = pt.state == "pounce"
	var sq = Vector2(1.25, 0.82) if pounce else Veggies._squash(k.ph, 0.6 if k.moving else 0.15)
	var lift = (12.0 + sin(t * 18.0) * 2.0) if pounce else absf(sin(k.ph)) * (3.0 if k.moving else 0.6)
	var base = _root(ci, pt.pos + Vector2(0, -lift), r.get("lean", 0.0), Vector2(pt.face, 1) * sq * k.s)
	var orange = Color("#f2a65a")
	var sway: float = r.get("tail", 0.0) * 1.2 + sin(t * 3.0) * 0.18
	ci.draw_set_transform_matrix(base * Transform2D(sway, Vector2(-11, -10)))
	var tail = _curve(Vector2(0, 0), Vector2(-9, -3), Vector2(-7, -15))
	Puppet.stroke(ci, tail, 6.0, Color(INK, mod.a)); Puppet.stroke(ci, tail, 3.8, Color(orange, mod.a))
	ci.draw_set_transform_matrix(base)
	for i in 2:
		var lx = -6.0 + i * 11.0
		var step = sin(k.ph + i * PI) * 2.5 if k.moving else 0.0
		Puppet.shade(ci, Puppet.ell(Vector2(lx + step, -2), 2.8, 3.2), Vector2(lx + step, -2), 3.0, orange, mod, 1.4)
	Puppet.shade(ci, Puppet.ell(Vector2(0, -10), 12, 8), Vector2(0, -10), 12, orange, mod, 2.0)
	var stripe = Color(Color("#c9773a"), mod.a)
	Puppet.stroke(ci, _curve(Vector2(-6, -16), Vector2(-5, -12), Vector2(-7, -8)), 1.6, stripe)
	Puppet.stroke(ci, _curve(Vector2(-1, -17), Vector2(0, -13), Vector2(-2, -9)), 1.6, stripe)
	Puppet.fill(ci, _tri(Vector2(4.5, -21), Vector2(6, -30), Vector2(10.5, -23)), orange, mod, 1.4)
	Puppet.fill(ci, _tri(Vector2(10.5, -23), Vector2(14.5, -30), Vector2(16, -20.5)), orange, mod, 1.4)
	Puppet.shade(ci, Puppet.ell(Vector2(10, -17), 8.5, 7.5), Vector2(10, -17), 8.5, orange, mod, 1.8)
	Puppet.eye(ci, Vector2(6.8, -18), 2.6, Vector2(0.7, 0.0), k.closed, mod)
	Puppet.eye(ci, Vector2(14.4, -17.6), 2.6, Vector2(0.7, 0.0), k.closed, mod)
	Puppet.fill(ci, Puppet.ell(Vector2(16.5, -15), 1.4, 1.0), Color("#ff7a9a"), mod, 0)
	var wh = Color(INK, 0.55 * mod.a)
	Puppet.stroke(ci, PackedVector2Array([Vector2(16, -14), Vector2(21, -15)]), 1.2, wh)
	Puppet.stroke(ci, PackedVector2Array([Vector2(16, -13), Vector2(21, -12)]), 1.2, wh)

## Buzz: a bee bobbing in the air with a blur of wings; kicks back a little on each sting.
static func _buzz(ci: CanvasItem, r: Dictionary, pt: Dictionary, t: float, k: Dictionary, mod: Color) -> void:
	var fly = (16.0 if pt.get("icon", false) else 42.0) * k.s + sin(t * 5.0) * 4.0   # lower in menu pictures
	var kickb = 1.0 + pt.act * 0.2
	var base = _root(ci, pt.pos + Vector2(0, -fly), r.get("lean", 0.0) * 1.5, Vector2(pt.face * kickb, 2.0 - kickb) * k.s)
	var fl = absf(sin(t * 38.0))
	for wx in [-2.0, 3.0]:
		ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(1.0, 0.35 + 0.65 * fl), 0.0, Vector2(wx, -6)))
		Puppet.fill(ci, Puppet.ell(Vector2(0, -5), 5, 6.5), Color(0.86, 0.95, 1.0, 0.75), mod, 1.2)
	ci.draw_set_transform_matrix(base)
	Puppet.fill(ci, _tri(Vector2(-9, -1.6), Vector2(-14, 0), Vector2(-9, 1.6)), INK, mod, 0)
	Puppet.shade(ci, Puppet.ell(Vector2.ZERO, 10, 8), Vector2.ZERO, 10, Color("#ffcf4a"), mod, 2.0)
	Puppet.fill(ci, Puppet.ell(Vector2(-3, 0), 1.4, 7.0), INK, mod, 0)
	Puppet.fill(ci, Puppet.ell(Vector2(1.5, 0), 1.4, 7.4), INK, mod, 0)
	Puppet.stroke(ci, _curve(Vector2(6, -6), Vector2(8, -12), Vector2(11, -13)), 1.4, Color(INK, mod.a))
	Puppet.eye(ci, Vector2(6, -1.5), 3.2, Vector2(0.7, 0.0), k.closed, mod)

## Shelly: a turtle that paddles its feet, pulls its head in and flashes its shell when it blocks.
static func _shelly(ci: CanvasItem, r: Dictionary, pt: Dictionary, t: float, k: Dictionary, mod: Color) -> void:
	var sq = Veggies._squash(k.ph, 0.3 if k.moving else 0.08)
	var pulse = 1.0 + pt.act * 0.15
	var base = _root(ci, pt.pos, 0.0, Vector2(pt.face, 1) * sq * pulse * k.s)
	var skin = Color("#b5d67a")
	for i in 2:
		var lx = -7.0 + i * 13.0
		var dy = sin(k.ph + i * PI) * 1.6 if k.moving else 0.0
		Puppet.shade(ci, Puppet.ell(Vector2(lx, -2 + dy), 3.4, 2.6), Vector2(lx, -2 + dy), 3.4, skin, mod, 1.4)
	ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(-pt.act * 5.0 + (sin(t * 2.0) * 0.8), 0)))
	Puppet.shade(ci, Puppet.ell(Vector2(13, -7), 6, 5.2), Vector2(13, -7), 6, skin, mod, 1.6)
	Puppet.eye(ci, Vector2(14.5, -8.5), 2.8, Vector2(0.7, 0.0), k.closed, mod)
	ci.draw_set_transform_matrix(base)
	var shell = PackedVector2Array()
	for i in 15:
		var a = PI + PI * i / 14.0
		shell.append(Vector2(cos(a) * 12.0, -4.0 + sin(a) * 11.0))
	Puppet.shade(ci, shell, Vector2(0, -9), 12, Color("#e8fff0") if pt.act > 0.5 else Color("#6cc456"), mod, 2.0)
	var spot = Color("#4e9a3a")
	Puppet.fill(ci, Puppet.ell(Vector2(-5, -8), 3.0, 2.4), spot, mod, 0)
	Puppet.fill(ci, Puppet.ell(Vector2(2, -11), 3.0, 2.4), spot, mod, 0)
	Puppet.fill(ci, Puppet.ell(Vector2(6, -6), 2.4, 2.0), spot, mod, 0)
	Puppet.fill(ci, Puppet.rrect(-13, -6, 26, 4, 2), Color("#4e9a3a"), mod, 1.6)
