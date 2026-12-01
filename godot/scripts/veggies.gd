class_name Veggies
extends RefCounted
## Live puppets for all 13 veggies (shapes and colours from src/art.js), drawn every frame and moved by springs:
## hops with squash and stretch, jelly wobble when hit, blinking, and parts that lag and bounce on their own
## (leaves, cherries, ears, tails, burger layers, corks, flames). See Puppet for the drawing helpers.

const INK = Color("#2b1d2e")
# how fast each veggie's idle bounce/step cycle runs (from the old drawings' timings)
const RATE = {"tomato": 7.0, "onion": 5.0, "egg": 9.0, "sausage": 22.0, "cone": 3.0, "pea": 4.0, "peaMini": 12.0,
	"jalapeno": 16.0, "burger": 5.0, "broccoli": 6.0, "carrot": 8.0, "mouse": 22.0, "bubbly": 3.0, "mimic": 6.0}
const STILL = ["wind", "charge", "stun"]   # tomato states that plant its feet
# one small flame (base at the origin), stretched and swayed by its transform
const FLAME = [Vector2(-4, 0), Vector2(-2.667, -4.167), Vector2(-1.333, -6.667), Vector2(0, -7.5), Vector2(1.333, -6.667), Vector2(2.667, -4.167), Vector2(4, 0)]
static var _waffles = {}

## The cone's crossed waffle lines, clipped to the cone once and kept.
static func _waffle(rr: float, tri: PackedVector2Array) -> Array:
	if not _waffles.has(rr):
		var parts = []
		for i in range(-3, 4):
			for seg in [[Vector2(i * 7 - 12, -rr * 1.7), Vector2(i * 7 + 12, 0)], [Vector2(i * 7 + 12, -rr * 1.7), Vector2(i * 7 - 12, 0)]]:
				parts.append_array(Geometry2D.intersect_polyline_with_polygon(PackedVector2Array(seg), tri))
		_waffles[rr] = parts
	return _waffles[rr]

static func update(r: Dictionary, e, dt: float) -> void:
	var v = Puppet.track(r, e.pos, dt)
	var spd = v.length()
	r["spd"] = spd
	var old: float = r.get("phase", e.wob)
	var phase = old + dt * RATE.get(e.type, 6.0) * (0.7 + minf(spd, 200.0) / 200.0 * 0.6)
	if e.type == "tomato" and e.state in STILL: phase = round(old / PI) * PI
	r["phase"] = phase
	r["dy"] = (absf(sin(phase)) - absf(sin(old))) / maxf(dt, 0.001)
	Puppet.spring(r, "top", -r.dy * 0.02, 240.0, 8.0, dt)        # leaves, cherry, ears, cork, stem
	Puppet.spring(r, "brow", 0.0, 300.0, 10.0, dt)
	Puppet.spring(r, "stack", -v.x * 0.03, 160.0, 6.0, dt)       # burger layers, sausage on its bun
	Puppet.spring(r, "tail", -v.x * 0.02, 110.0, 4.0, dt)
	if absf(sin(phase)) < 0.15 and absf(sin(old)) >= 0.15: Puppet.kick(r, "brow", -40.0)   # landing thump
	if e.hit_t > r.get("last_hit", 0.0) + 0.05:
		r["hit"] = 1.0
		Puppet.kick(r, "top", 25.0); Puppet.kick(r, "brow", -60.0); Puppet.kick(r, "stack", 40.0 * (1.0 if randf() < 0.5 else -1.0))
	r["last_hit"] = e.hit_t
	r["hit"] = maxf(0.0, r.get("hit", 0.0) - dt * 2.4)
	var bt: float = r.get("blink", 1.5 + e.wob) - dt
	if bt < -0.12: bt = randf_range(1.5, 4.0)
	r["blink"] = bt

## Draw one veggie. `scale` already holds the elite size, hit squash and spawn pop.
static func draw(ci: CanvasItem, r: Dictionary, e, t: float, scale: Vector2, mod: Color) -> void:
	var px = _px_frames(e.type)
	if not px.is_empty():
		_px_draw(ci, px, r, e, t, scale, mod)
		return
	var w: float = r.get("hit", 0.0)
	var jig = Vector2(1.0 + 0.13 * w * sin(t * 32.0), 1.0 - 0.13 * w * sin(t * 32.0))
	var bt: float = r.get("blink", 1.0)
	var closed = clampf(1.0 - absf(bt + 0.06) / 0.06, 0.0, 1.0) if bt < 0 else 0.0
	if w > 0.6: closed = 1.0
	var k = {"r": e.base_r, "phase": r.get("phase", 0.0), "scl": scale * jig, "closed": closed, "look": Vector2(e.look.x, e.look.y)}
	match e.type:
		"tomato": _tomato(ci, r, e, t, k, mod)
		"onion": _onion(ci, r, e, t, k, mod)
		"egg": _egg(ci, r, e, t, k, mod)
		"sausage": _sausage(ci, r, e, t, k, mod)
		"cone": _cone(ci, r, e, t, k, mod)
		"pea": _pea(ci, r, e, t, k, mod)
		"peaMini": _pea_mini(ci, r, e, t, k, mod)
		"jalapeno": _jalapeno(ci, r, e, t, k, mod)
		"burger": _burger(ci, r, e, t, k, mod)
		"broccoli": _broccoli(ci, r, e, t, k, mod)
		"carrot": _carrot(ci, r, e, t, k, mod)
		"mouse": _mouse(ci, r, e, t, k, mod)
		"bubbly": _bubbly(ci, r, e, t, k, mod)
		"mimic": _mimic(ci, r, e, t, k, mod)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

# ------------------------------------------------------------------ pixel veggies
# Hand-drawn pixel frames (tools/pixel/veggies.py exports assets/pixel/veggies/<type>_<frame>.png): "idle", an
# optional "idle2" that alternates with it, and "act" for the attack state. Hops move them by whole pixels; the
# landing squash and take-off stretch are the frame resized by two pixels (so it stays on the pixel grid); a
# hit flashes it white; it turns to face where it looks.
const ACT = {"tomato": ["wind", "charge"], "onion": ["cry"], "egg": ["fuse"], "sausage": ["wind"], "broccoli": ["flex"], "carrot": ["aim"],
	"cone": ["wind"], "burger": ["hop"], "mouse": ["pounce"], "bubbly": ["shake"], "mimic": ["crouch", "leap"]}
const HOP = {"tomato": 2, "onion": 1, "egg": 2, "pea": 1, "peaMini": 2, "jalapeno": 1, "burger": 1, "broccoli": 1, "carrot": 1, "mouse": 1, "mimic": 2}
static var _px = {}

static func _px_frames(type: String) -> Dictionary:
	if _px.has(type): return _px[type]
	var a = {}
	for fr in ["idle", "idle2", "act"]:
		var path = "res://assets/pixel/veggies/%s_%s.png" % [type, fr]
		if not ResourceLoader.exists(path): continue
		var img = (load(path) as Texture2D).get_image()
		img.convert(Image.FORMAT_RGBA8)
		var w = img.get_width()
		var h = img.get_height()
		var sq = img.duplicate(); sq.resize(w + 2, maxi(1, h - 2), Image.INTERPOLATE_NEAREST)
		var st = img.duplicate(); st.resize(maxi(1, w - 2), h + 2, Image.INTERPOLATE_NEAREST)
		a[fr] = _px_set(img); a[fr + "_sq"] = _px_set(sq); a[fr + "_st"] = _px_set(st)
	_px[type] = a
	return a

static func _px_set(img: Image) -> Dictionary:
	var white = img.duplicate()
	for y in white.get_height():
		for x in white.get_width():
			if white.get_pixel(x, y).a > 0: white.set_pixel(x, y, Color.WHITE)
	return {"tex": Puppet._nearest(ImageTexture.create_from_image(img)), "white": Puppet._nearest(ImageTexture.create_from_image(white)), "size": Vector2(img.get_width(), img.get_height())}

static func _px_draw(ci: CanvasItem, a: Dictionary, r: Dictionary, e, t: float, scale: Vector2, mod: Color) -> void:
	var phase: float = r.get("phase", 0.0)
	var act = e.state in ACT.get(e.type, []) and a.has("act")
	var fr = "act" if act else ("idle2" if a.has("idle2") and int(phase / PI) % 2 == 1 else "idle")
	var sq = _squash(phase)
	var v = "_sq" if sq.x > 1.07 else ("_st" if sq.y > 1.05 else "")
	var hop = 0.0 if act else round(absf(sin(phase)) * HOP.get(e.type, 0))
	var ox = 0.0
	match e.state:
		"wind", "fuse", "shake", "crouch":   # trembling before the attack
			ox = 1.0 if int(t * 30.0) % 2 == 0 else -1.0
			v = "_sq"
		"hop":
			var q = clampf(1.0 - e.st / 0.55, 0.0, 1.0)
			hop = round(sin(q * PI) * 8.0)
			v = "_sq" if q > 0.85 else ("_st" if q < 0.15 else "")
		"leap": hop = 7.0; v = "_st"
		"charge", "pounce": v = "_st"
		"stun": hop = 0.0; v = ""
	var f: Dictionary = a[fr + v]
	var face: float = r.get("face", 1.0)
	if absf(e.look.x) > 0.2: face = signf(e.look.x)
	r["face"] = face
	var k = sqrt(absf(scale.x * scale.y)) * Puppet.PX   # elite size and spawn pop, kept square so the pixels stay square
	var sz: Vector2 = f.size
	ci.draw_set_transform_matrix(Transform2D(0.0, Puppet._snap(e.pos) + Vector2(ox, -hop) * k) * Transform2D(0.0, Vector2(face * k, k), 0.0, Vector2.ZERO))
	ci.draw_texture_rect(f.white if r.get("hit", 0.0) > 0.6 else f.tex, Rect2(Vector2(-floor(sz.x / 2), -sz.y), sz), false, mod)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if e.type == "tomato" and e.state == "charge":   # speed lines trailing behind
		var back = -Vector2.from_angle(e.dir)
		for i in 3:
			var o = (e.pos + Vector2(0, -e.base_r) + back * (e.base_r + 6 + i * 3) + back.orthogonal() * (i - 1) * 8.0).snapped(Vector2(2, 2))
			ci.draw_rect(Rect2(o, back * (10 + i * 4) + Vector2(2, 2)).abs(), Color(1, 1, 1, 0.7 * mod.a))

# ------------------------------------------------------------------ helpers

static func _root(ci: CanvasItem, pos: Vector2, rot: float, scl: Vector2) -> Transform2D:
	var m = Transform2D(rot, pos) * Transform2D(0.0, scl, 0.0, Vector2.ZERO)
	ci.draw_set_transform_matrix(m)
	return m

## Landing squash and in-air stretch from the bounce phase.
static func _squash(phase: float, amt = 1.0) -> Vector2:
	var air = absf(sin(phase))
	var land = pow(1.0 - air, 6.0)
	return Vector2(1.0 + (land * 0.16 - air * 0.05) * amt, 1.0 + (-land * 0.13 + air * 0.08) * amt)

static func _face(ci: CanvasItem, c: Vector2, s: float, k: Dictionary, mod: Color, bk = 0.0) -> void:
	Puppet.eye(ci, c + Vector2(-5 * s, 0), 4.6 * s, k.look, k.closed, mod)
	Puppet.eye(ci, c + Vector2(5.5 * s, 0), 4.8 * s, k.look, k.closed, mod)
	Puppet.brow(ci, c + Vector2(-5 * s, -6.5 * s + bk), 8 * s, 0.45, mod)
	Puppet.brow(ci, c + Vector2(5.5 * s, -7 * s + bk), 8 * s, -0.45, mod)

static func _line(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float, mod: Color) -> void:
	Puppet.stroke(ci, pts, w, Color(col, col.a * mod.a))

static func _curve(a: Vector2, b: Vector2, c: Vector2) -> PackedVector2Array:
	var pts = PackedVector2Array([a])
	Puppet.quad(pts, a, b, c)
	return pts

# ------------------------------------------------------------------ the veggies

static func _tomato(ci: CanvasItem, r: Dictionary, e, t: float, k: Dictionary, mod: Color) -> void:
	var rad: float = k.r
	var s = _squash(k.phase)
	var hop = absf(sin(k.phase)) * 5.0
	var ox = 0.0
	var rot = 0.0
	var col = Color("#ef4b3f")
	var mouth_open = false
	if e.state == "wind":
		var q = clampf(1.0 - e.st / 0.5, 0.0, 1.0)
		s = Vector2(1.0 + q * 0.3, 1.0 - q * 0.24); hop = 0.0; ox = sin(t * 80.0) * 2.0 * q
		mouth_open = true
		if int(t * 20) % 2 == 1: col = Color("#ff7a6e")
	elif e.state == "charge":
		s = Vector2(1.22, 0.84); hop = 0.0; rot = 0.3 * signf(cos(e.dir)); mouth_open = true
	elif e.state == "stun":
		hop = 0.0; rot = sin(t * 9.0) * 0.22
	var m = _root(ci, e.pos + Vector2(ox, -hop), rot, k.scl * s)
	Puppet.shade(ci, Puppet.ell(Vector2(0, -rad), rad * 1.08, rad, r.get("hit", 0.0), t), Vector2(0, -rad), rad * 1.05, col, mod)
	Puppet.hl(ci, Vector2(-rad * 0.45, -rad * 1.45), rad * 0.32, rad * 0.18, -0.5, 0.7, mod)
	var lf: float = r.get("top", 0.0)
	var top = Vector2(0, -rad * 1.95)
	for i in 5:
		var a = TAU / 5.0 * (i + 1) + lf * 0.05 * (1.0 if i % 2 == 0 else -1.0)
		ci.draw_set_transform_matrix(m * Transform2D(a, top))
		Puppet.fill(ci, Puppet.ell(Vector2(0, -5 - lf * 0.06), 3, 7, 0, 0, 14), Color("#3fae4a"), mod, 2)
	ci.draw_set_transform_matrix(m)
	Puppet.fill(ci, Puppet.ell(top, 3, 3, 0, 0, 12), Color("#2e8a3a"), mod, 2)
	var bw: float = r.get("brow", 0.0) * 0.05
	Puppet.eye(ci, Vector2(-6, -rad * 1.05), 5, k.look, k.closed, mod)
	Puppet.eye(ci, Vector2(7, -rad * 1.05), 5.5, k.look, k.closed, mod)
	Puppet.brow(ci, Vector2(-6, -rad * 1.05 - 7 + bw), 9, 0.45 + (0.15 if mouth_open else 0.0), mod)
	Puppet.brow(ci, Vector2(7, -rad * 1.05 - 7.5 + bw), 9, -0.45 - (0.15 if mouth_open else 0.0), mod)
	if mouth_open: Puppet.fill(ci, Puppet.ell(Vector2(1, -rad * 0.5), 5, 4, 0, 0, 14), Color("#6b1a1a"), mod, 2)
	else: _line(ci, _curve(Vector2(-5, -rad * 0.48), Vector2(1, -rad * 0.66), Vector2(7, -rad * 0.48)), INK, 2.5, mod)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if e.state == "charge":   # speed lines trailing behind
		var back = -Vector2.from_angle(e.dir)
		for i in 3:
			var o = e.pos + Vector2(0, -rad) + back * (rad + 6 + i * 3) + back.orthogonal() * (i - 1) * 8.0
			ci.draw_line(o, o + back * (10 + i * 4), Color(1, 1, 1, 0.7 * mod.a), 2.5, true)

static func _onion(ci: CanvasItem, r: Dictionary, e, t: float, k: Dictionary, mod: Color) -> void:
	var rr: float = k.r
	var cry = e.state == "cry"
	var rot = sin(k.phase) * 0.06
	var ox = sin(t * 60.0) * 1.5 if cry else 0.0
	var scl = k.scl * (Vector2(1.1, 0.92) if cry else _squash(k.phase * 2.0, 0.4))
	var m = _root(ci, e.pos + Vector2(ox, 0), rot, scl)
	var b = PackedVector2Array([Vector2(0, -rr * 2.3)])
	Puppet.bez(b, Vector2(0, -rr * 2.3), Vector2(rr * 0.5, -rr * 1.7), Vector2(rr * 1.25, -rr * 1.4), Vector2(rr * 1.15, -rr * 0.7))
	Puppet.bez(b, Vector2(rr * 1.15, -rr * 0.7), Vector2(rr * 1.05, -rr * 0.05), Vector2(rr * 0.5, 0), Vector2(0, 0))
	Puppet.bez(b, Vector2(0, 0), Vector2(-rr * 0.5, 0), Vector2(-rr * 1.05, -rr * 0.05), Vector2(-rr * 1.15, -rr * 0.7))
	Puppet.bez(b, Vector2(-rr * 1.15, -rr * 0.7), Vector2(-rr * 1.25, -rr * 1.4), Vector2(-rr * 0.5, -rr * 1.7), Vector2(0, -rr * 2.3))
	b.remove_at(b.size() - 1)
	Puppet.shade(ci, b, Vector2(0, -rr * 1.1), rr * 1.25, Color("#c98ad6"), mod)
	var layer = Color(0.35, 0.12, 0.39, 0.4)
	_line(ci, _curve(Vector2(0, -rr * 2.1), Vector2(-rr * 0.95, -rr * 1.1), Vector2(-rr * 0.4, -rr * 0.1)), layer, 1.8, mod)
	_line(ci, _curve(Vector2(0, -rr * 2.1), Vector2(rr * 0.95, -rr * 1.1), Vector2(rr * 0.4, -rr * 0.1)), layer, 1.8, mod)
	Puppet.hl(ci, Vector2(-rr * 0.55, -rr * 1.35), rr * 0.15, rr * 0.3, 0.3, 0.45, mod)
	var sb = Vector2(0, -rr * 2.25)
	ci.draw_set_transform_matrix(m * Transform2D(r.get("top", 0.0) * 0.01, sb) * Transform2D(0.0, -sb))
	var sprout = _curve(sb, Vector2(-5, -rr * 2.8), Vector2(-2, -rr * 3.15))
	_line(ci, sprout, INK, 5, mod)
	_line(ci, sprout, Color("#3fae4a"), 2.5, mod)
	ci.draw_set_transform_matrix(m)
	var ey = -rr * 1.05
	var lk = Vector2(k.look.x * 0.5, 0.6)
	Puppet.eye(ci, Vector2(-6, ey), 5, lk, k.closed, mod)
	Puppet.eye(ci, Vector2(6, ey), 5, lk, k.closed, mod)
	Puppet.brow(ci, Vector2(-6, ey - 7), 8, -0.4, mod)
	Puppet.brow(ci, Vector2(6, ey - 7), 8, 0.4, mod)
	var tt = fmod(t * (4.0 if cry else 2.0) + e.wob, 1.0)
	Puppet.fill(ci, Puppet.ell(Vector2(-7, ey + 6 + tt * 10), 2, 3, 0, 0, 10), Color("#7fd0ff", mod.a), Color.WHITE, 0)
	Puppet.fill(ci, Puppet.ell(Vector2(7, ey + 6 + fmod(tt + 0.5, 1.0) * 10), 2, 3, 0, 0, 10), Color("#7fd0ff", mod.a), Color.WHITE, 0)
	_line(ci, _curve(Vector2(-5, -rr * 0.42), Vector2(0, -rr * 0.72), Vector2(5, -rr * 0.42)), INK, 2.5, mod)

static func _egg(ci: CanvasItem, r: Dictionary, e, t: float, k: Dictionary, mod: Color) -> void:
	var rr: float = k.r
	var fuse = e.state == "fuse"
	var q = clampf(1.0 - e.st / 0.7, 0.0, 1.0) if fuse else 0.0
	var hop = 0.0 if fuse else absf(sin(k.phase)) * 3.0
	var ox = sin(t * 70.0) * 2.0 if fuse else 0.0
	_root(ci, e.pos + Vector2(ox, -hop), 0.0, k.scl * _squash(k.phase, 0.0 if fuse else 0.8) * (1.0 + q * 0.18))
	var step = sin(k.phase * 1.5) * 2.0
	Puppet.fill(ci, Puppet.ell(Vector2(-5, -1 + step * 0.3), 4.5, 2.6, 0, 0, 14), Color("#ff8a2a"), mod, 2)
	Puppet.fill(ci, Puppet.ell(Vector2(5, -1 - step * 0.3), 4.5, 2.6, 0, 0, 14), Color("#ff8a2a"), mod, 2)
	var sh = PackedVector2Array([Vector2(0, -rr * 2.35)])
	Puppet.bez(sh, Vector2(0, -rr * 2.35), Vector2(rr * 1.05, -rr * 2.3), Vector2(rr * 1.1, -rr * 0.15), Vector2(0, -rr * 0.1))
	Puppet.bez(sh, Vector2(0, -rr * 0.1), Vector2(-rr * 1.1, -rr * 0.15), Vector2(-rr * 1.05, -rr * 2.3), Vector2(0, -rr * 2.35))
	sh.remove_at(sh.size() - 1)
	var red = fuse and int(t * 18) % 2 == 1
	Puppet.shade(ci, sh, Vector2(0, -rr * 1.2), rr * 1.15, Color("#ffb0a0") if red else Color("#fff8e8"), mod)
	var crack = Color(0.47, 0.31, 0.16, 0.6)
	_line(ci, PackedVector2Array([Vector2(-rr * 0.55, -rr * 1.9), Vector2(-rr * 0.2, -rr * 1.7), Vector2(-rr * 0.35, -rr * 1.5), Vector2(0, -rr * 1.35)]), crack, 1.8, mod)
	if fuse: _line(ci, PackedVector2Array([Vector2(rr * 0.5, -rr * 1.8), Vector2(rr * 0.2, -rr * 1.55), Vector2(rr * 0.45, -rr * 1.3)]), crack, 1.8, mod)
	_face(ci, Vector2(0, -rr * 1.05), 0.9, k, mod, r.get("brow", 0.0) * 0.04)
	Puppet.fill(ci, Puppet.rrect(-4, -rr * 0.6, 9, 3.5, 1.5), Color.WHITE, mod, 1.6)

static func _sausage(ci: CanvasItem, r: Dictionary, e, t: float, k: Dictionary, mod: Color) -> void:
	var rr: float = k.r
	var f = 1.0 if cos(e.dir) >= 0 else -1.0
	var run = sin(k.phase)
	var dash = minf(r.get("spd", 0.0) / 260.0, 1.0)
	_root(ci, e.pos + Vector2(0, -absf(run) * 2.0), 0.0, k.scl * Vector2(f * (1.0 + dash * 0.12), 1.0 - dash * 0.08))
	Puppet.fill(ci, Puppet.ell(Vector2(-8 + run * 3, -2), 4, 2.6, 0, 0, 12), Puppet.BOOT, mod, 2)
	Puppet.fill(ci, Puppet.ell(Vector2(8 - run * 3, -2), 4, 2.6, 0, 0, 12), Puppet.BOOT, mod, 2)
	Puppet.shade(ci, Puppet.rrect(-rr * 1.5, -rr * 1.2, rr * 3, rr * 1.15, rr * 0.55), Vector2(0, -rr * 0.7), rr * 1.6, Color("#e9b46a"), mod)
	var sl: float = clampf(r.get("stack", 0.0) * 0.08 * f, -5.0, 5.0)   # the sausage slides on its bun
	Puppet.shade(ci, Puppet.rrect(-rr * 1.75 + sl, -rr * 1.65, rr * 3.5, rr * 0.95, rr * 0.48), Vector2(sl, -rr * 1.2), rr * 1.8, Color("#c8553a"), mod)
	var zz = PackedVector2Array()
	for i in 7: zz.append(Vector2(-rr * 1.3 + i * rr * 0.43 + sl, -rr * 1.25 + (-3.0 if i % 2 else 0.0)))
	_line(ci, zz, Color("#ffcf2e"), 3, mod)
	var lk = Vector2(1, k.look.y)
	Puppet.eye(ci, Vector2(rr * 0.65 + sl, -rr * 1.35), 4.3, lk, k.closed, mod)
	Puppet.eye(ci, Vector2(rr * 1.2 + sl, -rr * 1.35), 4.3, lk, k.closed, mod)
	Puppet.brow(ci, Vector2(rr * 0.65 + sl, -rr * 1.75), 7, 0.4, mod)
	Puppet.brow(ci, Vector2(rr * 1.2 + sl, -rr * 1.75), 7, -0.3, mod)
	if e.state == "wind" or dash > 0.6:
		for i in 3: ci.draw_rect(Rect2(-rr * 2.4 - i * 6, -rr * 1.4 + i * 5, 7, 2.5), Color(1, 1, 1, 0.8 * mod.a))

static func _cone(ci: CanvasItem, r: Dictionary, e, t: float, k: Dictionary, mod: Color) -> void:
	var rr: float = k.r
	var wind = e.state == "wind"
	var q = clampf(1.0 - e.st / 0.45, 0.0, 1.0) if wind else 0.0
	var m = _root(ci, e.pos + Vector2(sin(t * 60.0) * 1.5 if wind else 0.0, 0), 0.0, k.scl * Vector2(1.0 + q * 0.1, 1.0 - q * 0.08))
	var tri = PackedVector2Array([Vector2(-rr * 0.85, -rr * 1.6), Vector2(rr * 0.85, -rr * 1.6), Vector2(0, 0)])
	Puppet.shade(ci, tri, Vector2(0, -rr), rr * 1.1, Color("#e9b46a"), mod)
	for part in _waffle(rr, tri): _line(ci, part, Color(0.55, 0.31, 0.12, 0.55), 1.6, mod)
	# the scoop wobbles like jelly and the cherry bounces on top
	var tp: float = r.get("top", 0.0)
	var scoop = m * Transform2D(tp * 0.006, Vector2(tp * 0.05, 0))
	var sc = Vector2(0, -rr * 2.05)
	ci.draw_set_transform_matrix(scoop * Transform2D(0.0, Vector2(1.0, 1.0 - tp * 0.004), 0.0, sc) * Transform2D(0.0, -sc))
	Puppet.shade(ci, Puppet.ell(sc, rr * 0.95, rr * 0.95, r.get("hit", 0.0), t), sc, rr * 0.95, Color("#ffa6c4"), mod)
	ci.draw_set_transform_matrix(scoop)
	Puppet.fill(ci, Puppet.ell(Vector2(-rr * 0.55, -rr * 1.55), 4, 6, 0, 0, 12), Color("#ffa6c4") * mod, Color.WHITE, 0)
	Puppet.fill(ci, Puppet.ell(Vector2(rr * 0.5, -rr * 1.5), 3.5, 7, 0, 0, 12), Color("#ffa6c4") * mod, Color.WHITE, 0)
	Puppet.shade(ci, Puppet.ell(Vector2(0, -rr * 3 + tp * 0.12), 4.5, 4.5, 0, 0, 14), Vector2(0, -rr * 3 + tp * 0.12), 4.5, Color("#e8203a"), mod, 2)
	_face(ci, Vector2(0, -rr * 2.1), 0.85, k, mod)

static func _pea(ci: CanvasItem, r: Dictionary, e, t: float, k: Dictionary, mod: Color) -> void:
	var rr: float = k.r
	var m = _root(ci, e.pos, sin(k.phase) * 0.08, k.scl * _squash(k.phase * 2.0, 0.3))
	Puppet.shade(ci, Puppet.ell(Vector2(0, -rr * 0.9), rr * 1.5, rr * 0.85, r.get("hit", 0.0), t), Vector2(0, -rr * 0.9), rr * 1.4, Color("#6cc456"), mod)
	Puppet.fill(ci, Puppet.ell(Vector2(0, -rr * 1.0), rr * 1.2, rr * 0.45), Color("#3d8a3a") * mod, Color.WHITE, 0)
	for i in 3:
		var x = (i - 1) * rr * 0.7
		var hop = -absf(sin(t * 9.0 + i * 1.3 + e.wob)) * 2.2   # each pea bounces on its own
		Puppet.shade(ci, Puppet.ell(Vector2(x, -rr * 1.0 + hop), rr * 0.38, rr * 0.38, 0, 0, 16), Vector2(x, -rr * 1.0 + hop), rr * 0.38, Color("#9be07a"), mod, 1.8)
		Puppet.eye(ci, Vector2(x, -rr * 1.02 + hop), 2.4, k.look, k.closed, mod)
	var tb = Vector2(rr * 1.4, -rr * 1.1)
	ci.draw_set_transform_matrix(m * Transform2D(r.get("top", 0.0) * 0.006, tb) * Transform2D(0.0, -tb))
	_line(ci, _curve(tb, Vector2(rr * 1.9, -rr * 1.6), Vector2(rr * 1.6, -rr * 2.0)), Color("#3d8a3a"), 3, mod)

static func _pea_mini(ci: CanvasItem, r: Dictionary, e, t: float, k: Dictionary, mod: Color) -> void:
	var rr: float = k.r
	_root(ci, e.pos + Vector2(0, -absf(sin(k.phase)) * 3.0), 0.0, k.scl * _squash(k.phase))
	Puppet.shade(ci, Puppet.ell(Vector2(0, -rr), rr, rr, r.get("hit", 0.0), t, 18), Vector2(0, -rr), rr, Color("#7ddc5a"), mod, 2.2)
	Puppet.eye(ci, Vector2(-3, -rr * 1.1), 2.8, k.look, k.closed, mod)
	Puppet.eye(ci, Vector2(3.5, -rr * 1.1), 2.8, k.look, k.closed, mod)
	var bk: float = r.get("brow", 0.0) * 0.03
	Puppet.brow(ci, Vector2(-3, -rr * 1.65 + bk), 5, 0.5, mod)
	Puppet.brow(ci, Vector2(3.5, -rr * 1.65 + bk), 5, -0.5, mod)

static func _jalapeno(ci: CanvasItem, r: Dictionary, e, t: float, k: Dictionary, mod: Color) -> void:
	var rr: float = k.r
	var run = sin(k.phase)
	var m = _root(ci, e.pos + Vector2(0, -absf(run) * 2.0), run * 0.08, k.scl)
	for i in 3:   # a little fire on its head: one flame shape, stretched and swayed by its transform
		var h = 10.0 + sin(t * 20.0 + i * 2.0) * 4.0
		ci.draw_set_transform_matrix(m * Transform2D(sin(t * 13.0 + i) * 0.15, Vector2(1.0, h / 10.0), 0.0, Vector2((i - 1) * 6.0, -rr * 2.7)))
		Puppet.fill(ci, FLAME, Color("#ffd24a" if i == 1 else "#ff7a2f", mod.a), Color.WHITE, 0)
	ci.draw_set_transform_matrix(m)
	var b = PackedVector2Array([Vector2(-rr * 0.7, -rr * 2.5)])
	Puppet.bez(b, Vector2(-rr * 0.7, -rr * 2.5), Vector2(-rr * 1.0, -rr * 1.2), Vector2(-rr * 0.6, -rr * 0.1), Vector2(rr * 0.2, 0))
	Puppet.bez(b, Vector2(rr * 0.2, 0), Vector2(rr * 0.3, -rr * 0.3), Vector2(rr * 0.8, -rr * 1.4), Vector2(rr * 0.7, -rr * 2.5))
	Puppet.bez(b, Vector2(rr * 0.7, -rr * 2.5), Vector2(rr * 0.4, -rr * 2.75), Vector2(-rr * 0.4, -rr * 2.75), Vector2(-rr * 0.7, -rr * 2.5))
	b.remove_at(b.size() - 1)
	Puppet.shade(ci, b, Vector2(0, -rr * 1.4), rr * 1.3, Color("#3fae4a"), mod)
	var sb = Vector2(-3, -rr * 2.6)
	ci.draw_set_transform_matrix(m * Transform2D(r.get("top", 0.0) * 0.008, sb) * Transform2D(0.0, -sb))
	_line(ci, _curve(sb, Vector2(0, -rr * 3.0), Vector2(5, -rr * 3.1)), Color("#2e7a33"), 3.5, mod)
	ci.draw_set_transform_matrix(m)
	_face(ci, Vector2(0, -rr * 1.75), 0.85, k, mod, r.get("brow", 0.0) * 0.04)
	var mo = _curve(Vector2(-5, -rr * 1.15), Vector2(0, -rr * 0.95), Vector2(5, -rr * 1.15))
	Puppet.fill(ci, mo, Color.WHITE, mod, 1.8)

static func _burger(ci: CanvasItem, r: Dictionary, e, t: float, k: Dictionary, mod: Color) -> void:
	var rr: float = k.r
	var hop = e.state == "hop"
	var q = clampf(1.0 - e.st / 0.55, 0.0, 1.0) if hop else 0.0
	var up = sin(q * PI) * 16.0 if hop else absf(sin(k.phase)) * 2.0
	var scl = k.scl * (Vector2(1.15, 0.85) if hop and q > 0.85 else (Vector2(0.92, 1.1) if hop and q < 0.15 else _squash(k.phase, 0.5)))
	var m = _root(ci, e.pos + Vector2(0, -up), 0.0, scl)
	# each layer lags a bit more than the one under it, so the stack sways like jelly
	var st: float = clampf(r.get("stack", 0.0), -60.0, 60.0) * 0.06 + (sin(q * PI * 3.0) * 2.0 if hop else 0.0)
	Puppet.shade(ci, Puppet.rrect(-rr * 1.05, -rr * 0.55, rr * 2.1, rr * 0.55, rr * 0.25), Vector2(0, -rr * 0.3), rr * 1.1, Color("#d39a5a"), mod)
	ci.draw_set_transform_matrix(m * Transform2D(0.0, Vector2(st * 0.35, 0)))
	Puppet.shade(ci, Puppet.rrect(-rr * 1.12, -rr * 0.95, rr * 2.24, rr * 0.45, rr * 0.2), Vector2(0, -rr * 0.75), rr * 1.1, Color("#7a3f22"), mod)
	ci.draw_set_transform_matrix(m * Transform2D(0.0, Vector2(st * 0.55, 0)))
	Puppet.fill(ci, PackedVector2Array([Vector2(-rr * 1.1, -rr * 1.0), Vector2(rr * 1.1, -rr * 1.0), Vector2(rr * 0.5, -rr * 0.7), Vector2(0, -rr * 0.95), Vector2(-rr * 0.6, -rr * 0.65)]), Color("#ffcf2e"), mod, 2)
	var lettuce = PackedVector2Array()
	for i in 9: lettuce.append(Vector2(-rr * 1.15 + i * rr * 0.29, -rr * 1.05 + (5.0 if i % 2 else -1.0)))
	_line(ci, lettuce, Color("#6cc456"), 5, mod)
	ci.draw_set_transform_matrix(m * Transform2D(0.0, Vector2(st, 0)))
	var bun = PackedVector2Array([Vector2(-rr * 1.05, -rr * 1.1)])
	Puppet.bez(bun, Vector2(-rr * 1.05, -rr * 1.1), Vector2(-rr * 1.1, -rr * 2.3), Vector2(rr * 1.1, -rr * 2.3), Vector2(rr * 1.05, -rr * 1.1))
	Puppet.shade(ci, bun, Vector2(0, -rr * 1.6), rr * 1.2, Color("#e09a4a"), mod)
	for sd in [Vector2(-0.5, -1.75), Vector2(0.1, -1.9), Vector2(0.55, -1.6), Vector2(-0.15, -1.45), Vector2(0.75, -1.35)]:
		Puppet.fill(ci, Transform2D(0.4, sd * rr) * Puppet.ell(Vector2.ZERO, 2.2, 1.3, 0, 0, 10), Color("#fff4d0", mod.a), Color.WHITE, 0)
	_face(ci, Vector2(0, -rr * 1.45), 1.0, k, mod, r.get("brow", 0.0) * 0.05)

static func _broccoli(ci: CanvasItem, r: Dictionary, e, t: float, k: Dictionary, mod: Color) -> void:
	var flex = e.state == "flex"
	var q = clampf(1.0 - e.st / 0.4, 0.0, 1.0) if flex else 0.0
	var step = sin(k.phase)
	var m = _root(ci, e.pos + Vector2(0, -absf(step) * 2.0), 0.0, k.scl * (Vector2(1.0 + 0.12 * q, 1.0 - 0.08 * q) if flex else _squash(k.phase * 2.0, 0.3)))
	var stalk = Color("#b4dc84")
	var pump = sin(q * PI * 2.0) * 4.0
	for side in [-1.0, 1.0]:
		var hand = Vector2(17 * side, -8 + (-12.0 - pump if flex else step * 3.0 * side))
		ci.draw_line(Vector2(9 * side, -14), hand, Color(INK, mod.a), 7, true)
		ci.draw_line(Vector2(9 * side, -14), hand, stalk * mod, 3.5, true)
		if flex: Puppet.fill(ci, Puppet.ell(hand, 3.2, 3.2, 0, 0, 10), stalk, mod, 0)
	Puppet.shade(ci, Puppet.rrect(-9, -24, 18, 24, 6), Vector2(0, -12), 14, stalk, mod)
	# the bushy head bounces on top of the stalk
	var tp: float = r.get("top", 0.0) * 0.06
	ci.draw_set_transform_matrix(m * Transform2D(tp * 0.02, Vector2(0, tp)))
	var fl = [Vector3(-14, -30, 11), Vector3(14, -30, 11), Vector3(0, -41, 14), Vector3(-8, -25, 9), Vector3(8, -25, 9)]
	for f in fl: Puppet.stroke(ci, Puppet.ell(Vector2(f.x, f.y), f.z, f.z, 0, 0, 24), 6, Color(INK, mod.a), true)
	for f in fl: Puppet.shade(ci, Puppet.ell(Vector2(f.x, f.y), f.z, f.z, r.get("hit", 0.0), t, 20), Vector2(f.x, f.y), f.z, Color("#4fa34a"), mod, 0)
	for f in fl:
		Puppet.fill(ci, Puppet.ell(Vector2(f.x + f.z * 0.35, f.y + f.z * 0.3), f.z * 0.28, f.z * 0.28, 0, 0, 10), Color("#3d8a3a"), mod, 0)
		Puppet.fill(ci, Puppet.ell(Vector2(f.x - f.z * 0.4, f.y + f.z * 0.1), f.z * 0.2, f.z * 0.2, 0, 0, 10), Color("#3d8a3a"), mod, 0)
	Puppet.eye(ci, Vector2(-6, -33), 5, k.look, k.closed, mod)
	Puppet.eye(ci, Vector2(6, -33), 5, k.look, k.closed, mod)
	Puppet.brow(ci, Vector2(-6, -40), 9, 0.5, mod)
	Puppet.brow(ci, Vector2(6, -40), 9, -0.5, mod)
	ci.draw_set_transform_matrix(m)
	Puppet.fill(ci, Puppet.rrect(-5, -17, 10, 5, 2), Color.WHITE, mod, 2)

static func _carrot(ci: CanvasItem, r: Dictionary, e, t: float, k: Dictionary, mod: Color) -> void:
	var rr: float = k.r
	var aim = e.state == "aim"
	var hop = 0.0 if aim else absf(sin(k.phase)) * 3.0
	var m = _root(ci, e.pos + Vector2(0, -hop - 4), -0.12 * signf(k.look.x) if aim else 0.0, k.scl * (Vector2.ONE if aim else _squash(k.phase, 0.6)))
	var tp: float = r.get("top", 0.0) * 0.012
	for a in [-0.45, 0.0, 0.45]:
		var la = a * (1.0 + tp * 2.0) + tp
		ci.draw_set_transform_matrix(m * Transform2D(la, Vector2(0, -rr * 2.3)))
		Puppet.fill(ci, Puppet.ell(Vector2(0, -7), 3.5, 8, 0, 0, 14), Color("#3fae4a"), mod, 2)
	ci.draw_set_transform_matrix(m)
	var b = PackedVector2Array([Vector2(-rr * 0.95, -rr * 2.3)])
	Puppet.quad(b, Vector2(-rr * 0.95, -rr * 2.3), Vector2(0, -rr * 2.6), Vector2(rr * 0.95, -rr * 2.3))
	Puppet.quad(b, Vector2(rr * 0.95, -rr * 2.3), Vector2(rr * 0.6, -rr * 0.8), Vector2(0, 0))
	Puppet.quad(b, Vector2(0, 0), Vector2(-rr * 0.6, -rr * 0.8), Vector2(-rr * 0.95, -rr * 2.3))
	b.remove_at(b.size() - 1)
	Puppet.shade(ci, b, Vector2(0, -rr * 1.6), rr * 1.3, Color("#ff8a2a"), mod)
	var ln = Color(0.59, 0.24, 0.0, 0.45)
	ci.draw_line(Vector2(-rr * 0.5, -rr * 1.2), Vector2(-rr * 0.15, -rr * 1.25), Color(ln, ln.a * mod.a), 2, true)
	ci.draw_line(Vector2(rr * 0.2, -rr * 0.7), Vector2(rr * 0.45, -rr * 0.75), Color(ln, ln.a * mod.a), 2, true)
	var gy = -rr * 1.85
	Puppet.fill(ci, Puppet.rrect(-11, gy - 4, 9.5, 7, 3), Color("#1a1420"), mod, 2)
	Puppet.fill(ci, Puppet.rrect(1.5, gy - 4, 9.5, 7, 3), Color("#1a1420"), mod, 2)
	ci.draw_line(Vector2(-2, gy - 1), Vector2(2, gy - 1), Color(INK, mod.a), 2)
	var gl = fmod(t * 0.7 + e.wob, 1.0) * 12.0 if aim else 0.0   # a glint slides across the shades while it aims
	ci.draw_line(Vector2(-9 + gl * 0.5, gy - 2), Vector2(-6 + gl * 0.5, gy - 2), Color(1, 1, 1, 0.8 * mod.a), 1.5)
	ci.draw_line(Vector2(3.5 + gl * 0.5, gy - 2), Vector2(6.5 + gl * 0.5, gy - 2), Color(1, 1, 1, 0.8 * mod.a), 1.5)
	_line(ci, _curve(Vector2(-3, -rr * 1.3), Vector2(1, -rr * 1.12), Vector2(5, -rr * 1.42)), INK, 2.2, mod)

## Mimic: the room's picnic basket (same shapes as the chest art, at its 0.85 scale) with its lid as a jaw.
## It chomps as it hops, shivers shut before a leap, then flies mouth-wide.
static var _wicker = []
static func _mimic(ci: CanvasItem, r: Dictionary, e, t: float, k: Dictionary, mod: Color) -> void:
	var f = -1.0 if k.look.x < 0 else 1.0
	var crouch = e.state == "crouch"
	var leap = e.state == "leap"
	var s = Vector2(1.16, 0.82) if crouch else (Vector2(0.92, 1.1) if leap else _squash(k.phase, 0.8))
	var lift = 14.0 if leap else absf(sin(k.phase)) * 6.0
	var shiver = sin(t * 70.0) * 2.0 if crouch else 0.0
	var m = _root(ci, e.pos + Vector2(shiver, -lift), 0.0, k.scl * s * Vector2(f, 1) * 0.85)
	var open = 0.06 if crouch else (0.95 if leap else 0.22 + 0.28 * maxf(0.0, sin(t * 8.0)))
	open += r.get("hit", 0.0) * 0.4
	var bright = Color("#fffaf0")
	# the mouth behind everything: a dark ellipse stretched open as the lid lifts
	ci.draw_set_transform_matrix(m * Transform2D(0.0, Vector2(1.0, 0.1 + open * 0.55), 0.0, Vector2(0, -30)))
	Puppet.fill(ci, Puppet.ell(Vector2.ZERO, 23, 26), Color("#5a1424"), mod, 0)
	ci.draw_set_transform_matrix(m * Transform2D(sin(t * 10.0) * 0.15, Vector2(8, -29)))
	Puppet.fill(ci, Puppet.ell(Vector2(0, -3), 9, 5.5), Color("#ff6a8a"), mod, 1.6)
	ci.draw_set_transform_matrix(m)
	for i in 4:   # bottom teeth on the basket's rim
		var tx = -15.0 + i * 10.0
		Puppet.fill(ci, PackedVector2Array([Vector2(tx - 4, -30), Vector2(tx, -37), Vector2(tx + 4, -30)]), bright, mod, 1.6)
	var body = Puppet.rrect(-26, -30, 52, 30, 7)
	Puppet.shade(ci, body, Vector2(0, -15), 30, Color("#d39a5a"), mod, 3.0)
	if _wicker.is_empty():   # the basket weave, clipped to the body once
		for i in range(-36, 30, 8):
			for seg in [[Vector2(i, -30), Vector2(i + 10, 0)], [Vector2(i + 10, -30), Vector2(i, 0)]]:
				_wicker.append_array(Geometry2D.intersect_polyline_with_polygon(PackedVector2Array(seg), body))
	for seg in _wicker: Puppet.stroke(ci, seg, 2.0, Color(0.43, 0.24, 0.08, 0.45 * mod.a))
	Puppet.fill(ci, PackedVector2Array([Vector2(-18, -30), Vector2(-4, -30), Vector2(-12, -18)]), Color("#ef4b3f"), mod, 2.0)
	# the lid swings up from its back hinge, carrying the handle, top teeth and angry eyes
	ci.draw_set_transform_matrix(m * Transform2D(-open, Vector2(-26, -30)))
	for i in 4:
		var tx = 11.0 + i * 10.0
		Puppet.fill(ci, PackedVector2Array([Vector2(tx - 4, 1), Vector2(tx, 8), Vector2(tx + 4, 1)]), bright, mod, 1.6)
	var handle = Puppet.arc_pts(Vector2(26, -6), 16, PI, TAU, 14)
	Puppet.stroke(ci, handle, 7.0, Color(INK, mod.a)); Puppet.stroke(ci, handle, 3.5, Color(Color("#b97a3d"), mod.a))
	Puppet.shade(ci, Puppet.rrect(0, -10, 52, 12, 6), Vector2(26, -4), 26, Color("#b97a3d"), mod, 3.0)
	Puppet.eye(ci, Vector2(31, -4), 3.6, Vector2(0.8, 0.3), k.closed, mod)
	Puppet.eye(ci, Vector2(41, -4), 3.6, Vector2(0.8, 0.3), k.closed, mod)
	Puppet.brow(ci, Vector2(31, -9), 7, 0.55, mod)
	Puppet.brow(ci, Vector2(41, -9), 7, -0.55, mod)

static func _mouse(ci: CanvasItem, r: Dictionary, e, t: float, k: Dictionary, mod: Color) -> void:
	var rr: float = k.r
	var pounce = e.state == "pounce"
	var f = -1.0 if k.look.x < 0 else 1.0
	var run = sin(k.phase)
	var m = _root(ci, e.pos + Vector2(0, -absf(run) * 1.5), 0.0, k.scl * Vector2(f * (1.25 if pounce else 1.0), 0.85 if pounce else 1.0))
	var tl: float = clampf(r.get("tail", 0.0) * f * 0.1, -6.0, 6.0) + sin(t * 7.0 + e.wob) * 1.5
	var tb = Vector2(-rr * 0.95, -rr * 0.55)
	ci.draw_set_transform_matrix(m * Transform2D((run * 3.0 + tl) * -0.03, tb) * Transform2D(0.0, -tb))
	var tail = PackedVector2Array([tb])
	Puppet.bez(tail, tb, Vector2(-rr * 1.8, -rr * 0.4), Vector2(-rr * 1.55, -rr * 1.6), Vector2(-rr * 2.2, -rr * 1.35))
	_line(ci, tail, INK, 4.5, mod)
	_line(ci, tail, Color("#ffb3c7"), 2, mod)
	ci.draw_set_transform_matrix(m)
	Puppet.fill(ci, Puppet.ell(Vector2(-rr * 0.45 + run * 2, -1), 3.5, 2.4, 0, 0, 10), Color("#ffb3c7") * mod, Color.WHITE, 0)
	Puppet.fill(ci, Puppet.ell(Vector2(rr * 0.45 - run * 2, -1), 3.5, 2.4, 0, 0, 10), Color("#ffb3c7") * mod, Color.WHITE, 0)
	Puppet.shade(ci, Puppet.ell(Vector2(0, -rr * 0.8), rr * 1.15, rr * 0.82, r.get("hit", 0.0), t), Vector2(0, -rr * 0.8), rr * 1.1, Color("#a39aa6"), mod)
	Puppet.hl(ci, Vector2(-rr * 0.3, -rr * 1.25), rr * 0.35, rr * 0.14, -0.3, 0.55, mod)
	var ear: float = r.get("top", 0.0) * 0.05
	for er in [Vector3(rr * 0.05, -rr * 1.55, rr * 0.5), Vector3(rr * 0.7, -rr * 1.45, rr * 0.44)]:
		var c = Vector2(er.x - ear * 0.5, er.y + ear)
		Puppet.fill(ci, Puppet.ell(c, er.z, er.z, 0, 0, 16), Color("#a39aa6"), mod, 2.2)
		Puppet.fill(ci, Puppet.ell(c, er.z * 0.55, er.z * 0.55, 0, 0, 12), Color("#ffb3c7") * mod, Color.WHITE, 0)
	if k.closed > 0.8: ci.draw_line(Vector2(rr * 0.6 - 2.5, -rr * 0.95), Vector2(rr * 0.6 + 2.5, -rr * 0.95), Color(INK, mod.a), 2)
	else:
		ci.draw_circle(Vector2(rr * 0.6, -rr * 0.95), 2.8, Color(INK, mod.a))
		ci.draw_circle(Vector2(rr * 0.6 - 0.8, -rr * 0.95 - 1), 0.9, Color(1, 1, 1, mod.a))
	Puppet.brow(ci, Vector2(rr * 0.58, -rr * 1.2), 6, -0.5, mod)
	Puppet.fill(ci, Puppet.ell(Vector2(rr * 1.12, -rr * 0.72), 3.2, 3.2, 0, 0, 12), Color("#ff7aa0"), mod, 1.6)
	var wk = sin(t * 24.0) * 0.6   # twitchy whiskers
	ci.draw_line(Vector2(rr * 1.0, -rr * 0.66), Vector2(rr * 1.5, -rr * 0.5 + wk), Color(INK, 0.7 * mod.a), 1)
	ci.draw_line(Vector2(rr * 1.0, -rr * 0.72), Vector2(rr * 1.55, -rr * 0.78 - wk), Color(INK, 0.7 * mod.a), 1)
	if pounce: ci.draw_line(Vector2(rr * 0.75, -rr * 0.45), Vector2(rr * 0.95, -rr * 0.45), Color(1, 1, 1, mod.a), 2)

static func _bubbly(ci: CanvasItem, r: Dictionary, e, t: float, k: Dictionary, mod: Color) -> void:
	var rr: float = k.r
	var sh = e.state == "shake"
	var q = clampf(1.0 - e.st / 0.7, 0.0, 1.0) if sh else 0.0
	var rot = sin(t * 60.0) * 0.12 * (0.4 + q) if sh else sin(k.phase) * 0.05
	_root(ci, e.pos + Vector2(0, -absf(sin(k.phase * 2.0)) * 1.5), rot, k.scl)
	var b = PackedVector2Array([Vector2(-rr * 0.8, -rr * 0.3), Vector2(-rr * 0.8, -rr * 1.75)])
	Puppet.quad(b, Vector2(-rr * 0.8, -rr * 1.75), Vector2(-rr * 0.75, -rr * 2.35), Vector2(-rr * 0.3, -rr * 2.55))
	b.append_array(PackedVector2Array([Vector2(-rr * 0.3, -rr * 3.0), Vector2(rr * 0.3, -rr * 3.0), Vector2(rr * 0.3, -rr * 2.55)]))
	Puppet.quad(b, Vector2(rr * 0.3, -rr * 2.55), Vector2(rr * 0.75, -rr * 2.35), Vector2(rr * 0.8, -rr * 1.75))
	b.append(Vector2(rr * 0.8, -rr * 0.3))
	Puppet.quad(b, Vector2(rr * 0.8, -rr * 0.3), Vector2(rr * 0.8, 0), Vector2(rr * 0.5, 0))
	b.append(Vector2(-rr * 0.5, 0))
	Puppet.quad(b, Vector2(-rr * 0.5, 0), Vector2(-rr * 0.8, 0), Vector2(-rr * 0.8, -rr * 0.3))
	b.remove_at(b.size() - 1)
	Puppet.shade(ci, b, Vector2(0, -rr * 1.4), rr * 1.5, Color("#2f6b3a"), mod)
	Puppet.hl(ci, Vector2(-rr * 0.55, -rr * 1.5), rr * 0.1, rr * 0.45, 0.0, 0.45, mod)
	Puppet.shade(ci, Puppet.rrect(-rr * 0.36, -rr * 3.2, rr * 0.72, rr * 0.7, 3), Vector2(0, -rr * 2.85), rr * 0.5, Color("#ffcf5a"), mod, 2)
	var pop = q * 7.0 + maxf(0.0, r.get("top", 0.0)) * 0.06   # the cork creeps out while it shakes
	Puppet.fill(ci, Puppet.rrect(-rr * 0.22, -rr * 3.62 - pop, rr * 0.44, rr * 0.48, 3), Color("#d9a066"), mod, 2)
	Puppet.fill(ci, Puppet.rrect(-rr * 0.62, -rr * 1.5, rr * 1.24, rr * 0.92, 4), Color("#fff4e0"), mod, 2)
	ci.draw_rect(Rect2(-rr * 0.62 + 1.5, -rr * 0.7, rr * 1.24 - 3, 3), Color("#ffcf5a") * mod)
	Puppet.eye(ci, Vector2(-rr * 0.26, -rr * 1.12), 4.2, k.look, k.closed, mod)
	Puppet.eye(ci, Vector2(rr * 0.26, -rr * 1.12), 4.2, k.look, k.closed, mod)
	Puppet.brow(ci, Vector2(-rr * 0.26, -rr * 1.42), 7, 0.5 if sh else -0.3, mod)
	Puppet.brow(ci, Vector2(rr * 0.26, -rr * 1.42), 7, -0.5 if sh else 0.3, mod)
	if sh: Puppet.fill(ci, Puppet.ell(Vector2(0, -rr * 0.88), 3.5, 3, 0, 0, 12), Color("#6b1a2a"), mod, 1.5)
	else: _line(ci, _curve(Vector2(-4, -rr * 0.9), Vector2(1, -rr * 0.8), Vector2(5, -rr * 0.95)), INK, 2, mod)
	if sh:   # fizz escaping round the cork
		for i in 4:
			var y = fmod(t * 30.0 + i * 4.0, 16.0)
			ci.draw_circle(Vector2(sin(t * 7.0 + i * 2.0) * 5.0, -rr * 3.5 - pop - y), 1.5 + (i % 2), Color(0.91, 0.98, 1.0, 0.7 * mod.a * (1.0 - y / 16.0)))
