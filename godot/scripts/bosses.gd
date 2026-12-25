class_name Bosses
extends RefCounted
## The five bosses (King Cabbage, Sundae Supreme, Chili Con Carnage, Kraken Maki, Le Grand Fromage):
## the drop-in, phase 2, every attack, the death show, then the dish cloche or the win (port of src/game.js).

const T = D.TILE

static func spawn(g) -> void:
	var d: Dictionary = D.BOSS_DEF[g.area()]
	var by = (D.CY - 0.5) * T if g.me.pos.y > (D.CY + 0.5) * T else (D.CY + 1.5) * T
	var hp: float = D.BOSS_HP[mini(g.fi, D.BOSS_HP.size() - 1)] * 1.2 * (1.5 if g.players.size() > 1 else 1.0) * (1.5 if g.mod == "brawl" else 1.0) * (1.3 if g.spice >= 4 else 1.0) * g.ot_boss() * g.ot_mul()
	g.boss = {"name": d.name, "title": d.title, "kind": d.kind, "color": d.color, "bullet": d.bullet, "r": d.r, "cr": d.r * 0.8, "speed": d.speed,
		"pos": Vector2((D.CX + 0.5) * T, by), "hp": hp, "max_hp": hp, "state": "drop", "st": 0.7, "vz": 0.0, "z": 620.0, "t": 0.0, "flash": 0.0,
		"queue": [], "atk": "", "at": 0.0, "n": 0, "sub": 0, "phase2": false, "spin": 0.0, "cool": 0.0, "land_t": 0.0, "roar_t": 0.0,
		"dead": false, "dying": false, "recent": 0.0, "resist_t": 0.0, "tgt": null, "tgt_t": 0.0, "tx": 0.0, "ty": 0.0, "sx": 0.0, "sy": 0.0,
		"bar_k": 1.0, "aim_a": 0.0, "roll_spin": 0.0, "bounces": 0, "bounce_cd": 0.0, "trail_t": 0.0, "burn_t": 0.0, "burn_dps": 0.0, "burn_tick": 0.0, "glaze_t": 0.0,
		"cleave_cd": 0.0, "target": Vector2(), "leaves": LEAVES if d.kind == "cabbage" else 0, "leaf_hp": 0.0, "bare_t": 0.0,
		"melt_i": 0, "tile_pat": -1, "tile_t": 0.0, "tile_last": 0}
	g.boss.leaf_hp = _leaf_hp(g.boss)
	for q in g.players: q.fin_spent = false   # every boss fight gets its own evolution finisher
	g.cine = {"kind": "intro", "t": 0.0, "dur": 3.6}
	g.banner = null
	g.later(0.5, g.sfx.bind("fall"))

static func _land(g) -> void:
	var b = g.boss
	b.state = "intro"; b.z = 0.0; b.land_t = 0.25; b.roar_t = 1.1
	g.add_shake(20); g.hitstop = 0.08; g.sfx("bigslam"); g.later(0.15, g.sfx.bind("roar"))
	for i in 26:
		var a = g.rng.randf() * TAU
		var s = g.rng.randf_range(120, 380)
		g.add_part({"pos": b.pos, "vel": Vector2(cos(a) * s, sin(a) * s * 0.5), "type": "puff", "size": g.rng.randf_range(8, 16), "life": g.rng.randf_range(0.5, 0.9), "col": Color(g.theme.dust), "drag": 4.0})
	for i in 3: g.add_part({"pos": b.pos, "type": "wave", "size": 160.0 + i * 90, "life": 0.45 + i * 0.15, "col": Color.WHITE if i else Color(g.theme.accent)})
	g.splat(b.pos, 46, Color(0.16, 0.08, 0.12, 0.35))
	g.juice(b.pos + Vector2(0, -b.r), Color(b.color), 18, 1.4)
	g.flash_light(b.pos, Color(1, 0.9, 0.7), 2.2, 2.6)

static func cine_step(g, dt: float) -> void:
	var c = g.cine
	var b = g.boss
	c.t += dt
	if b:
		b.t += dt; b.flash -= dt; b.land_t = maxf(0, b.land_t - dt); b.roar_t = maxf(0, b.roar_t - dt)
	if c.kind == "intro" and b and b.state == "drop":
		b.st -= dt
		if b.st <= 0:
			b.vz -= 3200 * dt; b.z = maxf(0, b.z + b.vz * dt)
			if b.z == 0: _land(g)
	elif c.kind == "enrage" and b:
		b.flash = 0.05 if int(c.t * 14) % 2 else 0.0
		if c.t > 0.1 and not c.get("w1", false):
			c.w1 = true; g.add_part({"pos": b.pos, "type": "wave", "size": 260.0, "life": 0.5, "col": Color("#ff4a3a")})
		if c.t > 0.45 and not c.get("w2", false):
			c.w2 = true; g.add_part({"pos": b.pos, "type": "wave", "size": 340.0, "life": 0.55, "col": Color.WHITE}); g.add_shake(12)
		if g.rng.randf() < dt * 30: g.add_part({"pos": b.pos + Vector2(g.rng.randf_range(-b.r, b.r), -g.rng.randf_range(0, b.r * 2)), "vel": Vector2(0, g.rng.randf_range(-140, -60)), "type": "ember", "size": g.rng.randf_range(2, 4), "life": 0.7, "col": Color("#ff6a3a"), "drag": 0.5})
	elif c.kind == "death" and b:
		c.boom_t = c.get("boom_t", 0.0) - dt
		if c.t < 1.7 and c.boom_t <= 0:
			c.boom_t = 0.13
			var p: Vector2 = b.pos + Vector2(g.rng.randf_range(-b.r, b.r), -b.r + g.rng.randf_range(-b.r, b.r))
			g.juice(p, Color(b.color), 8, 0.9); g.add_part({"pos": p, "type": "ring", "size": 60.0, "life": 0.3, "col": Color.WHITE}); g.glow_burst(p)
			g.flash_light(p, Color(1, 0.9, 0.6), 1.4, 1.2)
			g.add_shake(6); g.sfx("boom" if g.rng.randf() < 0.5 else "splat"); b.flash = 0.06
		if c.t >= 1.7 and not b.dead: _explode(g, b)
	elif c.kind == "evolve": g.evolve_step(c, dt)
	elif c.kind == "fin": g.fin_step(c, dt)
	if c.t >= c.dur:
		var done: String = c.kind
		g.cine = null
		if done == "intro" and b:
			b.state = "idle"; b.st = 0.5
		elif done == "enrage" and b:
			b.state = "idle"; b.st = 0.3; b.flash = 0.0; b.recent = 0.0
			var pool = []
			for k in D.FLOOR_POOL[g.area()]:
				if k != "cone": pool.append(k)
			for i in 2 + g.fi: g.spawn_enemy(pool.pick_random(), World.random_floor_spot(g.room, g.me.pos, 200, g.rng))
			g.sfx("summon")
		elif done == "death": _after(g)
		elif done == "evolve": g.evolve_done(c)

static func _explode(g, b) -> void:
	b.dead = true; g.white_flash = 1.0; g.add_shake(24)
	g.sfx("bossdie"); Snd.jingle("boss"); g.buzz_all(220)
	for i in 7: g.splat(b.pos + Vector2(g.rng.randf_range(-70, 70), g.rng.randf_range(-34, 34)), g.rng.randf_range(22, 40), Color(b.color))
	for i in 4: g.juice(b.pos + Vector2(0, -b.r), Color(b.color), 18, 1.7)
	g.chunks(b.pos + Vector2(0, -b.r), Color(b.color), 16, 1.6)
	for i in 3: g.add_part({"pos": b.pos, "type": "wave", "size": 220.0 + i * 120, "life": 0.5 + i * 0.15, "col": Color(g.theme.accent) if i == 1 else Color.WHITE})
	var cols = [Color("#ffdf5a"), Color("#ef4b3f"), Color("#8fdcc8"), Color.WHITE, Color("#ff8ad8")]
	for i in 50: g.add_part({"pos": b.pos + Vector2(g.rng.randf_range(-60, 60), -b.r * 2), "z": g.rng.randf_range(20, 80), "vel": Vector2(g.rng.randf_range(-260, 260), g.rng.randf_range(-200, 120)), "vz": g.rng.randf_range(200, 520), "g": 700.0, "type": "confetti", "size": g.rng.randf_range(4, 7), "life": g.rng.randf_range(1.4, 2.4), "col": cols.pick_random(), "drag": 1.2})
	g.drop_coins(b.pos, 4)
	g.drop_ingredients(b.pos, D.INGREDIENT_OF.get("boss:" + b.kind, "veg"), 3)
	g.float_text(b.pos + Vector2(0, -b.r * 2.4), "BOSS COOKED!", Color("#ffdf5a"), 2.0, 34)

## After the death show: the last boss wins the run; otherwise a boss chest and the dish cloche appear.
static func _after(g) -> void:
	g.room.cleared = true; g.room.locked = false
	g.revive_all()
	g.boss = null
	if not g.arena.is_empty():   # the Test Kitchen: no chest, no dish, no win; the next wave just comes
		if g.arena.has("ramp"): g.later(0.4, _chest.bind(g, g.room))   # a fresh Overtime: a boss chest to grow the kit
		return
	if g.fi >= D.SLOT_AREAS.size() - 1:   # the last kitchen slot, whichever area it got
		g.later(0.6, g.victory)
		return
	g.later(1.6, Snd.play.bind(g.theme.song))
	g.later(0.4, _rewards.bind(g, g.room))

static func _rewards(g, rr) -> void:
	rr.cloche = {"x": (D.CX + 0.5) * T, "y": (D.CY + 0.5) * T, "open": false, "t": 0.0}
	_chest(g, rr)
	for i in 12: g.puff(Vector2((D.CX + 0.5) * T + g.rng.randf_range(-40, 40), (D.CY + 0.5) * T + g.rng.randf_range(-14, 14)), Color.WHITE, 1.4)
	if g.room == rr: g.save_run()   # a beaten boss stays beaten

static func _chest(g, rr) -> void:
	rr.chest = {"x": (D.CX - 2.5) * T, "y": (D.CY + 0.5) * T + 14, "open": false, "t": 0.0, "tier": "boss"}
	g.sfx("chest")
	for i in 10: g.puff(Vector2(rr.chest.x + g.rng.randf_range(-30, 30), rr.chest.y - 10 + g.rng.randf_range(-10, 10)), Color("#ffdf5a"), 1.2)

## Boss armor: a boss loses at most D.BOSS_DPS_CAP of its max health per second, and phase 1 can't be skipped.
## `raw` (an evolution finisher) goes through the leaves and the cap.
const RESIST = 0.4   # a hit cut below this share of itself shows as armour (ARMOR UP, grey numbers)

static func damage(g, dmg: float, crit: bool, dot = false, owner = null, raw = false) -> void:
	var b = g.boss
	if b == null or b.dead or b.dying or b.state in ["melt", "dive"]: return
	if raw:
		var hit: float = dmg if b.phase2 else minf(dmg, maxf(0, b.hp - b.max_hp * 0.5 + 0.01))
		b.hp -= hit; b.flash = 0.07; g.sfx("hit")
		g.float_text(b.pos + Vector2(g.rng.randf_range(-20, 20), -b.r * 2.3), "CRIT " + g.fmt(hit), Color("#ff3045"), 0.8, 22)
		if b.hp <= 0: _kill(g)
		return
	if owner != null and not dot:   # cursed weapons: the Blackout Lantern's dark doubles it, and a hit feeds the Meat Hook
		if g.in_dark(owner, b.pos): dmg *= D.WEAPONS.lantern.dark.mul; crit = true
		g.feed_hook(owner, D.WEAPONS.hook.hunger.boss)
	if b.leaves > 0:
		_peel(g, b, dmg)
		return
	if b.bare_t > 0: dmg *= BARE_MUL
	if b.get("glaze_t", 0.0) > 0: dmg *= D.GLAZE_DMG
	if g.tex_team and b.burn_t > 0: dmg *= 1.25
	if b.get("shred_t", 0.0) > 0: dmg *= 1.0 + b.shred   # Cheese Grater
	if b.get("timer_t", 0.0) > 0: b.timer_dmg += dmg   # Kitchen Timer
	var cap: float = b.max_hp * D.BOSS_DPS_CAP[mini(g.fi, D.BOSS_DPS_CAP.size() - 1)]
	b.recent += dmg
	var mult: float = cap / b.recent if b.recent > cap else 1.0
	var eff = dmg * mult
	if not b.phase2 and b.hp - eff < b.max_hp * 0.5: eff = maxf(0, b.hp - b.max_hp * 0.5 + 0.01)
	if mult < RESIST: b.resist_t = 1.2
	b.hp -= eff
	if owner is Game.Player and owner.wi < owner.weapons.size() and D.EVOLVE.has(owner.weapons[owner.wi]):
		g.evo_add(owner, owner.weapons[owner.wi], eff / b.max_hp / D.EVO_BOSS_DMG, true)   # hurting a boss with a mythic evolves it too
	if b.flash < -0.2: b.flash = 0.03 if dot else 0.07   # at most one flash every ~0.3 s: steady fire blinks, not a white glow
	if not dot: g.sfx("tink" if mult < RESIST else "hit")
	var col = Color("#b9c4d0") if mult < RESIST else (Color("#ffa04a") if dot else Color.WHITE)
	var tp: Vector2 = b.pos + Vector2(g.rng.randf_range(-20, 20), -b.r * 2.3)
	if crit: g.float_text(tp, "CRIT " + g.fmt(eff), Color("#ffdf5a"), 0.7, 20)
	elif eff >= 1 or g.rng.randf() < 0.3: g.float_text(tp, g.fmt(eff), col, 0.5, 13.0 if mult < RESIST else 15.0)
	if b.hp <= 0: _kill(g)

# ---------------------------------------------------------------- King Cabbage: leaf armour
const LEAVES = 4         # layers wrapped round him; while any is left, hits only tear at the outer one
const LEAF_HP = 0.04     # each layer, as a share of his health
const REGROW = 2         # ...and how many grow back
const BARE_T = [15.0, 12.0]   # (user: 3x slower to grow back) seconds bare (phase 1, 2) before the leaves grow back...
const BARE_MUL = 2.0     # ...taking double damage

static func _leaf_hp(b) -> float:
	return b.max_hp * LEAF_HP

static func _peel(g, b, dmg: float) -> void:
	b.leaf_hp -= dmg
	if b.flash < -0.2: b.flash = 0.05
	if b.leaf_hp > 0: return
	b.leaves -= 1; b.leaf_hp = _leaf_hp(b)
	var c = Vector2(b.pos.x, b.pos.y - b.r)
	g.chunks(c, Color("#5aa84a"), 8, 1.3); g.sfx("splat"); g.add_shake(4)
	g.add_part({"pos": c, "type": "ring", "size": b.r * 2.4, "life": 0.3, "col": Color("#b8ec98")})
	if b.leaves > 0:
		g.float_text(c + Vector2(0, -b.r * 1.6), "LEAF TORN!", Color("#b8ec98"), 0.7, 16)
		return
	b.bare_t = BARE_T[1 if b.phase2 else 0]
	g.float_text(c + Vector2(0, -b.r * 1.7), "PEELED! x2 DAMAGE", Color("#ffdf5a"), 1.4, 24)
	g.sfx("roar"); b.roar_t = 0.6

## Bare time over: half the leaves grow back.
static func _regrow(g, b) -> void:
	b.leaves = REGROW; b.leaf_hp = _leaf_hp(b)
	var c = Vector2(b.pos.x, b.pos.y - b.r)
	for i in 14: g.puff(c + Vector2.from_angle(i * TAU / 14) * b.r, Color("#78c060"), 1.0)
	g.float_text(c + Vector2(0, -b.r * 1.7), "LEAVES GROW BACK", Color("#86cf6a"), 1.0, 18); g.sfx("summon")

static func _kill(g) -> void:
	var b = g.boss
	if b.dying: return
	b.dying = true; b.hp = 0.0; b.z = 0.0; b.atk = ""; b.roar_t = 1.7; g.stats.bosses += 1
	if not g.stats.has("beat"): g.stats.beat = []
	g.stats.beat.append(b.kind)   # the win screen shows them
	g.stats.by["boss:" + b.kind] = int(g.stats.by.get("boss:" + b.kind, 0)) + 1   # for the Veggie Guide
	g.ebul.clear(); g.mortars.clear(); g.hazards.clear(); g.pbul.clear()
	for e in g.enemies: g.kill_enemy(e, true)
	g.enemies.clear()
	Snd.stop(); g.sfx("roar"); g.hitstop = 0.12
	g.cine = {"kind": "death", "t": 0.0, "dur": 3.0}

## In co-op the boss mostly picks on the nearest chef, sometimes switching to a random one.
static func _target(g, dt: float):
	var b = g.boss
	if g.players.size() < 2: return g.me if not g.me.dead else g.nearest_player(g.me.pos)
	b.tgt_t -= dt
	if b.tgt == null or b.tgt.dead or b.tgt_t <= 0:
		var alive = []
		for p in g.players:
			if not p.dead: alive.append(p)
		b.tgt = g.nearest_player(b.pos) if (g.rng.randf() < 0.65 or alive.is_empty()) else alive.pick_random()
		b.tgt_t = g.rng.randf_range(3.5, 5.5)
	return b.tgt

static func update(g, dt: float) -> void:
	var b = g.boss
	if b == null or b.dead or b.dying: return
	var tg = _target(g, dt)
	b.t += dt; b.flash -= dt; b.land_t = maxf(0, b.land_t - dt); b.roar_t = maxf(0, b.roar_t - dt)
	b.recent *= exp(-dt); b.resist_t = maxf(0, b.resist_t - dt); b.bounce_cd = maxf(0, b.bounce_cd - dt)
	# after a roll, the cheese wheel settles back upright
	if b.roll_spin != 0.0 and not b.atk in ["roll", "shell"]:
		var up = round(b.roll_spin / TAU) * TAU
		b.roll_spin += (up - b.roll_spin) * minf(1, dt * 7)
		if absf(up - b.roll_spin) < 0.01: b.roll_spin = 0.0
	b.glaze_t -= dt
	if b.bare_t > 0:
		b.bare_t -= dt
		if b.bare_t <= 0 and b.kind == "cabbage": _regrow(g, b)
	if b.has("shred_t"): b.shred_t -= dt
	if b.get("timer_t", 0.0) > 0:
		b.timer_t -= dt
		if b.timer_t <= 0:
			g.timer_ring(b, true)
			if b.dying: return
	if b.burn_t > 0:
		b.burn_t -= dt; b.burn_tick -= dt
		if g.rng.randf() < dt * 14: g.add_part({"pos": b.pos + Vector2(g.rng.randf_range(-b.r, b.r), -b.z - g.rng.randf_range(0, b.r * 2)), "vel": Vector2(0, g.rng.randf_range(-90, -40)), "type": "ember", "size": g.rng.randf_range(2, 4), "life": 0.5, "col": Color("#ff8a2a"), "drag": 0.5})
		if b.burn_tick <= 0:
			b.burn_tick = 0.4; damage(g, b.burn_dps * 0.4, false, true)
			if b.dying: return
	if b.kind == "sundae" and b.state != "melt" and b.melt_i < MELT_AT.size() and b.hp <= b.max_hp * MELT_AT[b.melt_i]:
		_melt(g, b)
		return
	if not b.phase2 and b.hp < b.max_hp * 0.5:
		b.phase2 = true; b.roar_t = 1.2; b.z = 0.0; b.atk = ""; b.state = "idle"
		g.ebul.clear(); g.mortars.clear(); g.pbul.clear()
		g.sfx("roar"); Snd.boss_phase2(); g.add_shake(14); g.white_flash = 0.5
		g.drop_energy(b.pos, 8)   # a refill for the harder half
		if Lan.role == "host": Lan.send(["fx", "p2"])
		g.cine = {"kind": "enrage", "t": 0.0, "dur": 1.6}
		return
	if b.phase2 and g.rng.randf() < dt * 10: g.add_part({"pos": b.pos + Vector2(g.rng.randf_range(-b.r, b.r), -b.z - g.rng.randf_range(0, b.r * 2)), "vel": Vector2(0, g.rng.randf_range(-110, -50)), "type": "ember", "size": g.rng.randf_range(2, 3.5), "life": 0.6, "col": Color("#ff6a3a"), "drag": 0.5})
	if b.bare_t > 0 and b.kind != "cabbage": return   # Sundae frozen, Kraken dizzy: a free hit window
	var dv: Vector2 = tg.pos - b.pos
	var d = maxf(dv.length(), 1.0)
	if b.state == "melt":
		_melt_step(g, b, dt)
		return
	if b.state == "dive":
		_dive_step(g, b, dt, tg)
		return
	if b.state == "intro":
		b.st -= dt
		if b.st <= 0:
			b.state = "idle"; b.st = 0.8
	elif b.state == "idle":
		b.st -= dt
		var s = 1.0 if d > 220 else -0.6
		b.pos = World.move_box(g.room, b.pos, dv / d * b.speed * s * dt, b.cr)[0]
		if b.st <= 0: _start(g)
	else: _run(g, dt * _pace(g, RUN_X), tg)
	if b.z < 20 and b.state != "intro": g.hurt_near(Vector2(b.pos.x, b.pos.y - b.r), b.r * 0.85 + 8, 2, 14)

static func _start(g) -> void:
	var b = g.boss
	if b.queue.is_empty():
		b.queue = D.BOSS_DEF[g.area()].attacks.duplicate(); b.queue.shuffle()
	var a: String = b.queue.pop_back()
	if a == "summon" and g.enemies.size() >= 3: a = "aimed"
	if a == "mice" and g.enemies.size() >= 4: a = "swiss"
	if a == "roll": b.roar_t = maxf(b.roar_t, 0.55)
	b.atk = a; b.at = 0.0; b.n = 0; b.sub = 0; b.cool = 0.0; b.state = "attack"

## How fast attacks play out and how long the rests between them are, in the first kitchen and in the later ones: [phase 1, phase 2].
## The first boss was a wall (test bots of average skill beat King Cabbage 1 time in 18), so there he takes his time.
const RUN_X = [[1.0, 1.15], [1.2, 1.4]]
const REST_X = [[1.6, 1.0], [0.7, 0.35]]

static func _pace(g, by: Array) -> float:
	return by[mini(g.fi, 1)][1 if g.boss.phase2 else 0]

static func _end(g, rest = 0.9) -> void:
	var b = g.boss
	b.state = "idle"; b.st = rest * _pace(g, REST_X); b.atk = ""; b.z = 0.0

static func _move(g, b, d: Vector2) -> bool:
	var res = World.move_box(g.room, b.pos, d, b.cr)
	b.pos = res[0]
	return res[1]

static func _run(g, dt: float, tg) -> void:
	var b = g.boss
	var p2: bool = b.phase2
	var kind: String = b.bullet
	var rng: RandomNumberGenerator = g.rng
	b.at += dt
	var sp = Vector2(b.pos.x, b.pos.y - b.r - b.z)
	var aim_at = (tg.pos + Vector2(0, -14) - sp).angle()
	match b.atk:
		"spiral", "spiral2":
			b.cool -= dt
			if b.cool <= 0:
				b.cool = 0.07 if p2 else 0.09
				var arms = 3 if p2 else 2
				for i in arms:
					g.eshoot(sp, b.spin + i * TAU / arms, 165, kind)
					if b.atk == "spiral2": g.eshoot(sp, -b.spin + i * TAU / arms + 0.4, 145, kind)
				b.spin += 0.23
				if b.n % 3 == 0: g.sfx("eshoot")
				b.n += 1
			if b.at > 2.6: _end(g)
		"ring":
			if b.n < (4 if p2 else 3) and b.at > 0.3 + b.n * 0.5:
				var n = 20 if p2 else 16
				var off = b.n * (PI / n)
				for i in n: g.eshoot(sp, off + i * TAU / n, 160, kind)
				b.n += 1; b.land_t = 0.15; g.sfx("eshoot")
			if b.at > 2.3: _end(g)
		"aimed":
			if b.n < (4 if p2 else 3) and b.at > 0.35 + b.n * 0.45:
				var k = 7 if p2 else 5
				for i in k: g.eshoot(sp, aim_at + (i - (k - 1) / 2.0) * 0.16, 240, "scoop" if b.kind == "sundae" else kind)
				b.n += 1; g.sfx("eshoot")
			if b.at > 2.1: _end(g)
		"summon":
			if b.n == 0:
				b.n = 1
				for i in (3 if p2 else 2): g.spawn_enemy(D.FLOOR_POOL[g.area()].pick_random(), World.random_floor_spot(g.room, tg.pos, 200, rng))
				g.sfx("summon")
			if b.at > 1.0: _end(g, 1.2)
		"slam": _slam(g, b, tg, p2, kind)
		"mortar":
			if b.n < (7 if p2 else 5) and b.at > 0.2 + b.n * 0.35:
				var jit = Vector2(rng.randf_range(-70, 70), rng.randf_range(-60, 60)) if b.n else Vector2.ZERO
				var e = Vector2(clampf(tg.pos.x + jit.x, T * 1.5, (D.RW - 1.5) * T), clampf(tg.pos.y + jit.y, T * 1.5, (D.RH - 1.5) * T))
				var fondue = b.kind == "fromage"
				g.mortars.append({"s": sp, "e": e, "t": 0.0, "dur": 1.0, "col": Color("#ffd23d") if fondue else Color("#ffa6c4"), "drip": "crumb" if fondue else "drip"})
				b.n += 1; g.sfx("pop")
			if b.at > 3.0: _end(g)
		"dash":
			if b.sub == 0:
				if b.at < 0.4: b.aim_a = (tg.pos - b.pos).angle()
				if b.at > (0.45 if p2 else 0.65):
					b.sub = 1; b.at = 0.0; b.trail_t = 0.0; g.sfx("whoosh")
			else:
				var hit = _move(g, b, Vector2.from_angle(b.aim_a) * 620 * dt)
				b.trail_t -= dt
				if b.trail_t <= 0 and b.kind == "chili":   # only Chili's dash sets the floor alight
					g.hazards.append({"pos": b.pos, "r": 24.0, "life": 3.2, "max": 3.2}); b.trail_t = 0.06
				if hit or b.at > 1.2:
					g.add_shake(8); g.sfx("slam")
					if p2:
						for i in 10: g.eshoot(sp, i * TAU / 10, 170, kind)   # the boss's own bullet (Chili's is fire)
					b.n += 1
					if b.n < (4 if p2 else 3):
						b.sub = 0; b.at = 0.0
					else: _end(g, 1.1)
		"split":
			if b.n < (5 if p2 else 3) and b.at > 0.3 + b.n * 0.4:
				g.eshoot(sp, aim_at + rng.randf_range(-0.35, 0.35), 200, "bomb", 0.85, 8); b.n += 1; g.sfx("pop")
			if b.at > 2.4: _end(g)
		"roll": _roll(g, b, tg, p2, dt)
		"ink":   # fans of ink blobs; each leaves a puddle that slows you
			if b.n < (4 if p2 else 3) and b.at > 0.3 + b.n * 0.55:
				var k = 7 if p2 else 5
				for i in k: g.eshoot(sp, aim_at + (i - (k - 1) / 2.0) * 0.2, 230, "ink", 0.9)
				b.n += 1; g.sfx("splat")
			if b.at > 2.3: _end(g)
		"tentacles": _tentacles(g, b, tg, p2)
		"dive": _dive(g, b, tg, p2)
		"floor": _floor(g, b, p2, dt)
		"shell": _shell(g, b, tg, p2, dt)
		"swiss":
			# rings of cheese wedges with holes in them: slip through a gap
			if b.n < (4 if p2 else 3) and b.at > 0.3 + b.n * 0.6:
				var gaps = 3 if p2 else 4
				var n = 27 if p2 else 28
				var seg = n / float(gaps)
				var off = rng.randf() * TAU
				for i in n:
					if fmod(i, seg) >= 3: g.eshoot(sp, off + i * TAU / n, 150, kind)
				b.n += 1; b.land_t = 0.15; g.sfx("eshoot")
			if b.at > 2.8: _end(g)
		"mice":
			if b.n == 0:
				b.n = 1
				for i in (6 if p2 else 4): g.spawn_enemy("mouse", World.random_floor_spot(g.room, tg.pos, 240, rng))
				g.float_text(b.pos + Vector2(0, -b.r * 2.8), "MES SOURIS!", Color("#ffcf5a"), 1.2, 22)
				g.sfx("summon"); g.later(0.25, g.sfx.bind("squeak"))
			if b.at > 1.0: _end(g, 1.1)
		_: _end(g)

static func _slam(g, b, tg, p2: bool, kind: String) -> void:
	if b.sub == 0:
		b.sub = 1; b.sx = b.pos.x; b.sy = b.pos.y
		var tx = clampf(tg.pos.x, T * 2.5, (D.RW - 2.5) * T)
		var ty = clampf(tg.pos.y, T * 2.5, (D.RH - 2) * T)
		if not World.box_free(g.room, Vector2(tx, ty), b.cr):
			tx = (D.CX + 0.5) * T; ty = (D.CY + 0.5) * T
		b.tx = tx; b.ty = ty; g.sfx("jump")
	var T1 = 0.75
	if b.at < T1:
		var k: float = b.at / T1
		var e = 1.0 - pow(1.0 - k, 3)
		b.pos = Vector2(lerpf(b.sx, b.tx, e), lerpf(b.sy, b.ty, e)); b.z = sin(k * PI) * 170
	elif b.sub == 1:
		b.sub = 2; b.z = 0.0; b.pos = Vector2(b.tx, b.ty); b.land_t = 0.25
		g.sfx("slam"); g.add_shake(14)
		var n = 26 if p2 else 20
		for i in n: g.eshoot(b.pos + Vector2(0, -16), i * TAU / n, 190, kind)
		for i in 12: g.puff(b.pos + Vector2(g.rng.randf_range(-60, 60), g.rng.randf_range(-14, 14)), Color(g.theme.dust), 1.6)
		g.add_part({"pos": b.pos, "type": "ring", "size": 160.0, "life": 0.4, "col": Color.WHITE})
		g.flash_light(b.pos, Color(1, 0.9, 0.7), 1.8, 2.2)
		g.hurt_near(b.pos, b.r + 34, 2)
		g.splat(b.pos, 30, Color(0.24, 0.16, 0.16, 0.5))
	elif b.at > T1 + 0.6:
		if p2 and b.n < 1:
			b.n += 1; b.at = 0.0; b.sub = 0
		else: _end(g)

## Kraken Maki's tentacles lash out along evenly spaced lines, one of them aimed at the chef. EntityView draws
## them from this same list (only aim_a and phase2 reach a co-op guest), first as warning lines, then the lash.
static func tentacle_lines(b) -> Array:
	var n = 6 if b.phase2 else 4
	var out = []
	for i in n: out.append(b.aim_a + i * TAU / n)
	return out

static func _tentacles(g, b, tg, p2: bool) -> void:
	if b.sub == 0:
		if b.at < 0.1: b.aim_a = (tg.pos - b.pos).angle()
		if b.at > (0.7 if p2 else 0.9):
			b.sub = 1; b.at = 0.0
			var from: Vector2 = b.pos + Vector2(0, -12)
			for a in tentacle_lines(b):
				var L = g.ray_len(from, a, 700)
				var s = 30.0
				while s < L:
					var c = from + Vector2.from_angle(a) * s
					g.hurt_near(c, 16, 1)
					if g.rng.randf() < 0.4: g.puff(c, Color("#ff9aac"), 0.7)
					s += 24.0
			g.add_shake(10); g.sfx("slam")
	elif b.at > 0.4:
		if p2 and b.n < 1:   # phase two lashes twice
			b.n += 1; b.sub = 0; b.at = 0.0
		else: _end(g, 1.0)

## Le Grand Fromage rolls like a runaway wheel, bouncing off walls (nudging toward you each bounce)
## and spraying cheese crumbs at every impact.
static func _roll(g, b, tg, p2: bool, dt: float) -> void:
	var dirs = -1.0 if cos(b.aim_a) < 0 else 1.0
	if b.sub == 0:
		if b.at < 0.5: b.aim_a = (tg.pos - b.pos).angle()
		b.roll_spin += dt * 10 * minf(1, b.at / 0.6) * dirs
		if g.rng.randf() < dt * 25: g.puff(b.pos + Vector2(g.rng.randf_range(-b.r, b.r), 0), Color(g.theme.dust), 0.6)
		if b.at > (0.5 if p2 else 0.7):
			b.sub = 1; b.at = 0.0; b.bounces = 0; g.sfx("whoosh")
		return
	var spd = 560.0 if p2 else 470.0
	var m = Vector2.from_angle(b.aim_a) * spd * dt
	var o: Vector2 = b.pos
	var hit = _move(g, b, m)
	b.roll_spin += dt * spd / b.r * dirs
	if g.rng.randf() < dt * 22: g.puff(b.pos - Vector2(cos(b.aim_a) * b.r, 0), Color(g.theme.dust), 0.7)
	if hit:
		var hx = absf(b.pos.x - (o.x + m.x)) > 0.5
		var hy = absf(b.pos.y - (o.y + m.y)) > 0.5
		if hx: b.aim_a = PI - b.aim_a
		if hy: b.aim_a = -b.aim_a
		# steer a little toward the chef, but never back into the wall just hit
		var diff = wrapf((tg.pos - b.pos).angle() - b.aim_a, -PI, PI)
		var na = b.aim_a + clampf(diff, -0.6, 0.6) * 0.5
		var keep_x = not hx or signf(cos(na)) == signf(cos(b.aim_a))
		var keep_y = not hy or signf(sin(na)) == signf(sin(b.aim_a))
		if keep_x and keep_y: b.aim_a = na
		if b.bounce_cd <= 0:
			b.bounce_cd = 0.3
			b.bounces += 1; b.land_t = 0.2; g.add_shake(9); g.sfx("slam")
			var n = 12 if p2 else 8
			var off = g.rng.randf() * TAU
			for i in n: g.eshoot(b.pos + Vector2(0, -b.r), off + i * TAU / n, 150, "crumb")
			if b.bounces >= (5 if p2 else 3):
				_end(g, 1.0)
				return
	if b.at > 4.5: _end(g, 1.0)

# ---------------------------------------------------------------- Sundae Supreme: meltdown
const MELT_AT = [0.75, 0.25]   # at these shares of her health she melts (once each)
const MELT_N = [3, 4]          # scoops (phase 1, 2)
const MELT_FLEE = [5.0, 4.0]   # seconds they run before crawling home
const MELT_SPEED = [1.0, 1.3]
const MELT_HEAL = 0.06         # each scoop that gets home heals her this share
const MELT_MAX = 14.0          # she pulls herself together by then anyway
const FROZEN_T = 3.5           # every scoop chopped: she reforms frozen solid, taking x2

static func _melt(g, b) -> void:
	var k = 1 if b.phase2 else 0
	b.melt_i += 1; b.state = "melt"; b.st = MELT_MAX; b.atk = ""; b.z = 0.0; b.n = 0   # n: scoops that got home
	for i in MELT_N[k]:
		var a = i * TAU / MELT_N[k] + g.rng.randf() * 0.5
		var e = g.spawn_enemy("scoop", b.pos + Vector2.from_angle(a) * 20)
		e.state = "flee"; e.st = MELT_FLEE[k]; e.pop_t = 0.3; e.kb = Vector2.from_angle(a) * 380; e.speed *= MELT_SPEED[k]
	g.splat(b.pos, 50, Color(b.color)); g.juice(b.pos + Vector2(0, -b.r), Color(b.color), 16, 1.4)
	g.sfx("splat"); g.add_shake(8)
	g.float_text(b.pos + Vector2(0, -b.r * 2), "MELTDOWN! CHOP THE SCOOPS", Color("#ffa6c4"), 1.6, 24)

## A scoop made it back into the puddle.
static func scoop_home(g, e) -> void:
	var b = g.boss
	e.dead = true
	b.n += 1; b.hp = minf(b.max_hp, b.hp + b.max_hp * MELT_HEAL)
	g.splat(e.pos, 16, Color(b.color)); g.sfx("splat")
	g.float_text(b.pos + Vector2(0, -b.r * 1.4), "+HEAL", Color("#8fe06a"), 0.9, 20)

static func _melt_step(g, b, dt: float) -> void:
	b.st -= dt
	if g.rng.randf() < dt * 5: g.puff(b.pos + Vector2(g.rng.randf_range(-b.r, b.r), g.rng.randf_range(-8, 8)), Color(b.color), 0.6)
	var left = g.enemies.filter(func(e): return e.type == "scoop" and not e.dead)
	if not left.is_empty() and b.st > 0: return
	for e in left: e.dead = true; g.puff(e.pos, Color(b.color), 1.0)
	b.state = "idle"; b.st = 0.8; b.land_t = 0.25; b.roar_t = 0.6
	g.juice(b.pos + Vector2(0, -b.r), Color(b.color), 14, 1.2); g.sfx("roar"); g.add_shake(8)
	if b.n == 0 and left.is_empty():
		b.bare_t = FROZEN_T
		g.float_text(b.pos + Vector2(0, -b.r * 2.6), "BRAIN FREEZE! x2 DAMAGE", Color("#9fe0ff"), 1.4, 24)

# ---------------------------------------------------------------- Chili Con Carnage: hot floor
const TILE_N = [2, 3]          # waves per attack (phase 1, 2)
const TILE_WARN = [0.9, 0.65]   # seconds the tiles glow first
const TILE_BURN = 1.3

## The hot blocks (2x2 floor tiles, by centre) of pattern `pat`: a checker either way, rows or columns.
## EntityView draws the glow from this same list (only tile_pat and tile_t reach a co-op guest).
static func hot_tiles(pat: int) -> Array:
	var out = []
	for by in 6:
		for bx in 9:
			var hot = [(bx + by) % 2 == 0, (bx + by) % 2 == 1, by % 2 == 0, bx % 2 == 1][pat]
			if hot: out.append(Vector2((2 + bx * 2) * T, (2 + by * 2) * T))
	return out

static func _floor(g, b, p2: bool, dt: float) -> void:
	var k = 1 if p2 else 0
	if b.sub == 0:
		b.tile_last = (b.tile_last + 1 + g.rng.randi() % 3) % 4   # never the same pattern twice running
		b.tile_pat = b.tile_last; b.tile_t = TILE_WARN[k]; b.sub = 1; b.roar_t = 0.4; g.sfx("whoosh")
	elif b.sub == 1:
		b.tile_t -= dt
		if b.tile_t > 0: return
		for c in hot_tiles(b.tile_pat): g.hazards.append({"pos": c, "r": 46.0, "life": TILE_BURN, "max": TILE_BURN})
		g.add_shake(10); g.sfx("boom"); b.land_t = 0.2
		if p2:
			for i in 10: g.eshoot(Vector2(b.pos.x, b.pos.y - b.r), i * TAU / 10, 170, "fire")
		b.sub = 2; b.at = 0.0; b.n += 1
	elif b.at > 0.7:
		if b.n < TILE_N[k]: b.sub = 0
		else:
			b.tile_pat = -1; _end(g, 1.0)

# ---------------------------------------------------------------- Kraken Maki: the dive
const DIVE_N = [3, 4]        # tentacles (phase 1, 2)
const DIVE_MAX = 10.0        # he comes up by then anyway (and the tentacles sink)
const DIZZY_T = [4.0, 3.0]   # all cut: he surfaces dizzy, taking x2

static func _dive(g, b, tg, p2: bool) -> void:
	var n = DIVE_N[1 if p2 else 0]
	b.state = "dive"; b.st = DIVE_MAX; b.atk = ""
	g.splat(b.pos, 56, Color(0.14, 0.09, 0.2, 0.7)); g.sfx("splat"); g.add_shake(8)
	for i in 10: g.puff(b.pos + Vector2(g.rng.randf_range(-b.r, b.r), g.rng.randf_range(-10, 10)), Color("#3a2a4a"), 1.2)
	var off = g.rng.randf() * TAU
	for i in n:
		var at: Vector2 = tg.pos + Vector2.from_angle(off + i * TAU / n) * 190
		at = Vector2(clampf(at.x, T * 1.5, (D.RW - 1.5) * T), clampf(at.y, T * 1.5, (D.RH - 1.5) * T))
		if not World.box_free(g.room, at, 18) or at.distance_to(tg.pos) < 90: at = World.random_floor_spot(g.room, tg.pos, 150, g.rng)
		var e = g.spawn_enemy("tentacle", at)
		e.home = at; e.cd = 1.0 + i * 0.35
	g.float_text(b.pos + Vector2(0, -b.r * 2), "CUT THE TENTACLES!", Color("#ff9aac"), 1.6, 24)

static func _dive_step(g, b, dt: float, tg) -> void:
	b.st -= dt
	var left = g.enemies.filter(func(e): return e.type == "tentacle" and not e.dead)
	if not left.is_empty() and b.st > 0: return
	for e in left: e.dead = true; g.puff(e.pos, Color("#3a2a4a"), 1.2)
	b.pos = World.random_floor_spot(g.room, tg.pos, 220, g.rng)
	b.state = "idle"; b.st = 0.8; b.land_t = 0.25
	g.splat(b.pos, 40, Color(0.14, 0.09, 0.2, 0.6)); g.sfx("splat"); g.add_shake(10)
	if left.is_empty():
		b.bare_t = DIZZY_T[1 if b.phase2 else 0]
		g.float_text(b.pos + Vector2(0, -b.r * 2.6), "DIZZY! x2 DAMAGE", Color("#ffdf5a"), 1.4, 24)

# ---------------------------------------------------------------- Le Grand Fromage: the shell game
static func _shell(g, b, tg, p2: bool, dt: float) -> void:
	if b.n == 0:   # a puff of smoke, and three wheels roll out of it
		b.n = 1
		var a0 = (tg.pos - b.pos).angle()
		for i in 16: g.puff(b.pos + Vector2(g.rng.randf_range(-b.r, b.r), -g.rng.randf_range(0, b.r * 2)), Color.WHITE, 1.6)
		g.sfx("pop")
		for i in 2:
			var e = g.spawn_enemy("wheel", b.pos)
			e.state = "roll"; e.aim_a = a0 + (i + 1) * TAU / 3
		b.aim_a = a0; b.sub = 1; b.at = 0.0; b.bounces = 0; g.sfx("whoosh")
		g.float_text(b.pos + Vector2(0, -b.r * 2.6), "WHICH ONE IS ME?", Color("#ffcf5a"), 1.4, 22)
	_roll(g, b, tg, p2, dt)
	if b.atk == "shell": return
	for e in g.enemies:   # he's done rolling: the fakes vanish
		if e.type == "wheel" and not e.dead:
			e.dead = true
			for i in 6: g.puff(e.pos + Vector2(0, -e.r), Color("#ffe07a"), 1.2)
