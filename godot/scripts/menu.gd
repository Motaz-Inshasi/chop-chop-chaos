extends Control
## Title, chef select, co-op lobby, pause and end screens.

const INK = Color("#2b1d2e")
const CREAM = Color("#fff4e0")
const TOMATO = Color("#ef4b3f")
const MUSTARD = Color("#ffc23d")
const MINT = Color("#8fdcc8")
var main
var screen = ""
var sel = "gusto"
var _box: Control

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

var _anim_pics = []   # pet pictures on screen, redrawn every frame so they idle

func _clear() -> void:
	for c in get_children(): c.queue_free()
	_box = null; _anim_pics.clear()

func _ready_ads() -> void:
	if not Ads.changed.is_connected(_ads_changed): Ads.changed.connect(_ads_changed)

func _ads_changed() -> void:
	if screen == "title": show_title()   # an ad came in: the free gift shows up

func _process(_dt: float) -> void:
	if main: main.fit_safe(self)   # screens sit inside the notch and the rounded corners
	_anim_pics = _anim_pics.filter(func(c): return is_instance_valid(c))   # the guide swaps its big picture
	for c in _anim_pics: c.queue_redraw()

## Lists scroll under a finger. A phone sends touches, not mouse events (emulate_mouse_from_touch is off for the HUD),
## and ScrollContainer only drag-scrolls on mouse events, so the codex and Test Kitchen lists never moved.
var _drag_sc: ScrollContainer   # the list the finger went down on
var _drag_from = Vector2.ZERO
var _drag_y0 = 0
var _drag_x0 = 0   # a sideways strip (the Pass) slides too
var _dragged = false   # the finger slid: its lift is not a tap (read by _test_weapon and the perk buttons)
func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch and ev.index == 0:
		if not ev.pressed:
			if _dragged and is_instance_valid(_drag_sc): get_viewport().set_input_as_handled()   # the cell it started on would pull the list back
			_drag_sc = null
			return
		_drag_sc = null
		_dragged = false
		for sc in find_children("*", "ScrollContainer", true, false):
			if sc.is_visible_in_tree() and sc.get_global_rect().has_point(ev.position):
				_drag_sc = sc; _drag_from = ev.position; _drag_y0 = sc.scroll_vertical; _drag_x0 = sc.scroll_horizontal
	elif ev is InputEventScreenDrag and ev.index == 0 and is_instance_valid(_drag_sc):
		if not _dragged and ev.position.distance_to(_drag_from) < 12: return   # a shaky tap stays a tap
		_dragged = true
		_drag_sc.scroll_vertical = _drag_y0 - int(ev.position.y - _drag_from.y)
		_drag_sc.scroll_horizontal = _drag_x0 - int(ev.position.x - _drag_from.x)
		get_viewport().set_input_as_handled()

## The screen's height less a notch or rounded corners at the top or bottom: how tall a list may grow.
func _safe_h() -> float:
	var i: Array = main.safe_insets()
	return get_viewport_rect().size.y - i[1] - i[3]

func _scrim() -> void:
	var bg = ColorRect.new(); bg.color = Color(0.11, 0.08, 0.13, 0.82); bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.offset_left = -200; bg.offset_top = -200; bg.offset_right = 200; bg.offset_bottom = 200   # under the notch too
	add_child(bg)

## The dark board under a screen.
func _panel() -> StyleBoxFlat:
	var sb = Art.box(); sb.bg_color = Color("#1e1623", 0.96); sb.border_color = Color("#4b3a52"); sb.set_border_width_all(3)
	sb.set_corner_radius_all(6); sb.shadow_color = Color(0.05, 0.03, 0.06, 0.6); sb.shadow_size = 0; sb.shadow_offset = Vector2(0, 6)
	sb.content_margin_left = 22; sb.content_margin_right = 22; sb.content_margin_top = 12; sb.content_margin_bottom = 14
	return sb

func _column(sep = 12) -> VBoxContainer:
	var center = CenterContainer.new(); center.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(center)
	var v = VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", sep)
	if screen == "title": center.add_child(v)   # the title stands on the kitchen itself
	else:   # every other screen sits on a calm dark board, so text never floats over the busy floor
		var p = PanelContainer.new(); p.add_theme_stylebox_override("panel", _panel()); center.add_child(p); p.add_child(v)
	_box = v
	_pop_in.call_deferred(v)
	return v

## Every screen's rows drop in one after another with a little overshoot, once the screen is built.
func _pop_in(box: Control) -> void:
	var kids = box.get_children()
	for c in kids: c.modulate.a = 0.0
	await get_tree().process_frame   # let the containers place them first
	var i = 0
	for c in kids:
		if not is_instance_valid(c): continue
		c.pivot_offset = c.size / 2
		c.scale = Vector2(0.75, 0.75)
		var tw = c.create_tween().set_parallel()
		tw.tween_property(c, "modulate:a", 1.0, 0.16).set_delay(i * 0.045)
		tw.tween_property(c, "scale", Vector2.ONE, 0.34).set_delay(i * 0.045).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i += 1

## A dish card turns over into view, one after another.
func _flip_in(b: Control, i: int) -> void:
	b.modulate.a = 0.0   # hidden until its turn (containers reset scale on every sort, so scale can't hide it)
	await get_tree().process_frame
	if not is_instance_valid(b): return
	b.pivot_offset = b.size / 2
	var tw = b.create_tween()
	tw.tween_interval(0.35 + i * 0.16)
	tw.tween_callback(Snd.sfx.bind("swap"))
	tw.tween_property(b, "modulate:a", 1.0, 0.05)
	tw.tween_property(b, "scale", Vector2(1.08, 1.0), 0.18).from(Vector2(0.0, 1.0)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "scale", Vector2.ONE, 0.12)

## Count a label's number up from 0 (the star reward), with a pop at the end.
func _count_up(l: Label, fmt: String, to: int, args: Array) -> void:
	var tw = l.create_tween()
	tw.tween_interval(0.5)
	tw.tween_method(func(v: float): l.text = fmt % ([int(v)] + args), 0.0, float(to), clampf(to * 0.04, 0.4, 1.4))
	tw.tween_callback(_bump.bind(l, 1.25))
	tw.tween_callback(_bump.bind(l, 1.0)).set_delay(0.15)

## Springy buttons: grow under the pointer or focus, squash when pressed.
func _bump(b: Control, s: float) -> void:
	b.pivot_offset = b.size / 2
	b.create_tween().tween_property(b, "scale", Vector2(s, s), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _springy(b: Control, big = 1.07) -> void:
	b.mouse_entered.connect(_bump.bind(b, big))
	b.mouse_exited.connect(_bump.bind(b, 1.0))
	b.focus_entered.connect(_bump.bind(b, big))
	b.focus_exited.connect(_bump.bind(b, 1.0))
	b.button_down.connect(_bump.bind(b, 0.9))
	b.button_up.connect(_bump.bind(b, big))

func label(txt: String, size: int, col = CREAM, outline = 8) -> Label:
	var l = Label.new(); l.text = txt; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ls = LabelSettings.new(); ls.font_size = Art.fs(size); ls.font_color = col; ls.outline_size = outline; ls.outline_color = INK
	ls.shadow_size = 0; ls.shadow_color = INK; ls.shadow_offset = Vector2(0, outline * 0.5)
	if outline > 0: ls.font = Art.font_outlined
	l.label_settings = ls
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func button(txt: String, col = TOMATO, size = 24, fg = CREAM) -> Button:
	var b = Button.new(); b.text = txt; b.focus_mode = Control.FOCUS_ALL
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb = Art.box()
		sb.bg_color = col.lightened(0.08) if st == "hover" else (col.darkened(0.1) if st == "pressed" else col)
		sb.border_color = MUSTARD if st == "focus" else INK; sb.set_border_width_all(4); sb.set_corner_radius_all(6)
		sb.shadow_color = INK; sb.shadow_size = 0; sb.shadow_offset = Vector2(0, 2 if st == "pressed" else 5)
		sb.content_margin_left = 22; sb.content_margin_right = 22; sb.content_margin_top = 6; sb.content_margin_bottom = 8
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_font_size_override("font_size", Art.fs(size))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(c, fg)
	if fg == CREAM: b.add_theme_font_override("font", Art.font_outlined)   # light text gets the ink-ringed font
	b.pressed.connect(func(): Snd.sfx("swap"))
	_springy(b)
	return b

func _row(sep = 10) -> HBoxContainer:
	var h = HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", sep)
	_box.add_child(h)
	return h

# ------------------------------------------------------------------ screens
func _pic(key: String, size: Vector2, fi = 0) -> TextureRect:
	var pic = TextureRect.new()
	var at = AtlasTexture.new()
	var inf = Art.info[key]
	if Art.px_raw.has(key):   # pixel art: 1 pixel per 2 game units, kept sharp
		at.atlas = Art.px_raw[key]; at.region = Rect2(fi * inf.w * 0.5, 0, inf.w * 0.5, inf.h * 0.5); pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	else: at.atlas = inf.tex; at.region = Rect2(fi * inf.w * 2, 0, inf.w * 2, inf.h * 2)
	pic.texture = at
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = size; pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic

func _stars_label(size = 18) -> Label:
	return label("★ %d stars" % Meta.stars, size, MUSTARD, 6)

func show_title(msg = "") -> void:
	if not Cloud.resolved.is_connected(_cloud_resolved): Cloud.resolved.connect(_cloud_resolved)
	Cloud.recheck()
	if Cloud.pending_kind == "ask": show_cloud_choice(); return
	if Cloud.pending_kind == "cloud":
		Cloud.settle(true)
		if msg == "": msg = "Your progress is back from Google Play Games!"
	_clear(); screen = "title"
	var v = _column(10)
	var l1 = label("Chop Chop", 46, CREAM, 12); v.add_child(l1)
	var l2 = label("CHAOS!", 92, MUSTARD, 18); l2.rotation = -0.06; l2.pivot_offset = Vector2(160, 50); v.add_child(l2)
	l2.mouse_filter = Control.MOUSE_FILTER_STOP; l2.gui_input.connect(_logo_tap)
	v.add_child(label("The dinner rush has gone rogue. Grab your ketchup!", 18, CREAM, 6))
	var saved = Meta.load_run()
	var cont = null
	var pr = _row(16)   # PLAY, or CONTINUE beside NEW RUN when a run was left mid-way
	if not saved.is_empty():
		cont = button("CONTINUE", MINT, 30, INK); pr.add_child(cont); cont.pressed.connect(main.continue_run)
		cont.custom_minimum_size.x = 300
	var play = button("NEW RUN" if cont else "PLAY", TOMATO, 30 if cont else 40); pr.add_child(play); play.pressed.connect(_play)
	var ot = button("Overtime", Color("#c06bff"), 26); pr.add_child(ot); ot.pressed.connect(main.overtime_title)
	_ready_ads()
	var gift_on = Ads.can_show() and Meta.ad_gift_day != Meta.today()
	play.custom_minimum_size.x = (200 if gift_on else 250) if cont else 340
	if cont: cont.custom_minimum_size.x = play.custom_minimum_size.x
	ot.custom_minimum_size.x = 170
	if gift_on:   # once a day, the player's choice, beside PLAY (the column is full)
		var gift = button("Free gift: watch an ad\n100 ★, or 1 in 10 a Design Card", MUSTARD, 14, INK); pr.add_child(gift); gift.pressed.connect(_ad_gift)
	if cont: v.add_child(label("Continue: %s  ·  floor %s%s" % [D.CHARS[saved.ch].name, D.floor_name(saved.fi * D.FLOORS_PER_KITCHEN + saved.floor_n + 1), "  ·  daily" if saved.daily else ("  ·  spice %d" % saved.stats.spice if int(saved.stats.get("spice", 0)) > 0 else "")], 14, MINT, 4))
	var r = _row(4)
	for t in [["Daily!" if not Meta.daily_played_today() else "Daily", "cloche", MUSTARD, show_daily], ["Co-op", "station_chefs", MINT, show_coop],
			["Kitchen", "station_kitchen", MUSTARD, show_kitchen], ["Codex", "station_codex", MINT, show_codex], ["Pets", "station_pets", MUSTARD, show_pets],
			["Trophies", "station_trophies", MINT, show_trophies], ["Pass", "chest_boss", Color("#ffb52e"), show_pass], ["Store", "perk_second", TOMATO, show_store], ["Settings", "perk_combo", CREAM, show_settings]]:
		var tile = _tile(t[0], t[1], t[2]); r.add_child(tile); tile.pressed.connect(t[3])
	var best = "★ %d stars  ·  best floor %s  ·  wins %d" % [Meta.stars, D.floor_name(int(Meta.best.floor)), Meta.best.wins]
	if Meta.best.wins > 0 and Meta.best.fastest > 0: best += "  ·  fastest %d:%02d" % [int(Meta.best.fastest) / 60, int(Meta.best.fastest) % 60]
	var hint = label(msg if msg != "" else best, 14, MUSTARD if msg == "" else Color("#ff8a6a"), 5)
	v.add_child(hint)
	(cont if cont else play).grab_focus()

## A square button with a picture over its name (the title's row of places to go).
func _tile(txt: String, icon: String, col: Color) -> Button:
	var b = button("", col, 20, INK); b.custom_minimum_size = Vector2(100, 88)
	var c = VBoxContainer.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.alignment = BoxContainer.ALIGNMENT_CENTER; c.add_theme_constant_override("separation", 0); b.add_child(c)
	c.add_child(_perk_pic(icon, Vector2(84, 46)))
	var l = label(txt, 20, INK, 0); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.autowrap_mode = TextServer.AUTOWRAP_OFF; c.add_child(l)
	return b

var _taps = 0
## Five taps on the logo open the Test Kitchen (hidden: a place to try any weapon on every veggie and boss).
func _logo_tap(ev: InputEvent) -> void:
	if not ((ev is InputEventMouseButton or ev is InputEventScreenTouch) and ev.pressed): return   # a phone sends touches
	_taps += 1
	if _taps >= 5: _taps = 0; main.open_test()

## The Test Kitchen's setup: chef, weapons (any, found or not), perks and two switches; START goes to game.start_arena.
var _test_lbl: Label   # the weapons taken
var _test_info: Label  # what the weapon or perk under the finger does
var _test_cells = {}
func show_test() -> void:
	_clear(); screen = "test"; _scrim()
	var kit: Dictionary = main.test_kit
	var v = _column(5)
	v.add_child(label("Test Kitchen", 30, MINT, 8))
	v.add_child(label("Endless waves: 3 of a kitchen's veggies, then its boss, kitchen after kitchen. Nothing here counts.", 13, CREAM, 4))
	var r = _row(8)
	var cb = button("Chef: " + D.CHARS[kit.ch].name, MUSTARD, 16, INK); r.add_child(cb)
	# every skin and outfit is free to wear here (user: the private mode opens all looks); nothing is bought
	var r2 = _row(8)
	var skin_txt = func(): return "Skin: " + (D.SKINS[kit.skin].name if D.SKINS.has(kit.get("skin", "")) else "Chef's own")
	var sb = button(skin_txt.call(), MUSTARD, 16, INK); r2.add_child(sb)
	sb.pressed.connect(func():
		var opts = [""] + D.SKINS.keys().filter(func(s): return D.SKINS[s].chef == kit.ch)
		kit.skin = opts[(opts.find(kit.get("skin", "")) + 1) % opts.size()]
		sb.text = skin_txt.call())
	var ob = button("Outfit: " + D.OUTFITS[kit.get("outfit", "classic")].name, MUSTARD, 16, INK); r2.add_child(ob)
	ob.pressed.connect(func():
		var opts = D.OUTFITS.keys()
		kit.outfit = opts[(opts.find(kit.get("outfit", "classic")) + 1) % opts.size()]
		ob.text = "Outfit: " + D.OUTFITS[kit.outfit].name)
	var next_chef = func():
		kit.ch = D.CHAR_ORDER[(D.CHAR_ORDER.find(kit.ch) + 1) % D.CHAR_ORDER.size()]
		cb.text = "Chef: " + D.CHARS[kit.ch].name
		kit.skin = ""; sb.text = skin_txt.call()   # skins belong to one chef
	cb.pressed.connect(next_chef)
	for sw in [["god", "Can't die"], ["energy", "Endless energy"]]:
		var b = button("%s: %s" % [sw[1], "ON" if kit[sw[0]] else "OFF"], MINT, 16, INK); r.add_child(b)
		var flip = func():
			kit[sw[0]] = not kit[sw[0]]
			b.text = "%s: %s" % [sw[1], "ON" if kit[sw[0]] else "OFF"]
		b.pressed.connect(flip)
	var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h)
	var grid = _weapon_grid(h)
	grid.get_parent().custom_minimum_size.y = _safe_h() - 326
	_test_cells.clear()
	for k in _weapon_order():
		var c = _codex_cell(k, func(w): _test_info.text = "%s  ·  %s  ·  %s" % [D.WEAPONS[w].name, D.RARITY[D.WEAPONS[w].tier].name, D.WEAPONS[w].trait], false, true)
		c.pressed.connect(_test_weapon.bind(k)); grid.add_child(c); _test_cells[k] = c
	var ps = _scroller(h, grid.get_parent().custom_minimum_size.y); ps.custom_minimum_size.x = 230
	var pv = VBoxContainer.new(); pv.add_theme_constant_override("separation", 3); ps.add_child(pv)
	for id in D.PERKS:
		var pb = button("%s  %d/%d" % [D.PERKS[id].name, int(kit.perks.get(id, 0)), D.PERKS[id].max], Color(D.PERK_TIERS[D.PERKS[id].tier].col), 13); pv.add_child(pb)
		var bump = func():   # 0, 1 .. max, then back to 0
			if _dragged: return
			kit.perks[id] = (int(kit.perks.get(id, 0)) + 1) % (D.PERKS[id].max + 1)
			pb.text = "%s  %d/%d" % [D.PERKS[id].name, int(kit.perks[id]), D.PERKS[id].max]
		pb.pressed.connect(bump)
		pb.focus_entered.connect(func(): _test_info.text = D.PERKS[id].desc)
	_test_info = label("Tap weapons to take them, perks to stack them.", 13, CREAM, 4); _test_info.custom_minimum_size.x = 820; v.add_child(_test_info)
	_test_lbl = label("", 13, MUSTARD, 4); _test_lbl.custom_minimum_size.x = 820; v.add_child(_test_lbl)
	_test_weapon("")
	var br = _row(12)
	var go = button("START", TOMATO, 24); br.add_child(go); go.pressed.connect(main.start_test)
	var back = button("Back", MINT, 20, INK); br.add_child(back); back.pressed.connect(main.leave_to_title)
	go.grab_focus()

## Tap a weapon to take it (up to 4) or put it back; the ones taken stay lit.
func _test_weapon(k: String) -> void:
	var ws: Array = main.test_kit.weapons
	if _dragged: k = ""   # the finger scrolled the grid: not a tap
	if ws.has(k): ws.erase(k)
	elif k != "" and ws.size() < 4: ws.append(k)
	for w in _test_cells: _test_cells[w].modulate = Color.WHITE if ws.has(w) else Color(0.5, 0.5, 0.5)
	_test_lbl.text = "Weapons: " + (", ".join(ws.map(func(w): return D.WEAPONS[w].name)) if ws.size() else "the chef's own (tap up to 4)")

## The first time something shows up in a run (game._new_thing): a picture, what it is and what it does.
func show_info(id: String) -> void:
	_clear(); screen = "info"; _scrim()
	var v = _column(8)
	var d: Dictionary = D.INFO.get(id, {})
	var boss = id.begins_with("boss:")
	var tag: String = d.get("tag", "NEW BOSS" if boss else "NEW VEGGIE")
	var title: String = d.get("name", "")
	var desc: String = d.get("desc", "")
	var col = MUSTARD
	var pic: Control
	if D.GUIDE.has(id):
		desc = D.GUIDE[id].desc
		if boss:
			for bd in D.BOSS_DEF:
				if bd.kind == id.substr(5): title = "%s, %s" % [bd.name, bd.title]; col = Color(bd.color)
		else: title = D.GUIDE[id].name; col = Color(D.ENEMY[id].body).lightened(0.15)
		pic = _guide_pic(id, Vector2(300, 140), 1.0 if boss else minf(3.4, 46.0 / D.ENEMY[id].r))
	elif id.begins_with("kitchen:"):
		var i = D.THEMES.map(func(th): return th.key).find(id.substr(8))
		title = D.THEMES[i].name; col = Color(D.THEMES[i].accent)
		var row = HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; pic = row
		var each = []
		for k in D.FLOOR_POOL[i]:   # the kitchen's crowd, each once
			if not each.has(k): each.append(k); row.add_child(_guide_pic(k, Vector2(72, 72), minf(1.35, 21.0 / D.ENEMY[k].r)))
	else: pic = _glow_pic(d.pic, Vector2(240, 130), MUSTARD)
	var cc = CenterContainer.new(); cc.add_child(_band("  " + tag + "  ", TOMATO)); v.add_child(cc)
	if D.GUIDE.has(id): v.add_child(_glow(pic, Vector2(300, 140), col))   # the veggie bobbing on a burst of light in its own colour
	else: v.add_child(pic)
	v.add_child(label(title, 30, col, 8))
	var info: Dictionary = D.GUIDE.get(id, d)
	if info.has("does"):   # what it does and how to beat it, in a few big words
		var chips = HBoxContainer.new(); chips.alignment = BoxContainer.ALIGNMENT_CENTER; chips.add_theme_constant_override("separation", 12)
		chips.add_child(_chip(info.does, Color("#d8402f"))); chips.add_child(_chip(info.beat, Color("#2f9e5a"))); v.add_child(chips)
	var ds = label(desc, 14, CREAM.darkened(0.15), 4); ds.custom_minimum_size.x = 520; v.add_child(ds)
	var ok = button("Got it!", TOMATO, 24); v.add_child(ok); ok.pressed.connect(main.close_info)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.grab_focus()

## Today's challenge (same floors for everyone, one twist) and the daily and weekly missions.
func show_daily() -> void:
	Meta.refresh_missions()
	_clear(); screen = "daily"; _scrim()
	var v = _column(3)
	v.custom_minimum_size.x = 720   # labels wrap to the column; give it room so short lines stay on one line
	var info = Meta.daily_info()
	v.add_child(label("Daily Challenge", 28, MUSTARD, 9))
	v.add_child(label(info.mod.name, 22, TOMATO, 7))
	v.add_child(label(info.mod.desc, 14, CREAM, 5))
	var best = int(Meta.daily.best) if int(Meta.daily.day) == Meta.today() else 0
	v.add_child(label("Best today: %d   ·   Streak: %d day%s   ·   New one in %s" % [best, int(Meta.daily.streak), "" if int(Meta.daily.streak) == 1 else "s", _hm(Meta.seconds_to_reset())], 14, CREAM, 4))
	var r = _row(14)
	var play = button("Play today's run", TOMATO, 22); r.add_child(play); play.pressed.connect(main.open_daily)
	_board_button(r)
	var back = button("Back", CREAM, 18, INK); r.add_child(back); back.pressed.connect(show_title)
	v.add_child(label("Today's missions", 17, MINT, 5))
	for m in Meta.missions.daily: v.add_child(_mission_row(m))
	v.add_child(label("This week  (resets in %s)" % _hm(Meta.seconds_to_reset(true)), 17, MINT, 5))
	for m in Meta.missions.weekly: v.add_child(_mission_row(m))
	play.grab_focus()

## A leaderboard button (Google's own screen), where Play Games is and the board exists (tests show it too, to be seen).
func _board_button(r: Control, board := Cloud.BOARD_DAILY) -> void:
	if not (Cloud.available() and board != "") and not main.testing: return
	var b = button("Leaderboard", MUSTARD, 18, INK); r.add_child(b)
	b.pressed.connect(Cloud.show_board.bind(board))

func _mission_row(m: Dictionary) -> Control:
	var d = Meta.mission_def(m.id)
	var row = HBoxContainer.new(); row.add_theme_constant_override("separation", 12); row.alignment = BoxContainer.ALIGNMENT_CENTER
	var done: bool = m.done
	var name_l = label(("✓ " if done else "") + d.text, 15, MINT if done else CREAM, 4); name_l.custom_minimum_size.x = 330
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(name_l)
	var bar = ProgressBar.new(); bar.custom_minimum_size = Vector2(150, 16); bar.show_percentage = false
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.max_value = d.goal; bar.value = int(m.prog)
	var bg = Art.box(); bg.bg_color = Color(0.11, 0.08, 0.13, 0.8); bg.set_corner_radius_all(6); bg.border_color = INK; bg.set_border_width_all(2)
	var fg = Art.box(); fg.bg_color = MINT if done else MUSTARD; fg.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", bg); bar.add_theme_stylebox_override("fill", fg)
	row.add_child(bar)
	for l in [label("%d/%d" % [int(m.prog), d.goal], 14, CREAM, 3), label("★%d" % d.stars, 16, MUSTARD, 4)]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF; l.custom_minimum_size.x = 64
		row.add_child(l)
	return row

func _hm(sec: int) -> String:
	if sec >= 86400: return "%dd %dh" % [sec / 86400, (sec % 86400) / 3600]
	return "%dh %02dm" % [sec / 3600, (sec % 3600) / 60]

const BTN_SIZES = [0.85, 1.0, 1.2]
const OPTS = {   # setting id -> [label, choices]; _opt_get reads the current choice, _opt_next stores the next one
	"graphics": ["Graphics", ["Low", "High"]],
	"shake": ["Screen shake", ["Off", "On"]], "buttons": ["Buttons", ["Small", "Normal", "Large"]], "vibration": ["Vibration", ["Off", "On"]],
	"stick": ["Joystick", ["Floating", "Fixed"]],
}

## Settings, from the title or from the pause menu (Back returns there).
## The title screen's free gift, once a day after an ad: 100 stars, or 1 time in 10 a Design Card.
func _ad_gift() -> void:
	Ads.play(func(watched: bool):
		if not watched or Meta.ad_gift_day == Meta.today(): return
		Meta.ad_gift_day = Meta.today()
		var card = randi() % 10 == 0
		if card: Meta.design_cards += 1
		else: Meta.stars += 100
		Meta.save(); Snd.sfx("legendary")
		if screen == "title": show_title("FREE GIFT: A DESIGN CARD!" if card else "FREE GIFT: ★ +100!"))

## Out of hearts, an ad ready (main._on_ad_offer).
func show_ad_offer() -> void:
	_clear(); screen = "adoffer"; _scrim()
	var v = _column(10)
	v.add_child(label("Out of hearts!", 42, TOMATO, 10))
	v.add_child(label("Watch a short ad to get back up with half your hearts. Once a run.", 18, CREAM, 5))
	var r = _row(14)
	var watch = button("Watch ad", TOMATO, 28); r.add_child(watch); watch.pressed.connect(main.ad_watch)
	var no = button("No thanks", MINT, 22, INK); r.add_child(no); no.pressed.connect(main.ad_skip)
	watch.grab_focus()

func show_settings(from_pause = false) -> void:
	_clear(); screen = "settings"; _scrim()
	var v = _column(10)
	v.add_child(label("Settings", 40, TOMATO, 10))
	var rv = _row(12)
	rv.add_child(_volume_slider("Music", Snd.music_vol, Snd.set_music))
	rv.add_child(_volume_slider("Sound", Snd.sfx_vol, Snd.set_sfx, true))
	for pair in [["graphics", "shake"], ["buttons", "vibration"], ["stick"]]:
		var r = _row(12)
		for id in pair:
			var b = button("", CREAM, 20, INK); b.custom_minimum_size.x = 250
			_opt_label(b, id); b.pressed.connect(_opt_next.bind(b, id)); r.add_child(b)
	var r2 = _row(12)
	var tut = button("Replay tutorial" if Meta.tutorial_done else "Tutorial: on next run", CREAM, 20, INK); r2.add_child(tut)
	tut.pressed.connect(_replay_tutorial.bind(tut))
	if Ads.privacy_needed():   # the law asks for a way to change the ads consent later
		var pv = button("Privacy choices", CREAM, 20, INK); r2.add_child(pv); pv.pressed.connect(Ads.privacy_form)
	var back = button("Back", MINT, 22, INK); r2.add_child(back)
	back.pressed.connect(show_pause if from_pause else show_title.bind(""))
	back.grab_focus()
	if Cloud.available():   # Android with Google Play Games: where the progress is kept
		var r3 = _row(12)
		var cl = label(Cloud.status_text(), 15, CREAM, 4); cl.custom_minimum_size.x = 560; r3.add_child(cl)   # wraps: needs a width in a row
		if not Cloud.signed_in:
			var si = button("Sign in", MINT, 18, INK); r3.add_child(si); si.pressed.connect(Cloud.sign_in)

func _opt_get(id: String) -> int:
	match id:
		"graphics": return 0 if Meta.gfx_low else 1
		"shake": return int(Meta.shake_on)
		"vibration": return int(Meta.vibration)
		"stick": return int(Meta.stick_fixed)
	var best = 0   # buttons: the closest size
	for j in BTN_SIZES.size():
		if absf(BTN_SIZES[j] - Meta.buttons) < absf(BTN_SIZES[best] - Meta.buttons): best = j
	return best

func _opt_next(b: Button, id: String) -> void:
	var i = (_opt_get(id) + 1) % OPTS[id][1].size()
	match id:
		"graphics":
			Meta.gfx_low = i == 0; Meta.gfx_set = true; Meta.save(); main.apply_gfx()
		"shake":
			Meta.shake_on = i == 1; Meta.save()
		"buttons":
			Meta.buttons = BTN_SIZES[i]; Meta.save()
		"stick":
			Meta.stick_fixed = i == 1; Meta.save()
		"vibration":
			Meta.set_vibration(i == 1)
			if i == 1: Haptic.buzz(40)
	_opt_label(b, id)

func _opt_label(b: Button, id: String) -> void:
	b.text = "%s: %s" % [OPTS[id][0], OPTS[id][1][_opt_get(id)]]

## A volume slider on a cream card: the name, a bar to drag (0..100 %) and the percent. `apply` gets 0..1;
## the sound slider plays a blip when let go, so the player hears the new level.
func _volume_slider(title: String, value: float, apply: Callable, blip = false) -> PanelContainer:
	var card = PanelContainer.new(); card.custom_minimum_size = Vector2(250, 0)
	var sb = Art.box(); sb.bg_color = CREAM; sb.border_color = INK; sb.set_border_width_all(4); sb.set_corner_radius_all(6)
	sb.shadow_color = INK; sb.shadow_size = 0; sb.shadow_offset = Vector2(0, 5)
	sb.content_margin_left = 14; sb.content_margin_right = 14; sb.content_margin_top = 4; sb.content_margin_bottom = 6
	card.add_theme_stylebox_override("panel", sb)
	var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 10); card.add_child(h)
	var name_l = label(title, 20, INK, 0); name_l.autowrap_mode = TextServer.AUTOWRAP_OFF; h.add_child(name_l)
	var s = HSlider.new(); s.name = title + "Slider"; s.min_value = 0; s.max_value = 100; s.step = 5
	s.value = roundf(value * 100.0); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size = Vector2(120, 36); s.focus_mode = Control.FOCUS_ALL
	var track = StyleBoxFlat.new(); track.bg_color = Color(INK, 0.25); track.set_corner_radius_all(4)
	track.content_margin_top = 5; track.content_margin_bottom = 5
	var fill = StyleBoxFlat.new(); fill.bg_color = TOMATO; fill.set_corner_radius_all(4)
	fill.content_margin_top = 5; fill.content_margin_bottom = 5
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill); s.add_theme_stylebox_override("grabber_area_highlight", fill)
	h.add_child(s)
	var pct = label("%d%%" % int(s.value), 18, INK, 0); pct.autowrap_mode = TextServer.AUTOWRAP_OFF; pct.custom_minimum_size.x = 56
	h.add_child(pct)
	s.value_changed.connect(func(v):
		pct.text = "Off" if v <= 0 else "%d%%" % int(v)
		apply.call(v / 100.0))
	if blip: s.drag_ended.connect(func(_changed): Snd.sfx("coin"))
	s.gui_input.connect(func(ev):   # a phone sends touches, and HSlider only follows the mouse (emulate_mouse_from_touch is off)
		if (ev is InputEventScreenTouch and ev.pressed) or ev is InputEventScreenDrag:
			s.value = clampf(ev.position.x / maxf(1.0, s.size.x), 0.0, 1.0) * 100.0; s.accept_event()
		elif ev is InputEventScreenTouch and blip: Snd.sfx("coin"))
	pct.text = "Off" if s.value <= 0 else "%d%%" % int(s.value)
	return card

func _replay_tutorial(b: Button) -> void:
	Meta.tutorial_done = false; Meta.save(); b.text = "Tutorial: on next run"

## Google Play Games found a copy while the menu was up: the title screen takes it in (or asks).
func _cloud_resolved() -> void:
	if screen == "title": show_title()

## This phone and Google Play Games both moved on since they last matched: the player keeps one of the two.
func show_cloud_choice() -> void:
	_clear(); screen = "cloud"; _scrim()
	var v = _column(12)
	v.add_child(label("Two saves found", 36, TOMATO, 10))
	var note = label("Pick the one to keep. The other one is replaced.", 16, CREAM, 4); v.add_child(note)
	var r = _row(16)
	for it in [["Google Play Games", Cloud.pending, true, MINT], ["This phone", Meta.to_dict(), false, MUSTARD]]:
		var b = button("%s\n%s" % [it[0], Cloud.summary(it[1])], it[3], 18, INK); b.custom_minimum_size = Vector2(320, 90); r.add_child(b)
		b.pressed.connect(func(): Cloud.settle(it[2]); show_title("Kept the save from %s." % it[0].to_lower()))

## Weapon Codex: every weapon grouped by rarity. Found ones show their icon and stats, the rest a dark silhouette.
var _codex_info: VBoxContainer
## PLAY: the story's opening pages the first time, then the lobby.
func _play() -> void:
	if Meta.lore_seen: main.open_lobby()
	else: show_lore(0, main.open_lobby)

## The story, a page at a time (D.LORE); after the last page `then` runs. Seen once, it stays in the Codex.
func show_lore(i: int, then: Callable) -> void:
	_clear(); screen = "lore"; _scrim()
	var v = _column(10)
	var pg: Dictionary = D.LORE[i]
	v.add_child(label("%d / %d" % [i + 1, D.LORE.size()], 14, MUSTARD, 4))
	v.add_child(label(pg.title, 36, TOMATO, 9))
	var tx = label(pg.text, 18, CREAM, 5); tx.custom_minimum_size.x = 640; v.add_child(tx)
	var r = _row(12)
	var last: bool = i == D.LORE.size() - 1
	var done = func():
		Meta.lore_seen = true; Meta.save(); then.call()
	var nx = button("Let's cook!" if last else "Next", MINT, 22, INK); r.add_child(nx)
	if last: nx.pressed.connect(done)
	else:
		nx.pressed.connect(show_lore.bind(i + 1, then))
		var sk = button("Skip", Color("#8a7f8c"), 18); r.add_child(sk); sk.pressed.connect(done)
	nx.grab_focus()

func show_codex() -> void:
	_clear(); screen = "codex"; _scrim()
	var v = _column(6)
	var keys = _weapon_order()
	var found = keys.filter(func(k): return Meta.codex.has(k)).size()
	v.add_child(label("Weapon Codex", 32, TOMATO, 8))
	v.add_child(label("%d / %d found   ·   ★ %d for each new one" % [found, keys.size(), Meta.CODEX_STARS], 14, MUSTARD, 4))
	var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 16); v.add_child(h)
	var sc = _scroller(h, _safe_h() - 222)
	var col = VBoxContainer.new(); col.add_theme_constant_override("separation", 6); sc.add_child(col)
	_info_column(h)
	var first = null
	var grid: GridContainer = null
	for k in keys:   # one section a rarity, each under its name and count (user: the cursed ones got lost at the bottom)
		var tr: int = D.WEAPONS[k].tier
		if grid == null or tr != D.WEAPONS[grid.get_child(0).get_meta("w")].tier:
			var ks = keys.filter(func(x): return D.WEAPONS[x].tier == tr)
			var hd = label("%s   %d / %d%s" % [D.RARITY[tr].name.to_upper(), ks.filter(func(x): return Meta.codex.has(x)).size(), ks.size(),
				"   ·   from cursed altars and chests" if tr == D.CURSED else ""], 14, D.RARITY[tr].col, 4)
			hd.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; col.add_child(hd)
			grid = GridContainer.new(); grid.columns = 10
			grid.add_theme_constant_override("h_separation", 4); grid.add_theme_constant_override("v_separation", 4); col.add_child(grid)
		var b = _codex_cell(k); b.set_meta("w", k); grid.add_child(b)
		if first == null: first = b
	var br = _row(12)
	var vg = button("Veggie Guide", MUSTARD, 20, INK); br.add_child(vg); vg.pressed.connect(show_guide)
	var cb = button("Cookbook", TOMATO, 20); br.add_child(cb); cb.pressed.connect(show_cookbook)
	var sy = button("Story", Color("#b48cff"), 20, INK); br.add_child(sy); sy.pressed.connect(show_lore.bind(0, show_codex))
	var back = button("Back", MINT, 20, INK); br.add_child(back); back.pressed.connect(_home)
	_codex_show(keys[0]); first.grab_focus()

## The 10-wide grid of weapon cells, in a box that scrolls: 121 weapons run past the bottom of the screen.
func _weapon_grid(parent: Control) -> GridContainer:
	var sc = _scroller(parent, _safe_h() - 222)
	var grid = GridContainer.new(); grid.columns = 10
	grid.add_theme_constant_override("h_separation", 4); grid.add_theme_constant_override("v_separation", 4); sc.add_child(grid)
	return grid

## The info column beside a weapon grid: as tall as the grid, and it scrolls on its own, so a long description
## never makes the page taller and shifts everything (user).
func _info_column(h: HBoxContainer) -> void:
	var sc = _scroller(h, _safe_h() - 222); sc.custom_minimum_size.x = 292
	_codex_info = VBoxContainer.new(); _codex_info.custom_minimum_size = Vector2(280, 0); sc.add_child(_codex_info)

## A box h tall that scrolls (under a finger too, see _input), for lists taller than the screen.
func _scroller(parent: Control, h: float) -> ScrollContainer:
	var sc = ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.follow_focus = true
	sc.custom_minimum_size = Vector2(0, h); parent.add_child(sc)
	return sc

## Every weapon key, by rarity, in table order within a rarity.
func _weapon_order() -> Array:
	var order = []
	var i = 0
	for k in D.WEAPONS:
		order.append([D.WEAPONS[k].tier * 1000 + i, k]); i += 1
	order.sort()
	return order.map(func(o): return o[1])

## Where a screen's Back goes: the lobby when one of its stations opened it, else the title.
func _home() -> void:
	if main.in_lobby: main.back_to_lobby()
	else: show_title()

## The lobby's tip jar: the restaurant's menu and take, the stars waiting, and decor to buy (each adds to the tips).
func show_resto() -> void:
	_clear(); screen = "resto"; _scrim()
	var v = _column(7)
	v.add_child(label("Your Restaurant", 32, MUSTARD, 8))
	var n = Meta.cookbook.size()
	var about = "%d dish%s on the menu  ·  %d ★ a day  ·  holds %d hours" % [n, "" if n == 1 else "es", roundi(Meta.resto_rate() * 24), int(D.RESTO_CAP)]
	var ab = label(about if n > 0 else "Cook a dish at a stove in a run to put it on the menu. Then ghosts come to eat here, even while you're away.", 14, CREAM, 4)
	ab.custom_minimum_size.x = 640; v.add_child(ab)
	v.add_child(_stars_label())
	var w = Meta.resto_waiting()
	var take = button("Collect %d ★" % w if w > 0 else "The tip jar is empty", TOMATO, 22); v.add_child(take)
	take.disabled = w <= 0
	var collect = func():
		Meta.resto_collect(); Snd.sfx("coin"); show_resto()
	take.pressed.connect(collect)
	v.add_child(label("Decor  (each +%d%% tips)" % int(D.DECOR_BONUS * 100), 17, MINT, 5))
	for id in D.DECOR:
		var own = Meta.resto.decor.has(id)
		var b = button("%s  ·  %s" % [D.DECOR[id].name, "OWNED" if own else "%d ★" % D.DECOR[id].cost], MINT if own else CREAM, 16, INK); v.add_child(b)
		b.disabled = own or Meta.stars < D.DECOR[id].cost
		var buy = func():
			if Meta.buy_decor(id): Snd.sfx("buff"); show_resto()
		b.pressed.connect(buy)
	var back = button("Back", MINT, 20, INK); v.add_child(back); back.pressed.connect(_home); back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	(take if not take.disabled else back).grab_focus()

# ------------------------------------------------------------------ the Golden Cloche (D.CLOCHE, Meta.cloche_pull)
const GOLD_TINT = Color(1.2, 0.95, 0.42)   # the silver dish cloche, in gold

func _cloche_pic(size: Vector2) -> TextureRect:
	var pic = _pic("cloche", size); pic.modulate = GOLD_TINT
	return pic

## The lobby's Golden Cloche: the dome big in its glow with the road to the guaranteed legendary under it, the pulls
## (free of the day, the Monthly Card's, stars, an ad's) beside it, and the snacks to pack for the next run.
func show_cloche() -> void:
	_clear(); screen = "cloche"; _scrim(); _ready_ads()
	var v = _column(10)
	var top = HBoxContainer.new(); top.alignment = BoxContainer.ALIGNMENT_CENTER; top.add_theme_constant_override("separation", 20); v.add_child(top)
	var t = label("The Golden Cloche", 32, MUSTARD, 9); t.autowrap_mode = TextServer.AUTOWRAP_OFF; top.add_child(t)
	top.add_child(_chip("★ " + _thousands(Meta.stars), Color("#3a2c42"), 18))
	var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 26); v.add_child(h)
	# left: the dome, the pity road, the snacks
	var l = VBoxContainer.new(); l.add_theme_constant_override("separation", 8); l.custom_minimum_size.x = 340; h.add_child(l)
	var show = _cloche_showcase()
	var sh = HBoxContainer.new(); sh.alignment = BoxContainer.ALIGNMENT_CENTER; sh.add_theme_constant_override("separation", 0); l.add_child(sh)
	if show.size() > 0: sh.add_child(_showcase_skin(show[0]))
	sh.add_child(_glow(_cloche_pic(Vector2(260, 180)), Vector2(290 if show.size() else 340, 220), Color("#ffd23d")))
	if show.size() > 1: sh.add_child(_showcase_skin(show[1]))
	var leg: Color = D.RARITY[4].col
	var bar = ProgressBar.new(); bar.show_percentage = false; bar.max_value = D.CLOCHE_PITY; bar.value = Meta.cloche_pity
	bar.custom_minimum_size = Vector2(320, 30); bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for st in ["background", "fill"]:
		var sb = Art.box(); sb.set_corner_radius_all(6); sb.border_color = INK; sb.set_border_width_all(3)
		sb.bg_color = Color(leg, 0.85) if st == "fill" else Color("#2a1f30"); bar.add_theme_stylebox_override(st, sb)
	var left: int = D.CLOCHE_PITY - Meta.cloche_pity
	var bl = label("LEGENDARY IN %d" % left, 15, CREAM, 5); bl.autowrap_mode = TextServer.AUTOWRAP_OFF
	bl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; bar.add_child(bl)
	l.add_child(bar)
	var have = D.SNACKS.keys().filter(func(k): return int(Meta.snacks.get(k, 0)) > 0)
	if not have.is_empty():   # tap one to pack it: it's eaten at the start of each run while any are left
		var sr = HBoxContainer.new(); sr.alignment = BoxContainer.ALIGNMENT_CENTER; sr.add_theme_constant_override("separation", 8); l.add_child(sr)
		for k in have:
			var sd: Dictionary = D.SNACKS[k]
			var on = Meta.snack == k
			var b = button("", MUSTARD if on else Color("#3a2c42"), 14, INK)
			b.custom_minimum_size = Vector2(76, 80); b.tooltip_text = sd.name + ": " + sd.desc; sr.add_child(b)
			var bv = VBoxContainer.new(); bv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); bv.alignment = BoxContainer.ALIGNMENT_CENTER
			bv.add_theme_constant_override("separation", 0); bv.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(bv)
			var sp = _pic(sd.icon, Vector2(64, 46)); sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; bv.add_child(sp)
			var n = label("x%d" % int(Meta.snacks[k]), 14, CREAM, 4); n.autowrap_mode = TextServer.AUTOWRAP_OFF; n.mouse_filter = Control.MOUSE_FILTER_IGNORE; bv.add_child(n)
			b.pressed.connect(func(): Meta.pack_snack(k); show_cloche())
		if Meta.snack != "":
			var sl = label(D.SNACKS[Meta.snack].name + ": " + D.SNACKS[Meta.snack].desc, 12, Color(D.SNACKS[Meta.snack].col).lightened(0.2), 3)
			sl.custom_minimum_size.x = 340; l.add_child(sl)
	# right: the pulls
	var r = VBoxContainer.new(); r.add_theme_constant_override("separation", 12); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.custom_minimum_size.x = 310; h.add_child(r)
	var first: Button = null
	var wide = func(txt: String, col: Color, fg: Color, n: int, how: String) -> Button:
		var b = button(txt, col, 20, fg); b.custom_minimum_size = Vector2(310, 54); r.add_child(b); b.pressed.connect(_cloche_go.bind(n, how))
		if first == null: first = b
		return b
	if Meta.cloche_free_ready(): wide.call("FREE PULL", MINT, INK, 1, "free")
	if Meta.bonus_pulls > 0: wide.call("BONUS PULL  x%d" % Meta.bonus_pulls, Color("#ff8ad8"), INK, 1, "bonus")   # the calendar's day 7
	if Meta.card_on() and Meta.cloche_card_day != Meta.today(): wide.call("CARD PULL", MUSTARD, INK, 1, "card")   # the Monthly Card's own
	var wait = Meta.cloche_ad_wait()
	if wait == 0 and Ads.can_show(): wide.call("AD PULL", Color("#4fc3ff"), INK, 1, "ad")
	var pr = HBoxContainer.new(); pr.add_theme_constant_override("separation", 10); r.add_child(pr)
	var one = button("x1\n★ %d" % D.CLOCHE_COST, TOMATO, 22); one.custom_minimum_size = Vector2(150, 84); pr.add_child(one)
	one.pressed.connect(_cloche_go.bind(1, "paid")); one.disabled = Meta.stars < D.CLOCHE_COST
	var ten = button("x10\n★ %s" % _thousands(D.CLOCHE_TEN), Color("#c06bff"), 22); ten.custom_minimum_size = Vector2(150, 84); pr.add_child(ten)
	ten.pressed.connect(_cloche_go.bind(10, "paid")); ten.disabled = Meta.stars < D.CLOCHE_TEN
	var epic = _chip("EPIC+", Color(D.RARITY[3].col).darkened(0.2), 12); epic.position = Vector2(96, -14); ten.add_child(epic)   # ten pulls hold an Epic or better
	if wait > 0 and Ads.can_show(): r.add_child(label("Ad pull in " + _hm(wait), 13, Color(CREAM, 0.6), 3))
	var br = HBoxContainer.new(); br.alignment = BoxContainer.ALIGNMENT_CENTER; br.add_theme_constant_override("separation", 10); r.add_child(br)
	var odds = button("Odds", CREAM, 16, INK); br.add_child(odds); odds.pressed.connect(show_cloche_odds)
	var back = button("Back", MINT, 16, INK); br.add_child(back); back.pressed.connect(_home)
	if first == null: first = one if not one.disabled else back
	first.grab_focus()

## The login calendar: seven days of gifts, the ones taken ticked, today's lit; TAKE gives it and goes on to the lobby.
func show_login() -> void:
	_clear(); screen = "login"; _scrim()
	var v = _column(12)
	v.add_child(label("Daily Gifts", 32, MUSTARD, 8))
	var r = _row(8)
	var today: int = Meta.login_day
	var tiles = []
	for i in D.LOGIN.size():
		var g: Dictionary = D.LOGIN[i]
		var on = i == today
		var col = Color("#ff8ad8") if g.has("pull") else MUSTARD
		var card = PanelContainer.new(); card.custom_minimum_size = Vector2(104, 150) if not g.has("pull") else Vector2(124, 150)
		var sb = Art.box(); sb.set_corner_radius_all(8); sb.set_border_width_all(4 if on else 3)
		sb.bg_color = col.darkened(0.7) if on else Color("#2a1f30"); sb.border_color = col if on else Color(CREAM, 0.2)
		sb.content_margin_top = 6; sb.content_margin_bottom = 8; card.add_theme_stylebox_override("panel", sb); r.add_child(card)
		var c = VBoxContainer.new(); c.add_theme_constant_override("separation", 2); card.add_child(c)
		c.add_child(label("DAY %d" % (i + 1), 13, col if on else Color(CREAM, 0.6), 3))
		var pic: Control = _cloche_pic(Vector2(70, 56)) if g.has("pull") else (_pic("dish_stew", Vector2(70, 56)) if g.has("snack") else _perk_pic("star", Vector2(56, 56)))
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(_glow(pic, Vector2(90, 64), col) if on else pic)
		var what = "%d ★" % g.stars if g.has("stars") else ("%d Snack%s" % [g.snack, "" if g.snack == 1 else "s"] if g.has("snack") else "Free Pull")
		c.add_child(label("TAKEN" if i < today else what, 14, MINT if i < today else CREAM, 4))
		if i < today: pic.modulate = Color(1, 1, 1, 0.3)
		tiles.append(card)
	var take = button("TAKE", MINT, 26, INK); take.custom_minimum_size.x = 200; take.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(take)
	take.pressed.connect(func():
		var g = Meta.login_claim()
		if g.is_empty(): _home(); return
		Snd.sfx("legendary" if g.has("pull") else "chest"); Haptic.buzz(60)
		var t = tiles[g.day]; t.pivot_offset = t.size / 2
		var tw = t.create_tween(); tw.tween_property(t, "scale", Vector2(1.2, 1.2), 0.15).set_trans(Tween.TRANS_BACK); tw.tween_property(t, "scale", Vector2.ONE, 0.15)
		tw.tween_interval(0.35); tw.tween_callback(_home))
	take.grab_focus()

## Two legendary skins the player doesn't have yet, the same all day (another pair tomorrow), shown beside the cloche.
func _cloche_showcase() -> Array:
	var pool = D.SKINS.keys().filter(func(k): return not Meta.skins_owned.get(k, false))
	pool.sort()
	var rng = RandomNumberGenerator.new(); rng.seed = Meta.today()
	var out = []
	while out.size() < 2 and pool.size() > 0: out.append(pool.pop_at(rng.randi() % pool.size()))
	return out

func _showcase_skin(k: String) -> Control:
	var c = VBoxContainer.new(); c.add_theme_constant_override("separation", 0); c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(_legend_pic(D.SKINS[k].chef, k, Vector2(110, 140), 1.5))
	var n = label(D.SKINS[k].name, 13, Color(D.RARITY[4].col), 4); n.custom_minimum_size.x = 110; c.add_child(n)
	return c

func _thousands(n: int) -> String:
	return "%d,%03d" % [n / 1000, n % 1000] if n >= 1000 else str(n)

## Every prize and its chance, before any pull (Google Play asks for this on a paid loot box).
func show_cloche_odds() -> void:
	_clear(); screen = "cloche_odds"; _scrim()
	var v = _column(5)
	v.add_child(label("Golden Cloche: Odds", 28, MUSTARD, 8))
	var grid = GridContainer.new(); grid.columns = 3; grid.add_theme_constant_override("h_separation", 26); grid.add_theme_constant_override("v_separation", 3)
	v.add_child(grid)
	for e in D.CLOCHE:
		var rc: Color = D.RARITY[e.tier].col
		var rl = label(D.RARITY[e.tier].name, 15, rc, 4); rl.autowrap_mode = TextServer.AUTOWRAP_OFF; grid.add_child(rl)
		var what = {"skin": "A legendary skin you don't have", "card": "A Design Card", "decor": "Golden decor you don't have",
			"pet": "A pet you don't have", "snack3": "3 of one snack", "snack": "1 snack"}[e.id]
		if e.has("dup"): what += " (have them all: ★ %s)" % _thousands(int(e.dup))
		var wl = label(what, 15, CREAM, 4); wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; wl.custom_minimum_size.x = 480; grid.add_child(wl)
		var pl = label("%s%%" % String.num(e.w, 1), 15, rc, 4); pl.autowrap_mode = TextServer.AUTOWRAP_OFF; grid.add_child(pl)
	for t in ["Each prize of a kind is equally likely: any skin, pet, decor or snack.",
			"A 10-pull holds at least one Epic or better: if the first nine don't, the tenth is drawn from the Epic and Legendary prizes only.",
			"Pity: a legendary skin is guaranteed by pull %d. The count goes back to 0 with each skin, and carries over between days." % D.CLOCHE_PITY,
			"Snacks: Hearty Stew, Head Start, Golden Tip, Lucky Fork (1 in 4 each)."]:
		var l = label(t, 12, Color(CREAM, 0.85), 3); l.custom_minimum_size.x = 700; v.add_child(l)
	var back = button("Back", MINT, 20, INK); v.add_child(back); back.pressed.connect(show_cloche)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; back.grab_focus()

func _cloche_go(n: int, how: String) -> void:
	if how == "ad":
		Ads.play(func(watched: bool):
			if not watched or Meta.cloche_ad_wait() > 0: return
			Meta.cloche_ad_at = Time.get_unix_time_from_system()
			show_cloche_reveal(Meta.cloche_pull(1, false)))
		return
	if how == "free":
		if not Meta.cloche_free_ready(): return
		Meta.cloche_free_day = Meta.today()
	if how == "card":
		if not Meta.card_on() or Meta.cloche_card_day == Meta.today(): return
		Meta.cloche_card_day = Meta.today()
	if how == "bonus":
		if Meta.bonus_pulls <= 0: return
		Meta.bonus_pulls -= 1
	var got = Meta.cloche_pull(n, how == "paid")
	if got.is_empty(): Snd.sfx("deny"); return
	show_cloche_reveal(got)

## The lid comes off: the cloche shakes (longer and harder the better the best prize), light in the best prize's
## rarity colour leaks out from under it, it lifts away in a flash, and the prizes show. A legendary gets a full-screen
## burst of gold first.
func show_cloche_reveal(got: Array) -> void:
	_clear(); screen = "cloche"; _scrim()
	var best = 0
	for g in got: best = maxi(best, int(g.tier))
	var col: Color = D.RARITY[best].col
	var stage = Control.new(); stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	var mid = get_viewport_rect().size / 2 + Vector2(0, 20)
	var glow = {"a": 0.0, "r": 60.0}
	var rays = Control.new(); rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.draw.connect(func():
		var a0 = Time.get_ticks_msec() / 1000.0 * 0.6
		for i in 12:
			var a = a0 + i * TAU / 12
			rays.draw_colored_polygon(PackedVector2Array([mid, mid + Vector2.from_angle(a - 0.1) * glow.r * 4, mid + Vector2.from_angle(a + 0.1) * glow.r * 4]), Color(col, 0.18 * glow.a))
		rays.draw_circle(mid + Vector2(0, 40), glow.r, Color(col, 0.45 * glow.a)))
	_anim_pics.append(rays); stage.add_child(rays)
	var dome = _cloche_pic(Vector2(260, 230)); dome.size = Vector2(260, 230); dome.position = mid - Vector2(130, 130); dome.pivot_offset = Vector2(130, 200)
	stage.add_child(dome)
	var head = label("Lifting the lid...", 26, CREAM, 8); head.autowrap_mode = TextServer.AUTOWRAP_OFF; head.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); head.position.y = 30; stage.add_child(head)
	var shake_t = 0.9 + 0.35 * best   # the wait grows with the prize
	var tw = dome.create_tween()   # dies with the screen
	tw.tween_method(func(k: float):
		if not is_instance_valid(dome): return
		var amp = 0.02 + 0.1 * k * (0.5 + best / 8.0)
		dome.rotation = sin(k * 70.0) * amp
		dome.position = mid - Vector2(130, 130) + Vector2(sin(k * 53.0) * 6 * k, 0)
		glow.a = k; glow.r = 60.0 + 40.0 * k
		if int(k * 12) != int((k - 0.02) * 12): Haptic.buzz(15 + int(25 * k)), 0.0, 1.0, shake_t)
	tw.tween_callback(func():
		Snd.sfx("legendary" if best >= 3 else "chest"); Haptic.buzz(60 + best * 30)
		if best >= 3: _flash(col.lightened(0.6), 0.9 if best == 4 else 0.5))
	tw.tween_property(dome, "position:y", -300.0, 0.55).as_relative().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(dome, "rotation", -0.3, 0.55)
	tw.tween_callback(func():
		if best == 4: _cloche_legendary(got)
		else: _cloche_results(got))

func _flash(c: Color, a: float) -> void:
	var f = ColorRect.new(); f.color = Color(c, a); f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.offset_left = -200; f.offset_top = -200; f.offset_right = 200; f.offset_bottom = 200
	add_child(f)
	var tw = f.create_tween(); tw.tween_property(f, "color:a", 0.0, 0.7); tw.tween_callback(f.queue_free)

## A legendary: gold everywhere and the word, big, before the prizes.
func _cloche_legendary(got: Array) -> void:
	_clear(); screen = "cloche"; _scrim()
	var gold: Color = D.RARITY[4].col
	var v = _column(6)
	var g0 = got.filter(func(g): return g.tier == 4)[0]
	var w = label("LEGENDARY!", 64, gold, 14); w.autowrap_mode = TextServer.AUTOWRAP_OFF; v.add_child(w)
	if g0.key != "": v.add_child(_legend_pic(D.SKINS[g0.key].chef, g0.key, Vector2(300, 250), 3.4))
	else: v.add_child(_glow(_perk_pic("star", Vector2(120, 120)), Vector2(200, 200), gold))
	v.add_child(label(D.SKINS[g0.key].name if g0.key != "" else "You have every skin: ★ %s" % _thousands(g0.stars), 28, CREAM, 8))
	if g0.key != "":
		v.add_child(label(D.SKINS[g0.key].title, 15, Color(CREAM, 0.7), 5))
	var b = button("Awesome!", MUSTARD, 24, INK); v.add_child(b); b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_cloche_results.bind(got) if got.size() > 1 else show_cloche); b.grab_focus()
	_flash(Color("#fff6b0"), 0.9)
	var tw = w.create_tween().set_loops(4)
	tw.tween_callback(func(): w.pivot_offset = w.size / 2)
	tw.tween_property(w, "scale", Vector2(1.12, 1.12), 0.18).set_trans(Tween.TRANS_BACK)
	tw.tween_property(w, "scale", Vector2.ONE, 0.18)

## The prizes, a card each, turning over one after another.
func _cloche_results(got: Array) -> void:
	_clear(); screen = "cloche"; _scrim()
	var v = _column(10)
	v.add_child(label("You won!" if got.size() == 1 else "Your 10 prizes", 30, MUSTARD, 8))
	var grid = GridContainer.new(); grid.columns = mini(got.size(), 5); grid.add_theme_constant_override("h_separation", 10); grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)
	for i in got.size():
		var card = _prize_card(got[i], got.size() == 1)
		grid.add_child(card); _flip_in(card, i)
	var r = _row(12)
	r.add_child(_chip("★ " + _thousands(Meta.stars), Color("#3a2c42"), 16))
	var cost: int = D.CLOCHE_TEN if got.size() == 10 else D.CLOCHE_COST
	var again = button("Again x%d  ·  ★ %s" % [got.size(), _thousands(cost)], TOMATO if got.size() == 1 else Color("#c06bff"), 20); r.add_child(again)
	again.disabled = Meta.stars < cost
	again.pressed.connect(_cloche_go.bind(got.size(), "paid"))
	var ok = button("OK", MINT, 20, INK); ok.custom_minimum_size.x = 110; r.add_child(ok); ok.pressed.connect(show_cloche); ok.grab_focus()

## A prize: its rarity on a ribbon, its picture on a burst of the rarity's colour, its name.
func _prize_card(g: Dictionary, big: bool) -> PanelContainer:
	var rc: Color = D.RARITY[g.tier].col
	var w = 250.0 if big else 150.0
	var card = PanelContainer.new(); card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb = Art.box(); sb.bg_color = rc.darkened(0.82); sb.set_corner_radius_all(8); sb.set_border_width_all(3 if g.tier < 3 else 4); sb.border_color = rc
	sb.content_margin_left = 6; sb.content_margin_right = 6; sb.content_margin_top = 6; sb.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", sb); card.custom_minimum_size.x = w + 12
	var c = VBoxContainer.new(); c.add_theme_constant_override("separation", 2); card.add_child(c)
	c.add_child(_chip(D.RARITY[g.tier].name.to_upper(), rc.darkened(0.35), 15 if big else 12))
	var ps = Vector2(w * 0.8, 130 if big else 76)
	var pic: Control
	var nm := ""
	if g.stars > 0:
		pic = _perk_pic("star", ps); nm = "+%s ★" % _thousands(g.stars)
	else:
		match g.id:
			"skin": pic = _legend_pic(D.SKINS[g.key].chef, g.key, ps, 1.4 if big else 0.9); nm = D.SKINS[g.key].name
			"pet": pic = _pet_pic(g.key, ps, 1.6 if big else 1.0); nm = D.PETS[g.key].name
			"decor": pic = _decor_pic(g.key, ps, 1.6 if big else 1.0); nm = D.GOLD_DECOR[g.key].name
			"card": pic = _pic("station_bench", ps); nm = "Design Card"
			_: pic = _pic(D.SNACKS[g.key].icon, ps); nm = "%s x%d" % [D.SNACKS[g.key].name, g.n]
	c.add_child(_glow(pic, Vector2(w, (150 if big else 92)), rc))
	var nl = label(nm, 18 if big else 13, CREAM, 4); nl.custom_minimum_size.x = w; c.add_child(nl)
	if big:
		var why = {"decor": "+%d%% tips in your restaurant" % int(D.DECOR_BONUS * 100), "card": "Unlock any weapon at the Workbench",
			"pet": "Pick it in the Pet Basket", "skin": "Wear it from the Wardrobe"}.get(g.id, D.SNACKS[g.key].desc if D.SNACKS.has(g.key) else "")
		if g.stars == 0 and why != "":
			var wl = label(why, 13, Color(CREAM, 0.75), 3); wl.custom_minimum_size.x = w; c.add_child(wl)
	return card

## A golden decor piece as the lobby draws it (entity_view._draw_gold_decor), or the carpet, gold-edged red.
func _decor_pic(key: String, size: Vector2, s: float) -> Control:
	var c = Control.new(); c.custom_minimum_size = size; c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if key == "carpet":
		c.draw.connect(func():
			var r = Rect2(c.size / 2 - Vector2(26, 18) * s, Vector2(52, 36) * s)
			c.draw_rect(r, INK); c.draw_rect(r.grow(-2 * s), Color("#ffc23d")); c.draw_rect(r.grow(-6 * s), Color("#b3243a")))
		return c
	var ev = preload("res://scripts/entity_view.gd").new(); ev.game = main.game; ev.decor_only = key; ev.scale = Vector2(s, s)
	c.add_child(ev); c.draw.connect(func(): ev.position = Vector2(c.size.x / 2, c.size.y * 0.92))   # follows the card's flip and bob
	_anim_pics.append(c); _anim_pics.append(ev)
	return c

## The Store: real money through Google Play (Billing, D.STORE). Off a Play build it says it's closed.
func show_store() -> void:
	_clear(); screen = "store"; _scrim()
	if not Billing.changed.is_connected(_store_changed): Billing.changed.connect(_store_changed)
	var v = _column(8)
	var top = HBoxContainer.new(); top.alignment = BoxContainer.ALIGNMENT_CENTER; top.add_theme_constant_override("separation", 12); v.add_child(top)
	var t = label("The Store", 32, MUSTARD, 8); t.autowrap_mode = TextServer.AUTOWRAP_OFF; top.add_child(t)
	top.add_child(_chip("★ " + _thousands(Meta.stars), Color("#3a2c42"), 16))
	top.add_child(_chip("Skin Tickets %d" % Meta.skin_tickets, Color("#3a2c42"), 16))
	top.add_child(_chip("Design Cards %d" % Meta.design_cards, Color("#3a2c42"), 16))
	var list = VBoxContainer.new(); list.add_theme_constant_override("separation", 10); list.custom_minimum_size.x = 860
	_scroller(v, _safe_h() - 150).add_child(list)
	var first = []   # the first BUY button, focused
	var ban = VBoxContainer.new(); ban.add_theme_constant_override("separation", 10); list.add_child(ban)   # the one-time offer and the Monthly Card, wide
	var packs = HBoxContainer.new(); packs.add_theme_constant_override("separation", 12)
	var more = HBoxContainer.new(); more.add_theme_constant_override("separation", 12)
	for id in D.STORE:
		var it: Dictionary = D.STORE[id]
		if it.get("offer", false) and Meta.starter_left() <= 0: continue
		var wide: bool = it.get("offer", false) or it.give.has("card_days") or it.give.has("pass")
		(ban if wide else packs if it.give.has("stars") else more).add_child(_store_card(id, wide, first))
	for sec in [["STARS", packs], ["SPECIALS", more]]:
		var h = label(sec[0], 15, Color(CREAM, 0.55), 4); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; list.add_child(h)
		list.add_child(sec[1])
	var msg = Billing.note if Billing.note != "" else ("" if Billing.available() else "The Store opens in the Google Play version of the game.")
	if msg != "": v.add_child(label(msg, 14, MUSTARD, 4))
	var back = button("Back", MINT, 20, INK); v.add_child(back); back.pressed.connect(_store_back)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	(first[0] if first.size() else back).grab_focus()

## Each Store item's colour: its card's glow and border.
const STORE_COL = {"starter_pack": "#ff6a3d", "monthly_card": "#ffd23d", "stars_s": "#ffd23d", "stars_m": "#ffb43d", "stars_l": "#ff9a3d", "skin_ticket": "#c06bff", "design_card": "#4fc3ff", "phoenix_heart": "#ff5a4a", "chef_pass": "#ffb52e"}

## One Store item: wide (picture beside the words) or tall (picture over them), its tag or the first buy's x2, the price.
func _store_card(id: String, wide: bool, first: Array) -> Control:
	var it: Dictionary = D.STORE[id]
	var offer: bool = it.get("offer", false)
	var col = Color(STORE_COL.get(id, "#ffd23d"))
	var done: bool = (it.get("once", false) and (Meta.bought.get(id, false) or (id == "phoenix_heart" and Meta.phoenix_heart))) or (id == "chef_pass" and Meta.pass_gold())
	var x2: bool = it.give.has("stars") and not it.get("once", false) and not offer and not Meta.doubled.get(id, false)   # Billing.grant doubles a pack's first buy
	var card = PanelContainer.new(); card.size_flags_horizontal = Control.SIZE_EXPAND_FILL; card.tooltip_text = it.desc
	var sb = Art.box(); sb.bg_color = Color(0.25, 0.1, 0.06, 0.95) if offer else Color("#2a1f30", 0.97); sb.set_corner_radius_all(8); sb.set_border_width_all(3)
	sb.border_color = col if offer or wide or it.has("tag") or x2 else Color(col, 0.35)
	sb.content_margin_left = 12; sb.content_margin_right = 12; sb.content_margin_top = 10; sb.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", sb)
	var b = button("OWNED" if done else Billing.prices.get(id, it.price), MINT if done else TOMATO, 22, INK if done else CREAM)
	b.custom_minimum_size.x = 150; b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.disabled = done
	b.pressed.connect(Billing.buy.bind(id))
	if first.is_empty() and not done: first.append(b)
	var chip: Control = null
	if x2: chip = _chip("x2 FIRST BUY", Color("#d8402f"), 13)
	elif it.has("tag"): chip = _chip(it.tag, Color("#d8402f") if offer else Color("#2f9e5a"), 13)
	var short: String = it.short
	if x2: short = "%s ★ the first time" % _thousands(int(it.give.stars) * 2)
	var sk = D.pass_skin(Meta.pass_season())
	var art = _legend_pic(D.SKINS[sk].chef, sk, Vector2(100, 80), 0.75) if id == "chef_pass" else _perk_pic(it.icon, Vector2(100, 80))
	if it.icon == "cloche": art.modulate = GOLD_TINT
	var pic = _glow(art, Vector2(130, 100) if wide else Vector2(170, 112), col)
	var n = label(it.name, 22 if wide else 19, MUSTARD if wide else CREAM, 5); n.autowrap_mode = TextServer.AUTOWRAP_OFF
	if wide:
		var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 12); card.add_child(h)
		h.add_child(pic)
		var c = VBoxContainer.new(); c.add_theme_constant_override("separation", 4); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(c)
		var nr = HBoxContainer.new(); nr.add_theme_constant_override("separation", 10); c.add_child(nr)
		nr.add_child(n)
		if chip: nr.add_child(chip)
		var sl = label(short, 16, CREAM, 3); sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; sl.custom_minimum_size.x = 480; c.add_child(sl)
		var when = ("ONE TIME ONLY  ·  ENDS IN " + _hours(Meta.starter_left())) if offer else ("%d days left" % Meta.card_days_left() if Meta.card_on() else "")
		if id == "chef_pass": when = "SEASON ENDS IN %d DAYS  ·  TIER %d/%d" % [Meta.pass_days_left(), Meta.pass_tier(), D.PASS_TIERS]
		if when != "":
			var wl = label(when, 12, Color("#ff8a6a") if offer else MINT, 3); wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; c.add_child(wl)
		h.add_child(b)
		return card
	var c = VBoxContainer.new(); c.add_theme_constant_override("separation", 4); card.add_child(c)
	if chip == null:   # an unseen chip keeps the cards' pictures in line
		chip = _chip("-", Color.BLACK, 13); chip.modulate.a = 0.0
	c.add_child(chip); c.add_child(pic); c.add_child(n)
	c.add_child(label(short, 14, MUSTARD, 3))
	c.add_child(b)
	return card

## The Chef's Pass: the season's skin on the left, the 30 tiers (free gift over gold gift) to scroll, the XP to the
## next tier, and the gold track to buy.
func show_pass() -> void:
	_clear(); screen = "pass"; _scrim()
	if not Billing.changed.is_connected(_store_changed): Billing.changed.connect(_store_changed)
	var tier = Meta.pass_tier(); var gold = Meta.pass_gold()
	var v = _column(8)
	var top = _row(12)
	var t = label("Chef's Pass", 32, MUSTARD, 8); t.autowrap_mode = TextServer.AUTOWRAP_OFF; top.add_child(t)
	top.add_child(_chip("ENDS IN %d DAYS" % Meta.pass_days_left(), Color("#3a2c42"), 16))
	if gold: top.add_child(_chip("GOLD", Color("#c98a12"), 16))
	var mid = _row(16)
	var sk = D.pass_skin(Meta.pass_season())
	var left = VBoxContainer.new(); left.add_theme_constant_override("separation", 2); mid.add_child(left)
	left.add_child(_legend_pic(D.SKINS[sk].chef, sk, Vector2(150, 170), 1.2))
	left.add_child(label(D.SKINS[sk].name, 16, Color(D.RARITY[4].col), 4))
	left.add_child(label("GOLD TIER %d" % D.PASS_TIERS, 13, Color(CREAM, 0.7), 3))
	var right = VBoxContainer.new(); right.add_theme_constant_override("separation", 6); mid.add_child(right)
	var xp = int(Meta.chef_pass.xp) % D.PASS_XP
	right.add_child(label("TIER %d / %d" % [tier, D.PASS_TIERS] + ("" if tier >= D.PASS_TIERS else "   ·   %d / %d XP" % [xp, D.PASS_XP]), 18, CREAM, 5))
	var bar = Control.new(); bar.custom_minimum_size = Vector2(680, 12); right.add_child(bar)
	var fill = 1.0 if tier >= D.PASS_TIERS else float(xp) / D.PASS_XP
	bar.draw.connect(func():
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Color("#2a1f30"))
		bar.draw_rect(Rect2(Vector2.ZERO, Vector2(bar.size.x * fill, bar.size.y)), Color(D.RARITY[4].col))
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), INK, false, 2.0))
	var sc = ScrollContainer.new(); sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.custom_minimum_size = Vector2(680, 0); right.add_child(sc)
	var strip = HBoxContainer.new(); strip.add_theme_constant_override("separation", 6); sc.add_child(strip)
	for i in D.PASS_TIERS:
		var col = VBoxContainer.new(); col.add_theme_constant_override("separation", 4); strip.add_child(col)
		col.add_child(label(str(i + 1), 14, MUSTARD if i + 1 == tier + 1 else (MINT if i < tier else Color(CREAM, 0.5)), 4))
		col.add_child(_pass_cell(false, i + 1, i < tier, true))
		col.add_child(_pass_cell(true, i + 1, i < tier and gold, gold))
	sc.set_deferred("scroll_horizontal", maxi(0, tier - 3) * 90)   # the tiers just reached in sight
	var r = _row(14)
	var back = button("Back", MINT, 20, INK)
	if not gold:
		var buy = button("Unlock Gold  ·  " + Billing.prices.get("chef_pass", D.STORE.chef_pass.price), TOMATO, 24); r.add_child(buy)
		buy.pressed.connect(Billing.buy.bind("chef_pass"))
		buy.grab_focus()
	r.add_child(back); back.pressed.connect(_store_back)
	if gold: back.grab_focus()
	if Billing.note != "": v.add_child(label(Billing.note, 14, MUSTARD, 4))

## One gift on the Pass: its picture and what it is, lit once it's yours (got), faded while the gold track is shut.
func _pass_cell(gold: bool, t: int, got: bool, open: bool) -> Control:
	var g = D.pass_gift(gold, t)
	var col = Color(D.RARITY[4].col) if gold else MINT
	var card = PanelContainer.new(); card.custom_minimum_size = Vector2(84, 80)
	var sb = Art.box(); sb.set_corner_radius_all(8); sb.set_border_width_all(3)
	sb.bg_color = col.darkened(0.7) if got else Color("#2a1f30"); sb.border_color = col if got else Color(col, 0.3)
	card.add_theme_stylebox_override("panel", sb)
	var c = VBoxContainer.new(); c.alignment = BoxContainer.ALIGNMENT_CENTER; c.add_theme_constant_override("separation", 0); card.add_child(c)
	var ps = Vector2(44, 34)
	var sk = D.pass_skin(Meta.pass_season())
	var pic: Control
	if g.has("skin"): pic = _legend_pic(D.SKINS[sk].chef, sk, Vector2(52, 44), 0.45)
	elif g.has("pull"): pic = _cloche_pic(ps)
	elif g.has("snack"): pic = _pic("dish_stew", ps)
	elif g.has("card"): pic = _perk_pic("station_bench", ps)
	else: pic = _perk_pic("star", ps)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if not open: pic.modulate = Color(1, 1, 1, 0.35)
	c.add_child(pic)
	var tl = label("Card" if g.has("card") else ("Skin" if g.has("skin") else _gift_text(g)), 10, CREAM if open else Color(CREAM, 0.45), 3)
	tl.autowrap_mode = TextServer.AUTOWRAP_OFF; c.add_child(tl)
	return card

## A gift in a few words (D.pass_gift's or Meta.give's).
func _gift_text(g: Dictionary) -> String:
	if g.has("stars"): return "%d ★" % g.stars
	if g.has("pull"): return "%d Pull%s" % [g.pull, "" if g.pull == 1 else "s"]
	if g.has("card"): return "Design Card"
	if g.has("ticket"): return "Skin Ticket"
	if g.has("skin"): return D.SKINS[g.skin].name if g.skin is String else "Legendary Skin"
	return "Snack"

## A run's Pass XP and the gifts its tiers paid, as end-screen lines.
func _pass_lines(v: Control, ps: Dictionary) -> void:
	if ps.is_empty() or int(ps.xp) <= 0: return
	v.add_child(label("CHEF'S PASS  +%d XP  ·  TIER %d" % [ps.xp, ps.tier], 17, Color(D.RARITY[4].col), 6))
	if ps.gifts.size():
		var l = label(", ".join(ps.gifts.map(func(x): return ("GOLD " if x[0] else "") + _gift_text(x[2]))), 15, CREAM, 4)
		l.custom_minimum_size.x = 760; v.add_child(l)

## "47h 12m" (or "12m") left.
func _hours(s: float) -> String:
	var m: int = int(s / 60.0)
	return ("%dh %02dm" % [m / 60, m % 60]) if m >= 60 else "%dm" % m

## The Starter Pack, offered once in the lobby after the first run: what's inside as pills, the clock, BUY or later.
func show_offer() -> void:
	_clear(); screen = "offer"; _scrim()
	if not Billing.changed.is_connected(_store_changed): Billing.changed.connect(_store_changed)
	var it: Dictionary = D.STORE.starter_pack
	var v = _column(8)
	v.add_child(_band("ONE-TIME OFFER  ·  ENDS IN " + _hours(Meta.starter_left()), Color("#d8402f")))
	v.add_child(label(it.name, 34, MUSTARD, 8))
	v.add_child(_glow_pic(it.icon, Vector2(220, 120), MUSTARD))
	for t in ["+500 STARS", "+1 LEGENDARY SKIN TICKET", "+1 DESIGN CARD"]: v.add_child(_chip(t, Color("#2f9e5a")))
	v.add_child(label("Worth $6", 14, Color(CREAM, 0.7), 3))
	var r = _row(14)
	var buy = button(Billing.prices.get("starter_pack", it.price), TOMATO, 24, CREAM); r.add_child(buy)
	buy.pressed.connect(Billing.buy.bind("starter_pack"))
	var later = button("Later", MINT, 20, INK); r.add_child(later); later.pressed.connect(_store_back)
	if Billing.note != "": v.add_child(label(Billing.note, 14, MUSTARD, 4))
	buy.grab_focus()

func _store_changed() -> void:
	if screen == "store": show_store()
	elif screen == "pass": show_pass()
	elif screen == "offer": show_offer() if Meta.starter_left() > 0 else _store_back()

func _store_back() -> void:
	Billing.note = ""; _home()

## The lobby's workbench: build a weapon you've found for stars (D.CRAFT_STARS by rarity); the next run starts with
## it in hand. One waits on the bench at a time.
func show_workbench() -> void:
	_clear(); screen = "bench"; _scrim()
	var v = _column(6)
	v.add_child(label("The Workbench", 32, MUSTARD, 8))
	var ready = "Ready for your next run: " + D.WEAPONS[Meta.craft].name if Meta.craft != "" else "Find a weapon in enough runs to build it, or unlock it for good with a Design Card. Your next run starts with it."
	v.add_child(label(ready, 14, MINT if Meta.craft != "" else CREAM, 4))
	v.add_child(label("★ %d stars  ·  %d Design Card%s" % [Meta.stars, Meta.design_cards, "" if Meta.design_cards == 1 else "s"], 18, MUSTARD, 6))
	var keys = _weapon_order().filter(func(k): return not Meta._starters().has(k) and D.WEAPONS[k].tier != D.CURSED)   # a cursed weapon is never built
	var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 16); v.add_child(h)
	var grid = _weapon_grid(h)
	_info_column(h)
	for k in keys: grid.add_child(_codex_cell(k, _bench_show, false, true))   # the bench shows them all: a card can open any   # no hover: the pointer crosses cells on its way to Build
	var back = button("Back", MINT, 22, INK); v.add_child(back); back.pressed.connect(_home)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var found = keys.filter(func(k): return Meta.codex.has(k))
	_bench_show(Meta.craft if Meta.craft != "" else (found[0] if found.size() else keys[0]))
	back.grab_focus()

func _bench_show(k: String) -> void:
	_codex_show(k, true)
	var cost: int = D.CRAFT_STARS[D.WEAPONS[k].tier]
	var need: int = D.CRAFT_FINDS[D.WEAPONS[k].tier]
	var short = Meta.finds_short(k)
	var fl = label("Unlocked with a Design Card" if Meta.blueprints.has(k) else "Found in %d of %d runs" % [mini(int(Meta.codex.get(k, 0)), need), need], 13, MINT if short == 0 else CREAM, 3)
	fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; _codex_info.add_child(fl)
	var card = short > 0 and Meta.design_cards > 0 and Meta.craft != k   # a Design Card unlocks it for good
	var b = button("ON THE BENCH" if Meta.craft == k else ("UNLOCK + BUILD  ★ %d  (1 CARD)" % cost if card else "BUILD  ★ %d" % cost), MINT, 20, INK)
	b.disabled = Meta.craft != "" or Meta.stars < cost or (short > 0 and not card)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(_build.bind(k, card)); _codex_info.add_child(b)
	var why = ""
	if Meta.craft != "" and Meta.craft != k: why = "One at a time: take it on a run first."
	elif Meta.craft == "" and short > 0 and not card: why = "Find it %d more time%s, or unlock it for good with a Design Card from the Store." % [short, "" if short == 1 else "s"]
	elif Meta.craft == "" and Meta.stars < cost: why = "Not enough stars yet."
	if why != "":
		var l = label(why, 12, MUSTARD, 3); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; _codex_info.add_child(l)

func _build(k: String, card := false) -> void:
	if not Meta.craft_weapon(k, card):
		Snd.sfx("deny"); return
	Snd.sfx("buy")
	var y: int = find_children("*", "ScrollContainer", true, false)[0].scroll_vertical
	show_workbench()
	await get_tree().process_frame   # the new grid needs its size before it can scroll back to where the chef was (user: it jumped to the top)
	var sc = find_children("*", "ScrollContainer", true, false).filter(func(c): return not c.is_queued_for_deletion())
	if sc.size(): sc[0].scroll_vertical = y

func _codex_cell(k: String, show := Callable(), hover := true, all := false) -> Button:
	var known = all or Meta.codex.has(k)
	var rc: Color = D.RARITY[D.WEAPONS[k].tier].col
	var b = Button.new(); b.focus_mode = Control.FOCUS_ALL; b.custom_minimum_size = Vector2(52, 40)
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb = Art.box(); sb.bg_color = Color(0.11, 0.08, 0.13, 0.9 if known else 0.55)
		sb.border_color = MUSTARD if st == "focus" or st == "hover" else Color(rc, 1.0 if known else 0.35)
		sb.set_border_width_all(3 if st == "focus" or st == "hover" else 2); sb.set_corner_radius_all(6)
		b.add_theme_stylebox_override(st, sb)
	var pic = _pic("weapon_" + k, Vector2(48, 30)); pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not known: pic.modulate = Color(0, 0, 0, 0.6)
	b.add_child(pic)
	var fx = D.effects(D.WEAPONS[k])
	if known and not fx.is_empty():   # its first effect, small in the corner
		var ic = _fx_pic(fx[0], 1.3); ic.position = Vector2(52 - 13, 40 - 13); b.add_child(ic)
	var f: Callable = _codex_show if show.is_null() else show
	b.pressed.connect(f.bind(k)); b.focus_entered.connect(f.bind(k))
	if hover: b.mouse_entered.connect(f.bind(k))
	return b

## A weapon effect icon (Px.FX_ICON) as a control, `s` units an art pixel.
func _fx_pic(kind: String, s: float) -> Control:
	var c = Control.new(); c.custom_minimum_size = Vector2(9, 9) * s; c.size = c.custom_minimum_size; c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func(): Px.fx_icon(c, kind, Vector2.ZERO, s))
	return c

func _codex_show(k: String, reveal := false) -> void:
	for c in _codex_info.get_children(): c.queue_free()
	var d: Dictionary = D.WEAPONS[k]
	var known = reveal or Meta.codex.has(k)
	var rc: Color = D.RARITY[d.tier].col
	var pic = _pic("weapon_" + k, Vector2(200, 96))
	if not known: pic.modulate = Color(0, 0, 0, 0.6)
	_codex_info.add_child(pic)
	var lines = [[d.name if known else "???", 22, rc], [D.RARITY[d.tier].name.to_upper(), 12, rc]]
	if known:
		var cost = D.shot_cost(k)
		lines.append(["DMG %s   ·   DPS %d" % [main.game.dmg_text(d), main.game.dps(k)], 14, CREAM])
		lines.append(["COST  1 tip per shot" if d.has("tip") or d.has("coin") else ("ENERGY  free (it fires itself)" if d.has("possessed") else "ENERGY  free (a chef's starter)" if cost == 0 else "ENERGY  %d a second of fire" % roundi(D.ENERGY_PER_SEC[d.tier])), 14, Color("#9fe0ff")])
		lines.append([d.chip.replace("|", "  ·  "), 15, Color("#6fdc6a")])
		var fx = D.effects(d)
		if not fx.is_empty():   # its effects as pixel icons, each with its word
			var row = HFlowContainer.new(); row.custom_minimum_size.x = 280; row.add_theme_constant_override("h_separation", 10)
			for e in fx:
				var cell = HBoxContainer.new(); cell.add_theme_constant_override("separation", 4)
				var fl = label(Px.FX_NAME[e], 12, CREAM, 3); fl.autowrap_mode = TextServer.AUTOWRAP_OFF   # else it wraps a letter a line
				cell.add_child(_fx_pic(e, 2.0)); cell.add_child(fl); row.add_child(cell)
			lines.append(row)
		lines.append([d.get("more", d.trait), 14, CREAM])
		if d.has("curse"): lines.append(["CURSE: " + d.curse + " It never lets go. Found only at the Altar of the Damned and in the Cursed Chest.", 13, Color("#ff6a8a")])
		lines.append(["Picked up %d time%s" % [int(Meta.codex.get(k, 0)), "" if int(Meta.codex.get(k, 0)) == 1 else "s"], 12, MUSTARD])
		if D.EVOLVE.has(k):   # its evolution: what fills it, what it gives and its boss finisher
			var ev: Dictionary = D.EVOLVE[k]
			var red = Color("#ff6a7a")
			if Meta.evolved.has(k): _codex_info.add_child(_pic("weapon_" + k + "_evo", Vector2(160, 70)))
			lines.append(["EVOLVES INTO  " + ev.name.to_upper(), 15, red])
			lines.append(["Charge: " + ev.how, 12, CREAM])
			lines.append(["Power: " + ev.power, 12, CREAM])
			lines.append(["Boss finisher, " + ev.fin + ": " + ev.fin_desc, 12, CREAM])
			lines.append(["Evolved before: starts every run %d%% charged" % roundi(D.EVO_MASTERY * 100) if Meta.evolved.has(k) else "Never evolved yet", 12, MUSTARD])
	else:
		lines.append(["Not found yet. Look in chests, shops and on the floor.", 14, CREAM])
	for ln in lines:
		if ln is Control: _codex_info.add_child(ln); continue
		var l = label(ln[0], ln[1], ln[2], 4); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.custom_minimum_size.x = 280
		_codex_info.add_child(l)

## Pets: one comes along on every run. Owned ones can be chosen, the rest bought with stars.
func show_pets() -> void:
	_clear(); screen = "pets"; _scrim()
	var v = _column(8)
	v.add_child(label("Pets", 36, TOMATO, 9))
	v.add_child(_stars_label())
	var r = _row(12)
	var focus_b = null
	for id in D.PETS:
		var d: Dictionary = D.PETS[id]
		var owned: bool = Meta.pets_owned.get(id, false)
		var card = PanelContainer.new()
		var sb = Art.box(); sb.bg_color = Color(0.11, 0.08, 0.13, 0.9); sb.set_corner_radius_all(6); sb.set_border_width_all(3)
		sb.border_color = MUSTARD if Meta.pet == id else INK
		sb.content_margin_left = 10; sb.content_margin_right = 10; sb.content_margin_top = 8; sb.content_margin_bottom = 10
		card.add_theme_stylebox_override("panel", sb); r.add_child(card)
		var c = VBoxContainer.new(); c.add_theme_constant_override("separation", 4); card.add_child(c)
		c.add_child(_pet_pic(id, Vector2(180, 110), 2.1))
		c.add_child(label(d.name, 22, Color(d.col), 6))
		c.add_child(label(d.what, 12, CREAM, 3))
		var ds = label(d.desc, 13, CREAM, 3); ds.custom_minimum_size = Vector2(180, 54); c.add_child(ds)
		var txt = "Chosen" if Meta.pet == id else ("Choose" if owned else "★ %d" % d.cost)
		var b = button(txt, MUSTARD if Meta.pet == id else (MINT if owned else CREAM), 18, INK)
		b.disabled = Meta.pet == id or (not owned and Meta.stars < d.cost)
		b.pressed.connect(_pick_pet.bind(id)); c.add_child(b)
		if focus_b == null and not b.disabled: focus_b = b
	var back = button("Back", MINT, 22, INK); v.add_child(back); back.pressed.connect(_home)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	(focus_b if focus_b else back).grab_focus()

## Cookbook (from the Codex and the Guide): every stove dish. Cooked ones show their mix, bonus and count; the rest
## are dark shapes until you cook them once.
var _cook_info: VBoxContainer
func show_cookbook() -> void:
	_clear(); screen = "cookbook"; _scrim()
	var v = _column(6)
	v.add_child(label("Cookbook", 32, TOMATO, 8))
	var found = D.DISHES.filter(func(d): return Meta.cookbook.has(d.id)).size()
	v.add_child(label("%d / %d cooked   ·   ★ %d for each new one" % [found, D.DISHES.size(), Meta.COOK_STARS], 14, CREAM, 4))
	var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 16); v.add_child(h)
	var grid = GridContainer.new(); grid.columns = 5
	grid.add_theme_constant_override("h_separation", 4); grid.add_theme_constant_override("v_separation", 4); h.add_child(grid)
	_cook_info = VBoxContainer.new(); _cook_info.custom_minimum_size = Vector2(300, 0); _cook_info.add_theme_constant_override("separation", 4); h.add_child(_cook_info)
	var first = null
	for d in D.DISHES:
		var known = Meta.cookbook.has(d.id)
		var b = Button.new(); b.focus_mode = Control.FOCUS_ALL; b.custom_minimum_size = Vector2(84, 64)
		for st in ["normal", "hover", "pressed", "focus"]:
			var sb = Art.box(); sb.bg_color = Color(0.11, 0.08, 0.13, 0.9 if known else 0.55)
			sb.border_color = MUSTARD if st == "focus" or st == "hover" else Color(CREAM, 0.8 if known else 0.25)
			sb.set_border_width_all(3 if st == "focus" or st == "hover" else 2); sb.set_corner_radius_all(6)
			b.add_theme_stylebox_override(st, sb)
		var pic = _pic("dish_" + d.id, Vector2(76, 52)); pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if not known: pic.modulate = Color(0, 0, 0, 0.55)
		b.add_child(pic)
		b.pressed.connect(_cook_show.bind(d)); b.focus_entered.connect(_cook_show.bind(d)); b.mouse_entered.connect(_cook_show.bind(d))
		grid.add_child(b)
		if first == null: first = b
	var br = _row(12)
	var wc = button("Weapon Codex", MINT, 20, INK); br.add_child(wc); wc.pressed.connect(show_codex)
	var vg = button("Veggie Guide", MUSTARD, 20, INK); br.add_child(vg); vg.pressed.connect(show_guide)
	var back = button("Back", MINT, 20, INK); br.add_child(back); back.pressed.connect(_home)
	_cook_show(D.DISHES[0]); first.grab_focus()

func _cook_show(d: Dictionary) -> void:
	for c in _cook_info.get_children(): c.queue_free()
	var known = Meta.cookbook.has(d.id)
	var pic = _pic("dish_" + d.id, Vector2(300, 150))
	if not known: pic.modulate = Color(0, 0, 0, 0.6)
	_cook_info.add_child(pic)
	_cook_info.add_child(label(d.name if known else "???", 22, TOMATO, 6))
	if not known:
		_cook_info.add_child(label("Cook it once at a stove to fill in its page.", 14, CREAM, 4))
		return
	var mix = HBoxContainer.new(); mix.alignment = BoxContainer.ALIGNMENT_CENTER; mix.add_theme_constant_override("separation", 6)
	if d.combo.is_empty(): mix.add_child(label("Any other mix of 3", 14, MUSTARD, 4))
	for k in d.combo: mix.add_child(_pic("ing_" + k, Vector2(40, 34)))
	_cook_info.add_child(mix)
	_cook_info.add_child(label(d.desc, 14, CREAM, 4))
	var n = int(Meta.cookbook[d.id])
	_cook_info.add_child(label("Cooked %d time%s" % [n, "" if n == 1 else "s"], 13, MINT, 4))

## Veggie Guide (from the Codex): every veggie and boss as a live puppet. Chopped ones show their tricks and count;
## the rest are dark shapes.
var _guide_info: VBoxContainer
func show_guide() -> void:
	_clear(); screen = "guide"; _scrim()
	var v = _column(6)
	v.add_child(label("Veggie Guide", 32, MUSTARD, 8))
	var found = D.GUIDE.keys().filter(func(k): return Meta.guide.has(k)).size()
	v.add_child(label("%d / %d chopped   ·   ★ %d for each new one (bosses ★ %d)" % [found, D.GUIDE.size(), Meta.GUIDE_STARS, Meta.GUIDE_STARS * 3], 14, CREAM, 4))
	var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 16); v.add_child(h)
	var grid = GridContainer.new(); grid.columns = 6
	grid.add_theme_constant_override("h_separation", 4); grid.add_theme_constant_override("v_separation", 4)
	_scroller(h, _safe_h() - 222).add_child(grid)   # the grid scrolls on its own: the page ran off the screen, its Back button and the veggie's page with it
	_guide_info = VBoxContainer.new(); _guide_info.custom_minimum_size = Vector2(300, 0); _guide_info.add_theme_constant_override("separation", 2); h.add_child(_guide_info)
	var first = null
	for k in D.GUIDE:
		var b = _guide_cell(k); grid.add_child(b)
		if first == null: first = b
	var br = _row(12)
	var wc = button("Weapon Codex", MINT, 20, INK); br.add_child(wc); wc.pressed.connect(show_codex)
	var cb = button("Cookbook", TOMATO, 20); br.add_child(cb); cb.pressed.connect(show_cookbook)
	var back = button("Back", MINT, 20, INK); br.add_child(back); back.pressed.connect(_home)
	_guide_show(D.GUIDE.keys()[0]); first.grab_focus()

func _guide_cell(k: String) -> Button:
	var known = Meta.guide.has(k)
	var b = Button.new(); b.focus_mode = Control.FOCUS_ALL; b.custom_minimum_size = Vector2(76, 76); b.clip_contents = true
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb = Art.box(); sb.bg_color = Color(0.11, 0.08, 0.13, 0.9 if known else 0.55)
		sb.border_color = MUSTARD if st == "focus" or st == "hover" else Color(TOMATO if k.begins_with("boss:") else CREAM, 0.8 if known else 0.25)
		sb.set_border_width_all(3 if st == "focus" or st == "hover" else 2); sb.set_corner_radius_all(6)
		b.add_theme_stylebox_override(st, sb)
	var boss = k.begins_with("boss:")
	var pic = _guide_pic(k, Vector2(76, 76), 0.46 if boss else minf(1.35, 21.0 / D.ENEMY[k].r))
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not known: pic.modulate = Color(0, 0, 0, 0.55)
	b.add_child(pic)
	b.pressed.connect(_guide_show.bind(k)); b.focus_entered.connect(_guide_show.bind(k)); b.mouse_entered.connect(_guide_show.bind(k))
	return b

func _guide_show(k: String) -> void:
	for c in _guide_info.get_children(): c.queue_free()
	var known = Meta.guide.has(k)
	var boss = k.begins_with("boss:")
	var bd = {}
	var bi = 0
	for i in D.BOSS_DEF.size():
		if boss and D.BOSS_DEF[i].kind == k.substr(5):
			bd = D.BOSS_DEF[i]; bi = i
	var pic = _guide_pic(k, Vector2(300, 140), 1.0 if boss else minf(3.4, 46.0 / D.ENEMY[k].r))
	if not known: pic.modulate = Color(0, 0, 0, 0.6)
	_guide_info.add_child(pic)
	var col = Color(bd.color) if boss else Color(D.ENEMY[k].body).lightened(0.15)
	var lines = [[(bd.name if boss else D.GUIDE[k].name) if known else "???", 22, col]]
	var home = ""
	if boss: home = "%s  ·  boss of %s" % [bd.title, D.THEMES[bi].name]
	else:
		for i in D.FLOOR_POOL.size():
			if home == "" and D.FLOOR_POOL[i].has(k): home = "First seen in " + D.THEMES[i].name
	if known:
		if home != "": lines.append([home, 12, MUSTARD])
		lines.append([D.GUIDE[k].desc, 14, CREAM])
		var n = int(Meta.guide[k])
		lines.append([("Beaten %d time%s" if boss else "Chopped %d time%s") % [n, "" if n == 1 else "s"], 13, MINT])
	else:
		lines.append(["Beat it once to fill in its page." if boss else "Chop one to fill in its page.", 14, CREAM])
	for ln in lines:
		var l = label(ln[0], ln[1], ln[2], 4); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.custom_minimum_size.x = 300
		_guide_info.add_child(l)

## A veggie or boss puppet idling in place (redrawn every frame with the pets).
func _guide_pic(k: String, size: Vector2, s: float) -> Control:
	var c = Control.new(); c.custom_minimum_size = size; c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var body = null
	if k.begins_with("boss:"):
		var r = 44.0
		for d in D.BOSS_DEF:
			if d.kind == k.substr(5): r = d.r
		body = {"kind": k.substr(5), "r": r, "pos": Vector2.ZERO, "z": 0.0, "flash": 0.0, "land_t": 0.0, "roar_t": 0.0, "state": "idle", "atk": "", "sub": 0, "phase2": false, "aim_a": 0.0, "roll_spin": 0.0}
	else:
		body = Game.Enemy.new(); body.type = k; body.r = D.ENEMY[k].r; body.base_r = body.r; body.state = "idle"; body.wob = randf() * TAU
	c.draw.connect(_draw_guide_pic.bind(c, body, s, {}))
	_anim_pics.append(c)
	return c

func _draw_guide_pic(c: Control, body, s: float, rig: Dictionary) -> void:
	var at = Vector2(c.size.x / 2, c.size.y * 0.86)
	var t = Time.get_ticks_msec() / 1000.0
	var dt = get_process_delta_time()
	if body is Dictionary:
		body.pos = at
		BossPuppets.update(rig, body, dt)
		BossPuppets.draw(c, rig, body, t, Transform2D(0.0, Vector2(s, s), 0.0, at), Vector2(0, 1), Color.WHITE)
	else:
		body.pos = at
		Veggies.update(rig, body, dt)
		Veggies.draw(c, rig, body, t, Vector2(s, s), Color.WHITE)

## Wardrobe (from the chef screen): outfits recolour the chosen chef; bought once with stars, worn by any chef.
func show_wardrobe(coop_role = "") -> void:
	_clear(); screen = "wardrobe"; _scrim()
	var v = _column(8)
	v.add_child(label("Wardrobe  ·  " + D.CHARS[sel].name, 32, MUSTARD, 9))
	v.add_child(_stars_label())
	var focus_b = null
	var own_skins = D.SKINS.keys().filter(func(k): return D.SKINS[k].chef == sel)
	var worn: String = Meta.skin_for(sel)
	var sc = _scroller(v, _safe_h() - 190)   # four skins and the outfits: more than one screen
	var inner = VBoxContainer.new(); inner.add_theme_constant_override("separation", 10); sc.add_child(inner)
	if not own_skins.is_empty():   # legendary skins first, two to a row: the chef redrawn, its ult restyled
		var sr = GridContainer.new(); sr.columns = 1; sr.add_theme_constant_override("h_separation", 8); sr.add_theme_constant_override("v_separation", 8)
		inner.add_child(sr)
		for id in own_skins:
			var sd: Dictionary = D.SKINS[id]
			var owned: bool = Meta.skins_owned.get(id, false)
			var card = PanelContainer.new()
			var sb = Art.box(); sb.bg_color = Color(0.2, 0.12, 0.04, 0.92); sb.set_corner_radius_all(6); sb.set_border_width_all(3)
			sb.content_margin_left = 6; sb.content_margin_right = 12; sb.content_margin_top = 4; sb.content_margin_bottom = 6
			card.add_theme_stylebox_override("panel", sb); sr.add_child(card)
			var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 34); card.add_child(h)
			h.add_child(_legend_pic(sel, id, Vector2(170, 170), 2.4))
			_legend_frame(card, sb, Color(sd.col))
			var c = VBoxContainer.new(); c.add_theme_constant_override("separation", 3); c.alignment = BoxContainer.ALIGNMENT_CENTER; c.custom_minimum_size.x = 410; h.add_child(c)
			c.add_child(label("★ LEGENDARY SKIN ★" if worn != id else "★ WEARING ★", 11, Color("#ffd23d"), 3))
			c.add_child(label(sd.name, 18, CREAM, 4))
			c.add_child(label(sd.title, 11, Color(CREAM, 0.7), 3))
			c.add_child(label("ULT: " + sd.ult, 14, Color(sd.col).lightened(0.2), 3))
			var ud = label(sd.ult_desc, 11, Color(CREAM, 0.85), 3); ud.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; ud.custom_minimum_size.x = 400; c.add_child(ud)
			c.add_child(label("+ weapon glow, dash, kills, entrance", 10, Color("#ffd23d"), 3))
			var row = HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 10); c.add_child(row)
			if not owned and coop_role == "":
				var tb = button("Try %ds" % int(D.TRY_T), Color(sd.col).lightened(0.3), 16, INK); row.add_child(tb)
				tb.pressed.connect(main.try_skin.bind(id))
			var cloche = not owned and Meta.skin_tickets <= 0   # skins aren't sold for stars: the Golden Cloche, or a ticket
			var b = button("Take off" if worn == id else ("Wear" if owned else ("Use ticket" if not cloche else "Golden Cloche")), MUSTARD if worn == id else (MINT if owned else (D.RARITY[4].col if cloche else CREAM)), 16, INK)
			b.disabled = cloche and coop_role != ""
			if cloche: b.pressed.connect(show_cloche)
			else: b.pressed.connect(_pick_skin.bind("" if worn == id else id, coop_role))
			row.add_child(b)
			if focus_b == null and not b.disabled: focus_b = b
	if worn != "": inner.add_child(label("Outfits show again when the skin is off.", 12, Color(CREAM, 0.7), 3))
	var r = HBoxContainer.new(); r.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_theme_constant_override("separation", 10); inner.add_child(r)
	var wearing = Meta.outfit_for(sel)
	for id in D.OUTFITS:
		var d: Dictionary = D.OUTFITS[id]
		var owned: bool = Meta.outfits_owned.get(id, false)
		var card = PanelContainer.new()
		var sb = Art.box(); sb.bg_color = Color(0.11, 0.08, 0.13, 0.9); sb.set_corner_radius_all(6); sb.set_border_width_all(3)
		sb.border_color = MUSTARD if wearing == id else INK
		sb.content_margin_left = 6; sb.content_margin_right = 6; sb.content_margin_top = 6; sb.content_margin_bottom = 8
		card.add_theme_stylebox_override("panel", sb); r.add_child(card)
		var c = VBoxContainer.new(); c.add_theme_constant_override("separation", 4); card.add_child(c)
		c.add_child(_chef_pic(sel, id, Vector2(124, 100), 1.2))
		var nm = label(d.name, 15, CREAM, 4); nm.custom_minimum_size.x = 124; c.add_child(nm)
		var txt = "Wearing" if wearing == id else ("Wear" if owned else "★ %d" % d.cost)
		var b = button(txt, MUSTARD if wearing == id else (MINT if owned else CREAM), 17, INK)
		b.disabled = wearing == id or (not owned and Meta.stars < d.cost)
		b.pressed.connect(_pick_outfit.bind(id, coop_role)); c.add_child(b)
		if focus_b == null and not b.disabled: focus_b = b
	var back = button("Back", MINT, 22, INK); v.add_child(back)
	back.pressed.connect(_home if main.in_lobby and coop_role == "" else show_chars.bind(coop_role))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	(focus_b if focus_b else back).grab_focus()

func _pick_skin(id: String, coop_role: String) -> void:
	var buying: bool = id != "" and not Meta.skins_owned.get(id, false)
	var ok: bool = Meta.pick_skin(sel, id)
	Snd.sfx("buy" if ok else "deny")
	main.on_pick(sel)   # a ready co-op guest re-sends its look
	if ok and buying: show_skin_reveal(id, coop_role)
	else: show_wardrobe(coop_role)

## A legendary skin just bought: its own moment, the chef big in its glow.
func show_skin_reveal(id: String, coop_role = "") -> void:
	_clear(); screen = "wardrobe"; _scrim()
	var sd: Dictionary = D.SKINS[id]
	var v = _column(4)
	var head = label("★ LEGENDARY SKIN ★", 36, Color("#ffd23d"), 10); head.autowrap_mode = TextServer.AUTOWRAP_OFF; v.add_child(head)
	var pic = _legend_pic(sd.chef, id, Vector2(300, 250), 3.4)
	v.add_child(pic)
	pic.pivot_offset = Vector2(150, 220); pic.scale = Vector2(0.3, 0.3)
	pic.create_tween().tween_property(pic, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	v.add_child(label(sd.name, 30, CREAM, 8))
	v.add_child(label(sd.title, 16, Color(CREAM, 0.7), 5))
	var b = button("Awesome!", MUSTARD, 24, INK); v.add_child(b)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(show_wardrobe.bind(coop_role)); b.grab_focus()
	Snd.sfx("legendary")

## A legendary skin's chef picture: a glow on the floor, slow light rays and sparkles rising in the skin's colour behind
## the chef (redrawn every frame with the other menu pictures).
func _legend_pic(ch: String, skin: String, size: Vector2, s: float) -> Control:
	var box = Control.new(); box.custom_minimum_size = size; box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var fx = Control.new(); fx.mouse_filter = Control.MOUSE_FILTER_IGNORE; fx.size = size
	fx.draw.connect(_draw_legend_fx.bind(fx, Color(D.SKINS[skin].col), size, s))
	_anim_pics.append(fx); box.add_child(fx)
	box.add_child(_chef_pic(ch, "", size, s, skin))
	return box

func _draw_legend_fx(c: Control, col: Color, size: Vector2, s: float) -> void:
	var t = Time.get_ticks_msec() / 1000.0
	var foot = Vector2(size.x / 2, size.y * 0.93)
	var mid = foot + Vector2(0, -26 * s)
	var l: float = minf(size.x, size.y) * 0.62
	for i in 8:   # light rays turning slowly
		var a = t * 0.5 + i * TAU / 8
		c.draw_colored_polygon(PackedVector2Array([mid, mid + Vector2.from_angle(a - 0.13) * l, mid + Vector2.from_angle(a + 0.13) * l]), Color(col.lightened(0.3), 0.1 + 0.04 * sin(t * 2 + i)))
	c.draw_set_transform(foot, 0, Vector2(1, 0.3))
	c.draw_circle(Vector2.ZERO, 28 * s, Color(col, 0.22 + 0.08 * sin(t * 3)))
	c.draw_circle(Vector2.ZERO, 16 * s, Color(col.lightened(0.5), 0.3))
	c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var px: float = maxf(1.0, round(s * 0.8))
	for i in 12:   # pixel sparkles rising and twinkling
		var k = fmod(t * 0.35 + i * 0.618, 1.0)
		var p = Vector2(foot.x + sin(i * 2.4) * size.x * 0.36, foot.y - k * size.y * 0.85).round()
		var tw = Color(Color("#fff4c8") if i % 3 == 0 else col.lightened(0.45), sin(k * PI))
		c.draw_rect(Rect2(p - Vector2(px * 1.5, px * 0.5), Vector2(px * 3, px)), tw)
		c.draw_rect(Rect2(p - Vector2(px * 0.5, px * 1.5), Vector2(px, px * 3)), tw)

## A legendary skin's card: the border pulses between the skin's colour and gold, and a shine sweeps across now and then.
func _legend_frame(card: Control, sb: StyleBoxFlat, col: Color) -> void:
	sb.border_color = col
	var tw = card.create_tween().set_loops()
	tw.tween_property(sb, "border_color", Color("#ffd23d"), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(sb, "border_color", col, 0.9).set_trans(Tween.TRANS_SINE)
	card.clip_contents = true
	var shine = Control.new(); shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shine.draw.connect(func():
		var w: float = shine.size.x
		var x: float = fmod(Time.get_ticks_msec() / 1000.0 * 0.45 + card.get_index() * 0.3, 1.6) * (w + 120) - 60
		var hgt: float = shine.size.y + 20
		shine.draw_colored_polygon(PackedVector2Array([Vector2(x, -10), Vector2(x + 34, -10), Vector2(x + 34 - hgt * 0.4, hgt), Vector2(x - hgt * 0.4, hgt)]), Color(1, 0.96, 0.8, 0.1)))
	card.add_child(shine)
	_anim_pics.append(shine)

func _pick_outfit(id: String, coop_role: String) -> void:
	Snd.sfx("buy" if Meta.pick_outfit(sel, id) else "deny")
	main.on_pick(sel)   # a ready co-op guest re-sends its look
	show_wardrobe(coop_role)

## A chef puppet idling in an outfit, feet near the bottom (redrawn every frame with the other menu puppets).
func _chef_pic(ch: String, outfit: String, size: Vector2, s: float, skin = "") -> Control:
	var box = Control.new(); box.custom_minimum_size = size; box.size = size; box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER   # a wide column must not stretch it (the chef is drawn at its centre)
	var c = Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.position = Vector2(size.x / 2, size.y * 0.93); c.scale = Vector2(s, s)
	box.add_child(c)
	var p = Game.Player.new(); p.ch = ch; p.outfit = outfit; p.skin = skin; p.facing = 1; p.aim = 0.3; p.weapons = [D.CHARS[ch].weapon]
	c.draw.connect(_draw_chef_pic.bind(c, p, {}))
	_anim_pics.append(c)
	return box

func _draw_chef_pic(c: Control, p, rig: Dictionary) -> void:
	var t = Time.get_ticks_msec() / 1000.0
	rig["blink"] = -0.05 if fmod(t + p.ch.length() * 0.7, 3.6) < 0.12 else 1.0
	Puppet.chef_draw(c, rig, p, t, Color.WHITE, func(bob, _behind): Art.draw(c, "weapon_" + p.weapons[0], Puppet.grip(p, bob), 0, false, p.aim))

func _pick_pet(id: String) -> void:
	Snd.sfx("buy" if Meta.pick_pet(id) else "deny")
	show_pets()

## An idling pet drawn by Pets.draw_icon (redrawn every frame while on screen).
func _pet_pic(id: String, size: Vector2, s: float) -> Control:
	var c = Control.new(); c.custom_minimum_size = size; c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(_draw_pet_pic.bind(c, id, s))
	_anim_pics.append(c)
	return c

func _draw_pet_pic(c: Control, id: String, s: float) -> void:
	Pets.draw_icon(c, id, Vector2(c.size.x / 2, c.size.y * 0.86), s, Time.get_ticks_msec() / 1000.0)

## Trophies: every one with its stars; earned ones glow, lifetime ones show how far along you are.
func show_trophies() -> void:
	_clear(); screen = "trophies"; _scrim()
	var v = _column(6)
	var done = D.ACHIEVEMENTS.filter(func(a): return Meta.achs.has(a.id)).size()
	v.add_child(label("Trophies", 32, MUSTARD, 8))
	v.add_child(label("%d / %d earned" % [done, D.ACHIEVEMENTS.size()], 14, CREAM, 4))
	var grid = GridContainer.new(); grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8); grid.add_theme_constant_override("v_separation", 6)
	_scroller(v, _safe_h() - 190).add_child(grid)
	for a in D.ACHIEVEMENTS: grid.add_child(_trophy_cell(a))
	var back = button("Back", MINT, 20, INK); v.add_child(back); back.pressed.connect(_home)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; back.grab_focus()

func _trophy_cell(a: Dictionary) -> Control:
	var got: bool = Meta.achs.has(a.id)
	var box = PanelContainer.new(); box.custom_minimum_size = Vector2(284, 0)
	var sb = Art.box(); sb.bg_color = Color(0.11, 0.08, 0.13, 0.92 if got else 0.6); sb.set_corner_radius_all(6)
	sb.border_color = MUSTARD if got else Color(INK, 0.8); sb.set_border_width_all(3 if got else 2)
	sb.content_margin_left = 10; sb.content_margin_right = 10; sb.content_margin_top = 4; sb.content_margin_bottom = 5
	box.add_theme_stylebox_override("panel", sb)
	var c = VBoxContainer.new(); c.add_theme_constant_override("separation", 0); box.add_child(c)
	var nm = label("%s%s   ★ %d" % ["✓ " if got else "", a.name, a.stars], 15, MUSTARD if got else CREAM, 4)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; c.add_child(nm)
	var prog = ""
	if not got and a.stat in D.ACH_LIFETIME: prog = "  (%d/%d)" % [mini(Meta.ach_value(a.stat, {}, false), a.goal), a.goal]
	var ds = label(a.desc + prog, 12, CREAM if got else Color(CREAM, 0.7), 3)
	ds.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; c.add_child(ds)
	return box

## Kitchen upgrades bought with stars; they apply to every future run.
func show_kitchen() -> void:
	_clear(); screen = "kitchen"; _scrim()
	var v = _column(8)
	v.add_child(label("The Kitchen", 38, MUSTARD, 10))
	v.add_child(_stars_label(20))
	var grid = GridContainer.new(); grid.columns = 2; grid.add_theme_constant_override("h_separation", 12); grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	var focus_b: Button = null
	for u in D.UPGRADES:
		var lv = Meta.lv(u.id)
		var maxed: bool = lv >= u.costs.size()
		var box = PanelContainer.new()
		var sb = Art.box(); sb.bg_color = Color(0.11, 0.08, 0.13, 0.9); sb.border_color = MUSTARD if maxed else INK; sb.set_border_width_all(3); sb.set_corner_radius_all(6)
		sb.content_margin_left = 12; sb.content_margin_right = 12; sb.content_margin_top = 8; sb.content_margin_bottom = 8
		box.add_theme_stylebox_override("panel", sb)
		var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 10); box.add_child(h)
		var info = VBoxContainer.new(); info.custom_minimum_size = Vector2(250, 0); h.add_child(info)
		var nm = label("%s  %s" % [u.name, "★".repeat(lv) + "☆".repeat(u.costs.size() - lv)], 17, MUSTARD if maxed else CREAM, 5)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; info.add_child(nm)
		var ds = label(u.desc, 13, CREAM, 3); ds.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; info.add_child(ds)
		var cost: int = 0 if maxed else u.costs[lv]
		var b = button("MAX" if maxed else "★ %d" % cost, CREAM if maxed else MINT, 18, INK)
		b.disabled = maxed or Meta.stars < cost
		b.pressed.connect(_buy_up.bind(u.id))
		h.add_child(b)
		grid.add_child(box)
		if focus_b == null and not b.disabled: focus_b = b
	var back = button("Back", MINT, 22, INK); v.add_child(back); back.pressed.connect(_home); back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if focus_b: focus_b.grab_focus()
	else: back.grab_focus()

func _buy_up(id: String) -> void:
	if Meta.buy_upgrade(id): Snd.sfx("buy")
	else: Snd.sfx("deny")
	show_kitchen()

func show_chars(coop_role = "") -> void:
	_clear(); screen = "chars"; _scrim()
	if not Meta.is_unlocked(sel): sel = "gusto"
	var v = _column(8)
	var head = HBoxContainer.new(); head.alignment = BoxContainer.ALIGNMENT_CENTER; head.add_theme_constant_override("separation", 30); v.add_child(head)
	for l in [label("Pick your chef", 32, CREAM, 10), _stars_label()]: l.autowrap_mode = TextServer.AUTOWRAP_OFF; head.add_child(l)
	if main.daily_run and coop_role == "": v.add_child(label("Daily challenge: " + Meta.daily_info().mod.name, 16, MUSTARD, 5))
	var status = label("", 16, MINT, 5); status.name = "Status"; v.add_child(status)
	var cards = _row(10)
	var ck = clampf((830.0 - 10.0 * (D.CHAR_ORDER.size() - 1)) / D.CHAR_ORDER.size(), 70.0, 96.0) / 96.0   # more chefs, smaller cards
	for id in D.CHAR_ORDER:
		var open: bool = Meta.is_unlocked(id)
		var b = Button.new(); b.custom_minimum_size = Vector2(96, 116) * ck; b.toggle_mode = true; b.button_pressed = id == sel
		var sb = Art.box(); sb.bg_color = CREAM if open else Color("#8a7f8c"); sb.border_color = INK; sb.set_border_width_all(4); sb.set_corner_radius_all(6)
		var sbs = sb.duplicate(); sbs.border_color = Color(D.CHARS[id].col); sbs.set_border_width_all(6)
		b.add_theme_stylebox_override("normal", sb); b.add_theme_stylebox_override("hover", sb); b.add_theme_stylebox_override("pressed", sbs); b.add_theme_stylebox_override("focus", sbs)
		var pic = _legend_pic(id, Meta.skin_for(id), Vector2(90, 94) * ck, 1.05 * ck) if open and Meta.skin_for(id) != "" else _chef_pic(id, Meta.outfit_for(id), Vector2(90, 94) * ck, 1.05 * ck, Meta.skin_for(id))
		pic.position = Vector2(3, 0) * ck
		if not open: pic.modulate = Color(0.1, 0.07, 0.12, 0.85)
		b.add_child(pic)
		if open:   # a locked chef is just its dark shape
			var nm = label(D.short_name(id), 20, INK, 0); nm.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); nm.offset_top = -24; nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(nm)
		b.pressed.connect(_pick_chef.bind(id, coop_role))
		cards.add_child(b)
	var c: Dictionary = D.CHARS[sel]
	var sk: Dictionary = D.SKINS.get(Meta.skin_for(sel), {})   # a worn legendary skin renames the chef and its ult
	v.add_child(_chef_card(sel, c, sk))
	var spice_b = _spice_row(v, coop_role) if Meta.spice_max > 0 and coop_role != "guest" and not main.daily_run else null
	var r = _row(14)
	var lobby: bool = main.in_lobby and coop_role == ""   # opened from the lobby's chef board
	var back = button("Back", MINT, 22, INK); r.add_child(back); back.pressed.connect(_home if lobby else main.leave_to_title)
	var wr = button("Wardrobe", MUSTARD, 22, INK); r.add_child(wr); wr.pressed.connect(show_wardrobe.bind(coop_role))
	if coop_role == "" and not main.daily_run:
		var sto = button("Story %d/3" % int(Meta.story.get(sel, 0)), CREAM, 22, INK); r.add_child(sto); sto.pressed.connect(show_story.bind(sel))
	if spice_b: r.add_child(spice_b)
	var go_txt = "DONE" if lobby else "COOK!"
	if coop_role == "guest": go_txt = "READY ✓" if main.i_am_ready else "READY!"
	elif coop_role == "host": go_txt = "COOK!" if main.partner_ready else "WAITING…"
	var go = button(go_txt, TOMATO, 30); r.add_child(go); go.pressed.connect(_home if lobby else main.start_pressed)
	if coop_role != "": set_status(main.coop_status())
	go.grab_focus()

## The picked chef at a glance: a big picture, then hearts, weapon, passive and ult, each on its own line.
func _chef_card(id: String, c: Dictionary, sk: Dictionary) -> Control:
	var card = PanelContainer.new()
	var sb = Art.box(); sb.bg_color = Color("#2a2030"); sb.set_corner_radius_all(6); sb.set_border_width_all(3)
	sb.border_color = Color(c.col); sb.content_margin_left = 10; sb.content_margin_right = 16; sb.content_margin_top = 6; sb.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", sb)
	var h = HBoxContainer.new(); h.add_theme_constant_override("separation", 14); card.add_child(h)
	if sk.is_empty(): h.add_child(_chef_pic(id, Meta.outfit_for(id), Vector2(150, 170), 2.0))
	else:   # wearing a legendary skin: it shows
		h.add_child(_legend_pic(id, Meta.skin_for(id), Vector2(150, 170), 2.0))
		_legend_frame(card, sb, Color(sk.col))
	var col = VBoxContainer.new(); col.add_theme_constant_override("separation", 3); col.custom_minimum_size.x = 580
	col.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(col)
	var left = func(txt: String, size: int, tint: Color) -> Label:
		var l = label(txt, size, tint, 4); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.autowrap_mode = TextServer.AUTOWRAP_OFF; return l
	var top = HBoxContainer.new(); top.add_theme_constant_override("separation", 12); col.add_child(top)
	top.add_child(left.call(sk.get("name", c.name), 30, Color(c.col).lightened(0.35)))
	var tl = left.call(sk.get("title", c.title), 20, Color(CREAM, 0.6)); tl.size_flags_vertical = Control.SIZE_SHRINK_END; top.add_child(tl)
	if not sk.is_empty():
		var lg = left.call("★ LEGENDARY", 16, Color("#ffd23d")); lg.size_flags_vertical = Control.SIZE_SHRINK_END; top.add_child(lg)
	var kit = HBoxContainer.new(); kit.add_theme_constant_override("separation", 6); col.add_child(kit)
	for i in c.hp / 2: kit.add_child(_pic("heart", Vector2(40, 36)))
	var gap = Control.new(); gap.custom_minimum_size.x = 14; kit.add_child(gap)
	kit.add_child(_pic("weapon_" + c.weapon, Vector2(80, 40)))
	kit.add_child(left.call(D.WEAPONS[c.weapon].name, 20, CREAM))
	kit.add_child(left.call("  +  " + D.MELEE[id].name, 20, Color(CREAM, 0.6)))
	var ps: PackedStringArray = c.passive.split(": ", true, 1)   # "Head Chef: carries 3 weapons..."
	var pl = left.call(("[%s]  %s" % [ps[0], ps[1]]) if ps.size() == 2 else c.passive, 20, MINT); pl.custom_minimum_size.x = 580; pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; col.add_child(pl)
	col.add_child(left.call("ULT  %s  ·  charges %s" % [sk.get("ult", c.ult), D.ult_speed(c)], 20, MUSTARD))
	var ul = left.call(sk.get("ult_desc", c.ult_desc), 20, Color(CREAM, 0.8)); ul.custom_minimum_size.x = 580; ul.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; col.add_child(ul)
	return card

## Spice picker (opens after the first win): tap to step through the open levels; lists what the chosen one adds.
## Returns the button for the screen's button row; the heat's newest rule goes under the chef card.
func _spice_row(v: VBoxContainer, coop_role: String) -> Button:
	var s: int = Meta.spice
	var txt = "Spice: off" if s == 0 else "Spice %d  ★+%d%%" % [s, int(D.SPICE_STARS * s * 100)]
	var b = button(txt, Color(D.SPICE_COL) if s > 0 else CREAM, 20, CREAM if s > 0 else INK)
	b.pressed.connect(_next_spice.bind(coop_role))
	if s > 0:
		var l = label("%s: %s" % [D.SPICE[s - 1].name.to_upper(), D.SPICE[s - 1].desc], 20, Color(D.SPICE_COL).lightened(0.35), 4)
		l.custom_minimum_size = Vector2(760, 0); v.add_child(l)
	return b

func _next_spice(coop_role: String) -> void:
	Meta.spice = (Meta.spice + 1) % (Meta.spice_max + 1); Meta.save()
	Snd.sfx("buff" if Meta.spice > 0 else "swap"); show_chars(coop_role)

func _pick_chef(id: String, coop_role: String) -> void:
	if not Meta.is_unlocked(id):
		show_unlock(id, coop_role)
		return
	sel = id; Snd.sfx("swap"); main.on_pick(id); show_chars(coop_role)

func show_unlock(id: String, coop_role: String) -> void:
	_clear(); screen = "chars"; _scrim()
	var u: Dictionary = D.UNLOCKS[id]
	var c: Dictionary = D.CHARS[id]
	var v = _column(10)
	v.add_child(_chef_pic(id, "classic", Vector2(120, 120), 1.4))
	v.add_child(label("%s - %s" % [c.name, c.title], 28, Color(c.col), 8))
	v.add_child(label("Unlock for ★ %d stars" % u.cost, 17, CREAM, 5))
	v.add_child(_stars_label())
	var r = _row(14)
	var sto: Button = null
	if coop_role == "":
		sto = button("Play the story", TOMATO, 22); r.add_child(sto); sto.pressed.connect(show_story.bind(id))
	var buy = button("Unlock ★ %d" % u.cost, MUSTARD, 22, INK); r.add_child(buy)
	buy.disabled = Meta.stars < u.cost
	buy.pressed.connect(_unlock_chef.bind(id, coop_role))
	var back = button("Back", MINT, 22, INK); r.add_child(back); back.pressed.connect(show_chars.bind(coop_role))
	if not buy.disabled: buy.grab_focus()
	elif sto: sto.grab_focus()
	else: back.grab_focus()

## A chef's story: three chapters, each opened by beating the chef's mission at the next level (solo runs).
func show_story(id: String) -> void:
	_clear(); screen = "story"; _scrim()
	var s: Dictionary = D.STORIES[id]
	var done: int = int(Meta.story.get(id, 0))
	var v = _column(8)
	v.add_child(_chef_pic(id, Meta.outfit_for(id), Vector2(110, 104), 1.3, Meta.skin_for(id)))
	v.add_child(label("%s's Story" % D.short_name(id), 30, Color(D.CHARS[id].col).lightened(0.45), 8))
	var first: Button = null
	for i in D.STORY_LV.size():
		var lv: Dictionary = D.STORY_LV[i]
		var open = i <= done
		var r = _row(10)
		var t = label("Chapter %d: %s\n%s%s  ·  %s" % [i + 1, s.chapters[i].title if i < done else "???", lv.name.to_upper(), "  ·  SPICE %d" % lv.spice if lv.spice > 0 else "", s.text % s.goal[i]], 15, CREAM if open else Color(CREAM, 0.45), 4)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; t.custom_minimum_size = Vector2(680, 0); r.add_child(t)
		if i < done:
			var rd = button("Read", MUSTARD, 18, INK); r.add_child(rd); rd.pressed.connect(show_chapter.bind(id, i))
		var b = button("Play" if open else "Locked", TOMATO if open else Color("#8a7f8c"), 18); r.add_child(b)
		b.disabled = not open
		b.pressed.connect(main.start_story.bind(id, i))
		if i == mini(done, D.STORY_LV.size() - 1): first = b
	var foot = "Each mission you beat opens the next chapter."
	if done >= D.STORY_LV.size(): foot = "Story complete!"
	v.add_child(label(foot, 16, MUSTARD, 5))
	var br = _row(14)
	var back = button("Back", MINT, 22, INK); br.add_child(back)
	back.pressed.connect(show_chars.bind("") if Meta.is_unlocked(id) else show_unlock.bind(id, ""))
	first.grab_focus()

## One chapter of a chef's past, typed out. after: what Continue does once a mission was just won (the end screen).
func show_chapter(id: String, i: int, after = null) -> void:
	_clear(); screen = "story"; _scrim()
	var ch: Dictionary = D.STORIES[id].chapters[i]
	var v = _column(8)
	if after is Callable: v.add_child(label("Mission complete!", 40, MUSTARD, 10))
	v.add_child(_chef_pic(id, Meta.outfit_for(id), Vector2(120, 110), 1.4, Meta.skin_for(id)))
	v.add_child(label("%s  ·  Chapter %d" % [D.CHARS[id].name, i + 1], 17, Color(D.CHARS[id].col).lightened(0.45), 5))
	v.add_child(label(ch.title, 32, CREAM, 8))
	var t = label(ch.text, 18, CREAM, 5)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size = Vector2(660, 0); v.add_child(t)
	t.visible_ratio = 0.0; create_tween().tween_property(t, "visible_ratio", 1.0, ch.text.length() / 110.0)
	var r = _row(14)
	var go = button("Continue" if after is Callable else "Back", TOMATO if after is Callable else MINT, 24, CREAM if after is Callable else INK); r.add_child(go)
	go.pressed.connect(after if after is Callable else show_story.bind(id))
	go.grab_focus()

func _unlock_chef(id: String, coop_role: String) -> void:
	if Meta.unlock_with_stars(id):
		Snd.sfx("buff"); sel = id; main.on_pick(id)
	else: Snd.sfx("deny")
	show_chars(coop_role)

## After a boss: three dishes under the cloche; one is picked for the whole team.
## Every 2 floors: three perks to pick from (the host picks for a co-op team). Card colour = tier.
func show_perks(ids: Array, can_pick: bool) -> void:
	_clear(); screen = "perks"; _scrim()
	var v = _column(12)
	v.add_child(label("Kitchen secrets!", 38, MUSTARD, 10))
	v.add_child(label("Pick one. It lasts the rest of the run." if can_pick else "Your partner is picking for the team…", 16, CREAM, 5))
	var r = _row(14)
	var first: Button = null
	for id in ids:
		var d: Dictionary = D.PERKS[id]
		var tier: Dictionary = D.PERK_TIERS[d.tier]
		var tc = Color(tier.col)
		var b = Button.new(); b.custom_minimum_size = Vector2(230, 290); b.disabled = not can_pick
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			var sb = Art.box(); sb.bg_color = CREAM.darkened(0.06) if st == "hover" else CREAM
			sb.border_color = MUSTARD if (st == "focus" or st == "hover") else (INK if d.tier == "common" else tc)
			sb.set_border_width_all(6 if st == "focus" or d.tier != "common" else 4); sb.set_corner_radius_all(6)
			b.add_theme_stylebox_override(st, sb)
		var col = VBoxContainer.new(); col.set_anchors_preset(Control.PRESET_FULL_RECT); col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 3)
		col.offset_left = 8; col.offset_right = -8; col.offset_top = 8; col.offset_bottom = -8
		col.add_child(_band(tier.name + ("  ·  x%d" % (main.game.perk(id) + 1) if main.game.perk(id) > 0 else ""), tc))
		col.add_child(_glow_pic(d.icon, Vector2(200, 104), tc.lerp(MUSTARD, 0.5)))
		var nm = label(d.name, 18, INK, 0); nm.mouse_filter = Control.MOUSE_FILTER_IGNORE; col.add_child(nm)
		var chips: PackedStringArray = str(d.get("chip", "")).split("|")
		for i in chips.size():
			if chips[i] != "": col.add_child(_chip(chips[i], Color("#2f9e5a") if i == 0 else Color("#d8402f")))
		var ds = label(d.desc, 12, INK.lightened(0.35), 0); ds.mouse_filter = Control.MOUSE_FILTER_IGNORE; ds.custom_minimum_size = Vector2(205, 0); col.add_child(ds)
		b.add_child(col)
		b.pressed.connect(main.pick_perk.bind(id))
		r.add_child(b)
		_springy(b, 1.05)
		_flip_in.call_deferred(b, r.get_child_count() - 1)
		if first == null: first = b
	if first and can_pick: first.grab_focus()

## A weapon levelled up: three attachments to pick from, the weapon with its slots (fitted ones filled) on top.
func show_mods(wk: String, ids: Array, can_pick: bool) -> void:
	_clear(); screen = "mods"; _scrim()
	var v = _column(10)
	var w: Dictionary = D.WEAPONS[wk]
	var on: Array = main.game.me.mods.get(wk, []) if can_pick else []
	var top = HBoxContainer.new(); top.alignment = BoxContainer.ALIGNMENT_CENTER; top.add_theme_constant_override("separation", 14); v.add_child(top)
	if Art.info.has("weapon_" + wk): top.add_child(_glow(_pic("weapon_" + wk, Vector2(90, 60)), Vector2(110, 76), Color(D.RARITY[w.tier].col)))
	var tv = VBoxContainer.new(); tv.alignment = BoxContainer.ALIGNMENT_CENTER; top.add_child(tv)
	var t = label(w.name, 30, Color(D.RARITY[w.tier].col), 9); t.autowrap_mode = TextServer.AUTOWRAP_OFF; tv.add_child(t)
	var slots = HBoxContainer.new(); slots.add_theme_constant_override("separation", 6); tv.add_child(slots)
	for i in D.WEAPON_MAX_LV:   # the attachment slots: fitted, the one being filled (lit), empty
		var sp = PanelContainer.new(); sp.custom_minimum_size = Vector2(44, 44)
		var sb = Art.box(); sb.set_corner_radius_all(6); sb.set_border_width_all(3); sb.bg_color = Color("#2a1f30")
		sb.border_color = MUSTARD if i == on.size() else (Color(D.MODS[on[i]].col) if i < on.size() else Color(CREAM, 0.2))
		sp.add_theme_stylebox_override("panel", sb); slots.add_child(sp)
		if i < on.size(): sp.add_child(_perk_pic(D.MODS[on[i]].icon, Vector2(36, 36)))
	if not can_pick: v.add_child(label("Your partner is picking...", 16, CREAM, 5))
	var r = _row(14)
	var first: Button = null
	for id in ids:
		var d: Dictionary = D.MODS[id]
		var c = Color(d.col)
		var b = Button.new(); b.custom_minimum_size = Vector2(230, 270); b.disabled = not can_pick
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			var sb = Art.box(); sb.bg_color = c.darkened(0.78) if st != "hover" else c.darkened(0.7)
			sb.border_color = MUSTARD if st == "focus" or st == "hover" else c; sb.set_border_width_all(5); sb.set_corner_radius_all(8)
			b.add_theme_stylebox_override(st, sb)
		var col = VBoxContainer.new(); col.set_anchors_preset(Control.PRESET_FULL_RECT); col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 4); col.offset_left = 8; col.offset_right = -8; col.offset_top = 10; col.offset_bottom = -8
		col.add_child(_glow_pic(d.icon, Vector2(200, 100), c))
		var nm = label(d.name, 20, CREAM, 5); nm.mouse_filter = Control.MOUSE_FILTER_IGNORE; col.add_child(nm)
		col.add_child(_chip(d.chip, c.darkened(0.25), 15))
		var ds = label(d.desc, 13, Color(CREAM, 0.75), 3); ds.mouse_filter = Control.MOUSE_FILTER_IGNORE; ds.custom_minimum_size = Vector2(205, 0); col.add_child(ds)
		b.add_child(col)
		b.pressed.connect(main.pick_mod.bind(id))
		r.add_child(b)
		_springy(b, 1.05)
		_flip_in.call_deferred(b, r.get_child_count() - 1)
		if first == null: first = b
	if first and can_pick: first.grab_focus()

## A coloured strip with a word in it (the tier on a perk card, the kind on a reward card).
func _band(txt: String, c: Color) -> Control:
	var p = PanelContainer.new(); p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb = Art.box(); sb.bg_color = c; sb.set_corner_radius_all(4); sb.content_margin_top = 2; sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	var l = label(txt, 13, Color.WHITE, 3); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.autowrap_mode = TextServer.AUTOWRAP_OFF; p.add_child(l)
	return p

## The effect in a few big words on a coloured pill: what a player who doesn't read still takes in.
func _chip(txt: String, c: Color, fs = 17) -> Control:
	var cc = CenterContainer.new(); cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p = PanelContainer.new(); p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb = Art.box(); sb.bg_color = c; sb.set_corner_radius_all(6); sb.border_color = INK; sb.set_border_width_all(2)
	sb.content_margin_left = 10; sb.content_margin_right = 10; sb.content_margin_top = 3; sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)
	var l = label(txt, fs, Color.WHITE, 4); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.autowrap_mode = TextServer.AUTOWRAP_OFF; p.add_child(l)
	cc.add_child(p)
	return cc

## A picture on a turning burst of light in colour c, bobbing gently (perk, dish, pact and new-thing cards).
func _glow_pic(icon: String, size: Vector2, c: Color) -> Control:
	return _glow(_perk_pic(icon, size * 0.82), size, c)

func _glow(pic: Control, size: Vector2, c: Color) -> Control:
	var holder = Control.new(); holder.custom_minimum_size = size; holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rays = Control.new(); rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.draw.connect(func():
		var m = rays.size / 2
		var r = minf(rays.size.x, rays.size.y) * 0.62
		var a0 = Time.get_ticks_msec() / 1000.0 * 0.4
		for i in 10:
			var a = a0 + i * TAU / 10
			rays.draw_colored_polygon(PackedVector2Array([m, m + Vector2.from_angle(a - 0.13) * r, m + Vector2.from_angle(a + 0.13) * r]), Color(c, 0.2))
		Px.circle(rays, m, r * 0.5, Color(c, 0.25)))
	holder.add_child(rays)
	pic.position = (size - size * 0.82) / 2; pic.size = size * 0.82
	holder.add_child(pic)
	var tw = holder.create_tween().set_loops()
	tw.tween_method(func(v: float):
		if is_instance_valid(pic): pic.position.y = (size.y - size.y * 0.82) / 2 + sin(v) * 4
		if is_instance_valid(rays): rays.queue_redraw(), 0.0, TAU, 1.6)
	var cc = CenterContainer.new(); cc.mouse_filter = Control.MOUSE_FILTER_IGNORE; cc.add_child(holder)
	return cc

## A perk's picture: baked art when there is some, else a drawn bolt (energy), star, or skull (cursed).
func _perk_pic(icon: String, size: Vector2) -> Control:
	if Art.info.has(icon):
		var pic = _pic(icon, size)
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		return pic
	var c = Control.new(); c.custom_minimum_size = size; c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(_draw_perk_icon.bind(c, icon))
	return c

func _draw_perk_icon(c: Control, icon: String) -> void:
	var m = c.size / 2
	var s = minf(c.size.x, c.size.y) * 0.42
	var pts = PackedVector2Array()
	var fill = Color("#ffdf5a")
	match icon:
		"bolt":
			fill = Color("#4fc3ff")
			for q in [Vector2(0.15, -1), Vector2(-0.45, 0.12), Vector2(-0.02, 0.12), Vector2(-0.2, 1), Vector2(0.45, -0.18), Vector2(0.03, -0.18)]: pts.append(m + q * s)
		"star":
			for i in 10: pts.append(m + Vector2.from_angle(-PI / 2 + i * PI / 5) * s * (1.0 if i % 2 == 0 else 0.45))
		"skull":
			Puppet.fill(c, Puppet.ell(m + Vector2(0, -0.12) * s, s * 0.78, s * 0.7), Color("#f4efe6"), Color.WHITE, 3.0)
			Puppet.fill(c, Puppet.rrect(m.x - s * 0.42, m.y + s * 0.3, s * 0.84, s * 0.5, s * 0.12), Color("#f4efe6"), Color.WHITE, 3.0)
			for dx in [-0.3, 0.3]: Puppet.fill(c, Puppet.ell(m + Vector2(dx, -0.1) * s, s * 0.2, s * 0.24), INK, Color.WHITE, 0)
			for dx in [-0.22, 0.0, 0.22]: c.draw_line(m + Vector2(dx, 0.38) * s, m + Vector2(dx, 0.78) * s, INK, 3.0)
			return
	Puppet.fill(c, pts, fill, Color.WHITE, 3.0)

func show_recipes(ids: Array, can_pick: bool) -> void:
	_clear(); screen = "recipe"; _scrim()
	var v = _column(12)
	v.add_child(label("Chef's special!", 38, MUSTARD, 10))
	v.add_child(label("Pick a dish. Its bonus lasts the rest of the run." if can_pick else "Your partner is picking a dish for the team…", 16, CREAM, 5))
	var r = _row(14)
	var first: Button = null
	for id in ids:
		var rc: Dictionary = {}
		for x in D.RECIPES:
			if x.id == id: rc = x
		var b = Button.new(); b.custom_minimum_size = Vector2(215, 270); b.disabled = not can_pick
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			var sb = Art.box(); sb.bg_color = CREAM.darkened(0.06) if st == "hover" else CREAM
			sb.border_color = MUSTARD if (st == "focus" or st == "hover") else INK
			sb.set_border_width_all(5 if st == "focus" else 4); sb.set_corner_radius_all(6)
			b.add_theme_stylebox_override(st, sb)
		var col = VBoxContainer.new(); col.set_anchors_preset(Control.PRESET_FULL_RECT); col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.alignment = BoxContainer.ALIGNMENT_CENTER; col.add_theme_constant_override("separation", 4)
		col.offset_left = 10; col.offset_right = -10
		col.add_child(_glow(_pic("dish_" + id, Vector2(160, 104)), Vector2(195, 120), MUSTARD))
		var nm = label(rc.name, 17, TOMATO, 0); nm.mouse_filter = Control.MOUSE_FILTER_IGNORE; col.add_child(nm)
		col.add_child(_chip(rc.chip, Color("#2f9e5a")))
		var ds = label(rc.desc, 12, INK.lightened(0.35), 0); ds.mouse_filter = Control.MOUSE_FILTER_IGNORE; ds.custom_minimum_size = Vector2(195, 0); col.add_child(ds)
		b.add_child(col)
		b.pressed.connect(main.pick_recipe.bind(id))
		r.add_child(b)
		_springy(b, 1.05)
		_flip_in.call_deferred(b, r.get_child_count() - 1)
		if first == null: first = b
	if first and can_pick: first.grab_focus()

## The stove: tap ingredients from the pantry into the pot (tap a pot slot to take one back); with 3 in, it shows the
## dish they make and Cook! serves it to the team.
var _pot = []
var _stove = {}

func show_stove(can_cook: bool) -> void:
	_clear(); screen = "stove"; _scrim()
	_pot = []; _stove = {}
	var v = _column(12)
	v.add_child(label("The Stove", 38, MUSTARD, 10))
	v.add_child(label("Put 3 ingredients in the pot. The dish lasts the rest of the run." if can_cook else "Your partner is cooking for the team…", 16, CREAM, 5))
	if not can_cook: return
	var shelf = _row(10)
	_stove.shelf = {}
	for id in D.INGREDIENTS:
		var b = _stove_card(Vector2(96, 96))
		b.pressed.connect(_stove_add.bind(id))
		shelf.add_child(b); _stove.shelf[id] = b
	v.add_child(label("↓", 22, CREAM, 6))
	var pot = _row(10)
	_stove.pot = []
	for i in 3:
		var b = _stove_card(Vector2(84, 84))
		b.pressed.connect(_stove_take.bind(i))
		pot.add_child(b); _stove.pot.append(b)
	_stove.name = label("", 24, TOMATO, 8); v.add_child(_stove.name)
	_stove.chips = HBoxContainer.new(); _stove.chips.alignment = BoxContainer.ALIGNMENT_CENTER; _stove.chips.add_theme_constant_override("separation", 10)
	_stove.chips.custom_minimum_size.y = 32; v.add_child(_stove.chips)
	_stove.desc = label("", 14, CREAM.darkened(0.15), 4); v.add_child(_stove.desc)
	var acts = _row(14)
	_stove.cook = button("Cook!", TOMATO, 26); acts.add_child(_stove.cook); _stove.cook.pressed.connect(func(): main.cook(_pot.duplicate()))
	var leave = button("Leave", CREAM, 20, INK); acts.add_child(leave); leave.pressed.connect(main.leave_stove)
	_stove_refresh()
	var first = _stove.shelf.values().filter(func(b): return not b.disabled)
	(first[0] if not first.is_empty() else leave).grab_focus()

func _stove_card(size: Vector2) -> Button:
	var b = Button.new(); b.custom_minimum_size = size; b.focus_mode = Control.FOCUS_ALL
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb = Art.box(); sb.bg_color = CREAM.darkened(0.06) if st == "hover" else (CREAM.darkened(0.35) if st == "disabled" else CREAM)
		sb.border_color = MUSTARD if (st == "focus" or st == "hover") else INK
		sb.set_border_width_all(5 if st == "focus" else 4); sb.set_corner_radius_all(6)
		b.add_theme_stylebox_override(st, sb)
	_springy(b, 1.06)
	return b

func _stove_add(id: String) -> void:
	if _pot.size() >= 3: return
	_pot.append(id); Snd.sfx("pip"); _stove_refresh()

func _stove_take(i: int) -> void:
	if i >= _pot.size(): return
	_pot.remove_at(i); Snd.sfx("swap"); _stove_refresh()

func _stove_refresh() -> void:
	var pan: Dictionary = main.game.pantry()
	for id in _stove.shelf:
		var b: Button = _stove.shelf[id]
		var left = int(pan.get(id, 0)) - _pot.count(id)
		b.disabled = left <= 0 or _pot.size() >= 3
		for c in b.get_children(): c.queue_free()
		var col = _stove_pic("ing_" + id, Vector2(52, 44))
		col.add_child(label("%s
x%d" % [D.INGREDIENTS[id].name, left], 13, INK, 0))
		b.add_child(col)
	for i in 3:
		var b: Button = _stove.pot[i]
		for c in b.get_children(): c.queue_free()
		if i < _pot.size(): b.add_child(_stove_pic("ing_" + _pot[i], Vector2(56, 48)))
	for c in _stove.chips.get_children(): c.queue_free()
	if _pot.size() < 3:
		_stove.name.text = "Add %d more" % (3 - _pot.size()); _stove.desc.text = " "
	else:
		var d: Dictionary = D.dish_for(_pot)
		if Meta.cookbook.has(d.id):
			_stove.name.text = d.name; _stove.desc.text = d.desc + main.game.dish_note(main.game.me, d.id)
			var cs: PackedStringArray = str(d.get("chip", "")).split("|")
			for i in cs.size(): _stove.chips.add_child(_chip(cs[i], Color("#2f9e5a") if i == 0 else Color("#d8402f")))
		else: _stove.name.text = "??? A new recipe"; _stove.desc.text = "Cook it to find out!  ★ %d" % Meta.COOK_STARS
	_stove.cook.disabled = _pot.size() < 3

func _stove_pic(key: String, size: Vector2) -> VBoxContainer:
	var col = VBoxContainer.new(); col.set_anchors_preset(Control.PRESET_FULL_RECT); col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER; col.add_theme_constant_override("separation", 2)
	col.add_child(_pic(key, size))
	return col

func set_status(s: String) -> void:
	if _box and _box.get_node_or_null("Status"): _box.get_node("Status").text = s

func show_coop() -> void:
	_clear(); screen = "coop"; _scrim()
	var v = _column(10)
	v.add_child(label("Co-op", 40, TOMATO, 10))
	if OS.has_feature("web"):   # browsers can't open the local Wi-Fi link co-op uses
		v.add_child(label("Co-op needs the Android app: two phones on the same Wi-Fi or hotspot.\nThe browser version is solo only.", 16, CREAM, 5))
		v.get_child(v.get_child_count() - 1).custom_minimum_size = Vector2(600, 0)
		var b = button("Back", CREAM, 20, INK); v.add_child(b); b.pressed.connect(main.leave_to_title); b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.grab_focus(); return
	v.add_child(label("Two phones, one kitchen. Put both on the same Wi-Fi, or turn on a hotspot on one phone and connect the other to it. No internet needed.", 16, CREAM, 5))
	v.get_child(v.get_child_count() - 1).custom_minimum_size = Vector2(600, 0)
	var r = _row(14)
	var h = button("Host", TOMATO, 28); r.add_child(h); h.pressed.connect(main.coop_host)
	var j = button("Join", MINT, 28, INK); r.add_child(j); j.pressed.connect(main.coop_join)
	var back = button("Back", CREAM, 20, INK); v.add_child(back); back.pressed.connect(main.leave_to_title); back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	h.grab_focus()

func show_hosting(ips: Array) -> void:
	_clear(); screen = "hosting"; _scrim()
	var v = _column(12)
	v.add_child(label("Your kitchen is open!", 34, MUSTARD, 10))
	v.add_child(label("On the other phone: open the game, tap Co-op, then Join.\nThis phone: %s" % (", ".join(ips) if ips.size() else "not on a network yet"), 17, CREAM, 5))
	var w = label("Waiting for a chef…", 18, MINT, 5); w.name = "Status"; v.add_child(w)
	var back = button("Cancel", CREAM, 20, INK); v.add_child(back); back.pressed.connect(main.leave_to_title)

func show_join() -> void:
	_clear(); screen = "join"; _scrim()
	var v = _column(10)
	v.add_child(label("Looking for kitchens…", 30, MUSTARD, 10))
	var list = VBoxContainer.new(); list.name = "List"; list.add_theme_constant_override("separation", 8); v.add_child(list)
	var none = label("Searching on this Wi-Fi / hotspot…", 16, CREAM, 5); list.add_child(none)
	var r = _row(8)
	var ip = LineEdit.new(); ip.placeholder_text = "or type the host's address"; ip.custom_minimum_size = Vector2(240, 40); r.add_child(ip)
	var go = button("Join", MINT, 18, INK); r.add_child(go); go.pressed.connect(func(): if ip.text.strip_edges() != "": main.coop_connect(ip.text.strip_edges()))
	var back = button("Cancel", CREAM, 20, INK); v.add_child(back); back.pressed.connect(main.leave_to_title)

func refresh_hosts(hosts: Dictionary) -> void:
	if screen != "join" or _box == null: return
	var list = _box.get_node_or_null("List")
	if list == null: return
	for c in list.get_children(): c.queue_free()
	if hosts.is_empty(): list.add_child(label("Searching on this Wi-Fi / hotspot…", 16, CREAM, 5)); return
	for ip in hosts:
		var b = button("Join %s's kitchen  (%s)" % [hosts[ip].name, ip], TOMATO, 20)
		b.pressed.connect(main.coop_connect.bind(ip)); list.add_child(b)

## Co-op host: the guest's phone dropped off the network mid-run.
func show_waiting() -> void:
	_clear(); screen = "waiting"; _scrim()
	var v = _column(12)
	v.add_child(label("Partner disconnected", 36, MUSTARD, 10))
	var tx = label("The run waits for them. Their phone reconnects by itself,\nor they can open Co-op > Join again.", 16, CREAM, 5); tx.custom_minimum_size.x = 600; v.add_child(tx)
	var r = _row(14)
	var solo = button("Keep cooking alone", MINT, 20, INK); r.add_child(solo); solo.pressed.connect(main.go_solo)
	var quit = button("Quit run", CREAM, 20, INK); r.add_child(quit); quit.pressed.connect(main.leave_to_title)
	solo.grab_focus()

## Co-op guest: lost the host mid-run; this phone keeps trying to reconnect.
func show_rejoin() -> void:
	_clear(); screen = "rejoin"; _scrim()
	var v = _column(12)
	v.add_child(label("Connection lost", 36, MUSTARD, 10))
	var tx = label("Reconnecting to your partner's kitchen…\nStay on the same Wi-Fi or hotspot.", 16, CREAM, 5); tx.custom_minimum_size.x = 600; v.add_child(tx)
	var st = label("", 16, MINT, 5); st.name = "Status"; v.add_child(st)
	var quit = button("Quit", CREAM, 20, INK); v.add_child(quit); quit.pressed.connect(main.leave_to_title)
	quit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

func show_pause() -> void:
	_clear(); screen = "pause"; _scrim()
	var v = _column(12)
	v.add_child(label("Paused", 44, TOMATO, 10))
	var pk: Dictionary = main.game.stats.get("perks", {})
	if pk.size():   # the perks taken, each as its picture; tap one to read what it does
		var info = label("Your perks: tap one to see what it does.", 14, MUSTARD, 4); info.custom_minimum_size.x = 520
		var flow = HFlowContainer.new(); flow.alignment = FlowContainer.ALIGNMENT_CENTER; flow.custom_minimum_size.x = 520
		flow.add_theme_constant_override("h_separation", 6); flow.add_theme_constant_override("v_separation", 6)
		v.add_child(flow); v.add_child(info)
		for id in pk:
			if not D.PERKS.has(id): continue   # a perk since removed (Lucky Spoon Club), in a run saved before
			var d: Dictionary = D.PERKS[id]
			var n = int(pk[id])
			var b = Button.new(); b.custom_minimum_size = Vector2(60, 60); b.focus_mode = Control.FOCUS_ALL
			for st in ["normal", "hover", "pressed", "focus"]:
				var sb = Art.box(); sb.bg_color = CREAM.darkened(0.08) if st == "pressed" else CREAM
				sb.border_color = MUSTARD if st == "focus" else Color(D.PERK_TIERS[d.tier].col); sb.set_border_width_all(4); sb.set_corner_radius_all(6)
				b.add_theme_stylebox_override(st, sb)
			var cc = CenterContainer.new(); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cc.add_child(_perk_pic(d.icon, Vector2(44, 44))); b.add_child(cc)
			if n > 1:
				var cl = label("x%d" % n, 11, INK, 0); cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				cl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 4)
				cl.grow_horizontal = Control.GROW_DIRECTION_BEGIN; cl.grow_vertical = Control.GROW_DIRECTION_BEGIN; b.add_child(cl)
			var say = func(): info.text = "%s%s:  %s" % [d.name, " x%d" % n if n > 1 else "", d.desc]
			b.pressed.connect(say); b.focus_entered.connect(say)
			b.set_meta("perk", id)
			flow.add_child(b)
	var res = button("Resume", TOMATO, 28); v.add_child(res); res.pressed.connect(main.toggle_pause)
	if main.game.tut_step >= 0:
		var sk = button("Skip tutorial", MUSTARD, 20, INK); v.add_child(sk); sk.pressed.connect(main.skip_tutorial)
	if not main.game.arena.is_empty() and not main.game.arena.has("overtime"):
		var tk = button("Change weapons", MUSTARD, 20, INK); v.add_child(tk); tk.pressed.connect(main.open_test)
	var st = button("Settings", CREAM, 20, INK); v.add_child(st); st.pressed.connect(show_settings.bind(true))
	if main.game.arena.has("overtime"):
		var eo = button("End overtime", MINT, 20, INK); v.add_child(eo); eo.pressed.connect(main.end_overtime)
	else:
		var quit = button("Save & quit" if main.coop == "" and main.story_ch == "" and main.game.arena.is_empty() else "Quit run", MINT, 20, INK); v.add_child(quit); quit.pressed.connect(main.leave_to_title)
	res.grab_focus()

func show_end(win: bool, stats: Dictionary, can_again: bool, reward = {}) -> void:
	_clear(); screen = "end"; _scrim()
	var v = _column(6)
	v.custom_minimum_size.x = 760   # room for the stats and reward lines on one line each
	var st: Dictionary = reward.get("story", {})
	var won_story = not st.is_empty() and st.n >= st.need
	var title = "KITCHENS SAVED!" if win else "You got cooked!"
	if not st.is_empty(): title = "Mission complete!" if won_story else "Mission failed!"
	v.add_child(label(title, 42, MUSTARD if win or won_story else TOMATO, 10))
	if not st.is_empty(): v.add_child(label("%s  ·  %d/%d" % [D.STORIES[st.ch].text % st.need, st.n, st.need], 17, Color(D.CHARS[st.ch].col).lightened(0.45), 5))
	elif not win: v.add_child(label(D.QUIPS_LOSE.pick_random(), 15, CREAM, 4))
	else:   # the whole run beaten (user: finishing should feel like an achievement)
		var n = int(reward.get("wins", 0))
		var badge = "FIRST WIN!" if n == 1 else ("NEW FASTEST WIN!" if reward.get("record", false) else ("WIN #%d" % n if n > 1 else ""))
		if badge != "":
			var cb = CenterContainer.new(); cb.add_child(_band("  " + badge + "  ", TOMATO)); v.add_child(cb)
		var row = HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 18)
		for k in stats.get("beat", []):   # the bosses you beat, side by side like trophies
			var bx = VBoxContainer.new(); bx.add_child(_guide_pic("boss:" + k, Vector2(130, 104), 0.62))
			for bd in D.BOSS_DEF:
				if bd.kind == k: bx.add_child(label(bd.name, 13, Color(bd.color).lightened(0.25), 3))
			row.add_child(bx)
		if row.get_child_count() > 0: v.add_child(row)
		var le = label(D.LORE_END, 15, Color("#c8b8ff"), 4); le.custom_minimum_size.x = 720; v.add_child(le)
	var stl = label("Floor %s  ·  %d veggies  ·  combo x%d  ·  %d bosses  ·  %d:%02d" % [D.floor_name(int(stats.get("floor", 1))), stats.kills, int(stats.get("combo", 0)), stats.bosses, int(stats.time) / 60, int(stats.time) % 60], 16, CREAM, 5)
	stl.custom_minimum_size.x = 860; v.add_child(stl)
	if reward.has("earned"):
		var parts = []
		for p in reward.parts:
			if p[1] > 0: parts.append("%s +%d" % [p[0], p[1]])
		var sl = label("★ +0 stars", 18, MUSTARD, 6)
		v.add_child(sl)
		_count_up(sl, "★ +%d stars   (%s)", reward.earned, [",  ".join(parts) if parts.size() else "keep cooking!"])
		var have = label("You have ★ %d" % Meta.stars, 14, CREAM, 4)
		v.add_child(have)
		if reward.earned > 0 and Ads.can_show():   # the player's choice: an ad doubles this run's stars
			var dr = _row(8)
			var dbl = button("Watch ad: double to ★ +%d" % (reward.earned * 2), MUSTARD, 18, INK); dr.add_child(dbl)
			dbl.pressed.connect(_ad_double.bind(dbl, have, int(reward.earned)))
		if reward.get("spice_up", 0) > 0:
			var su: int = reward.spice_up
			v.add_child(label("SPICE %d UNLOCKED: %s!  Pick it on the chef screen." % [su, D.SPICE[su - 1].name.to_upper()], 20, Color(D.SPICE_COL), 7))
	if reward.has("daily"):
		var dr: Dictionary = reward.daily
		var dl = label("Daily score 0", 20, MUSTARD, 6)
		v.add_child(dl)
		_count_up(dl, "Daily score %d%s", dr.score, ["   NEW BEST!" if dr.new_best else "   (best %d)" % dr.best])
		if dr.bonus > 0: v.add_child(label("★ +%d for today's run  ·  %d-day streak" % [dr.bonus, dr.streak], 15, CREAM, 4))
	_pass_lines(v, reward.get("pass", {}))
	for a in reward.get("achs", []):
		v.add_child(label("TROPHY: %s   ★ +%d" % [a.name, a.stars], 17, Color("#ffdf5a"), 6))
	for m in reward.get("missions", []):
		v.add_child(label("MISSION DONE: %s   ★ +%d" % [m.text, m.stars], 17, MINT, 6))
	var r = _row(14)
	var again_txt = "Cook again" if can_again else "Waiting for host…"
	if not st.is_empty(): again_txt = ("Next chapter" if st.lv + 1 < D.STORY_LV.size() else "Play again") if won_story else "Try again"
	if reward.get("overtime", false):
		var ot = button("Overtime", Color("#c06bff"), 26); r.add_child(ot); ot.pressed.connect(main.overtime_pressed)
	var again = button(again_txt, TOMATO, 26); r.add_child(again)
	again.disabled = not can_again
	again.pressed.connect(main.again_pressed)
	var menu = button("Menu", MINT, 22, INK); r.add_child(menu); menu.pressed.connect(main.leave_to_title)
	if reward.has("daily"): _board_button(r)
	if can_again: again.grab_focus()
	else: menu.grab_focus()

## After Overtime's fall: waves cleared (the score), the best, the stars.
func show_overtime_end(ot: Dictionary) -> void:
	_clear(); screen = "end"; _scrim()
	var v = _column(8)
	v.add_child(label("OVERTIME OVER", 42, Color("#c06bff").lightened(0.25), 10))
	var wl = label("Waves cleared 0", 26, CREAM, 6); v.add_child(wl)
	_count_up(wl, "Waves cleared %d%s", ot.waves, ["   NEW BEST!" if ot.new_best else "   (best %d)" % ot.best])
	v.add_child(label("★ +%d stars" % ot.earned, 20, MUSTARD, 6))
	var have = label("You have ★ %d" % Meta.stars, 14, CREAM, 4); v.add_child(have)
	_pass_lines(v, ot.get("pass", {}))
	if ot.earned > 0 and Ads.can_show():
		var dbl = button("Watch ad: double to ★ +%d" % (ot.earned * 2), MUSTARD, 18, INK); v.add_child(dbl)
		dbl.pressed.connect(_ad_double.bind(dbl, have, int(ot.earned)))
	var r = _row(14)
	var again = button("Cook again", TOMATO, 26); r.add_child(again); again.pressed.connect(main.overtime_title if ot.fresh else main.again_pressed)
	var menu = button("Menu", MINT, 22, INK); r.add_child(menu); menu.pressed.connect(main.leave_to_title)
	_board_button(r, Cloud.BOARD_OVERTIME_FRESH if ot.fresh else Cloud.BOARD_OVERTIME)
	again.grab_focus()

func _ad_double(b: Button, have: Label, earned: int) -> void:
	b.disabled = true
	if not Ads.play(func(watched: bool):
		if not watched:
			if is_instance_valid(b): b.disabled = false
			return
		Meta.stars += earned; Meta.save(); Snd.sfx("legendary")
		if is_instance_valid(b): b.text = "★ +%d more!" % earned
		if is_instance_valid(have): have.text = "You have ★ %d" % Meta.stars):
		b.disabled = false

func hide_all() -> void:
	_clear(); screen = ""
