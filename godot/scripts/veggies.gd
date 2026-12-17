class_name Veggies
extends RefCounted
## Live puppets for all 13 veggies (shapes and colours from src/art.js), drawn every frame and moved by springs:
## hops with squash and stretch, jelly wobble when hit, blinking, and parts that lag and bounce on their own
## (leaves, cherries, ears, tails, burger layers, corks, flames). See Puppet for the drawing helpers.

const INK = Color("#2b1d2e")
# how fast each veggie's idle bounce/step cycle runs (from the old drawings' timings)
const RATE = {"tomato": 7.0, "onion": 5.0, "egg": 9.0, "sausage": 22.0, "cone": 3.0, "pea": 4.0, "peaMini": 12.0,
	"jalapeno": 16.0, "burger": 5.0, "broccoli": 6.0, "carrot": 8.0, "mouse": 22.0, "bubbly": 3.0, "mimic": 6.0,
	"maki": 14.0, "shrimp": 9.0, "octopus": 5.0, "puffer": 3.0, "garlic": 5.0, "cob": 4.0, "lobster": 6.0}
const STILL = ["wind", "charge", "stun"]   # tomato states that plant its feet

static func update(r: Dictionary, e, dt: float) -> void:
	var v = Puppet.track(r, e.pos, dt)
	var spd = v.length()
	r["spd"] = spd
	var old: float = r.get("phase", e.wob)
	var phase = old + dt * RATE.get(e.kind, 6.0) * (0.7 + minf(spd, 200.0) / 200.0 * 0.6)
	if e.kind == "tomato" and e.state in STILL: phase = round(old / PI) * PI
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
## `coat` lays the veggie's silhouette over it in that colour (Captain Coco's cursed gold).
static func draw(ci: CanvasItem, r: Dictionary, e, t: float, scale: Vector2, mod: Color, coat = Color(0, 0, 0, 0)) -> void:
	var px = _px_frames(e.type)
	if not px.is_empty(): _px_draw(ci, px, r, e, t, scale, mod, coat)

# ------------------------------------------------------------------ pixel veggies
# Hand-drawn pixel frames (tools/pixel/veggies.py exports assets/pixel/veggies/<type>_<frame>.png): "idle", an
# optional "idle2" that alternates with it, and "act" for the attack state. Hops move them by whole pixels; the
# landing squash and take-off stretch are the frame resized by two pixels (so it stays on the pixel grid); a
# hit flashes it white; it turns to face where it looks.
const ACT = {"tomato": ["wind", "charge"], "onion": ["cry"], "egg": ["fuse"], "sausage": ["wind"], "broccoli": ["flex"], "carrot": ["aim"],
	"cone": ["wind"], "burger": ["hop"], "mouse": ["pounce"], "bubbly": ["shake"], "mimic": ["crouch", "leap"],
	"shrimp": ["curl", "spring"], "octopus": ["squirt"], "puffer": ["puff"], "garlic": ["wind", "spin"], "cob": ["heat", "pop"], "lobster": ["raise", "snap", "open"], "scoop": ["flee"], "tentacle": ["wind", "lash"]}
const HOP = {"tomato": 2, "onion": 1, "egg": 2, "pea": 1, "peaMini": 2, "jalapeno": 1, "burger": 1, "broccoli": 1, "carrot": 1, "mouse": 1, "mimic": 2,
	"shrimp": 2, "octopus": 1, "puffer": 1, "scoop": 2, "garlic": 1, "cob": 1, "lobster": 1}
static var _px = {}

static func _px_frames(type: String) -> Dictionary:
	if _px.has(type): return _px[type]
	var a = {}
	for fr in ["idle", "idle2", "act"]:
		var path = "res://assets/pixel/veggies/%s_%s.png" % [type, fr]
		if not ResourceLoader.exists(path): continue
		var img = (load(path) as Image).duplicate()   # imported as an Image: no texture read back from the GPU (a phone crashed doing that mid-draw)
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

static func _px_draw(ci: CanvasItem, a: Dictionary, r: Dictionary, e, t: float, scale: Vector2, mod: Color, coat: Color) -> void:
	var phase: float = r.get("phase", 0.0)
	var act = e.state in ACT.get(e.kind, []) and a.has("act")
	var fr = "act" if act else ("idle2" if a.has("idle2") and int(phase / PI) % 2 == 1 else "idle")
	var sq = _squash(phase)
	var v = "_sq" if sq.x > 1.07 else ("_st" if sq.y > 1.05 else "")
	var hop = 0.0 if act else round(absf(sin(phase)) * HOP.get(e.kind, 0))
	var ox = 0.0
	match e.state:
		"wind", "fuse", "shake", "crouch", "curl", "squirt", "puff":   # trembling before the attack
			ox = 1.0 if int(t * 30.0) % 2 == 0 else -1.0
			v = "_sq"
		"hop":
			var q = clampf(1.0 - e.st / 0.55, 0.0, 1.0)
			hop = round(sin(q * PI) * 8.0)
			v = "_sq" if q > 0.85 else ("_st" if q < 0.15 else "")
		"leap", "spring": hop = 7.0; v = "_st"
		"charge", "pounce": v = "_st"
		"stun": hop = 0.0; v = ""
	var f: Dictionary = a[fr + v]
	var face: float = r.get("face", 1.0)
	if absf(e.look.x) > 0.2: face = signf(e.look.x)
	r["face"] = face
	var k = sqrt(absf(scale.x * scale.y)) * Puppet.PX   # elite size and spawn pop, kept square so the pixels stay square
	var sz: Vector2 = f.size
	ci.draw_set_transform_matrix(Transform2D(0.0, Puppet._snap(e.pos) + Vector2(ox, -hop) * k) * Transform2D(0.0, Vector2(face * k, k), 0.0, Vector2.ZERO))
	ci.draw_texture_rect(f.white if e.flash > 0 else f.tex, Rect2(Vector2(-floor(sz.x / 2), -sz.y), sz), false, mod)
	if coat.a > 0: ci.draw_texture_rect(f.white, Rect2(Vector2(-floor(sz.x / 2), -sz.y), sz), false, coat)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if e.kind == "tomato" and e.state == "charge":   # speed lines trailing behind
		var back = -Vector2.from_angle(e.dir)
		for i in 3:
			var o = (e.pos + Vector2(0, -e.base_r) + back * (e.base_r + 6 + i * 3) + back.orthogonal() * (i - 1) * 8.0).snapped(Vector2(2, 2))
			ci.draw_rect(Rect2(o, back * (10 + i * 4) + Vector2(2, 2)).abs(), Color(1, 1, 1, 0.7 * mod.a))

# ------------------------------------------------------------------ helpers

## Landing squash and in-air stretch from the bounce phase.
static func _squash(phase: float, amt = 1.0) -> Vector2:
	var air = absf(sin(phase))
	var land = pow(1.0 - air, 6.0)
	return Vector2(1.0 + (land * 0.16 - air * 0.05) * amt, 1.0 + (-land * 0.13 + air * 0.08) * amt)
