extends Node
## Sprite strips exported from the web game (tools/bake). Each strip holds `n` frames of w x h world pixels,
## drawn at 2x; (ox, oy) is the anchor point (usually the feet).

var info = {}
var font_outlined: Font   # the pixel font with a 1px ink ring baked in (bitmap fonts can't draw outlines)
var px = {}       # pixel-art replacements (assets/pixel/sprites/<key>.png, 1 art pixel per 2 game units)
var px_raw = {}
var glow_tex: Texture2D      # soft round glow (used additively)
var dot_tex: Texture2D       # small hard circle for particles
var light_tex: Texture2D     # falloff for PointLight2D

func _ready() -> void:
	ThemeDB.fallback_font = load("res://assets/pixel/font/chop_pixel.fnt")   # the pixel font for everything drawn with code
	font_outlined = load("res://assets/pixel/font/chop_pixel_outline.fnt")
	var f = FileAccess.open("res://assets/sprites/manifest.json", FileAccess.READ)
	var man: Dictionary = JSON.parse_string(f.get_as_text())
	for key in man:
		var m: Dictionary = man[key]
		info[key] = {"tex": load("res://assets/sprites/%s.png" % key), "n": int(m.frames), "w": float(m.w), "h": float(m.h), "ox": float(m.ox), "oy": float(m.oy), "fps": float(m.fps)}
		var pp = "res://assets/pixel/sprites/%s.png" % key
		if ResourceLoader.exists(pp):
			px_raw[key] = load(pp)
			var ct = CanvasTexture.new(); ct.diffuse_texture = px_raw[key]; ct.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			px[key] = ct
	var ex = "res://assets/pixel/sprites/extra.json"   # pixel-only sprites (props that used to be drawn with code)
	if FileAccess.file_exists(ex):
		var xj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ex))
		for key in xj:
			var m: Dictionary = xj[key]
			px_raw[key] = load("res://assets/pixel/sprites/%s.png" % key)
			var ct = CanvasTexture.new(); ct.diffuse_texture = px_raw[key]; ct.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			px[key] = ct
			info[key] = {"tex": px_raw[key], "n": int(m.frames), "w": float(m.w), "h": float(m.h), "ox": float(m.ox), "oy": float(m.oy), "fps": float(m.fps)}
	glow_tex = _radial(64, [Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)], [0.0, 0.35, 1.0])
	dot_tex = _radial(32, [Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)], [0.0, 0.8, 1.0])
	light_tex = _radial(256, [Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)], [0.0, 0.4, 1.0])

## Text sizes snap to whole multiples of the 10 px pixel font (between them some strokes come out 1 px wide and
## some 2 px, which tires the eye), and never below 20 so it reads on a phone.
func fs(size: float) -> int:
	return maxi(20, roundi(size / 10.0) * 10)

func _radial(size: int, cols: Array, offs: Array) -> Texture2D:
	var g = Gradient.new()
	g.colors = PackedColorArray(cols)
	g.offsets = PackedFloat32Array(offs)
	var t = GradientTexture2D.new()
	t.gradient = g; t.width = size; t.height = size
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5)
	return t

## A pixel-style box: cut corners (one straight segment each, radius capped by callers at 6) and no smoothing.
func box() -> StyleBoxFlat:
	var b = StyleBoxFlat.new()
	b.corner_detail = 1
	b.anti_aliasing = false
	return b

func has(key: String) -> bool:
	return info.has(key)

func frames(key: String) -> int:
	return info[key].n if info.has(key) else 1

func frame_at(key: String, t: float) -> int:
	var s = info.get(key)
	if s == null: return 0
	return int(floor(t * s.fps)) % int(s.n)

## Draw frame `fi` of strip `key` with its anchor at `pos`.
func draw(ci: CanvasItem, key: String, pos: Vector2, fi = 0, flip = false, rot = 0.0, scl = Vector2.ONE, mod = Color.WHITE) -> void:
	var s = info.get(key)
	if s == null: return
	var n: int = s.n
	var i = posmod(fi, n)
	ci.draw_set_transform(pos, rot, Vector2(-scl.x if flip else scl.x, scl.y))
	if px.has(key): ci.draw_texture_rect_region(px[key], Rect2(-s.ox, -s.oy, s.w, s.h), Rect2(i * s.w * 0.5, 0, s.w * 0.5, s.h * 0.5), mod)
	else: ci.draw_texture_rect_region(s.tex, Rect2(-s.ox, -s.oy, s.w, s.h), Rect2(i * s.w * 2.0, 0, s.w * 2.0, s.h * 2.0), mod)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func draw_glow(ci: CanvasItem, pos: Vector2, radius: float, col: Color) -> void:
	ci.draw_texture_rect(glow_tex, Rect2(pos - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, col)
