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

# Shapes and shaded meshes are rebuilt only when they change (most only move by transforms), because building
# them in GDScript every frame cost ~13 ms for 30 veggies on a desktop. Callers must not modify returned arrays.
static var _shapes = {}
static var _meshes = {}

static func _remember(cache: Dictionary, key, value):
	if cache.size() > 2500: cache.clear()   # shapes that change every frame (hit wobble, springs) churn through
	cache[key] = value
	return value

static func ell(c: Vector2, rx: float, ry: float, wob = 0.0, wt = 0.0, n = 28) -> PackedVector2Array:
	var key = null
	if wob == 0.0:
		key = hash([c, rx, ry, n])
		var hit = _shapes.get(key)
		if hit != null: return hit
	var pts = PackedVector2Array()
	for i in n:
		var a = TAU * i / n
		var k = 1.0 + wob * 0.12 * sin(3.0 * a + wt * 26.0)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry) * k)
	if key != null: _remember(_shapes, key, pts)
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

static func arc_pts(c: Vector2, r: float, a0: float, a1: float, n = 12) -> PackedVector2Array:
	var key = hash([c, r, a0, a1, n, "arc"])
	var hit = _shapes.get(key)
	if hit != null: return hit
	var pts = PackedVector2Array()
	arc(pts, c, r, a0, a1, n)
	return _remember(_shapes, key, pts)

static func arc(pts: PackedVector2Array, c: Vector2, r: float, a0: float, a1: float, n = 12) -> void:
	for i in n + 1:
		var a = lerpf(a0, a1, float(i) / n)
		pts.append(c + Vector2(cos(a), sin(a)) * r)

static func rrect(x: float, y: float, w: float, h: float, r: float) -> PackedVector2Array:
	var key = hash([x, y, w, h, r, "rr"])
	var hit = _shapes.get(key)
	if hit != null: return hit
	var pts = _remember(_shapes, key, PackedVector2Array())
	var cs = [Vector2(x + w - r, y + r), Vector2(x + w - r, y + h - r), Vector2(x + r, y + h - r), Vector2(x + r, y + r)]
	for k in 4:
		for i in 5:
			var a = -PI / 2 + (k + i / 4.0) * PI / 2
			pts.append(cs[k] + Vector2(cos(a), sin(a)) * r)
	return pts

static func tint(col: Color, k: float) -> Color:
	if k > 0: return col.lerp(Color.WHITE, k)
	return col.lerp(SHADE, -k)

# Every shape is one triangle mesh: its fill (flat or shaded) plus its ink outline as a ring of triangles with
# a soft 1px fringe for anti-aliasing. A shape seen twice becomes an ArrayMesh kept on the GPU and drawn with
# draw_mesh (about 1 us). Shapes that change every frame (hit wobble, springy stems) are sent as plain triangle
# arrays instead, which make a fresh GPU buffer each call (about 8 us) but are never kept.
static var _gpu = {}
static var _gpu_old = {}

## Shapes are cached relative to their first point, so a part that only slides (a stepping foot, a hopping pea,
## a falling tear) reuses one mesh drawn at an offset instead of building a new one every frame.
static func _norm(pts: PackedVector2Array) -> PackedVector2Array:
	return Transform2D(0.0, -pts[0]) * pts

## Draw `key` at offset `o` if it is known. Returns false when the caller has to build it and call _draw_new.
static func _draw_known(ci: CanvasItem, key: int, o: Vector2, mod: Color) -> bool:
	var am = _gpu.get(key)
	if am == null: am = _gpu_old.get(key)
	if am == null:
		var arr = _meshes.get(key)
		if arr == null: return false
		_meshes.erase(key)
		if arr[2].is_empty(): return true
		var a = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = arr[0]; a[Mesh.ARRAY_COLOR] = arr[1]; a[Mesh.ARRAY_INDEX] = arr[2]
		am = ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
		if _gpu.size() > 1500:
			# the old generation stays referenced: this frame's draw list may still point at its meshes
			_gpu_old = _gpu
			_gpu = {}
		_gpu[key] = am
	ci.draw_mesh(am, null, Transform2D(0.0, o), mod)
	return true

static func _draw_new(ci: CanvasItem, key: int, m: Array, o: Vector2, mod: Color) -> void:
	_remember(_meshes, key, m)
	if m[2].is_empty(): return
	var cols: PackedColorArray = m[1]
	if mod != Color.WHITE:
		cols = cols.duplicate()
		for i in cols.size(): cols[i] *= mod
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), m[2], Transform2D(0.0, o) * m[0], cols)

static func outline(ci: CanvasItem, pts: PackedVector2Array, w: float, mod: Color) -> void:
	var o = pts[0]
	pts = _norm(pts)
	var key = hash([pts, w, "ol"])
	if _draw_known(ci, key, o, mod): return
	var m = [PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
	_ring(m, pts, w, INK, true)
	_draw_new(ci, key, m, o, mod)

static func fill(ci: CanvasItem, pts: PackedVector2Array, col: Color, mod: Color, w = 3.0) -> void:
	var o = pts[0]
	pts = _norm(pts)
	var key = hash([pts, col, w, "fl"])
	if _draw_known(ci, key, o, mod): return
	_draw_new(ci, key, _fill_arrays(pts, col, w), o, mod)

static func _fill_arrays(pts: PackedVector2Array, col: Color, w: float) -> Array:
	var m = [pts.duplicate(), PackedColorArray(), Geometry2D.triangulate_polygon(pts)]
	for i in pts.size(): m[1].append(col)
	if m[2].is_empty():   # not a simple polygon: fan from the middle instead
		var mid = Vector2.ZERO
		for p in pts: mid += p
		m[0].append(mid / pts.size()); m[1].append(col)
		for i in pts.size(): m[2].append_array(PackedInt32Array([pts.size(), i, (i + 1) % pts.size()]))
	if w > 0: _ring(m, pts, w, Color(INK, col.a), true)
	return m

## Append mesh arrays b onto a (indices shifted past a's vertices).
static func _append(a: Array, b: Array) -> void:
	var base = a[0].size()
	a[0].append_array(b[0]); a[1].append_array(b[1])
	for i in b[2]: a[2].append(i + base)

## The art's shaded fill: light from the top-left of a circle of radius r around c (src/art.js sfill),
## built as two rings of vertex colours so the gradient bends like the canvas one.
static func shade(ci: CanvasItem, pts: PackedVector2Array, c: Vector2, r: float, base: Color, mod: Color, w = 3.0) -> void:
	var o = pts[0]
	pts = _norm(pts)
	c -= o
	var key = hash([pts, c, r, base, w, "sh"])
	if _draw_known(ci, key, o, mod): return
	var light = c + Vector2(-r * 0.38, -r * 0.48)
	var hi = tint(base, 0.55)
	var lo = tint(base, -0.42)
	var m = [PackedVector2Array([light]), PackedColorArray([hi]), PackedInt32Array()]
	var n = pts.size()
	for i in n:
		for f in [0.5, 1.0]:
			var p: Vector2 = light.lerp(pts[i], f)
			var t = _radial_t(p, light, r * 0.06, c, r * 1.22)
			m[0].append(p)
			m[1].append(hi.lerp(base, t / 0.45) if t < 0.45 else base.lerp(lo, (t - 0.45) / 0.55))
	for i in n:
		var m0 = 1 + i * 2
		var m1 = 1 + ((i + 1) % n) * 2
		m[2].append_array(PackedInt32Array([0, m0, m1, m0, m0 + 1, m1, m1, m0 + 1, m1 + 1]))
	if w > 0: _ring(m, pts, w, INK, true)
	_draw_new(ci, key, m, o, mod)

## A stroke (mouths, stems, tails; `closed` for rings like the monocle) with soft edges.
static func stroke(ci: CanvasItem, pts: PackedVector2Array, w: float, col: Color, closed = false) -> void:
	var o = pts[0]
	pts = _norm(pts)
	var key = hash([pts, w, col, closed, "st"])
	if _draw_known(ci, key, o, Color.WHITE): return
	var m = [PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
	_ring(m, pts, w, col, closed)
	_draw_new(ci, key, m, o, Color.WHITE)

## Append a band of width w along pts to mesh m: an inner fringe, the solid band and an outer fringe.
static func _ring(m: Array, pts: PackedVector2Array, w: float, col: Color, closed: bool) -> void:
	var n = pts.size()
	if n < 2: return
	var area = 0.0
	for i in n: area += pts[i].cross(pts[(i + 1) % n])
	var side = 1.0 if area >= 0 or not closed else -1.0
	var base = m[0].size()
	var clear = Color(col, 0.0)
	var h = w * 0.5
	var fr = 0.9
	for i in n:
		var p = pts[i]
		var a = pts[(i - 1 + n) % n] if closed or i > 0 else p
		var b = pts[(i + 1) % n] if closed or i < n - 1 else p
		var t1 = (p - a).normalized() if p != a else (b - p).normalized()
		var t2 = (b - p).normalized() if b != p else t1
		var nrm = (t1 + t2).normalized().orthogonal() * side
		if nrm == Vector2.ZERO: nrm = t2.orthogonal() * side
		var miter = 1.0 / maxf(0.5, nrm.dot(t2.orthogonal() * side))
		m[0].append_array(PackedVector2Array([p - nrm * (h + fr) * miter, p - nrm * h * miter, p + nrm * h * miter, p + nrm * (h + fr) * miter]))
		m[1].append_array(PackedColorArray([clear, col, col, clear]))
	var segs = n if closed else n - 1
	for i in segs:
		var j = (i + 1) % n
		for k in 3:
			var a0 = base + i * 4 + k
			var b0 = base + j * 4 + k
			m[2].append_array(PackedInt32Array([a0, a0 + 1, b0, b0, a0 + 1, b0 + 1]))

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
	var key = hash([c, rx, ry, rot, "hl"])
	var pts = _shapes.get(key)
	if pts == null: pts = _remember(_shapes, key, Transform2D(rot, c) * ell(Vector2.ZERO, rx, ry, 0, 0, 16))
	fill(ci, pts, Color(1, 1, 1, a), Color(1, 1, 1, mod.a), 0)

## An eye looking along `look` (unit-ish), `closed` 0 = open .. 1 = shut. The pupil snaps to quarter pixels so
## its cached meshes are reused instead of rebuilt as the gaze drifts.
static func eye(ci: CanvasItem, c: Vector2, r: float, look: Vector2, closed: float, mod: Color) -> void:
	if closed > 0.8:
		var key = hash([c, r, "lid"])
		var lid = _shapes.get(key)
		if lid == null:
			lid = PackedVector2Array([c + Vector2(-r, 0)])
			quad(lid, c + Vector2(-r, 0), c + Vector2(0, r * 0.7), c + Vector2(r, 0))
			_remember(_shapes, key, lid)
		stroke(ci, lid, 2.5, Color(INK, mod.a))
		return
	# white, outline, pupil and glint are one mesh around the eye's centre, one per (size, lid, gaze) step
	var sy = snappedf(1.0 - closed, 0.1)
	var d = Vector2(look.x * r * 0.42, look.y * r * 0.42 * sy).snapped(Vector2(0.25, 0.25))
	var key = hash([r, sy, d, "eye"])
	if _draw_known(ci, key, c, mod): return
	var m = _fill_arrays(ell(Vector2.ZERO, r, r * sy, 0, 0, 20), Color.WHITE, 2.2)
	_append(m, _fill_arrays(ell(d, r * 0.52, r * 0.52 * sy, 0, 0, 16), INK, 0))
	_append(m, _fill_arrays(ell(d + Vector2(-r * 0.18, -r * 0.2 * sy), r * 0.17, r * 0.17 * sy, 0, 0, 10), Color.WHITE, 0))
	_draw_new(ci, key, m, c, mod)

static func x_eye(ci: CanvasItem, c: Vector2, s: float, mod: Color) -> void:
	ci.draw_line(c + Vector2(-s, -s), c + Vector2(s, s), Color(INK, mod.a), 2.6, true)
	ci.draw_line(c + Vector2(s, -s), c + Vector2(-s, s), Color(INK, mod.a), 2.6, true)

static func brow(ci: CanvasItem, c: Vector2, w: float, ang: float, mod: Color) -> void:
	var d = Vector2.from_angle(ang) * w * 0.5
	ci.draw_line(c - d, c + d, Color(INK, mod.a), 3.5, true)

# ------------------------------------------------------------------ Gusto

const BOOT = Color("#3b2a3f")
const LOOK = {
	"gusto": {"coat": Color("#fbf7ff"), "skin": Color("#ffd2b0"), "w": 1.0},
	"rosa": {"coat": Color("#ffd6e6"), "skin": Color("#f5c7a0"), "w": 0.95},
	"brutus": {"coat": Color("#efe6d8"), "skin": Color("#e0a27a"), "w": 1.22},
	"yuki": {"coat": Color("#2b3a67"), "skin": Color("#f2d2b6"), "w": 0.92},
	"nonna": {"coat": Color("#b7a2d9"), "skin": Color("#f0c8a8"), "w": 1.02},
	"coco": {"coat": Color("#fff1e2"), "skin": Color("#d39a72"), "w": 0.97},
	"mei": {"coat": Color("#d8342a"), "skin": Color("#f2d0b0"), "w": 0.95},
	"tex": {"coat": Color("#4a6fa5"), "skin": Color("#e8b48c"), "w": 1.08},
	"fizz": {"coat": Color("#f4f8fb"), "skin": Color("#f0c8a8"), "w": 1.0},
	"pip": {"coat": Color("#ffffff"), "skin": Color("#f7d2b5"), "w": 0.95, "s": 0.84},
}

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
	spring(r, "tail", -r.get("lean", 0.0) * 3.0 + r.get("head_v", 0.0) * 0.006, 150.0, 5.0, dt)   # ponytail, ties, bun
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

## Draw a chef. `weapon` is a Callable(bob, behind) that draws the held weapon; `mod` tints (flash, fade).
static func chef_draw(ci: CanvasItem, r: Dictionary, p, t: float, mod: Color, weapon: Callable) -> void:
	for q in r.get("ghosts", []):
		_ghost(ci, q.pos, q.face, Color(1.0, 0.85, 0.75, q.a * mod.a))
	var id: String = p.ch if LOOK.has(p.ch) else "gusto"
	var L: Dictionary = LOOK[id]
	var o: Dictionary = D.OUTFITS.get(p.outfit, {})   # an outfit recolours the coat and the accent
	var coat: Color = Color(o.coat) if o.get("coat", "") != "" else L.coat
	var ac: String = o.get("accent", "")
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
	var sx = (2.0 - sq) * (1.16 if dash else 1.0) * L.w
	var sy = sq * (0.88 if dash else 1.0) * (1.0 + 0.1 * sin(turn * PI))
	var recoil_off = -Vector2.from_angle(p.aim) * p.recoil * 0.35
	var root = Transform2D(-fsign * PI / 2 * ko, p.pos) * Transform2D(0.0, Vector2.ONE * L.get("s", 1.0), 0.0, Vector2.ZERO)
	var lean: float = r.get("lean", 0.0) * fsign + (0.25 * fsign if dash else 0.0)
	var torso = root.scaled_local(Vector2(fx, 1.0)) * Transform2D(lean, Vector2(recoil_off.x * fsign, recoil_off.y - bob)) * Transform2D(0.0, Vector2(sx, sy), 0.0, Vector2.ZERO)
	var wob: float = r.get("hit", 0.0)
	# feet (planted on the floor, stepping)
	var fa = sin(phase) * 4.5 * mv
	var lift_l = maxf(0.0, sin(phase)) * 3.0 * mv
	var lift_r = maxf(0.0, -sin(phase)) * 3.0 * mv
	ci.draw_set_transform_matrix(root.scaled_local(Vector2(fx, 1.0)))
	fill(ci, ell(Vector2(-6 + fa, -3 - lift_l), 6, 4), BOOT, mod, 2.5)
	fill(ci, ell(Vector2(6 - fa, -3 - lift_r), 6, 4), BOOT, mod, 2.5)
	var aim_up = sin(p.aim) < -0.25
	if aim_up and ko < 0.1: weapon.call(bob, true)
	# body and what is worn on it
	ci.draw_set_transform_matrix(torso)
	shade(ci, ell(Vector2(0, -16), 15, 14, wob, t), Vector2(0, -16), 15, coat, mod)
	match id:
		"brutus":
			shade(ci, rrect(-10, -25, 20, 23, 6), Vector2(0, -14), 14, Color(ac if ac != "" else "#b8363a"), mod, 2.2)
			ci.draw_line(Vector2(-6, -20), Vector2(6, -20), Color(1, 1, 1, 0.35 * mod.a), 1.5, true)
			ci.draw_line(Vector2(-6, -12), Vector2(6, -12), Color(1, 1, 1, 0.35 * mod.a), 1.5, true)
		"nonna":
			shade(ci, rrect(-9, -23, 18, 21, 6), Vector2(0, -13), 13, Color(ac if ac != "" else "#fff8ee"), mod, 2.2)
			for d in [Vector2(-4, -17), Vector2(3, -11), Vector2(-2, -7), Vector2(5, -19)]:
				fill(ci, ell(d, 1.6, 1.6, 0, 0, 8), Color("#ff8a9a"), mod, 0)
		"mei":
			fill(ci, rrect(-8, -29, 16, 4.5, 2), Color(ac if ac != "" else "#ffc23d"), mod, 1.6)
			for y in [-21.0, -14.0]: fill(ci, ell(Vector2(0, y), 2.0, 2.0, 0, 0, 8), Color(ac if ac != "" else "#ffc23d"), mod, 1.2)
		"coco":
			shade(ci, rrect(-7, -21, 14, 18, 5), Vector2(0, -12), 11, Color(ac if ac != "" else "#9a5a36"), mod, 2.2)
			for d in [Vector2(-4, -20), Vector2(0, -19), Vector2(4, -20)]:
				fill(ci, ell(d, 1.6, 2.6, 0, 0, 8), Color("#fff1e2"), mod, 0)
		"pip":
			shade(ci, rrect(-8, -22, 16, 19, 5), Vector2(0, -12), 11, Color(ac if ac != "" else "#6cc456"), mod, 2.2)
			fill(ci, rrect(-4, -13, 8, 5, 1.5), Color(ac if ac != "" else "#6cc456").lightened(0.25), mod, 1.2)
		"fizz":
			ci.draw_line(Vector2(-9, -27), Vector2(-3, -10), Color("#9aa6b3", mod.a), 2.5, true)
			ci.draw_line(Vector2(9, -27), Vector2(3, -10), Color("#9aa6b3", mod.a), 2.5, true)
			var bow = Color(ac if ac != "" else "#3a8ee8")
			fill(ci, PackedVector2Array([Vector2(-7, -28), Vector2(-1, -25.5), Vector2(-7, -23)]), bow, mod, 1.4)
			fill(ci, PackedVector2Array([Vector2(7, -28), Vector2(1, -25.5), Vector2(7, -23)]), bow, mod, 1.4)
			fill(ci, ell(Vector2(0, -25.5), 1.8, 1.8, 0, 0, 8), bow.darkened(0.2), mod, 1.0)
			fill(ci, rrect(3, -19, 6, 6, 1), Color("#e4e9ef"), mod, 1.2)
			ci.draw_line(Vector2(4.5, -19), Vector2(4.5, -22), Color("#ef4b3f", mod.a), 1.5)
			ci.draw_line(Vector2(7, -19), Vector2(7, -21.5), Color("#3a8ee8", mod.a), 1.5)
		"tex":
			for sus_x in [-6.0, 6.0]: ci.draw_line(Vector2(sus_x, -27), Vector2(sus_x * 0.8, -4), Color("#3b2a1f", mod.a), 3.0, true)
		"yuki":
			ci.draw_line(Vector2(-9, -27), Vector2(2, -14), Color(1, 1, 1, mod.a), 3, true)
			ci.draw_line(Vector2(9, -27), Vector2(-2, -16), Color(1, 1, 1, mod.a), 3, true)
			fill(ci, rrect(-15, -14, 30, 4, 2), Color(ac if ac != "" else "#b8363a"), mod, 1.8)
		_:
			for b in [Vector2(-3, -20), Vector2(-3, -13), Vector2(4, -20), Vector2(4, -13)]:
				fill(ci, ell(b, 1.6, 1.6, 0, 0, 8), INK, mod, 0)
	if id == "gusto" or id == "rosa" or id == "tex":
		var scarf = PackedVector2Array([Vector2(-9, -27)])
		quad(scarf, Vector2(-9, -27), Vector2(0, -21), Vector2(9, -27))
		scarf.append_array([Vector2(3, -22), Vector2(0, -17), Vector2(-3, -22)])
		fill(ci, scarf, Color(ac) if ac != "" else (Color("#ff6fa8") if id == "rosa" else Color("#ef4b3f")), mod, 2.2)
	# head on a springy neck
	var neck = Vector2(0, -26)
	var head_dy: float = r.get("head", 0.0) + bob
	var head = torso * Transform2D(lean * 0.4 + wob * 0.15 * sin(t * 30.0), neck + Vector2(0, head_dy * 0.6)) * Transform2D(0.0, -neck)
	ci.draw_set_transform_matrix(head)
	# hair and ties behind the head swing on their own spring
	var tail: float = r.get("tail", 0.0)
	match id:
		"rosa":
			var pv = Vector2(-9, -44)
			ci.draw_set_transform_matrix(head * Transform2D(tail * 0.1, pv) * Transform2D(0.0, -pv))
			shade(ci, Transform2D(0.5, Vector2(-12, -38)) * ell(Vector2.ZERO, 5.5, 9), Vector2(-12, -38), 8, Color("#6b3b23"), mod, 2.2)
			ci.draw_set_transform_matrix(head)
		"nonna":
			shade(ci, ell(Vector2(-4 + tail * 0.03, -49), 6, 6), Vector2(-4, -49), 6, Color("#dcd7e0"), mod, 2.2)
		"fizz":
			for hq in [Vector2(-13 - tail * 0.02, -40), Vector2(13 + tail * 0.02, -40), Vector2(-7, -49), Vector2(7, -49)]:
				shade(ci, ell(hq, 6.5, 6), hq, 6.5, Color("#dcd9e4"), mod, 2.2)
		"mei":
			var mb = Vector2(tail * 0.03, -51)
			for sk in [[Vector2(-10, -6), Vector2(9, 5)], [Vector2(-9, 5), Vector2(10, -6)]]:
				ci.draw_line(mb + sk[0], mb + sk[1], Color(INK, mod.a), 4.0, true)
				ci.draw_line(mb + sk[0], mb + sk[1], Color("#c98a4a", mod.a), 2.0, true)
			shade(ci, ell(mb, 8, 7), mb, 8, Color("#1e1a22"), mod, 2.2)
		"coco":
			var bp = Vector2(tail * 0.04, -52)
			shade(ci, ell(bp, 10, 8.5), bp, 9.5, Color("#3b2418"), mod, 2.2)
			var stem = PackedVector2Array([bp + Vector2(5, -6)])
			quad(stem, bp + Vector2(5, -6), bp + Vector2(7, -11), bp + Vector2(10, -12))
			Puppet.stroke(ci, stem, 1.6, Color("#4e9a3a", mod.a))
			fill(ci, ell(bp + Vector2(5, -6), 3, 3, 0, 0, 10), Color("#e8323a"), mod, 1.5)
		"yuki":
			var w = sin(t * 14.0) * 3.0 * (0.3 + mv) + tail * 0.4
			var tb = Vector2(-12, -40.5)
			for j in 2:   # headband ties flutter, each swung from the knot by its own angle
				ci.draw_set_transform_matrix(head * Transform2D(w * (0.05 if j == 0 else -0.04), tb) * Transform2D(0.0, -tb))
				var tt = PackedVector2Array([Vector2(-12, -41 + j)])
				if j == 0: quad(tt, Vector2(-12, -41), Vector2(-20, -40), Vector2(-25, -36))
				else: quad(tt, Vector2(-12, -40), Vector2(-19, -36), Vector2(-23, -31))
				Puppet.stroke(ci, tt, 5, Color(INK, mod.a))
				Puppet.stroke(ci, tt, 2.6, Color(1, 1, 1, mod.a))
			ci.draw_set_transform_matrix(head)
		"brutus":
			var kb = Vector2(-12, -42)
			ci.draw_set_transform_matrix(head * Transform2D((tail * 0.4 + sin(t * 6.0)) * 0.06, kb) * Transform2D(0.0, -kb))
			fill(ci, PackedVector2Array([kb, Vector2(-20, -44), Vector2(-19, -38)]), Color("#3a2a3f"), mod, 2)
			ci.draw_set_transform_matrix(head)
	shade(ci, ell(Vector2(0, -36), 12.5, 12.5, wob * 0.6, t + 0.3), Vector2(0, -36), 12.5, L.skin, mod)
	# hair / headwear on top
	match id:
		"rosa":
			var hr = PackedVector2Array()
			arc(hr, Vector2(0, -37), 13.2, PI, TAU)
			hr.append(Vector2(11, -38))
			quad(hr, Vector2(11, -38), Vector2(3, -45), Vector2(-5, -40))
			quad(hr, Vector2(-5, -40), Vector2(-10, -38), Vector2(-12.5, -33))
			shade(ci, hr, Vector2(0, -44), 12, Color("#6b3b23"), mod, 2.2)
		"nonna":
			var hr = PackedVector2Array()
			arc(hr, Vector2(0, -37), 13.2, PI * 1.02, PI * 1.98)
			quad(hr, hr[hr.size() - 1], Vector2(4, -45), Vector2(-2, -44))
			quad(hr, Vector2(-2, -44), Vector2(-8, -44), Vector2(-13, -38))
			shade(ci, hr, Vector2(0, -44), 12, Color("#e4e0e8"), mod, 2.2)
		"yuki":
			var hr = PackedVector2Array([Vector2(-13, -37), Vector2(-12, -46), Vector2(-7, -44), Vector2(-4, -51), Vector2(1, -46), Vector2(5, -52), Vector2(8, -46), Vector2(13, -47), Vector2(12.8, -37)])
			quad(hr, Vector2(12.8, -37), Vector2(0, -44), Vector2(-13, -37))
			hr.remove_at(hr.size() - 1)
			shade(ci, hr, Vector2(0, -46), 12, Color("#262033"), mod, 2.2)
			fill(ci, rrect(-13.5, -45, 27, 5, 2), Color.WHITE, mod, 2)
		"mei":
			var mh = PackedVector2Array()
			arc(mh, Vector2(0, -37), 13.2, PI * 1.0, PI * 2.0)
			mh.append(Vector2(12.8, -34)); mh.append(Vector2(10.5, -42)); mh.append(Vector2(-10.5, -42)); mh.append(Vector2(-12.8, -34))
			shade(ci, mh, Vector2(0, -44), 12, Color("#1e1a22"), mod, 2.2)
		"pip":
			var ph = PackedVector2Array()
			arc(ph, Vector2(0, -37), 13.2, PI * 1.02, PI * 1.98)
			ph.append(Vector2(6, -43)); ph.append(Vector2(2, -40)); ph.append(Vector2(-2, -43)); ph.append(Vector2(-7, -40))
			shade(ci, ph, Vector2(0, -44), 12, Color("#e8742a"), mod, 2.2)
		"fizz":
			fill(ci, rrect(-13, -47.5, 26, 3.5, 1.5), Color("#3a3440"), mod, 1.4)
			for gx in [-5.5, 5.5]:
				fill(ci, ell(Vector2(gx, -47), 4.6, 4.2, 0, 0, 14), Color("#7fd8ff"), mod, 2.0)
				Puppet.fill(ci, ell(Vector2(gx - 1.4, -48.4), 1.3, 1.0, 0, 0, 8), Color(1, 1, 1, 0.8 * mod.a), Color.WHITE, 0)
		"tex":
			var th = PackedVector2Array()
			arc(th, Vector2(0, -37), 13.2, PI * 1.02, PI * 1.98)
			shade(ci, th, Vector2(0, -44), 12, Color("#6b3b23"), mod, 2.2)
			for burn_x in [-12.5, 10.0]: fill(ci, rrect(burn_x, -41, 2.5, 8, 1), Color("#6b3b23"), mod, 1.2)
		"coco":
			var hr = PackedVector2Array()
			arc(hr, Vector2(0, -37), 13.2, PI * 1.02, PI * 1.98)
			quad(hr, hr[hr.size() - 1], Vector2(6, -43), Vector2(-1, -42))
			quad(hr, Vector2(-1, -42), Vector2(-9, -41), Vector2(-13, -35))
			shade(ci, hr, Vector2(0, -44), 12, Color("#3b2418"), mod, 2.2)
			fill(ci, rrect(-7, -50, 14, 4, 2), Color("#ff8fb8"), mod, 1.8)   # a pink ribbon under the bun
		"brutus":
			var hr = PackedVector2Array()
			arc(hr, Vector2(0, -37), 13.2, PI * 1.02, PI * 1.98)
			shade(ci, hr, Vector2(0, -44), 12, Color("#3a2a3f"), mod, 2.2)
	Puppet.fill(ci, ell(Vector2(-7.5, -32), 3.2, 2.2, 0, 0, 12), Color(1, 0.43, 0.43, 0.45 * mod.a), Color.WHITE, 0)
	Puppet.fill(ci, ell(Vector2(8.5, -32), 3.2, 2.2, 0, 0, 12), Color(1, 0.43, 0.43, 0.45 * mod.a), Color.WHITE, 0)
	var look = Vector2(cos(p.aim) * fsign, sin(p.aim))
	var closed = 0.0
	if ko > 0.5:
		x_eye(ci, Vector2(-4, -38), 3, mod); x_eye(ci, Vector2(5.5, -38), 3, mod)
	else:
		var bt: float = r.get("blink", 1.0)
		closed = clampf(1.0 - absf(bt + 0.07) / 0.07, 0.0, 1.0) if bt < 0 else 0.0
		closed = maxf(closed, 0.9 if r.get("squint", 0.0) > 0 else (0.35 if p.muzzle_t > 0 else 0.0))
		var er = 3.4 if id == "yuki" else 4.0
		eye(ci, Vector2(-4, -38.5), er, look, closed, mod)
		eye(ci, Vector2(5.5, -38.5), er, look, closed, mod)
	if id == "rosa" and ko <= 0.5 and closed < 0.8:
		ci.draw_line(Vector2(-7.5, -41), Vector2(-9.5, -43), Color(INK, mod.a), 1.8, true)
		ci.draw_line(Vector2(9, -41), Vector2(11, -43), Color(INK, mod.a), 1.8, true)
	if id == "brutus":
		brow(ci, Vector2(-4, -43.5), 8, 0.3, mod); brow(ci, Vector2(5.5, -43.5), 8, -0.3, mod)
	if id == "yuki":
		brow(ci, Vector2(-4, -43), 6, 0.1, mod); brow(ci, Vector2(5.5, -43), 6, -0.1, mod)
	if id == "nonna":
		Puppet.stroke(ci, Puppet.ell(Vector2(-4, -38.5), 5.3, 5.3, 0, 0, 20), 1.8, Color("#5c4033", mod.a), true)
		Puppet.stroke(ci, Puppet.ell(Vector2(5.5, -38.5), 5.3, 5.3, 0, 0, 20), 1.8, Color("#5c4033", mod.a), true)
		ci.draw_line(Vector2(1.3, -38.5), Vector2(0.2, -38.5), Color("#5c4033", mod.a), 1.8)
	if id == "pip":
		for fk in [Vector2(-9, -33), Vector2(-7, -31.5), Vector2(8.5, -33), Vector2(10.5, -31.5)]: Puppet.fill(ci, ell(fk, 0.8, 0.8, 0, 0, 6), Color("#c8743a", mod.a), Color.WHITE, 0)
	var nr = 3.5 if id == "brutus" else 3.0
	fill(ci, ell(Vector2(1.5 + look.x * 1.2, -33.5), nr, nr, 0, 0, 14), Color("#f0b898") if id == "yuki" else (Color("#e8a07a") if id == "coco" else Color("#ffb08a")), mod, 2)
	# mouth, mustache and beard; facial hair bounces on its own spring
	var mp = Vector2(1.5, -30)
	var ms: float = r.get("stache", 0.0)
	ci.draw_set_transform_matrix(head * Transform2D(ms * 0.04, mp) * Transform2D(0.0, Vector2(1.0 + ms * 0.03, 1.0 - ms * 0.02), 0.0, Vector2.ZERO) * Transform2D(0.0, -mp))
	match id:
		"gusto":
			var st = PackedVector2Array([Vector2(1.5, -31)])
			bez(st, Vector2(1.5, -31), Vector2(-3, -34), Vector2(-10, -31), Vector2(-12, -26.5))
			bez(st, Vector2(-12, -26.5), Vector2(-7, -28.5), Vector2(-3, -28), Vector2(1.5, -29.5))
			bez(st, Vector2(1.5, -29.5), Vector2(6, -28), Vector2(10, -28.5), Vector2(15, -26.5))
			bez(st, Vector2(15, -26.5), Vector2(13, -31), Vector2(6, -34), Vector2(1.5, -31))
			st.remove_at(st.size() - 1)
			fill(ci, st, Color("#6b3b23"), mod, 2)
		"brutus":
			var bd = PackedVector2Array([Vector2(-12, -33)])
			quad(bd, Vector2(-12, -33), Vector2(-12, -20), Vector2(0.5, -19))
			quad(bd, Vector2(0.5, -19), Vector2(13, -20), Vector2(12.5, -33))
			quad(bd, Vector2(12.5, -33), Vector2(6, -29), Vector2(0.5, -29.5))
			quad(bd, Vector2(0.5, -29.5), Vector2(-5, -29), Vector2(-12, -33))
			bd.remove_at(bd.size() - 1)
			shade(ci, bd, Vector2(0, -26), 10, Color("#2a1a1a"), mod, 2)
			fill(ci, rrect(-2.5, -28, 7, 3, 1.2), Color.WHITE, mod, 1.2)
		_:
			var sm = PackedVector2Array()
			arc(sm, Vector2(1, -30.5), 3.6 if id == "nonna" else 3.0, 0.25, PI - 0.25, 8)
			Puppet.stroke(ci, sm, 2, Color(INK, mod.a))
			if id == "rosa": Puppet.fill(ci, ell(Vector2(1, -28.3), 2, 1.1, 0, 0, 10), Color("#e8325a", mod.a), Color.WHITE, 0)
			if id == "tex": ci.draw_line(Vector2(4, -30), Vector2(11, -27.5), Color("#e0b070", mod.a), 1.6, true)
	# hats flop on their own spring and fly off when the chef goes down
	if id == "gusto" or id == "rosa" or id == "tex" or id == "pip":
		var hp = Vector2(0, -52 if id == "rosa" else -49)
		var hat_rot: float = r.get("hat", 0.0) * 0.08 + ko * 0.9 * fsign
		var hat_off = Vector2(ko * 16.0 * fsign, r.get("hat_y", 0.0) * 0.05 - ko * 6.0)
		ci.draw_set_transform_matrix(head * Transform2D(hat_rot, hp + hat_off) * Transform2D(0.0, Vector2(1.0, 1.0 + r.get("hat_y_v", 0.0) * 0.0006), 0.0, Vector2.ZERO) * Transform2D(0.0, -hp))
		var hat = PackedVector2Array()
		if id == "gusto":
			hat.append(Vector2(-10, -49))
			bez(hat, Vector2(-10, -49), Vector2(-21, -55), Vector2(-17, -72), Vector2(-6, -67))
			bez(hat, Vector2(-6, -67), Vector2(-4, -77), Vector2(9, -77), Vector2(8, -67))
			bez(hat, Vector2(8, -67), Vector2(19, -71), Vector2(21, -55), Vector2(10, -49))
			shade(ci, hat, Vector2(0, -62), 16, Color.WHITE, mod, 2.5)
			shade(ci, rrect(-10.5, -52, 21, 7, 2.5), Vector2(0, -48.5), 11, Color("#f4eefa"), mod, 2.5)
		elif id == "pip":
			hat.append(Vector2(-9, -49))
			bez(hat, Vector2(-9, -49), Vector2(-17, -60), Vector2(-12, -84), Vector2(3, -82))
			bez(hat, Vector2(3, -82), Vector2(15, -80), Vector2(16, -60), Vector2(9, -49))
			shade(ci, hat, Vector2(0, -66), 17, Color.WHITE, mod, 2.5)
			shade(ci, rrect(-9.5, -52, 19, 6, 2.5), Vector2(0, -49), 10, Color("#f4eefa"), mod, 2.5)
		elif id == "tex":
			shade(ci, rrect(-9.5, -64, 19, 17, 6), Vector2(-2, -60), 12, Color("#7a4a2a"), mod, 2.5)
			fill(ci, rrect(-9.5, -52.5, 19, 3.5, 1.5), Color("#3b2418"), mod, 1.6)
			shade(ci, ell(Vector2(0, -48), 21, 5), Vector2(-4, -49), 18, Color("#8a5632"), mod, 2.5)
		else:
			hat.append(Vector2(-8, -52))
			bez(hat, Vector2(-8, -52), Vector2(-15, -56), Vector2(-10, -66), Vector2(-2, -62))
			bez(hat, Vector2(-2, -62), Vector2(1, -68), Vector2(10, -66), Vector2(8, -60))
			bez(hat, Vector2(8, -60), Vector2(14, -60), Vector2(13, -53), Vector2(8, -52))
			shade(ci, hat, Vector2(0, -58), 12, Color.WHITE, mod, 2.4)
			shade(ci, rrect(-9, -54, 18, 5, 2), Vector2(0, -51.5), 9, Color(ac if ac != "" else "#ff6fa8"), mod, 2.2)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if not aim_up and ko < 0.1: weapon.call(bob, false)

static func _ghost(ci: CanvasItem, pos: Vector2, face: float, col: Color) -> void:
	ci.draw_set_transform(pos, 0, Vector2(signf(face) if face != 0 else 1.0, 1.0))
	Puppet.fill(ci, ell(Vector2(0, -16), 15, 14, 0, 0, 18), col, Color.WHITE, 0)
	Puppet.fill(ci, ell(Vector2(0, -36), 12.5, 12.5, 0, 0, 18), col, Color.WHITE, 0)
	Puppet.fill(ci, ell(Vector2(0, -60), 12, 10, 0, 0, 18), col, Color.WHITE, 0)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
