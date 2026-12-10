extends Node2D
class_name FxView
## Shots, particles and floating text (drawn above the characters).

const INK = Color("#2b1d2e")
const SPIN_KINDS = ["wheel", "egg", "kernel", "cleaver", "chicken", "cookie", "snowball", "coin", "bola", "cutter", "dynamo"]
const UPRIGHT = ["ghost", "gum", "steam", "gingerman"]   # never tilt; face the way they drift
## Legendary skins' signature particles (D.SKIN_FX, game.skin_burst): 7x7 pixel shapes, "#" filled.
const ICONS = {
	"spark": ["...#...", "...#...", "..###..", "#######", "..###..", "...#...", "...#..."],
	"star": ["...#...", "..###..", "#######", ".#####.", "..###..", ".##.##.", ".#...#."],
	"petal": ["..##...", ".####..", ".#####.", "..#####", "...####", "....##.", "......."],
	"snow": ["#..#..#", ".#.#.#.", "..###..", "#######", "..###..", ".#.#.#.", "#..#..#"],
	"bubble": ["..###..", ".#...#.", "#.#...#", "#.....#", "#.....#", ".#...#.", "..###.."],
	"coin": ["..###..", ".##.##.", "##.#.##", "##.#.##", "##.#.##", ".##.##.", "..###.."],
	"flame": ["...#...", "..##...", "..###..", ".####..", ".#####.", ".#####.", "..###.."],
	"bolt": ["...###.", "..###..", ".###...", "#####..", "...##..", "..##...", ".##...."],
	"gear": [".#.#.#.", "#######", ".##.##.", "###.###", ".##.##.", "#######", ".#.#.#."],
	"ghost": ["..###..", ".#####.", "##.#.##", "#######", "#######", "#######", "#.#.#.#"],
	"crown": ["#..#..#", "#.###.#", "#######", "#######", ".#####.", ".......", "......."],
	"diamond": ["...#...", "..###..", ".#####.", "#######", ".#####.", "..###..", "...#..."],
	"shuriken": ["#..#...", ".#.#.##", "..###..", "##.#.#.", "...#..#", ".......", "......."],
	"leaf": ["....###", "..#####", ".#####.", "#####..", "####...", ".##....", "#......"],
	"bone": [".......", "##...##", ".#####.", ".#####.", "##...##", ".......", "......."],
	"drop": ["...#...", "..###..", ".#####.", ".#####.", "#######", ".#####.", "..###.."],
	"sun": ["#..#..#", ".#####.", ".#####.", "#######", ".#####.", ".#####.", "#..#..#"],
	"feather": [".....##", "....###", "...###.", "..###..", ".###...", ".#.....", "#......"],
	"candy": ["#.....#", "##...##", ".#####.", ".##.##.", ".#####.", "##...##", "#.....#"],
	"sand": [".#...#.", "...#...", "#.....#", "..#..#.", ".#.....", "....#..", "#..#..."],
	"moon": ["..###..", ".##....", "##.....", "##.....", "##.....", ".##....", "..###.."],
	"note": ["...####", "...#..#", "...#..#", "...#..#", ".###.##", "####.##", ".##...."],
}
const ICON_ORDER = ["spark", "star", "petal", "snow", "bubble", "coin", "flame", "bolt", "gear", "ghost", "crown", "diamond", "shuriken", "leaf", "bone", "drop", "sun", "feather", "candy", "sand", "moon", "note"]
var game
var font: Font

func _ready() -> void:
	font = ThemeDB.fallback_font

func _draw() -> void:
	var g = game
	if g.room == null: return
	for p in g.players:
		if p.dead: continue
		var hand: Vector2 = g.muzzle(p)
		var hw: Dictionary = D.WEAPONS.get(p.weapons[p.wi], {}) if p.wi < p.weapons.size() else {}
		if p.beam_t > 0:
			if hw.get("beam", {}).has("bounce"):
				for a in g.mirror_aims(p): _mirror(g.beam_path(hand, a, p.beam_len, hw.beam.bounce + (D.EVO_BOUNCE if g.evolved(p, "mirror") else 0)), g.t)
			else: _beam(hand, p.aim, p.beam_len, g.t)
		if p.charge > 0:
			var k: float = minf(1.0, p.charge / hw.get("charge", D.WEAPONS.pressure.charge))
			Px.arc(self, p.pos + Vector2(0, -80), 10, -PI / 2, -PI / 2 + TAU * k, 24, Color(1, 1 - k * 0.7, 1 - k * 0.8), 4)
		if hw.has("heat") and p.heat > 0.01:   # espresso: fills orange to red as it heats, steam-white while jammed
			Px.arc(self, p.pos + Vector2(0, -80), 10, -PI / 2, -PI / 2 + TAU * p.heat, 24, Color.WHITE if p.jam_t > 0 else Color(1, 0.75 - p.heat * 0.55, 0.25), 4)
		if hw.has("spin") and p.spin > 0.02 and p.spin < 0.99:   # spinning up
			Px.arc(self, p.pos + Vector2(0, -80), 8, -PI / 2, -PI / 2 + TAU * p.spin, 20, Color("#ffd24a"), 3)
		if hw.has("mag") and p.reload_t > 0:   # Spice Rack Revolver reloading: tap fire while the needle is in the gold
			var rk: float = clampf(1.0 - p.reload_t / hw.mag.reload, 0.0, 1.0)
			var ro: Vector2 = Px.snap(p.pos + Vector2(-24, -86))
			draw_rect(Rect2(ro - Vector2(2, 2), Vector2(52, 10)), INK)
			draw_rect(Rect2(ro, Vector2(48, 6)), Color("#5a4a50"))
			draw_rect(Rect2(ro + Vector2(48 * hw.mag.sweet[0], 0), Vector2(48 * (hw.mag.sweet[1] - hw.mag.sweet[0]), 6)), Color("#ffd23d"))
			draw_rect(Rect2(ro + Vector2(snappedf(48 * rk, 2) - 1, -2), Vector2(2, 10)), Color.WHITE)
		if (hw.has("guard") or hw.has("vac")) and p.held_shots > 0:   # Pot Lid, Crumb Vacuum: shots caught, to throw back
			draw_string(Art.font_outlined, p.pos + Vector2(-12, -84), "x%d" % p.held_shots, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#cfe8ff"))
		var seen = {}
		for uid in p.marks:   # Kitchen Katana: a red notch over each mark (stacked when a veggie is marked twice)
			var at = null
			if uid == -1 and g.boss != null: at = Vector2(g.boss.pos.x, g.boss.pos.y - g.boss.r * 2.2)
			for e in g.enemies:
				if e.uid == uid: at = e.pos + Vector2(0, -e.r * 2 - 16)
			if at == null: continue
			at += Vector2(0, -12 * seen.get(uid, 0)); seen[uid] = seen.get(uid, 0) + 1
			draw_colored_polygon(PackedVector2Array([at + Vector2(-9, -9), at + Vector2(9, -9), at + Vector2(0, 3)]), INK)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-6, -7), at + Vector2(6, -7), at + Vector2(0, 0)]), Color("#ff3045"))
	var linked = g.enemies.filter(func(e): return e.link_t > 0 and not e.dead)
	for i in range(1, linked.size()):   # Fondue Fountain: cheese strings tie the linked veggies together
		var a: Vector2 = linked[i - 1].pos + Vector2(0, -linked[i - 1].r)
		var c: Vector2 = linked[i].pos + Vector2(0, -linked[i].r)
		draw_line(a, c, INK, 5); draw_line(a, c, Color("#ffd23d"), 3)
	for gt in g.portals:   # Portal Waffles: a blue and an orange swirl
		var pc: Color = Color("#4fc3ff") if gt.i == 0 else Color("#ff9a3c")
		var fade: float = minf(1.0, gt.t)
		Px.ellipse(self, gt.pos, 30, 30, Color(0.04, 0.04, 0.1, 0.7 * fade))
		for k in 3: draw_arc(gt.pos, 28 - k * 7, g.t * (3 + k), g.t * (3 + k) + 4.2, 20, Color(pc.lightened(k * 0.2), fade), 3)
		draw_arc(gt.pos, 32, 0, TAU, 32, Color(pc, fade), 3)
	for b in g.pbul:
		if b.kind == "puddle" or b.kind == "stink": continue   # drawn on the floor by EntityView
		if b.kind == "lasso" and b.owner != null: _noodle(g.muzzle(b.owner), b.pos)
		if b.cut != null and b.mate != null:   # String Cheese Bolas
			draw_line(b.pos, b.mate.pos, INK, 5); draw_line(b.pos, b.mate.pos, Color("#fff0b0"), 3)
		if b.kind == "whip" or b.kind == "thrust":
			_whip(b)
			continue
		if b.skin != "":   # a legendary skin's own shot glows in its colour
			Px.circle(self, b.pos, b.r + 9, Color(b.col, 0.22)); Px.circle(self, b.pos, b.r + 4, Color(b.col, 0.45))
		var key: String = b.key if b.kind == "bat" else "pb_" + b.key   # a batted veggie shot keeps its look
		if not Art.has(key): key = "pb_ketchup"
		var lw: Dictionary = D.WEAPONS.get(b.key, {})
		var z = 0.0
		if lw.has("lob"):   # high in the air, with its shadow on the floor
			z = sin(PI * clampf(b.age / lw.lob.t, 0, 1)) * lw.lob.h
			Px.ellipse(self, b.pos + Vector2(0, 16), 8, 3, Color(0, 0, 0, 0.22))
		if b.kind == "gingerman": z = absf(sin(b.age * 16.0)) * 4.0   # running
		var up = UPRIGHT.has(b.kind)
		var rot: float = b.rot if SPIN_KINDS.has(b.kind) else (0.0 if up else b.vel.angle())
		var sc = Vector2.ONE
		if b.kind == "steam": sc = Vector2.ONE * (b.r / D.WEAPONS.pressure.r)
		elif b.kind == "snowball": sc = Vector2.ONE * (b.r / D.WEAPONS.ice.r)
		elif b.key == "skillet" or b.key == "sourdough" or b.key == "dynamo" or b.key == "dragonroll" or b.key == "ohio" or (b.key == "doughball" and b.kind == "wheel"): sc = Vector2.ONE * (b.r / D.WEAPONS[b.key].r)   # a hotter streak, a fatter starter, a giant okra: a bigger glob
		if b.w.has("giant"): sc *= b.w.giant   # Crepe Shuriken's giant crepe
		Art.draw(self, key, b.pos - Vector2(0, z), 0, up and b.vel.x < 0, rot, sc, Color(1.1, 1.45, 1.7) if b.kind == "snowball" else Color(1.6, 1.6, 1.6))
		for k in b.stuck.size():   # Snowball Dough: the veggies rolled up in it
			Px.circle(self, b.pos + Vector2.from_angle(b.rot + k * 2.4) * b.r * 0.62, 3.5, b.stuck[k])
		if b.lag_until > g.t:   # Lag Spike Bagel: a loading wheel over the frozen bagel
			for k in 8: Px.circle(self, b.pos + Vector2(0, -18) + Vector2.from_angle(k * TAU / 8) * 7, 1.6, Color(1, 1, 1, fposmod(k / 8.0 - g.t * 1.5, 1.0)))
	for p in g.parts: _part(p, g.t)
	for b in g.ebul:   # over the particles, so nothing hides a shot coming at you
		var rot: float = b.rot if b.kind == "leaf" else b.vel.angle()
		Art.draw(self, "eb_" + b.kind, b.pos, 0, false, rot, Vector2.ONE, Color(1.45, 1.45, 1.45))
	for t in g.texts:
		var k: float = t.life / t.max
		var pop: float = 1.0 + (k - 0.85) * 3 if k > 0.85 else 1.0
		var size = int(Art.fs(t.size) * pop)
		var a = minf(1, k * 3)
		var w = font.get_string_size(t.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var at: Vector2 = t.pos + Vector2(-w / 2, size * 0.35)
		draw_string(Art.font_outlined, at, t.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(t.col, a))

func _part(p: Dictionary, t: float) -> void:
	var k: float = p.life / p.max
	var pos: Vector2 = p.pos - Vector2(0, p.z)
	match p.type:
		"dot": Px.circle(self, pos, p.size * (0.4 + 0.6 * k), p.col)
		"puff": Px.circle(self, p.pos, p.size * (1.6 - k * 0.8), Color(p.col, k * 0.8))
		"ring": Px.arc(self, p.pos, p.size * (1 - k) + 4, 0, TAU, 32, Color(p.col, k), maxf(2, 5 * k))
		"wave": Px.ring(self, p.pos, p.size * (1 - k * 0.7), p.size * (1 - k * 0.7) * 0.45, 0, TAU, Color(p.col, k), maxf(2, 8 * k))
		"star": Px.sparkle(self, pos, p.size * (0.5 + 0.5 * k), Color(p.col, minf(1, k * 2)))
		"chunk":   # a little square bit with an ink edge
			var s = maxf(Px.PX, snappedf(p.size, Px.PX))
			var q = Px.snap(pos) - Vector2(s, s) * 0.5
			draw_rect(Rect2(q - Vector2(Px.PX, Px.PX) * 0.5, Vector2(s, s) + Vector2(Px.PX, Px.PX)), Color(INK, minf(1, k * 2.5)))
			draw_rect(Rect2(q, Vector2(s, s)), Color(p.col, minf(1, k * 2.5)))
		"confetti":   # flips between flat and upright as it tumbles
			var l = maxf(Px.PX, snappedf(p.size, Px.PX))
			var flat = int((p.rot + p.life * 9) / 1.2) % 2 == 0
			draw_rect(Rect2(Px.snap(pos), Vector2(l, Px.PX) if flat else Vector2(Px.PX, l)), Color(p.col, minf(1, k * 3)))
		"ghost": Px.ellipse(self, p.pos + Vector2(0, -26), 14, 24, Color(p.col, k * 0.35))
		"ember": Px.circle(self, pos, p.size * 0.6, Color(p.col, k))
		"slash":   # a blade's cut: a thin bright sliver along rot that thins out as it fades (it was never drawn before)
			var d: Vector2 = Vector2.from_angle(p.rot) * p.size * 0.5
			var n: Vector2 = d.orthogonal().normalized() * maxf(2.0, p.size * 0.09 * k)
			draw_colored_polygon(PackedVector2Array([pos - d, pos + n, pos + d, pos - n * 0.35]), Color(p.col, minf(1.0, k * 1.6)))
		"half": _half(p, pos, k)
		"icon":   # a skin's signature shape, an ink shadow under it, popping in and shrinking away
			var px: float = Px.PX * (1.0 if p.size < 5.0 else 1.5) * (0.6 + 0.4 * minf(1.0, k * 2.0))
			var rows: Array = ICONS[ICON_ORDER[int(p.p2.x) % ICON_ORDER.size()]]
			var o: Vector2 = Px.snap(pos) - Vector2(3.5, 3.5) * px
			var a: float = minf(1.0, k * 2.5)
			for y in 7:
				for x in 7:
					if rows[y][x] == "#": draw_rect(Rect2(o + Vector2(x, y) * px + Vector2(px, px) * 0.5, Vector2(px, px)), Color(INK, a * 0.6))
			for y in 7:
				for x in 7:
					if rows[y][x] == "#": draw_rect(Rect2(o + Vector2(x, y) * px, Vector2(px, px)), Color(p.col, a))

## One half of a chopped veggie (game._halves): its idle picture clipped by the cut through its middle, a line of
## its juice along the cut, turning about the cut's middle and fading at the end.
func _half(p: Dictionary, pos: Vector2, k: float) -> void:
	var type: String = D.ENEMY.keys()[int(p.size)]
	var px = Veggies._px_frames(type)
	if px.is_empty(): return
	var sz: Vector2 = px.idle.size
	var r = Rect2(Vector2(-floor(sz.x / 2), -sz.y), sz)
	var mid = Vector2(0, -sz.y / 2)
	var d = Vector2.from_angle(p.p2.x)
	var nrm = d.orthogonal() * signf(p.p2.y)
	var big = sz.length() * 2
	var side = PackedVector2Array([mid - d * big, mid + d * big, mid + d * big + nrm * big, mid - d * big + nrm * big])
	var cut = Geometry2D.intersect_polygons(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), side)
	if cut.is_empty(): return
	var poly: PackedVector2Array = cut[0]
	var uv = PackedVector2Array()
	for q in poly: uv.append((q - r.position) / sz)
	var sc: float = absf(p.p2.y) * Puppet.PX
	draw_set_transform_matrix(Transform2D(0.0, Puppet._snap(pos + mid * sc)) * Transform2D(p.rot, Vector2(sc, sc), 0.0, Vector2.ZERO) * Transform2D(0.0, -mid))
	var a = minf(1.0, k * 3.0)
	draw_colored_polygon(poly, Color(1, 1, 1, a), uv, px.idle.tex)
	for i in poly.size():   # the cut face: juice along the edge that lies on the cut line
		var q1: Vector2 = poly[i]
		var q2: Vector2 = poly[(i + 1) % poly.size()]
		if absf(nrm.dot(q1 - mid)) < 0.05 and absf(nrm.dot(q2 - mid)) < 0.05: draw_line(q1, q2, Color(D.ENEMY[type].juice, a), 1.0)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

## Microwave ray: a flickering beam with signal rings running out along it.
func _beam(from: Vector2, a: float, l: float, t: float) -> void:
	var d = Vector2.from_angle(a)
	var to: Vector2 = from + d * l
	var fl = 0.8 + 0.2 * sin(t * 50)
	draw_line(from, to, Color(1, 0.6, 0.15, 0.3), 18 * fl)
	draw_line(from, to, Color(1.4, 1.2, 0.55), 5)
	for i in 6:
		var u = fmod(t * 2.5 + i / 6.0, 1.0)
		Px.arc(self, from + d * l * u, 11, a - 1.1, a + 1.1, 8, Color(1, 0.9, 0.5, 0.8 * (1 - u)), 2.5)
	Px.circle(self, to, 10 * fl, Color(1, 0.85, 0.4, 0.6))

## Mirror Glaze Beam: a glossy pink line with a glint at every bounce.
func _mirror(pts: PackedVector2Array, t: float) -> void:
	var fl = 0.85 + 0.15 * sin(t * 40)
	draw_polyline(pts, Color(1, 0.35, 0.72, 0.35), 13 * fl)
	draw_polyline(pts, Color(1, 0.55, 0.85), 5)
	draw_polyline(pts, Color.WHITE, 2)
	for i in range(1, pts.size() - 1): Px.sparkle(self, pts[i], 7 * fl, Color(1, 1, 1, 0.9))
	Px.circle(self, pts[pts.size() - 1], 7 * fl, Color(1, 0.7, 0.9, 0.6))

## Noodle Whip: the noodle snaps out to full length, then goes slack.
func _whip(b) -> void:
	if b.kind == "thrust":   # Breadstick Rapier: a straight jab that shoots out and pulls back
		var to: Vector2 = b.pos + Vector2.from_angle(b.rot) * b.r * sin(PI * clampf(b.age / 0.14, 0, 1))
		draw_line(b.pos, to, INK, 9); draw_line(b.pos, to, b.col, 5)
		Px.circle(self, to, 4, Color("#fff0c8"))
		return
	var k: float = clampf(b.age / 0.06, 0, 1)
	var slack: float = clampf((b.age - 0.06) / 0.14, 0, 1)
	var d = Vector2.from_angle(b.rot)
	var n = d.orthogonal()
	var pts = PackedVector2Array()
	for i in 13:
		var u = i / 12.0
		pts.append(b.pos + d * b.r * k * u + n * sin(u * 9.0 - b.age * 40) * (2 + 9 * slack) * u)
	draw_polyline(pts, INK, 6)
	draw_polyline(pts, b.col, 3.5)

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
