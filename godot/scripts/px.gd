class_name Px
extends RefCounted
## Pixel-art shapes for everything drawn with code (HUD, effects, telegraphs, splats, fire): every shape is made
## of 2x2-unit pixels (PX, the same grid as the pixel sprites). A filled circle or ellipse is a small image made
## once per size; a ring's pixels are kept sorted by angle, so an arc can show progress pixel by pixel.

const PX = 2.0
const INK = Color("#1b1420")
static var _fills = {}   # Vector2i(rx, ry) in art pixels -> texture
static var _rings = {}   # Vector3i(rx, ry, width) -> [[angle, Vector2(x, y)], ...]

static func snap(v: Vector2) -> Vector2:
	return Vector2(snappedf(v.x, PX), snappedf(v.y, PX))

static func _fill_tex(ax: int, ay: int) -> Texture2D:
	var key = Vector2i(ax, ay)
	if not _fills.has(key):
		if _fills.size() > 400: _fills.clear()   # growing warnings make many sizes; they come back quickly
		var w = ax * 2 + 1
		var h = ay * 2 + 1
		var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
		for y in h:
			for x in w:
				var dx = (x - ax) / (ax + 0.45)
				var dy = (y - ay) / (ay + 0.45)
				if dx * dx + dy * dy <= 1.0: img.set_pixel(x, y, Color.WHITE)
		_fills[key] = Puppet._nearest(ImageTexture.create_from_image(img))
	return _fills[key]

static func ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	if rx <= 0.1 or ry <= 0.1: return
	var ax = int(round(rx / PX))
	var ay = int(round(ry / PX))
	ci.draw_texture_rect(_fill_tex(ax, ay), Rect2(snap(c) - Vector2(ax + 0.5, ay + 0.5) * PX, Vector2(ax * 2 + 1, ay * 2 + 1) * PX), false, col)

## Same arguments as CanvasItem.draw_circle.
static func circle(ci: CanvasItem, c: Vector2, r: float, col: Color, _filled = true, _w = -1.0, _aa = false) -> void:
	ellipse(ci, c, r, r, col)

## A filled circle rising from the bottom to `frac` of its height (cooldowns).
static func fill_up(ci: CanvasItem, c: Vector2, r: float, frac: float, col: Color) -> void:
	var ar = maxi(1, int(round(r / PX)))
	var n = ar * 2 + 1
	var h = int(round(n * clampf(frac, 0.0, 1.0)))
	if h <= 0: return
	var o = snap(c) - Vector2(ar + 0.5, ar + 0.5) * PX
	ci.draw_texture_rect_region(_fill_tex(ar, ar), Rect2(o + Vector2(0, (n - h) * PX), Vector2(n, h) * PX), Rect2(0, n - h, n, h), col)

## The outline of an ellipse from angle a0 to a1, `w` game units thick; `dash` > 0 leaves gaps every dash radians.
static func ring(ci: CanvasItem, c: Vector2, rx: float, ry: float, a0: float, a1: float, col: Color, w = 2.0, dash = 0.0) -> void:
	if rx <= 0.1 or ry <= 0.1: return
	var ax = maxi(1, int(round(rx / PX)))
	var ay = maxi(1, int(round(ry / PX)))
	var aw = maxi(1, int(round(w / PX)))
	if ax + ay > BIG_RING:   # room-wide waves: a pixel ring that size is ~100k cells to work out, every frame it grows
		_big_ring(ci, snap(c), rx, ry, a0, a1, col, aw * PX, dash)
		return
	var key = Vector3i(ax, ay, aw)
	if not _rings.has(key):
		if _rings.size() > 400: _rings.clear()
		var pts = []
		var mid = (ax + ay) * 0.5
		for y in range(-ay - aw, ay + aw + 1):
			for x in range(-ax - aw, ax + aw + 1):
				var d = sqrt(pow(x / float(ax), 2) + pow(y / float(ay), 2)) * mid   # distance in "radius" pixels
				if d <= mid + aw * 0.5 and d > mid - aw * 0.5: pts.append([atan2(float(y) * ax / ay, float(x)), Vector2(x, y)])
		pts.sort_custom(func(p, q): return p[0] < q[0])
		_rings[key] = pts
	var span = absf(a1 - a0)
	var start = minf(a0, a1)
	var o = snap(c) - Vector2(0.5, 0.5) * PX
	for p in _rings[key]:
		var a = fposmod(p[0] - start, TAU)
		if span < TAU - 0.001 and a > span: continue
		if dash > 0 and int(a / dash) % 2 == 1: continue
		ci.draw_rect(Rect2(o + p[1] * PX, Vector2(PX, PX)), col)

const BIG_RING = 120   # rx + ry in art pixels above which a ring is drawn as line segments

## A big ring (or arc, or dashed ring) as up to 180 short pixel-snapped segments, same angles as ring().
static func _big_ring(ci: CanvasItem, c: Vector2, rx: float, ry: float, a0: float, a1: float, col: Color, w: float, dash: float) -> void:
	var span = minf(absf(a1 - a0), TAU)
	var start = minf(a0, a1)
	var n = clampi(int(TAU * sqrt((rx * rx + ry * ry) * 0.5) * span / TAU / 10.0), 12, 180)
	var pts = PackedVector2Array()
	for i in n + 1:
		var a = start + span * i / n
		if dash > 0 and int((a - start) / dash) % 2 == 1:
			if pts.size() > 1: ci.draw_polyline(pts, col, w)
			pts.clear()
			continue
		pts.append(snap(c + Vector2(cos(a) * rx, sin(a) * ry)))
	if pts.size() > 1: ci.draw_polyline(pts, col, w)

## Same arguments as CanvasItem.draw_arc (a circular arc).
static func arc(ci: CanvasItem, c: Vector2, r: float, a0: float, a1: float, _n: int, col: Color, w = -1.0, _aa = false) -> void:
	ring(ci, c, r, r, a0, a1, col, maxf(PX, w))

## A pixel sparkle: a plus sign `r` units long each way.
static func sparkle(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var p = snap(c)
	var l = maxf(PX, snappedf(r, PX))
	ci.draw_rect(Rect2(p.x - l, p.y, l * 2 + PX, PX), col)
	ci.draw_rect(Rect2(p.x, p.y - l, PX, l * 2 + PX), col)

## A flame tongue standing on `base`: stacked rows narrowing to a point.
static func flame(ci: CanvasItem, base: Vector2, w: float, h: float, col: Color) -> void:
	var b = snap(base)
	var rows = maxi(1, int(round(h / PX)))
	for j in rows:
		var half = snappedf(w * 0.5 * (1.0 - float(j) / rows), PX)
		if half <= 0: half = PX * 0.5
		ci.draw_rect(Rect2(b.x - half, b.y - (j + 1) * PX, half * 2, PX), col)

## Weapon effect icons (D.effects): 7x7 pixel pictures, a = main colour, b = highlight.
const FX_ICON = {
	"burn": ["#ff5a2a", "#ffd23d", "...a...", "..aa...", "..aba.a", ".aabbaa", ".abbba.", "aabbbaa", ".aaaaa."],
	"chain": ["#ffe23a", "#ffffff", "...aaa.", "..aab..", ".aab...", ".aaaaa.", "...aa..", "..aa...", ".a....."],
	"ice": ["#9fe6ff", "#ffffff", "...a...", ".a.a.a.", "..aba..", "aabbbaa", "..aba..", ".a.a.a.", "...a..."],
	"explode": ["#ff8a2a", "#fff1b0", "a..a..a", ".aaaaa.", ".abbba.", "aabbbaa", ".abbba.", ".aaaaa.", "a..a..a"],
	"stun": ["#ffdf5a", "#ffffff", "...a...", "...a...", "aaabaaa", ".aaaaa.", "..aaa..", ".aa.aa.", ".a...a."],
	"homing": ["#ff4a6a", "#ffffff", "..aaa..", ".a...a.", "a..b..a", "a.bbb.a", "a..b..a", ".a...a.", "..aaa.."],
	"pierce": ["#e8e8e8", "#a07ab0", "..b....", "..b.a..", "..b.aa.", "aaaaaaa", "..b.aa.", "..b.a..", "..b...."],
	"bounce": ["#7fbf4d", "#b9c2cc", ".......", "a.....a", ".a...a.", "..a.a..", "...a...", ".......", "bbbbbbb"],
	"pull": ["#ff4a4a", "#e8e8e8", ".aaaaa.", "aaaaaaa", "aa...aa", "aa...aa", "aa...aa", "bb...bb", "bb...bb"],
	"knock": ["#ffb03a", "#ffffff", ".......", "a..a...", ".a..a..", "..a..a.", ".a..a..", "a..a...", "......."],
	"split": ["#ff8ad8", "#ffffff", "......a", ".....a.", "....a..", "aaaab..", "....a..", ".....a.", "......a"],
}
const FX_NAME = {"burn": "BURNS", "chain": "CHAINS", "ice": "CHILLS", "explode": "BLASTS", "stun": "STUNS", "homing": "HOMING",
	"pierce": "PIERCES", "bounce": "BOUNCES", "pull": "PULLS", "knock": "KNOCKBACK", "split": "SPLITS"}

## One effect icon on a dark tile, top-left at `at`; each art pixel is `s` units, so the tile is 9 * s wide.
static func fx_icon(ci: CanvasItem, kind: String, at: Vector2, s = 2.0) -> void:
	var ic: Array = FX_ICON[kind]
	ci.draw_rect(Rect2(at, Vector2(9, 9) * s), INK)
	ci.draw_rect(Rect2(at + Vector2(s, s) * 0.5, Vector2(8, 8) * s), Color(0.16, 0.11, 0.19))
	for y in 7:
		var row: String = ic[2 + y]
		for x in 7:
			if row[x] != ".": ci.draw_rect(Rect2(at + Vector2(x + 1, y + 1) * s, Vector2(s, s)), Color(ic[0] if row[x] == "a" else ic[1]))
