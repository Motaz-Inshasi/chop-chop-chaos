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
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _clear() -> void:
	for c in get_children(): c.queue_free()
	_box = null

func _scrim() -> void:
	var bg = ColorRect.new(); bg.color = Color(0.11, 0.08, 0.13, 0.72); bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

func _column(sep = 12) -> VBoxContainer:
	var center = CenterContainer.new(); center.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(center)
	var v = VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", sep)
	center.add_child(v); _box = v
	return v

func label(txt: String, size: int, col = CREAM, outline = 8) -> Label:
	var l = Label.new(); l.text = txt; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ls = LabelSettings.new(); ls.font_size = size; ls.font_color = col; ls.outline_size = outline; ls.outline_color = INK
	ls.shadow_size = 0; ls.shadow_color = INK; ls.shadow_offset = Vector2(0, outline * 0.5)
	l.label_settings = ls
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func button(txt: String, col = TOMATO, size = 24, fg = CREAM) -> Button:
	var b = Button.new(); b.text = txt; b.focus_mode = Control.FOCUS_ALL
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb = StyleBoxFlat.new()
		sb.bg_color = col.lightened(0.08) if st == "hover" else (col.darkened(0.1) if st == "pressed" else col)
		sb.border_color = MUSTARD if st == "focus" else INK; sb.set_border_width_all(4); sb.set_corner_radius_all(16)
		sb.shadow_color = INK; sb.shadow_size = 0; sb.shadow_offset = Vector2(0, 2 if st == "pressed" else 5)
		sb.content_margin_left = 22; sb.content_margin_right = 22; sb.content_margin_top = 6; sb.content_margin_bottom = 8
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_font_size_override("font_size", size)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(c, fg)
	b.add_theme_color_override("font_outline_color", INK); b.add_theme_constant_override("outline_size", 6 if fg == CREAM else 0)
	b.pressed.connect(func(): Snd.sfx("swap"))
	return b

func _row(sep = 10) -> HBoxContainer:
	var h = HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", sep)
	_box.add_child(h)
	return h

# ------------------------------------------------------------------ screens
func show_title(msg = "") -> void:
	_clear(); screen = "title"
	var v = _column(10)
	var l1 = label("Chop Chop", 46, CREAM, 12); v.add_child(l1)
	var l2 = label("CHAOS!", 92, MUSTARD, 18); l2.rotation = -0.06; l2.pivot_offset = Vector2(160, 50); v.add_child(l2)
	v.add_child(label("The dinner rush has gone rogue. Grab your ketchup!", 18, CREAM, 6))
	var play = button("PLAY", TOMATO, 36); v.add_child(play); play.pressed.connect(main.open_chars.bind(false))
	var r = _row()
	var coop = button("Co-op", MINT, 20, INK); r.add_child(coop); coop.pressed.connect(show_coop)
	var mu = button("Music on" if Snd.music_on else "Music off", CREAM, 18, INK); r.add_child(mu)
	mu.pressed.connect(func(): Snd.set_music(not Snd.music_on); mu.text = "Music on" if Snd.music_on else "Music off")
	var sf = button("Sound on" if Snd.sfx_on else "Sound off", CREAM, 18, INK); r.add_child(sf)
	sf.pressed.connect(func(): Snd.set_sfx(not Snd.sfx_on); sf.text = "Sound on" if Snd.sfx_on else "Sound off")
	var hint = label(msg if msg != "" else "Godot trial build  ·  Floor 1 + King Cabbage  ·  WASD + mouse, or touch", 14, CREAM if msg == "" else Color("#ff8a6a"), 5)
	v.add_child(hint)
	play.grab_focus()

func show_chars(coop_role: String) -> void:
	_clear(); screen = "chars"; _scrim()
	var v = _column(10)
	v.add_child(label("Pick your chef", 34, CREAM, 10))
	var status = label("", 16, MINT, 5); status.name = "Status"; v.add_child(status)
	var cards = _row(10)
	for id in D.CHAR_ORDER:
		var b = Button.new(); b.custom_minimum_size = Vector2(96, 116); b.toggle_mode = true; b.button_pressed = id == sel
		var sb = StyleBoxFlat.new(); sb.bg_color = CREAM; sb.border_color = INK; sb.set_border_width_all(4); sb.set_corner_radius_all(16)
		var sbs = sb.duplicate(); sbs.border_color = Color(D.CHARS[id].col); sbs.set_border_width_all(6)
		b.add_theme_stylebox_override("normal", sb); b.add_theme_stylebox_override("hover", sb); b.add_theme_stylebox_override("pressed", sbs); b.add_theme_stylebox_override("focus", sbs)
		var pic = TextureRect.new(); var at = AtlasTexture.new(); var inf = Art.info["chef_%s_idle" % id]
		at.atlas = inf.tex; at.region = Rect2(0, 0, inf.w * 2, inf.h * 2); pic.texture = at
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.set_anchors_preset(Control.PRESET_FULL_RECT); pic.offset_bottom = -20; pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
		var nm = label(D.CHARS[id].name.split(" ")[0], 15, INK, 0); nm.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); nm.offset_top = -24; nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(nm)
		b.pressed.connect(func(): sel = id; Snd.sfx("swap"); main.on_pick(id); show_chars(coop_role))
		cards.add_child(b)
	var c: Dictionary = D.CHARS[sel]
	var info = label("%s - %s\n%d hearts · starts with %s\n%s" % [c.name, c.title, c.hp / 2, D.WEAPONS[c.weapon].name, c.passive], 15, CREAM, 5)
	info.custom_minimum_size = Vector2(520, 0); v.add_child(info)
	var r = _row(14)
	var back = button("Back", MINT, 22, INK); r.add_child(back); back.pressed.connect(main.leave_to_title)
	var go_txt = "COOK!"
	if coop_role == "guest": go_txt = "READY ✓" if main.i_am_ready else "READY!"
	elif coop_role == "host": go_txt = "COOK!" if main.partner_ready else "WAITING…"
	var go = button(go_txt, TOMATO, 30); r.add_child(go); go.pressed.connect(main.start_pressed)
	if coop_role != "": set_status(main.coop_status())
	go.grab_focus()

func set_status(s: String) -> void:
	if _box and _box.get_node_or_null("Status"): _box.get_node("Status").text = s

func show_coop() -> void:
	_clear(); screen = "coop"; _scrim()
	var v = _column(10)
	v.add_child(label("Co-op", 40, TOMATO, 10))
	v.add_child(label("Two phones, one kitchen. Put both on the same Wi-Fi, or turn on a hotspot on one phone and connect the other to it. No internet needed.", 16, CREAM, 5))
	v.get_child(v.get_child_count() - 1).custom_minimum_size = Vector2(600, 0)
	var r = _row(14)
	var h = button("Host", TOMATO, 28); r.add_child(h); h.pressed.connect(main.coop_host)
	var j = button("Join", MINT, 28, INK); r.add_child(j); j.pressed.connect(main.coop_join)
	var back = button("Back", CREAM, 20, INK); v.add_child(back); back.pressed.connect(main.leave_to_title)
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

func show_pause() -> void:
	_clear(); screen = "pause"; _scrim()
	var v = _column(12)
	v.add_child(label("Paused", 44, TOMATO, 10))
	var res = button("Resume", TOMATO, 28); v.add_child(res); res.pressed.connect(main.toggle_pause)
	var quit = button("Quit run", MINT, 20, INK); v.add_child(quit); quit.pressed.connect(main.leave_to_title)
	res.grab_focus()

func show_end(win: bool, stats: Dictionary, can_again: bool) -> void:
	_clear(); screen = "end"; _scrim()
	var v = _column(10)
	v.add_child(label("Dinner is served!" if win else "You got cooked!", 42, MUSTARD if win else TOMATO, 10))
	v.add_child(label("Veggies chopped %d  ·  Bosses %d  ·  Tips %d  ·  Time %d:%02d" % [stats.kills, stats.bosses, stats.coins, int(stats.time) / 60, int(stats.time) % 60], 17, CREAM, 5))
	var r = _row(14)
	var again = button("Cook again" if can_again else "Waiting for host…", TOMATO, 26); r.add_child(again)
	again.disabled = not can_again
	again.pressed.connect(main.again_pressed)
	var menu = button("Menu", MINT, 22, INK); r.add_child(menu); menu.pressed.connect(main.leave_to_title)
	if can_again: again.grab_focus()

func hide_all() -> void:
	_clear(); screen = ""
