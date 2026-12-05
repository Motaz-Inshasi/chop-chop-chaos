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
	var fr = _px_tex("%s_%s%s" % [b.kind, "p2" if b.phase2 else "", "attack" if b.state == "attack" or b.roar_t > 0 else "idle"])
	if not fr.is_empty(): _px_draw(ci, r, b, t, base, look, mod, fr)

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
	var rolling = b.kind == "fromage" and b.atk in ["roll", "shell"] and b.sub == 1
	var turn = round(b.get("roll_spin", 0.0) / (PI / 2)) * (PI / 2) if rolling else 0.0
	ci.draw_set_transform_matrix(root * Transform2D(turn, Vector2(0, -sz.y / 2)) * Transform2D(0.0, Vector2(0, sz.y / 2)))
	ci.draw_texture_rect(fr.white if white else fr.tex, Rect2(Vector2(-floor(sz.x / 2), -sz.y), sz), false, mod)
	if b.kind == "fromage":   # the hat sits on top and hops while the wheel rolls
		var hat = _px_tex("fromage_hat")
		var hop = round(absf(sin(t * 14.0)) * 4.0) if rolling else 0.0
		ci.draw_set_transform_matrix(root)
		ci.draw_texture_rect(hat.white if white else hat.tex, Rect2(Vector2(-floor(sz.x / 2) + 6, -sz.y - 9 - hop), hat.size), false, mod)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
