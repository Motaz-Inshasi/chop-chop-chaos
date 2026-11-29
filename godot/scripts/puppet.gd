class_name Puppet
extends RefCounted
## Live puppets: characters drawn part by part every frame (same shapes and colours as the baked art in
## src/art.js) and moved by springs, so walking, shooting, getting hit and dashing animate at the full frame
## rate instead of 8 baked frames. Each puppet keeps its animation state in a small Dictionary ("rig") that
## the view owns; the rig only reads the game state, so guests in co-op animate the same way.

const INK = Color("#2b1d2e")
const SHADE = Color(48 / 255.0, 18 / 255.0, 58 / 255.0)

# ------------------------------------------------------------------ motion helpers

## Damped spring on r[key] toward target (stiffness k, damping d). Returns the new value.
static func spring(r: Dictionary, key: String, target: float, k: float, d: float, dt: float) -> float:
	var x: float = r.get(key, target)
	var v: float = r.get(key + "_v", 0.0)
	v += (target - x) * k * dt
	v *= exp(-d * dt)
	x += v * dt
	r[key] = x
	r[key + "_v"] = v
	return x

static func kick(r: Dictionary, key: String, dv: float) -> void:
	r[key + "_v"] = r.get(key + "_v", 0.0) + dv

## Smoothed velocity from how far the thing moved since last frame (works for host and guest alike).
static func track(r: Dictionary, pos: Vector2, dt: float) -> Vector2:
	var last: Vector2 = r.get("last", pos)
	var raw = (pos - last) / maxf(dt, 0.001)
	if raw.length() > 2000: raw = Vector2.ZERO   # teleports (room change, revive) are not motion
	r["last"] = pos
	var v: Vector2 = r.get("vel", raw)
	v = v.lerp(raw, minf(1.0, dt * 14.0))
	r["vel"] = v
	return v

# ------------------------------------------------------------------ shape helpers

static func ell(c: Vector2, rx: float, ry: float, wob = 0.0, wt = 0.0, n = 28) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in n:
		var a = TAU * i / n
		var k = 1.0 + wob * 0.12 * sin(3.0 * a + wt * 26.0)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry) * k)
	return pts

static func bez(pts: PackedVector2Array, a: Vector2, b: Vector2, c: Vector2, d: Vector2, n = 8) -> void:
	for i in range(1, n + 1):
		var t = float(i) / n
		var u = 1.0 - t
		pts.append(a * u * u * u + b * 3.0 * u * u * t + c * 3.0 * u * t * t + d * t * t * t)

static func quad(pts: PackedVector2Array, a: Vector2, b: Vector2, c: Vector2, n = 6) -> void:
	for i in range(1, n + 1):
		var t = float(i) / n
		pts.append(a.lerp(b, t).lerp(b.lerp(c, t), t))

static func rrect(x: float, y: float, w: float, h: float, r: float) -> PackedVector2Array:
	var pts = PackedVector2Array()
	var cs = [Vector2(x + w - r, y + r), Vector2(x + w - r, y + h - r), Vector2(x + r, y + h - r), Vector2(x + r, y + r)]
	for k in 4:
		for i in 5:
			var a = -PI / 2 + (k + i / 4.0) * PI / 2
			pts.append(cs[k] + Vector2(cos(a), sin(a)) * r)
	return pts

static func tint(col: Color, k: float) -> Color:
	if k > 0: return col.lerp(Color.WHITE, k)
	return col.lerp(SHADE, -k)

static func outline(ci: CanvasItem, pts: PackedVector2Array, w: float, mod: Color) -> void:
	var p2 = pts.duplicate()
	p2.append(pts[0])
	ci.draw_polyline(p2, Color(INK, mod.a), w, true)

static func fill(ci: CanvasItem, pts: PackedVector2Array, col: Color, mod: Color, w = 3.0) -> void:
	ci.draw_colored_polygon(pts, col * mod)
	if w > 0: outline(ci, pts, w, mod)

## The art's shaded fill: light from the top-left of a circle of radius r around c (src/art.js sfill),
## built as two rings of vertex colours so the gradient bends like the canvas one.
static func shade(ci: CanvasItem, pts: PackedVector2Array, c: Vector2, r: float, base: Color, mod: Color, w = 3.0) -> void:
	var light = c + Vector2(-r * 0.38, -r * 0.48)
	var hi = tint(base, 0.55)
	var lo = tint(base, -0.42)
	var n = pts.size()
	var verts = PackedVector2Array([light])
	var cols = PackedColorArray([hi * mod])
	for i in n:
		for f in [0.5, 1.0]:
			var p: Vector2 = light.lerp(pts[i], f)
			var t = _radial_t(p, light, r * 0.06, c, r * 1.22)
			var col = hi.lerp(base, t / 0.45) if t < 0.45 else base.lerp(lo, (t - 0.45) / 0.55)
			verts.append(p)
			cols.append(col * mod)
	var idx = PackedInt32Array()
	for i in n:
		var j = (i + 1) % n
		var m0 = 1 + i * 2
		var m1 = 1 + j * 2
		idx.append_array(PackedInt32Array([0, m0, m1, m0, m0 + 1, m1, m1, m0 + 1, m1 + 1]))
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, verts, cols)
	if w > 0: outline(ci, pts, w, mod)

## Where point p falls in a canvas two-circle radial gradient from (c0, r0) to (c1, r1): the largest t with
## |p - lerp(c0, c1, t)| = lerp(r0, r1, t). Matches createRadialGradient, so shading looks like the old art.
static func _radial_t(p: Vector2, c0: Vector2, r0: float, c1: Vector2, r1: float) -> float:
	var d = c1 - c0
	var dr = r1 - r0
	var q = p - c0
	var a = d.dot(d) - dr * dr
	var b = q.dot(d) + r0 * dr
	var cc = q.dot(q) - r0 * r0
	var disc = b * b - a * cc
	if disc < 0: return 1.0
	var s = sqrt(disc)
	return clampf(maxf((b + s) / a, (b - s) / a), 0.0, 1.0)

static func hl(ci: CanvasItem, c: Vector2, rx: float, ry: float, rot: float, a: float, mod: Color) -> void:
	var pts = ell(Vector2.ZERO, rx, ry, 0, 0, 16)
	ci.draw_colored_polygon(Transform2D(rot, c) * pts, Color(1, 1, 1, a * mod.a))

## An eye looking along `look` (unit-ish), `closed` 0 = open .. 1 = shut.
static func eye(ci: CanvasItem, c: Vector2, r: float, look: Vector2, closed: float, mod: Color) -> void:
	if closed > 0.8:
		var lid = PackedVector2Array()
		lid.append(c + Vector2(-r, 0))
		quad(lid, c + Vector2(-r, 0), c + Vector2(0, r * 0.7), c + Vector2(r, 0))
		ci.draw_polyline(lid, Color(INK, mod.a), 2.5, true)
		return
	var sy = 1.0 - closed
	fill(ci, ell(c, r, r * sy, 0, 0, 20), Color.WHITE, mod, 2.2)
	var pc = c + Vector2(look.x * r * 0.42, look.y * r * 0.42 * sy)
	ci.draw_colored_polygon(ell(pc, r * 0.52, r * 0.52 * sy, 0, 0, 16), Color(INK, mod.a))
	ci.draw_colored_polygon(ell(pc + Vector2(-r * 0.18, -r * 0.2 * sy), r * 0.17, r * 0.17 * sy, 0, 0, 10), Color(1, 1, 1, mod.a))

static func x_eye(ci: CanvasItem, c: Vector2, s: float, mod: Color) -> void:
	ci.draw_line(c + Vector2(-s, -s), c + Vector2(s, s), Color(INK, mod.a), 2.6, true)
	ci.draw_line(c + Vector2(s, -s), c + Vector2(-s, s), Color(INK, mod.a), 2.6, true)

static func brow(ci: CanvasItem, c: Vector2, w: float, ang: float, mod: Color) -> void:
	var d = Vector2.from_angle(ang) * w * 0.5
	ci.draw_line(c - d, c + d, Color(INK, mod.a), 3.5, true)

# ------------------------------------------------------------------ Gusto

const GUSTO = {"coat": Color("#fbf7ff"), "skin": Color("#ffd2b0"), "scarf": Color("#ef4b3f"), "boot": Color("#3b2a3f"), "stache": Color("#6b3b23")}

## Advance Gusto's rig one frame. Emits step dust through g.add_part.
static func chef_update(r: Dictionary, p, g, dt: float) -> void:
	var v = track(r, p.pos, dt)
	var spd = v.length()
	var moving = spd > 25.0 and not p.dead
	var mv: float = move_toward(r.get("move", 0.0), 1.0 if moving else 0.0, dt * 7.0)
	r["move"] = mv
	var old_phase: float = r.get("phase", 0.0)
	var phase = old_phase + spd * dt / 46.0 * PI   # one step per 46 px: about 5 steps a second at full speed
	if not moving: phase = lerpf(phase, round(phase / PI) * PI, minf(1.0, dt * 10.0))   # settle on both feet
	r["phase"] = phase
	if moving and floor(phase / PI) != floor(old_phase / PI):
		var side = 1.0 if int(floor(phase / PI)) % 2 == 0 else -1.0
		g.add_part({"pos": p.pos + Vector2(side * 6, 0), "vel": Vector2(-v.x * 0.15 + g.rng.randf_range(-20, 20), g.rng.randf_range(-25, -5)), "type": "puff", "size": g.rng.randf_range(3, 5), "life": 0.35, "col": Color(g.theme.dust, 0.55)})
	# lean into the run; the face turns through edge-on when the chef flips round
	spring(r, "lean", clampf(v.x / 230.0, -1.0, 1.0) * 0.13 * (0.0 if p.dead else 1.0), 260.0, 14.0, dt)
	# turning round flips at once with a squash pop (an edge-on in-between looked paper-thin)
	if p.facing != r.get("facing", p.facing): r["turn"] = 1.0
	r["facing"] = p.facing
	r["turn"] = maxf(0.0, r.get("turn", 0.0) - dt * 7.0)
	# head lags behind the bounce, hat lags behind the head
	var bob = absf(sin(phase)) * 3.5 * mv
	spring(r, "head", -bob, 420.0, 16.0, dt)
	spring(r, "hat", -r.get("lean", 0.0) * 2.2 + (r.get("head_v", 0.0)) * 0.004, 200.0, 7.0, dt)
	spring(r, "hat_y", 0.0, 300.0, 11.0, dt)
	spring(r, "stache", 0.0, 380.0, 9.0, dt)
	# shots shove the chef back a touch and twitch the mustache
	if p.muzzle_t > 0.05 and not r.get("fired", false):
		kick(r, "stache", -3.0); kick(r, "hat_y", -25.0)
	r["fired"] = p.muzzle_t > 0.05
	# getting hit: jelly wobble, eyes squeeze, hat pops
	if p.iframes > r.get("last_if", 0.0) + 0.3 and not p.dead:
		r["hit"] = 1.0; kick(r, "hat_y", -140.0); kick(r, "hat", 9.0 * (1.0 if g.rng.randf() < 0.5 else -1.0)); r["squint"] = 0.35
	r["last_if"] = p.iframes
	r["hit"] = maxf(0.0, r.get("hit", 0.0) - dt * 2.2)
	r["squint"] = maxf(0.0, r.get("squint", 0.0) - dt)
	# blinking every few seconds
	var bt: float = r.get("blink", 2.0) - dt
	if bt < -0.14: bt = g.rng.randf_range(1.8, 4.5)
	r["blink"] = bt
	# knocked out: fall over with a bounce
	spring(r, "ko", 1.0 if p.dead else 0.0, 160.0, 9.0, dt)
	# dash afterimages
	var gh: Array = r.get("ghosts", [])
	for q in gh: q.a -= dt * 3.5
	gh = gh.filter(func(q): return q.a > 0)
	if p.dash_t > 0:
		r["gt"] = r.get("gt", 0.0) - dt
		if r.gt <= 0:
			r["gt"] = 0.035
			gh.append({"pos": p.pos, "a": 0.55, "face": float(p.facing)})
	r["ghosts"] = gh

## Draw Gusto. `weapon` is a Callable(bob, behind) that draws the held weapon; `mod` tints (flash, fade).
static func chef_draw(ci: CanvasItem, r: Dictionary, p, t: float, mod: Color, weapon: Callable) -> void:
	for q in r.get("ghosts", []):
		_ghost(ci, q.pos, q.face, Color(1.0, 0.85, 0.75, q.a * mod.a))
	var fsign = 1.0 if p.facing >= 0 else -1.0
	var turn: float = r.get("turn", 0.0)
	var fx = fsign * (1.0 - 0.22 * sin(turn * PI))
	var ko: float = r.get("ko", 0.0)
	var mv: float = r.get("move", 0.0)
	var phase: float = r.get("phase", 0.0)
	var bob = absf(sin(phase)) * 3.5 * mv
	var breathe = sin(t * 2.6) * (1.0 - mv)
	var sq = 1.0 + sin(phase * 2.0) * 0.035 * mv + breathe * 0.02
	var dash = p.dash_t > 0
	var sx = (2.0 - sq) * (1.16 if dash else 1.0)
	var sy = sq * (0.88 if dash else 1.0) * (1.0 + 0.1 * sin(turn * PI))
	var recoil_off = -Vector2.from_angle(p.aim) * p.recoil * 0.35
	var root = Transform2D(-fsign * PI / 2 * ko, p.pos)
	var lean: float = r.get("lean", 0.0) * fsign + (0.25 * fsign if dash else 0.0)
	var torso = root.scaled_local(Vector2(fx, 1.0)) * Transform2D(lean, Vector2(recoil_off.x * fsign, recoil_off.y - bob)) * Transform2D(0.0, Vector2(sx, sy), 0.0, Vector2.ZERO)
	var wob: float = r.get("hit", 0.0)
	# feet (planted on the floor, stepping)
	var fa = sin(phase) * 4.5 * mv
	var lift_l = maxf(0.0, sin(phase)) * 3.0 * mv
	var lift_r = maxf(0.0, -sin(phase)) * 3.0 * mv
	ci.draw_set_transform_matrix(root.scaled_local(Vector2(fx, 1.0)))
	fill(ci, ell(Vector2(-6 + fa, -3 - lift_l), 6, 4), GUSTO.boot, mod, 2.5)
	fill(ci, ell(Vector2(6 - fa, -3 - lift_r), 6, 4), GUSTO.boot, mod, 2.5)
	var aim_up = sin(p.aim) < -0.25
	if aim_up and ko < 0.1: weapon.call(bob, true)
	# body
	ci.draw_set_transform_matrix(torso)
	shade(ci, ell(Vector2(0, -16), 15, 14, wob, t), Vector2(0, -16), 15, GUSTO.coat, mod)
	for b in [Vector2(-3, -20), Vector2(-3, -13), Vector2(4, -20), Vector2(4, -13)]:
		ci.draw_circle(b, 1.6, Color(INK, mod.a))
	var scarf = PackedVector2Array([Vector2(-9, -27)])
	quad(scarf, Vector2(-9, -27), Vector2(0, -21), Vector2(9, -27))
	scarf.append_array([Vector2(3, -22), Vector2(0, -17), Vector2(-3, -22)])
	fill(ci, scarf, GUSTO.scarf, mod, 2.2)
	# head on a springy neck
	var neck = Vector2(0, -26)
	var head_dy: float = r.get("head", 0.0) + bob
	var head = torso * Transform2D(lean * 0.4 + wob * 0.15 * sin(t * 30.0), neck + Vector2(0, head_dy * 0.6)) * Transform2D(0.0, -neck)
	ci.draw_set_transform_matrix(head)
	shade(ci, ell(Vector2(0, -36), 12.5, 12.5, wob * 0.6, t + 0.3), Vector2(0, -36), 12.5, GUSTO.skin, mod)
	ci.draw_colored_polygon(ell(Vector2(-7.5, -32), 3.2, 2.2, 0, 0, 12), Color(1, 0.43, 0.43, 0.45 * mod.a))
	ci.draw_colored_polygon(ell(Vector2(8.5, -32), 3.2, 2.2, 0, 0, 12), Color(1, 0.43, 0.43, 0.45 * mod.a))
	var look = Vector2(cos(p.aim) * fsign, sin(p.aim))
	if ko > 0.5:
		x_eye(ci, Vector2(-4, -38), 3, mod); x_eye(ci, Vector2(5.5, -38), 3, mod)
	else:
		var bt: float = r.get("blink", 1.0)
		var closed = clampf(1.0 - absf(bt + 0.07) / 0.07, 0.0, 1.0) if bt < 0 else 0.0
		closed = maxf(closed, 0.9 if r.get("squint", 0.0) > 0 else (0.35 if p.muzzle_t > 0 else 0.0))
		eye(ci, Vector2(-4, -38.5), 4, look, closed, mod)
		eye(ci, Vector2(5.5, -38.5), 4, look, closed, mod)
	fill(ci, ell(Vector2(1.5 + look.x * 1.2, -33.5), 3, 3, 0, 0, 14), Color("#ffb08a"), mod, 2)
	# mustache bounces on its own spring
	var mp = Vector2(1.5, -30)
	var ms: float = r.get("stache", 0.0)
	ci.draw_set_transform_matrix(head * Transform2D(ms * 0.04, mp) * Transform2D(0.0, Vector2(1.0 + ms * 0.03, 1.0 - ms * 0.02), 0.0, Vector2.ZERO) * Transform2D(0.0, -mp))
	var st = PackedVector2Array([Vector2(1.5, -31)])
	bez(st, Vector2(1.5, -31), Vector2(-3, -34), Vector2(-10, -31), Vector2(-12, -26.5))
	bez(st, Vector2(-12, -26.5), Vector2(-7, -28.5), Vector2(-3, -28), Vector2(1.5, -29.5))
	bez(st, Vector2(1.5, -29.5), Vector2(6, -28), Vector2(10, -28.5), Vector2(15, -26.5))
	bez(st, Vector2(15, -26.5), Vector2(13, -31), Vector2(6, -34), Vector2(1.5, -31))
	st.remove_at(st.size() - 1)
	fill(ci, st, GUSTO.stache, mod, 2)
	# the toque flops on its own spring and flies off when he goes down
	var hp = Vector2(0, -49)
	var hat_rot: float = r.get("hat", 0.0) * 0.08 + ko * 0.9 * fsign
	var hat_off = Vector2(ko * 16.0 * fsign, r.get("hat_y", 0.0) * 0.05 - ko * 6.0)
	ci.draw_set_transform_matrix(head * Transform2D(hat_rot, hp + hat_off) * Transform2D(0.0, Vector2(1.0, 1.0 + r.get("hat_y_v", 0.0) * 0.0006), 0.0, Vector2.ZERO) * Transform2D(0.0, -hp))
	var hat = PackedVector2Array([Vector2(-10, -49)])
	bez(hat, Vector2(-10, -49), Vector2(-21, -55), Vector2(-17, -72), Vector2(-6, -67))
	bez(hat, Vector2(-6, -67), Vector2(-4, -77), Vector2(9, -77), Vector2(8, -67))
	bez(hat, Vector2(8, -67), Vector2(19, -71), Vector2(21, -55), Vector2(10, -49))
	shade(ci, hat, Vector2(0, -62), 16, Color.WHITE, mod, 2.5)
	shade(ci, rrect(-10.5, -52, 21, 7, 2.5), Vector2(0, -48.5), 11, Color("#f4eefa"), mod, 2.5)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if not aim_up and ko < 0.1: weapon.call(bob, false)

static func _ghost(ci: CanvasItem, pos: Vector2, face: float, col: Color) -> void:
	ci.draw_set_transform(pos, 0, Vector2(signf(face) if face != 0 else 1.0, 1.0))
	ci.draw_colored_polygon(ell(Vector2(0, -16), 15, 14, 0, 0, 18), col)
	ci.draw_colored_polygon(ell(Vector2(0, -36), 12.5, 12.5, 0, 0, 18), col)
	ci.draw_colored_polygon(ell(Vector2(0, -60), 12, 10, 0, 0, 18), col)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

# ------------------------------------------------------------------ tomato

static func tomato_update(r: Dictionary, e, dt: float) -> void:
	var v = track(r, e.pos, dt)
	var spd = v.length()
	var old: float = r.get("phase", e.wob)
	var phase = old + dt * (6.5 + minf(spd, 200.0) * 0.045)
	if e.state == "wind" or e.state == "charge" or e.state == "stun": phase = round(old / PI) * PI   # feet down
	r["phase"] = phase
	r["vel_y"] = (absf(sin(phase)) - absf(sin(old))) / maxf(dt, 0.001)
	spring(r, "leaf", -r.vel_y * 0.02, 240.0, 8.0, dt)
	spring(r, "brow", 0.0, 300.0, 10.0, dt)
	if absf(sin(phase)) < absf(sin(old)) and absf(sin(phase)) < 0.15 and absf(sin(old)) >= 0.15:
		kick(r, "brow", -40.0)   # landing thump
	if e.hit_t > r.get("last_hit", 0.0) + 0.05:
		r["hit"] = 1.0; kick(r, "leaf", 25.0); kick(r, "brow", -60.0)
	r["last_hit"] = e.hit_t
	r["hit"] = maxf(0.0, r.get("hit", 0.0) - dt * 2.4)
	var bt: float = r.get("blink", 1.5 + e.wob) - dt
	if bt < -0.12: bt = randf_range(1.5, 4.0)
	r["blink"] = bt

static func tomato_draw(ci: CanvasItem, r: Dictionary, e, t: float, scale: Vector2, mod: Color) -> void:
	var rad: float = e.base_r
	var phase: float = r.get("phase", 0.0)
	var air = absf(sin(phase))
	var land = pow(1.0 - air, 6.0)
	var sx = 1.0 + land * 0.16 - air * 0.05
	var sy = 1.0 - land * 0.13 + air * 0.08
	var hop = air * 5.0
	var ox = 0.0
	var rot = 0.0
	var col = Color("#ef4b3f")
	var mouth_open = false
	if e.state == "wind":
		var k = clampf(1.0 - e.st / 0.5, 0.0, 1.0)
		sx = 1.0 + k * 0.3; sy = 1.0 - k * 0.24; hop = 0.0; ox = sin(t * 80.0) * 2.0 * k
		mouth_open = true
		if int(t * 20) % 2 == 1: col = Color("#ff7a6e")
	elif e.state == "charge":
		sx = 1.22; sy = 0.84; hop = 0.0; rot = 0.3 * signf(cos(e.dir)); mouth_open = true
	elif e.state == "stun":
		hop = 0.0; rot = sin(t * 9.0) * 0.22
	var root = Transform2D(rot, e.pos + Vector2(ox, -hop)) * Transform2D(0.0, scale * Vector2(sx, sy), 0.0, Vector2.ZERO)
	ci.draw_set_transform_matrix(root)
	var wob: float = r.get("hit", 0.0)
	var body = ell(Vector2(0, -rad), rad * 1.08, rad, wob, t)
	shade(ci, body, Vector2(0, -rad), rad * 1.05, col, mod)
	hl(ci, Vector2(-rad * 0.45, -rad * 1.45), rad * 0.32, rad * 0.18, -0.5, 0.7, mod)
	# leafy crown flaps on a spring as it hops
	var lf: float = r.get("leaf", 0.0)
	var top = Vector2(0, -rad * 1.95)
	for i in 5:
		var a = TAU / 5.0 * (i + 1) + lf * 0.05 * (1.0 if i % 2 == 0 else -1.0)
		var leaf = Transform2D(a, top) * ell(Vector2(0, -5 - lf * 0.06), 3, 7, 0, 0, 14)
		fill(ci, leaf, Color("#3fae4a"), mod, 2)
	fill(ci, ell(top, 3, 3, 0, 0, 12), Color("#2e8a3a"), mod, 2)
	# face
	var look = Vector2(e.look.x, e.look.y)
	var bt: float = r.get("blink", 1.0)
	var closed = clampf(1.0 - absf(bt + 0.06) / 0.06, 0.0, 1.0) if bt < 0 else 0.0
	if wob > 0.6: closed = 1.0
	eye(ci, Vector2(-6, -rad * 1.05), 5, look, closed, mod)
	eye(ci, Vector2(7, -rad * 1.05), 5.5, look, closed, mod)
	var bw: float = r.get("brow", 0.0) * 0.05
	brow(ci, Vector2(-6, -rad * 1.05 - 7 + bw), 9, 0.45 + (0.15 if mouth_open else 0.0), mod)
	brow(ci, Vector2(7, -rad * 1.05 - 7.5 + bw), 9, -0.45 - (0.15 if mouth_open else 0.0), mod)
	if mouth_open:
		fill(ci, ell(Vector2(1, -rad * 0.5), 5, 4, 0, 0, 14), Color("#6b1a1a"), mod, 2)
	else:
		var m = PackedVector2Array([Vector2(-5, -rad * 0.48)])
		quad(m, Vector2(-5, -rad * 0.48), Vector2(1, -rad * 0.66), Vector2(7, -rad * 0.48))
		ci.draw_polyline(m, Color(INK, mod.a), 2.5, true)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if e.state == "charge":   # speed lines trailing behind
		var back = -Vector2.from_angle(e.dir)
		for i in 3:
			var o = e.pos + Vector2(0, -rad) + back * (rad + 6 + i * 3) + back.orthogonal() * (i - 1) * 8.0
			ci.draw_line(o, o + back * (10 + i * 4), Color(1, 1, 1, 0.7 * mod.a), 2.5, true)
