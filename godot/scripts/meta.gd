extends Node
## Saved between runs: stars, unlocked chefs, kitchen upgrades, records (user://meta.json).

var stars = 40
var unlocked = {"gusto": true}
var story = {}   # chef -> story chapters done, 0..3 (D.STORIES)
var up = {}
var total_kills = 0
var best = {"floor": 0, "wins": 0, "fastest": 0.0}
var vibration = true
var tutorial_done = false
var gfx_low = false   # Settings > Graphics: Low drops glow, the screen shader, light shadows, some particles and half the resolution
var gfx_set = false   # the player picked Graphics themselves, so a slow phone doesn't switch it (main._watch_fps)
var shake_on = true
var buttons = 1.0     # touch button scale: 0.85 / 1.0 / 1.2
var stick_fixed = false   # touch stick: false floats under the finger, true sits still in the bottom-left corner
var codex = {}       # Weapon Codex: weapon key -> runs it was picked up in
var run_found = {}   # weapons counted this run: once a run each (user); game.new_run clears it
var pet = "peep"     # the pet that comes along on runs
var pets_owned = {"peep": true}
var spice = 0       # Spice level picked for the next run
var spice_max = 0   # highest Spice level open (the first win opens 1)
var achs = {}       # trophy id -> true once earned
var outfits_owned = {"classic": true}
var outfit = {}     # chef id -> outfit id it wears
var skins_owned = {}
var skin = {}       # chef id -> the legendary skin it wears ("" or missing: its own look)
var guide = {}      # Veggie Guide: veggie type or "boss:<kind>" -> times chopped (filled at the end of each run)
const CODEX_STARS = 5   # paid for each weapon found for the first time
const GUIDE_STARS = 5   # paid for each new Veggie Guide entry (a boss pays 3x)
var cookbook = {}   # Cookbook: dish id -> times cooked at a stove
var runs = 0        # runs started from the menu (main._start_run); an old profile without it counts as 99 (all open)
var resto = {"t": 0.0, "decor": {}}   # the restaurant: when the tip jar was last emptied (unix s, 0 = not open yet), decor bought
var seen = {}       # first-time cards already shown (game._new_thing): kitchen, veggie, boss or room-thing id -> true
var craft = ""      # the weapon built at the lobby's workbench, waiting for the next run ("" if none)
var pity = 0        # chests opened since the last mythic (D.PITY_FREE / D.PITY_STEP)
var design_cards = 0   # Store (real money): each unlocks one weapon at the workbench for good, found or not (user)
var blueprints = {}   # weapons a Design Card unlocked: buildable for stars from then on, no finds needed
var phoenix_heart = false   # Store (real money, once): a free revive with full hearts every run
var skin_tickets = 0   # Store: each takes one legendary skin in the Wardrobe for free
var bought = {}        # Store items kept for good (D.STORE once) -> true, so a restore never gives them twice
var tokens = []        # Google Play purchase tokens already granted (Billing): each paid purchase gives once
var ad_gift_day = 0    # the day (today()) the title screen's free gift was last taken
var starter_until = 0.0   # unix s the Starter Pack offer ends (0 = not offered yet: it starts after the first run)
var evolved = {}    # mythic -> true once it evolved in any run (Codex page; each run it starts D.EVO_MASTERY charged)
var lore_seen = false   # the story's opening pages were shown (the first PLAY)
const COOK_STARS = 10   # paid for each dish cooked for the first time
var missions = {"day": -1, "week": -1, "daily": [], "weekly": []}   # entries: {"id", "prog", "done"}
var daily = {"day": -1, "best": 0, "runs": 0, "streak": 0, "last": -1}
var saved_at = 0.0   # unix s of the last save (Cloud compares it with the Google copy)
var cloud_at = 0.0   # saved_at of the copy last uploaded to or loaded from Google Play Games on this phone (0: never)
var cloche_pity = 0     # Golden Cloche pulls since the last legendary skin (D.CLOCHE_PITY)
var cloche_free_day = 0 # the day (today()) the Cloche's free pull was last taken
var cloche_ad_at = 0.0  # unix s of the Cloche's last ad pull (one every D.CLOCHE_AD_HOURS)
var snacks = {}         # D.SNACKS id -> how many
var snack = ""          # the snack packed for the next run ("" none)
var doubled = {}        # star packs already bought once (the first buy of each gives x2)
var card_until = 0.0    # unix s the Monthly Card runs out (0: never bought)
var card_day = 0        # the day (today()) its stars were last claimed
var cloche_card_day = 0 # the day its extra Golden Cloche pull was last taken
var login_day = 0       # the login calendar's next gift (0-6, D.LOGIN)
var login_last = 0      # the day (today()) the calendar's gift was last taken
var bonus_pulls = 0     # free Golden Cloche pulls waiting (the calendar's day 7)
var chef_pass = {"season": -1, "xp": 0, "gold": false}   # the Chef's Pass this season (pass_*)

const PATH = "user://meta.json"
const SAVE_V = 1   # meta.json's layout; a file without "v" (v 0) is from before, and loads as is: every field read has a default

## The saved progress: meta.json, or its last good copy (meta.json.bak) when that is missing or broken.
func _read_save():
	for path in [PATH, PATH + ".bak"]:
		if not FileAccess.file_exists(path): continue
		var f = FileAccess.open(path, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text()) if f else null
		if d is Dictionary: return d
	return null

func _ready() -> void:
	var d = _read_save()
	if d is Dictionary: _apply(d)
	_after_load()

## Takes a saved progress (meta.json, or the Google copy through Cloud.use_cloud) into the fields.
func _apply(d: Dictionary) -> void:
	stars = int(d.get("stars", stars)); unlocked = d.get("unlocked", unlocked); up = d.get("up", up)
	total_kills = int(d.get("total_kills", 0)); best = d.get("best", best); vibration = d.get("vibration", true)
	missions = d.get("missions", missions); daily = d.get("daily", daily)
	tutorial_done = d.get("tutorial_done", total_kills > 0)   # players from before the tutorial skip it
	gfx_low = d.get("gfx_low", false); gfx_set = bool(d.get("gfx_set", false)); shake_on = d.get("shake_on", true); buttons = float(d.get("buttons", 1.0)); stick_fixed = bool(d.get("stick_fixed", false))
	codex = d.get("codex", {}); pet = d.get("pet", "peep"); pets_owned = d.get("pets_owned", pets_owned)
	spice_max = clampi(int(d.get("spice_max", 0)), 0, D.SPICE.size()); spice = clampi(int(d.get("spice", 0)), 0, spice_max)
	achs = d.get("achs", {}); guide = d.get("guide", {}); cookbook = d.get("cookbook", {}); seen = d.get("seen", {}); resto = d.get("resto", resto); runs = int(d.get("runs", 99)); craft = str(d.get("craft", "")); lore_seen = bool(d.get("lore_seen", false)); pity = int(d.get("pity", 0)); evolved = d.get("evolved", {}); design_cards = int(d.get("design_cards", 0)); blueprints = d.get("blueprints", {}); phoenix_heart = bool(d.get("phoenix_heart", false)); skin_tickets = int(d.get("skin_tickets", 0)); bought = d.get("bought", {}); tokens = d.get("tokens", []); ad_gift_day = int(d.get("ad_gift_day", 0)); starter_until = float(d.get("starter_until", 0.0))
	cloche_pity = int(d.get("cloche_pity", 0)); cloche_free_day = int(d.get("cloche_free_day", 0)); cloche_ad_at = float(d.get("cloche_ad_at", 0.0)); snacks = d.get("snacks", {}); snack = str(d.get("snack", ""))
	doubled = d.get("doubled", {}); card_until = float(d.get("card_until", 0.0)); card_day = int(d.get("card_day", 0)); cloche_card_day = int(d.get("cloche_card_day", 0))
	login_day = int(d.get("login_day", 0)); login_last = int(d.get("login_last", 0)); bonus_pulls = int(d.get("bonus_pulls", 0)); chef_pass = d.get("chef_pass", chef_pass)
	outfits_owned = d.get("outfits_owned", outfits_owned); outfit = d.get("outfit", {}); story = d.get("story", {})
	for o in outfits_owned.keys():   # a retired outfit pays its stars back
		if not D.OUTFITS.has(o): stars += int(D.OLD_OUTFITS.get(o, 0)); outfits_owned.erase(o)
	skins_owned = d.get("skins_owned", {}); skin = d.get("skin", {})
	if float(resto.t) <= 0 and not cookbook.is_empty(): resto.t = Time.get_unix_time_from_system()
	var fpk = int(d.get("fpk", 5))   # floors per kitchen when the best floor was set (kitchens went from 5 floors to 3)
	if fpk != D.FLOORS_PER_KITCHEN and int(best.get("floor", 0)) > 1:
		var f0 = int(best.floor) - 1
		best.floor = f0 / fpk * D.FLOORS_PER_KITCHEN + mini(f0 % fpk, D.FLOORS_PER_KITCHEN - 1) + 1
	saved_at = float(d.get("saved_at", 0.0)); cloud_at = float(d.get("cloud_at", 0.0))

func _after_load() -> void:
	unlocked["gusto"] = true; outfits_owned["classic"] = true
	Haptic.on = vibration
	refresh_missions()

## Never half a file (user: players must not lose progress): written beside it, then swapped in, and the old one kept
## as meta.json.bak, so a crash mid-write or a broken file falls back to the last good save (_read_save).
func save(stamp := true) -> void:
	if stamp: saved_at = Time.get_unix_time_from_system()
	var f = FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if f == null: return
	var txt: String = JSON.stringify(to_dict())
	f.store_string(txt); f.close()
	if FileAccess.get_file_as_string(PATH + ".tmp") != txt:   # a failed write (full storage, say): keep the save there is
		DirAccess.remove_absolute(PATH + ".tmp"); return
	if FileAccess.file_exists(PATH): DirAccess.rename_absolute(PATH, PATH + ".bak")
	DirAccess.rename_absolute(PATH + ".tmp", PATH)
	if stamp: Cloud.changed()

## Everything meta.json holds; also what goes up to Google Play Games.
func to_dict() -> Dictionary:
	return {"v": SAVE_V, "stars": stars, "unlocked": unlocked, "up": up, "total_kills": total_kills, "best": best, "vibration": vibration, "missions": missions, "daily": daily, "tutorial_done": tutorial_done, "gfx_low": gfx_low, "gfx_set": gfx_set, "shake_on": shake_on, "buttons": buttons, "stick_fixed": stick_fixed, "codex": codex, "pet": pet, "pets_owned": pets_owned, "spice": spice, "spice_max": spice_max, "achs": achs, "guide": guide, "cookbook": cookbook, "outfits_owned": outfits_owned, "outfit": outfit, "skins_owned": skins_owned, "skin": skin, "story": story, "craft": craft, "lore_seen": lore_seen, "seen": seen, "resto": resto, "runs": runs, "pity": pity, "evolved": evolved, "design_cards": design_cards, "blueprints": blueprints, "phoenix_heart": phoenix_heart, "skin_tickets": skin_tickets, "bought": bought, "tokens": tokens, "ad_gift_day": ad_gift_day, "starter_until": starter_until, "cloche_pity": cloche_pity, "cloche_free_day": cloche_free_day, "cloche_ad_at": cloche_ad_at, "snacks": snacks, "snack": snack, "doubled": doubled, "card_until": card_until, "card_day": card_day, "cloche_card_day": cloche_card_day, "login_day": login_day, "login_last": login_last, "bonus_pulls": bonus_pulls, "chef_pass": chef_pass, "fpk": D.FLOORS_PER_KITCHEN,
		"saved_at": saved_at, "cloud_at": cloud_at}

## The Google copy wins (Cloud): its progress replaces this phone's, but this phone's own settings and the purchase
## tokens it already granted stay. Saved without a new stamp, so both copies read as the same save.
func use_cloud(d: Dictionary) -> void:
	var keep = {"vibration": vibration, "gfx_low": gfx_low, "gfx_set": gfx_set, "shake_on": shake_on, "buttons": buttons, "stick_fixed": stick_fixed}
	var toks = tokens.duplicate()
	_apply(d)
	for k in keep: set(k, keep[k])
	for tk in toks:
		if not tokens.has(tk): tokens.append(tk)
	cloud_at = saved_at
	_after_load()
	save(false)

# ------------------------------------------------------------------ the solo run in progress (game.save_run), so closing the app doesn't lose it
const RUN_PATH = "user://run.save"

func save_run(d: Dictionary) -> void:
	var f = FileAccess.open(RUN_PATH + ".tmp", FileAccess.WRITE)
	if f == null: return
	var ok: bool = f.store_var(d) and f.get_error() == OK
	f.close()
	if not ok:   # a failed write (full storage, say): keep the save there is
		DirAccess.remove_absolute(RUN_PATH + ".tmp"); return
	DirAccess.rename_absolute(RUN_PATH + ".tmp", RUN_PATH)   # whole file or nothing, even if the app dies mid-write

## The saved run, or {} when there is none or it no longer fits (another version, or a daily run from another day).
func load_run() -> Dictionary:
	if not FileAccess.file_exists(RUN_PATH): return {}
	var f = FileAccess.open(RUN_PATH, FileAccess.READ)
	var d = f.get_var() if f else null   # objects stay off: the file is plain data
	if not (d is Dictionary) or d.get("v", 0) != 4 or not D.CHARS.has(d.get("ch", "")): return {}   # older saves laid floors out another way
	if d.daily and d.day != today(): return {}
	if int(d.floor_n) >= D.FLOORS_PER_KITCHEN: d.floor_n = D.FLOORS_PER_KITCHEN - 1   # kitchens were 5 floors long: go on at the boss
	return d

## A weapon picked up: counts toward its codex page. The first time pays CODEX_STARS (chef starters are free pages).
## True when that happened, so the game can cheer.
func discover(k: String) -> bool:
	var first = not codex.has(k)
	if run_found.has(k) and not first: return false
	run_found[k] = true
	codex[k] = int(codex.get(k, 0)) + 1
	var paid = first and not _starters().has(k)
	if paid: stars += CODEX_STARS
	save()
	return paid

## A dish cooked at a stove: counts in the Cookbook. The first time pays COOK_STARS; true then, so the game can cheer.
## Stars an hour the restaurant makes: per dish on the menu, more with decor.
func resto_rate() -> float:
	return cookbook.size() * D.RESTO_RATE * (1.0 + D.DECOR_BONUS * resto.decor.size())

## Stars waiting in the tip jar (shortcut: trusts the phone's clock; a clock moved forward fills it early, capped at RESTO_CAP hours).
func resto_waiting() -> int:
	if float(resto.t) <= 0: return 0
	var h = clampf((Time.get_unix_time_from_system() - float(resto.t)) / 3600.0, 0.0, D.RESTO_CAP)
	return int(h * resto_rate())

func resto_collect() -> int:
	var n = resto_waiting()
	stars += n; resto.t = Time.get_unix_time_from_system(); save()
	return n

func buy_decor(id: String) -> bool:
	if resto.decor.has(id) or stars < D.DECOR[id].cost: return false
	stars -= D.DECOR[id].cost; resto.decor[id] = true; save()
	return true

func cooked(id: String) -> bool:
	var first = not cookbook.has(id)
	if float(resto.t) <= 0: resto.t = Time.get_unix_time_from_system()   # the first dish opens the restaurant
	cookbook[id] = int(cookbook.get(id, 0)) + 1
	if first: stars += COOK_STARS
	save()
	return first

## The workbench: pay a found weapon's price in stars and the next run starts with it. One at a time; chefs'
## starters can't be built (every chef has its own). It must have been found D.CRAFT_FINDS times (by rarity, user),
## or a Design Card (bought in the Store) unlocks it for good, even one never found (user).
func craft_weapon(k: String, card := false) -> bool:
	if craft != "" or not D.WEAPONS.has(k) or _starters().has(k) or D.WEAPONS[k].tier == D.CURSED: return false
	var cost: int = D.CRAFT_STARS[D.WEAPONS[k].tier]
	if stars < cost: return false
	var short = finds_short(k) > 0
	if short and not (card and design_cards > 0): return false
	if short: design_cards -= 1; blueprints[k] = true
	stars -= cost; craft = k; save()
	return true

## Finds a weapon still needs before the workbench can build it (0: ready).
func finds_short(k: String) -> int:
	if blueprints.has(k): return 0
	return maxi(0, D.CRAFT_FINDS[D.WEAPONS[k].tier] - int(codex.get(k, 0)))

func _starters() -> Array:
	return D.CHARS.values().map(func(c): return c.weapon)

func clear_run() -> void:
	if FileAccess.file_exists(RUN_PATH): DirAccess.remove_absolute(RUN_PATH)

# ------------------------------------------------------------------ missions and the daily challenge

## Days and weeks count from the Unix epoch in UTC, so everyone's daily flips at the same moment.
func today() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)

func week_of(day: int) -> int:
	return int((day + 3) / 7)   # day 0 was a Thursday: weeks start on Monday

func seconds_to_reset(weekly = false) -> int:
	var now = Time.get_unix_time_from_system()
	var end = (week_of(today()) + 1) * 7 - 3 if weekly else today() + 1
	return int(end * 86400.0 - now)

## New missions when the day or week has turned (drawn by date, so everyone gets the same ones).
func refresh_missions() -> void:
	var d = today()
	var changed = false
	if int(missions.day) != d:
		missions.day = d; missions.daily = _draw_missions(D.MISSIONS_DAILY, 3, d); changed = true
	if int(missions.week) != week_of(d):
		missions.week = week_of(d); missions.weekly = _draw_missions(D.MISSIONS_WEEKLY, 2, week_of(d) * 7919); changed = true
	if changed: save()

func _draw_missions(pool: Array, n: int, seed_v: int) -> Array:
	var r = RandomNumberGenerator.new()
	r.seed = seed_v
	var idx = range(pool.size())
	for i in range(idx.size() - 1, 0, -1):
		var j = r.randi_range(0, i)
		var tmp = idx[i]; idx[i] = idx[j]; idx[j] = tmp
	var out = []
	for i in n: out.append({"id": pool[idx[i]].id, "prog": 0, "done": false})
	return out

func mission_def(id: String) -> Dictionary:
	for m in D.MISSIONS_DAILY + D.MISSIONS_WEEKLY:
		if m.id == id: return m
	return {}

## Add a finished run to the missions. Finished missions pay out at once; returns their definitions.
func track_run(stats: Dictionary, win: bool, was_daily: bool) -> Array:
	refresh_missions()
	var done = []
	for m in missions.daily + missions.weekly:
		var d = mission_def(m.id)
		if m.done or d.is_empty(): continue
		var v = _mission_stat(d.stat, stats, win, was_daily)
		m.prog = maxi(int(m.prog), v) if d.stat == "floor_max" else int(m.prog) + v
		if m.prog >= d.goal:
			m.prog = d.goal; m.done = true; stars += d.stars; done.append(d)
	save()
	return done

func _mission_stat(key: String, stats: Dictionary, win: bool, was_daily: bool) -> int:
	if key == "floor_max": return int(stats.get("floor", 1))
	if key == "wins": return 1 if win else 0
	if key == "daily": return 1 if was_daily else 0
	if key.begins_with("by:"): return int(stats.get("by", {}).get(key.substr(3), 0))
	if key.begins_with("combo:"): return 1 if int(stats.get("combo", 0)) >= int(key.substr(6)) else 0
	return int(stats.get(key, 0))

## Today's challenge: a seed for the floors and one twist.
func daily_info() -> Dictionary:
	var d = today()
	var s = hash(["chop-daily", d])
	return {"day": d, "seed": s, "mod": D.DAILY_MODS[posmod(s, D.DAILY_MODS.size())]}

func daily_score(stats: Dictionary, win: bool) -> int:
	return int(stats.kills) * 10 + int(stats.bosses) * 300 + (int(stats.get("floor", 1)) - 1) * 80 + int(stats.get("tips_earned", 0)) + (1500 if win else 0)

## Record a daily run: best score of the day, the play streak, and stars for the day's first run.
func finish_daily(stats: Dictionary, win: bool) -> Dictionary:
	var d = today()
	if int(daily.day) != d:
		daily.day = d; daily.best = 0; daily.runs = 0
	var bonus = 0
	if int(daily.runs) == 0:
		daily.streak = int(daily.streak) + 1 if int(daily.last) == d - 1 else 1
		daily.last = d
		bonus = 10 + 2 * mini(int(daily.streak), 7)
		stars += bonus
	daily.runs = int(daily.runs) + 1
	var score = daily_score(stats, win)
	var new_best = score > int(daily.best)
	if new_best: daily.best = score
	save()
	return {"score": score, "best": daily.best, "new_best": new_best, "bonus": bonus, "streak": daily.streak}

func daily_played_today() -> bool:
	return int(daily.day) == today() and int(daily.runs) > 0

## A story mission won at level lv opens the next chapter.
func finish_story(ch: String, lv: int) -> void:
	story[ch] = maxi(int(story.get(ch, 0)), lv + 1)
	save()

func is_unlocked(id: String) -> bool:
	return unlocked.get(id, false)

func lv(id: String) -> int:
	return int(up.get(id, 0))

func set_vibration(on: bool) -> void:
	vibration = on; Haptic.on = on; save()

## End-of-run reward: stars for tips, bosses, veggies and winning.
func settle(stats: Dictionary, win: bool) -> Dictionary:
	var parts = [["Tips earned", int(stats.get("tips_earned", 0) / 4)], ["Bosses", stats.bosses * 8], ["Veggies", int(stats.kills / D.KILLS_PER_STAR)], ["Victory", 40 if win else 0]]
	for p in parts: p[1] = int(p[1] * D.RUN_STARS)
	var fresh = 0
	for k in stats.get("by", {}):
		if not guide.has(k): fresh += GUIDE_STARS * (3 if k.begins_with("boss:") else 1)
		guide[k] = int(guide.get(k, 0)) + int(stats.by[k])
	if fresh > 0: parts.append(["Veggie Guide", fresh])
	var earned = 0
	for p in parts: earned += p[1]
	var sp = int(stats.get("spice", 0))
	if sp > 0 and earned > 0:
		parts.append(["Spice %d" % sp, int(earned * D.SPICE_STARS * sp)]); earned += parts[-1][1]
	if stats.get("snack", "") == "tip" and earned > 0: parts.append(["Golden Tip", earned]); earned *= 2
	var spice_up = 0
	if win and mini(sp + 1, D.SPICE.size()) > spice_max:   # a win at your top level opens the next one
		spice_max = mini(sp + 1, D.SPICE.size()); spice_up = spice_max
	stars += earned
	total_kills += stats.kills
	best.floor = max(best.floor, stats.get("floor", 1))
	best["combo"] = max(int(best.get("combo", 0)), int(stats.get("combo", 0)))
	var record = win and best.fastest > 0 and stats.time < best.fastest   # the win screen cheers a new fastest win
	if win:
		best.wins += 1
		best.fastest = stats.time if best.fastest == 0 else min(best.fastest, stats.time)
	save()
	return {"earned": earned, "parts": parts, "spice_up": spice_up, "record": record, "wins": int(best.wins)}

## Overtime over after `waves` cleared: stars for each, and the best kept (apart for one started from the title).
func finish_overtime(waves: int, fresh := false) -> Dictionary:
	var key = "overtime_fresh" if fresh else "overtime"
	var old = int(best.get(key, 0))
	best[key] = maxi(old, waves)
	var earned = waves * D.OVERTIME_STARS
	stars += earned
	save()
	return {"waves": waves, "earned": earned, "best": int(best[key]), "new_best": waves > old, "fresh": fresh}

## Trophies newly earned by this run's stats (paid and saved at once), at most `limit` of them.
## counted: the run's kills are already in total_kills (after settle).
func check_achievements(stats: Dictionary, win: bool, counted = false, limit = 99) -> Array:
	var got = []
	for a in D.ACHIEVEMENTS:
		if got.size() >= limit: break
		if achs.has(a.id) or ach_value(a.stat, stats, win, counted) < a.goal: continue
		achs[a.id] = true; stars += a.stars; got.append(a)
	if got.size(): save()
	return got

func ach_value(stat: String, stats: Dictionary, win: bool, counted = true) -> int:
	match stat:
		"wins": return 1 if win else 0
		"fast_win": return 1 if win and float(stats.get("time", 9999.0)) < 900.0 else 0
		"spice_win": return int(stats.get("spice", 0)) if win else 0
		"total_kills": return total_kills + (0 if counted else int(stats.get("kills", 0)))
		"codex": return codex.size()
		"pets": return pets_owned.size()
		"streak": return int(daily.streak)
	if stat.begins_with("by:"): return int(stats.get("by", {}).get(stat.substr(3), 0))
	return int(stats.get(stat, 0))

## The outfit this chef wears ("classic" unless an owned one was picked for it).
func outfit_for(ch: String) -> String:
	var o: String = outfit.get(ch, "classic")
	return o if D.OUTFITS.has(o) and outfits_owned.get(o, false) else "classic"

## Wardrobe: put an owned outfit on this chef, or buy it with stars first (owned outfits fit every chef).
## False when stars are short.
func pick_outfit(ch: String, id: String) -> bool:
	if not D.OUTFITS.has(id): return false
	if not outfits_owned.get(id, false):
		if stars < D.OUTFITS[id].cost: return false
		stars -= D.OUTFITS[id].cost; outfits_owned[id] = true
	outfit[ch] = id; save()
	return true

## The legendary skin this chef wears ("" for its own look).
func skin_for(ch: String) -> String:
	var s: String = str(skin.get(ch, ""))
	return s if D.SKINS.has(s) and D.SKINS[s].chef == ch and skins_owned.get(s, false) else ""

## Seconds left on the Starter Pack offer (0: not started, over, or bought). The first call after the first run
## starts the 48 hours.
func starter_left() -> float:
	if bought.get("starter_pack", false) or runs < 1: return 0.0
	var now: float = Time.get_unix_time_from_system()
	if starter_until <= 0: starter_until = now + D.STARTER_HOURS * 3600.0; save()
	return maxf(0.0, starter_until - now)

## Wardrobe: wear a skin on its chef ("" goes back to the chef's own look). One not owned takes a Skin Ticket
## (skins aren't sold for stars: they come from the Golden Cloche). False with no ticket, or another chef's skin.
func pick_skin(ch: String, id: String) -> bool:
	if id != "":
		if not D.SKINS.has(id) or D.SKINS[id].chef != ch: return false
		if not skins_owned.get(id, false):
			if skin_tickets <= 0: return false
			skin_tickets -= 1; skins_owned[id] = true
	skin[ch] = id; save()
	return true

## Pets screen: choose an owned pet, or buy it with stars (then it's chosen). False when stars are short.
func pick_pet(id: String) -> bool:
	if not pets_owned.get(id, false):
		if stars < D.PETS[id].cost: return false
		stars -= D.PETS[id].cost; pets_owned[id] = true
	pet = id; save()
	return true

func buy_upgrade(id: String) -> bool:
	for u in D.UPGRADES:
		if u.id != id: continue
		var l = lv(id)
		if l >= u.costs.size() or stars < u.costs[l]: return false
		stars -= u.costs[l]; up[id] = l + 1; save()
		return true
	return false

func unlock_with_stars(id: String) -> bool:
	var u = D.UNLOCKS.get(id)
	if u == null or stars < u.cost: return false
	stars -= u.cost; unlocked[id] = true; save()
	return true

# ------------------------------------------------------------------ the Golden Cloche (D.CLOCHE)
## n pulls (1 or 10). paid false: the free or ad pull (no stars taken). Returns the prizes, each
## {"id", "tier", "name", "key" (skin, pet, decor or snack id; "" for a card or stars), "n", "stars" (paid instead)},
## or [] when stars are short. Saved at once.
func cloche_pull(n: int, paid := true) -> Array:
	var cost: int = D.CLOCHE_TEN if n == 10 else D.CLOCHE_COST * n
	if paid:
		if stars < cost: return []
		stars -= cost
	var got = []
	for i in n:
		got.append(_cloche_give(_cloche_roll(n == 10 and i == n - 1 and got.all(func(g): return g.tier < 3))))
	save()
	return got

## One entry of D.CLOCHE by its weight; pity makes it the skin, epic_up keeps to Epic or better (a 10-pull's last).
func _cloche_roll(epic_up: bool) -> Dictionary:
	cloche_pity += 1
	var pool = D.CLOCHE.filter(func(e): return e.tier >= 3) if epic_up else D.CLOCHE
	if cloche_pity >= D.CLOCHE_PITY: pool = [D.CLOCHE[0]]
	var total = 0.0
	for e in pool: total += e.w
	var r = randf() * total
	for e in pool:
		r -= e.w
		if r <= 0: return e
	return pool[-1]

func _cloche_give(e: Dictionary) -> Dictionary:
	var g = {"id": e.id, "tier": e.tier, "name": e.name, "key": "", "n": 1, "stars": 0}
	var left = []   # what's still to own of this kind
	match e.id:
		"skin":
			cloche_pity = 0
			left = D.SKINS.keys().filter(func(k): return not skins_owned.get(k, false))
		"pet": left = D.PETS.keys().filter(func(k): return not pets_owned.get(k, false))
		"decor": left = D.GOLD_DECOR.keys().filter(func(k): return not resto.decor.has(k))
		"card": design_cards += 1; return g
		_:
			g.key = D.SNACKS.keys().pick_random(); g.n = 3 if e.id == "snack3" else 1
			snacks[g.key] = int(snacks.get(g.key, 0)) + g.n
			if snack == "": snack = g.key   # the first snacks pack themselves
			return g
	if left.is_empty():
		g.stars = int(e.dup); stars += g.stars; return g
	g.key = left.pick_random()
	match e.id:
		"skin": skins_owned[g.key] = true
		"pet": pets_owned[g.key] = true
		"decor": resto.decor[g.key] = true
	return g

func cloche_free_ready() -> bool:
	return cloche_free_day != today()

## Seconds until the next ad pull (0: ready now).
func cloche_ad_wait() -> int:
	return maxi(0, int(cloche_ad_at + D.CLOCHE_AD_HOURS * 3600.0 - Time.get_unix_time_from_system()))

## Pack a snack for the next run, or unpack it ("" or the packed one).
func pack_snack(id: String) -> void:
	snack = "" if id == snack or int(snacks.get(id, 0)) <= 0 else id
	save()

## A run starts: eat the packed snack (it stays packed while any are left). "" if none.
func eat_snack() -> String:
	var s = snack
	if s == "" or int(snacks.get(s, 0)) <= 0: snack = ""; return ""
	snacks[s] = int(snacks[s]) - 1
	if snacks[s] <= 0: snacks.erase(s); snack = ""
	save()
	return s

# ------------------------------------------------------------------ the Monthly Card (D.STORE monthly_card)
func card_on() -> bool:
	return Time.get_unix_time_from_system() < card_until

## Whole days the card still runs (0: off).
func card_days_left() -> int:
	return maxi(0, ceili((card_until - Time.get_unix_time_from_system()) / 86400.0))

## Bought: days more, from now or from when the running card ends.
func card_add(days: int) -> void:
	card_until = maxf(Time.get_unix_time_from_system(), card_until) + days * 86400.0

## Today's stars from the card, once a day while it runs (0 if none or taken). Saved.
func card_claim() -> int:
	if not card_on() or card_day == today(): return 0
	card_day = today(); stars += D.CARD_STARS; save()
	return D.CARD_STARS

# ------------------------------------------------------------------ the login calendar (D.LOGIN) and the lobby's red dot
func login_ready() -> bool:
	return login_last != today() and runs >= 1

## Today's calendar gift, given and saved: {day, stars | snack + n | pull}.
func login_claim() -> Dictionary:
	if not login_ready(): return {}
	var g: Dictionary = give(D.LOGIN[login_day]); g.day = login_day
	login_last = today(); login_day = (login_day + 1) % D.LOGIN.size(); save()
	return g

## Pays a gift ({"stars"|"pull"|"card"|"snack": n} or {"skin": true}, the Pass's skin) without saving; returns it as
## given: a snack's kind in "snack" and its count in "n", a skin's id in "skin", or "ticket" when that skin was owned.
func give(gift: Dictionary) -> Dictionary:
	var g = gift.duplicate()
	stars += int(g.get("stars", 0)); bonus_pulls += int(g.get("pull", 0)); design_cards += int(g.get("card", 0))
	if g.has("snack"):
		g.n = g.snack; g.snack = D.SNACKS.keys().pick_random()
		snacks[g.snack] = int(snacks.get(g.snack, 0)) + g.n
		if snack == "": snack = g.snack
	if g.has("skin"):
		g.skin = D.pass_skin(int(chef_pass.season))
		if skins_owned.get(g.skin, false): g.erase("skin"); g.ticket = 1; skin_tickets += 1
		else: skins_owned[g.skin] = true
	return g

# ------------------------------------------------------------------ the Chef's Pass (D.PASS_*)
func pass_season() -> int:
	return today() / D.PASS_DAYS

func pass_days_left() -> int:
	return (pass_season() + 1) * D.PASS_DAYS - today()

## A new season starts the Pass over (gold too: it's bought per season).
func pass_sync() -> void:
	if int(chef_pass.season) != pass_season(): chef_pass = {"season": pass_season(), "xp": 0, "gold": false}

func pass_tier() -> int:
	pass_sync()
	return mini(D.PASS_TIERS, int(chef_pass.xp) / D.PASS_XP)

func pass_gold() -> bool:
	pass_sync()
	return bool(chef_pass.gold)

## A run's stars as Pass XP: every tier it reaches pays its gifts at once. Returns {"tier", "xp", "gifts": [[gold, tier, gift]]}.
func pass_add(xp: int) -> Dictionary:
	var t0 = pass_tier()
	chef_pass.xp = int(chef_pass.xp) + maxi(0, xp)
	var gifts = []
	for t in range(t0 + 1, pass_tier() + 1):
		gifts.append([false, t, give(D.pass_gift(false, t))])
		if chef_pass.gold: gifts.append([true, t, give(D.pass_gift(true, t))])
	save()
	return {"tier": pass_tier(), "xp": xp, "gifts": gifts}

## The gold track bought (Billing.grant): the gold gifts of tiers already reached come now.
func pass_buy() -> Array:
	if pass_gold(): return []
	chef_pass.gold = true
	var gifts = []
	for t in range(1, pass_tier() + 1): gifts.append([true, t, give(D.pass_gift(true, t))])
	save()
	return gifts

## A Golden Cloche pull costs nothing right now (the lobby puts a red dot on it).
func cloche_pull_ready() -> bool:
	return cloche_free_ready() or bonus_pulls > 0 or (card_on() and cloche_card_day != today()) or (cloche_ad_wait() == 0 and Ads.can_show())
