class_name BossPuppets
extends RefCounted
## Live puppets for the four bosses (shapes and colours from src/art.js). Each has parts that move on their own:
## King Cabbage's leaves flap and his crown bounces, Sundae Supreme's scoops wobble like jelly and the cherry
## hops, Chili Con Carnage leans into his dashes under a living fire, Le Grand Fromage rolls with his hat bobbing.

const INK = Color("#2b1d2e")

static func update(r: Dictionary, b: Dictionary, dt: float) -> void:
	var v = Puppet.track(r, b.pos - Vector2(0, b.z), dt)
	var vz = (b.z - r.get("z", b.z)) / maxf(dt, 0.001)
	r["z"] = b.z
	Puppet.spring(r, "top", clampf(vz * 0.01 - v.y * 0.01, -30.0, 30.0), 140.0, 6.0, dt)   # crown, cherry, hat, stem
	Puppet.spring(r, "lean", clampf(v.x / 400.0, -1.0, 1.0) * 0.12, 120.0, 10.0, dt)
	Puppet.spring(r, "jelly", 0.0, 90.0, 5.0, dt)
	if b.flash > 0 and not r.get("flashing", false):
		Puppet.kick(r, "jelly", 3.0); Puppet.kick(r, "top", 40.0)
	r["flashing"] = b.flash > 0
	if b.land_t > 0.2 and not r.get("landed", false): Puppet.kick(r, "jelly", 6.0)
	r["landed"] = b.land_t > 0.2
	var bt: float = r.get("blink", 2.5) - dt
	if bt < -0.14: bt = randf_range(2.0, 5.0)
	r["blink"] = bt

## `base` is the boss transform at its feet (position, shake and land/roar squash) from the view.
static func draw(ci: CanvasItem, r: Dictionary, b: Dictionary, t: float, base: Transform2D, look: Vector2, mod: Color) -> void:
	var bt: float = r.get("blink", 1.0)
	var closed = clampf(1.0 - absf(bt + 0.07) / 0.07, 0.0, 1.0) if bt < 0 else 0.0
	var k = {"look": look, "closed": closed, "jelly": r.get("jelly", 0.0), "top": r.get("top", 0.0), "lean": r.get("lean", 0.0)}
	var fr = _px_tex("%s_%s%s" % [b.kind, "p2" if b.phase2 else "", "attack" if b.state == "attack" or b.roar_t > 0 else "idle"])
	if not fr.is_empty():
		_px_draw(ci, r, b, t, base, look, mod, fr)
		return
	match b.kind:
		"cabbage": _cabbage(ci, b, t, base, k, mod)
		"sundae": _sundae(ci, b, t, base, k, mod)
		"chili": _chili(ci, b, t, base, k, mod)
		_: _fromage(ci, b, t, base, k, mod)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

# ------------------------------------------------------------------ pixel bosses
# Pixel frames (tools/pixel/bosses.py exports assets/pixel/bosses): <kind>_idle / _attack (mouth open) and the
# phase-two colours _p2idle / _p2attack. Chili Con Carnage's ring of fire (two frames) burns behind him in phase
# two and while dashing; Le Grand Fromage's wheel turns in quarter steps as he rolls, his top hat staying upright.
static var _px = {}

static func _px_tex(name: String) -> Dictionary:
	if _px.has(name): return _px[name]
	var d = {}
	var path = "res://assets/pixel/bosses/%s.png" % name
	if ResourceLoader.exists(path):
		var img = (load(path) as Texture2D).get_image()
		img.convert(Image.FORMAT_RGBA8)
		d = Veggies._px_set(img)
	_px[name] = d
	return d

static func _px_draw(ci: CanvasItem, r: Dictionary, b: Dictionary, t: float, base: Transform2D, look: Vector2, mod: Color, fr: Dictionary) -> void:
	var sc: Vector2 = base.get_scale()
	var k = sqrt(absf(sc.x * sc.y)) * Puppet.PX   # land and roar squash as a size pulse; pixels stay square
	var face: float = r.get("face", 1.0)
	if absf(look.x) > 0.15: face = signf(look.x)
	if b.kind == "chili" and b.atk == "dash" and b.sub == 1: face = -1.0 if cos(b.aim_a) < 0 else 1.0
	r["face"] = face
	var feet = Puppet._snap(base.origin)
	var white = b.flash > 0
	var sz: Vector2 = fr.size
	var root = Transform2D(0.0, feet) * Transform2D(0.0, Vector2(face * k, k), 0.0, Vector2.ZERO)
	if b.kind == "chili" and (b.phase2 or (b.atk == "dash" and b.sub == 1)):
		var fire = _px_tex("chili_fire_" + ("a" if int(t * 10.0) % 2 == 0 else "b"))
		ci.draw_set_transform_matrix(root)
		ci.draw_texture_rect(fire.tex, Rect2(Vector2(-floor(fire.size.x / 2), -fire.size.y + 2), fire.size), false, Color(mod, mod.a * 0.9))
	var rolling = b.kind == "fromage" and b.atk == "roll" and b.sub == 1
	var turn = round(b.get("roll_spin", 0.0) / (PI / 2)) * (PI / 2) if rolling else 0.0
	ci.draw_set_transform_matrix(root * Transform2D(turn, Vector2(0, -sz.y / 2)) * Transform2D(0.0, Vector2(0, sz.y / 2)))
	ci.draw_texture_rect(fr.white if white else fr.tex, Rect2(Vector2(-floor(sz.x / 2), -sz.y), sz), false, mod)
	if b.kind == "fromage":   # the hat sits on top and hops while the wheel rolls
		var hat = _px_tex("fromage_hat")
		var hop = round(absf(sin(t * 14.0)) * 4.0) if rolling else 0.0
		ci.draw_set_transform_matrix(root)
		ci.draw_texture_rect(hat.white if white else hat.tex, Rect2(Vector2(-floor(sz.x / 2) + 6, -sz.y - 9 - hop), hat.size), false, mod)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

static func _wobble(k: Dictionary, t: float) -> Vector2:
	var j: float = k.jelly
	return Vector2(1.0 + j * 0.03 * sin(t * 18.0), 1.0 - j * 0.03 * sin(t * 18.0))

static func _cabbage(ci: CanvasItem, b: Dictionary, t: float, base: Transform2D, k: Dictionary, mod: Color) -> void:
	var r: float = b.r
	var br = 1.0 + sin(t * 3.0) * 0.03
	var m = base * Transform2D(k.lean, Vector2(0, -r)) * Transform2D(0.0, Vector2(br, 2.0 - br) * _wobble(k, t), 0.0, Vector2.ZERO)
	ci.draw_set_transform_matrix(m)
	var g1 = Color("#a4e27a") if b.phase2 else Color("#86cf6a")
	var g2 = Color("#5aa84a")
	var leaves = []
	for i in 8:
		var a = i / 8.0 * TAU + 0.2 + sin(t * 3.0 + i * 1.7) * 0.07 + k.jelly * 0.02 * sin(t * 20.0 + i)   # each leaf flaps
		var out = 1.0 + 0.06 * sin(t * 2.5 + i)
		leaves.append([Vector2(cos(a) * r * 0.55, sin(a) * r * 0.5) * out, a])
	var leaf = Puppet.ell(Vector2.ZERO, r * 0.62, r * 0.42, 0, 0, 22)
	for l in leaves:
		ci.draw_set_transform_matrix(m * Transform2D(l[1], l[0]))
		Puppet.outline(ci, leaf, 6, mod)
	for l in leaves:
		ci.draw_set_transform_matrix(m * Transform2D(l[1], l[0]))
		Puppet.shade(ci, leaf, Vector2.ZERO, r * 0.6, g2, mod, 0)
	ci.draw_set_transform_matrix(m)
	for l in leaves:
		var p: Vector2 = l[0]
		ci.draw_line(p * 0.5, p + Vector2(cos(l[1]) * r * 0.45, sin(l[1]) * r * 0.35), Color(0.16, 0.35, 0.16, 0.5 * mod.a), 2, true)
	Puppet.shade(ci, Puppet.ell(Vector2.ZERO, r * 0.78, r * 0.78, k.jelly * 0.3, t), Vector2.ZERO, r * 0.78, g1, mod, 3)
	Puppet.hl(ci, Vector2(-r * 0.35, -r * 0.42), r * 0.25, r * 0.14, -0.6, 0.55, mod)
	Puppet.stroke(ci, Puppet.arc_pts(Vector2(-r * 0.1, r * 0.15), r * 0.55, 3.6, 5.2, 16), 2.2, Color(0.16, 0.35, 0.16, 0.4 * mod.a))
	Puppet.stroke(ci, Puppet.arc_pts(Vector2(r * 0.2, r * 0.2), r * 0.45, 4.2, 5.9, 16), 2.2, Color(0.16, 0.35, 0.16, 0.4 * mod.a))
	Puppet.eye(ci, Vector2(-r * 0.28, -r * 0.06), 9, k.look, k.closed, mod)
	Puppet.eye(ci, Vector2(r * 0.28, -r * 0.06), 9, k.look, k.closed, mod)
	var fury = 0.15 if b.phase2 else 0.0
	Puppet.brow(ci, Vector2(-r * 0.28, -r * 0.32), 18, 0.45 + fury, mod)
	Puppet.brow(ci, Vector2(r * 0.28, -r * 0.32), 18, -0.45 - fury, mod)
	if b.state == "attack" or b.roar_t > 0: Puppet.fill(ci, Puppet.ell(Vector2(0, r * 0.3), 9, 7, 0, 0, 16), Color("#2b4a1e"), mod, 2.5)
	else: Puppet.stroke(ci, _curve(Vector2(-r * 0.25, r * 0.34), Vector2(0, r * 0.18), Vector2(r * 0.25, r * 0.34)), 3.5, Color(INK, mod.a))
	# the crown sits loose and bounces
	ci.draw_set_transform_matrix(m * Transform2D(-k.top * 0.004, Vector2(0, -r * 0.74 + k.top * 0.08)))
	var crown = PackedVector2Array([Vector2(-r * 0.38, 4), Vector2(-r * 0.44, -r * 0.3), Vector2(-r * 0.2, -r * 0.1), Vector2(0, -r * 0.42), Vector2(r * 0.2, -r * 0.1), Vector2(r * 0.44, -r * 0.3), Vector2(r * 0.38, 4)])
	Puppet.shade(ci, crown, Vector2(0, -r * 0.15), r * 0.4, Color("#ffc23d"), mod, 3)
	Puppet.fill(ci, Puppet.ell(Vector2(0, -r * 0.05), 4, 4, 0, 0, 12), Color("#ef4b3f"), mod, 2)
	Puppet.fill(ci, Puppet.ell(Vector2(-r * 0.24, -r * 0.02), 3, 3, 0, 0, 12), Color("#7fd0ff"), mod, 2)
	Puppet.fill(ci, Puppet.ell(Vector2(r * 0.24, -r * 0.02), 3, 3, 0, 0, 12), Color("#7fd0ff"), mod, 2)

static func _sundae(ci: CanvasItem, b: Dictionary, t: float, base: Transform2D, k: Dictionary, mod: Color) -> void:
	var r: float = b.r
	var m = base * Transform2D(sin(t * 4.0) * 0.04 + k.lean, Vector2.ZERO)
	ci.draw_set_transform_matrix(m)
	var glass = Color("#bfe9ff")
	Puppet.fill(ci, Puppet.ell(Vector2(0, -r * 0.05), r * 0.45, r * 0.1, 0, 0, 20), glass, mod, 3)
	Puppet.fill(ci, Puppet.rrect(-r * 0.1, -r * 0.29, r * 0.2, r * 0.24, 3), glass, mod, 3)
	Puppet.fill(ci, PackedVector2Array([Vector2(-r * 0.95, -r * 0.95), Vector2(r * 0.95, -r * 0.95), Vector2(r * 0.45, -r * 0.27), Vector2(-r * 0.45, -r * 0.27)]), glass, mod, 3)
	Puppet.hl(ci, Vector2(-r * 0.55, -r * 0.7), r * 0.08, r * 0.2, 0.5, 0.7, mod)
	# three scoops, each wobbling on its own a beat behind the one below
	var sc = [[Vector2(-r * 0.38, -r * 1.2), r * 0.5, Color("#8a5232"), 0.0], [Vector2(r * 0.38, -r * 1.2), r * 0.5, Color("#fff1d6"), 1.3], [Vector2(0, -r * 1.75), r * 0.58, Color("#ff6f9a") if b.phase2 else Color("#ffa6c4"), 2.4]]
	var sway = []
	for s in sc: sway.append(Vector2(sin(t * 5.0 + s[3]) * 1.5 + k.jelly * 2.0 * sin(t * 16.0 + s[3]) + k.top * 0.02 * s[3], 0))
	for i in 3: Puppet.stroke(ci, Puppet.ell(sc[i][0] + sway[i], sc[i][1], sc[i][1], 0, 0, 28), 6, Color(INK, mod.a), true)
	for i in 3:
		var sp: Vector2 = sc[i][0] + sway[i]
		ci.draw_set_transform_matrix(m * Transform2D(0.0, Vector2(1.0, 1.0 - 0.03 * sin(t * 5.0 + sc[i][3])), 0.0, sp))
		Puppet.shade(ci, Puppet.ell(Vector2.ZERO, sc[i][1], sc[i][1], 0, 0, 24), Vector2.ZERO, sc[i][1], sc[i][2], mod, 0)
	var drip = 1.0 + 0.25 * sin(t * 2.0)
	ci.draw_set_transform_matrix(m * Transform2D(0.0, Vector2(1.0, drip), 0.0, Vector2(-r * 0.55, -r * 0.88 + drip * 2.0) + sway[0]))
	Puppet.fill(ci, Puppet.ell(Vector2.ZERO, 5, 9, 0, 0, 12), Color("#8a5232"), mod, 0)
	ci.draw_set_transform_matrix(m * Transform2D(0.0, Vector2(1.0, 2.0 - drip), 0.0, Vector2(r * 0.5, -r * 0.86 + drip)))
	Puppet.fill(ci, Puppet.ell(Vector2.ZERO, 5, 10, 0, 0, 12), Color("#fff1d6"), mod, 0)
	ci.draw_set_transform_matrix(m)
	var top: Vector2 = sway[2]
	Puppet.hl(ci, Vector2(-r * 0.18, -r * 2.05) + top, r * 0.16, r * 0.08, -0.3, 0.5, mod)
	var cols = [Color("#ef4b3f"), Color("#ffc23d"), Color("#7fd0ff"), Color("#8fdcc8"), Color.WHITE]
	for i in 9:
		var a = i * 2.4
		var d = ((i % 3) + 1) * r * 0.13
		var sp = Transform2D(a, Vector2(cos(a) * d * 1.6, -r * 2.08 + sin(a) * d * 0.4)) * Puppet.rrect(-3, -1.2, 6, 2.4, 1.2)
		sp = Transform2D(0.0, top) * sp
		Puppet.fill(ci, sp, cols[i % cols.size()] * mod, Color.WHITE, 0)
	var ch = Vector2(0, -r * 2.32 + minf(0.0, k.top) * 0.15) + top * 1.3   # the cherry hops when the sundae lands
	Puppet.stroke(ci, _curve(ch + Vector2(0, 2), ch + Vector2(4, -r * 0.33), ch + Vector2(11, -r * 0.38)), 3, Color(INK, mod.a))
	Puppet.shade(ci, Puppet.ell(ch, 8, 8, 0, 0, 16), ch, 8, Color("#e8203a"), mod, 3)
	Puppet.hl(ci, ch + Vector2(-3, -0.04 * r), 2.5, 1.5, -0.5, 0.55, mod)
	Puppet.eye(ci, Vector2(-r * 0.2, -r * 1.7) + top, 8, k.look, k.closed, mod)
	Puppet.eye(ci, Vector2(r * 0.2, -r * 1.7) + top, 8, k.look, k.closed, mod)
	Puppet.brow(ci, Vector2(-r * 0.2, -r * 1.92) + top, 14, 0.45, mod)
	Puppet.brow(ci, Vector2(r * 0.2, -r * 1.92) + top, 14, -0.45, mod)
	var mo = 1.0 + (0.6 if b.state == "attack" else 0.0) + (0.4 * sin(t * 30.0) if b.roar_t > 0 else 0.0)
	Puppet.fill(ci, Puppet.ell(Vector2(0, -r * 1.42) + top, 7, 5 * mo, 0, 0, 14), Color("#6b1a2a"), mod, 2.5)

static func _chili(ci: CanvasItem, b: Dictionary, t: float, base: Transform2D, k: Dictionary, mod: Color) -> void:
	var r: float = b.r
	var dash = b.atk == "dash" and b.sub == 1
	var face = -1.0 if dash and cos(b.aim_a) < 0 else 1.0
	var lean = (0.28 * face if dash else 0.0) + k.lean
	var m = base * Transform2D(sin(t * 3.0) * 0.06 + lean, Vector2.ZERO) * Transform2D(0.0, Vector2(face * (1.12 if dash else 1.0), 0.94 if dash else 1.0) * _wobble(k, t), 0.0, Vector2.ZERO)
	ci.draw_set_transform_matrix(m)
	if b.phase2 or dash:   # a ring of living fire
		for i in 7:
			var a = i / 7.0 * TAU + t * 2.0
			var fx = cos(a) * r * 0.75
			var fy = -r + sin(a) * r * 0.9
			var h = 18.0 + sin(t * 15.0 + i) * 6.0
			ci.draw_set_transform_matrix(m * Transform2D(sin(t * 11.0 + i) * 0.2 - lean, Vector2(2.0, h * 1.4 / 15.0), 0.0, Vector2(fx, fy)))
			Puppet.fill(ci, Veggies.FLAME, Color(1.0, 0.78, 0.24, 0.85) if i % 2 else Color(1.0, 0.43, 0.16, 0.85), mod, 0)
		ci.draw_set_transform_matrix(m)
	var bd = PackedVector2Array([Vector2(-r * 0.55, -r * 1.9)])
	Puppet.bez(bd, Vector2(-r * 0.55, -r * 1.9), Vector2(-r * 1.05, -r * 1.1), Vector2(-r * 0.75, -r * 0.05), Vector2(r * 0.2, r * 0.02))
	Puppet.bez(bd, Vector2(r * 0.2, r * 0.02), Vector2(r * 0.85, r * 0.05), Vector2(r * 1.05, -r * 0.2), Vector2(r * 0.8, -r * 0.3))
	Puppet.bez(bd, Vector2(r * 0.8, -r * 0.3), Vector2(r * 0.3, -r * 0.42), Vector2(r * 0.62, -r * 1.25), Vector2(r * 0.55, -r * 1.9))
	Puppet.bez(bd, Vector2(r * 0.55, -r * 1.9), Vector2(r * 0.3, -r * 2.15), Vector2(-r * 0.3, -r * 2.15), Vector2(-r * 0.55, -r * 1.9))
	bd.remove_at(bd.size() - 1)
	Puppet.shade(ci, bd, Vector2(-r * 0.1, -r * 1.0), r * 1.15, Color("#ff3b2a") if b.phase2 else Color("#e8322a"), mod, 3.5)
	Puppet.hl(ci, Vector2(-r * 0.45, -r * 1.3), r * 0.12, r * 0.4, 0.2, 0.45, mod)
	var cap = PackedVector2Array([Vector2(-r * 0.5, -r * 1.95)])
	Puppet.quad(cap, Vector2(-r * 0.5, -r * 1.95), Vector2(0, -r * 2.3), Vector2(r * 0.5, -r * 1.95))
	Puppet.quad(cap, Vector2(r * 0.5, -r * 1.95), Vector2(0, -r * 2.05), Vector2(-r * 0.5, -r * 1.95))
	cap.remove_at(cap.size() - 1)
	Puppet.fill(ci, cap, Color("#3fae4a"), mod, 3)
	var stb = Vector2(0, -r * 2.12)   # the stem whips back when he charges
	ci.draw_set_transform_matrix(m * Transform2D(k.top * 0.004 - lean * 0.6, stb) * Transform2D(0.0, -stb))
	var stem = _curve(stb, Vector2(-4, -r * 2.5), Vector2(8, -r * 2.65))
	Puppet.stroke(ci, stem, 7, Color(INK, mod.a))
	Puppet.stroke(ci, stem, 4, Color("#3fae4a") * mod)
	Puppet.eye(ci, Vector2(-r * 0.22, -r * 1.35), 8, k.look * Vector2(face, 1), k.closed, mod)
	Puppet.eye(ci, Vector2(r * 0.22, -r * 1.35), 8, k.look * Vector2(face, 1), k.closed, mod)
	Puppet.brow(ci, Vector2(-r * 0.22, -r * 1.58), 15, 0.5, mod)
	Puppet.brow(ci, Vector2(r * 0.22, -r * 1.58), 15, -0.5, mod)
	var grin = 1.0 + (0.5 if b.state == "attack" else 0.0)
	var mo = _curve(Vector2(-r * 0.3, -r * 1.05), Vector2(0, -r * 1.05 + r * 0.27 * grin), Vector2(r * 0.3, -r * 1.05))
	Puppet.fill(ci, mo, Color.WHITE, mod, 3)
	ci.draw_line(Vector2(-r * 0.1, -r * 1.0), Vector2(-r * 0.1, -r * 0.9), Color(INK, mod.a), 2)
	ci.draw_line(Vector2(r * 0.1, -r * 1.0), Vector2(r * 0.1, -r * 0.9), Color(INK, mod.a), 2)

static func _fromage(ci: CanvasItem, b: Dictionary, t: float, base: Transform2D, k: Dictionary, mod: Color) -> void:
	var r: float = b.r
	var rolling = b.atk == "roll" and b.sub == 1
	var spin: float = b.get("roll_spin", 0.0)
	var cy = -r * 1.05
	var m = base * Transform2D(k.lean * 0.5, Vector2.ZERO)
	ci.draw_set_transform_matrix(m)
	if b.phase2:   # melting
		for i in 6:
			var dx = -r * 0.75 + i * r * 0.3
			var ln = 10.0 + float((i * 37) % 11)
			var dr = PackedVector2Array([Vector2(dx - 6, cy + r * 0.7)])
			Puppet.quad(dr, Vector2(dx - 6, cy + r * 0.7), Vector2(dx - 5, cy + r * 0.7 + ln), Vector2(dx, cy + r * 0.7 + ln + 4))
			Puppet.quad(dr, Vector2(dx, cy + r * 0.7 + ln + 4), Vector2(dx + 5, cy + r * 0.7 + ln), Vector2(dx + 6, cy + r * 0.7))
			Puppet.fill(ci, dr, Color("#ffc93a"), mod, 2.5)
	Puppet.fill(ci, Puppet.ell(Vector2(r * 0.14, cy + 3), r * 1.02, r * 1.02, 0, 0, 36), Color("#e08a1a") if b.phase2 else Color("#e8a92a"), mod, 4)
	var wheel = m * Transform2D(spin, Vector2(0, cy)) * Transform2D(0.0, _wobble(k, t), 0.0, Vector2.ZERO)
	ci.draw_set_transform_matrix(wheel)
	Puppet.shade(ci, Puppet.ell(Vector2.ZERO, r, r, k.jelly * 0.25, t, 36), Vector2.ZERO, r, Color("#ffd65a") if b.phase2 else Color("#ffe07a"), mod, 4)
	Puppet.stroke(ci, Puppet.ell(Vector2.ZERO, r * 0.88, r * 0.88, 0, 0, 36), 5, Color("#f0b83a") * mod, true)
	for h in [Vector3(-0.55, -0.45, 0.13), Vector3(0.6, -0.15, 0.1), Vector3(-0.2, 0.62, 0.12), Vector3(0.45, 0.55, 0.08), Vector3(-0.7, 0.25, 0.07), Vector3(0.1, -0.72, 0.07)]:
		Puppet.fill(ci, Puppet.ell(Vector2(h.x * r, h.y * r), h.z * r, h.z * r * 0.85, 0, 0, 14), Color("#e3a91c") * mod, Color.WHITE, 0)
	Puppet.hl(ci, Vector2(-r * 0.4, -r * 0.55), r * 0.3, r * 0.14, -0.6, 0.6, mod)
	var lk: Vector2 = k.look.rotated(-spin)
	Puppet.eye(ci, Vector2(-r * 0.3, -r * 0.12), 9, lk, k.closed, mod)
	Puppet.eye(ci, Vector2(r * 0.3, -r * 0.12), 9, lk, k.closed, mod)
	Puppet.stroke(ci, Puppet.ell(Vector2(r * 0.3, -r * 0.12), 13, 13, 0, 0, 24), 3.5, Color("#ffcf5a") * mod, true)   # monocle
	Puppet.stroke(ci, Puppet.ell(Vector2(r * 0.3, -r * 0.12), 15, 15, 0, 0, 24), 1.5, Color(INK, mod.a), true)
	Puppet.stroke(ci, _curve(Vector2(r * 0.3 + 13, -r * 0.05), Vector2(r * 0.75, r * 0.3), Vector2(r * 0.62, r * 0.62)), 1.5, Color("#ffcf5a") * mod)
	Puppet.brow(ci, Vector2(-r * 0.3, -r * 0.38), 16, 0.55 if b.phase2 else -0.25, mod)
	Puppet.brow(ci, Vector2(r * 0.3, -r * 0.42), 16, -0.55 if b.phase2 else 0.15, mod)
	# waxed mustache: two lobes with curled tips that twitch
	var my = r * 0.2
	var tw = sin(t * 5.0) * 1.5 + k.jelly * 1.5
	for s in [-1.0, 1.0]:
		var mc = Vector2(0, my)
		ci.draw_set_transform_matrix(wheel * Transform2D(-s * tw * 0.04, mc) * Transform2D(0.0, -mc))
		var lobe = PackedVector2Array([Vector2(0, my - 2)])
		Puppet.bez(lobe, Vector2(0, my - 2), Vector2(s * r * 0.2, my - 10), Vector2(s * r * 0.42, my + 4), Vector2(s * r * 0.5, my - 8))
		Puppet.bez(lobe, Vector2(s * r * 0.5, my - 8), Vector2(s * r * 0.42, my + 4), Vector2(s * r * 0.2, my + 4), Vector2(0, my + 3))
		Puppet.fill(ci, lobe, Color("#5a3420"), mod, 2)
		var curl = PackedVector2Array()
		Puppet.arc(curl, Vector2(s * r * 0.45, my - 12), 5.0, PI * 0.5 - s * 0.4, PI * 0.5 - s * 0.4 - s * PI * 1.4, 10)
		Puppet.stroke(ci, curl, 5, Color(INK, mod.a))
		Puppet.stroke(ci, curl, 2.5, Color("#5a3420") * mod)
	ci.draw_set_transform_matrix(wheel)
	if b.state == "attack" or b.roar_t > 0: Puppet.fill(ci, Puppet.ell(Vector2(0, my + 14), 9, 7, 0, 0, 14), Color("#6b1a2a"), mod, 2.5)
	else: Puppet.stroke(ci, _curve(Vector2(-8, my + 12), Vector2(2, my + 18), Vector2(10, my + 10)), 3, Color(INK, mod.a))
	# the top hat stays upright on top of the wheel and hops while it rolls
	var hop = absf(sin(t * 14.0)) * 8.0 if rolling else 0.0
	ci.draw_set_transform_matrix(m * Transform2D(-0.18 + (sin(t * 14.0) * 0.1 if rolling else 0.0) - k.top * 0.006, Vector2(-r * 0.12, cy - r * 0.92 - hop + k.top * 0.1)))
	Puppet.fill(ci, Puppet.ell(Vector2.ZERO, r * 0.62, r * 0.14, 0, 0, 24), Color("#2a1d2e"), mod, 3)
	Puppet.shade(ci, Puppet.rrect(-r * 0.38, -r * 0.78, r * 0.76, r * 0.78, 6), Vector2(0, -r * 0.4), r * 0.5, Color("#3a2a40"), mod, 3)
	ci.draw_rect(Rect2(-r * 0.38 + 1.5, -r * 0.24, r * 0.76 - 3, r * 0.16), (Color("#ff4a3a") if b.phase2 else Color("#b8363a")) * mod)
	Puppet.hl(ci, Vector2(-r * 0.22, -r * 0.6), r * 0.05, r * 0.18, 0.0, 0.35, mod)

static func _curve(a: Vector2, b: Vector2, c: Vector2) -> PackedVector2Array:
	var pts = PackedVector2Array([a])
	Puppet.quad(pts, a, b, c)
	return pts
