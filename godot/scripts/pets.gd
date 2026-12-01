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
	var px = _px_frames(pt.kind)
	if px.is_empty(): return
	_px_draw(ci, r, pt, t, mod, px)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# ------------------------------------------------------------------ pixel pets
# Hand-drawn frames (tools/pixel/pets.py exports assets/pixel/pets/<kind>_<frame>.png): "idle", "move" (alternates
# while moving) and Shelly's "block". Hops are whole pixels; Whisk's pounce stretches the frame by two pixels.
static var _px = {}

static func _px_frames(kind: String) -> Dictionary:
	if _px.has(kind): return _px[kind]
	var a = {}
	for fr in ["idle", "move", "block"]:
		var path = "res://assets/pixel/pets/%s_%s.png" % [kind, fr]
		if not ResourceLoader.exists(path): continue
		var img = (load(path) as Texture2D).get_image()
		img.convert(Image.FORMAT_RGBA8)
		a[fr] = Veggies._px_set(img)
		var st = img.duplicate()
		st.resize(img.get_width() + 2, maxi(1, img.get_height() - 2), Image.INTERPOLATE_NEAREST)
		a[fr + "_long"] = Veggies._px_set(st)
	_px[kind] = a
	return a

static func _px_draw(ci: CanvasItem, r: Dictionary, pt: Dictionary, t: float, mod: Color, a: Dictionary) -> void:
	var ph: float = r.get("phase", 0.0)
	var moving = r.get("spd", 0.0) > 20
	var step = int(ph / PI) % 2 == 1
	var k = Puppet.PX * pt.get("s", 1.0)
	var fr = "move" if moving and step else "idle"
	var up = 0.0   # game units off the floor
	match pt.kind:
		"peep": up = round(absf(sin(ph)) * (3.0 if moving else 1.0)) * k
		"whisk":
			if pt.state == "pounce":
				fr = "idle_long"; up = 6.0 * k
			elif moving: up = round(absf(sin(ph))) * k
		"buzz":
			fr = "move" if int(t * 20.0) % 2 == 0 else "idle"
			up = snappedf((16.0 if pt.get("icon", false) else 42.0) * pt.get("s", 1.0) + sin(t * 5.0) * 4.0, Puppet.PX)
		"shelly":
			if pt.act > 0.5: fr = "block"
	var f: Dictionary = a.get(fr, a.idle)
	var sz: Vector2 = f.size
	ci.draw_set_transform_matrix(Transform2D(0.0, Puppet._snap(pt.pos) - Vector2(0, up)) * Transform2D(0.0, Vector2(pt.face * k, k), 0.0, Vector2.ZERO))
	ci.draw_texture_rect(f.tex, Rect2(Vector2(-floor(sz.x / 2), -sz.y), sz), false, mod)

## A pet for menus: idling in place at `at`, scaled by s.
static func draw_icon(ci: CanvasItem, id: String, at: Vector2, s: float, t: float) -> void:
	var r = {"phase": t * 2.0, "spd": 0.0, "lean": 0.0, "tail": sin(t * 1.7) * 0.4, "blink": -0.05 if fmod(t, 3.3) < 0.1 else 1.0}
	draw(ci, r, {"kind": id, "pos": at, "face": 1.0, "state": "follow", "act": 0.0, "s": s, "icon": true}, t, Color.WHITE)
