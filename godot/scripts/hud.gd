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
	"go": ["GO COOK!", "Clear rooms, grab loot, find the exit hatch. Each kitchen ends with a boss!", "Clear rooms, grab loot, find the exit hatch. Each kitchen ends with a boss!"],
}
const TUT_BTN = {"shoot": "fire", "dash": "dash", "weapon": "fire", "ult": "ult"}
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
var belt_id = -1     # touch index holding the potion button open (-1: closed)
var belt_pick = -1   # the open potion bubble under that finger (-1: none, lifting the finger cancels)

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
	if main: main.fit_safe(self)   # inside the notch and the rounded corners; everything below is drawn and touched in this rect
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

## Where the fixed stick sits (Settings > Joystick: Fixed): the bottom-left corner, grown with the buttons.
func stick_home() -> Vector2:
	return Vector2(120 * Meta.buttons, size.y - 120 * Meta.buttons)

func _buttons() -> Dictionary:
	var s = size
	var k: float = Meta.buttons   # Settings > Buttons: each button grows or shrinks from its corner
	return {
		"fire": [s - Vector2(80, 80) * k, 50.0 * k, "FIRE", Color("#ef4b3f")],
		"dash": [s - Vector2(184, 58) * k, 36.0 * k, "DASH", Color("#8fdcc8")],
		"ult": [s - Vector2(190, 160) * k, 32.0 * k, "ULT", Color("#ffc23d")],
		"swap": [s - Vector2(74, 188) * k, 28.0 * k, "SWAP", Color("#ffc23d")],
		"belt": [s - Vector2(86, 290) * k, 42.0 * k, "", CREAM],   # the potions, one per quarter (_belt_pie)
		"pause": [Vector2(s.x - 34 * k, 34 * k), 24.0 * k, "II", CREAM],
	}.merged({"fin": [s - Vector2(290, 120) * k, 34.0 * k, "", Color("#ff3045")]} if main.game.me != null and (main.game.fin_ready(main.game.me) or main.game.evo_ready(main.game.me)) else {})   # EVOLVE when a mythic's bar is full; an evolved one's finisher while a boss is up

func _input(ev: InputEvent) -> void:
	if not main.in_play():   # paused or in a menu: the finger's lift never reaches us, so let go of everything held (user: the stick stayed stuck after Settings)
		joy_id = -1; fire_id = -1; belt_id = -1; belt_pick = -1
		return
	ev = make_input_local(ev)   # screen to HUD: the HUD is inset by the notch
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
				if k == "belt" and (game.me == null or game.me.belt.is_empty()): continue
				if p.distance_to(b[k][0]) < b[k][1] + 10:
					if k == "belt": belt_id = ev.index; belt_pick = -1   # hold, slide to a potion, lift to drink it
					elif k == "fire" and game.me != null and game.me.act != null: taps.append("use")   # something in reach: the fire button picks it up, buys it, goes down...
					elif k == "fire": fire_id = ev.index
					else: taps.append(k)
					return
			if Meta.stick_fixed and joy_id < 0:   # a fixed stick: only a touch on or near it takes it, and it stays put
				if p.distance_to(stick_home()) < 56 * 2 * Meta.buttons: joy_id = ev.index; joy_o = stick_home(); joy_p = p
			elif p.x < size.x * 0.6 and joy_id < 0:
				joy_id = ev.index; joy_o = p; joy_p = p
		else:
			if ev.index == joy_id: joy_id = -1
			if ev.index == fire_id: fire_id = -1
			if ev.index == belt_id:
				if belt_pick >= 0: taps.append("item%d" % belt_pick)
				belt_id = -1; belt_pick = -1
	elif ev is InputEventScreenDrag:
		if ev.index == belt_id: belt_pick = _belt_slot(ev.position)
		if ev.index == joy_id:
			joy_p = ev.position
			var d = joy_p - joy_o
			if d.length() > 56 and not Meta.stick_fixed: joy_o = joy_p - d.normalized() * 56   # a floating stick follows the finger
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
	p -= global_position
	for r in _slot_rects + _belt_rects:
		if r[0].has_point(p): return true
	return false

func _shape(r: Rect2, bg: Color, border: Color, bw = 3, radius = 12) -> void:
	var sb = Art.box()
	sb.bg_color = bg; sb.border_color = border; sb.set_border_width_all(bw); sb.set_corner_radius_all(mini(radius, 6))
	draw_style_box(sb, r)

func otext(p: Vector2, s: String, size: int, col: Color, align = 0, outline = 4) -> void:
	size = Art.fs(size)
	var w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x = p.x - (w / 2 if align == 0 else (0.0 if align < 0 else w))
	var at = Vector2(x, p.y + size * 0.35)
	draw_string(Art.font_outlined if outline > 0 else font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

## cap < 1: the last container of an odd max is half a heart, so full health never shows an empty half.
func _heart(c: Vector2, fill: float, s = 1.0, cap = 1.0) -> void:
	var info = Art.info.heart
	var tex: Texture2D = Art.px.get("heart", info.tex)
	var k = 0.5 if Art.px.has("heart") else 2.0   # texture pixels per game unit (pixel art or the baked sprite)
	var w: float = info.w * s
	var h: float = info.h * s
	if cap >= 1.0: Art.draw(self, "heart_empty", c, 0, false, 0, Vector2(s, s))
	else:
		var e = Art.info.heart_empty
		var ek = 0.5 if Art.px.has("heart_empty") else 2.0
		draw_texture_rect_region(Art.px.get("heart_empty", e.tex), Rect2(c.x - w / 2, c.y - h / 2, w * cap, h), Rect2(0, 0, e.w * ek * cap, e.h * ek))
	if fill > 0:
		draw_texture_rect_region(tex, Rect2(c.x - w / 2, c.y - h / 2, w * fill, h), Rect2(0, 0, info.w * k * fill, info.h * k))

func _draw() -> void:
	var g = game
	if g == null or g.me == null or not main.in_play(): return
	var s = size
	var full = Rect2(-position, get_viewport_rect().size)   # the whole screen, notch included, for the fades
	var me = g.me
	var L = 16.0
	var Tp = 12.0
	# hearts and tips
	var hearts = int(ceil(me.max_hp / 2.0))
	var t = Time.get_ticks_msec() / 1000.0
	for i in hearts:
		var jolt = Vector2(sin(t * 70.0 + i) * 4.0, cos(t * 55.0 + i * 2.0) * 2.0) * _hurt_k
		var hop = -absf(sin(_heal_k * PI * 2.0 + i * 0.6)) * 6.0 * _heal_k
		_heart(Vector2(L + 14 + i * 30, Tp + 16 + hop) + jolt, clampf((me.hp - i * 2) / 2.0, 0, 1), 1.5 * (1.0 + 0.2 * _heal_k), clampf((me.max_hp - i * 2) / 2.0, 0, 1))
	var cp = 1.0 + 0.45 * sin(_coin_k * PI)
	Art.draw(self, "coin", Vector2(L + 12, Tp + 48), 0, false, 0, Vector2(1.3, 1.3) * cp)
	draw_set_transform(Vector2(L + 28, Tp + 48), 0, Vector2(cp, cp))
	otext(Vector2.ZERO, str(int(_coins_shown)), 20, CREAM.lerp(Color("#ffc23d"), _coin_k), -1)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	_power_timers(Vector2(L + 92 + _pantry(Vector2(L + 82, Tp + 48)), Tp + 48))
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
	Art.draw(self, g.wkey(me, wk), Vector2(wx + 8, wy + 23), 0, false, -_swap_k * 0.8, Vector2(0.86, 0.86) * sp)
	_lv_badge(Vector2(wx + 42, wy + 4), int(me.wlv.get(wk, 0)))
	var wfx = D.effects(D.WEAPONS[wk])
	for i in mini(wfx.size(), 3): Px.fx_icon(self, wfx[i], Vector2(wx + 1 + i * 15, wy + 31), 1.6)   # its effects along the slot's foot
	var sx = wx + 52
	var on: Array = me.mods.get(wk, [])
	for i in on.size(): _mod_icon(Vector2(wx + 59, wy + 8 + i * 15), on[i])   # its attachments, stacked beside it
	if on.size(): sx += 20
	for i in me.weapons.size():
		if i == me.wi: continue
		var r = Rect2(sx, wy + 5, 36, 36)
		_shape(r, Color(0.11, 0.08, 0.13, 0.55), D.RARITY[D.WEAPONS[me.weapons[i]].tier].col, 2, 10)
		Art.draw(self, g.wkey(me, me.weapons[i]), Vector2(sx + 5, wy + 23), 0, false, 0, Vector2(0.68, 0.68))
		_lv_badge(Vector2(sx + 34, wy + 7), int(me.wlv.get(me.weapons[i], 0)))
		_slot_rects.append([r.grow(4), i])
		sx += 42
	var lvk = int(me.wlv.get(wk, 0))
	if not touch: otext(Vector2(sx + 4, wy + 23), (D.EVOLVE[wk].name if me.evolved.has(wk) else D.WEAPONS[wk].name) + (" +%d" % lvk if lvk > 0 else ""), 13, rc, -1, 3)
	var prs: Array = g.pairs(me)
	if prs.size():   # the pairings held: their names in their colours
		var px = sx + 4
		for x in prs:
			var pr: Dictionary = D.PAIRS[x[0]]
			var txt = ("+ " if px > sx + 4 else "") + pr.name.to_upper()
			otext(Vector2(px, wy + 23 if touch else wy + 40), txt, 12, Color(pr.col), -1, 3)
			px += font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.fs(12)).x + 8
	# energy: blinks red when the held weapon can't afford a shot (the free starter fires instead, or only melee is left)
	var ey = wy + 52
	var dry = g.shot_weapon(me) != wk
	_shape(Rect2(L, ey, 132, 12), Color(0.11, 0.08, 0.13, 0.75), Color("#ff6a5e") if dry and int(t * 4) % 2 == 0 else Color(1, 0.96, 0.88, 0.35), 2, 6)
	var ek = clampf(me.energy / me.max_energy, 0, 1)
	if ek > 0.01: _shape(Rect2(L + 2, ey + 2, 128 * ek, 8), Color("#4fc3ff"), Color("#4fc3ff"), 0, 4)
	var etxt = "FREE" if D.shot_cost(wk) == 0 else str(int(me.energy))
	if g.shot_weapon(me) == "": etxt = "MELEE ONLY"
	elif me.jam_t > 0 and D.WEAPONS[wk].has("heat"): etxt = "TOO HOT!"
	elif D.WEAPONS[wk].has("feed") and me.dough > 0: etxt += "  DOUGH +%d%%" % roundi(100 * minf(D.WEAPONS[wk].feed.max, me.dough * D.WEAPONS[wk].feed.per))
	elif D.WEAPONS[wk].has("dynamo"): etxt += "  WIND %d%%" % roundi(me.wind * 100)
	elif D.WEAPONS[wk].has("juice"): etxt += "  JUICE %d/%d" % [me.juice, D.WEAPONS[wk].juice.n]
	elif D.WEAPONS[wk].has("stonks"): etxt += "  STONKS +%d%%" % roundi(me.stonks * 100)
	elif D.WEAPONS[wk].has("portal"): etxt += "  PORTALS %d/2" % g._gates(me).size()
	elif D.WEAPONS[wk].has("aura"): etxt += "  AURA %d/%d" % [me.aura, D.WEAPONS[wk].aura.max]
	elif D.EVOLVE.has(wk): etxt += "  EVOLVED" if me.evolved.has(wk) else ("  READY TO EVOLVE!" if g.evo_charge(me, wk) >= 1.0 else "  EVO %d%%" % roundi(g.evo_charge(me, wk) * 100))
	elif D.WEAPONS[wk].has("fury"): etxt += "  FURY %d%%" % roundi(100.0 * me.heat_n / D.WEAPONS[wk].fury.n)
	elif D.WEAPONS[wk].has("tip") or D.WEAPONS[wk].has("coin"): etxt = "1 TIP A SHOT" if g.stats.coins >= 1 else "NO TIPS!"
	elif D.WEAPONS[wk].has("mag"): etxt = "RELOAD" if me.reload_t > 0 else "%d/%d" % [me.ammo if me.ammo > 0 else D.WEAPONS[wk].mag.n, D.WEAPONS[wk].mag.n]
	if D.WEAPONS[wk].has("stars"): etxt += "  STARS %d/%d" % [me.stars, 4 if me.evolved.has(wk) else 3]
	elif D.WEAPONS[wk].has("beat"): etxt += "  BEAT %d/%d" % [me.beat_n, g.drum_n(me)]
	if g.carries(me, "hook"): etxt += "  HUNGER %ds" % ceili(me.hunger)   # the curses, whatever is in hand
	if g.carries(me, "peeler"): etxt += "  TANTRUM!" if me.tantrum_t > 0 else "  TANTRUM %ds" % ceili(me.tantrum_cd)
	if g.carries(me, "spoil"): etxt += "  NO HEALING"
	if D.WEAPONS[wk].has("gains"): etxt += ("  SWOLE %ds" % ceili(me.swole_t)) if me.swole_t > 0 else "  GAINS %d" % roundi(me.gains)
	if D.WEAPONS[wk].has("fusion"): etxt += "  NEXT " + g.FUSE_EL[me.fuse_i % 3].to_upper()
	if D.WEAPONS[wk].has("ohio") and not me.ohio_rule.is_empty(): etxt += "  LAW " + "+".join(PackedStringArray(me.ohio_rule.map(func(o): return g.OHIO_LAWS[o][0])))
	otext(Vector2(L + 140, ey + 6), etxt, 12, Color("#ff9a8a") if etxt in ["MELEE ONLY", "TOO HOT!", "RELOAD", "NO TIPS!"] else Color("#9fe0ff"), -1, 3)
	if touch: _belt_rects.clear()   # on a phone the belt is the round button over the fire button
	else: _belt(Vector2(L, wy + 70))
	if not touch: _ult_gauge(Vector2(L + 30, s.y - 44), 26.0, true)
	if not touch and (g.fin_ready(me) or g.evo_ready(me)): otext(Vector2(L + 66, s.y - 44), "G  " + ("EVOLVE!" if g.evo_ready(me) else D.EVOLVE[wk].fin), 16, Color("#ff3045").lightened(0.2 + 0.2 * sin(t * 8)), -1, 4)
	_partner(L + hearts * 30 + 34, Tp)
	_challenge_bar(s, Tp)
	_story_bar(s, Tp)
	_partner_arrow(s)
	# floor title, boss bar
	if g.room.type == "lobby": otext(Vector2(s.x / 2, Tp + 18), "THE BACK KITCHEN  ·  ★ %d" % Meta.stars, 16, CREAM)
	elif g.arena.has("trial"): otext(Vector2(s.x / 2, Tp + 18), "TRYING ON: %s  ·  %ds  ·  ULT ALWAYS READY" % [D.SKINS[g.arena.skin].name.to_upper(), ceili(g.arena.trial)], 16, Color(D.SKINS[g.arena.skin].col).lightened(0.3))
	elif g.room.type == "arena" and g.boss == null: otext(Vector2(s.x / 2, Tp + 18), "%s  ·  WAVE %d  ·  %s" % ["OVERTIME" if g.arena.has("overtime") else "TEST KITCHEN", g.arena.wave, g.theme.name.to_upper()], 16, Color("#d9a8ff") if g.arena.has("overtime") else CREAM)
	elif s.x >= 700 and g.boss == null: otext(Vector2(s.x / 2, Tp + 18), "FLOOR %s  ·  %s%s" % [D.floor_name(g.abs_floor() + 1), g.theme.name.to_upper(), "  ·  SPICE %d" % g.spice if g.spice > 0 else ""], 16, CREAM)
	_order(Vector2(s.x - 14, Tp + 112))
	_boss_bar(s, Tp)
	if g.room.type != "lobby": _minimap(Vector2(s.x - 76, Tp + 8))
	if g.tut_step >= 0: _tutorial(s)
	_combo(s)
	if me.act != null and not g.cine and g.trans == null and g.state == "play": _tooltip(s, me.act)
	# banner / cinematic / toast / fades
	if g.banner:
		var bn = g.banner
		var a = clampf(minf(bn.t / 0.3, (bn.dur - bn.t) / 0.5), 0, 1)
		var y = s.y * 0.3
		otext(Vector2(s.x / 2, y), bn.title, int(clampf(s.x / 16, 28, 52)), Color(bn.get("col", Color(1, 0.87, 0.35)), a), 0, 6)
		otext(Vector2(s.x / 2, y + 44), bn.sub, 20, Color(CREAM, a), 0, 4)
	if g.toast and not g.banner: _toast(s, g.toast)
	if g.cine: _cine(s)
	if g.trans:
		var h: float = g.trans.dur / 2
		var a: float = g.trans.t / h if g.trans.t < h else 1.0 - (g.trans.t - h) / h
		draw_rect(full, Color(0.09, 0.06, 0.1, clampf(a, 0, 1)))
	for fx in g.fin_fx:   # REWIND: the picture runs backwards for a moment
		if fx.type != "rewind": continue
		var rk: float = clampf(minf(fx.t / 0.2, (fx.dur - fx.t) / 0.4), 0, 1)
		draw_rect(full, Color(0.45, 0.3, 0.9, 0.18 * rk))
		for i in 7:
			var ly: float = fmod(s.y - fx.t * 900.0 - i * s.y / 7.0, s.y)
			if ly < 0: ly += s.y
			draw_rect(Rect2(0, ly, s.x, 3), Color(0.85, 0.8, 1.0, 0.35 * rk))
		otext(Vector2(60, 70), "<< REWIND", 22, Color(Color("#b8a0ff"), rk), -1, 4)
	if g.white_flash > 0: draw_rect(full, Color(1, 0.98, 0.92, minf(0.35, g.white_flash * 0.35)))   # soft, never a full white-out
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
		Px.circle(self, c, 15, Color(0.11, 0.08, 0.13, 0.75))
		Px.arc(self, c, 15, -PI / 2, -PI / 2 + TAU * clampf(left / full, 0, 1), 28, Color(d.col), 3.5)
		if left > 2.5 or int(game.t * 8) % 2 == 0: Art.draw(self, "power_" + id, c, 0, false, 0, Vector2.ONE * 0.5)
		if id == "shield": otext(c + Vector2(10, 10), str(me.shield_hits), 11, CREAM, 0, 3)
		x += 36

func _belt(at: Vector2) -> void:
	_belt_rects.clear()
	var me = game.me
	for i in mini(me.belt.size(), D.BELT_MAX):
		var r = Rect2(at.x + i * 42, at.y, 38, 38)
		_shape(r, Color(0.11, 0.08, 0.13, 0.7), Color(1, 0.96, 0.88, 0.5), 2, 10)
		game.ent_view.draw_item_icon(self, me.belt[i], r.get_center() + Vector2(0, 2), 0.72)
		_belt_rects.append([r.grow(3), i])
		draw_string(Art.font_outlined, r.position + Vector2(4, 12), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, CREAM)

## Touch: the belt as one round button cut in four, a potion (or other item) in each quarter, clockwise from
## the top left. Holding it opens them big (_belt_menu).
func _belt_pie(c: Vector2, r: float) -> void:
	var me = game.me
	Px.circle(self, c + Vector2(0, 4), r, INK)
	Px.circle(self, c, r - 2, Color(0.11, 0.08, 0.13, 0.75))
	for i in D.BELT_MAX:
		if i >= me.belt.size(): continue
		var a0: float = PI + i * PI / 2
		var pts = PackedVector2Array([c])
		pts.append_array(Puppet.arc_pts(c, r - 3, a0, a0 + PI / 2, 10))
		draw_colored_polygon(pts, Color(CREAM, 0.16))
		game.ent_view.draw_item_icon(self, me.belt[i], c + Vector2.from_angle(a0 + PI / 4) * r * 0.5 + Vector2(0, 2), 0.78 * r / 42.0)
	for d in [Vector2(1, 0), Vector2(0, 1)]: draw_line(c - d * (r - 2), c + d * (r - 2), INK, 3)
	Px.arc(self, c, r - 1, 0, TAU, 40, Color(CREAM, 0.55), 2)

## Held open, the potion button fans its four slots out as big bubbles to its left; the one under the finger
## grows, and its name shows over them.
func _belt_menu(c: Vector2, r: float) -> void:
	var me = game.me
	var br: float = r * 0.68
	for i in D.BELT_MAX:
		var q: Vector2 = _bubble_at(i)
		var has: bool = i < me.belt.size()
		var on: bool = i == belt_pick
		var rr: float = br * (1.18 if on else 1.0)
		Px.circle(self, q + Vector2(0, 3), rr, INK)
		Px.circle(self, q, rr - 2, Color(0.26, 0.21, 0.3, 0.96) if on else Color(0.11, 0.08, 0.13, 0.88 if has else 0.45))
		Px.arc(self, q, rr - 1, 0, TAU, 32, Color("#ffdf5a") if on else Color(CREAM, 0.55 if has else 0.2), 3 if on else 2)
		if has: game.ent_view.draw_item_icon(self, me.belt[i], q + Vector2(0, 2), (1.2 if on else 0.95) * r / 42.0)
	if belt_pick >= 0 and belt_pick < me.belt.size():
		var inf = D.item_info(me.belt[belt_pick])
		otext(c + Vector2(-50, -r * 2.05 - br - 20), inf.name, 14, Color(inf.col), 0, 3)

## Where open potion bubble i sits: an arc up, left and down from the button (the screen edge is to its right).
func _bubble_at(i: int) -> Vector2:
	var b = _buttons().belt
	return b[0] + Vector2.from_angle(deg_to_rad([-105.0, -145.0, 175.0, 135.0][i])) * b[1] * 2.05

## The filled bubble a finger at `at` points to: the nearest one, or -1 over the button itself (cancel) or far off.
func _belt_slot(at: Vector2) -> int:
	var b = _buttons().belt
	if game.me == null or at.distance_to(b[0]) < b[1] * 0.8: return -1
	var best = -1
	var bd: float = b[1] * 0.68 * 2.2
	for i in mini(game.me.belt.size(), D.BELT_MAX):
		var d = at.distance_to(_bubble_at(i))
		if d < bd: bd = d; best = i
	return best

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
		for q in [pl[0], pl[pl.size() - 1]]: Px.circle(self, q, (w + 4) / 2, INK)
	for pl in lines:
		draw_polyline(pl, CREAM, w, true)
		for q in [pl[0], pl[pl.size() - 1]]: Px.circle(self, q, w / 2, CREAM)
	if k == "fire":
		Px.circle(self, c, w * 0.8 + 2, INK); Px.circle(self, c, w * 0.8, CREAM)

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
	Px.circle(self, c + Vector2(0, 4), r * pulse, INK)
	Px.circle(self, c, r * pulse, Color(0.2, 0.15, 0.22) if not ready else col)
	var k = me.ult_t / maxf(me.ult_dur, 0.01) if me.ult_t > 0 else me.ult
	if not ready: Px.arc(self, c, r - 4, -PI / 2, -PI / 2 + TAU * clampf(k, 0, 1), 32, col if not active else Color("#ffdf5a"), 6)
	var ia = Color(1, 1, 1, 1.0 if ready or active else 0.55)
	if Art.info.has("ult_" + me.ch): Art.draw(self, "ult_" + me.ch, c, 0, false, 0, Vector2.ONE * (r / 30.0), ia)
	elif me.ch == "pip":   # Food Fight: three little helpers
		for i in 3:
			var hx = c + Vector2((i - 1) * r * 0.36, r * 0.12)
			Px.circle(self, hx, r * 0.16, Color(INK, ia.a)); Px.circle(self, hx, r * 0.12, Color(0.97, 0.82, 0.71, ia.a))
			draw_rect(Rect2(hx.x - r * 0.12, hx.y - r * 0.38, r * 0.24, r * 0.2), Color(1, 1, 1, ia.a))
	elif me.ch == "fizz":   # Liquid Nitrogen: a snowflake
		for i in 3:
			var sd = Vector2.from_angle(i * PI / 3) * r * 0.44
			draw_line(c - sd, c + sd, Color(INK, ia.a), maxf(4.5, r * 0.17))
		for i in 3:
			var sd = Vector2.from_angle(i * PI / 3) * r * 0.44
			draw_line(c - sd, c + sd, Color(0.78, 0.94, 1.0, ia.a), maxf(2.2, r * 0.08))
	elif me.ch == "tex":   # Smoke Out: a puff of smoke
		for q in [Vector2(-0.2, 0.08), Vector2(0.2, 0.08), Vector2(0, -0.14)]: Px.circle(self, c + q * r, r * 0.27, Color(INK, ia.a))
		for q in [Vector2(-0.2, 0.08), Vector2(0.2, 0.08), Vector2(0, -0.14)]: Px.circle(self, c + q * r, r * 0.22, Color(0.86, 0.84, 0.9, ia.a))
	elif me.ch == "mei":   # Wok Tornado: a little spinning funnel
		for i in 3:
			var fr = r * (0.42 - i * 0.11)
			var fa = game.t * 6.0 + i * 1.7
			Px.arc(self, c + Vector2(0, -r * 0.18 + i * r * 0.2), fr, fa, fa + PI * 1.4, 14, Color(Color("#ff6a2a").lerp(Color("#ffd25a"), i / 2.0), ia.a), maxf(2.5, r * 0.1))
	elif me.ch == "coco":   # Caramel Glaze: a caramel drop
		var dc = c + Vector2(0, r * 0.14)
		var drop = Puppet.arc_pts(dc, r * 0.32, -0.45, PI + 0.45, 14)
		drop.append(c + Vector2(0, -r * 0.55))
		Puppet.shade(self, drop, dc, r * 0.34, Color("#c0703a"), ia, 2.5)
		Puppet.fill(self, Puppet.ell(dc + Vector2(-r * 0.12, -r * 0.08), r * 0.06, r * 0.1), Color(1, 1, 1, 0.7), ia, 0)
	Px.arc(self, c, r * pulse, 0, TAU, 40, INK, 3)
	if show_key:
		otext(c + Vector2(r + 8, -8), D.ult_name(me), 13, col if ready else Color(CREAM, 0.7), -1, 3)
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
			for i in int(ceil(p.max_hp / 2.0)): _heart(Vector2(x0 + 56 + i * 17, Tp + 16), clampf((p.hp - i * 2) / 2.0, 0, 1), 0.85, clampf((p.max_hp - i * 2) / 2.0, 0, 1))

## A running challenge: its name, the count toward the goal and the seconds left, under the floor name.
func _challenge_bar(s: Vector2, Tp: float) -> void:
	var ch = game.room.challenge if game.room else null
	if ch == null or ch.state != "running": return
	var d: Dictionary = D.CHALLENGES[ch.kind]
	var col = Color(d.col)
	var secs = maxi(0, int(ceil(ch.t)))
	var goal: int = ch.get("goal", d.goal)
	var txt = "%s  ·  %d/%d  ·  %ds" % [d.name.to_upper(), ch.n, goal, secs] if goal > 0 else "%s  ·  %ds" % [d.name.to_upper(), secs]
	if ch.kind == "ammo": txt += "  ·  %d ENERGY" % maxi(0, ceili(d.energy - float(ch.get("spent", 0.0))))
	if ch.kind == "pot":
		var pot = game.turrets.filter(func(q): return q.get("pot", false))
		if pot.size(): txt += "  ·  POT %d" % pot[0].hp
	var w = 380.0
	var r = Rect2(s.x / 2 - w / 2, Tp + 34, w, 34)
	_shape(r, Color(0.09, 0.06, 0.11, 0.88), col, 3, 12)
	var k = clampf(ch.t / ch.get("dur", d.t), 0, 1)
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
		Px.circle(self, Vector2.ZERO, 15, Color(0.11, 0.08, 0.13, 0.85)); Px.arc(self, Vector2.ZERO, 15, 0, TAU, 24, col, 3)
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

## This floor's ghost customer's order (game.stats.order) under the minimap: the dish's 3 ingredients and its name; SERVED once cooked.
func _order(at: Vector2) -> void:
	var od: Dictionary = game.stats.get("order", {})
	if od.is_empty() or game.boss != null or game.room.type == "lobby": return
	var d: Dictionary = D.DISHES.filter(func(x): return x.id == od.dish)[0]
	var txt = ("SERVED!  " if od.done else "ORDER:  ") + d.name
	otext(at, txt, 14, Color("#8be36a") if od.done else Color("#ffdf5a"), 1)   # right-aligned under the minimap
	var x0 = at.x - font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.fs(14)).x - 64
	for i in 3: Art.draw(self, "ing_" + d.combo[i], Vector2(x0 + i * 20, at.y), 0, false, 0, Vector2(0.8, 0.8), Color(1, 1, 1, 0.5 if od.done else 1.0))

## The pantry next to the tips: each ingredient kind you hold, with its count. Returns the width used.
func _pantry(at: Vector2) -> float:
	var pan: Dictionary = game.stats.get("pantry", {})
	var x = 0.0
	for id in D.INGREDIENTS:
		var n = int(pan.get(id, 0))
		if n <= 0: continue
		Art.draw(self, "ing_" + id, at + Vector2(x + 10, 0), 0, false, 0, Vector2(1.2, 1.2))
		otext(at + Vector2(x + 22, 0), str(n), 16, Color("#ffdf5a") if n >= D.PANTRY_MAX else CREAM, -1)
		x += 44.0
	return x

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
		if not _map_icon(r.type, mid) and r == g.room: Px.circle(self, mid, 3, INK)

## A room's kind on the mini-map as a tiny picture, so nobody has to learn colours: coin = shop, chest = treasure,
## skull = boss, arrow = the way down, star = secret, flame = altar, bell = challenge. False when it has none.
func _map_icon(kind: String, c: Vector2) -> bool:
	match kind:
		"shop":
			Px.circle(self, c, 6.5, INK); Px.circle(self, c, 5.0, Color("#ffc23d")); Px.arc(self, c, 2.8, 0, TAU, 12, Color("#b87a12"), 1.5)
		"treasure":
			_map_poly([c + Vector2(-7, -2), c + Vector2(7, -2), c + Vector2(7, 5), c + Vector2(-7, 5)], Color("#a86d36"))
			_map_poly([c + Vector2(-7, -2), c + Vector2(-5, -6), c + Vector2(5, -6), c + Vector2(7, -2)], Color("#c98a4a"))
			draw_rect(Rect2(c.x - 1.5, c.y - 3, 3, 4), Color("#ffdf5a"))
		"boss":
			Px.circle(self, c + Vector2(0, -1), 6.2, INK); Px.circle(self, c + Vector2(0, -1), 5.0, Color("#f4efe6"))
			_map_poly([c + Vector2(-3.5, 2), c + Vector2(3.5, 2), c + Vector2(3.5, 6), c + Vector2(-3.5, 6)], Color("#f4efe6"))
			Px.circle(self, c + Vector2(-2, -1.5), 1.6, INK); Px.circle(self, c + Vector2(2, -1.5), 1.6, INK)
		"exit":
			_map_poly([c + Vector2(-2, -7), c + Vector2(2, -7), c + Vector2(2, -1), c + Vector2(6, -1), c + Vector2(0, 6), c + Vector2(-6, -1), c + Vector2(-2, -1)], Color("#b48cff"))
		"secret":
			var st = []
			for i in 10: st.append(c + Vector2.from_angle(-PI / 2 + i * PI / 5) * (7.0 if i % 2 == 0 else 3.0))
			_map_poly(st, Color("#ffdf5a"))
		"altar":
			_map_poly([c + Vector2(0, -7), c + Vector2(4, -1), c + Vector2(4.5, 2.5), c + Vector2(2.5, 5.5), c + Vector2(-2.5, 5.5), c + Vector2(-4.5, 2.5), c + Vector2(-4, -1)], Color("#ff7ab0"))
			Px.circle(self, c + Vector2(0, 2.5), 2.0, Color("#ffe9a0"))
		"challenge":
			var dome = [c + Vector2(-7, 3)]
			for i in 9: dome.append(c + Vector2(0, 3) + Vector2.from_angle(PI + i * PI / 8) * 6.0)
			dome.append(c + Vector2(7, 3))
			_map_poly(dome, Color("#ffcf4a"))
			draw_rect(Rect2(c.x - 7.5, c.y + 3, 15, 2.5), INK); Px.circle(self, c + Vector2(0, -4), 1.8, INK)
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
	var pills = []   # an altar's price and gift in a few big words: a red and a green pill
	if a.kind == "station":
		var si: Dictionary = D.STATION_INFO[a.id]
		title = si.name; tcol = Color(si.col); tag = si.tag
		body = [si.desc]
		if a.id == "bench" and Meta.craft != "": body.append("Ready for your next run: " + D.WEAPONS[Meta.craft].name)
		foot = key + "OPEN"
	elif a.kind == "challenge":
		var cd: Dictionary = D.CHALLENGES[g.room.challenge.kind]
		title = cd.name; tcol = Color(cd.col); tag = "CHALLENGE ROOM  ·  ONE TRY"
		var chl = g.room.challenge
		body = [D.challenge_text(chl.kind, chl.get("goal", -1) if chl.get("double", false) else -1, chl.get("dur", -1.0) if chl.get("double", false) else -1.0), "Win: " + D.PRIZES[cd.prize] + ("  (twice: double or nothing)" if chl.get("double", false) else "")]
		foot = key + "RING THE BELL"
	elif a.kind == "double" or a.kind == "prize":
		var cd: Dictionary = D.CHALLENGES[g.room.challenge.kind]
		title = "Double or nothing?" if a.kind == "double" else "Your prize"; tcol = Color(cd.col); tag = cd.name.to_upper() + "  ·  WON"
		body = ["Ring the bell again: a harder round. Win it for the prize twice; lose it and you get nothing."] if a.kind == "double" else [D.PRIZES[cd.prize]]
		foot = key + ("RING AGAIN" if a.kind == "double" else "TAKE IT")
	elif a.kind == "stove":
		var have: int = g.pantry().values().reduce(func(x, y): return x + y, 0)
		title = "The Stove"; tcol = Color("#ffdf5a"); tag = "COOK ONE DISH  ·  LASTS THE RUN"
		body = ["Put 3 ingredients from your pantry in the pot.", "Chopped veggies drop them."]
		foot = key + "COOK" + ("" if have >= 3 else "  (you have %d)" % have)
		if have < 3: foot_col = Color("#ff6a5e")
	elif a.kind == "npc":
		var cd: Dictionary = D.CHARS[a.id]
		var own: bool = Meta.is_unlocked(a.id)
		title = cd.name; tcol = Color(cd.col); tag = cd.title.to_upper()
		body = [cd.passive] if own else ["Not on your team yet."]
		foot = key + ("PLAY AS " + cd.name.to_upper() if own else "SEE HOW TO UNLOCK")
	elif a.kind == "hatch":
		title = "The Exit Hatch"; tcol = Color("#8fdcc8"); tag = "NEXT FLOOR"
		body = ["Down to the next floor. Grab the loot first!"]
		foot = key + "GO DOWN"
	elif a.kind == "altar":
		var pact: Dictionary = D.PACTS[g.room.altar.pact]
		title = pact.name; tcol = Color(pact.col); tag = "ALTAR  ·  ONE PACT ONLY"
		body = ["PRICE:  " + pact.cost, "GIFT:  " + pact.gain]
		pills = str(pact.chip).split("|")
		foot = key + "ACCEPT THE PACT"
	var w = 380.0
	var lines = []
	for b in body: lines.append_array(_wrap(b, 20, w - 24))
	var ph = 34.0 if pills.size() else 0.0
	var h = 80 + lines.size() * 22 + ph
	var sp: Vector2 = g.get_viewport().get_canvas_transform() * Vector2(a.x, a.y)
	var x = clampf(sp.x - w / 2, 8, s.x - w - 8)
	var y = clampf(sp.y - h - 8, 8, s.y - h - 8)
	_shape(Rect2(x, y, w, h), Color(0.09, 0.06, 0.11, 0.92), tcol, 3, 14)
	otext(Vector2(x + 12, y + 18), title, 17, tcol, -1, 3)
	draw_string(font, Vector2(x + 12, y + 41), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, tcol)
	var px = x + 12
	for i in pills.size():
		var pw = font.get_string_size(pills[i], HORIZONTAL_ALIGNMENT_LEFT, -1, Art.fs(16)).x + 18
		_shape(Rect2(px, y + 50, pw, 26), Color("#d8402f") if i == 0 else Color("#2f9e5a"), INK, 2, 6)
		otext(Vector2(px + 9, y + 62), pills[i], 16, Color.WHITE, -1, 3)
		px += pw + 10
	for i in lines.size(): draw_string(font, Vector2(x + 12, y + 64 + ph + i * 22), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, CREAM)
	draw_string(font, Vector2(x + 12, y + h - 11), foot, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, foot_col)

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
	if a.kind in ["altar", "challenge", "double", "prize", "stove", "station", "hatch", "npc"]:
		_tooltip_box(s, a, key)
		return
	if a.kind == "weapon": wid = a.id
	elif a.get("item_kind", "") == "weapon": wid = a.id
	var chips = []   # a weapon's effect in a few words, as pills (the last one red on a cursed weapon)
	var stats = []   # a weapon's stat row: [label, value, colour]; the last cell pictures melee or ranged
	if wid != "":
		var d: Dictionary = D.WEAPONS[wid]
		title = d.name; tcol = D.RARITY[d.tier].col; tag = D.RARITY[d.tier].name.to_upper()
		var cost = D.shot_cost(wid)
		stats = [["DMG", str(roundi(d.dmg * D.NUM_X)) + ("x%d" % d.count if d.count > 1 else ""), Color("#ff8a6a")],
			["TIPS" if d.has("tip") or d.has("coin") else "ENERGY", "1" if d.has("tip") or d.has("coin") else ("FREE" if cost == 0 else "%d/s" % roundi(D.ENERGY_PER_SEC[d.tier])), Color("#ffd23d") if d.has("tip") or d.has("coin") else Color("#4fc3ff")],
			["DPS", str(g.dps(d)), Color("#ffdf5a")],
			["CRIT", "%d%%" % roundi(100 * (d.get("crit", 0.0) + 0.1 * g.perk("strike"))), Color("#ffb03a")],
			["MELEE" if d.has("melee") else "RANGED", "", CREAM]]
		chips = Array(d.chip.split("|"))
		body.append(d.trait)
		if d.has("curse"): body.append("CURSE: " + d.curse)
		if me.weapons.has(wid):
			var lv = int(me.wlv.get(wid, 0))
			var on: Array = me.mods.get(wid, [])
			if on.size(): body.append("FITTED: " + ", ".join(on.map(func(m): return D.MODS[m].name)))
			body.append("MAXED: trade it for %d tips" % D.MAXED_TIPS if lv >= D.WEAPON_MAX_LV else "ANOTHER ONE: PICK AN ATTACHMENT (%d/%d)" % [lv + 1, D.WEAPON_MAX_LV])
		else:   # what it would pair with, kept beside the weapons that stay
			var keep: Array = me.weapons.duplicate()
			if a.verb == "SWAP": keep.remove_at(g.swap_slot(me))
			var wks: Array = keep + [wid]
			for x in D.pairs_for(wks, wks.map(func(k): return D.pair_tags(k, me.mods.get(k, [])))):
				if x[1] == wid or x[2] == wid:
					var pr: Dictionary = D.PAIRS[x[0]]
					body.append("PAIRS WITH %s: %s! %s" % [D.WEAPONS[x[1] if x[2] == wid else x[2]].name.to_upper(), pr.name.to_upper(), pr.desc])
	else:
		var inf = D.item_info(a.id)
		title = inf.name; tcol = Color(inf.col); tag = "INSTANT" if a.id == "heart" else "BELT ITEM"
		body.append(inf.desc)
	if a.kind == "weapon":
		foot = key + a.verb + ((" for your " + D.WEAPONS[me.weapons[g.swap_slot(me)]].name) if a.verb == "SWAP" else "")
	else:
		var afford: bool = g.stats.coins >= a.price
		foot = key + "BUY  ·  %d tips" % a.price + ("" if afford else "  (you have %d)" % g.stats.coins)
		if not afford: foot_col = Color("#ff6a5e")
	var w = 380.0 if stats else 360.0
	var lines = []   # [text, colour]: the curse in red
	for b in body:
		for ln in _wrap(b, 20, w - 24): lines.append([ln, Color("#ff6a8a") if b.begins_with("CURSE") else CREAM])
	var top = (94 if stats else 48) + (34 if chips else 0)   # where the text starts: under the header band, the stat row and the pills
	var h = top + 33 + lines.size() * 22
	var sp: Vector2 = g.get_viewport().get_canvas_transform() * Vector2(a.x, a.y)
	var x = clampf(sp.x - w / 2, 8, s.x - w - 8)
	var y = clampf(sp.y - h - 8, 8, s.y - h - 8)
	if wid != "": _rarity_box(Rect2(x, y, w, h), D.WEAPONS[wid].tier, tag)
	else: _shape(Rect2(x, y, w, h), Color(0.09, 0.06, 0.11, 0.92), tcol, 3, 14)
	otext(Vector2(x + 12, y + 18), title, 17, tcol, -1, 3)
	draw_string(font, Vector2(x + 12, y + 41), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, tcol)
	var cw = (w - 24 - 4 * 5) / 5.0
	for i in stats.size():
		var cr = Rect2(x + 12 + i * (cw + 5), y + 54, cw, 36)
		draw_rect(cr, Color(0, 0, 0, 0.35))
		draw_rect(Rect2(cr.position.x, cr.end.y - 2, cw, 2), Color(stats[i][2], 0.6))
		draw_string(font, cr.position + Vector2(0, 12), stats[i][0], HORIZONTAL_ALIGNMENT_CENTER, cw, 10, Color(CREAM, 0.6))
		if stats[i][1] != "": draw_string(font, cr.position + Vector2(0, 31), stats[i][1], HORIZONTAL_ALIGNMENT_CENTER, cw, 20, stats[i][2])
		elif stats[i][0] == "MELEE":   # a little blade
			draw_line(cr.get_center() + Vector2(-6, 10), cr.get_center() + Vector2(6, -2), CREAM, 3.0)
			draw_line(cr.get_center() + Vector2(-8, 5), cr.get_center() + Vector2(-2, 11), Color("#c8a050"), 3.0)
		else:   # a shot with its trail
			draw_circle(cr.get_center() + Vector2(5, 5), 4.0, CREAM)
			for dy in [2, 8]: draw_line(cr.get_center() + Vector2(-9, dy), cr.get_center() + Vector2(-1, dy), Color(CREAM, 0.5), 2.0)
	var cx = x + 12
	for i in chips.size():
		var bad = i > 0 and wid != "" and D.WEAPONS[wid].tier == D.CURSED
		var tw = font.get_string_size(chips[i], HORIZONTAL_ALIGNMENT_LEFT, -1, Art.fs(16)).x
		_shape(Rect2(cx, y + 97, tw + 18, 27), Color("#c8283a") if bad else Color("#2f9e5a"), INK, 2, 6)
		otext(Vector2(cx + 9, y + 116), chips[i], 16, Color.WHITE, -1, 3)
		cx += tw + 24
	if wid != "":   # its effects as pixel icons after the pills, as many as fit
		for e in D.effects(D.WEAPONS[wid]):
			if cx + 27 > x + w - 12: break
			Px.fx_icon(self, e, Vector2(cx, y + 97), 3.0); cx += 31
	for i in lines.size(): draw_string(font, Vector2(x + 12, y + top + 18 + i * 22), lines[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, lines[i][1])
	draw_string(font, Vector2(x + 12, y + h - 11), foot, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, foot_col)

## A weapon's info box: the rarer, the richer the frame - Common plain, Uncommon a header band, Rare corner studs,
## Epic an inner line, Legendary pixel twinkles - and one pip per rarity step next to the rarity name.
func _rarity_box(r: Rect2, tier: int, tag: String) -> void:
	var col: Color = D.RARITY[tier].col
	var t = Time.get_ticks_msec() / 1000.0
	_shape(r, Color(0.09, 0.06, 0.11, 0.92).lerp(Color(col.darkened(0.75), 0.94), minf(tier * 0.12, 0.5)), col, 2 if tier == 0 else 3, 14)
	if tier >= 5: draw_rect(r.grow(-3), Color(col.lightened(0.45), 0.3 + 0.3 * sin(t * 4.0)), false, 2.0)   # Mythic: the frame pulses
	if tier >= 1:
		draw_rect(Rect2(r.position.x + 3, r.position.y + 3, r.size.x - 6, 45), Color(col, 0.08 + 0.04 * tier))
		draw_rect(Rect2(r.position.x + 8, r.position.y + 48, r.size.x - 16, 2), Color(col, 0.55))
	if tier >= 3: draw_rect(r.grow(-6), Color(col, 0.4), false, 2.0)
	if tier >= 2:
		for c in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
			draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), INK)
			draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), col.lightened(0.3) if tier >= 4 else col)
	var px = r.position.x + 12 + font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 8
	for i in D.RARITY.size(): draw_rect(Rect2(px + i * 8, r.position.y + 34, 6, 6), col if i <= tier else Color(col, 0.22))
	if tier >= 4:
		for i in 4:
			var k = sin(t * 3.0 + i * 1.7)
			if k > 0.2: Px.sparkle(self, r.position + Vector2(r.size.x * (0.2 + 0.2 * i), 0.0 if i % 2 == 0 else r.size.y), 2.0 + 2.0 * k, Color(1, 0.95, 0.75, k))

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
	if c.kind == "evolve":
		_evolve_card(s, c)
		return
	if c.kind == "fin":   # A THOUSAND CUTS: time stands still
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.55, 0.62, 0.85, 0.22 * k))
		return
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
	if c.kind == "intro": otext(Vector2(s.x / 2, s.y * 0.72 + 76), D.BOSS_LINES.get(g.boss.name, ""), 15, Color(1, 0.76, 0.24, a), 0, 4)   # the boss's line (the story)

## The evolution cutscene's frame: dark edges, then the new name and what it gives, sliding up.
func _evolve_card(s: Vector2, c: Dictionary) -> void:
	var k: float = clampf(c.t / 0.4, 0, 1)
	for i in 12: draw_rect(Rect2(Vector2(i, i) * 8.0, s - Vector2(i, i) * 16.0), Color(0.05, 0.02, 0.06, 0.4 * (1.0 - i / 12.0) * k), false, 8.0)
	if c.t < 1.9: return
	var a = clampf(minf((c.t - 1.9) / 0.25, (c.dur - c.t) / 0.3), 0, 1)
	var ev: Dictionary = D.EVOLVE[c.k]
	var y = s.y * 0.7 + (1.0 - a) * 40
	otext(Vector2(s.x / 2, y), "EVOLVED!", int(clampf(s.x / 14, 30, 60)), Color(Color("#ff3045"), a), 0, 7)
	otext(Vector2(s.x / 2, y + 44), ev.name, 22, Color(Color("#ffd23d"), a), 0, 5)
	otext(Vector2(s.x / 2, y + 74), ev.power, 15, Color(CREAM, a), 0, 4)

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
	var at = Vector2(s.x - 26, 160)
	draw_set_transform(at, -0.05, Vector2(pop, pop))
	otext(Vector2(0, -6), "x%d" % g.combo, 36 + mini(g.combo, 50) / 5, col, 1, 5)
	otext(Vector2(0, 22), tier[1] if tier.size() else "COMBO", 14, col, 1, 3)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	_shape(Rect2(at.x - 96, at.y + 38, 96, 8), Color(0.11, 0.08, 0.13, 0.7), Color(INK, 0.6), 1, 4)
	if k > 0.02: _shape(Rect2(at.x - 96 + 1, at.y + 39, 94 * k, 6), Color(col, 0.95), Color(col, 0.0), 0, 3)

## A gold "+N" coin on an upgraded weapon's slot.
## A fitted attachment (D.MODS): its icon in a small box edged in its colour, centred on c.
func _mod_icon(c: Vector2, id: String) -> void:
	var d: Dictionary = D.MODS[id]
	_shape(Rect2(c - Vector2(7, 7), Vector2(14, 14)), Color(0.11, 0.08, 0.13, 0.85), Color(d.col), 1.5, 3)
	var a = Art.info.get(d.icon)
	if a == null: return
	var k = 11.0 / maxf(a.w, a.h)
	Art.draw(self, d.icon, c + (Vector2(a.ox, a.oy) - Vector2(a.w, a.h) / 2.0) * k, 0, false, 0, Vector2(k, k))

func _lv_badge(c: Vector2, lv: int) -> void:
	if lv <= 0: return
	Px.circle(self, c, 9, INK); Px.circle(self, c, 7.5, Color("#ffdf5a"))
	var t = "+%d" % lv
	draw_string(font, c + Vector2(-font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x / 2, 3), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, INK)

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
		var c: Vector2 = b[k][0]
		var r: float = b[k][1]
		if k == "belt":
			if game.me.belt.is_empty() and belt_id < 0: continue   # nothing to drink: no empty circle
			_belt_pie(c, r)
			if belt_id >= 0: _belt_menu(c, r)
			continue
		if k == hint: Px.arc(self, c, r + 9 + 4 * sin(Time.get_ticks_msec() / 150.0), 0, TAU, 40, Color("#ffdf5a"), 4)   # the tutorial points at it
		if k == "ult":
			_ult_gauge(c, r, false)
			continue
		if k == "fin":   # EVOLVE (gold, the mythic on it) or the evolved mythic's finisher (red, its new look)
			var pf: float = 0.5 + 0.5 * sin(game.t * 8)
			var evo: bool = game.evo_ready(game.me)
			Px.circle(self, c + Vector2(0, 4), r, INK); Px.circle(self, c, r - 2, (Color("#ffb52a") if evo else Color("#ff3045")).darkened(0.2 * pf))
			Px.arc(self, c, r + 5 + 4 * pf, 0, TAU, 40, Color(1, 0.85, 0.3, 0.8) if not evo else Color(1, 0.25, 0.3, 0.9), 3)
			Art.draw(self, game.wkey(game.me, game.me.weapons[game.me.wi]), c + Vector2(-r * 0.45, -2 if evo else 2), 0, false, -0.6, Vector2.ONE * 0.6 * r / 34.0)
			if evo: otext(c + Vector2(0, r * 0.55), "EVOLVE", int(11 * r / 34.0), CREAM, 0, 3)
			continue
		var pressed: bool = (k == "fire" and fire_id >= 0)
		var use: bool = k == "fire" and game.me.act != null   # the fire button turns into a grabbing hand
		if k == "dash":
			Px.circle(self, c + Vector2(0, 4), r, INK)
			Px.circle(self, c, r, Color("#6d6470"))
			var cd = clampf(1.0 - game.me.dash_cd / game.me.dash_cd_max, 0, 1)
			Px.fill_up(self, c, r, cd, b[k][3])   # the dash recharges filling up from the bottom
			Px.arc(self, c, r, 0, TAU, 40, INK, 4)
		else:
			Px.circle(self, c + Vector2(0, 0 if pressed else 4), r, INK)
			Px.circle(self, c + Vector2(0, 3 if pressed else 0), r - 2, Color(CREAM if use else b[k][3], 0.92))
			if use: Px.arc(self, c, r + 5 + 2 * sin(game.t * 6), 0, TAU, 40, Color(CREAM, 0.7), 3)
		_btn_icon("use" if use else k, c + Vector2(0, 3 if pressed else 0), r)
	if joy_id >= 0 or Meta.stick_fixed:   # the fixed stick shows even when nobody holds it, so the thumb knows where it is
		var o: Vector2 = joy_o if joy_id >= 0 else stick_home()
		var kp: Vector2 = o + (joy_p - o).limit_length(56) if joy_id >= 0 else o
		var a: float = 1.0 if joy_id >= 0 else 0.6
		Px.circle(self, o, 56, Color(1, 0.96, 0.88, 0.16 * a)); Px.arc(self, o, 56, 0, TAU, 40, Color(1, 0.96, 0.88, 0.55 * a), 3)
		Px.circle(self, kp, 26, Color(CREAM, 0.9 * a)); Px.arc(self, kp, 26, 0, TAU, 32, Color(INK, a), 3)
