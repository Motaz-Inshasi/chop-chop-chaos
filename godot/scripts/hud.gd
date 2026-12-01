extends Control
## Hearts, tips, weapons, item belt, power-up timers, ultimate meter, partner, boss bar, mini-map,
## tooltips, toasts, banners - and the touch controls.

const INK = Color("#2b1d2e")
const CREAM = Color("#fff4e0")
# first-run tutorial: [title, touch wording, keyboard wording, optional note] per step, and the touch button each step needs
const TUT_TEXT = {
	"move": ["MOVE", "Put your left thumb down and drag", "WASD or the arrow keys"],
	"shoot": ["SHOOT", "Hold the crosshair button - it aims for you. Chop the training tomato!", "Aim with the mouse, hold left click. Chop the training tomato!"],
	"dash": ["DASH", "Tap the arrows button to zip through danger", "SPACE or right click to zip through danger"],
	"weapon": ["NEW WEAPON", "Walk to the weapon and tap the hand button", "Walk to the weapon and press E", "Fancy weapons spend ENERGY (the blue bar). Your starter gun is always free."],
	"ult": ["ULTIMATE", "It's charged! Tap the glowing button", "It's charged! Press R"],
	"go": ["GO COOK!", "Clear rooms, grab loot, find the exit hatch. Floor 5 has a boss!", "Clear rooms, grab loot, find the exit hatch. Floor 5 has a boss!"],
}
const TUT_BTN = {"shoot": "fire", "dash": "dash", "weapon": "use", "ult": "ult"}
var game
var main
var font: Font
var touch = false
# touch state read by main.gd
var joy_id = -1
var joy_o = Vector2()
var joy_p = Vector2()
var fire_id = -1
var taps = []          # one-shot actions: "dash", "swap", "use", "ult", "pause", "wi0".."wi3", "item0".."item3"
var _slot_rects = []
var _belt_rects = []

func _ready() -> void:
	font = ThemeDB.fallback_font
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

# little reactions in the HUD: hearts jolt when hit and bounce when healed, tips pop and count up, the held
# weapon's slot pops on a swap
var _last_hp = -1
var _hurt_k = 0.0
var _heal_k = 0.0
var _coins_shown = 0.0
var _coin_k = 0.0
var _last_wk = ""
var _swap_k = 0.0

func _process(d: float) -> void:
	var me = game.me if game else null
	if me:
		if _last_hp >= 0 and me.hp < _last_hp: _hurt_k = 1.0
		elif _last_hp >= 0 and me.hp > _last_hp: _heal_k = 1.0
		_last_hp = me.hp
		var coins: float = game.stats.coins
		if coins > _coins_shown + 0.5: _coin_k = 1.0
		_coins_shown = coins if coins < _coins_shown else minf(coins, _coins_shown + maxf(1.0, (coins - _coins_shown) * 10.0 * d))
		var wk: String = me.weapons[me.wi]
		if _last_wk != "" and wk != _last_wk: _swap_k = 1.0
		_last_wk = wk
	_hurt_k = maxf(0.0, _hurt_k - d * 2.5)
	_heal_k = maxf(0.0, _heal_k - d * 2.0)
	_coin_k = maxf(0.0, _coin_k - d * 4.0)
	_swap_k = maxf(0.0, _swap_k - d * 4.0)
	if game and game.combo > _combo_seen: _combo_k = 1.0
	if game: _combo_seen = game.combo
	_combo_k = maxf(0.0, _combo_k - d * 5.0)
	queue_redraw()

func move_vec() -> Vector2:
	if joy_id < 0: return Vector2.ZERO
	var d = joy_p - joy_o
	var L = d.length()
	if L < 6: return Vector2.ZERO
	return d / maxf(L, 56.0)

func _buttons() -> Dictionary:
	var s = get_viewport_rect().size
	var k: float = Meta.buttons   # Settings > Buttons: each button grows or shrinks from its corner
	return {
		"fire": [s - Vector2(80, 80) * k, 50.0 * k, "FIRE", Color("#ef4b3f")],
		"dash": [s - Vector2(184, 58) * k, 36.0 * k, "DASH", Color("#8fdcc8")],
		"ult": [s - Vector2(190, 160) * k, 32.0 * k, "ULT", Color("#ffc23d")],
		"swap": [s - Vector2(74, 188) * k, 28.0 * k, "SWAP", Color("#ffc23d")],
		"use": [s - Vector2(292, 70) * k, 32.0 * k, "USE", CREAM],
		"pause": [Vector2(s.x - 34 * k, 34 * k), 24.0 * k, "II", CREAM],
	}

func _input(ev: InputEvent) -> void:
	if not main.in_play(): return
	if ev is InputEventScreenTouch:
		touch = true
		var p: Vector2 = ev.position
		if ev.pressed:
			for r in _slot_rects:
				if r[0].has_point(p):
					taps.append("wi%d" % r[1])
					return
			for r in _belt_rects:
				if r[0].has_point(p):
					taps.append("item%d" % r[1])
					return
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
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not touch:
		for r in _slot_rects:
			if r[0].has_point(ev.position):
				taps.append("wi%d" % r[1]); get_viewport().set_input_as_handled()
				return
		for r in _belt_rects:
			if r[0].has_point(ev.position):
				taps.append("item%d" % r[1]); get_viewport().set_input_as_handled()
				return

## True when the pointer is over a HUD slot (so a click there doesn't also shoot).
func over_slot(p: Vector2) -> bool:
	for r in _slot_rects + _belt_rects:
		if r[0].has_point(p): return true
	return false

# ------------------------------------------------------------------ pixel circles
# The HUD's circles and arcs are built from 2x2-unit pixels so they match the pixel art: a filled circle is a
# small image made once per size; an arc is that size's ring pixels, kept sorted by angle, drawn as blocks.
const PX = 2.0
var _discs = {}
var _rings = {}

func _pc(c: Vector2) -> Vector2:
	return Vector2(snappedf(c.x, PX), snappedf(c.y, PX))

func _disc_tex(ar: int) -> Texture2D:
	if not _discs.has(ar):
		var n = ar * 2 + 1
		var img = Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				if (x - ar) * (x - ar) + (y - ar) * (y - ar) <= ar * ar + ar * 0.8: img.set_pixel(x, y, Color.WHITE)
		_discs[ar] = Puppet._nearest(ImageTexture.create_from_image(img))
	return _discs[ar]

func _pcircle(c: Vector2, r: float, col: Color) -> void:
	var ar = maxi(1, int(round(r / PX)))
	draw_texture_rect(_disc_tex(ar), Rect2(_pc(c) - Vector2(ar + 0.5, ar + 0.5) * PX, Vector2(ar * 2 + 1, ar * 2 + 1) * PX), false, col)

## A filled circle rising from the bottom to `frac` of its height (cooldowns).
func _ppie(c: Vector2, r: float, frac: float, col: Color) -> void:
	var ar = maxi(1, int(round(r / PX)))
	var n = ar * 2 + 1
	var h = int(round(n * clampf(frac, 0.0, 1.0)))
	if h <= 0: return
	var o = _pc(c) - Vector2(ar + 0.5, ar + 0.5) * PX
	draw_texture_rect_region(_disc_tex(ar), Rect2(o + Vector2(0, (n - h) * PX), Vector2(n, h) * PX), Rect2(0, n - h, n, h), col)

func _parc(c: Vector2, r: float, a0: float, a1: float, _n: int, col: Color, w = 2.0, _aa = false) -> void:
	var ar = maxi(1, int(round(r / PX)))
	var aw = maxi(1, int(round(w / PX)))
	var key = Vector2i(ar, aw)
	if not _rings.has(key):
		var pts = []
		for y in range(-ar - aw, ar + aw + 1):
			for x in range(-ar - aw, ar + aw + 1):
				var d = sqrt(float(x * x + y * y))
				if d <= ar + aw * 0.5 and d > ar - aw * 0.5: pts.append([atan2(float(y), float(x)), Vector2(x, y)])
		pts.sort_custom(func(p, q): return p[0] < q[0])
		_rings[key] = pts
	var span = absf(a1 - a0)
	var start = minf(a0, a1)
	var o = _pc(c) - Vector2(0.5, 0.5) * PX
	for p in _rings[key]:
		if span < TAU - 0.001 and fposmod(p[0] - start, TAU) > span: continue
		draw_rect(Rect2(o + p[1] * PX, Vector2(PX, PX)), col)

func _shape(r: Rect2, bg: Color, border: Color, bw = 3, radius = 12) -> void:
	var sb = Art.box()
	sb.bg_color = bg; sb.border_color = border; sb.set_border_width_all(bw); sb.set_corner_radius_all(mini(radius, 6))
	draw_style_box(sb, r)

func otext(p: Vector2, s: String, size: int, col: Color, align = 0, outline = 4) -> void:
	var w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x = p.x - (w / 2 if align == 0 else (0.0 if align < 0 else w))
	var at = Vector2(x, p.y + size * 0.35)
	draw_string(Art.font_outlined if outline > 0 else font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _heart(c: Vector2, fill: float, s = 1.0) -> void:
	var info = Art.info.heart
	var tex: Texture2D = Art.px.get("heart", info.tex)
	var k = 0.5 if Art.px.has("heart") else 2.0   # texture pixels per game unit (pixel art or the baked sprite)
	var w: float = info.w * s
	var h: float = info.h * s
	Art.draw(self, "heart_empty", c, 0, false, 0, Vector2(s, s))
	if fill > 0:
		draw_texture_rect_region(tex, Rect2(c.x - w / 2, c.y - h / 2, w * fill, h), Rect2(0, 0, info.w * k * fill, info.h * k))

func _draw() -> void:
	var g = game
	if g == null or g.me == null or not main.in_play(): return
	var s = get_viewport_rect().size
	var me = g.me
	var L = 16.0
	var Tp = 12.0
	# hearts and tips
	var hearts = int(ceil(me.max_hp / 2.0))
	var t = Time.get_ticks_msec() / 1000.0
	for i in hearts:
		var jolt = Vector2(sin(t * 70.0 + i) * 4.0, cos(t * 55.0 + i * 2.0) * 2.0) * _hurt_k
		var hop = -absf(sin(_heal_k * PI * 2.0 + i * 0.6)) * 6.0 * _heal_k
		_heart(Vector2(L + 14 + i * 30, Tp + 16 + hop) + jolt, clampf((me.hp - i * 2) / 2.0, 0, 1), 1.5 * (1.0 + 0.2 * _heal_k))
	var cp = 1.0 + 0.45 * sin(_coin_k * PI)
	Art.draw(self, "coin", Vector2(L + 12, Tp + 48), 0, false, 0, Vector2(1.3, 1.3) * cp)
	draw_set_transform(Vector2(L + 28, Tp + 48), 0, Vector2(cp, cp))
	otext(Vector2.ZERO, str(int(_coins_shown)), 20, CREAM.lerp(Color("#ffc23d"), _coin_k), -1)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	_power_timers(Vector2(L + 92, Tp + 48))
	# weapons: the held one big, the rest small (tap to switch, or Q)
	_slot_rects.clear()
	var wx = L
	var wy = Tp + 66
	var wk: String = me.weapons[me.wi]
	var rc: Color = D.RARITY[D.WEAPONS[wk].tier].col
	var sp = 1.0 + 0.25 * sin(_swap_k * PI)   # the slot pops and the new weapon spins in on a swap
	draw_set_transform(Vector2(wx + 23, wy + 23), 0, Vector2(sp, sp))
	_shape(Rect2(-23, -23, 46, 46), Color(0.11, 0.08, 0.13, 0.75), rc, 3, 12)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	Art.draw(self, "weapon_" + wk, Vector2(wx + 8, wy + 23), 0, false, -_swap_k * 0.8, Vector2(0.86, 0.86) * sp)
	_lv_badge(Vector2(wx + 42, wy + 4), int(me.wlv.get(wk, 0)))
	var sx = wx + 52
	for i in me.weapons.size():
		if i == me.wi: continue
		var r = Rect2(sx, wy + 5, 36, 36)
		_shape(r, Color(0.11, 0.08, 0.13, 0.55), D.RARITY[D.WEAPONS[me.weapons[i]].tier].col, 2, 10)
		Art.draw(self, "weapon_" + me.weapons[i], Vector2(sx + 5, wy + 23), 0, false, 0, Vector2(0.68, 0.68))
		_lv_badge(Vector2(sx + 34, wy + 7), int(me.wlv.get(me.weapons[i], 0)))
		_slot_rects.append([r.grow(4), i])
		sx += 42
	var lvk = int(me.wlv.get(wk, 0))
	if not touch: otext(Vector2(sx + 4, wy + 23), D.WEAPONS[wk].name + (" +%d" % lvk if lvk > 0 else ""), 13, rc, -1, 3)
	# energy: blinks red when the held weapon can't afford a shot (the free starter fires instead, or only melee is left)
	var ey = wy + 52
	var dry = g.shot_weapon(me) != wk
	_shape(Rect2(L, ey, 132, 12), Color(0.11, 0.08, 0.13, 0.75), Color("#ff6a5e") if dry and int(t * 4) % 2 == 0 else Color(1, 0.96, 0.88, 0.35), 2, 6)
	var ek = clampf(me.energy / me.max_energy, 0, 1)
	if ek > 0.01: _shape(Rect2(L + 2, ey + 2, 128 * ek, 8), Color("#4fc3ff"), Color("#4fc3ff"), 0, 4)
	var etxt = "FREE" if D.shot_cost(wk) == 0 else str(int(me.energy))
	if g.shot_weapon(me) == "": etxt = "MELEE ONLY"
	otext(Vector2(L + 140, ey + 6), etxt, 12, Color("#ff9a8a") if etxt == "MELEE ONLY" else Color("#9fe0ff"), -1, 3)
	_belt(Vector2(L, wy + 70))
	if not touch: _ult_gauge(Vector2(L + 30, s.y - 44), 26.0, true)
	_partner(L + hearts * 30 + 34, Tp)
	_challenge_bar(s, Tp)
	_story_bar(s, Tp)
	_partner_arrow(s)
	# floor title, boss bar
	if s.x >= 700 and g.boss == null: otext(Vector2(s.x / 2, Tp + 18), "FLOOR %s  ·  %s%s" % [D.floor_name(g.abs_floor() + 1), g.theme.name.to_upper(), "  ·  SPICE %d" % g.spice if g.spice > 0 else ""], 16, CREAM)
	_boss_bar(s, Tp)
	_minimap(Vector2(s.x - 76, Tp + 8))
	if g.tut_step >= 0: _tutorial(s)
	_combo(s)
	if me.act != null and not g.cine and g.trans == null: _tooltip(s, me.act)
	# banner / cinematic / toast / fades
	if g.banner:
		var bn = g.banner
		var a = clampf(minf(bn.t / 0.3, (bn.dur - bn.t) / 0.5), 0, 1)
		var y = s.y * 0.3
		otext(Vector2(s.x / 2, y), bn.title, int(clampf(s.x / 16, 28, 52)), Color(1, 0.87, 0.35, a), 0, 6)
		otext(Vector2(s.x / 2, y + 44), bn.sub, 20, Color(CREAM, a), 0, 4)
	if g.toast and not g.banner: _toast(s, g.toast)
	if g.cine: _cine(s)
	if g.trans:
		var h: float = g.trans.dur / 2
		var a: float = g.trans.t / h if g.trans.t < h else 1.0 - (g.trans.t - h) / h
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.09, 0.06, 0.1, clampf(a, 0, 1)))
	if g.white_flash > 0: draw_rect(Rect2(Vector2.ZERO, s), Color(1, 0.98, 0.92, minf(0.35, g.white_flash * 0.35)))   # soft, never a full white-out
	if touch: _touch_controls(s)

func _power_timers(at: Vector2) -> void:
	var me = game.me
	var x = at.x
	for id in D.POWERUPS:
		var left: float = me.pw.get(id, 0.0)
		if left <= 0: continue
		var d: Dictionary = D.POWERUPS[id]
		var full: float = d.dur * (1.5 if me.ch == "rosa" else 1.0)
		var c = Vector2(x, at.y)
		_pcircle(c, 15, Color(0.11, 0.08, 0.13, 0.75))
		_parc(c, 15, -PI / 2, -PI / 2 + TAU * clampf(left / full, 0, 1), 28, Color(d.col), 3.5)
		if left > 2.5 or int(game.t * 8) % 2 == 0: Art.draw(self, "power_" + id, c, 0, false, 0, Vector2.ONE * 0.5)
		if id == "shield": otext(c + Vector2(10, 10), str(me.shield_hits), 11, CREAM, 0, 3)
		x += 36

func _belt(at: Vector2) -> void:
	_belt_rects.clear()
	var me = game.me
	for i in D.BELT_MAX:
		var r = Rect2(at.x + i * 42, at.y, 38, 38)
		var has: bool = i < me.belt.size()
		_shape(r, Color(0.11, 0.08, 0.13, 0.7 if has else 0.35), Color(1, 0.96, 0.88, 0.5 if has else 0.18), 2, 10)
		if has:
			game.ent_view.draw_item_icon(self, me.belt[i], r.get_center() + Vector2(0, 2), 0.72)
			_belt_rects.append([r.grow(3), i])
		if not touch: otext(r.position + Vector2(8, 8), str(i + 1), 10, Color(CREAM, 0.8 if has else 0.35), 0, 3)

## Touch buttons show pictures, not words: a crosshair (fire), speed arrows (dash), turning arrows (swap),
## a hand (take / buy / open), and pause bars.
func _btn_icon(k: String, c: Vector2, r: float) -> void:
	var w = maxf(2.5, r * 0.12)
	var lines = []   # polylines drawn cream over a thick ink edge
	match k:
		"fire":
			lines.append(Puppet.arc_pts(c, r * 0.4, 0, TAU, 28))
			for i in 4:
				var d = Vector2.from_angle(i * PI / 2)
				lines.append(PackedVector2Array([c + d * r * 0.2, c + d * r * 0.64]))
		"dash":
			for dx in [-0.2, 0.14]:
				lines.append(PackedVector2Array([c + Vector2(dx - 0.14, -0.34) * r, c + Vector2(dx + 0.16, 0) * r, c + Vector2(dx - 0.14, 0.34) * r]))
		"swap":
			for a0 in [PI * 1.1, PI * 0.1]:
				var arc = Puppet.arc_pts(c, r * 0.4, a0, a0 + PI * 0.75, 12)
				lines.append(arc)
				var e: Vector2 = arc[arc.size() - 1]
				var t = Vector2.from_angle(a0 + PI * 0.75 + PI / 2)   # the way the arc is heading at its end
				var n = t.orthogonal()
				lines.append(PackedVector2Array([e - t * r * 0.2 + n * r * 0.18, e + t * r * 0.06, e - t * r * 0.2 - n * r * 0.18]))
		"pause":
			for dx in [-0.17, 0.17]:
				draw_rect(Rect2(c + Vector2(dx - 0.08, -0.32) * r, Vector2(0.16, 0.64) * r), INK)
		"use":
			_hand(c, r)
	for pl in lines:
		draw_polyline(pl, INK, w + 4, true)
		for q in [pl[0], pl[pl.size() - 1]]: _pcircle(q, (w + 4) / 2, INK)
	for pl in lines:
		draw_polyline(pl, CREAM, w, true)
		for q in [pl[0], pl[pl.size() - 1]]: _pcircle(q, w / 2, CREAM)
	if k == "fire":
		_pcircle(c, w * 0.8 + 2, INK); _pcircle(c, w * 0.8, CREAM)

## An open hand reaching to grab: four fingers, a thumb and a palm.
func _hand(c: Vector2, r: float) -> void:
	r *= 1.2
	var skin = Color("#ffd2b0")
	for i in 4:
		var fh = [0.36, 0.44, 0.42, 0.34][i]
		Puppet.fill(self, Puppet.rrect(c.x + (-0.31 + i * 0.155) * r, c.y - (0.02 + fh) * r, 0.14 * r, (fh + 0.12) * r, 0.07 * r), skin, Color.WHITE, 2.0)
	Puppet.fill(self, Transform2D(-0.7, c + Vector2(-0.3, 0.12) * r) * Puppet.rrect(-0.07 * r, -0.26 * r, 0.14 * r, 0.3 * r, 0.07 * r), skin, Color.WHITE, 2.0)
	Puppet.fill(self, Puppet.rrect(c.x - 0.32 * r, c.y - 0.06 * r, 0.6 * r, 0.42 * r, 0.14 * r), skin, Color.WHITE, 2.0)

func _ult_gauge(c: Vector2, r: float, show_key: bool) -> void:
	var me = game.me
	var ch: Dictionary = D.CHARS[me.ch]
	var col = Color(ch.col)
	var ready: bool = me.ult >= 1 and me.ult_t <= 0 and me.ult_seq == null
	var active: bool = me.ult_t > 0 or me.ult_seq != null
	var pulse = 1.0 + (sin(game.t * 8) * 0.06 if ready else 0.0)
	_pcircle(c + Vector2(0, 4), r * pulse, INK)
	_pcircle(c, r * pulse, Color(0.2, 0.15, 0.22) if not ready else col)
	var k = me.ult_t / maxf(me.ult_dur, 0.01) if me.ult_t > 0 else me.ult
	if not ready: _parc(c, r - 4, -PI / 2, -PI / 2 + TAU * clampf(k, 0, 1), 32, col if not active else Color("#ffdf5a"), 6)
	var ia = Color(1, 1, 1, 1.0 if ready or active else 0.55)
	if Art.info.has("ult_" + me.ch): Art.draw(self, "ult_" + me.ch, c, 0, false, 0, Vector2.ONE * (r / 30.0), ia)
	elif me.ch == "pip":   # Food Fight: three little helpers
		for i in 3:
			var hx = c + Vector2((i - 1) * r * 0.36, r * 0.12)
			_pcircle(hx, r * 0.16, Color(INK, ia.a)); _pcircle(hx, r * 0.12, Color(0.97, 0.82, 0.71, ia.a))
			draw_rect(Rect2(hx.x - r * 0.12, hx.y - r * 0.38, r * 0.24, r * 0.2), Color(1, 1, 1, ia.a))
	elif me.ch == "fizz":   # Liquid Nitrogen: a snowflake
		for i in 3:
			var sd = Vector2.from_angle(i * PI / 3) * r * 0.44
			draw_line(c - sd, c + sd, Color(INK, ia.a), maxf(4.5, r * 0.17))
		for i in 3:
			var sd = Vector2.from_angle(i * PI / 3) * r * 0.44
			draw_line(c - sd, c + sd, Color(0.78, 0.94, 1.0, ia.a), maxf(2.2, r * 0.08))
	elif me.ch == "tex":   # Smoke Out: a puff of smoke
		for q in [Vector2(-0.2, 0.08), Vector2(0.2, 0.08), Vector2(0, -0.14)]: _pcircle(c + q * r, r * 0.27, Color(INK, ia.a))
		for q in [Vector2(-0.2, 0.08), Vector2(0.2, 0.08), Vector2(0, -0.14)]: _pcircle(c + q * r, r * 0.22, Color(0.86, 0.84, 0.9, ia.a))
	elif me.ch == "mei":   # Wok Tornado: a little spinning funnel
		for i in 3:
			var fr = r * (0.42 - i * 0.11)
			var fa = game.t * 6.0 + i * 1.7
			_parc(c + Vector2(0, -r * 0.18 + i * r * 0.2), fr, fa, fa + PI * 1.4, 14, Color(Color("#ff6a2a").lerp(Color("#ffd25a"), i / 2.0), ia.a), maxf(2.5, r * 0.1))
	elif me.ch == "coco":   # Caramel Glaze: a caramel drop
		var dc = c + Vector2(0, r * 0.14)
		var drop = Puppet.arc_pts(dc, r * 0.32, -0.45, PI + 0.45, 14)
		drop.append(c + Vector2(0, -r * 0.55))
		Puppet.shade(self, drop, dc, r * 0.34, Color("#c0703a"), ia, 2.5)
		Puppet.fill(self, Puppet.ell(dc + Vector2(-r * 0.12, -r * 0.08), r * 0.06, r * 0.1), Color(1, 1, 1, 0.7), ia, 0)
	_parc(c, r * pulse, 0, TAU, 40, INK, 3)
	if show_key:
		otext(c + Vector2(r + 8, -8), ch.ult, 13, col if ready else Color(CREAM, 0.7), -1, 3)
		otext(c + Vector2(r + 8, 10), "R  ·  READY!" if ready else ("ACTIVE" if active else "%d%%" % int(me.ult * 100)), 11, Color("#ffdf5a") if ready else Color(CREAM, 0.7), -1, 3)

func _partner(x0: float, Tp: float) -> void:
	var g = game
	if g.players.size() < 2: return
	for p in g.players:
		if p == g.me: continue
		var col = Color(D.CHARS[p.ch].col)
		_shape(Rect2(x0 - 6, Tp + 2, 46 + int(ceil(p.max_hp / 2.0)) * 17, 28), Color(0.11, 0.08, 0.13, 0.72), col, 2, 14)
		otext(Vector2(x0 + 2, Tp + 16), D.short_name(p.ch).to_upper(), 11, col, -1, 3)
		if p.dead: otext(Vector2(x0 + 50, Tp + 16), "DOWN!", 12, Color("#ff6a5e") if int(g.t * 4) % 2 else CREAM, -1, 3)
		else:
			for i in int(ceil(p.max_hp / 2.0)): _heart(Vector2(x0 + 56 + i * 17, Tp + 16), clampf((p.hp - i * 2) / 2.0, 0, 1), 0.85)

## A running challenge: its name, the count toward the goal and the seconds left, under the floor name.
func _challenge_bar(s: Vector2, Tp: float) -> void:
	var ch = game.room.challenge if game.room else null
	if ch == null or ch.state != "running": return
	var d: Dictionary = D.CHALLENGES[ch.kind]
	var col = Color(d.col)
	var secs = maxi(0, int(ceil(ch.t)))
	var txt = "%s  ·  %d/%d  ·  %ds" % [d.name.to_upper(), ch.n, d.goal, secs] if d.goal > 0 else "%s  ·  %ds" % [d.name.to_upper(), secs]
	var w = 300.0
	var r = Rect2(s.x / 2 - w / 2, Tp + 34, w, 34)
	_shape(r, Color(0.09, 0.06, 0.11, 0.88), col, 3, 12)
	var k = clampf(ch.t / d.t, 0, 1)
	draw_rect(Rect2(r.position.x + 8, r.end.y - 9, (w - 16) * k, 4), Color("#ff6a5e") if secs <= 5 else col)
	otext(Vector2(s.x / 2, r.position.y + 14), txt, 15, Color("#ff6a5e") if secs <= 5 and int(game.t * 4) % 2 == 0 else CREAM, 0, 3)

## Story run: the mission's progress, under the boss bar or a running challenge.
func _story_bar(s: Vector2, Tp: float) -> void:
	var st: Dictionary = game.story
	if st.is_empty(): return
	var ch = game.room.challenge if game.room else null
	var y = Tp + (54.0 if game.boss else (74.0 if ch and ch.state == "running" else 34.0))
	var w = 300.0
	var r = Rect2(s.x / 2 - w / 2, y, w, 34)
	var col = Color(D.CHARS[st.ch].col)
	_shape(r, Color(0.09, 0.06, 0.11, 0.88), col, 3, 12)
	draw_rect(Rect2(r.position.x + 8, r.end.y - 9, (w - 16) * clampf(float(st.n) / st.need, 0, 1), 4), col.lightened(0.2))
	otext(Vector2(s.x / 2, r.position.y + 14), "%s  ·  %d/%d" % [D.STORIES[st.ch].hud, st.n, st.need], 15, CREAM, 0, 3)

## Co-op: an arrow on the screen edge points at a partner out of view (red and pulsing while they're down).
func _partner_arrow(s: Vector2) -> void:
	var g = game
	var xf = g.get_viewport().get_canvas_transform()
	for p in g.players:
		if p == g.me: continue
		var sp: Vector2 = xf * (p.pos + Vector2(0, -24))
		var m = 44.0
		if Rect2(Vector2(m, m), s - Vector2(m, m) * 2).has_point(sp): continue
		var c = s / 2
		var d = sp - c
		var at = c + d * minf((s.x / 2 - m) / maxf(absf(d.x), 0.001), (s.y / 2 - m) / maxf(absf(d.y), 0.001))
		var col = Color("#ff6a5e") if p.dead else Color(D.CHARS[p.ch].col)
		var k = 1.0 + (0.18 * sin(g.t * 10.0) if p.dead else 0.0)
		draw_set_transform(at, d.angle(), Vector2(k, k))
		draw_colored_polygon(PackedVector2Array([Vector2(26, 0), Vector2(10, -11), Vector2(10, 11)]), col)
		_pcircle(Vector2.ZERO, 15, Color(0.11, 0.08, 0.13, 0.85)); _parc(Vector2.ZERO, 15, 0, TAU, 24, col, 3)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		otext(at, "!" if p.dead else D.CHARS[p.ch].name.substr(0, 1), 15, col, 0, 3)

func _boss_bar(s: Vector2, Tp: float) -> void:
	var g = game
	var b = g.boss
	if b == null or b.dead or (g.cine and g.cine.kind == "intro"): return
	var bw = minf(480, s.x * 0.5)
	var bx = s.x / 2 - bw / 2
	var by = Tp + 14
	otext(Vector2(s.x / 2, by), b.name.to_upper(), 17, Color("#ff8a6a") if b.phase2 else CREAM)
	_shape(Rect2(bx, by + 12, bw, 20), Color("#2a1a28"), INK, 3, 10)
	var k = clampf(b.hp / b.max_hp, 0, 1)
	b.bar_k = maxf(k, b.get("bar_k", k) - 0.004)
	if b.bar_k > k: _shape(Rect2(bx + 3, by + 15, (bw - 6) * b.bar_k, 14), CREAM, CREAM, 0, 7)
	if k > 0: _shape(Rect2(bx + 3, by + 15, (bw - 6) * k, 14), Color("#ff4a2a") if b.phase2 else Color(b.color), Color(1, 1, 1, 0.25), 1, 7)
	draw_rect(Rect2(bx + bw / 2 - 1.5, by + 13, 3, 18), INK)
	if b.get("resist_t", 0.0) > 0: otext(Vector2(bx + bw - 30, by + 44), "ARMOR UP", 12, Color("#cfe0ee"), 0, 3)

func _minimap(top_right: Vector2) -> void:
	var g = game
	var seen: Array = g.rooms.filter(func(r): return r.seen)
	if seen.is_empty(): return
	var cw = 24.0
	var ch = 18.0
	var gap = 6.0
	var minx = 999
	var maxx = -999
	var miny = 999
	var maxy = -999
	for r in seen:
		minx = mini(minx, r.gx); maxx = maxi(maxx, r.gx); miny = mini(miny, r.gy); maxy = maxi(maxy, r.gy)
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
		_shape(Rect2(p, Vector2(cw, ch)), col, INK if r == g.room else Color(0, 0, 0, 0), 2 if r == g.room else 0, 3)
		var mid = p + Vector2(cw, ch) / 2
		if not _map_icon(r.type, mid) and r == g.room: _pcircle(mid, 3, INK)

## A room's kind on the mini-map as a tiny picture, so nobody has to learn colours: coin = shop, chest = treasure,
## skull = boss, arrow = the way down, star = secret, flame = altar, bell = challenge. False when it has none.
func _map_icon(kind: String, c: Vector2) -> bool:
	match kind:
		"shop":
			_pcircle(c, 6.5, INK); _pcircle(c, 5.0, Color("#ffc23d")); _parc(c, 2.8, 0, TAU, 12, Color("#b87a12"), 1.5)
		"treasure":
			_map_poly([c + Vector2(-7, -2), c + Vector2(7, -2), c + Vector2(7, 5), c + Vector2(-7, 5)], Color("#a86d36"))
			_map_poly([c + Vector2(-7, -2), c + Vector2(-5, -6), c + Vector2(5, -6), c + Vector2(7, -2)], Color("#c98a4a"))
			draw_rect(Rect2(c.x - 1.5, c.y - 3, 3, 4), Color("#ffdf5a"))
		"boss":
			_pcircle(c + Vector2(0, -1), 6.2, INK); _pcircle(c + Vector2(0, -1), 5.0, Color("#f4efe6"))
			_map_poly([c + Vector2(-3.5, 2), c + Vector2(3.5, 2), c + Vector2(3.5, 6), c + Vector2(-3.5, 6)], Color("#f4efe6"))
			_pcircle(c + Vector2(-2, -1.5), 1.6, INK); _pcircle(c + Vector2(2, -1.5), 1.6, INK)
		"exit":
			_map_poly([c + Vector2(-2, -7), c + Vector2(2, -7), c + Vector2(2, -1), c + Vector2(6, -1), c + Vector2(0, 6), c + Vector2(-6, -1), c + Vector2(-2, -1)], Color("#b48cff"))
		"secret":
			var st = []
			for i in 10: st.append(c + Vector2.from_angle(-PI / 2 + i * PI / 5) * (7.0 if i % 2 == 0 else 3.0))
			_map_poly(st, Color("#ffdf5a"))
		"altar":
			_map_poly([c + Vector2(0, -7), c + Vector2(4, -1), c + Vector2(4.5, 2.5), c + Vector2(2.5, 5.5), c + Vector2(-2.5, 5.5), c + Vector2(-4.5, 2.5), c + Vector2(-4, -1)], Color("#ff7ab0"))
			_pcircle(c + Vector2(0, 2.5), 2.0, Color("#ffe9a0"))
		"challenge":
			var dome = [c + Vector2(-7, 3)]
			for i in 9: dome.append(c + Vector2(0, 3) + Vector2.from_angle(PI + i * PI / 8) * 6.0)
			dome.append(c + Vector2(7, 3))
			_map_poly(dome, Color("#ffcf4a"))
			draw_rect(Rect2(c.x - 7.5, c.y + 3, 15, 2.5), INK); _pcircle(c + Vector2(0, -4), 1.8, INK)
		_:
			return false
	return true

func _map_poly(pts: Array, fill: Color) -> void:
	var q = PackedVector2Array(pts)
	draw_colored_polygon(q, fill)
	q.append(q[0])
	draw_polyline(q, INK, 1.5, true)

func _wrap(s: String, size: int, max_w: float) -> Array:
	var out = []
	var line = ""
	for w in s.split(" "):
		var test = w if line == "" else line + " " + w
		if font.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w and line != "":
			out.append(line); line = w
		else: line = test
	if line != "": out.append(line)
	return out

## What you're standing next to: a weapon to take or swap, or something to buy.
## The info box for an altar's pact or the shop's slot machine.
func _tooltip_box(s: Vector2, a: Dictionary, key: String) -> void:
	var g = game
	var title: String
	var tcol: Color
	var tag: String
	var body = []
	var foot: String
	var foot_col = Color("#ffdf5a")
	if a.kind == "challenge":
		var cd: Dictionary = D.CHALLENGES[g.room.challenge.kind]
		title = cd.name; tcol = Color(cd.col); tag = "CHALLENGE ROOM  ·  ONE TRY"
		body = [D.challenge_text(g.room.challenge.kind), "Win: a treasure chest."]
		foot = key + "RING THE BELL"
	elif a.kind == "altar":
		var pact: Dictionary = D.PACTS[g.room.altar.pact]
		title = pact.name; tcol = Color(pact.col); tag = "ALTAR  ·  ONE PACT ONLY"
		body = ["PRICE:  " + pact.cost, "GIFT:  " + pact.gain]
		foot = key + "ACCEPT THE PACT"
	else:
		title = "Lucky Spoon Slots"; tcol = Color("#ffc23d"); tag = "SLOT MACHINE"
		body = ["Three alike: big prizes (a star is a jackpot weapon)", "A pair: 12 tips back"]
		var afford: bool = g.stats.coins >= g.slot_cost()
		foot = key + "SPIN  ·  %d tips" % g.slot_cost() + ("" if afford else "  (you have %d)" % g.stats.coins)
		if not afford: foot_col = Color("#ff6a5e")
	var w = 284.0
	var lines = []
	for b in body: lines.append_array(_wrap(b, 12, w - 24))
	var h = 46 + lines.size() * 16 + 26
	var sp: Vector2 = g.get_viewport().get_canvas_transform() * Vector2(a.x, a.y)
	var x = clampf(sp.x - w / 2, 8, s.x - w - 8)
	var y = clampf(sp.y - h - 8, 8, s.y - h - 8)
	_shape(Rect2(x, y, w, h), Color(0.09, 0.06, 0.11, 0.92), tcol, 3, 14)
	otext(Vector2(x + 12, y + 18), title, 17, tcol, -1, 3)
	draw_string(font, Vector2(x + 12, y + 41), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, tcol)
	for i in lines.size(): draw_string(font, Vector2(x + 12, y + 60 + i * 16), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, CREAM)
	draw_string(font, Vector2(x + 12, y + h - 11), foot, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, foot_col)

func _tooltip(s: Vector2, a: Dictionary) -> void:
	var g = game
	var me = g.me
	var title = ""
	var tcol = CREAM
	var tag = ""
	var body = []
	var foot = ""
	var foot_col = Color("#ffdf5a")
	var key = "TAP " if touch else "[E] "
	var wid = ""
	if a.kind == "altar" or a.kind == "slot" or a.kind == "challenge":
		_tooltip_box(s, a, key)
		return
	if a.kind == "weapon": wid = a.id
	elif a.get("item_kind", "") == "weapon": wid = a.id
	if wid != "":
		var d: Dictionary = D.WEAPONS[wid]
		title = d.name; tcol = D.RARITY[d.tier].col; tag = D.RARITY[d.tier].name.to_upper()
		body.append("DMG %s%s   ·   RATE %s/s" % [g.fmt(d.dmg), (" x%d" % d.count) if d.count > 1 else "", g.fmt(d.rate)])
		if me.weapons.has(wid):
			var lv = int(me.wlv.get(wid, 0))
			body.append("MAXED - trade it for %d tips" % D.MAXED_TIPS if lv >= D.WEAPON_MAX_LV else "UPGRADE yours +%d -> +%d: +25%% damage, +10%% fire rate" % [lv, lv + 1])
		var cost = D.shot_cost(wid)
		body.append("ENERGY  FREE" if cost == 0 else "ENERGY  %s per shot" % g.fmt(cost))
		body.append(d.trait)
	else:
		var inf = D.item_info(a.id)
		title = inf.name; tcol = Color(inf.col); tag = "INSTANT" if a.id == "heart" else "BELT ITEM"
		body.append(inf.desc)
	if a.kind == "weapon":
		foot = key + a.verb + ((" for your " + D.WEAPONS[me.weapons[me.wi]].name) if a.verb == "SWAP" else "")
	else:
		var afford: bool = g.stats.coins >= a.price
		foot = key + "BUY  ·  %d tips" % a.price + ("" if afford else "  (you have %d)" % g.stats.coins)
		if not afford: foot_col = Color("#ff6a5e")
	var w = 264.0
	var lines = []
	for b in body: lines.append_array(_wrap(b, 12, w - 24))
	var h = 46 + lines.size() * 16 + 26
	var sp: Vector2 = g.get_viewport().get_canvas_transform() * Vector2(a.x, a.y)
	var x = clampf(sp.x - w / 2, 8, s.x - w - 8)
	var y = clampf(sp.y - h - 8, 8, s.y - h - 8)
	_shape(Rect2(x, y, w, h), Color(0.09, 0.06, 0.11, 0.92), tcol, 3, 14)
	otext(Vector2(x + 12, y + 18), title, 17, tcol, -1, 3)
	draw_string(font, Vector2(x + 12, y + 41), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, tcol)
	for i in lines.size(): draw_string(font, Vector2(x + 12, y + 60 + i * 16), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, CREAM)
	draw_string(font, Vector2(x + 12, y + h - 11), foot, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, foot_col)

func _toast(s: Vector2, t: Dictionary) -> void:
	var a = clampf(minf(t.t / 0.15, (t.dur - t.t) / 0.4), 0, 1)
	var pop = 1.0 + maxf(0, 0.15 - t.t) * 2
	var y = s.y * 0.24
	otext(Vector2(s.x / 2, y), t.title, int(34 * pop), Color(t.col, a), 0, 6)
	otext(Vector2(s.x / 2, y + 36), t.sub, 16, Color(CREAM, a), 0, 4)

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
	if c.kind == "intro":
		title = g.boss.name.to_upper(); sub = g.boss.title; t0 = 1.25; t1 = c.dur - 0.15
	elif c.kind == "enrage":
		title = "ENRAGED!"; sub = g.boss.name + " is seeing red"; col = Color("#ff3a2a"); t0 = 0.15; t1 = c.dur - 0.1
	if title == "" or c.t < t0 or c.t > t1: return
	var a = clampf(minf((c.t - t0) / 0.2, (t1 - c.t) / 0.25), 0, 1)
	otext(Vector2(s.x / 2, s.y * 0.72), title, int(clampf(s.x / 14, 30, 64)), Color(col, a), 0, 7)
	otext(Vector2(s.x / 2, s.y * 0.72 + 46), sub, 18, Color(CREAM, a), 0, 4)

var _combo_seen = 0
var _combo_k = 0.0   # pop on each kill in a chain

## The combo meter under the minimap: the count, its tier name in the tier colour, and the time left to keep it.
func _combo(s: Vector2) -> void:
	var g = game
	if g.combo < 2: return
	var tier = D.combo_tier(g.combo)
	var col: Color = Color(tier[2]) if tier.size() else CREAM
	var k = clampf(g.combo_t / D.COMBO_TIME, 0.0, 1.0)
	var pop = 1.0 + 0.4 * _combo_k
	var at = Vector2(s.x - 26, 168)
	draw_set_transform(at, -0.05, Vector2(pop, pop))
	otext(Vector2(0, -6), "x%d" % g.combo, 36 + mini(g.combo, 50) / 5, col, 1, 5)
	otext(Vector2(0, 22), tier[1] if tier.size() else "COMBO", 14, col, 1, 3)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	_shape(Rect2(at.x - 96, at.y + 38, 96, 8), Color(0.11, 0.08, 0.13, 0.7), Color(INK, 0.6), 1, 4)
	if k > 0.02: _shape(Rect2(at.x - 96 + 1, at.y + 39, 94 * k, 6), Color(col, 0.95), Color(col, 0.0), 0, 3)

## A gold "+N" coin on an upgraded weapon's slot.
func _lv_badge(c: Vector2, lv: int) -> void:
	if lv <= 0: return
	_pcircle(c, 9, INK); _pcircle(c, 7.5, Color("#ffdf5a"))
	otext(c + Vector2(0, -1), "+%d" % lv, 11, INK, 0, 0)

## First-run tutorial card under the floor title: the step, and what to do, worded for touch or keyboard.
func _tutorial(s: Vector2) -> void:
	var tx: Array = TUT_TEXT[game.TUT[game.tut_step]]
	var w = minf(540.0, s.x - 300)
	var pop = 1.0 + 0.15 * maxf(0.0, 1.0 - game.tut_t * 4)   # pops on each new step
	var h = 100.0 if tx.size() > 3 else 80.0
	draw_set_transform(Vector2(s.x / 2, 96), 0, Vector2(pop, pop))
	_shape(Rect2(-w / 2, -40, w, h), Color(0.09, 0.06, 0.11, 0.88), Color("#ffdf5a"), 3, 16)
	otext(Vector2(-w / 2 + 14, -26), "TUTORIAL %d/%d" % [game.tut_step + 1, game.TUT.size()], 11, Color("#ffdf5a"), -1, 2)
	otext(Vector2(0, -12), tx[0], 24, Color("#ffdf5a"), 0, 4)
	otext(Vector2(0, 18), tx[1 if touch else 2], 14, CREAM, 0, 3)
	if tx.size() > 3: otext(Vector2(0, 40), tx[3], 13, Color("#9fe0ff"), 0, 3)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _touch_controls(s: Vector2) -> void:
	var b = _buttons()
	var hint = TUT_BTN.get(game.TUT[game.tut_step], "") if game.tut_step >= 0 else ""
	for k in b:
		if k == "use" and (game.me.act == null): continue
		var c: Vector2 = b[k][0]
		var r: float = b[k][1]
		if k == hint: _parc(c, r + 9 + 4 * sin(Time.get_ticks_msec() / 150.0), 0, TAU, 40, Color("#ffdf5a"), 4)   # the tutorial points at it
		if k == "ult":
			_ult_gauge(c, r, false)
			continue
		var pressed: bool = (k == "fire" and fire_id >= 0)
		if k == "dash":
			_pcircle(c + Vector2(0, 4), r, INK)
			_pcircle(c, r, Color("#6d6470"))
			var cd = clampf(1.0 - game.me.dash_cd / game.me.dash_cd_max, 0, 1)
			_ppie(c, r, cd, b[k][3])   # the dash recharges filling up from the bottom
			_parc(c, r, 0, TAU, 40, INK, 4)
		else:
			_pcircle(c + Vector2(0, 0 if pressed else 4), r, INK)
			_pcircle(c + Vector2(0, 3 if pressed else 0), r - 2, Color(b[k][3], 0.92))
		_btn_icon(k, c + Vector2(0, 3 if pressed else 0), r)
	if joy_id >= 0:
		_pcircle(joy_o, 56, Color(1, 0.96, 0.88, 0.16)); _parc(joy_o, 56, 0, TAU, 40, Color(1, 0.96, 0.88, 0.55), 3)
		_pcircle(joy_p, 26, Color(CREAM, 0.9)); _parc(joy_p, 26, 0, TAU, 32, INK, 3)
