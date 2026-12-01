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
static func eye(ci: CanvasItem, c: Vector2, r: float, look: Vector2, closed: float, mod: Color, ow = 2.2) -> void:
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
	var key = hash([r, sy, d, ow, "eye"])
	if _draw_known(ci, key, c, mod): return
	var m = _fill_arrays(ell(Vector2.ZERO, r, r * sy, 0, 0, 20), Color.WHITE, ow)
	_append(m, _fill_arrays(ell(d, r * 0.52, r * 0.52 * sy, 0, 0, 16), INK, 0))
	_append(m, _fill_arrays(ell(d + Vector2(-r * 0.18, -r * 0.2 * sy), r * 0.17, r * 0.17 * sy, 0, 0, 10), Color.WHITE, 0))
	_draw_new(ci, key, m, c, mod)

## A chibi bean eye: a dark oval with a glint, looking along `look`; shuts to a lid line.
static func bean(ci: CanvasItem, c: Vector2, rx: float, ry: float, look: Vector2, closed: float, mod: Color, sparkle = false) -> void:
	if closed > 0.8:
		var lid = PackedVector2Array([c + Vector2(-rx - 0.8, 0)])
		quad(lid, c + Vector2(-rx - 0.8, 0), c + Vector2(0, ry * 0.6), c + Vector2(rx + 0.8, 0))
		stroke(ci, lid, 2.0, Color(INK, mod.a))
		return
	var o = (look * Vector2(0.9, 0.6)).snapped(Vector2(0.25, 0.25))
	var h = snappedf(ry * (1.0 - closed * 0.7), 0.1)
	fill(ci, ell(c + o, rx, h, 0, 0, 14), INK, mod, 0)
	fill(ci, ell(c + o + Vector2(-rx * 0.3, -h * 0.4), rx * 0.42, minf(rx * 0.42, h * 0.45), 0, 0, 10), Color.WHITE, mod, 0)
	if sparkle: fill(ci, ell(c + o + Vector2(rx * 0.35, h * 0.4), rx * 0.22, rx * 0.22, 0, 0, 8), Color.WHITE, mod, 0)

static func x_eye(ci: CanvasItem, c: Vector2, s: float, mod: Color) -> void:
	ci.draw_line(c + Vector2(-s, -s), c + Vector2(s, s), Color(INK, mod.a), 2.6, true)
	ci.draw_line(c + Vector2(s, -s), c + Vector2(-s, s), Color(INK, mod.a), 2.6, true)

static func brow(ci: CanvasItem, c: Vector2, w: float, ang: float, mod: Color) -> void:
	var d = Vector2.from_angle(ang) * w * 0.5
	ci.draw_line(c - d, c + d, Color(INK, mod.a), 3.5, true)

# ------------------------------------------------------------------ chefs

const BOOT = Color("#3b2a3f")
## Each chef's build, so every one has its own silhouette. Body art is drawn with the feet at (0, 0) facing
## right; head art around a standard head (radius 12.5 at the origin) placed at `head` and scaled to radius
## `hr`. sh = front shoulder, alen = hanging arm length, arm = sleeve width, hand = weapon grip height,
## hip = where the legs start, s = scale of the whole chef; bob / roll / hunch shape the walk.
const LOOK = {
	"gusto": {"coat": Color("#fbf7ff"), "skin": Color("#ffd2b0"), "w": 1.0, "head": Vector2(0, -40), "hr": 12.5, "sh": Vector2(10, -27), "alen": 11.0, "arm": 5.0, "hand": 17.0,
		"hip": -6.0, "pants": Color("#3b2a3f"), "leg": 5.0, "boot": BOOT, "foot": Vector2(6, 4)},
	"rosa": {"coat": Color("#ffd6e6"), "skin": Color("#f5c7a0"), "w": 0.95, "head": Vector2(0, -40), "hr": 12.5, "sh": Vector2(7, -27), "alen": 11.0, "arm": 4.0, "hand": 18.0,
		"hip": -8.0, "pants": Color("#fff6fa"), "leg": 3.5, "boot": Color("#d8325a"), "foot": Vector2(5, 3.2), "bob": 1.6},
	"brutus": {"coat": Color("#46404f"), "skin": Color("#e0a27a"), "w": 1.0, "head": Vector2(0, -46), "hr": 11.0, "sh": Vector2(17, -35), "alen": 14.0, "arm": 8.0, "hand": 24.0,
		"hip": -9.0, "pants": Color("#3a3440"), "leg": 7.5, "boot": Color("#2a1d22"), "foot": Vector2(8, 5), "bob": 0.6, "roll": 0.04, "bare": true},
	"yuki": {"coat": Color("#2b3a67"), "skin": Color("#f2d2b6"), "w": 0.92, "head": Vector2(0, -43), "hr": 12.0, "sh": Vector2(9, -30), "alen": 12.0, "arm": 4.5, "hand": 20.0,
		"hip": -3.0, "pants": Color("#1c2440"), "leg": 4.0, "boot": Color("#f4f4f4"), "foot": Vector2(5, 3), "hunch": 0.07},
	"nonna": {"coat": Color("#b7a2d9"), "skin": Color("#f0c8a8"), "w": 1.02, "head": Vector2(3, -35), "hr": 12.0, "sh": Vector2(10, -23), "alen": 10.0, "arm": 4.5, "hand": 13.0,
		"hip": -2.0, "pants": BOOT, "leg": 4.0, "boot": BOOT, "foot": Vector2(5, 3), "roll": 0.09, "hunch": 0.1, "bob": 0.7},
	"coco": {"coat": Color("#fff1e2"), "skin": Color("#d39a72"), "w": 0.97, "head": Vector2(0, -40), "hr": 12.5, "sh": Vector2(9, -27), "alen": 11.0, "arm": 4.5, "hand": 17.0,
		"hip": -5.0, "pants": Color("#5a3a2a"), "leg": 5.0, "boot": Color("#3b2418"), "foot": Vector2(6, 4)},
	"mei": {"coat": Color("#d8342a"), "skin": Color("#f2d0b0"), "w": 0.95, "head": Vector2(0, -41), "hr": 12.5, "sh": Vector2(9, -28), "alen": 11.0, "arm": 4.5, "hand": 18.0,
		"hip": -8.0, "pants": Color("#1e1a22"), "leg": 5.0, "boot": Color("#1e1a22"), "foot": Vector2(6, 3.5), "bob": 1.2},
	"tex": {"coat": Color("#4a6fa5"), "skin": Color("#e8b48c"), "w": 1.0, "head": Vector2(0, -50), "hr": 12.0, "sh": Vector2(10, -35), "alen": 13.0, "arm": 4.5, "hand": 24.0,
		"hip": -17.0, "pants": Color("#3d5a8a"), "leg": 5.5, "boot": Color("#7a4a2a"), "foot": Vector2(7, 4), "roll": 0.05, "bob": 0.8},
	"fizz": {"coat": Color("#f4f8fb"), "skin": Color("#f0c8a8"), "w": 1.0, "head": Vector2(0, -46), "hr": 12.5, "sh": Vector2(9, -31), "alen": 13.0, "arm": 4.0, "hand": 21.0,
		"hip": -6.0, "pants": Color("#3a3440"), "leg": 3.5, "boot": Color("#2a1d22"), "foot": Vector2(6, 3.5), "hunch": 0.05},
	"pip": {"coat": Color("#ffffff"), "skin": Color("#f7d2b5"), "w": 0.95, "s": 0.84, "head": Vector2(0, -38), "hr": 14.0, "sh": Vector2(7, -22), "alen": 10.0, "arm": 4.0, "hand": 13.0,
		"hip": -4.0, "pants": Color("#5a4a6a"), "leg": 4.5, "boot": Color("#7a4a2a"), "foot": Vector2(6, 4), "bob": 1.8},
}

## Where a chef's held weapon sits, from its feet (also used by entity_view and the menu pictures).
static func grip(p, bob: float) -> Vector2:
	var L: Dictionary = LOOK.get(p.ch, LOOK.gusto)
	var f = 1.0 if p.facing >= 0 else -1.0
	var px = px_rig(p.ch)
	if not px.is_empty():   # pixel chef: the front fist, pushed a pixel toward the aim
		var h: Vector2 = px.lay.arm_front + px.lay.hand + _reach(p, f)
		return _snap(p.pos) - p.pos + Vector2(f * h.x, h.y) * PX + Vector2(0, -bob) + Vector2(3.0 - p.recoil, 0).rotated(p.aim)
	return Vector2(f * 6.0, -L.hand - bob) * L.get("s", 1.0) + Vector2(6.0 - p.recoil, 0).rotated(p.aim)

## Advance a chef's rig one frame. Emits step dust through g.add_part.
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
		g.add_part({"pos": p.pos + Vector2(side * 6, 0), "vel": Vector2(-v.x * 0.15 + g.rng.randf_range(-20, 20), g.rng.randf_range(-25, -5)), "type": "puff", "size": g.rng.randf_range(3, 5) * (1.6 if p.ch == "brutus" else 1.0), "life": 0.35, "col": Color(g.theme.dust, 0.55)})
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
	spring(r, "tail", -r.get("lean", 0.0) * 3.0 + r.get("head_v", 0.0) * 0.006, 150.0, 5.0, dt)   # ponytails, pigtails, coat tails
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

# Static chef art, built once (key -> polygon). Body shapes are in body space, hair and hats in head space.
static var _art = {}

static func art(key: String) -> PackedVector2Array:
	var hit = _art.get(key)
	if hit != null: return hit
	var b = PackedVector2Array()
	match key:
		"body_gusto":   # a proud round belly
			b.append(Vector2(-11, -31)); quad(b, Vector2(-11, -31), Vector2(0, -36), Vector2(11, -31))
			bez(b, Vector2(11, -31), Vector2(19, -28), Vector2(23, -13), Vector2(14, -4))
			quad(b, Vector2(14, -4), Vector2(0, 0), Vector2(-13, -4))
			bez(b, Vector2(-13, -4), Vector2(-18, -12), Vector2(-17, -27), Vector2(-11, -31))
		"body_rosa":   # bodice and a flared, scalloped skirt
			b.append(Vector2(-8, -30)); quad(b, Vector2(-8, -30), Vector2(0, -33), Vector2(8, -30))
			quad(b, Vector2(8, -30), Vector2(9, -23), Vector2(6, -19))
			bez(b, Vector2(6, -19), Vector2(10, -16), Vector2(15, -11), Vector2(16, -7))
			for cx in [12.0, 4.0, -4.0, -12.0]:
				for i in range(1, 7): b.append(Vector2(cx, -7) + Vector2.from_angle(PI * i / 6.0) * 4.0)
			bez(b, Vector2(-16, -7), Vector2(-15, -11), Vector2(-10, -16), Vector2(-6, -19))
			quad(b, Vector2(-6, -19), Vector2(-9, -23), Vector2(-8, -30))
		"body_brutus":   # all shoulders
			b.append(Vector2(-14, -41)); quad(b, Vector2(-14, -41), Vector2(0, -45), Vector2(14, -41))
			bez(b, Vector2(14, -41), Vector2(24, -41), Vector2(24, -28), Vector2(16, -26))
			quad(b, Vector2(16, -26), Vector2(15, -16), Vector2(12, -9))
			quad(b, Vector2(12, -9), Vector2(0, -6), Vector2(-12, -9))
			quad(b, Vector2(-12, -9), Vector2(-15, -16), Vector2(-16, -26))
			bez(b, Vector2(-16, -26), Vector2(-24, -28), Vector2(-24, -41), Vector2(-14, -41))
		"apron_brutus":
			b.append(Vector2(-9, -31)); b.append(Vector2(9, -31)); quad(b, Vector2(9, -31), Vector2(12, -18), Vector2(12, -7))
			quad(b, Vector2(12, -7), Vector2(0, -3), Vector2(-12, -7)); quad(b, Vector2(-12, -7), Vector2(-12, -18), Vector2(-9, -31))
		"body_yuki":   # gi top over a wide hakama
			b.append(Vector2(-9, -33)); quad(b, Vector2(-9, -33), Vector2(0, -36), Vector2(9, -33))
			quad(b, Vector2(9, -33), Vector2(12, -27), Vector2(10, -20)); quad(b, Vector2(10, -20), Vector2(0, -18), Vector2(-10, -20))
			quad(b, Vector2(-10, -20), Vector2(-12, -27), Vector2(-9, -33))
		"hakama":
			b.append_array([Vector2(-10, -22), Vector2(10, -22), Vector2(14, -1), Vector2(1.5, -1), Vector2(0, -8), Vector2(-1.5, -1), Vector2(-14, -1), Vector2(-10, -22)])
		"body_nonna":   # short, round, long skirt
			b.append(Vector2(-10, -27)); quad(b, Vector2(-10, -27), Vector2(0, -31), Vector2(10, -27))
			bez(b, Vector2(10, -27), Vector2(17, -24), Vector2(20, -10), Vector2(15, -1))
			quad(b, Vector2(15, -1), Vector2(0, 1), Vector2(-15, -1))
			bez(b, Vector2(-15, -1), Vector2(-19, -10), Vector2(-16, -24), Vector2(-10, -27))
		"shawl":
			b.append(Vector2(-15, -24)); quad(b, Vector2(-15, -24), Vector2(0, -33), Vector2(15, -24))
			quad(b, Vector2(15, -24), Vector2(11, -18), Vector2(4, -13)); quad(b, Vector2(4, -13), Vector2(-6, -17), Vector2(-15, -24))
		"body_coco":
			b.append(Vector2(-10, -30)); quad(b, Vector2(-10, -30), Vector2(0, -34), Vector2(10, -30))
			bez(b, Vector2(10, -30), Vector2(15, -27), Vector2(16, -14), Vector2(12, -5))
			quad(b, Vector2(12, -5), Vector2(0, -2), Vector2(-12, -5))
			bez(b, Vector2(-12, -5), Vector2(-16, -14), Vector2(-15, -27), Vector2(-10, -30))
		"apron_coco":
			b.append(Vector2(-8, -24)); b.append(Vector2(10, -24)); quad(b, Vector2(10, -24), Vector2(12, -14), Vector2(11, -5))
			quad(b, Vector2(11, -5), Vector2(1, -2), Vector2(-9, -5)); quad(b, Vector2(-9, -5), Vector2(-10, -14), Vector2(-8, -24))
		"body_mei":   # mandarin jacket
			b.append(Vector2(-10, -31)); quad(b, Vector2(-10, -31), Vector2(0, -35), Vector2(10, -31))
			quad(b, Vector2(10, -31), Vector2(14, -22), Vector2(13, -8)); quad(b, Vector2(13, -8), Vector2(0, -6), Vector2(-13, -8))
			quad(b, Vector2(-13, -8), Vector2(-14, -22), Vector2(-10, -31))
		"body_tex":   # tall and lean
			b.append(Vector2(-11, -38)); quad(b, Vector2(-11, -38), Vector2(0, -42), Vector2(11, -38))
			quad(b, Vector2(11, -38), Vector2(13, -29), Vector2(11, -17)); quad(b, Vector2(11, -17), Vector2(0, -15), Vector2(-11, -17))
			quad(b, Vector2(-11, -17), Vector2(-13, -29), Vector2(-11, -38))
		"vest_back":
			b.append_array([Vector2(-11, -37), Vector2(-3, -35), Vector2(-4, -18), Vector2(-11.5, -18), Vector2(-11, -37)])
		"vest_front":
			b.append_array([Vector2(4, -35), Vector2(11, -37), Vector2(11.5, -18), Vector2(5, -18), Vector2(4, -35)])
		"body_fizz":   # a lab coat down to his shins
			b.append(Vector2(-10, -35)); quad(b, Vector2(-10, -35), Vector2(0, -39), Vector2(10, -35))
			quad(b, Vector2(10, -35), Vector2(13, -26), Vector2(13, -18)); quad(b, Vector2(13, -18), Vector2(15, -10), Vector2(15, -5))
			quad(b, Vector2(15, -5), Vector2(2, -3), Vector2(-11, -5)); quad(b, Vector2(-11, -5), Vector2(-14, -20), Vector2(-10, -35))
		"coattail":
			b.append_array([Vector2(-9, -24), Vector2(-18, -5), Vector2(-7, -5), Vector2(-9, -24)])
		"body_pip":
			b.append(Vector2(-8, -25)); quad(b, Vector2(-8, -25), Vector2(0, -28), Vector2(8, -25))
			quad(b, Vector2(8, -25), Vector2(11, -16), Vector2(9, -6)); quad(b, Vector2(9, -6), Vector2(0, -4), Vector2(-9, -6))
			quad(b, Vector2(-9, -6), Vector2(-11, -16), Vector2(-8, -25))
		"apron_pip":   # hand-me-down: far too long
			b.append(Vector2(-6, -21)); b.append(Vector2(8, -21)); quad(b, Vector2(8, -21), Vector2(11, -10), Vector2(11, 1))
			quad(b, Vector2(11, 1), Vector2(1, 3), Vector2(-9, 1)); quad(b, Vector2(-9, 1), Vector2(-9, -10), Vector2(-6, -21))
		# ---- head space (standard head: radius 12.5 at the origin)
		"head_brutus":   # square jaw
			b.append(Vector2(-11, -6)); quad(b, Vector2(-11, -6), Vector2(-10, -13), Vector2(0, -13.5)); quad(b, Vector2(0, -13.5), Vector2(11, -13), Vector2(12, -5))
			quad(b, Vector2(12, -5), Vector2(14, 8), Vector2(9, 12)); quad(b, Vector2(9, 12), Vector2(0, 15), Vector2(-9, 12)); quad(b, Vector2(-9, 12), Vector2(-13, 6), Vector2(-11, -6))
		"beard_brutus":
			b.append(Vector2(-12, 2)); quad(b, Vector2(-12, 2), Vector2(-12, 16), Vector2(0.5, 17)); quad(b, Vector2(0.5, 17), Vector2(14, 16), Vector2(13, 1))
			quad(b, Vector2(13, 1), Vector2(6, 7), Vector2(0.5, 6.5)); quad(b, Vector2(0.5, 6.5), Vector2(-5, 7), Vector2(-12, 2))
		"hair_rosa":
			arc(b, Vector2(0, -1), 13.2, PI, TAU); b.append(Vector2(11, -2))
			quad(b, Vector2(11, -2), Vector2(3, -9), Vector2(-5, -4)); quad(b, Vector2(-5, -4), Vector2(-10, -2), Vector2(-12.5, 3)); b.append(Vector2(-13.2, -1))
		"pigtail":   # hangs from (0, 0)
			b.append(Vector2(0, 0)); bez(b, Vector2(0, 0), Vector2(-6, 2), Vector2(-8, 12), Vector2(-3, 17))
			bez(b, Vector2(-3, 17), Vector2(0, 19), Vector2(6, 12), Vector2(3, 6)); quad(b, Vector2(3, 6), Vector2(3, 2), Vector2(0, 0))
		"ponytail":   # Yuki's, hangs from (0, 0)
			b.append(Vector2(0, 0)); bez(b, Vector2(0, 0), Vector2(-12, -4), Vector2(-20, 10), Vector2(-16, 30))
			bez(b, Vector2(-16, 30), Vector2(-12, 22), Vector2(-9, 12), Vector2(-2, 6)); quad(b, Vector2(-2, 6), Vector2(2, 4), Vector2(0, 0))
		"hair_yuki":
			b.append_array([Vector2(-13, -1), Vector2(-12, -10), Vector2(-7, -8), Vector2(-4, -15), Vector2(1, -10), Vector2(5, -16), Vector2(8, -10), Vector2(13, -11), Vector2(12.8, -1)])
			quad(b, Vector2(12.8, -1), Vector2(0, -8), Vector2(-13, -1))
		"hair_nonna":
			arc(b, Vector2(0, -1), 13.2, PI * 1.02, PI * 1.98); quad(b, b[b.size() - 1], Vector2(4, -9), Vector2(-2, -8)); quad(b, Vector2(-2, -8), Vector2(-8, -8), Vector2(-13, -2))
		"afro":   # Coco's puff: a ring of bumps
			for i in 15:
				var a0 = TAU * i / 15.0
				var a1 = TAU * (i + 1) / 15.0
				var c0 = Vector2(0, -6) + Vector2(cos(a0) * 18.0, sin(a0) * 16.0)
				var c1 = Vector2(0, -6) + Vector2(cos(a1) * 18.0, sin(a1) * 16.0)
				quad(b, c0, (c0 + c1) * 0.5 + ((c0 + c1) * 0.5 - Vector2(0, -6)).normalized() * 4.5, c1, 4)
		"hair_coco":
			arc(b, Vector2(0, -1), 13.2, PI * 1.02, PI * 1.98); quad(b, b[b.size() - 1], Vector2(6, -7), Vector2(-1, -6)); quad(b, Vector2(-1, -6), Vector2(-9, -5), Vector2(-13, 1))
		"hair_mei":
			arc(b, Vector2(0, -1), 13.2, PI, TAU); b.append_array([Vector2(12.8, 2), Vector2(10.5, -6), Vector2(-10.5, -6), Vector2(-12.8, 2)])
		"hair_tex", "hair_pip", "hair_cap":
			arc(b, Vector2(0, -1), 13.2, PI * 1.02, PI * 1.98)
			if key == "hair_pip": b.append_array([Vector2(8, -6), Vector2(5, -3), Vector2(2, -7), Vector2(-2, -3), Vector2(-5, -7), Vector2(-9, -3)])
		"fizz_hair":   # wild white tufts
			for i in 13:
				var a = lerpf(PI * 0.78, PI * 2.22, i / 12.0)
				var rr = 19.0 if i % 2 == 0 else 13.0
				b.append(Vector2(cos(a) * rr, -2 + sin(a) * rr * 0.9))
			b.append(Vector2(0, 4))
		"toque_gusto":
			b.append(Vector2(-10, -13)); bez(b, Vector2(-10, -13), Vector2(-21, -19), Vector2(-17, -36), Vector2(-6, -31))
			bez(b, Vector2(-6, -31), Vector2(-4, -41), Vector2(9, -41), Vector2(8, -31)); bez(b, Vector2(8, -31), Vector2(19, -35), Vector2(21, -19), Vector2(10, -13))
		"toque_pip":   # far too big for him, and it flops
			b.append(Vector2(-10, -13)); bez(b, Vector2(-10, -13), Vector2(-16, -22), Vector2(-17, -34), Vector2(-12, -40))
			bez(b, Vector2(-12, -40), Vector2(-22, -48), Vector2(-8, -60), Vector2(0, -52))
			bez(b, Vector2(0, -52), Vector2(6, -64), Vector2(24, -58), Vector2(16, -46))
			bez(b, Vector2(16, -46), Vector2(26, -40), Vector2(20, -26), Vector2(12, -24))
			quad(b, Vector2(12, -24), Vector2(11, -18), Vector2(10, -13))
		"stache":
			b.append(Vector2(1.5, 5)); bez(b, Vector2(1.5, 5), Vector2(-3, 2), Vector2(-10, 5), Vector2(-12, 9.5))
			bez(b, Vector2(-12, 9.5), Vector2(-7, 7.5), Vector2(-3, 8), Vector2(1.5, 6.5)); bez(b, Vector2(1.5, 6.5), Vector2(6, 8), Vector2(10, 7.5), Vector2(15, 9.5))
			bez(b, Vector2(15, 9.5), Vector2(13, 5), Vector2(6, 2), Vector2(1.5, 5))
		"bow_loop":
			b.append(Vector2(0, 0)); bez(b, Vector2(0, 0), Vector2(-4, -7), Vector2(-11, -5), Vector2(-9, 0)); bez(b, Vector2(-9, 0), Vector2(-11, 5), Vector2(-4, 7), Vector2(0, 0))
		"heart":
			b.append(Vector2(0, 3)); bez(b, Vector2(0, 3), Vector2(-5, -1), Vector2(-3, -5), Vector2(0, -2)); bez(b, Vector2(0, -2), Vector2(3, -5), Vector2(5, -1), Vector2(0, 3))
	if b.size() > 3 and b[0].distance_to(b[b.size() - 1]) < 0.01: b.remove_at(b.size() - 1)
	_art[key] = b
	return b

## An arm from shoulder a to hand b with a slight elbow sag, outlined, with a round cap at each joint.
static func _arm(ci: CanvasItem, a: Vector2, b: Vector2, w: float, col: Color, mod: Color, glove = true) -> void:
	var e = a.lerp(b, 0.5) + Vector2(0, w * 0.5)
	var pts = PackedVector2Array([a, e, b])
	var ink = Color(INK, mod.a)
	ci.draw_polyline(pts, ink, w + 3.0, true)
	for q in pts: ci.draw_circle(q, (w + 3.0) * 0.5, ink, true, -1, true)
	var c = col * mod
	ci.draw_polyline(pts, c, w, true)
	for q in pts: ci.draw_circle(q, w * 0.5, c, true, -1, true)
	if glove:
		ci.draw_circle(b, w * 0.5 + 2.6, ink, true, -1, true)
		ci.draw_circle(b, w * 0.5 + 1.2, Color(1, 1, 1, mod.a), true, -1, true)

static func _leg(ci: CanvasItem, hip: Vector2, foot: Vector2, w: float, col: Color, mod: Color) -> void:
	ci.draw_line(hip, foot, Color(INK, mod.a), w + 3.0, true)
	ci.draw_line(hip, foot, col * mod, w, true)

## Draw a chef. `weapon` is a Callable(bob, behind) that draws the held weapon; `mod` tints (flash, fade).
static func chef_draw(ci: CanvasItem, r: Dictionary, p, t: float, mod: Color, weapon: Callable) -> void:
	var id: String = p.ch if LOOK.has(p.ch) else "gusto"
	for q in r.get("ghosts", []):
		_ghost(ci, q.pos, q.face, id, Color(1.0, 0.85, 0.75, q.a * mod.a))
	var px = px_rig(id)
	if not px.is_empty():
		_draw_px(ci, px, r, p, t, mod, weapon)
		return
	var L: Dictionary = LOOK[id]
	var o: Dictionary = D.OUTFITS.get(p.outfit, {})   # an outfit recolours the coat and the accent
	var coat: Color = Color(o.coat) if o.get("coat", "") != "" else L.coat
	var ac: String = o.get("accent", "")
	var skin: Color = L.skin
	var fsign = 1.0 if p.facing >= 0 else -1.0
	var turn: float = r.get("turn", 0.0)
	var fx = fsign * (1.0 - 0.22 * sin(turn * PI))
	var ko: float = r.get("ko", 0.0)
	var mv: float = r.get("move", 0.0)
	var phase: float = r.get("phase", 0.0)
	var bob = absf(sin(phase)) * 3.5 * mv * L.get("bob", 1.0)
	var breathe = sin(t * 2.6) * (1.0 - mv)
	var sq = 1.0 + sin(phase * 2.0) * 0.035 * mv + breathe * 0.02
	var dash = p.dash_t > 0
	var wob: float = r.get("hit", 0.0)
	var jig = wob * 0.1 * sin(t * 26.0)   # hit wobble
	var sx = (2.0 - sq) * (1.16 if dash else 1.0) * L.w * (1.0 + jig)
	var sy = sq * (0.88 if dash else 1.0) * (1.0 + 0.1 * sin(turn * PI)) * (1.0 - jig)
	var recoil_off = -Vector2.from_angle(p.aim) * p.recoil * 0.35
	var sc: float = L.get("s", 1.0)
	var root = Transform2D(-fsign * PI / 2 * ko, p.pos) * Transform2D(0.0, Vector2(sc, sc), 0.0, Vector2.ZERO)
	var flip = root.scaled_local(Vector2(fx, 1.0))
	# Nonna waddles, Tex swaggers, Brutus rolls his shoulders, Dr. Fizz can't keep still
	var roll = sin(phase) * L.get("roll", 0.0) * mv + (sin(t * 43.0) * 0.015 * (1.0 - mv) if id == "fizz" else 0.0)
	var lean: float = r.get("lean", 0.0) * fsign + (0.25 * fsign if dash else 0.0) + L.get("hunch", 0.0) * (1.0 - ko) + roll
	var torso = flip * Transform2D(lean, Vector2(recoil_off.x * fsign, recoil_off.y - bob)) * Transform2D(0.0, Vector2(sx, sy), 0.0, Vector2.ZERO)
	var tail: float = r.get("tail", 0.0)
	var acc = func(def: String) -> Color: return Color(ac if ac != "" else def)
	# legs and feet (planted on the floor, stepping)
	var fa = sin(phase) * 4.5 * mv
	var lift_l = maxf(0.0, sin(phase)) * 3.0 * mv
	var lift_r = maxf(0.0, -sin(phase)) * 3.0 * mv
	var ft: Vector2 = L.foot
	ci.draw_set_transform_matrix(flip)
	var feet = [Vector2(-5 + fa, -3 - lift_l), Vector2(5 - fa, -3 - lift_r)]
	if id == "brutus" or id == "tex": feet = [Vector2(-7 + fa, -3 - lift_l), Vector2(7 - fa, -3 - lift_r)]   # wide stance
	if L.hip < -3.5:
		for k in 2: _leg(ci, Vector2(-4.5 if k == 0 else 4.5, L.hip), feet[k] + Vector2(0, -1), L.leg, L.pants, mod)
	for k in 2:
		var f: Vector2 = feet[k]
		if id == "tex":   # pointy boots with a heel and a spur
			fill(ci, PackedVector2Array([f + Vector2(-6, 2), f + Vector2(-6, -4), f + Vector2(1, -4), f + Vector2(9, 1), f + Vector2(8, 3)]), L.boot, mod, 2.2)
			ci.draw_line(f + Vector2(-6, -1), f + Vector2(-9, -1), Color("#c8c0b0", mod.a), 1.4, true)
			fill(ci, ell(f + Vector2(-9.5, -1), 1.6, 1.6, 0, 0, 8), Color("#e0d8c8"), mod, 1.0)
		else:
			fill(ci, ell(f + Vector2(1, 0), ft.x, ft.y), L.boot, mod, 2.5)
	# head placement (needed early: some hair hangs behind the body)
	var hk: float = L.hr / 12.5
	var neck = Vector2(L.head.x * 0.5, L.head.y + L.hr * 0.75)
	var head_dy: float = r.get("head", 0.0) + bob
	var head = torso * Transform2D(lean * 0.4 + wob * 0.15 * sin(t * 30.0), neck + Vector2(0, head_dy * 0.6)) * Transform2D(0.0, -neck)
	var hf = head * Transform2D(0.0, L.head) * Transform2D(0.0, Vector2(hk, hk), 0.0, Vector2.ZERO)
	# hair that hangs down behind the body
	match id:
		"yuki":   # long ponytail swinging from the crown
			var pv = Vector2(-6, -11)
			ci.draw_set_transform_matrix(hf * Transform2D(tail * 0.06 + sin(t * 3.0) * 0.06 + mv * 0.25, pv))
			shade(ci, art("ponytail"), Vector2(-10, 12), 16, Color("#262033"), mod, 2.2)
			fill(ci, ell(Vector2(0, 1), 3, 2.5, 0, 0, 10), Color("#ef4b3f"), mod, 1.5)
		"fizz":   # coat tails flap behind him
			ci.draw_set_transform_matrix(torso * Transform2D(tail * 0.05 + mv * 0.3 + sin(t * 9.0) * 0.05 * mv, Vector2(-9, -24)) * Transform2D(0.0, Vector2(9, 24)))
			shade(ci, art("coattail"), Vector2(-12, -12), 12, coat.darkened(0.08), mod, 2.4)
	# the arm that hangs at the back
	ci.draw_set_transform_matrix(torso)
	var sh: Vector2 = L.sh
	var swing = -sin(phase) * 5.0 * mv
	var arm_col: Color = skin if L.get("bare", false) else coat.darkened(0.06)
	_arm(ci, Vector2(-sh.x, sh.y), Vector2(-sh.x - 2 + swing, sh.y + L.alen), L.arm, arm_col, mod)
	var aim_up = sin(p.aim) < -0.25
	if ko < 0.1 and aim_up: _front_arm(ci, p, L, torso, bob, arm_col, mod, weapon, true)
	# body and what is worn on it
	ci.draw_set_transform_matrix(torso)
	_body(ci, id, coat, acc, skin, t, mod)
	# hair behind the head
	ci.draw_set_transform_matrix(hf)
	match id:
		"rosa":   # two springy pigtails with bows
			for k in 2:
				var pv = Vector2(-11.5 if k == 0 else 11.5, -1)
				var ang = (0.3 if k == 0 else -0.3) + tail * 0.08 + sin(t * 5.0 + k) * 0.06 + absf(sin(phase)) * 0.25 * mv * (1.0 if k == 0 else -1.0)
				ci.draw_set_transform_matrix(hf * Transform2D(ang, pv) * Transform2D(0.0, Vector2(0.7 if k == 0 else -0.7, 1.3), 0.0, Vector2.ZERO))
				shade(ci, art("pigtail"), Vector2(-2, 8), 9, Color("#8a4a2b"), mod, 2.2)
				fill(ci, ell(Vector2(0, 1), 4.2, 3.2, 0, 0, 10), acc.call("#ff6fa8"), mod, 1.5)
			ci.draw_set_transform_matrix(hf)
		"nonna":   # a bun with a wooden spoon stuck through it
			ci.draw_set_transform_matrix(hf * Transform2D(tail * 0.03, Vector2(-3, -13)))
			ci.draw_line(Vector2(-11, 4), Vector2(9, -6), Color(INK, mod.a), 4.5, true)
			ci.draw_line(Vector2(-11, 4), Vector2(9, -6), Color("#c98a4a", mod.a), 2.6, true)
			shade(ci, ell(Vector2.ZERO, 7.5, 7), Vector2.ZERO, 7.5, Color("#dcd7e0"), mod, 2.2)
			fill(ci, ell(Vector2(11, -7), 3.6, 2.6), Color("#c98a4a"), mod, 1.8)
			ci.draw_set_transform_matrix(hf)
		"coco":   # a big round afro puff, cherry on top
			var pv = Vector2(0, -6)
			ci.draw_set_transform_matrix(hf * Transform2D(tail * 0.02, pv) * Transform2D(0.0, Vector2(1.0, 1.0 + sin(t * 2.6) * 0.015 + absf(sin(phase)) * 0.03 * mv), 0.0, Vector2.ZERO) * Transform2D(0.0, -pv))
			shade(ci, art("afro"), Vector2(-4, -12), 20, Color("#3b2418"), mod, 2.4)
			var stem = PackedVector2Array([Vector2(7, -26)])
			quad(stem, Vector2(7, -26), Vector2(9, -31), Vector2(12, -32))
			Puppet.stroke(ci, stem, 1.6, Color("#4e9a3a", mod.a))
			fill(ci, ell(Vector2(7, -26), 3.4, 3.4, 0, 0, 10), Color("#e8323a"), mod, 1.5)
			ci.draw_set_transform_matrix(hf)
			Puppet.stroke(ci, ell(Vector2(-10, 9), 3.2, 3.6, 0, 0, 14), 1.8, Color("#ffc23d", mod.a), true)
		"mei":   # two buns, a chopstick through each
			for k in 2:
				var bp = Vector2(-9 if k == 0 else 8, -12) + Vector2(tail * 0.03, 0)
				shade(ci, ell(bp, 6.5, 6), bp, 6.5, Color("#1e1a22"), mod, 2.2)
				var cs = Vector2(-9, -1.5) if k == 0 else Vector2(9, -1.5)
				ci.draw_line(bp + cs, bp - cs * 0.4, Color(INK, mod.a), 4.0, true)
				ci.draw_line(bp + cs, bp - cs * 0.4, Color("#e8b070", mod.a), 2.2, true)
		"fizz":
			shade(ci, art("fizz_hair"), Vector2(-4, -10), 20, Color("#e8e6ee"), mod, 2.4)
		"pip":
			for tf in [[Vector2(-12.5, -1), -2.2], [Vector2(-11, 3), -2.6], [Vector2(12.5, -1), 2.2]]:
				fill(ci, Transform2D(tf[1], tf[0]) * PackedVector2Array([Vector2(-2.5, 2), Vector2(0, -5), Vector2(2.5, 2)]), Color("#e8742a"), mod, 1.6)
		"yuki":
			var w = sin(t * 14.0) * 3.0 * (0.3 + mv) + tail * 0.4
			var tb = Vector2(-12, -4.5)
			for j in 2:   # headband ties flutter, each swung from the knot by its own angle
				ci.draw_set_transform_matrix(hf * Transform2D(w * (0.05 if j == 0 else -0.04), tb) * Transform2D(0.0, -tb))
				var tt = PackedVector2Array([Vector2(-12, -5 + j)])
				if j == 0: quad(tt, Vector2(-12, -5), Vector2(-20, -4), Vector2(-25, 0))
				else: quad(tt, Vector2(-12, -4), Vector2(-19, 0), Vector2(-23, 5))
				Puppet.stroke(ci, tt, 5, Color(INK, mod.a))
				Puppet.stroke(ci, tt, 2.6, Color(1, 1, 1, mod.a))
			ci.draw_set_transform_matrix(hf)
	# the head
	if id == "brutus": shade(ci, art("head_brutus"), Vector2(0, 0), 14, skin, mod)
	else: shade(ci, ell(Vector2.ZERO, 12.5, 12.5), Vector2.ZERO, 12.5, skin, mod)
	_hair(ci, id, acc, mod)
	_face(ci, r, p, id, L, hf, t, ko, fsign, mod)
	_hat(ci, r, id, hf, t, ko, fsign, acc, mod)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if ko < 0.1 and not aim_up: _front_arm(ci, p, L, torso, bob, arm_col, mod, weapon, false)
	elif ko >= 0.1:
		ci.draw_set_transform_matrix(torso)
		_arm(ci, Vector2(sh.x, sh.y), Vector2(sh.x + 2, sh.y + L.alen), L.arm, arm_col, mod)
		ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

## The weapon arm reaches from the front shoulder to the grip, then the weapon is drawn over the glove.
static func _front_arm(ci: CanvasItem, p, L: Dictionary, torso: Transform2D, bob: float, col: Color, mod: Color, weapon: Callable, behind: bool) -> void:
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var sc: float = L.get("s", 1.0)
	var s: Vector2 = torso * Vector2(L.sh.x, L.sh.y)
	var g: Vector2 = p.pos + grip(p, bob) - Vector2.from_angle(p.aim) * 2.0
	_arm(ci, s, g, L.arm * sc, col, mod, false)
	weapon.call(bob, behind)

static func _body(ci: CanvasItem, id: String, coat: Color, acc: Callable, skin: Color, t: float, mod: Color) -> void:
	match id:
		"gusto":
			shade(ci, art("body_gusto"), Vector2(2, -18), 18, coat, mod)
			for b in [Vector2(-1, -24), Vector2(-1, -16), Vector2(6, -24), Vector2(6, -16)]: fill(ci, ell(b, 1.7, 1.7, 0, 0, 8), INK, mod, 0)
			var sc = PackedVector2Array([Vector2(-9, -32)])
			quad(sc, Vector2(-9, -32), Vector2(0, -26), Vector2(9, -32))
			sc.append_array([Vector2(4, -27), Vector2(1, -21), Vector2(-2, -27)])
			fill(ci, sc, acc.call("#ef4b3f"), mod, 2.2)
		"rosa":
			shade(ci, art("body_rosa"), Vector2(0, -18), 17, coat, mod)
			var ap = PackedVector2Array([Vector2(-3, -20), Vector2(9, -20), Vector2(11, -9)])
			for cx in [8.0, 3.0, -2.0]:
				for i in range(1, 6): ap.append(Vector2(cx, -9) + Vector2.from_angle(PI * i / 5.0) * 2.5 + Vector2(0.5, 0))
			ap.append(Vector2(-5, -9))
			fill(ci, ap, Color("#fffaf6"), mod, 1.8)
			fill(ci, rrect(-8, -22, 16, 3.5, 1.5), acc.call("#ff6fa8"), mod, 1.6)
			fill(ci, ell(Vector2(1, -28), 2.6, 2.6, 0, 0, 10), acc.call("#ff6fa8"), mod, 1.4)
		"brutus":
			shade(ci, art("body_brutus"), Vector2(0, -26), 22, coat, mod)
			for sx in [-7.0, 7.0]: ci.draw_line(Vector2(sx, -31), Vector2(sx * 1.6, -40), Color(INK, mod.a), 4.0, true)
			for sx in [-7.0, 7.0]: ci.draw_line(Vector2(sx, -31), Vector2(sx * 1.6, -40), acc.call("#efe6d8") * mod, 2.0, true)
			shade(ci, art("apron_brutus"), Vector2(0, -18), 16, acc.call("#efe6d8"), mod, 2.4)
			for sp in [[Vector2(-4, -22), 3.2], [Vector2(5, -14), 2.4], [Vector2(-6, -11), 1.6], [Vector2(6, -26), 1.4]]:
				fill(ci, ell(sp[0], sp[1], sp[1] * 0.8, 0, 0, 10), Color(0.78, 0.2, 0.18, 0.75), mod, 0)
		"yuki":
			fill(ci, art("hakama"), Color("#1c2440"), mod, 2.4)
			for px in [-7.0, 7.0]: ci.draw_line(Vector2(px * 0.8, -18), Vector2(px * 1.1, -3), Color(1, 1, 1, 0.18 * mod.a), 1.4, true)
			shade(ci, art("body_yuki"), Vector2(0, -27), 13, coat, mod)
			ci.draw_line(Vector2(-8, -33), Vector2(3, -22), Color(1, 1, 1, mod.a), 3, true)
			ci.draw_line(Vector2(8, -33), Vector2(-1, -24), Color(1, 1, 1, mod.a), 3, true)
			fill(ci, rrect(-11, -23, 22, 4.5, 2), acc.call("#b8363a"), mod, 1.8)
		"nonna":
			shade(ci, art("body_nonna"), Vector2(1, -14), 18, coat, mod)
			shade(ci, rrect(-4, -20, 15, 18, 5), Vector2(3, -11), 12, acc.call("#fff8ee"), mod, 2.2)
			for d in [Vector2(0, -15), Vector2(6, -9), Vector2(1, -6), Vector2(8, -16)]:
				fill(ci, ell(d, 1.6, 1.6, 0, 0, 8), Color("#ff8a9a"), mod, 0)
			shade(ci, art("shawl"), Vector2(0, -25), 14, Color("#7d5ba6"), mod, 2.2)
			for k in 5: fill(ci, ell(Vector2(-10 + k * 5, -25 + absf(k - 2) * 0.6), 1.3, 1.3, 0, 0, 8), Color("#a98ad0"), mod, 0)
			fill(ci, ell(Vector2(3, -22), 2.2, 2.2, 0, 0, 10), Color("#ffc23d"), mod, 1.4)   # brooch
		"coco":
			shade(ci, art("body_coco"), Vector2(0, -17), 16, coat, mod)
			var ap: Color = acc.call("#9a5a36")
			shade(ci, art("apron_coco"), Vector2(1, -14), 13, ap, mod, 2.2)
			for d in [Vector2(-5, -23), Vector2(0, -22.5), Vector2(5, -23), Vector2(9, -22.5)]:
				fill(ci, ell(d, 1.6, 2.6, 0, 0, 8), ap, mod, 0)
			fill(ci, Transform2D(0.0, Vector2(2, -12)) * art("heart"), Color("#ff8fb8"), mod, 1.4)
		"mei":
			shade(ci, art("body_mei"), Vector2(0, -20), 15, coat, mod)
			var gold: Color = acc.call("#ffc23d")
			ci.draw_line(Vector2(3, -31), Vector2(3, -8), Color(gold, mod.a), 1.8, true)
			for y in [-25.0, -19.0, -13.0]:
				ci.draw_line(Vector2(0, y), Vector2(6.5, y), Color(INK, mod.a), 3.6, true)
				ci.draw_line(Vector2(0, y), Vector2(6.5, y), gold * mod, 1.8, true)
			fill(ci, rrect(-7, -34, 14, 4.5, 2), gold, mod, 1.6)   # mandarin collar
		"tex":
			shade(ci, art("body_tex"), Vector2(0, -28), 15, coat, mod)
			for k in 3: ci.draw_line(Vector2(-11, -33 + k * 6), Vector2(11, -33 + k * 6), Color(1, 1, 1, 0.12 * mod.a), 1.4, true)   # plaid
			shade(ci, art("vest_back"), Vector2(-7, -28), 9, Color("#7a4a2a"), mod, 2.2)
			shade(ci, art("vest_front"), Vector2(8, -28), 9, Color("#7a4a2a"), mod, 2.2)
			fill(ci, rrect(-12, -20, 24, 4, 1.5), Color("#3b2418"), mod, 1.6)
			fill(ci, rrect(1, -21.5, 7, 6, 1.5), Color("#ffc23d"), mod, 1.4)
			var bd = PackedVector2Array([Vector2(-8, -38)])
			quad(bd, Vector2(-8, -38), Vector2(0, -34), Vector2(8, -38))
			bd.append(Vector2(2, -29))
			fill(ci, bd, acc.call("#c8362a"), mod, 2.0)
		"fizz":
			shade(ci, art("body_fizz"), Vector2(0, -22), 18, coat, mod)
			fill(ci, PackedVector2Array([Vector2(-4, -35), Vector2(4, -35), Vector2(0, -24)]), Color("#bfe4f5"), mod, 1.4)
			ci.draw_line(Vector2(-8, -34), Vector2(-2, -18), Color("#9aa6b3", mod.a), 2.5, true)
			ci.draw_line(Vector2(8, -34), Vector2(2, -18), Color("#9aa6b3", mod.a), 2.5, true)
			ci.draw_line(Vector2(0, -18), Vector2(1, -4), Color("#9aa6b3", mod.a), 1.8, true)
			var bow: Color = acc.call("#3a8ee8")
			fill(ci, PackedVector2Array([Vector2(-6, -35), Vector2(0, -32.5), Vector2(-6, -30)]), bow, mod, 1.4)
			fill(ci, PackedVector2Array([Vector2(6, -35), Vector2(0, -32.5), Vector2(6, -30)]), bow, mod, 1.4)
			fill(ci, rrect(4, -26, 7, 6, 1), Color("#e4e9ef"), mod, 1.2)
			for tb in [[5.5, "#ef4b3f", -30.0], [7.5, "#8fe06a", -29.0], [9.5, "#3a8ee8", -31.0]]:
				ci.draw_line(Vector2(tb[0], -26), Vector2(tb[0], tb[2]), Color(INK, mod.a), 2.8, true)
				ci.draw_line(Vector2(tb[0], -26), Vector2(tb[0], tb[2]), Color(tb[1], mod.a), 1.4, true)
		"pip":
			shade(ci, art("body_pip"), Vector2(0, -15), 13, coat, mod)
			var ap: Color = acc.call("#6cc456")
			shade(ci, art("apron_pip"), Vector2(1, -10), 13, ap, mod, 2.2)
			fill(ci, rrect(-2, -12, 8, 6, 1.5), ap.lightened(0.25), mod, 1.2)
			ci.draw_line(Vector2(4, -12), Vector2(6, -18), Color(INK, mod.a), 2.8, true)   # a spoon in the pocket
			ci.draw_line(Vector2(4, -12), Vector2(6, -18), Color("#c8c0b0", mod.a), 1.4, true)
			fill(ci, ell(Vector2(6.5, -19), 1.8, 2.4, 0, 0, 8), Color("#c8c0b0"), mod, 1.2)

## Hair and headbands on top of the head (head space).
static func _hair(ci: CanvasItem, id: String, acc: Callable, mod: Color) -> void:
	match id:
		"rosa": shade(ci, art("hair_rosa"), Vector2(0, -8), 12, Color("#8a4a2b"), mod, 2.2)
		"nonna": shade(ci, art("hair_nonna"), Vector2(0, -8), 12, Color("#e4e0e8"), mod, 2.2)
		"yuki":
			shade(ci, art("hair_yuki"), Vector2(0, -10), 12, Color("#262033"), mod, 2.2)
			fill(ci, rrect(-13.5, -9, 27, 5, 2), Color.WHITE, mod, 2)
			fill(ci, ell(Vector2(4, -6.5), 1.8, 1.8, 0, 0, 8), Color("#ef4b3f"), mod, 0)
		"mei": shade(ci, art("hair_mei"), Vector2(0, -8), 12, Color("#1e1a22"), mod, 2.2)
		"pip": shade(ci, art("hair_pip"), Vector2(0, -8), 12, Color("#e8742a"), mod, 2.2)
		"tex":
			shade(ci, art("hair_tex"), Vector2(0, -8), 12, Color("#6b3b23"), mod, 2.2)
			for bx in [-12.5, 10.0]: fill(ci, rrect(bx, -5, 2.5, 9, 1), Color("#6b3b23"), mod, 1.2)
		"coco":
			shade(ci, art("hair_coco"), Vector2(0, -8), 12, Color("#3b2418"), mod, 2.2)
			fill(ci, rrect(-11, -10, 22, 4, 2), acc.call("#ff8fb8"), mod, 1.8)
		"fizz":
			fill(ci, rrect(-13, -11.5, 26, 3.5, 1.5), Color("#3a3440"), mod, 1.4)
			for gx in [-5.5, 5.5]:
				fill(ci, ell(Vector2(gx, -11), 4.6, 4.2, 0, 0, 14), Color("#7fd8ff"), mod, 2.0)
				Puppet.fill(ci, ell(Vector2(gx - 1.4, -12.4), 1.3, 1.0, 0, 0, 8), Color(1, 1, 1, 0.8 * mod.a), Color.WHITE, 0)
		"brutus":   # shaved and shiny
			Puppet.fill(ci, ell(Vector2(-4, -9), 4, 2, 0, 0, 10), Color(1, 1, 1, 0.35 * mod.a), Color.WHITE, 0)
			fill(ci, ell(Vector2(-12, 1), 2.6, 3.6, 0, 0, 10), Color("#e0a27a"), mod, 1.6)   # ear
		"gusto":
			for sx in [-12.0, 11.0]: fill(ci, rrect(sx, -8, 2.5, 7, 1), Color("#6b3b23"), mod, 1.2)

## Eyes, brows, nose, cheeks, mouth and facial hair (head space).
static func _face(ci: CanvasItem, r: Dictionary, p, id: String, L: Dictionary, hf: Transform2D, t: float, ko: float, fsign: float, mod: Color) -> void:
	var cheek = Color(1, 0.43, 0.43, (0.6 if id == "nonna" else 0.45) * mod.a)
	Puppet.fill(ci, ell(Vector2(-7.5, 4), 3.2, 2.2, 0, 0, 12), cheek, Color.WHITE, 0)
	Puppet.fill(ci, ell(Vector2(8.5, 4), 3.2, 2.2, 0, 0, 12), cheek, Color.WHITE, 0)
	var look = Vector2(cos(p.aim) * fsign, sin(p.aim))
	var el = Vector2(-4, -2.5)
	var er_ = Vector2(5.5, -2.5)
	var closed = 0.0
	if ko > 0.5:
		x_eye(ci, el + Vector2(0, 0.5), 3, mod); x_eye(ci, er_ + Vector2(0, 0.5), 3, mod)
	else:
		var bt: float = r.get("blink", 1.0)
		closed = clampf(1.0 - absf(bt + 0.07) / 0.07, 0.0, 1.0) if bt < 0 else 0.0
		var squint = r.get("squint", 0.0) > 0
		closed = maxf(closed, 0.9 if squint else (0.35 if p.muzzle_t > 0 else 0.0))
		match id:
			"nonna":   # always smiling eyes
				for c in [el, er_]:
					var arcp = PackedVector2Array([c + Vector2(-3.2, 1)])
					quad(arcp, c + Vector2(-3.2, 1), c + Vector2(0, -2.6), c + Vector2(3.2, 1))
					stroke(ci, arcp, 2.2, Color(INK, mod.a))
			"fizz":   # wide mad-scientist eyes, one bigger than the other
				eye(ci, el, 3.4, look, closed, mod, 1.0)
				eye(ci, er_, 4.6, look, closed, mod, 1.0)
			_:
				var bs: Vector2 = {"brutus": Vector2(1.8, 2.0), "yuki": Vector2(2.5, 1.6), "mei": Vector2(2.5, 1.7), "tex": Vector2(2.3, 2.6), "pip": Vector2(2.8, 3.6)}.get(id, Vector2(2.3, 3.0))
				for c in [el, er_]:
					bean(ci, c, bs.x, bs.y, look, closed, mod, id == "pip")
					if id == "tex" and closed < 0.8:   # heavy lids
						fill(ci, rrect(c.x - 3.2, c.y - 3.8, 6.4, 3.2, 1), L.skin, mod, 0)
						ci.draw_line(c + Vector2(-3, -0.6), c + Vector2(3, -0.6), Color(INK, mod.a), 1.6, true)
	var ink = Color(INK, mod.a)
	match id:   # brows and marks
		"gusto":
			ci.draw_line(el + Vector2(-3.5, -5), el + Vector2(3, -6), Color("#6b3b23", mod.a), 3.2, true)
			ci.draw_line(er_ + Vector2(-3, -6), er_ + Vector2(3.5, -5), Color("#6b3b23", mod.a), 3.2, true)
		"rosa", "coco":
			if closed < 0.8:
				ci.draw_line(el + Vector2(-3.5, -1.5), el + Vector2(-5.5, -3.5), ink, 1.8, true)
				ci.draw_line(er_ + Vector2(3.5, -1.5), er_ + Vector2(5.5, -3.5), ink, 1.8, true)
		"brutus":   # one angry brow and an old scar
			var ub = PackedVector2Array([el + Vector2(-4, -4)])
			quad(ub, el + Vector2(-4, -4), Vector2(0.75, -3.5), er_ + Vector2(4, -4))
			stroke(ci, ub, 3.6, ink)
			ci.draw_line(el + Vector2(-2, -8), el + Vector2(2, 4), Color("#c8645a", mod.a), 1.6, true)
			for k in 3: ci.draw_line(el + Vector2(-2.5 + k * 1.3, -5 + k * 3), el + Vector2(-0.5 + k * 1.3, -5.5 + k * 3), Color("#c8645a", mod.a), 1.2, true)
		"yuki":
			brow(ci, el + Vector2(0, -4.5), 6, 0.15, mod); brow(ci, er_ + Vector2(0, -4.5), 6, -0.15, mod)
		"mei":   # winged liner
			ci.draw_line(er_ + Vector2(3.2, -1), er_ + Vector2(5.8, -3), ink, 1.8, true)
			ci.draw_line(el + Vector2(-3.2, -1), el + Vector2(-5.8, -3), ink, 1.8, true)
			brow(ci, el + Vector2(0, -5), 5.5, 0.1, mod); brow(ci, er_ + Vector2(0, -5), 5.5, -0.1, mod)
		"tex":
			ci.draw_line(el + Vector2(-3, -5), el + Vector2(3, -4.5), Color("#6b3b23", mod.a), 2.6, true)
			ci.draw_line(er_ + Vector2(-3, -4.5), er_ + Vector2(3, -5), Color("#6b3b23", mod.a), 2.6, true)
		"fizz":   # bushy white brows, one raised
			ci.draw_line(el + Vector2(-3.5, -5), el + Vector2(3, -4), ink, 4.4, true)
			ci.draw_line(el + Vector2(-3.5, -5), el + Vector2(3, -4), Color("#f0eef4", mod.a), 2.8, true)
			ci.draw_line(er_ + Vector2(-3.5, -8.5), er_ + Vector2(4, -9.5), ink, 4.4, true)
			ci.draw_line(er_ + Vector2(-3.5, -8.5), er_ + Vector2(4, -9.5), Color("#f0eef4", mod.a), 2.8, true)
		"pip":
			for fk in [Vector2(-9, 3), Vector2(-7, 4.5), Vector2(8.5, 3), Vector2(10.5, 4.5), Vector2(9.5, 1.5)]: Puppet.fill(ci, ell(fk, 0.8, 0.8, 0, 0, 6), Color("#c8743a", mod.a), Color.WHITE, 0)
			fill(ci, Transform2D(-0.4, Vector2(-8, 5)) * rrect(-3, -1.3, 6, 2.6, 1), Color("#f2d0a0"), mod, 1.0)   # plaster
		"nonna":   # round glasses
			stroke(ci, ell(el, 4.6, 4.6, 0, 0, 20), 1.8, Color("#5c4033", mod.a), true)
			stroke(ci, ell(er_, 4.6, 4.6, 0, 0, 20), 1.8, Color("#5c4033", mod.a), true)
			ci.draw_line(el + Vector2(4.6, 0), er_ + Vector2(-4.6, 0), Color("#5c4033", mod.a), 1.8)
	var nr = {"gusto": 3.0, "brutus": 2.8, "fizz": 3.8, "pip": 2.0}.get(id, 2.3)
	fill(ci, ell(Vector2(1.5 + look.x * 1.2, 2.5), nr, nr * 0.85, 0, 0, 14), L.skin.darkened(0.12).lerp(Color("#ff8a7a"), 0.2), mod, 1.3)
	# mouth and facial hair, which bounce on their own spring
	var mp = Vector2(1.5, 6)
	var ms: float = r.get("stache", 0.0)
	ci.draw_set_transform_matrix(hf * Transform2D(ms * 0.04, mp) * Transform2D(0.0, Vector2(1.0 + ms * 0.03, 1.0 - ms * 0.02), 0.0, Vector2.ZERO) * Transform2D(0.0, -mp))
	match id:
		"gusto": fill(ci, art("stache"), Color("#6b3b23"), mod, 2)
		"brutus":
			shade(ci, art("beard_brutus"), Vector2(0, 10), 10, Color("#2a1a1a"), mod, 2)
			fill(ci, rrect(-2.5, 8, 7, 3, 1.2), Color.WHITE, mod, 1.2)
		_:
			var sm = PackedVector2Array()
			arc(sm, Vector2(1, 5.5), 3.6 if id == "nonna" or id == "pip" else 3.0, 0.25, PI - 0.25, 8)
			stroke(ci, sm, 2, Color(INK, mod.a))
			if id == "rosa" or id == "coco": Puppet.fill(ci, ell(Vector2(1, 7.7), 2, 1.1, 0, 0, 10), Color("#e8325a", mod.a), Color.WHITE, 0)
			if id == "tex":
				ci.draw_line(Vector2(4, 6), Vector2(11, 8.5), Color("#e0b070", mod.a), 1.6, true)
				for sd in [Vector2(-6, 8), Vector2(-3, 10), Vector2(6, 10), Vector2(9, 7.5), Vector2(-8, 5)]: Puppet.fill(ci, ell(sd, 0.7, 0.7, 0, 0, 6), Color(0.3, 0.2, 0.15, 0.5 * mod.a), Color.WHITE, 0)
			if id == "nonna":
				for k in 2: ci.draw_line(Vector2(-6 + k * 12.5, 4), Vector2(-7.5 + k * 15.5, 6.5), Color(0.5, 0.3, 0.25, 0.5 * mod.a), 1.2, true)

## Hats and bows flop on their own spring and fly off when the chef goes down (head space).
static func _hat(ci: CanvasItem, r: Dictionary, id: String, hf: Transform2D, t: float, ko: float, fsign: float, acc: Callable, mod: Color) -> void:
	if not (id == "gusto" or id == "tex" or id == "pip" or id == "rosa"): return
	var hp = Vector2(0, -13)
	var hat_rot: float = r.get("hat", 0.0) * 0.08 + ko * 0.9 * fsign
	var hat_off = Vector2(ko * 16.0 * fsign, r.get("hat_y", 0.0) * 0.05 - ko * 6.0)
	ci.draw_set_transform_matrix(hf * Transform2D(hat_rot, hp + hat_off) * Transform2D(0.0, Vector2(1.0, 1.0 + r.get("hat_y_v", 0.0) * 0.0006), 0.0, Vector2.ZERO) * Transform2D(0.0, -hp))
	match id:
		"gusto":
			shade(ci, art("toque_gusto"), Vector2(0, -26), 16, Color.WHITE, mod, 2.5)
			shade(ci, rrect(-10.5, -16, 21, 7, 2.5), Vector2(0, -12.5), 11, Color("#f4eefa"), mod, 2.5)
		"pip":
			ci.draw_set_transform_matrix(hf * Transform2D(hat_rot + 0.12 + sin(t * 3.0) * 0.03, hp + hat_off) * Transform2D(0.0, -hp))
			shade(ci, art("toque_pip"), Vector2(0, -36), 22, Color.WHITE, mod, 2.5)
			shade(ci, rrect(-10.5, -16, 21, 6, 2.5), Vector2(0, -13), 10, Color("#f4eefa"), mod, 2.5)
		"tex":   # a ten-gallon hat
			shade(ci, rrect(-10, -30, 20, 18, 7), Vector2(-2, -25), 12, Color("#7a4a2a"), mod, 2.5)
			ci.draw_line(Vector2(0, -30), Vector2(0, -24), Color(0.2, 0.1, 0.05, 0.6 * mod.a), 2.0, true)
			fill(ci, rrect(-10, -17, 20, 3.8, 1.5), Color("#3b2418"), mod, 1.6)
			var brim = PackedVector2Array([Vector2(-25, -16)])
			quad(brim, Vector2(-25, -16), Vector2(-20, -9), Vector2(0, -10))
			quad(brim, Vector2(0, -10), Vector2(20, -9), Vector2(25, -16))
			quad(brim, Vector2(25, -16), Vector2(18, -12), Vector2(0, -13.5))
			quad(brim, Vector2(0, -13.5), Vector2(-18, -12), Vector2(-25, -16))
			brim.remove_at(brim.size() - 1)
			shade(ci, brim, Vector2(-4, -13), 20, Color("#8a5632"), mod, 2.5)
		"rosa":   # a big bow
			var bc: Color = acc.call("#ff6fa8")
			fill(ci, Transform2D(-0.25, Vector2(-1, -12)) * art("bow_loop"), bc, mod, 2)
			fill(ci, Transform2D(PI + 0.25, Vector2(-1, -12)) * art("bow_loop"), bc, mod, 2)
			fill(ci, ell(Vector2(-1, -12), 2.6, 2.6, 0, 0, 10), bc.darkened(0.15), mod, 1.6)

static func _ghost(ci: CanvasItem, pos: Vector2, face: float, id: String, col: Color) -> void:
	var px = px_rig(id)
	if not px.is_empty():   # a pixel chef leaves flat-coloured copies of itself
		ci.draw_set_transform_matrix(Transform2D(0.0, _snap(pos)) * Transform2D(0.0, Vector2((signf(face) if face != 0 else 1.0) * PX, PX), 0.0, Vector2.ZERO))
		for k in PX_ORDER: ci.draw_texture_rect(px.white[k.get_slice("_", 0)], Rect2(px.lay[k], px.size[k.get_slice("_", 0)]), false, col)
		ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		return
	var L: Dictionary = LOOK[id]
	var s: float = L.get("s", 1.0)
	ci.draw_set_transform(pos, 0, Vector2(signf(face) if face != 0 else 1.0, 1.0) * s)
	var top: float = L.head.y + L.hr
	Puppet.fill(ci, ell(Vector2(0, top * 0.5), 14, -top * 0.5, 0, 0, 18), col, Color.WHITE, 0)
	Puppet.fill(ci, ell(L.head, L.hr, L.hr, 0, 0, 18), col, Color.WHITE, 0)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

# ------------------------------------------------------------------ pixel chefs
# Each chef is six hand-drawn pixel parts (tools/pixel/chefs.py exports assets/pixel/chefs/<id>: head, body,
# arm, leg + rig.json placing them in art pixels from the feet). They animate like classic pixel games: parts
# move by whole pixels (an idle bob, a 4-frame run cycle, swinging arms), the chef flips to face its aim, a hit
# flashes it white, and only the held weapon turns freely.
const PX = 2.0   # game units per art pixel
const PX_ORDER = ["leg_back", "leg_front", "arm_back", "body", "arm_front", "head"]
static var _px = {}

static func px_rig(id: String) -> Dictionary:
	if _px.has(id): return _px[id]
	var a = {}
	var dir = "res://assets/pixel/chefs/%s/" % id
	if FileAccess.file_exists(dir + "rig.json"):
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "rig.json"))
		a = {"lay": {}, "tex": {}, "white": {}, "size": {}, "img": {}, "recolor": j.get("recolor", {}), "outfits": {}}
		for k in j.layout: a.lay[k] = Vector2(j.layout[k][0], j.layout[k][1])
		for n in ["head", "body", "arm", "leg"]:
			var tx: Texture2D = load(dir + n + ".png")
			a.tex[n] = _nearest(tx)
			a.size[n] = tx.get_size()
			var img = tx.get_image()
			img.convert(Image.FORMAT_RGBA8)
			a.img[n] = img.duplicate()
			for y in img.get_height():
				for x in img.get_width():
					if img.get_pixel(x, y).a > 0: img.set_pixel(x, y, Color.WHITE)
			a.white[n] = _nearest(ImageTexture.create_from_image(img))   # for the hit flash and dash ghosts
	_px[id] = a
	return a

static func _nearest(tx: Texture2D) -> CanvasTexture:
	var ct = CanvasTexture.new()
	ct.diffuse_texture = tx
	ct.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return ct

## The parts in a Wardrobe outfit: the chef's coat and accent colours swapped for the outfit's (exact colour
## match, shades a step darker). Built once per chef and outfit.
static func _px_tex(a: Dictionary, outfit: String) -> Dictionary:
	var o: Dictionary = D.OUTFITS.get(outfit, {})
	if o.get("coat", "") == "" and o.get("accent", "") == "": return a.tex
	if a.outfits.has(outfit): return a.outfits[outfit]
	var swap = {}
	for k in ["coat", "accent"]:
		if o.get(k, "") == "": continue
		var src: Array = a.recolor.get(k, [])
		for i in src.size(): swap[Color(src[i]).to_html(false)] = Color(o[k]) if i % 2 == 0 else Color(o[k]).darkened(0.2)
	var out = {}
	for n in a.img:
		var img: Image = a.img[n].duplicate()
		for y in img.get_height():
			for x in img.get_width():
				var c = img.get_pixel(x, y)
				if c.a > 0 and swap.has(c.to_html(false)): img.set_pixel(x, y, swap[c.to_html(false)])
		out[n] = _nearest(ImageTexture.create_from_image(img))
	a.outfits[outfit] = out
	return out

static func _snap(v: Vector2) -> Vector2:
	return Vector2(round(v.x / PX) * PX, round(v.y / PX) * PX)

## The weapon arm leans a pixel toward where the chef aims (forward, or up).
static func _reach(p, f: float) -> Vector2:
	return Vector2(1 if cos(p.aim) * f > 0.3 else 0, -1 if sin(p.aim) < -0.6 else 0)

static func _pxp(ci: CanvasItem, a: Dictionary, part: String, at: Vector2, mod: Color, white: bool) -> void:
	ci.draw_texture_rect(a.white[part] if white else a.cur[part], Rect2(at, a.size[part]), false, mod)

static func _draw_px(ci: CanvasItem, a: Dictionary, r: Dictionary, p, t: float, mod: Color, weapon: Callable) -> void:
	var f = 1.0 if p.facing >= 0 else -1.0
	var ko: float = r.get("ko", 0.0)
	var moving = r.get("move", 0.0) > 0.4 and not p.dead
	var step = int(floor(r.get("phase", 0.0) / (PI / 2.0))) % 4   # 4 frames for every two steps
	var by = ([0, -1, 0, -1][step] if moving else (1 if int(t * 2.5) % 2 == 1 else 0))
	if p.dash_t > 0: by = -1
	var sw = [0, 1, 0, -1][step] if moving else 0
	var white = r.get("hit", 0.0) > 0.75
	a.cur = _px_tex(a, p.outfit)
	var base = Transform2D(-f * PI / 2 * ko, _snap(p.pos)) * Transform2D(0.0, Vector2(f * PX, PX), 0.0, Vector2.ZERO)
	var L: Dictionary = a.lay
	var hold = ko < 0.1
	var aim_up = sin(p.aim) < -0.25
	var reach = _reach(p, f) if hold else Vector2.ZERO
	ci.draw_set_transform_matrix(base)
	_pxp(ci, a, "leg", L.leg_back + Vector2(0, -2 if moving and step == 1 else 0), mod, white)
	_pxp(ci, a, "leg", L.leg_front + Vector2(0, -2 if moving and step == 3 else 0), mod, white)
	_pxp(ci, a, "arm", L.arm_back + Vector2(-sw, by), mod, white)
	if hold and aim_up:   # reaching up: the weapon arm goes behind the body
		_pxp(ci, a, "arm", L.arm_front + reach + Vector2(0, by), mod, white)
		ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		weapon.call(-by * PX, true)
		ci.draw_set_transform_matrix(base)
	_pxp(ci, a, "body", L.body + Vector2(0, by), mod, white)
	if not (hold and aim_up): _pxp(ci, a, "arm", L.arm_front + reach + Vector2(sw if not hold else 0, by), mod, white)
	_pxp(ci, a, "head", L.head + Vector2(1 if p.dash_t > 0 else 0, by), mod, white)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if hold and not aim_up: weapon.call(-by * PX, false)
