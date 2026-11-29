extends Control
## Hearts, tips, weapons, partner, boss bar, mini-map, banners - and the touch controls.

const INK = Color("#2b1d2e")
const CREAM = Color("#fff4e0")
var game
var main
var font: Font
var touch = false
# touch state read by main.gd
var joy_id = -1
var joy_o = Vector2()
var joy_p = Vector2()
var fire_id = -1
var taps = []          # one-shot actions from touch: "dash", "swap", "use", "pause", "wi0".."wi3"
var _slot_rects = []

func _ready() -> void:
	font = ThemeDB.fallback_font
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_d: float) -> void:
	queue_redraw()

func move_vec() -> Vector2:
	if joy_id < 0: return Vector2.ZERO
	var d = joy_p - joy_o
	var L = d.length()
	if L < 6: return Vector2.ZERO
	return d / maxf(L, 56.0)

func _buttons() -> Dictionary:
	var s = get_viewport_rect().size
	return {
		"fire": [Vector2(s.x - 78, s.y - 78), 50.0, "FIRE", Color("#ef4b3f")],
		"dash": [Vector2(s.x - 178, s.y - 56), 36.0, "DASH", Color("#8fdcc8")],
		"swap": [Vector2(s.x - 70, s.y - 182), 30.0, "SWAP", Color("#ffc23d")],
		"use": [Vector2(s.x - 182, s.y - 150), 30.0, "USE", CREAM],
		"pause": [Vector2(s.x - 34, 34), 24.0, "II", CREAM],
	}

func _input(ev: InputEvent) -> void:
	if not main.in_play(): return
	if ev is InputEventScreenTouch:
		touch = true
		var p: Vector2 = ev.position
		if ev.pressed:
			for i in _slot_rects.size():
				if _slot_rects[i][0].has_point(p): taps.append("wi%d" % _slot_rects[i][1]); return
			var b = _buttons()
			for k in b:
				if k == "use" and (game.me == null or game.me.act == null): continue
				if p.distance_to(b[k][0]) < b[k][1] + 10:
					if k == "fire": fire_id = ev.index
					else: taps.append(k)
					return
			if p.x < get_viewport_rect().size.x * 0.6 and joy_id < 0:
				joy_id = ev.index; joy_o = p; joy_p = p
		else:
			if ev.index == joy_id: joy_id = -1
			if ev.index == fire_id: fire_id = -1
	elif ev is InputEventScreenDrag:
		if ev.index == joy_id:
			joy_p = ev.position
			var d = joy_p - joy_o
			if d.length() > 56: joy_o = joy_p - d.normalized() * 56
	elif ev is InputEventKey or ev is InputEventMouseMotion:
		if ev is InputEventMouseMotion and ev.relative.length() < 0.5: return
		touch = false

func _shape(r: Rect2, bg: Color, border: Color, bw = 3, radius = 12) -> void:
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg; sb.border_color = border; sb.set_border_width_all(bw); sb.set_corner_radius_all(radius)
	draw_style_box(sb, r)

func otext(p: Vector2, s: String, size: int, col: Color, align = 0, outline = 4) -> void:
	var w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x = p.x - (w / 2 if align == 0 else (0.0 if align < 0 else w))
	var at = Vector2(x, p.y + size * 0.35)
	draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline * 2, INK)
	draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _heart(c: Vector2, fill: float, s = 1.0) -> void:
	var info = Art.info.heart
	var tex: Texture2D = info.tex
	var w: float = info.w * s
	var h: float = info.h * s
	Art.draw(self, "heart_empty", c, 0, false, 0, Vector2(s, s))
	if fill > 0:
		draw_texture_rect_region(tex, Rect2(c.x - w / 2, c.y - h / 2, w * fill, h), Rect2(0, 0, info.w * 2 * fill, info.h * 2))

func _draw() -> void:
	var g = game
	if g == null or g.me == null or not main.in_play(): return
	var s = get_viewport_rect().size
	var me = g.me
	var L = 16.0
	var Tp = 12.0
	# hearts and tips
	var hearts = int(ceil(me.max_hp / 2.0))
	for i in hearts: _heart(Vector2(L + 14 + i * 30, Tp + 16), clampf((me.hp - i * 2) / 2.0, 0, 1), 1.5)
	Art.draw(self, "coin", Vector2(L + 12, Tp + 48), 0, false, 0, Vector2(1.3, 1.3))
	otext(Vector2(L + 28, Tp + 48), str(g.stats.coins), 20, CREAM, -1)
	# weapons: the held one big, the rest small (tap / 1-4 to switch)
	_slot_rects.clear()
	var wx = L
	var wy = Tp + 66
	var wk: String = me.weapons[me.wi]
	var rc: Color = D.RARITY[D.WEAPONS[wk].tier].col
	_shape(Rect2(wx, wy, 46, 46), Color(0.11, 0.08, 0.13, 0.75), rc, 3, 12)
	Art.draw(self, "weapon_" + wk, Vector2(wx + 8, wy + 23), 0, false, 0, Vector2(0.86, 0.86))
	var sx = wx + 52
	for i in me.weapons.size():
		if i == me.wi: continue
		var r = Rect2(sx, wy + 5, 36, 36)
		_shape(r, Color(0.11, 0.08, 0.13, 0.55), D.RARITY[D.WEAPONS[me.weapons[i]].tier].col, 2, 10)
		Art.draw(self, "weapon_" + me.weapons[i], Vector2(sx + 5, wy + 23), 0, false, 0, Vector2(0.68, 0.68))
		_slot_rects.append([r.grow(4), i])
		sx += 42
	if not touch: otext(Vector2(sx + 4, wy + 23), D.WEAPONS[wk].name, 13, rc, -1, 3)
	# partner
	if g.players.size() > 1:
		for p in g.players:
			if p == me: continue
			var col = Color(D.CHARS[p.ch].col)
			var x0 = L + hearts * 30 + 34
			_shape(Rect2(x0 - 6, Tp + 2, 46 + int(ceil(p.max_hp / 2.0)) * 17, 28), Color(0.11, 0.08, 0.13, 0.72), col, 2, 14)
			otext(Vector2(x0 + 2, Tp + 16), D.CHARS[p.ch].name.split(" ")[0].to_upper(), 11, col, -1, 3)
			if p.dead: otext(Vector2(x0 + 50, Tp + 16), "DOWN!", 12, Color("#ff6a5e") if int(g.t * 4) % 2 else CREAM, -1, 3)
			else:
				for i in int(ceil(p.max_hp / 2.0)): _heart(Vector2(x0 + 56 + i * 17, Tp + 16), clampf((p.hp - i * 2) / 2.0, 0, 1), 0.85)
	# floor title, boss bar
	if s.x >= 700: otext(Vector2(s.x / 2, Tp + 18), "FLOOR %d  ·  %s" % [g.fi + 1, D.THEME[D.THEME_KEYS[0]].name.to_upper()], 16, CREAM)
	var b = g.boss
	if b and not b.dead and not (g.cine and g.cine.kind == "intro"):
		var bw = minf(480, s.x * 0.62)
		var bx = s.x / 2 - bw / 2
		var by = Tp + 44
		otext(Vector2(s.x / 2, by), b.name.to_upper(), 17, Color("#ff8a6a") if b.phase2 else CREAM)
		_shape(Rect2(bx, by + 12, bw, 20), Color("#2a1a28"), INK, 3, 10)
		var k = clampf(b.hp / b.max_hp, 0, 1)
		b.bar_k = maxf(k, b.get("bar_k", k) - 0.004)
		if b.bar_k > k: _shape(Rect2(bx + 3, by + 15, (bw - 6) * b.bar_k, 14), CREAM, CREAM, 0, 7)
		if k > 0: _shape(Rect2(bx + 3, by + 15, (bw - 6) * k, 14), Color("#ff4a2a") if b.phase2 else Color(b.color), Color(1, 1, 1, 0.25), 1, 7)
		draw_rect(Rect2(bx + bw / 2 - 1.5, by + 13, 3, 18), INK)
		if b.get("resist_t", 0.0) > 0: otext(Vector2(bx + bw - 30, by + 44), "ARMOR UP", 12, Color("#cfe0ee"), 0, 3)
	_minimap(Vector2(s.x - 76, Tp + 8))
	# banner / cinematic / fades
	if g.banner:
		var bn = g.banner
		var a = clampf(minf(bn.t / 0.3, (bn.dur - bn.t) / 0.5), 0, 1)
		var y = s.y * 0.3
		otext(Vector2(s.x / 2, y), bn.title, int(clampf(s.x / 16, 28, 52)), Color(1, 0.87, 0.35, a), 0, 6)
		otext(Vector2(s.x / 2, y + 44), bn.sub, 20, Color(CREAM, a), 0, 4)
	if g.cine: _cine(s)
	if g.trans:
		var h: float = g.trans.dur / 2
		var a: float = g.trans.t / h if g.trans.t < h else 1.0 - (g.trans.t - h) / h
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.09, 0.06, 0.1, clampf(a, 0, 1)))
	if g.white_flash > 0: draw_rect(Rect2(Vector2.ZERO, s), Color(1, 0.98, 0.92, minf(1, g.white_flash)))
	if touch: _touch_controls(s)
	else: otext(Vector2(s.x - 34, 34), "", 1, CREAM)

func _minimap(top_right: Vector2) -> void:
	var g = game
	var seen: Array = g.rooms.filter(func(r): return r.seen)
	if seen.is_empty(): return
	var cw = 18.0
	var ch = 13.0
	var gap = 6.0
	var minx = 999
	var maxx = -999
	var miny = 999
	var maxy = -999
	for r in seen: minx = mini(minx, r.gx); maxx = maxi(maxx, r.gx); miny = mini(miny, r.gy); maxy = maxi(maxy, r.gy)
	var mw = (maxx - minx + 1) * (cw + gap) - gap
	var mh = (maxy - miny + 1) * (ch + gap) - gap
	var o = Vector2(top_right.x - mw - 50, top_right.y)
	_shape(Rect2(o.x - 8, o.y - 8, mw + 16, mh + 16), Color(0.11, 0.08, 0.13, 0.6), Color(0, 0, 0, 0), 0, 10)
	for r in seen:
		var p = o + Vector2((r.gx - minx) * (cw + gap), (r.gy - miny) * (ch + gap))
		for d in r.doors:
			var n = r.doors[d]
			if n.seen and (d == "E" or d == "S"):
				var q = o + Vector2((n.gx - minx) * (cw + gap), (n.gy - miny) * (ch + gap))
				draw_line(p + Vector2(cw, ch) / 2, q + Vector2(cw, ch) / 2, Color(1, 0.96, 0.88, 0.5), 3)
	for r in seen:
		var p = o + Vector2((r.gx - minx) * (cw + gap), (r.gy - miny) * (ch + gap))
		var col = Color("#fff4e0") if r.visited else Color(0.6, 0.55, 0.6)
		if r.type == "boss": col = Color("#ef4b3f")
		elif r.type == "treasure": col = Color("#ffc23d")
		_shape(Rect2(p, Vector2(cw, ch)), col, INK if r == g.room else Color(0, 0, 0, 0), 2 if r == g.room else 0, 3)
		if r == g.room: draw_circle(p + Vector2(cw, ch) / 2, 3, INK)

func _cine(s: Vector2) -> void:
	var g = game
	var c = g.cine
	var k = clampf(minf(c.t / 0.35, (c.dur - c.t) / 0.35), 0, 1)
	var bar = s.y * 0.1 * (1.0 - pow(1.0 - k, 3))
	draw_rect(Rect2(0, 0, s.x, bar), Color("#0c070e")); draw_rect(Rect2(0, s.y - bar, s.x, bar), Color("#0c070e"))
	if g.boss == null: return
	var title = ""
	var sub = ""
	var col = Color(g.boss.color)
	var t0 = 0.0
	var t1 = 0.0
	if c.kind == "intro": title = g.boss.name.to_upper(); sub = g.boss.title; t0 = 1.25; t1 = c.dur - 0.15
	elif c.kind == "enrage": title = "ENRAGED!"; sub = g.boss.name + " is seeing red"; col = Color("#ff3a2a"); t0 = 0.15; t1 = c.dur - 0.1
	if title == "" or c.t < t0 or c.t > t1: return
	var a = clampf(minf((c.t - t0) / 0.2, (t1 - c.t) / 0.25), 0, 1)
	otext(Vector2(s.x / 2, s.y * 0.72), title, int(clampf(s.x / 14, 30, 64)), Color(col, a), 0, 7)
	otext(Vector2(s.x / 2, s.y * 0.72 + 46), sub, 18, Color(CREAM, a), 0, 4)

func _touch_controls(s: Vector2) -> void:
	var b = _buttons()
	for k in b:
		if k == "use" and (game.me.act == null): continue
		var c: Vector2 = b[k][0]
		var r: float = b[k][1]
		var pressed: bool = (k == "fire" and fire_id >= 0)
		if k == "dash":
			draw_circle(c + Vector2(0, 4), r, INK)
			draw_circle(c, r, Color("#6d6470"))
			var cd = clampf(1.0 - game.me.dash_cd / game.me.dash_cd_max, 0, 1)
			draw_arc(c, r / 2, -PI / 2, -PI / 2 + TAU * cd, 32, b[k][3], r, false)
			draw_arc(c, r, 0, TAU, 40, INK, 4)
		else:
			draw_circle(c + Vector2(0, 0 if pressed else 4), r, INK)
			draw_circle(c + Vector2(0, 3 if pressed else 0), r - 2, Color(b[k][3], 0.92))
		var label: String = b[k][2]
		if k == "use": label = game.me.act.verb
		otext(c, label, int(r * 0.42) + 4, INK if k in ["dash", "swap", "use", "pause"] else CREAM, 0, 0 if k != "fire" else 3)
	if joy_id >= 0:
		draw_circle(joy_o, 56, Color(1, 0.96, 0.88, 0.16)); draw_arc(joy_o, 56, 0, TAU, 40, Color(1, 0.96, 0.88, 0.55), 3)
		draw_circle(joy_p, 26, Color(CREAM, 0.9)); draw_arc(joy_p, 26, 0, TAU, 32, INK, 3)
