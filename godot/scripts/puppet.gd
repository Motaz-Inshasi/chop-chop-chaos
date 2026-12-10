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

# ------------------------------------------------------------------ chefs


## Where a chef's held weapon sits, from its feet (also used by entity_view and the menu pictures).
static func grip(p, bob: float) -> Vector2:
	var f = 1.0 if p.facing >= 0 else -1.0
	var h: Vector2 = hand_px(p.ch) + _reach(p, f)   # the front fist, pushed a pixel toward the aim
	return _snap(p.pos) - p.pos + Vector2(f * h.x, h.y) * PX + Vector2(0, -bob) + Vector2(3.0 - p.recoil * 1.5, 0).rotated(p.aim)   # the kick shoves the gun back (x1.5: user wanted more punch)

## The tip of the held gun: the pixel guns' muzzles sit about MUZZLE units ahead of the grip, level with it.
const MUZZLE = 36.0
static func muzzle(p) -> Vector2:
	return p.pos + grip(p, 0.0) + Vector2.from_angle(p.aim) * MUZZLE

## The front fist in art pixels from the feet. Read from rig.json alone, so game logic (and headless tests) can
## use it without loading the chef's textures.
static var _hand = {}
static func hand_px(id: String) -> Vector2:
	if not _hand.has(id):
		var path = "res://assets/pixel/chefs/%s/rig.json" % id
		var v = Vector2(3, -9)
		if FileAccess.file_exists(path):
			var lay: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path)).layout
			v = Vector2(lay.arm_front[0] + lay.hand[0], lay.arm_front[1] + lay.hand[1])
		_hand[id] = v
	return _hand[id]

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
	# squash & stretch, a jelly spring back to 0 (>0 wide and short, <0 tall and thin; drawn from the feet, user: the
	# chef felt stiff): stretched out through a dash, a bounce when it ends, a squat on stopping, a wobble when hit,
	# a little squat at every shot
	var dashing: bool = p.dash_t > 0 and not p.dead
	if r.get("dashing", false) and not dashing: kick(r, "sq", -5.0)
	if moving != r.get("was_moving", moving) and not moving and not dashing: kick(r, "sq", 2.2)
	if p.muzzle_t > 0.05 and not r.get("sq_fired", false): kick(r, "sq", 1.2)
	r["sq_fired"] = p.muzzle_t > 0.05
	r["dashing"] = dashing; r["was_moving"] = moving
	spring(r, "sq", 0.2 if dashing else 0.0, 520.0, 13.0, dt)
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


static func chef_draw(ci: CanvasItem, r: Dictionary, p, t: float, mod: Color, weapon: Callable) -> void:
	var look: String = p.skin if p.skin != "" else p.ch   # a legendary skin has a rig of its own
	var px = px_rig(look)
	if px.is_empty(): return
	for q in r.get("ghosts", []):
		_ghost(ci, q.pos, q.face, look, Color(1.0, 0.85, 0.75, q.a * mod.a))
	_draw_px(ci, px, r, p, t, mod, weapon)

static func _ghost(ci: CanvasItem, pos: Vector2, face: float, id: String, col: Color) -> void:
	var px = px_rig(id)
	if px.is_empty(): return
	ci.draw_set_transform_matrix(Transform2D(0.0, _snap(pos)) * Transform2D(0.0, Vector2((signf(face) if face != 0 else 1.0) * PX, PX), 0.0, Vector2.ZERO))
	for k in PX_ORDER: ci.draw_texture_rect(px.white[k.get_slice("_", 0)], Rect2(px.lay[k], px.size[k.get_slice("_", 0)]), false, col)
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
	var by = ([0, -1, 0, -1][step] if moving else (1 if fmod(t * 0.7 + p.pid * 0.31, 1.0) > 0.5 else 0))   # standing: a slow breath
	if p.dash_t > 0: by = -1
	var sw = [0, 1, 0, -1][step] if moving else 0
	var white = r.get("hit", 0.0) > 0.75
	a.cur = _px_tex(a, p.outfit)
	var hit: float = r.get("hit", 0.0)
	var q: float = clampf(r.get("sq", 0.0) + sin(hit * 22.0) * 0.14 * hit, -0.3, 0.35) * (1.0 - ko)   # squash & stretch, plus the hit wobble
	var turn: float = r.get("turn", 0.0)
	var base = Transform2D(-f * PI / 2 * ko, _snap(p.pos)) * Transform2D(0.0, Vector2(f * PX * (1.0 + q) * (1.0 - 0.3 * turn), PX * (1.0 - q * 0.8)), 0.0, Vector2.ZERO)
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
