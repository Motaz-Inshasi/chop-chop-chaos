class_name EnemyAI
extends RefCounted
## How each veggie behaves (the first 13 are a port of the AI table in src/game.js; the Sushi Bar four are new).
## g is the Game; tg is the chef this veggie is going after (the nearest one still standing).

static func run(g, e, dt: float, tg, dv: Vector2, d: float) -> void:
	match e.kind:
		"tomato": _tomato(g, e, dt, tg, dv, d)
		"onion": _onion(g, e, dt, tg, d)
		"egg": _egg(g, e, dt, tg, d)
		"sausage": _sausage(g, e, dt, dv, d)
		"broccoli": _broccoli(g, e, dt, tg, d)
		"carrot": _carrot(g, e, dt, tg, d)
		"cone": _cone(g, e, dt, tg, d)
		"pea", "peaMini": chase(g, e, dt, tg)
		"jalapeno": _jalapeno(g, e, dt, tg)
		"burger": _burger(g, e, dt, tg, d)
		"mouse": _mouse(g, e, dt, tg, dv, d)
		"bubbly": _bubbly(g, e, dt, tg, d)
		"mimic": _mimic(g, e, dt, tg, dv, d)
		"maki": _maki(g, e, dt, tg)
		"shrimp": _shrimp(g, e, dt, tg, dv, d)
		"octopus": _octopus(g, e, dt, tg, d)
		"puffer": _puffer(g, e, dt, tg, d)
		"garlic": _garlic(g, e, dt, tg, d)
		"cob": _cob(g, e, dt, tg, d)
		"lobster": _lobster(g, e, dt, tg, dv, d)
		"scoop": _scoop(g, e, dt, tg)
		"tentacle": _tentacle(g, e, dt, tg, d)
		"wheel": _wheel(g, e, dt)

## How fast veggies get their attacks ready: 10% quicker in each kitchen after the first.
static func tempo(g) -> float:
	return D.VEG_TEMPO * (1 + 0.1 * g.fi)

static func sees(g, a: Vector2, b: Vector2) -> bool:
	return World.los(g.room, a, b)

static func chase(g, e, dt: float, tg, mul = 1.0) -> void:
	var a: float
	if not sees(g, e.pos + Vector2(0, -6), tg.pos + Vector2(0, -6)):
		var fd = World.flow_dir(g.room, e.pos)
		a = (tg.pos - e.pos).angle() if fd == null else fd
	else: a = (tg.pos - e.pos).angle()
	g.move_e(e, Vector2.from_angle(a) * e.speed * mul * dt)

## Keep about `pref` away from the chef and circle around them.
static func strafe(g, e, dt: float, tg, pref: float) -> void:
	var dv: Vector2 = tg.pos - e.pos
	var d = maxf(dv.length(), 1.0)
	if d > pref + 50 or not sees(g, e.pos + Vector2(0, -6), tg.pos + Vector2(0, -6)):
		chase(g, e, dt, tg)
		return
	var acc = Vector2.ZERO
	if d < pref - 40: acc -= dv / d
	var s = 1.0 if sin(e.t * 0.9 + e.wob) > 0 else -1.0
	acc += Vector2(-dv.y, dv.x) / d * s * 0.8
	g.move_e(e, acc.normalized() * e.speed * dt)

static func _tomato(g, e, dt: float, tg, dv: Vector2, d: float) -> void:
	if e.state == "idle":
		chase(g, e, dt, tg); e.st -= dt
		if e.st <= 0:
			if d < 300 and sees(g, e.pos + Vector2(0, -10), tg.pos + Vector2(0, -10)):
				e.state = "wind"; e.st = 0.5
			else: e.st = 0.5
	elif e.state == "wind":
		e.st -= dt; e.dir = dv.angle()
		if e.st <= 0:
			e.state = "charge"; e.st = 0.55; g.sfx("whoosh")
	elif e.state == "charge":
		e.st -= dt
		var hit = g.move_e(e, Vector2.from_angle(e.dir) * 400 * dt)
		if g.rng.randf() < 0.5: g.puff(e.pos, Color("#ffd9d0"), 0.5)
		if hit:
			e.state = "stun"; e.st = 0.7; g.add_shake(3); g.sfx("bonk")
		elif e.st <= 0:
			e.state = "idle"; e.st = g.rng.randf_range(1.2, 2)
	elif e.state == "stun":
		e.st -= dt
		if e.st <= 0:
			e.state = "idle"; e.st = g.rng.randf_range(1, 1.8)

static func _onion(g, e, dt: float, tg, d: float) -> void:
	if e.state == "idle":
		strafe(g, e, dt, tg, 200); e.cd -= dt * tempo(g)
		if e.cd <= 0 and d < 480:
			e.state = "cry"; e.st = 0.5
	elif e.state == "cry":
		e.st -= dt
		if e.st <= 0:
			var n = 8 + g.fi * 2
			var off = g.rng.randf() * TAU
			for i in n: g.eshoot(e.pos + Vector2(0, -14), off + float(i) / n * TAU, 150 + g.fi * 15, "tear")
			g.sfx("sob"); e.state = "idle"; e.cd = g.rng.randf_range(2.2, 3.2)

static func _egg(g, e, dt: float, tg, d: float) -> void:
	if e.state == "idle":
		chase(g, e, dt, tg)
		if d < 72:
			e.state = "fuse"; e.st = 0.7; g.sfx("hiss")
	elif e.state == "fuse":
		e.st -= dt
		if e.st <= 0: g.kill_enemy(e)

static func egg_boom(g, e) -> void:
	var c: Vector2 = e.pos + Vector2(0, -e.r)
	var R0 = 78.0 * (1.25 if e.elite else 1.0)
	g.hurt_near(c, R0, 1, 14)
	for o in g.enemies:
		if o != e and not o.dead and o.state != "spawn" and c.distance_to(o.pos + Vector2(0, -o.r)) < R0 + o.r: g.damage_enemy(o, 3, o.pos - c, false)
	g.add_part({"pos": c, "type": "flare", "size": R0 * 1.4, "life": 0.3, "col": Color("#fff1b0")})
	g.add_part({"pos": c + Vector2(0, 12), "type": "wave", "size": R0 * 1.6, "life": 0.35, "col": Color("#ffd23d")})
	g.juice(c, Color("#ffd23d"), 14, 1.2); g.splat(c + Vector2(0, 12), 22, Color("#ffd23d"))
	g.flash_light(c, Color(1, 0.85, 0.4), 1.8, 1.8)
	g.sfx("boom"); g.add_shake(6)

static func _sausage(g, e, dt: float, dv: Vector2, d: float) -> void:
	if e.state == "idle":
		var step = Vector2.from_angle(e.dir) * e.speed * dt
		var o: Vector2 = e.pos
		if g.move_e(e, step):
			if absf(e.pos.x - (o.x + step.x)) > 0.5: e.dir = PI - e.dir
			if absf(e.pos.y - (o.y + step.y)) > 0.5: e.dir = -e.dir
			e.dir += g.rng.randf_range(-0.25, 0.25); g.sfx("boing"); g.puff(e.pos, Color.WHITE, 0.7)
		if g.rng.randf() < dt * 10: g.puff(e.pos - Vector2(cos(e.dir) * 10, 0), Color.WHITE, 0.4)
		e.cd -= dt * tempo(g)
		if e.cd <= 0 and d < 420:
			e.state = "wind"; e.st = 0.6
	elif e.state == "wind":
		e.st -= dt
		if e.st > 0.15: e.dir = dv.angle()   # the aim locks for the last 0.15 s, so a sidestep dodges it
		if e.st <= 0:
			e.state = "zoom"; e.st = ZOOM_T; g.sfx("whoosh")
	elif e.state == "zoom":   # a straight dash at where the chef was, until a wall or ZOOM_T runs out
		e.st -= dt
		var hit = g.move_e(e, Vector2.from_angle(e.dir) * ZOOM_SPEED * dt)
		g.puff(e.pos - Vector2.from_angle(e.dir) * 12, Color("#ffd0b8"), 0.5)
		if hit or e.st <= 0:
			if hit: g.add_shake(3); g.sfx("bonk"); g.puff(e.pos, Color.WHITE, 1.0)
			e.state = "idle"; e.cd = g.rng.randf_range(2.2, 3.4); e.dir += PI   # bounces back off whatever stopped it

const ZOOM_SPEED = 800.0
const ZOOM_T = 0.7

static func _aim(from: Vector2, tg) -> float:
	return (tg.pos + Vector2(0, -14) - from).angle()

static func _broccoli(g, e, dt: float, tg, d: float) -> void:
	if e.state == "idle":
		chase(g, e, dt, tg); e.cd -= dt * tempo(g)
		if e.cd <= 0 and d < 520 and sees(g, e.pos + Vector2(0, -20), tg.pos + Vector2(0, -14)):
			e.state = "flex"; e.st = 0.4
	elif e.state == "flex":
		e.st -= dt
		if e.st <= 0:
			var n = 5 if g.fi >= 2 else 3
			var sp: Vector2 = e.pos + Vector2(0, -20)
			var base = _aim(sp, tg)
			for i in n: g.eshoot(sp, base + (i - (n - 1) / 2.0) * 0.22, 200 + g.fi * 20, "floret")
			g.sfx("eshoot"); e.state = "idle"; e.cd = g.rng.randf_range(1.8, 2.6)

static func _carrot(g, e, dt: float, tg, d: float) -> void:
	if e.state == "idle":
		strafe(g, e, dt, tg, 300); e.cd -= dt * tempo(g)
		if e.cd <= 0 and d < 620 and sees(g, e.pos + Vector2(0, -18), tg.pos + Vector2(0, -14)):
			e.state = "aim"; e.st = 0.85
	elif e.state == "aim":
		e.st -= dt
		var sp: Vector2 = e.pos + Vector2(0, -18)
		if e.st > 0.3: e.aim_a = _aim(sp, tg)
		if e.st <= 0:
			g.eshoot(sp, e.aim_a, 560, "dart"); g.sfx("pew"); e.state = "idle"; e.cd = g.rng.randf_range(2.2, 3.2)

## Ice-cream cone: stands still and lobs scoops.
static func _cone(g, e, dt: float, tg, d: float) -> void:
	if e.state == "idle":
		e.cd -= dt * tempo(g)
		if e.cd <= 0 and d < 560 and sees(g, e.pos + Vector2(0, -30), tg.pos + Vector2(0, -14)):
			e.state = "wind"; e.st = 0.45
	elif e.state == "wind":
		e.st -= dt
		if e.st <= 0:
			var sp: Vector2 = e.pos + Vector2(0, -34)
			var base = _aim(sp, tg)
			var n = 5 if g.fi >= 2 else 3
			for i in n: g.eshoot(sp, base + (i - (n - 1) / 2.0) * 0.16, 210, "scoop")
			g.sfx("eshoot"); e.state = "idle"; e.cd = g.rng.randf_range(1.8, 2.6)

## Jalapeno: weaves toward you and leaves a trail of flames.
static func _jalapeno(g, e, dt: float, tg) -> void:
	chase(g, e, dt, tg, 1 + sin(e.t * 3 + e.wob) * 0.25)
	e.cd -= dt * tempo(g)
	if e.cd <= 0:
		e.cd = 0.35
		g.hazards.append({"pos": e.pos, "r": 18.0, "life": 1.6, "max": 1.6})

## Burger: hops, then lands with a ring of sesame seeds.
static func _burger(g, e, dt: float, tg, d: float) -> void:
	if e.state == "idle":
		chase(g, e, dt, tg); e.cd -= dt * tempo(g)
		if e.cd <= 0 and d < 420:
			e.state = "hop"; e.st = 0.55; g.sfx("jump")
	elif e.state == "hop":
		e.st -= dt
		if e.st <= 0:
			var n = 14 if g.fi >= 2 else 10
			var off = g.rng.randf() * TAU
			for i in n: g.eshoot(e.pos + Vector2(0, -10), off + float(i) / n * TAU, 170, "sesame")
			g.add_part({"pos": e.pos, "type": "wave", "size": 110.0, "life": 0.35, "col": Color.WHITE})
			g.sfx("slam"); g.add_shake(4); e.state = "idle"; e.cd = g.rng.randf_range(2.4, 3.4)

## Kitchen mouse: scurries at you in a zig-zag, then pounces in a straight line when close.
static func _mouse(g, e, dt: float, tg, dv: Vector2, d: float) -> void:
	if e.state == "idle":
		var see = sees(g, e.pos + Vector2(0, -6), tg.pos + Vector2(0, -6))
		var a = dv.angle()
		if not see:
			var fd = World.flow_dir(g.room, e.pos)
			if fd != null: a = fd
		else: a += sin(e.t * 9 + e.wob) * 0.55
		g.move_e(e, Vector2.from_angle(a) * e.speed * dt)
		e.cd -= dt * tempo(g)
		if e.cd <= 0 and d < 170 and see:
			e.state = "pounce"; e.st = 0.3; e.dir = dv.angle(); g.sfx("squeak")
	elif e.state == "pounce":
		e.st -= dt; g.move_e(e, Vector2.from_angle(e.dir) * 430 * dt)
		if e.st <= 0:
			e.state = "idle"; e.cd = g.rng.randf_range(1.3, 2.3)

## Mimic: hops after the chef, chomping; now and then crouches, shivers, and leaps mouth-first.
static func _mimic(g, e, dt: float, tg, dv: Vector2, d: float) -> void:
	if e.state == "idle":
		chase(g, e, dt, tg); e.cd -= dt * tempo(g)
		if e.cd <= 0 and d < 280 and sees(g, e.pos + Vector2(0, -10), tg.pos + Vector2(0, -10)):
			e.state = "crouch"; e.st = 0.45; g.sfx("chest")
	elif e.state == "crouch":
		e.st -= dt; e.dir = dv.angle()
		if e.st <= 0:
			e.state = "leap"; e.st = 0.42; g.sfx("whoosh")
	elif e.state == "leap":
		e.st -= dt
		var hit = g.move_e(e, Vector2.from_angle(e.dir) * 470 * dt)
		if e.st <= 0 or hit:
			e.state = "idle"; e.cd = g.rng.randf_range(1.2, 2.0); g.add_shake(3)
			for i in 5: g.puff(e.pos + Vector2(g.rng.randf_range(-20, 20), 0), Color(g.theme.dust), 0.9)

## Champagne bottle: keeps its distance, shakes, then pops a fast cork at you plus a ring of fizz.
static func _bubbly(g, e, dt: float, tg, d: float) -> void:
	if e.state == "idle":
		strafe(g, e, dt, tg, 260); e.cd -= dt * tempo(g)
		if e.cd <= 0 and d < 560 and sees(g, e.pos + Vector2(0, -40), tg.pos + Vector2(0, -14)):
			e.state = "shake"; e.st = 0.7; g.sfx("fizz")
	elif e.state == "shake":
		e.st -= dt
		if e.st <= 0:
			var sp: Vector2 = e.pos + Vector2(0, -e.r * 3.4)
			g.eshoot(sp, _aim(sp, tg), 470, "cork")
			var n = 10 if e.elite else 7
			var off = g.rng.randf() * TAU
			for i in n: g.eshoot(sp, off + float(i) / n * TAU, 115, "bubble", 3.2)
			for i in 8: g.add_part({"pos": sp, "vel": Vector2(g.rng.randf_range(-80, 80), g.rng.randf_range(-180, -60)), "type": "dot", "size": g.rng.randf_range(2, 3.5), "life": 0.5, "col": Color("#e8fbff")})
			g.sfx("cork"); e.state = "idle"; e.cd = g.rng.randf_range(2.2, 3.2)

# ------------------------------------------------------------------ the Sushi Bar

## Maki roll: rolls in a straight line and bounces off walls; at most every 0.6 s a bounce spits three grains of rice at you.
static func _maki(g, e, dt: float, tg) -> void:
	var step = Vector2.from_angle(e.dir) * e.speed * dt
	var o: Vector2 = e.pos
	e.cd -= dt * tempo(g)
	if g.move_e(e, step):
		if absf(e.pos.x - (o.x + step.x)) > 0.5: e.dir = PI - e.dir
		if absf(e.pos.y - (o.y + step.y)) > 0.5: e.dir = -e.dir
		e.dir += g.rng.randf_range(-0.3, 0.3); g.sfx("boing")
		if e.cd <= 0 and sees(g, e.pos + Vector2(0, -10), tg.pos + Vector2(0, -10)):
			e.cd = 0.6
			var sp: Vector2 = e.pos + Vector2(0, -12)
			var base = _aim(sp, tg)
			for i in 3: g.eshoot(sp, base + (i - 1) * 0.2, 210 + g.fi * 10, "rice")
	if g.rng.randf() < dt * 8: g.puff(e.pos - Vector2(cos(e.dir) * 10, 0), Color.WHITE, 0.4)

## Tempura shrimp: chases you, curls up when close, then springs at you in one long straight leap.
static func _shrimp(g, e, dt: float, tg, dv: Vector2, d: float) -> void:
	if e.state == "idle":
		chase(g, e, dt, tg); e.cd -= dt * tempo(g)
		if e.cd <= 0 and d < 280 and sees(g, e.pos + Vector2(0, -10), tg.pos + Vector2(0, -10)):
			e.state = "curl"; e.st = 0.5
	elif e.state == "curl":
		e.st -= dt; e.dir = dv.angle()
		if e.st <= 0:
			e.state = "spring"; e.st = 0.4; g.sfx("whoosh")
	elif e.state == "spring":
		e.st -= dt
		var hit = g.move_e(e, Vector2.from_angle(e.dir) * 520 * dt)
		if g.rng.randf() < 0.4: g.puff(e.pos, Color("#ffe0a0"), 0.5)
		if hit or e.st <= 0:
			e.state = "idle"; e.cd = g.rng.randf_range(1.4, 2.2); g.add_shake(2)
			for i in 4: g.puff(e.pos + Vector2(g.rng.randf_range(-14, 14), 0), Color("#ffe0a0"), 0.8)

## Octopus: keeps its distance and squirts three blobs of ink; each one leaves a puddle that slows you (Hazards).
static func _octopus(g, e, dt: float, tg, d: float) -> void:
	if e.state == "idle":
		strafe(g, e, dt, tg, 240); e.cd -= dt * tempo(g)
		if e.cd <= 0 and d < 520 and sees(g, e.pos + Vector2(0, -16), tg.pos + Vector2(0, -14)):
			e.state = "squirt"; e.st = 0.55
	elif e.state == "squirt":
		e.st -= dt
		if e.st <= 0:
			var sp: Vector2 = e.pos + Vector2(0, -14)
			var base = _aim(sp, tg)
			for i in 3: g.eshoot(sp, base + (i - 1) * 0.28, 240, "ink", 0.8)
			g.sfx("splat"); e.state = "idle"; e.cd = g.rng.randf_range(2.4, 3.4)

## Pufferfish: drifts toward you; up close it puffs up and bursts (puffer_burst). Shooting it first bursts it too, from afar.
static func _puffer(g, e, dt: float, tg, d: float) -> void:
	if e.state == "idle":
		chase(g, e, dt, tg, 1.0 + sin(e.t * 2.0 + e.wob) * 0.3)
		if d < 110:
			e.state = "puff"; e.st = 0.8; g.sfx("fizz")
	elif e.state == "puff":
		e.st -= dt
		if e.st <= 0: g.kill_enemy(e)

static func puffer_burst(g, e) -> void:
	var c: Vector2 = e.pos + Vector2(0, -e.r)
	var n = 12 if e.elite else 10
	var off = g.rng.randf() * TAU
	for i in n: g.eshoot(c, off + float(i) / n * TAU, 200, "spine")
	g.add_part({"pos": c, "type": "ring", "size": 70.0, "life": 0.3, "col": Color("#ffe9a0")})
	g.sfx("pop"); g.add_shake(3)

# ------------------------------------------------------- one of a kind per kitchen
## Garlic (the pantry): circles you, winds up, then spins on the spot spraying a two-armed spiral of cloves (one arm in the first kitchen).
static func _garlic(g, e, dt: float, tg, d: float) -> void:
	if e.state == "idle":
		strafe(g, e, dt, tg, 220); e.cd -= dt * tempo(g)
		if e.cd <= 0 and d < 480:
			e.state = "wind"; e.st = 0.5; e.aim_a = _aim(e.pos, tg)
	elif e.state == "wind":
		e.st -= dt
		if e.st <= 0:
			e.state = "spin"; e.st = 0.9; e.dir = 0.0
	elif e.state == "spin":
		e.st -= dt; e.dir -= dt
		if e.dir <= 0:
			e.dir = 0.09
			var sp: Vector2 = e.pos + Vector2(0, -14)
			for k in (2 if g.fi > 0 else 1): g.eshoot(sp, e.aim_a + k * PI, 170 + g.fi * 12, "rice")
			e.aim_a += 0.42 if e.wob > PI else -0.42
		if e.st <= 0:
			e.state = "idle"; e.cd = g.rng.randf_range(2.4, 3.4)

## Corn cob (the grill): keeps its distance, steams up, then machine-guns popcorn at you.
static func _cob(g, e, dt: float, tg, d: float) -> void:
	if e.state == "idle":
		strafe(g, e, dt, tg, 260); e.cd -= dt * tempo(g)
		if e.cd <= 0 and d < 560 and sees(g, e.pos + Vector2(0, -22), tg.pos + Vector2(0, -14)):
			e.state = "heat"; e.st = 0.7; g.sfx("hiss")
	elif e.state == "heat":
		e.st -= dt
		if g.rng.randf() < dt * 16: g.puff(e.pos + Vector2(g.rng.randf_range(-8, 8), -30), Color("#fff3c0"), 0.4)
		if e.st <= 0:
			e.state = "pop"; e.st = 0.8; e.dir = 0.0
	elif e.state == "pop":
		e.st -= dt; e.dir -= dt
		if e.dir <= 0:
			e.dir = 0.1
			var sp: Vector2 = e.pos + Vector2(0, -22)
			g.eshoot(sp, _aim(sp, tg) + g.rng.randf_range(-0.16, 0.16), 300 + g.fi * 15, "crumb")
			if g.rng.randf() < 0.4: g.sfx("pop")
		if e.st <= 0:
			e.state = "idle"; e.cd = g.rng.randf_range(2.0, 3.0)

## Lobster (the banquet): turns slowly to face you behind its claws (game.lobster_blocks stops shots from the front),
## raises them, snaps forward, sprays spines, then stands there with its claws open for a moment.
static func _lobster(g, e, dt: float, tg, dv: Vector2, d: float) -> void:
	if e.state == "idle":
		e.dir = rotate_toward(e.dir, dv.angle(), 1.3 * dt)
		if d > 90: g.move_e(e, Vector2.from_angle(e.dir) * e.speed * dt)
		e.cd -= dt * tempo(g)
		if e.cd <= 0 and d < 260:
			e.state = "raise"; e.st = 0.55; g.sfx("clang")
	elif e.state == "raise":
		e.st -= dt; e.dir = rotate_toward(e.dir, dv.angle(), 2.5 * dt)
		if e.st <= 0:
			e.state = "snap"; e.st = 0.3; g.sfx("whoosh")
	elif e.state == "snap":
		e.st -= dt
		var hit = g.move_e(e, Vector2.from_angle(e.dir) * 380 * dt)
		if e.st <= 0 or hit:
			var sp: Vector2 = e.pos + Vector2(0, -12)
			for i in 5: g.eshoot(sp, e.dir + (i - 2) * 0.25, 230 + g.fi * 10, "spine")
			g.sfx("slam"); g.add_shake(3)
			e.state = "open"; e.st = 1.0
	elif e.state == "open":   # claws open: no shield
		e.st -= dt
		if e.st <= 0:
			e.state = "idle"; e.cd = g.rng.randf_range(1.6, 2.4)
	e.look = Vector2.from_angle(e.dir)

# ---------------------------------------------------------------- boss helpers (see bosses.gd)
## Sundae Supreme's melted scoop: runs from the chef (weaving), then crawls home; getting there heals her.
static func _scoop(g, e, dt: float, tg) -> void:
	var b = g.boss
	e.st -= dt
	if b == null or b.state != "melt" or e.st > 0:
		var away: Vector2 = e.pos - tg.pos
		var a = away.angle() + sin(e.t * 2.5 + e.wob) * 0.9
		g.move_e(e, Vector2.from_angle(a) * e.speed * dt)
		return
	e.state = "home"
	var to: Vector2 = b.pos - e.pos
	if to.length() < b.r * 0.8: Bosses.scoop_home(g, e)
	else: g.move_e(e, to.normalized() * e.speed * 1.2 * dt)

## Kraken Maki's tentacle: rooted, it drags nearby chefs in and slams down at them along a line.
const LASH = 170.0
static func _tentacle(g, e, dt: float, tg, d: float) -> void:
	if e.home == Vector2.ZERO: e.home = e.pos
	e.pos = e.home   # other veggies can't shove it off its root
	var p2: bool = g.boss != null and g.boss.phase2
	for pl in g.players:
		var to: Vector2 = e.pos - pl.pos
		var l = to.length()
		if not pl.dead and l < 280 and l > 40: pl.pos = World.move_box(g.room, pl.pos, to / l * (80.0 if p2 else 60.0) * dt, 12)[0]
	e.st -= dt
	match e.state:
		"wind":
			if e.st <= 0:
				var s = 30.0
				while s < LASH:
					var c: Vector2 = e.pos + Vector2.from_angle(e.aim_a) * s
					g.hurt_near(c, 18, 1)
					if g.rng.randf() < 0.4: g.puff(c, Color("#ff9aac"), 0.7)
					s += 22.0
				g.add_shake(6); g.sfx("slam")
				e.state = "lash"; e.st = 0.25
		"lash":
			if e.st <= 0:
				e.state = "idle"; e.cd = 1.8 if p2 else 2.4
		_:
			e.cd -= dt * tempo(g)
			if e.cd <= 0 and d < LASH + 90:
				e.state = "wind"; e.st = 0.55 if p2 else 0.8; e.aim_a = (tg.pos - e.pos).angle()

## Le Grand Fromage's decoy wheel: rolls and bounces like him (crumbs at every wall) until he calls it off.
static func _wheel(g, e, dt: float) -> void:
	e.cd -= dt * tempo(g)
	var m = Vector2.from_angle(e.aim_a) * e.speed * dt
	var o: Vector2 = e.pos
	e.dir += dt * e.speed / e.r * (1.0 if cos(e.aim_a) >= 0 else -1.0)   # roll spin (drawn in quarter turns)
	if g.rng.randf() < dt * 22: g.puff(e.pos - Vector2(cos(e.aim_a) * e.r, 0), Color(g.theme.dust), 0.7)
	if not g.move_e(e, m): return
	if absf(e.pos.x - (o.x + m.x)) > 0.5: e.aim_a = PI - e.aim_a
	if absf(e.pos.y - (o.y + m.y)) > 0.5: e.aim_a = -e.aim_a
	if e.cd > 0: return
	e.cd = 0.3; g.add_shake(4); g.sfx("slam")
	var n = 12 if g.boss != null and g.boss.phase2 else 8
	var off = g.rng.randf() * TAU
	for i in n: g.eshoot(e.pos + Vector2(0, -e.r), off + i * TAU / n, 150, "crumb")
