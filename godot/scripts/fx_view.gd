extends Node2D
## Shots, particles and floating text (drawn above the characters).

const INK = Color("#2b1d2e")
const SPIN_KINDS = ["wheel", "egg", "kernel", "cleaver", "chicken", "cookie"]
const UPRIGHT = ["ghost", "gum", "steam"]   # never tilt; face the way they drift
var game
var font: Font

func _ready() -> void:
	font = ThemeDB.fallback_font

func _draw() -> void:
	var g = game
	if g.room == null: return
	for p in g.players:
		if p.dead: continue
		var hand: Vector2 = p.pos + Vector2(0, -18) + Vector2.from_angle(p.aim) * 26
		if p.beam_t > 0: _beam(hand, p.aim, p.beam_len, g.t)
		if p.charge > 0:
			var k: float = p.charge / D.WEAPONS.pressure.charge
			draw_arc(p.pos + Vector2(0, -80), 10, -PI / 2, -PI / 2 + TAU * k, 24, Color(1, 1 - k * 0.7, 1 - k * 0.8), 4)
	for b in g.pbul:
		if b.kind == "lasso" and b.owner != null: _noodle(b.owner.pos + Vector2(0, -18) + Vector2.from_angle(b.owner.aim) * 26, b.pos)
		var key: String = "pb_" + b.key
		if not Art.has(key): key = "pb_ketchup"
		var up = UPRIGHT.has(b.kind)
		var rot: float = b.rot if SPIN_KINDS.has(b.kind) else (0.0 if up else b.vel.angle())
		var sc = Vector2.ONE * (b.r / D.WEAPONS.pressure.r) if b.kind == "steam" else Vector2.ONE
		Art.draw(self, key, b.pos, 0, up and b.vel.x < 0, rot, sc, Color(1.6, 1.6, 1.6))
	for b in g.ebul:
		var rot: float = b.rot if b.kind == "leaf" else b.vel.angle()
		Art.draw(self, "eb_" + b.kind, b.pos, 0, false, rot, Vector2.ONE, Color(1.45, 1.45, 1.45))
	for p in g.parts: _part(p, g.t)
	for t in g.texts:
		var k: float = t.life / t.max
		var pop: float = 1.0 + (k - 0.85) * 3 if k > 0.85 else 1.0
		var size = int(t.size * pop)
		var a = minf(1, k * 3)
		var w = font.get_string_size(t.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var at: Vector2 = t.pos + Vector2(-w / 2, size * 0.35)
		draw_string_outline(font, at, t.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(6, int(size * 0.5)), Color(INK, a))
		draw_string(font, at, t.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(t.col, a))

func _part(p: Dictionary, t: float) -> void:
	var k: float = p.life / p.max
	var pos: Vector2 = p.pos - Vector2(0, p.z)
	match p.type:
		"dot": draw_circle(pos, p.size * (0.4 + 0.6 * k), p.col)
		"puff": draw_circle(p.pos, p.size * (1.6 - k * 0.8), Color(p.col, k * 0.8))
		"ring": draw_arc(p.pos, p.size * (1 - k) + 4, 0, TAU, 32, Color(p.col, k), maxf(1, 5 * k))
		"wave":
			draw_set_transform(p.pos, 0, Vector2(1, 0.45))
			draw_arc(Vector2.ZERO, p.size * (1 - k * 0.7), 0, TAU, 48, Color(p.col, k), maxf(1, 8 * k))
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		"star": _star(pos, p.size * (0.5 + 0.5 * k), Color(p.col, minf(1, k * 2)))
		"chunk":
			draw_set_transform(pos, p.rot, Vector2.ONE)
			var s: float = p.size
			draw_rect(Rect2(-s, -s * 0.7, s * 2, s * 1.4), Color(p.col, minf(1, k * 2.5)))
			draw_rect(Rect2(-s, -s * 0.7, s * 2, s * 1.4), Color(INK, minf(1, k * 2.5)), false, 1.6)
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		"confetti":
			draw_set_transform(pos, p.rot + p.life * 9, Vector2.ONE)
			draw_rect(Rect2(-p.size / 2, -p.size / 4, p.size, p.size / 2), Color(p.col, minf(1, k * 3)))
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		"ghost":
			draw_set_transform(p.pos + Vector2(0, -26), 0, Vector2(1, 24.0 / 14.0))
			draw_circle(Vector2.ZERO, 14, Color(p.col, k * 0.35))
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		"ember": draw_circle(pos, p.size * 0.6, Color(p.col, k))

## Microwave ray: a flickering beam with signal rings running out along it.
func _beam(from: Vector2, a: float, l: float, t: float) -> void:
	var d = Vector2.from_angle(a)
	var to: Vector2 = from + d * l
	var fl = 0.8 + 0.2 * sin(t * 50)
	draw_line(from, to, Color(1, 0.6, 0.15, 0.3), 18 * fl)
	draw_line(from, to, Color(1.4, 1.2, 0.55), 5)
	for i in 6:
		var u = fmod(t * 2.5 + i / 6.0, 1.0)
		draw_arc(from + d * l * u, 11, a - 1.1, a + 1.1, 8, Color(1, 0.9, 0.5, 0.8 * (1 - u)), 2.5)
	draw_circle(to, 10 * fl, Color(1, 0.85, 0.4, 0.6))

## Spaghetti lasso: a wobbly noodle from the chef's hand to the loop.
func _noodle(from: Vector2, to: Vector2) -> void:
	var pts = PackedVector2Array()
	var n = (to - from).orthogonal().normalized()
	for i in 11:
		var u = i / 10.0
		pts.append(from.lerp(to, u) + n * sin(u * 12 + game.t * 20) * 4 * sin(u * PI))
	draw_polyline(pts, INK, 5)
	draw_polyline(pts, Color("#ffd27a"), 2.5)

func _star(c: Vector2, r: float, col: Color) -> void:
	var pts = PackedVector2Array()
	for i in 8:
		var a = i * PI / 4 - PI / 2
		var rr = r if i % 2 == 0 else r * 0.38
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)
