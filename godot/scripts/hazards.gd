class_name Hazards
extends RefCounted
## Floor hazards: falling icicles (pantry), flame vents on the grill grates, crashing chandeliers (banquet),
## plus boss mortars and flame patches left by jalapenos and the chili boss (port of src/game.js).

const T = D.TILE

static func update(g, dt: float) -> void:
	_floor(g, dt)
	_mortars(g, dt)
	_flames(g, dt)

static func _floor(g, dt: float) -> void:
	var rng: RandomNumberGenerator = g.rng
	if g.room.locked and g.room.type == "combat":
		g.hazard_t -= dt
		var p = g.nearest_player(g.me.pos)
		if g.players.size() > 1:
			var alive = []
			for pl in g.players:
				if not pl.dead: alive.append(pl)
			if not alive.is_empty(): p = alive.pick_random()
		var key: String = g.theme.key
		if key == "pantry" and g.hazard_t <= 0:
			g.hazard_t = rng.randf_range(2.4, 3.8)
			for i in 2:
				var tp = Vector2(clampf(p.pos.x + rng.randf_range(-90, 90), T * 1.5, (D.RW - 1.5) * T), clampf(p.pos.y + rng.randf_range(-70, 70), T * 1.8, (D.RH - 1.4) * T))
				g.icicles.append({"pos": tp, "t": -i * 0.35, "dur": 1.15, "big": false})
		elif key == "grill" and g.hazard_t <= 0 and not g.room.lights.is_empty():
			g.hazard_t = rng.randf_range(2.6, 3.6)
			var near = []
			for l in g.room.lights:
				if l.distance_to(p.pos) < 380: near.append(l)
			near.shuffle()
			for l in near.slice(0, 3): g.vents.append({"pos": l, "t": 0.0, "warn": 0.9})
		elif key == "banquet" and g.hazard_t <= 0:
			g.hazard_t = rng.randf_range(3.0, 4.4)
			var tp = Vector2(clampf(p.pos.x + rng.randf_range(-60, 60), T * 2, (D.RW - 2) * T), clampf(p.pos.y + rng.randf_range(-50, 50), T * 2.2, (D.RH - 1.6) * T))
			g.icicles.append({"pos": tp, "t": 0.0, "dur": 1.45, "big": true})
	for i in range(g.icicles.size() - 1, -1, -1):
		var ic: Dictionary = g.icicles[i]
		ic.t += dt
		if ic.t < ic.dur: continue
		g.icicles.remove_at(i)
		var c: Vector2 = ic.pos
		g.hurt_near(c, 44.0 if ic.big else 30.0, 1)
		if ic.big:
			for k in 16: g.add_part({"pos": c + Vector2(0, -8), "z": 4.0, "vel": Vector2(rng.randf_range(-200, 200), rng.randf_range(-110, 110)), "vz": rng.randf_range(140, 320), "g": 900.0, "type": "chunk", "size": rng.randf_range(2, 4), "life": 0.7, "col": Color("#e8fbff") if k % 3 else Color("#ffcf5a"), "drag": 1.5, "spin": rng.randf_range(-12, 12)})
			g.add_part({"pos": c, "type": "ring", "size": 90.0, "life": 0.3, "col": Color("#ffcf5a")}); g.puff(c, Color("#fff4e0"), 1.5)
			g.splat(c, 20, Color(1.0, 0.81, 0.35, 0.45))
			g.flash_light(c, Color(1, 0.85, 0.5), 1.2, 1.2)
			g.sfx("glass"); g.add_shake(6)
		else:
			for k in 10: g.add_part({"pos": c + Vector2(0, -8), "z": 4.0, "vel": Vector2(rng.randf_range(-140, 140), rng.randf_range(-80, 80)), "vz": rng.randf_range(120, 260), "g": 900.0, "type": "chunk", "size": rng.randf_range(2.5, 4.5), "life": 0.6, "col": Color("#c9f0ff"), "drag": 1.5, "spin": rng.randf_range(-10, 10)})
			g.puff(c, Color.WHITE, 1.2); g.sfx("crack")
	for i in range(g.vents.size() - 1, -1, -1):
		var v: Dictionary = g.vents[i]
		v.t += dt
		if rng.randf() < dt * 20: g.add_part({"pos": v.pos + Vector2(rng.randf_range(-14, 14), 0), "vel": Vector2(0, rng.randf_range(-90, -40)), "type": "ember", "size": rng.randf_range(2, 3.5), "life": 0.5, "col": Color("#ffb04a"), "drag": 0.5})
		if v.t >= v.warn:
			g.vents.remove_at(i)
			g.hazards.append({"pos": v.pos, "r": 26.0, "life": 1.3, "max": 1.3})
			g.add_part({"pos": v.pos + Vector2(0, -10), "type": "flare", "size": 70.0, "life": 0.25, "col": Color("#ffb04a")})
			g.flash_light(v.pos, Color(1, 0.55, 0.2), 1.3, 1.0)
			g.sfx("fwoosh")

static func _mortars(g, dt: float) -> void:
	for i in range(g.mortars.size() - 1, -1, -1):
		var m: Dictionary = g.mortars[i]
		m.t += dt
		if m.t < m.dur: continue
		g.mortars.remove_at(i)
		var e: Vector2 = m.e
		for k in 8: g.eshoot(e + Vector2(0, -8), k / 8.0 * TAU + 0.2, 140, m.drip)
		g.splat(e, 22, m.col); g.juice(e, m.col, 10, 1.0); g.sfx("splat"); g.add_shake(4)
		g.hurt_near(e, 44, 1)

static func _flames(g, dt: float) -> void:
	var soaked = {}   # a chef in two soup puddles still heals at one puddle's pace
	for i in range(g.hazards.size() - 1, -1, -1):
		if i >= g.hazards.size(): continue   # a burn that ends a challenge clears them all
		var h: Dictionary = g.hazards[i]
		h.life -= dt
		if h.life <= 0:
			g.hazards.remove_at(i)
			continue
		if h.get("ink", false):   # octopus ink: no burn, it slows whoever stands in it
			for pl in g.players:
				if not pl.dead and pl.pos.distance_to(h.pos) < h.r: pl.ink_t = 0.15
			continue
		if h.get("gold", false):   # Golden Ladle soup: no burn, it heals whoever stands in it
			for pl in g.players:
				if not pl.dead and not soaked.has(pl) and pl.pos.distance_to(h.pos) < h.r: soaked[pl] = true; g.soup_heal(pl, dt)
			continue
		if g.rng.randf() < dt * 3: g.add_part({"pos": h.pos + Vector2(g.rng.randf_range(-10, 10), 0), "vel": Vector2(0, -30), "type": "ember", "size": g.rng.randf_range(2, 3.5), "life": 0.6, "col": Color("#ffb04a"), "drag": 0.5})
		if h.life < h.max - 0.25: g.hurt_near(h.pos, h.r * 0.8 + 6, 1)
