extends Node
## Wires the kitchen, HUD and menus together; reads this phone's controls; runs co-op messaging.

var game: Game
var hud
var menu
var post: ShaderMaterial
var post_rect: ColorRect
var env_e: Environment
var playing = false
var paused = false
var coop = ""                 # "", "host", "guest"
var daily_run = false         # the next run (and its replays) is today's daily challenge
var story_ch = ""              # the next run (and its replays) is this chef's story mission, at story_lv
var story_lv = 0
var my_char = "gusto"
var partner_char = ""
var partner_ready = false
var partner_up = {}
var i_am_ready = false
var _in_t = 0.0
var waiting = false         # host: the run is paused until the guest's phone reconnects
var rejoin_t = 0.0          # guest: seconds left to keep trying the host again
var _rejoin_try = 0.0
var _run_msg = []           # host: the run's start message, sent again to a returning guest

func _ready() -> void:
	get_tree().quit_on_go_back = false   # Android's back gesture steps back (_go_back); quitting on it crashed the engine
	var env = WorldEnvironment.new()
	var e = Environment.new()
	e.background_mode = Environment.BG_CANVAS
	e.glow_enabled = true
	e.glow_intensity = 0.35   # bloom only on real HDR flashes (hits, explosions), not on everything
	e.glow_strength = 0.9
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.6
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	for i in 7: e.set_glow_level(i, i >= 2 and i <= 3)
	env.environment = e; env_e = e
	add_child(env)
	game = Game.new(); add_child(game)
	game.ended.connect(_on_ended)
	game.recipes_offered.connect(_on_recipes)
	game.stove_opened.connect(_on_stove)
	game.perks_offered.connect(_on_perks)
	game.mods_offered.connect(_on_mods)
	game.station_opened.connect(_on_station)
	game.lobby_left.connect(_on_lobby_left)
	game.chef_met.connect(_on_chef_met)
	game.info_card.connect(_on_info)
	game.ad_offer.connect(_on_ad_offer)
	var pl = CanvasLayer.new(); pl.layer = 5; add_child(pl)
	var rect = ColorRect.new(); rect.set_anchors_preset(Control.PRESET_FULL_RECT); rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post = ShaderMaterial.new(); post.shader = load("res://scripts/post.gdshader"); rect.material = post
	pl.add_child(rect); post_rect = rect
	var hl = CanvasLayer.new(); hl.layer = 10; add_child(hl)
	hud = preload("res://scripts/hud.gd").new(); hud.game = game; hud.main = self; hl.add_child(hud)
	var ml = CanvasLayer.new(); ml.layer = 20; add_child(ml)
	menu = preload("res://scripts/menu.gd").new(); menu.main = self; ml.add_child(menu)
	hud.touch = DisplayServer.is_touchscreen_available() and (OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"))
	apply_gfx()
	Lan.connected.connect(_on_lan_connected)
	Lan.disconnected.connect(_on_lan_lost)
	Lan.partner_lost.connect(_on_partner_lost)
	Lan.packet.connect(_on_packet)
	Lan.hosts_changed.connect(func(): menu.refresh_hosts(Lan.hosts))
	_title_scene()
	menu.show_title()
	Snd.play("menu")
	var args = OS.get_cmdline_user_args()
	if args.size() > 0: testing = true; game.hard_veg = args.has("--vegtest"); game.same_areas = not args.has("--areatest"); _test_hook(args)

## Android: on some phones a volume press brings the status and navigation bars back for good. Godot can't see it
## (its mode still says full screen and the window keeps its size), so ask Android itself every second, and when
## the bars show, hide them the way the engine does when the app resumes.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN: _hide_bars()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST: _go_back()
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:   # Android may kill a backgrounded app without a word
		if game: game.save_run()
		Meta.save()

## The screen's edges a notch, a camera hole or rounded corners cover, in game pixels: [left, top, right, bottom].
## The HUD and the menus sit inside them (fit_safe). Phones only: on a desktop the "safe area" is the screen minus the taskbar.
var test_insets = []   # --notchtest fakes a notch
func safe_insets() -> Array:
	if not test_insets.is_empty(): return test_insets
	var ws := Vector2(DisplayServer.window_get_size())
	if not OS.has_feature("mobile") or ws.x <= 0 or ws.y <= 0: return [0.0, 0.0, 0.0, 0.0]
	var sa := Rect2(DisplayServer.get_display_safe_area())
	var wp := Vector2(DisplayServer.window_get_position())
	var k: Vector2 = get_viewport().get_visible_rect().size / ws
	return [maxf(0.0, sa.position.x - wp.x) * k.x, maxf(0.0, sa.position.y - wp.y) * k.y, maxf(0.0, wp.x + ws.x - sa.end.x) * k.x, maxf(0.0, wp.y + ws.y - sa.end.y) * k.y]

func fit_safe(c: Control) -> void:
	var i: Array = safe_insets()
	c.offset_left = i[0]; c.offset_top = i[1]; c.offset_right = -i[2]; c.offset_bottom = -i[3]

func _hide_bars() -> void:
	if not Engine.has_singleton("AndroidRuntime"): return
	if JavaClassWrapper.wrap("android.os.Build$VERSION").SDK_INT < 30: return   # shortcut: isVisible needs Android 11+, older phones keep the bug
	var rt = Engine.get_singleton("AndroidRuntime")
	var act = rt.getActivity()
	act.runOnUiThread(rt.createRunnableFromGodotCallable(func():
		var ins = act.getWindow().getDecorView().getRootWindowInsets()
		if ins != null and ins.isVisible(7): act.getGodot().enableImmersiveMode(true, true)   # 7 = WindowInsets.Type.systemBars()
	))

## The phone's back gesture: the open screen's Back button, else pause / resume like Esc.
func _go_back() -> void:
	var b = menu.find_children("*", "Button", true, false).filter(func(c): return c.is_visible_in_tree() and c.text == "Back" and not c.disabled)
	if b.size(): b[-1].pressed.emit()
	else: toggle_pause()

func in_play() -> bool:
	return playing and not paused

## Settings > Graphics: Low drops the bloom, the screen shader and light shadows (see game.apply_gfx), and draws at
## 540 lines blown up to the screen: the art and the font sit on a 2-unit pixel grid, so a 1080p phone draws a
## quarter of the pixels for nearly the same picture.
func apply_gfx() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if Meta.gfx_low else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	env_e.glow_enabled = not Meta.gfx_low; post_rect.visible = not Meta.gfx_low
	game.apply_gfx()

## A phone that spends 5 s more under 45 fps than over it in play goes to Low by itself, unless the player picked High.
var _slow_t = 0.0
func _watch_fps(dt: float) -> void:
	if Meta.gfx_low or Meta.gfx_set or not in_play(): return
	dt = minf(dt, 0.1)   # one long hitch (a load, coming back to the app) says nothing
	_slow_t = maxf(0.0, _slow_t + (dt if dt > 1.0 / 45.0 else -dt))
	if _slow_t > 5.0: Meta.gfx_low = true; Meta.save(); apply_gfx()

func _title_scene() -> void:
	game.autosave = false; game.opened = 99
	game.spice = 0
	game.new_run(["gusto"], 0)
	game.state = "title"
	for e in game.enemies: e.state = "idle"

# ------------------------------------------------------------------ menus
func open_chars(_c = false) -> void:
	daily_run = false
	menu.sel = my_char
	menu.show_chars(coop)

func open_daily() -> void:
	daily_run = true
	menu.sel = my_char
	menu.show_chars(coop)

func on_pick(id: String) -> void:
	my_char = id
	if coop == "host": Lan.send(["pick", id])
	elif coop == "guest" and i_am_ready: Lan.send(["ready", id, _my_ups()])

## What this phone sends along with its chef: kitchen upgrades, pet, outfit and the workbench's weapon (not on the daily).
func _my_ups() -> Dictionary:
	var chef: String = story_ch if story_ch != "" else my_char
	return Meta.up.merged({"pet": Meta.pet, "outfit": Meta.outfit_for(chef), "skin": Meta.skin_for(chef), "craft": "" if daily_run else Meta.craft})

# ------------------------------------------------------------------ the lobby (the Back Kitchen)
var in_lobby = false

## Title's Play: the Back Kitchen. The chef walks between the stations (each opens its screen) and steps into the
## hatch to start the run.
func open_lobby(at = null) -> void:
	daily_run = false; story_ch = ""; in_lobby = true
	menu.hide_all()
	game.autosave = false; game.spice = Meta.spice; game.opened = 99
	game.start_lobby(my_char, _my_ups(), at)
	playing = true; paused = false
	var card = Meta.card_claim()
	if card > 0: game.toast_for(null, "MONTHLY CARD", "+%d ★  ·  %d day%s left" % [card, Meta.card_days_left(), "" if Meta.card_days_left() == 1 else "s"], Color("#ffd23d"), 3.0)
	if not testing and not Meta.seen.has("starter_offer") and Meta.starter_left() > 0:   # once, back from the first run
		Meta.seen["starter_offer"] = true; Meta.save()
		paused = true; game.state = "pause"; menu.show_offer()
	elif not testing and Meta.login_ready():   # the first lobby of the day: the calendar's gift
		paused = true; game.state = "pause"; menu.show_login()

## Back from a station's screen: the lobby again, rebuilt so a new chef, outfit, pet or weapon shows.
func back_to_lobby() -> void:
	open_lobby(game.me.pos)

func _on_station(id: String) -> void:
	paused = true; game.state = "pause"
	menu.sel = my_char
	match id:
		"chefs": menu.show_chars()
		"wardrobe": menu.show_wardrobe()
		"pets": menu.show_pets()
		"kitchen": menu.show_kitchen()
		"codex": menu.show_codex()
		"trophies": menu.show_trophies()
		"bench": menu.show_workbench()
		"resto": menu.show_resto()
		"cloche": menu.show_cloche()

func _on_lobby_left() -> void:
	_start_run()

## The lobby: walk up to another chef to play as it; a locked one opens the chefs' screen on how to unlock it.
func _on_chef_met(id: String) -> void:
	if Meta.is_unlocked(id):
		my_char = id; open_lobby(game.me.pos)
		return
	paused = true; game.state = "pause"; menu.sel = id; menu.show_chars()

## The workbench's weapon is used up once a run starts with it in hand.
func _spend_craft() -> void:
	if Meta.craft != "" and game.me.weapons.has(Meta.craft): Meta.craft = ""; Meta.save()

func coop_status() -> String:
	var who: String = D.CHARS[partner_char].name if partner_char != "" else "choosing…"
	if coop == "host": return "Partner: %s%s" % [who, " ✓" if partner_ready else ""]
	return "Host: " + who

func start_pressed() -> void:
	if coop == "guest":
		i_am_ready = true; Lan.send(["ready", my_char, _my_ups()]); Snd.sfx("buy"); menu.show_chars(coop)
		return
	if coop == "host" and not partner_ready: Snd.sfx("deny"); return
	story_ch = ""
	_start_run()

## Story screen's Play: a solo run as that chef (locked or not) with its mission at level lv.
func start_story(ch: String, lv: int) -> void:
	story_ch = ch; story_lv = lv; daily_run = false
	_start_run()

## --settingstest: press a setting's button until it shows choice i (at most one lap).
func _set_opt(b: Button, id: String, i: int) -> void:
	for n in menu.OPTS[id][1].size():
		if menu._opt_get(id) == i: return
		menu._opt_next(b, id)

## --ultbench: a veggie with mid-run health (twice floor 1-1), awake at once; every one is kept to count damage dealt.
var _bench_all = []
func _bench_veg(kind: String, pos: Vector2):
	var e = game.spawn_enemy(kind, pos)
	e.state = "idle"; e.hp *= 2.0; e.max_hp = e.hp
	_bench_all.append(e)
	return e

## --weirdtest helpers: a tough tomato that stands still, and a bare shot of weapon k from my chef.
func _test_veg(pos: Vector2):
	var e = game.spawn_enemy("tomato", pos)
	e.state = "idle"; e.hp = 500.0; e.max_hp = 500.0
	return e

## Test helper: n frames with the chef held at c (full health, no melee, endless energy unless told not to) and
## each pinned veggie ([enemy, spot]) kept on its spot.
func _hold(n: int, c: Vector2, pins: Array, energy := true) -> void:
	for f in n:
		game.me.pos = c; game.me.hp = 99; game.me.melee_cd = 1e9
		if energy: game.me.energy = 1e9
		for pe in pins: pe[0].pos = pe[1]
		await get_tree().process_frame

## Test helper: the shots of weapon k flying right now.
func _shots(k: String) -> Array:
	return game.pbul.filter(func(b): return b.key == k)

func _test_shot(k: String):
	var b = Game.Bullet.new()
	b.w = D.WEAPONS[k]; b.key = k; b.kind = D.WEAPONS[k].kind; b.r = D.WEAPONS[k].r; b.dmg = 1.0; b.dmg_mul = 1.0
	b.vel = Vector2(300, 0); b.owner = game.me; b.col = Color.WHITE; b.life = 1.0
	return b

## Stands in for the Google Play plugin in --billtest: records what the Store asks of it.
class FakePlay extends Node:
	var consumed = []
	var acked = []
	var queries = 0
	var starts = 0
	var up = true
	func consume_purchase(t): consumed.append(t)
	func acknowledge_purchase(t): acked.append(t)
	func query_purchases(_t, _s = false): queries += 1
	func start_connection(): starts += 1
	func is_ready(): return up
	func get_connection_state(): return BillingClient.ConnectionState.CONNECTED if up else BillingClient.ConnectionState.DISCONNECTED

func _start_run() -> void:
	in_lobby = false
	game.spice = D.STORY_LV[story_lv].spice if story_ch != "" else (0 if daily_run else Meta.spice)   # the daily has its own twist
	var chars = [story_ch if story_ch != "" else my_char]
	var ups = [_my_ups()]
	if not daily_run and story_ch == "": ups[0]["snack"] = Meta.eat_snack()
	if coop == "host":
		chars.append(partner_char); ups.append(partner_up)
		_run_msg = ["start", chars, ups, game.spice]; Lan.send(_run_msg)
	menu.hide_all()
	game.autosave = coop == "" and story_ch == ""
	game.opened = Meta.runs if coop == "" and story_ch == "" and not daily_run else 99   # the daily's floors are the same for everyone
	if game.opened < 99: Meta.runs += 1; Meta.save()
	game.new_run(chars, 0, false, ups, Meta.daily_info() if daily_run and coop == "" else {})
	game.cards = coop == "" and not testing
	if story_ch != "": game.start_story(story_ch, story_lv)
	elif not Meta.tutorial_done and coop == "" and not daily_run: game.start_tutorial()
	for k in game.me.weapons: Meta.discover(k)   # the kit you start with counts as found
	_spend_craft()
	playing = true; paused = false

## Title's Continue: picks the saved solo run back up in the room it was saved in.
func continue_run() -> void:
	var s = Meta.load_run()
	if s.is_empty(): menu.show_title("That saved run can't be loaded."); return
	coop = ""; my_char = s.ch; daily_run = s.daily
	menu.hide_all()
	game.autosave = true
	game.new_run([s.ch], 0, false, [], {"seed": s.seed, "mod": {"id": s.mod}} if s.daily else {}, s)
	game.cards = not testing
	playing = true; paused = false

func skip_tutorial() -> void:
	game.end_tutorial(); _set_paused(false)

func again_pressed() -> void:
	if coop == "guest": return
	if story_ch != "" and game.story.get("n", 0) >= game.story.get("need", 1): story_lv = mini(story_lv + 1, D.STORY_LV.size() - 1)   # won: on to the next chapter
	_start_run()

func leave_to_title() -> void:
	if Lan.role != "": Lan.send(["bye"]); Lan.stop()
	coop = ""; partner_char = ""; partner_ready = false; i_am_ready = false; waiting = false; rejoin_t = 0.0
	playing = false; paused = false; daily_run = false; story_ch = ""; in_lobby = false
	_title_scene(); menu.show_title(); Snd.play("menu")

func toggle_pause() -> void:
	if in_lobby and paused and menu.screen != "pause": back_to_lobby(); return   # Esc closes a station's screen
	if not playing or game.state == "recipe" or game.state == "perk" or game.state == "mod" or game.state == "cook" or game.state == "info" or game.state == "adoffer" or waiting or rejoin_t > 0: return
	if coop == "guest": Lan.send(["pause", not paused]); return
	_set_paused(not paused)

func _set_paused(on: bool) -> void:
	paused = on
	game.state = "pause" if on else "play"
	if on: menu.show_pause()
	else: menu.hide_all()
	if coop == "host": Lan.send(["pause", on])

func _on_ended(win: bool) -> void:
	playing = false
	if game.arena.has("overtime"):   # Overtime's fall: its waves are the score
		var ot = Meta.finish_overtime(int(game.arena.done), game.arena.has("ramp"))
		Cloud.submit(Cloud.BOARD_OVERTIME_FRESH if ot.fresh else Cloud.BOARD_OVERTIME, ot.waves)
		ot.pass = Meta.pass_add(ot.earned)
		menu.show_overtime_end(ot)
		return
	if game.arena.has("trial"): _end_trial(game.arena.skin); return   # a skin tried on: back to the Wardrobe
	if not game.arena.is_empty(): open_test(); return   # nothing to settle: back to the Test Kitchen's screen
	var st: Dictionary = game.story
	var done = not st.is_empty() and st.n >= st.need
	win = win and not done   # a won mission is not a won run (no spice level, no "win a run" goals)
	var reward = Meta.settle(game.stats, win)
	var solo_daily = daily_run and coop == ""
	if solo_daily:
		reward.daily = Meta.finish_daily(game.stats, win)
		Cloud.submit(Cloud.BOARD_DAILY, reward.daily.score)
	reward.pass = Meta.pass_add(reward.earned)
	reward.missions = Meta.track_run(game.stats, win, solo_daily)
	reward.achs = Meta.check_achievements(game.stats, win, true)
	reward.overtime = win and coop == "" and st.is_empty() and game.players.size() == 1
	if not st.is_empty():
		if done: Meta.finish_story(st.ch, st.lv)
		reward.story = st
	if done: menu.show_chapter(st.ch, st.lv, menu.show_end.bind(win, game.stats, true, reward))
	else: menu.show_end(win, game.stats, coop != "guest", reward)

func overtime_pressed() -> void:
	menu.hide_all(); game.start_overtime()
	playing = true; paused = false

## The title's Overtime: the chosen chef's starting kit, straight into the waves (game.start_overtime fresh).
func overtime_title() -> void:
	coop = ""; daily_run = false; story_ch = ""; in_lobby = false
	menu.hide_all()
	game.spice = 0; game.autosave = true; game.opened = Meta.runs   # autosave: the ad revive; an arena run never saves
	game.new_run([my_char], 0, false, [_my_ups()])
	game.cards = not testing
	for k in game.me.weapons: Meta.discover(k)
	game.start_overtime(true)
	playing = true; paused = false

## Overtime ended from the pause menu: it counts as the fall.
func end_overtime() -> void:
	menu.hide_all(); paused = false
	game._over()

## Out of hearts with an ad ready (game.game_over): watch it to get back up, or let the fall stand.
func _on_ad_offer() -> void:
	paused = true; menu.show_ad_offer()

func ad_watch() -> void:
	menu.hide_all()
	if not Ads.play(_ad_done): _ad_done(false)

func ad_skip() -> void:
	menu.hide_all(); _ad_done(false)

func _ad_done(watched: bool) -> void:
	paused = false
	if watched: game.ad_revive()
	else: game.ad_declined()

## A first-time card (game._new_thing): the game waits until it's closed.
func _on_info(id: String) -> void:
	menu.show_info(id)

func close_info() -> void:
	menu.hide_all()
	if game.state == "info": game.state = "play"

# ------------------------------------------------------------------ the Test Kitchen (hidden: tap the title's logo 5 times)
var test_kit = {"ch": "gusto", "weapons": [], "perks": {}, "god": true, "energy": true, "skin": "", "outfit": "classic"}

func open_test() -> void:
	playing = false; paused = false; in_lobby = false
	_title_scene(); menu.show_test()

func start_test() -> void:
	coop = ""; daily_run = false; story_ch = ""
	menu.hide_all()
	game.autosave = false; game.spice = 0; game.opened = 99
	game.start_arena(test_kit.ch, test_kit.weapons, test_kit.perks, test_kit.god, test_kit.energy, test_kit.get("skin", ""), test_kit.get("outfit", "classic"))
	playing = true; paused = false

## The Wardrobe's Try: a legendary skin worn for D.TRY_T seconds in the Test Kitchen, its ult always ready,
## then back to the Wardrobe (user: show what a skin does before it's bought).
func try_skin(id: String) -> void:
	coop = ""; daily_run = false; story_ch = ""; in_lobby = false
	menu.hide_all()
	game.autosave = false; game.spice = 0; game.opened = 99
	game.start_arena(D.SKINS[id].chef, [], {}, true, true, id)
	game.arena["trial"] = D.TRY_T; game.arena["skin"] = id
	playing = true; paused = false

func _end_trial(id: String) -> void:
	my_char = D.SKINS[id].chef
	open_lobby()
	paused = true; game.state = "pause"
	menu.sel = my_char; menu.show_wardrobe()

func _on_perks(ids: Array) -> void:
	menu.show_perks(ids, coop != "guest")
	if coop == "host": Lan.send(["perks", ids])

## A weapon levelled up: its chef picks an attachment (in co-op the other one waits; the guest's pick goes to the host).
func _on_mods(pid: int, wk: String, ids: Array) -> void:
	menu.show_mods(wk, ids, pid == game.me.pid)
	if coop == "host": Lan.send(["mods", pid, wk, ids])

func pick_mod(id: String) -> void:
	menu.hide_all()
	if coop == "guest": Lan.send(["mod_pick", id]); return
	game.choose_mod(id)
	if coop == "host": Lan.send(["mod_done"])

func pick_perk(id: String) -> void:
	if coop == "guest": return
	menu.hide_all()
	game.choose_perk(id)
	if coop == "host": Lan.send(["perk_done", id])

func _on_recipes(ids: Array) -> void:
	menu.show_recipes(ids, true)
	if coop == "host": Lan.send(["recipes", ids])

func _on_stove() -> void:
	menu.show_stove(true)
	if coop == "host": Lan.send(["stove"])

func cook(pot: Array) -> void:
	if coop == "guest": return
	game.cook(pot)
	menu.hide_all()
	if coop == "host": Lan.send(["stove_done"])

func leave_stove() -> void:
	if coop == "guest": return
	game.leave_stove()
	menu.hide_all()
	if coop == "host": Lan.send(["stove_done"])

func pick_recipe(id: String) -> void:
	if coop == "guest": return
	game.choose_recipe(id)
	menu.hide_all()
	if coop == "host": Lan.send(["recipe_done", id])

# ------------------------------------------------------------------ co-op
func coop_host() -> void:
	if Lan.host() != OK: menu.show_title("Could not open a kitchen on this network."); return
	coop = "host"; partner_char = ""; partner_ready = false
	menu.show_hosting(Lan.local_ips())

func coop_join() -> void:
	coop = "guest"; i_am_ready = false
	Lan.search(); menu.show_join()

func coop_connect(ip: String) -> void:
	if Lan.join(ip) != OK: menu.show_title("Could not reach that kitchen."); return
	menu.set_status("Connecting…")

func _on_lan_connected() -> void:
	Snd.sfx("buff")
	if coop == "host" and playing:   # the guest is back (or a fresh line replaced its old one): hand it the run
		_resync_partner()
		return
	if coop == "guest" and rejoin_t > 0:
		rejoin_t = 0.0; menu.set_status("Back in! Loading the kitchen…")
		return
	if coop == "host": Lan.send(["pick", my_char])
	open_chars()

## Host: send a returning guest the whole run (chefs, floor, room); snapshots fill in the rest.
func _resync_partner() -> void:
	Lan.send(_run_msg); game._send_floor(); game._send_room()
	waiting = false
	_set_paused(false)
	game.float_text(game.me.pos + Vector2(0, -90), "PARTNER IS BACK!", Color("#8fdcc8"), 1.6, 22)

## Host: the guest's line dropped mid-run. Pause and wait; the guest's phone keeps trying to come back.
func _on_partner_lost() -> void:
	if coop != "host": return
	if playing:
		if not waiting: _wait_partner()
	else: _on_lan_lost("Your partner left the kitchen.")

func _wait_partner() -> void:
	waiting = true; paused = true; game.state = "pause"
	menu.show_waiting()

## Host: stop waiting and finish the run alone.
func go_solo() -> void:
	Lan.stop()
	game.players = game.players.filter(func(p): return p == game.me)
	game.pets = game.pets.filter(func(pt): return pt.pid == game.me.pid)
	coop = ""; waiting = false; paused = false; game.state = "play"; menu.hide_all()
	game.float_text(game.me.pos + Vector2(0, -90), "COOKING SOLO", Color("#ff6a5e"), 2.0, 22)

## Guest: lost the host mid-run. Keep trying it for a minute; the host sends the run again on reconnect.
func _start_rejoin() -> void:
	rejoin_t = 60.0; _rejoin_try = 0.5
	paused = true; game.state = "pause"
	menu.show_rejoin()

## Co-op link watch. ENet can take half a minute to notice a dead hotspot, so 4 s without a word counts as a drop.
func _net_watch(dt: float) -> void:
	if rejoin_t > 0:
		rejoin_t -= dt; _rejoin_try -= dt
		if rejoin_t <= 0:
			Lan.stop(); coop = ""; playing = false; paused = false
			_title_scene(); menu.show_title("Lost the connection to your partner.")
		elif _rejoin_try <= 0 and Lan.role == "":
			_rejoin_try = 2.5; Lan.join(Lan.last_ip)
		return
	if not playing or not Lan.is_live() or Time.get_ticks_msec() - Lan.last_heard < 4000: return
	if coop == "host" and not waiting:
		Lan.drop_partner(); _wait_partner()
	elif coop == "guest":
		Lan.stop(); _start_rejoin()

func _on_lan_lost(reason: String) -> void:
	if rejoin_t > 0: return   # a reconnect attempt failed: _net_watch tries again
	if coop == "guest" and playing and Lan.last_ip != "":
		_start_rejoin()
		return
	if coop == "host" and playing:   # the guest quit on purpose: keep cooking alone
		go_solo()
		return
	Lan.stop()
	coop = ""; playing = false; paused = false; partner_ready = false; i_am_ready = false
	_title_scene(); menu.show_title(reason)

func _on_packet(m: Array) -> void:
	match m[0]:
		"pick":
			partner_char = m[1]
			if menu.screen == "chars": menu.set_status(coop_status())
		"ready":
			partner_char = m[1]; partner_ready = true
			if m.size() > 2 and m[2] is Dictionary: partner_up = m[2]
			if menu.screen == "chars": menu.show_chars(coop)
		"start":
			menu.hide_all()
			game.spice = int(m[3]) if m.size() > 3 else 0
			game.new_run(m[1], 1, true, m[2] if m.size() > 2 else [])
			_spend_craft()
			playing = true; paused = false
		"recipes": if coop == "guest": menu.show_recipes(m[1], false)
		"stove": if coop == "guest": menu.show_stove(false)
		"stove_done":
			if coop == "guest" and menu.screen == "stove": menu.hide_all()
		"perks": if coop == "guest": menu.show_perks(m[1], false)
		"perk_done":
			if coop == "guest" and menu.screen == "perks": menu.hide_all()
		"recipe_done":
			if coop == "guest" and menu.screen == "recipe": menu.hide_all()
		"floor": game.guest_floor(m)
		"room": game.guest_room(m)
		"s": if coop == "guest": game.apply_snapshot(m[1])
		"in": if coop == "host": game.host_input(1, m)
		"a": if coop == "host": game.host_action(1, m[1])
		"mods": if coop == "guest": menu.show_mods(m[2], m[3], int(m[1]) == Lan.my_pid())
		"mod_done": if coop == "guest" and menu.screen == "mods": menu.hide_all()
		"mod_pick":
			if coop == "host" and game.state == "mod" and game.mod_for[0] != game.me.pid:
				menu.hide_all(); game.choose_mod(m[1]); Lan.send(["mod_done"])
		"pause":
			if coop == "host": _set_paused(m[1])
			else:
				paused = m[1]
				game.state = "pause" if paused else "play"
				if paused: menu.show_pause()
				else: menu.hide_all()
		"fx":
			if m[1] == "hurt":
				game.hurt_flash = 0.35; game.add_shake(9); Haptic.buzz(140 if m[2] else 70)
				if m.size() > 3 and game.me: game.me.vel += m[3]   # the knock: this phone moves my chef
			elif m[1] == "buzz": Haptic.buzz(m[2])
			elif m[1] == "p2": Snd.boss_phase2()
			elif m[1] == "toast": game.toast = {"title": m[2], "sub": m[3], "col": Color(m[4]), "t": 0.0, "dur": m[5]}
			elif m[1] == "ult":
				game.hitstop = 0.06
		"end":
			playing = false; game.state = "win" if m[1] else "over"
			game.stats = m[2]
			if m[1]: Snd.jingle("win")
			else: Snd.jingle("lose")
			var reward = Meta.settle(m[2], m[1])
			reward.missions = Meta.track_run(m[2], m[1], false)
			reward.achs = Meta.check_achievements(m[2], m[1], true)
			menu.show_end(m[1], m[2], false, reward)
		"bye":   # left on purpose: no reconnecting
			if coop == "guest":
				Lan.stop_soon(); playing = false
			_on_lan_lost("Your partner left the kitchen.")

# ------------------------------------------------------------------ this phone's controls
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var k: int = ev.physical_keycode
		if k == KEY_ESCAPE or k == KEY_P: toggle_pause()
		if not in_play(): return
		if k == KEY_SPACE or k == KEY_SHIFT: _act("dash")
		elif k == KEY_Q: _act("swap")
		elif k == KEY_E or k == KEY_F or k == KEY_ENTER or k == KEY_KP_ENTER: _act("use")
		elif k == KEY_R or k == KEY_X: _act("ult")
		elif k == KEY_G: _act("fin")
		elif k >= KEY_1 and k <= KEY_4: _act("item%d" % (k - KEY_1))
	elif ev is InputEventMouseButton and ev.pressed and in_play():
		if ev.button_index == MOUSE_BUTTON_RIGHT: _act("dash")
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN or ev.button_index == MOUSE_BUTTON_WHEEL_UP: _act("swap")

func _act(a: String) -> void:
	if coop == "guest":
		Lan.send(["a", a])
		if a == "dash": game.me.inp.dash = true   # dashes at once on this phone too
		return
	var p: Game.Player = game.me
	if a == "dash": p.inp.dash = true
	elif a == "swap": p.inp.swap = true
	elif a == "use": p.inp.use = true
	elif a == "ult": p.inp.ult = true
	elif a == "fin": p.inp.fin = true
	elif a.begins_with("wi"): p.inp.wi = int(a.substr(2))
	elif a.begins_with("item"): p.inp.item = int(a.substr(4))

func _process(dt: float) -> void:
	_net_watch(dt)
	if not testing: _watch_fps(dt)
	_bars_t -= dt
	if _bars_t <= 0: _bars_t = 1.0; _hide_bars()
	if playing and coop == "host" and Lan.is_live(): game.host_tick(dt)
	post.set_shader_parameter("hurt", game.hurt_flash * 2.0)
	post.set_shader_parameter("aberration", clampf(game.shake / 6.0, 0, 3) if Meta.shake_on else 0.0)
	var lamp: bool = game.me != null and game.carries(game.me, "lantern") and game.state == "play"   # Blackout Lantern: dark all round
	post.set_shader_parameter("dark", 1.0 if lamp else 0.0)
	if Meta.gfx_low: post_rect.visible = lamp   # its darkness is the weapon's curse, so Low keeps it
	if lamp:
		var vs: Vector2 = get_viewport().get_visible_rect().size
		var ct: Transform2D = game.get_viewport().get_canvas_transform()
		post.set_shader_parameter("dark_at", (ct * (game.me.pos + Vector2(0, -18))) / vs)
		post.set_shader_parameter("dark_r", D.WEAPONS.lantern.dark.r * ct.get_scale().y / vs.y)
	if not in_play() or game.me == null: return
	for a in hud.taps:
		if a == "pause": toggle_pause()
		else: _act(a)
	hud.taps.clear()
	var mv = Vector2.ZERO
	var aim = null
	var auto = false
	var fire = false
	if test_move != Vector2.ZERO or test_fire:
		mv = test_move; auto = true; fire = test_fire
	elif hud.touch:
		mv = hud.move_vec(); auto = true; fire = hud.fire_id >= 0
	else:
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): mv.x -= 1
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): mv.x += 1
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): mv.y -= 1
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): mv.y += 1
		if mv.length() > 1: mv = mv.normalized()
		aim = (game.get_global_mouse_position() - (game.me.pos + Vector2(0, -18))).angle()
		fire = (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not hud.over_slot(get_viewport().get_mouse_position())) or Input.is_physical_key_pressed(KEY_J)
	var p: Game.Player = game.me
	p.inp.move = mv; p.inp.aim = aim; p.inp.auto = auto; p.inp.fire = fire   # a guest steers its own chef too (game._steer)
	if coop == "guest":
		_in_t -= dt
		if _in_t <= 0: _in_t = 1.0 / 60.0; Lan.send(["in", mv, aim, auto, fire, p.pos, p.vel, p.warp], false)

# ------------------------------------------------------------------ automated checks (godot -- --test ...)
var test_move = Vector2.ZERO
var test_fire = false
var _bars_t = 0.0
var testing = false   # started with test arguments: no first-time cards in the way

## Test screenshots: the game renders in linear HDR (hdr_2d), so the viewport image is linear; encode it to sRGB
## like the screen does, or dark kitchens come out nearly black. shortcut: 8-bit linear bands the darkest shades.
func _grab() -> Image:
	var img = get_viewport().get_texture().get_image()
	if img == null: return Image.create(1, 1, false, Image.FORMAT_RGBA8)   # --headless: no picture, the test still runs
	if img.get_format() != Image.FORMAT_RGBA8: img.convert(Image.FORMAT_RGBA8); img.linear_to_srgb()
	return img

## Test: the middle of the list's cell nearest its centre (a finger lands on a cell, not in a gap).
func _mid_cell(sc: ScrollContainer) -> Vector2:
	var c0 = sc.get_global_rect().get_center()
	var cs: Array = sc.get_child(0).get_children()
	cs.sort_custom(func(a, b): return a.get_global_rect().get_center().distance_to(c0) < b.get_global_rect().get_center().distance_to(c0))
	return cs[0].get_global_rect().get_center()

## Test: one finger presses at `at`, slides dy pixels in small steps, lifts (the touch events a phone sends).
func _swipe(at: Vector2, dy: float) -> void:
	var xf = get_tree().root.get_final_transform()   # events come in window pixels; --headless has another window size
	var t = InputEventScreenTouch.new(); t.index = 0; t.pressed = true; t.position = xf * at
	Input.parse_input_event(t)
	for i in 10:
		await get_tree().process_frame
		var d = InputEventScreenDrag.new(); d.index = 0; d.relative = xf.basis_xform(Vector2(0, dy / 10)); d.position = xf * (at + Vector2(0, dy * (i + 1) / 10))
		Input.parse_input_event(d)
	await get_tree().process_frame
	var u = InputEventScreenTouch.new(); u.index = 0; u.pressed = false; u.position = xf * (at + Vector2(0, dy))
	Input.parse_input_event(u)
	await _wait(0.3)

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

## A test launch (it has user args) clears the run it saved, so this laptop's real Continue isn't touched.
func _exit_tree() -> void:
	if OS.get_cmdline_user_args().size() > 0: Meta.clear_run()

func _test_hook(args: Array) -> void:
	await get_tree().create_timer(0.6).timeout
	if "--host-test" in args:
		var out: String = args[args.find("--host-test") + 1]
		Lan.bind_ip = "127.0.0.1"; coop_host()
		if "--lag" in args: Lan.fake_lag = float(args[args.find("--lag") + 1]) / 1000.0
		for i in 200:
			if partner_ready: break
			await _wait(0.1)
		print("HOST partner_ready=", partner_ready, " partner=", partner_char)
		_start_run()
		if "--weapon" in args:
			for pl in game.players:
				pl.weapons = [args[args.find("--weapon") + 1]]; pl.wi = 0
		await _wait(2.0)
		for r in game.rooms:
			if r.type == "combat": game.trans = {"t": 0.0, "dur": 0.4, "did": false, "mid": game.enter_room.bind(r, "")}; break
		await _wait(1.0)
		if "--busy" in args:   # a crowded fight, to size the snapshots
			var kinds = D.ENEMY.keys()
			for i in 24: game.spawn_enemy(kinds[i % kinds.size()], game.me.pos + Vector2(-300 + (i % 8) * 85, -220 + int(i / 8) * 200), i % 6 == 0)
		game._spread_team(Vector2(1, 0))   # the host places the guest: its phone must jump there
		print("HOST placed guest at ", game.players[1].pos if game.players.size() > 1 else "-")
		await _wait(2.5)
		var p2 = game.players[1] if game.players.size() > 1 else null
		print("HOST snap_max=", Lan.max_sent, " bytes")
		print("HOST players=", game.players.size(), " enemies=", game.enemies.size(), " room=", game.room.type, " guest_pos=", p2.pos if p2 else "-", " guest_bullets=", game.pbul.filter(func(b): return b.owner == p2).size())
		_grab().save_png(out)
		if "--drop" in args:   # the guest's line goes dead mid-run: wait for it, take it back in
			game.me.pos = Vector2(2.5 * D.TILE, (D.CY + 0.5) * D.TILE); game.snap_camera()
			await _wait(0.3)
			_grab().save_png(out.get_basename() + "_arrow.png")
			for i in 200:
				if waiting: break
				await _wait(0.1)
			print("HOST waiting=", waiting, " screen=", menu.screen)
			_grab().save_png(out.get_basename() + "_wait.png")
			for i in 300:
				if not waiting: break
				await _wait(0.1)
			await _wait(1.5)
			print("HOST resumed=", not waiting and not paused, " live=", Lan.is_live(), " players=", game.players.size(), " state=", game.state)
			await _wait(4.0)
		await _wait(1.0)
		Lan.stop(); get_tree().quit()
	if "--join-test" in args:
		var out: String = args[args.find("--join-test") + 1]
		await _wait(1.0)
		coop = "guest"; Lan.bind_ip = "127.0.0.1"; coop_connect("127.0.0.1")
		if "--lag" in args: Lan.fake_lag = float(args[args.find("--lag") + 1]) / 1000.0
		for i in 100:
			if menu.screen == "chars": break
			await _wait(0.1)
		print("GUEST connected=", Lan.is_live(), " screen=", menu.screen)
		my_char = "rosa"; start_pressed()
		for i in 100:
			if playing: break
			await _wait(0.1)
		await _wait(2.6)
		var p0: Vector2 = game.me.pos
		test_move = Vector2(1, 0)
		var frames = 0
		while game.me.pos.distance_to(p0) < 1.0 and frames < 120:
			await get_tree().process_frame
			frames += 1
		print("GUEST response_frames=", frames)
		await _wait(0.4)
		_act("dash")
		await get_tree().process_frame
		await get_tree().process_frame
		print("GUEST dash_now=", game.me.dash_t > 0 or game.me.dash_cd > 0)
		await _wait(1.2)
		test_move = Vector2(0, 0.01); test_fire = true
		await _wait(2.0)
		print("GUEST warp=", game.me.warp, " sync_err=", snappedf(game.me.pos.distance_to(game.me.target), 0.1))
		print("GUEST playing=", playing, " got_snap=", game.got_snap, " players=", game.players.size(), " me=", game.me.ch if game.me else "-", " me_pos=", game.me.pos if game.me else "-", " enemies=", game.enemies.size(), " room=", game.room.type if game.room else "-", " bullets=", game.pbul.size())
		_grab().save_png(out)
		if "--drop" in args:   # the hotspot dies for a moment: nothing in or out, no goodbye
			Lan.mute = true
			for i in 150:
				if rejoin_t > 0: break
				await _wait(0.1)
			print("GUEST noticed=", rejoin_t > 0, " screen=", menu.screen)
			_grab().save_png(out.get_basename() + "_rejoin.png")
			Lan.mute = false
			for i in 300:
				if playing and not paused and game.got_snap and Lan.is_live() and game.state == "play": break
				await _wait(0.1)
			await _wait(1.0)
			var q0: Vector2 = game.me.pos
			test_move = Vector2(-1, 0)
			await _wait(0.5)
			test_move = Vector2.ZERO
			print("GUEST rejoined=", Lan.is_live(), " playing=", playing, " paused=", paused, " players=", game.players.size(), " me=", game.me.ch, " moved=", game.me.pos.distance_to(q0) > 20)
		await _wait(1.5)
		get_tree().quit()
	if "--demo" in args:   # scripted walk/shoot/dash/hit for recording the puppets (pair with --write-movie)
		_start_run()
		for r in game.rooms:
			if r.type == "combat": game.enter_room(r, ""); game.lock_room(); break
		await get_tree().create_timer(0.2).timeout
		for e in game.enemies: e.dead = true
		game.enemies.clear()
		var c: Vector2 = game.me.pos
		var kinds = ["tomato", "burger", "mouse", "broccoli", "jalapeno", "bubbly"]
		for i in kinds.size(): game.spawn_enemy(kinds[i], c + Vector2(-250 + (i % 3) * 250, -230 + int(i / 3) * 420), i == 1)
		game.demo_zoom = 2.0; game.banner = null
		await get_tree().create_timer(1.0).timeout
		var steps = [[Vector2(1, 0), false, 1.2], [Vector2(-1, 0), false, 1.2], [Vector2(0, 0.01), true, 1.3], [Vector2(1, 0.3), true, 0.5], [Vector2(0, -1), true, 0.6], [Vector2(0, 0.01), true, 1.4]]
		for s in steps:
			test_move = s[0]; test_fire = s[1]
			if s == steps[3]: game.me.inp.dash = true
			if s == steps[5]: game.hurt_player(game.me, 1, game.me.pos + Vector2(40, 0))
			await get_tree().create_timer(s[2]).timeout
		get_tree().quit()
	if "--menu" in args:   # screenshot one menu screen: --menu daily --shot out.png [--with-run: a saved run waits, so the title offers CONTINUE]
		if "--with-run" in args:
			Meta.tutorial_done = true; _start_run(); await _wait(1.0); game.save_run(); leave_to_title(); await _wait(0.3)
		menu.call("show_" + args[args.find("--menu") + 1])
		await get_tree().create_timer(1.2).timeout
		_grab().save_png(args[args.find("--shot") + 1])
		get_tree().quit()
		return
	if "--progress" in args:   # step through floors: 2 normal (exit room) then a boss floor, then the next kitchen
		_start_run()
		var seen = []
		for i in 7:
			seen.append("%s:%s" % [D.floor_name(game.abs_floor() + 1), "boss" if game.rooms.any(func(r): return r.type == "boss") else ("exit" if game.rooms.any(func(r): return r.type == "exit") else "?")])
			game.next_floor()
			await get_tree().create_timer(1.3).timeout
		var want = ["1-1:exit", "1-2:exit", "1-3:boss", "2-1:exit", "2-2:exit", "2-3:boss", "3-1:exit"]
		var bad = [] if seen == want else ["floors go %s" % [seen]]
		var mr = RandomNumberGenerator.new(); mr.seed = 7
		for f in 5:
			for k in 80:   # the exit/boss at least D.EXIT_DIST rooms in, only fights next to the start, a shop and a treasure room
				var rs: Array = World.make_floor(f, mr, k % 2 == 0)
				var st0: World.Room = rs[0]
				var dist = {st0: 0}
				var q = [st0]
				while q.size():
					var r0: World.Room = q.pop_front()
					for dd in r0.doors:
						if not dist.has(r0.doors[dd]): dist[r0.doors[dd]] = dist[r0] + 1; q.append(r0.doors[dd])
				var goal = rs.filter(func(r): return r.type in ["exit", "boss"])
				if goal.size() != 1 or dist[goal[0]] < D.EXIT_DIST: bad.append("kitchen %d: exit %s rooms in" % [f + 1, goal.map(func(r): return dist[r])])
				if st0.doors.size() != 1: bad.append("kitchen %d: %d ways out of the start" % [f + 1, st0.doors.size()])
				for dd in st0.doors:
					if st0.doors[dd].type != "combat": bad.append("kitchen %d: a %s next to the start" % [f + 1, st0.doors[dd].type])
				for ty in ["shop", "treasure"]:
					if not rs.any(func(r): return r.type == ty): bad.append("kitchen %d: no %s" % [f + 1, ty])
		var fight = game.rooms.filter(func(r): return r.type == "combat")[0]
		game.enter_room(fight, ""); game.lock_room()
		var total = 0
		while game.room.wave < game.room.waves:
			game.spawn_wave(); total += game.enemies.size(); game.enemies.clear()
		if total < D.ROOM_VEGGIES or game.room.waves < 2: bad.append("a fight had %d veggies in %d waves" % [total, game.room.waves])
		print("PROGRESS ", seen, " theme=", game.theme.key, " fight=", total, "/", game.room.waves, " bad=", bad.slice(0, 6))
		get_tree().quit()
		return
	if "--dailytest" in args:   # daily challenge: same floors, every twist applied, rewards and missions settle
		var info = Meta.daily_info()
		var tiles = []
		for k in 2:
			game.new_run([my_char], 0, false, [{}], info)
			game.start_floor(1)
			tiles.append(hash(game.rooms.map(func(r): return r.tiles)))
		print("DAILY mod=", info.mod.id, " same_floors=", tiles[0] == tiles[1])
		for m in D.DAILY_MODS:
			game.new_run([my_char], 0, false, [{}], {"seed": info.seed, "mod": m})
			var e = game.spawn_enemy("tomato", game.me.pos + Vector2(200, 0))
			print("  ", m.id, " hp=", game.me.hp, "/", game.me.max_hp, " tips=", game.stats.coins, " weapons=", game.me.weapons, " dmg=", game.me.dmg_mul, " tomato_hp=", e.hp, " speed=", e.speed, " shop_heal=", game.make_shop_stock(0)[0].price)
		var stars0 = Meta.stars
		daily_run = true; _start_run()
		game.stats.kills = 70; game.stats.by = {"tomato": 30, "mouse": 5}; game.stats.bosses = 1; game.stats.tips_earned = 90; game.stats.dashes = 45
		game.game_over()
		await get_tree().create_timer(2.5).timeout
		print("DAILY end daily=", Meta.daily, " stars ", stars0, "->", Meta.stars)
		for mm in Meta.missions.daily + Meta.missions.weekly: print("  mission ", mm)
		var shot: String = args[args.find("--dailytest") + 1]
		_grab().save_png(shot)
		var sent = int(Cloud.last_sent.get(Cloud.BOARD_DAILY, -1))
		menu.show_daily()
		await get_tree().create_timer(0.6).timeout
		_grab().save_png(shot.get_basename() + "_menu.png")
		print("DAILY board sent=", sent, " best=", Meta.daily.best, " bad=", [] if sent == int(Meta.daily.best) and sent > 0 else ["score not sent"])
		get_tree().quit()
		return
	if "--perf" in args:   # 30 veggies on screen: how long drawing them takes (smoothed), for puppet regressions
		_start_run()
		game.start_floor(3)
		await get_tree().create_timer(0.3).timeout
		for r in game.rooms:
			if r.type == "combat": game.enter_room(r, ""); game.lock_room(); break
		await get_tree().create_timer(0.2).timeout
		game.me.hp = 999
		var types = D.ENEMY.keys()
		for i in 30: game.spawn_enemy(types[i % types.size()], game.me.pos + Vector2(-300 + (i % 10) * 65, -200 + int(i / 10) * 70), i % 5 == 0)
		await get_tree().create_timer(4.0).timeout
		print("PERF enemies=", game.enemies.size(), " draw_ms=", snappedf(game.ent_view.draw_us / 1000.0, 0.01), " fps=", Engine.get_frames_per_second())
		# what each effect costs: the same crowd with one thing off at a time (run it with --gpu-index for the weak GPU)
		var g = game
		var vp = get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(vp, true)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
		var lights = [g.me_light, g.boss_light] + g.flash_lights + g.grate_lights
		var cfg = {"high": func(): pass, "no glow": func(): env_e.glow_enabled = false, "no shader": func(): post_rect.visible = false,
			"no shadows": func(): g.me_light.shadow_enabled = false, "no lights": func(): lights.map(func(l): l.enabled = false),
			"no hud": func(): hud.visible = false, "low": func(): Meta.gfx_low = true; apply_gfx(),
			"low, full res": func(): Meta.gfx_low = true; apply_gfx(); get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS}
		for id in cfg:
			Meta.gfx_low = false; apply_gfx(); hud.visible = true
			for l in lights: l.enabled = true
			cfg[id].call()
			await _wait(0.5)
			var n = 0; var gpu = 0.0; var cpu = 0.0; var proc = 0.0; var t0 = Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < 1500:
				await get_tree().process_frame
				g.me.hp = 999; n += 1
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp); cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
				proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			print("PERF %-15s gpu %.2f ms  render cpu %.2f  scripts %.2f  frame %.2f  draws %d  veggies %d" % [id, gpu / n, cpu / n, proc / n, 1500.0 / n, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), g.enemies.size()])
		get_tree().quit()
	if "--challengetest" in args:   # challenge rooms: found on some floors; ring, win (chest) or lose; Knife Fight turns guns off; <dir> gets shots
		var out: String = args[args.find("--challengetest") + 1]
		var bad = []
		Meta.tutorial_done = true; my_char = "gusto"
		_start_run()
		await _wait(0.3)
		var g = game
		var found = 0
		var cr = null
		for n in 12:
			g.start_floor(n / 5, n % 5)
			for r in g.rooms:
				if r.type == "challenge" and r.challenge != null:
					found += 1; cr = r
		if cr == null: bad.append("no challenge room in 12 floors")
		else:
			cr.cleared = true; g.enter_room(cr, "")
			await _wait(0.3)
			var ch = g.room.challenge
			g.me.pos = Vector2(ch.x, ch.y + 40); g.me.hp = 99; g.me.max_hp = 99
			await _wait(2.6)
			if g.me.act == null or g.me.act.kind != "challenge": bad.append("no RING prompt by the bell")
			_grab().save_png(out + "/bell.png")
			ch.kind = "speed"
			g.start_challenge()
			if ch.state != "running" or not g.room.locked: bad.append("speed did not start")
			for i in 40:
				for e in g.enemies.duplicate(): g.kill_enemy(e)
				if ch.state != "running": break
				ch.spawn = 0.0
				await get_tree().process_frame
			await _wait(1.2)
			_grab().save_png(out + "/won.png")
			if ch.state != "offer" or g.room.locked: bad.append("speed win: %s locked %s" % [ch.state, g.room.locked])
			# double or nothing: the bell again, a harder round; won, the prize twice (Rush Order: tips)
			g.room.pickups.clear()
			g._do_interact(g.me, {"kind": "double"})
			if ch.state != "running" or ch.goal != int(ceil(D.CHALLENGES.speed.goal * D.DOUBLE.goal)): bad.append("double: %s goal %s" % [ch.state, ch.get("goal")])
			for i in 60:
				for e in g.enemies.duplicate(): g.kill_enemy(e)
				if ch.state != "running": break
				ch.spawn = 0.0
				await get_tree().process_frame
			var tips = g.room.pickups.filter(func(q): return q.type == "coin").size()
			if ch.state != "won" or tips < D.PRIZE_COINS * 2: bad.append("double win: %s, %d tips" % [ch.state, tips])
			ch.state = "offer"; ch.double = false
			g._do_interact(g.me, {"kind": "double"})
			ch.t = 0.05
			await _wait(0.3)
			if ch.state != "lost": bad.append("double loss: %s" % ch.state)
			ch.state = "ready"; ch.double = false; ch.kind = "survive"; g.room.chest = null
			g.start_challenge()
			await _wait(1.5)
			_grab().save_png(out + "/running.png")
			g.me.iframes = 0.0; g.me.dash_t = 0.0
			g.hurt_player(g.me, 1, g.me.pos + Vector2(30, 0))
			if ch.state != "lost" or g.room.chest != null: bad.append("survive hit did not fail: %s" % ch.state)
			ch.state = "ready"
			g.start_challenge()
			ch.t = 0.05
			await _wait(0.3)
			if ch.state != "offer": bad.append("survive clock did not win: %s" % ch.state)
			g._do_interact(g.me, {"kind": "prize"})
			if ch.state != "won" or g.room.chest == null: bad.append("survive prize: %s chest %s" % [ch.state, g.room.chest != null])
			ch.state = "ready"; ch.kind = "knife"; g.room.chest = null
			g.me.energy = 200.0; g.pbul.clear()
			g.start_challenge()
			test_fire = true
			await _wait(1.0)
			test_fire = false
			if g.pbul.size() > 0: bad.append("a gun fired in Knife Fight (%d shots)" % g.pbul.size())
			ch.t = 0.05
			await _wait(0.3)
			if ch.state != "lost": bad.append("knife clock: %s" % ch.state)
			var again = func(kind: String):
				ch.state = "ready"; ch.double = false; ch.kind = kind; g.room.chest = null; g.room.pickups.clear()
				g.me.pos = Vector2(ch.x, ch.y + 40); g.me.iframes = 0.0; g.me.dash_t = 0.0
				g.start_challenge()
			# Hot Floor: flames burst under the chef; one burn fails it
			again.call("hot")
			await _wait(1.3)
			_grab().save_png(out + "/hot.png")
			if g.vents.is_empty() and g.hazards.is_empty(): bad.append("hot floor: no flames")
			await _wait(2.5)
			if ch.state != "lost": bad.append("hot floor: standing in the fire didn't fail it (%s)" % ch.state)
			# Guard the Pot: the veggies go for it; lost if it breaks, won on the clock (prize: pick a perk, then stay)
			again.call("pot")
			await _wait(1.5)
			_grab().save_png(out + "/pot.png")
			var pot = g.turrets.filter(func(q): return q.get("pot", false))
			if pot.size() != 1: bad.append("no soup pot")
			else:
				pot[0].t = 0.0
				await _wait(0.2)
				if ch.state != "lost": bad.append("broken pot: %s" % ch.state)
			again.call("pot")
			ch.t = 0.05
			await _wait(0.3)
			g._do_interact(g.me, {"kind": "prize"})
			var fl0 = [g.fi, g.floor_n]
			if g.state != "perk" or g.perk_opts.size() == 0: bad.append("pot prize: no perk choice (%s)" % g.state)
			else:
				pick_perk(g.perk_opts[0])
				await _wait(0.3)
				if g.state != "play" or [g.fi, g.floor_n] != fl0 or g.trans != null: bad.append("the perk prize moved the chef on: %s %s" % [g.state, [g.fi, g.floor_n]])
			# Golden Veggie: it runs away; catch it
			again.call("golden")
			var gold = g.enemies.filter(func(e): return e.gold)
			if gold.size() != 1: bad.append("golden: %d gold veggies" % gold.size())
			else:
				var d0: float = gold[0].pos.distance_to(g.me.pos)
				g.me.pos = gold[0].pos + Vector2(-90, 0)
				d0 = gold[0].pos.distance_to(g.me.pos)
				await _wait(0.8)
				_grab().save_png(out + "/golden.png")
				if gold[0].pos.distance_to(g.me.pos) <= d0: bad.append("the golden veggie didn't run")
				g.kill_enemy(gold[0])
				await _wait(0.2)
				if ch.state != "offer": bad.append("caught golden: %s" % ch.state)
			# Combo King: the chain decides
			again.call("combo")
			g.combo = D.CHALLENGES.combo.goal; g.combo_t = 5.0
			await _wait(0.2)
			if ch.state != "offer": bad.append("combo: %s" % ch.state)
			g._do_interact(g.me, {"kind": "prize"})
			if g.me.hp != g.me.max_hp: bad.append("combo prize didn't heal")
			# Short on Ammo: every shot counts; spent, the gun clicks and the clock runs short
			again.call("ammo")
			g.me.energy = 200.0
			g.me.fire_cd = 0.0; g.fire_weapon(g.me)
			if ch.spent < 1.0: bad.append("ammo: a shot cost %.2f" % ch.spent)
			ch.spent = D.CHALLENGES.ammo.energy - 0.5
			g.me.fire_cd = 0.0; g.fire_weapon(g.me)
			if ch.t > 2.6: bad.append("ammo: the last shot left %.1f s" % ch.t)
			g.pbul.clear()
			test_fire = true
			await _wait(0.5)
			test_fire = false
			if g.pbul.size() > 0: bad.append("a gun fired with no ammo left")
			await _wait(2.5)
			if ch.state != "lost": bad.append("ammo spent: %s" % ch.state)
			# Elite Duel: two elites, nothing else; both chopped wins it
			again.call("elite")
			await _wait(0.5)
			_grab().save_png(out + "/elite.png")
			if g.enemies.size() != D.CHALLENGES.elite.goal or not g.enemies.all(func(e): return e.elite): bad.append("elite duel: %d veggies" % g.enemies.size())
			for e in g.enemies.duplicate(): g.kill_enemy(e)
			await _wait(D.ELITE_BOOM.warn + 0.3)   # Volatile elites ring first
			if ch.state != "offer": bad.append("elite duel: %s" % ch.state)
			g.me.pos = Vector2(ch.x, ch.y + 80)
			await _wait(0.5)
			_grab().save_png(out + "/offer.png")
			if g.me.act == null or g.me.act.kind != "prize": bad.append("no TAKE PRIZE by the gift")
		print("CHALLENGE bad=", bad, " rooms in 12 floors=", found)
		get_tree().quit()
		return
	if "--perktest" in args:   # perks: the screen opens after floor 2, caps hold, and each perk does what it says; <dir> gets shots
		var out: String = args[args.find("--perktest") + 1]
		var bad = []
		Meta.tutorial_done = true; my_char = "gusto"
		_start_run()
		await _wait(0.4)
		var g = game
		var r3 = g.roll_perks(3)
		if r3.size() != 3 or r3[0] == r3[1] or r3[1] == r3[2] or r3[0] == r3[2]: bad.append("roll %s" % [r3])
		var perk_at = []   # 6 a run: every floor but a boss's (the last boss ends the run, no hatch)
		for f in D.SLOT_AREAS.size() * D.FLOORS_PER_KITCHEN - 1:
			g.fi = f / D.FLOORS_PER_KITCHEN; g.floor_n = f % D.FLOORS_PER_KITCHEN
			if g.perk_floor(): perk_at.append(f + 1)
		if perk_at != [1, 2, 4, 5, 7, 8]: bad.append("perks after floors %s" % [perk_at])
		g.start_floor(0, 2)   # a boss's floor: no perk on the way out (its chest and dish instead)
		await _wait(0.4)
		g.room.hatch = {"x": g.me.pos.x, "y": g.me.pos.y, "t": 1.0, "used": false}
		g.me.inp.use = true
		await _wait(0.3)
		if g.state == "perk": bad.append("a perk after a boss floor")
		await _wait(1.5)
		g.start_floor(0, 1)
		await _wait(0.4)
		g.room.hatch = {"x": g.me.pos.x, "y": g.me.pos.y, "t": 1.0, "used": false}
		await _wait(0.1)
		if g.state != "play": bad.append("the hatch opened the perks before the use button")
		g.me.inp.use = true   # the exit hatch waits for the use button
		await _wait(0.3)
		if g.state != "perk" or menu.screen != "perks": bad.append("no perk screen after floor 2: %s %s" % [g.state, menu.screen])
		await _wait(1.2)
		_grab().save_png(out + "/perks.png")
		var tested = ["holster", "knives", "hands", "apron", "battery", "shoes", "coupon", "greedy", "saver"]
		var first = "lunch"   # an offer the checks below don't measure: every buff can only be taken once
		for o in g.perk_opts:
			if not tested.has(o): first = o; break
		pick_perk(first)
		await _wait(0.2)
		if g.state != "play" or g.trans == null or g.perk(first) != 1: bad.append("picking %s did not stick or go down" % first)
		await _wait(1.5)
		if g.floor_n != 2: bad.append("now on floor_n %d" % g.floor_n)
		var p = g.me
		var e0 = {"slots": g.max_weapons(p), "dmg": p.dmg_mul, "rate": p.rate_mul, "hp": p.max_hp, "en": p.max_energy, "spd": p.speed,
			"heal": g.make_shop_stock(0)[0].price, "hps": g.hp_scale(), "cost": g.shot_cost("meteor")}
		for id in tested: g.take_perk(id)
		if g.max_weapons(p) != e0.slots + 1: bad.append("holster: %d slots" % g.max_weapons(p))
		if p.dmg_mul <= e0.dmg or p.rate_mul <= e0.rate or p.speed <= e0.spd: bad.append("knives/hands/shoes")
		if p.max_hp != e0.hp + 2 or p.max_energy != e0.en + 50.0: bad.append("apron/battery: hp %d energy %s" % [p.max_hp, p.max_energy])
		if g.make_shop_stock(0)[0].price >= e0.heal: bad.append("coupon: heal %d" % g.make_shop_stock(0)[0].price)
		if g.hp_scale() <= e0.hps or g.shot_cost("meteor") >= e0.cost: bad.append("greedy/saver")
		g.take_perk("vip")
		if not g.make_shop_stock(0).any(func(it): return it.price == 0): bad.append("vip: nothing free")
		for i in 150:
			var r = g.roll_perks(3)
			if r.has("holster") or r.has("vip"): bad.append("a capped perk came back: %s" % [r]); break
		var w0: String = p.weapons[0]
		var l0 = int(p.wlv.get(w0, 0))
		g.take_perk("sharpen"); g.auto_mods()
		if int(p.wlv.get(w0, 0)) != mini(D.WEAPON_MAX_LV, l0 + 1): bad.append("sharpen")
		p.ult = 0.0; p.ult_t = 0.0; g.add_ult(p, 10.0)
		var u1: float = p.ult
		g.take_perk("charge"); p.ult = 0.0; g.add_ult(p, 10.0)
		if p.ult < u1 * 1.2: bad.append("charge: %s vs %s" % [p.ult, u1])
		g.take_perk("mitts"); g.take_perk("second")
		g.lock_room()
		p.iframes = 0.0; p.dash_t = 0.0; p.hp = 4
		g.hurt_player(p, 1, p.pos + Vector2(30, 0))
		if p.hp != 4: bad.append("mitts did not block (hp %d)" % p.hp)
		p.iframes = 0.0; p.hp = 1
		g.hurt_player(p, 1, p.pos + Vector2(30, 0))
		if p.hp != 2 or not p.second_used or g.state != "play": bad.append("second chance: hp %d state %s" % [p.hp, g.state])
		g.room.locked = false
		_set_paused(true)
		await _wait(0.6)
		# every perk has its own picture, and the pause screen shows the ones taken; a tap reads it out
		var icons = D.PERKS.keys().map(func(id): return D.PERKS[id].icon)
		for id in D.PERKS:
			if D.PERKS[id].icon != "perk_" + id or not Art.px_raw.has(D.PERKS[id].icon) or icons.count(D.PERKS[id].icon) != 1: bad.append("%s has no picture of its own" % id)
		var pbs = menu.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("perk"))
		if pbs.size() != g.stats.perks.size(): bad.append("pause shows %d perks of %d" % [pbs.size(), g.stats.perks.size()])
		var mb = pbs.filter(func(b): return b.get_meta("perk") == "mitts")
		if mb.is_empty(): bad.append("no Oven Mitts on the pause screen")
		else:
			mb[0].pressed.emit()
			if menu.find_children("*", "Label", true, false).filter(func(l): return D.PERKS.mitts.desc in l.text).is_empty(): bad.append("tapping a perk did not say what it does")
		await _wait(0.2)
		_grab().save_png(out + "/pause.png")
		print("PERK bad=", bad, " offered=", r3, " first=", first)
		get_tree().quit()
		return
	if "--pietest" in args:   # Heart Pie: in about 30% of shops, pricier after each one, none after 3 a run
		var bad = []
		Meta.tutorial_done = true
		_start_run()
		await _wait(0.3)
		var g = game
		var offers = 0
		for i in 300:
			if g.make_shop_stock(0)[1].id == "heart": offers += 1
		if offers < 60 or offers > 120: bad.append("offered in %d of 300 shops" % offers)
		var prices = []
		for n in 3:
			var it = {}
			while it.is_empty() or it.id != "heart": it = g.make_shop_stock(0)[1]
			prices.append(it.price)
			g.stats.coins = 999; g.me.max_hp = 6
			g.buy_item(g.me, it)
			if g.me.max_hp != 8: bad.append("pie %d gave max_hp %d" % [n, g.me.max_hp])
		if not (prices[0] < prices[1] and prices[1] < prices[2]): bad.append("prices %s" % [prices])
		for i in 200:
			if g.make_shop_stock(0)[1].id == "heart": bad.append("a 4th pie on sale"); break
		print("PIE bad=", bad, " prices=", prices, " offers=", offers)
		get_tree().quit()
		return
	if "--chefpic" in args:   # one chef, big, on white, empty-handed: a reference for AI redraws
		var out: String = args[args.find("--chefpic") + 1]
		var id: String = args[args.find("--chefpic") + 2]
		menu.hide_all()
		var bg = ColorRect.new(); bg.color = Color.WHITE; bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); menu.add_child(bg)
		var holder = Control.new(); holder.position = Vector2(480, 500); holder.scale = Vector2(5.2, 5.2); menu.add_child(holder)
		var pl = Game.Player.new(); pl.ch = id; pl.facing = 1; pl.aim = 1.1; pl.weapons = ["ketchup"]
		holder.draw.connect(func(): Puppet.chef_draw(holder, {"blink": 1.0}, pl, 0.0, Color.WHITE, func(_b, _behind): pass))
		holder.queue_redraw()
		await _wait(0.5)
		_grab().save_png(out)
		get_tree().quit()
		return
	if "--chefanim" in args:   # frames of one chef walking, aiming round, taking a hit and dashing (for a GIF)
		var out: String = args[args.find("--chefanim") + 1]
		var id: String = args[args.find("--chefanim") + 2]
		menu.hide_all()
		var bg = ColorRect.new(); bg.color = Color("#e9dfcf"); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); menu.add_child(bg)
		var holder = Control.new(); holder.position = Vector2(480, 330); holder.scale = Vector2(3.2, 3.2); menu.add_child(holder)
		holder.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var pl = Game.Player.new(); pl.ch = id; pl.facing = 1; pl.aim = 0.0; pl.weapons = [D.CHARS[id].weapon]
		var rig = {}
		var tt = [0.0]
		holder.draw.connect(func():
			Puppet.chef_draw(holder, rig, pl, tt[0], Color.WHITE, func(b, _behind): Art.draw(holder, "weapon_" + pl.weapons[0], pl.pos + Puppet.grip(pl, b), 0, false, pl.aim, Vector2(1, -1 if cos(pl.aim) < 0 else 1))))
		for i in 90:
			var dt = 1.0 / 30.0
			tt[0] += dt
			var walking = i < 50 or i >= 70
			rig["last"] = pl.pos - Vector2(230.0 * dt * (1.0 if i < 50 else -1.0) if walking else 0.0, 0)   # walk on the spot: the rig reads speed from this
			pl.facing = 1 if i < 50 or (i >= 50 and i < 70) else -1
			pl.aim = sin(i * 0.12) * 0.9 if pl.facing == 1 else PI + sin(i * 0.12) * 0.9
			pl.muzzle_t = 0.08 if i % 8 == 0 else 0.0
			pl.recoil = 3.0 if i % 8 == 0 else maxf(0.0, pl.recoil - 0.6)
			if i == 58: pl.iframes = 1.0
			pl.iframes = maxf(0.0, pl.iframes - dt)
			pl.dash_t = 0.17 if i >= 80 and i < 85 else 0.0
			Puppet.chef_update(rig, pl, game, dt)
			holder.queue_redraw()
			await get_tree().process_frame
			await get_tree().process_frame
			_grab().save_png(out + "/f%03d.png" % i)
		get_tree().quit()
		return
	if "--chefzoo" in args:   # all chefs big (top) and at game size (bottom), for art checks
		var out: String = args[args.find("--chefzoo") + 1]
		menu.hide_all()
		var bg = ColorRect.new(); bg.color = Color("#d9cfc0"); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); menu.add_child(bg)
		var v = VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.alignment = BoxContainer.ALIGNMENT_CENTER; menu.add_child(v)
		for row in [[1.7, Vector2(185, 200), 0, 5], [1.7, Vector2(185, 200), 5, 10], [1.0, Vector2(92, 110), 0, 10]]:
			var h = HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h)
			for id in D.CHAR_ORDER.slice(row[2], row[3]): h.add_child(menu._chef_pic(id, "classic", row[1], row[0]))
		await _wait(0.6)
		_grab().save_png(out)
		get_tree().quit()
		return
	if "--storytest" in args:   # chef stories: every mission key counts, a won mission opens a chapter, 3 chapters free a locked chef
		var out: String = args[args.find("--storytest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.tutorial_done = true; Meta.story = {}; Meta.unlocked.erase("coco"); Meta.spice_max = 0; Meta.spice = 0
		var wins0 = int(Meta.best.wins)
		menu.show_unlock("coco", "")
		await _wait(0.8)
		_grab().save_png(out + "/unlock.png")
		menu.show_story("coco")
		await _wait(0.8)
		_grab().save_png(out + "/story.png")
		# each chef's mission key, fed by the thing it counts
		for ch in D.CHAR_ORDER:
			start_story(ch, 0)
			await _wait(0.3)
			var g = game
			var p = g.me
			p.hp = 99; p.max_hp = 99
			if p.ch != ch or g.story.get("key", "") != D.STORIES[ch].key or g.autosave: bad.append("%s run setup %s" % [ch, g.story]); continue
			var e = _test_veg(p.pos + Vector2(60, 0))
			e.hp = 1.0
			match ch:
				"gusto": e.pos = p.pos + Vector2(80, 0); Ults.pan_slam(g, p)
				"rosa": p.ult_kind = "sugar"; p.ult_t = 3.0; g.damage_enemy(e, 5.0, Vector2.ZERO, false, p)
				"brutus":
					var eb = _test_shot("ketchup"); eb.pos = Ults.cleaver_pos(g, p, 0); g.ebul.append(eb)
					p.ult_kind = "cleavers"; Ults._cleaver_tick(g, p, 0.016)
				"yuki": e.pos = p.pos + Vector2(0, 2); p.dash_hit = {}; g._yuki_dash_cut(p)
				"nonna": var mb = _test_shot("ketchup"); mb.key = "meatball"; g._bullet_hit(mb, e, false)
				"coco": e.glaze_t = 2.0; g.damage_enemy(e, 5.0, Vector2.ZERO, false, p)
				"mei": var bb = _test_shot("ketchup"); bb.banked = true; g._bullet_hit(bb, e, false)
				"tex": e.burn_t = 2.0; g.damage_enemy(e, 5.0, Vector2.ZERO, false, p)
				"fizz": e.frost_t = 2.0; g.damage_enemy(e, 5.0, Vector2.ZERO, false, p)
				"pip": g.room.pickups.append(g._pickup("coin", "", p.pos + Vector2(0, 4), 0.0, Vector2.ZERO, 0.0)); await _wait(0.8)
			if int(g.story.n) < 1: bad.append("%s mission (%s) did not count" % [ch, g.story.key])
			var plain = _test_veg(p.pos + Vector2(-200, 0)); plain.hp = 1.0
			var n0 = int(g.story.n)
			g.damage_enemy(plain, 5.0, Vector2.ZERO, false, p)
			if ch != "rosa" and int(g.story.n) != n0: bad.append("%s counted a plain kill" % ch)
			if ch == "brutus": await _wait(0.3); _grab().save_png(out + "/hud.png")
		# Coco's story start to finish: a mission win shows its chapter, then the end screen; the third frees her
		for lv in 3:
			if lv == 0: start_story("coco", 0)
			else: again_pressed()
			await _wait(0.3)
			var g = game
			if g.story.lv != lv or g.spice != D.STORY_LV[lv].spice or g.story.need != D.STORIES.coco.goal[lv]: bad.append("level %d setup %s spice %d" % [lv, g.story, g.spice])
			g.me.hp = 99; g.me.max_hp = 99
			for i in g.story.need:
				var e = _test_veg(g.me.pos + Vector2(80 + i % 5 * 20, -60)); e.hp = 1.0; e.glaze_t = 3.0
				g.damage_enemy(e, 5.0, Vector2.ZERO, false, g.me)
			if g.state != "win": bad.append("level %d: goal met but no mission win (state %s)" % [lv, g.state])
			await _wait(2.2)
			if menu.screen != "story": bad.append("level %d: no chapter screen (%s)" % [lv, menu.screen])
			if lv == 0: await _wait(3.0); _grab().save_png(out + "/chapter.png")
			if int(Meta.story.get("coco", 0)) != lv + 1: bad.append("level %d: story progress %s" % [lv, Meta.story])
			if Meta.is_unlocked("coco"): bad.append("coco unlocked for free after %d chapters" % (lv + 1))
			for c in menu._box.get_children():
				if c is HBoxContainer: c.get_child(0).pressed.emit()   # Continue
			await _wait(0.8)
			if menu.screen != "end": bad.append("level %d: Continue did not reach the end screen" % lv)
		_grab().save_png(out + "/end.png")
		if Meta.spice_max != 0 or int(Meta.best.wins) != wins0: bad.append("a mission counted as a won run (spice_max %d wins %d)" % [Meta.spice_max, Meta.best.wins])
		# a lost mission: the end screen says so and Try again keeps the level
		start_story("tex", 1)
		await _wait(0.3)
		game.me.hp = 0; game.game_over()
		await _wait(2.0)
		_grab().save_png(out + "/failed.png")
		again_pressed()
		await _wait(0.3)
		if game.story.lv != 1: bad.append("Try again changed the level to %d" % game.story.lv)
		leave_to_title()
		menu.show_story("coco")
		await _wait(0.8)
		_grab().save_png(out + "/story_done.png")
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("STORY bad=", bad)
		get_tree().quit()
		return
	if "--piptest" in args:   # Pip: Olive Pitter starter, a small hitbox, coins fly to him from afar, three Food Fight helpers
		var out: String = args[args.find("--piptest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.tutorial_done = true
		Meta.unlocked.erase("pip")
		my_char = "pip"
		_start_run()
		await _wait(0.4)
		var g = game
		var p = g.me
		if p.weapons != ["olive"] or p.r != 10.0 or p.max_hp != 4: bad.append("kit %s r %s hp %d" % [p.weapons, p.r, p.max_hp])
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(0.3)
		p = g.me
		p.hp = 99; p.max_hp = 99
		var c0 = g.stats.coins
		g.room.pickups.append(g._pickup("coin", "", p.pos + Vector2(200, 0), 0.0, Vector2.ZERO, 0.0))
		await _wait(1.6)
		if g.stats.coins <= c0: bad.append("a coin 200 px away did not fly to Pip")
		var es = []
		for i in 3:
			var e = g.spawn_enemy("tomato", p.pos + Vector2(-220 + i * 220, -170))
			e.state = "idle"; e.hp = 60.0; e.max_hp = 60.0; es.append(e)
		p.ult = 1.0
		Ults.activate(g, p)
		if g.turrets.filter(func(tt): return tt.get("kind", "") == "helper").size() != 3: bad.append("not 3 helpers")
		await _wait(1.2)
		_grab().save_png(out + "/helpers.png")
		await _wait(1.5)
		if not es.any(func(e): return e.hp < 60.0 or e.dead): bad.append("helpers hit nothing")
		leave_to_title()
		Meta.unlocked["pip"] = true
		menu.sel = "pip"; menu.show_chars("")
		await _wait(0.8)
		_grab().save_png(out + "/chars.png")
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("PIP bad=", bad)
		get_tree().quit()
		return
	if "--fizztest" in args:   # Dr. Fizz: Foam Blaster starter, every shot slows, Liquid Nitrogen freezes the room and chills a boss
		var out: String = args[args.find("--fizztest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.tutorial_done = true
		Meta.unlocked.erase("fizz")
		my_char = "fizz"
		_start_run()
		await _wait(0.4)
		var g = game
		var p = g.me
		if p.weapons != ["foam"] or D.short_name("fizz") != "Fizz": bad.append("starter %s name %s" % [p.weapons, D.short_name("fizz")])
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(0.3)
		p = g.me
		p.hp = 99; p.max_hp = 99
		var dummy = g.spawn_enemy("tomato", p.pos + Vector2(260, 0))
		dummy.state = "idle"; dummy.hp = 9999.0
		g._bullet_hit(_test_shot("ketchup"), dummy, false)
		if dummy.slow_t <= 0: bad.append("Cold Hands did not slow")
		dummy.dead = true; g.enemies.erase(dummy)
		var es = []
		for i in 3:
			var e = g.spawn_enemy(["tomato", "burger", "carrot"][i], p.pos + Vector2(-150 + i * 150, -140))
			e.state = "idle"; e.hp = 60.0; es.append(e)
		g.eshoot(p.pos + Vector2(200, 0), PI, 50.0, "tear")
		p.ult = 1.0
		Ults.activate(g, p)
		if not es.all(func(e): return e.frost_t > 0 and e.stun_t >= D.NITRO_T - 0.01): bad.append("not frozen")
		if g.ebul.size() > 0: bad.append("enemy shots survived")
		await _wait(0.8)
		_grab().save_png(out + "/frozen.png")
		g.start_floor(0, D.FLOORS_PER_KITCHEN - 1)
		await _wait(0.3)
		Bosses.spawn(g)
		g.boss.state = "idle"; g.boss.z = 0.0; g.cine = null
		g.me.ult = 1.0; g.me.ult_t = 0.0
		Ults.activate(g, g.me)
		if g.boss.get("chill_t", 0.0) <= 0: bad.append("boss not chilled")
		leave_to_title()
		Meta.unlocked["fizz"] = true
		menu.sel = "fizz"; menu.show_chars("")
		await _wait(0.8)
		_grab().save_png(out + "/chars.png")
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("FIZZ bad=", bad)
		get_tree().quit()
		return
	if "--textest" in args:   # Tex: BBQ starter, shots light veggies, burning ones take +25%, Smoke Out pacifies and eats enemy shots
		var out: String = args[args.find("--textest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.tutorial_done = true
		Meta.unlocked.erase("tex")
		my_char = "tex"
		_start_run()
		await _wait(0.4)
		var g = game
		var p = g.me
		if p.weapons != ["bbq"] or not g.tex_team: bad.append("starter %s team %s" % [p.weapons, g.tex_team])
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(0.3)
		p = g.me
		p.hp = 99; p.max_hp = 99
		var dummy = g.spawn_enemy("tomato", p.pos + Vector2(260, 0))
		dummy.state = "idle"; dummy.hp = 9999.0; dummy.max_hp = 9999.0
		var lit = 0
		for i in 300:
			dummy.burn_t = 0.0
			g._bullet_hit(_test_shot("bbq"), dummy, false)
			if dummy.burn_t > 0: lit += 1
		if lit < 35 or lit > 90: bad.append("lit %d of 300 (about 60 expected)" % lit)
		dummy.burn_t = 1.0
		var h0: float = dummy.hp
		g.damage_enemy(dummy, 2.0, Vector2.ZERO, false, p)
		if absf((h0 - dummy.hp) - 2.5) > 0.01: bad.append("burning damage %s, want 2.5" % (h0 - dummy.hp))
		dummy.dead = true; g.enemies.erase(dummy)
		var ins = []
		for i in 3:
			var e = g.spawn_enemy("onion", p.pos + Vector2.from_angle(i * 2.1) * 120)
			e.state = "idle"; e.hp = 60.0; e.max_hp = 60.0; ins.append(e)
		var outside = g.spawn_enemy("onion", p.pos + Vector2(0, 0) + Vector2(D.SMOKE_R + 140, 0).rotated(0.4))
		outside.state = "idle"; outside.hp = 60.0
		p.ult = 1.0
		Ults.activate(g, p)
		g.eshoot(p.pos + Vector2(80, -40), PI, 60.0, "tear")
		await _wait(0.5)
		if not ins.all(func(e): return e.charm_t > 0 or e.dead): bad.append("veggies in the smoke not turned")
		if g.ebul.any(func(b): return b.pos.distance_to(p.pos) < D.SMOKE_R - 20): bad.append("a shot survived in the smoke")
		await _wait(0.6)
		_grab().save_png(out + "/smoke.png")
		leave_to_title()
		Meta.unlocked["tex"] = true
		menu.sel = "tex"; menu.show_chars("")
		await _wait(0.8)
		_grab().save_png(out + "/chars.png")
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("TEX bad=", bad, " lit=", lit)
		get_tree().quit()
		return
	if "--meitest" in args:   # Mei: free Stir-Fry Flinger, her shots bounce once more, the Wok Tornado pulls and burns
		var out: String = args[args.find("--meitest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.tutorial_done = true
		Meta.unlocked.erase("mei")
		my_char = "mei"
		_start_run()
		await _wait(0.4)
		var g = game
		var p = g.me
		if p.weapons != ["stirfry"] or D.shot_cost("stirfry") != 0.0: bad.append("starter %s" % [p.weapons])
		g.pbul.clear(); p.fire_cd = 0.0
		g.fire_weapon(p)
		if g.pbul.size() != 2 or not g.pbul.all(func(b): return b.bounce == 1): bad.append("shots %d, bounce %s" % [g.pbul.size(), g.pbul.map(func(b): return b.bounce)])
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(0.3)
		p = g.me
		p.aim = 0.0; p.hp = 99; p.max_hp = 99
		var es = []
		var tc = Vector2(clampf(p.pos.x + 90, D.TILE * 2, (D.RW - 2) * D.TILE), clampf(p.pos.y, D.TILE * 2, (D.RH - 1.5) * D.TILE))
		for i in 4:
			var e = g.spawn_enemy("onion", tc + Vector2.from_angle(i * PI / 2 + 0.3) * 170)
			e.state = "idle"; e.hp = 60.0; e.max_hp = 60.0; es.append(e)
		var d0 = es.map(func(e): return e.pos.distance_to(tc))
		p.ult = 1.0
		Ults.activate(g, p)
		if not g.turrets.any(func(tt): return tt.get("kind", "") == "tornado"): bad.append("no tornado")
		await _wait(0.9)
		_grab().save_png(out + "/tornado.png")
		await _wait(1.2)
		var pulled = 0
		for i in es.size():
			if es[i].pos.distance_to(tc) < d0[i] - 30: pulled += 1
		if pulled < 3: bad.append("pulled only %d of 4" % pulled)
		if not es.any(func(e): return e.hp < 60.0 or e.dead): bad.append("nothing got scorched")
		leave_to_title()
		Meta.unlocked["mei"] = true
		menu.sel = "mei"; menu.show_chars("")
		await _wait(0.8)
		_grab().save_png(out + "/chars.png")
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("MEI bad=", bad)
		get_tree().quit()
		return
	if "--cocotest" in args:   # Coco: her free Cocoa Cannon, Comfort Food heals on a cleared room, Caramel Glaze sticks veggies and softens a boss
		var out: String = args[args.find("--cocotest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.tutorial_done = true
		Meta.unlocked.erase("coco")
		my_char = "coco"
		_start_run()
		await _wait(0.4)
		var g = game
		var p = g.me
		if p.weapons != ["cocoa"] or D.shot_cost("cocoa") != 0.0: bad.append("starter %s" % [p.weapons])
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(0.3)
		p = g.me
		p.hp = p.max_hp - 3
		g.room_cleared()
		if p.hp != p.max_hp - 2: bad.append("comfort food: hp %d/%d" % [p.hp, p.max_hp])
		var es = []
		for i in 4:
			var e = g.spawn_enemy(["tomato", "onion", "burger", "carrot"][i], p.pos + Vector2(-180 + i * 120, -150))
			e.state = "idle"; e.hp = 40.0; e.max_hp = 40.0; es.append(e)
		p.ult = 1.0
		Ults.activate(g, p)
		if not es.all(func(e): return e.glaze_t > 0 and e.stun_t >= D.GLAZE_T - 0.01): bad.append("not every veggie glazed")
		var hp0: float = es[0].hp
		g.damage_enemy(es[0], 2.0, Vector2.ZERO, false, p)
		if absf((hp0 - es[0].hp) - 2.0 * D.GLAZE_DMG) > 0.01: bad.append("glazed damage %s" % (hp0 - es[0].hp))
		await _wait(1.2)
		_grab().save_png(out + "/glaze.png")
		g.start_floor(0, D.FLOORS_PER_KITCHEN - 1)
		await _wait(0.3)
		Bosses.spawn(g)
		g.boss.state = "idle"; g.boss.z = 0.0; g.cine = null; g.boss.leaves = 0   # leaves off: this checks the hit itself
		g.me.ult = 1.0; g.me.ult_t = 0.0
		Ults.activate(g, g.me)
		var bhp: float = g.boss.hp
		Bosses.damage(g, 4.0, false)
		if g.boss.glaze_t <= 0 or bhp - g.boss.hp < 4.0 * D.GLAZE_DMG - 0.01: bad.append("boss glaze: %s dmg %s" % [g.boss.glaze_t, bhp - g.boss.hp])
		var w0 = g.me.weapons.duplicate(); var wi0: int = g.me.wi   # hurting a boss with a mythic fills its evolution too (user)
		g.me.weapons = ["mirror"]; g.me.wi = 0; g.me.evo.clear(); g.me.evolved.clear(); g.boss.recent = 0.0
		var e0: float = g.evo_charge(g.me, "mirror")
		Bosses.damage(g, g.boss.max_hp * 0.02, false, true, g.me)
		if g.me.evo.mirror <= e0: bad.append("boss damage did not feed the mythic's evolution")
		# every evolved mythic's finisher: the button shows in a boss's second half, and it takes ~FIN_PCT of the boss once
		for k in D.EVOLVE:
			g.me.weapons = [k]; g.me.wi = 0; g.me.evolved = {k: true}; g.me.fin_spent = false; g.me.hp = g.me.max_hp
			g.boss.hp = g.boss.max_hp; g.boss.phase2 = false; g.boss.leaves = 0; g.boss.state = "idle"; g.boss.z = 0.0; g.boss.bare_t = 0.0; g.cine = null
			if g.fin_ready(g.me): bad.append("finisher %s: offered in the first half" % k)
			g.boss.phase2 = true
			if not g.fin_ready(g.me) or not hud._buttons().has("fin"): bad.append("finisher %s: not offered" % k)
			_act("fin")
			for f in 60:
				g.me.hp = g.me.max_hp; g.me.iframes = 1.0
				await get_tree().process_frame
				if f == 40 and k in ["katana", "pantry", "brush", "puppet"]: _grab().save_png(out + "/fin_%s.png" % k)
			for f in 300:
				g.me.hp = g.me.max_hp; g.me.iframes = 1.0
				if g.boss.max_hp - g.boss.hp >= g.boss.max_hp * D.FIN_PCT * 0.9: break
				await get_tree().process_frame
			var took: float = (g.boss.max_hp - g.boss.hp) / g.boss.max_hp
			while g.cine != null: await get_tree().process_frame   # A THOUSAND CUTS stops time for a moment
			if not g.me.fin_spent or took < D.FIN_PCT * 0.9 or g.fin_ready(g.me): bad.append("finisher %s: took %.2f of the boss, spent %s" % [k, took, g.me.fin_spent])
		g.fin_drops.clear(); g.boss.hp = g.boss.max_hp; g.boss.bare_t = 0.0
		Bosses.spawn(g); g.cine = null
		if g.me.fin_spent: bad.append("a new boss did not give the finisher back")
		g.me.weapons = w0; g.me.wi = wi0; g.me.evo.clear(); g.me.evolved.clear()
		leave_to_title()
		Meta.unlocked["coco"] = true
		menu.sel = "coco"; menu.show_chars("")
		await _wait(0.8)
		_grab().save_png(out + "/chars.png")
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("COCO bad=", bad)
		get_tree().quit()
		return
	if "--elitetest" in args:   # elite traits: Shielded soaks 3 hits, Swift lunges, Volatile rings then blows, Enraged speeds up; <dir> gets a shot
		var out: String = args[args.find("--elitetest") + 1]
		var bad = []
		Meta.tutorial_done = true
		_start_run()
		var g = game
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(0.5)
		g.enemies.clear(); g.demo_zoom = 1.4
		var p = g.me
		p.hp = 99; p.max_hp = 99
		var c = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
		p.pos = c + Vector2(0, 90); g.snap_camera()
		var el = {}
		var i = 0
		for k in D.ELITE_TRAITS:
			var e = g.spawn_enemy("tomato", c + Vector2(-210 + i * 140, -20), true)
			e.etrait = k; e.shield = D.ELITE_SHIELD if k == "shield" else 0; e.state = "idle"; e.calm_t = 99.0; e.trait_t = 99.0
			el[k] = e; i += 1
		for e in g.enemies:
			if e.etrait == "": bad.append("an elite with no trait")
		await _wait(0.6)
		_grab().save_png(out + "/elites.png")
		var sh = el.shield
		var h0: float = sh.hp
		for n in D.ELITE_SHIELD: g.damage_enemy(sh, 1.0, Vector2.ZERO, false)
		if sh.hp != h0 or sh.shield != 0: bad.append("shield: hp %s left %d" % [sh.hp, sh.shield])
		g.damage_enemy(sh, 1.0, Vector2.ZERO, false)
		if sh.hp >= h0: bad.append("shield: the 4th hit did nothing")
		var rg = el.rage
		var s0: float = rg.speed
		g.damage_enemy(rg, rg.max_hp * 0.6, Vector2.ZERO, false)
		await _wait(0.1)
		if not rg.rage or rg.speed <= s0: bad.append("rage: not enraged under half (%s, %s)" % [rg.rage, rg.speed])
		var fs = el.fast
		fs.trait_t = 0.0; fs.state = "idle"
		var lunged = false
		for f in 30:
			fs.state = "idle"; p.pos = fs.pos + Vector2(0, 200); p.hp = 99
			await get_tree().process_frame
			if fs.dodge_t > 0: lunged = true; break
		if not lunged: bad.append("swift: never lunged")
		var bm = el.boom
		p.pos = bm.pos + Vector2(30, 10); p.iframes = 0.0; p.hp = 99
		g.kill_enemy(bm)
		if bm.dead or bm.state != "fuse": bad.append("volatile: died at once (%s)" % bm.state)
		await _wait(0.3)
		_grab().save_png(out + "/elite_volatile.png")
		await _wait(D.ELITE_BOOM.warn)
		if not bm.dead: bad.append("volatile: never blew")
		if p.hp >= 99: bad.append("volatile: the blast didn't hurt a chef in its ring")
		print("ELITE bad=", bad)
		get_tree().quit()
		return
	if "--meleetest" in args:   # two weapon slots (Gusto three), no free shots once the starter is dropped, melee hits refill energy; <dir> gets a shot
		var out: String = args[args.find("--meleetest") + 1]
		var bad = []
		Meta.tutorial_done = true; my_char = "rosa"
		_start_run()
		await _wait(0.4)
		var g = game
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(0.3)
		var p = g.me
		var st: String = D.CHARS["rosa"].weapon
		g.equip_weapon(p, "honey"); g.equip_weapon(p, "meteor")
		if p.weapons.size() != 2: bad.append("rosa carries %d" % p.weapons.size())
		if not g.room.pickups.any(func(q): return q.type == "weapon" and q.id == "honey"): bad.append("swapped weapon not dropped")
		p.energy = 0.0
		if g.shot_weapon(p) != "": bad.append("dry, the starter in the bag still fired %s (user: only from the hand)" % g.shot_weapon(p))
		p.wi = p.weapons.find(st)
		if g.shot_weapon(p) != st: bad.append("the starter in hand should fire for free, got %s" % g.shot_weapon(p))
		g.equip_weapon(p, "gum")
		if p.weapons.has(st): bad.append("starter still carried")
		p.energy = 0.0
		if g.shot_weapon(p) != "": bad.append("a dry chef with no starter still shoots %s" % g.shot_weapon(p))
		g.room.pickups.clear(); g.pbul.clear()
		p.hp = 99; p.max_hp = 99
		var e = g.spawn_enemy("broccoli", p.pos + Vector2(34, 0))
		e.state = "idle"; e.hp = 60.0; e.max_hp = 60.0; e.calm_t = 99.0   # no bite: its knockback would push the chef out of reach
		await _wait(0.4)
		if e.hp < 60.0: bad.append("melee swung by itself (user: only on the fire button)")
		test_fire = true
		await _wait(0.25)
		_grab().save_png(out + "/melee.png")
		await _wait(1.0)
		test_fire = false
		if e.hp >= 60.0: bad.append("no melee hit")
		if p.energy < D.MELEE_ENERGY: bad.append("melee gave no energy: %s" % p.energy)
		if g.pbul.size() > 0: bad.append("a dry chef fired %d shots" % g.pbul.size())
		if not g.texts.any(func(tx): return tx.txt.begins_with("OUT OF ENERGY")): bad.append("no out-of-energy note")
		var hp0 = e.hp; e.pos = p.pos + Vector2(300, 0); p.melee_cd = 0.0; g._melee(p)   # nothing in reach: a swing at the air
		if e.hp != hp0 or p.melee_cd <= 0: bad.append("an empty swing hit or didn't swing")
		g.new_run(["gusto"], 0)
		for k in ["honey", "meteor", "gum", "tesla"]: g.equip_weapon(g.me, k)
		if g.me.weapons.size() != 3: bad.append("gusto carries %d" % g.me.weapons.size())
		g.start_floor(0, D.FLOORS_PER_KITCHEN - 1)
		await _wait(0.3)
		Bosses.spawn(g)
		g.boss.state = "idle"; g.boss.z = 0.0; g.cine = null; g.boss.leaves = 0   # leaves off: this checks the hit itself
		g.me.pos = g.boss.pos + Vector2(0, 30); g.me.melee_cd = 0.0
		var bhp: float = g.boss.hp
		g._melee(g.me)
		if g.boss.hp >= bhp: bad.append("no melee on the boss")
		print("MELEE bad=", bad)
		get_tree().quit()
		return
	if "--outfittest" in args:   # buy and wear outfits, the run's chef wears it and keeps it through save/continue; <dir> gets shots
		var out: String = args[args.find("--outfittest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.stars = 5; Meta.outfits_owned = {"classic": true, "mint": true}; Meta.save(); Meta._ready()
		if Meta.stars != 65 or Meta.outfits_owned.has("mint"): bad.append("retired outfit not paid back: stars %d" % Meta.stars)
		Meta.stars = 500; Meta.outfits_owned = {"classic": true}; Meta.outfit = {}; Meta.tutorial_done = true
		if not Meta.pick_outfit("gusto", "gold") or Meta.stars != 200 or Meta.outfit_for("gusto") != "gold": bad.append("buy gold: stars %d" % Meta.stars)
		if not Meta.pick_outfit("rosa", "gold") or Meta.stars != 200: bad.append("second chef paid again")
		Meta.stars = 10
		if Meta.pick_outfit("gusto", "bubblegum") or Meta.outfit_for("gusto") != "gold": bad.append("bought without stars")
		Meta.outfits_owned.erase("gold")
		if Meta.outfit_for("rosa") != "classic": bad.append("wears an outfit it doesn't own")
		Meta.outfits_owned["gold"] = true
		Meta.pick_outfit("yuki", "gold"); Meta.pick_outfit("brutus", "gold")
		my_char = "gusto"
		_start_run()
		await _wait(2.8)
		if game.me.outfit != "gold": bad.append("run chef wears %s" % game.me.outfit)
		_grab().save_png(out + "/outfit_game.png")
		game.save_run()
		leave_to_title()
		await _wait(0.3)
		continue_run()
		await _wait(0.3)
		if game.me.outfit != "gold": bad.append("continue lost the outfit: %s" % game.me.outfit)
		Meta.clear_run()
		leave_to_title()
		Meta.stars = 150
		menu.sel = "gusto"; menu.show_wardrobe("")
		await _wait(0.8)
		_grab().save_png(out + "/wardrobe.png")
		menu.show_chars("")
		await _wait(0.8)
		_grab().save_png(out + "/chars.png")
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("OUTFIT bad=", bad)
		get_tree().quit()
		return
	if "--skinvideo" in args:   # a short showcase of legendary skins for a video (run with --write-movie)
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.stars = 100; Meta.skins_owned = {}; Meta.skin = {}; Meta.tutorial_done = true
		menu.sel = "mei"; menu.show_wardrobe("")
		await _wait(1.6)
		for sid in ["mei_storm", "yuki_kitsune", "coco_pirate", "gusto_pharaoh", "tex_phantom"]:
			try_skin(sid)
			await _wait(1.0)
			for k in 6:
				var e = game.spawn_enemy(["tomato", "carrot", "onion"][k % 3], game.me.pos + Vector2.from_angle(k * TAU / 6 + 0.3) * Vector2(170, 110))
				e.hp = 4.0; e.max_hp = 4.0
			test_move = Vector2(1, 0.2); await _wait(0.25)
			game.me.inp.dash = true; await _wait(0.35); test_move = Vector2.ZERO
			await _wait(0.3)
			Ults.activate(game, game.me)
			await _wait(2.4)
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		get_tree().quit()
		return
	if "--trytest" in args:   # a legendary skin tried on from the Wardrobe: worn in the Test Kitchen, ult always ready, then back; <dir> gets shots
		var out: String = args[args.find("--trytest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.stars = 100; Meta.skins_owned = {}; Meta.skin = {}; Meta.tutorial_done = true
		menu.sel = "mei"; menu.show_wardrobe("")
		await _wait(0.8)
		_grab().save_png(out + "/try_wardrobe.png")
		try_skin("mei_storm")
		await _wait(0.4)
		_grab().save_png(out + "/try_entrance.png")
		if game.me.skin != "mei_storm" or not game.arena.has("trial"): bad.append("not trying: %s %s" % [game.me.skin, game.arena])
		await _wait(2.5)
		if game.me.ult < 1.0: bad.append("ult not ready")
		Ults.activate(game, game.me)
		await _wait(1.0)
		_grab().save_png(out + "/try_ult.png")
		if game.me.ult_kind != "tornado": bad.append("ult did not go: " + game.me.ult_kind)
		game.me.inp.dash = true
		await _wait(0.08)
		_grab().save_png(out + "/try_dash.png")
		game.arena.trial = 0.5
		await _wait(1.6)
		if menu.screen != "wardrobe" or not in_lobby: bad.append("not back in the Wardrobe: %s lobby %s" % [menu.screen, in_lobby])
		if Meta.skins_owned.has("mei_storm") or Meta.stars != 100: bad.append("trying cost or gave something")
		_grab().save_png(out + "/try_back.png")
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("TRY bad=", bad)
		get_tree().quit()
		return
	if "--gachatest" in args:   # the Golden Cloche: odds sum to 100 and come out as shown, stars are taken, a 10-pull holds an Epic,
		# pity gives a skin by pull 40, a prize you own all of pays stars, free and ad pulls, snacks in a run, skins only by ticket,
		# fewer run stars, the save keeps it all; <dir> gets shots
		var out: String = args[args.find("--gachatest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		var sum = 0.0
		for e in D.CLOCHE: sum += e.w
		if absf(sum - 100.0) > 0.001: bad.append("odds sum to %.2f" % sum)
		seed(7)
		var n = {}
		for i in 40000:   # each prize comes out about as often as the Odds screen says
			Meta.cloche_pity = 0
			var e = Meta._cloche_roll(false)
			n[e.id] = int(n.get(e.id, 0)) + 1
		for e in D.CLOCHE:
			var got_pct = 100.0 * int(n.get(e.id, 0)) / 40000.0
			if absf(got_pct - e.w) > maxf(0.5, e.w * 0.1): bad.append("%s came %.2f%%, shown %.1f%%" % [e.id, got_pct, e.w])
		Meta.skins_owned = {}; Meta.pets_owned = {"peep": true}; Meta.resto = {"t": 0.0, "decor": {}}; Meta.snacks = {}; Meta.snack = ""
		Meta.design_cards = 0; Meta.cloche_pity = 0; Meta.skin_tickets = 0
		Meta.stars = 100
		if not Meta.cloche_pull(1).is_empty() or Meta.stars != 100: bad.append("pulled with too few stars")
		Meta.stars = 1000
		var one = Meta.cloche_pull(1)
		if one.size() != 1 or Meta.stars != 1000 - D.CLOCHE_COST + int(one[0].stars): bad.append("one pull: %d stars left" % Meta.stars)
		for k in 300:   # every 10-pull holds an Epic or better, and costs CLOCHE_TEN
			Meta.stars = D.CLOCHE_TEN
			var ten = Meta.cloche_pull(10)
			var back = 0
			for g in ten: back += int(g.stars)
			if ten.size() != 10 or Meta.stars != back: bad.append("10-pull cost: %d left, %d paid back" % [Meta.stars, back]); break
			if not ten.any(func(g): return g.tier >= 3): bad.append("a 10-pull with no Epic"); break
		var most = 0   # pity: never more than CLOCHE_PITY pulls between two skins
		var since = 0
		Meta.cloche_pity = 0
		for i in 3000:
			var g = Meta._cloche_give(Meta._cloche_roll(false))
			since += 1
			if g.id == "skin": most = maxi(most, since); since = 0
		if most > D.CLOCHE_PITY: bad.append("%d pulls with no skin" % most)
		Meta.cloche_pity = D.CLOCHE_PITY - 1
		Meta.stars = D.CLOCHE_COST
		var p40 = Meta.cloche_pull(1)
		if p40.is_empty() or p40[0].id != "skin" or Meta.cloche_pity != 0: bad.append("pull %d was no skin" % D.CLOCHE_PITY)
		for e in D.CLOCHE:   # own all of a kind: its stars instead
			if not e.has("dup"): continue
			for k in D.SKINS: Meta.skins_owned[k] = true
			for k in D.PETS: Meta.pets_owned[k] = true
			for k in D.GOLD_DECOR: Meta.resto.decor[k] = true
			Meta.stars = 0
			var g = Meta._cloche_give(e)
			if g.stars != int(e.dup) or Meta.stars != int(e.dup): bad.append("a %s you have all of paid %d" % [e.id, Meta.stars])
		Meta.skins_owned = {}; Meta.pets_owned = {"peep": true}; Meta.resto.decor = {}
		var gs = Meta._cloche_give(D.CLOCHE[0]); var gp = Meta._cloche_give(D.CLOCHE[3]); var gd = Meta._cloche_give(D.CLOCHE[2])
		if not Meta.skins_owned.get(gs.key, false) or not Meta.pets_owned.get(gp.key, false) or not Meta.resto.decor.has(gd.key): bad.append("a won prize isn't owned")
		if Meta.resto_rate() <= 0.0 and not Meta.cookbook.is_empty(): bad.append("golden decor adds no tips")
		var c0 = Meta.design_cards; Meta._cloche_give(D.CLOCHE[1])
		if Meta.design_cards != c0 + 1: bad.append("no design card")
		# skins: not for stars any more, a ticket still takes one
		Meta.stars = 99999
		var sk = D.SKINS.keys().filter(func(k): return not Meta.skins_owned.get(k, false))[0]
		if Meta.pick_skin(D.SKINS[sk].chef, sk) or Meta.stars != 99999: bad.append("bought a skin for stars")
		Meta.skin_tickets = 1
		if not Meta.pick_skin(D.SKINS[sk].chef, sk) or Meta.skin_tickets != 0: bad.append("the ticket didn't take a skin")
		# snacks: won ones pack themselves, eaten one a run, packing toggles
		Meta.snacks = {}; Meta.snack = ""
		var s3 = Meta._cloche_give(D.CLOCHE[4])
		if int(Meta.snacks.get(s3.key, 0)) != 3 or Meta.snack != s3.key: bad.append("3 snacks: %s packed %s" % [Meta.snacks, Meta.snack])
		Meta.pack_snack(s3.key)
		if Meta.snack != "": bad.append("can't unpack")
		Meta.pack_snack(s3.key)
		for i in 3:
			if Meta.eat_snack() != s3.key: bad.append("snack %d not eaten" % i)
		if Meta.eat_snack() != "" or Meta.snack != "" or Meta.snacks.has(s3.key): bad.append("ate a snack that's gone")
		var base = {}
		game.new_run(["rosa"], 0, false, [{}])
		base = {"hp": game.me.max_hp, "w": game.room.pickups.filter(func(k): return k.type == "weapon").size()}
		game.new_run(["rosa"], 0, false, [{"snack": "stew"}])
		if game.me.max_hp != base.hp + 2: bad.append("stew: max hp %d" % game.me.max_hp)
		game.new_run(["rosa"], 0, false, [{"snack": "head"}])
		var hw = game.room.pickups.filter(func(k): return k.type == "weapon")
		if hw.size() != base.w + 1 or D.WEAPONS[hw[-1].id].tier < 2: bad.append("head start dropped no rare weapon")
		game.new_run(["rosa"], 0, false, [{"snack": "fork"}])
		if not game.stats.get("fork", false): bad.append("no lucky fork")
		var ch = {"x": game.me.pos.x, "y": game.me.pos.y, "open": false, "t": 0.0, "tier": "room"}
		game.open_chest(ch)
		var fw = game.room.pickups.filter(func(k): return k.type == "weapon")
		if game.stats.has("fork") or fw.is_empty() or D.WEAPONS[fw[-1].id].tier < 3: bad.append("the fork's chest gave no epic")
		var st = {"kills": 150, "bosses": 1, "tips_earned": 400, "by": {}, "spice": 0, "time": 9000.0, "floor": 1}
		Meta.guide = {}
		Meta.stars = 0
		var r0 = Meta.settle(st.duplicate(true), true)
		var want = int(100 * D.RUN_STARS) + int(8 * D.RUN_STARS) + int(10 * D.RUN_STARS) + int(40 * D.RUN_STARS)
		if r0.earned != want: bad.append("run stars %d, want %d" % [r0.earned, want])
		var st2 = st.duplicate(true); st2["snack"] = "tip"
		if Meta.settle(st2, true).earned != want * 2: bad.append("golden tip didn't double")
		# free pull once a day, an ad pull every few hours, no stars taken
		Meta.cloche_free_day = 0; Meta.cloche_ad_at = 0.0; Meta.stars = 0
		menu.show_cloche()
		menu._cloche_go(1, "free")
		if Meta.cloche_free_ready(): bad.append("the free pull is still there")
		var p0 = Meta.cloche_pity
		menu._cloche_go(1, "free")
		if Meta.cloche_pity != p0: bad.append("two free pulls a day")
		Ads.fake = func(done: Callable): done.call_deferred(true)
		menu._cloche_go(1, "ad")
		await _wait(0.1)
		if Meta.cloche_ad_wait() <= 0 or Meta.cloche_pity != p0 + 1: bad.append("ad pull: wait %d pity %d" % [Meta.cloche_ad_wait(), Meta.cloche_pity])
		menu._cloche_go(1, "ad")
		await _wait(0.1)
		if Meta.cloche_pity != p0 + 1: bad.append("a second ad pull inside %d hours" % int(D.CLOCHE_AD_HOURS))
		if Meta.stars < 0: bad.append("free pulls took stars")
		Meta.card_until = Time.get_unix_time_from_system() + 5 * 86400.0; Meta.cloche_card_day = 0   # the Monthly Card's pull, once a day
		var p1 = Meta.cloche_pity
		menu._cloche_go(1, "card"); menu._cloche_go(1, "card")
		if Meta.cloche_pity != p1 + 1 or Meta.stars < 0: bad.append("card pulls: %d" % (Meta.cloche_pity - p1))
		Meta.card_until = 0.0
		# the login calendar: seven gifts in turn, once a day, day 7 a bonus pull; and the red dot
		Meta.runs = maxi(Meta.runs, 1); Meta.login_day = 0; Meta.login_last = 0; Meta.bonus_pulls = 0
		var ls0 = Meta.stars; var sn0 = 0
		for k in Meta.snacks: sn0 += int(Meta.snacks[k])
		for i in 7:
			Meta.login_last = 0
			if Meta.login_claim().is_empty(): bad.append("login day %d gave nothing" % i)
		var sn1 = 0
		for k in Meta.snacks: sn1 += int(Meta.snacks[k])
		if Meta.stars - ls0 != 700 or sn1 - sn0 != 3 or Meta.bonus_pulls != 1 or Meta.login_day != 0: bad.append("login week: +%d stars +%d snacks pulls %d day %d" % [Meta.stars - ls0, sn1 - sn0, Meta.bonus_pulls, Meta.login_day])
		if not Meta.login_claim().is_empty(): bad.append("a second login gift today")
		Meta.cloche_free_day = Meta.today(); Meta.cloche_ad_at = Time.get_unix_time_from_system()
		if not Meta.cloche_pull_ready(): bad.append("no red dot with a bonus pull")
		var p2 = Meta.cloche_pity
		menu._cloche_go(1, "bonus"); menu._cloche_go(1, "bonus")
		if Meta.bonus_pulls != 0 or Meta.cloche_pity != p2 + 1: bad.append("bonus pulls: left %d pity +%d" % [Meta.bonus_pulls, Meta.cloche_pity - p2])
		if Meta.cloche_pull_ready(): bad.append("a red dot with nothing free")
		if not Meta.to_dict().has("login_day") or not Meta.to_dict().has("bonus_pulls"): bad.append("the calendar isn't saved")
		Meta.login_day = 3; Meta.login_last = 0; menu.show_login()
		await _wait(0.8)
		_grab().save_png(out + "/login.png")
		Meta.bonus_pulls = 1; Meta.cloche_free_day = 0
		# the save keeps it all (meta.json, mirrored to the cloud)
		Meta.cloche_pity = 17; Meta.snacks = {"tip": 2}; Meta.snack = "tip"; Meta.cloche_free_day = 123; Meta.cloche_ad_at = 456.0
		Meta.save()
		var d = JSON.parse_string(FileAccess.get_file_as_string("user://meta.json"))
		Meta.cloche_pity = 0; Meta.snacks = {}; Meta.snack = ""; Meta.cloche_free_day = 0; Meta.cloche_ad_at = 0.0
		Meta._apply(d)
		if Meta.cloche_pity != 17 or int(Meta.snacks.get("tip", 0)) != 2 or Meta.snack != "tip" or Meta.cloche_free_day != 123 or Meta.cloche_ad_at != 456.0: bad.append("the save lost the cloche: %s" % [[Meta.cloche_pity, Meta.snacks, Meta.snack, Meta.cloche_free_day, Meta.cloche_ad_at]])
		# shots
		Ads.fake = null
		leave_to_title()
		await _wait(0.3)
		Meta.stars = 2480; Meta.cloche_pity = 26; Meta.cloche_free_day = 0; Meta.snacks = {"stew": 2, "tip": 1, "fork": 4}; Meta.snack = "fork"
		Meta.resto.decor = {"carpet": true, "chandelier": true, "fountain": true, "statue": true, "piano": true, "trophy": true}
		open_lobby()
		await _wait(0.8)
		_grab().save_png(out + "/cloche_lobby.png")
		game.station_opened.emit("cloche")
		await _wait(0.9)
		if menu.screen != "cloche": bad.append("the station opened %s" % menu.screen)
		_grab().save_png(out + "/cloche_screen.png")
		menu.show_cloche_odds()
		await _wait(0.9)
		_grab().save_png(out + "/cloche_odds.png")
		Meta.stars = 5000
		Meta.cloche_pity = 0
		seed(3)
		menu._cloche_go(10, "paid")
		await _wait(1.1)
		_grab().save_png(out + "/cloche_shake.png")
		await _wait(4.0)
		_grab().save_png(out + "/cloche_ten.png")
		Meta.cloche_pity = D.CLOCHE_PITY - 1
		menu._cloche_go(1, "paid")
		await _wait(4.0)
		_grab().save_png(out + "/cloche_legendary.png")
		Meta.resto.decor = {}
		menu._cloche_results([Meta._cloche_give(D.CLOCHE[2])])
		await _wait(1.2)
		_grab().save_png(out + "/cloche_one.png")
		menu.sel = "gusto"; Meta.skins_owned = {}; Meta.skin_tickets = 0; menu.show_wardrobe()
		await _wait(0.8)
		_grab().save_png(out + "/cloche_wardrobe.png")
		Meta.doubled = {"stars_l": true}; Meta.card_until = Time.get_unix_time_from_system() + 12.5 * 86400.0
		menu.show_store()
		await _wait(0.8)
		_grab().save_png(out + "/store_card.png")
		for sc in menu.find_children("*", "ScrollContainer", true, false): sc.scroll_vertical = 9999
		await _wait(0.3)
		_grab().save_png(out + "/store_bottom.png")
		Meta.cloche_card_day = 0; menu.show_cloche()
		await _wait(0.8)
		_grab().save_png(out + "/cloche_card.png")
		Meta.card_day = 0; var cs = Meta.stars
		open_lobby()   # the card's stars for today, with a toast
		await _wait(0.6)
		_grab().save_png(out + "/card_lobby.png")
		if Meta.stars != cs + D.CARD_STARS or Meta.card_day != Meta.today(): bad.append("the lobby didn't pay the card: +%d" % (Meta.stars - cs))
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("GACHA bad=", bad)
		get_tree().quit()
		return
	if "--skintest" in args:   # buy and wear a legendary skin: the run's chef is redrawn, its ult restyled, kept through save/continue; <dir> gets shots
		var out: String = args[args.find("--skintest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.skin_tickets = 1; Meta.skins_owned = {}; Meta.skin = {}; Meta.tutorial_done = true   # skins come from the Golden Cloche or a ticket
		if Meta.pick_skin("rosa", "gusto_knight"): bad.append("another chef wore it")
		if not Meta.pick_skin("gusto", "gusto_knight") or Meta.skin_tickets != 0 or Meta.skin_for("gusto") != "gusto_knight": bad.append("ticket: %d left" % Meta.skin_tickets)
		Meta.pick_skin("gusto", "")
		if Meta.skin_for("gusto") != "": bad.append("can't take it off")
		if not Meta.pick_skin("gusto", "gusto_knight"): bad.append("can't wear it again")
		for id in D.SKINS:
			if Puppet.px_rig(id).is_empty(): bad.append("no rig for " + id)
			for k in D.SKINS[id].get("art", {}): if not Art.has(D.SKINS[id].art[k]): bad.append("no sprite " + D.SKINS[id].art[k])
		my_char = "gusto"
		_start_run()
		await _wait(2.8)
		await _wait(3.5)   # the floor's tips fade first
		var me = game.me
		if me.skin != "gusto_knight": bad.append("run chef wears %s" % me.skin)
		if D.ult_name(me) != "Excalibur!": bad.append("ult name " + D.ult_name(me))
		test_move = Vector2(1, 0.25); await _wait(0.8); test_move = Vector2.ZERO   # off the start room's painted tips
		game.demo_zoom = 1.7
		await _wait(0.3)
		_grab().save_png(out + "/skin_game.png")
		me.ult = 1.0; Ults.activate(game, me)
		await _wait(0.2)
		_grab().save_png(out + "/skin_ult_rise.png")
		await _wait(0.22)
		_grab().save_png(out + "/skin_ult_slam.png")
		game.demo_zoom = 1.0
		await _wait(0.6)
		game.save_run()
		leave_to_title()
		await _wait(0.3)
		continue_run()
		await _wait(0.3)
		if game.me.skin != "gusto_knight": bad.append("continue lost the skin: %s" % game.me.skin)
		Meta.clear_run()
		leave_to_title()
		for sid in D.SKINS.keys().filter(func(k): return k != "gusto_knight"):   # each other skin: its chef in a run, ult going
			var chef: String = D.SKINS[sid].chef
			Meta.skin_tickets = 1
			if not Meta.pick_skin(chef, sid) or Meta.skin_tickets != 0: bad.append("ticket " + sid)
			my_char = chef
			_start_run()
			await _wait(3.5)
			test_move = Vector2(1, 0.25); await _wait(0.8); test_move = Vector2.ZERO
			if game.me.skin != sid: bad.append("%s run wears %s" % [sid, game.me.skin])
			for k in 3:   # tame veggies to slice, glaze and freeze
				var e = game.spawn_enemy("tomato", game.me.pos + Vector2(140 + k * 40, -60 + k * 60))
				e.tame = true; e.state = "idle"; e.hp = 1e5; e.max_hp = 1e5
			game.me.ult = 1.0; Ults.activate(game, game.me)
			await _wait({"yuki": 0.18, "coco": 0.35, "fizz": 0.3}.get(chef, 0.9))   # mid-blink / the wave still out
			if chef == "nonna" and not game.turrets.any(func(tt): return tt.get("skin", "") == sid): bad.append("no pot for " + sid)
			_grab().save_png(out + "/skin_ult_%s.png" % sid)
			Meta.clear_run()
			leave_to_title()
			await _wait(0.3)
		Meta.stars = 900; Meta.skins_owned = {}; Meta.skin = {}
		menu.sel = "gusto"; menu.show_wardrobe("")
		await _wait(0.8)
		_grab().save_png(out + "/skin_wardrobe.png")
		Meta.skins_owned = {"gusto_knight": true}; Meta.skin = {"gusto": "gusto_knight"}
		menu.show_wardrobe("")
		await _wait(0.8)
		_grab().save_png(out + "/skin_wardrobe_worn.png")
		menu.show_chars("")
		await _wait(0.8)
		_grab().save_png(out + "/skin_chars.png")
		Meta.skin_tickets = 1; Meta.skins_owned = {}; Meta.skin = {}   # taking one opens its reveal
		menu.sel = "gusto"; menu.show_wardrobe("")
		await _wait(0.2)
		menu._pick_skin("gusto_samurai", "")
		await _wait(0.9)
		_grab().save_png(out + "/skin_reveal.png")
		if Meta.skin_for("gusto") != "gusto_samurai" or not menu._anim_pics.any(func(c): return is_instance_valid(c) and c.is_visible_in_tree()): bad.append("no skin reveal")
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("SKIN bad=", bad)
		get_tree().quit()
		return
	if "--guidetest" in args:   # chops and boss wins fill the Veggie Guide at the end of a run, new pages pay once; <dir> gets shots
		var out: String = args[args.find("--guidetest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.guide = {}; Meta.tutorial_done = true
		_start_run()
		await _wait(0.4)
		var e = game.spawn_enemy("tomato", game.me.pos + Vector2(150, 0))
		game.kill_enemy(e)
		game.start_floor(0, D.FLOORS_PER_KITCHEN - 1)
		await _wait(0.3)
		Bosses.spawn(game)
		Bosses._kill(game)
		if int(game.stats.by.get("tomato", 0)) != 1 or int(game.stats.by.get("boss:cabbage", 0)) != 1: bad.append("run counts %s" % [game.stats.by])
		var r1 = Meta.settle(game.stats, false)
		var gp = r1.parts.filter(func(p): return p[0] == "Veggie Guide")
		if gp.is_empty() or gp[0][1] != Meta.GUIDE_STARS * 4: bad.append("first pay %s" % [r1.parts])
		var r2 = Meta.settle(game.stats, false)
		if r2.parts.any(func(p): return p[0] == "Veggie Guide") or int(Meta.guide.get("tomato", 0)) != 2: bad.append("paid twice or lost count %s" % [Meta.guide])
		var saved = JSON.parse_string(FileAccess.get_file_as_string("user://meta.json"))
		if not saved.get("guide", {}).has("boss:cabbage"): bad.append("guide not saved")
		leave_to_title()
		await _wait(0.4)
		Meta.guide = {"tomato": 12, "onion": 3, "egg": 5, "pea": 2, "peaMini": 6, "burger": 7, "mouse": 9, "mimic": 1, "bubbly": 4, "boss:cabbage": 1, "boss:sundae": 2}
		menu.show_guide()
		await _wait(0.8)
		_grab().save_png(out + "/guide.png")
		menu._guide_show("boss:sundae")
		await _wait(0.5)
		_grab().save_png(out + "/guide_boss.png")
		menu._guide_show("mimic")
		await _wait(0.5)
		_grab().save_png(out + "/guide_mimic.png")
		for k in D.GUIDE: Meta.guide[k] = 1   # a save with every page filled (a phone crashed opening it)
		menu.show_guide()
		await _wait(0.6)
		_grab().save_png(out + "/guide_all.png")
		var gbs = menu.find_children("*", "Button", true, false)
		gbs.filter(func(b): return b.custom_minimum_size == Vector2(76, 76))[-1].grab_focus()   # the last page, at the bottom of the grid
		await _wait(0.3)
		_grab().save_png(out + "/guide_end.png")
		for c in gbs.filter(func(b): return b.text == "Back") + [menu._guide_info, get_viewport().gui_get_focus_owner()]:
			if not get_viewport().get_visible_rect().encloses(c.get_global_rect()): bad.append("off the screen: %s %s" % [c, c.get_global_rect()])
		for k in D.GUIDE:
			menu._guide_show(k)
			await _wait(0.05)
		menu.show_codex()
		await _wait(0.5)
		_grab().save_png(out + "/codex.png")
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("GUIDE bad=", bad)
		get_tree().quit()
		return
	if "--achtest" in args:   # trophies pop mid-run one at a time and pay once, counters tick, win-only ones settle at the end; <dir> gets shots
		var out: String = args[args.find("--achtest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.achs = {}; Meta.codex = {}; Meta.tutorial_done = true; Meta.pets_owned = {"peep": true}; Meta.total_kills = 0; Meta.daily.streak = 0
		_start_run()
		await _wait(3.0)   # past the floor banner's toast-free start
		var g = game
		var s0 = Meta.stars
		g.stats.kills = 1; g.stats.combo = 20
		await _wait(0.7)
		if not Meta.achs.has("first_chop") or g.toast == null or g.toast.title != "TROPHY!": bad.append("no first_chop toast: %s" % [g.toast])
		_grab().save_png(out + "/trophy_toast.png")
		if Meta.achs.has("combo20"): bad.append("two trophies at once")
		g.toast = null
		await _wait(0.7)
		if not Meta.achs.has("combo20"): bad.append("second trophy never came")
		if Meta.stars != s0 + 10 + 20: bad.append("stars %d -> %d" % [s0, Meta.stars])
		g.toast = null
		await _wait(0.7)
		if Meta.stars != s0 + 30: bad.append("paid twice")
		var c = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
		g.room.altar = {"x": c.x, "y": c.y, "pact": "kind", "used": false}
		g.take_pact(g.me)
		g.room.altar = null
		var wk: String = g.me.weapons[0]
		for i in D.WEAPON_MAX_LV: g.equip_weapon(g.me, wk)
		g.auto_mods()   # each level waits for its attachment pick
		await _wait(1.8)
		g.next_floor()
		await _wait(1.5)
		g.me.iframes = 0.0; g.me.dash_t = 0.0; g.me.hp = 6
		g.hurt_player(g.me, 1, g.me.pos + Vector2(40, 0))
		g.next_floor()
		await _wait(1.5)
		var st = g.stats
		if st.pacts != 1 or st.maxed != 1 or st.clean != 1: bad.append("counters pacts %d maxed %d clean %d" % [st.pacts, st.maxed, st.clean])
		g.state = "over"   # no more mid-run pops
		var end = Meta.check_achievements(st.merged({"time": 600.0, "spice": 5}, true), true, true)
		var ids = end.map(func(a): return a.id)
		for k in ["win", "rush", "spice3", "spice5", "pact", "maxed", "clean"]:
			if not Meta.achs.has(k): bad.append("missing " + k)
		print("  end trophies ", ids)
		leave_to_title()
		await _wait(0.4)
		menu.show_trophies()
		await _wait(0.8)
		_grab().save_png(out + "/trophies.png")
		menu.show_end(true, st, true, {"earned": 100, "parts": [["Victory", 40]], "achs": end.slice(0, 3)})
		await _wait(1.2)
		_grab().save_png(out + "/trophy_end.png")
		menu.show_title()
		await _wait(0.6)
		_grab().save_png(out + "/title.png")
		Meta.clear_run()
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("ACH bad=", bad)
		get_tree().quit()
		return
	if "--spicetest" in args:   # each Spice level's rules, the star bonus and unlocks, Spice surviving save/continue; <dir> gets menu shots
		var out: String = args[args.find("--spicetest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		var base = {}
		for s in D.SPICE.size() + 1:
			game.spice = s
			game.new_run(["gusto"], 0)
			var e = game.spawn_enemy("tomato", game.me.pos + Vector2(200, 0))
			Bosses.spawn(game)
			var row = {"tomato": e.hp, "speed": e.speed, "heal": game.make_shop_stock(0)[0].price, "boss": game.boss.hp, "max_hp": game.me.max_hp}
			game.boss = null
			print("  spice ", s, " ", row)
			if s == 0: base = row; continue
			if absf(row.tomato - base.tomato * 1.25) > 0.01: bad.append("spice %d tomato hp %s" % [s, row.tomato])
			if (s >= 3) != (row.heal > base.heal): bad.append("spice %d heal price %d" % [s, row.heal])
			if (s >= 4) != (row.boss > base.boss + 0.01) or (s >= 4) != (row.speed > base.speed + 0.01): bad.append("spice %d boss %s speed %s" % [s, row.boss, row.speed])
			if (s >= 5) != (row.max_hp == base.max_hp - 2): bad.append("spice %d max_hp %d" % [s, row.max_hp])
		Meta.spice_max = 2
		var st = {"kills": 100, "bosses": 1, "tips_earned": 80, "time": 600.0, "floor": 20, "combo": 10, "spice": 0}
		var r0 = Meta.settle(st, true)
		st.spice = 2
		var r2 = Meta.settle(st, true)
		if r0.spice_up != 0 or Meta.spice_max != 3 or r2.spice_up != 3: bad.append("unlock: %d %d max %d" % [r0.spice_up, r2.spice_up, Meta.spice_max])
		if r2.earned != r0.earned + int(r0.earned * 0.5): bad.append("stars %d vs %d" % [r2.earned, r0.earned])
		st.spice = 3
		if Meta.settle(st, false).spice_up != 0 or Meta.spice_max != 3: bad.append("a loss opened a level")
		Meta.spice = 3; my_char = "gusto"
		_start_run()
		await _wait(0.3)
		game.save_run()
		leave_to_title()
		await _wait(0.3)
		continue_run()
		await _wait(0.3)
		if game.spice != 3 or game.stats.spice != 3: bad.append("continue lost spice: %d" % game.spice)
		_grab().save_png(out + "/spice_hud.png")
		Meta.clear_run()
		leave_to_title()
		Meta.spice_max = 5; Meta.spice = 4
		menu.sel = "gusto"; menu.show_chars("")
		await _wait(0.8)
		_grab().save_png(out + "/spice_chars.png")
		menu.show_end(true, st.merged({"spice": 4}), true, {"earned": 120, "parts": [["Victory", 40], ["Spice 4", 80]], "spice_up": 5})
		await _wait(1.2)
		_grab().save_png(out + "/spice_end.png")
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("SPICE bad=", bad)
		get_tree().quit()
		return
	if "--altartest" in args:   # every pact does what it says (and refuses when unaffordable)
		var out: String = args[args.find("--altartest") + 1]
		var bad = []
		_start_run()
		await _wait(0.3)
		var g = game
		var altars = 0
		var seen = []
		for n in 20:
			g.start_floor(n / 5, n % 5)
			for r in g.rooms:
				if r.type == "altar" and r.altar != null: altars += 1; seen.append(r.altar.pact)
		if altars == 0: bad.append("no altar room in 20 floors")
		var first = seen.slice(0, D.PACTS.size())
		for k in first:
			if first.count(k) > 1: bad.append("altar %s came twice before every altar was seen" % k); break
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(0.3)
		var p = g.me
		var c = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
		g.room.altar = {"x": c.x, "y": c.y, "pact": "fire", "used": false}   # its sign: price and gift as pills
		p.pos = c + Vector2(0, 50)
		await _wait(2.8)
		_grab().save_png(out + "/altar_sign.png")
		var sp0: float = p.speed
		for k in D.PACTS:
			p.max_hp = 8; p.hp = 5; p.dmg_mul = 1.0; p.rate_mul = 1.0; p.max_energy = 200.0; p.energy = 200.0; p.ult = 0.0
			p.speed = sp0; p.dash_cd_max = 0.8; p.weapons = ["ketchup"]; p.wi = 0; p.wlv = {}
			for sk in ["horde", "silence", "wind", "curses"]: g.stats.erase(sk)
			g.stats.perks = {}; g.stats.coins = 50; g.room.pickups.clear(); g.enemies.clear(); g.room.chest = null
			g.room.altar = {"x": c.x, "y": c.y, "pact": k, "used": false}
			g.take_pact(p)
			var ok = true
			var perks_n = func(): return g.stats.perks.values().reduce(func(a, b): return a + b, 0)
			match k:
				"fire": ok = p.max_hp == 6 and absf(p.dmg_mul - 1.3) < 0.001
				"haste": ok = p.max_hp == 6 and absf(p.rate_mul - 1.25) < 0.001
				"greed": ok = g.stats.coins == 0 and g.room.pickups.any(func(q): return q.type == "weapon" and D.WEAPONS[q.id].tier == 4)
				"storm": ok = p.max_energy == 140.0 and p.max_hp == 10 and p.hp == 10
				"gamble": ok = (p.max_hp == 12 and p.hp == 9) or (p.max_hp == 6 and p.hp == 5)   # tails: a whole heart container
				"kind": ok = p.hp == 8 and absf(p.ult - 0.2) < 0.001
				"trade": ok = p.weapons[0] != "ketchup" and D.WEAPONS[p.weapons[0]].tier == D.WEAPONS.ketchup.tier + 1
				"echo": ok = (p.max_hp == 6 or (p.max_hp == 8 and g.perk("apron") > 0)) and perks_n.call() == 1   # the random perk can be Apron (+1 heart)
				"horde":
					g.drop_coins(c, 3)
					ok = g.stats.horde == D.PACT_FLOORS and g.room.pickups.filter(func(q): return q.type == "coin").size() == 6
				"wind": ok = g.stats.wind and absf(p.speed - sp0 * 1.25) < 0.01 and absf(p.dash_cd_max - 0.4) < 0.001
				"silence":
					g.auto_mods(); g.add_ult(p, 500.0)
					ok = g.stats.silence == D.PACT_FLOORS and int(p.wlv.get("ketchup", 0)) == 1 and p.ult == 0.0
				"cursed":
					var wave: int = g.enemies.size()
					var elites: int = g.enemies.filter(func(e): return e.elite).size()
					g.enemies.clear()
					await _wait(0.3)
					_grab().save_png(out + "/altar_cursed.png")
					ok = wave == D.CURSED_WAVE and elites == D.CURSED_ELITES and g.room.chest != null and g.room.chest.get("cursed", false) and not g.room.locked
					if ok:
						g.open_chest(g.room.chest)
						ok = g.room.pickups.any(func(q): return q.type == "weapon" and D.WEAPONS[q.id].tier >= 4)
				"fate": ok = g.stats.get("curses", []).size() == 1 and perks_n.call() == 1
			if not ok or not g.room.altar.used: bad.append("pact %s: hp %d/%d dmg %s rate %s energy %s" % [k, p.hp, p.max_hp, p.dmg_mul, p.rate_mul, p.max_energy])
		for sk in ["horde", "silence", "wind", "curses"]: g.stats.erase(sk)
		g.stats.perks = {}; p.weapons = ["ketchup"]; p.wi = 0; p.speed = sp0; p.dash_cd_max = 0.8
		p.max_hp = 2; p.hp = 2
		g.room.altar = {"x": c.x, "y": c.y, "pact": "fire", "used": false}
		g.take_pact(p)
		if g.room.altar.used or p.max_hp != 2: bad.append("fire pact took the last heart")
		p.max_hp = 6; p.hp = 6
		g.room.altar = {"x": c.x, "y": c.y, "pact": "haste", "used": false}
		g.me.pos = c + Vector2(0, 50)
		await _wait(2.6)
		if p.act == null or p.act.kind != "altar": bad.append("no ACCEPT prompt by the altar")
		_grab().save_png(out + "/altar.png")
		g.room.altar = null
		print("ALTAR bad=", bad, " altar floors=", altars)
		get_tree().quit()
	if "--passtest" in args:   # Chef's Pass: run stars as XP, tiers pay at once, gold bought mid-season pays back, the skin at 30, a new season resets
		var out: String = args[args.find("--passtest") + 1]
		var bad = []
		Meta.tutorial_done = true
		var sk = D.pass_skin(Meta.pass_season())
		Meta.skins_owned.erase(sk)
		Meta.chef_pass = {"season": Meta.pass_season() - 1, "xp": 500, "gold": true}
		if Meta.pass_tier() != 0 or Meta.pass_gold(): bad.append("a new season didn't reset: %s" % [Meta.chef_pass])
		var s0 = Meta.stars; var p0 = Meta.bonus_pulls; var c0 = Meta.design_cards
		var r1 = Meta.pass_add(250)
		if r1.tier != 2 or r1.gifts.size() != 2 or Meta.stars != s0 + 80: bad.append("free tiers: %s stars +%d" % [r1, Meta.stars - s0])
		var bg = Meta.pass_buy()
		if bg.size() != 2 or Meta.stars != s0 + 80 + 240 or not Meta.pass_gold(): bad.append("gold back-pay: %s" % [bg])
		if not Meta.pass_buy().is_empty(): bad.append("gold paid twice")
		var r2 = Meta.pass_add(99999)
		if r2.tier != D.PASS_TIERS or r2.gifts.size() != 2 * (D.PASS_TIERS - 2): bad.append("to the top: %s gifts" % r2.gifts.size())
		if Meta.bonus_pulls - p0 != 14 or Meta.design_cards - c0 != 2 or not Meta.skins_owned.get(sk, false): bad.append("gold: pulls %d cards %d skin %s" % [Meta.bonus_pulls - p0, Meta.design_cards - c0, Meta.skins_owned.get(sk, false)])
		var t0 = Meta.skin_tickets
		Meta.chef_pass.xp = (D.PASS_TIERS - 1) * D.PASS_XP   # tier 30 again, its skin owned now: a ticket
		Meta.pass_add(D.PASS_XP)
		if Meta.skin_tickets != t0 + 1: bad.append("owned skin gave no ticket")
		Meta.chef_pass = {"season": Meta.pass_season(), "xp": 0, "gold": false}
		Billing.grant("chef_pass")
		if not Meta.pass_gold(): bad.append("the Store didn't open gold")
		# screens
		Meta.chef_pass = {"season": Meta.pass_season(), "xp": 740, "gold": false}
		menu.show_pass()
		await _wait(0.6)
		_grab().save_png(out + "/pass.png")
		propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)   # the phone's back gesture
		await _wait(0.3)
		if menu.screen != "title": bad.append("back gesture on the Pass didn't go back (%s)" % menu.screen)
		menu.show_pass(); await _wait(0.3)
		# a finger slides the tier strip sideways (a phone sends touches)
		var strip = menu.find_children("*", "ScrollContainer", true, false).filter(func(c): return c.is_visible_in_tree() and c.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED)
		if strip.is_empty(): bad.append("no tier strip")
		else:
			var sc: ScrollContainer = strip[0]; var x0 = sc.scroll_horizontal
			var xf = get_tree().root.get_final_transform(); var at = sc.get_global_rect().get_center()
			var t = InputEventScreenTouch.new(); t.index = 0; t.pressed = true; t.position = xf * at; Input.parse_input_event(t)
			for i in 10:
				await get_tree().process_frame
				var d = InputEventScreenDrag.new(); d.index = 0; d.position = xf * (at - Vector2(30 * (i + 1), 0)); d.relative = xf.basis_xform(Vector2(-30, 0)); Input.parse_input_event(d)
			var u = InputEventScreenTouch.new(); u.index = 0; u.pressed = false; u.position = xf * (at - Vector2(300, 0)); Input.parse_input_event(u)
			await _wait(0.2)
			if sc.scroll_horizontal < x0 + 200: bad.append("a finger didn't slide the tier strip (%d -> %d)" % [x0, sc.scroll_horizontal])
		Meta.chef_pass.gold = true; menu.show_pass()
		await _wait(0.6)
		_grab().save_png(out + "/pass_gold.png")
		Meta.chef_pass.gold = false
		menu.show_store(); await _wait(0.5)
		_grab().save_png(out + "/pass_store.png")
		menu.show_title(); await _wait(0.5)
		_grab().save_png(out + "/pass_title.png")
		Meta.chef_pass.xp = 760
		_start_run()
		await _wait(0.5)
		game.stats.kills = 120; game.stats.bosses = 2; game.stats.tips_earned = 90
		game._over()
		await _wait(3.5)
		if int(Meta.chef_pass.xp) <= 760: bad.append("a run gave no XP")
		_grab().save_png(out + "/pass_end.png")
		print("PASS bad=", bad)
		get_tree().quit()
		return
	if "--overtimetest" in args:   # Overtime: offered after a win, waves at the last kitchen's strength that grow, no run save, the fall scores
		var out: String = args[args.find("--overtimetest") + 1]
		var bad = []
		var btn = func(txt: String) -> Array: return menu.find_children("*", "Button", true, false).filter(func(b): return b.text == txt and b.is_visible_in_tree())
		Meta.tutorial_done = true
		_start_run()
		await _wait(0.5)
		var g = game
		g.me.hp = 1; g.stats.bosses = 3
		g.victory()
		await _wait(4.5)
		if menu.screen != "end" or btn.call("Overtime").is_empty(): bad.append("no Overtime on the win screen (%s)" % menu.screen)
		_grab().save_png(out + "/ot_win.png")
		var stars0 = Meta.stars; var best0 = int(Meta.best.get("overtime", 0))
		overtime_pressed()
		await _wait(0.3)
		if g.state != "play" or not g.arena.has("overtime") or g.me.hp != g.me.max_hp: bad.append("start: %s %s hp %d/%d" % [g.state, g.arena, g.me.hp, g.me.max_hp])
		await _wait(2.5)
		if g.enemies.is_empty() or g.fi != D.SLOT_AREAS.size() - 1: bad.append("wave 1: %d veggies, fi %d" % [g.enemies.size(), g.fi])
		var s1 = g.hp_scale()
		_grab().save_png(out + "/ot_wave.png")
		g.enemies.clear()
		await _wait(1.6)
		if int(g.arena.done) != 1 or g.arena.wave != 2: bad.append("after wave 1: done %s wave %d" % [g.arena.done, g.arena.wave])
		if absf(g.hp_scale() - s1 * (1.0 + D.OVERTIME_HP)) > 0.001: bad.append("no tougher: %.3f vs %.3f" % [g.hp_scale(), s1])
		g.save_run()
		if FileAccess.file_exists(Meta.RUN_PATH): bad.append("a run save written in Overtime")
		menu.show_pause()
		if btn.call("End overtime").is_empty() or not btn.call("Change weapons").is_empty(): bad.append("pause menu")
		menu.hide_all()
		g.enemies.clear(); await _wait(1.6)   # wave 2 cleared too
		g._over()
		await _wait(1.8)
		if menu.screen != "end" or int(Meta.best.get("overtime", 0)) != maxi(best0, 2) or Meta.stars != stars0 + 2 * D.OVERTIME_STARS: bad.append("end: %s best %s stars %d->%d" % [menu.screen, Meta.best.get("overtime"), stars0, Meta.stars])
		if int(Cloud.last_sent.get(Cloud.BOARD_OVERTIME, -1)) != 2: bad.append("score not sent: %s" % [Cloud.last_sent])
		await _wait(1.0)   # the count-up
		_grab().save_png(out + "/ot_end.png")
		print("OVERTIME bad=", bad)
		get_tree().quit()
		return
	if "--otfreshtest" in args:   # Overtime from the title: the chef's kit, waves climbing a kitchen per boss, a chest and a heart per wave, a perk every second one, then +12%/wave
		var out: String = args[args.find("--otfreshtest") + 1]
		var bad = []
		Meta.tutorial_done = true
		menu.show_title()
		await _wait(0.5)
		var obs = menu.find_children("*", "Button", true, false).filter(func(b): return b.text == "Overtime" and b.is_visible_in_tree())
		if obs.is_empty(): bad.append("no Overtime on the title")
		elif obs[0].get_parent().size.x > 940: bad.append("title row too wide: %d" % obs[0].get_parent().size.x)
		_grab().save_png(out + "/ot_title.png")
		var runs0 = Meta.runs
		obs[0].pressed.emit()
		await _wait(0.3)
		var g = game
		if g.state != "play" or not g.arena.has("ramp") or g.me.weapons.is_empty() or Meta.runs != runs0: bad.append("start: %s %s %s runs %d" % [g.state, g.arena, g.me.weapons, Meta.runs])
		await _wait(2.5)
		if g.enemies.is_empty() or g.fi != 0: bad.append("wave 1: %d veggies, fi %d" % [g.enemies.size(), g.fi])
		_grab().save_png(out + "/ot_fresh_wave.png")
		g.me.iframes = 999.0
		for w in 3:
			g.room.chest = null; g.room.pickups.clear(); g.enemies.clear(); await _wait(0.3)
			if g.room.chest == null or not g.room.pickups.any(func(k): return k.type == "heart"): bad.append("wave %d left no chest or heart" % (w + 1))
			if (g.state == "perk") != (w == 1): bad.append("wave %d: state %s" % [w + 1, g.state])
			if w == 0: _grab().save_png(out + "/ot_fresh_loot.png")
			if g.state == "perk": g.choose_perk(g.perk_opts[0]); menu.hide_all()
			g.auto_mods()
			await _wait(D.OVERTIME_REST + 0.3)
		if g.boss == null or g.arena.wave != 4: bad.append("no boss at wave 4 (wave %d)" % g.arena.wave)
		elif absf(g.boss.max_hp - D.BOSS_HP[0] * 1.2 * D.OVERTIME_BOSS[0]) > 0.1: bad.append("first boss: %.0f health" % g.boss.max_hp)
		else:
			Bosses._kill(g)
			for i in 40:
				await _wait(0.25)
				if g.state == "perk": break
		if g.state != "perk" or menu.screen != "perks": bad.append("no perk pick after the boss: %s %s" % [g.state, menu.screen])
		_grab().save_png(out + "/ot_fresh_perk.png")
		var nperks = g.stats.get("perks", {}).size()
		if g.state == "perk": g.choose_perk(g.perk_opts[0]); menu.hide_all()
		await _wait(0.3)
		if g.state != "play" or g.stats.get("perks", {}).size() != nperks + 1 or g.rooms.size() != 1: bad.append("after the perk: %s %s rooms %d" % [g.state, g.stats.get("perks"), g.rooms.size()])
		await _wait(D.OVERTIME_REST + 0.6)
		if g.room.chest == null: bad.append("no boss chest")
		if g.arena.wave != 5 or g.fi != 1 or absf(g.ot_mul() - 1.0) > 0.001: bad.append("wave 5: wave %d fi %d mul %.2f" % [g.arena.wave, g.fi, g.ot_mul()])
		_grab().save_png(out + "/ot_fresh_chest.png")
		g.arena.done = g.arena.ramp + 2
		if absf(g.ot_mul() - (1.0 + 2 * D.OVERTIME_HP)) > 0.001: bad.append("past the ramp: mul %.2f" % g.ot_mul())
		g.arena.done = 4
		var ot_best0 = int(Meta.best.get("overtime", 0)); Cloud.last_sent.erase(Cloud.BOARD_OVERTIME)
		g._over()
		await _wait(1.8)
		if menu.screen != "end" or int(Cloud.last_sent.get(Cloud.BOARD_OVERTIME_FRESH, -1)) != 4 or Cloud.last_sent.has(Cloud.BOARD_OVERTIME): bad.append("end: %s sent %s" % [menu.screen, Cloud.last_sent])
		if int(Meta.best.get("overtime_fresh", 0)) < 4 or int(Meta.best.get("overtime", 0)) != ot_best0: bad.append("best: %s" % [Meta.best])
		var again_b = menu.find_children("*", "Button", true, false).filter(func(b): return b.text == "Cook again")
		if again_b.is_empty(): bad.append("no Cook again")
		else:
			again_b[0].pressed.emit(); await _wait(0.3)
			if not g.arena.has("ramp") or g.state != "play": bad.append("Cook again didn't restart Overtime: %s" % [g.arena])
		print("OTFRESH bad=", bad)
		get_tree().quit()
		return
	if "--pairtest" in args:   # weapon pairings: matching traits pair, each fx lands on the shots, attachments count, the HUD and the card show them
		var out: String = args[args.find("--pairtest") + 1]
		var bad = []
		Meta.tutorial_done = true
		_start_run()
		await _wait(0.5)
		var g = game
		var p = g.me
		var only = func(tags: Array) -> String:   # a plain shooter whose traits are exactly these
			for k in D.WEAPONS:
				var w: Dictionary = D.WEAPONS[k]
				if D.pair_tags(k) == tags and g.shoots(k) and D.shot_cost(k) > 0 and w.count == 1 and not w.has("lob") and not w.has("charge") and not w.has("curse") and w.keys().size() < 20: return k
			return ""
		var fire: String = only.call(["burn"]); var ice: String = only.call(["ice"]); var plain: String = only.call([])
		var rapid: Array = D.WEAPONS.keys().filter(func(k): return D.pair_tags(k) == ["rapid"] and g.shoots(k) and D.shot_cost(k) > 0 and D.WEAPONS[k].count == 1 and not D.WEAPONS[k].has("spin"))
		print("PAIR weapons fire=", fire, " ice=", ice, " plain=", plain, " rapid=", rapid.slice(0, 2))
		if "" in [fire, ice, plain] or rapid.size() < 2: bad.append("no test weapons")
		var hold = func(wks: Array, mods = {}) -> Array:
			p.weapons = wks; p.wi = 0; p.wlv = {}; p.mods = mods; p.energy = 9999.0; p.max_energy = 9999.0
			return g.pairs(p).map(func(x): return x[0])
		var shot = func() -> Object:
			g.pbul.clear(); p.fire_cd = 0.0; p.heat = 0.0
			g.fire_weapon(p)
			return g.pbul[0]
		# no pairing: the baseline
		hold.call([ice, plain])
		var b0 = shot.call()
		# Steam: fire + ice; the ice weapon's shots now burn too, and hit 15% harder
		var ids: Array = hold.call([ice, fire])
		if ids != ["steam"]: bad.append("fire+ice gave %s" % [ids])
		var b1 = shot.call()
		if not b1.w.has("burn"): bad.append("steam: no burn")
		if absf(b1.dmg - b0.dmg * 1.15) > 0.01: bad.append("steam: dmg %.2f vs %.2f" % [b1.dmg, b0.dmg])
		# an attachment counts: Hot Sauce Tip makes the plain weapon a fire weapon
		ids = hold.call([ice, plain], {plain: ["hot"]})
		if not ids.has("steam"): bad.append("hot tip + ice gave %s" % [ids])
		# Fast Food: two rapid weapons cost 35% less energy
		hold.call([rapid[0], plain])
		var c0 = g.shot_cost(rapid[0], p)
		ids = hold.call([rapid[0], rapid[1]])
		if not ids.has("fast_food") or absf(g.shot_cost(rapid[0], p) - c0 * 0.65) > 0.001: bad.append("fast food: %s cost %.3f vs %.3f" % [ids, g.shot_cost(rapid[0], p), c0])
		# Meatballs and Skewers: bounce and pierce reach the shot
		var bnc: String = only.call(["bounce"]); var prc: String = only.call(["pierce"])
		if bnc != "" and prc != "":
			hold.call([prc, plain]); var bp0 = shot.call().pierce
			hold.call([bnc, plain]); var bb0 = shot.call().bounce
			ids = hold.call([bnc, prc])
			if not ids.has("meatballs") or shot.call().bounce != bb0 + 2: bad.append("meatballs: %s" % [ids])
			p.wi = 1
			if shot.call().pierce != bp0: bad.append("meatballs changed pierce")
		# every pairing can happen, and how often two random weapons pair
		var hits = {}
		var n = 0; var paired = 0
		var keys: Array = D.WEAPONS.keys().filter(func(k): return D.WEAPONS[k].tier < 6)
		var tags: Array = keys.map(func(k): return D.pair_tags(k))
		for i in keys.size():
			for j in range(i + 1, keys.size()):
				n += 1
				var got = D.pairs_for([keys[i], keys[j]], [tags[i], tags[j]])
				if got.size(): paired += 1
				for x in got: hits[x[0]] = int(hits.get(x[0], 0)) + 1
		for id in D.PAIRS:
			if not hits.has(id): bad.append("%s never happens" % id)
		print("PAIR odds two random weapons pair: %.1f%%  per pairing: %s" % [100.0 * paired / n, hits])
		# the HUD and the announcement, then a weapon on the floor that would pair
		hold.call([plain])
		p.pos += Vector2(0, 300)   # clear of the first room's painted tips
		await _wait(4.0)   # the floor's title gone
		p.weapons = [ice, fire]; p.wi = 0
		await _wait(0.5)
		_grab().save_png(out + "/pair_hud.png")
		p.weapons = [ice]; p.wi = 0
		g.room.pickups.append(g._pickup("weapon", fire, p.pos + Vector2(30, 0), 260.0, Vector2.ZERO, 30.0))
		await _wait(1.2)
		_grab().save_png(out + "/pair_card.png")
		print("PAIR bad=", bad)
		get_tree().quit()
		return
	if "--modtest" in args:   # attachments: a copy offers three that fit, picking fits one, each does its job, 3 at most, sync and save
		var out: String = args[args.find("--modtest") + 1]
		var bad = []
		_start_run()
		await _wait(0.5)
		var g = game
		var p = g.me
		var wk: String = D.WEAPONS.keys().filter(func(k): return D.WEAPONS[k].tier == 1 and g.shoots(k) and D.shot_cost(k) > 0 and D.WEAPONS[k].kind != "sprinkle" and not D.WEAPONS[k].has("lob") and not D.WEAPONS[k].has("charge") and D.WEAPONS[k].keys().size() < 20)[0]
		p.weapons = [wk, "katana"]; p.wi = 0; p.wlv = {}; p.mods = {}; p.energy = 9999.0; p.max_energy = 9999.0
		g.equip_weapon(p, wk); g.equip_weapon(p, wk)
		if g.mod_queue.size() != 2: bad.append("two copies queued %d" % g.mod_queue.size())
		await _wait(0.4)
		if g.state != "mod" or menu.screen != "mods" or g.mod_opts.size() != 3: bad.append("no choice: state %s screen %s opts %s" % [g.state, menu.screen, g.mod_opts])
		await _wait(1.0)   # the cards turn over
		_grab().save_png(out + "/mod_pick.png")
		var pick: String = g.mod_opts[0]
		pick_mod(pick)
		if g.state != "play" or p.mods.get(wk, []) != [pick] or int(p.wlv.get(wk, 0)) != 1: bad.append("picked: %s lv %d" % [p.mods.get(wk, []), int(p.wlv.get(wk, 0))])
		await _wait(0.4)
		if g.state != "mod" or g.mod_opts.has(pick): bad.append("the second pick: %s %s" % [g.state, g.mod_opts])
		pick_mod(g.mod_opts[0])
		await _wait(0.2)
		if g.queue_mod(p, wk) == false: bad.append("a third level refused")
		g.auto_mods()
		if g.queue_mod(p, wk) or p.mods[wk].size() != 3: bad.append("past the top: %s" % [p.mods[wk]])
		await _wait(0.3)
		_grab().save_png(out + "/hud_mods.png")   # the three beside the weapon in the HUD
		for i in 200:
			for m in g.roll_mods(p, "katana"):
				if D.MODS[m].get("shots", false): bad.append("katana offered %s" % m); break
		# each one's effect, on a fresh weapon
		var shot = func(mods: Array) -> Array:
			p.mods = {wk: mods}; p.wlv = {wk: mods.size()}; p.wi = 0; g.pbul.clear(); p.fire_cd = 0.0; p.heat = 0.0
			g.fire_weapon(p)
			return g.pbul.duplicate()
		var b0: Array = shot.call([])
		var base = b0[0]
		var e0 = p.energy; shot.call([]); var c0 = e0 - p.energy
		if absf(shot.call(["whetstone"])[0].dmg - base.dmg * 1.35) > 0.01: bad.append("whetstone")
		shot.call(["gears"])
		if absf(p.fire_cd * (1.0 + D.MODS.gears.v) - 1.0 / (D.WEAPONS[wk].rate * p.rate_mul)) > 0.002: bad.append("gears: cd %.3f" % p.fire_cd)
		e0 = p.energy; shot.call(["eco"])
		if absf((e0 - p.energy) - c0 * 0.6) > 0.01: bad.append("eco: %.2f vs %.2f" % [e0 - p.energy, c0])
		if shot.call(["twin"]).size() != b0.size() + 1: bad.append("twin")
		if not shot.call(["hot"])[0].w.has("burn"): bad.append("hot")
		if shot.call(["frost"])[0].w.get("slow", 0.0) < 1.0: bad.append("frost")
		if shot.call(["skewer"])[0].pierce != base.pierce + 1: bad.append("skewer")
		if shot.call(["rubber"])[0].bounce != base.bounce + 2: bad.append("rubber")
		if shot.call(["lucky"])[0].w.get("crit", 0.0) < 0.2: bad.append("lucky")
		var bb = shot.call(["barrel"])[0]
		if bb.r <= base.r * 1.2: bad.append("barrel")
		if not shot.call(["clip"])[0].w.has("clip"): bad.append("clip")
		p.mods = {wk: ["spice"]}; p.wi = 0; p.ult = 0.0; p.ult_t = 0.0; g.add_ult(p, 1.0); var u1 = p.ult
		p.mods = {}; p.ult = 0.0; g.add_ult(p, 1.0)
		if absf(u1 - p.ult * 1.3) > 0.0001: bad.append("spice: %.4f vs %.4f" % [u1, p.ult])
		p.mods = {}; p.wlv = {wk: 2}; p.weapons = [wk]   # alone, so no pairing adds to it
		if absf(g.lv_dmg(p, wk) - (1.0 + 2 * D.LV_DMG)) > 0.001: bad.append("an old save's levels lost their damage")
		p.mods = {wk: ["whetstone", "eco"]}; p.wlv = {wk: 2}
		var snap: Array = g._snapshot()
		if not "mods" in g.RUN_FIELDS or str(snap).find("whetstone") < 0: bad.append("attachments not synced or saved")
		print("MOD bad=", bad)
		get_tree().quit()
	if "--upgradetest" in args:   # copies level a weapon to +3 with stronger shots, a maxed copy pays tips, drops offer copies, saves keep levels
		var out: String = args[args.find("--upgradetest") + 1]
		var bad = []
		_start_run()
		await _wait(0.3)
		var g = game
		var p = g.me
		p.energy = 9999.0
		for i in 4: g.equip_weapon(p, "honey")
		g.auto_mods()
		if int(p.wlv.get("honey", 0)) != 3 or p.mods.get("honey", []).size() != 3: bad.append("honey is +%d after 3 copies" % p.wlv.get("honey", 0))
		var c0 = g.stats.coins
		g.equip_weapon(p, "honey")
		if int(p.wlv.honey) != 3 or g.stats.coins != c0 + D.MAXED_TIPS: bad.append("maxed copy: +%d, tips +%d" % [p.wlv.honey, g.stats.coins - c0])
		p.wi = p.weapons.find("honey"); g.pbul.clear(); p.fire_cd = 0.0
		g.fire_weapon(p)
		var want = D.WEAPONS.honey.dmg * p.dmg_mul * g.lv_dmg(p, "honey")
		if g.pbul.is_empty() or absf(g.pbul[0].dmg - want) > 0.01: bad.append("+3 shot dmg %s, want %s" % [g.pbul[0].dmg if g.pbul.size() else -1, want])
		if absf(p.fire_cd - 1.0 / (D.WEAPONS.honey.rate * p.rate_mul * g.lv_rate(p, "honey"))) > 0.001: bad.append("+3 fire rate off")
		var copies = 0
		var maxed = 0
		for i in 400:
			var k = g.roll_weapon(0)
			if p.weapons.has(k): copies += 1
			if k == "honey": maxed += 1
		if copies < 12 or copies > 60 or maxed > 0: bad.append("rolls: %d copies, %d maxed ones in 400 (about %d expected)" % [copies, maxed, int(400 * D.UPGRADE_DROP)])
		g.room.pickups.append(g._pickup("weapon", D.CHARS[my_char].weapon, p.pos + Vector2(30, 0), 0.0, Vector2.ZERO, 0.0))
		g.room.pickups[-1].t = 1.0
		await _wait(0.2)
		if p.act == null or p.act.verb != "UPGRADE": bad.append("prompt says %s" % (p.act.verb if p.act else "nothing"))
		_grab().save_png(out + "/upgrade.png")
		g.save_run()
		var sv = Meta.load_run()
		if sv.is_empty() or int(sv.wlv.get("honey", 0)) != 3 or sv.mods.get("honey", []).size() != 3: bad.append("level or attachments not saved")
		print("UPGRADE bad=", bad)
		get_tree().quit()
	if "--secrettest" in args:   # find a floor with a cracked wall, shoot it open, step into the treasure room
		var out: String = args[args.find("--secrettest") + 1]
		var bad = []
		_start_run()
		await _wait(0.3)
		var g = game
		var host = null
		var floors = 0
		for n in 20:
			g.start_floor(n / 5, n % 5)
			floors += 1
			for r in g.rooms:
				if r.secret != "": host = r
			if host: break
		if host == null:
			bad.append("no secret room in 20 floors")
		else:
			var dir: String = host.secret
			var sr = host.doors[dir]
			g.enter_room(host, ""); host.pending_lock = false; host.cleared = true
			g.enemies.clear(); g.me.hp = 99
			var mid = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
			g.me.pos = g.secret_center() + (mid - g.secret_center()).normalized() * 70   # right up to the wall, nothing in between
			await _wait(2.8)
			if sr.seen: bad.append("secret room on the map before it was found")
			_grab().save_png(out + "/secret_0_cracked.png")
			for i in 14:   # real ketchup shots at the cracked wall
				var b = Game.Bullet.new()
				var to = g.secret_center() if host.secret != "" else g.me.pos
				b.pos = g.me.pos + Vector2(0, -18); b.vel = (to - b.pos).normalized() * 560; b.r = 6.0; b.r0 = 6.0
				b.dmg = 1.0; b.dmg_mul = 1.0; b.life = 2.0; b.kind = "blob"; b.key = "ketchup"; b.w = D.WEAPONS.ketchup; b.col = Color("#ef4b3f"); b.owner = g.me
				g.pbul.append(b)
				await _wait(0.15)
			await _wait(0.6)
			if host.secret != "" or g.room.tiles[World.door_tiles(dir)[0]] != D.T_DOOR: bad.append("wall still standing (hp %s)" % host.secret_hp)
			if not sr.seen: bad.append("secret room not on the map after opening")
			_grab().save_png(out + "/secret_1_open.png")
			var sv = Meta.load_run()
			if sv.is_empty() or sv.rooms[host.idx][10] != "": bad.append("opened wall not saved")
			g.enter_room(sr, dir)
			await _wait(0.8)
			if g.room.chest == null or g.room.chest.tier != "boss": bad.append("no golden chest inside")
			_grab().save_png(out + "/secret_2_inside.png")
		print("SECRET bad=", bad, " floors searched=", floors)
		get_tree().quit()
	if "--sushitest" in args:   # the Sushi Bar: its four veggies, then Kraken Maki's tentacles, ink and phase two; saves shots to <dir>
		var out: String = args[args.find("--sushitest") + 1]
		var bad = []
		_start_run()
		var g = game
		g.start_floor(3)
		if g.theme.key != "sushi": bad.append("kitchen 4 is " + g.theme.key)
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(2.8)   # past the floor banner
		g.me.hp = 99; g.me.max_hp = 99
		var c = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
		g.me.pos = c
		g.pets.clear()   # the pet would chop the test veggies
		var oc = g.spawn_enemy("octopus", c + Vector2(-260, 0)); oc.state = "idle"; oc.cd = 0.0
		var mk = g.spawn_enemy("maki", c + Vector2(0, -150)); mk.state = "idle"
		var sh = g.spawn_enemy("shrimp", c + Vector2(220, 60)); sh.state = "idle"; sh.cd = 0.0
		var mk0: Vector2 = mk.pos
		var seen = {}
		for i in 60:   # up to 6 s
			await _wait(0.1)
			if g.hazards.any(func(h): return h.get("ink", false)): seen.ink = true
			if g.ebul.any(func(b): return b.kind == "rice"): seen.rice = true
			if sh.state == "spring": seen.spring = true
			if i == 25: _grab().save_png(out + "/sushi_0_veggies.png")
		if not seen.has("spring"):   # a counter between them (random layout) kept it from leaping, or the pet chopped it: start a curl ourselves
			if sh.dead: sh = g.spawn_enemy("shrimp", c + Vector2(120, 0))
			sh.state = "curl"; sh.st = 0.0
			for f in 20:   # every frame: a leap into that counter is over in a frame or two
				await get_tree().process_frame
				if sh.state == "spring": seen.spring = true
		if mk.pos.distance_to(mk0) < 20: bad.append("maki did not roll")
		if not seen.has("rice"):   # counters hid every bounce from the chef: roll it into the wall right beside the chef
			var corner = Vector2(2.5 * D.TILE, 2.5 * D.TILE)
			g.me.pos = corner + Vector2(0, 30); g.me.iframes = 2.0
			if mk.dead: mk = g.spawn_enemy("maki", corner + Vector2(70, 0))
			mk.pos = corner + Vector2(70, 0); mk.dir = PI; mk.cd = 0.0; mk.state = "idle"
			for f in 60:
				await get_tree().process_frame
				if g.ebul.any(func(b): return b.kind == "rice"): seen.rice = true
			g.me.pos = c
		for k in ["ink", "rice", "spring"]:
			if not seen.has(k): bad.append("never saw " + k)
		var puddles = g.hazards.filter(func(h): return h.get("ink", false))
		if not puddles.is_empty():
			puddles.sort_custom(func(a, b): return a.life > b.life)   # the freshest one, and no hit to knock the chef off it
			g.me.pos = puddles[0].pos; g.me.iframes = 1.0
			await _wait(0.2)
			if g.me.ink_t <= 0: bad.append("ink did not slow the chef")
		g.me.pos = c
		var pf = g.spawn_enemy("puffer", c + Vector2(0, 260)); pf.state = "idle"   # too far to puff up on its own
		await _wait(0.3)
		if pf.dead or pf.state != "idle": bad.append("the pufferfish puffed from afar")
		var spines0 = g.ebul.filter(func(b): return b.kind == "spine").size()
		g.damage_enemy(pf, 999.0, Vector2.ZERO, false, g.me)
		if g.ebul.filter(func(b): return b.kind == "spine").size() < spines0 + 10: bad.append("the pufferfish burst without spines")   # counted at once: by a wall some die within frames
		await _wait(0.05)
		g.start_floor(3, D.FLOORS_PER_KITCHEN - 1)
		for r in g.rooms:
			if r.type == "boss": g.enter_room(r, ""); g.lock_room(); break
		await _wait(5.5)
		var b = g.boss
		if b == null or b.kind != "kraken": bad.append("no Kraken Maki")
		else:
			g.me.hp = 99; g.me.max_hp = 99
			for e in g.enemies: g.kill_enemy(e, true)
			g.enemies.clear()
			b.queue = ["tentacles"]; b.state = "idle"; b.st = 0.0
			await _wait(0.5)
			if b.atk != "tentacles" or Bosses.tentacle_lines(b).size() != 4: bad.append("no tentacle warning")
			_grab().save_png(out + "/sushi_1_warning.png")
			g.me.iframes = 0.0
			await _wait(0.55)
			_grab().save_png(out + "/sushi_2_lash.png")
			if g.me.iframes <= 0 and g.me.hp >= 99: bad.append("the tentacle aimed at the chef missed")
			await _wait(1.5)
			g.hazards.clear()
			b.queue = ["ink"]; b.state = "idle"; b.st = 0.0
			await _wait(2.0)
			if not g.hazards.any(func(h): return h.get("ink", false)): bad.append("the boss's ink left no puddles")
			b.hp = b.max_hp * 0.49
			await _wait(2.5)
			if not b.phase2 or Snd._song != "boss_p2": bad.append("phase two or its music did not start")
			if Bosses.tentacle_lines(b).size() != 6: bad.append("phase two has %d tentacles" % Bosses.tentacle_lines(b).size())
		print("SUSHI bad=", bad)
		get_tree().quit()
	if "--cooktest" in args:   # "Cook what you chop": an elite drops two ingredients, they fly to the pantry, a full shelf waits, a saved run keeps them
		var out: String = args[args.find("--cooktest") + 1]
		var bad = []
		_start_run()
		var g = game
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(2.8)   # past the floor banner
		var c = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
		g.me.pos = c; g.me.hp = 99; g.me.max_hp = 99
		var e = g.spawn_enemy("tomato", c + Vector2(60, 0), true); e.state = "idle"
		e.etrait = ""; e.shield = 0   # no trait: a shield or a Volatile fuse would hold the drop back
		g.damage_enemy(e, 999.0, Vector2.ZERO, false, g.me)
		var drops = g.room.pickups.filter(func(k): return k.type == "ingredient")
		if drops.size() != 2 or drops.any(func(k): return k.id != "veg"): bad.append("an elite tomato dropped %s" % [drops.map(func(k): return k.id)])
		await _wait(1.2)
		_grab().save_png(out + "/pantry.png")
		if int(g.pantry().get("veg", 0)) != 2: bad.append("pantry has %s" % g.pantry())
		g.pantry()["veg"] = D.PANTRY_MAX
		g.drop_ingredients(g.me.pos, "veg", 1)
		await _wait(1.0)
		if int(g.pantry().veg) != D.PANTRY_MAX or g.room.pickups.filter(func(k): return k.type == "ingredient").size() != 0: bad.append("a full shelf still dropped an ingredient")
		g.pantry()["veg"] = D.PANTRY_MAX - 1
		g.drop_ingredients(g.me.pos, "veg", 2)
		if g.room.pickups.filter(func(k): return k.type == "ingredient").size() != 1: bad.append("one spot left on the shelf but %d dropped" % g.room.pickups.filter(func(k): return k.type == "ingredient").size())
		g.room.pickups = g.room.pickups.filter(func(k): return k.type != "ingredient"); g.pantry()["veg"] = D.PANTRY_MAX
		g.save_run()
		if int(Meta.load_run().get("stats", {}).get("pantry", {}).get("veg", 0)) != D.PANTRY_MAX: bad.append("the saved run lost the pantry")
		# the stove in the exit room: fill the pot through the screen, cook, the dish feeds the chef and the stove is spent;
		# a dish never cooked before shows as ??? and pays Cookbook stars once
		Meta.cookbook.erase("salsa")
		if D.dish_for(["veg", "spice", "veg"]).id != "salsa" or D.dish_for(["sweet", "spice", "greens"]).id != "stew": bad.append("dish combos mixed up")
		var ex = g.rooms.filter(func(r): return r.type == "exit")[0]
		g.enter_room(ex, "")
		await _wait(0.5)
		if ex.stove == null: bad.append("no stove in the exit room")
		else:
			g.me.pos = Vector2(ex.stove.x, ex.stove.y + 40)
			g.pantry()["spice"] = 2
			await _wait(0.3)
			if g.me.act == null or g.me.act.kind != "stove": bad.append("no COOK prompt by the stove")
			g.open_stove(g.me)
			await _wait(0.5)
			if menu.screen != "stove": bad.append("the stove screen did not open")
			menu._stove_add("veg"); menu._stove_add("spice"); menu._stove_add("veg")
			await _wait(0.6)
			_grab().save_png(out + "/stove.png")
			if not menu._stove.name.text.begins_with("???"): bad.append("an uncooked dish shows as %s" % menu._stove.name.text)
			var rate0: float = g.me.rate_mul
			var stars0: int = Meta.stars
			cook(menu._pot.duplicate())
			await _wait(0.4)
			if g.state != "play" or menu.screen == "stove": bad.append("still at the stove after cooking")
			if not ex.stove.used or absf(g.me.rate_mul - rate0 * 1.06) > 0.001: bad.append("salsa did not take: rate %s" % g.me.rate_mul)
			if int(g.pantry().veg) != D.PANTRY_MAX - 2 or int(g.pantry().spice) != 1: bad.append("pantry after cooking: %s" % g.pantry())
			if int(Meta.cookbook.get("salsa", 0)) != 1 or Meta.stars != stars0 + Meta.COOK_STARS: bad.append("cookbook %s, stars %d -> %d" % [Meta.cookbook, stars0, Meta.stars])
			g.open_stove(g.me)
			if g.state == "cook": bad.append("a used stove opened again")
			_grab().save_png(out + "/stove_used.png")
			menu.show_cookbook()
			await _wait(0.8)
			_grab().save_png(out + "/cookbook.png")
			menu.show_stove(true); menu._pot = ["spice", "veg", "veg"]; menu._stove_refresh()   # a known dish: its effect as a pill
			await _wait(0.6)
			if menu._stove.chips.get_child_count() != 1: bad.append("known dish shows %d pills" % menu._stove.chips.get_child_count())
			_grab().save_png(out + "/stove_known.png")
			menu.hide_all()
		print("COOK bad=", bad)
		get_tree().quit()
	if "--sushiguntest" in args:   # the Sushi Bar guns' new tricks: ink puddles, deeper sashimi cuts, the nori wall
		var bad = []
		_start_run()
		var g = game
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(2.8)   # past the floor banner
		var c = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
		g.me.pos = c; g.me.hp = 99; g.me.max_hp = 99; g.me.energy = 99999.0
		for i in cr.tiles.size():   # some layouts put a counter on the row between the chef and the cone
			if cr.tiles[i] == D.T_COUNTER or cr.tiles[i] == D.T_PROP: cr.tiles[i] = D.T_FLOOR
		cr.props = []
		var cone = g.spawn_enemy("cone", c + Vector2(170, 0)); cone.state = "idle"; cone.hp = 9999.0; cone.max_hp = 9999.0; cone.cd = 99.0
		g.me.weapons = ["squidink"]; g.me.wi = 0
		test_fire = true
		await _wait(0.5)
		test_fire = false
		await _wait(0.3)
		if not g.pbul.any(func(b): return b.kind == "puddle"): bad.append("no ink puddle")
		elif cone.slow_t <= 0: bad.append("the puddle did not slow the veggie")
		g.pbul.clear(); g.ramp.clear()
		g.me.weapons = ["sashimi"]; g.me.wi = 0
		test_fire = true
		await _wait(1.0)
		test_fire = false
		if g.ramp.get(cone, [0.0])[0] < 0.5: bad.append("sashimi cuts did not stack: %s" % g.ramp.get(cone, [0.0])[0])
		g.pbul.clear()
		g.me.weapons = ["nori"]; g.me.wi = 0; g.me.fire_cd = 0.0
		test_fire = true
		await _wait(0.15)
		test_fire = false
		await _wait(0.8)
		var walls = g.pbul.filter(func(b): return b.key == "nori")
		if walls.is_empty(): bad.append("no nori wall")
		else:
			g.ebul.clear()
			g.eshoot(walls[0].pos + Vector2(90, 0), PI, 200, "tear")
			await _wait(0.7)
			if not g.ebul.is_empty(): bad.append("a veggie shot went through the nori wall")
		print("SUSHIGUNS bad=", bad)
		get_tree().quit()
	if "--vegtest" in args:   # tougher veggies: more hp, they hop aside from shots aimed straight at them, and warn before attacking
		var out: String = args[args.find("--vegtest") + 1]
		var bad = []
		_start_run()
		var g = game
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(2.8)
		g.demo_zoom = 1.6; g.me.hp = 99; g.me.max_hp = 99
		var c = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
		g.me.pos = c + Vector2(-160, 0)
		var tom = g.spawn_enemy("tomato", c)
		if absf(tom.max_hp - D.ENEMY.tomato.hp * g.hp_scale() * D.VEG_HP_MUL) > 0.01: bad.append("tomato hp not x VEG_HP_MUL")
		var cone = g.spawn_enemy("cone", c + Vector2(0, 200))
		if absf(cone.max_hp - D.ENEMY.cone.hp * g.hp_scale()) > 0.01: bad.append("cone (never dodges) got the extra hp")
		cone.dead = true
		g.fi = 4
		var dodged = 0
		for i in 20:
			g.pbul.clear(); tom.state = "idle"; tom.dodge_t = 0.0; tom.dodge_cd = 0.0; tom.pos = g.me.pos + Vector2(150, 0)
			g.me.aim = 0.0; g.me.fire_cd = 0.0; g.fire_weapon(g.me)
			g._try_dodge(tom)
			if tom.dodge_t > 0: dodged += 1
		if dodged < 4 or dodged > 18: bad.append("dodged %d of 20 at a %.2f chance" % [dodged, D.DODGE_CHANCE[4]])
		g.pbul.clear(); tom.state = "idle"; tom.dodge_cd = 0.0; tom.pos = g.me.pos + Vector2(150, 0)
		var y0 = tom.pos.y
		while tom.dodge_t <= 0:
			g.pbul.clear(); tom.dodge_cd = 0.0; g.me.fire_cd = 0.0; g.fire_weapon(g.me); g._try_dodge(tom)
		g.pbul.clear()
		await _wait(0.25)
		if absf(tom.pos.y - y0) < 25: bad.append("the dodge didn't move it aside (%.1f)" % absf(tom.pos.y - y0))
		g.fi = 0
		g.pbul.clear(); tom.pos = c + Vector2(-40, -60); tom.tame = true; tom.state = "wind"; tom.st = 0.4
		var car = g.spawn_enemy("carrot", c + Vector2(120, 60)); car.tame = true
		await _wait(0.8)
		car.state = "aim"; car.st = 0.6; car.aim_a = (g.me.pos + Vector2(0, -14) - car.pos - Vector2(0, -18)).angle()
		await _wait(0.1)
		_grab().save_png(out + "/veg_warn.png")
		var seen = {}   # the old kitchens each have their own crowd: no veggie in two of their pools (the new areas mix)
		for k in D.SLOT_AREAS.size():
			for ty in D.FLOOR_POOL[k]:
				if seen.has(ty) and seen[ty] != k: bad.append("%s is in kitchens %d and %d" % [ty, seen[ty], k])
				seen[ty] = k
		for ty in ["garlic", "cob", "lobster"]:
			if not D.GUIDE.has(ty) or not D.INGREDIENT_OF.has(ty): bad.append(ty + " has no Guide page / ingredient")
		for e in g.enemies: e.dead = true
		g.enemies = []; g.ebul.clear()
		for ty in ["garlic", "cob"]:   # each fires its volley
			var v = g.spawn_enemy(ty, g.me.pos + Vector2(220, 0)); v.state = "idle"; v.cd = 0.0
			var shots = 0
			for i in 120:
				var n0 = g.ebul.size()
				EnemyAI.run(g, v, 1.0 / 60.0, g.me, g.me.pos - v.pos, v.pos.distance_to(g.me.pos))
				shots += g.ebul.size() - n0
			if shots < 6: bad.append("%s fired only %d shots in 2 s" % [ty, shots])
			v.dead = true; g.ebul.clear()
		g.enemies = []
		var lob = g.spawn_enemy("lobster", g.me.pos + Vector2(160, 0)); lob.state = "idle"; lob.dir = PI   # facing the chef
		g.pbul.clear(); g.me.aim = 0.0; g.me.fire_cd = 0.0; g.fire_weapon(g.me)
		var b = g.pbul[0]
		var hp0 = lob.hp
		if not g.lobster_blocks(lob, b): bad.append("lobster didn't block a shot at its claws")
		lob.dir = 0.0   # its back to the chef
		if g.lobster_blocks(lob, b): bad.append("lobster blocked a shot in the back")
		lob.dir = PI; lob.state = "open"
		if g.lobster_blocks(lob, b): bad.append("lobster blocked with its claws open")
		lob.state = "idle"; lob.dir = PI; g.pbul.clear(); lob.pos = g.me.pos + Vector2(120, 0)
		for i in 3:
			g.me.fire_cd = 0.0; g.fire_weapon(g.me)
			await _wait(0.35)
		if lob.hp < hp0: bad.append("shots got through the lobster's claws")
		lob.tame = true; lob.pos = c + Vector2(60, 40)
		var gar = g.spawn_enemy("garlic", c + Vector2(-90, 60)); gar.tame = true; gar.state = "spin"
		var cob = g.spawn_enemy("cob", c + Vector2(150, -40)); cob.tame = true; cob.state = "heat"; cob.st = 0.5
		g.me.pos = c + Vector2(-200, -40)
		await _wait(1.0)
		_grab().save_png(out + "/veg_new.png")
		g.hard_veg = false
		var t2 = g.spawn_enemy("tomato", c + Vector2(0, 100))
		if absf(t2.max_hp - D.ENEMY.tomato.hp * g.hp_scale()) > 0.01: bad.append("hard_veg off still gave extra hp")
		print("VEG bad=", bad)
		get_tree().quit()
	if "--mimictest" in args:   # a mimic chest: walk up, it bites, the room locks, chop it, loot and the doors open again
		var out: String = args[args.find("--mimictest") + 1]
		var bad = []
		_start_run()
		var g = game
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(0.3)
		g.demo_zoom = 1.8; g.me.hp = 99; g.me.max_hp = 99
		var c = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
		g.me.pos = c + Vector2(110, 80)
		g.room.chest = {"x": c.x, "y": c.y + 14, "open": false, "t": 0.0, "tier": "room", "mimic": true}
		await _wait(2.8)   # past the floor banner
		_grab().save_png(out + "/mimic_0_chest.png")
		g.me.pos = c + Vector2(0, 60)
		await _wait(0.4)
		var m = g.enemies.filter(func(e): return e.type == "mimic")
		if m.is_empty() or not g.room.locked or not g.room.ambush: bad.append("no mimic / room not locked")
		_grab().save_png(out + "/mimic_1_reveal.png")
		if not m.is_empty():   # pose it for the camera: chomping, then crouched to leap
			g.me.pos = c + Vector2(110, 80); m[0].pos = c + Vector2(0, 20); m[0].tame = true   # tame: it holds still but still animates
			await _wait(2.4)
			_grab().save_png(out + "/mimic_2_chomp.png")
			m[0].state = "crouch"; m[0].st = 9.0
			await _wait(0.2)
			_grab().save_png(out + "/mimic_3_crouch.png")
			m[0].state = "leap"; m[0].st = 9.0
			await _wait(0.1)
			_grab().save_png(out + "/mimic_4_leap.png")
		if not m.is_empty():
			m[0].tame = false
			g.damage_enemy(m[0], 999.0, Vector2.ZERO, false, g.me)
			await _wait(0.3)
			if g.room.pickups.filter(func(k): return k.type == "weapon").is_empty(): bad.append("mimic dropped no weapon")
			if g.room.locked or g.room.ambush: bad.append("room still locked after the mimic died")
		print("MIMIC bad=", bad)
		get_tree().quit()
	if "--combotest" in args:   # chop a quick chain: tiers announce and pay, the chain breaks on time; --combotest <dir> saves the meter
		var out: String = args[args.find("--combotest") + 1]
		var bad = []
		_start_run()
		var g = game
		for r in g.rooms:
			if r.type == "combat": g.enter_room(r, ""); r.pending_lock = false; break
		await _wait(0.3)
		g.enemies.clear()
		var got = {}
		for i in 12:
			var e = _test_veg(g.me.pos + Vector2(120, -40 + i * 6))
			e.tame = true; e.hp = 0.5
			g.damage_enemy(e, 1.0, Vector2.ZERO, false, g.me)
			for tx in g.texts: got[tx.txt] = true
			await _wait(0.25)
		if g.combo != 12: bad.append("combo is %d after 12 quick kills" % g.combo)
		if not got.has("x5 NICE!") or not got.has("x10 GREAT!"): bad.append("tiers not announced: %s" % got.keys())
		_grab().save_png(out + "/combo.png")
		await _wait(D.COMBO_TIME + 0.3)
		if g.combo != 0: bad.append("chain did not break after the timer")
		if int(g.stats.combo) != 12 or Meta._mission_stat("combo:10", g.stats, false, false) != 1: bad.append("best combo not recorded: %s" % g.stats.combo)
		print("COMBO bad=", bad)
		get_tree().quit()
	if "--pettest" in args:   # each pet does its job with the chef standing still; --pettest <dir> saves a close-up of each
		var out: String = args[args.find("--pettest") + 1]
		var bad = []
		_start_run()
		var g = game
		for r in g.rooms:
			if r.type == "combat": g.enter_room(r, ""); r.pending_lock = false; break
		await _wait(0.3)
		g.demo_zoom = 2.2; g.me.hp = 99; g.me.max_hp = 99
		for id in D.PETS:
			g.enemies.clear(); g.ebul.clear(); g.room.pickups.clear()
			g.me.pet = id; g.pets = [Pets.make(g.me)]
			var c: Vector2 = g.me.pos
			match id:
				"peep":
					var c0 = g.stats.coins
					g.drop_coins(c + Vector2(190, 40), 3)
					await _wait(4.0)
					if g.stats.coins - c0 < 3: bad.append("peep fetched %d of 3 coins" % (g.stats.coins - c0))
				"whisk", "buzz":
					var e = _test_veg(c + Vector2(150, -20))   # close enough that a random pillar is rarely in the way
					e.tame = true
					await _wait(3.0)
					if e.hp >= e.max_hp: bad.append(id + " never hit the veggie")
				"shelly":
					g.me.hp = 6; g.me.iframes = 0.0
					g.eshoot(c + Vector2(220, -14), PI, 260, "tear")
					await _wait(1.2)
					if g.me.hp != 6: bad.append("shelly let the bullet through")
			_grab().save_png("%s/pet_%s.png" % [out, id])
		print("PETS bad=", bad)
		get_tree().quit()
	if "--codextest" in args:   # finding weapons fills the codex and pays stars once; --codextest <dir> saves shots of the screen
		var out: String = args[args.find("--codextest") + 1]
		var bad = []
		var keep = [Meta.codex.duplicate(), Meta.stars]
		Meta.codex = {}
		_start_run()
		await _wait(0.3)
		var s0 = Meta.stars
		if not Meta.codex.has(D.CHARS[my_char].weapon): bad.append("starting weapon not in the codex")
		game.equip_weapon(game.me, "meteor")
		if Meta.codex.get("meteor", 0) != 1 or Meta.stars != s0 + Meta.CODEX_STARS: bad.append("first meteor: %s, stars +%d" % [Meta.codex.get("meteor"), Meta.stars - s0])
		game.equip_weapon(game.me, "meteor")
		if Meta.codex.get("meteor", 0) != 1 or Meta.stars != s0 + Meta.CODEX_STARS: bad.append("second meteor in one run counted again or paid (user: once a run)")
		Meta.run_found.clear()   # as a new run does
		game.equip_weapon(game.me, "meteor")
		if Meta.codex.get("meteor", 0) != 2 or Meta.stars != s0 + Meta.CODEX_STARS: bad.append("meteor in the next run paid again or wasn't counted")
		for k in ["gum", "drone", "ghost", "honey", "goldegg", "tesla"]: game.equip_weapon(game.me, k)
		var saved = JSON.parse_string(FileAccess.get_file_as_string("user://meta.json"))
		if not saved.get("codex", {}).has("drone"): bad.append("codex not saved")
		leave_to_title()
		await _wait(0.3)
		menu.show_codex()
		await _wait(0.8)
		_grab().save_png(out + "/codex.png")
		menu._codex_show("drone")
		await _wait(0.3)
		_grab().save_png(out + "/codex_drone.png")
		menu._codex_show("tesla")   # its effect icons under the pills
		await _wait(0.3)
		_grab().save_png(out + "/codex_fx.png")
		if D.effects(D.WEAPONS.cocoa) != ["ice"] or D.effects(D.WEAPONS.sprout) != ["bounce"] or not D.effects(D.WEAPONS.tesla).has("chain"): bad.append("weapon effect icons: %s %s %s" % [D.effects(D.WEAPONS.cocoa), D.effects(D.WEAPONS.sprout), D.effects(D.WEAPONS.tesla)])
		# the grid scrolls under a finger (a phone sends touches, not mouse), down to the last (mythic) weapons
		var sc: ScrollContainer = menu.find_children("*", "ScrollContainer", true, false)[0]
		await _swipe(_mid_cell(sc), -300)
		var top = int(sc.get_v_scroll_bar().max_value - sc.get_v_scroll_bar().page)   # as far down as it goes
		if sc.scroll_vertical < mini(250, top): bad.append("the weapon grid didn't scroll under a finger (%d of %d)" % [sc.scroll_vertical, top])
		# a tap leaves the list where it was, and no description, long or short, reshapes the page (user)
		var y0: int = sc.scroll_vertical
		await _swipe(_mid_cell(sc), 0)
		await _wait(0.2)
		if absi(sc.scroll_vertical - y0) > 40: bad.append("a tap moved the codex list (%d to %d)" % [y0, sc.scroll_vertical])
		var kc = Meta.codex; Meta.codex = {}
		for k in D.WEAPONS: Meta.codex[k] = 1
		var r0: Rect2 = sc.get_global_rect()
		var moved = []
		for k in D.WEAPONS:
			menu._codex_show(k)
			await get_tree().process_frame
			await get_tree().process_frame
			if not sc.get_global_rect().is_equal_approx(r0): moved.append(k)
		Meta.codex = kc
		if moved.size(): bad.append("these descriptions reshape the codex: %s" % [moved.slice(0, 6)])
		await _swipe(_mid_cell(sc), 120)
		if sc.scroll_vertical > 200: bad.append("the grid didn't scroll back up (%d)" % sc.scroll_vertical)
		sc.scroll_vertical = 100000
		await _wait(0.3)
		var last: Control = sc.get_child(0).get_child(-1)
		if not sc.get_global_rect().grow(1).encloses(last.get_global_rect()): bad.append("the last weapon can't be scrolled into view")
		_grab().save_png(out + "/codex_bottom.png")
		# building at the workbench keeps the list where it was (user: it jumped back to the top)
		var craft0 = Meta.craft; Meta.craft = ""; Meta.stars = 99999
		var dr0 = int(Meta.codex.get("drone", 0)); Meta.codex.drone = 99   # found often enough to build
		menu.show_workbench()
		await _wait(0.5)
		var wsc: ScrollContainer = menu.find_children("*", "ScrollContainer", true, false)[0]
		wsc.scroll_vertical = 200
		await _wait(0.1)
		var wy: int = wsc.scroll_vertical
		menu._build("drone")
		await _wait(0.3)
		wsc = menu.find_children("*", "ScrollContainer", true, false)[0]
		if Meta.craft != "drone" or absi(wsc.scroll_vertical - wy) > 40: bad.append("building: craft %s, list %d to %d" % [Meta.craft, wy, wsc.scroll_vertical])
		_grab().save_png(out + "/bench_built.png")
		Meta.craft = craft0
		if dr0 > 0: Meta.codex.drone = dr0
		else: Meta.codex.erase("drone")
		# five taps on the logo open the Test Kitchen; its grid and perk list scroll too, and a swipe doesn't take the weapon it started on
		leave_to_title()
		await _wait(0.3)
		var logo: Label = menu.find_children("*", "Label", true, false).filter(func(l): return l.text == "CHAOS!")[0]
		for i in 5: await _swipe(logo.get_global_rect().get_center(), 0)
		if menu.screen != "test": bad.append("5 taps on the logo didn't open the Test Kitchen (screen %s)" % menu.screen); open_test()
		await _wait(0.5)
		await _swipe(menu._test_cells.values()[0].get_global_rect().get_center(), 0)   # a tap still takes a weapon
		if test_kit.weapons.size() != 1: bad.append("a tap took weapons %s" % [test_kit.weapons])
		for s2 in menu.find_children("*", "ScrollContainer", true, false):
			await _swipe(_mid_cell(s2), -200)
			var low = int(s2.get_v_scroll_bar().max_value - s2.get_v_scroll_bar().page)   # --headless has a taller screen: the grid may fit
			if s2.scroll_vertical < mini(150, low): bad.append("a Test Kitchen list didn't scroll (%d of %d)" % [s2.scroll_vertical, low])
		if test_kit.weapons.size() != 1 or test_kit.perks.values().any(func(n): return n > 0): bad.append("a swipe took %s %s" % [test_kit.weapons, test_kit.perks])
		test_kit.weapons.clear()
		leave_to_title()
		Meta.codex = keep[0]; Meta.stars = keep[1]; Meta.save()
		print("CODEX bad=", bad)
		get_tree().quit()
	if "--loretest" in args:   # the story: its pages open the first PLAY, every boss has a line, the win screen tells the end
		var out: String = args[args.find("--loretest") + 1]
		var bad = []
		var seen0: bool = Meta.lore_seen
		Meta.lore_seen = false
		leave_to_title()
		await _wait(0.3)
		var press = func(txt: String):
			var bs = menu.find_children("*", "Button", true, false).filter(func(b): return b.text == txt and b.is_visible_in_tree())
			if bs.is_empty(): bad.append("no %s button on %s" % [txt, menu.screen]); return
			bs[0].pressed.emit()
		press.call("PLAY" if Meta.load_run().is_empty() else "NEW RUN")
		await _wait(0.4)
		if menu.screen != "lore": bad.append("the first PLAY didn't open the story (screen %s)" % menu.screen)
		_grab().save_png(out + "/lore_1.png")
		for i in D.LORE.size() - 1:
			press.call("Next")
			await _wait(0.3)
			_grab().save_png(out + "/lore_%d.png" % (i + 2))
		press.call("Let's cook!")
		await _wait(0.5)
		if not in_lobby or not Meta.lore_seen: bad.append("after the story: lobby %s, seen %s" % [in_lobby, Meta.lore_seen])
		leave_to_title()
		await _wait(0.3)
		press.call("PLAY" if Meta.load_run().is_empty() else "NEW RUN")
		await _wait(0.4)
		if not in_lobby: bad.append("the second PLAY showed the story again")
		leave_to_title()
		await _wait(0.3)
		menu.show_codex()
		await _wait(0.3)
		press.call("Story")
		await _wait(0.3)
		if menu.screen != "lore": bad.append("the Codex's Story button didn't open it")
		press.call("Skip")
		await _wait(0.3)
		if menu.screen != "codex": bad.append("skipping the story from the Codex went to %s" % menu.screen)
		for bd in D.BOSS_DEF:
			if D.BOSS_LINES.get(bd.name, "") == "": bad.append("%s has no line" % bd.name)
		_start_run()
		await _wait(0.3)
		game.start_floor(0, D.FLOORS_PER_KITCHEN - 1)
		await _wait(0.3)
		Bosses.spawn(game)
		await _wait(2.0)
		_grab().save_png(out + "/lore_boss.png")
		leave_to_title()
		await _wait(0.3)
		menu.show_end(true, {"kills": 900, "combo": 30, "bosses": D.BOSS_DEF.size(), "time": 1500.0, "floor": 15}, false)
		await _wait(0.4)
		_grab().save_png(out + "/lore_end.png")
		if not menu.find_children("*", "Label", true, false).any(func(l): return l.text == D.LORE_END): bad.append("the win screen has no ending")
		Meta.lore_seen = seen0; Meta.save()
		print("LORE bad=", bad)
		get_tree().quit()
	if "--musictest" in args:   # a scene's song loops for as long as the scene lasts; a song change never dips the loudness
		var bad = []
		Snd.play("diner")
		await _wait(Snd.SWAP + 0.3)
		var pl: AudioStreamPlayer = Snd._music
		pl.seek(pl.stream.get_length() - 0.5)
		await _wait(1.0)
		if Snd.cur != "diner" or Snd._music != pl or not pl.playing or pl.get_playback_position() > 2.0: bad.append("diner didn't loop (%s at %.1f)" % [Snd.cur, pl.get_playback_position()])
		Snd.play("chili")
		var low = 9.0
		for i in 20:   # summed power of the two songs through the crossfade
			await _wait(Snd.SWAP / 20.0)
			var pw = pow(db_to_linear(Snd._music.volume_db), 2) + (pow(db_to_linear(Snd._music2.volume_db), 2) if Snd._music2.playing else 0.0)
			low = minf(low, pw)
		await _wait(0.3)
		if low < 0.8: bad.append("the swap dipped (power %.2f)" % low)
		if Snd.cur != "chili" or not Snd._music.playing or absf(Snd._music.volume_db) > 0.1: bad.append("chili not at full volume (%s %.1f dB)" % [Snd.cur, Snd._music.volume_db])
		if Snd._music2.playing: bad.append("diner still playing after the swap")
		Snd.play("menu"); Snd.play("menu")
		if Snd.cur != "menu": bad.append("asking twice restarted the song")
		print("MUSIC bad=", bad)
		get_tree().quit()
	if "--halltest" in args:   # walk down a corridor into the next room and back: no fade, no jump; --halltest <dir> saves shots
		var out: String = args[args.find("--halltest") + 1]
		var bad = []
		_start_run()
		var g = game
		await _wait(0.3)
		var a: World.Room = g.room
		var world = func() -> Vector2: return Vector2(g.room.gx, g.room.gy) * World.stride() + g.me.pos
		var wcam = func() -> Vector2: return Vector2(g.room.gx, g.room.gy) * World.stride() + g.cam.position
		var step = 0.0
		var cstep = 0.0
		for run in a.doors.size() * 2:   # out of every door of the first room and back: down the middle, then hugging a corridor wall
			var d: String = a.doors.keys()[run / 2]
			var hug = run % 2 == 1   # a chef along the wall of an east/west corridor used to be thrown back to the door, the screen with it
			var b: World.Room = a.doors[d]
			b.cleared = true   # no lock-in: the walk back needs the door open
			g.me.pos = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
			if hug and (d == "E" or d == "W"): g.me.pos.y = (D.CY - 1) * D.TILE + D.FOOT_RY + 1
			elif hug: g.me.pos.x = (D.CX - 1) * D.TILE + g.me.r + 1
			g.snap_camera()
			var shot = hug
			for leg in [[d, b], [World.OPP[d], a]]:
				test_move = Vector2(World.DIRS[leg[0]])
				var p0 = world.call()
				var c0 = wcam.call()
				for f in 300:
					await get_tree().process_frame
					if g.trans != null: bad.append("faded to black")
					step = maxf(step, world.call().distance_to(p0)); p0 = world.call()
					cstep = maxf(cstep, wcam.call().distance_to(c0)); c0 = wcam.call()
					if out != "" and not shot and g.room == b and not g._inside(g.me.pos, 0):
						shot = true; await _wait(0.1); _grab().save_png(out + "/hall_%s.png" % d); p0 = world.call(); c0 = wcam.call()
					if g.room == leg[1] and g._inside(g.me.pos, g.me.r): break
				if g.room != leg[1]: bad.append("walking %s never got to room %d (in %d at %s)" % [leg[0], leg[1].idx, g.room.idx, g.me.pos])
			if not b.visited: bad.append("room %s not visited" % d)
		test_move = Vector2.ZERO
		if step > 30: bad.append("chef jumped %.0f px" % step)
		if cstep > 60: bad.append("camera jumped %.0f px" % cstep)
		if cstep > step * 1.5: bad.append("the screen moved %.1f px a frame while the chef walked %.1f" % [cstep, step])
		print("HALL bad=", bad, " step=%.1f cam=%.1f" % [step, cstep])
		get_tree().quit()
	if "--infotest" in args:   # first-time cards: the kitchen, a veggie, an elite, a boss and an altar each stop the game once, one card a room
		# for a card, never twice; every card (all INFO and GUIDE ids) builds; test launches keep them off; <dir> gets shots
		var out: String = args[args.find("--infotest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.tutorial_done = true; Meta.seen = {}
		_start_run()
		var g = game
		if g.cards: bad.append("cards were on in a test launch")
		g.cards = true
		var card = func(id: String, secs: float) -> bool:   # waits for that card, shoots it, closes it
			for f in int(secs * 60):
				await get_tree().process_frame
				if g.state == "info": break
			var ok = g.state == "info" and menu.screen == "info" and Meta.seen.has(id)
			if not ok: bad.append("no card for %s (state %s, seen %s)" % [id, g.state, Meta.seen.keys()])
			await _wait(0.4)
			if out != "": _grab().save_png(out + "/info_%s.png" % id.replace(":", "_"))
			close_info()
			if g.state != "play": bad.append("closing the %s card left state %s" % [id, g.state])
			return ok
		await card.call("kitchen:diner", 4.0)   # after the floor banner
		await _wait(0.6)
		if g.state != "play": bad.append("a card came with nothing new around")
		var e = g.spawn_enemy("tomato", g.me.pos + Vector2(160, 0)); e.state = "idle"; e.tame = true
		await _wait(0.6)
		if g.state != "play": bad.append("a second card in the same room")
		g.card_room = null   # the next room
		await card.call("tomato", 1.0)
		var e2 = g.spawn_enemy("tomato", g.me.pos + Vector2(-160, 0), true); e2.state = "idle"; e2.tame = true
		g.card_room = null
		await card.call("elite", 1.0)
		g.card_room = null
		await _wait(0.6)
		if g.state != "play": bad.append("the same veggie got a second card")
		g.enemies.clear()
		Bosses.spawn(g)
		await card.call("boss:cabbage", 6.0)   # after the drop-in show
		g.boss = null; g.cine = null; g.card_room = null
		g.room.altar = {"x": (D.CX + 0.5) * D.TILE, "y": (D.CY + 0.5) * D.TILE, "pact": "kind", "used": false}
		await card.call("altar", 1.0)
		g.room.altar = null
		for id in D.INFO.keys() + D.GUIDE.keys():   # every card builds (pictures, names)
			menu.show_info(id)
			await get_tree().process_frame
			if menu.screen != "info": bad.append("card %s did not build" % id)
		close_info()
		leave_to_title()
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("INFO bad=", bad)
		get_tree().quit()
	if "--opentest" in args:   # a new player's runs open the extras one at a time (D.OPEN_AT); old profiles and dailies get it all
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.tutorial_done = true
		for runs in 5:
			Meta.runs = runs
			_start_run()
			var g = game
			if g.opened != runs or Meta.runs != runs + 1: bad.append("run %d: opened %d, Meta.runs %d" % [runs + 1, g.opened, Meta.runs])
			var has = {}
			for f in D.SLOT_AREAS.size():
				for n in D.FLOORS_PER_KITCHEN:
					g.start_floor(f, n)
					for r in g.rooms:
						has[r.type] = true
						if r.stove: has.stove = true
			g.start_floor(0, 1)
			for i in 60:
				g._room_chest(g.room)
				if g.room.chest.mimic: has.mimic = true
			var e = g.spawn_enemy("tomato", g.me.pos + Vector2(200, 0), true)
			e.etrait = ""; e.shield = 0   # a Volatile fuse would hold the drop back
			g.kill_enemy(e)
			if g.room.pickups.any(func(p): return p.type == "ingredient"): has.ingredient = true
			var want = {"stove": runs >= 1, "ingredient": runs >= 1, "altar": runs >= 2, "challenge": runs >= 2, "secret": runs >= 3, "mimic": runs >= 3}
			for k in want:
				if has.get(k, false) != want[k]: bad.append("run %d: %s %s" % [runs + 1, k, "missing" if want[k] else "too early"])
			leave_to_title()
		daily_run = true; Meta.runs = 0
		_start_run()
		if game.opened != 99 or Meta.runs != 0: bad.append("the daily was gated (opened %d, runs %d)" % [game.opened, Meta.runs])
		daily_run = false; leave_to_title()
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("OPEN bad=", bad)
		get_tree().quit()
	if "--slicetest" in args:   # a chopped veggie splits in two along the blow; the halves fly apart and fade; <dir> gets a shot
		var out: String = args[args.find("--slicetest") + 1]
		var bad = []
		Meta.tutorial_done = true
		_start_run()
		var g = game
		await _wait(3.0)   # past the floor banner
		g.enemies.clear(); g.parts.clear()
		var c: Vector2 = g.me.pos + Vector2(0, 90)
		var dirs = [Vector2.RIGHT, Vector2.DOWN, Vector2(1, -1), Vector2.LEFT]
		var kinds = ["tomato", "onion", "broccoli", "sausage"]
		for i in 4:
			var e = g.spawn_enemy(kinds[i], c + Vector2((i - 1.5) * 110, 0)); e.state = "idle"; e.tame = true; e.hp = 1.0
			g.damage_enemy(e, 5.0, dirs[i] * 300, false, g.me)
		var halves = g.parts.filter(func(p): return p.type == "half")
		if halves.size() != 8: bad.append("%d halves for 4 veggies" % halves.size())
		for i in mini(4, halves.size() / 2):
			var h1 = halves[i * 2]
			var h2 = halves[i * 2 + 1]
			if absf(angle_difference(h1.p2.x, dirs[i].angle())) > 0.01 or signf(h1.p2.y) == signf(h2.p2.y): bad.append("%s: cut %.2f, sides %.1f %.1f" % [kinds[i], h1.p2.x, h1.p2.y, h2.p2.y])
		for s in 3:
			await _wait(0.1)
			var im = _grab()
			if out != "" and im.get_width() > 600: im.get_region(Rect2i(Vector2i(get_viewport().get_canvas_transform() * c) - Vector2i(280, 110), Vector2i(560, 160))).save_png(out + "/slice_%d.png" % s)
		if halves.size() >= 2 and halves[0].pos.distance_to(halves[1].pos) < 40: bad.append("halves only %.0f apart" % halves[0].pos.distance_to(halves[1].pos))
		await _wait(0.6)
		if g.parts.any(func(p): return p.type == "half"): bad.append("halves still there after 0.9 s")
		print("SLICE bad=", bad)
		get_tree().quit()
	if "--areatest" in args:   # each run picks one of 5 areas for each of its 3 kitchens; the 10 new areas have everything they need
		var out: String = args[args.find("--areatest") + 1]
		var bad = []
		var keep_run = FileAccess.get_file_as_bytes(Meta.RUN_PATH) if FileAccess.file_exists(Meta.RUN_PATH) else PackedByteArray()
		Meta.tutorial_done = true
		for a in D.THEMES.size():
			var th: Dictionary = D.THEMES[a]; var bd: Dictionary = D.BOSS_DEF[a]
			if not D.INFO.has("kitchen:" + th.key): bad.append(th.key + ": no card")
			for fr in ["floor0_0", "floor1_2", "wall", "wallface", "wallfront_3", "counter_3"]:
				if not ResourceLoader.exists("res://assets/pixel/sprites/tile_%s_%s.png" % [th.key, fr]): bad.append("%s: no tile %s" % [th.key, fr])
			for fr in ["idle", "attack", "p2idle", "p2attack"]:
				if not ResourceLoader.exists("res://assets/pixel/bosses/%s_%s.png" % [bd.kind, fr]): bad.append("%s: no %s frame" % [bd.kind, fr])
			if not ResourceLoader.exists("res://assets/pixel/sprites/eb_%s.png" % bd.bullet): bad.append("%s: no eb_%s" % [bd.kind, bd.bullet])
			for song in [th.song, bd.get("song", bd.kind)]:
				if not ResourceLoader.exists("res://assets/audio/music_%s.ogg" % song): bad.append("no music " + song)
			if not D.GUIDE.has("boss:" + bd.kind) or not D.INGREDIENT_OF.has("boss:" + bd.kind) or D.BOSS_LINES.get(bd.name, "") == "": bad.append(bd.kind + ": no guide/ingredient/line")
			for ty in D.FLOOR_POOL[a].filter(func(t): return D.VEG_AS.has(t)):   # (old ones like the mouse never had all of these)
				if not D.ENEMY.has(ty) or not D.GUIDE.has(ty) or not D.INGREDIENT_OF.has(ty): bad.append(ty + ": no stats/guide/ingredient")
				for fr in ["idle", "act"]:
					if not ResourceLoader.exists("res://assets/pixel/veggies/%s_%s.png" % [ty, fr]): bad.append("%s: no %s frame" % [ty, fr])
		for ty in D.VEG_AS:
			if not D.FLOOR_POOL.any(func(pl): return pl.has(ty)): bad.append(ty + " is in no area")
		# the pick: every slot sees all 3 of its areas over 30 runs, and a run keeps its areas through a save
		print("AREAT data ", Time.get_ticks_msec())
		var got = [{}, {}, {}]
		for i in 20:
			game.new_run(["gusto"], 0)
			for f in 3:
				if not D.SLOT_AREAS[f].has(game.areas[f]): bad.append("slot %d got area %d" % [f, game.areas[f]])
				got[f][game.areas[f]] = true
		for f in 3:
			if got[f].size() < 3: bad.append("slot %d only got %s" % [f, got[f].keys()])
		print("AREAT picks ", Time.get_ticks_msec())
		var g = game
		g.areas = [5, 9, 13]; g.start_floor(1, 0); g.autosave = true; g.save_run()
		g.new_run(["gusto"], 0, false, [], {}, Meta.load_run())
		if g.areas != [5, 9, 13] or g.theme.key != "pizza": bad.append("after a save: areas %s, theme %s" % [g.areas, g.theme.key])
		var dd = {"seed": 4242}
		g.new_run(["gusto"], 0, false, [], dd); var a1 = g.areas.duplicate()
		g.new_run(["gusto"], 0, false, [], dd)
		if g.areas != a1: bad.append("a daily's areas changed: %s %s" % [a1, g.areas])
		# play each new area's first floor for a few seconds, then its boss
		_start_run()
		g = game
		g.me.hp = 999; g.me.max_hp = 999
		for a in range(5, D.THEMES.size()):
			var f = D.slot_of(a)
			g.areas[f] = a; g.start_floor(f, 0)
			if g.theme.key != D.THEMES[a].key: bad.append("area %d: theme %s" % [a, g.theme.key])
			var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
			g.enter_room(cr, ""); g.lock_room()
			g.me.hp = 999
			await _wait(3.0)
			var types = {}
			for e in g.enemies: types[e.type] = true
			if types.is_empty() or types.keys().any(func(ty): return not D.FLOOR_POOL[a].has(ty) and not ["peaMini", "mimic"].has(ty)): bad.append("area %d: veggies %s" % [a, types.keys()])
			if out != "": _grab().save_png(out + "/area_%s.png" % D.THEMES[a].key)
			print("AREAT ", a, " ", Time.get_ticks_msec())
			for e in g.enemies.duplicate(): g.kill_enemy(e)
			if D.FLOOR_POOL[a].has("cone"):   # a big wave rolls 3+ cones: the extra ones stay in this area's pool
				g.enemies.clear(); g.room.left = 40; g.room.waves = 1; g.room.wave = 0; g.spawn_wave()
				var big = g.enemies.map(func(e): return e.type)
				if big.count("cone") > 2 or big.any(func(ty): return not D.FLOOR_POOL[a].has(ty) and not ["peaMini", "mimic"].has(ty)): bad.append("area %d big wave: %s" % [a, big])
				for e in g.enemies.duplicate(): g.kill_enemy(e)
			await _wait(1.2)
			for e in g.enemies.duplicate(): g.kill_enemy(e)
			g.enemies.clear(); g.ebul.clear()
			Bosses.spawn(g)
			if g.boss == null or g.boss.kind != D.BOSS_DEF[a].kind: bad.append("area %d: boss %s" % [a, g.boss.kind if g.boss else "none"]); continue
			while g.cine != null: await get_tree().process_frame
			g.me.hp = 999
			await _wait(5.0)
			if out != "": _grab().save_png(out + "/boss_%s.png" % g.boss.kind)
			g.boss.hp = g.boss.max_hp * 0.4   # phase two
			await _wait(4.0)
			if out != "": _grab().save_png(out + "/boss_%s_p2.png" % g.boss.kind)
			if a == D.THEMES.size() - 1:   # the last slot's boss wins the run, whichever area it is
				Bosses._kill(g)
				for i in 300:
					await get_tree().process_frame
					if g.state != "play": break
				if g.state != "win": bad.append("beating %s left the game in %s" % [D.BOSS_DEF[a].kind, g.state])
				await _wait(1.2)
				if out != "": _grab().save_png(out + "/win_fireworks.png")
				await _wait(3.5)   # the banner and fireworks, then the end screen
				if out != "": _grab().save_png(out + "/win_screen.png")
				if menu.screen != "end" or not menu.find_children("*", "Label", true, false).any(func(l): return l.text == "KITCHENS SAVED!"): bad.append("no win screen")
				break
			if D.slot_of(a) < 2:
				Bosses._kill(g)
				while g.boss != null: await get_tree().process_frame
			else: g.boss = null; g.cine = null   # (a last-slot boss would end the run here)
			for e in g.enemies.duplicate(): g.kill_enemy(e)
			g.enemies.clear(); g.ebul.clear(); g.me.hp = 999
		if keep_run.is_empty(): DirAccess.remove_absolute(Meta.RUN_PATH)
		else:
			var fw = FileAccess.open(Meta.RUN_PATH, FileAccess.WRITE); fw.store_buffer(keep_run); fw.close()
		print("AREA bad=", bad)
		get_tree().quit()
	if "--styletest" in args:   # the Grilled/Frozen/Fresh styles are gone (user): every weapon drops the same plain ingredient
		var out: String = args[args.find("--styletest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.tutorial_done = true
		_start_run()
		var g = game
		await _wait(3.0)
		g.enemies.clear(); g.room.pickups.clear(); g.stats.pantry = {}
		for wk in ["flamer", "freezer", "katana", "ketchup"]:
			g.me.weapons = [wk]; g.me.wi = 0
			var e = g.spawn_enemy("tomato", g.me.pos + Vector2(150, 0), true); e.state = "idle"; e.tame = true; e.hp = 1.0
			e.etrait = ""; e.shield = 0   # no trait: a shield or a Volatile fuse would hold the drop back
			g.damage_enemy(e, 5.0, Vector2(300, 0), false, g.me)
			var ids = g.room.pickups.filter(func(k): return k.type == "ingredient").map(func(k): return k.id)
			if ids.is_empty() or ids.any(func(i): return i != "veg"): bad.append("%s dropped %s" % [wk, ids])
			for k in g.room.pickups: k.t = 1.0; k.pos = g.me.pos; k.z = 0.0
			await _wait(0.2)
			g.room.pickups.clear()
		if int(g.pantry().get("veg", 0)) != 8 or g.stats.has("styles"): bad.append("picked up: pantry %s, styles kept %s" % [g.pantry(), g.stats.has("styles")])
		if D.INFO.has("styles"): bad.append("the styles card is still there")
		g.state = "cook"
		menu.show_stove(true)
		for i in 3: menu._stove_add("veg")
		await _wait(0.4)
		if out != "": _grab().save_png(out + "/style_stove.png")
		var dm: float = g.me.dmg_mul
		cook(["veg", "veg", "veg"])
		if g.pantry().veg != 5 or absf(g.me.dmg_mul - dm) > 0.001: bad.append("plain pot: pantry %s, dmg %.3f->%.3f" % [g.pantry(), dm, g.me.dmg_mul])
		# the same dish again does less: half, then a quarter; soup's extra half heart only the first time
		var mh: int = g.me.max_hp
		g.state = "cook"; cook(["veg", "veg", "veg"])
		if g.me.max_hp != mh: bad.append("a second soup added a heart (%d -> %d)" % [mh, g.me.max_hp])
		g.stats.pantry["protein"] = 9
		var gains = []
		for i in 3:
			var d0: float = g.me.dmg_mul
			g.state = "cook"; cook(["protein", "protein", "protein"])
			gains.append(snappedf(g.me.dmg_mul / d0 - 1.0, 0.0001))
		if gains != [0.08, 0.04, 0.02]: bad.append("mixed grill gains %s" % [gains])
		g.state = "cook"; menu.show_stove(true)
		for i in 3: menu._stove_add("protein")
		await _wait(0.2)
		if not "quarter" in menu._stove.desc.text: bad.append("the stove did not warn: %s" % menu._stove.desc.text)
		g.state = "play"; menu.hide_all()
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("STYLE bad=", bad)
		get_tree().quit()
	if "--ordertest" in args:   # each floor with a stove brings a ghost's order; cooking it there pays tips and a heart
		var out: String = args[args.find("--ordertest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.tutorial_done = true
		_start_run()
		var g = game
		await _wait(3.0)
		var od: Dictionary = g.stats.get("order", {})
		if od.is_empty() or od.dish == "stew" or od.done: bad.append("floor 1-1 order %s" % [od])
		if not od.is_empty():
			var d: Dictionary = D.DISHES.filter(func(x): return x.id == od.dish)[0]
			var ex = g.rooms.filter(func(r): return r.stove != null)[0]
			g.enter_room(ex, ""); g.me.pos = Vector2(ex.stove.x + 10, ex.stove.y + 60); g.snap_camera()
			await _wait(0.5)
			if out != "": _grab().save_png(out + "/order.png")
			var wrong = D.DISHES.filter(func(x): return x.id != od.dish and x.id != "stew")[0]
			g.stats.pantry = {}
			for k in wrong.combo + d.combo: g.pantry()[k] = int(g.pantry().get(k, 0)) + 1
			var coins = int(g.stats.coins)
			g.state = "cook"; cook(wrong.combo.duplicate())
			if int(g.stats.coins) != coins or g.stats.order.done: bad.append("the wrong dish was served")
			g.room.stove.used = false; g.me.hp = 2
			g.state = "cook"; cook(d.combo.duplicate())
			if int(g.stats.coins) != coins + D.ORDER_TIPS or not g.stats.order.done or g.me.hp < 4: bad.append("served: coins %d->%d done %s hp %d" % [coins, g.stats.coins, g.stats.order.done, g.me.hp])
		g.start_floor(0, 1)
		if not g.stats.has("order") or g.stats.order.done: bad.append("floor 1-2 has no fresh order")
		g.start_floor(0, 2)
		if g.stats.has("order"): bad.append("the boss floor has an order")
		leave_to_title()
		Meta.runs = 1; _start_run()
		if game.stats.has("order"): bad.append("a second run already has orders")
		leave_to_title()
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("ORDER bad=", bad)
		get_tree().quit()
	if "--restotest" in args:   # the restaurant: tables follow the menu, the jar fills with time, decor costs stars and adds tips
		var out: String = args[args.find("--restotest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.cookbook = {}; Meta.resto = {"t": 0.0, "decor": {}}; Meta.stars = 1000
		if Meta.resto_waiting() != 0 or Meta.resto_rate() != 0: bad.append("a closed restaurant made stars")
		Meta.cooked("tomato_soup")
		if float(Meta.resto.t) <= 0: bad.append("the first dish did not open the restaurant")
		for id in ["salsa", "taco", "ramen", "bbq", "kimchi", "pudding"]: Meta.cookbook[id] = 1
		var now = Time.get_unix_time_from_system()
		Meta.resto.t = now - 2 * 3600
		var w = Meta.resto_waiting()
		if w != int(2 * 7 * D.RESTO_RATE): bad.append("2 hours with 7 dishes paid %d" % w)
		Meta.resto.t = now - 50 * 3600
		if Meta.resto_waiting() != int(D.RESTO_CAP * 7 * D.RESTO_RATE): bad.append("the jar went over its cap: %d" % Meta.resto_waiting())
		var sb = Meta.stars
		if not Meta.buy_decor("cloths") or Meta.buy_decor("cloths") or Meta.stars != sb - D.DECOR.cloths.cost: bad.append("decor buy: stars %d" % Meta.stars)
		for id in ["plants", "lights", "sign"]: Meta.buy_decor(id)
		if absf(Meta.resto_rate() - 7 * D.RESTO_RATE * (1 + 4 * D.DECOR_BONUS)) > 0.001: bad.append("rate with decor %.2f" % Meta.resto_rate())
		var s0 = Meta.stars
		var got = Meta.resto_collect()
		if got <= 0 or Meta.stars != s0 + got or Meta.resto_waiting() != 0: bad.append("collect %d: stars %d->%d" % [got, s0, Meta.stars])
		Meta.resto.t = now - 3 * 3600
		open_lobby()
		await _wait(0.6)
		var jar = game.room.stations.filter(func(s): return s.id == "resto")
		if jar.is_empty(): bad.append("no tip jar in the lobby")
		else:
			game.me.pos = Vector2(jar[0].x, jar[0].y + 40); game.snap_camera()
			await _wait(0.4)
			if out != "": _grab().save_png(out + "/resto_lobby.png")
			game.station_opened.emit("resto")
			await _wait(0.4)
			if menu.screen != "resto": bad.append("the tip jar did not open its screen (%s)" % menu.screen)
			if out != "": _grab().save_png(out + "/resto_screen.png")
		leave_to_title()
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("RESTO bad=", bad)
		get_tree().quit()
	if "--gastest" in args:   # gas canisters: some fight-room props, one shot blows up nearby veggies and the next canister
		var out: String = args[args.find("--gastest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.tutorial_done = true
		for runs in [0, 1]:
			Meta.runs = runs
			_start_run()
			var n = 0
			for f in 5:
				game.start_floor(f, 0)
				for r in game.rooms: n += r.props.filter(func(pr): return pr.kind == "gas").size()
			if (n > 0) != (runs >= D.OPEN_AT.gas): bad.append("run %d: %d canisters" % [runs + 1, n])
			leave_to_title()
		Meta.runs = 99
		_start_run()
		var g = game
		await _wait(3.0)
		var fr = g.rooms.filter(func(r): return r.props.size() >= 2)
		if fr.is_empty(): bad.append("no room with props")
		else:
			var r = fr[0]
			g.enter_room(r, ""); g.enemies.clear(); g.room.pickups.clear()
			var a: Dictionary = r.props[0]
			var b: Dictionary = r.props[1]
			a.kind = "gas"; a.hp = 1.0; b.kind = "gas"; b.hp = 1.0
			var pa = Vector2((a.tx + 0.5) * D.TILE, (a.ty + 0.5) * D.TILE)
			b.tx = a.tx + 1; b.ty = a.ty   # right next to it: the blast sets it off
			g.me.pos = pa + Vector2(0, 200); g.snap_camera()
			var vs = []
			for i in 3:
				var e = g.spawn_enemy("mouse", pa + Vector2.from_angle(i * TAU / 3) * 60)   # mice drop no ingredient; e.state = "idle"; e.tame = true; e.hp = 3.0; vs.append(e)
			await _wait(0.5)
			if out != "": _grab().save_png(out + "/gas_before.png")
			g.hit_prop(a, 5.0)
			if vs.any(func(e): return not e.dead): bad.append("veggies by the canister lived")
			if r.props.has(a) or r.props.has(b): bad.append("the canisters did not both go off")
			if g.room.pickups.any(func(k): return k.type == "ingredient"): bad.append("a canister dropped an ingredient")
			await _wait(0.15)
			if out != "": _grab().save_png(out + "/gas_boom.png")
		leave_to_title()
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("GAS bad=", bad)
		get_tree().quit()
	if "--arenatest" in args:   # the Test Kitchen: the kit (chef, weapons, perks) arrives; 3 waves then the kitchen's boss,
		# then the next kitchen; a dead boss brings no chest, dish or win; can't-die and endless energy work; nothing counts
		# (stars, codex, trophies, the saved run); a death goes back to its screen; <dir> gets shots
		var out: String = args[args.find("--arenatest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		var had_save = FileAccess.file_exists(Meta.RUN_PATH)
		if not had_save: FileAccess.open(Meta.RUN_PATH, FileAccess.WRITE).store_var({"v": 0})   # a stand-in saved run
		var stars0 = Meta.stars
		var codex0 = Meta.codex.size()
		var achs0 = Meta.achs.size()
		open_test()
		await _wait(0.5)
		if menu.screen != "test": bad.append("the Test Kitchen screen did not open")
		for i in 5: menu._logo_tap(InputEventMouseButton.new())   # not pressed: no taps counted
		test_kit = {"ch": "rosa", "weapons": ["salt", "katana", "pizza"], "perks": {"knives": 1, "sharpen": 1}, "god": true, "energy": true}
		var skins0 = Meta.skins_owned.duplicate()
		if out != "": menu.show_test(); await _wait(0.5); _grab().save_png(out + "/test_screen.png")
		# every look is free here: tapping Skin goes through Rosa's skins, none of them bought
		menu.show_test(); await _wait(0.2)
		var skin_bs = menu.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Skin: "))
		if skin_bs.is_empty(): bad.append("no Skin button on the Test Kitchen screen")
		else: skin_bs[0].pressed.emit()
		var want: String = test_kit.get("skin", "")
		if want == "" or D.SKINS[want].chef != "rosa": bad.append("the Skin button picked %s" % want)
		test_kit.outfit = "gold"
		start_test()
		var g = game
		var p = g.me
		if p.ch != "rosa" or p.weapons != ["salt", "katana", "pizza"]: bad.append("kit: %s %s" % [p.ch, p.weapons])
		if p.skin != want or p.outfit != "gold" or Meta.skins_owned != skins0: bad.append("look: skin %s outfit %s, owned %s" % [p.skin, p.outfit, Meta.skins_owned])
		g.auto_mods()
		if g.perk("knives") != 1 or int(p.wlv.get("katana", 0)) != 1: bad.append("perks: knives %d, katana level %d" % [g.perk("knives"), int(p.wlv.get("katana", 0))])
		p.energy = 0.0
		var kinds = []
		for wave in range(1, 9):
			for f in 400:
				await get_tree().process_frame
				for q in g.enemies.duplicate() if g.arena.wave < wave else []: g.kill_enemy(q)   # some veggies split when chopped
				if g.arena.wave == wave and (g.boss != null or not g.enemies.is_empty()): break
			if g.arena.wave != wave: bad.append("wave %d never came (at %d)" % [wave, g.arena.wave]); break
			var k = (wave - 1) / 4 % D.THEMES.size()
			if g.area() != k: bad.append("wave %d is area %d, wanted %d" % [wave, g.area(), k])
			if wave % 4 == 0:
				if g.boss == null or g.boss.kind != D.BOSS_DEF[k].kind: bad.append("wave %d: no %s" % [wave, D.BOSS_DEF[k].kind]); continue
				kinds.append(g.boss.kind)
				if out != "" and wave == 4: await _wait(4.5); _grab().save_png(out + "/arena_boss.png")
				while g.cine != null: await get_tree().process_frame
				Bosses._kill(g)
				while g.boss != null: await get_tree().process_frame
				await _wait(0.6)
				if g.room.cloche != null or g.room.chest != null or g.state != "play": bad.append("a beaten boss left a cloche/chest or ended the run (%s)" % g.state)
			else:
				for q in g.enemies: kinds.append(q.type)
				if (wave == 2 or wave == 6) and out != "": await _wait(1.0); _grab().save_png(out + "/arena_wave%d.png" % wave)
				for q in g.enemies.duplicate(): g.kill_enemy(q)
		if p.energy < p.max_energy: bad.append("energy %.0f of %.0f" % [p.energy, p.max_energy])
		var hp0 = p.hp
		if g.hurt_player(p, 1, p.pos) or p.hp != hp0: bad.append("can't-die let a hit through")
		if not kinds.has("cabbage") or not kinds.has("sundae") or not kinds.has("tomato") or not kinds.any(func(k): return k.begins_with("pea")): bad.append("met only %s" % [kinds])
		_set_paused(true)
		await get_tree().process_frame
		if not menu._box.get_children().any(func(c): return c is Button and c.text == "Change weapons"): bad.append("pause has no Change weapons")
		_set_paused(false)
		g.arena.god = false; p.iframes = 0.0; p.dash_t = 0.0; p.hp = 1
		g.hurt_player(p, 1, p.pos)
		for f in 600:
			await get_tree().process_frame
			if menu.screen == "test": break
		if menu.screen != "test" or playing: bad.append("a death did not go back to the Test Kitchen (screen %s)" % menu.screen)
		if Meta.stars != stars0 or Meta.codex.size() != codex0 or Meta.achs.size() != achs0: bad.append("it counted: stars %d->%d codex %d->%d trophies %d->%d" % [stars0, Meta.stars, codex0, Meta.codex.size(), achs0, Meta.achs.size()])
		if not FileAccess.file_exists(Meta.RUN_PATH): bad.append("a Test Kitchen death deleted the saved run")
		if not had_save: DirAccess.remove_absolute(Meta.RUN_PATH)
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("ARENA bad=", bad, " met=", kinds.size())
		get_tree().quit()
	if "--settingstest" in args:   # flip every setting, check it took effect and was saved, put them back; --settingstest <dir> saves High/Low shots
		var out: String = args[args.find("--settingstest") + 1]
		var bad = []
		var was = {}
		for id in menu.OPTS: was[id] = menu._opt_get(id)
		_start_run()
		var g = game
		for r in g.rooms:
			if r.type == "combat": g.enter_room(r, ""); r.pending_lock = false; break
		await _wait(0.5)
		var b = Button.new()
		var vol0 = [Snd.music_vol, Snd.sfx_vol]
		menu.show_settings()
		await _wait(0.3)
		var ms: HSlider = menu.find_child("MusicSlider", true, false)
		if ms == null: bad.append("no music slider")
		else:
			ms.value = 40
			var mi = AudioServer.get_bus_index("Music")
			if AudioServer.is_bus_mute(mi) or absf(AudioServer.get_bus_volume_db(mi) - (Snd.BUS_DB.Music + linear_to_db(0.4))) > 0.01: bad.append("music 40% not applied")
			_grab().save_png(out + "/sliders.png")
			ms.value = 0
			if not AudioServer.is_bus_mute(mi): bad.append("music 0 not muted")
			ms.value = 100
			# a phone sends touches, not mouse events: a finger down at a quarter of the bar, slid to three quarters
			var xf = get_tree().root.get_final_transform()
			var r = ms.get_global_rect(); var y = r.get_center().y
			var t = InputEventScreenTouch.new(); t.index = 0; t.pressed = true; t.position = xf * Vector2(r.position.x + r.size.x * 0.25, y)
			Input.parse_input_event(t); await get_tree().process_frame
			if absf(ms.value - 25) > 6: bad.append("a finger on the bar didn't move it (%d)" % ms.value)
			for i in 5:
				var d = InputEventScreenDrag.new(); d.index = 0; d.position = xf * Vector2(r.position.x + r.size.x * (0.35 + 0.1 * i), y); d.relative = xf.basis_xform(Vector2(r.size.x * 0.1, 0))
				Input.parse_input_event(d); await get_tree().process_frame
			var u = InputEventScreenTouch.new(); u.index = 0; u.pressed = false; u.position = xf * Vector2(r.position.x + r.size.x * 0.75, y)
			Input.parse_input_event(u); await get_tree().process_frame
			if absf(ms.value - 75) > 6 or absf(Snd.music_vol - ms.value / 100.0) > 0.001: bad.append("dragging a finger didn't move it (%d, vol %.2f)" % [ms.value, Snd.music_vol])
			ms.value = 0   # the saved-volume check below reads 0
		menu.show_title()
		_grab().save_png(out + "/gfx_high.png")
		_set_opt(b, "graphics", 0)
		await _wait(0.2)
		if env_e.glow_enabled or post_rect.visible or g.me_light.shadow_enabled or g.occluders.get_child_count() > 0: bad.append("Low graphics still has glow/shader/shadows")
		_grab().save_png(out + "/gfx_low.png")
		var was_on = [playing, paused, menu.visible]; playing = true; paused = false; menu.visible = false
		if DisplayServer.get_name() != "headless" and get_viewport().get_texture().get_size().y != 540: bad.append("Low doesn't draw at 540 lines (%s)" % get_viewport().get_texture().get_size())
		var ft = InputEventScreenTouch.new(); ft.index = 6; ft.pressed = true   # half the resolution: a finger still lands where it is on the screen
		ft.position = get_tree().root.get_final_transform() * hud.get_global_transform_with_canvas() * Vector2(300, 300)
		Input.parse_input_event(ft); await get_tree().process_frame
		if hud.joy_id != 6 or hud.joy_o.distance_to(Vector2(300, 300)) > 1.5: bad.append("a touch on Low landed at %s (id %d)" % [hud.joy_o, hud.joy_id])
		ft = ft.duplicate(); ft.pressed = false; Input.parse_input_event(ft); await get_tree().process_frame
		_grab().save_png(out + "/play_low.png")
		if not Meta.gfx_set: bad.append("picking Graphics didn't count as the player's choice")
		for c in [[false, 0.016, false], [true, 0.03, false], [false, 0.03, true]]:   # [player's choice, frame time, goes to Low]
			Meta.gfx_low = false; Meta.gfx_set = c[0]; _slow_t = 0.0
			for i in 400: _watch_fps(c[1])
			if Meta.gfx_low != c[2]: bad.append("auto Low wrong for %s" % [c])
		playing = was_on[0]; paused = was_on[1]; menu.visible = was_on[2]
		_set_opt(b, "graphics", 1)
		await _wait(0.2)
		if not env_e.glow_enabled or not post_rect.visible or g.occluders.get_child_count() == 0: bad.append("High graphics not restored")
		menu.visible = false; await get_tree().process_frame; await get_tree().process_frame
		_grab().save_png(out + "/play_high.png"); menu.visible = true
		_set_opt(b, "shake", 0)
		g.add_shake(12)
		await get_tree().process_frame
		if g.cam.offset != Vector2.ZERO: bad.append("camera shook with shake off")
		_set_opt(b, "buttons", 2)
		if absf(hud._buttons().fire[1] - 60.0) > 0.01: bad.append("Large buttons not bigger")
		# Settings > Joystick: Fixed only takes a touch near its corner and stays there; Floating follows the finger
		var hx = hud.get_global_transform_with_canvas()
		var pl = [playing, paused]; playing = true; paused = false
		var tch = func(i: int, at: Vector2, down: bool):
			var e = InputEventScreenTouch.new(); e.index = i; e.pressed = down; e.position = hx * at; hud._input(e)
		var drg = func(i: int, at: Vector2):
			var e = InputEventScreenDrag.new(); e.index = i; e.position = hx * at; hud._input(e)
		_set_opt(b, "stick", 1)
		if not JSON.parse_string(FileAccess.get_file_as_string("user://meta.json")).get("stick_fixed", false): bad.append("Fixed stick not saved")
		var home = hud.stick_home(); var far = Vector2(hud.size.x * 0.3, hud.size.y * 0.3)
		tch.call(5, far, true)
		if hud.joy_id != -1: bad.append("a touch far from the fixed stick took it")
		tch.call(5, far, false)
		tch.call(5, home + Vector2(10, 0), true); drg.call(5, home + Vector2(200, 0))
		if hud.joy_o != home or hud.move_vec().distance_to(Vector2(1, 0)) > 0.01: bad.append("fixed stick moved: %s %s" % [hud.joy_o, hud.move_vec()])
		menu.visible = false; await get_tree().process_frame; await get_tree().process_frame
		_grab().save_png(out + "/stick_fixed.png"); menu.visible = true
		tch.call(5, home + Vector2(200, 0), false)
		if hud.joy_id != -1: bad.append("fixed stick still held after the lift")
		_set_opt(b, "stick", 0)
		var p0 = Vector2(300, 300)
		tch.call(5, p0, true); drg.call(5, p0 + Vector2(200, 0))
		if hud.joy_o.distance_to(p0 + Vector2(144, 0)) > 0.5: bad.append("floating stick didn't follow: %s" % hud.joy_o)
		tch.call(5, p0 + Vector2(200, 0), false)
		playing = pl[0]; paused = pl[1]
		var saved = JSON.parse_string(FileAccess.get_file_as_string("user://meta.json"))
		if saved.get("shake_on", true) or absf(saved.get("buttons", 1.0) - 1.2) > 0.01: bad.append("settings not saved: %s" % saved)
		var cfg = ConfigFile.new(); cfg.load("user://settings.cfg")
		if absf(float(cfg.get_value("audio", "music_vol", -1.0))) > 0.001: bad.append("music volume not saved")
		for id in was: _set_opt(b, id, was[id])
		Snd.set_music(vol0[0]); Snd.set_sfx(vol0[1])
		print("SETTINGS bad=", bad)
		get_tree().quit()
	if "--tuttest" in args:   # play the first-run tutorial through; --tuttest <dir> saves a shot of every step, --touch for phone wording
		var out: String = args[args.find("--tuttest") + 1]
		Meta.tutorial_done = false
		if "--touch" in args: hud.touch = true
		_start_run()
		var g = game
		var seen = []
		for i in g.TUT.size():
			await _wait(0.6)
			if g.tut_step != i: break
			seen.append(g.TUT[i])
			_grab().save_png("%s/tut_%d.png" % [out, i])
			match g.TUT[i]:
				"move": test_move = Vector2(1, 0)
				"shoot": test_move = Vector2(0, 0.01); test_fire = true
				"dash": g.me.inp.dash = true
				"weapon":
					for k in g.room.pickups:
						if k.type == "weapon": g.me.pos = k.pos
					await _wait(0.5)
					g.me.inp.use = true
				"ult": g.me.inp.ult = true
			for f in 120:   # up to 12 s for the step to finish
				if g.tut_step != i: break
				await _wait(0.1)
			test_move = Vector2.ZERO; test_fire = false
		print("TUT seen=", seen, " done=", Meta.tutorial_done, " step=", g.tut_step, " weapons=", g.me.weapons, " room=", g.room.type, " pos=", g.me.pos)
		get_tree().quit()
	if "--ultbench" in args:   # each chef vs. a steady crowd of 10 mid-run veggies (dead ones replaced), same seeds,
		# 10 s without the ult vs. with it -> extra health actually removed and hits taken (heals count as hits saved)
		var kinds = ["tomato", "onion", "carrot", "tomato", "sausage", "broccoli", "tomato", "onion", "carrot", "sausage"]
		var seeds = int(args[args.find("--seeds") + 1]) if "--seeds" in args else 4
		for ch in D.CHARS:
			var tot = {"dmg_off": 0.0, "dmg_on": 0.0, "hit_off": 0.0, "hit_on": 0.0}
			for sd in seeds:
				for use in [false, true]:
					my_char = ch; _start_run()
					var g = game
					var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
					cr.cleared = true; g.enter_room(cr, "")
					g.enemies.clear(); g.rng.seed = 1000 + sd
					var c = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
					g.me.pos = c; g.me.hp = 90; g.me.max_hp = 99; g.me.energy = 9999.0
					if "--weapon" in args: g.me.weapons = [args[args.find("--weapon") + 1]]   # everyone on the same gun
					_bench_all = []
					var slots = []
					for i in kinds.size(): slots.append(_bench_veg(kinds[i], c + Vector2.from_angle(i * TAU / kinds.size()) * (150 + 60 * (i % 3))))
					test_fire = true; test_move = Vector2(0, 0.01)
					if use: g.me.ult = 1.0; g.me.inp.ult = true
					for step in 100:
						await _wait(0.1)
						for i in slots.size():
							if slots[i].dead: slots[i] = _bench_veg(slots[i].type, c + Vector2.from_angle(g.rng.randf() * TAU) * 280)
					var dmg = 0.0
					for e in _bench_all: dmg += e.max_hp - maxf(e.hp, 0.0)
					tot["dmg_on" if use else "dmg_off"] += dmg / seeds
					tot["hit_on" if use else "hit_off"] += (90 - g.me.hp) / float(seeds)
			print("ULTBENCH %s dmg %.0f -> %.0f  hits %.1f -> %.1f" % [ch, tot.dmg_off, tot.dmg_on, tot.hit_off, tot.hit_on])
		get_tree().quit()
	if "--savetest" in args:   # play a bit, quit to the title, continue: the run comes back as it was
		Meta.clear_run()
		_start_run()
		await _wait(0.5)
		var bad = []
		if Meta.load_run().is_empty(): bad.append("no save at the first door")
		var g = game
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		g.me.hp = 3; g.me.weapons = [g.me.weapons[0], "meteor"]; g.me.wi = 1; g.me.energy = 77.0; g.me.buffs = ["chili"]; g.stats.coins = 55
		g.enter_room(cr, ""); cr.pending_lock = false
		g.room_cleared()
		await _wait(0.8)   # the room chest pops out, then it saves
		var pos: Vector2 = g.me.pos
		var types = g.rooms.map(func(r): return r.type)
		leave_to_title()
		await _wait(0.3)
		if Meta.load_run().is_empty(): bad.append("the title screen wiped the save")
		continue_run()
		await _wait(0.3)
		g = game
		if g.room.idx != cr.idx or not g.room.cleared or g.room.chest == null: bad.append("room not restored")
		if g.rooms.map(func(r): return r.type) != types: bad.append("floor layout differs")
		if g.me.hp != 3 or g.me.weapons != [D.CHARS[my_char].weapon, "meteor"] or g.me.wi != 1 or g.me.energy != 77.0 or g.me.buffs != ["chili"] or g.stats.coins != 55:
			bad.append("kit not restored: hp %s %s e%s %s coins %s" % [g.me.hp, g.me.weapons, g.me.energy, g.me.buffs, g.stats.coins])
		if g.me.pos.distance_to(pos) > 1: bad.append("position %s vs %s" % [g.me.pos, pos])
		g.start_floor(0, 1)
		var e1 = g.me.energy
		leave_to_title(); continue_run()
		await _wait(0.3)
		if game.floor_n != 1 or game.me.energy != e1: bad.append("floor 1-2: floor %d energy %s vs %s" % [game.floor_n, game.me.energy, e1])
		game.game_over()
		if not Meta.load_run().is_empty(): bad.append("save survived the chef getting cooked")
		print("SAVE bad=", bad)
		get_tree().quit()
	if "--weirdtest" in args:   # the weird weapons' mechanics, poked directly in one frame
		_start_run()
		for r in game.rooms:
			if r.type == "combat": game.enter_room(r, ""); game.lock_room(); break
		await get_tree().create_timer(0.3).timeout
		var g = game
		var p = g.me
		p.hp = 99; p.aim = 0.0
		g.enemies.clear()
		var at: Vector2 = p.pos + Vector2(70, 0)
		var bad = []
		var e = _test_veg(at)
		g._bullet_hit(_test_shot("gum"), e, false)
		var hp0 = e.hp
		e.gum_t = 0.05; g.update_enemies(0.1)
		if e.hp >= hp0: bad.append("gum never popped")
		g.enemies.clear()
		var a = _test_veg(at)
		var o = _test_veg(at + Vector2(30, 0))
		g._bullet_hit(_test_shot("ghost"), a, false)
		hp0 = o.hp; a.cd = 0.0
		for i in 4: g.update_enemies(0.05)
		if o.hp >= hp0: bad.append("charmed veggie never bit")
		g.enemies.clear()
		e = _test_veg(at)
		g._bullet_hit(_test_shot("lasso"), e, false)
		if e.kb.dot(p.pos - e.pos) <= 0: bad.append("lasso did not pull")
		g.enemies.clear()
		a = _test_veg(at)
		o = _test_veg(at + Vector2(0, 120))
		var ch = _test_shot("chicken")
		ch.pos = a.pos + Vector2(0, -a.r); ch.hits[a] = true
		g._ricochet(ch)
		if ch.vel.dot(o.pos - a.pos) <= 0: bad.append("chicken did not ricochet")
		g.enemies.clear()
		e = _test_veg(at)
		var m = _test_shot("soda")
		m.pos = e.pos + Vector2(0, -e.r); m.vel = Vector2.ZERO; m.life = 5.0
		g.pbul = [m]; g.update_pbullets(0.01)
		if g.pbul.is_empty(): bad.append("mine went off before arming")
		m.age = 1.0; g.update_pbullets(0.01)
		if not g.pbul.is_empty() or e.stun_t <= 0: bad.append("armed mine did not erupt and stun")
		g.enemies.clear()
		e = _test_veg(p.pos + Vector2(160, 0))
		hp0 = e.hp
		g._call_meteors(p, D.WEAPONS.meteor, 1, 1.0, 1.0, p.pos)
		g.update_strikes(1.0)
		if e.hp >= hp0 or e.burn_t <= 0: bad.append("meteor missed its mark")
		g.enemies.clear()
		e = _test_veg(at)
		hp0 = e.hp
		for i in 3: g._fire_beam(p, D.WEAPONS.microwave, 1.0, 1.0, p.pos + Vector2(0, -18) + Vector2(26, 0))
		if e.heat < 3 or e.hp >= hp0: bad.append("beam did not heat (heat %s)" % e.heat)
		g.turrets.clear()
		for i in 3: g._deploy_drone(p, D.WEAPONS.drone)
		if g.turrets.size() != 2: bad.append("drone cap: %d" % g.turrets.size())
		p.energy = 99999.0
		p.weapons = ["pressure"]; p.wi = 0; p.charge = 0.6; g.pbul.clear()
		g.fire_weapon(p)
		var st = g.pbul[0]
		if absf(st.w.explode.r - 63.0) > 0.5 or D.WEAPONS.pressure.explode.r != 90.0: bad.append("charge scaling: r %s" % st.w.explode.r)
		p.weapons = ["fortune"]; g.pbul.clear()
		for i in 20: g.fire_weapon(p)
		var cols = {}
		for b in g.pbul: cols[b.col.to_html()] = true
		if cols.size() < 3 or D.WEAPONS.fortune.has("crit"): bad.append("fortunes: %d kinds" % cols.size())
		# energy: a shot costs its price; when short, nothing fires (the free starter only from the hand)
		p.weapons = ["meteor"]; p.energy = 50.0; g.strikes.clear(); g.pbul.clear()
		g.fire_weapon(p)
		if g.strikes.is_empty() or absf(p.energy - (50.0 - D.shot_cost("meteor"))) > 0.01: bad.append("meteor shot cost: energy %s" % p.energy)
		var starter: String = D.CHARS[p.ch].weapon
		p.weapons = ["meteor", starter]; p.wi = 0; p.energy = 0.0; g.strikes.clear(); g.pbul.clear()
		g.fire_weapon(p)
		if not g.strikes.is_empty() or not g.pbul.is_empty(): bad.append("empty energy fired the starter from the bag")
		p.wi = 1; g.fire_weapon(p)
		if g.pbul.is_empty() or g.pbul[-1].key != starter or p.energy != 0.0: bad.append("the starter in hand didn't fire for free")
		p.wi = 0
		p.weapons = ["meteor"]; p.energy = 0.0; g.pbul.clear()
		g.fire_weapon(p)
		if not g.strikes.is_empty() or not g.pbul.is_empty(): bad.append("dry with no starter still fired")
		p.weapons = ["meteor"]; p.wi = 0; p.energy = 50.0; p.ult_kind = "sugar"
		g.fire_weapon(p)
		if p.energy >= 50.0: bad.append("Sugar Rush shots were free")
		p.ult_kind = ""
		if D.shot_cost(starter) != 0.0: bad.append("starter is not free")
		p.energy = 20.0; p.belt = ["energy"]
		g.use_item(p, 0)
		if p.energy != 120.0 or not p.belt.is_empty(): bad.append("energy drink: energy %s" % p.energy)
		p.energy = p.max_energy; p.belt = ["energy"]
		g.use_item(p, 0)
		if p.belt.size() != 1: bad.append("energy drink used while full")
		# ult charge: only time in a fight charges it, not kills or hits; Nonna's pot can't refill her
		g.enemies.clear()
		p.ult = 0.0; p.ult_t = 0.0; p.ult_kind = ""
		e = _test_veg(at); e.hp = 1.0
		g.damage_enemy(e, 10.0, Vector2.ZERO, false, p)
		if p.ult > 0.0: bad.append("a kill charged the ult: %s" % p.ult)
		p.iframes = 0.0
		g.hurt_player(p, 1, p.pos + Vector2(10, 0))
		if p.ult > 0.0: bad.append("a hit charged the ult: %s" % p.ult)
		g.enemies.clear()
		Ults.update(g, p, 1.0)   # no veggie around: it charges all the same
		e = _test_veg(at); e.tame = true
		var ch0 = p.ch; var ult0: float = p.ult
		for uc in D.CHAR_ORDER:   # every chef's ult charges again once it's over (user: Brutus's never did)
			p.ch = uc; p.ult = 1.0; p.ult_t = 0.0; p.ult_kind = ""; p.ult_seq = null
			e.hp = 500.0
			Ults.activate(g, p)
			for f in 200:
				if p.ult_seq != null: Ults.omakase_tick(g, p, 0.1)
				else: Ults.update(g, p, 0.1)
			if p.ult <= 0.0: bad.append("%s's ult did not charge after use (ult_t %.1f kind %s seq %s)" % [uc, p.ult_t, p.ult_kind, p.ult_seq != null])
		g.turrets.clear(); p.ch = ch0; p.ult = ult0; p.ult_t = 0.0; p.ult_kind = ""; p.ult_seq = null
		g.enemies.clear()
		if absf(p.ult * D.CHARS[p.ch].ult_cost - D.ULT_FIGHT * pow(1.25, g.perk("charge"))) > 0.001: bad.append("a second of fighting gave %s pts" % (p.ult * D.CHARS[p.ch].ult_cost))
		var was = p.ch
		p.ch = "nonna"; p.ult = 1.0; p.iframes = 0.0
		Ults.activate(g, p)
		e = _test_veg(at)
		g.damage_enemy(e, 5.0, Vector2.ZERO, false, p)
		if p.ult > 0.0: bad.append("Nonna's pot charged her next ult")
		p.ch = was; p.ult_t = 0.0; p.ult_kind = ""; g.turrets.clear(); g.enemies.clear()
		var stock = g.make_shop_stock(0)
		if stock.size() != 7 or stock.filter(func(it): return it.id == "energy").size() != 1: bad.append("shop has no energy drink")
		if D.shot_cost("pressure") <= D.ENERGY_PER_SEC[3] / D.WEAPONS.pressure.rate: bad.append("charge weapon priced per tap, not per charge")
		e = _test_veg(at); e.hp = 999.0; g.texts.clear()   # ten quick hits make one damage number, not ten
		for i in 10: g.damage_enemy(e, 1.0, Vector2.ZERO, false, p)
		if g.texts.size() != 1 or g.texts[0].txt != "10": bad.append("damage numbers not merged: %s" % [g.texts.map(func(tx): return tx.txt)])
		if e.flash <= 0.0: bad.append("a fresh veggie did not flash when hit")
		print("WEIRD bad=", bad)
		get_tree().quit()
	if "--hdguntest" in args:   # the 15 redrawn weapons in hand, each caught mid-shot (recoil, muzzle flash); <dir> gets hd_<id>.png
		var out: String = args[args.find("--hdguntest") + 1]
		open_lobby()
		await get_tree().create_timer(0.5).timeout
		var g = game
		g.me.pos = Vector2(5.5, 9.5) * D.TILE; g.snap_camera()
		for k in ["ketchup", "cream", "cleaver", "chopstick", "pepper", "cocoa", "stirfry", "foam", "olive", "bbq", "ladle", "dragon", "blender", "sprinkle", "phoenix"]:
			g.me.weapons = [k]; g.me.wi = 0; g.me.aim = -0.25; g.me.energy = 999
			await get_tree().create_timer(0.3).timeout
			g.fire_weapon(g.me)
			await get_tree().process_frame
			_grab().save_png(out + "/hd_%s.png" % k)
		leave_to_title()
		print("HDGUN done")
		get_tree().quit()
		return
	if "--adtest" in args:   # rewarded ads through a stand-in: back up once a run, turned down / cut short / none = the fall stands, double stars, the daily gift
		var out: String = args[args.find("--adtest") + 1]
		var bad = []
		var keep = [Meta.phoenix_heart, Meta.stars, Meta.design_cards, Meta.ad_gift_day]
		Meta.phoenix_heart = false
		var watched = [true]
		Ads.fake = func(done: Callable): done.call_deferred(watched[0])
		var die = func():
			var p = game.me
			p.iframes = 0.0; p.hp = 1
			game.hurt_player(p, 99, p.pos + Vector2(40, 0))
		var press = func(txt: String):
			for b in menu.find_children("*", "Button", true, false):
				if b.text.begins_with(txt) and not b.disabled: b.pressed.emit(); return true
			return false
		# watched to the end: back up with half the hearts, once a run, and the run is saved again
		_start_run()
		await _wait(0.6)
		die.call()
		await _wait(0.2)
		if game.state != "adoffer" or menu.screen != "adoffer": bad.append("no offer: state %s screen %s" % [game.state, menu.screen])
		if not Meta.load_run().is_empty(): bad.append("the run stayed saved on the offer")
		toggle_pause()
		if game.state != "adoffer": bad.append("pause slipped past the offer")
		_grab().save_png(out + "/ad_offer.png")
		if not press.call("Watch ad"): bad.append("no Watch ad button")
		await _wait(0.2)
		if game.state != "play" or game.me.hp != maxi(2, game.me.max_hp / 2) or not game.me.ad_used or paused: bad.append("revive: state %s hp %d used %s" % [game.state, game.me.hp, game.me.ad_used])
		if Meta.load_run().is_empty(): bad.append("the revived run wasn't saved")
		die.call()
		await _wait(0.2)
		if game.state != "over": bad.append("a second offer in one run (state %s)" % game.state)
		await _wait(1.5)
		# turned down, cut short, or no ad at all: the fall stands
		for way in ["skip", "short", "none"]:
			_start_run()
			await _wait(0.6)
			watched[0] = way != "short"
			if way == "none": Ads.fake = null
			die.call()
			await _wait(0.2)
			if way == "none":
				if game.state != "over": bad.append("no ad, yet state %s" % game.state)
			else:
				press.call("No thanks" if way == "skip" else "Watch ad")
				await _wait(0.2)
				if game.state != "over" or game.me.ad_used: bad.append("%s: state %s" % [way, game.state])
			await _wait(1.5)
			Ads.fake = func(done: Callable): done.call_deferred(watched[0])
		# the end screen: an ad doubles the run's stars, once
		watched[0] = true
		var s0: int = Meta.stars
		menu.show_end(false, game.stats, true, {"earned": 50, "parts": [["Floors", 50]]})
		await _wait(0.4)
		_grab().save_png(out + "/ad_double.png")
		if not press.call("Watch ad: double"): bad.append("no double button")
		await _wait(0.2)
		if Meta.stars != s0 + 50: bad.append("double gave %d" % (Meta.stars - s0))
		if press.call("Watch ad: double"): bad.append("doubled twice")
		# the daily gift on the title screen
		Meta.ad_gift_day = 0; var c0: int = Meta.design_cards; s0 = Meta.stars
		menu.show_title()
		await _wait(0.3)
		_grab().save_png(out + "/ad_gift.png")
		if not press.call("Free gift"): bad.append("no free gift")
		await _wait(0.2)
		if Meta.ad_gift_day != Meta.today() or (Meta.stars - s0) + (Meta.design_cards - c0) * 100 != 100: bad.append("gift: stars +%d cards +%d" % [Meta.stars - s0, Meta.design_cards - c0])
		if press.call("Free gift"): bad.append("a second gift today")
		Ads.fake = null
		Meta.phoenix_heart = keep[0]; Meta.stars = keep[1]; Meta.design_cards = keep[2]; Meta.ad_gift_day = keep[3]; Meta.save()
		print("ADS bad=", bad)
		get_tree().quit()
	if "--cloudtest" in args:   # cloud save: which copy wins, the bytes survive the trip, taking Google's copy keeps this phone's settings
		var out: String = args[args.find("--cloudtest") + 1]
		var bad = []
		var played = {"saved_at": 200.0, "cloud_at": 100.0, "total_kills": 50, "tokens": [], "skins_owned": {}}
		var cases = [
			[{"saved_at": 100.0}, {}, "local"],                                        # nothing up there yet
			[{"saved_at": 300.0, "cloud_at": 300.0}, {"saved_at": 300.0}, "same"],
			[played, {"saved_at": 100.0}, "local"],                                    # played since the last upload
			[{"saved_at": 100.0, "cloud_at": 100.0, "total_kills": 9}, {"saved_at": 250.0}, "cloud"],   # another phone moved on
			[{"saved_at": 5.0, "total_kills": 0, "tokens": [], "skins_owned": {}}, {"saved_at": 250.0}, "cloud"],   # reinstall
			[played, {"saved_at": 250.0}, "ask"],                                      # both moved on
			[{"saved_at": 9.0, "total_kills": 3}, {"saved_at": 250.0}, "ask"],        # never synced, has progress
			[{"saved_at": 9.0, "total_kills": 0, "tokens": ["t"], "skins_owned": {}}, {"saved_at": 250.0}, "ask"],   # paid: not fresh
		]
		for c in cases:
			var got = Cloud.pick(c[0], c[1])
			if got != c[2]: bad.append("pick %s / %s -> %s, want %s" % [c[0], c[1], got, c[2]])
		var d = {"stars": 1240, "unlocked": {"gusto": true, "rosa": true}, "name": "Café ★"}
		var bytes = Cloud.encode(d)
		if bytes.size() == 0: bad.append("encode empty")
		for b in bytes:
			if b > 127: bad.append("byte %d is not ASCII" % b); break
		var signed = Array(bytes).map(func(x): return x - 256 if x > 127 else x)
		for form in [bytes, Array(bytes), signed, bytes.get_string_from_utf8()]:
			var back = Cloud.decode(form)
			if str(back.get("name")) != d.name or int(back.get("stars", 0)) != 1240 or back.get("unlocked", {}).size() != 2: bad.append("decode of a %s failed: %s" % [type_string(typeof(form)), back])
		if Cloud.decode(null) != {} or Cloud.decode("junk") != {}: bad.append("junk decoded to something")
		Meta.vibration = false; Meta.gfx_low = true; Meta.tokens = ["mine"]; Meta.stars = 7
		var cloud = Meta.to_dict(); cloud.stars = 999; cloud.vibration = true; cloud.gfx_low = false; cloud.tokens = ["theirs"]; cloud.saved_at = 4242.0
		Cloud.pending = cloud; Cloud.pending_kind = "cloud"
		Cloud.settle(true)
		if Meta.stars != 999: bad.append("stars %d after taking the cloud copy" % Meta.stars)
		if Meta.vibration or not Meta.gfx_low: bad.append("this phone's settings were replaced")
		if not (Meta.tokens.has("mine") and Meta.tokens.has("theirs")): bad.append("tokens %s" % [Meta.tokens])
		if Meta.saved_at != 4242.0 or Meta.cloud_at != 4242.0: bad.append("stamps %s / %s" % [Meta.saved_at, Meta.cloud_at])
		var disk = JSON.parse_string(FileAccess.get_file_as_string(Meta.PATH))
		if not (disk is Dictionary) or int(disk.stars) != 999 or float(disk.saved_at) != 4242.0: bad.append("meta.json not written as taken")
		if Cloud.pick(Meta.to_dict(), cloud) != "same": bad.append("after taking it, the copies differ")
		Meta.stars += 1; Meta.save()
		if Cloud.pick(Meta.to_dict(), cloud) != "local": bad.append("a save after taking it should upload")
		if Cloud.pending_kind != "" or not Cloud.pending.is_empty(): bad.append("still pending")
		Meta.total_kills = 5; Meta.cloud_at = 1.0; Meta.save(false)   # played here, never matched the new copy below
		cloud = cloud.duplicate(); cloud.saved_at = 9999999999.0
		Cloud.pending = cloud; Cloud.pending_kind = "ask"
		menu.show_title()
		await _wait(0.6)
		if menu.screen != "cloud": bad.append("no choice screen: %s" % menu.screen)
		_grab().save_png(out + "/cloud_choice.png")
		Cloud.pending = {}; Cloud.pending_kind = ""
		Cloud.pgs = RefCounted.new()   # stands in for the Android plugin, so Settings shows the cloud line
		menu.show_settings()
		await _wait(0.6)
		var line = menu.find_children("*", "Label", true, false).filter(func(l): return l.text.begins_with("Cloud save"))
		if line.size() != 1 or line[0].size.y > 60: bad.append("cloud line in Settings: %s" % [line.map(func(l): return l.size)])
		_grab().save_png(out + "/cloud_settings.png")
		Cloud.pgs = null
		print("CLOUD bad=", bad)
		get_tree().quit()
	if "--notchtest" in args:   # a phone with a notch: the HUD and the menus move in from the covered edges, and a touch still lands
		var out: String = args[args.find("--notchtest") + 1]
		var bad = []
		test_insets = [44.0, 0.0, 30.0, 12.0]
		_start_run()
		await _wait(0.8)
		hud.touch = true
		var vs: Vector2 = get_viewport().get_visible_rect().size
		var cover = CanvasLayer.new(); cover.layer = 30; add_child(cover)   # the notch and the corner, drawn black in the shots
		for r in [Rect2(0, 0, 44, vs.y), Rect2(vs.x - 30, 0, 30, vs.y), Rect2(0, vs.y - 12, vs.x, 12)]:
			var cr = ColorRect.new(); cr.color = Color.BLACK; cr.position = r.position; cr.size = r.size; cover.add_child(cr)
		await _wait(0.3)
		if hud.global_position != Vector2(44, 0) or absf(hud.size.x - (vs.x - 74)) > 0.5 or absf(hud.size.y - (vs.y - 12)) > 0.5: bad.append("hud at %s size %s" % [hud.global_position, hud.size])
		var b = hud._buttons()
		for k in b:
			var c: Vector2 = b[k][0] + hud.global_position
			if c.x - b[k][1] < 44 or c.x + b[k][1] > vs.x - 30 or c.y - b[k][1] < 0 or c.y + b[k][1] > vs.y - 12: bad.append("%s under the notch at %s" % [k, c])
		var tp = InputEventScreenTouch.new(); tp.index = 2; tp.pressed = true; tp.position = b.fire[0] + hud.global_position   # in screen pixels
		hud.taps.clear(); hud._input(tp)
		if hud.fire_id != 2 and not hud.taps.has("use"): bad.append("a touch on FIRE missed")
		tp.pressed = false; hud._input(tp); hud.taps.clear()
		if not hud.over_slot(hud._slot_rects[0][0].get_center() + hud.global_position) if hud._slot_rects.size() else false: bad.append("a weapon slot missed")
		_grab().save_png(out + "/notch_hud.png")
		toggle_pause()
		await _wait(0.5)
		if menu.global_position != Vector2(44, 0): bad.append("menu at %s" % menu.global_position)
		_grab().save_png(out + "/notch_pause.png")
		toggle_pause(); test_insets = []; cover.queue_free()
		await _wait(0.2)
		if hud.global_position != Vector2.ZERO: bad.append("no notch, still inset")
		print("NOTCH bad=", bad)
		get_tree().quit()
	if "--savesafetest" in args:   # progress survives a broken or missing meta.json: the last good save (meta.json.bak) loads instead
		var bad = []
		var was: int = Meta.stars
		var keep: String = FileAccess.get_file_as_string(Meta.PATH)   # the player's own save, put back as it was at the end
		Meta.stars = 1234; Meta.save()
		Meta.stars = 1235; Meta.save()
		if FileAccess.file_exists(Meta.PATH + ".tmp"): bad.append("tmp left behind")
		var d = Meta._read_save()
		if not (d is Dictionary) or int(d.stars) != 1235: bad.append("save not read back: %s" % [d.get("stars") if d is Dictionary else d])
		var f = FileAccess.open(Meta.PATH, FileAccess.WRITE); f.store_string("{\"stars\": 12"); f.close()   # cut off mid-write
		d = Meta._read_save()
		if not (d is Dictionary) or int(d.stars) != 1234: bad.append("broken save: no fallback")
		DirAccess.remove_absolute(Meta.PATH)
		d = Meta._read_save()
		if not (d is Dictionary) or int(d.stars) != 1234: bad.append("missing save: no fallback")
		if int(Meta._read_save().get("v", 0)) != Meta.SAVE_V: bad.append("no version in meta.json")
		f = FileAccess.open(Meta.PATH, FileAccess.WRITE); f.store_string("{\"stars\": 777, \"fpk\": 3}"); f.close()   # a save from before versions
		Meta._ready()
		if Meta.stars != 777: bad.append("an old save without v didn't load (%d stars)" % Meta.stars)
		# leaving the app: the run in progress and the progress are saved, from play or from the pause menu
		Meta.clear_run(); Meta.stars = 4321
		_start_run()
		await _wait(0.5)
		Meta.clear_run(); toggle_pause()
		_notification(NOTIFICATION_APPLICATION_PAUSED)
		if Meta.load_run().is_empty(): bad.append("leaving the app didn't save the run")
		if int(Meta._read_save().get("stars", 0)) != 4321: bad.append("leaving the app didn't save the progress")
		toggle_pause(); Meta.clear_run()
		_notification(NOTIFICATION_WM_CLOSE_REQUEST)
		if Meta.load_run().is_empty(): bad.append("closing didn't save the run")
		Meta.clear_run()
		Meta.stars = was; Meta.save()
		if keep != "":
			f = FileAccess.open(Meta.PATH, FileAccess.WRITE); f.store_string(keep); f.close(); Meta._ready()
		print("SAVESAFE bad=", bad)
		get_tree().quit()
		return
	if "--lifetest" in args:   # the chef's squash & stretch and breathing, and the hit sparks: run, stop, dash, stand, shoot a veggie; <dir> gets life_<n>.png frames
		var out: String = args[args.find("--lifetest") + 1]
		open_lobby()
		await get_tree().create_timer(0.5).timeout
		var g = game
		g.me.pos = Vector2(4.0, 9.5) * D.TILE; g.snap_camera()
		var e = g.spawn_enemy("tomato", g.me.pos + Vector2(250, 0)); e.state = "idle"; e.hp = 9999.0
		var plan = [[0.7, Vector2(1, 0), false, false], [0.6, Vector2.ZERO, false, false], [0.05, Vector2(1, 0), false, true], [0.6, Vector2.ZERO, false, false], [1.0, Vector2.ZERO, false, false], [1.2, Vector2(0, 0.001), true, false]]
		var n = 0
		var bad = []
		for st in plan:
			test_move = st[1]; test_fire = st[2]
			if st[3]: g.me.inp.dash = true
			var tt = 0.0
			while tt < st[0]:
				g.me.energy = 999; e.pos.y = g.me.pos.y; e.hp = 9999.0
				await get_tree().create_timer(0.05).timeout
				tt += 0.05
				_grab().save_png(out + "/life_%03d.png" % n); n += 1
		test_move = Vector2.ZERO; test_fire = false
		leave_to_title()
		print("LIFE frames=%d bad=%s" % [n, bad])
		get_tree().quit()
		return
	if "--wdesctest" in args:   # weapon info boxes: short text and effect pills (cursed: the bad one red) and the Codex page; <dir> gets shots
		var out: String = args[args.find("--wdesctest") + 1]
		var bad = []
		for k in D.WEAPONS:
			var d: Dictionary = D.WEAPONS[k]
			if str(d.get("chip", "")) == "": bad.append("no chip: " + k)
			if d.trait.length() > 72: bad.append("long trait: " + k)
		open_lobby()
		await get_tree().create_timer(0.5).timeout
		var g = game
		g.me.pos = Vector2(5.5, 9.5) * D.TILE; g.snap_camera(); g.me.weapons[0] = "lemon"   # a held weapon with an effect icon on its slot
		for k in ["chopstick", "ladle", "katana", "hook", "lantern", "coffee", "tesla"]:
			g.room.pickups = g.room.pickups.filter(func(q): return q.type != "weapon")
			g.room.pickups.append(g._pickup("weapon", k, g.me.pos + Vector2(30, 10), 0.0, Vector2.ZERO, 30.0))
			await get_tree().create_timer(3.2).timeout   # past the legendary / mythic reveal's slow-mo
			if g.me.act == null or g.me.act.get("id", "") != k: bad.append("no info box for " + k)
			_grab().save_png(out + "/wdesc_%s.png" % k)
		paused = true; g.state = "pause"
		menu.show_codex()
		await get_tree().process_frame
		menu._codex_show("hook", true)
		await get_tree().create_timer(0.5).timeout
		_grab().save_png(out + "/wdesc_codex.png")
		leave_to_title()
		print("WDESC bad=", bad)
		get_tree().quit()
		return
	if "--recipetest" in args:   # the Chef's special cards after a boss: a glowing dish and a green pill each; <dir> gets a shot
		var out: String = args[args.find("--recipetest") + 1]
		open_lobby()
		await get_tree().create_timer(0.3).timeout
		paused = true; game.state = "pause"
		menu.show_recipes(["chili", "soup", "pancakes"], true)
		await get_tree().create_timer(1.0).timeout
		_grab().save_png(out + "/recipes.png")
		var bad = []
		for rc in D.RECIPES:
			if str(rc.get("chip", "")) == "": bad.append("no chip for " + rc.id)
		leave_to_title()
		print("RECIPE bad=", bad)
		get_tree().quit()
		return
	if "--lobbytest" in args:   # the Back Kitchen: every station opens its screen and Back comes back; the workbench
		# builds a found weapon for stars (one at a time, no starters); the hatch starts a run holding it; <dir> gets shots
		var out: String = args[args.find("--lobbytest") + 1]
		var bad = []
		var keep_meta = FileAccess.get_file_as_string("user://meta.json")
		Meta.tutorial_done = true; Meta.stars = 100; Meta.craft = ""; Meta.codex = {"cheese": D.CRAFT_FINDS[1], "egg": 1, "ketchup": 1}
		open_lobby()
		await get_tree().create_timer(0.6).timeout
		var g = game
		if g.room.type != "lobby" or g.room.stations.size() != D.STATIONS.size(): bad.append("no lobby with %d stations" % D.STATIONS.size())
		if not World.box_free(g.room, g.me.pos, g.me.r): bad.append("the chef starts inside something")
		_grab().save_png(out + "/lobby.png")
		var screens = {"chefs": "chars", "wardrobe": "wardrobe", "pets": "pets", "kitchen": "kitchen", "codex": "codex", "trophies": "trophies", "bench": "bench", "resto": "resto", "cloche": "cloche"}
		for s in g.room.stations:
			g.me.pos = Vector2(s.x, s.y + 40); g.me.vel = Vector2.ZERO
			await get_tree().create_timer(0.15).timeout
			if g.me.act == null or g.me.act.kind != "station" or g.me.act.id != s.id: bad.append("no prompt at the %s" % s.id); continue
			g._do_interact(g.me, g.me.act)
			await get_tree().process_frame
			if menu.screen != screens[s.id] or not paused: bad.append("the %s opened %s" % [s.id, menu.screen])
			if s.id == "bench":
				if Meta.craft_weapon("ketchup") or Meta.craft_weapon("melon"): bad.append("built a starter or an unfound weapon")
				menu._build("cheese")
				if Meta.craft != "cheese" or Meta.stars != 100 - D.CRAFT_STARS[1]: bad.append("build cheese: craft=%s stars=%d" % [Meta.craft, Meta.stars])
				menu._build("egg")
				if Meta.craft != "cheese": bad.append("built a second weapon")
				await get_tree().create_timer(0.8).timeout
				_grab().save_png(out + "/bench.png")
			menu._home()
			await get_tree().process_frame
			if menu.screen != "" or paused or not in_lobby or g.state != "play": bad.append("Back from the %s did not return to the lobby" % s.id)
		if not g.me.weapons.has("cheese"): bad.append("the lobby chef is not holding the built weapon")
		if g.room.npcs.size() != D.CHAR_ORDER.size() - 1: bad.append("%d chefs idle in the lobby" % g.room.npcs.size())
		Meta.unlocked["rosa"] = true; Meta.unlocked.erase("pip")
		for want in ["pip", "rosa"]:   # a locked chef shows how to unlock it; an unlocked one swaps in
			var n = g.room.npcs.filter(func(q): return q.ch == want)[0]
			g.me.pos = n.pos + Vector2(0, 20); g.me.vel = Vector2.ZERO
			await get_tree().create_timer(0.15).timeout
			if g.me.act == null or g.me.act.kind != "npc" or g.me.act.id != want: bad.append("no prompt at %s" % want); continue
			if want == "pip": _grab().save_png(out + "/lobby_npc.png")
			g._do_interact(g.me, g.me.act)
			await get_tree().process_frame
			if want == "pip":
				if menu.screen != "chars": bad.append("locked pip opened %s" % menu.screen)
				menu._home()
				await get_tree().process_frame
			elif my_char != "rosa" or g.me.ch != "rosa" or g.room.npcs.any(func(q): return q.ch == "rosa"): bad.append("did not swap to rosa")
		g.me.pos = Vector2(g.room.hatch.x, g.room.hatch.y + 60)
		await get_tree().create_timer(0.3).timeout
		_grab().save_png(out + "/lobby_fridge.png")
		g.me.pos = Vector2(g.room.hatch.x, g.room.hatch.y)
		await get_tree().create_timer(0.35).timeout
		_grab().save_png(out + "/lobby_suck.png")
		await get_tree().create_timer(0.6).timeout
		if in_lobby or g.room.type != "start": bad.append("the hatch did not start a run (room %s)" % g.room.type)
		if not g.me.weapons.has("cheese") or Meta.craft != "": bad.append("run weapons %s, craft left %s" % [g.me.weapons, Meta.craft])
		await get_tree().create_timer(1.0).timeout
		_grab().save_png(out + "/run.png")
		leave_to_title()
		var f = FileAccess.open("user://meta.json", FileAccess.WRITE); f.store_string(keep_meta); f.close()
		print("LOBBY bad=", bad)
		get_tree().quit()
		return
	if "--gunstest" in args:   # batch 2 weapons; --gunstest <dir> saves gun_<weapon>.png (use --fixed-fps 60)
		var out: String = args[args.find("--gunstest") + 1]
		var bad = []
		Meta.tutorial_done = true
		_start_run()
		var g = game
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		for i in cr.tiles.size():
			if cr.tiles[i] == D.T_COUNTER or cr.tiles[i] == D.T_PROP: cr.tiles[i] = D.T_FLOOR
		cr.props = []
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(2.8)
		g.pets.clear(); g.demo_zoom = 1.5
		var p = g.me
		var c = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
		var veg = func(at: Vector2):
			var e = _test_veg(at); e.tame = true; e.hp = 1e5; e.max_hp = 1e5
			return e
		var arm = func(k: String):
			g.enemies.clear(); g.ebul.clear(); g.pbul.clear(); g.parts.clear(); g.texts.clear(); g.combo = 0
			p.weapons = [k]; p.wi = 0; p.fire_cd = 0.0; p.charge = 0.0; p.held_shots = 0; p.ammo = 0; p.reload_t = 0.0; p.hot = false
		# salt & pepper: both kinds fly, and pepper on three salts makes the veggie sneeze (dizzy)
		arm.call("duo")
		var dv = veg.call(c + Vector2(150, 0))
		var pins = [[dv, c + Vector2(150, 0)]]
		var keys = {}
		test_fire = true
		for f in 150:
			await _hold(1, c, pins)
			for b in g.pbul: keys[b.key] = true
		test_fire = false
		_grab().save_png(out + "/gun_duo.png")
		if not (keys.has("duo") and keys.has("duo_pepper")) or dv.stun_t <= 0: bad.append("duo: shots %s, sneezed %s" % [keys.keys(), dv.stun_t > 0])
		# freezer: three hits freeze, the next shatters for triple damage and chips the veggie next to it
		arm.call("freezer")
		var fz = veg.call(c + Vector2(120, 0))
		var nb = veg.call(c + Vector2(150, 34))
		pins = [[fz, c + Vector2(120, 0)], [nb, c + Vector2(150, 34)]]
		var froze = false
		var big = 0.0
		var last: float = fz.hp
		test_fire = true
		for f in 110:
			await _hold(1, c, pins)
			if fz.frost_t > 0 and not froze: froze = true; _grab().save_png(out + "/gun_freezer.png")
			big = maxf(big, last - fz.hp); last = fz.hp
		test_fire = false
		if not froze or big < 2.5 or nb.hp >= 1e5: bad.append("freezer: froze %s, biggest hit %.1f, neighbour %.1f" % [froze, big, 1e5 - nb.hp])
		# pot lid: held up, it catches the shots coming at it; the next bash throws them back
		arm.call("potlid")
		var lv = veg.call(c + Vector2(60, 0))
		pins = [[lv, c + Vector2(60, 0)]]
		for y in [-40, -16, 8]:
			var from = c + Vector2(230, y)
			g.eshoot(from, (c + Vector2(0, -16) - from).angle(), 200, "tear")
		var held = 0
		var back = false
		var e0: float = p.energy
		test_fire = true
		for f in 130:
			await _hold(1, c, pins, false)
			if p.held_shots > held: held = p.held_shots; _grab().save_png(out + "/gun_potlid.png")
			back = back or g.pbul.any(func(b): return b.key == "potlid")
		test_fire = false
		if held < 2 or not back or lv.hp >= 1e5: bad.append("pot lid: caught %d, threw back %s, bash dmg %.1f" % [held, back, 1e5 - lv.hp])
		if absf(p.energy - e0) > 0.01: bad.append("pot lid used energy")
		# revolver: six shots then a reload; a tap in the gold zone reloads at once and the next shot crits; a miss costs time
		arm.call("revolver")
		var rv = veg.call(c + Vector2(150, 0))
		pins = [[rv, c + Vector2(150, 0)]]
		var fired = 0
		var reloading = false
		test_fire = true
		for f in 100:
			var cd0: float = p.fire_cd
			await _hold(1, c, pins)
			if p.fire_cd > cd0: fired += 1   # a shot starts the cooldown again
			if p.reload_t > 0 and not reloading: reloading = true; _grab().save_png(out + "/gun_revolver_reload.png")
		test_fire = false
		if fired != 6 or not reloading: bad.append("revolver: %d shots before the reload (%s)" % [fired, reloading])
		while p.reload_t > 0: await _hold(1, c, pins)
		p.ammo = 1; test_fire = true
		await _hold(1, c, pins)
		test_fire = false
		await _hold(int(60 * 1.2 * 0.6), c, pins)
		g.texts.clear()
		test_fire = true
		await _hold(2, c, pins)
		test_fire = false
		var perfect: bool = p.reload_t <= 0
		await _hold(30, c, pins)
		if not perfect or not g.texts.any(func(tx): return tx.txt.begins_with("CRIT")): bad.append("revolver: perfect reload %s, crit %s" % [perfect, g.texts.map(func(tx): return tx.txt)])
		p.ammo = 1; p.reload_t = 0.0; test_fire = true
		await _hold(1, c, pins)
		test_fire = false
		await _hold(2, c, pins)
		test_fire = true
		await _hold(1, c, pins)
		test_fire = false
		if p.reload_t < 1.3: bad.append("revolver: an early tap did not cost time (%.2f)" % p.reload_t)
		# spore: one veggie catches them, they spread to its neighbour, and when it falls they burst onto the next
		arm.call("spore")
		var sa = veg.call(c + Vector2(150, 0))
		var sb = veg.call(c + Vector2(190, 40))
		pins = [[sa, c + Vector2(150, 0)], [sb, c + Vector2(190, 40)]]
		test_fire = true
		await _hold(30, c, pins)
		test_fire = false
		var caught: bool = sa.spore_t > 0
		var spread = false
		for f in 120:
			await _hold(1, c, pins)
			if sb.spore_t > 0: spread = true; break
		_grab().save_png(out + "/gun_spore.png")
		var sc = veg.call(c + Vector2(150, -70))
		pins.append([sc, c + Vector2(150, -70)])
		sa.hp = 0.2
		await _hold(40, c, pins)
		if not caught or not spread or not sa.dead or sc.spore_t <= 0: bad.append("spore: caught %s, spread %s, burst %s %s" % [caught, spread, sa.dead, sc.spore_t > 0])
		# skillet: a long combo makes it hit much harder and burn
		arm.call("skillet")
		var kv = veg.call(c + Vector2(150, 0))
		pins = [[kv, c + Vector2(150, 0)]]
		var dmg = []
		for streak in [0, 30]:
			g.combo = streak; g.combo_t = 99.0; p.fire_cd = 0.0
			var h0: float = kv.hp
			test_fire = true
			await _hold(1, c, pins)
			test_fire = false
			await _hold(30, c, pins)
			dmg.append(h0 - kv.hp)
		var cold: float = dmg[0]
		var hot: float = dmg[1]
		_grab().save_png(out + "/gun_skillet.png")
		if hot < cold * 2.0 or kv.burn_t <= 0: bad.append("skillet: %.1f cold, %.1f at x30, burning %s" % [cold, hot, kv.burn_t > 0])
		g.combo = 0
		print("GUNS bad=", bad)
		get_tree().quit()
		return
	if "--usebtntest" in args:   # the fire button picks things up when something is in reach; energy orbs on a full bar; --usebtntest <dir> saves pictures
		var out: String = args[args.find("--usebtntest") + 1]
		var bad = []
		Meta.tutorial_done = true
		_start_run()
		var g = game
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(2.8)
		g.pets.clear(); g.enemies.clear(); g.room.pickups.clear()
		var p = g.me
		var c = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
		hud.touch = true
		# energy orbs come to the chef even with a full bar
		p.energy = p.max_energy
		g.drop_energy(c + Vector2(40, 0), 3)
		await _hold(90, c, [], false)
		var left = g.room.pickups.filter(func(k): return k.type == "energy").size()
		if left > 0 or p.energy > p.max_energy: bad.append("energy: %d orbs left on a full bar, energy %.1f/%.1f" % [left, p.energy, p.max_energy])
		# nothing in reach: the fire button fires
		var fire_at: Vector2 = hud._buttons().fire[0]
		var tap = func(down: bool):
			var ev = InputEventScreenTouch.new(); ev.index = 0; ev.pressed = down; ev.position = fire_at
			hud._input(ev)
		await _hold(10, c, [])
		_grab().save_png(out + "/usebtn_fire.png")
		tap.call(true)
		if hud.fire_id != 0 or hud.taps.has("use"): bad.append("fire: with nothing in reach the button didn't fire (fire_id %d, taps %s)" % [hud.fire_id, hud.taps])
		tap.call(false)
		hud.taps.clear()
		# a weapon on the floor: the button turns into a hand, and a tap takes the weapon (no shot)
		var had: Array = p.weapons.duplicate()
		g.room.pickups.append(g._pickup("weapon", "cutter", c + Vector2(30, 10), 0.0, Vector2.ZERO, 0.0))
		await _hold(45, c, [])
		if p.act == null or p.act.kind != "weapon": bad.append("use: no weapon in reach (act %s)" % [p.act])
		_grab().save_png(out + "/usebtn_hand.png")
		var shots: int = g.pbul.size()
		tap.call(true)
		var tapped: bool = hud.taps.has("use") and hud.fire_id == -1
		await _hold(3, c, [])
		tap.call(false)
		if not tapped or not p.weapons.has("cutter") or g.pbul.size() > shots: bad.append("use: tapped %s, weapons %s (had %s), %d new shots" % [tapped, p.weapons, had, g.pbul.size() - shots])
		# the potion button over the fire button: four quarters, a tap on one uses that slot
		p.belt = ["heal", "energy", "bigheal", "pw:shield"]
		for f in 10:
			p.pos = c; p.hp = 2
			await get_tree().process_frame
		_grab().save_png(out + "/usebtn_belt.png")
		var bc: Vector2 = hud._buttons().belt[0]
		var touch_at = func(at: Vector2, down: bool):
			var ev2 = InputEventScreenTouch.new(); ev2.index = 1; ev2.pressed = down; ev2.position = at
			hud._input(ev2)
		var slide_to = func(at: Vector2):
			var ev3 = InputEventScreenDrag.new(); ev3.index = 1; ev3.position = at
			hud._input(ev3)
		# a tap without sliding drinks nothing
		touch_at.call(bc, true); touch_at.call(bc, false)
		var tapped_nothing: bool = hud.taps.is_empty() and hud.belt_id == -1
		# hold, slide onto the 3rd bubble, and lift: that one is drunk
		touch_at.call(bc, true)
		slide_to.call(bc + (hud._bubble_at(2) - bc) * 0.6)
		var pick: int = hud.belt_pick
		for f in 3:
			p.pos = c; p.hp = 2
			await get_tree().process_frame
		_grab().save_png(out + "/usebtn_belt_open.png")
		touch_at.call(hud._bubble_at(2), false)
		var picked: Array = hud.taps.duplicate()
		await get_tree().process_frame
		await get_tree().process_frame
		if not tapped_nothing or pick != 2 or picked != ["item2"] or p.hp != p.max_hp or p.belt != ["heal", "energy", "pw:shield"]: bad.append("belt: a tap did %s, slide picked %d, lift sent %s, hp %d, belt %s" % [hud.taps if not tapped_nothing else "nothing", pick, picked, p.hp, p.belt])
		print("USEBTN bad=", bad)
		get_tree().quit()
		return
	if "--trickstest" in args:   # batch 5 weapons; --trickstest <dir> saves trick_<weapon>.png (use --fixed-fps 60)
		var out: String = args[args.find("--trickstest") + 1]
		var bad = []
		Meta.tutorial_done = true
		_start_run()
		var g = game
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		for i in cr.tiles.size():
			if cr.tiles[i] == D.T_COUNTER or cr.tiles[i] == D.T_PROP: cr.tiles[i] = D.T_FLOOR
		cr.props = []
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(2.8)
		g.pets.clear(); g.demo_zoom = 1.5
		var p = g.me
		var c = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
		var veg = func(at: Vector2):
			var e = _test_veg(at); e.tame = true; e.hp = 1e5; e.max_hp = 1e5
			return e
		var arm = func(k: String):
			g.enemies.clear(); g.ebul.clear(); g.pbul.clear(); g.parts.clear(); g.texts.clear(); g.turrets.clear(); g.room.pickups.clear()
			p.weapons = [k]; p.wi = 0; p.fire_cd = 0.0; p.energy = p.max_energy; p.pos = c; p.vel = Vector2.ZERO; p.aim = 0.0; p.hp = 99; p.held_shots = 0; p.melee_cd = 1e9; p.wind = 0.0
		# Stinky Cheese Bomb: it lands in a stink cloud; a veggie in it runs from it, and shoots nothing meanwhile
		arm.call("stinkbomb")
		var sv = _test_veg(c + Vector2(170, 0)); sv.hp = 1e5; sv.max_hp = 1e5
		g.fire_weapon(p)
		await _hold(45, c, [[sv, c + Vector2(170, 0)]])
		var cloud = g.pbul.filter(func(q): return q.kind == "stink")
		if cloud.size() != 1 or sv.fear_t <= 0: bad.append("stinkbomb: %d clouds, fear %.2f" % [cloud.size(), sv.fear_t])
		else:
			var d0: float = sv.pos.distance_to(cloud[0].pos)
			var shots0: int = g.ebul.size()
			await _hold(20, c, [])
			_grab().save_png(out + "/trick_stinkbomb.png")
			await _hold(30, c, [])
			if sv.pos.distance_to(cloud[0].pos) < d0 + 40 or g.ebul.size() > shots0: bad.append("stinkbomb: ran %.0f px, %d new shots" % [sv.pos.distance_to(cloud[0].pos) - d0, g.ebul.size() - shots0])
		# Cookie Cutter Shuriken: a hit adds 5% of the veggie's full health, but never more than the floor's cap
		arm.call("cutter")
		var k1 = veg.call(c + Vector2(150, 0)); k1.max_hp = 20.0
		g.fire_weapon(p)
		for f in 30:
			p.pos = c; k1.pos = c + Vector2(150, 0)
			await get_tree().process_frame
			if f == 6: _grab().save_png(out + "/trick_cutter.png")
		var cut_small: float = 1e5 - k1.hp
		k1.max_hp = 1e5; k1.hp = 1e5; p.fire_cd = 0.0; p.aim = 0.0
		g.fire_weapon(p)
		await _hold(30, c, [[k1, c + Vector2(150, 0)]])
		var cap: float = D.WEAPONS.cutter.cutter.cap * g.hp_scale()
		if absf(cut_small - 2.0) > 0.01 or absf(1e5 - k1.hp - 1.0 - cap) > 0.01: bad.append("cutter: a hit on 20 health did %.2f (want 2), on a huge one %.2f (want %.2f)" % [cut_small, 1e5 - k1.hp, 1.0 + cap])
		# Spill-Over Saucepan: what's left after a chop spills on, veggie to veggie
		arm.call("saucepan")
		var s1 = veg.call(c + Vector2(140, 0)); s1.hp = 1.0
		var s2 = veg.call(c + Vector2(200, 40)); s2.hp = 1.5
		var s3 = veg.call(c + Vector2(260, 0))
		g.fire_weapon(p)
		for f in 40:
			p.pos = c; s3.pos = c + Vector2(260, 0)
			await get_tree().process_frame
			if f == 16: _grab().save_png(out + "/trick_saucepan.png")
		if not s1.dead or not s2.dead or absf(1e5 - s3.hp - 2.0) > 0.01: bad.append("saucepan: chopped %s %s, the last got %.2f (want 2)" % [s1.dead, s2.dead, 1e5 - s3.hp])
		# Egg Beater Dynamo: standing still it hits plain; walking winds it up, and the next shot gets it all
		arm.call("dynamo")
		var dv = veg.call(c + Vector2(160, 0))
		g.fire_weapon(p)
		await _hold(30, c, [[dv, c + Vector2(160, 0)]])
		var still: float = 1e5 - dv.hp
		test_move = Vector2(0, 1)
		for f in 36:
			dv.pos = c + Vector2(160, 0)
			await get_tree().process_frame
		test_move = Vector2.ZERO
		var wound: float = p.wind
		p.pos = c; p.vel = Vector2.ZERO; p.aim = 0.0; p.fire_cd = 0.0
		var h1: float = dv.hp
		g.fire_weapon(p)
		var after: float = p.wind
		for f in 30:
			p.pos = c; dv.pos = c + Vector2(160, 0)
			await get_tree().process_frame
			if f == 7: _grab().save_png(out + "/trick_dynamo.png")
		var moved: float = h1 - dv.hp
		if absf(still - 1.6) > 0.01 or wound < 0.3 or after > 0.0 or absf(moved - 1.6 * (1 + 2.5 * wound)) > 0.05: bad.append("dynamo: still %.2f, wound %.2f, then %.2f, hit %.2f" % [still, wound, after, moved])
		# Double Boiler: a ghost copy follows from the same spot 0.4 s later, at 70%
		arm.call("boiler")
		var bv = veg.call(c + Vector2(300, 0))
		g.fire_weapon(p)
		var ghosts := 0
		for f in 70:
			p.pos = c; bv.pos = c + Vector2(300, 0)
			await get_tree().process_frame
			ghosts = maxi(ghosts, g.pbul.filter(func(q): return q.key == "boiler_ghost").size())
			if f == 29: _grab().save_png(out + "/trick_boiler.png")
		if ghosts != 1 or absf(1e5 - bv.hp - D.WEAPONS.boiler.dmg * 1.7) > 0.01: bad.append("boiler: %d ghosts, dmg %.2f (want %.2f)" % [ghosts, 1e5 - bv.hp, D.WEAPONS.boiler.dmg * 1.7])
		# Reduction Sauce: three hits boil a veggie down to half size; stepping on it squashes it
		arm.call("reduction")
		var rv = veg.call(c + Vector2(150, 0))
		var r0: float = rv.r
		var early = false
		for k in 3:
			p.fire_cd = 0.0; p.aim = 0.0; g.fire_weapon(p)
			await _hold(20, c, [[rv, c + Vector2(150, 0)]])
			if k < 2 and rv.shrink_t > 0: early = true
		var shrunk: bool = rv.shrink_t > 0 and absf(rv.r - r0 * D.WEAPONS.reduction.reduce.k) < 0.01
		p.pos = c + Vector2(90, 0)
		await get_tree().process_frame
		_grab().save_png(out + "/trick_reduction.png")
		p.pos = rv.pos + Vector2(-4, 0)
		for f in 3: await get_tree().process_frame
		if early or not shrunk or not rv.dead: bad.append("reduction: early %s, shrunk %s (r %.1f of %.1f), squashed %s" % [early, shrunk, rv.r, r0, rv.dead])
		# Cardboard Chef Cutout: veggies go for it, their shots break on it, and it bursts into dazing confetti
		arm.call("cutout")
		g.fire_weapon(p)
		var dec = g.turrets.filter(func(q): return q.get("kind", "") == "decoy")
		if dec.size() != 1 or absf(dec[0].pos.distance_to(c) - D.WEAPONS.cutout.decoy.dist) > 2: bad.append("cutout: %d cutouts" % dec.size())
		else:
			var dc = dec[0]
			var tv = _test_veg(c + Vector2(0, 200)); tv.hp = 1e5; tv.max_hp = 1e5   # free: it should turn to the cutout, not the chef
			var bz = veg.call(dc.pos + Vector2(50, 0))
			g.eshoot(dc.pos + Vector2(90, -26), PI, 220, "dart")
			for f in 40:
				p.pos = c; p.hp = 99; bz.pos = dc.pos + Vector2(50, 0)
				await get_tree().process_frame
				if f == 12: _grab().save_png(out + "/trick_cutout.png")
			var looked: float = tv.look.x
			if dc.hp >= D.WEAPONS.cutout.decoy.hp or not g.ebul.is_empty() or looked < 0.2: bad.append("cutout: hp %d, %d shots left, the veggie looks %.2f its way" % [dc.hp, g.ebul.size(), looked])
			dc.t = 0.01
			for f in 6:
				p.pos = c; p.hp = 99
				await get_tree().process_frame
			_grab().save_png(out + "/trick_cutout_burst.png")
			if g.turrets.has(dc) or absf(1e5 - bz.hp - D.WEAPONS.cutout.dmg) > 0.01 or bz.stun_t <= 1.0: bad.append("cutout: burst did %.1f, stun %.2f, still up %s" % [1e5 - bz.hp, bz.stun_t, g.turrets.has(dc)])
		# Blood Orange Juicer: the 25th veggie it chops heals half a heart and brings a fire-rate rush, even at full health
		arm.call("juicer")
		p.hp = 3; p.juice = 0
		for k in 24: g._juice_kill(p, 25)
		var j24: int = p.juice
		var jt = veg.call(c + Vector2(150, 0)); jt.hp = 0.5
		g.fire_weapon(p)
		for f in 20:
			p.pos = c
			await get_tree().process_frame
			if f == 4: _grab().save_png(out + "/trick_juicer.png")
		var healed: bool = p.hp == 4 and p.juice == 0
		p.hp = p.max_hp; p.juice = 24; g._juice_kill(p, 25)
		var kept: bool = p.juice == 0 and p.hp == p.max_hp and g.pw(p, "rapid")   # full health: the glass still pops for the rush
		p.hp = p.max_hp - 1; p.juice = 24; g._juice_kill(p, 25)
		if j24 != 24 or not healed or not kept or p.hp != p.max_hp or p.juice != 0: bad.append("juicer: %d after 24, healed %s, rush at full hp %s, then hp %d juice %d" % [j24, healed, kept, p.hp, p.juice])
		print("TRICKS bad=", bad)
		get_tree().quit()
		return
	if "--gadgettest" in args:   # batch 4 weapons; --gadgettest <dir> saves gadget_<weapon>.png (use --fixed-fps 60)
		var out: String = args[args.find("--gadgettest") + 1]
		var bad = []
		Meta.tutorial_done = true
		_start_run()
		var g = game
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		for i in cr.tiles.size():
			if cr.tiles[i] == D.T_COUNTER or cr.tiles[i] == D.T_PROP: cr.tiles[i] = D.T_FLOOR
		cr.props = []
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(2.8)
		g.pets.clear(); g.demo_zoom = 1.5
		var p = g.me
		var c = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
		var veg = func(at: Vector2):
			var e = _test_veg(at); e.tame = true; e.hp = 1e5; e.max_hp = 1e5
			return e
		var arm = func(k: String):
			g.enemies.clear(); g.ebul.clear(); g.pbul.clear(); g.parts.clear(); g.texts.clear(); g.turrets.clear(); g.room.pickups.clear()
			p.weapons = [k]; p.wi = 0; p.fire_cd = 0.0; p.energy = p.max_energy; p.pos = c; p.vel = Vector2.ZERO; p.aim = 0.0; p.hp = 99; p.held_shots = 0; p.melee_cd = 1e9
		# Cheese Grater: shreds pile up to +40%, and then everything hits that much harder
		arm.call("grater")
		var gv = veg.call(c + Vector2(140, 0))
		for f in 90:
			if f % 4 == 0:
				p.fire_cd = 0.0; p.aim = 0.0; g.fire_weapon(p)
			p.pos = c; p.hp = 99; p.melee_cd = 1e9; gv.pos = c + Vector2(140, 0)
			await get_tree().process_frame
			if f == 50: _grab().save_png(out + "/gadget_grater.png")
		var h0: float = gv.hp
		g.damage_enemy(gv, 1.0, Vector2.ZERO, false)
		if absf(gv.shred - 0.4) > 0.001 or gv.shred_t <= 0 or absf(h0 - gv.hp - 1.4) > 0.01: bad.append("grater: shred %.2f, a 1-damage hit did %.2f" % [gv.shred, h0 - gv.hp])
		# Kitchen Timer: it rings after 3 s, and the veggie takes again all it took meanwhile
		arm.call("timer")
		var tv = veg.call(c + Vector2(140, 0))
		g.fire_weapon(p)
		for f in 30:
			tv.pos = c + Vector2(140, 0)
			await get_tree().process_frame
			if tv.timer_t > 0: break
		if tv.timer_t <= 0: bad.append("timer: no timer went on")
		g.damage_enemy(tv, 10.0, Vector2.ZERO, false)
		var stored: float = tv.timer_dmg
		var th: float = tv.hp
		for f in 60:
			tv.pos = c + Vector2(140, 0); p.pos = c
			await get_tree().process_frame
		_grab().save_png(out + "/gadget_timer.png")
		for f in 150:
			if tv.timer_t <= 0: break
			tv.pos = c + Vector2(140, 0); p.pos = c
			await get_tree().process_frame
		if stored < 10.0 or tv.timer_t > 0 or absf(th - tv.hp - stored) > 0.01: bad.append("timer: stored %.1f, the ring did %.1f" % [stored, th - tv.hp])
		# ...and a veggie chopped before it rings goes off in a small blast at half of it
		arm.call("timer")
		var t1 = veg.call(c + Vector2(140, 0))
		var t2 = veg.call(c + Vector2(170, 30))
		t1.timer_t = 3.0; t1.timer_owner = p
		g.damage_enemy(t1, 20.0, Vector2.ZERO, false)
		t1.hp = 1.0
		g.damage_enemy(t1, 2.0, Vector2.ZERO, false)
		if not t1.dead or absf(1e5 - t2.hp - 11.0) > 0.01: bad.append("timer: the early blast did %.1f (want 11)" % (1e5 - t2.hp))
		# String Cheese Bolas: two balls fly apart; the string between them cuts and slows a row of veggies
		arm.call("bolas")
		var row = []
		for k in 3: row.append(veg.call(c + Vector2(230, -40 + k * 40)))
		g.fire_weapon(p)
		if g.pbul.size() != 2: bad.append("bolas: %d balls" % g.pbul.size())
		for f in 40:
			for k in 3: row[k].pos = c + Vector2(230, -40 + k * 40)
			p.pos = c
			await get_tree().process_frame
			if f == 15: _grab().save_png(out + "/gadget_bolas.png")
		for k in 3:
			if row[k].hp >= 1e5 or row[k].slow_t <= 0: bad.append("bolas: veggie %d was not cut (dmg %.1f, slow %.1f)" % [k, 1e5 - row[k].hp, row[k].slow_t])
		# Crumb Vacuum: held, it sucks up veggie shots and nibbles the veggie; let go, they all fly back at it
		arm.call("vacuum")
		var vv = veg.call(c + Vector2(160, 0))
		for k in 6: g.eshoot(c + Vector2(120, -68 + k * 20), PI, 200, "dart")
		test_fire = true
		for f in 30:
			p.pos = c; p.energy = p.max_energy; p.melee_cd = 1e9; vv.pos = c + Vector2(160, 0)
			await get_tree().process_frame
			if f == 8: _grab().save_png(out + "/gadget_vacuum.png")
		var caught: int = p.held_shots
		test_fire = false; test_move = Vector2(0, 0.01)   # let go, still auto-aiming (as on a phone)
		var vh: float = vv.hp
		for f in 40:
			p.pos = c; vv.pos = c + Vector2(160, 0)
			await get_tree().process_frame
		test_move = Vector2.ZERO
		if caught != 6 or p.held_shots != 0 or 1e5 - vh < 0.1 or vh - vv.hp < 2.4: bad.append("vacuum: caught %d, nibbled %.1f, blown back %.1f" % [caught, 1e5 - vh, vh - vv.hp])
		# Pancake Flipper: the veggie goes up, can't act, takes +50%, and comes down again
		arm.call("flipper")
		var fv = veg.call(c + Vector2(60, 0))
		g.fire_weapon(p)
		var air: float = fv.air_t
		var stunned: bool = fv.stun_t > 0
		var fh: float = fv.hp
		g.damage_enemy(fv, 2.0, Vector2.ZERO, false)
		var fd: float = fh - fv.hp
		for f in 20:
			fv.pos = c + Vector2(60, 0); p.pos = c
			await get_tree().process_frame
		_grab().save_png(out + "/gadget_flipper.png")
		for f in 50:
			fv.pos = c + Vector2(60, 0); p.pos = c
			await get_tree().process_frame
		if air <= 0 or not stunned or absf(fd - 3.0) > 0.01 or fv.air_t > 0: bad.append("flipper: air %.2f, stunned %s, a 2-damage hit did %.2f, still up %.2f" % [air, stunned, fd, fv.air_t])
		# Slow Cooker: set down ahead; a veggie shot in its steam crawls, one outside does not; a veggie in it simmers
		arm.call("cooker")
		g.fire_weapon(p)
		var pot = g.turrets.filter(func(q): return q.get("kind", "") == "cooker")
		if pot.size() != 1 or pot[0].pos.distance_to(c) < 100: bad.append("cooker: %d pots" % pot.size())
		else:
			var cv = veg.call(pot[0].pos + Vector2(30, 0))
			g.eshoot(pot[0].pos + Vector2(-60, -30), 0.0, 200, "dart")
			g.eshoot(c + Vector2(-100, 220), 0.0, 200, "dart")
			var in0: Vector2 = g.ebul[0].pos
			var out0: Vector2 = g.ebul[1].pos
			for f in 30:
				p.pos = c; cv.pos = pot[0].pos + Vector2(30, 0)
				await get_tree().process_frame
				if f == 20: _grab().save_png(out + "/gadget_cooker.png")
			var sk: float = g.ebul[0].pos.distance_to(in0) / maxf(g.ebul[1].pos.distance_to(out0), 1.0)
			if absf(sk - D.WEAPONS.cooker.cooker.slow) > 0.05 or cv.hp >= 1e5: bad.append("cooker: shots in the steam move at %.2f, simmered %.1f" % [sk, 1e5 - cv.hp])
		# Gingerbread Squad: two men run at a veggie off to the side and blow up on it
		arm.call("gingerbread")
		var gb = veg.call(c + Vector2(180, 90))
		g.fire_weapon(p)
		var men: int = g.pbul.size()
		for f in 120:
			p.pos = c; gb.pos = c + Vector2(180, 90)
			await get_tree().process_frame
			if f == 25: _grab().save_png(out + "/gadget_gingerbread.png")
		if men != 2 or 1e5 - gb.hp < 5.0: bad.append("gingerbread: %d men, dmg %.1f" % [men, 1e5 - gb.hp])
		# Tip Flipper: a shot costs a tip; the coin lands where it stopped, and picking it back up is not a new tip
		arm.call("tipflip")
		g.stats.coins = 2
		var earned: int = g.stats.tips_earned
		var tf = veg.call(c + Vector2(160, 0))
		g.fire_weapon(p)
		var after_shot: int = g.stats.coins
		for f in 20:
			p.pos = c; tf.pos = c + Vector2(160, 0)
			await get_tree().process_frame
			if f == 3: _grab().save_png(out + "/gadget_tipflip.png")
		var back = g.room.pickups.filter(func(q): return q.type == "coin" and q.id == "back")
		if after_shot != 1 or tf.hp >= 1e5 or back.size() != 1: bad.append("tipflip: tips %d after a shot, dmg %.1f, %d coins back" % [after_shot, 1e5 - tf.hp, back.size()])
		else:
			for f in 60:
				if g.room.pickups.has(back[0]): p.pos = back[0].pos
				await get_tree().process_frame
			if g.stats.coins != 2 or g.stats.tips_earned != earned: bad.append("tipflip: the coin came back: tips %d, earned %d -> %d" % [g.stats.coins, earned, g.stats.tips_earned])
		g.stats.coins = 0
		if g.shot_weapon(p) != "": bad.append("tipflip: fires with no tips")
		print("GADGET bad=", bad)
		get_tree().quit()
		return
	if "--bakertest" in args:   # batch 3 weapons; --bakertest <dir> saves bake_<weapon>.png (use --fixed-fps 60)
		var out: String = args[args.find("--bakertest") + 1]
		var bad = []
		Meta.tutorial_done = true
		_start_run()
		var g = game
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		for i in cr.tiles.size():
			if cr.tiles[i] == D.T_COUNTER or cr.tiles[i] == D.T_PROP: cr.tiles[i] = D.T_FLOOR
		cr.props = []
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(2.8)
		g.pets.clear(); g.demo_zoom = 1.5
		var p = g.me
		var c = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
		var veg = func(at: Vector2):
			var e = _test_veg(at); e.tame = true; e.hp = 1e5; e.max_hp = 1e5
			return e
		var arm = func(k: String):
			g.enemies.clear(); g.ebul.clear(); g.pbul.clear(); g.parts.clear(); g.texts.clear()
			p.weapons = [k]; p.wi = 0; p.fire_cd = 0.0; p.energy = p.max_energy; p.pos = c; p.vel = Vector2.ZERO; p.aim = 0.0; p.hp = 99
		# Pop-Up Toaster: the toast lands on the veggie ahead, the chef pops up there, and the blast hurts it
		arm.call("toaster")
		var tv = veg.call(c + Vector2(200, 0))
		g.fire_weapon(p)
		var popped = false
		for f in 45:
			tv.pos = c + Vector2(200, 0); p.hp = 99
			await get_tree().process_frame
			if not popped and p.pos.distance_to(c) > 120: popped = true; _grab().save_png(out + "/bake_toaster.png")
		if not popped or tv.hp >= 1e5: bad.append("toaster: moved %.0f, dmg %.1f" % [p.pos.distance_to(c), 1e5 - tv.hp])
		# ...but never into a wall: a toast thrown at the wall leaves the chef where he was
		arm.call("toaster")
		p.pos = Vector2((D.RW - 3.5) * D.TILE, c.y)
		g.fire_weapon(p)
		for f in 45:
			p.hp = 99
			await get_tree().process_frame
		if not World.box_free(g.room, p.pos, p.r, D.FOOT_RY): bad.append("toaster: the chef landed in a wall at %s" % p.pos)
		# Sourdough Starter: five kills make the next shot 20% stronger
		arm.call("sourdough")
		g.fire_weapon(p)
		var base: float = g.pbul[-1].dmg
		g.pbul.clear()
		for i in 5:
			var sv = _test_veg(c + Vector2(120, 0)); sv.hp = 0.5; sv.tame = true
			p.fire_cd = 0.0; p.pos = c; p.aim = 0.0; g.fire_weapon(p)
			for f in 40:
				if sv.dead: break
				sv.pos = c + Vector2(120, 0)
				await get_tree().process_frame
		g.pbul.clear(); p.pos = c; p.aim = 0.0
		g.fire_weapon(p)
		var fed: float = g.pbul[-1].dmg
		for f in 6: await get_tree().process_frame
		_grab().save_png(out + "/bake_sourdough.png")
		if p.dough != 5 or absf(fed - base * 1.2) > 0.01: bad.append("sourdough: fed %d, dmg %.2f -> %.2f" % [p.dough, base, fed])
		# Mirror Glaze Beam: aimed into a wall, it bounces and hurts a veggie on its second leg
		arm.call("mirror")
		p.dough = 0; p.aim = -PI / 4
		var pts: PackedVector2Array = g.beam_path(g.muzzle(p), p.aim, D.WEAPONS.mirror.beam.len, D.WEAPONS.mirror.beam.bounce)
		if pts.size() < 4: bad.append("mirror: the beam bounced %d times" % (pts.size() - 2))
		else:
			var spot: Vector2 = pts[1].lerp(pts[2], 0.6)
			if spot.distance_to(Geometry2D.get_closest_point_to_segment(spot, pts[0], pts[1])) < 60: bad.append("mirror: test spot is on the first leg")
			var mv = veg.call(spot)
			for f in 30:
				p.fire_cd = 0.0; p.aim = -PI / 4; p.pos = c; mv.pos = spot + Vector2(0, mv.r)
				g.fire_weapon(p)
				await get_tree().process_frame
			if mv.hp >= 1e5: bad.append("mirror: the veggie past the bounce took no damage")
			# the picture: auto-aim at a veggie on the first leg, so the game fires and draws the beam as in play
			var av = veg.call(Vector2.ZERO); g.demo_zoom = 1.0
			var a0: Vector2 = c + Vector2(0, -18) + Vector2.from_angle(-PI / 4) * 110
			test_fire = true
			for f in 24:
				p.pos = c; p.energy = p.max_energy; av.pos = a0 + Vector2(0, av.r); mv.pos = spot + Vector2(0, mv.r)
				await get_tree().process_frame
			test_fire = false
			_grab().save_png(out + "/bake_mirror.png")
		# Pantry Cannon: veggies, spice and sweets in the pantry make bouncing, burning and slowing shots, none used up
		arm.call("pantry")
		var pan: Dictionary = g.pantry()
		pan.clear(); pan["veg"] = 1; pan["spice"] = 2; pan["sweet"] = 1
		var kv = veg.call(c + Vector2(150, 0))
		var seen = {}
		var burned = false
		var slowed = false
		for f in 90:
			if f % 6 == 0:
				p.fire_cd = 0.0; p.aim = 0.0; p.pos = c; g.fire_weapon(p)
				var nb = g.pbul[-1]
				seen[nb.key] = true
				if nb.key == "pantry_veg" and nb.bounce < 2: bad.append("pantry: a veggie shot does not bounce")
			kv.pos = c + Vector2(150, 0)
			burned = burned or kv.burn_t > 0; slowed = slowed or kv.slow_t > 0
			await get_tree().process_frame
			if f == 40: _grab().save_png(out + "/bake_pantry.png")
		if seen.size() != 3 or not seen.has("pantry_veg") or not burned or not slowed: bad.append("pantry: shots %s, burned %s, slowed %s" % [seen.keys(), burned, slowed])
		if pan.get("veg", 0) != 1 or pan.get("spice", 0) != 2 or pan.get("sweet", 0) != 1: bad.append("pantry: ingredients were used up %s" % pan)
		pan.clear(); arm.call("pantry"); g.fire_weapon(p)
		if g.pbul[-1].key != "pantry": bad.append("pantry: an empty pantry fired %s" % g.pbul[-1].key)
		# the starter starts again on every floor
		p.dough = 7
		g.start_floor(g.fi, g.floor_n + 1)
		await _wait(0.3)
		if p.dough != 0: bad.append("sourdough: the starter kept %d on a new floor" % p.dough)
		print("BAKE bad=", bad)
		get_tree().quit()
		return
	if "--bladetest" in args:   # melee weapons and the Mythic rarity; --bladetest <dir> saves blade_<weapon>.png (use --fixed-fps 60)
		var out: String = args[args.find("--bladetest") + 1]
		var bad = []
		Meta.tutorial_done = true
		_start_run()
		var g = game
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		for i in cr.tiles.size():
			if cr.tiles[i] == D.T_COUNTER or cr.tiles[i] == D.T_PROP: cr.tiles[i] = D.T_FLOOR
		cr.props = []
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(2.8)
		g.pets.clear(); g.demo_zoom = 1.5
		var p = g.me
		var c = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
		var veg = func(at: Vector2):
			var e = _test_veg(at); e.tame = true; e.hp = 1e5; e.max_hp = 1e5
			return e
		var arm = func(k: String):
			g.enemies.clear(); g.ebul.clear(); g.pbul.clear(); g.parts.clear()
			p.weapons = [k]; p.wi = 0; p.fire_cd = 0.0; p.charge = 0.0; p.marks.clear(); p.energy = 100.0
		# santoku: every third slash is the heavy one; slashes cut veggie shots; no energy
		arm.call("santoku")
		var d1 = veg.call(c + Vector2(60, 0))
		var pins = [[d1, c + Vector2(60, 0)]]
		var hits = []
		for s in 3:
			var hp0: float = d1.hp
			p.fire_cd = 0.0; test_fire = true
			await _hold(1, c, pins, false)
			test_fire = false
			hits.append(hp0 - d1.hp)
			await _hold(6, c, pins, false)
		if hits[2] < hits[0] * 2.0: bad.append("santoku finisher: %s" % [hits])
		g.eshoot(c + Vector2(50, -10), PI, 120, "tear")
		p.fire_cd = 0.0; test_fire = true
		await _hold(1, c, pins, false)
		test_fire = false
		if not g.ebul.is_empty(): bad.append("santoku did not cut the veggie shot")
		if absf(p.energy - 100.0) > 0.01: bad.append("santoku used energy: %.1f" % p.energy)
		_grab().save_png(out + "/blade_santoku.png")
		# tenderizer: everything around is hit and dizzy
		arm.call("tenderizer")
		var ring = []
		for i in 4:
			var at = c + Vector2(55, 0).rotated(i * TAU / 4 + 0.3)
			ring.append([veg.call(at), at])
		p.fire_cd = 0.0; test_fire = true
		await _hold(1, c, ring, false)
		test_fire = false
		await _hold(3, c, ring, false)
		_grab().save_png(out + "/blade_tenderizer.png")
		if ring.any(func(q): return q[0].hp >= 1e5 or q[0].stun_t <= 0): bad.append("tenderizer: %s" % [ring.map(func(q): return [1e5 - q[0].hp, q[0].stun_t])])
		# rolling pin: the chef charges ahead through a veggie
		arm.call("rollingpin")
		var d2 = veg.call(c + Vector2(110, 0))
		p.fire_cd = 0.0; test_fire = true
		await _hold(1, c, [[d2, c + Vector2(110, 0)]], false)
		test_fire = false
		var moved: float = p.pos.distance_to(c)
		_grab().save_png(out + "/blade_rollingpin.png")
		if moved < 100 or d2.hp >= 1e5: bad.append("rolling pin: moved %.0f, dmg %.1f" % [moved, 1e5 - d2.hp])
		# bone chopper: a veggie under a quarter health goes in one chop
		arm.call("chopper")
		var d3 = veg.call(c + Vector2(60, 0)); d3.hp = 2e4
		p.fire_cd = 0.0; test_fire = true
		await _hold(1, c, [[d3, c + Vector2(60, 0)]], false)
		test_fire = false
		if not d3.dead: bad.append("bone chopper left a weak veggie on %.0f" % d3.hp)
		await _hold(4, c, [], false)
		_grab().save_png(out + "/blade_chopper.png")
		# rapier: one thrust reaches far, the tip hits hardest
		arm.call("rapier")
		var nv = veg.call(c + Vector2(50, 0))
		var tv = veg.call(c + Vector2(150, 0))
		pins = [[nv, c + Vector2(50, 0)], [tv, c + Vector2(150, 0)]]
		p.fire_cd = 0.0; test_fire = true
		await _hold(1, c, pins, false)
		test_fire = false
		await _hold(2, c, pins, false)
		_grab().save_png(out + "/blade_rapier.png")
		if 1e5 - nv.hp <= 0 or (1e5 - tv.hp) < (1e5 - nv.hp) * 1.5: bad.append("rapier: near %.1f, tip %.1f" % [1e5 - nv.hp, 1e5 - tv.hp])
		# pizza peel: the veggie in front is flung into the one behind it
		arm.call("pizzapeel")
		var fv = veg.call(c + Vector2(60, 0))
		var bv = veg.call(c + Vector2(170, 0))
		p.fire_cd = 0.0; test_fire = true
		await _hold(1, c, [[bv, c + Vector2(170, 0)]], false)
		test_fire = false
		await _hold(8, c, [[bv, c + Vector2(170, 0)]], false)
		_grab().save_png(out + "/blade_pizzapeel.png")
		await _hold(24, c, [[bv, c + Vector2(170, 0)]], false)
		if fv.pos.x < c.x + 120 or bv.hp >= 1e5: bad.append("pizza peel: flung %.0f, the one behind took %.1f" % [fv.pos.x - c.x, 1e5 - bv.hp])
		# flail: held, it hits all round and swats shots
		arm.call("flail")
		var fl = []
		for i in 3:
			var at = c + Vector2(60, 0).rotated(i * TAU / 3)
			fl.append([veg.call(at), at])
		g.eshoot(c + Vector2(-40, -60), PI / 2, 60, "tear")
		test_fire = true
		await _hold(20, c, fl, false)
		_grab().save_png(out + "/blade_flail.png")
		test_fire = false
		if fl.any(func(q): return q[0].hp >= 1e5): bad.append("flail missed a veggie")
		if not g.ebul.is_empty(): bad.append("flail did not swat the shot")
		await _hold(20, c, fl, false)
		# katana: hold to mark, let go to cut through them all
		arm.call("katana")
		var ks = []
		for i in 3:
			var at = c + Vector2(140 + i * 50, -40 + i * 40)
			ks.append([veg.call(at), at])
		test_fire = true
		await _hold(30, c, ks, false)
		var marked: int = p.marks.size()
		_grab().save_png(out + "/blade_katana_marks.png")
		test_fire = false
		await _hold(1, c, ks, false)
		var jumped: float = p.pos.distance_to(c)
		_grab().save_png(out + "/blade_katana.png")
		if marked < 3 or jumped < 60 or ks.any(func(q): return q[0].hp >= 1e5): bad.append("katana: %d marks, jumped %.0f, dmg %s" % [marked, jumped, ks.map(func(q): return 1e5 - q[0].hp)])
		# Mythic: never from a plain roll, sometimes from a boss chest
		p.weapons = ["ketchup"]; g.enemies.clear()
		var fi0 = g.fi
		g.fi = 4
		var plain = 0
		var from_boss = 0
		for i in 3000:
			if D.WEAPONS[g.roll_weapon(0)].tier == 5: plain += 1
			if D.WEAPONS[g.roll_weapon(3, 0.5, [], true)].tier == 5: from_boss += 1
		g.fi = fi0
		if plain > 0 or from_boss == 0: bad.append("mythic rolls: %d plain, %d from boss chests" % [plain, from_boss])
		print("BLADE mythic in 3000 boss chests: ", from_boss)
		print("BLADE bad=", bad)
		get_tree().quit()
		return
	if "--raritybox" in args:   # the weapon info box at each rarity and the swap name's colour; --raritybox <dir> saves rarity_<tier>.png
		var out: String = args[args.find("--raritybox") + 1]
		var bad = []
		Meta.tutorial_done = true
		_start_run()
		var g = game
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(2.8)
		var p = g.me
		for tier in D.RARITY.size():
			var k: String = D.WEAPONS.keys().filter(func(w): return D.WEAPONS[w].tier == tier)[0]
			g.room.pickups.clear()
			g.room.pickups.append(g._pickup("weapon", k, p.pos + Vector2(0, 26), 0.0, Vector2.ZERO, 0.0))
			await _wait(0.9)
			if p.act == null or p.act.get("id", "") != k: bad.append("no info box for " + k)
			_grab().save_png("%s/rarity_%d.png" % [out, tier])
		g.room.pickups.clear()
		var lk: String = D.WEAPONS.keys().filter(func(w): return D.WEAPONS[w].tier == 4)[0]
		p.weapons = [p.weapons[0], lk]; p.wi = 0
		g.texts.clear(); p.inp.swap = true
		await _wait(0.15)
		if not g.texts.any(func(tx): return tx.txt == D.WEAPONS[lk].name and tx.col == D.RARITY[4].col): bad.append("swap name not in the Legendary colour")
		_grab().save_png(out + "/rarity_swap.png")
		g.texts.clear(); p.inp.wi = 0
		await _wait(0.15)
		if not g.texts.any(func(tx): return tx.txt == D.WEAPONS[p.weapons[0]].name): bad.append("tapping a slot shows no name")
		print("RARITY bad=", bad)
		get_tree().quit()
		return
	if "--ulttime" in args:   # each chef's ult in a fight: frame time before, during and after (a slow frame that stays = a leak); --ulttime <dir> saves ult_<chef>.png
		var ui = args.find("--ulttime") + 1
		var out: String = args[ui] if ui < args.size() else ""
		var bad = []
		Meta.tutorial_done = true
		_start_run()
		var g = game
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		g.enter_room(cr, ""); g.lock_room()
		await _wait(1.5)
		var p = g.me
		var ms = func(n: int) -> Array:   # [average, worst] frame time in ms over n frames
			var tot = 0.0
			var worst = 0.0
			for f in n:
				var t0 = Time.get_ticks_usec()
				p.hp = 99; p.iframes = 1.0
				await get_tree().process_frame
				var d = (Time.get_ticks_usec() - t0) / 1000.0
				tot += d; worst = maxf(worst, d)
			return [tot / n, worst]
		for ch in D.CHAR_ORDER:
			g.enemies.clear(); g.ebul.clear(); g.pbul.clear(); g.turrets.clear(); g.parts.clear()
			for i in 6:
				var e = _test_veg(p.pos + Vector2(140, 0).rotated(i * TAU / 6)); e.tame = true
			p.ch = ch; p.ult = 1.0; p.ult_t = 0.0; p.ult_kind = ""; p.ult_seq = null
			var before = await ms.call(60)
			Ults.activate(g, p)
			var during = await ms.call(12)
			if out != "": _grab().save_png("%s/ult_%s.png" % [out, ch])
			var during2 = await ms.call(48)
			during = [(during[0] * 12 + during2[0] * 48) / 60.0, maxf(during[1], during2[1])]
			await ms.call(240)
			var after = await ms.call(60)
			print("ULTTIME %s before %.1f/%.1f during %.1f/%.1f after %.1f/%.1f parts=%d" % [ch, before[0], before[1], during[0], during[1], after[0], after[1], g.parts.size()])
			if after[0] > before[0] * 1.5 + 2.0: bad.append("%s stays slow after its ult" % ch)
			p.ult_t = 0.0; p.ult_kind = ""; p.ult_seq = null
		print("ULTTIME bad=", bad)
		get_tree().quit()
		return
	if "--mechtest" in args:   # weapons that fire their own way; --mechtest <dir> saves a shot of each
		var out: String = args[args.find("--mechtest") + 1]
		var bad = []
		_start_run()
		var g = game
		var cr = g.rooms.filter(func(r): return r.type == "combat")[0]
		for i in cr.tiles.size():
			if cr.tiles[i] == D.T_COUNTER or cr.tiles[i] == D.T_PROP: cr.tiles[i] = D.T_FLOOR
		cr.props = []
		cr.cleared = true; g.enter_room(cr, "")
		await _wait(2.8)   # past the floor banner
		g.pets.clear(); g.demo_zoom = 1.5
		var p = g.me
		var c = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
		var spot = c + Vector2(200, 0)
		var dummy = _test_veg(spot); dummy.tame = true; dummy.hp = 1e5; dummy.max_hp = 1e5
		var pins = [[dummy, spot]]
		# charge: a tap throws a weak skewer, holding throws a full one that goes through everything
		p.weapons = ["kebab"]; p.wi = 0; p.fire_cd = 0.0; p.charge = 0.0
		test_fire = true
		await _hold(10, c, pins)
		test_fire = false
		await _hold(2, c, pins)
		var tap = _shots("kebab")
		if tap.is_empty() or tap[0].dmg > 3.0: bad.append("a kebab tap: %s" % [tap.map(func(b): return b.dmg)])
		g.pbul.clear(); await _hold(30, c, pins)
		test_fire = true
		var full = []
		for f in 60:
			await _hold(1, c, pins)
			if p.charge > 0.45 and f < 50: _grab().save_png(out + "/mech_charge.png")
			full += _shots("kebab")
		test_fire = false
		if full.is_empty() or full.map(func(b): return b.dmg).max() < 5.5 or full[0].pierce < 50: bad.append("no full kebab: %s" % [full.map(func(b): return b.dmg)])
		# spin-up: the grinder starts slow and reaches full speed
		g.pbul.clear(); p.weapons = ["grinder"]; p.wi = 0; p.fire_cd = 0.0; p.spin = 0.0
		test_fire = true
		await _hold(3, c, pins)
		var cd_slow: float = 1.0 / (D.WEAPONS.grinder.rate * lerpf(D.WEAPONS.grinder.spin.min, 1.0, p.spin))
		await _hold(110, c, pins)
		if p.spin < 0.99: bad.append("grinder spin only %.2f after 1.9 s" % p.spin)
		_grab().save_png(out + "/mech_spin.png")
		test_fire = false
		await _hold(50, c, pins)
		if p.spin > 0.05: bad.append("grinder still spinning %.2f after letting go" % p.spin)
		if cd_slow < 0.25: bad.append("grinder started fast")
		# overheat: free to fire, jams when hot and won't fire while jammed
		g.pbul.clear(); p.weapons = ["coffee"]; p.wi = 0; p.fire_cd = 0.0; p.heat = 0.0; p.jam_t = 0.0; p.energy = 100.0
		test_fire = true
		var jammed = false
		var fired_jammed = false
		var shot_hot = false
		for f in 300:
			await _hold(1, c, pins, false)
			if p.heat > 0.85 and not jammed and not shot_hot: _grab().save_png(out + "/mech_heat.png"); shot_hot = true
			if p.jam_t > 0.3 and p.jam_t < D.WEAPONS.coffee.heat.jam - 0.1:   # the shot that jams it fired just before
				jammed = true
				if _shots("coffee").any(func(b): return b.age < 0.02): fired_jammed = true
		test_fire = false
		if absf(p.energy - 100.0) > 0.01: bad.append("espresso used energy: %.1f" % p.energy)
		if not jammed: bad.append("espresso never overheated")
		if fired_jammed: bad.append("espresso fired while jammed")
		# growing shot: the ice cube gets bigger as it slides
		g.pbul.clear(); p.weapons = ["ice"]; p.wi = 0; p.fire_cd = 0.0
		dummy.pos = spot + Vector2(0, 400); pins = [[dummy, spot + Vector2(0, 400)]]   # out of the way: the cube flies free
		test_fire = true
		await _hold(2, c, pins)
		test_fire = false
		var cubes = _shots("ice")
		await _hold(30, c, pins)
		if cubes.is_empty() or cubes[0].r < cubes[0].r0 * 1.5: bad.append("the ice cube did not grow: %s" % [cubes.map(func(b): return [b.r0, b.r])])
		_grab().save_png(out + "/mech_grow.png")
		# turret: firing plants salt shakers (two at most) that salt a veggie by themselves
		g.pbul.clear(); p.weapons = ["salt"]; p.wi = 0; p.fire_cd = 0.0
		pins = [[dummy, spot]]; dummy.hp = 1e5
		test_fire = true
		await _hold(200, c, pins)
		test_fire = false
		var shakers = g.turrets.filter(func(tt): return tt.get("kind", "") == "shaker")
		if shakers.size() != 2: bad.append("%d salt shakers" % shakers.size())
		p.weapons = ["ketchup"]
		var hp0 = dummy.hp
		await _hold(60, c + Vector2(-150, 0), pins)
		_grab().save_png(out + "/mech_turret.png")
		if dummy.hp >= hp0: bad.append("the shakers did not salt the veggie")
		g.turrets.clear(); g.pbul.clear()
		# whip: one crack hits every veggie on the line, the tip hardest
		var near = _test_veg(c + Vector2(110, 0)); near.tame = true; near.hp = 1e5; near.max_hp = 1e5
		dummy.hp = 1e5
		pins = [[dummy, spot], [near, c + Vector2(110, 0)]]
		p.weapons = ["noodle"]; p.wi = 0; p.fire_cd = 0.0
		test_fire = true
		await _hold(1, c, pins)
		test_fire = false
		await _hold(4, c, pins)
		_grab().save_png(out + "/mech_whip.png")
		var far_dmg: float = 1e5 - dummy.hp
		var near_dmg: float = 1e5 - near.hp
		if near_dmg <= 0 or far_dmg <= near_dmg * 1.5: bad.append("whip: near %.1f, tip %.1f" % [near_dmg, far_dmg])
		if not g.pbul.any(func(b): return b.kind == "whip"): bad.append("no noodle drawn")
		await _hold(20, c, pins)
		# swing: slaps the veggie in reach away and bats a veggie shot back
		g.enemies.erase(near)
		var close = c + Vector2(80, 0)
		dummy.hp = 1e5; pins = [[dummy, close]]
		await _hold(2, c, pins)
		g.ebul.clear(); g.eshoot(c + Vector2(40, -70), PI, 200, "tear")   # above the veggie, so the batted shot flies clear
		p.weapons = ["spatula"]; p.wi = 0; p.fire_cd = 0.0
		test_fire = true
		await _hold(1, c, pins)
		test_fire = false
		if dummy.hp >= 1e5 or dummy.kb.length() < 100: bad.append("spatula: dmg %.1f, knock %.0f" % [1e5 - dummy.hp, dummy.kb.length()])
		if not g.ebul.is_empty() or not g.pbul.any(func(b): return b.kind == "bat"): bad.append("spatula did not bat the shot back")
		await _hold(4, c, pins)
		_grab().save_png(out + "/mech_swing.png")
		await _hold(30, c, pins)
		# lob: flies over a block straight at the veggie behind it
		var bt = int(floor((c.x + 100) / D.TILE)) + int(floor(c.y / D.TILE)) * D.RW
		var cover = [bt - D.RW, bt, bt + D.RW]   # a counter in the way
		var keep_tiles = cover.map(func(i): return cr.tiles[i])
		for i in cover: cr.tiles[i] = D.T_COUNTER
		g.room_view.queue_redraw()
		g.pbul.clear(); dummy.hp = 1e5; pins = [[dummy, spot]]
		p.weapons = ["pomegranate"]; p.wi = 0; p.fire_cd = 0.0
		test_fire = true
		await _hold(1, c, pins)
		test_fire = false
		await _hold(16, c, pins)
		_grab().save_png(out + "/mech_lob.png")
		await _hold(40, c, pins)
		if dummy.hp >= 1e5: bad.append("the pomegranate never landed on the veggie behind the block")
		for j in cover.size(): cr.tiles[cover[j]] = keep_tiles[j]
		g.room_view.queue_redraw()
		# stick and pop: beans stick, letting go pops them all
		g.pbul.clear(); dummy.hp = 1e5; dummy.jelly = 0
		p.weapons = ["jelly"]; p.wi = 0; p.fire_cd = 0.0
		test_fire = true
		await _hold(60, c, pins)   # ~8 beans: 40 frames left only 3-ish, and the spread's luck could make it 2
		var stuck: int = dummy.jelly
		g.pbul.clear()   # a bean still in the air would stick after the pop
		test_fire = false
		_grab().save_png(out + "/mech_stick.png")
		var before: float = dummy.hp
		await _hold(2, c, pins)
		if stuck < 3 or dummy.jelly != 0 or before - dummy.hp < stuck * 0.3: bad.append("jelly: %d stuck, %d left, pop %.1f" % [stuck, dummy.jelly, before - dummy.hp])
		await _hold(30, c, pins)
		test_fire = true
		var popped_full = false
		for f in 150:
			await _hold(1, c, pins)
			if dummy.jelly == 0 and f > 20: popped_full = true
		test_fire = false
		if not popped_full: bad.append("held jelly beans never popped by themselves")
		g.pbul.clear()
		print("MECH bad=", bad)
		get_tree().quit()
		return
	if "--powercheck" in args:   # every weapon for 6 s at pinned dummy veggies: damage per second on one, then on a crowd of 7; and the DPS its card shows against the most it does to one
		_start_run()
		var cr: World.Room = null
		for r in game.rooms:
			if r.type == "combat": cr = r; break
		for i in cr.tiles.size():   # nothing in the way
			if cr.tiles[i] == D.T_COUNTER or cr.tiles[i] == D.T_PROP: cr.tiles[i] = D.T_FLOOR
		cr.props = []
		game.enter_room(cr, ""); game.lock_room()
		await get_tree().create_timer(1.5).timeout
		game.pets.clear()
		var home = Vector2(D.CX + 0.5, D.CY + 0.5) * D.TILE
		var p: Game.Player = game.me
		var rows = []
		for k in D.WEAPONS:
			var row = {"k": k, "tier": D.WEAPONS[k].tier}
			for col in ["solo", "crowd", "near", "mid"]:
				var crowd = col == "crowd"
				game.pbul.clear(); game.strikes.clear(); game.turrets.clear(); game.enemies.clear()
				var near: bool = D.WEAPONS[k].has("melee")   # melee weapons are measured up close
				var c0 = home + Vector2(75 if near else 120, 0)
				var spots = [home + Vector2({"near": 75, "mid": 130}.get(col, 70 if near else 200), 0)]
				if crowd: spots = [c0] + range(6).map(func(i): return c0 + Vector2(45, 0).rotated(i * TAU / 6))
				var dum = []
				for s in spots:
					var e = game.spawn_enemy("tomato", s)
					e.tame = true; e.state = "idle"; e.hp = 1e5; e.max_hp = 1e5; dum.append(e)
				p.weapons = [k]; p.wi = 0; p.fire_cd = 0.0; p.charge = 0.0
				test_fire = true
				for f in 360:
					p.pos = home; p.melee_cd = 1e9; p.energy = 1e9; p.hp = 99; game.stats.coins = 999
					for j in dum.size(): dum[j].pos = spots[j]   # knockback and lassos don't carry them out of reach
					await get_tree().process_frame
				test_fire = false
				row[col] = dum.reduce(func(a, e): return a + (1e5 - e.hp), 0.0) / 6.0
			rows.append(row)
		var med = {}
		for t in D.RARITY.size():
			for col in ["solo", "crowd"]:
				var v = rows.filter(func(r): return r.tier == t).map(func(r): return r[col]); v.sort()
				med[[t, col]] = v[v.size() / 2]
		var op = []; var weak = []
		for r in rows:
			var rs = r.solo / maxf(med[[r.tier, "solo"]], 0.01); var rc = r.crowd / maxf(med[[r.tier, "crowd"]], 0.01)
			var tag = "OP" if maxf(rs, rc) >= 1.6 else ("WEAK" if maxf(rs, rc) < 0.6 else "")
			if tag == "OP": op.append(r.k)
			if tag == "WEAK": weak.append(r.k)
			print("POWER %s %d %.1f %.1f %.2f %.2f %s" % [r.k, r.tier, r.solo, r.crowd, rs, rc, tag])
		for t in D.RARITY.size(): print("MEDIAN %d %.1f %.1f" % [t, med[[t, "solo"]], med[[t, "crowd"]]])
		var off = []   # cards more than a third off: give them their number in D.DPS (not the drum: that is up to the player's rhythm)
		for r in rows.filter(func(x): return x.k != "drum"):
			var real: float = maxf(r.solo, maxf(r.near, r.mid)) * D.NUM_X
			if absf(game.dps(r.k) - real) > maxf(real, 10.0) * 0.34: off.append("%s %d->%d" % [r.k, game.dps(r.k), roundi(real / 5.0) * 5])
		print("CARD DPS off: ", off)
		print("POWERCHECK op=", op, " weak=", weak)
		get_tree().quit()
	if "--allweapons" in args:
		_start_run()
		for r in game.rooms:
			if r.type == "combat": game.enter_room(r, ""); game.lock_room(); break
		await get_tree().create_timer(1.5).timeout
		var bad = []
		var home: Vector2 = game.me.pos   # where the chef came in: always open floor
		test_fire = true; test_move = Vector2(0, 0.01)
		for k in D.WEAPONS:
			game.pbul.clear(); game.strikes.clear(); game.turrets.clear(); game.me.weapons = [k]; game.me.wi = 0; game.me.fire_cd = 0.0; game.me.hp = 99; game.me.energy = 99999.0
			# a shot that hits a veggie or a wall in its first frames is gone before we look ("egg fired nothing"): no veggies,
			# and the chef (drifting down all test long) back where it came in
			game.enemies.clear(); game.me.pos = home
			if D.WEAPONS[k].has("possessed"): _test_veg(home + Vector2(400, 0)).stun_t = 99.0   # the Possessed Peeler only fires at a veggie
			game.me.charge = D.WEAPONS[k].get("charge", 0.0)   # a full cooker blows on the next frame
			game.me.fire_was = false   # a fresh press: the drum only plays on taps
			for f in 3: await get_tree().process_frame
			# fired = a shot still flying, or the cooldown it starts (a very fast shot can already be gone into a wall)
			if game.pbul.is_empty() and game.strikes.is_empty() and game.turrets.is_empty() and game.me.beam_t <= 0 and game.me.fire_cd <= 0: bad.append(k + " fired nothing")
			await get_tree().create_timer(0.4).timeout
			if not D.WEAPONS[k].has("melee") and not Art.has("pb_" + k): bad.append(k + " has no shot sprite")   # melee weapons shoot nothing
		print("ALLWEAPONS ", D.WEAPONS.size(), " bad=", bad)
		get_tree().quit()
	if "--bosstest" in args:   # each boss's own mechanic (leaf armour, melt, hot floor, dive, decoys); <dir> gets shots
		var out: String = args[args.find("--bosstest") + 1]
		var bad = []
		_start_run()
		await _wait(0.5)
		var g = game
		var fight = func(k: int):   # kitchen k's boss room, the boss in and ready
			g.start_floor(k, D.FLOORS_PER_KITCHEN - 1)
			await _wait(0.3)
			for r in g.rooms:
				if r.type == "boss": g.enter_room(r, ""); g.lock_room(); break
			while g.boss == null: await get_tree().process_frame
			await _wait(0.2)
			g.boss.state = "idle"; g.boss.z = 0.0; g.boss.st = 99.0; g.cine = null; g.banner = null
			g.me.hp = 99; g.me.max_hp = 99; g.me.pos = g.boss.pos + Vector2(0, 110); g.snap_camera()
			return g.boss
		var go = func(b, atk: String):   # make the boss start this attack now
			b.queue = [atk]; b.state = "idle"; b.st = 0.0
			await _wait(0.1)
		var alive = func(type: String): return g.enemies.filter(func(e): return e.type == type and not e.dead)
		# King Cabbage: four leaves soak hits (one big hit tears just one); bare, he takes double; then they grow back
		var b = await fight.call(0)
		if b.leaves != Bosses.LEAVES: bad.append("cabbage starts with %d leaves" % b.leaves)
		await _wait(0.3)
		_grab().save_png(out + "/boss_cabbage_leaves.png")
		var hp0: float = b.hp
		Bosses.damage(g, 1e4, false)
		if b.leaves != Bosses.LEAVES - 1 or b.hp != hp0: bad.append("cabbage: a big hit took %d leaves, %.1f hp" % [Bosses.LEAVES - b.leaves, hp0 - b.hp])
		for i in Bosses.LEAVES - 1: Bosses.damage(g, 1e4, false)
		if b.leaves != 0 or b.bare_t <= 0: bad.append("cabbage not bare: %d leaves" % b.leaves)
		b.recent = 0.0
		Bosses.damage(g, 5.0, false)
		if absf(hp0 - b.hp - 5.0 * Bosses.BARE_MUL) > 0.01: bad.append("cabbage bare hit took %.1f" % (hp0 - b.hp))
		await _wait(0.3)
		_grab().save_png(out + "/boss_cabbage_bare.png")
		b.bare_t = 0.05
		await _wait(0.2)
		if b.leaves != Bosses.REGROW: bad.append("cabbage: %d leaves grew back" % b.leaves)
		# Sundae Supreme: at 75% she melts into scoops (untouchable meanwhile); one home heals her; all chopped freezes her
		b = await fight.call(1)
		b.hp = b.max_hp * 0.74
		await _wait(0.1)
		var sc = alive.call("scoop")
		if b.state != "melt" or sc.size() != Bosses.MELT_N[0]: bad.append("sundae: no melt (%s, %d scoops)" % [b.state, sc.size()])
		hp0 = b.hp
		Bosses.damage(g, 50.0, false)
		if b.hp != hp0 or g.boss_hittable(): bad.append("sundae: hit while melted")
		await _wait(0.3)
		_grab().save_png(out + "/boss_sundae_melt.png")
		for i in sc.size() - 1: g.kill_enemy(sc[i])
		sc[-1].st = 0.0; sc[-1].pos = b.pos + Vector2(12, 0)
		await _wait(0.2)
		if b.state == "melt" or absf(b.hp - hp0 - b.max_hp * Bosses.MELT_HEAL) > 0.5 or b.bare_t > 0: bad.append("sundae: a scoop home gave %.1f hp, state %s" % [b.hp - hp0, b.state])
		b.phase2 = true; b.hp = b.max_hp * 0.24
		await _wait(0.1)
		sc = alive.call("scoop")
		if sc.size() != Bosses.MELT_N[1]: bad.append("sundae: phase two melt made %d scoops" % sc.size())
		for e in sc: g.kill_enemy(e)
		await _wait(0.4)
		if b.state == "melt" or b.bare_t <= 0: bad.append("sundae: all scoops chopped but not frozen")
		_grab().save_png(out + "/boss_sundae_frozen.png")
		# Chili Con Carnage: floor blocks glow, then burn; each pattern leaves about half the floor cool
		for pat in 4:
			var n = Bosses.hot_tiles(pat).size()
			if n < 20 or n > 30: bad.append("chili pattern %d has %d hot blocks" % [pat, n])
		b = await fight.call(2)
		await go.call(b, "floor")
		if b.atk != "floor" or b.tile_t <= 0 or b.tile_pat < 0: bad.append("chili: no glowing floor")
		await _wait(0.5)
		_grab().save_png(out + "/boss_chili_tiles.png")
		var pat0: int = b.tile_pat
		await _wait(0.8)
		if g.hazards.size() < Bosses.hot_tiles(pat0).size(): bad.append("chili: %d fires for %d hot blocks" % [g.hazards.size(), Bosses.hot_tiles(pat0).size()])
		_grab().save_png(out + "/boss_chili_fire.png")
		# Kraken Maki: dives (untouchable) and raises tentacles; cut them all and he surfaces dizzy, taking x2
		b = await fight.call(3)
		await go.call(b, "dive")
		var tn = alive.call("tentacle")
		if b.state != "dive" or tn.size() != Bosses.DIVE_N[0]: bad.append("kraken: no dive (%s, %d tentacles)" % [b.state, tn.size()])
		hp0 = b.hp
		Bosses.damage(g, 50.0, false)
		if b.hp != hp0: bad.append("kraken: hit while under")
		await _wait(1.6)
		_grab().save_png(out + "/boss_kraken_dive.png")
		for e in tn: e.pos = e.home   # the slam and pull run; the roots hold
		for e in alive.call("tentacle"): g.kill_enemy(e)
		await _wait(0.2)
		if b.state != "idle" or b.bare_t <= 0: bad.append("kraken: not dizzy after the cut (%s)" % b.state)
		hp0 = b.hp; b.recent = 0.0
		Bosses.damage(g, 5.0, false)
		if absf(hp0 - b.hp - 10.0) > 0.01: bad.append("kraken: dizzy hit took %.1f" % (hp0 - b.hp))
		g.me.pos = b.pos + Vector2(0, 110); g.snap_camera()
		await _wait(0.3)
		_grab().save_png(out + "/boss_kraken_dizzy.png")
		# Le Grand Fromage: two fake wheels roll out with him; a fake bursts into crumbs; they vanish when he stops
		b = await fight.call(4)
		await go.call(b, "shell")
		var wh = alive.call("wheel")
		if wh.size() != 2:
			bad.append("fromage: %d fakes, atk %s" % [wh.size(), b.atk]); print("BOSS bad=%s" % [bad]); get_tree().quit(); return
		await _wait(0.3)
		_grab().save_png(out + "/boss_fromage_shell.png")
		g.me.pos = wh[1].pos + Vector2(0, 120); g.snap_camera()
		await get_tree().process_frame
		_grab().save_png(out + "/boss_fromage_fake.png")
		var eb0 = g.ebul.size()
		g.damage_enemy(wh[0], 5.0, Vector2.ZERO, false, g.me)
		if not wh[0].dead or g.ebul.size() < eb0 + 10: bad.append("fromage: a hit fake did not burst")
		var w8 = 0.0
		while b.atk == "shell" and w8 < 8.0:
			await get_tree().process_frame; w8 += get_process_delta_time()
		await get_tree().process_frame
		if not alive.call("wheel").is_empty(): bad.append("fromage: fakes stayed after the roll")
		if "--fight" in args:   # how long each boss lasts against one weapon on auto-aim (the chef can't die; hits are counted)
			var wpn: String = args[args.find("--fight") + 1]
			var res = []
			for k in 5:
				b = await fight.call(k)
				b.st = 0.5
				g.me.weapons = [wpn]; g.me.wi = 0
				var t = 0.0
				var lost = 0
				test_fire = true
				while g.boss != null and not g.boss.dying and t < 300.0:
					if g.me.hp < 99: lost += 99 - g.me.hp; g.me.hp = 99
					g.me.energy = 999.0
					var tg = g.nearest_target(g.me, 3000)
					test_move = Vector2.ZERO if tg == null or g.me.pos.distance_to(tg) < 280 else (tg - g.me.pos).normalized()
					await get_tree().process_frame
					t += get_process_delta_time()
					if "--why" in args and int(t * 60) % 600 == 0 and g.boss: print("  %s t=%d %s/%s hp=%d%% bare=%.1f en=%s" % [b.kind, t, g.boss.state, g.boss.atk, 100 * g.boss.hp / g.boss.max_hp, g.boss.bare_t, g.enemies.map(func(e): return e.type)])
				test_fire = false; test_move = Vector2.ZERO
				res.append("%s %ds hits=%d" % [b.kind, t, lost])
			print("FIGHT %s %s" % [wpn, res])
		print("BOSS bad=%s" % [bad])
		get_tree().quit()
		return
	if "--raretest" in args:   # a legendary or mythic weapon's first drop: banner, slow-mo, once a run each; <dir> gets shots
		var out: String = args[args.find("--raretest") + 1]
		var bad = []
		_start_run()
		await _wait(0.6)
		var g = game
		var home: Vector2 = g.me.pos   # open floor: every check below starts here
		var at: Vector2 = g.me.pos + Vector2(90, 0)
		g.room.pickups.append(g._pickup("weapon", "phoenix", at))
		if g.banner == null or g.banner.title != "LEGENDARY!" or g.hitstop <= 0.0: bad.append("no legendary moment: %s" % [g.banner])
		await _wait(0.35)
		_grab().save_png(out + "/rare_legendary.png")
		await _wait(2.5)
		g.banner = null
		g.room.pickups.append(g._pickup("weapon", "phoenix", at + Vector2(0, 60)))
		if g.banner != null: bad.append("the same legendary was revealed twice")
		g.me.weapons = ["dragon"]; g.me.wi = 0   # held from the start, never revealed: swapping it out drops it with no slow-mo (user)
		while g.me.weapons.size() < g.max_weapons(g.me): g.me.weapons.append("cutter")
		g.me.wi = 0; g.hitstop = 0.0
		g.equip_weapon(g.me, "fork")
		if g.banner != null or g.hitstop > 0.0: bad.append("a dropped legendary got the reveal moment again")
		g.room.pickups = g.room.pickups.filter(func(q): return q.id != "dragon")
		g.room.pickups.append(g._pickup("weapon", "katana", at + Vector2(-180, 0)))
		if g.banner == null or g.banner.title != "MYTHIC!": bad.append("no mythic moment")
		await _wait(0.35)
		_grab().save_png(out + "/rare_mythic.png")
		await _wait(2.5)
		g.me.weapons = ["meteor"]; g.me.wi = 0; g.me.energy = 999.0
		for f in 30:
			if f % 6 == 0: g.fire_weapon(g.me)
			await get_tree().process_frame
		_grab().save_png(out + "/rare_held.png")
		var p = g.me
		# Phoenix Pepper: a fatal hit while carrying it brings the chef back on 2 hearts, once a run
		p.weapons = ["phoenix"]; p.wi = 0; p.iframes = 0.0
		g.hurt_player(p, p.hp + 4, p.pos + Vector2(40, 0))
		await _wait(0.4)
		_grab().save_png(out + "/rare_phoenix.png")
		if not p.phoenix_used or p.hp != mini(4, p.max_hp) or g.state != "play": bad.append("phoenix: used %s hp %d state %s" % [p.phoenix_used, p.hp, g.state])
		await _wait(2.6)
		# Golden Ladle: its bomb leaves a golden puddle that heals whoever stands in it
		p.weapons = ["ladle"]; p.wi = 0; p.aim = 0.0; p.hp = p.max_hp - 1
		g.fire_weapon(p)
		await _wait(1.0)
		var soup = g.hazards.filter(func(h): return h.get("gold", false))
		if soup.is_empty(): bad.append("ladle: no golden puddle")
		else:
			for f in 3.2 * 60:
				p.pos = soup[0].pos; p.vel = Vector2.ZERO
				soup[0].life = 2.0
				await get_tree().process_frame
			_grab().save_png(out + "/rare_ladle.png")
			if p.hp != p.max_hp: bad.append("ladle: the soup did not heal (hp %d/%d)" % [p.hp, p.max_hp])
		# Caviar Cannon: crits crack into pearls
		p.pos = home; p.vel = Vector2.ZERO
		g.hazards.clear()
		p.weapons = ["caviar"]; p.wi = 0
		var e = _test_veg(p.pos + Vector2(160, 0)); e.tame = true; e.hp = 1e6; e.max_hp = 1e6
		var pearls = 0
		for f in 90:
			p.aim = (e.pos - p.pos).angle(); e.pos = p.pos + Vector2(160, 0)
			if f % 3 == 0: g.fire_weapon(p)   # inp.fire would be overwritten by the real mouse
			await get_tree().process_frame
			pearls = maxi(pearls, g.pbul.filter(func(b): return b.key == "cloves").size())
		_grab().save_png(out + "/rare_caviar.png")
		if pearls == 0: bad.append("caviar: no pearls from crits (veggie hp %s, %d shots, energy %s)" % [e.hp, g.pbul.size(), p.energy])
		# Flaming Wok Orbit: veggie shots that touch a wok fly back
		p.pos = home; p.vel = Vector2.ZERO
		g.pbul.clear(); g.ebul.clear(); e.pos = p.pos + Vector2(400, 0)
		p.weapons = ["wok"]; p.wi = 0
		g.fire_weapon(p)
		var batted = 0
		for f in 60:
			if f % 6 == 0: g.eshoot(p.pos + Vector2(140, -18), PI, 260.0, "tear")
			await get_tree().process_frame
			p.hp = p.max_hp
			batted = maxi(batted, g.pbul.filter(func(b): return b.kind == "bat").size())
		_grab().save_png(out + "/rare_wok.png")
		if batted == 0: bad.append("wok: no veggie shot came back")
		# Crepe Shuriken: three throws caught in a row, then a giant crepe
		p.pos = home; p.vel = Vector2.ZERO
		g.pbul.clear(); g.ebul.clear()
		p.weapons = ["crepe"]; p.wi = 0; p.crepe_n = 0
		for k in 3:
			g.fire_weapon(p)
			for f in 70: await get_tree().process_frame
		var caught: int = p.crepe_n
		g.fire_weapon(p)
		await _wait(0.2)
		_grab().save_png(out + "/rare_crepe.png")
		if caught != 3 or not g.pbul.any(func(b): return b.w.has("giant")): bad.append("crepe: %d caught, giant %s" % [caught, g.pbul.any(func(b): return b.w.has("giant"))])
		# Chili Meteor Shower: the 4th call is one giant meteor; meteors leave lava
		p.pos = home; p.vel = Vector2.ZERO
		g.pbul.clear(); p.weapons = ["meteor"]; p.wi = 0; p.meteor_n = 0; p.aim = 0.0; e.pos = p.pos + Vector2(160, 0)
		for k in 4: g.fire_weapon(p)
		var big = g.strikes.any(func(st): return st.has("big"))
		await _wait(1.2)
		_grab().save_png(out + "/rare_meteor.png")
		if not big or not g.pbul.any(func(b): return b.key == "meteor_puddle"): bad.append("meteor: giant %s, lava %s" % [big, g.pbul.any(func(b): return b.key == "meteor_puddle")])
		# Rainbow Sprinkle Storm: all six colours landed set off the burst
		p.pos = home; p.vel = Vector2.ZERO
		g.pbul.clear(); p.weapons = ["sprinkle"]; p.wi = 0; e.pos = p.pos + Vector2(160, 0)
		var burst = false
		p.rainbow = []
		for f in 120:   # the shots go round the six colours: the burst comes within a few shots (user: random ones hardly ever did)
			if f % 4 == 0: g.fire_weapon(p); p.fire_cd = 0.0
			e.pos = p.pos + Vector2(160, 0)
			await get_tree().process_frame
			if g.texts.any(func(tx): return tx.txt == "RAINBOW!"): burst = true; break
		_grab().save_png(out + "/rare_sprinkle.png")
		if not burst: bad.append("sprinkle: no rainbow burst")
		var said = func(tx: String): return g.texts.any(func(x): return x.txt.begins_with(tx))
		var tvegs = func(n: int, from: Vector2, step: Vector2):
			var out_e = []
			for k in n:
				var v = _test_veg(from + step * k); v.tame = true; v.hp = 1e5; v.max_hp = 1e5
				out_e.append(v)
			return out_e
		# Bottomless Blender: veggie shots in the swirl are swallowed and sprayed back out
		g.enemies.clear(); g.pbul.clear(); g.ebul.clear(); g.texts.clear(); p.pos = home; p.aim = 0.0
		p.weapons = ["blender"]; p.wi = 0
		g.fire_weapon(p)
		for f in 200:
			var vb = g.pbul.filter(func(b): return b.key == "blender" and b.kind == "vortex")
			if vb.size() and f % 5 == 0: g.eshoot(vb[0].pos + Vector2(60, 0), PI, 120.0, "tear")
			p.hp = p.max_hp
			await get_tree().process_frame
			if said.call("BLENDED"): break
		_grab().save_png(out + "/rare_blender.png")
		if not said.call("BLENDED"): bad.append("blender: nothing swallowed and sprayed back")
		# Fondue Fountain: hit veggies are linked and share hits
		g.enemies.clear(); g.pbul.clear(); g.ebul.clear(); g.texts.clear(); p.pos = home
		p.weapons = ["fondue"]; p.wi = 0
		var fv = tvegs.call(3, p.pos + Vector2(150, -30), Vector2(0, 30))
		for f in 60:
			if f % 10 == 0: p.aim = 0.0; g.fire_weapon(p)   # the real mouse steers aim between frames
			for k in 3: fv[k].pos = p.pos + Vector2(150, -30 + 30 * k)
			await get_tree().process_frame
		_grab().save_png(out + "/rare_fondue.png")
		var nl = fv.filter(func(v): return v.link_t > 0).size()
		var hp1: float = fv[1].hp
		g.damage_enemy(fv[0], 10.0, Vector2.ZERO, false, p)
		if nl < 2 or fv[1].hp > hp1 - 3.9: bad.append("fondue: %d linked, the 2nd lost %.1f of a 10 hit" % [nl, hp1 - fv[1].hp])
		# Bluefin Harpoon: two reeled veggies crash together
		g.enemies.clear(); g.pbul.clear(); g.texts.clear(); p.pos = home; p.aim = 0.0
		p.weapons = ["harpoon"]; p.wi = 0
		tvegs.call(2, p.pos + Vector2(140, -18), Vector2(90, 0))
		g.fire_weapon(p)
		await _wait(1.0)
		_grab().save_png(out + "/rare_harpoon.png")
		if not said.call("CRASH"): bad.append("harpoon: no crash")
		# Dragon Roll: every bite makes it bigger
		g.enemies.clear(); g.pbul.clear(); g.texts.clear(); p.pos = home; p.aim = 0.0
		p.weapons = ["dragonroll"]; p.wi = 0
		tvegs.call(3, p.pos + Vector2(110, -18), Vector2(60, 0))
		g.fire_weapon(p)
		var grown = 0.0
		for f in 70:
			await get_tree().process_frame
			for b in g.pbul:
				if b.key == "dragonroll": grown = maxf(grown, b.r / D.WEAPONS.dragonroll.r)
			if f == 45: _grab().save_png(out + "/rare_dragonroll.png")
		if grown < 1.3: bad.append("dragon roll: grew only x%.2f" % grown)
		var allies = func(look: String): return g.turrets.filter(func(q): return q.get("look", "") == look).size()
		# Ghost Pepper Spirits: a veggie it finishes off comes back as a friendly ghost
		g.enemies.clear(); g.pbul.clear(); g.turrets.clear(); p.pos = home
		p.weapons = ["ghost"]; p.wi = 0
		var gv = tvegs.call(3, p.pos + Vector2(150, -18), Vector2(0, 40))
		for v in gv: v.hp = 0.5
		for f in 90:
			if f % 20 == 0: p.aim = 0.0; g.fire_weapon(p)
			await get_tree().process_frame
		_grab().save_png(out + "/rare_ghost.png")
		if allies.call("skin_ghost") == 0: bad.append("ghost: no ghost came back")
		# Golden Goose Egg: a gosling hatches from the blast
		g.enemies.clear(); g.pbul.clear(); g.turrets.clear(); p.pos = home
		p.weapons = ["goldegg"]; p.wi = 0; p.aim = 0.0
		g.fire_weapon(p)
		await _wait(1.4)
		tvegs.call(2, p.pos + Vector2(220, -18), Vector2(0, 60))
		await _wait(0.6)
		_grab().save_png(out + "/rare_goldegg.png")
		if allies.call("gosling") == 0: bad.append("goose egg: no gosling")
		# Gingerbread Squad: each blast leaves a gingerbread house
		g.enemies.clear(); g.pbul.clear(); g.turrets.clear(); p.pos = home
		p.weapons = ["gingerbread"]; p.wi = 0; p.aim = 0.0
		tvegs.call(2, p.pos + Vector2(170, -18), Vector2(0, 50))
		g.fire_weapon(p)
		await _wait(2.0)
		_grab().save_png(out + "/rare_gingerbread.png")
		if allies.call("house") == 0: bad.append("gingerbread: no house")
		for k in 3: g.ally(p, p.pos + Vector2(200, 0), "house", D.WEAPONS.gingerbread.house)   # same spot: they step apart, up to 4 (user saw only 2)
		var hs = g.turrets.filter(func(q): return q.get("look", "") == "house")
		if hs.size() != 4: bad.append("gingerbread: %d houses" % hs.size())
		for a in hs.size():
			for c in range(a + 1, hs.size()):
				if hs[a].pos.distance_to(hs[c].pos) < 20: bad.append("gingerbread: two houses stacked")
		# Dragon Chili Breath: enough fire and a dragon's fireball roars out
		g.enemies.clear(); g.pbul.clear(); g.turrets.clear(); g.texts.clear(); p.pos = home
		p.weapons = ["dragon"]; p.wi = 0; p.heat_n = 0
		for k in D.WEAPONS.dragon.fury.n: p.aim = 0.0; g.fire_weapon(p)
		await _wait(0.25)
		_grab().save_png(out + "/rare_dragon.png")
		if not g.pbul.any(func(b): return b.w.has("giant") and b.key == "dragon"): bad.append("dragon chili: no fireball")
		# a Mirror Glaze Beam kill (its beam hits as dot)
		g.enemies.clear(); g.pbul.clear(); p.pos = home; p.weapons = ["mirror"]; p.wi = 0; p.evolved.clear(); p.aim = 0.0
		var mk = tvegs.call(1, g.muzzle(p) + Vector2(150, 0), Vector2.ZERO)[0]
		mk.hp = 0.01
		for f in 10:
			if mk.dead: break
			mk.pos = g.muzzle(p) + Vector2(150, mk.r); p.aim = 0.0
			g.fire_weapon(p); p.fire_cd = 0.0
			await get_tree().process_frame
		if not mk.dead: bad.append("mirror kill: not dead")
		# Mythic EVOLUTION: a full bar evolves it for good, with a banner and its new look; later kitchens need less
		g.enemies.clear(); g.pbul.clear(); g.turrets.clear(); g.texts.clear(); g.banner = null; p.pos = home
		p.weapons = ["katana"]; p.wi = 0; p.evo.clear(); p.evolved.clear()
		var fi0: int = g.fi
		g.fi = 0; var k0: float = g.evo_charge(p, "katana"); g.evo_add(p, "katana", 1.0); var step0: float = p.evo.katana - k0
		g.fi = 3; k0 = p.evo.katana; g.evo_add(p, "katana", 1.0); var step3: float = p.evo.katana - k0
		g.fi = fi0
		if absf(step0 - 1.0 / D.EVOLVE.katana.goal) > 0.001 or absf(step3 - 1.0 / (D.EVOLVE.katana.goal * D.EVO_KITCHEN[3])) > 0.001: bad.append("evolve: steps %.3f / %.3f" % [step0, step3])
		g.evo_add(p, "katana", 0.98, true)   # full: it waits for the chef to press EVOLVE (user)
		if p.evolved.has("katana") or not g.evo_ready(p) or not hud._buttons().has("fin"): bad.append("evolve: a full bar evolved by itself or offered no EVOLVE")
		_act("fin")
		await _wait(0.6)
		if g.cine == null or g.cine.kind != "evolve": bad.append("evolve: EVOLVE started no cutscene")
		_grab().save_png(out + "/rare_evolving.png")
		await _wait(0.9)
		_grab().save_png(out + "/rare_evolving2.png")
		await _wait(0.6)
		_grab().save_png(out + "/rare_evolved.png")
		await _wait(0.6)
		if not p.evolved.has("katana") or g.cine != null: bad.append("evolve: not evolved after the cutscene")
		if not Meta.evolved.has("katana") or g.wkey(p, "katana") != "weapon_katana_evo": bad.append("evolve: not kept in Meta, or no new look")
		g.evo_add(p, "pantry", 1.0, true)
		if p.evo.has("pantry"): bad.append("evolve: charged a pantry the chef doesn't carry")
		p.evo.erase("katana")
		if absf(g.evo_charge(p, "katana") - D.EVO_MASTERY) > 0.001: bad.append("evolve: an evolved-before mythic didn't start at %.2f" % D.EVO_MASTERY)
		# evolved katana: up to 8 marks, from farther
		var kvs = tvegs.call(9, p.pos + Vector2(-200, -80), Vector2(45, 18))
		var most = 0
		for f in 100:   # straight calls: the frame's own katana step lets go (no fire held) and clears the marks
			g._katana_mark(p, D.WEAPONS.katana, 1.0 / 60.0)
			most = maxi(most, p.marks.size())
		if most != 8: bad.append("evolved katana: %d marks" % most)
		p.marks.clear()
		# evolved mirror: three beams
		g.enemies.clear(); p.weapons = ["mirror"]; p.wi = 0; p.pos = home; p.evolved = {"mirror": true}
		var mv = []
		for a in [-0.3, 0.0, 0.3]:
			var v = tvegs.call(1, g.muzzle(p) + Vector2.from_angle(a) * 170 + Vector2(0, 0), Vector2.ZERO)[0]
			mv.append(v)
		for f in 10:
			p.aim = 0.0
			for k in 3: mv[k].pos = g.muzzle(p) + Vector2.from_angle([-0.3, 0.0, 0.3][k]) * 170 + Vector2(0, mv[k].r)
			g.fire_weapon(p); p.fire_cd = 0.0
			await get_tree().process_frame
		_grab().save_png(out + "/rare_mirror.png")
		if mv.any(func(v): return v.hp >= v.max_hp): bad.append("evolved mirror: not all three beams hit (%s)" % [mv.map(func(v): return v.max_hp - v.hp)])
		# evolved pantry: two ingredients in every shot
		var pan0: Dictionary = g.pantry().duplicate()
		g.pantry().clear(); g.pantry()["veg"] = 1; g.pantry()["greens"] = 1
		g.enemies.clear(); g.pbul.clear(); p.weapons = ["pantry"]; p.wi = 0; p.aim = 0.0; p.evolved = {"pantry": true}
		g.fire_weapon(p)
		var pb: Array = g.pbul.filter(func(b): return b.key.begins_with("pantry_"))
		await _wait(0.15)
		_grab().save_png(out + "/rare_pantry.png")
		if pb.is_empty() or pb[0].bounce < 2 or pb[0].pierce < 2: bad.append("evolved pantry: not both ingredients (%s)" % [pb.map(func(b): return [b.bounce, b.pierce])])
		g.pantry().clear(); g.pantry().merge(pan0); p.evolved.clear()
		# Chaos Cookbook: every shot a random page, each new page charging it; evolved, two rare-or-better pages a shot
		g.enemies.clear(); g.pbul.clear(); g.turrets.clear(); p.weapons = ["cookbook"]; p.wi = 0; p.energy = 999.0; p.pages.clear(); p.evo.clear()
		var pages = {}
		for k in 40:
			p.aim = 0.0; g.fire_weapon(p)
			for b in g.pbul: pages[b.key] = true
			g.pbul.clear()
		if pages.size() < 10 or pages.has("cookbook"): bad.append("cookbook: pages %s" % [pages.keys()])
		if p.pages.size() < 10 or float(p.evo.get("cookbook", 0.0)) <= 0.0: bad.append("cookbook: %d new pages charged %.2f" % [p.pages.size(), p.evo.get("cookbook", 0.0)])
		p.evolved = {"cookbook": true}; p.energy = 50.0; g.turrets.clear(); g.strikes.clear(); g.pbul.clear()
		for k in 3: p.aim = 0.0; g.fire_weapon(p)
		var low = g.pbul.filter(func(b): return D.WEAPONS.get(b.key, D.WEAPONS.pantry).tier < 2).map(func(b): return b.key)
		if g.pbul.size() + g.strikes.size() + g.turrets.size() < 3 or low.size() or p.energy >= 50.0: bad.append("evolved cookbook: %d shots, low %s, energy %.1f" % [g.pbul.size(), low, p.energy])
		await _wait(0.2)
		_grab().save_png(out + "/rare_cookbook.png")
		# Puppet Master Ladle: three hits make a veggie a puppet that fires a copy of each ladle shot
		g.enemies.clear(); g.pbul.clear(); g.turrets.clear(); g.strikes.clear(); g.texts.clear(); g.banner = null
		p.pos = home; p.weapons = ["puppet"]; p.wi = 0; p.evolved.clear(); p.evo.clear(); p.energy = 999.0
		var pv = tvegs.call(2, p.pos + Vector2(170, -18), Vector2(0, 50))
		for v in pv: v.tame = false   # the ladle leaves tame dummies alone; these are pinned below instead
		var puppets = func(): return g.turrets.filter(func(q): return q.get("kind", "") == "puppet")
		for f in 150:
			for k in pv.size(): pv[k].pos = p.pos + Vector2(170, -18 + 50 * k)
			p.hp = p.max_hp
			if f % 10 == 0: p.aim = (pv[(f / 10) % 2].pos + Vector2(0, -pv[0].r) - g.muzzle(p)).angle(); g.fire_weapon(p)
			await get_tree().process_frame
			if puppets.call().size() == 2: break
		if puppets.call().size() != 2: bad.append("puppet: %d puppets from 2 veggies" % puppets.call().size())
		g.pbul.clear(); p.aim = 0.0; g.fire_weapon(p)
		if g.pbul.size() != 3: bad.append("puppet: one ladle shot with 2 puppets made %d shots" % g.pbul.size())
		tvegs.call(3, p.pos + Vector2(200, -60), Vector2(0, 50))
		await _wait(0.3)
		_grab().save_png(out + "/rare_puppet.png")
		# a puppet's shot that kills charges the ladle; evolved, up to 5 puppets that last the whole floor
		g.enemies.clear(); g.pbul.clear()
		var pk = tvegs.call(1, p.pos + Vector2(150, -18), Vector2.ZERO)[0]
		pk.tame = false; pk.hp = 0.5
		var pup_b = Game.Bullet.new(); pup_b.w = D.WEAPONS.ketchup; pup_b.dmg = 5.0; pup_b.owner = p; pup_b.vel = Vector2.RIGHT; pup_b.pos = pk.pos; pup_b.pup = true
		g._bullet_hit(pup_b, pk, false)
		if not pk.dead or float(p.evo.get("puppet", 0.0)) <= 0.0: bad.append("puppet: a puppet's kill didn't charge it (dead %s)" % pk.dead)
		g.turrets.clear(); p.evolved = {"puppet": true}
		var b0 = Game.Bullet.new(); b0.w = D.WEAPONS.puppet; b0.dmg = 1.0; b0.owner = p; b0.vel = Vector2.RIGHT
		for k in 6:
			var av = tvegs.call(1, p.pos + Vector2(150, -75 + 30 * k), Vector2.ZERO)[0]
			av.tame = false; av.hp = 0.5; b0.pos = av.pos
			g._bullet_hit(b0, av, false)
		await get_tree().process_frame
		var pups: Array = puppets.call().filter(func(q): return q.t > 0)
		if pups.size() != D.WEAPONS.puppet.puppet.evo_max or pups.any(func(q): return q.t < 1000): bad.append("evolved puppet: %d puppets, lives %s" % [pups.size(), pups.map(func(q): return q.t)])
		g.turrets.clear(); p.evolved.clear()
		# ...and any veggie the ladle kills joins too (user), even one that falls to a single hit
		var one_v = tvegs.call(1, p.pos + Vector2(150, -18), Vector2.ZERO)[0]
		one_v.tame = false; one_v.hp = 0.5
		g._bullet_hit(b0, one_v, false)
		if not one_v.dead or puppets.call().size() != 1: bad.append("puppet: a one-hit kill made %d puppets (dead %s)" % [puppets.call().size(), one_v.dead])
		g.turrets.clear()
		# each weapon keeps its own cooldown: the cutout's 4 s wait must not stop Gusto's ketchup (user)
		p.weapons = ["cutout", "ketchup"]; p.wi = 0; p.fire_cd = 0.0; p.cds.clear()
		g.fire_weapon(p)
		var cut_cd: float = p.fire_cd
		g._switch(p, 1)
		var ket_cd: float = p.fire_cd
		g._switch(p, 0)
		if cut_cd < 3.0 or ket_cd > 0.01 or p.fire_cd < cut_cd - 0.1: bad.append("switch: cutout cd %.2f, ketchup after it %.2f, cutout back %.2f" % [cut_cd, ket_cd, p.fire_cd])
		# ...and its own evolution: an evolved katana does not evolve the mirror (user)
		p.weapons = ["katana", "mirror"]; p.wi = 0; p.evolved = {"katana": true}
		g._switch(p, 1)
		var mirror_evo: bool = g.evolved(p)
		g._switch(p, 0)
		if mirror_evo or not g.evolved(p): bad.append("evolve: mirror evolved %s, katana back %s" % [mirror_evo, g.evolved(p)])
		p.evolved.clear()
		# Gambler's Altar tails costs a whole heart container (user)
		var mhp: int = p.max_hp
		g.rng.seed = 0
		for i in 20:
			var hp0: int = p.max_hp
			g.room.altar = {"x": p.pos.x, "y": p.pos.y, "pact": "gamble", "used": false}
			g.take_pact(p)
			if p.max_hp < hp0 and p.max_hp != hp0 - 2: bad.append("gamble tails: max hp %d -> %d" % [hp0, p.max_hp])
			if p.max_hp < hp0: break
		if p.max_hp >= mhp + 40: bad.append("gamble: never came up tails")
		p.max_hp = mhp; p.hp = mhp; g.room.altar = null
		# a held stick lets go when the game pauses: the lift never reaches the HUD then (user: stuck after Settings)
		hud.joy_id = 3; hud.fire_id = 4; paused = true
		hud._input(InputEventScreenTouch.new())
		paused = false
		if hud.joy_id != -1 or hud.fire_id != -1: bad.append("pause kept the stick held")
		g.turrets.clear(); p.weapons = ["puppet"]; p.wi = 0
		# Grilled Cheese Obama Sandwich: one coated veggie waits (slowed); three coated pop at once; evolved, two pop
		var gsplash = func(vs: Array):
			g.pbul.clear(); g.texts.clear(); p.aim = 0.0; p.fire_cd = 0.0
			g.fire_weapon(p)
			for f in 60:
				if g.pbul.is_empty(): break
				for v in vs: v.pos = p.pos + Vector2(150, 0) + Vector2(0, 26 * vs.find(v))
				await get_tree().process_frame
		g.enemies.clear(); p.pos = home; p.weapons = ["grilled"]; p.wi = 0; p.evolved.clear(); p.energy = 999.0
		var gc = tvegs.call(1, p.pos + Vector2(150, 0), Vector2.ZERO)
		await gsplash.call(gc)
		if gc[0].melt_t <= 0 or gc[0].max_hp - gc[0].hp > 20: bad.append("grilled: one veggie coated %.1f, hit %.1f" % [gc[0].melt_t, gc[0].max_hp - gc[0].hp])
		g.enemies.clear()
		var gv3 = tvegs.call(3, p.pos + Vector2(150, 0), Vector2(0, 26))
		await gsplash.call(gv3)
		_grab().save_png(out + "/rare_grilled.png")
		if not g.texts.any(func(x): return x.txt == "MELTDOWN!") or gv3.any(func(v): return v.max_hp - v.hp < D.WEAPONS.grilled.melt.pop or v.melt_t > 0): bad.append("grilled: three coated did not pop (%s)" % [gv3.map(func(v): return v.max_hp - v.hp)])
		g.enemies.clear(); p.evolved = {"grilled": true}
		var gva = tvegs.call(2, p.pos + Vector2(150, 0), Vector2(0, 26))
		await gsplash.call(gva)
		if gva.any(func(v): return v.max_hp - v.hp < D.WEAPONS.grilled.melt.pop): bad.append("evolved grilled: two coated veggies did not pop")
		g.enemies.clear(); p.evolved.clear()
		# Sauce Circle Brush: a stroke paints a ring round the veggies it's aimed at; it closes and hits all inside; evolved, sets them on fire
		g.enemies.clear(); g.pbul.clear(); g.texts.clear(); g.fin_fx.clear(); p.weapons = ["brush"]; p.wi = 0; p.energy = 999.0; p.pos = home; p.evolved.clear(); p.evo.clear()
		var bv = tvegs.call(3, home + Vector2(170, -20), Vector2(0, 22))
		p.aim = 0.0; p.fire_cd = 0.0; g.fire_weapon(p)
		await _wait(0.15)
		_grab().save_png(out + "/rare_brush.png")
		await _wait(0.4)
		if bv.any(func(v): return v.hp > 1e5 - 1.0) or not said.call("SAUCED") or float(p.evo.get("brush", 0.0)) <= 0.0: bad.append("brush: ring hits %s" % [bv.map(func(v): return 1e5 - v.hp)])
		g.enemies.clear(); g.pbul.clear(); g.texts.clear(); p.evolved = {"brush": true}
		var wv = tvegs.call(3, home + Vector2(170, -20), Vector2(0, 22))
		p.aim = 0.0; p.fire_cd = 0.0; g.fire_weapon(p)
		await _wait(0.5)
		if wv.any(func(v): return v.burn_t <= 0) or not said.call("ABLAZE"): bad.append("evolved brush: %d of 3 on fire" % wv.filter(func(v): return v.burn_t > 0).size())
		p.evolved.clear()
		# boss chests can roll every mythic, the three new ones included
		var rolled = {}
		g.room.pickups.clear(); p.weapons = ["phoenix"]; g.fi = 4   # the first kitchen never rolls a mythic
		for k in 20000:
			var rk: String = g.roll_weapon(3, 0.5, [], true)
			if D.WEAPONS[rk].tier == 5: rolled[rk] = true
		if rolled.size() != D.WEAPONS.keys().filter(func(k): return D.WEAPONS[k].tier == 5).size(): bad.append("boss chest mythics: %s" % [rolled.keys()])
		print("RARE bad=%s" % [bad])
		get_tree().quit()
		return
	if "--voicetest" in args:   # chef voices were taken out (user: embarrassing); a hit and an ult play none
		var bad = []
		_start_run()
		await _wait(0.4)
		var p = game.me
		p.iframes = 0.0; game.hurt_player(p, 1, p.pos + Vector2(30, 0))
		await _wait(0.2)
		p.ult = 1.0; Ults.activate(game, p)
		await _wait(0.3)
		for k in Snd._last:
			if str(k).begins_with("voice_"): bad.append("a voice played: %s" % k)
		print("VOICE bad=%s" % [bad])
		get_tree().quit()
		return
	if "--newmythtest" in args:   # Michelin Star Wand, Yesterday's Special, Pots & Pans Drum Kit; <dir> gets shots
		var out: String = args[args.find("--newmythtest") + 1]
		var bad = []
		_start_run()
		await _wait(0.6)
		var g = game
		var p = g.me
		var home: Vector2 = p.pos
		var said = func(tx: String): return g.texts.any(func(x): return x.txt.begins_with(tx))
		var veg = func(at: Vector2, hp: float):
			var v = _test_veg(at); v.tame = true; v.hp = hp; v.max_hp = hp
			return v
		var shot = func(k: String, extra: Dictionary):
			var b = Game.Bullet.new(); b.w = D.WEAPONS[k].merged(extra, true); b.dmg = 1.0; b.owner = p; b.vel = Vector2.RIGHT; b.key = k
			return b
		p.energy = 999.0; p.max_energy = 999.0
		# Michelin Star Wand: 10 hits a star, up to 3; a hit taken costs one; 1 star pierces, 2 fork into three, 3 burst on kills
		g.enemies.clear(); g.pbul.clear(); p.weapons = ["michelin"]; p.wi = 0; p.stars = 0; p.star_hits = 0
		var sv = veg.call(home + Vector2(150, -18), 1e5)
		for k in 45:
			var b = shot.call("michelin", {}); b.pos = sv.pos
			g._bullet_hit(b, sv, false)
			if k == 9 and p.stars != 1: bad.append("michelin: %d stars after 10 hits" % p.stars)
		if p.stars != 3: bad.append("michelin: %d stars after 45 hits (max 3)" % p.stars)
		var fired = func():
			g.pbul.clear(); p.fire_cd = 0.0; p.aim = 0.0; g.fire_weapon(p)
			return g.pbul.filter(func(q): return q.key == "michelin")
		for st in [1, 2]:
			p.stars = st
			var fs: Array = fired.call()
			if fs.size() != (1 if st == 1 else 3) or fs[0].pierce < D.WEAPONS.michelin.stars.pierce: bad.append("michelin %d stars: %d shots, pierce %d" % [st, fs.size(), fs[0].pierce])
		p.stars = 3; p.iframes = 0.0; p.hp = p.max_hp
		g.hurt_player(p, 1, p.pos + Vector2(20, 0))
		p.hp = p.max_hp
		if p.stars != 2 or not said.call("STAR LOST"): bad.append("michelin: a hit left %d stars" % p.stars)
		p.stars = 3; g.enemies.clear()
		var weak = veg.call(home + Vector2(150, -18), 1.0)
		var near = veg.call(home + Vector2(150, 22), 1e5)
		var sb = shot.call("michelin", {"starburst": true}); sb.dmg = 5.0; sb.pos = weak.pos
		g._bullet_hit(sb, weak, false)
		if not weak.dead or near.max_hp - near.hp < D.WEAPONS.michelin.stars.burst.dmg * 0.9: bad.append("michelin: no star burst (%.1f)" % (near.max_hp - near.hp))
		p.stars = 3; p.star_hits = 0; p.evolved = {"michelin": true}   # Golden Star Wand: a 4th star, and its shots home in
		for k in D.WEAPONS.michelin.stars.hits: g._star_hit(p, D.WEAPONS.michelin)
		if p.stars != 4: bad.append("evolved michelin: %d stars" % p.stars)
		var f4: Array = fired.call()
		if f4.is_empty() or not f4[0].w.has("homing"): bad.append("evolved michelin: 4 stars didn't home in")
		p.evolved.clear(); p.stars = 2; g.enemies.clear()
		veg.call(home + Vector2(180, -18), 1e5); veg.call(home + Vector2(200, 30), 1e5)
		for f in 20:
			p.hp = p.max_hp; p.fire_cd = 0.0; p.aim = 0.0; g.fire_weapon(p)
			await get_tree().process_frame
		_grab().save_png(out + "/myth_michelin.png")
		# Yesterday's Special: a ghost 2 s behind walks the chef's path, bonks what it walks through and fires the shots again
		g.enemies.clear(); g.pbul.clear(); g.texts.clear(); p.weapons = ["yesterday"]; p.wi = 0; p.stars = 0; p.pos = home; p.vel = Vector2.ZERO
		p.hist.clear(); p.ghosts.clear()
		for f in 140:
			p.pos = home; p.hp = p.max_hp
			await get_tree().process_frame
		var b_spot: Vector2 = home + Vector2(-120, 0)
		var gv = veg.call(home + Vector2(0, 0), 1e5)
		var follow = func(frames: int):
			for f in frames:
				p.pos = b_spot; p.vel = Vector2.ZERO; p.hp = p.max_hp; p.melee_cd = 1.0; gv.pos = home + Vector2(0, 10)
				await get_tree().process_frame
		await follow.call(30)
		if p.ghosts.size() != 1 or p.ghosts[0].dead or p.ghosts[0].pos.distance_to(home) > 4.0: bad.append("yesterday: ghost not where the chef was 2 s ago (%s)" % [p.ghosts.map(func(q): return q.pos)])
		await follow.call(60)
		if gv.max_hp - gv.hp < D.WEAPONS.yesterday.replay.touch: bad.append("yesterday: the ghost bonked nothing (%.1f)" % (gv.max_hp - gv.hp))
		await follow.call(60)
		if p.ghosts[0].pos.distance_to(b_spot) > 4.0: bad.append("yesterday: the ghost didn't follow to the new spot")
		g.enemies.clear(); g.pbul.clear(); p.fire_cd = 0.0; p.aim = 0.0; g.fire_weapon(p)
		var ghost_shot = false
		for f in 160:
			p.pos = b_spot; p.hp = p.max_hp; p.inp.fire = false
			await get_tree().process_frame
			if g.pbul.any(func(q): return q.key == "yesterday_ghost"): ghost_shot = true; break
		if not ghost_shot: bad.append("yesterday: the ghost never fired the shot again")
		p.weapons = ["olive", "yesterday"]; p.wi = 0; g.pbul.clear(); p.fire_cd = 0.0; g.fire_weapon(p)   # in the other slot: the ghost stays and still fires (user)
		ghost_shot = false
		for f in 160:
			p.pos = b_spot; p.hp = p.max_hp; p.inp.fire = false
			await get_tree().process_frame
			if g.pbul.any(func(q): return q.key == "yesterday_ghost"): ghost_shot = true; break
		if p.ghosts.size() != 1 or not ghost_shot: bad.append("yesterday: holstered, the ghost left or stopped firing (%d ghosts, shot %s)" % [p.ghosts.size(), ghost_shot])
		p.weapons = ["yesterday"]; p.wi = 0
		p.evolved = {"yesterday": true}
		for f in 90:
			p.pos = b_spot + Vector2(sin(f * 0.1) * 90, cos(f * 0.07) * 50); p.hp = p.max_hp
			if f % 8 == 0: p.fire_cd = 0.0; p.aim = f * 0.2; g.fire_weapon(p)
			await get_tree().process_frame
		_grab().save_png(out + "/myth_yesterday.png")
		if p.ghosts.size() != D.WEAPONS.yesterday.replay.evo.size(): bad.append("evolved yesterday: %d ghosts" % p.ghosts.size())
		g.ebul.clear(); p.block_t = 0.0; p.iframes = 0.0; p.hp = p.max_hp   # ...and a ghost catches a shot every 5 s
		g.eshoot(p.pos + Vector2(30, -14), PI, 200, "fire")
		await _wait(0.3)
		if p.hp != p.max_hp or p.block_t < 4.0: bad.append("evolved yesterday: the shot wasn't caught (hp %d, block %.1f)" % [p.hp, p.block_t])
		p.evolved.clear()
		# Pots & Pans Drum Kit: a tap on the beat hits x3 and stuns round it; off the beat breaks the run; 8 in a row CRASH
		g.enemies.clear(); g.pbul.clear(); g.texts.clear(); p.weapons = ["drum"]; p.wi = 0; p.pos = home; p.beat_n = 0
		var per: float = 60.0 / D.WEAPONS.drum.beat.bpm
		var tap = func(at_t: float, fresh: bool):
			g.t = at_t; g.pbul.clear(); p.fire_cd = 0.0; p.aim = 0.0; p.beat_tap = fresh; g.fire_weapon(p)
			return g.pbul.filter(func(q): return q.key == "drum")[0]
		var d1 = tap.call(per * 100.0, true)
		if not d1.w.has("dung") or p.beat_n != 1: bad.append("drum: an on-beat tap wasn't a DUNG (beat %d)" % p.beat_n)
		var d2 = tap.call(per * 100.5, true)
		if d2.w.has("dung") or p.beat_n != 0: bad.append("drum: an off-beat tap counted (beat %d)" % p.beat_n)
		var d3 = tap.call(per * 101.0, false)
		if d3.w.has("dung"): bad.append("drum: held fire on the beat counted as a tap")
		if d1.dmg < d3.dmg * 2.9: bad.append("drum: on-beat %.2f vs held %.2f" % [d1.dmg, d3.dmg])
		var dv = veg.call(home + Vector2(150, -18), 1e5)
		var dn = veg.call(home + Vector2(150, 30), 1e5)
		d1.pos = dv.pos + Vector2(0, -dv.r)
		g._bullet_hit(d1, dv, false)
		if dn.stun_t <= 0 or dn.max_hp - dn.hp <= 0: bad.append("drum: the DUNG didn't stun the veggie next to it")
		var far = veg.call(home + Vector2(-200, 120), 1e5)
		p.beat_n = 0
		for k in D.WEAPONS.drum.beat.n: tap.call(per * (200.0 + k), true)
		if not said.call("CRASH") or p.beat_n != 0 or far.max_hp - far.hp < D.WEAPONS.drum.beat.crash: bad.append("drum: 8 on the beat, no CRASH (far took %.1f)" % (far.max_hp - far.hp))
		p.evolved = {"drum": true}; p.beat_n = 0   # Thunder Drum: a beat twice as wide, a CRASH every 5
		if not tap.call(per * 300.0 + D.WEAPONS.drum.beat.win * 1.6, true).w.has("dung"): bad.append("evolved drum: a tap just off the beat missed")
		g.texts.clear(); p.beat_n = 0
		for k in 5: tap.call(per * (500.0 + k), true)
		if not said.call("CRASH") or p.beat_n != 0: bad.append("evolved drum: 5 on the beat, no CRASH")
		p.evolved.clear(); p.beat_n = 5; g.t = per * 400.0 + per * 0.8
		await _wait(0.1)
		_grab().save_png(out + "/myth_drum.png")
		print("NEWMYTH bad=%s" % [bad])
		get_tree().quit()
		return
	if "--memetest" in args:   # the eight meme weapons (Stonks, Bonk, Aura, Onion, Skill Issue, Rizz, Lag, Ohio); <dir> gets shots
		var out: String = args[args.find("--memetest") + 1]
		var bad = []
		_start_run()
		await _wait(0.6)
		var g = game
		var p = g.me
		var home: Vector2 = p.pos
		p.energy = 999.0; p.max_energy = 999.0
		var said = func(tx: String): return g.texts.any(func(x): return x.txt.begins_with(tx))
		var veg = func(at: Vector2, hp: float):
			var v = _test_veg(at); v.tame = true; v.hp = hp; v.max_hp = hp
			return v
		var shot = func(k: String, at: Vector2):
			var b = Game.Bullet.new(); b.w = D.WEAPONS[k]; b.dmg = 1.0; b.dmg_mul = 1.0; b.owner = p; b.vel = Vector2.RIGHT * 300.0; b.key = k; b.r = 6.0; b.r0 = 6.0; b.pos = at
			return b
		var arm = func(k: String):
			g.enemies.clear(); g.pbul.clear(); g.ebul.clear(); g.texts.clear(); p.pos = home; p.aim = 0.0
			p.weapons = [k]; p.wi = 0; p.fire_cd = 0.0
		var fired = func(k: String):
			g.pbul.clear(); p.fire_cd = 0.0; p.aim = 0.0; g.fire_weapon(p)
			return g.pbul.filter(func(q): return q.key == k)
		var hurt = func(src: Vector2):
			p.iframes = 0.0; p.hp = p.max_hp; g.hurt_player(p, 1, src); p.hp = p.max_hp
		# Stonks Soup Ladle: every kill +5% damage; a hit halves it
		arm.call("stonks"); p.stonks = 0.0
		var per: float = D.WEAPONS.stonks.stonks.per
		for k in 4:
			var sv = veg.call(home + Vector2(150, -18), 0.5)
			g._bullet_hit(shot.call("stonks", sv.pos), sv, false)
		if absf(p.stonks - 4 * per) > 0.001 or not said.call("STONKS +20"): bad.append("stonks: %.2f after 4 kills" % p.stonks)
		var s_hi: float = fired.call("stonks")[0].dmg
		hurt.call(home + Vector2(20, 0))
		if absf(p.stonks - 2 * per) > 0.001 or not said.call("NOT STONKS"): bad.append("stonks: a hit left %.2f" % p.stonks)
		p.stonks = 0.0
		var s_lo: float = fired.call("stonks")[0].dmg
		if s_hi < s_lo * (1.0 + 4 * per) - 0.01: bad.append("stonks: +20%% shot %.2f vs %.2f" % [s_hi, s_lo])
		# Bonk Baguette: a swing flattens and stuns
		arm.call("bonk")
		var bv = veg.call(home + Vector2(50, 0), 1e5)
		g._swing(p, D.WEAPONS.bonk, 1.0, 1.0)
		if bv.stun_t < D.WEAPONS.bonk.bonk.stun - 0.01 or bv.bonk_t <= 0 or bv.hp >= bv.max_hp or not said.call("BONK"): bad.append("bonk: stun %.1f, squash %.1f" % [bv.stun_t, bv.bonk_t])
		# Aura Farmer Grinder: +100 aura a kill; at 1000, MAX AURA hits the whole room
		arm.call("aura"); p.aura = 0
		var a: Dictionary = D.WEAPONS.aura.aura
		var far = veg.call(home + Vector2(-260, 120), 1e5)
		for k in roundi(a.max / a.per):
			var av = veg.call(home + Vector2(150, -18), 0.5)
			g._bullet_hit(shot.call("aura", av.pos), av, false)
		if not said.call("MAX AURA") or p.aura != 0 or far.max_hp - far.hp < a.dmg * 0.9: bad.append("aura: no MAX AURA (aura %d, far took %.1f)" % [p.aura, far.max_hp - far.hp])
		# Emotional Damage Onion: tears that sting and slow
		arm.call("sadonion")
		var ov = veg.call(home + Vector2(150, -18), 1e5)
		g._bullet_hit(shot.call("sadonion", ov.pos), ov, false)
		var o0: float = ov.hp
		if ov.cry_t <= 0 or ov.slow_t <= 0 or not said.call("EMOTIONAL DAMAGE"): bad.append("onion: no crying")
		await _wait(1.6)
		if o0 - ov.hp < D.WEAPONS.sadonion.cry.dps * 0.75: bad.append("onion: tears took %.1f in 1.6 s" % (o0 - ov.hp))
		# Skill Issue Skillet: who bites the chef takes it back; batted shots come back x3 and hunting
		arm.call("skillissue")
		var iv = veg.call(home + Vector2(30, 0), 1e5)
		hurt.call(iv.pos)
		if iv.max_hp - iv.hp < D.WEAPONS.skillissue.issue.thorns * 0.9 or not said.call("SKILL ISSUE"): bad.append("skill issue: thorns %.1f" % (iv.max_hp - iv.hp))
		g.enemies.clear(); g.texts.clear()
		g.eshoot(home + Vector2(40, -18), PI, 200, "tear")
		g._swing(p, D.WEAPONS.skillissue, 1.0, 1.0)
		var bb = g.pbul.filter(func(q): return q.kind == "bat")
		if bb.size() != 1 or not bb[0].w.has("homing") or bb[0].dmg < D.WEAPONS.skillissue.dmg * 2.9: bad.append("skill issue: batted %d" % bb.size())
		# Rizz Ricotta: 3 hearts and it's RIZZED, the others crowd round, then REJECTED blows up on them
		arm.call("rizz")
		var cv = veg.call(home + Vector2(220, -18), 1e5); cv.tame = false
		var lv = veg.call(home + Vector2(220, 140), 1e5); lv.tame = false
		var d0: float = lv.pos.distance_to(cv.pos)
		for k in D.WEAPONS.rizz.rizz.n: g._bullet_hit(shot.call("rizz", cv.pos), cv, false)
		if cv.rizz_t <= 0 or not said.call("RIZZED"): bad.append("rizz: 3 hearts, no crush")
		for f in 60:
			p.iframes = 1.0; p.hp = p.max_hp
			await get_tree().process_frame
		_grab().save_png(out + "/meme_rizz.png")
		if lv.pos.distance_to(cv.pos) > d0 - 30: bad.append("rizz: the other veggie didn't crowd round (%.0f -> %.0f)" % [d0, lv.pos.distance_to(cv.pos)])
		for f in 300:
			p.iframes = 1.0; p.hp = p.max_hp
			if cv.rizz_t <= 0: break
			await get_tree().process_frame
		if not said.call("REJECTED") or lv.max_hp - lv.hp < D.WEAPONS.rizz.rizz.dmg * 0.9: bad.append("rizz: no heartbreak (took %.1f)" % (lv.max_hp - lv.hp))
		# Lag Spike Bagel: its shots hang in the air, then all go at once, faster
		arm.call("lag")
		var lb = fired.call("lag")
		if lb.is_empty() or not said.call("LAG"): bad.append("lag: no LAG")
		else:
			var lg = lb[0]
			await _wait(0.4)
			var q1: Vector2 = lg.pos
			_grab().save_png(out + "/meme_lag.png")
			await _wait(0.3)
			if lg.pos.distance_to(q1) > 1.0: bad.append("lag: the shot didn't hang")
			var v0: float = lg.vel.length()
			await _wait(0.45)
			if lg.pos.distance_to(q1) < 5.0 or lg.vel.length() < v0 * D.WEAPONS.lag.lag.mul * 0.95: bad.append("lag: never let go (%.0f -> %.0f)" % [v0, lg.vel.length()])
		# Only In Ohio Okra: one law a room for every okra (evolved: two, and flips, warps, seeds)
		arm.call("ohio")
		var twists = func():
			var b = shot.call("ohio", home); b.bounce = 0; b.pierce = 0
			g._ohio_shot(p, b, D.WEAPONS.ohio)
			var n = 0
			if b.r != 6.0: n += 1
			if b.bounce > 0: n += 1
			for key in ["boomerang", "homing", "explode", "split", "odd"]:
				if b.w.has(key) and not D.WEAPONS.ohio.has(key): n += b.w[key].size() if key == "odd" else 1
			return [n, b.w.get("odd", [])]
		p.evolved.clear(); p.ohio_rule = []
		g._ohio_roll(p)
		var law: Array = p.ohio_rule.duplicate()
		for k in 10:
			var tw = twists.call()
			if tw[0] != 1: bad.append("ohio: %d twists on a shot" % tw[0]); break
		if p.ohio_rule != law: bad.append("ohio: the law changed inside one room")
		if g.toast == null or not str(g.toast.title).begins_with("OHIO LAW"): bad.append("ohio: the law wasn't shown")
		for k in 20:
			var was: Array = p.ohio_rule.duplicate()
			g._ohio_roll(p)
			if p.ohio_rule == was: bad.append("ohio: the same law two rooms running"); break
		p.evolved = {"ohio": true}
		var odds = {}
		for k in 60:
			g._ohio_roll(p)
			var tw = twists.call()
			if tw[0] != 2: bad.append("evolved ohio: %d twists on a shot" % tw[0]); break
			for o in tw[1]: odds[o] = true
		for o in ["flip", "warp", "seeds"]:
			if not odds.has(o): bad.append("evolved ohio: never a %s" % o)
		p.evolved.clear(); p.ohio_rule = []
		var odd_shot = func(odd: String, at: Vector2):
			var b = shot.call("ohio", at); b.w = D.WEAPONS.ohio.merged({"odd": [odd]}, true)
			return b
		var fv = veg.call(home + Vector2(150, -18), 1e5)
		g._bullet_hit(odd_shot.call("flip", fv.pos), fv, false)
		if fv.air_t <= 0: bad.append("ohio: no flip")
		var wv = veg.call(home + Vector2(150, 60), 1e5); wv.tame = false
		var wp: Vector2 = wv.pos
		g._bullet_hit(odd_shot.call("warp", wv.pos), wv, false)
		if wv.pos == wp: bad.append("ohio: no warp")
		g.pbul.clear()
		g._bullet_hit(odd_shot.call("seeds", fv.pos), fv, false)
		if g.pbul.filter(func(q): return q.key == "ohio").size() != 3: bad.append("ohio: no seeds")
		p.evolved.clear(); p.evo.clear(); g.enemies.clear()
		for k in 5:
			var kv = veg.call(home + Vector2(150, -18), 0.5)
			g._bullet_hit(shot.call("ohio", kv.pos), kv, false)
		if g.evo_charge(p, "ohio") <= 0.0: bad.append("ohio: kills didn't feed its evolution")
		if fired.call("ohio").is_empty(): bad.append("ohio: fired nothing")
		# OHIO FINAL BOSS: the boss shrinks, held, and giant okra rain on it
		g.enemies.clear(); g.pbul.clear(); g.texts.clear()
		g.start_floor(0, D.FLOORS_PER_KITCHEN - 1)
		await _wait(0.3)
		Bosses.spawn(g)
		g.boss.state = "idle"; g.boss.z = 0.0; g.cine = null; g.boss.leaves = 0
		p.weapons = ["ohio"]; p.wi = 0; p.evolved = {"ohio": true}; p.fin_spent = false; g.boss.phase2 = true
		_act("fin")
		for f in 50:
			p.hp = p.max_hp; p.iframes = 1.0
			await get_tree().process_frame
		_grab().save_png(out + "/meme_ohio_fin.png")
		if g.boss.ohio_t <= 0 or not said.call("ONLY IN OHIO") or not p.fin_spent: bad.append("ohio finisher: shrink %.1f, spent %s" % [g.boss.ohio_t, p.fin_spent])
		print("MEME bad=%s" % [bad])
		get_tree().quit()
		return
	if "--cursetest" in args:   # the Cursed rarity: never rolled or built, never lets go, and each of the five weapons' price and power; <dir> gets shots
		var out: String = args[args.find("--cursetest") + 1]
		var bad = []
		_start_run()
		await _wait(0.6)
		var g = game
		var p = g.me
		var home: Vector2 = p.pos
		p.energy = 999.0; p.max_energy = 999.0
		var said = func(tx: String): return g.texts.any(func(x): return x.txt.begins_with(tx))
		var cursed: Array = D.WEAPONS.keys().filter(func(k): return D.WEAPONS[k].tier == D.CURSED)
		if cursed.size() != 5: bad.append("%d cursed weapons" % cursed.size())
		var veg = func(at: Vector2, hp: float, tame: bool):
			var v = _test_veg(at); v.tame = tame; v.hp = hp; v.max_hp = hp; v.stun_t = 999.0
			return v
		var shot = func(k: String, at: Vector2):
			var b = Game.Bullet.new(); b.w = D.WEAPONS[k]; b.dmg = 1.0; b.dmg_mul = 1.0; b.owner = p; b.vel = Vector2.RIGHT * 300.0; b.key = k; b.r = 6.0; b.r0 = 6.0; b.pos = at
			return b
		var arm = func(ws: Array):
			g.enemies.clear(); g.pbul.clear(); g.ebul.clear(); g.texts.clear(); g.room.pickups.clear(); p.pos = home; p.aim = 0.0
			p.weapons = ws.duplicate(); p.wi = 0; p.fire_cd = 0.0; p.hp = p.max_hp; p.iframes = 0.0
		var fired = func(k: String):
			g.pbul.clear(); p.fire_cd = 0.0; p.aim = 0.0; g.fire_weapon(p)
			return g.pbul.filter(func(q): return q.key == k)
		var frames = func(n: int):
			for f in n: await get_tree().process_frame
		# never rolled (not even lucky, from a boss chest), never in the Chaos Cookbook, never built
		g.mod = "lucky"
		for k in 2000:
			if g.is_cursed(g.roll_weapon(0, 3.0, [], true)): bad.append("a cursed weapon was rolled"); break
		g.mod = ""
		if Meta.craft_weapon("hook", true): bad.append("the workbench built a cursed weapon"); Meta.craft = ""
		# it never lets go: a new weapon takes the other slot, and with every slot cursed nothing new fits
		var mw: int = g.max_weapons(p)
		var full: Array = ["hook"]
		for i in mw - 1: full.append(["ketchup", "honey", "fork"][i])
		arm.call(full)
		g.equip_weapon(p, "meteor")
		if not p.weapons.has("hook") or not p.weapons.has("meteor"): bad.append("swap dropped the cursed weapon: %s" % [p.weapons])
		arm.call(cursed.slice(0, mw))
		var pk = g._pickup("weapon", "meteor", home + Vector2(20, 0)); pk.t = 1.0; g.room.pickups.append(pk)
		g._do_interact(p, {"kind": "weapon", "uid": pk.uid})
		if p.weapons.has("meteor") or not g.room.pickups.has(pk) or not said.call("CURSED"): bad.append("hands full of curses still took a weapon")
		# Ravenous Meat Hook: it bites when it starves, a kill fills it, its shot drags the veggie in
		arm.call(["hook"])
		var far = veg.call(home + Vector2(420, 0), 1e5, false)
		p.hunger = 0.4; g.hitstop = 0.0   # the meteor's reveal left the game in slow motion
		await _wait(1.0)
		if p.hp != p.max_hp - D.WEAPONS.hook.hunger.bite or not said.call("CHOMP"): bad.append("hook: no bite (hp %d/%d)" % [p.hp, p.max_hp])
		p.hunger = 1.0
		var kv = veg.call(home + Vector2(120, 0), 0.5, true)
		g._bullet_hit(shot.call("hook", kv.pos), kv, false)
		if p.hunger < D.WEAPONS.hook.hunger.t - 0.01: bad.append("hook: a kill didn't feed it (%.1f)" % p.hunger)
		var pv = veg.call(home + Vector2(250, 0), 1e5, true)
		g._bullet_hit(shot.call("hook", pv.pos), pv, false)
		if pv.kb.x >= 0: bad.append("hook: no pull")
		# Coin-Op Cannon: a tip a shot, and broke it spits
		arm.call(["coinop"]); g.stats.coins = 3
		var rich: float = fired.call("coinop")[0].dmg
		if g.stats.coins != 2: bad.append("coinop: %d tips left of 3" % g.stats.coins)
		g.stats.coins = 0
		var poor: float = fired.call("coinop")[0].dmg
		if poor > rich * D.WEAPONS.coinop.coin.broke + 0.01 or not said.call("BROKE"): bad.append("coinop broke: %.2f vs %.2f" % [poor, rich])
		# Spoiled Milk Sprayer: the rot spreads; nothing heals
		arm.call(["spoil"])
		var sa = veg.call(home + Vector2(200, -40), 1e5, true)
		var sb = veg.call(home + Vector2(200, 60), 1e5, true)
		g._bullet_hit(shot.call("spoil", sa.pos), sa, false)
		await _wait(1.6)
		if sb.spoil_t <= 0 or sb.hp >= sb.max_hp or sa.hp >= sa.max_hp - 1.0: bad.append("spoil: the rot didn't spread (%.1f, %.1f)" % [sa.max_hp - sa.hp, sb.max_hp - sb.hp])
		_grab().save_png(out + "/curse_spoil.png")
		p.hp = 3
		await frames.call(2)
		p.hp = p.max_hp
		await frames.call(2)
		if p.hp != 3 or not said.call("SPOILED: NO"): bad.append("spoil: the chef healed to %d" % p.hp)
		# Blackout Lantern: double damage out in the dark, and the screen goes dark
		arm.call(["lantern", "ketchup"])
		var nv = veg.call(home + Vector2(100, 0), 1e5, true)
		var dv = veg.call(home + Vector2(420, 0), 1e5, true)
		g.damage_enemy(nv, 1.0, Vector2.ZERO, false, p); g.damage_enemy(dv, 1.0, Vector2.ZERO, false, p)
		if absf(nv.max_hp - nv.hp - 1.0) > 0.01 or absf(dv.max_hp - dv.hp - D.WEAPONS.lantern.dark.mul) > 0.01: bad.append("lantern: near %.1f far %.1f" % [nv.max_hp - nv.hp, dv.max_hp - dv.hp])
		await frames.call(3)
		if post.get_shader_parameter("dark") != 1.0: bad.append("lantern: the room isn't dark")
		_grab().save_png(out + "/curse_lantern.png")
		Meta.gfx_low = true; apply_gfx(); await _wait(0.1)
		if not post_rect.visible: bad.append("lantern: no darkness on Low graphics")
		_grab().save_png(out + "/curse_lantern_low.png")
		Meta.gfx_low = false; apply_gfx()
		# Possessed Peeler: fires by itself; a TANTRUM throws peels in at the chef
		arm.call(["peeler", "ketchup"]); p.inp.fire = false
		var tv = veg.call(home + Vector2(300, 30), 1e5, false)
		await frames.call(20)
		if g.pbul.filter(func(q): return q.key == "peeler").is_empty(): bad.append("peeler: didn't fire by itself")
		p.tantrum_cd = 0.05; p.iframes = 99.0
		await _wait(0.5)
		_grab().save_png(out + "/curse_tantrum.png")
		await _wait(0.45)
		if not said.call("TANTRUM") or g.ebul.filter(func(q): return q.kind == "leaf").size() < D.WEAPONS.peeler.possessed.n / 2: bad.append("peeler: no tantrum (%d peels)" % g.ebul.size())
		p.inp.wi = 1
		await frames.call(3)
		if p.inp.fire: bad.append("peeler: still holding fire after the swap")
		# Altar of the Damned and the Cursed Chest
		arm.call(["ketchup"])
		g.room.altar = {"x": home.x, "y": home.y - 80, "pact": "damned", "used": false}
		g.take_pact(p)
		if not g.room.pickups.any(func(q): return q.type == "weapon" and g.is_cursed(q.id)): bad.append("the Altar of the Damned gave no cursed weapon")
		var from_chest = 0
		for k in 40:
			g.room.pickups.clear(); Meta.pity = 0
			g.room.chest = {"x": home.x, "y": home.y - 80, "open": false, "t": 0.0, "tier": "boss", "cursed": true}
			g.open_chest(g.room.chest)
			if g.room.pickups.any(func(q): return q.type == "weapon" and g.is_cursed(q.id)): from_chest += 1
		if from_chest < 4 or from_chest > 22: bad.append("cursed chest: %d cursed weapons in 40" % from_chest)
		print("CURSE bad=%s chest=%d" % [bad, from_chest])
		get_tree().quit()
		return
	if "--legtest" in args:   # Snowball Dough and Portal Waffles; <dir> gets shots
		var out: String = args[args.find("--legtest") + 1]
		var bad = []
		_start_run()
		await _wait(0.6)
		var g = game
		var p = g.me
		var home: Vector2 = p.pos
		p.energy = 999.0; p.max_energy = 999.0
		var said = func(tx: String): return g.texts.any(func(x): return x.txt.begins_with(tx))
		var veg = func(at: Vector2, hp: float, tame: bool):
			var v = _test_veg(at); v.tame = tame; v.hp = hp; v.max_hp = hp; v.stun_t = 999.0
			return v
		var arm = func(k: String):
			g.enemies.clear(); g.pbul.clear(); g.ebul.clear(); g.texts.clear(); g.portals.clear(); p.pos = home; p.aim = 0.0
			p.weapons = [k]; p.wi = 0; p.fire_cd = 0.0; g.hitstop = 0.0
		var fired = func(k: String):
			p.fire_cd = 0.0; p.aim = 0.0; g.fire_weapon(p)
			return g.pbul.filter(func(q): return q.key == k)
		# Snowball Dough: three veggies in its way stick to it, it grows, and bursts at the wall
		arm.call("doughball")
		var row = []
		for k in 3: row.append(veg.call(home + Vector2(90 + 60 * k, -18), 0.2, true))
		var ball = fired.call("doughball")[0]
		var biggest = 0.0
		for f in 400:
			biggest = maxf(biggest, ball.r)
			if not g.pbul.has(ball): break
			if f == 40: _grab().save_png(out + "/leg_dough.png")
			await get_tree().process_frame
		if ball.stuck.size() != 3 or biggest < ball.r0 * 1.5 or not said.call("DOUGH BOMB x3") or row.any(func(v): return not v.dead): bad.append("dough: %d stuck, r %.1f -> %.1f" % [ball.stuck.size(), ball.r0, biggest])
		# Portal Waffles: two shots open a blue and an orange portal...
		arm.call("portal")
		fired.call("portal")
		await _wait(0.6)
		p.aim = PI / 2; p.fire_cd = 0.0; g.fire_weapon(p)
		await _wait(0.6)
		var gs: Array = g._gates(p)
		if gs.size() != 2 or gs[0].i == gs[1].i: bad.append("portal: %d portals" % gs.size())
		else:
			# ...a shot into one comes out of the other, twice
			g.pbul.clear()
			var b = Game.Bullet.new(); b.w = D.WEAPONS.ketchup; b.dmg = 1.0; b.owner = p; b.key = "ketchup"; b.life = 1.0
			b.vel = Vector2.RIGHT * 300.0; b.pos = gs[0].pos - Vector2(4, 0)
			g.pbul.append(b); g.hitstop = 0.0
			var outs = []
			for f in 10:
				await get_tree().process_frame
				outs = g.pbul.filter(func(q): return q.ported)
				if outs.size(): break
			if outs.size() != 2 or outs.any(func(q): return q.pos.distance_to(gs[1].pos) > 80): bad.append("portal: %d shots came out" % outs.size())
			# ...and a veggie that walks in comes out the other side
			var wv = veg.call(gs[0].pos, 1e5, false)
			await get_tree().process_frame
			await get_tree().process_frame
			if wv.pos.distance_to(gs[1].pos) > 40: bad.append("portal: the veggie didn't come through")
			p.weapons = ["ketchup"]; p.fire_cd = 0.0; p.aim = (gs[0].pos - p.pos).angle()
			await _wait(0.1)
			_grab().save_png(out + "/leg_portal.png")
		print("LEG bad=%s" % [bad])
		get_tree().quit()
		return
	if "--fusetest" in args:   # Fusion Cuisine Wok and Protein Shaker (their finishers are in cocotest); <dir> gets shots
		var out: String = args[args.find("--fusetest") + 1]
		var bad = []
		_start_run()
		await _wait(0.6)
		var g = game
		var p = g.me
		var home: Vector2 = p.pos
		p.energy = 999.0; p.max_energy = 999.0
		var said = func(tx: String): return g.texts.any(func(x): return x.txt.begins_with(tx))
		var veg = func(at: Vector2, hp: float):
			var v = _test_veg(at); v.tame = true; v.hp = hp; v.max_hp = hp; v.stun_t = 999.0
			return v
		var arm = func(k: String):
			g.enemies.clear(); g.pbul.clear(); g.ebul.clear(); g.texts.clear(); p.pos = home; p.aim = 0.0
			p.weapons = [k]; p.wi = 0; p.fire_cd = 0.0; g.hitstop = 0.0; p.evolved.clear(); p.evo.clear()
		var fired = func():
			g.pbul.clear(); p.fire_cd = 0.0; p.aim = 0.0; g.fire_weapon(p)
			return g.pbul[0]
		var hit = func(b, v):
			b.pos = v.pos; g._bullet_hit(b, v, false)
		# Fusion Cuisine Wok: a slow wok toss of fire, ice, lightning in turn; each leaves a pool, a different one on it reacts
		arm.call("fusion"); p.fuse_i = 0
		var keys = []
		for k in 3: keys.append(fired.call().key)
		if keys != ["fusion_fire", "fusion_ice", "fusion_zap"]: bad.append("fusion: shots %s" % [keys])
		if not D.WEAPONS.fusion.has("lob") or D.WEAPONS.fusion.rate > 1.5: bad.append("fusion: still a rapid gun")
		var spot: Vector2 = home + Vector2(200, 0)
		var pools = func(): return g.pbul.filter(func(q): return q.key == "fusion_pool" and q.life > 0)
		var land = func(i: int):
			p.fuse_i = i; p.fire_cd = 0.0; p.aim = 0.0; var n0: int = g.pbul.size(); g.fire_weapon(p)
			var b = g.pbul[n0]; g.pbul.erase(b)
			b.pos = spot - Vector2(0, 14); g._bullet_end(b)
		var pairs = {"STEAM BLAST": [0, 1], "SHATTER": [1, 2], "OVERLOAD": [0, 2]}
		for rx in pairs:
			g.enemies.clear(); g.pbul.clear(); g.texts.clear()
			var tv = veg.call(spot + Vector2(10, 0), 1e5)
			land.call(pairs[rx][0])
			if pools.call().size() != 1 or pools.call()[0].w.pool_el != g.FUSE_EL[pairs[rx][0]]: bad.append("fusion: no %s pool" % g.FUSE_EL[pairs[rx][0]])
			var h0: float = tv.hp
			land.call(pairs[rx][1])
			if not said.call(rx): bad.append("fusion: no %s" % rx)
			if pools.call().size() != 0: bad.append("fusion: %s left a pool" % rx)
			if h0 - tv.hp < 5.0: bad.append("fusion: %s did %.1f" % [rx, h0 - tv.hp])
		g.pbul.clear(); g.texts.clear(); land.call(0); land.call(0)
		if said.call("STEAM") or said.call("SHATTER") or said.call("OVERLOAD"): bad.append("fusion: the same element reacted")
		if g.evo_charge(p, "fusion") <= 0.0: bad.append("fusion: reactions didn't feed its evolution")
		g.pbul.clear(); g.texts.clear(); g.enemies.clear()
		veg.call(spot + Vector2(10, 0), 1e5)
		g.fire_weapon(p)
		for k in 60:
			await get_tree().process_frame
			g.hitstop = 0.0
			if pools.call().size() > 0: break
		if pools.call().size() == 0: bad.append("fusion: a real toss left no pool")
		_grab().save_png(out + "/myth_wok_pool.png")
		p.evolved = {"fusion": true}; g.enemies.clear(); g.pbul.clear(); g.texts.clear()
		var ev = veg.call(spot + Vector2(10, 0), 1e5)
		land.call(0)
		if not said.call("STEAM BLAST"): bad.append("evolved fusion: a wok didn't react on its own")
		if pools.call().size() != 1 or pools.call()[0].w.pool_el != "fire": bad.append("evolved fusion: no fire pool after")
		g.texts.clear(); land.call(1)
		if not said.call("FUSION"): bad.append("evolved fusion: the third on its pool made no FUSION")
		await _wait(0.15)
		_grab().save_png(out + "/myth_wok_fusion.png")
		# Protein Shaker: 100 hits make you SWOLE: untouchable, and the shots are punches that fling veggies
		arm.call("protein"); p.gains = 0.0; p.swole_t = 0.0
		var pv = veg.call(home + Vector2(300, -18), 1e5)
		for k in 100: hit.call(fired.call(), pv)
		if p.swole_t < D.WEAPONS.protein.gains.t - 0.01 or not said.call("SWOLE"): bad.append("protein: not swole (%.1f, gains %d)" % [p.swole_t, p.gains])
		p.iframes = 0.0; var hp0: int = p.hp
		g.hurt_player(p, 1, p.pos + Vector2(20, 0))
		if p.hp != hp0: bad.append("protein: swole and still hurt")
		var fv = veg.call(home + Vector2(60, -10), 1e5); fv.stun_t = 0.0
		g.pbul.clear(); p.fire_cd = 0.0; p.aim = 0.0; g.fire_weapon(p)
		if fv.hp >= fv.max_hp or fv.fling_t <= 0 or g.pbul.size() > 0: bad.append("protein: no punch (fling %.2f, shots %d)" % [fv.fling_t, g.pbul.size()])
		if g.evo_charge(p, "protein") <= 0.0: bad.append("protein: SWOLE didn't feed its evolution")
		await _wait(0.2)
		_grab().save_png(out + "/myth_swole.png")
		print("FUSE bad=%s" % [bad])
		get_tree().quit()
		return
	if "--billtest" in args:   # Google Play purchases through a stand-in for the plugin: each token gives once, then is consumed / acknowledged
		var bad = []
		var fake = FakePlay.new()
		Billing.client = fake; Billing._waiting.clear()
		Meta.tokens = []; Meta.bought.erase("phoenix_heart"); Meta.phoenix_heart = false; Meta.doubled = {}; Meta.card_until = 0.0; Meta.card_day = 0
		var ok = BillingClient.BillingResponseCode.OK
		var buy = func(id: String, tok: String, state = BillingClient.PurchaseState.PURCHASED, acked = false):
			Billing._on_purchases({"response_code": ok, "purchases": [{"purchase_state": state, "product_ids": [id], "purchase_token": tok, "is_acknowledged": acked}]})
		var s0: int = Meta.stars
		buy.call("stars_s", "t1")
		if Meta.stars != s0 + 600 or not Meta.tokens.has("t1") or fake.consumed != ["t1"]: bad.append("first: stars +%d tokens %s consumed %s" % [Meta.stars - s0, Meta.tokens, fake.consumed])
		if not FileAccess.get_file_as_string(Meta.PATH).contains("\"t1\""): bad.append("the token isn't in meta.json before the consume")
		buy.call("stars_s", "t1")   # Play tells us again while the consume is on its way
		if Meta.stars != s0 + 600 or fake.consumed.size() != 1: bad.append("again: stars +%d consumed %s" % [Meta.stars - s0, fake.consumed])
		Billing._on_consumed({"response_code": 6, "token": "t1"})   # the consume failed
		buy.call("stars_s", "t1")   # the next query hands it back: consumed again, not granted again
		if Meta.stars != s0 + 600 or fake.consumed != ["t1", "t1"]: bad.append("after a failed consume: stars +%d consumed %s" % [Meta.stars - s0, fake.consumed])
		Billing._waiting.clear()   # an app that died after saving the token, before the consume: the restart only consumes
		buy.call("stars_s", "t1")
		if Meta.stars != s0 + 600 or fake.consumed.size() != 3: bad.append("after a restart: stars +%d consumed %s" % [Meta.stars - s0, fake.consumed])
		buy.call("stars_s", "t3", BillingClient.PurchaseState.PENDING)
		if Meta.stars != s0 + 600 or fake.consumed.size() != 3 or Meta.tokens.has("t3"): bad.append("a pending payment gave something")
		buy.call("stars_s", "t3")   # ...until Play confirms it
		if Meta.stars != s0 + 900 or fake.consumed.back() != "t3": bad.append("the confirmed payment: stars +%d" % (Meta.stars - s0))
		if not Meta.doubled.get("stars_s", false): bad.append("the first buy wasn't marked doubled")
		var s1: int = Meta.stars
		buy.call("stars_l", "t6")   # each pack doubles once, on its own
		if Meta.stars != s1 + 8400: bad.append("first big pack: +%d" % (Meta.stars - s1))
		buy.call("phoenix_heart", "t2")
		if not Meta.phoenix_heart or fake.acked != ["t2"] or fake.consumed.has("t2"): bad.append("heart: %s acked %s" % [Meta.phoenix_heart, fake.acked])
		buy.call("phoenix_heart", "t2", BillingClient.PurchaseState.PURCHASED, true)   # the restore at every start
		if fake.acked.size() != 1: bad.append("an acknowledged heart was acknowledged again")
		# the Monthly Card: 30 days, 100 stars a day once, buying again adds 30 days
		buy.call("monthly_card", "t4")
		if not Meta.card_on() or Meta.card_days_left() != 30 or fake.consumed.back() != "t4": bad.append("card: on %s days %d" % [Meta.card_on(), Meta.card_days_left()])
		var s2: int = Meta.stars
		if Meta.card_claim() != D.CARD_STARS or Meta.card_claim() != 0 or Meta.stars != s2 + D.CARD_STARS: bad.append("card claim: +%d" % (Meta.stars - s2))
		buy.call("monthly_card", "t5")
		if Meta.card_days_left() != 60: bad.append("a second card: %d days" % Meta.card_days_left())
		Meta.card_until = Time.get_unix_time_from_system() - 1.0; Meta.card_day = 0
		if Meta.card_on() or Meta.card_claim() != 0: bad.append("a run-out card still pays")
		# back from the background: query when connected, else connect; a dropped connection retries after 5 s, then 10
		fake.up = true; Billing._notification(NOTIFICATION_APPLICATION_RESUMED)
		if fake.queries != 1: bad.append("no query on resume")
		fake.up = false; Billing._notification(NOTIFICATION_APPLICATION_RESUMED)
		if fake.starts != 1: bad.append("no connect on resume")
		Billing._reconnect_later(); Billing._reconnect_later()
		await _wait(4.0)
		if fake.starts != 1: bad.append("reconnected too soon")
		await _wait(1.5)
		if fake.starts != 2 or Billing._retry_in != 10.0: bad.append("reconnect: starts %d next in %.0f" % [fake.starts, Billing._retry_in])
		Billing.client = null; fake.free()
		print("BILL bad=", bad)
		get_tree().quit()
	if "--storetest" in args:   # finds by rarity before the workbench builds, Design Cards skip them, the Phoenix Heart revives once a run; <dir> gets shots
		var out: String = args[args.find("--storetest") + 1]
		var bad = []
		var m0 = [Meta.codex.duplicate(), Meta.craft, Meta.stars, Meta.design_cards, Meta.phoenix_heart, Meta.blueprints.duplicate()]
		var k: String = D.WEAPONS.keys().filter(func(q): return D.WEAPONS[q].tier == 2 and not Meta._starters().has(q))[0]
		Meta.craft = ""; Meta.stars = 9999; Meta.design_cards = 0; Meta.codex[k] = 1; Meta.blueprints.clear()
		if Meta.finds_short(k) != D.CRAFT_FINDS[2] - 1: bad.append("finds short %d" % Meta.finds_short(k))
		if Meta.craft_weapon(k) or Meta.craft_weapon(k, true): bad.append("built a rare found once with no card")
		menu.show_workbench(); menu._bench_show(k)
		await _wait(0.4)
		_grab().save_png(out + "/store_bench_short.png")
		Billing.grant("design_card")
		if Meta.design_cards != 1: bad.append("a card wasn't granted")
		if Meta.craft_weapon(k): bad.append("built without asking for the card")
		if not Meta.craft_weapon(k, true) or Meta.design_cards != 0 or Meta.craft != k: bad.append("the card didn't build it (cards %d, craft %s)" % [Meta.design_cards, Meta.craft])
		Meta.craft = ""
		if not Meta.craft_weapon(k) or Meta.design_cards != 0: bad.append("the card's weapon didn't stay unlocked")
		# a card opens a weapon never found, for good
		var u: String = D.WEAPONS.keys().filter(func(q): return D.WEAPONS[q].tier == 4 and not Meta._starters().has(q))[0]
		Meta.codex.erase(u); Meta.craft = ""
		if Meta.craft_weapon(u) or Meta.craft_weapon(u, true): bad.append("a never-found weapon built with no card")
		Meta.design_cards = 1
		if not Meta.craft_weapon(u, true) or Meta.design_cards != 0 or not Meta.blueprints.has(u): bad.append("the card didn't open a never-found weapon")
		Meta.craft = ""
		if not Meta.craft_weapon(u): bad.append("the never-found weapon didn't stay unlocked")
		Meta.craft = ""
		menu.show_workbench(); menu._bench_show(u)
		await _wait(0.4)
		_grab().save_png(out + "/store_bench_open.png")
		var k2: String = D.WEAPONS.keys().filter(func(q): return D.WEAPONS[q].tier == 2 and not Meta._starters().has(q))[1]
		Meta.codex[k2] = D.CRAFT_FINDS[2]; Meta.design_cards = 1
		if not Meta.craft_weapon(k2, true) or Meta.design_cards != 1 or Meta.blueprints.has(k2): bad.append("found enough: the card was spent anyway")
		Meta.craft = ""
		menu.show_store()
		await _wait(0.4)
		_grab().save_png(out + "/store.png")
		if menu.screen != "store": bad.append("no store screen")
		# packs add stars, a ticket takes a skin, the Starter Pack is offered for 48 hours after the first run, once
		var m1 = [Meta.bought.duplicate(), Meta.skin_tickets, Meta.starter_until, Meta.runs, Meta.skins_owned.duplicate(), Meta.skin.duplicate()]
		Meta.bought = {}; Meta.skin_tickets = 0; Meta.starter_until = 0.0; Meta.runs = 0
		if Meta.starter_left() > 0: bad.append("the starter offer before any run")
		Meta.runs = 1
		var sl: float = Meta.starter_left()
		if sl < D.STARTER_HOURS * 3600 - 5 or sl > D.STARTER_HOURS * 3600: bad.append("starter clock %d s" % sl)
		menu.show_store()
		await _wait(0.4)
		_grab().save_png(out + "/store_all.png")
		for sc in menu.find_children("*", "ScrollContainer", true, false): sc.scroll_vertical = 9999
		await _wait(0.3)
		_grab().save_png(out + "/store_bottom.png")
		menu.show_offer()
		await _wait(0.8)
		_grab().save_png(out + "/store_offer.png")
		if menu.screen != "offer": bad.append("no offer screen")
		var s0: int = Meta.stars
		Billing.grant("starter_pack"); Billing.grant("starter_pack")   # a restore never gives it twice
		if Meta.stars != s0 + 500 or Meta.skin_tickets != 1 or Meta.starter_left() > 0: bad.append("starter: stars +%d tickets %d left %d" % [Meta.stars - s0, Meta.skin_tickets, Meta.starter_left()])
		Meta.doubled.erase("stars_m")
		Billing.grant("stars_m"); Billing.grant("stars_m")   # the first bag gives double, the next one as is
		if Meta.stars != s0 + 500 + 3600 + 1800: bad.append("two bags gave %d" % (Meta.stars - s0 - 500))
		var sk: String = D.SKINS.keys().filter(func(x): return not Meta.skins_owned.get(x, false))[0]
		var st0: int = Meta.stars
		if not Meta.pick_skin(D.SKINS[sk].chef, sk) or Meta.skin_tickets != 0 or Meta.stars != st0: bad.append("the ticket didn't take %s" % sk)
		Meta.bought = m1[0]; Meta.skin_tickets = m1[1]; Meta.starter_until = m1[2]; Meta.runs = m1[3]; Meta.skins_owned = m1[4]; Meta.skin = m1[5]
		# the Phoenix Heart: full hearts back once a run, then a fall is a fall
		Billing.grant("phoenix_heart")
		if not Meta.phoenix_heart: bad.append("no heart granted")
		_start_run()
		await _wait(0.6)
		var g = game
		var p = g.me
		p.hp = 1; p.iframes = 0.0
		g.hurt_player(p, 1, p.pos + Vector2(40, 0))
		await _wait(0.3)
		_grab().save_png(out + "/store_phoenix.png")
		if p.hp != p.max_hp or not p.heart_used or g.state != "play": bad.append("heart: hp %d/%d used %s state %s" % [p.hp, p.max_hp, p.heart_used, g.state])
		p.hp = 1; p.iframes = 0.0
		g.hurt_player(p, 1, p.pos + Vector2(40, 0))
		if g.state == "play" and p.hp <= 0: pass
		elif p.hp > 0 and not (p.second_used or p.phoenix_used): bad.append("a second fall was saved again (hp %d)" % p.hp)
		Meta.codex = m0[0]; Meta.craft = m0[1]; Meta.stars = m0[2]; Meta.design_cards = m0[3]; Meta.phoenix_heart = m0[4]; Meta.blueprints = m0[5]; Meta.save()
		print("STORE bad=%s" % [bad])
		get_tree().quit()
		return
	if "--pitytest" in args:   # mythic pity: no mythic from the first PITY_FREE chests, a sure one at the top, reset after; and how many runs it takes
		var bad = []
		_start_run()
		await _wait(0.4)
		var g = game
		var p0: int = Meta.pity
		var c = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE)
		var myth = func(): return g.room.pickups.filter(func(q): return q.type == "weapon" and D.WEAPONS[q.id].tier >= 5).size()
		Meta.pity = 0
		for i in D.PITY_FREE:
			g.room.pickups.clear(); g.open_chest({"x": c.x, "y": c.y, "open": false, "t": 0.0, "tier": "room"})
			if myth.call() > 0: bad.append("mythic from room chest %d" % i)
		if Meta.pity != D.PITY_FREE: bad.append("pity %d after %d chests" % [Meta.pity, D.PITY_FREE])
		Meta.pity = D.PITY_FREE + int(ceil(1.0 / D.PITY_STEP))
		g.room.pickups.clear(); g.open_chest({"x": c.x, "y": c.y, "open": false, "t": 0.0, "tier": "room"})
		if myth.call() != 1: bad.append("no sure mythic at the top")
		if Meta.pity != 0: bad.append("pity not reset: %d" % Meta.pity)
		# chests in a run up to the first boss (a room chest per fight, the treasure room), then runs to a first mythic
		var per = 0
		for f in D.FLOORS_PER_KITCHEN:
			g.start_floor(0, f)
			per += g.rooms.filter(func(r): return r.type == "combat" or r.type == "treasure").size()
		var rng = RandomNumberGenerator.new(); rng.seed = 5
		var runs = []
		for t in 2000:
			var n = 0
			while true:
				var ch = maxf(0.0, n - D.PITY_FREE) * D.PITY_STEP; n += 1
				if rng.randf() < ch: break
			runs.append(int(ceil(float(n) / per)))
		runs.sort()
		Meta.pity = p0
		print("PITY bad=%s chests_to_boss1=%d runs_to_mythic median=%d worst=%d" % [bad, per, runs[1000], runs[-1]])
		get_tree().quit()
		return
	if "--playtest" in args:   # a bot plays a whole run like a player (it can die); --chef <id>; <dir> gets shots and playtest.txt
		if "--chef" in args: my_char = args[args.find("--chef") + 1]
		_start_run()
		if "--ptboss" in args:   # jump straight to kitchen k's boss floor
			game.start_floor(int(args[args.find("--ptboss") + 1]), D.FLOORS_PER_KITCHEN - 1)
			if "--ptdirect" in args:
				for r in game.rooms:
					if r.type == "boss": game.enter_room(r, "")
		await _wait(0.6)
		await _playtest(args[args.find("--playtest") + 1])
		get_tree().quit()
		return
	if "--shot" in args:
		if "--chef" in args: my_char = args[args.find("--chef") + 1]
		_start_run()
		if "--weapon" in args: game.me.weapons = [args[args.find("--weapon") + 1]]; game.me.wi = 0
		if "--energy" in args: game.me.energy = float(args[args.find("--energy") + 1])
		if "--zoo" in args:   # one of every veggie around the chef, zoomed in
			for r in game.rooms:
				if r.type == "combat": game.enter_room(r, ""); game.lock_room(); break
			await get_tree().create_timer(0.2).timeout
			game.enemies.clear()
			var types = D.ENEMY.keys()
			for i in types.size():
				game.spawn_enemy(types[i], game.me.pos + Vector2(-300 + (i % 7) * 100, -230 + int(i / 7) * 110), i == 0)
			game.me.pos.y += 120; game.me.hp = 99
			game.demo_zoom = 1.2; game.banner = null
			await get_tree().create_timer(1.1).timeout
		if "--floor" in args or "--boss" in args or "--exit" in args:
			game.start_floor(int(args[args.find("--floor") + 1]) if "--floor" in args else 0, D.FLOORS_PER_KITCHEN - 1 if "--boss" in args else 0)
			await get_tree().create_timer(0.3).timeout
		if "--exit" in args:   # walk onto a normal floor's exit hatch and check we land on the next floor
			var types = game.rooms.map(func(r): return r.type)
			for r in game.rooms:
				if r.type == "exit": game.enter_room(r, ""); break
			await get_tree().create_timer(1.0).timeout
			game.me.pos = Vector2(game.room.hatch.x, game.room.hatch.y) if game.room.hatch else game.me.pos
			await get_tree().create_timer(0.2).timeout
			game.me.inp.use = true
			await get_tree().create_timer(2.0).timeout
			print("EXIT rooms=", types, " now floor ", D.floor_name(game.abs_floor() + 1), " boss_floor=", game.boss_floor(), " banner=", game.banner.title if game.banner else "-")
		if "--shop" in args:
			for r in game.rooms:
				if r.type == "shop": game.enter_room(r, ""); break
			game.me.pos = Vector2(6.5 * D.TILE, (D.CY + 1.5) * D.TILE + 20)
			await get_tree().create_timer(1.0).timeout
		if "--combat" in args:
			for r in game.rooms:
				if r.type == "combat": game.enter_room(r, ""); game.lock_room(); break
			await get_tree().create_timer(2.5).timeout
			test_fire = true; test_move = Vector2(0, 0.01)
			await get_tree().create_timer(float(args[args.find("--hold") + 1]) if "--hold" in args else 0.6).timeout
		if "--boss" in args:
			for r in game.rooms:
				if r.type == "boss": game.enter_room(r, ""); game.lock_room(); break
			await get_tree().create_timer(5.5).timeout
			if "--ult" in args:
				game.me.ult = 1.0; game.me.inp.ult = true; game.me.inp.fire = true
				await get_tree().create_timer(0.35).timeout
			if "--p2" in args:
				game.boss.hp = game.boss.max_hp * 0.49
				await get_tree().create_timer(3.0).timeout
			if "--killboss" in args:
				game.boss.phase2 = true; game.boss.hp = 1.0; Bosses.damage(game, 50.0, false)
				await get_tree().create_timer(5.5).timeout
				game.me.pos = Vector2(game.room.cloche.x, game.room.cloche.y + 30) if game.room.cloche else game.me.pos
				await get_tree().create_timer(1.2).timeout
				print("RECIPE state=", game.state, " opts=", game.recipe_opts, " menu_size=", menu.size)
		if "--at" in args:   # --at x,y: put the chef on that tile first (to look at a room's walls)
			var at: PackedStringArray = args[args.find("--at") + 1].split(",")
			game.enemies.clear(); game.me.hp = 99
			game.me.pos = (Vector2(float(at[0]), float(at[1])) + Vector2(0.5, 0.5)) * D.TILE; game.snap_camera()
		if "--touch" in args: hud.touch = true   # set late: a stray mouse move on the new window turns it off
		await get_tree().create_timer(0.5).timeout
		var img = _grab()
		var out: String = args[args.find("--shot") + 1]
		img.save_png(out)
		print("SHOT ", out, " players=", game.players.size(), " enemies=", game.enemies.size(), " room=", game.room.type, " fps=", Engine.get_frames_per_second(), " ult=%d%%" % int(game.me.ult * 100))
		get_tree().quit()

# ------------------------------------------------------------------ --playtest: a bot plays a whole run like a player
## It can die: auto-aim, keep its distance, sidestep shots, dash at the last moment, loot, shop, pacts, bells, perks.
## <dir> gets shots of the big moments and playtest.txt (room by room). A stuck bot hops to its goal (counted as tele).
func _pt_mouth(dir: String) -> Vector2:
	var T = D.TILE
	match dir:
		"E": return Vector2((D.RW - 1.5) * T, (D.CY + 0.5) * T + 8)
		"W": return Vector2(1.5 * T, (D.CY + 0.5) * T + 8)
		"N": return Vector2((D.CX + 0.5) * T, 1.5 * T)
	return Vector2((D.CX + 0.5) * T, (D.RH - 1.5) * T)

## First door toward the nearest room `want` accepts ("" if none can be reached).
func _pt_route(want: Callable) -> String:
	var start = game.room
	var via = {start: ""}
	var q = [start]
	while not q.is_empty():
		var r = q.pop_front()
		if r != start and want.call(r): return via[r]
		for d in r.doors:
			if d == r.secret: continue
			var n = r.doors[d]
			if via.has(n): continue
			via[n] = d if r == start else via[r]
			q.append(n)
	return ""

func _pt_tier(id: String) -> int:
	return int(D.WEAPONS[id].tier) if D.WEAPONS.has(id) else 0

func _pt_worst(p) -> int:
	var lo = 9
	for w in p.weapons: lo = mini(lo, _pt_tier(w))
	return lo

func _playtest(out: String) -> void:
	var g = game
	var lines: Array = []
	var shots = [0]
	var snap = func(tag: String):
		if DisplayServer.get_name() == "headless": return
		shots[0] += 1
		_grab().save_png(out + "/%03d_%s.png" % [shots[0], tag])
	var t = 0.0
	var tele = 0
	var p = g.me
	var cur = null
	var room_t = 0.0
	var room_hp0 = p.hp
	var room_k0 = 0
	var fkey = -1
	var floor_t = 0.0
	var floor_hits = 0
	var hits = 0
	var last_hp = p.hp
	var tried = {}
	var tgt_key = ""
	var tgt_t = 0.0
	var still_t = 0.0
	var last_pos = p.pos
	var strafe = 1.0
	var once = {}
	var lock_at = -1.0
	var boss_seen = false
	var boss_t = 0.0
	var spent = 0
	var pacts = []
	var perks = []
	var recipes = []
	var chals = []
	var guns = [p.weapons.duplicate()]
	var kitchens_t = []
	lines.append("RUN chef=%s weapons=%s hp=%d spice=%d" % [p.ch, p.weapons, p.max_hp, g.spice])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	var dump_t = 0.0
	var real0 = Time.get_ticks_msec()
	while t < 3600.0:
		await get_tree().process_frame
		var dt = get_process_delta_time()
		t += dt
		p = g.me
		dump_t += dt
		if dump_t > 20.0:
			dump_t = 0.0
			var fl = FileAccess.open(out + "/playtest.txt", FileAccess.WRITE)
			fl.store_string("
".join(lines) + "
(live: game %ds, real %ds)" % [int(t), (Time.get_ticks_msec() - real0) / 1000]); fl.close()
		if g.state == "over" or g.state == "win":
			if g.boss: lines.append("  BOSS %s left at %d%% hp after %ds" % [g.boss.kind, int(100 * g.boss.hp / g.boss.max_hp), int(t - boss_t)])
			lines.append("END %s at %s t=%dm%02ds kills=%d tips=%d hits=%d tele=%d" % [g.state, D.floor_name(g.abs_floor() + 1), int(t) / 60, int(t) % 60, g.stats.kills, g.stats.tips_earned, hits, tele])
			await _wait(2.5)
			snap.call("end_" + g.state)
			break
		if g.state == "info": close_info(); continue
		if g.state == "perk":
			await _wait(0.5)
			if perks.size() < 2: snap.call("perk_screen")
			var pk: String = g.perk_opts.pick_random()
			perks.append(pk); lines.append("  PERK %s from %s" % [pk, g.perk_opts])
			pick_perk(pk); continue
		if g.state == "mod":
			await _wait(0.5)
			var mo: String = g.mod_opts.pick_random()
			lines.append("  ATTACH %s on %s from %s" % [mo, g.mod_for[1], g.mod_opts])
			pick_mod(mo); continue
		if g.state == "recipe":
			await _wait(0.5)
			if recipes.is_empty(): snap.call("recipe_screen")
			var rc: String = g.recipe_opts.pick_random()
			recipes.append(rc); lines.append("  RECIPE %s from %s" % [rc, g.recipe_opts])
			pick_recipe(rc); continue
		if g.state == "cook":
			var pot = []
			var pan: Dictionary = g.pantry()
			for k in pan:
				for i in int(pan[k]):
					if pot.size() < 3: pot.append(k)
			lines.append("  STOVE pantry=%s" % [pan])
			if pot.size() == 3: cook(pot); lines.append("  COOKED %s" % [pot])
			else: leave_stove()
			continue
		if g.state != "play" or g.trans != null: continue
		# ---- bookkeeping
		if p.hp < last_hp: hits += 1; floor_hits += 1
		last_hp = p.hp
		for w in p.weapons:
			if not guns[-1].has(w): guns.append(p.weapons.duplicate()); lines.append("  WEAPONS %s" % [p.weapons]); break
		var fk = g.abs_floor()
		if fk != fkey:
			if fkey >= 0: lines.append("FLOOR DONE %s in %ds, hits=%d, hp %d/%d, tips %d" % [D.floor_name(fkey + 1), int(floor_t), floor_hits, p.hp, p.max_hp, g.stats.coins])
			fkey = fk; floor_t = 0.0; floor_hits = 0; tried = {}
			lines.append("FLOOR %s (%s)" % [D.floor_name(fk + 1), g.theme.key])
			await _wait(1.2)
			if fk % D.FLOORS_PER_KITCHEN == 0 or fk < 2: snap.call("floor%02d_start" % fk)
			continue
		floor_t += dt
		if g.room != cur:
			if cur != null: lines.append("  room %-9s %4.1fs  hp %d->%d  kills %d" % [cur.type, room_t, room_hp0, p.hp, g.stats.kills - room_k0])
			cur = g.room; room_t = 0.0; room_hp0 = p.hp; room_k0 = g.stats.kills; lock_at = -1.0; tgt_key = ""
			if cur.type == "shop" and not once.has("shop"): once.shop = true; await _wait(0.6); snap.call("shop")
			if cur.altar and not once.has("altar"): once.altar = true; await _wait(0.6); snap.call("altar")
			if cur.challenge and not once.has("chal"): once.chal = true; await _wait(0.6); snap.call("challenge_room")
		room_t += dt
		var mv = Vector2.ZERO
		var fight = g.room.locked or (g.room.challenge and g.room.challenge.state == "running")
		test_fire = fight
		if fight:
			if lock_at < 0: lock_at = t
			var key = "fight%d" % fk
			if t - lock_at > 2.5 and not once.has(key) and (fk % 3 == 1 or fk < 2): once[key] = true; snap.call("fight_f%02d" % fk)
			if g.boss and not g.boss.dying:
				if not boss_seen: boss_seen = true; boss_t = t
				var bk = "boss%d" % fk
				if t - lock_at > 7.0 and t - float(once.get(bk, -99.0)) > 5.0 and int(once.get(bk + "n", 0)) < 10:
					once[bk] = t; once[bk + "n"] = int(once.get(bk + "n", 0)) + 1
					snap.call("boss_f%02d_%s_hp%d_%d" % [fk, g.boss.kind, p.hp, int(100 * g.boss.hp / g.boss.max_hp)])
			# keep ~240 px from the nearest threat, circle it, push off anything close
			var foe = null
			var fd = INF
			var push = Vector2.ZERO
			for e in g.enemies:
				if e.dead or e.tame: continue
				var d = p.pos.distance_to(e.pos)
				if d < fd: fd = d; foe = e.pos
				if d < 150: push += (p.pos - e.pos).normalized() * (150 - d) / 150.0
			if g.boss and not g.boss.dying:
				var bd = p.pos.distance_to(g.boss.pos)
				if bd < fd + 80: fd = bd; foe = g.boss.pos
				if bd < 220: push += (p.pos - g.boss.pos).normalized() * 1.5 * (220 - bd) / 220.0
			if foe != null:
				var to: Vector2 = (foe - p.pos).normalized()
				var side = Vector2(-to.y, to.x) * strafe
				if fd < 200: mv = -to * 0.8 + side * 0.6
				elif fd > 330: mv = to * 0.8 + side * 0.4
				else: mv = side
				mv += push
			else:
				mv = (Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE) - p.pos).normalized() * 0.5
			# sidestep the shots that would hit, dash when one is about to
			var dodge = Vector2.ZERO
			var soon = INF
			for b in g.ebul:
				var rel: Vector2 = p.pos - b.pos
				if rel.length() > 220 or b.vel.length() < 1: continue
				var vn: Vector2 = b.vel.normalized()
				var along = rel.dot(vn)
				if along < 0: continue
				var miss = rel - vn * along
				if miss.length() < p.r + b.r + 14:
					dodge += (miss.normalized() if miss.length() > 0.1 else Vector2(-vn.y, vn.x)) * 2.0
					soon = minf(soon, along / b.vel.length())
			mv += dodge
			var cen: Vector2 = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE) - p.pos   # stay off the walls and out of corners
			var edge = maxf(absf(cen.x) - 5.5 * D.TILE, 0.0) / (2.5 * D.TILE) + maxf(absf(cen.y) - 3.2 * D.TILE, 0.0) / (1.8 * D.TILE)
			if edge > 0: mv += cen.normalized() * edge * 1.6
			if soon < 0.18 and p.dash_cd <= 0: p.inp.dash = true; tried["dashes"] = int(tried.get("dashes", 0)) + 1
			var best = 0
			for i in p.weapons.size():
				if _pt_tier(p.weapons[i]) > _pt_tier(p.weapons[best]) and (p.energy > 15 or g.shot_cost(p.weapons[i]) <= 0): best = i
			if best != p.wi: p.inp.wi = best
			if p.ult >= 1.0 and (g.boss != null or g.enemies.size() >= 4): p.inp.ult = true
			if p.hp <= 2 and not p.belt.is_empty():
				for i in p.belt.size():
					if p.belt[i] in ["heal", "bigheal"] and not tried.has("pot_t"): p.inp.item = i; lines.append("  POTION %s at hp %d" % [p.belt[i], p.hp]); tried["pot_t"] = true; later_clear(tried, "pot_t"); break
			if mv.length() > 1: mv = mv.normalized()
			if p.pos.distance_to(last_pos) < 1.0 and mv.length() > 0.3: still_t += dt
			else: still_t = 0.0
			if still_t > 0.4: strafe = -strafe; still_t = 0.0
			last_pos = p.pos
			test_move = mv if mv.length() > 0.05 else Vector2(0, 0.01)
			continue
		# ---- calm room: pick the next thing a player would walk to
		var goal = null
		var gkey = ""
		var use_kind = ""
		var rm = g.room
		if rm.chest and not rm.chest.open and not tried.has("chest%d" % rm.idx):
			goal = Vector2(rm.chest.x, rm.chest.y); gkey = "chest%d" % rm.idx
		if goal == null:
			for k in rm.pickups:
				var kk = "pk%d" % k.uid
				if tried.has(kk) or k.t < 0.6: continue
				if k.type == "weapon":
					var have = p.weapons.has(k.id)
					if tried.has("drop_" + k.id): continue
					if have or p.weapons.size() < g.max_weapons(p) or _pt_tier(k.id) > _pt_worst(p):
						goal = k.pos; gkey = kk; use_kind = "weapon"; break
				elif k.type in ["heart", "item", "power"]:
					goal = k.pos; gkey = kk; break
		if goal == null and rm.shop:
			for i in rm.shop.size():
				var it = rm.shop[i]
				var kk = "buy%d_%d" % [rm.idx, i]
				if it.sold or tried.has(kk) or it.price > g.stats.coins: continue
				var good = false
				if it.kind == "weapon": good = _pt_tier(it.id) > _pt_worst(p)
				elif it.id == "heart": good = true
				elif it.id in ["heal", "bigheal"]: good = p.belt.size() < D.BELT_MAX and p.hp < p.max_hp
				if good: goal = Vector2(it.x, it.y + 14); gkey = kk; use_kind = "buy"; break
		if goal == null and rm.altar and not rm.altar.used and not tried.has("altar%d" % rm.idx):
			goal = Vector2(rm.altar.x, rm.altar.y + 30); gkey = "altar%d" % rm.idx; use_kind = "altar"
		if goal == null and rm.challenge:
			var c = rm.challenge
			if c.state == "ready" and not tried.has("bell%d" % rm.idx):
				goal = Vector2(c.x, c.y + 30); gkey = "bell%d" % rm.idx; use_kind = "challenge"
			elif c.state == "offer":
				var dbl = not tried.has("dbl%d" % rm.idx) and hash(rm.idx) % 3 == 0
				if dbl: goal = Vector2(c.x, c.y + 30); gkey = "dbl%d" % rm.idx; use_kind = "double"
				else: goal = Vector2(c.x, c.y + 80); gkey = "prize%d" % rm.idx; use_kind = "prize"
			elif c.state in ["won", "lost"] and not tried.has("cres%d" % rm.idx):
				tried["cres%d" % rm.idx] = true
				chals.append("%s %s%s" % [c.kind, c.state, " (double)" if c.get("double", false) else ""]); lines.append("  CHALLENGE %s" % chals[-1])
		if goal == null and rm.stove and not rm.stove.used and not tried.has("stove%d" % rm.idx):
			var n = 0
			for k in g.pantry(): n += int(g.pantry()[k])
			if n >= 3: goal = Vector2(rm.stove.x, rm.stove.y + 30); gkey = "stove%d" % rm.idx; use_kind = "stove"
		if goal == null and rm.pending_lock:   # step in so the doors shut and the fight starts
			goal = Vector2((D.CX + 0.5) * D.TILE, (D.CY + 0.5) * D.TILE); gkey = "in%d" % rm.idx
		if goal == null and rm.cloche and not rm.cloche.open:
			goal = Vector2(rm.cloche.x, rm.cloche.y); gkey = "cloche"
		var door = ""
		if goal == null:
			door = _pt_route(func(r): return not r.visited and r.type != "boss")
			if door == "": door = _pt_route(func(r): return not r.cleared and r.type == "boss")
			if door == "" and not (rm.hatch and not rm.hatch.used): door = _pt_route(func(r): return r.hatch != null and not r.hatch.used)
			if door == "" and rm.hatch and not rm.hatch.used:
				goal = Vector2(rm.hatch.x, rm.hatch.y); gkey = "hatch%d_%d" % [fk, rm.idx]; use_kind = "hatch"
			elif door != "":
				gkey = "door%d_%s" % [rm.idx, door]
		if gkey != tgt_key: tgt_key = gkey; tgt_t = 0.0
		tgt_t += dt
		if door != "":
			var m = _pt_mouth(door)
			var dv = Vector2(World.DIRS[door])
			var past = (p.pos - m).dot(dv) > -8
			if past:
				mv = dv
				var off = (p.pos - m) - dv * (p.pos - m).dot(dv)
				mv -= off.normalized() * minf(off.length() / 30.0, 0.6) if off.length() > 2 else Vector2.ZERO
			else: mv = (m - p.pos).normalized()
			if tgt_t > 5.0: p.pos = m + dv * 4; g.snap_camera(); tele += 1; tgt_t = 0.0
		elif goal != null:
			var to: Vector2 = goal - p.pos
			mv = to.normalized() if to.length() > 14 else Vector2.ZERO
			if use_kind != "" and p.act != null and p.act.kind == use_kind:
				if use_kind == "altar": pacts.append(rm.altar.pact); lines.append("  PACT %s (hp %d/%d tips %d)" % [rm.altar.pact, p.hp, p.max_hp, g.stats.coins])
				if use_kind == "buy": spent += int(p.act.price); lines.append("  BUY %s %s for %d" % [p.act.item_kind, p.act.id, p.act.price])
				if use_kind == "weapon":
					lines.append("  TAKE %s (tier %d) %s" % [p.act.id, _pt_tier(p.act.id), p.act.verb])
					if p.act.verb == "SWAP":   # swap out the weakest held gun
						var wk = 0
						for i in p.weapons.size():
							if _pt_tier(p.weapons[i]) < _pt_tier(p.weapons[wk]): wk = i
						p.wi = wk; tried["drop_" + p.weapons[wk]] = true
				if use_kind == "challenge": lines.append("  RING %s" % rm.challenge.kind)
				if use_kind in ["double", "prize"]: lines.append("  %s" % use_kind.to_upper())
				p.inp.use = true; tried[gkey] = true
				if use_kind == "double": tried["dbl%d" % rm.idx] = true
			if gkey.begins_with("pk") and to.length() < 20: tried[gkey] = true
			if tgt_t > 4.0:
				if tgt_t > 7.0: tried[gkey] = true; lines.append("  gave up on %s" % gkey)
				else: p.pos = goal + Vector2(0, 12); g.snap_camera(); tele += 1; tgt_t = 4.01
		else:
			mv = Vector2.ZERO
			if tgt_t > 3.0: lines.append("  STUCK: nothing to do in %s room" % rm.type); tgt_t = 0.0; t += 0.0
		if mv.length() > 1: mv = mv.normalized()
		test_move = mv if mv.length() > 0.05 else Vector2(0, 0.001)
	test_fire = false; test_move = Vector2.ZERO
	if t >= 3600.0: lines.append("TIMEOUT at %s" % D.floor_name(g.abs_floor()))
	lines.append("SUMMARY pacts=%s perks=%s recipes=%s challenges=%s spent=%d" % [pacts, perks, recipes, chals, spent])
	lines.append("GUNS %s" % [guns])
	var f = FileAccess.open(out + "/playtest.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines)); f.close()
	for l in lines:
		if not l.begins_with("  room"): print("PT " + l)

func later_clear(d: Dictionary, k: String) -> void:
	await get_tree().create_timer(1.0).timeout
	d.erase(k)
