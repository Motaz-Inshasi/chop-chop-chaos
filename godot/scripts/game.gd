class_name Game
extends Node2D
## The kitchen: rooms, chefs, veggies, the boss, bullets, pickups and effects (port of src/game.js, trial scope).
## Solo and co-op host simulate; a co-op guest only mirrors the host's snapshots (see apply_snapshot).

signal ended(win: bool)

const T = D.TILE

class Player:
	var pid = 0
	var ch = "gusto"
	var pos = Vector2()
	var vel = Vector2()
	var r = 13.0
	var hp = 6
	var max_hp = 6
	var speed = 230.0
	var dmg_mul = 1.0
	var aim = 0.0
	var facing = 1
	var moving = false
	var walk_t = 0.0
	var blink_t = 3.0
	var dash_cd = 0.0
	var dash_cd_max = 0.8
	var dash_t = 0.0
	var dash_dir = Vector2.RIGHT
	var iframes = 0.0
	var recoil = 0.0
	var muzzle_t = 0.0
	var weapons = ["ketchup"]
	var wi = 0
	var fire_cd = 0.0
	var dead = false
	var ko_t = 0.0
	var revive_t = 0.0
	var enter_t = 0.0
	var enter_dir = Vector2.ZERO
	var act = null
	# controls: move (Vector2), aim (float or null), auto (aim at nearest), fire (held); one-shots: dash, swap, use
	var inp = {"move": Vector2.ZERO, "aim": null, "auto": false, "fire": false, "dash": false, "swap": false, "use": false}

class Enemy:
	var uid = 0
	var type = ""
	var pos = Vector2()
	var r = 15.0
	var base_r = 15.0
	var hp = 3.0
	var max_hp = 3.0
	var speed = 75.0
	var state = "spawn"
	var st = 0.7
	var t = 0.0
	var flash = 0.0
	var kb = Vector2()
	var cd = 1.5
	var look = Vector2(0, 1)
	var wob = 0.0
	var dir = 0.0
	var aim_a = 0.0
	var dead = false
	var elite = false
	var hit_t = 0.0
	var pop_t = 0.0
	var slow_t = 0.0
	var tgt = Vector2()  # guest: where the host says it is

class Bullet:
	var pos = Vector2()
	var vel = Vector2()
	var r = 6.0
	var dmg = 1.0
	var dmg_mul = 1.0
	var life = 1.0
	var kind = "blob"
	var key = "ketchup"     # sprite: pb_<key> / eb_<kind>
	var w = {}
	var pierce = 0
	var bounce = 0
	var hits = {}
	var rot = 0.0
	var spin = 0.0
	var age = 0.0
	var owner = null

var rng = RandomNumberGenerator.new()
var guest = false            # this phone mirrors a host
var rooms: Array = []
var fi = 0
var room: World.Room
var players: Array = []       # Player
var me: Player                # this phone's chef
var enemies: Array = []
var pbul: Array = []
var ebul: Array = []
var boss = null               # Dictionary
var parts: Array = []
var texts: Array = []
var stats = {"kills": 0, "coins": 0, "time": 0.0, "bosses": 0}
var t = 0.0
var hitstop = 0.0
var shake = 0.0
var hurt_flash = 0.0
var white_flash = 0.0
var trans = null              # {t, dur, mid: Callable, did}
var banner = null             # {title, sub, t, dur}
var cine = null               # {kind, t, dur}
var state = "play"           # play | pause | over | win
var flow_t = 0.0
var _uid = 0
var timers: Array = []

var room_view: Node2D
var ent_view: Node2D
var glow_view: Node2D
var fx_view: Node2D
var cam: Camera2D
var me_light: PointLight2D
var boss_light: PointLight2D
var flash_lights: Array = []
var occluders: Node2D
var modulate_node: CanvasModulate

func _ready() -> void:
	rng.randomize()
	modulate_node = CanvasModulate.new(); add_child(modulate_node)
	room_view = preload("res://scripts/room_view.gd").new(); room_view.game = self; add_child(room_view)
	occluders = Node2D.new(); add_child(occluders)
	glow_view = preload("res://scripts/glow_view.gd").new(); glow_view.game = self; add_child(glow_view)
	ent_view = preload("res://scripts/entity_view.gd").new(); ent_view.game = self; add_child(ent_view)
	fx_view = preload("res://scripts/fx_view.gd").new(); fx_view.game = self; add_child(fx_view)
	cam = Camera2D.new(); add_child(cam); cam.make_current()
	me_light = _light(Color(1.0, 0.93, 0.82), 0.55, 3.2, true)
	boss_light = _light(Color(0.6, 1.0, 0.5), 0.0, 3.0, false)
	for i in 6: flash_lights.append(_light(Color(1, 0.85, 0.5), 0.0, 1.4, false))

func _light(col: Color, energy: float, scl: float, shadows: bool) -> PointLight2D:
	var l = PointLight2D.new()
	l.texture = Art.light_tex; l.texture_scale = scl; l.color = col; l.energy = energy
	l.shadow_enabled = shadows
	if shadows: l.shadow_filter = PointLight2D.SHADOW_FILTER_PCF5; l.shadow_color = Color(0.05, 0.02, 0.08, 0.55); l.shadow_filter_smooth = 3.0
	add_child(l)
	return l

# ---------------------------------------------------------------- run / rooms
func new_run(chars: Array, my_pid: int, is_guest = false) -> void:
	guest = is_guest
	players.clear()
	for i in chars.size():
		var p = _new_player(chars[i]); p.pid = i; players.append(p)
	me = players[my_pid]
	stats = {"kills": 0, "coins": 0, "time": 0.0, "bosses": 0}
	enemies.clear(); pbul.clear(); ebul.clear(); parts.clear(); texts.clear(); boss = null; cine = null; banner = null; trans = null
	state = "play"
	if not guest: start_floor(0)

func _new_player(cid: String) -> Player:
	var c: Dictionary = D.CHARS.get(cid, D.CHARS.gusto)
	var p = Player.new()
	p.ch = cid; p.hp = c.hp; p.max_hp = c.hp; p.speed = c.speed; p.dmg_mul = c.get("dmg_mul", 1.0)
	p.dash_cd_max = c.get("dash_cd", 0.8); p.weapons = [c.weapon]
	if cid == "nonna": p.max_hp += 2; p.hp += 2
	return p

func start_floor(f: int) -> void:
	fi = f
	rooms = World.make_floor(f, rng)
	for r in rooms:
		if r.type == "treasure": r.chest = {"x": (D.CX + 0.5) * T, "y": (D.CY + 0.5) * T + 14, "open": false, "t": 0.0, "tier": "treasure"}
	for p in players: p.pos = Vector2((D.CX + 0.5) * T, (D.CY + 0.5) * T + 86); p.vel = Vector2.ZERO; p.enter_t = 0.0
	_spread_team(Vector2(1, 0))
	enter_room(rooms[0], "")
	Snd.play(D.THEME[D.THEME_KEYS[0]].song)
	banner = {"title": "FLOOR %d" % (f + 1), "sub": D.THEME[D.THEME_KEYS[0]].name, "t": 0.0, "dur": 2.6}
	snap_camera()
	if Lan.role == "host": _send_floor()

func _spread_team(side: Vector2) -> void:
	var n = 0
	for p in players:
		if p == me: continue
		n += 1
		var off: Vector2 = side * 36.0 * ceil(n / 2.0) * (1 if n % 2 else -1)
		var np: Vector2 = me.pos + off
		p.pos = np if World.box_free(room if room else rooms[0], np, p.r) else me.pos
		p.vel = me.vel; p.enter_t = me.enter_t; p.enter_dir = me.enter_dir

func enter_room(r: World.Room, moved: String) -> void:
	room = r; r.visited = true; r.seen = true
	for d in r.doors: r.doors[d].seen = true
	enemies.clear(); pbul.clear(); ebul.clear()
	if moved != "":
		var ent: String = World.OPP[moved]
		var p = me
		if ent == "E": p.pos = Vector2(D.RW * T - 26, (D.CY + 0.5) * T + 8); p.vel = Vector2(-260, 0)
		if ent == "W": p.pos = Vector2(26, (D.CY + 0.5) * T + 8); p.vel = Vector2(260, 0)
		if ent == "N": p.pos = Vector2((D.CX + 0.5) * T, 30); p.vel = Vector2(0, 260)
		if ent == "S": p.pos = Vector2((D.CX + 0.5) * T, D.RH * T - 26); p.vel = Vector2(0, -260)
		p.enter_t = 0.32; p.enter_dir = -Vector2(World.DIRS[ent])
		_spread_team(Vector2(p.enter_dir.y, p.enter_dir.x))
	if not r.cleared and (r.type == "combat" or r.type == "boss"): r.pending_lock = true
	if r.type != "boss" or r.cleared: Snd.play(D.THEME[D.THEME_KEYS[0]].song)
	World.compute_flow(r, me.pos)
	_build_occluders()
	room_view.queue_redraw()
	if Lan.role == "host": _send_room()

func _build_occluders() -> void:
	for c in occluders.get_children(): c.queue_free()
	for y in D.RH:
		for x in D.RW:
			var v = room.tiles[y * D.RW + x]
			if v == D.T_COUNTER or v == D.T_PROP:
				var o = LightOccluder2D.new()
				var poly = OccluderPolygon2D.new()
				var x0 = x * T + 6.0
				var y0 = y * T + 10.0
				poly.polygon = PackedVector2Array([Vector2(x0, y0), Vector2(x0 + T - 12, y0), Vector2(x0 + T - 12, y0 + T - 14), Vector2(x0, y0 + T - 14)])
				o.occluder = poly; occluders.add_child(o)

func lock_room() -> void:
	room.pending_lock = false; room.locked = true; room.lock_t = 0.0
	for p in players:
		if p != me and not _inside(p.pos, p.r): p.pos = me.pos + Vector2(rng.randf_range(-20, 20), 0)
	sfx("slam"); add_shake(4); World.compute_flow(room, me.pos)
	if room.type == "combat": room.wave = 0; room.waves = rng.randi_range(1, 2); room.wave_t = 0.35
	elif room.type == "boss": Snd.play(D.BOSS_DEF[0].kind); pbul.clear(); spawn_boss()

func _inside(p: Vector2, r: float) -> bool:
	return p.x - r >= T and p.x + r <= (D.RW - 1) * T and p.y - r >= T and p.y + r <= (D.RH - 1) * T

func spawn_wave() -> void:
	var n = 3 + rng.randi_range(0, 1) + room.wave + (1 if players.size() > 1 else 0)
	var pool: Array = D.FLOOR_POOL[0]
	for i in n:
		var type: String = pool[rng.randi_range(0, pool.size() - 1)]
		spawn_enemy(type, World.random_floor_spot(room, me.pos, 220, rng), rng.randf() < D.ELITE_CHANCE[0])
	room.wave += 1

func room_cleared() -> void:
	room.locked = false; room.cleared = true
	sfx("open"); World.compute_flow(room, me.pos)
	revive_all()
	float_text(me.pos + Vector2(0, -84), D.QUIPS_CLEAR.pick_random(), Color("#ffdf5a"), 1.2, 24)
	drop_coins(Vector2((D.CX + 0.5) * T, (D.CY + 0.5) * T), rng.randi_range(2, 4))
	later(0.5, _room_chest.bind(room))

func _room_chest(rr: World.Room) -> void:
	rr.chest = {"x": (D.CX + 0.5) * T, "y": (D.CY + 0.5) * T + 14, "open": false, "t": 0.0, "tier": "room"}
	if room == rr:
		sfx("pop")
		for i in 10: puff(Vector2(rr.chest.x + rng.randf_range(-30, 30), rr.chest.y - 10), Color.WHITE, 1.2)

func check_exit(p: Player) -> void:
	if room.locked or trans != null: return
	var m = T * 0.45
	var dir = ""
	if p.pos.x < m and room.doors.has("W"): dir = "W"
	elif p.pos.x > D.RW * T - m and room.doors.has("E"): dir = "E"
	elif p.pos.y < m and room.doors.has("N"): dir = "N"
	elif p.pos.y > D.RH * T - m and room.doors.has("S"): dir = "S"
	if dir != "":
		var nxt: World.Room = room.doors[dir]
		trans = {"t": 0.0, "dur": 0.4, "did": false, "mid": func(): enter_room(nxt, dir)}

func later(s: float, fn: Callable) -> void:
	timers.append({"t": s, "fn": fn})

# ---------------------------------------------------------------- main loop
func _process(delta: float) -> void:
	var dt = minf(delta, 0.05)
	if guest:
		guest_step(dt)
		return
	if state != "play":
		_fx_step(dt)
		return
	if hitstop > 0: hitstop -= dt; dt *= 0.2
	if cine and cine.kind == "death" and cine.t < 1.9: dt *= 0.6
	t += dt; stats.time += dt
	for i in range(timers.size() - 1, -1, -1):
		var tm = timers[i]; tm.t -= dt
		if tm.t <= 0: timers.remove_at(i); tm.fn.call()
	if cine:
		for p in players: p.moving = false
		_update_cine(dt)
		_fx_step(dt)
		return
	if trans:
		trans.t += dt
		if not trans.did and trans.t >= trans.dur / 2: trans.did = true; trans.mid.call(); snap_camera()
		if trans.t >= trans.dur: trans = null
		_fx_step(dt)
		return
	for p in players: update_player(p, dt)
	if state != "play": return
	if players.size() > 1: _update_revive(dt)
	flow_t -= dt
	if flow_t <= 0: World.compute_flow(room, _flow_target()); flow_t = 0.25
	if room.pending_lock and _inside(me.pos, me.r): lock_room()
	if room.locked: room.lock_t += dt
	if room.locked and room.type == "combat" and enemies.is_empty():
		room.wave_t -= dt
		if room.wave_t <= 0:
			if room.wave < room.waves: spawn_wave(); room.wave_t = 0.7
			else: room_cleared()
	update_enemies(dt)
	if boss: update_boss(dt)
	update_pbullets(dt); update_ebullets(dt); update_pickups(dt); update_interact(dt)
	for pr in room.props: pr.flash -= dt
	_fx_step(dt)
	if banner: banner.t += dt; if banner.t > banner.dur: banner = null

func _flow_target() -> Vector2:
	return me.pos if not me.dead else nearest_player(me.pos).pos

func _fx_step(dt: float) -> void:
	for i in range(parts.size() - 1, -1, -1):
		var p = parts[i]; p.life -= dt
		if p.life <= 0: parts.remove_at(i); continue
		var dr = exp(-p.drag * dt); p.vel *= dr; p.pos += p.vel * dt
		if p.g != 0.0:
			p.vz -= p.g * dt; p.z += p.vz * dt
			if p.z < 0: p.z = 0.0; p.vz = 0.0; p.vel *= 0.4
		p.rot += p.spin * dt
	for i in range(texts.size() - 1, -1, -1):
		var tx = texts[i]; tx.life -= dt; tx.pos.y += tx.vy * dt; tx.vy *= exp(-3 * dt)
		if tx.life <= 0: texts.remove_at(i)
	hurt_flash = maxf(0, hurt_flash - dt); white_flash = maxf(0, white_flash - dt * 1.6)
	shake = maxf(0, shake - dt * 30)
	_update_camera(dt)
	_update_lights(dt)
	room_view.tick(dt)
	ent_view.queue_redraw(); glow_view.queue_redraw(); fx_view.queue_redraw()

# ---------------------------------------------------------------- camera & lights
func view_zoom() -> float:
	var vs = get_viewport_rect().size
	if vs.y > vs.x: return clampf(vs.x / (10 * T), 0.5, 1.6)
	return clampf(minf(vs.x / (14 * T), vs.y / (9.5 * T)), 0.5, 1.6)

func _update_camera(dt: float) -> void:
	var zt = 1.0
	if cine: zt = 1.2 if cine.kind == "death" else 1.32
	var z = view_zoom()
	cam.zoom = cam.zoom.lerp(Vector2(z * zt, z * zt), 1 - exp(-4 * dt))
	var target = me.pos + Vector2(0, -24)
	if cine and boss: target = target.lerp(Vector2(boss.pos.x, boss.pos.y - boss.r - minf(boss.z, 160)), 0.85)
	var vs = get_viewport_rect().size / cam.zoom
	var rw = D.RW * T
	var rh = D.RH * T
	target.x = rw / 2 if vs.x >= rw else clampf(target.x, vs.x / 2, rw - vs.x / 2)
	target.y = rh / 2 if vs.y >= rh else clampf(target.y, vs.y / 2, rh - vs.y / 2)
	cam.position = cam.position.lerp(target, 1 - exp(-8 * dt))
	cam.offset = Vector2(rng.randf_range(-shake, shake), rng.randf_range(-shake, shake)) if shake > 0.1 else Vector2.ZERO

func snap_camera() -> void:
	cam.zoom = Vector2.ONE * view_zoom()
	cam.position = me.pos
	_update_camera(10.0)

func _update_lights(dt: float) -> void:
	me_light.position = me.pos + Vector2(0, -24)
	var boss_fight: bool = boss != null and not boss.dead
	modulate_node.color = Color(0.6, 0.55, 0.66) if boss_fight else D.THEME[D.THEME_KEYS[0]].ambient
	me_light.energy = 0.55 if boss_fight else 0.3
	if boss_fight:
		boss_light.position = Vector2(boss.pos.x, boss.pos.y - boss.r - boss.z)
		boss_light.color = Color("#ff4a2a") if boss.phase2 else Color(boss.color)
		boss_light.energy = 0.9 + sin(t * 4) * 0.1
	else: boss_light.energy = 0.0
	for l in flash_lights: l.energy = maxf(0, l.energy - dt * 6.0)

func flash_light(p: Vector2, col: Color, energy = 1.4, scl = 1.4) -> void:
	var best: PointLight2D = flash_lights[0]
	for l in flash_lights: if l.energy < best.energy: best = l
	best.position = p; best.color = col; best.energy = energy; best.texture_scale = scl

# ---------------------------------------------------------------- effects
func sfx(n: String) -> void:
	Snd.sfx(n)
	if Lan.role == "host" and Lan.is_live(): _net_sfx.append(n)

func add_shake(v: float) -> void:
	shake = maxf(shake, v)
	if Lan.role == "host" and Lan.is_live(): _net_shake = maxf(_net_shake, v)

func add_part(o: Dictionary) -> void:
	if parts.size() > 600: parts = parts.slice(60)
	var p = {"pos": o.get("pos", Vector2()), "vel": o.get("vel", Vector2()), "z": o.get("z", 0.0), "vz": o.get("vz", 0.0), "g": o.get("g", 0.0),
		"life": o.get("life", 0.5), "max": o.get("life", 0.5), "size": o.get("size", 4.0), "col": o.get("col", Color.WHITE), "type": o.get("type", "dot"),
		"drag": o.get("drag", 3.0), "rot": o.get("rot", rng.randf() * TAU), "spin": o.get("spin", 0.0)}
	parts.append(p)
	if Lan.role == "host" and Lan.is_live() and _net_fx.size() < 220: _net_fx.append([0, p.type, p.pos.x, p.pos.y, p.vel.x, p.vel.y, p.z, p.vz, p.g, p.life, p.size, p.col.to_html(), p.drag, p.spin])

func puff(p: Vector2, col: Color, s = 1.0) -> void:
	add_part({"pos": p, "vel": Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40)), "type": "puff", "size": rng.randf_range(5, 9) * s, "life": rng.randf_range(0.35, 0.6), "col": col})

func juice(p: Vector2, col: Color, n: int, power = 1.0) -> void:
	for i in n:
		var a = rng.randf() * TAU
		var s = rng.randf_range(60, 220) * power
		add_part({"pos": p, "z": rng.randf_range(6, 20), "vel": Vector2(cos(a) * s, sin(a) * s * 0.7), "vz": rng.randf_range(120, 320) * power, "g": 900.0, "type": "dot", "size": rng.randf_range(2.5, 5.5), "life": rng.randf_range(0.5, 0.9), "col": col, "drag": 1.5})

func chunks(p: Vector2, col: Color, n: int, power = 1.0) -> void:
	for i in n:
		var a = rng.randf() * TAU
		var s = rng.randf_range(80, 260) * power
		add_part({"pos": p, "z": rng.randf_range(4, 20), "vel": Vector2(cos(a) * s, sin(a) * s * 0.6), "vz": rng.randf_range(160, 380) * power, "g": 950.0, "type": "chunk", "size": rng.randf_range(3.5, 6.5) * minf(1.6, power), "life": rng.randf_range(0.7, 1.1), "col": col, "drag": 1.4, "spin": rng.randf_range(-12, 12)})

func float_text(p: Vector2, txt: String, col: Color, life = 0.8, size = 16.0) -> void:
	texts.append({"pos": p, "txt": txt, "col": col, "life": life, "max": life, "size": size, "vy": -50.0})
	if Lan.role == "host" and Lan.is_live(): _net_fx.append([1, p.x, p.y, txt, col.to_html(), life, size])

func splat(p: Vector2, r: float, col: Color) -> void:
	var d = {"x": p.x, "y": p.y, "r": r, "col": col, "seed": rng.randi()}
	room.decals.append(d)
	if room.decals.size() > 300: room.decals.pop_front()
	room_view.queue_redraw()
	if Lan.role == "host" and Lan.is_live(): _net_fx.append([2, p.x, p.y, r, col.to_html(), d.seed])

func glow_burst(p: Vector2) -> void:
	add_part({"pos": p, "type": "flare", "size": 70.0, "life": 0.25, "col": Color("#fff1b0")})

func drop_coins(p: Vector2, n: int) -> void:
	for i in n:
		room.pickups.append({"type": "coin", "pos": p, "z": 2.0, "vel": Vector2(rng.randf_range(-130, 130), rng.randf_range(-130, 130)), "vz": rng.randf_range(160, 280), "t": 0.0, "seed": rng.randf() * 10, "uid": _next_uid()})

func _next_uid() -> int:
	_uid += 1
	return _uid

# ---------------------------------------------------------------- chefs
func nearest_player(p: Vector2) -> Player:
	var best: Player = null
	var bd = INF
	for pl in players:
		if pl.dead: continue
		var d = p.distance_squared_to(pl.pos)
		if d < bd: bd = d; best = pl
	return best if best else me

func nearest_target(p: Player, max_d: float):
	var best = null
	var bd = max_d * max_d
	var eye = p.pos + Vector2(0, -18)
	for e in enemies:
		if e.state == "spawn" or e.dead: continue
		var ep: Vector2 = e.pos + Vector2(0, -e.r)
		var d = eye.distance_squared_to(ep)
		if d < bd and World.los(room, eye, ep): bd = d; best = ep
	if boss and not boss.dead and not boss.dying and boss.z < 30 and boss.state != "intro" and boss.state != "drop":
		var bp = Vector2(boss.pos.x, boss.pos.y - boss.r)
		var d = eye.distance_squared_to(bp)
		if d < bd: best = bp
	return best

func update_player(p: Player, dt: float) -> void:
	if p.dead:
		p.moving = false; p.vel = Vector2.ZERO; p.ko_t += dt; p.act = null
		p.inp.dash = false; p.inp.swap = false; p.inp.use = false
		return
	var mv: Vector2 = p.inp.move
	if p.enter_t > 0: p.enter_t -= dt; mv = p.enter_dir
	p.moving = mv.length() > 0.1
	if p.inp.auto:
		var tg = nearest_target(p, 560)
		if tg != null: p.aim = (tg - (p.pos + Vector2(0, -18))).angle()
		elif p.moving: p.aim = mv.angle()
	elif p.inp.aim != null: p.aim = p.inp.aim
	elif p.moving: p.aim = mv.angle()
	p.facing = 1 if cos(p.aim) >= 0 else -1
	p.dash_cd -= dt
	if p.inp.dash and p.dash_cd <= 0:
		p.dash_dir = mv.normalized() if mv.length() > 0.1 else Vector2.from_angle(p.aim)
		p.dash_t = 0.17; p.dash_cd = p.dash_cd_max; p.iframes = maxf(p.iframes, 0.24)
		sfx("dash")
		if p == me: Haptic.buzz(12)
		for i in 6: puff(p.pos + Vector2(0, -4), Color.WHITE, 0.9)
	p.inp.dash = false
	if p.dash_t > 0:
		p.dash_t -= dt; p.vel = p.dash_dir * 720
		add_part({"pos": p.pos, "type": "ghost", "life": 0.25, "size": 1.0, "col": Color("#bfe9ff")})
	else:
		var k = 1 - exp(-16 * dt)
		p.vel += (mv * p.speed - p.vel) * k
	var res = World.move_box(room, p.pos, p.vel * dt, p.r)
	p.pos = res[0]
	if p.moving:
		p.walk_t += dt
		if rng.randf() < dt * 7: puff(p.pos + Vector2(rng.randf_range(-6, 6), 0), Color.WHITE, 0.5)
	p.iframes -= dt; p.recoil = maxf(0, p.recoil - dt * 40); p.muzzle_t -= dt
	p.blink_t -= dt
	if p.blink_t < -0.12: p.blink_t = rng.randf_range(2, 4.5)
	if p.inp.swap and p.weapons.size() > 1:
		p.wi = (p.wi + 1) % p.weapons.size(); sfx("swap")
		float_text(p.pos + Vector2(0, -84), D.WEAPONS[p.weapons[p.wi]].name, Color.WHITE, 0.9, 16)
	p.inp.swap = false
	p.fire_cd -= dt
	if p.inp.fire and p.fire_cd <= 0 and p.dash_t <= 0: fire_weapon(p)
	_find_interact(p)
	if p.inp.use and p.act != null: _do_interact(p, p.act)
	p.inp.use = false
	check_exit(p)

func max_weapons(p: Player) -> int:
	return 4 if p.ch == "gusto" else 3

func fire_weapon(p: Player) -> void:
	var w: Dictionary = D.WEAPONS[p.weapons[p.wi]]
	p.fire_cd = 1.0 / w.rate
	var n: int = w.count
	var fan: float = w.get("fan", 0.0)
	var hand = p.pos + Vector2(0, -18) + Vector2.from_angle(p.aim) * 26
	for i in n:
		var a = p.aim + (fan * (float(i) / (n - 1) - 0.5) if n > 1 else 0.0) + rng.randf_range(-w.spread, w.spread)
		var b = Bullet.new()
		b.pos = hand; b.vel = Vector2.from_angle(a) * w.speed * rng.randf_range(0.92, 1.05); b.r = w.r; b.dmg = w.dmg * p.dmg_mul; b.dmg_mul = p.dmg_mul
		b.life = w.life * rng.randf_range(0.9, 1.1); b.kind = w.kind; b.key = p.weapons[p.wi]; b.w = w
		b.pierce = w.get("pierce", 0); b.bounce = w.get("bounce", 0); b.rot = a; b.owner = p
		pbul.append(b)
	p.recoil = w.kick; p.muzzle_t = 0.06
	if w.has("shake") and p == me: add_shake(w.shake)
	for i in 3: add_part({"pos": hand, "vel": Vector2.from_angle(p.aim) * rng.randf_range(40, 140) + Vector2(rng.randf_range(-30, 30), rng.randf_range(-30, 30)), "type": "dot", "size": rng.randf_range(2, 4), "life": 0.2, "col": Color(w.col)})
	sfx(w.sfx)

func hurt_player(p: Player, dmg: int, src: Vector2) -> bool:
	if p.iframes > 0 or p.dash_t > 0 or state != "play" or p.dead: return false
	p.hp -= dmg; p.iframes = 1.0; sfx("hurt")
	if p == me:
		add_shake(9); hitstop = 0.05; hurt_flash = 0.35; Haptic.buzz(70 if p.hp > 2 else 140)
	elif Lan.role == "host": Lan.send(["fx", "hurt", p.hp <= 2])
	p.vel += (p.pos - src).normalized() * 320
	float_text(p.pos + Vector2(0, -70), D.QUIPS_HURT.pick_random(), Color("#ff6a5e"), 0.8, 18)
	juice(p.pos + Vector2(0, -20), Color.WHITE, 6, 0.7)
	if p.hp <= 0:
		if players.size() > 1: _player_down(p)
		else: game_over()
	return true

func hurt_near(p: Vector2, rad: float, dmg: int, y_off = 0.0) -> void:
	for pl in players:
		if not pl.dead and (pl.pos + Vector2(0, -y_off)).distance_to(p) < rad: hurt_player(pl, dmg, p)

func _player_down(p: Player) -> void:
	p.dead = true; p.hp = 0; p.ko_t = 0.0; p.revive_t = 0.0
	float_text(p.pos + Vector2(0, -84), "CHEF DOWN!", Color("#ff6a5e"), 1.4, 22); sfx("bossdie")
	if players.all(func(o): return o.dead): game_over()

func revive(p: Player, hp = 2) -> void:
	p.dead = false; p.hp = mini(p.max_hp, hp); p.iframes = 2.0; p.revive_t = 0.0
	sfx("heal"); float_text(p.pos + Vector2(0, -86), "BACK ON THE LINE!", Color("#8fdcc8"), 1.4, 18)
	add_part({"pos": p.pos, "type": "wave", "size": 120.0, "life": 0.45, "col": Color("#8fdcc8")})

func revive_all() -> void:
	for p in players: if p.dead and state == "play": revive(p)

func _update_revive(dt: float) -> void:
	for d in players:
		if not d.dead: continue
		d.ko_t += dt
		var helped = players.any(func(o): return not o.dead and o.pos.distance_to(d.pos) < 64)
		if helped:
			d.revive_t += dt
			if d.revive_t >= 2.2: revive(d)
		else: d.revive_t = maxf(0, d.revive_t - dt * 0.5)

func game_over() -> void:
	if state != "play": return
	state = "over"; Snd.stop(); Snd.jingle("lose"); add_shake(12)
	if Lan.role == "host": Lan.send(["end", false, stats])
	get_tree().create_timer(1.2).timeout.connect(func(): ended.emit(false))

func victory() -> void:
	state = "win"; Snd.stop(); Snd.jingle("win")
	for i in 40: add_part({"pos": me.pos + Vector2(rng.randf_range(-120, 120), -rng.randf_range(40, 160)), "vel": Vector2(rng.randf_range(-60, 60), rng.randf_range(-60, 20)), "type": "star", "size": rng.randf_range(5, 9), "life": rng.randf_range(0.8, 1.6), "col": [Color("#ffdf5a"), Color("#ef4b3f"), Color("#8fdcc8"), Color.WHITE].pick_random()})
	if Lan.role == "host": Lan.send(["end", true, stats])
	get_tree().create_timer(1.4).timeout.connect(func(): ended.emit(true))

# ---------------------------------------------------------------- pickups & chests
func _find_interact(p: Player) -> void:
	p.act = null
	var bd = INF
	for k in room.pickups:
		if k.type != "weapon" or k.t < 0.6: continue
		var d = p.pos.distance_squared_to(k.pos)
		if d < 50 * 50 and d < bd:
			bd = d; p.act = {"kind": "weapon", "k": k, "verb": "TAKE" if p.weapons.size() < max_weapons(p) else "SWAP"}

func _do_interact(p: Player, a: Dictionary) -> void:
	if a.kind == "weapon":
		room.pickups.erase(a.k)
		equip_weapon(p, a.k.id)

func equip_weapon(p: Player, id: String) -> void:
	var d: Dictionary = D.WEAPONS[id]
	var col: Color = D.RARITY[d.tier].col
	if p.weapons.has(id): p.wi = p.weapons.find(id)
	elif p.weapons.size() < max_weapons(p): p.weapons.append(id); p.wi = p.weapons.size() - 1
	else:
		var old: String = p.weapons[p.wi]; p.weapons[p.wi] = id
		room.pickups.append({"type": "weapon", "id": old, "pos": p.pos + Vector2(rng.randf_range(-10, 10), 12), "z": 8.0, "vel": Vector2(rng.randf_range(-80, 80), rng.randf_range(40, 90)), "vz": 220.0, "t": 0.0, "seed": rng.randf() * 10, "uid": _next_uid()})
	sfx("equip"); float_text(p.pos + Vector2(0, -88), d.name.to_upper() + "!", col, 1.5, 20)
	for i in 12: add_part({"pos": p.pos + Vector2(0, -24), "vel": Vector2(rng.randf_range(-150, 150), rng.randf_range(-150, 60)), "type": "star", "size": rng.randf_range(3, 6), "life": 0.5, "col": col, "drag": 3.0})

func roll_weapon(min_tier: int, avoid = []) -> String:
	var wts = []
	for i in D.TIER_W.size(): wts.append(0.0 if i < min_tier else D.TIER_W[i])
	var total = 0.0
	for v in wts: total += v
	var r = rng.randf() * total
	var tier = min_tier
	for i in wts.size():
		r -= wts[i]
		if r <= 0: tier = i; break
	var taken = {}
	for p in players: for w in p.weapons: taken[w] = true
	for k in room.pickups: if k.type == "weapon": taken[k.id] = true
	for a in avoid: taken[a] = true
	var pool = []
	for k in D.WEAPONS: if D.WEAPONS[k].tier == tier and not taken.has(k): pool.append(k)
	if pool.is_empty():
		for k in D.WEAPONS: if D.WEAPONS[k].tier == tier: pool.append(k)
	if pool.is_empty(): return "mustard"
	return pool[rng.randi_range(0, pool.size() - 1)]

func open_chest(ch: Dictionary) -> void:
	ch.open = true; ch.t = 0.0; sfx("chest")
	if Lan.role == "host": Lan.send(["fx", "buzz", 25])
	Haptic.buzz(25)
	var col = Color("#ffb52e") if ch.tier == "boss" else Color("#ffdf5a")
	var cp = Vector2(ch.x, ch.y)
	for i in (10 if ch.tier == "room" else 20): add_part({"pos": cp + Vector2(rng.randf_range(-20, 20), -30), "vel": Vector2(rng.randf_range(-80, 80), rng.randf_range(-140, -40)), "type": "star", "size": rng.randf_range(4, 7), "life": 0.8, "col": col})
	flash_light(cp + Vector2(0, -20), col, 1.2, 1.6)
	var spawn_w = func(min_t: int): room.pickups.append({"type": "weapon", "id": roll_weapon(min_t), "pos": cp + Vector2(0, 48), "z": 30.0, "vel": Vector2.ZERO, "vz": 260.0, "t": 0.0, "seed": rng.randf() * 10, "uid": _next_uid()})
	if ch.tier == "boss": spawn_w.call(3); drop_coins(cp + Vector2(0, 30), 10)
	elif ch.tier == "treasure": spawn_w.call(2); drop_coins(cp + Vector2(0, 30), 4)
	else:
		var r = rng.randf()
		if r < 0.55: spawn_w.call(0)
		else:
			drop_coins(cp + Vector2(0, 30), rng.randi_range(5, 9))
			if rng.randf() < 0.5: room.pickups.append({"type": "heart", "pos": cp + Vector2(0, 40), "z": 0.0, "vel": Vector2.ZERO, "vz": 220.0, "t": 0.0, "seed": 0.0, "uid": _next_uid()})

func update_pickups(dt: float) -> void:
	for i in range(room.pickups.size() - 1, -1, -1):
		var k: Dictionary = room.pickups[i]
		k.t += dt
		if k.vz != 0.0 or k.z > 0:
			k.vz -= 900 * dt; k.z += k.vz * dt
			if k.z <= 0: k.z = 0.0; k.vz = -k.vz * 0.45 if absf(k.vz) > 90 else 0.0
		k.pos = World.move_box(room, k.pos, k.vel * dt, 6.0)[0]
		k.vel *= exp(-4 * dt)
		var p = nearest_player(k.pos)
		var d: float = p.pos.distance_to(k.pos)
		if k.type == "coin":
			if k.t > 0.45 and d < 110: k.pos = k.pos.lerp(p.pos, minf(1, dt * 9))
			if k.t > 0.45 and d < 20:
				room.pickups.remove_at(i); stats.coins += 1; sfx("coin")
				add_part({"pos": k.pos + Vector2(0, -10), "type": "star", "size": 6.0, "life": 0.3, "col": Color("#ffdf5a")})
		elif k.type == "heart":
			if k.t > 0.4 and d < 24 and p.hp < p.max_hp:
				room.pickups.remove_at(i); p.hp = mini(p.max_hp, p.hp + 2); sfx("heal"); float_text(p.pos + Vector2(0, -80), "YUM!", Color("#ff8a9a"), 0.9, 20)

func update_interact(dt: float) -> void:
	var ch = room.chest
	if ch:
		ch.t += dt
		if not ch.open:
			for p in players:
				if not p.dead and p.pos.distance_to(Vector2(ch.x, ch.y)) < 54: open_chest(ch); break
	var h = room.hatch
	if h:
		h.t += dt
		if h.t > 0.8 and not h.get("used", false):
			for p in players:
				if not p.dead and p.pos.distance_to(Vector2(h.x, h.y)) < 40: h.used = true; victory(); break

# ---------------------------------------------------------------- bullets
func update_pbullets(dt: float) -> void:
	for i in range(pbul.size() - 1, -1, -1):
		if i >= pbul.size(): continue
		var b: Bullet = pbul[i]
		b.age += dt
		if b.w.has("homing"):
			var tg = _nearest_foe(b.pos, 380)
			if tg != null:
				var cur = b.vel.angle()
				var s = b.vel.length()
				var da = wrapf((tg - b.pos).angle() - cur, -PI, PI)
				b.vel = Vector2.from_angle(cur + clampf(da, -b.w.homing * dt, b.w.homing * dt)) * s
		var o = b.pos
		b.pos += b.vel * dt; b.rot += dt * (14.0 if b.kind == "wheel" else 10.0)
		b.life -= dt
		var dead = b.life <= 0
		var tx = int(floor(b.pos.x / T))
		var ty = int(floor(b.pos.y / T))
		if not dead and room.solid(tx, ty):
			var pr = null
			for q in room.props: if q.tx == tx and q.ty == ty: pr = q; break
			if pr: hit_prop(pr, maxf(1, b.dmg))
			if b.bounce > 0 and pr == null:
				b.bounce -= 1
				if room.solid(int(floor(b.pos.x / T)), int(floor(o.y / T))): b.vel.x = -b.vel.x
				if room.solid(int(floor(o.x / T)), int(floor(b.pos.y / T))): b.vel.y = -b.vel.y
				b.pos = o; sfx("bonk")
			else:
				dead = true
				juice(o, Color(b.w.col) if b.kind == "blob" else Color("#dddddd"), 3, 0.4)
				if b.kind == "blob": splat(o + Vector2(0, 16), 5, Color(b.w.col))
		if not dead:
			for e in enemies:
				if e.state == "spawn" or e.dead or b.hits.has(e): continue
				if b.pos.distance_to(e.pos + Vector2(0, -e.r)) < e.r + b.r:
					b.hits[e] = true; _bullet_hit(b, e, false)
					b.pierce -= 1
					if b.pierce < 0: dead = true; break
		if not dead and _boss_hittable() and not b.hits.has(boss) and b.pos.distance_to(Vector2(boss.pos.x, boss.pos.y - boss.r)) < boss.r * 0.9 + b.r:
			b.hits[boss] = true; _bullet_hit(b, boss, true); juice(b.pos, Color(boss.color), 3, 0.5)
			b.pierce -= 1
			if b.pierce < 0: dead = true
		if dead:
			pbul.remove_at(i); _bullet_end(b)

func _nearest_foe(p: Vector2, max_d: float):
	var best = null
	var bd = max_d * max_d
	for e in enemies:
		if e.dead or e.state == "spawn": continue
		var ep: Vector2 = e.pos + Vector2(0, -e.r)
		var d = p.distance_squared_to(ep)
		if d < bd: bd = d; best = ep
	if _boss_hittable():
		var bp = Vector2(boss.pos.x, boss.pos.y - boss.r)
		if p.distance_squared_to(bp) < bd: best = bp
	return best

func _bullet_hit(b: Bullet, tg, is_boss: bool) -> void:
	var dmg = b.dmg
	var crit = false
	if b.w.has("crit") and rng.randf() < b.w.crit: dmg *= 2; crit = true
	if is_boss: damage_boss(dmg, crit)
	else: damage_enemy(tg, dmg, b.vel, crit)
	if b.w.has("slow") and not is_boss: tg.slow_t = maxf(tg.slow_t, b.w.slow)

func _bullet_end(b: Bullet) -> void:
	if b.w.has("explode"): explode_at(b.pos, b.w.explode.r, b.w.explode.dmg * b.dmg_mul, Color(b.w.col))
	if b.w.has("split"):
		var s: Dictionary = b.w.split
		for k in s.n:
			var a: float = float(k) / s.n * TAU + rng.randf_range(-0.2, 0.2)
			var nb = Bullet.new()
			nb.pos = b.pos; nb.vel = Vector2.from_angle(a) * s.speed * rng.randf_range(0.85, 1.1); nb.r = s.r; nb.dmg = s.dmg * b.dmg_mul; nb.dmg_mul = b.dmg_mul
			nb.life = s.life * rng.randf_range(0.8, 1.1); nb.kind = s.kind; nb.key = b.key + "_split"; nb.w = {"col": s.col}; nb.hits = b.hits.duplicate(); nb.rot = a; nb.owner = b.owner
			pbul.append(nb)
		if not b.w.has("explode"): sfx("pop")

func explode_at(p: Vector2, r: float, dmg: float, col: Color) -> void:
	for e in enemies:
		if not e.dead and e.state != "spawn" and p.distance_to(e.pos + Vector2(0, -e.r)) < r + e.r: damage_enemy(e, dmg, e.pos - p, false)
	if _boss_hittable() and p.distance_to(Vector2(boss.pos.x, boss.pos.y - boss.r)) < r + boss.r: damage_boss(dmg, false)
	for pr in room.props.duplicate():
		if p.distance_to(Vector2((pr.tx + 0.5) * T, (pr.ty + 0.5) * T)) < r: hit_prop(pr, dmg)
	add_part({"pos": p, "type": "flare", "size": r * 1.3, "life": 0.3, "col": Color("#fff1b0")})
	add_part({"pos": p + Vector2(0, 12), "type": "wave", "size": r * 1.5, "life": 0.35, "col": col})
	for i in 8: puff(p + Vector2(rng.randf_range(-r, r) * 0.5, rng.randf_range(-r, r) * 0.4), Color.WHITE, 1.3)
	juice(p, col, 10, 1.1); splat(p + Vector2(0, 12), r * 0.35, col)
	flash_light(p, Color(1, 0.8, 0.45), 1.6, 1.6)
	sfx("boom"); add_shake(5)

func hit_prop(pr: Dictionary, dmg: float) -> void:
	pr.hp -= dmg; pr.flash = 0.1; sfx("hit")
	if pr.hp <= 0:
		room.tiles[pr.ty * D.RW + pr.tx] = D.T_FLOOR
		room.props.erase(pr)
		var p = Vector2((pr.tx + 0.5) * T, (pr.ty + 0.7) * T)
		sfx("breakit")
		if pr.kind == "sack":
			for i in 12: puff(p + Vector2(rng.randf_range(-16, 16), -16 + rng.randf_range(-10, 10)), Color.WHITE, 1.5)
			splat(p, 18, Color(1, 1, 1, 0.8))
		else:
			juice(p + Vector2(0, -16), Color("#a86d36"), 10, 1.0); juice(p + Vector2(0, -16), Color("#ef4b3f"), 4, 0.8); splat(p, 14, Color(0.47, 0.27, 0.12, 0.45))
		if rng.randf() < 0.4: drop_coins(p, rng.randi_range(1, 2))
		World.compute_flow(room, me.pos)
		_build_occluders(); room_view.queue_redraw()

func eshoot(p: Vector2, a: float, sp: float, kind: String, extra = {}) -> void:
	var sizes = {"tear": 6.0, "leaf": 7.0, "sesame": 5.0, "scoop": 9.0, "fire": 8.0, "bomb": 12.0}
	var b = Bullet.new()
	b.pos = p; b.vel = Vector2.from_angle(a) * sp; b.r = sizes.get(kind, 6.0); b.kind = kind; b.life = extra.get("life", 6.0)
	b.rot = a; b.spin = 8.0 if kind == "leaf" else 0.0
	ebul.append(b)

func update_ebullets(dt: float) -> void:
	for i in range(ebul.size() - 1, -1, -1):
		if i >= ebul.size(): continue
		var b: Bullet = ebul[i]
		b.pos += b.vel * dt; b.life -= dt; b.rot += dt * b.spin
		var dead = b.life <= 0
		if not dead and room.solid(int(floor(b.pos.x / T)), int(floor(b.pos.y / T))): dead = true; puff(b.pos, Color.WHITE, 0.5)
		if not dead:
			for pl in players:
				if not pl.dead and b.pos.distance_to(pl.pos + Vector2(0, -14)) < b.r + 8 and hurt_player(pl, 1, b.pos): dead = true; break
		if dead: ebul.remove_at(i)

# ---------------------------------------------------------------- veggies
func spawn_enemy(type: String, p: Vector2, elite = false) -> Enemy:
	var d: Dictionary = D.ENEMY[type]
	var e = Enemy.new()
	e.uid = _next_uid(); e.type = type; e.pos = p; e.r = d.r; e.base_r = d.r; e.hp = d.hp; e.speed = d.speed
	e.t = rng.randf() * 10; e.cd = rng.randf_range(1, 2.2); e.wob = rng.randf() * TAU; e.dir = rng.randf() * TAU; e.elite = elite
	if elite: e.r = d.r * 1.2; e.hp *= 2.2
	e.max_hp = e.hp
	enemies.append(e)
	return e

func _move_e(e: Enemy, d: Vector2) -> bool:
	var res = World.move_box(room, e.pos, d, e.r)
	e.pos = res[0]
	return res[1]

func _chase(e: Enemy, dt: float, tg: Player, mul = 1.0) -> void:
	var a: float
	if not World.los(room, e.pos + Vector2(0, -6), tg.pos + Vector2(0, -6)):
		var fd = World.flow_dir(room, e.pos)
		a = (tg.pos - e.pos).angle() if fd == null else fd
	else: a = (tg.pos - e.pos).angle()
	_move_e(e, Vector2.from_angle(a) * e.speed * mul * dt)

func _strafe(e: Enemy, dt: float, tg: Player, pref: float) -> void:
	var dv = tg.pos - e.pos
	var d = maxf(dv.length(), 1.0)
	if d > pref + 50 or not World.los(room, e.pos + Vector2(0, -6), tg.pos + Vector2(0, -6)): _chase(e, dt, tg); return
	var acc = Vector2.ZERO
	if d < pref - 40: acc -= dv / d
	var s = 1.0 if sin(e.t * 0.9 + e.wob) > 0 else -1.0
	acc += Vector2(-dv.y, dv.x) / d * s * 0.8
	_move_e(e, acc.normalized() * e.speed * dt)

func update_enemies(dt: float) -> void:
	for e in enemies:
		var tg = nearest_player(e.pos)
		e.t += dt; e.flash -= dt; e.hit_t -= dt; e.pop_t -= dt
		if e.kb.length() > 0:
			_move_e(e, e.kb * dt); e.kb *= exp(-10 * dt)
			if e.kb.length() < 5: e.kb = Vector2.ZERO
		if e.state == "spawn":
			e.st -= dt
			if e.st <= 0:
				e.state = "idle"; e.st = rng.randf_range(0.3, 0.9); e.pop_t = 0.3
				for i in 6: puff(e.pos + Vector2(0, -e.r), Color.WHITE)
			continue
		var dv: Vector2 = tg.pos - e.pos
		var d = maxf(dv.length(), 1.0)
		e.look = dv / d
		e.slow_t -= dt
		var edt = dt * 0.5 if e.slow_t > 0 else dt
		match e.type:
			"tomato": _ai_tomato(e, edt, tg, dv, d)
			"onion": _ai_onion(e, edt, tg, d)
			"egg": _ai_egg(e, edt, tg, d)
			"sausage": _ai_sausage(e, edt, tg, dv, d)
		if e.dead: continue
		hurt_near(e.pos + Vector2(0, -e.r), e.r * 0.8 + 9, 1, 14)
	for i in enemies.size():
		for j in range(i + 1, enemies.size()):
			var a: Enemy = enemies[i]
			var b: Enemy = enemies[j]
			var dv = b.pos - a.pos
			var d = dv.length()
			var m = a.r + b.r
			if d > 0 and d < m:
				var push = (m - d) / 2
				var u = dv / d
				_move_e(a, -u * push); _move_e(b, u * push)
	enemies = enemies.filter(func(e): return not e.dead)

func _ai_tomato(e: Enemy, dt: float, tg: Player, dv: Vector2, d: float) -> void:
	if e.state == "idle":
		_chase(e, dt, tg); e.st -= dt
		if e.st <= 0:
			if d < 300 and World.los(room, e.pos + Vector2(0, -10), tg.pos + Vector2(0, -10)): e.state = "wind"; e.st = 0.5
			else: e.st = 0.5
	elif e.state == "wind":
		e.st -= dt; e.dir = dv.angle()
		if e.st <= 0: e.state = "charge"; e.st = 0.55; sfx("whoosh")
	elif e.state == "charge":
		e.st -= dt
		var hit = _move_e(e, Vector2.from_angle(e.dir) * 400 * dt)
		if rng.randf() < 0.5: puff(e.pos, Color("#ffd9d0"), 0.5)
		if hit: e.state = "stun"; e.st = 0.7; add_shake(3); sfx("bonk")
		elif e.st <= 0: e.state = "idle"; e.st = rng.randf_range(1.2, 2)
	elif e.state == "stun":
		e.st -= dt
		if e.st <= 0: e.state = "idle"; e.st = rng.randf_range(1, 1.8)

func _ai_onion(e: Enemy, dt: float, tg: Player, d: float) -> void:
	if e.state == "idle":
		_strafe(e, dt, tg, 200); e.cd -= dt
		if e.cd <= 0 and d < 480: e.state = "cry"; e.st = 0.5
	elif e.state == "cry":
		e.st -= dt
		if e.st <= 0:
			var n = 8
			var off = rng.randf() * TAU
			for i in n: eshoot(e.pos + Vector2(0, -14), off + float(i) / n * TAU, 150, "tear")
			sfx("sob"); e.state = "idle"; e.cd = rng.randf_range(2.2, 3.2)

func _ai_egg(e: Enemy, dt: float, tg: Player, d: float) -> void:
	if e.state == "idle":
		_chase(e, dt, tg)
		if d < 72: e.state = "fuse"; e.st = 0.7; sfx("hiss")
	elif e.state == "fuse":
		e.st -= dt
		if e.st <= 0: kill_enemy(e)

func _ai_sausage(e: Enemy, dt: float, tg: Player, dv: Vector2, d: float) -> void:
	if e.state == "idle":
		var step = Vector2.from_angle(e.dir) * e.speed * dt
		var o = e.pos
		if _move_e(e, step):
			if absf(e.pos.x - (o.x + step.x)) > 0.5: e.dir = PI - e.dir
			if absf(e.pos.y - (o.y + step.y)) > 0.5: e.dir = -e.dir
			e.dir += rng.randf_range(-0.25, 0.25); sfx("boing"); puff(e.pos, Color.WHITE, 0.7)
		e.cd -= dt
		if e.cd <= 0 and d < 420: e.state = "wind"; e.st = 0.45
	elif e.state == "wind":
		e.st -= dt; e.dir = dv.angle()
		if e.st <= 0: e.state = "idle"; e.cd = rng.randf_range(2.2, 3.4); sfx("whoosh")

func damage_enemy(e: Enemy, dmg: float, push: Vector2, crit: bool) -> void:
	if e.dead: return
	e.hp -= dmg; e.flash = 0.09; e.hit_t = 0.12
	if push.length() > 0: e.kb += push.normalized() * (90.0 if e.elite else 170.0)
	sfx("hit"); juice(e.pos + Vector2(0, -e.r), Color(D.ENEMY[e.type].juice), 3, 0.6)
	if crit: float_text(e.pos + Vector2(rng.randf_range(-8, 8), -e.r * 2 - 12), "CRIT %s" % _fmt(dmg), Color("#ffdf5a"), 0.7, 19)
	elif dmg >= 1 or rng.randf() < 0.3: float_text(e.pos + Vector2(rng.randf_range(-8, 8), -e.r * 2 - 10), _fmt(dmg), Color.WHITE, 0.5, 14)
	if e.hp <= 0: kill_enemy(e)

func _fmt(v: float) -> String:
	return str(snappedf(v, 0.1)).trim_suffix(".0")

func kill_enemy(e: Enemy, quiet = false) -> void:
	if e.dead: return
	e.dead = true; stats.kills += 1
	var d: Dictionary = D.ENEMY[e.type]
	var c = e.pos + Vector2(0, -e.r)
	splat(e.pos + Vector2(0, -4), e.r * 1.2, Color(d.juice))
	juice(c, Color(d.juice), 14, 1.1); chunks(c, Color(d.body), 6); chunks(e.pos + Vector2(0, -e.r * 1.6), Color(d.bit), 3, 0.8)
	glow_burst(c)
	for i in 5: puff(c, Color.WHITE, 0.8)
	add_part({"pos": c, "type": "ring", "size": e.r * 3, "life": 0.3, "col": Color.WHITE})
	flash_light(c, Color(d.juice).lightened(0.3), 0.9, 1.0)
	if quiet: return
	if e.type == "egg": _egg_boom(e)
	if e.elite: drop_coins(e.pos, 3); float_text(e.pos + Vector2(0, -e.r * 2.6), "ELITE DOWN!", Color("#ffdf5a"), 1.1, 20)
	sfx("splat"); add_shake(2)
	if rng.randf() < 0.3: float_text(e.pos + Vector2(0, -e.r * 2 - 14), D.QUIPS_KILL.pick_random(), Color("#ffdf5a"), 0.7, 18)
	drop_coins(e.pos, rng.randi_range(1, 2))
	if rng.randf() < 0.05: room.pickups.append({"type": "heart", "pos": e.pos, "z": 0.0, "vel": Vector2.ZERO, "vz": 220.0, "t": 0.0, "seed": 0.0, "uid": _next_uid()})

func _egg_boom(e: Enemy) -> void:
	var c = e.pos + Vector2(0, -e.r)
	var R0 = 78.0 * (1.25 if e.elite else 1.0)
	hurt_near(c, R0, 1, 14)
	for o in enemies:
		if o != e and not o.dead and o.state != "spawn" and c.distance_to(o.pos + Vector2(0, -o.r)) < R0 + o.r: damage_enemy(o, 3, o.pos - c, false)
	add_part({"pos": c, "type": "flare", "size": R0 * 1.4, "life": 0.3, "col": Color("#fff1b0")})
	add_part({"pos": c + Vector2(0, 12), "type": "wave", "size": R0 * 1.6, "life": 0.35, "col": Color("#ffd23d")})
	juice(c, Color("#ffd23d"), 16, 1.2); splat(c + Vector2(0, 12), 26, Color("#ffd23d"))
	flash_light(c, Color(1, 0.85, 0.4), 1.8, 1.8)
	sfx("boom"); add_shake(7)

# ---------------------------------------------------------------- boss
func spawn_boss() -> void:
	var d: Dictionary = D.BOSS_DEF[0]
	var by = (D.CY - 0.5) * T if me.pos.y > (D.CY + 0.5) * T else (D.CY + 1.5) * T
	boss = {"name": d.name, "title": d.title, "kind": d.kind, "color": d.color, "bullet": d.bullet, "r": d.r, "speed": d.speed,
		"pos": Vector2((D.CX + 0.5) * T, by), "hp": d.hp * (1.5 if players.size() > 1 else 1.0), "max_hp": d.hp * (1.5 if players.size() > 1 else 1.0),
		"state": "drop", "st": 0.7, "vz": 0.0, "z": 620.0, "t": 0.0, "flash": 0.0, "queue": [], "atk": "", "at": 0.0, "n": 0, "sub": 0,
		"phase2": false, "spin": 0.0, "cool": 0.0, "land_t": 0.0, "roar_t": 0.0, "dead": false, "dying": false, "recent": 0.0, "resist_t": 0.0,
		"tgt": null, "tgt_t": 0.0, "tx": 0.0, "ty": 0.0, "sx": 0.0, "sy": 0.0, "bar_k": 1.0}
	cine = {"kind": "intro", "t": 0.0, "dur": 3.6}
	banner = null
	later(0.5, func(): sfx("fall"))

func _boss_hittable() -> bool:
	return boss != null and not boss.dead and not boss.dying and boss.z < 30 and boss.state != "drop" and boss.state != "intro"

func _boss_land() -> void:
	boss.state = "intro"; boss.z = 0.0; boss.land_t = 0.25; boss.roar_t = 1.1
	add_shake(20); hitstop = 0.08; sfx("bigslam"); later(0.15, func(): sfx("roar"))
	for i in 26:
		var a = rng.randf() * TAU
		var s = rng.randf_range(120, 380)
		add_part({"pos": boss.pos, "vel": Vector2(cos(a) * s, sin(a) * s * 0.5), "type": "puff", "size": rng.randf_range(8, 16), "life": rng.randf_range(0.5, 0.9), "col": Color.WHITE, "drag": 4.0})
	for i in 3: add_part({"pos": boss.pos, "type": "wave", "size": 160.0 + i * 90, "life": 0.45 + i * 0.15, "col": Color.WHITE if i else Color("#ffc23d")})
	splat(boss.pos, 46, Color(0.16, 0.08, 0.12, 0.35))
	juice(boss.pos + Vector2(0, -boss.r), Color(boss.color), 18, 1.4)
	flash_light(boss.pos, Color(1, 0.9, 0.7), 2.2, 2.6)

func _update_cine(dt: float) -> void:
	cine.t += dt
	if boss:
		boss.t += dt; boss.flash -= dt; boss.land_t = maxf(0, boss.land_t - dt); boss.roar_t = maxf(0, boss.roar_t - dt)
	if cine.kind == "intro" and boss and boss.state == "drop":
		boss.st -= dt
		if boss.st <= 0:
			boss.vz -= 3200 * dt; boss.z = maxf(0, boss.z + boss.vz * dt)
			if boss.z == 0: _boss_land()
	elif cine.kind == "enrage" and boss:
		boss.flash = 0.05 if int(cine.t * 14) % 2 else 0.0
		if cine.t > 0.45 and not cine.get("w2", false):
			cine.w2 = true; add_part({"pos": boss.pos, "type": "wave", "size": 340.0, "life": 0.55, "col": Color.WHITE}); add_shake(12)
	elif cine.kind == "death" and boss:
		cine.boom_t = cine.get("boom_t", 0.0) - dt
		if cine.t < 1.7 and cine.boom_t <= 0:
			cine.boom_t = 0.13
			var p: Vector2 = boss.pos + Vector2(rng.randf_range(-boss.r, boss.r), -boss.r + rng.randf_range(-boss.r, boss.r))
			juice(p, Color(boss.color), 8, 0.9); add_part({"pos": p, "type": "ring", "size": 60.0, "life": 0.3, "col": Color.WHITE}); glow_burst(p)
			flash_light(p, Color(1, 0.9, 0.6), 1.4, 1.2)
			add_shake(6); sfx("boom" if rng.randf() < 0.5 else "splat"); boss.flash = 0.06
		if cine.t >= 1.7 and not boss.dead:
			boss.dead = true; white_flash = 1.0; add_shake(24)
			sfx("bossdie"); Snd.jingle("boss"); Haptic.buzz(220)
			if Lan.role == "host": Lan.send(["fx", "buzz", 220])
			for i in 7: splat(boss.pos + Vector2(rng.randf_range(-70, 70), rng.randf_range(-34, 34)), rng.randf_range(22, 40), Color(boss.color))
			for i in 4: juice(boss.pos + Vector2(0, -boss.r), Color(boss.color), 18, 1.7)
			chunks(boss.pos + Vector2(0, -boss.r), Color(boss.color), 16, 1.6)
			for i in 50: add_part({"pos": boss.pos + Vector2(rng.randf_range(-60, 60), -boss.r * 2), "z": rng.randf_range(20, 80), "vel": Vector2(rng.randf_range(-260, 260), rng.randf_range(-200, 120)), "vz": rng.randf_range(200, 520), "g": 700.0, "type": "confetti", "size": rng.randf_range(4, 7), "life": rng.randf_range(1.4, 2.4), "col": [Color("#ffdf5a"), Color("#ef4b3f"), Color("#8fdcc8"), Color.WHITE, Color("#ff8ad8")].pick_random(), "drag": 1.2})
			drop_coins(boss.pos, 15)
			float_text(boss.pos + Vector2(0, -boss.r * 2.4), "BOSS COOKED!", Color("#ffdf5a"), 2.0, 34)
	if cine.t >= cine.dur:
		var done: String = cine.kind
		cine = null
		if done == "intro" and boss: boss.state = "idle"; boss.st = 0.5
		elif done == "enrage" and boss:
			boss.state = "idle"; boss.st = 0.3; boss.flash = 0.0; boss.recent = 0.0
			for i in 2 + players.size(): spawn_enemy(D.FLOOR_POOL[0].filter(func(x): return x != "egg").pick_random(), World.random_floor_spot(room, me.pos, 200, rng))
			sfx("summon")
		elif done == "death": _after_boss()

func _after_boss() -> void:
	room.cleared = true; room.locked = false
	revive_all()
	boss = null
	later(0.4, _boss_rewards.bind(room))
	later(1.6, func(): Snd.play(D.THEME[D.THEME_KEYS[0]].song))

func _boss_rewards(rr: World.Room) -> void:
	rr.chest = {"x": (D.CX - 2.5) * T, "y": (D.CY + 0.5) * T + 14, "open": false, "t": 0.0, "tier": "boss"}
	rr.hatch = {"x": (D.CX + 2.5) * T, "y": (D.CY + 0.5) * T, "t": 0.0, "used": false}
	sfx("chest")
	for i in 12: puff(Vector2((D.CX + 0.5) * T + rng.randf_range(-40, 40), (D.CY + 0.5) * T + rng.randf_range(-14, 14)), Color.WHITE, 1.4)

func damage_boss(dmg: float, crit: bool, dot = false) -> void:
	var b = boss
	if b == null or b.dead or b.dying: return
	var cap: float = b.max_hp * D.BOSS_DPS_CAP
	b.recent += dmg
	var mult: float = cap / b.recent if b.recent > cap else 1.0
	var eff = dmg * mult
	if not b.phase2 and b.hp - eff < b.max_hp * 0.5: eff = maxf(0, b.hp - b.max_hp * 0.5 + 0.01)
	if mult < 0.6: b.resist_t = 1.2
	b.hp -= eff; b.flash = 0.07
	if not dot: sfx("tink" if mult < 0.6 else "hit")
	var col = Color("#b9c4d0") if mult < 0.6 else Color.WHITE
	if crit: float_text(b.pos + Vector2(rng.randf_range(-20, 20), -b.r * 2.3), "CRIT " + _fmt(eff), Color("#ffdf5a"), 0.7, 20)
	elif eff >= 1 or rng.randf() < 0.3: float_text(b.pos + Vector2(rng.randf_range(-20, 20), -b.r * 2.3), _fmt(eff), col, 0.5, 15)
	if b.hp <= 0: _kill_boss()

func _kill_boss() -> void:
	boss.dying = true; boss.hp = 0.0; boss.z = 0.0; boss.atk = ""; boss.roar_t = 1.7; stats.bosses += 1
	ebul.clear(); pbul.clear()
	for e in enemies: kill_enemy(e, true)
	enemies.clear()
	Snd.stop(); sfx("roar"); hitstop = 0.12
	cine = {"kind": "death", "t": 0.0, "dur": 3.0}

func _boss_target(dt: float) -> Player:
	if players.size() < 2: return me if not me.dead else nearest_player(me.pos)
	boss.tgt_t -= dt
	if boss.tgt == null or boss.tgt.dead or boss.tgt_t <= 0:
		var alive = players.filter(func(p): return not p.dead)
		boss.tgt = nearest_player(boss.pos) if (rng.randf() < 0.65 or alive.is_empty()) else alive.pick_random()
		boss.tgt_t = rng.randf_range(3.5, 5.5)
	return boss.tgt

func update_boss(dt: float) -> void:
	var b = boss
	if b.dead or b.dying: return
	var tg = _boss_target(dt)
	b.t += dt; b.flash -= dt; b.land_t = maxf(0, b.land_t - dt); b.roar_t = maxf(0, b.roar_t - dt)
	b.recent *= exp(-dt); b.resist_t = maxf(0, b.resist_t - dt)
	if not b.phase2 and b.hp < b.max_hp * 0.5:
		b.phase2 = true; b.roar_t = 1.2; b.z = 0.0; b.atk = ""; b.state = "idle"
		ebul.clear(); pbul.clear()
		sfx("roar"); Snd.boss_phase2(); add_shake(14); white_flash = 0.5
		if Lan.role == "host": Lan.send(["fx", "p2"])
		cine = {"kind": "enrage", "t": 0.0, "dur": 1.6}
		return
	if b.phase2 and rng.randf() < dt * 10: add_part({"pos": b.pos + Vector2(rng.randf_range(-b.r, b.r), -rng.randf_range(0, b.r * 2)), "vel": Vector2(0, rng.randf_range(-110, -50)), "type": "ember", "size": rng.randf_range(2, 3.5), "life": 0.6, "col": Color("#ff6a3a"), "drag": 0.5})
	var dv: Vector2 = tg.pos - b.pos
	var d = maxf(dv.length(), 1.0)
	if b.state == "intro":
		b.st -= dt
		if b.st <= 0: b.state = "idle"; b.st = 0.8
	elif b.state == "idle":
		b.st -= dt
		var s = 1.0 if d > 220 else -0.6
		b.pos = World.move_box(room, b.pos, dv / d * b.speed * s * dt, b.r * 0.8)[0]
		if b.st <= 0: _start_attack()
	else: _run_attack(dt * (1.15 if b.phase2 else 1.0), tg)
	if b.z < 20 and b.state != "intro": hurt_near(Vector2(b.pos.x, b.pos.y - b.r), b.r * 0.85 + 8, 2, 14)

func _start_attack() -> void:
	var b = boss
	if b.queue.is_empty():
		b.queue = D.BOSS_DEF[0].attacks.duplicate(); b.queue.shuffle()
	var a: String = b.queue.pop_back()
	if a == "summon" and enemies.size() >= 3: a = "aimed"
	b.atk = a; b.at = 0.0; b.n = 0; b.sub = 0; b.cool = 0.0; b.state = "attack"

func _end_attack(rest = 0.9) -> void:
	boss.state = "idle"; boss.st = rest * (0.45 if boss.phase2 else 1.0); boss.atk = ""; boss.z = 0.0

func _run_attack(dt: float, tg: Player) -> void:
	var b = boss
	var p2: bool = b.phase2
	var kind: String = b.bullet
	b.at += dt
	var sp = Vector2(b.pos.x, b.pos.y - b.r - b.z)
	var aim_at = (tg.pos + Vector2(0, -14) - sp).angle()
	match b.atk:
		"spiral":
			b.cool -= dt
			if b.cool <= 0:
				b.cool = 0.07 if p2 else 0.09
				var arms = 3 if p2 else 2
				for i in arms: eshoot(sp, b.spin + i * TAU / arms, 165, kind)
				b.spin += 0.23; b.n += 1
				if b.n % 3 == 0: sfx("eshoot")
			if b.at > 2.6: _end_attack()
		"aimed":
			if b.n < (4 if p2 else 3) and b.at > 0.35 + b.n * 0.45:
				var k = 7 if p2 else 5
				for i in k: eshoot(sp, aim_at + (i - (k - 1) / 2.0) * 0.16, 240, kind)
				b.n += 1; sfx("eshoot")
			if b.at > 2.1: _end_attack()
		"summon":
			if b.n == 0:
				b.n = 1
				for i in (3 if p2 else 2): spawn_enemy(D.FLOOR_POOL[0].pick_random(), World.random_floor_spot(room, tg.pos, 200, rng))
				sfx("summon")
			if b.at > 1.0: _end_attack(1.2)
		"slam":
			if b.sub == 0:
				b.sub = 1; b.sx = b.pos.x; b.sy = b.pos.y
				var tx = clampf(tg.pos.x, T * 2.5, (D.RW - 2.5) * T)
				var ty = clampf(tg.pos.y, T * 2.5, (D.RH - 2) * T)
				if not World.box_free(room, Vector2(tx, ty), b.r * 0.8): tx = (D.CX + 0.5) * T; ty = (D.CY + 0.5) * T
				b.tx = tx; b.ty = ty; sfx("jump")
			var T1 = 0.75
			if b.at < T1:
				var k: float = b.at / T1
				var e = 1.0 - pow(1.0 - k, 3)
				b.pos = Vector2(lerpf(b.sx, b.tx, e), lerpf(b.sy, b.ty, e)); b.z = sin(k * PI) * 170
			elif b.sub == 1:
				b.sub = 2; b.z = 0.0; b.pos = Vector2(b.tx, b.ty); b.land_t = 0.25
				sfx("slam"); add_shake(14)
				var n = 26 if p2 else 20
				for i in n: eshoot(b.pos + Vector2(0, -16), i * TAU / n, 190, kind)
				for i in 12: puff(b.pos + Vector2(rng.randf_range(-60, 60), rng.randf_range(-14, 14)), Color.WHITE, 1.6)
				add_part({"pos": b.pos, "type": "ring", "size": 160.0, "life": 0.4, "col": Color.WHITE})
				flash_light(b.pos, Color(1, 0.9, 0.7), 1.8, 2.2)
				hurt_near(b.pos, b.r + 34, 2)
				splat(b.pos, 30, Color(0.24, 0.16, 0.16, 0.5))
			elif b.at > T1 + 0.6:
				if p2 and b.n < 1: b.n += 1; b.at = 0.0; b.sub = 0
				else: _end_attack()
		_: _end_attack()

# ---------------------------------------------------------------- co-op: host side
var _net_fx: Array = []
var _net_sfx: Array = []
var _net_shake = 0.0
var _snap_t = 0.0
var _snap_n = 0

func host_tick(dt: float) -> void:
	_snap_t -= dt
	if _snap_t > 0: return
	_snap_t = 0.05
	Lan.send(["s", _snapshot()], false)

func _snapshot() -> Array:
	_snap_n += 1
	var pl = []
	for p in players:
		pl.append([p.pid, p.ch, p.pos, p.vel, p.hp, p.max_hp, p.aim, p.facing, p.moving, p.walk_t, p.dash_t, p.iframes, p.recoil, p.muzzle_t, p.dead, p.ko_t, p.revive_t, p.weapons, p.wi, p.dash_cd, p.dash_cd_max, (p.act.verb if p.act else "")])
	var en = []
	for e in enemies: en.append([e.uid, e.type, e.pos, e.r, e.state, e.st, e.flash, e.look, e.elite, e.hit_t, e.pop_t, e.dir])
	var pb = []
	for b in pbul: pb.append([b.pos, b.vel, b.key, b.kind, b.rot, b.life])
	var eb = []
	for b in ebul: eb.append([b.pos, b.vel, b.kind, b.rot, b.spin])
	var bo = null
	if boss:
		bo = [boss.kind, boss.pos, boss.z, boss.r, boss.hp, boss.max_hp, boss.state, boss.atk, boss.sub, boss.phase2, boss.flash, boss.land_t, boss.roar_t, boss.dead, boss.dying, boss.name, boss.title, boss.color, boss.tx, boss.ty, boss.at, boss.resist_t]
	var pk = []
	for k in room.pickups: pk.append([k.uid, k.type, k.get("id", ""), k.pos, k.z, k.t, k.seed])
	var rm = [room.locked, room.lock_t, room.chest, room.hatch, room.props]
	var flags = ""
	for r in rooms: flags += str(int(r.seen) | (int(r.visited) << 1) | (int(r.cleared) << 2))
	var s = [_snap_n, state, room.idx, pl, en, pb, eb, bo, pk, rm, flags, stats.coins, banner, cine, (trans.t if trans != null else -1.0), white_flash, _net_fx, _net_sfx, _net_shake]
	_net_fx = []; _net_sfx = []; _net_shake = 0.0
	return s

func _room_data(r: World.Room) -> Array:
	return [r.idx, r.tiles, r.props, r.decals, r.type]

func _send_floor() -> void:
	var rs = []
	for r in rooms:
		var doors = {}
		for k in r.doors: doors[k] = r.doors[k].idx
		rs.append([r.gx, r.gy, r.type, doors])
	Lan.send(["floor", fi, rs])

func _send_room() -> void:
	Lan.send(["room", _room_data(room)])

func host_input(pid: int, m: Array) -> void:
	# m = ["in", move, aim, auto, fire]
	for p in players:
		if p.pid != pid: continue
		p.inp.move = m[1]; p.inp.aim = m[2]; p.inp.auto = m[3]; p.inp.fire = m[4]

func host_action(pid: int, a: String) -> void:
	for p in players:
		if p.pid != pid: continue
		if a == "dash": p.inp.dash = true
		elif a == "swap": p.inp.swap = true
		elif a == "use": p.inp.use = true
		elif a.begins_with("wi"):
			var i = int(a.substr(2))
			if i < p.weapons.size(): p.wi = i; sfx("swap")

# ---------------------------------------------------------------- co-op: guest side
var _last_snap = 0
var got_snap = false

func guest_floor(m: Array) -> void:
	fi = m[1]
	rooms = []
	for i in m[2].size():
		var r = World.Room.new(); r.idx = i
		r.gx = m[2][i][0]; r.gy = m[2][i][1]; r.type = m[2][i][2]
		var tiles = PackedByteArray(); tiles.resize(D.RW * D.RH); r.tiles = tiles
		rooms.append(r)
	for i in m[2].size():
		for k in m[2][i][3]: rooms[i].doors[k] = rooms[m[2][i][3][k]]
	if room == null: room = rooms[0]

func guest_room(m: Array) -> void:
	var d: Array = m[1]
	var r: World.Room = rooms[d[0]]
	r.tiles = d[1]; r.props = d[2]; r.decals = d[3]; r.type = d[4]
	room = r
	enemies.clear(); pbul.clear(); ebul.clear()
	_build_occluders(); room_view.queue_redraw()

func apply_snapshot(s: Array) -> void:
	if s[0] <= _last_snap or room == null: return
	_last_snap = s[0]; got_snap = true
	state = s[1]
	var pl: Array = s[3]
	while players.size() < pl.size(): players.append(Player.new())
	for i in pl.size():
		var a: Array = pl[i]
		var p: Player = players[i]
		p.pid = a[0]; p.ch = a[1]
		var np: Vector2 = a[2]
		if p.pos == Vector2.ZERO or p.pos.distance_to(np) > 160: p.pos = np
		p.enter_dir = np   # target position, eased toward in guest_step
		p.vel = a[3]; p.hp = a[4]; p.max_hp = a[5]; p.aim = a[6]; p.facing = a[7]; p.moving = a[8]; p.walk_t = a[9]
		p.dash_t = a[10]; p.iframes = a[11]; p.recoil = a[12]; p.muzzle_t = a[13]; p.dead = a[14]; p.ko_t = a[15]; p.revive_t = a[16]
		p.weapons = a[17]; p.wi = a[18]; p.dash_cd = a[19]; p.dash_cd_max = a[20]
		p.act = {"verb": a[21]} if a[21] != "" else null
	for p in players:
		if p.pid == Lan.my_pid(): me = p
	var by_id = {}
	for e in enemies: by_id[e.uid] = e
	var en = []
	for a in s[4]:
		var e: Enemy = by_id.get(a[0])
		if e == null: e = Enemy.new(); e.uid = a[0]; e.pos = a[2]; e.t = rng.randf() * 10
		e.type = a[1]; e.tgt = a[2]; e.r = a[3]; e.state = a[4]; e.st = a[5]; e.flash = a[6]; e.look = a[7]; e.elite = a[8]; e.hit_t = a[9]; e.pop_t = a[10]; e.dir = a[11]
		if e.pos.distance_to(e.tgt) > 140: e.pos = e.tgt
		en.append(e)
	enemies = en
	pbul = []
	for a in s[5]:
		var b = Bullet.new(); b.pos = a[0]; b.vel = a[1]; b.key = a[2]; b.kind = a[3]; b.rot = a[4]; b.life = a[5]; pbul.append(b)
	ebul = []
	for a in s[6]:
		var b = Bullet.new(); b.pos = a[0]; b.vel = a[1]; b.kind = a[2]; b.rot = a[3]; b.spin = a[4]; ebul.append(b)
	if s[7] == null: boss = null
	else:
		var a: Array = s[7]
		if boss == null: boss = {"pos": a[1], "tgt": a[1], "t": 0.0}
		boss.kind = a[0]; boss.tgt = a[1]; boss.z = a[2]; boss.r = a[3]; boss.hp = a[4]; boss.max_hp = a[5]; boss.state = a[6]; boss.atk = a[7]; boss.sub = a[8]
		boss.phase2 = a[9]; boss.flash = a[10]; boss.land_t = a[11]; boss.roar_t = a[12]; boss.dead = a[13]; boss.dying = a[14]; boss.name = a[15]; boss.title = a[16]; boss.color = a[17]
		boss.tx = a[18]; boss.ty = a[19]; boss.at = a[20]; boss.resist_t = a[21]
		if not boss.has("bar_k"): boss.bar_k = 1.0
	var pk = []
	for a in s[8]: pk.append({"uid": a[0], "type": a[1], "id": a[2], "pos": a[3], "z": a[4], "t": a[5], "seed": a[6]})
	room.pickups = pk
	var rm: Array = s[9]
	room.locked = rm[0]; room.lock_t = rm[1]; room.chest = rm[2]; room.hatch = rm[3]
	if room.props.size() != rm[4].size(): room.props = rm[4]; _build_occluders(); room_view.queue_redraw()
	else: room.props = rm[4]
	var flags: String = s[10]
	for i in mini(flags.length(), rooms.size()):
		var v = int(flags[i]); rooms[i].seen = v & 1 != 0; rooms[i].visited = v & 2 != 0; rooms[i].cleared = v & 4 != 0
	stats.coins = s[11]; banner = s[12]; cine = s[13]
	var tr: float = s[14]
	trans = {"t": tr, "dur": 0.4, "did": true} if tr >= 0 else null
	white_flash = maxf(white_flash, s[15])
	for f in s[16]:
		if f[0] == 0: parts.append({"pos": Vector2(f[2], f[3]), "vel": Vector2(f[4], f[5]), "z": f[6], "vz": f[7], "g": f[8], "life": f[9], "max": f[9], "size": f[10], "col": Color(f[11]), "type": f[1], "drag": f[12], "rot": rng.randf() * TAU, "spin": f[13]})
		elif f[0] == 1: texts.append({"pos": Vector2(f[1], f[2]), "txt": f[3], "col": Color(f[4]), "life": f[5], "max": f[5], "size": f[6], "vy": -50.0})
		elif f[0] == 2: room.decals.append({"x": f[1], "y": f[2], "r": f[3], "col": Color(f[4]), "seed": f[5]}); room_view.queue_redraw()
	for n in s[17]: Snd.sfx(n)
	if s[18] > 0: shake = maxf(shake, s[18])
	if room.idx != s[2]: room = rooms[s[2]]
	if _last_room != room.idx: _last_room = room.idx; snap_camera()

var _last_room = -1

func guest_step(dt: float) -> void:
	t += dt
	var k = 1 - exp(-dt * 16)
	for p in players:
		if p.moving and not p.dead: p.enter_dir += p.vel * dt
		p.pos = p.pos.lerp(p.enter_dir, k)
		if p.moving: p.walk_t += dt
		p.muzzle_t -= dt; p.blink_t -= dt
		if p.blink_t < -0.12: p.blink_t = rng.randf_range(2, 4.5)
	for e in enemies: e.t += dt; e.pos = e.pos.lerp(e.tgt, k)
	if boss: boss.t += dt; boss.pos = boss.pos.lerp(boss.tgt, k)
	for b in pbul: b.pos += b.vel * dt; b.rot += dt * (14.0 if b.kind == "wheel" else 10.0); b.life -= dt
	for b in ebul: b.pos += b.vel * dt; b.rot += dt * b.spin
	if room:
		for kk in room.pickups: kk.t += dt
	if banner: banner.t += dt
	if cine: cine.t += dt
	if room and room.locked: room.lock_t += dt
	if room and room.chest: room.chest.t += dt
	if me: _fx_step(dt)
