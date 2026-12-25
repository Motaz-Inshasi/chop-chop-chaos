class_name Game
extends Node2D
## The kitchen (port of src/game.js): rooms, chefs, weapons, pickups, shop, power-ups, items, dishes and floors.
## Veggie behaviour lives in ai.gd, bosses in bosses.gd, ultimates in ults.gd, floor hazards in hazards.gd.
## Solo and co-op host simulate; a co-op guest only mirrors the host's snapshots (see apply_snapshot).

signal ended(win: bool)
signal recipes_offered(ids: Array)
signal stove_opened
signal perks_offered(ids: Array)
signal mods_offered(pid: int, wk: String, ids: Array)   # a weapon levelled up: its chef picks one of three attachments
signal station_opened(id: String)   # the lobby: a station's screen
signal lobby_left                   # the lobby: pulled into the cursed fridge
signal chef_met(id: String)         # the lobby: walked up to another chef
signal info_card(id: String)        # something met for the first time: its card (main._on_info)
signal ad_offer                     # out of hearts: offer an ad to get back up (main shows the choice; ad_revive / ad_declined)

const T = D.TILE

class Player:
	var pid = 0
	var ch = "gusto"
	var pos = Vector2()
	var vel = Vector2()
	var r = 13.0
	var hp = 6
	var max_hp = 6
	var speed = 230.0
	var ink_t = 0.0   # standing in octopus ink (Hazards keeps it topped up): moves slower
	var dmg_mul = 1.0
	var rate_mul = 1.0
	var multishot = 0
	var pierce = 0
	var bullet_scale = 1.0
	var aim = 0.0
	var facing = 1
	var moving = false
	var walk_t = 0.0
	var blink_t = 3.0
	var dash_cd = 0.0
	var dash_cd_max = 0.8
	var dash_t = 0.0
	var dash_dir = Vector2.RIGHT
	var dash_hit = {}
	var iframes = 0.0
	var recoil = 0.0
	var muzzle_t = 0.0
	var weapons = ["ketchup"]
	var wi = 0
	var fire_cd = 0.0
	var cds = {}         # weapon -> game time its cooldown ends, kept while another weapon is in hand (game._switch)
	var melee_cd = 0.0
	var dead = false
	var ko_t = 0.0
	var revive_t = 0.0
	var enter_t = 0.0
	var warp = 0          # host bumps it whenever it places this chef itself (rooms, ults); older guest reports are ignored
	var remote_t = 0.0    # host: the guest's phone reported this chef's position lately, so the host only coasts it
	var enter_dir = Vector2.ZERO
	var act = null
	var pw = {}
	var shield_hits = 0
	var belt = []
	var buffs = []
	var ult = 0.3
	var ult_t = 0.0
	var ult_dur = 0.0
	var ult_kind = ""
	var ult_seq = null
	var pan_done = false
	var beam_t = 0.0     # microwave ray: >0 while it is on
	var beam_len = 0.0
	var charge = 0.0     # charge weapons (pressure cooker, kebab): seconds held
	var spin = 0.0       # spin-up weapons (minigun, grinder): 0 slow .. 1 full speed
	var heat = 0.0       # overheat weapons (espresso): 0 cold .. 1 jams
	var jam_t = 0.0      # overheated: seconds until it fires again
	var fire_was = false # fire was held last frame (letting go pops jelly beans)
	var swing_n = 0      # Santoku: slashes in the current string (every combo.n-th is the finisher)
	var swing_last = -9.0
	var marks = []       # Kitchen Katana: uids of the veggies marked while it's held (-1 = the boss; one can repeat)
	var mark_t = 0.0
	var duo_n = 0        # shots fired: Salt & Pepper Duo (every second one is pepper), Pantry Cannon (which ingredient is next)
	var dough = 0        # Sourdough Starter: veggies it finished this floor
	var wind = 0.0       # Egg Beater Dynamo: 0..1, wound up by moving since the last shot
	var juice = 0        # Blood Orange Juicer: veggies it chopped toward the next half heart
	var held_shots = 0   # Pot Lid: veggie shots caught, thrown back on the next bash
	var ammo = 0         # Spice Rack Revolver: shots left (0 with no reload running: a full cylinder on the next shot)
	var reload_t = 0.0
	var reload_try = false
	var hot = false      # a perfect reload: the next shot is a sure crit
	var pet = ""         # D.PETS id of the pet following this chef
	var wlv = {}         # weapon key -> upgrade level, 0..D.WEAPON_MAX_LV
	var mods = {}        # weapon key -> the attachments (D.MODS) fitted on it, one per level
	var pairs = []       # the weapon pairings (D.PAIRS) held now: [[id, weapon a, weapon b], ...] (game.pairs)
	var pair_key = ""    # the weapons and attachments `pairs` was worked out for
	var outfit = ""      # D.OUTFITS id this chef wears (looks only)
	var skin = ""        # D.SKINS id: a legendary skin redraws the chef and restyles its ult (looks only)
	var mitt = false      # Oven Mitts perk: blocks the first hit of a fight
	var second_used = false   # Second Chance perk spent
	var phoenix_used = false   # Phoenix Pepper's rebirth spent (once a run)
	var heart_used = false     # the Store's Phoenix Heart spent (once a run)
	var ad_used = false        # got back up after an ad (once a run)
	var stonks = 0.0     # Stonks Soup Ladle: extra damage its kills bought (a hit halves it)
	var aura = 0         # Aura Farmer Grinder: aura its kills farmed, toward the MAX AURA blast
	var lag_t = 0.0      # Lag Spike Bagel: when the current lag window lets its shots go
	var hunger = 8.0     # Ravenous Meat Hook: seconds till it bites (a kill fills it)
	var spoil_hp = 0     # Spoiled Milk Sprayer: health can't climb past this
	var tantrum_cd = 15.0   # Possessed Peeler: till its next TANTRUM...
	var tantrum_t = 0.0     # ...one going on (warning, then the peels)
	var tantrum_hit = false
	var fire_forced = false # the Peeler held fire down by itself
	var curse_said = -9.0
	var fuse_i = 0       # Fusion Cuisine Wok: the next element
	var ohio_rule = []   # Only In Ohio Okra: this room's law (evolved: two)...
	var ohio_room = null # ...and the room it was made for
	var gains = 0.0      # Protein Shaker: toward SWOLE...
	var swole_t = 0.0    # ...and SWOLE (bigger, untouchable, punching)
	var soup_t = 0.0     # time stood in Golden Ladle soup toward the next half heart
	var crepe_n = 0      # Crepe Shuriken: throws caught in a row (faster each; the 3rd brings a giant crepe)
	var crepe_last = -9.0
	var evo = {}         # Mythic evolution: mythic -> its bar, 0..1 (game.evo_add)
	var evolved = {}     # ...mythics evolved this run (for good)
	var fin_spent = false   # this boss fight's finisher is used (reset when a boss turns up)
	var pages = {}       # Chaos Cookbook: pages fired this run (each new one charges it)
	var hurt_log = []    # Tomorrow's Special: [time, damage] of recent hits (its REWIND gives them back)
	var shot_log = []    # ...times of recent shots (REWIND fires them again)
	var block_t = 0.0    # ...seconds until a ghost catches another shot
	var heat_n = 0       # Dragon Chili Breath: flames since its last dragon fireball
	var meteor_n = 0     # Chili Meteor Shower: calls so far (every 4th brings a giant meteor)
	var rainbow = []     # Rainbow Sprinkle Storm: the sprinkle colours landed since the last burst
	var sprinkle_i = 0   # ...and the colour of its next shot: they go round in order
	var stars = 0        # Michelin Star Wand: stars earned (0..3); a hit costs one
	var star_hits = 0    # ...hits toward the next star
	var hist = []        # Yesterday's Special: [time, pos, aim, facing, moving, dashing, walk_t] a frame, the last few seconds
	var ghosts = []      # ...a Player per ghost, holding what the chef did `delay` ago (dead = nothing to replay yet)
	var ghost_hit = {}   # ...veggie -> game time a ghost last bonked it
	var beat_n = 0       # Pots & Pans Drum Kit: taps on the beat in a row (a CRASH at beat.n)
	var beat_tap = false # ...the shot being fired is a fresh tap, judged against the beat
	var beat_i = -1      # ...the last beat the metronome ticked
	var shot_t = -9.0    # ...game time of its last shot (taps can't come faster than beat.gap)
	var energy = D.ENERGY_MAX
	var max_energy = D.ENERGY_MAX
	var target = Vector2()     # guest: where the host says this chef is
	# controls: move, aim (float or null), auto (aim at nearest), fire (held); one-shots: dash, swap, use, ult, item, wi
	var inp = {"move": Vector2.ZERO, "aim": null, "auto": false, "fire": false, "dash": false, "swap": false, "use": false, "ult": false, "fin": false, "item": -1, "wi": -1}

class Enemy:
	var uid = 0
	var kind: String:   # whose moves it borrows: an old veggie, or itself (D.VEG_AS)
		get: return D.kind(type)
	var num_acc = 0.0   # damage not shown yet: numbers pop at most every NUM_GAP s per veggie, adding up the hits between
	var num_t = -9.0
	var type = ""
	var pos = Vector2()
	var r = 15.0
	var base_r = 15.0
	var hp = 3.0
	var max_hp = 3.0
	var speed = 75.0
	var state = "spawn"
	var st = 0.7
	var t = 0.0
	var flash = -1.0   # counts down past 0 (damage_enemy flashes once it is under -0.2); start ready to flash
	var kb = Vector2()
	var cd = 1.5
	var look = Vector2(0, 1)
	var wob = 0.0
	var dir = 0.0
	var aim_a = 0.0
	var dodge_t = 0.0   # sidestepping a shot (game._try_dodge)
	var dodge_cd = 1.0
	var dodge_v = Vector2()
	var dead = false
	var elite = false
	var etrait = ""      # an elite's trait (D.ELITE_TRAITS key)
	var shield = 0       # Shielded: hits its bubble still soaks
	var trait_t = 0.0    # Swift: time to its next lunge
	var rage = false     # Enraged: under half health
	var hit_t = 0.0
	var pop_t = 0.0
	var slow_t = 0.0
	var burn_t = 0.0
	var burn_dps = 0.0
	var burn_tick = 0.0
	var cleave_cd = 0.0
	var stun_t = 0.0     # dizzy: no AI, no contact damage
	var calm_t = 0.0     # no biting yet (a mimic just revealed right next to the chef)
	var charm_t = 0.0    # fights other veggies
	var pup_n = 0        # Puppet Master Ladle: strings tied so far
	var strung = false   # ...cut loose to join a chef (its kill leaves no halves)
	var gum_t = 0.0      # stuck in a bubble that pops when this runs out
	var glaze_t = 0.0    # Coco's caramel: stuck (stun_t) and soft (D.GLAZE_DMG)
	var frost_t = 0.0    # Dr. Fizz's nitrogen: frozen solid (stun_t)
	var gum_dmg = 0.0
	var gum_owner = null
	var heat = 0.0       # microwave ray ramp
	var tame = false     # tutorial dummy: never moves or attacks
	var cut = Vector2.ZERO   # the last blow's direction: it's chopped in two along it (game._halves)
	var jelly = 0        # jelly beans stuck on, waiting to pop
	var jelly_dmg = 0.0
	var jelly_t = 0.0
	var jelly_owner = null
	var fling_t = 0.0    # Pizza Peel: flying, bowling over the veggies it crashes into
	var fling_v = Vector2()
	var fling_dmg = 0.0
	var fling_owner = null
	var fling_hit = {}
	var salt = 0         # Salt & Pepper Duo: salt grains waiting for the pepper
	var chill_n = 0      # Freezer Burn: hits toward freezing solid
	var hit_w = ""       # the weapon in the hand of whoever hit it last
	var hit_by = null    # ...and that chef (a Puppet Master Ladle kill joins them)
	var spore_t = 0.0    # Spore Puffer: infected
	var spore_dps = 0.0
	var spore_tick = 0.0
	var spore_n = 0
	var spore_owner = null
	var shred = 0.0      # Cheese Grater: extra damage taken while shred_t runs
	var shred_t = 0.0
	var link_t = 0.0     # Fondue Fountain: stuck in cheese, linked to the others (they share hits)
	var melt_t = 0.0     # Grilled Cheese Obama Sandwich: coated in melted cheese (slowed), waiting to pop
	var gold = false     # Golden Veggie challenge: it only runs
	var timer_t = 0.0    # Kitchen Timer: rings when this runs out, dealing timer_dmg (every hit since it went on) again
	var timer_dmg = 0.0
	var timer_owner = null
	var air_t = 0.0      # Pancake Flipper: up in the air (stunned, takes more damage)
	var fear_t = 0.0     # Stinky Cheese Bomb: running from the stink (no fighting)
	var bonk_t = 0.0     # Bonk Baguette: squashed flat for a moment (drawn)
	var cry_t = 0.0      # Emotional Damage Onion: crying (stings, slowed)
	var cry_dps = 0.0
	var cry_tick = 0.0
	var cry_owner = null
	var rizz_n = 0       # Rizz Ricotta: hearts taken toward a crush
	var rizz_t = 0.0     # ...the room's crush: stands glowing while the others crowd round, then REJECTED blows up
	var rizz_dmg = 0.0
	var rizz_owner = null
	var spoil_t = 0.0    # Spoiled Milk Sprayer: rotting (stings, and jumps to the next veggie)
	var spoil_dps = 0.0
	var spoil_tick = 0.0
	var spoil_jump = 0.0
	var spoil_owner = null
	var port_cd = 0.0    # Portal Waffles: just came through a portal
	var home = Vector2()   # a Kraken tentacle's root (it never moves off it)
	var fear_from = Vector2()
	var boil_n = 0       # Reduction Sauce: hits toward boiling down
	var shrink_t = 0.0   # ...boiled down: small, slow, and squashed by a chef stepping on it
	var target = Vector2()

class Bullet:
	var pos = Vector2()
	var vel = Vector2()
	var r = 6.0
	var r0 = 6.0
	var dmg = 1.0
	var dmg_mul = 1.0
	var luck = 1.0           # chance-based extras roll at this share: extra projectiles split the shot's luck, not double it
	var life = 1.0
	var kind = "blob"
	var key = "ketchup"
	var col = Color.WHITE
	var skin = ""            # fired from a legendary skin's own starting weapon: glows and trails its signature
	var w = {}
	var pierce = 0
	var bounce = 0
	var hits = {}
	var rot = 0.0
	var spin = 0.0
	var age = 0.0
	var ret = false
	var tick_t = 0.0
	var eaten = 0     # Bottomless Blender: veggie shots swallowed, sprayed back when it bursts
	var split = 0
	var owner = null
	var ang = 0.0   # orbiting shots: current angle around the chef
	var banked = false   # bounced off a wall at least once (Mei's story mission)
	var pup = false   # a puppet's shot (its kills charge the Puppet Master Ladle's evolution)
	var mate = null   # String Cheese Bolas: the other ball on the string
	var cut = null    # ...and, on the lead ball only, the veggies the string already cut
	var lag_until = 0.0   # Lag Spike Bagel: hangs in the air until then
	var stuck = []        # Snowball Dough: the colours of the veggies rolled up in it
	var gate = false      # Portal Waffles: this shot opens a portal where it stops
	var ported = false    # ...already came through a portal (once only)

var rng = RandomNumberGenerator.new()
var guest = false
var rooms: Array = []
var fi = 0         # kitchen slot 0-4: how far into the run, so how hard
var areas = D.FIRST_AREAS.duplicate()   # the area each kitchen got this run (D.SLOT_AREAS): its theme, veggie pool and boss
var same_areas = false   # tests: always the old five kitchens in order (fi 0-4)

func area() -> int:
	return areas[mini(fi, areas.size() - 1)]
var hard_veg = true   # veggies dodge shots and take D.VEG_HP_MUL; tests turn it off (main) unless they test it
var floor_n = 0    # floor inside the kitchen: 0-3 normal, 4 is the boss floor
var theme: Dictionary = D.THEMES[0]
var room: World.Room
var players: Array = []
var me: Player
var enemies: Array = []
var pbul: Array = []
var ebul: Array = []
var boss = null
var boss_melt_t = 0.0   # Grilled Cheese Obama Sandwich: the boss is coated too (counts as one veggie for the pop)
var parts: Array = []
var texts: Array = []
var turrets: Array = []
var strikes: Array = []    # chili meteors on their way down
var fin_drops: Array = []  # a finisher's things falling on the boss (_fin_drop)
var fin_fx: Array = []     # a finisher's big pictures (mirrors, strings, a giant book...): entity_view._draw_fin_fx
var tex_team = false   # a Tex in the team: burning veggies take 25% more damage (Smokehouse)
var pets: Array = []       # Pets.make dictionaries, one per chef that brought one
var combo = 0              # veggies chopped in a chain (D.COMBO_TIME between kills); shared by the team
var combo_t = 0.0
var mortars: Array = []
var hazards: Array = []
var ramp = {}
const NUM_GAP = 0.25   # damage numbers: at most one per veggie this often   # Sashimi Knife Volley: target (or "boss") -> [extra damage, game time of the last hit]
var icicles: Array = []
var vents: Array = []
var hazard_t = 2.0
var stats = {"kills": 0, "coins": 0, "tips_earned": 0, "time": 0.0, "bosses": 0, "floor": 1, "dashes": 0, "ults": 0, "potions": 0, "buys": 0, "by": {}}
var mod = ""        # today's daily-challenge twist ("" in a normal run)
var spice = 0       # Spice level of this run (see D.SPICE); set before new_run, kept in stats
var floor_rng = 0   # rng state this floor was built from, so a saved run can rebuild it
var autosave = false   # only a real solo run saves (never the title screen's background kitchen)
var tut_step = -1     # first-run tutorial: index into TUT, -1 when off
var tut_t = 0.0
var tut_n = 0.0      # progress inside the step (distance walked, dashes/ults when it began)
var story = {}       # this run's story mission {ch, lv, key, need, n} (D.STORIES); {} in a normal run
var story_src = ""   # the shot landing right now ("bank" once it bounced), for story missions
const TUT = ["move", "shoot", "dash", "weapon", "ult", "go"]
const RUN_FIELDS = ["evo", "evolved", "pages", "hp", "max_hp", "speed", "dmg_mul", "rate_mul", "multishot", "pierce", "bullet_scale", "dash_cd_max", "weapons", "wi", "belt", "buffs", "ult", "energy", "max_energy", "pet", "wlv", "mods", "outfit", "skin", "second_used", "phoenix_used", "heart_used", "ad_used", "stonks", "aura"]   # the chef's kit a saved run keeps
var daily_seed = 0   # daily runs reseed every floor from this, so everyone gets the same floors
var t = 0.0
var hitstop = 0.0
var shake = 0.0
var hurt_flash = 0.0
var white_flash = 0.0
var toast = null
var floor_hit = false   # someone got hurt on this floor (no Clean Plate)
var _ach_t = 0.0
var trans = null
var banner = null
var _linking = false   # Fondue links: a shared hit doesn't share again
var rare_seen = {}   # legendary and mythic weapons already revealed this run: each gets its big moment once
var cine = null
var state = "play"           # play | pause | recipe | perk | cook | info | over | win
var cards = false            # first-time cards on (main: solo runs only, never the title, lobby or tests)
var arena = {}               # the Test Kitchen's endless waves (start_arena), or Overtime's (start_overtime, "overtime" set); empty in every other run
var opened = 99              # runs a new player started before this one (D.OPEN_AT); main sets it before new_run, 99 = all open
var flow_t = 0.0
var _uid = 0
var timers: Array = []
var recipe_opts: Array = []

var room_view: Node2D
var ent_view: Node2D
var glow_view: Node2D
var fx_view: Node2D
var cam: Camera2D
var demo_zoom = 1.0   # the --demo recording zooms in on the chef
var me_light: PointLight2D
var boss_light: PointLight2D
var flash_lights: Array = []
var grate_lights: Array = []
var occluders: Node2D
var modulate_node: CanvasModulate

func _ready() -> void:
	rng.randomize()
	modulate_node = CanvasModulate.new(); add_child(modulate_node)
	room_view = preload("res://scripts/room_view.gd").new(); room_view.game = self; add_child(room_view)
	occluders = Node2D.new(); add_child(occluders)
	glow_view = preload("res://scripts/glow_view.gd").new(); glow_view.game = self; add_child(glow_view)
	ent_view = preload("res://scripts/entity_view.gd").new(); ent_view.game = self; add_child(ent_view)
	fx_view = preload("res://scripts/fx_view.gd").new(); fx_view.game = self; add_child(fx_view)
	cam = Camera2D.new(); add_child(cam); cam.make_current()
	me_light = _light(Color(1.0, 0.93, 0.82), 0.3, 2.4, true)
	boss_light = _light(Color(0.6, 1.0, 0.5), 0.0, 3.0, false)
	for i in 6: flash_lights.append(_light(Color(1, 0.85, 0.5), 0.0, 1.4, false))
	for i in 10: grate_lights.append(_light(Color(1.0, 0.5, 0.2), 0.0, 0.9, false))

func _light(col: Color, energy: float, scl: float, shadows: bool) -> PointLight2D:
	var l = PointLight2D.new()
	l.texture = Art.light_tex; l.texture_scale = scl; l.color = col; l.energy = energy
	l.shadow_enabled = shadows
	if shadows: l.shadow_filter = PointLight2D.SHADOW_FILTER_PCF5; l.shadow_color = Color(0.05, 0.02, 0.08, 0.3); l.shadow_filter_smooth = 1.5
	add_child(l)
	return l

# ================================================================ run / floors / rooms
## chars: chef per player; ups: each player's kitchen upgrades (from their own phone).
## saved: a run from save_run to pick back up (then the chef's kit, stats and floor come from it).
func new_run(chars: Array, my_pid: int, is_guest = false, ups = [], daily = {}, saved = {}) -> void:
	Meta.run_found.clear()
	guest = is_guest
	players.clear()
	mod = daily.mod.id if daily.has("mod") else ""
	daily_seed = int(daily.get("seed", 0))
	cards = false; arena = {}
	fi = 0; floor_n = 0; story = {}
	if daily_seed != 0: rng.seed = daily_seed
	areas = [0, 1, 2, 3, 4] if same_areas else D.FIRST_AREAS.duplicate()   # a first run (the tutorial) gets the old kitchens; a daily's come from its seed
	if not same_areas and Meta.tutorial_done: areas = D.SLOT_AREAS.map(func(sl): return sl[rng.randi_range(0, sl.size() - 1)])
	stats = {"kills": 0, "coins": 0, "tips_earned": 0, "time": 0.0, "bosses": 0, "floor": 1, "dashes": 0, "ults": 0, "potions": 0, "buys": 0, "by": {}, "combo": 0, "spice": spice, "perks": {},
		"pacts": 0, "secrets": 0, "maxed": 0, "clean": 0, "coop": 1 if chars.size() > 1 else 0}
	var heads = []
	for i in chars.size():
		var p = _new_player(chars[i]); p.pid = i
		var u: Dictionary = ups[i] if i < ups.size() and ups[i] is Dictionary else {}
		if u.get("heart", 0): p.max_hp += 2; p.hp += 2
		if u.get("ult", 0): p.ult = maxf(p.ult, 0.7)
		if u.get("potion", 0) and p.belt.size() < D.BELT_MAX: p.belt.append("heal")
		p.pet = u.get("pet", "")   # each phone sends its own pet with its upgrades
		p.outfit = u.get("outfit", "")
		var sk = str(u.get("skin", ""))
		p.skin = sk if D.SKINS.get(sk, {}).get("chef", "") == p.ch else ""
		var cw = str(u.get("craft", ""))
		if D.WEAPONS.has(cw) and not p.weapons.has(cw): p.weapons.append(cw); p.wi = p.weapons.size() - 1   # built at the lobby's workbench
		stats.coins += 15 * int(u.get("tips", 0))
		match str(u.get("snack", "")):   # a Golden Cloche snack, eaten at the start (main._start_run)
			"stew": p.max_hp += 2; p.hp += 2
			"head": heads.append(p)   # its weapon lands at the chef's feet once the floor is built (a full kit can swap)
			"tip": stats.snack = "tip"   # Meta.settle doubles the stars
			"fork": stats.fork = true    # open_chest: the first chest's weapon is Epic or better
		if mod == "glass":
			p.max_hp = 2; p.hp = 2
		elif mod == "brawl": p.dmg_mul *= 1.5
		elif mod == "armory": p.weapons.append(roll_weapon(3))
		if spice >= 5:
			p.max_hp = maxi(2, p.max_hp - 2); p.hp = mini(p.hp, p.max_hp)
		players.append(p)
	if mod == "sale": stats.coins += 60
	me = players[clampi(my_pid, 0, players.size() - 1)]
	enemies.clear(); pbul.clear(); ebul.clear(); parts.clear(); texts.clear(); turrets.clear(); strikes.clear(); fin_drops.clear(); fin_fx.clear(); mortars.clear(); hazards.clear(); icicles.clear(); vents.clear()
	boss = null; cine = null; banner = null; trans = null; toast = null; timers.clear(); rare_seen.clear()
	hitstop = 0.0; shake = 0.0; hurt_flash = 0.0; white_flash = 0.0; t = 0.0
	_last_snap = 0; got_snap = false; _last_room = -1; tut_step = -1; combo = 0; combo_t = 0.0
	state = "play"
	if not saved.is_empty():
		opened = int(saved.get("opened", 99))
		stats = saved.stats
		areas = saved.get("areas", D.FIRST_AREAS)   # runs saved before the areas: the old kitchens
		spice = int(stats.get("spice", 0))
		for k in RUN_FIELDS: me.set(k, saved.get(k, me.get(k)))
		me.weapons = me.weapons.filter(func(w): return D.WEAPONS.has(w))   # an update may have renamed a weapon
		if me.weapons.is_empty(): me.weapons = [D.CHARS[me.ch].weapon]
		me.wi = clampi(me.wi, 0, me.weapons.size() - 1)
	pets.clear()
	for p in players:
		if D.PETS.has(p.pet): pets.append(Pets.make(p))
	tex_team = players.any(func(q): return q.ch == "tex")
	if guest: return
	start_floor(saved.get("fi", 0), saved.get("floor_n", 0), saved)
	for p in heads: room.pickups.append(_pickup("weapon", roll_weapon(2), p.pos + Vector2(0, 60), 260.0, Vector2.ZERO, 30.0))

## The Back Kitchen before a run: one room with a station for each menu, the workbench in the middle and the hatch
## down to floor 1. `at`: where the chef stands (back from a station's screen).
func start_lobby(ch: String, ups: Dictionary, at = null) -> void:
	new_run([ch], 0, false, [ups])
	var r = World.Room.new(); r.type = "lobby"; r.cleared = true
	World.build_room(r, rng)
	r.hatch = {"x": (D.CX + 0.5) * T, "y": 2.7 * T, "t": 1.0, "used": false}   # drawn as the cursed fridge
	for s in D.STATIONS:
		r.stations.append({"id": s[0], "x": (s[1] + 0.5) * T, "y": (s[2] + 1) * T - 6})
		for i in s[3]: r.tiles[s[2] * D.RW + s[1] - s[3] / 2 + i] = D.T_BLOCK
	for i in D.CHAR_ORDER.size():   # the other chefs hang about, each on its own spot
		var cid: String = D.CHAR_ORDER[i]
		if cid == ch: continue
		var n = _new_player(cid); n.pid = 100 + i
		n.pos = Vector2(D.LOBBY_SPOTS[i][0], D.LOBBY_SPOTS[i][1]) * T
		n.outfit = Meta.outfit_for(cid); n.skin = Meta.skin_for(cid)
		r.npcs.append(n)
	rooms = [r]; theme = D.THEMES[0]; banner = null
	enter_room(r, "")
	me.pos = at if at != null else Vector2((D.CX + 0.5) * T, 4.3 * T)   # under the hatch, so it and the workbench are in view
	Pets.regroup(self)
	Snd.play("menu"); snap_camera()

## The Test Kitchen (menu.show_test): one closed room, the chosen chef, weapons and perks, and veggies that keep coming:
## 3 waves from a kitchen's crowd (elites among them), then that kitchen's boss, kitchen after kitchen, round and round.
## Nothing here counts: no stars, trophies, codex or Veggie Guide pages, and the saved run is left alone.
func start_arena(ch: String, kit: Array, perks: Dictionary, god: bool, energy: bool, skin = "", outfit = "classic") -> void:
	new_run([ch], 0, false, [{"pet": Meta.pet, "outfit": outfit, "skin": skin}])   # any look, owned or not
	arena = {"wave": 0, "t": 1.0, "god": god, "energy": energy}
	var r = World.Room.new(); r.type = "arena"; r.cleared = true; r.locked = true   # no doors: nobody leaves
	World.build_room(r, rng)
	rooms = [r]; theme = D.THEMES[0]; banner = null
	if not kit.is_empty(): me.weapons = kit.duplicate(); me.wi = 0
	for id in perks:
		for i in int(perks[id]): take_perk(id)
	enter_room(r, "")
	me.pos = Vector2((D.CX + 0.5) * T, (D.CY + 2.5) * T)
	Pets.regroup(self); snap_camera()
	skin_entrance(me)

## Overtime (offered on a won run's end screen): the same chef, weapons and perks, healed, in one closed room; waves
## at the last kitchen's strength that grow tougher (ot_mul) until the first fall. The win is already settled; "done"
## (waves cleared) is the score. From the title (fresh, a new chef's kit) the waves climb a kitchen after each boss
## first ("ramp" waves), and the kit grows as in a run (_ot_loot).
func start_overtime(fresh := false) -> void:
	arena = {"wave": 0, "done": 0, "t": 2.0, "god": false, "energy": false, "overtime": true}
	if fresh: arena.ramp = 4 * (D.SLOT_AREAS.size() - 1)
	var r = World.Room.new(); r.type = "arena"; r.cleared = true; r.locked = true
	World.build_room(r, rng)
	rooms = [r]; boss = null; state = "play"
	banner = {"title": "OVERTIME!", "sub": "How long can you last?", "t": 0.0, "dur": 2.0, "col": Color("#c06bff")}
	enter_room(r, "")
	me.hp = me.max_hp; me.spoil_hp = me.hp; me.iframes = 2.0
	me.pos = Vector2((D.CX + 0.5) * T, (D.CY + 2.5) * T)
	Pets.regroup(self); snap_camera()
	sfx("legendary")

## Overtime's veggies and bosses: tougher with every wave cleared.
func ot_mul() -> float:
	return 1.0 + D.OVERTIME_HP * maxi(0, int(arena.done) - int(arena.get("ramp", 0))) if arena.has("overtime") else 1.0

## A fresh Overtime's first bosses are lighter (D.OVERTIME_BOSS).
func ot_boss() -> float:
	var i: int = int(arena.get("wave", 0)) / 4 - 1
	return D.OVERTIME_BOSS[i] if arena.has("ramp") and i >= 0 and i < D.OVERTIME_BOSS.size() else 1.0

## A fresh Overtime grows the kit the way a run does: a cleared wave leaves a room's chest (a boss, its own) and a heart,
## and every second one a perk pick, staying here. Without them average chefs all fell to the first boss.
func _ot_loot() -> void:
	arena.t = D.OVERTIME_REST
	room.pickups.append(_pickup("heart", "", Vector2((D.CX + 1.5) * T, (D.CY + 0.5) * T), 200.0))
	if arena.wave % 4 != 0:
		room.chest = {"x": (D.CX + 0.5) * T, "y": (D.CY + 0.5) * T + 14, "open": false, "t": 0.0, "tier": "room"}; sfx("pop")
	if arena.wave % 2 == 0:
		perk_stay = 1
		if not _offer_perks(): perk_stay = 0

func _arena_tick(dt: float) -> void:
	if arena.has("trial"):   # trying a skin on: its ult always ready, and the clock runs out
		for p in players:
			if p.ult_t <= 0 and p.ult_seq == null: p.ult = 1.0
		arena.trial -= dt
		if arena.trial <= 0 and state == "play":
			state = "over"; get_tree().create_timer(0.3).timeout.connect(_emit_end.bind(true))
			return
	if arena.energy:
		for p in players: p.energy = p.max_energy
	if boss or not enemies.is_empty(): return
	if arena.has("done"):   # Overtime: this wave is cleared
		if arena.has("ramp") and arena.wave > int(arena.done): _ot_loot()
		arena.done = arena.wave
	arena.t -= dt
	if arena.t > 0: return
	arena.wave += 1; arena.t = 1.2
	var n: int = arena.wave
	var a = (n - 1) / 4 % D.THEMES.size()   # waves 1-3 area 0's veggies, wave 4 its boss, waves 5-7 area 1's... all 15 areas
	fi = D.slot_of(a)
	if arena.has("ramp") and (n - 1) / 4 < D.SLOT_AREAS.size(): a = areas[(n - 1) / 4]   # fresh: a run's three kitchens first (always the Pantry second was a wall)
	if arena.has("overtime"): fi = mini((n - 1) / 4, D.SLOT_AREAS.size() - 1) if arena.has("ramp") else D.SLOT_AREAS.size() - 1   # the last kitchen's strength (fresh: climbing to it)
	areas[fi] = a; theme = D.THEMES[a]
	banner = {"title": "WAVE %d" % n, "sub": theme.name + ("  ·  BOSS" if n % 4 == 0 else ""), "t": 0.0, "dur": 1.4}
	if n % 4 == 0:
		Snd.play(boss_song()); Bosses.spawn(self)
		return
	if n % 4 == 1: Snd.play(theme.song)   # back from the boss music
	var pool: Array = D.FLOOR_POOL[area()]
	for i in 10:
		spawn_enemy(pool[rng.randi_range(0, pool.size() - 1)], World.random_floor_spot(room, me.pos, 220, rng), rng.randf() < 0.2)

func _new_player(cid: String) -> Player:
	var c: Dictionary = D.CHARS.get(cid, D.CHARS.gusto)
	var p = Player.new()
	p.ch = cid if D.CHARS.has(cid) else "gusto"
	p.hp = c.hp; p.max_hp = c.hp; p.speed = c.speed; p.dmg_mul = c.get("dmg_mul", 1.0)
	p.r = c.get("r", 13.0)
	p.dash_cd_max = c.get("dash_cd", 0.8); p.weapons = [c.weapon]; p.belt = c.get("belt", []).duplicate()
	return p

## The new areas' bosses borrow an old boss's music for now.
func boss_song() -> String:
	var bd: Dictionary = D.BOSS_DEF[area()]
	return bd.get("song", bd.kind)

func abs_floor() -> int:
	return fi * D.FLOORS_PER_KITCHEN + floor_n

func boss_floor() -> bool:
	return floor_n == D.FLOORS_PER_KITCHEN - 1

func start_floor(f: int, n = 0, saved = {}) -> void:
	fi = f; floor_n = n; theme = D.THEMES[area()]; stats.floor = abs_floor() + 1; floor_hit = false
	if daily_seed != 0: rng.seed = hash([daily_seed, f, n])
	elif saved.has("rng"): rng.state = saved.rng
	floor_rng = rng.state
	rooms = World.make_floor(f, rng, boss_floor(), opened)
	for r in rooms:
		for pr in r.props:
			if opened >= D.OPEN_AT.gas and rng.randf() < D.GAS_CHANCE: pr.kind = "gas"; pr.hp = 1.0
		if r.type == "treasure": r.chest = {"x": (D.CX + 0.5) * T, "y": (D.CY + 0.5) * T + 14, "open": false, "t": 0.0, "tier": "treasure"}
		if r.type == "shop":
			r.shop = make_shop_stock(f)
		if r.type == "challenge":
			var ck = D.CHALLENGES.keys()
			r.challenge = {"x": (D.CX + 0.5) * T, "y": (D.CY + 0.5) * T + 10, "kind": ck[rng.randi_range(0, ck.size() - 1)], "state": "ready", "t": 0.0, "n": 0, "spawn": 0.0}
		if r.type == "altar":
			if not stats.has("altars"): stats.altars = []
			var pk = D.PACTS.keys().filter(func(k): return not stats.altars.has(k))   # user: the same altar never twice in a run
			if pk.is_empty(): pk = D.PACTS.keys()
			r.altar = {"x": (D.CX + 0.5) * T, "y": (D.CY + 0.5) * T + 10, "pact": pk[rng.randi_range(0, pk.size() - 1)], "used": false}
			stats.altars.append(r.altar.pact)
		if r.type == "exit":
			r.hatch = {"x": (D.CX + 0.5) * T, "y": (D.CY + 0.5) * T, "t": 0.0, "used": false}
			if opened >= D.OPEN_AT.cook: r.stove = {"x": (D.CX - 2.5) * T, "y": (D.CY - 0.5) * T, "used": false}
		if r.type == "secret": r.chest = {"x": (D.CX + 0.5) * T, "y": (D.CY + 0.5) * T + 14, "open": false, "t": 0.0, "tier": "boss"}   # the golden chest
	if not saved.has("rooms"):
		stats.erase("order")
		if opened >= D.OPEN_AT.order and rooms.any(func(r): return r.stove != null):
			var ds = D.DISHES.filter(func(d): return d.id != "stew")
			stats.order = {"dish": ds[rng.randi_range(0, ds.size() - 1)].id, "done": false}
	var back = _restore_rooms(saved.get("rooms", []))
	room = rooms[0]
	me.pos = Vector2((D.CX + 0.5) * T, (D.CY + 0.5) * T + 86); me.vel = Vector2.ZERO; me.enter_t = 0.0; me.enter_dir = Vector2.ZERO
	for p in players:
		p.ult_t = 0.0; p.ult_kind = ""; p.ult_seq = null; p.dough = 0
		if saved.is_empty():
			p.energy = minf(p.max_energy, p.energy + p.max_energy * 0.5)
			if perk("warm") > 0: p.ult = maxf(p.ult, minf(1.0, 0.3 * perk("warm")))
	if saved.is_empty():   # Horde and Silence pacts wear off a floor at a time
		for k in ["horde", "silence"]:
			if int(stats.get(k, 0)) > 0: stats[k] = int(stats[k]) - 1
	if saved.is_empty() and perk("savings") > 0:   # Savings Account
		var gain = mini(20, int(stats.coins * 0.1 * perk("savings")))
		if gain > 0: stats.coins += gain; stats.tips_earned += gain
	boss = null; cine = null
	if Lan.role == "host": _send_floor()
	_spread_team(Vector2(1, 0))
	if back: me.pos = saved.pos
	enter_room(rooms[saved.room] if back else rooms[0], "")
	Snd.play(theme.song)
	banner = {"title": "FLOOR " + D.floor_name(abs_floor() + 1), "sub": theme.name + ("  ·  BOSS FLOOR" if boss_floor() else ""), "t": 0.0, "dur": 2.6}
	for p in players: skin_entrance(p)
	snap_camera()

## A legendary skin arrives in style at every floor: a column of its colour, a ring and a burst of its signature.
func skin_entrance(p) -> void:
	if p.skin == "" or p.dead: return
	var col: Color = D.skin_col(p, Color.WHITE)
	add_part({"pos": p.pos, "type": "wave", "size": 220.0, "life": 0.7, "col": col})
	add_part({"pos": p.pos + Vector2(0, -30), "type": "flare", "size": 120.0, "life": 0.45, "col": col})
	for i in 10: add_part({"pos": p.pos + Vector2(rng.randf_range(-14, 14), -rng.randf_range(0, 20)), "vel": Vector2(0, -rng.randf_range(260, 520)), "type": "star", "size": rng.randf_range(4, 7), "life": 0.6, "col": col, "drag": 1.0})
	skin_burst(p.skin, p.pos + Vector2(0, -24), 22, 260.0, true)
	flash_light(p.pos, col, 1.2, 1.6)

## Lays a saved floor's room states over the freshly rebuilt floor; false if the layout no longer matches.
func _restore_rooms(rs: Array) -> bool:
	if rs.size() != rooms.size(): return false
	for i in rs.size():
		if rs[i][9] != rooms[i].type: return false   # a game update changed how floors are built: start it fresh
	for i in rs.size():
		var r: World.Room = rooms[i]
		var a: Array = rs[i]
		r.seen = a[0]; r.visited = a[1]; r.cleared = a[2]; r.tiles = a[3]; r.props = a[4]; r.chest = a[5]; r.hatch = a[6]; r.cloche = a[7]; r.shop = a[8]
		if a.size() > 10: r.secret = a[10]
		if a.size() > 11: r.altar = a[11]
		if a.size() > 12: r.challenge = a[12]
		if a.size() > 13: r.stove = a[13]
		if r.challenge and r.challenge.state == "running": r.challenge.state = "ready"   # saved mid-try: ring it again
	return true

# ================================================================ first-run tutorial (solo, the start room of floor 1-1)
## Each step waits for the player to really do the thing, then the next one sets itself up.
func start_tutorial() -> void:
	room.locked = true; room.lock_t = 0.0   # doors shut until the last step, so nobody wanders off mid-lesson
	tut_step = -1; _tut_next()

func _tut_next() -> void:
	tut_step += 1; tut_t = 0.0; tut_n = 0.0
	if tut_step >= TUT.size():
		end_tutorial()
		return
	if tut_step > 0:
		sfx("ready")
		for i in 12: add_part({"pos": me.pos + Vector2(rng.randf_range(-24, 24), -rng.randf_range(10, 50)), "vel": Vector2(0, rng.randf_range(-90, -40)), "type": "star", "size": rng.randf_range(3, 6), "life": 0.6, "col": Color("#ffdf5a")})
	match TUT[tut_step]:
		"shoot": _tut_dummy(Vector2(170, -30))
		"dash": tut_n = stats.dashes
		"weapon": room.pickups.append(_pickup("weapon", "honey", me.pos + Vector2(-120, 100), 260.0, Vector2.ZERO, 30.0))   # low, so its info box clears the card
		"ult":
			tut_n = stats.ults; me.ult = 1.0
			for off in [Vector2(150, -60), Vector2(-150, -50), Vector2(10, -150)]: _tut_dummy(off)
		"go":
			room.locked = false; sfx("open")

func _tut_dummy(off: Vector2) -> void:
	var e = spawn_enemy("tomato", World.move_box(room, me.pos, off, 16.0)[0])
	e.tame = true

func update_tutorial(dt: float) -> void:
	tut_t += dt
	if room.type != "start":   # walked off: they know enough
		end_tutorial()
		return
	match TUT[tut_step]:
		"move":
			tut_n += me.vel.length() * dt
			if tut_n > 260: _tut_next()
		"shoot":
			if tut_t > 1.0 and enemies.filter(func(e): return e.tame).is_empty(): _tut_next()
		"dash":
			if stats.dashes > tut_n: _tut_next()
		"weapon":
			if me.weapons.size() > 1: _tut_next()
		"ult":
			if tut_n >= 0 and stats.ults > tut_n: tut_n = -1.0; tut_t = -1.8   # let the ult's own banner play first
			if tut_n < 0 and tut_t > 0: _tut_next()
		"go":
			if tut_t > 8.0: end_tutorial()

func end_tutorial() -> void:
	tut_step = -1
	if room.type == "start": room.locked = false
	for e in enemies: e.tame = false   # leftover dummies wake up as normal veggies
	Meta.tutorial_done = true; Meta.save()

## Solo runs are saved at every door, room clear and dish, so closing the app costs at most the room you're in.
func save_run() -> void:
	if not autosave or guest or Lan.role != "" or players.size() != 1 or not state in ["play", "pause"] or not arena.is_empty(): return   # pause: the app left from the pause menu
	var rs = []
	for r in rooms: rs.append([r.seen, r.visited, r.cleared, r.tiles, r.props, r.chest, r.hatch, r.cloche, r.shop, r.type, r.secret, r.altar, r.challenge, r.stove])
	var d = {"v": 4, "day": Meta.today(), "daily": daily_seed != 0, "seed": daily_seed, "mod": mod, "fi": fi, "floor_n": floor_n,
		"rng": floor_rng, "opened": opened, "areas": areas, "room": room.idx, "pos": me.pos, "stats": stats, "rooms": rs, "ch": me.ch}
	for k in RUN_FIELDS: d[k] = me.get(k)
	Meta.save_run(d)

func next_floor() -> void:
	if not floor_hit: stats.clean = int(stats.get("clean", 0)) + 1
	Snd.jingle("floor"); sfx("jump")
	var next = start_floor.bind(fi, floor_n + 1) if floor_n < D.FLOORS_PER_KITCHEN - 1 else start_floor.bind(fi + 1, 0)
	trans = {"t": 0.0, "dur": 1.0, "did": false, "mid": next}

func _spread_team(side: Vector2) -> void:
	var n = 0
	for p in players:
		if p == me: continue
		n += 1
		var off: Vector2 = side * 36.0 * ceil(n / 2.0) * (1 if n % 2 else -1)
		var np: Vector2 = me.pos + off
		p.pos = np if World.box_free(room, np, p.r, D.FOOT_RY) else me.pos
		p.vel = me.vel; p.enter_t = me.enter_t; p.enter_dir = me.enter_dir; p.warp += 1; p.remote_t = 0.0

## `moved`: the door `who` (default me) left the last room by. Down a corridor everyone carries on in the new room's
## coordinates (one room's stride over), so nothing jumps; otherwise the chef walks in through the door.
func enter_room(r: World.Room, moved: String, who: Player = null) -> void:
	portals.clear()
	room = r; r.visited = true; r.seen = true
	for d in r.doors:
		if d != r.secret: r.doors[d].seen = true   # the secret room stays off the map until its wall breaks
	var pups = turrets.filter(func(q): return q.get("kind", "") == "puppet" and q.t > 0 and q.owner.evolved.has("puppet"))
	enemies.clear(); pbul.clear(); ebul.clear(); mortars.clear(); hazards.clear(); turrets.clear(); strikes.clear(); icicles.clear(); vents.clear(); hazard_t = 2.0; ramp.clear(); fin_drops.clear(); fin_fx.clear()
	for q in players: q.hist.clear(); q.ghosts.clear(); q.ghost_hit.clear()   # Yesterday's Special: yesterday was another room
	for q in players:
		if carries(q, "ohio"): _ohio_roll(q)   # Only In Ohio Okra: a new law every room
	var shift = Vector2(World.DIRS[moved]) * World.stride() if moved != "" else Vector2.ZERO
	var w: Player = who if who else me
	if moved != "" and World.box_free(r, w.pos - shift, w.r, D.FOOT_RY):
		_carry_team(w, shift)
	elif moved != "":
		cam.position -= shift   # same coordinates as the room, so the screen glides to the door instead of leaping a room over
		var ent: String = World.OPP[moved]
		var p = me
		if ent == "E": p.pos = Vector2(D.RW * T - 26, (D.CY + 0.5) * T + 8); p.vel = Vector2(-260, 0)
		if ent == "W": p.pos = Vector2(26, (D.CY + 0.5) * T + 8); p.vel = Vector2(260, 0)
		if ent == "N": p.pos = Vector2((D.CX + 0.5) * T, 30); p.vel = Vector2(0, 260)
		if ent == "S": p.pos = Vector2((D.CX + 0.5) * T, D.RH * T - 26); p.vel = Vector2(0, -260)
		p.enter_t = 0.32; p.enter_dir = -Vector2(World.DIRS[ent])
		_spread_team(Vector2(p.enter_dir.y, p.enter_dir.x))
	_find_grates(r)
	Pets.regroup(self)
	for i in pups.size():   # Marionette King's puppets walk in behind their chef
		pups[i].pos = pups[i].owner.pos + Vector2.from_angle(PI / 2 + i * 0.9) * 40
		turrets.append(pups[i])
	if not r.cleared and (r.type == "combat" or r.type == "boss"): r.pending_lock = true
	if r.type == "shop":
		if r.vendor: r.vendor.say = ["Welcome, chef!", "Fresh deals inside!", "Tips accepted here!"].pick_random(); r.vendor.say_t = 2.6
	if r.type != "boss" or r.cleared: Snd.play(theme.song)
	Snd.muffle(r.type == "shop")   # the shop keeps the floor's song, muffled behind its door (user: the song swaps were bad)
	World.compute_flow(r, me.pos)
	_build_occluders()
	room_view.queue_redraw()
	if Lan.role == "host": _send_room()
	save_run()

## Everyone and everything on screen moves into the new room's coordinates; a partner left far behind is pulled along.
func _carry_team(w: Player, shift: Vector2) -> void:
	for q in players:
		q.pos -= shift; q.warp += 1; q.remote_t = 0.0
		if q != w and (q.pos.distance_to(w.pos) > 3 * T or not World.box_free(room, q.pos, q.r, D.FOOT_RY)):
			var np = w.pos + Vector2(rng.randf_range(-24, 24), rng.randf_range(-12, 12))
			q.pos = np if World.box_free(room, np, q.r, D.FOOT_RY) else w.pos
	for pt in parts: pt.pos -= shift
	for tx in texts: tx.pos -= shift
	if w == me: cam.position -= shift
	else: snap_camera()

## On the grill, the glowing grates are where flame vents erupt (and they cast a warm light).
func _find_grates(r: World.Room) -> void:
	r.lights = []
	if theme.key != "grill": return
	for y in D.RH:
		for x in D.RW:
			if r.at(x, y) == D.T_FLOOR and World.floor_variant("grill", x, y, r.idx) == 1: r.lights.append(Vector2((x + 0.5) * T, (y + 0.5) * T))

func apply_gfx() -> void:
	me_light.shadow_enabled = not Meta.gfx_low
	if room: _build_occluders()

func _build_occluders() -> void:
	for c in occluders.get_children(): c.queue_free()
	if Meta.gfx_low: return   # no light shadows on Low graphics
	for y in D.RH:
		for x in D.RW:
			var v = room.tiles[y * D.RW + x]
			if v == D.T_COUNTER or v == D.T_PROP or v == D.T_BLOCK:
				var o = LightOccluder2D.new()
				var poly = OccluderPolygon2D.new()
				var x0 = x * T + 6.0
				var y0 = y * T + 10.0
				poly.polygon = PackedVector2Array([Vector2(x0, y0), Vector2(x0 + T - 12, y0), Vector2(x0 + T - 12, y0 + T - 14), Vector2(x0, y0 + T - 14)])
				o.occluder = poly; occluders.add_child(o)

func lock_room() -> void:
	room.pending_lock = false; room.locked = true; room.lock_t = 0.0
	for q in players: q.mitt = perk("mitts") > 0
	for p in players:
		if p != me and not _inside(p.pos, p.r):
			p.pos = me.pos + Vector2(rng.randf_range(-20, 20), 0); p.warp += 1; p.remote_t = 0.0
	sfx("slam"); add_shake(4); World.compute_flow(room, me.pos)
	if room.type == "combat":
		room.wave = 0; room.waves = 2 if fi < 2 else rng.randi_range(2, 3); room.wave_t = 0.35
		room.left = D.ROOM_VEGGIES + 3 * fi + floor_n + (4 if players.size() > 1 else 0)
		if mod == "horde": room.left = int(room.left * 1.5)
		if int(stats.get("horde", 0)) > 0: room.left += 5   # Altar of the Horde
	elif room.type == "boss":
		Snd.play(boss_song()); pbul.clear(); Bosses.spawn(self)

func _inside(p: Vector2, r: float) -> bool:
	return p.x - r >= T and p.x + r <= (D.RW - 1) * T and p.y - r >= T and p.y + r <= (D.RH - 1) * T

func spawn_wave() -> void:
	var n = ceili(float(room.left) / maxi(room.waves - room.wave, 1))   # the fight's veggies split evenly over its waves
	room.left -= n
	var pool: Array = D.FLOOR_POOL[area()]
	var cones = 0
	var i = 0
	while i < n:
		var type: String = pool[rng.randi_range(0, pool.size() - 1)]
		if type == "cone":
			cones += 1
			if cones > 2:   # at most two cones a wave: the rest come as another of this area's veggies (a tomato was off-theme past the first kitchen)
				var others = pool.filter(func(t): return t != "cone")
				type = others[rng.randi_range(0, others.size() - 1)]
		var p = World.random_floor_spot(room, me.pos, 220, rng)
		spawn_enemy(type, p, rng.randf() < D.ELITE_CHANCE[fi] * (2.0 if spice >= 2 else 1.0))
		if type == "mouse":
			for k in 2:
				var mp: Vector2 = p + Vector2(rng.randf_range(-30, 30), rng.randf_range(-24, 24))
				spawn_enemy("mouse", mp if World.box_free(room, mp, 12) else p)
			i += 1
		i += 1
	room.wave += 1

func room_cleared() -> void:
	room.locked = false; room.cleared = true; icicles.clear(); vents.clear()
	if players.any(func(q): return q.ch == "coco" and not q.dead): _comfort_food()
	sfx("open"); World.compute_flow(room, me.pos)
	revive_all()
	float_text(me.pos + Vector2(0, -84), D.QUIPS_CLEAR.pick_random(), Color("#ffdf5a"), 1.2, 24)
	if room.type == "combat": drop_coins(Vector2((D.CX + 0.5) * T, (D.CY + 0.5) * T), D.CLEAR_TIPS)   # a cleared fight pays a little (playtest: shops were out of reach)
	if rng.randf() < D.HEART_DROP_ROOM * (1 + perk("garden")): room.pickups.append(_pickup("heart", "", Vector2((D.CX + 0.5) * T, (D.CY + 0.5) * T), 200.0))
	later(0.5, _room_chest.bind(room))

func _room_chest(rr: World.Room) -> void:
	rr.chest = {"x": (D.CX + 0.5) * T, "y": (D.CY + 0.5) * T + 14, "open": false, "t": 0.0, "tier": "room",
		"mimic": abs_floor() >= 1 and opened >= D.OPEN_AT.mimic and rng.randf() < D.MIMIC_CHANCE}   # never on the very first floor
	if room == rr: save_run()   # saved once the chest is out, so a restore keeps it
	if room == rr:
		sfx("pop")
		for i in 10: puff(Vector2(rr.chest.x + rng.randf_range(-30, 30), rr.chest.y - 10), Color.WHITE, 1.2)

## Halfway down a corridor the chef is in the next room (12 px past the middle, so standing on it can't flip back and forth).
func check_exit(p: Player) -> void:
	if room.locked or trans != null: return
	var h = World.CORR * T / 2.0 + 12.0
	var dir = ""
	if p.pos.x < -h: dir = "W"
	elif p.pos.x > D.RW * T + h: dir = "E"
	elif p.pos.y < -h: dir = "N"
	elif p.pos.y > D.RH * T + h: dir = "S"
	if dir != "" and room.doors.has(dir): enter_room(room.doors[dir], dir, p)

## The first time a player meets something (a kitchen, a veggie, an elite, a boss, a room's special thing) the game
## stops for a card about it (main._on_info -> menu.show_info). One card a room: the first fight stopped four times in a second.
var card_room = null   # the room that already had its card

func _new_thing() -> void:
	if room == card_room: return
	var id = _unseen()
	if id == "": return
	card_room = room
	Meta.seen[id] = true; Meta.save()
	state = "info"
	for p in players: p.inp.fire = false
	info_card.emit(id)

func _unseen() -> String:
	var ids = ["kitchen:" + theme.key]
	if boss: ids.append("boss:" + boss.kind)
	for e in enemies:
		if e.state == "spawn": continue
		ids.append(e.type)
		if e.elite: ids.append("elite")
	if _inside(me.pos, me.r):   # in the room proper, where its things are in view
		if room.type == "shop": ids.append("shop")
		if room.type == "secret": ids.append("secret")
		if room.altar: ids.append("altar")
		if room.challenge: ids.append("challenge")
		if room.props.any(func(pr): return pr.kind == "gas"): ids.append("gas")
		if room.stove: ids.append("stove")
		if room.stove and stats.has("order"): ids.append("order")
	for id in ids:
		if not Meta.seen.has(id) and (D.INFO.has(id) or D.GUIDE.has(id)): return id
	return ""

func later(s: float, fn: Callable) -> void:
	timers.append({"t": s, "fn": fn})

# ================================================================ main loop
func _process(delta: float) -> void:
	var dt = minf(delta, 0.05)
	_ach_tick(dt)
	if guest:
		guest_step(dt)
		return
	if state != "play":
		_fx_step(dt)
		if banner:   # the win banner over the fireworks
			banner.t += dt
			if banner.t > banner.dur: banner = null
		return
	if hitstop > 0: hitstop -= dt; dt *= 0.2
	if cine and cine.kind == "death" and cine.t < 1.9: dt *= 0.6
	t += dt; stats.time += dt; boss_melt_t -= dt
	for i in range(timers.size() - 1, -1, -1):
		if i >= timers.size(): continue
		var tm = timers[i]
		tm.t -= dt
		if tm.t <= 0:
			timers.remove_at(i); tm.fn.call()
	if state != "play": return
	if cine:
		for p in players:
			p.moving = false
			if boss and not p.dead:
				p.aim = (Vector2(boss.pos.x, boss.pos.y - boss.r - boss.z) - (p.pos + Vector2(0, -18))).angle(); p.facing = 1 if cos(p.aim) >= 0 else -1
		Bosses.cine_step(self, dt)
		_fx_step(dt)
		return
	if trans:
		trans.t += dt
		if not trans.did and trans.t >= trans.dur / 2:
			trans.did = true; trans.mid.call(); snap_camera()
		if trans != null and trans.t >= trans.dur: trans = null
		_fx_step(dt)
		return
	if mod_queue.size():   # a weapon levelled up: its chef picks an attachment (the world waits)
		_offer_mod()
		if state != "play": return
	for p in players: update_player(p, dt)
	Pets.update(self, dt)
	if combo > 0:
		combo_t -= dt
		if combo_t <= 0: _combo_end()
	if tut_step >= 0: update_tutorial(dt)
	if state != "play": return
	if players.size() > 1: _update_revive(dt)
	flow_t -= dt
	if flow_t <= 0:
		World.compute_flow(room, _flow_target()); flow_t = 0.25
		if cards and banner == null and tut_step < 0: _new_thing()
		if state != "play": return
	if room.pending_lock and _inside(me.pos, me.r): lock_room()
	if room.locked: room.lock_t += dt
	if room.ambush and enemies.is_empty():
		room.ambush = false; room.locked = false; sfx("open"); World.compute_flow(room, me.pos)
		if room.altar and room.altar.get("wave", false):   # Cursed Chest: its wave beaten, the chest
			room.altar.wave = false
			room.chest = {"x": room.altar.x, "y": room.altar.y + 84, "open": false, "t": 0.0, "tier": "boss", "cursed": true}
			sfx("chest"); float_text(Vector2(room.altar.x, room.altar.y - 70), "THE CURSE IS LIFTED!", Color("#ff3045"), 1.6, 22)
		save_run()
	if room.locked and room.type == "combat" and enemies.is_empty():
		room.wave_t -= dt
		if room.wave_t <= 0:
			if room.wave < room.waves:
				spawn_wave(); room.wave_t = 0.7
			else: room_cleared()
	if room.challenge and room.challenge.state == "running": _challenge_tick(dt)
	if not arena.is_empty(): _arena_tick(dt)
	var frz = any_pw("freeze")
	var edt = dt * 0.4 if frz else dt
	update_enemies(edt)
	if boss and boss.get("chill_t", 0.0) > 0: boss.chill_t -= dt
	if boss: Bosses.update(self, dt * (0.6 if frz else 1.0) * (0.5 if boss.get("chill_t", 0.0) > 0 else 1.0))
	update_pbullets(dt); _jelly_tick(dt); _fling_tick(dt); _spore_tick(dt); update_strikes(dt); update_fin_drops(dt); Ults.update_turrets(self, dt); update_ebullets(edt)
	Hazards.update(self, edt)
	update_pickups(dt); update_interact(dt)
	for pr in room.props: pr.flash -= dt
	_fx_step(dt)
	if banner:
		banner.t += dt
		if banner.t > banner.dur: banner = null

func _flow_target() -> Vector2:
	return me.pos if not me.dead else nearest_player(me.pos).pos

func _fx_step(dt: float) -> void:
	for i in range(parts.size() - 1, -1, -1):
		var p = parts[i]
		p.life -= dt
		if p.life <= 0:
			parts.remove_at(i); continue
		var dr = exp(-p.drag * dt)
		p.vel *= dr; p.pos += p.vel * dt
		if p.g != 0.0:
			p.vz -= p.g * dt; p.z += p.vz * dt
			if p.z < 0: p.z = 0.0; p.vz = 0.0; p.vel *= 0.4
		p.rot += p.spin * dt
	for i in range(texts.size() - 1, -1, -1):
		var tx = texts[i]
		tx.life -= dt; tx.pos.y += tx.vy * dt; tx.vy *= exp(-3 * dt)
		if tx.life <= 0: texts.remove_at(i)
	hurt_flash = maxf(0, hurt_flash - dt); white_flash = maxf(0, white_flash - dt * 1.6)
	shake = maxf(0, shake - dt * 30)
	if toast and not banner:   # a toast waits out a floor banner instead of running out behind it
		toast.t += dt
		if toast.t > toast.dur: toast = null
	if room and room.vendor: room.vendor.say_t -= dt
	_ambient(dt)
	_update_camera(dt)
	_update_lights(dt)
	ent_view.queue_redraw(); glow_view.queue_redraw(); fx_view.queue_redraw()

## Drifting snow in the pantry, embers on the grill, candle sparks at the banquet.
func _ambient(dt: float) -> void:
	if me == null or room == null: return
	var vs = get_viewport_rect().size / cam.zoom
	var o = cam.position - vs / 2
	var at = Vector2(o.x + rng.randf() * vs.x, o.y + rng.randf() * vs.y)
	if theme.key == "pantry" and rng.randf() < dt * 8:
		parts.append(_ambient_part(at, Vector2(rng.randf_range(-10, 10), rng.randf_range(15, 35)), "dot", rng.randf_range(1.5, 3), Color(1, 1, 1, 0.8), rng.randf_range(2, 4)))
	elif theme.key == "grill" and rng.randf() < dt * 7:
		parts.append(_ambient_part(at, Vector2(rng.randf_range(-10, 10), rng.randf_range(-45, -20)), "ember", rng.randf_range(1.5, 3), Color("#ff9a3c"), rng.randf_range(1.2, 2.4)))
	elif theme.key == "sushi" and rng.randf() < dt * 5:   # bubbles drifting up from the fish tanks
		parts.append(_ambient_part(at, Vector2(rng.randf_range(-6, 6), rng.randf_range(-30, -14)), "dot", rng.randf_range(1.5, 2.5), Color(0.75, 0.92, 1.0, 0.7), rng.randf_range(1.6, 3)))
	elif theme.key == "banquet" and rng.randf() < dt * 4:
		parts.append(_ambient_part(at, Vector2(rng.randf_range(-8, 8), rng.randf_range(-25, -10)), "ember", rng.randf_range(1.2, 2.4), Color("#ffdf8a"), rng.randf_range(1.4, 2.6)))

func _ambient_part(p: Vector2, v: Vector2, type: String, size: float, col: Color, life: float) -> Dictionary:
	return {"pos": p, "vel": v, "z": 0.0, "vz": 0.0, "g": 0.0, "life": life, "max": life, "size": size, "col": col, "type": type, "drag": 0.0, "rot": 0.0, "spin": 0.0, "p2": Vector2()}

# ================================================================ camera & lights
func view_zoom() -> float:
	var vs = get_viewport_rect().size
	if vs.y > vs.x: return clampf(vs.x / (10 * T), 0.5, 1.6)
	return clampf(minf(vs.x / (14 * T), vs.y / (9.5 * T)), 0.5, 1.6)

func _update_camera(dt: float) -> void:
	if me == null: return
	var zt = demo_zoom
	if cine: zt = 1.2 if cine.kind == "death" else (1.7 if cine.kind == "evolve" else 1.32)
	var z = view_zoom()
	cam.zoom = cam.zoom.lerp(Vector2(z * zt, z * zt), 1 - exp(-4 * dt))
	var target: Vector2 = me.pos + Vector2(0, -24)
	if cine and cine.kind == "evolve" and player_of(cine.pid) != null: target = player_of(cine.pid).pos + Vector2(0, -70)
	elif cine and boss: target = target.lerp(Vector2(boss.pos.x, boss.pos.y - boss.r - minf(boss.z, 160)), 0.85)
	var vs = get_viewport_rect().size / cam.zoom
	# the camera keeps to the room, but near an open door, in line with it, it lets go that way: walking through a
	# corridor moves the screen at walking speed (it used to race ahead ~3.5x faster, which was hard on the eyes)
	var lo = Vector2(0, -T)   # a tile above the room: the top of the back wall stands up there
	var hi = Vector2(D.RW, D.RH) * T
	var mp: Vector2 = me.pos
	if not room.locked:
		for d in room.doors:
			if d == room.secret: continue   # still a wall
			var across: float = absf(mp.y - (D.CY + 0.5) * T) if d == "E" or d == "W" else absf(mp.x - (D.CX + 0.5) * T)
			var wk = clampf((6.0 * T - across) / (4.5 * T), 0.0, 1.0)   # 1 in line with the door, 0 from 6 tiles off it
			match d:
				"E": hi.x += wk * maxf(0.0, target.x + vs.x / 2 - hi.x)
				"W": lo.x -= wk * maxf(0.0, lo.x - (target.x - vs.x / 2))
				"S": hi.y += wk * maxf(0.0, target.y + vs.y / 2 - hi.y)
				"N": lo.y -= wk * maxf(0.0, lo.y - (target.y - vs.y / 2))
	target.x = (lo.x + hi.x) / 2 if vs.x >= hi.x - lo.x else clampf(target.x, lo.x + vs.x / 2, hi.x - vs.x / 2)
	target.y = (lo.y + hi.y) / 2 if vs.y >= hi.y - lo.y else clampf(target.y, lo.y + vs.y / 2, hi.y - vs.y / 2)
	cam.position = cam.position.lerp(target, 1 - exp(-8 * dt))
	var flip = fin_fx.filter(func(f): return f.type == "ohio")   # OHIO FINAL BOSS: the world turns over and back
	cam.ignore_rotation = flip.is_empty()
	cam.rotation = PI * sin(clampf(flip[0].t / flip[0].dur, 0, 1) * PI) if not flip.is_empty() else 0.0
	cam.offset = Vector2(rng.randf_range(-shake, shake), rng.randf_range(-shake, shake)) if shake > 0.1 and Meta.shake_on else Vector2.ZERO

func snap_camera() -> void:
	if me == null: return
	cam.zoom = Vector2.ONE * view_zoom()
	cam.position = me.pos
	_update_camera(10.0)

func _update_lights(dt: float) -> void:
	if me == null: return
	me_light.position = me.pos + Vector2(0, -24)
	var boss_fight: bool = boss != null and not boss.dead
	modulate_node.color = theme.boss_ambient if boss_fight else theme.ambient
	me_light.energy = 0.55 if boss_fight else 0.3
	if boss_fight:
		boss_light.position = Vector2(boss.pos.x, boss.pos.y - boss.r - boss.z)
		boss_light.color = Color("#ff4a2a") if boss.phase2 else Color(boss.color)
		boss_light.energy = 0.9 + sin(t * 4) * 0.1
	else: boss_light.energy = 0.0
	for l in flash_lights: l.energy = maxf(0, l.energy - dt * 6.0)
	var lights: Array = room.lights if room else []
	for i in grate_lights.size():
		var l: PointLight2D = grate_lights[i]
		if i < lights.size():
			l.position = lights[i]; l.energy = 0.5 + 0.15 * sin(t * 3 + lights[i].x)
		else: l.energy = 0.0
	for l in [boss_light] + flash_lights + grate_lights: l.visible = l.energy > 0.01

func flash_light(p: Vector2, col: Color, energy = 1.4, scl = 1.4) -> void:
	var best: PointLight2D = flash_lights[0]
	for l in flash_lights:
		if l.energy < best.energy: best = l
	best.position = p; best.color = col; best.energy = energy; best.texture_scale = scl

# ================================================================ effects
func sfx(n: String) -> void:
	Snd.sfx(n)
	if Lan.role == "host" and Lan.is_live() and not _net_sfx.has(n) and _net_sfx.size() < 24: _net_sfx.append(n)

func add_shake(v: float) -> void:
	shake = maxf(shake, v)
	if Lan.role == "host" and Lan.is_live(): _net_shake = maxf(_net_shake, v)

## Snapshot size: a burst of particles used to swell a snapshot to ~9 KB (7 network packets, so one lost piece
## dropped it all). Particles past NET_PARTS per snapshot stay on the host, and numbers go on a 1/64 grid,
## which stores them in 4 bytes instead of 8 (damage numbers and splats still go up to 220).
const NET_PARTS = 60
static func _q(v: float) -> float:
	return snappedf(v, 0.015625)

func add_part(o: Dictionary) -> void:
	if parts.size() > (250 if Meta.gfx_low else 600): parts = parts.slice(60)
	var p = {"pos": o.get("pos", Vector2()), "vel": o.get("vel", Vector2()), "z": o.get("z", 0.0), "vz": o.get("vz", 0.0), "g": o.get("g", 0.0),
		"life": o.get("life", 0.5), "max": o.get("life", 0.5), "size": o.get("size", 4.0), "col": o.get("col", Color.WHITE), "type": o.get("type", "dot"),
		"drag": o.get("drag", 3.0), "rot": o.get("rot", rng.randf() * TAU), "spin": o.get("spin", 0.0), "p2": o.get("p2", Vector2())}
	parts.append(p)
	if Lan.role == "host" and Lan.is_live() and not o.get("local", false) and _net_fx.size() < NET_PARTS:
		_net_fx.append([0, p.type, p.pos, p.vel, _q(p.z), _q(p.vz), _q(p.g), _q(p.life), _q(p.size), p.col.to_html(), _q(p.drag), _q(p.spin), p.p2, _q(p.rot)])

## A legendary skin's signature (D.SKIN_FX): n of its shapes in its colours flung out from pos (fx_view "icon").
func skin_burst(skin: String, pos: Vector2, n: int, spd = 160.0, big = false, local = false) -> void:
	var fx: Array = D.SKIN_FX.get(skin, [])
	if fx.is_empty(): return
	var idx: int = FxView.ICON_ORDER.find(fx[0])
	for i in n:
		var a = rng.randf() * TAU
		var s = rng.randf_range(0.35, 1.0) * spd
		add_part({"pos": pos + Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6)), "vel": Vector2(cos(a) * s, sin(a) * s * 0.7 - spd * 0.25), "type": "icon",
			"size": 6.0 if big else 4.0, "life": rng.randf_range(0.5, 0.9), "col": Color(fx[1].pick_random()), "drag": 2.5, "p2": Vector2(idx, 0), "local": local})

func puff(p: Vector2, col: Color, s = 1.0, local = false) -> void:
	add_part({"pos": p, "vel": Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40)), "type": "puff", "size": rng.randf_range(5, 9) * s, "life": rng.randf_range(0.35, 0.6), "col": col, "local": local})

func juice(p: Vector2, col: Color, n: int, power = 1.0) -> void:
	for i in n:
		var a = rng.randf() * TAU
		var s = rng.randf_range(60, 220) * power
		add_part({"pos": p, "z": rng.randf_range(6, 20), "vel": Vector2(cos(a) * s, sin(a) * s * 0.7), "vz": rng.randf_range(120, 320) * power, "g": 900.0, "type": "dot", "size": rng.randf_range(2.5, 5.5), "life": rng.randf_range(0.5, 0.9), "col": col, "drag": 1.5})

func chunks(p: Vector2, col: Color, n: int, power = 1.0) -> void:
	for i in n:
		var a = rng.randf() * TAU
		var s = rng.randf_range(80, 260) * power
		add_part({"pos": p, "z": rng.randf_range(4, 20), "vel": Vector2(cos(a) * s, sin(a) * s * 0.6), "vz": rng.randf_range(160, 380) * power, "g": 950.0, "type": "chunk", "size": rng.randf_range(3.5, 6.5) * minf(1.6, power), "life": rng.randf_range(0.7, 1.1), "col": col, "drag": 1.4, "spin": rng.randf_range(-12, 12)})

func float_text(p: Vector2, txt: String, col: Color, life = 0.8, size = 16.0) -> void:
	texts.append({"pos": p, "txt": txt, "col": col, "life": life, "max": life, "size": size, "vy": -50.0})
	if Lan.role == "host" and Lan.is_live(): _net_fx.append([1, p, txt, col.to_html(), life, size])

func splat(p: Vector2, r: float, col: Color) -> void:
	var d = {"x": p.x, "y": p.y, "r": r, "col": col, "seed": rng.randi()}
	room.decals.append(d)
	if room.decals.size() > 40: room.decals.pop_front()
	room_view.queue_redraw()
	if Lan.role == "host" and Lan.is_live(): _net_fx.append([2, p, r, col.to_html(), d.seed])

func glow_burst(p: Vector2) -> void:
	add_part({"pos": p, "type": "flare", "size": 70.0, "life": 0.25, "col": Color("#fff1b0")})

## Trophies earned mid-run pop up one at a time on this phone (Meta pays them at once); win-only ones wait for the end screen.
func _ach_tick(dt: float) -> void:
	_ach_t -= dt
	if _ach_t > 0 or toast != null or state != "play" or tut_step >= 0 or not arena.is_empty(): return
	_ach_t = 0.5
	for a in Meta.check_achievements(stats, false, false, 1):
		toast_for(me, "TROPHY!", "%s   ★ +%d" % [a.name, a.stars], Color("#ffdf5a"), 2.6); sfx("ready")

## A big centred message on one chef's phone (power-ups, ultimates, dishes).
func toast_for(p, title: String, sub: String, col: Color, dur = 2.2) -> void:
	if p == null or p == me: toast = {"title": title, "sub": sub, "col": col, "t": 0.0, "dur": dur}
	elif Lan.role == "host" and Lan.is_live(): Lan.send(["fx", "toast", title, sub, col.to_html(), dur])

func buzz_for(p, ms: int) -> void:
	if p == me: Haptic.buzz(ms)
	elif Lan.role == "host" and Lan.is_live(): Lan.send(["fx", "buzz", ms])

func buzz_all(ms: int) -> void:
	Haptic.buzz(ms)
	if Lan.role == "host" and Lan.is_live(): Lan.send(["fx", "buzz", ms])

func _pickup(type: String, id: String, p: Vector2, vz = 260.0, vel = Vector2.ZERO, z = 10.0) -> Dictionary:
	if type == "weapon" and D.WEAPONS.has(id) and D.WEAPONS[id].tier >= 4 and not rare_seen.has(id): _rare_reveal(id, p)
	if type == "weapon" and D.WEAPONS.has(id) and D.WEAPONS[id].tier == 5: Meta.pity = 0   # a mythic showed up: the pity starts over
	return {"type": type, "id": id, "pos": p, "z": z, "vel": vel, "vz": vz, "t": 0.0, "seed": rng.randf() * 10, "uid": _next_uid()}

## A legendary or mythic weapon shows up for the first time this run: its own sound, a burst of light, a slow-motion beat and a banner.
func _rare_reveal(id: String, at: Vector2) -> void:
	var d: Dictionary = D.WEAPONS[id]
	var myth: bool = d.tier >= 5
	var col: Color = D.RARITY[d.tier].col
	rare_seen[id] = true
	sfx("mythic" if myth else "legendary"); Haptic.buzz(120 if myth else 70)
	hitstop = maxf(hitstop, 0.8 if myth else 0.5); add_shake(10 if myth else 4)
	flash_light(at, col, 2.2 if myth else 1.8, 2.4 if myth else 2.0)
	add_part({"pos": at, "type": "wave", "size": 260.0 if myth else 180.0, "life": 0.7, "col": col})
	for i in (40 if myth else 26): add_part({"pos": at + Vector2(rng.randf_range(-18, 18), -10), "vel": Vector2(rng.randf_range(-60, 60), rng.randf_range(-420, -160)), "type": "star", "size": rng.randf_range(3, 7), "life": rng.randf_range(0.6, 1.1), "col": col.lightened(rng.randf() * 0.4), "drag": 1.5})
	banner = {"title": "CURSED!" if d.tier == D.CURSED else "MYTHIC!" if myth else "LEGENDARY!", "sub": d.name, "t": 0.3, "dur": 2.7, "col": col}   # starts fully shown: the slow-mo would slow its fade-in

func drop_coins(p: Vector2, n: int) -> void:
	if int(stats.get("horde", 0)) > 0: n *= 2   # Altar of the Horde
	if perk("greedy") > 0:   # Greedy Chef: each coin may bring a friend
		for i in n:
			if rng.randf() < 0.6: n += 1
	for i in n: room.pickups.append(_pickup("coin", "", p, rng.randf_range(160, 280), Vector2(rng.randf_range(-130, 130), rng.randf_range(-130, 130)), 2.0))

## The team's ingredients this run (lives in stats, so saved runs and the co-op guest get it too).
func pantry() -> Dictionary:
	if not stats.has("pantry"): stats.pantry = {}
	return stats.pantry

## Only as many as that pantry shelf still has room for, counting the ones already lying here (user: they piled up when full).
func drop_ingredients(p: Vector2, id: String, n: int) -> void:
	if int(stats.get("horde", 0)) > 0: n *= 2   # Altar of the Horde
	var kind = id.get_slice(":", 0)
	var lying = room.pickups.filter(func(k): return k.type == "ingredient" and k.id.get_slice(":", 0) == kind).size()
	for i in mini(n, D.PANTRY_MAX - int(pantry().get(kind, 0)) - lying): room.pickups.append(_pickup("ingredient", id, p, rng.randf_range(180, 300), Vector2(rng.randf_range(-100, 100), rng.randf_range(-100, 100)), 4.0))

func drop_energy(p: Vector2, n: int) -> void:
	for i in n: room.pickups.append(_pickup("energy", "", p, rng.randf_range(160, 280), Vector2(rng.randf_range(-110, 110), rng.randf_range(-110, 110)), 2.0))

func drop_power(p: Vector2, chance: float) -> void:
	if rng.randf() > chance: return
	var n = 0
	for k in room.pickups:
		if k.type == "power": n += 1
	if n >= 2: return
	room.pickups.append(_pickup("power", roll_power(), p, 300.0, Vector2(rng.randf_range(-60, 60), rng.randf_range(-60, 60))))

func _next_uid() -> int:
	_uid += 1
	return _uid

# ================================================================ chefs
func nearest_player(p: Vector2) -> Player:
	var best: Player = null
	var bd = INF
	for pl in players:
		if pl.dead: continue
		var d = p.distance_squared_to(pl.pos)
		if d < bd: bd = d; best = pl
	return best if best else me

func nearest_target(p: Player, max_d: float):
	var best = null
	var bd = max_d * max_d
	var eye: Vector2 = p.pos + Vector2(0, -18)
	var over: Dictionary = D.WEAPONS[p.weapons[p.wi]].get("lob", {})   # lobbed shots go over walls, so they may aim past one
	for e in enemies:
		if e.state == "spawn" or e.dead: continue
		var ep: Vector2 = e.pos + Vector2(0, -e.r)
		var d = eye.distance_squared_to(ep)
		if d < bd and ((not over.is_empty() and d < over.max * over.max) or World.los(room, eye, ep)): bd = d; best = ep
	if boss_hittable():
		var bp = Vector2(boss.pos.x, boss.pos.y - boss.r)
		if eye.distance_squared_to(bp) < bd: best = bp
	return best

func pw(p, id: String) -> bool:
	return p != null and p.pw.get(id, 0.0) > 0

func any_pw(id: String) -> bool:
	for p in players:
		if p.pw.get(id, 0.0) > 0: return true
	return false

## Aim, facing, dash and walking from a chef's input. The host runs it for every chef; a guest's phone runs it
## for its own chef, so moving and aiming never wait on the network. While the guest reports its position
## (remote_t > 0, see host_input) the host only coasts that chef on the reported velocity, and its dust stays
## off the network (the guest's phone already made its own).
func _steer(p: Player, dt: float) -> void:
	var coast = p.remote_t > 0
	var mv: Vector2 = p.inp.move
	if p.enter_t > 0: p.enter_t -= dt; mv = p.enter_dir
	p.moving = mv.length() > 0.1
	if p.inp.auto:
		var tg = nearest_target(p, 560)
		if tg != null: p.aim = (tg - (p.pos + Vector2(0, -18))).angle()
		elif p.moving: p.aim = mv.angle()
	elif p.inp.aim != null: p.aim = p.inp.aim
	elif p.moving: p.aim = mv.angle()
	p.facing = 1 if cos(p.aim) >= 0 else -1
	p.dash_cd -= dt
	if p.inp.dash and p.dash_cd <= 0:
		p.dash_dir = mv.normalized() if mv.length() > 0.1 else Vector2.from_angle(p.aim)
		stats.dashes += 1
		p.dash_t = 0.17; p.dash_cd = p.dash_cd_max * (0.5 if pw(p, "speed") else 1.0) * pow(0.7, perk("feet")) * (1.5 if perk("reckless") > 0 else 1.0); p.iframes = maxf(p.iframes, 0.24); p.dash_hit = {}
		if coast: Snd.sfx("dash")
		else: sfx("dash")
		if p == me: Haptic.buzz(12)
		for i in 6: puff(p.pos + Vector2(0, -4), Color(theme.dust), 0.9, coast)
		if p.skin != "": skin_burst(p.skin, p.pos + Vector2(0, -20), 8, 140.0, false, coast)
	p.inp.dash = false
	if p.dash_t > 0:
		p.dash_t -= dt
		if not coast: p.vel = p.dash_dir * 720
		add_part({"pos": p.pos, "type": "ghost", "life": 0.25, "size": 1.0, "col": D.skin_col(p, Color("#9fc0ff") if p.ch == "yuki" else Color("#bfe9ff")), "local": coast})
		if p.ch == "yuki" and not guest: _yuki_dash_cut(p)
		if p.skin != "" and rng.randf() < dt * 40: skin_burst(p.skin, p.pos + Vector2(0, -18), 1, 40.0, false, coast)
	elif not coast:
		if p.skin != "" and p.moving and rng.randf() < dt * 3.0: skin_burst(p.skin, p.pos + Vector2(rng.randf_range(-10, 10), -4), 1, 30.0)
		var k = 1 - exp(-(4.5 if theme.ice else 16.0) * dt)
		var hw: Dictionary = D.WEAPONS[p.weapons[p.wi]]
		var spd = p.speed * D.MOVE_MUL * (1.4 if pw(p, "speed") else 1.0) * (1.5 if p.ult_kind == "sugar" else 1.0) * (0.55 if p.ink_t > 0 else 1.0) * (hw.flail.slow if hw.has("flail") and p.recoil > 0 else 1.0) * (hw.guard.slow if hw.has("guard") and p.inp.fire else 1.0)
		p.vel += (mv * spd - p.vel) * k
	p.ink_t = maxf(0.0, p.ink_t - dt)
	p.block_t -= dt
	if p.stars >= 3 and D.WEAPONS[p.weapons[p.wi]].has("stars"): evo_add(p, "michelin", dt)   # Michelin: seconds at three stars
	p.pos = World.move_box(room, p.pos, p.vel * dt, p.r, D.FOOT_RY)[0]
	if p.moving:
		p.walk_t += dt
		if rng.randf() < dt * 7: puff(p.pos + Vector2(rng.randf_range(-6, 6), 0), Color(theme.dust), 0.5, coast)

func update_player(p: Player, dt: float) -> void:
	pairs(p)
	if p.dead:
		p.moving = false; p.vel = Vector2.ZERO; p.act = null
		p.inp.dash = false; p.inp.swap = false; p.inp.use = false; p.inp.ult = false; p.inp.item = -1; p.inp.wi = -1
		return
	if p.ult_seq != null:
		Ults.omakase_tick(self, p, dt)
		p.inp.dash = false; p.inp.swap = false; p.inp.use = false
		return
	p.remote_t -= dt
	_steer(p, dt)
	_replay_tick(p)
	p.iframes -= dt; p.recoil = maxf(0, p.recoil - dt * 40); p.muzzle_t -= dt; p.swole_t -= dt
	Ults.update(self, p, dt)
	for id in p.pw.keys():
		if p.pw[id] <= 0: continue
		p.pw[id] -= dt
		if p.pw[id] <= 0:
			p.pw[id] = 0.0
			if id == "shield": p.shield_hits = 0
			sfx("expire"); float_text(p.pos + Vector2(0, -84), D.POWERUPS[id].name + " wore off", Color("#d8cfe0"), 1.1, 13)
	if pw(p, "speed") and p.moving and rng.randf() < dt * 18: add_part({"pos": p.pos, "type": "ghost", "life": 0.25, "size": 1.0, "col": Color("#9dff7a")})
	if pw(p, "power") and rng.randf() < dt * 10: add_part({"pos": p.pos + Vector2(rng.randf_range(-12, 12), -rng.randf_range(10, 50)), "vel": Vector2(0, rng.randf_range(-80, -30)), "type": "ember", "size": rng.randf_range(2, 3), "life": 0.5, "col": Color("#ff9a2a"), "drag": 0.5})
	if holds_mythic(p) and not p.dead and rng.randf() < dt * (14.0 if evolved(p) else 6.0):   # red embers rise off a mythic's holder
		add_part({"pos": p.pos + Vector2(rng.randf_range(-14, 14), -rng.randf_range(4, 44)), "vel": Vector2(0, rng.randf_range(-90, -40)), "type": "ember", "size": rng.randf_range(2, 3.5), "life": 0.6, "col": Color("#ff3045"), "drag": 0.5})
	p.blink_t -= dt
	if p.blink_t < -0.12: p.blink_t = rng.randf_range(2, 4.5)
	if p.inp.swap and p.weapons.size() > 1:
		_switch(p, (p.wi + 1) % p.weapons.size()); sfx("swap"); p.charge = 0.0; p.spin = 0.0; p.marks.clear()
		_swap_name(p)
	p.inp.swap = false
	if p.inp.wi >= 0:
		if p.inp.wi < p.weapons.size() and p.inp.wi != p.wi:
			_switch(p, p.inp.wi); sfx("swap"); p.charge = 0.0; p.spin = 0.0; p.marks.clear()
			_swap_name(p)
		p.inp.wi = -1
	if p.inp.item >= 0:
		use_item(p, p.inp.item); p.inp.item = -1
	if p.inp.ult:
		p.inp.ult = false; Ults.activate(self, p)
	if p.inp.get("fin", false):
		p.inp.fin = false
		if evo_ready(p): start_evolve(p)
		elif fin_ready(p): finisher(p)
	_curses(p, dt)
	p.fire_cd -= dt; p.beam_t -= dt; p.reload_t -= dt
	var hcfg: Dictionary = D.WEAPONS[p.weapons[p.wi]].get("heat", {"cool": 0.5, "jam": 1.8})
	if p.jam_t > 0:
		p.jam_t -= dt; p.heat = maxf(0.0, p.jam_t / hcfg.jam)
	else: p.heat = maxf(0.0, p.heat - hcfg.cool * dt)
	var chr = room.challenge if room.challenge != null and room.challenge.state == "running" else null
	var knives = chr != null and chr.kind == "knife"
	var dry = chr != null and chr.kind == "ammo" and chr.spent >= D.CHALLENGES.ammo.energy   # Short on Ammo: the tank is empty
	var sk = "" if knives or dry else shot_weapon(p)
	if sk == "":   # out of energy (or a Knife Fight): the fire button swings the kitchen tool (user: only then, never by itself)
		if p.inp.fire and p.dash_t <= 0: _melee(p)
		if p.inp.fire and p.fire_cd <= 0 and p.dash_t <= 0:
			p.fire_cd = 0.8; p.charge = 0.0
			float_text(p.pos + Vector2(0, -84), "KNIVES ONLY!" if knives else ("OUT OF AMMO!  FIRE TO CHOP!" if dry else "OUT OF ENERGY!  FIRE TO CHOP!"), Color("#ef4b3f") if knives or dry else Color("#4fc3ff"), 1.0, 16)
	else:
		var cw: Dictionary = D.WEAPONS[sk]
		if cw.has("spin") and p.inp.fire and p.dash_t <= 0: p.spin = minf(1.0, p.spin + dt / cw.spin.t)
		else: p.spin = maxf(0.0, p.spin - dt / 0.6)
		if cw.has("dynamo"):   # Egg Beater Dynamo: moving (dashing most of all) winds it up
			var w0: float = p.wind
			p.wind = minf(1.0, p.wind + p.vel.length() * dt / cw.dynamo.dist)
			if p.wind >= 1.0 and w0 < 1.0: sfx("tink"); float_text(p.pos + Vector2(0, -84), "WOUND UP!", Color("#ffe8a0"), 0.8, 15)
		if cw.has("guard") and p.inp.fire and p.dash_t <= 0: _guard_block(p, cw)   # before the bash, so the lid catches what the bash would cut
		if cw.has("vac") and p.dash_t <= 0:   # Crumb Vacuum: held, it sucks shots in; let go, they all fly back
			if p.inp.fire: _vac_catch(p, cw)
			elif p.fire_was and p.held_shots > 0: p.fire_cd = 0.0; fire_weapon(p)
		if cw.has("beat") and p == me:   # Pots & Pans Drum Kit: a quiet metronome tick on every beat
			var bi: int = floori(t * cw.beat.bpm / 60.0)
			if bi != p.beat_i: p.beat_i = bi; Snd.sfx("tink", -14.0)
		if cw.has("beat") and p.inp.fire and not p.fire_was and p.dash_t <= 0 and t - p.shot_t >= cw.beat.gap:   # a fresh tap fires now, judged on the beat
			p.beat_tap = true; fire_weapon(p)
		if cw.has("charge"):
			if p.inp.fire and p.fire_cd <= 0 and p.dash_t <= 0:
				p.charge = minf(cw.charge, p.charge + dt)
				if rng.randf() < dt * 14 * p.charge: puff(muzzle(p) + Vector2(0, -10), Color.WHITE, 0.6)
				if cw.has("katana"): _katana_mark(p, cw, dt)
				if p.charge >= cw.charge: fire_weapon(p)   # full: blows by itself, so holding fire on a phone still works
			elif not p.inp.fire:
				if p.charge > 0.12: fire_weapon(p)
				p.charge = 0.0; p.marks.clear()
		elif cw.has("mag") and p.reload_t > 0:   # reloading: one fresh tap of fire may finish it early
			if p.inp.fire and not p.fire_was: _reload_tap(p, cw)
		elif cw.has("heat") and p.jam_t > 0:   # jammed: it only steams
			if rng.randf() < dt * 10: puff(muzzle(p) + Vector2(0, -8), Color.WHITE, 0.7)
		elif cw.has("beat"): pass   # Pots & Pans Drum Kit: one tap, one hit (user: holding it like a machine gun fought the beat)
		elif p.inp.fire and p.fire_cd <= 0 and p.dash_t <= 0: fire_weapon(p)
	if p.fire_was and not p.inp.fire and not guest: _pop_all_jelly(p)   # letting go of fire pops the chef's jelly beans
	p.fire_was = p.inp.fire
	p.melee_cd -= dt
	_find_interact(p)
	if p.inp.use and p.act != null: _do_interact(p, p.act)
	p.inp.use = false
	check_exit(p)

## Yuki's dash slices every veggie she passes through.
func _yuki_dash_cut(p: Player) -> void:
	for e in enemies:
		if e.dead or e.state == "spawn" or p.dash_hit.has(e): continue
		if (p.pos + Vector2(0, -14)).distance_to(e.pos + Vector2(0, -e.r)) < e.r + 18:
			p.dash_hit[e] = true; damage_enemy(e, 2.2 * p.dmg_mul, p.dash_dir, false, p); sfx("slice"); story_add("slice")
			add_part({"pos": e.pos + Vector2(0, -e.r), "type": "slash", "size": e.r * 3, "life": 0.22, "rot": p.dash_dir.angle(), "col": Color.WHITE})

## Each weapon keeps its own cooldown (user): switching away from a slow one (the Cardboard Chef Cutout waits 4 s)
## no longer stops the next weapon firing, and switching back does not skip the wait.
func _switch(p: Player, i: int) -> void:
	_stash(p); p.wi = i; _unstash(p)

func _stash(p: Player) -> void:
	var k: String = p.weapons[p.wi]
	p.cds[k] = t + p.fire_cd

func _unstash(p: Player) -> void:
	var k: String = p.weapons[p.wi]
	p.fire_cd = maxf(0.0, p.cds.get(k, 0.0) - t)

func max_weapons(p: Player) -> int:
	return (3 if p.ch == "gusto" else 2) + perk("holster")

## The weapon a shot really uses: the held one while the chef can pay for it, else "" (the fire button chops).
## The free starter fires only from the hand (user: Rosa's Cream Piper kept firing on empty from the bag).
func shot_weapon(p: Player) -> String:
	var k: String = p.weapons[p.wi]
	return k if p.energy >= shot_cost(k, p) and (not D.WEAPONS[k].has("tip") or stats.coins >= 1) else ""

## Energy per shot after the Energy Saver perk (and chef p's Eco Burner on it).
func shot_cost(k: String, p = null) -> float:
	return D.shot_cost(k) * pow(0.8, perk("saver")) * (1.0 - D.MODS.eco.v if has_mod(p, k, "eco") else 1.0) * (1.0 - pair_v(p, k, "energy"))

## Melee: with nothing to shoot, the fire button swings the chef's kitchen tool (D.MELEE) at the nearest veggie or
## boss in reach (at the air where it aims if none is); each hit gives back D.MELEE_ENERGY. The host swings for every chef.
func _melee(p: Player) -> void:
	if p.melee_cd > 0 or p.dash_t > 0 or guest: return
	var eye: Vector2 = p.pos + Vector2(0, -16)
	var best = null
	var bd = D.MELEE_REACH
	for e in enemies:
		if e.dead or e.state == "spawn" or e.charm_t > 0: continue
		var d = eye.distance_to(e.pos + Vector2(0, -e.r)) - e.r
		if d < bd: bd = d; best = e
	var bc = Vector2(boss.pos.x, boss.pos.y - boss.r) if boss != null else Vector2.ZERO
	var on_boss = best == null and boss_hittable() and eye.distance_to(bc) - boss.r < D.MELEE_REACH
	if best == null and not on_boss:   # a swing at the air
		p.melee_cd = D.MELEE_CD; sfx("whoosh")
		add_part({"pos": eye + Vector2.from_angle(p.aim) * 24, "type": "slash", "size": 50.0, "life": 0.2, "rot": p.aim, "col": Color(D.CHARS[p.ch].col).lightened(0.45)})
		return
	var tp: Vector2 = bc if on_boss else best.pos + Vector2(0, -best.r)
	var dir = (tp - eye).normalized()
	var dmg = D.MELEE_DMG * p.dmg_mul * (2.0 if pw(p, "power") else 1.0) * (1.0 + 0.25 * fi) * (1 + perk("heavy"))
	if on_boss: Bosses.damage(self, dmg, false, false, p)
	else: damage_enemy(best, dmg, dir, false, p)
	p.melee_cd = D.MELEE_CD
	p.energy = minf(p.max_energy, p.energy + D.MELEE_ENERGY * (1 + perk("heavy")))
	sfx(D.MELEE.get(p.ch, {"sfx": "bonk"}).sfx)
	add_part({"pos": eye + dir * 24, "type": "slash", "size": 50.0, "life": 0.2, "rot": dir.angle(), "col": Color(D.CHARS[p.ch].col).lightened(0.45)})
	add_shake(2)

## Weapons the Chaos Cookbook never turns to: they need the gun held (charge, heat, spin, a held shield...) or aren't shots.
const CHAOS_SKIP = ["replay", "beat", "melee", "charge", "beam", "katana", "guard", "vac", "mag", "tip", "heat", "spin", "drone", "turret", "cooker", "decoy", "whip", "dynamo", "chaos", "puppet", "brush"]

## `page`: a Chaos Cookbook shot fired as that weapon (its own speed and look, the book's level, D.ENERGY_PER_SEC[5]).
func fire_weapon(p: Player, page := "") -> void:
	var wk = page if page != "" else shot_weapon(p)
	if wk == "": return
	var chr = room.challenge if room.challenge != null and room.challenge.state == "running" and room.challenge.kind == "ammo" else null
	if chr != null and page == "":   # Short on Ammo: the shot is paid from the tank (a free one 1); empty, a moment for the shots in the air
		chr.spent += maxf(1.0, shot_cost(wk))
		if chr.spent >= D.CHALLENGES.ammo.energy: chr.t = minf(chr.t, 2.5)
	var w: Dictionary = D.WEAPONS[wk]
	if w.has("chaos"):   # Chaos Cookbook: a random page each shot (each page never fired before this run charges it); evolved, two rare-or-better pages
		var evo_on: bool = evolved(p, "cookbook")
		var pool = D.WEAPONS.keys().filter(func(k): return CHAOS_SKIP.all(func(s): return not D.WEAPONS[k].has(s)) and (not evo_on or D.WEAPONS[k].tier >= 2) and not is_cursed(k))
		for i in (w.chaos.evo if evo_on else 1):
			var pk: String = pool.pick_random()
			if not p.pages.has(pk): p.pages[pk] = true; evo_add(p, "cookbook", 1.0)
			fire_weapon(p, pk)
		return
	var mk: String = p.weapons[p.wi] if page != "" else wk   # the weapon whose level and attachments count (a page: the book)
	var cost = (D.ENERGY_PER_SEC[5] / w.rate * pow(0.8, perk("saver")) / (2.0 if evolved(p, "cookbook") else 1.0)) if page != "" else shot_cost(wk, p)
	p.energy = maxf(0.0, p.energy - cost)   # a slow Chaos Cookbook page can cost more than the book showed
	if cost > 0 and p.energy < cost:
		float_text(p.pos + Vector2(0, -84), "OUT OF ENERGY!", Color("#4fc3ff"), 1.2, 17); sfx("deny")
	if w.has("tip"): stats.coins -= 1   # Tip Flipper: the shot is a tip (it lands where it stops, to pick back up)
	var spin_k: float = lerpf(w.spin.min, 1.0, p.spin) if w.has("spin") else 1.0
	p.fire_cd = 1.0 / (w.rate * spin_k * p.rate_mul * lv_rate(p, mk) * (2.0 if pw(p, "rapid") else 1.0) * (3.0 if p.ult_kind == "sugar" else 1.0) * (1.0 + w.crepe.rate * mini(p.crepe_n, w.crepe.n - 1) if w.has("crepe") else 1.0))
	var extra = 2 if pw(p, "spread") else 0
	var n: int = w.count + p.multishot + extra
	var luck: float = float(w.count) / n
	var fan: float = w.get("fan", 0.0) + p.multishot * 0.2 + extra * 0.16   # wide enough that both rarely hit one veggie
	var dmul: float = p.dmg_mul * (2.0 if pw(p, "power") else 1.0) * lv_dmg(p, mk) * (D.WEAPONS.cookbook.chaos.mul if page != "" else 1.0)
	if n > w.count: dmul *= (w.count + D.EXTRA_SHOT_DMG * (n - w.count)) / float(n)   # extra projectiles share the damage
	var rmul: float = p.bullet_scale * (1.25 if pw(p, "power") else 1.0) * (1.0 + D.MODS.barrel.v if has_mod(p, mk, "barrel") else 1.0) * (1.0 + pair_v(p, mk, "size"))
	if has_mod(p, mk, "twin"): n += D.MODS.twin.v; fan += 0.2   # after the share above: a full-power shot
	if holds_mythic(p): dmul *= D.MYTHIC_DMG; rmul *= D.MYTHIC_SIZE
	var hand: Vector2 = muzzle(p)
	if w.has("heat"):   # espresso: hotter shots hit harder; full heat jams it
		dmul *= 1.0 + 0.6 * p.heat
		p.heat += w.heat.per
		if p.heat >= 1.0:
			p.heat = 1.0; p.jam_t = w.heat.jam; sfx("deny")
			float_text(p.pos + Vector2(0, -84), "OVERHEATED!", Color("#ff7a2f"), 1.0, 17)
			for i in 6: puff(hand + Vector2(rng.randf_range(-10, 10), -8), Color.WHITE, 1.0)
	var ck = 1.0
	if w.has("charge"):
		ck = clampf(p.charge / w.charge, 0.15, 1.0); p.charge = 0.0
		dmul *= ck; rmul *= 0.5 + 0.7 * ck
	var hot = false
	if w.has("mag"):   # Spice Rack Revolver: six in the cylinder, then a reload
		if p.ammo <= 0: p.ammo = w.mag.n
		p.ammo -= 1; hot = p.hot; p.hot = false
		if p.ammo <= 0: p.reload_t = w.mag.reload; p.reload_try = false
	if w.has("streak"):   # Hot Streak Skillet: the combo heats it up
		var sk: float = minf(combo, w.streak.max) / float(w.streak.max)
		dmul *= 1.0 + w.streak.mul * sk; rmul *= 1.0 + 0.5 * sk
	if w.has("coin"):   # Coin-Op Cannon: a tip a shot; broke, it only spits
		if stats.coins > 0:
			stats.coins -= 1; sfx("coin")
			add_part({"pos": p.pos + Vector2(0, -40), "vel": Vector2(rng.randf_range(-40, 40), -140), "type": "star", "size": 4.0, "life": 0.4, "col": Color("#ffcf3a")})
		else:
			dmul *= w.coin.broke; rmul *= 0.5; _curse_say(p, "BROKE! NO TIPS")
	if w.has("stonks"): dmul *= 1.0 + p.stonks   # Stonks Soup Ladle: the gains its kills bought
	if w.has("feed"):   # Sourdough Starter: fed by this floor's kills
		var fk: float = minf(w.feed.max, p.dough * w.feed.per)
		dmul *= 1.0 + fk; rmul *= 1.0 + 0.4 * fk / w.feed.max
	var onbeat = false
	if w.has("beat"):   # Pots & Pans Drum Kit: a fresh tap near the beat (evolved: a beat twice as wide) hits harder and counts toward the CRASH
		var per: float = 60.0 / w.beat.bpm
		var ph: float = fmod(t, per)
		onbeat = p.beat_tap and minf(ph, per - ph) <= w.beat.win * (2.0 if evolved(p, "drum") else 1.0)
		if p.beat_tap and not onbeat: p.beat_n = 0   # an off-beat tap breaks the run (held fire doesn't count either way)
		p.beat_tap = false; p.shot_t = t
		if onbeat: dmul *= w.beat.mul; rmul *= 1.35; p.beat_n += 1
	var stars_on: int = p.stars if w.has("stars") else 0   # Michelin Star Wand
	if stars_on >= 2: n += w.stars.fork; fan = maxf(fan, w.stars.fan)   # two stars: three full shots
	if w.has("dynamo"):   # Egg Beater Dynamo: the wind-up goes into this shot
		dmul *= 1.0 + w.dynamo.mul * p.wind; rmul *= 1.0 + 0.6 * p.wind; p.wind = 0.0
	if w.has("fury"):   # Dragon Chili Breath: the fire builds; when it peaks a dragon's fireball roars out too
		p.heat_n += 1
		if p.heat_n >= w.fury.n:
			p.heat_n = 0
			var fb = Bullet.new()
			fb.pos = hand; fb.vel = Vector2.from_angle(p.aim) * 380.0; fb.r = w.r * w.fury.giant; fb.r0 = fb.r; fb.dmg = w.fury.dmg * dmul; fb.dmg_mul = dmul
			fb.life = 1.1; fb.kind = "orb"; fb.key = "dragon"; fb.col = Color(w.col); fb.pierce = 99; fb.owner = p; fb.rot = p.aim
			fb.w = {"col": w.col, "giant": w.fury.giant, "burn": w.burn, "explode": {"r": w.fury.r, "dmg": w.fury.dmg}}
			pbul.append(fb); sfx("roar"); add_shake(6)
			float_text(p.pos + Vector2(0, -90), "DRAGON FIRE!", Color("#ff3d6e"), 1.2, 22)
	if w.has("gains") and p.swole_t > 0:   # Protein Shaker: SWOLE, so the shots are punches
		_swole_punch(p, w, dmul, rmul)
		return
	if w.has("strike"): _call_meteors(p, w, n, dmul, rmul, hand)
	elif w.has("beam"):
		if w.beam.has("bounce"): _mirror_beam(p, w, dmul, rmul, hand)
		else: _fire_beam(p, w, dmul, rmul, hand)
	elif w.has("whip"): _crack_whip(p, w, dmul, rmul, hand)
	elif w.has("guard"): _lid_release(p, w, dmul, rmul)
	elif w.has("katana"): _katana(p, w, dmul, rmul)
	elif w.has("swing"): _swing(p, w, dmul, rmul)
	elif w.has("slam"): _slam(p, w, dmul, rmul)
	elif w.has("rush"): _rush(p, w, dmul, rmul)
	elif w.has("flail"): _flail(p, w, dmul, rmul)
	elif w.has("drone") or w.has("turret") or w.has("cooker") or w.has("decoy"): _deploy_drone(p, w, dmul)
	elif w.has("vac"): _vac(p, w, dmul, rmul, hand)
	elif w.has("brush"): _brush(p, w, dmul)
	else:
		var giant: bool = w.has("crepe") and p.crepe_n >= w.crepe.n   # Crepe Shuriken: 3 catches in a row, one giant crepe
		if giant:
			n = 1; p.crepe_n = 0; sfx("legendary")
			float_text(p.pos + Vector2(0, -90), "GIANT CREPE!", Color("#ffcf7a"), 1.2, 22)
		if w.kind == "sprinkle": p.sprinkle_i += 1
		for i in n:
			var a = p.aim + (fan * (float(i) / (n - 1) - 0.5) if n > 1 else 0.0) + rng.randf_range(-w.spread, w.spread)
			var b = Bullet.new()
			b.pos = hand; b.vel = Vector2.from_angle(a) * w.speed * rng.randf_range(0.92, 1.05); b.r = w.r * rmul; b.r0 = b.r
			b.dmg = w.dmg * dmul; b.dmg_mul = dmul; b.luck = luck; b.life = w.life * rng.randf_range(0.9, 1.1); b.kind = w.kind; b.key = wk; b.w = w
			b.col = Color(D.SPRINKLES[p.sprinkle_i % D.SPRINKLES.size()]) if w.kind == "sprinkle" else Color(w.col)   # one colour a shot, in order (user: random ones hardly ever made a rainbow)
			b.pierce = w.get("pierce", 0) + p.pierce; b.bounce = w.get("bounce", 0) + (1 if p.ch == "mei" else 0); b.rot = a; b.ang = a; b.owner = p
			if p.mods.has(mk): _mod_shot(p, mk, b)
			_pair_shot(p, mk, b)
			if p.skin != "" and wk == D.CHARS[p.ch].weapon: b.skin = p.skin; b.col = D.skin_col(p, b.col)
			if w.has("duo"):   # salt, pepper, salt, pepper...
				p.duo_n += 1
				if p.duo_n % 2 == 0: b.key = "duo_pepper"; b.col = Color("#4a3a40")
			if hot: b.w = w.merged({"crit": 1.0}, true); b.col = Color("#ffd23d")
			if giant: b.w = w.merged({"giant": w.crepe.giant}, true); b.r *= w.crepe.giant; b.r0 = b.r; b.dmg *= w.crepe.mul
			if w.has("pantry"):   # Pantry Cannon: the next kind of ingredient the team holds (none: plain crumbs); nothing is used up
				var have = D.INGREDIENTS.keys().filter(func(ik): return int(pantry().get(ik, 0)) > 0)
				for j in mini(have.size(), 2 if evolved(p, "pantry") else 1):   # Bottomless Pantry: two kinds in one shot
					var ik: String = have[p.duo_n % have.size()]
					var fx: Dictionary = w.pantry[ik]
					p.duo_n += 1
					if j == 0: b.key = "pantry_" + ik; b.col = Color(D.INGREDIENTS[ik].col)
					b.w = b.w.merged(fx, true)
					b.bounce += fx.get("bounce", 0); b.pierce += fx.get("pierce", 0); b.dmg *= fx.get("mul", 1.0)
			if w.has("streak") and combo >= w.streak.burn: b.w = w.merged({"burn": {"t": 2.0, "dps": 1.5}}, true)
			if onbeat: b.w = b.w.merged({"dung": true}, true); b.col = Color("#fff4c8")
			if stars_on >= 1: b.pierce += w.stars.pierce
			if stars_on >= 3: b.w = b.w.merged({"starburst": true}, true)
			if stars_on >= 4: b.w = b.w.merged({"homing": 6.0}, true)   # Golden Star Wand: the fourth star
			if w.has("lob"):   # thrown in an arc over walls and veggies; lands on the veggie it's aimed at (or a spot ahead)
				var dir = Vector2.from_angle(a)
				var tg = nearest_foe(hand + dir * 200, 170)
				var dist: float = clampf((tg - hand).dot(dir) if tg != null else 240.0, w.lob.min, w.lob.max)
				b.vel = dir * dist / w.lob.t; b.life = w.lob.t
			if w.has("fortune"):
				var f: Dictionary = D.FORTUNES[rng.randi() % D.FORTUNES.size()]
				b.w = w.merged(f, true); b.col = Color(f.col)
			if w.has("charge") and w.has("explode"):
				b.w = w.duplicate(true); b.w.explode.r *= 0.4 + 0.6 * ck
			if w.has("lag"):   # Lag Spike Bagel: every shot of one lag window hangs in the air till it ends, then they all go
				if p.lag_t <= t:
					p.lag_t = t + w.lag.t
					float_text(p.pos + Vector2(0, -90), "LAG!", Color("#c8d0da"), 0.7, 18)
				b.lag_until = p.lag_t
			if w.has("ohio"): _ohio_shot(p, b, w)
			if w.has("portal") and _gates(p).size() + pbul.filter(func(q): return q.gate and q.owner == p).size() < 2:   # a portal is missing: this one opens it
				b.gate = true; b.ported = true; b.life = w.portal.place
			if w.has("fusion"): _fuse_shot(p, b)
			if w.has("bola"):   # String Cheese Bolas: a second ball, flying apart from the first (fully apart after 0.25 s)
				var side: Vector2 = Vector2.from_angle(a + PI / 2) * w.bola.w / 0.5
				var m = Bullet.new()
				m.pos = b.pos; m.vel = b.vel - side; m.r = b.r; m.r0 = b.r; m.dmg = b.dmg; m.dmg_mul = dmul; m.life = b.life; m.kind = b.kind; m.key = wk; m.w = w
				m.col = b.col; m.pierce = b.pierce; m.rot = a; m.owner = p
				b.vel += side; b.mate = m; m.mate = b; b.cut = {}
				pbul.append(m)
			pbul.append(b)
			if w.has("puppet"): _puppet_shots(p, b, hand)
			if carries(p, "yesterday"):   # Yesterday's Special, held or not (user): each ghost fires this same shot from this same spot, `delay` later
				p.shot_log.append(t)
				var rp: Dictionary = D.WEAPONS.yesterday.replay
				for d in (rp.evo if evolved(p, "yesterday") else rp.delay):
					var c = Bullet.new()
					c.pos = b.pos; c.vel = b.vel; c.r = b.r; c.r0 = b.r; c.dmg = b.dmg; c.dmg_mul = b.dmg_mul; c.life = b.life; c.kind = b.kind; c.key = "yesterday_ghost"
					c.w = b.w; c.col = b.col; c.pierce = b.pierce; c.bounce = b.bounce; c.rot = b.rot; c.ang = b.ang; c.owner = p
					later(d, _echo_shot.bind(c, room))
			if w.has("echo"):   # Double Boiler: the same shot again, from the same spot, a moment later
				var c = Bullet.new()
				c.pos = b.pos; c.vel = b.vel; c.r = b.r; c.r0 = b.r; c.dmg = b.dmg * w.echo.mul; c.dmg_mul = dmul * w.echo.mul; c.life = b.life; c.kind = b.kind; c.key = "boiler_ghost"
				c.w = w; c.col = b.col; c.pierce = b.pierce; c.bounce = b.bounce; c.rot = b.rot; c.ang = b.ang; c.owner = p
				later(w.echo.delay, _echo_shot.bind(c, room))
	if onbeat:
		sfx("clang"); add_shake(3)
		add_part({"pos": p.pos + Vector2(0, 4), "type": "ring", "size": 40.0, "life": 0.25, "col": Color("#ffe28a")})
		if p.beat_n >= drum_n(p): p.beat_n = 0; _drum_crash(p, w, dmul / w.beat.mul)
	p.recoil = w.kick; p.muzzle_t = 0.0 if w.has("melee") else 0.06   # a melee weapon's swing reads p.recoil
	if w.has("shake") and p == me: add_shake(w.shake * ck)
	elif p == me and w.get("kick", 0.0) >= 5.0 and not w.has("melee"): add_shake(w.kick * 0.25)   # heavy guns thump the screen a little
	if pw(p, "rapid"): add_part({"pos": hand, "vel": Vector2(cos(p.aim) * 60 + rng.randf_range(-30, 30), -rng.randf_range(40, 90)), "type": "ember", "size": rng.randf_range(2, 3.5), "life": 0.35, "col": Color("#ff7a2f"), "drag": 1.0})
	for i in 3: add_part({"pos": hand, "vel": Vector2.from_angle(p.aim) * rng.randf_range(40, 140) + Vector2(rng.randf_range(-30, 30), rng.randf_range(-30, 30)), "type": "dot", "size": rng.randf_range(2, 4), "life": 0.2, "col": Color(w.col)})
	if w.sfx != "": sfx(w.sfx)

## Chili meteors: mark the veggie nearest the aim (or a spot ahead), then drop one meteor per shot around it.
func _call_meteors(p: Player, w: Dictionary, n: int, dmul: float, rmul: float, hand: Vector2) -> void:
	var ahead: Vector2 = hand + Vector2.from_angle(p.aim) * 240
	var tg = nearest_foe(ahead, 280)
	var c: Vector2 = (tg + Vector2(0, 14)) if tg != null else ahead + Vector2(0, 18)
	p.meteor_n += 1
	if w.strike.has("giant") and p.meteor_n % w.strike.giant.every == 0:   # every 4th call: one giant meteor
		var gd: float = w.strike.delay + 0.3
		strikes.append({"pos": c, "t": gd, "dur": gd, "r": w.strike.r * rmul * w.strike.giant.r, "dmg": w.dmg * dmul * w.strike.giant.mul, "owner": p, "w": w, "big": w.strike.giant.r})
		float_text(c + Vector2(0, -60), "METEOR!", Color("#ff6a2a"), 1.0, 22)
		return
	for i in n:
		var off = Vector2.ZERO if i == 0 else Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(30, 75)
		var dur: float = w.strike.delay + i * 0.14
		strikes.append({"pos": c + off, "t": dur, "dur": dur, "r": w.strike.r * rmul, "dmg": w.dmg * dmul, "owner": p, "w": w})

func update_strikes(dt: float) -> void:
	for i in range(strikes.size() - 1, -1, -1):
		var s: Dictionary = strikes[i]
		s.t -= dt
		if s.t > 0: continue
		strikes.remove_at(i)
		var c: Vector2 = s.pos + Vector2(0, -10)
		explode_at(c, s.r, s.dmg, Color("#ff5a2a"), s.owner)
		if s.has("big"): add_shake(9); sfx("boom")
		if s.w.has("lava") and s.owner != null:   # a lava pool that keeps burning veggies (drawn on the floor)
			var lv: Dictionary = s.w.lava
			var nb = Bullet.new()
			nb.pos = s.pos; nb.vel = Vector2.ZERO; nb.r = lv.r * s.get("big", 1.0); nb.r0 = nb.r
			nb.dmg = lv.dps * lv.repeat * s.owner.dmg_mul; nb.dmg_mul = s.owner.dmg_mul; nb.life = lv.t; nb.kind = "puddle"; nb.key = "meteor_puddle"
			nb.col = Color("#ff5a2a"); nb.pierce = 999; nb.owner = s.owner; nb.w = {"col": "#ff5a2a", "repeat": lv.repeat, "lava": true, "burn": s.w.burn}
			pbul.append(nb)
		for e in enemies:
			if not e.dead and c.distance_to(e.pos + Vector2(0, -e.r)) < s.r + e.r:
				e.burn_t = s.w.burn.t; e.burn_dps = maxf(e.burn_dps, s.w.burn.dps * s.owner.dmg_mul)
		for k in 10: add_part({"pos": c, "vel": Vector2(rng.randf_range(-200, 200), rng.randf_range(-260, -60)), "type": "ember", "size": rng.randf_range(2.5, 4.5), "life": rng.randf_range(0.4, 0.8), "col": [Color("#ff7a2f"), Color("#ffd24a"), Color("#ef4b3f")].pick_random(), "drag": 1.5})

## Where shots leave the gun (Puppet.muzzle), pulled back out of a wall the barrel pokes into, and back to a
## veggie (or the boss) standing between the chef and the tip, so point-blank shots still hit it.
func muzzle(p) -> Vector2:
	var base: Vector2 = p.pos + Vector2(0, -18)
	var d: Vector2 = Puppet.muzzle(p) - base
	var m: Vector2 = base + d.limit_length(maxf(0.0, ray_len(base, d.angle(), d.length() + 12.0) - 12.0))
	var targets = []
	for e in enemies:
		if not e.dead and e.state != "spawn": targets.append([e.pos + Vector2(0, -e.r), e.r])
	if boss_hittable(): targets.append([Vector2(boss.pos.x, boss.pos.y - boss.r), boss.r * 0.9])
	for t in targets:
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(t[0], base, m)
		if q.distance_to(t[0]) < t[1] and base.distance_to(q) < base.distance_to(m): m = q
	return m

## How far a straight line goes before it meets a wall.
func ray_len(from: Vector2, a: float, max_l: float) -> float:
	var d = Vector2.from_angle(a)
	var l = 0.0
	while l < max_l:
		l += 12
		var q = from + d * l
		if room.solid(int(floor(q.x / T)), int(floor(q.y / T))): return l
	return max_l

## Microwave ray: one damage tick along the whole beam; each tick heats the veggie so the next one hits harder.
func _fire_beam(p: Player, w: Dictionary, dmul: float, rmul: float, hand: Vector2) -> void:
	var dir = Vector2.from_angle(p.aim)
	var l = ray_len(hand, p.aim, w.beam.len)
	var hw: float = w.beam.w * rmul
	for e in enemies:
		if e.dead or e.state == "spawn": continue
		var c: Vector2 = e.pos + Vector2(0, -e.r)
		if c.distance_to(hand + dir * clampf((c - hand).dot(dir), 0, l)) < e.r + hw:
			e.heat = minf(20.0, e.heat + 1)
			damage_enemy(e, w.dmg * dmul * (1 + e.heat * 0.08), Vector2.ZERO, false, p, true)
	if boss_hittable():
		var bc = Vector2(boss.pos.x, boss.pos.y - boss.r)
		if bc.distance_to(hand + dir * clampf((bc - hand).dot(dir), 0, l)) < boss.r * 0.9 + hw: Bosses.damage(self, w.dmg * dmul * 1.8, false, true, p)
	if p.beam_t <= 0: sfx("rail")
	elif rng.randf() < 0.25: sfx("fizz")
	p.beam_t = 0.15; p.beam_len = l

## The path of a beam that bounces off walls: where it starts, every bounce, where it ends. The guest's screen
## draws it from the same room, so only the beam's length needs sending.
func beam_path(from: Vector2, a: float, max_l: float, bounces: int) -> PackedVector2Array:
	var pts = PackedVector2Array([from])
	var d = Vector2.from_angle(a)
	var q = from
	var l = 0.0
	while l < max_l:
		var n = q + d * 6.0
		l += 6.0
		if not room.solid(int(floor(n.x / T)), int(floor(n.y / T))):
			q = n; continue
		if bounces <= 0: break
		bounces -= 1; pts.append(q)
		var flip = false
		if room.solid(int(floor(n.x / T)), int(floor(q.y / T))): d.x = -d.x; flip = true
		if room.solid(int(floor(q.x / T)), int(floor(n.y / T))): d.y = -d.y; flip = true
		if not flip: d = -d   # straight into a corner: back the way it came
	pts.append(q)
	return pts

## Mirror Glaze Beam: one damage tick along every leg of the bouncing beam, each leg 25% harder than the one before.
## A veggie is hit once a tick, however many legs cross it.
func _mirror_beam(p: Player, w: Dictionary, dmul: float, rmul: float, hand: Vector2) -> void:
	for a in mirror_aims(p):
		_mirror_ray(p, w, dmul, rmul, hand, a)
	if p.beam_t <= 0: sfx("rail")
	p.beam_t = 0.15; p.beam_len = w.beam.len

## The mirror beam's aims: one, or three (and D.EVO_BOUNCE more bounces) once it's evolved.
func mirror_aims(p) -> Array:
	return [p.aim - 0.3, p.aim, p.aim + 0.3] if p.evolved.has("mirror") else [p.aim]

func _mirror_ray(p: Player, w: Dictionary, dmul: float, rmul: float, hand: Vector2, aim: float) -> void:
	var pts = beam_path(hand, aim, w.beam.len, w.beam.bounce + (D.EVO_BOUNCE if evolved(p, "mirror") else 0))
	var hw: float = w.beam.w * rmul
	var hit = {}
	for i in pts.size() - 1:
		var dmg: float = w.dmg * dmul * (1.0 + w.beam.step * i)
		for e in enemies:
			if e.dead or e.state == "spawn" or hit.has(e): continue
			var c: Vector2 = e.pos + Vector2(0, -e.r)
			if c.distance_to(Geometry2D.get_closest_point_to_segment(c, pts[i], pts[i + 1])) < e.r + hw:
				hit[e] = true; damage_enemy(e, dmg, Vector2.ZERO, false, p, true)
		if boss_hittable() and not hit.has("boss"):
			var bc = Vector2(boss.pos.x, boss.pos.y - boss.r)
			if bc.distance_to(Geometry2D.get_closest_point_to_segment(bc, pts[i], pts[i + 1])) < boss.r * 0.9 + hw:
				hit["boss"] = true; Bosses.damage(self, dmg * 1.8, false, true, p)
	if not hit.is_empty(): evo_add(p, "mirror", 1.0 / w.rate)   # seconds the beam spends on veggies (user: bounces were out of reach with auto-aim)

## Pop-Up Toaster: a buttery blast where the toast lands, and the chef pops up there (if there's room to stand).
func _toast_hop(b: Bullet) -> void:
	var p = b.owner
	explode_at(b.pos, b.w.hop.r, b.w.hop.dmg * b.dmg_mul, b.col, p, 0.0, false)
	if p == null or p.dead or p.ult_seq != null: return
	var to: Vector2 = b.pos + Vector2(0, 14)   # the toast flies at shot height; the chef stands on the floor under it
	if not World.box_free(room, to, p.r, D.FOOT_RY): return
	for i in 3: puff(p.pos + Vector2(rng.randf_range(-12, 12), -10), Color.WHITE, 0.8)   # a puff where the chef left
	p.pos = to; p.vel = Vector2.ZERO; p.iframes = maxf(p.iframes, 0.3); p.warp += 1; p.remote_t = 0.0

## Pizza drones are turrets that follow their chef; salt shakers stay where they're planted. At the cap, firing
## refreshes the oldest one instead (a shaker also moves to the chef's feet).
func _deploy_drone(p: Player, w: Dictionary, dmul = 1.0) -> void:
	var kind = "drone" if w.has("drone") else ("cooker" if w.has("cooker") else ("decoy" if w.has("decoy") else "shaker"))
	var cfg: Dictionary = w.drone if w.has("drone") else (w.cooker if w.has("cooker") else (w.decoy if w.has("decoy") else w.turret))
	var spot: Vector2 = p.pos
	if kind == "cooker" or kind == "decoy": spot += Vector2.from_angle(p.aim) * maxf(0.0, ray_len(p.pos, p.aim, cfg.dist + 30.0) - 30.0)   # set down ahead, short of a wall
	var mine = []
	for tt in turrets:
		if tt.get("kind", "") == kind and tt.owner == p: mine.append(tt)
	if mine.size() >= cfg.max:
		var old = mine[0]
		for tt in mine:
			if tt.t < old.t: old = tt
		if kind == "decoy": old.t = 0.0   # the old cutout bursts, and a new one goes up
		else:
			old.t = old.max
			if kind != "drone": old.pos = spot
			return
	turrets.append({"kind": kind, "pos": spot, "t": cfg.life, "max": cfg.life, "cd": 0.3, "recoil": 0.0, "owner": p, "ang": rng.randf() * TAU,
		"dmg": w.dmg * dmul, "hp": cfg.get("hp", 0), "inv": 0.0})
	for i in 6: puff(p.pos + Vector2(rng.randf_range(-16, 16), -50 if kind == "drone" else -16), Color.WHITE, 0.8)

func hurt_player(p: Player, dmg: int, src: Vector2) -> bool:
	if p.iframes > 0 or p.dash_t > 0 or state != "play" or p.dead or arena.get("god", false) or p.swole_t > 0: return false
	if p.ult_kind == "sugar" or p.ult_seq != null: return false
	if pw(p, "shield") and p.shield_hits > 0:
		p.shield_hits -= 1; p.iframes = 0.7; sfx("clang"); buzz_for(p, 25)
		if p == me: add_shake(4)
		float_text(p.pos + Vector2(0, -70), "BLOCKED!", Color("#cfe8ff"), 0.7, 16)
		for i in 8: add_part({"pos": p.pos + Vector2(0, -24), "vel": Vector2(rng.randf_range(-160, 160), rng.randf_range(-160, 160)), "type": "star", "size": rng.randf_range(3, 6), "life": 0.35, "col": Color.WHITE})
		if p.shield_hits <= 0: p.pw.shield = 0.0
		return true
	if room.challenge and room.challenge.state == "running" and room.challenge.kind in ["survive", "hot"]: _end_challenge(false)
	if p.mitt:   # Oven Mitts
		p.mitt = false; p.iframes = 0.7; sfx("clang")
		float_text(p.pos + Vector2(0, -70), "MITTS!", Color("#cfe8ff"), 0.8, 16)
		return true
	p.hp -= dmg; p.iframes = 1.0; sfx("hurt"); floor_hit = true
	p.hurt_log.append([t, dmg])
	if p.stonks > 0:   # Stonks Soup Ladle: a hit crashes the market
		p.stonks *= 0.5
		float_text(p.pos + Vector2(0, -104), "NOT STONKS", Color("#ff5a4a"), 1.0, 18)
		for i in 6: add_part({"pos": p.pos + Vector2(rng.randf_range(-20, 20), -60), "vel": Vector2(0, 160), "type": "dot", "size": 3.0, "life": 0.5, "col": Color("#ff5a4a")})
	if p.wi < p.weapons.size() and p.weapons[p.wi] == "skillissue": _skill_issue(p, src)
	if p.stars > 0 and (not evolved(p, "michelin") or rng.randf() < 0.5):   # Michelin Star Wand: a hit costs a star (evolved: half the time)
		p.stars -= 1; p.star_hits = 0
		if D.WEAPONS[p.weapons[p.wi]].has("stars"): float_text(p.pos + Vector2(0, -100), "STAR LOST", Color("#ffd23d"), 1.0, 16)
	p.star_hits = 0
	if p == me:
		add_shake(9); hitstop = 0.05; hurt_flash = 0.35; Haptic.buzz(70 if p.hp > 2 else 140)
	elif Lan.role == "host": Lan.send(["fx", "hurt", p.hp <= 2, (p.pos - src).normalized() * 320])
	p.vel += (p.pos - src).normalized() * 320
	if p.hp <= 2: float_text(p.pos + Vector2(0, -70), D.QUIPS_HURT.pick_random(), Color("#ff6a5e"), 0.8, 18)   # a low-health warning, not every hit
	juice(p.pos + Vector2(0, -20), Color.WHITE, 6, 0.7)
	if p.hp <= 0 and perk("second") > 0 and not p.second_used:   # Second Chance
		p.second_used = true; p.hp = 2; p.spoil_hp = p.hp; p.iframes = 2.0; sfx("ready")
		float_text(p.pos + Vector2(0, -90), "SECOND CHANCE!", Color("#ffdf5a"), 1.6, 22)
		return true
	if p.hp <= 0 and p.weapons.has("phoenix") and not p.phoenix_used:   # Phoenix Pepper: rise from the ashes, once a run
		p.phoenix_used = true; p.hp = mini(4, p.max_hp); p.spoil_hp = p.hp; p.iframes = 2.5; sfx("legendary"); add_shake(8)
		explode_at(p.pos, 170.0, 10.0 * p.dmg_mul, Color("#ffcf3a"), p)
		float_text(p.pos + Vector2(0, -90), "REBORN FROM THE ASHES!", Color("#ffcf3a"), 1.8, 24)
		for i in 30: add_part({"pos": p.pos + Vector2(rng.randf_range(-24, 24), -rng.randf_range(0, 50)), "vel": Vector2(rng.randf_range(-60, 60), rng.randf_range(-260, -90)), "type": "ember", "size": rng.randf_range(2.5, 5), "life": rng.randf_range(0.6, 1.2), "col": Color("#ffcf3a") if i % 2 else Color("#ff6a2a"), "drag": 1.0})
		return true
	if p.hp <= 0 and p == me and Meta.phoenix_heart and not p.heart_used:   # the Store's Phoenix Heart: rise with full hearts, once a run (shortcut: the buyer's own chef only; a co-op guest's heart isn't sent to the host)
		p.heart_used = true; p.hp = p.max_hp; p.iframes = 3.0; sfx("legendary"); add_shake(10); white_flash = 0.6
		float_text(p.pos + Vector2(0, -90), "PHOENIX HEART!", Color("#ff7a3a"), 2.0, 26)
		for i in 40: add_part({"pos": p.pos + Vector2(rng.randf_range(-30, 30), -rng.randf_range(0, 60)), "vel": Vector2(rng.randf_range(-90, 90), rng.randf_range(-320, -110)), "type": "ember", "size": rng.randf_range(3, 6), "life": rng.randf_range(0.7, 1.4), "col": Color("#ff5a2a") if i % 3 else Color("#ffd23d"), "drag": 1.0})
		return true
	if p.hp <= 0:
		if players.size() > 1: _player_down(p)
		else: game_over()
	return true

func hurt_near(p: Vector2, rad: float, dmg: int, y_off = 0.0) -> void:
	for pl in players:
		if not pl.dead and (pl.pos + Vector2(0, -y_off)).distance_to(p) < rad: hurt_player(pl, dmg, p)

func _player_down(p: Player) -> void:
	p.dead = true; p.hp = 0; p.ko_t = 0.0; p.revive_t = 0.0; p.ult_t = 0.0; p.ult_kind = ""; p.ult_seq = null
	float_text(p.pos + Vector2(0, -84), "CHEF DOWN!", Color("#ff6a5e"), 1.4, 22); sfx("bossdie"); buzz_for(p, 200)
	var all_down = true
	for o in players:
		if not o.dead: all_down = false
	if all_down: game_over()

func revive(p: Player, hp = 2) -> void:
	p.dead = false; p.hp = mini(p.max_hp, hp); p.iframes = 2.0; p.revive_t = 0.0; p.ko_t = 0.0
	sfx("heal"); float_text(p.pos + Vector2(0, -86), "BACK ON THE LINE!", Color("#8fdcc8"), 1.4, 18)
	add_part({"pos": p.pos, "type": "wave", "size": 120.0, "life": 0.45, "col": Color("#8fdcc8")})
	for i in 12: add_part({"pos": p.pos + Vector2(rng.randf_range(-20, 20), -rng.randf_range(10, 40)), "vel": Vector2(0, rng.randf_range(-90, -40)), "type": "star", "size": rng.randf_range(3, 6), "life": 0.7, "col": Color("#8fdcc8")})

## Coco's Comfort Food: a cleared room heals every chef half a heart.
func _comfort_food() -> void:
	for q in players:
		if q.dead or q.hp >= q.max_hp: continue
		q.hp += 1
		float_text(q.pos + Vector2(0, -80), "COMFORT FOOD", Color("#ff9ac4"), 1.2, 16)
		for i in 8: add_part({"pos": q.pos + Vector2(rng.randf_range(-16, 16), -rng.randf_range(10, 40)), "vel": Vector2(0, rng.randf_range(-90, -40)), "type": "star", "size": rng.randf_range(3, 5), "life": 0.6, "col": Color("#ff9ac4")})
	sfx("heal")

func revive_all() -> void:
	for p in players:
		if p.dead and state == "play": revive(p)

func _update_revive(dt: float) -> void:
	for d in players:
		if not d.dead: continue
		d.ko_t += dt
		var helped = false
		for o in players:
			if not o.dead and o.pos.distance_to(d.pos) < 64: helped = true
		if helped:
			d.revive_t += dt
			if rng.randf() < dt * 12: add_part({"pos": d.pos + Vector2(rng.randf_range(-16, 16), -rng.randf_range(0, 30)), "vel": Vector2(0, -60), "type": "star", "size": rng.randf_range(2, 4), "life": 0.4, "col": Color("#8fdcc8")})
			if d.revive_t >= 2.2: revive(d)
		else: d.revive_t = maxf(0, d.revive_t - dt * 0.5)

func game_over() -> void:
	if state != "play": return
	if players.size() == 1 and autosave and not guest and Lan.role == "" and (arena.is_empty() or arena.has("overtime")) and not me.ad_used and Ads.can_show():
		state = "adoffer"; Meta.clear_run()   # cleared now: closing the app on the offer is no way out of the fall
		add_shake(12); buzz_all(260)
		ad_offer.emit()
		return
	_over()

## Out of hearts and the ad watched to the end: back up with half the hearts (at least one), once a run.
func ad_revive() -> void:
	if state != "adoffer": return
	state = "play"; me.ad_used = true
	me.hp = maxi(2, me.max_hp / 2); me.spoil_hp = me.hp; me.iframes = 3.0; sfx("legendary"); white_flash = 0.4
	float_text(me.pos + Vector2(0, -90), "BACK FOR SECONDS!", Color("#8fdcc8"), 2.0, 24)
	add_part({"pos": me.pos, "type": "wave", "size": 160.0, "life": 0.5, "col": Color("#8fdcc8")})
	save_run()

## The ad turned down, closed early or not there: the fall stands.
func ad_declined() -> void:
	if state == "adoffer": _over()

func _over() -> void:
	state = "over"; Snd.stop(); Snd.jingle("lose"); add_shake(12); buzz_all(260)
	if not guest and Lan.role == "" and arena.is_empty(): Meta.clear_run()   # a Test Kitchen death leaves the saved run alone
	if Lan.role == "host": Lan.send(["end", false, stats])
	get_tree().create_timer(1.2).timeout.connect(_emit_end.bind(false))

## run: the whole run won (the banner and fireworks); a chef's story mission ends quicker.
func victory(run = true) -> void:
	if state != "play": return
	state = "win"; Snd.stop(); Snd.jingle("win"); buzz_all(200)
	if not guest and Lan.role == "": Meta.clear_run()
	for i in 40: add_part({"pos": me.pos + Vector2(rng.randf_range(-120, 120), -rng.randf_range(40, 160)), "vel": Vector2(rng.randf_range(-60, 60), rng.randf_range(-60, 20)), "type": "star", "size": rng.randf_range(5, 9), "life": rng.randf_range(0.8, 1.6), "col": [Color("#ffdf5a"), Color("#ef4b3f"), Color("#8fdcc8"), Color.WHITE].pick_random()})
	if Lan.role == "host": Lan.send(["end", true, stats])
	if not run:
		get_tree().create_timer(1.4).timeout.connect(_emit_end.bind(true))
		return
	banner = {"title": "KITCHENS SAVED!", "sub": "Dinner is served!", "t": 0.0, "dur": 3.6, "col": Color("#ffdf5a")}   # user: winning should feel like it
	for i in 9: get_tree().create_timer(0.2 + i * 0.36).timeout.connect(_firework)
	get_tree().create_timer(3.8).timeout.connect(_emit_end.bind(true))

func _firework() -> void:
	var vs = get_viewport_rect().size / cam.zoom
	var c = cam.position + Vector2(rng.randf_range(-0.38, 0.38) * vs.x, rng.randf_range(-0.36, 0.05) * vs.y)
	var col: Color = [Color("#ffdf5a"), Color("#ef4b3f"), Color("#8fdcc8"), Color("#ff8ad8"), Color("#7fd0ff")].pick_random()
	add_part({"pos": c, "type": "ring", "size": 90.0, "life": 0.4, "col": col})
	for i in 22:
		add_part({"pos": c, "vel": Vector2.from_angle(i * TAU / 22) * rng.randf_range(170, 270), "type": "star", "size": rng.randf_range(4, 7), "life": rng.randf_range(0.8, 1.3), "col": col, "drag": 2.2})
	sfx("pop"); add_shake(3)

func _emit_end(win: bool) -> void:
	ended.emit(win)

func add_ult(p, v: float) -> void:
	if p == null or p.ult_t > 0 or p.ult_seq != null or state != "play" or p.ult >= 1: return
	if int(stats.get("silence", 0)) > 0: return   # Altar of Silence
	if p is Player and p.wi < p.weapons.size() and has_mod(p, p.weapons[p.wi], "spice"): v *= 1.0 + D.MODS.spice.v
	p.ult = minf(1.0, p.ult + v * pow(1.25, perk("charge")) / D.CHARS[p.ch].ult_cost)   # v in ult points (see D.ULT_*)
	if p.ult >= 1:
		sfx("ready"); float_text(p.pos + Vector2(0, -92), "ULTIMATE READY!", Color(D.CHARS[p.ch].col), 1.4, 20)

# ================================================================ power-ups & items
func roll_power() -> String:
	var tot = 0.0
	for k in D.POWERUPS: tot += D.POWERUPS[k].w
	var r = rng.randf() * tot
	for k in D.POWERUPS:
		r -= D.POWERUPS[k].w
		if r <= 0: return k
	return "rapid"

func grant_power(p: Player, id: String) -> void:
	var d: Dictionary = D.POWERUPS[id]
	p.pw[id] = d.dur * (1.5 if p.ch == "rosa" else 1.0) * (1.0 + 0.5 * perk("lasting"))
	if id == "shield": p.shield_hits = 3
	sfx("powerup")
	if id == "freeze": sfx("freeze")
	toast_for(p, d.name.to_upper() + "!", "%s  ·  %ds" % [d.desc, int(d.dur)], Color(d.col), 2.2)
	for i in 16:
		var a = i / 16.0 * TAU
		add_part({"pos": p.pos + Vector2(0, -24), "vel": Vector2(cos(a) * 220, sin(a) * 160), "type": "star", "size": rng.randf_range(4, 7), "life": 0.5, "col": Color(d.col), "drag": 4.0})
	add_part({"pos": p.pos, "type": "wave", "size": 130.0, "life": 0.45, "col": Color(d.col)})

func use_item(p: Player, i: int) -> void:
	if i < 0 or i >= p.belt.size() or state != "play" or cine: return
	var id: String = p.belt[i]
	if ((id == "heal" or id == "bigheal") and p.hp >= p.max_hp) or (id == "energy" and p.energy >= p.max_energy):
		sfx("deny"); float_text(p.pos + Vector2(0, -80), "ALREADY FULL", Color("#d8cfe0"), 0.9, 14)
		return
	p.belt.remove_at(i); sfx("drink")
	if id == "heal" or id == "bigheal":
		stats.potions += 1
		var amt = 4 if p.ch == "nonna" else 2
		p.hp = mini(p.max_hp, p.hp + amt) if id == "heal" else p.max_hp
		var msg = "FULLY HEALED!"
		if id == "heal": msg = "+%d HEARTS" % (amt / 2) if amt > 2 else "+1 HEART"
		sfx("heal"); float_text(p.pos + Vector2(0, -84), msg, Color("#ff8a9a"), 1.2, 18)
		add_part({"pos": p.pos, "type": "wave", "size": 110.0, "life": 0.4, "col": Color("#ff6a8a")})
		for k in 10: add_part({"pos": p.pos + Vector2(rng.randf_range(-20, 20), -rng.randf_range(10, 40)), "vel": Vector2(0, rng.randf_range(-90, -40)), "type": "star", "size": rng.randf_range(3, 6), "life": 0.7, "col": Color("#ff8a9a")})
	elif id == "energy":
		p.energy = minf(p.max_energy, p.energy + p.max_energy * 0.5); sfx("powerup")
		float_text(p.pos + Vector2(0, -84), "+ENERGY", Color("#4fc3ff"), 1.2, 18)
		add_part({"pos": p.pos, "type": "wave", "size": 110.0, "life": 0.4, "col": Color("#4fc3ff")})
	elif id.begins_with("pw:"): grant_power(p, id.substr(3))

# ================================================================ pickups, chests, shop, dishes
func _find_interact(p: Player) -> void:
	p.act = null
	var bd = INF
	for k in room.pickups:
		if k.type != "weapon" or k.t < 0.6: continue
		var d = p.pos.distance_squared_to(k.pos)
		if d < 50 * 50 and d < bd:
			bd = d; p.act = {"kind": "weapon", "id": k.id, "uid": k.uid, "x": k.pos.x, "y": k.pos.y - 46, "verb": ("UPGRADE" if p.weapons.has(k.id) else ("TAKE" if p.weapons.size() < max_weapons(p) else ("SWAP" if swap_slot(p) >= 0 else "CURSED: CAN'T TAKE")))}
	var al = room.altar
	if al and not al.used and p.pos.distance_squared_to(Vector2(al.x, al.y)) < 64 * 64:
		bd = p.pos.distance_squared_to(Vector2(al.x, al.y)); p.act = {"kind": "altar", "x": al.x, "y": al.y - 90, "verb": "ACCEPT"}
	var chl = room.challenge
	if chl and chl.state == "ready" and p.pos.distance_squared_to(Vector2(chl.x, chl.y)) < 64 * 64:
		bd = p.pos.distance_squared_to(Vector2(chl.x, chl.y)); p.act = {"kind": "challenge", "x": chl.x, "y": chl.y - 90, "verb": "RING"}
	if chl and chl.state == "offer":   # a won challenge: the prize beside the bell, or the bell again for double or nothing
		var db = p.pos.distance_squared_to(Vector2(chl.x, chl.y))
		var pz = p.pos.distance_squared_to(Vector2(chl.x, chl.y + 80))
		if db < 64 * 64 and db < pz: bd = db; p.act = {"kind": "double", "x": chl.x, "y": chl.y - 90, "verb": "DOUBLE OR NOTHING"}
		elif pz < 56 * 56: bd = pz; p.act = {"kind": "prize", "x": chl.x, "y": chl.y + 30, "verb": "TAKE PRIZE"}
	var sv = room.stove
	if sv and not sv.used and p.pos.distance_squared_to(Vector2(sv.x, sv.y + 20)) < 64 * 64:
		bd = p.pos.distance_squared_to(Vector2(sv.x, sv.y + 20)); p.act = {"kind": "stove", "x": sv.x, "y": sv.y - 70, "verb": "COOK"}
	var hh = room.hatch   # the exit hatch: the use button goes down, so nobody falls in by mistake
	if hh and room.type != "lobby" and not hh.used and hh.t > 0.8 and p.pos.distance_squared_to(Vector2(hh.x, hh.y)) < 60 * 60 and p.pos.distance_squared_to(Vector2(hh.x, hh.y)) < bd:
		bd = p.pos.distance_squared_to(Vector2(hh.x, hh.y)); p.act = {"kind": "hatch", "x": hh.x, "y": hh.y - 60, "verb": "GO DOWN"}
	for s in room.stations:
		var d = p.pos.distance_squared_to(Vector2(s.x, s.y + 24))
		if d < 70 * 70 and d < bd:
			bd = d; p.act = {"kind": "station", "id": s.id, "x": s.x, "y": s.y - 80, "verb": "OPEN"}
	for n in room.npcs:
		var d = p.pos.distance_squared_to(n.pos)
		if d < 56 * 56 and d < bd:
			bd = d; p.act = {"kind": "npc", "id": n.ch, "x": n.pos.x, "y": n.pos.y - 96, "verb": "PLAY AS" if Meta.is_unlocked(n.ch) else "UNLOCK"}
	if room.shop:
		for i in room.shop.size():
			var it: Dictionary = room.shop[i]
			if it.sold: continue
			var d = p.pos.distance_squared_to(Vector2(it.x, it.y + 14))
			if d < 52 * 52 and d < bd:
				bd = d; p.act = {"kind": "buy", "i": i, "id": it.id, "item_kind": it.kind, "price": it.price, "x": it.x, "y": it.y - 52, "verb": "BUY %d" % it.price}

func _do_interact(p: Player, a: Dictionary) -> void:
	if a.kind == "weapon":
		for k in room.pickups:
			if k.uid == a.uid:
				if hands_full_of_curses(p, k.id): _cursed_hands(p); return
				room.pickups.erase(k); equip_weapon(p, k.id)
				return
	elif a.kind == "buy": buy_item(p, room.shop[a.i])
	elif a.kind == "altar": take_pact(p)
	elif a.kind == "challenge": start_challenge()
	elif a.kind == "double" and room.challenge and room.challenge.state == "offer":
		room.challenge.double = true; room.challenge.state = "ready"; start_challenge()
	elif a.kind == "prize" and room.challenge and room.challenge.state == "offer":
		room.challenge.state = "won"; _challenge_prize(room.challenge, 1); save_run()
	elif a.kind == "stove": open_stove(p)
	elif a.kind == "hatch" and room.hatch and not room.hatch.used:
		room.hatch.used = true
		if perk_floor(): open_perks()   # a perk on the way out of every floor but a boss's (6 in a run)
		else: next_floor()
	elif a.kind == "station": station_opened.emit(a.id)
	elif a.kind == "npc": chef_met.emit(a.id)

## Altar: pay the pact's price, get its gift. Heart prices need a heart to spare; greed needs 30 tips.
func take_pact(p: Player) -> void:
	var al = room.altar
	if al == null or al.used: return
	var pact: Dictionary = D.PACTS[al.pact]
	var at = Vector2(al.x, al.y)
	if (al.pact == "fire" or al.pact == "haste" or al.pact == "gamble") and p.max_hp <= 2:
		sfx("deny"); float_text(at + Vector2(0, -90), "NO HEART TO SPARE", Color("#ff6a5e"), 1.0, 15)
		return
	if al.pact == "echo" and p.max_hp <= 2:
		sfx("deny"); float_text(at + Vector2(0, -90), "NO HEART TO SPARE", Color("#ff6a5e"), 1.0, 15)
		return
	if al.pact == "trade" and D.WEAPONS[p.weapons[p.wi]].tier >= 5:
		sfx("deny"); float_text(at + Vector2(0, -90), "IT'S CURSED" if is_cursed(p.weapons[p.wi]) else "IT'S ALREADY MYTHIC", Color("#ff6a5e"), 1.0, 15)
		return
	if al.pact == "greed" and stats.coins < 30:
		sfx("deny"); float_text(at + Vector2(0, -90), "BRING 30 TIPS", Color("#ff6a5e"), 1.0, 15)
		return
	var said = pact.gain
	match al.pact:
		"fire":
			p.max_hp -= 2; p.hp = mini(p.hp, p.max_hp); p.dmg_mul *= 1.3
		"haste":
			p.max_hp -= 2; p.hp = mini(p.hp, p.max_hp); p.rate_mul *= 1.25
		"greed":
			stats.coins = 0
			room.pickups.append(_pickup("weapon", roll_weapon(4), at + Vector2(0, 40), 260.0, Vector2.ZERO, 30.0))
		"storm":
			p.max_energy = maxf(60.0, p.max_energy - 60.0); p.energy = minf(p.energy, p.max_energy); p.max_hp += 2; p.hp = p.max_hp
		"gamble":
			if rng.randf() < 0.5:
				p.max_hp += 4; p.hp += 4; said = "HEADS! +2 max hearts"
			else:
				p.max_hp = maxi(2, p.max_hp - 2); p.hp = mini(p.hp, p.max_hp); said = "TAILS... lost a heart for good"   # a whole heart container (user)
		"kind":
			p.hp = p.max_hp; p.ult = minf(1.0, p.ult + 0.2)
		"trade":
			var old: String = p.weapons[p.wi]
			var tier: int = D.WEAPONS[old].tier + 1
			var nw: String = D.WEAPONS.keys().filter(func(k): return D.WEAPONS[k].tier == tier).pick_random()   # exactly one rarity up
			_stash(p); p.weapons[p.wi] = nw; _unstash(p); rare_seen[nw] = true; p.charge = 0.0; p.spin = 0.0; p.marks.clear()
			if p == me: Meta.discover(nw)
			said = "%s became %s" % [D.WEAPONS[old].name, D.WEAPONS[nw].name]
		"echo":
			p.max_hp -= 2; p.hp = mini(p.hp, p.max_hp)
			var mine = D.PERKS.keys().filter(func(id): return perk(id) > 0 and perk(id) < D.PERKS[id].max)
			var pid: String = mine.pick_random() if mine.size() else (roll_perks(1) + [""])[0]
			if pid != "": take_perk(pid); said = "Another %s!" % D.PERKS[pid].name
		"horde": stats.horde = D.PACT_FLOORS
		"wind":
			stats.wind = true; p.speed *= 1.25; p.dash_cd_max *= 0.5
		"silence":
			stats.silence = D.PACT_FLOORS
			for w in p.weapons: queue_mod(p, w)
		"cursed":
			al.wave = true
			for i in D.CURSED_WAVE:
				var pool: Array = D.FLOOR_POOL[area()]
				var ty: String = pool[rng.randi_range(0, pool.size() - 1)]
				if D.kind(ty) == "cone": ty = D.FLOOR_POOL[area()][0]
				spawn_enemy(ty, World.random_floor_spot(room, p.pos, 220, rng), i < D.CURSED_ELITES)
			room.locked = true; room.lock_t = 0.0; room.ambush = true; World.compute_flow(room, p.pos)
		"damned":   # Altar of the Damned: a cursed weapon on the floor; taking it is the price
			var cw = D.WEAPONS.keys().filter(func(k): return is_cursed(k) and not p.weapons.has(k))
			if cw.is_empty(): cw = D.WEAPONS.keys().filter(is_cursed)
			room.pickups.append(_pickup("weapon", cw.pick_random(), at + Vector2(0, 40), 260.0, Vector2.ZERO, 30.0))
		"fate":
			var left = D.CURSES.keys().filter(func(c): return not stats.get("curses", []).has(c))
			var cu: String = left.pick_random() if left.size() else D.CURSES.keys().pick_random()
			if not stats.has("curses"): stats.curses = []
			stats.curses.append(cu)
			if cu == "weak":
				for q in players: q.max_energy = maxf(50.0, q.max_energy - 25.0); q.energy = minf(q.energy, q.max_energy)
			var got = roll_perks(1)
			if got.size(): take_perk(got[0])
			said = "%s  ·  but %s" % [D.PERKS[got[0]].name if got.size() else "No perk left", D.CURSES[cu].to_lower()]
	al.used = true; stats.pacts = int(stats.get("pacts", 0)) + 1
	sfx("ult"); add_shake(5); buzz_for(p, 80)
	toast_for(p, pact.name.to_upper(), said, Color(pact.col), 2.6)
	add_part({"pos": at, "type": "wave", "size": 160.0, "life": 0.5, "col": Color(pact.col)})
	for i in 18: add_part({"pos": at + Vector2(0, -50), "vel": Vector2(rng.randf_range(-160, 160), rng.randf_range(-220, -40)), "type": "star", "size": rng.randf_range(3, 6), "life": 0.7, "col": Color(pact.col), "drag": 2.0})
	save_run()

## The held weapon's name over the chef after a swap, in its rarity colour and bigger the rarer it is.
## The chef has a mythic weapon out (it glows, hits harder, shoots bigger).
func holds_mythic(p: Player) -> bool:
	return p.wi < p.weapons.size() and D.WEAPONS.get(p.weapons[p.wi], {}).get("tier", 0) == 5

func _swap_name(p: Player) -> void:
	var d: Dictionary = D.WEAPONS[p.weapons[p.wi]]
	if d.tier >= 5:   # drawing a mythic: its own sound and a red ring
		sfx("mythic"); add_shake(3)
		add_part({"pos": p.pos + Vector2(0, -16), "type": "wave", "size": 150.0, "life": 0.45, "col": Color("#ff3045")})
	float_text(p.pos + Vector2(0, -84), d.name, D.RARITY[d.tier].col, 0.9 + d.tier * 0.1, 16 + d.tier * 1.5)

func equip_weapon(p: Player, id: String) -> void:
	if p == me and Meta.discover(id):
		float_text(p.pos + Vector2(0, -108), "NEW IN CODEX!  +%d ★" % Meta.CODEX_STARS, Color("#ffc23d"), 1.6, 18); sfx("ready")
	var d: Dictionary = D.WEAPONS[id]
	var col: Color = D.RARITY[d.tier].col
	if p.weapons.has(id):   # a copy: level it up, or cash it in once it's maxed
		_switch(p, p.weapons.find(id))
		if not queue_mod(p, id):
			stats.coins += D.MAXED_TIPS; stats.tips_earned += D.MAXED_TIPS; sfx("coin")
			float_text(p.pos + Vector2(0, -88), "MAXED!  +%d TIPS" % D.MAXED_TIPS, Color("#ffdf5a"), 1.4, 20)
			return
		sfx("powerup"); buzz_for(p, 40)
		float_text(p.pos + Vector2(0, -88), "%s UPGRADE!" % d.name.to_upper(), Color("#ffdf5a"), 1.6, 22)
		add_part({"pos": p.pos, "type": "wave", "size": 120.0, "life": 0.45, "col": Color("#ffdf5a")})
		for i in 16: add_part({"pos": p.pos + Vector2(0, -24), "vel": Vector2(rng.randf_range(-170, 170), rng.randf_range(-200, 40)), "type": "star", "size": rng.randf_range(3, 7), "life": 0.6, "col": Color("#ffdf5a"), "drag": 3.0})
		return
	elif p.weapons.size() < max_weapons(p):
		p.weapons.append(id); _switch(p, p.weapons.size() - 1)
	else:
		var j: int = swap_slot(p)   # a cursed weapon never leaves the hand: the new one takes another slot
		if j < 0:
			_cursed_hands(p); return
		if j != p.wi: _switch(p, j)
		var old: String = p.weapons[p.wi]
		_stash(p); p.weapons[p.wi] = id; _unstash(p)
		rare_seen[old] = true   # a weapon the chef already held is no surprise: no slow-mo when it hits the floor
		room.pickups.append(_pickup("weapon", old, p.pos + Vector2(rng.randf_range(-10, 10), 12), 220.0, Vector2(rng.randf_range(-80, 80), rng.randf_range(40, 90)), 8.0))
	sfx("equip"); float_text(p.pos + Vector2(0, -88), d.name.to_upper() + "!", col, 1.5, 20)
	for i in 12: add_part({"pos": p.pos + Vector2(0, -24), "vel": Vector2(rng.randf_range(-150, 150), rng.randf_range(-150, 60)), "type": "star", "size": rng.randf_range(3, 6), "life": 0.5, "col": col, "drag": 3.0})

## A weapon of min_tier or better, more often rarer with bonus; Mythic only when asked for (boss and golden chests).
func roll_weapon(min_tier: int, bonus = 0.0, avoid = [], mythic = false) -> String:
	var row: Array = D.TIER_W[mini(fi * 2, D.TIER_W.size() - 1)]   # 3 kitchens step through the 5 rows (the last gets the best)
	if mod == "lucky": bonus += 1.0
	var wts = []
	for i in row.size(): wts.append(0.0 if i < min_tier or (i >= 5 and not mythic) else row[i] * (1.0 + bonus * i))
	var total = 0.0
	for v in wts: total += v
	var r = rng.randf() * total
	var tier = min_tier   # a row with no weight at or above min_tier (a mythic asked for in the first kitchen) still gives min_tier
	for i in (wts.size() if total > 0 else 0):
		r -= wts[i]
		if r <= 0:
			tier = i; break
	if rng.randf() < D.UPGRADE_DROP:   # sometimes a copy of a weapon someone carries, so it can level up
		var held = []
		for p in players:
			for w in p.weapons:
				if D.WEAPONS[w].tier >= min_tier and pending_lv(p, w) < D.WEAPON_MAX_LV and not avoid.has(w): held.append(w)
		if held.size():
			var pick: String = held[rng.randi_range(0, held.size() - 1)]
			if D.WEAPONS[pick].tier < 3 or rng.randf() < 0.4: return pick   # epic and legendary copies are rarer still
	var taken = {}
	for p in players:
		for w in p.weapons: taken[w] = true
	if room:
		for k in room.pickups:
			if k.type == "weapon": taken[k.id] = true
	for a in avoid: taken[a] = true
	var pool = []
	for k in D.WEAPONS:
		if D.WEAPONS[k].tier == tier and not taken.has(k): pool.append(k)
	if pool.is_empty():
		for k in D.WEAPONS:
			if D.WEAPONS[k].tier == tier: pool.append(k)
	return pool[rng.randi_range(0, pool.size() - 1)]

func _luck() -> float:
	return 0.3 * Meta.lv("luck") + 0.15 * perk("ladle")

## A room chest that was a mimic all along: it becomes the veggie and the room locks until it's chopped.
func _mimic_reveal(ch: Dictionary) -> void:
	room.chest = null
	var e = spawn_enemy("mimic", Vector2(ch.x, ch.y + 4))
	e.state = "idle"; e.cd = 1.2; e.pop_t = 0.3; e.calm_t = 1.0   # (user: it always bit half a heart the moment it was found)
	room.locked = true; room.lock_t = 0.0; room.ambush = true
	sfx("roar"); add_shake(8); buzz_all(90)
	float_text(Vector2(ch.x, ch.y - 74), "IT'S A MIMIC!", Color("#ff6a5e"), 1.5, 26)
	for i in 10: puff(Vector2(ch.x + rng.randf_range(-30, 30), ch.y - rng.randf_range(0, 30)), Color.WHITE, 1.2)

func open_chest(ch: Dictionary) -> void:
	if ch.get("mimic", false):
		_mimic_reveal(ch)
		return
	ch.open = true; ch.t = 0.0; sfx("chest"); buzz_all(25)
	var col = Color("#ffb52e") if ch.tier == "boss" else Color("#ffdf5a")
	var cp = Vector2(ch.x, ch.y)
	for i in (10 if ch.tier == "room" else 20): add_part({"pos": cp + Vector2(rng.randf_range(-20, 20), -30), "vel": Vector2(rng.randf_range(-80, 80), rng.randf_range(-140, -40)), "type": "star", "size": rng.randf_range(4, 7), "life": 0.8, "col": col})
	flash_light(cp + Vector2(0, -20), col, 1.2, 1.6)
	var wp = cp + Vector2(0, 48)
	var pity: float = maxf(0.0, Meta.pity - D.PITY_FREE) * D.PITY_STEP   # every chest with no mythic, across runs, brings one closer
	Meta.pity += 1
	if rng.randf() < pity:
		room.pickups.append(_pickup("weapon", roll_weapon(5, 0.0, [], true), wp, 260.0, Vector2.ZERO, 30.0)); drop_coins(cp + Vector2(0, 30), 2)
	elif stats.get("fork", false) and not ch.get("cursed", false):   # the Lucky Fork snack: this first chest gives an Epic or better
		stats.erase("fork")
		room.pickups.append(_pickup("weapon", roll_weapon(3, _luck()), wp, 260.0, Vector2.ZERO, 30.0)); drop_coins(cp + Vector2(0, 30), 2)
	elif ch.get("cursed", false):   # Cursed Chest: a legendary, now and then a mythic
		room.pickups.append(_pickup("weapon", roll_weapon(5, 0.0, [], true) if rng.randf() < D.CURSED_MYTHIC else roll_weapon(4), wp, 260.0, Vector2.ZERO, 30.0)); drop_coins(cp + Vector2(0, 30), 3)
		if rng.randf() < D.CURSED_CURSE: room.pickups.append(_pickup("weapon", D.WEAPONS.keys().filter(is_cursed).pick_random(), wp + Vector2(70, 0), 260.0, Vector2.ZERO, 30.0))   # ...and now and then a cursed one beside it
	elif ch.tier == "boss":
		room.pickups.append(_pickup("weapon", roll_weapon(3, 0.5 + _luck(), [], true), wp, 260.0, Vector2.ZERO, 30.0)); drop_coins(cp + Vector2(0, 30), 2); drop_energy(cp + Vector2(0, 30), 8)
	elif ch.tier == "treasure":
		room.pickups.append(_pickup("weapon", roll_weapon(2, _luck()), wp, 260.0, Vector2.ZERO, 30.0)); drop_coins(cp + Vector2(0, 30), 2); drop_energy(cp + Vector2(0, 30), 5)
	else:
		var r = rng.randf()
		if r < 0.5: room.pickups.append(_pickup("weapon", roll_weapon(0, _luck()), wp, 260.0, Vector2.ZERO, 30.0))
		elif r < 0.8:
			drop_coins(cp + Vector2(0, 30), 2)
			if rng.randf() < 0.25: drop_power(cp + Vector2(0, 40), 1.0)
		else:
			room.pickups.append(_pickup("item", "heal", cp + Vector2(0, 44), 240.0, Vector2(rng.randf_range(-40, 40), 30), 20.0))

func update_pickups(dt: float) -> void:
	for i in range(room.pickups.size() - 1, -1, -1):
		if i >= room.pickups.size(): continue
		var k: Dictionary = room.pickups[i]
		k.t += dt
		if k.vz != 0.0 or k.z > 0:
			k.vz -= 900 * dt; k.z += k.vz * dt
			if k.z <= 0: k.z = 0.0; k.vz = -k.vz * 0.45 if absf(k.vz) > 90 else 0.0
		k.pos = World.move_box(room, k.pos, k.vel * dt, 6.0)[0]
		k.vel *= exp(-4 * dt)
		var p = nearest_player(k.pos)
		var d: float = p.pos.distance_to(k.pos)
		match k.type:
			"power":
				if k.t > 12:
					room.pickups.remove_at(i)
					for j in 5: puff(k.pos + Vector2(0, -14), Color.WHITE, 0.8)
				elif k.t > 0.5 and d < 30:
					room.pickups.remove_at(i); grant_power(p, k.id)
			"coin":
				var mag = pw(p, "magnet")
				if k.t > 0.45 and (d < (260 if p.ch == "pip" else 110) or mag): k.pos = k.pos.lerp(p.pos, minf(1, dt * (5.0 if mag else 9.0)))
				if k.t > 0.45 and d < 20:
					room.pickups.remove_at(i)
					var v = (2 if mag else 1) * (2 if rng.randf() < 0.4 * perk("tipjar") else 1)
					if k.id == "back": stats.coins += 1; sfx("coin")   # a Tip Flipper coin coming home: not a new tip
					else: stats.coins += v; stats.tips_earned += v; sfx("coin"); story_add("tips")
					add_part({"pos": k.pos + Vector2(0, -10), "type": "star", "size": 6.0, "life": 0.3, "col": Color("#ffdf5a")})
			"ingredient":   # pulled in like tips while that pantry shelf has room
				var kind: String = k.id.get_slice(":", 0)
				var room_for = int(pantry().get(kind, 0)) < D.PANTRY_MAX
				if k.t > 0.45 and room_for and d < (260 if p.ch == "pip" else 110): k.pos = k.pos.lerp(p.pos, minf(1, dt * 9.0))
				if k.t > 0.45 and room_for and d < 20:
					if Meta.cookbook.is_empty() and not stats.get("cook_hint", false):
						stats.cook_hint = true
						toast_for(p, "INGREDIENT!", "Cook 3 at the stove by the exit hatch.", Color("#ffdf5a"), 3.2)
					room.pickups.remove_at(i); pantry()[kind] = int(pantry().get(kind, 0)) + 1; sfx("pip"); evo_add(p, "pantry", 1.0)
					add_part({"pos": k.pos + Vector2(0, -10), "type": "star", "size": 6.0, "life": 0.3, "col": Color(D.INGREDIENTS[kind].col)})
			"energy":
				if k.t > 0.45 and d < (260 if p.ch == "pip" else 110): k.pos = k.pos.lerp(p.pos, minf(1, dt * 9.0))
				if k.t > 0.45 and d < 20:
					room.pickups.remove_at(i); p.energy = minf(p.max_energy, p.energy + D.ENERGY_ORB * (1.0 + 0.5 * perk("orbs"))); sfx("pip")
					add_part({"pos": k.pos + Vector2(0, -10), "type": "star", "size": 6.0, "life": 0.3, "col": Color("#4fc3ff")})
			"heart":
				if k.t > 0.4 and d < 24 and p.hp < p.max_hp:
					room.pickups.remove_at(i); p.hp = mini(p.max_hp, p.hp + D.HEART_PICKUP_HP); sfx("heal")
					float_text(p.pos + Vector2(0, -80), "YUM!", Color("#ff8a9a"), 0.9, 20)
			"item":
				if k.t > 0.5 and d < 28 and p.belt.size() < D.BELT_MAX:
					room.pickups.remove_at(i); p.belt.append(k.id); sfx("equip")
					var inf = D.item_info(k.id)
					float_text(p.pos + Vector2(0, -84), "+ " + inf.name, Color(inf.col), 1.2, 15)

func _near_any(x: float, y: float, r: float) -> bool:
	for p in players:
		if not p.dead and p.pos.distance_to(Vector2(x, y)) < r: return true
	return false

func update_interact(dt: float) -> void:
	var ch = room.chest
	if ch:
		ch.t += dt
		if not ch.open and _near_any(ch.x, ch.y, 54): open_chest(ch)
	var cl = room.cloche
	if cl:
		cl.t += dt
		if not cl.open and _near_any(cl.x, cl.y, 50):
			cl.open = true; sfx("open"); later(0.4, open_recipes)
	var h = room.hatch
	if h:
		h.t += dt
		if room.type == "lobby" and not h.used and h.t > 0.8 and _near_any(h.x, h.y, 46):   # the cursed fridge sucks the chef in
			h.used = true; h.suck = 0.0; sfx("whoosh"); shake = maxf(shake, 6.0)
		elif room.type == "lobby" and h.has("suck"):
			h.suck += dt
			me.pos = me.pos.lerp(Vector2(h.x, h.y - 20), minf(1.0, dt * 10.0)); me.vel = Vector2.ZERO
			if h.suck >= 0.6: h.erase("suck"); lobby_left.emit()

func make_shop_stock(f: int) -> Array:
	var mul = (1.0 + 0.15 * f + 0.03 * floor_n) * (0.75 if f == 0 else 1.0) * (0.5 if mod == "sale" else 1.0) * (1.25 if spice >= 3 else 1.0) * pow(0.75, perk("coupon")) * (1.2 if stats.get("curses", []).has("pricey") else 1.0)
	var xs = [3, 5, 7, 9, 11, 13, 15]
	var y = (D.CY + 1) * T + 6
	var pws = D.POWERUPS.keys()
	pws.shuffle()
	var w1 = roll_weapon(1, 0.3 + 0.2 * f)
	var w2 = roll_weapon(1, 0.3 + 0.2 * f, [w1])
	var goods = [["item", "heal"], ["item", "heart" if rng.randf() < D.HEART_PIE_SHOP and int(stats.get("pies", 0)) < D.HEART_PIE_MAX else "bigheal"], ["item", "pw:" + pws[0]], ["item", "pw:" + pws[1]], ["item", "energy"], ["weapon", w1], ["weapon", w2]]
	var out = []
	for i in goods.size():
		var kind: String = goods[i][0]
		var id: String = goods[i][1]
		var base = D.RARITY[D.WEAPONS[id].tier].price if kind == "weapon" else D.item_info(id).price
		if id == "heart": base *= 1.0 + D.HEART_PIE_STEP * int(stats.get("pies", 0))
		out.append({"kind": kind, "id": id, "price": int(round(base * mul)), "x": (xs[i] + 0.5) * T, "y": y, "sold": false})
	if perk("vip") > 0:   # VIP Card: the cheapest thing on sale is free
		var lo = out[0]
		for it in out:
			if it.price < lo.price: lo = it
		lo.price = 0
	return out

func vendor_say(s: String, dur = 2.2) -> void:
	if room.vendor: room.vendor.say = s; room.vendor.say_t = dur

func buy_item(p: Player, it: Dictionary) -> void:
	if stats.coins < it.price:
		sfx("deny"); vendor_say(["Need more tips!", "Cash only, chef!", "Come back richer!"].pick_random())
		float_text(Vector2(it.x, it.y - 64), "NOT ENOUGH TIPS", Color("#ff6a5e"), 1.0, 15)
		return
	var inf = D.item_info(it.id) if it.kind == "item" else {}
	if it.kind == "item" and not inf.get("instant", false) and p.belt.size() >= D.BELT_MAX:
		sfx("deny"); vendor_say("Your belt is full!"); float_text(Vector2(it.x, it.y - 64), "BELT FULL", Color("#ff6a5e"), 1.0, 15)
		return
	if it.kind == "weapon" and hands_full_of_curses(p, it.id):
		_cursed_hands(p); return
	stats.coins -= it.price; it.sold = true; stats.buys += 1
	sfx("buy"); vendor_say(["Thanks, chef!", "Enjoy!", "Great choice!", "Pleasure doing business!"].pick_random())
	for i in 10: add_part({"pos": Vector2(it.x + rng.randf_range(-14, 14), it.y - 30), "vel": Vector2(rng.randf_range(-90, 90), rng.randf_range(-160, -60)), "type": "star", "size": rng.randf_range(3, 6), "life": 0.6, "col": Color("#ffdf5a"), "drag": 2.0})
	if it.kind == "weapon": equip_weapon(p, it.id)
	elif it.id == "heart":
		p.max_hp += 2; p.hp = mini(p.max_hp, p.hp + 2); sfx("heal"); float_text(p.pos + Vector2(0, -84), "+1 MAX HEART!", Color("#ff8a9a"), 1.4, 20)
		stats.pies = int(stats.get("pies", 0)) + 1
	else:
		p.belt.append(it.id); float_text(p.pos + Vector2(0, -84), "+ " + inf.name, Color(inf.col), 1.2, 15)

# ================================================================ challenge rooms
## Ring the bell: the doors shut and the try begins (one try per room).
func start_challenge() -> void:
	var ch = room.challenge
	if ch == null or ch.state != "ready": return
	var d: Dictionary = D.CHALLENGES[ch.kind]
	var dbl: bool = ch.get("double", false)
	ch.goal = int(ceil(d.goal * D.DOUBLE.goal)) if dbl and d.goal > 1 else d.goal
	ch.dur = d.t * (D.DOUBLE.hold if d.goal == 0 else D.DOUBLE.t) if dbl else d.t
	ch.state = "running"; ch.t = ch.dur; ch.n = 0; ch.spawn = 0.6; ch.spent = 0.0
	lock_room()
	var pool: Array = D.FLOOR_POOL[area()].filter(func(ty): return D.kind(ty) != "cone")   # a cone never comes to you
	match ch.kind:
		"pot":   # a soup pot the veggies go for (a decoy, like the Cardboard Chef Cutout)
			turrets.append({"kind": "decoy", "pot": true, "pos": Vector2(ch.x, ch.y + 100), "t": ch.dur + 5.0, "max": ch.dur + 5.0, "cd": 0.0, "recoil": 0.0, "owner": me, "ang": 0.0, "dmg": 0.0, "hp": d.hp, "inv": 0.0})
		"golden":
			var e = spawn_enemy("tomato", World.random_floor_spot(room, me.pos, 260, rng))
			e.gold = true; e.speed *= 3.5; e.hp = 12.0 * hp_scale(); e.max_hp = e.hp
		"elite":
			for i in ch.goal: spawn_enemy(pool[rng.randi_range(0, pool.size() - 1)], World.random_floor_spot(room, me.pos, 240, rng), true)
	sfx("ready")
	banner = {"title": ("DOUBLE OR NOTHING: " if dbl else "") + d.name.to_upper() + "!", "sub": D.challenge_text(ch.kind, ch.goal, ch.dur), "t": 0.0, "dur": 2.4}

## Veggies keep coming while the clock runs; the goal (or, for Untouchable, the clock) decides it.
func _challenge_tick(dt: float) -> void:
	var ch = room.challenge
	ch.t -= dt; ch.spawn -= dt
	if ch.kind == "hot":   # Hot Floor: no veggies; flames burst where the chef stands (and around), warned first
		if ch.spawn <= 0:
			ch.spawn = 0.6 if ch.get("double", false) else 0.75
			for i in 4:
				var off = Vector2.ZERO if i == 0 else Vector2(rng.randf_range(-130, 130), rng.randf_range(-90, 90))
				var tp = Vector2(clampf(me.pos.x + off.x, T * 1.5, (D.RW - 1.5) * T), clampf(me.pos.y + off.y, T * 1.8, (D.RH - 1.4) * T))
				vents.append({"pos": tp, "t": 0.0, "warn": 0.75})
	elif ch.kind in ["golden", "elite"]: pass   # only the veggies it started with
	elif ch.spawn <= 0:
		ch.spawn = 0.8 if ch.kind == "survive" else (0.35 if ch.kind == "pot" else 0.6)
		var cap: int = 9 if ch.kind == "survive" else D.CHALLENGES[ch.kind].get("crowd", 8)
		for k in (2 if ch.kind == "pot" else 1):
			if enemies.filter(func(e): return not e.dead).size() >= cap: break
			var pool: Array = D.FLOOR_POOL[area()]
			var type: String = pool[rng.randi_range(0, pool.size() - 1)]
			if D.kind(type) == "cone": type = D.FLOOR_POOL[area()][0]   # a cone never comes to you
			spawn_enemy(type, World.random_floor_spot(room, me.pos, 200, rng))
	if ch.kind == "combo": ch.n = combo   # Combo King counts the chain, not the kills
	if ch.kind == "pot" and not turrets.any(func(q): return q.get("pot", false) and q.t > 0):
		_end_challenge(false)
		return
	var goal: int = ch.get("goal", D.CHALLENGES[ch.kind].goal)
	if goal > 0 and ch.n >= goal: _end_challenge(true)
	elif ch.t <= 0: _end_challenge(goal == 0)

func _end_challenge(won: bool) -> void:
	var ch = room.challenge
	if ch.state != "running": return
	ch.state = "won" if won else "lost"
	for e in enemies:
		if not e.dead:
			for i in 3: puff(e.pos + Vector2(rng.randf_range(-8, 8), -e.r), Color.WHITE, 1.1)
	enemies.clear(); ebul.clear(); mortars.clear(); hazards.clear(); vents.clear()
	turrets = turrets.filter(func(q): return not q.get("pot", false))
	room.locked = false; sfx("open"); World.compute_flow(room, me.pos)
	var dbl: bool = ch.get("double", false)
	var prize: String = D.PRIZES[D.CHALLENGES[ch.kind].prize]
	if won:
		stats.challenges = int(stats.get("challenges", 0)) + 1
		sfx("buff"); add_shake(5)
		for i in 24: add_part({"pos": Vector2(ch.x, ch.y - 50), "vel": Vector2(rng.randf_range(-220, 220), rng.randf_range(-280, -60)), "type": "confetti", "size": rng.randf_range(5, 9), "life": 1.0, "col": [Color("#ffdf5a"), Color("#ef4b3f"), Color("#8fdcc8")].pick_random(), "drag": 1.5})
		if dbl:
			ch.state = "won"
			banner = {"title": "DOUBLE WIN!", "sub": "The prize, twice: " + prize, "t": 0.0, "dur": 2.4}
			_challenge_prize(ch, 2)
		else:
			ch.state = "offer"   # the prize waits beside the bell; ringing it again is double or nothing
			banner = {"title": "CHALLENGE COMPLETE!", "sub": "Take the prize, or ring again: double or nothing!", "t": 0.0, "dur": 2.6}
	elif dbl:
		ch.state = "lost"
		banner = {"title": "...NOTHING!", "sub": "Double or nothing, and it was nothing", "t": 0.0, "dur": 2.2}
		sfx("deny")
	else:
		ch.state = "lost"
		banner = {"title": "CHALLENGE FAILED", "sub": "No prize this time", "t": 0.0, "dur": 2.0}
		sfx("deny")
	save_run()

## A won challenge's prize, n times over (n = 2 after double or nothing).
func _challenge_prize(ch: Dictionary, n: int) -> void:
	var at = Vector2(ch.x, ch.y + 80)
	match D.CHALLENGES[ch.kind].prize:
		"coins": drop_coins(at, D.PRIZE_COINS * n)
		"heart":
			for q in players:
				if n > 1: q.max_hp += 2
				q.hp = q.max_hp
			for i in 10: add_part({"pos": me.pos + Vector2(rng.randf_range(-20, 20), -30), "vel": Vector2(rng.randf_range(-60, 60), rng.randf_range(-160, -60)), "type": "star", "size": rng.randf_range(3, 6), "life": 0.6, "col": Color("#ff6a8a")})
			sfx("heal")
		"perk":
			perk_stay = n
			if not _offer_perks(): drop_coins(at, D.PRIZE_COINS * n); perk_stay = 0
		"level":
			for q in players:
				var wk: String = q.weapons[q.wi]
				if pending_lv(q, wk) >= D.WEAPON_MAX_LV: drop_coins(at, 15 * n)
				else:
					for i in n: queue_mod(q, wk)
					float_text(q.pos + Vector2(0, -88), "%s UPGRADE!" % D.WEAPONS[wk].name.to_upper(), Color("#ffdf5a"), 1.6, 20)
			sfx("powerup")
		"chest": room.chest = {"x": ch.x, "y": ch.y + 74, "open": false, "t": 0.0, "tier": "boss" if n > 1 else "treasure"}

# ================================================================ perks
var perk_opts = []

func perk(id: String) -> int:
	return int(stats.get("perks", {}).get(id, 0))

## n different perks, weighted by tier, leaving out ones already taken as often as they can be.
func roll_perks(n: int) -> Array:
	var pool = D.PERKS.keys().filter(func(id): return perk(id) < D.PERKS[id].max)
	var out = []
	while out.size() < n and pool.size() > 0:
		var tot = 0.0
		for id in pool: tot += D.PERK_TIERS[D.PERKS[id].tier].w
		var r = rng.randf() * tot
		for id in pool:
			r -= D.PERK_TIERS[D.PERKS[id].tier].w
			if r <= 0:
				out.append(id); pool.erase(id)
				break
	return out

## The hatch out of every floor but a boss's offers a perk: 6 in a 9-floor run (there were 7 in 15 floors).
func perk_floor() -> bool:
	return not boss_floor()

## The hatch out of a perk floor: pick a perk (the host picks for a co-op team), then go down.
func open_perks() -> void:
	if not _offer_perks(): next_floor()

var perk_stay = 0   # perk choices still owed by a challenge prize: picking one keeps the chef in the room

## Three perks to pick from; false when none are left to offer.
func _offer_perks() -> bool:
	perk_opts = roll_perks(3)
	if perk_opts.is_empty(): return false
	state = "perk"
	for p in players: p.inp.fire = false
	perks_offered.emit(perk_opts)
	return true

func choose_perk(id: String) -> void:
	if state != "perk" or not D.PERKS.has(id): return
	state = "play"
	take_perk(id)
	if perk_stay > 0:
		perk_stay -= 1
		if perk_stay > 0 and not _offer_perks(): perk_stay = 0
		return
	next_floor()

## Count a perk and apply the ones that change the chefs at once; the rest are read where they matter (perk()).
func take_perk(id: String) -> void:
	if not stats.has("perks"): stats.perks = {}
	stats.perks[id] = perk(id) + 1
	for p in players:
		match id:
			"sharpen":
				for w in p.weapons: queue_mod(p, w)
			"battery": p.max_energy += 50.0; p.energy = p.max_energy
			"apron": p.max_hp += 2; p.hp += 2
			"lunch":
				if p.belt.size() < D.BELT_MAX: p.belt.append("heal")
				else: room.pickups.append(_pickup("item", "heal", p.pos + Vector2(0, 30), 200.0, Vector2.ZERO, 0.0))
			"knives": p.dmg_mul *= 1.15
			"hands": p.rate_mul *= 1.12
			"portion": p.multishot += 1
			"splash": p.bullet_scale *= 1.2
			"shoes": p.speed *= 1.1
			"glass": p.dmg_mul *= 1.4; p.max_hp = maxi(2, p.max_hp - 2); p.hp = mini(p.hp, p.max_hp)
			"reckless": p.rate_mul *= 1.3
		float_text(p.pos + Vector2(0, -86), D.PERKS[id].name.to_upper() + "!", Color(D.PERK_TIERS[D.PERKS[id].tier].col).lightened(0.3), 1.6, 22)
	sfx("buff")

## A crate's ingredient: 3 in 4 are a kind this kitchen's veggies never drop, so every dish can be cooked from kitchen 1.
func _crate_ingredient() -> String:
	var have = D.FLOOR_POOL[area()].map(func(ty): return D.INGREDIENT_OF.get(ty, ""))
	var kinds: Array = D.INGREDIENTS.keys()
	var miss = kinds.filter(func(k): return not have.has(k))
	if not miss.is_empty() and rng.randf() < 0.75: kinds = miss
	return kinds[rng.randi_range(0, kinds.size() - 1)]

## The exit-room stove: pick 3 ingredients from the pantry (menu.show_stove), cook() them into a dish for the team.
## In co-op the host cooks, like the boss dish.
func open_stove(p: Player) -> void:
	if room.stove == null or room.stove.used or state != "play": return
	if p != me:
		float_text(p.pos + Vector2(0, -84), "THE HOST COOKS", Color("#ffdf5a"), 1.0, 15)
		return
	state = "cook"
	for q in players: q.inp.fire = false
	stove_opened.emit()

func leave_stove() -> void:
	if state == "cook": state = "play"

func cook(pot: Array) -> void:
	if state != "cook" or pot.size() != 3: return
	var need = {}
	for k in pot: need[k] = int(need.get(k, 0)) + 1
	for k in need:
		if int(pantry().get(k, 0)) < need[k]: return
	for k in need: pantry()[k] = int(pantry()[k]) - need[k]
	state = "play"
	var dish: Dictionary = D.dish_for(pot)
	var od: Dictionary = stats.get("order", {})
	var served = not od.is_empty() and not od.done and od.dish == dish.id
	if served: od.done = true; stats.coins += D.ORDER_TIPS
	if room.stove: room.stove.used = true
	stats.dishes = int(stats.get("dishes", 0)) + 1
	var stew = rng.randi_range(0, 3)   # Mystery Stew: the same surprise for the whole team
	var fresh: bool = Meta.cooked(dish.id)   # a new page in the Cookbook
	if fresh: sfx("ready")
	var said: String = dish.desc if dish.id != "stew" else ["Surprise: +4% damage.", "Surprise: +4% fire rate.", "Surprise: +3% move speed.", "Surprise: 1 heart healed."][stew]
	for p in players:
		var note = dish_note(p, dish.id)
		_eat(p, dish.id, stew)
		if served: p.hp = mini(p.max_hp, p.hp + 2)
		p.buffs.append(dish.id)
		toast_for(p, dish.name.to_upper() + "!", said + note + ("   New recipe! +%d ★" % Meta.COOK_STARS if fresh and p == me else ""), Color("#ffdf5a"), 3.2)
	if room.stove:
		for i in 10: puff(Vector2(room.stove.x + rng.randf_range(-16, 16), room.stove.y - 40), Color.WHITE, 1.2)
		if served: float_text(Vector2(room.stove.x + 60, room.stove.y - 110), "ORDER UP!  +%d" % D.ORDER_TIPS, Color("#ffdf5a"), 1.8, 22); sfx("coin")
	sfx("buff"); save_run()

## The same dish cooked again does less (user): D.DISH_REPEAT by how many times this chef ate it this run.
## Healing and refills stay whole; the extra half heart of Tomato Soup and Custard Pudding comes the first time only.
func dish_strength(p: Player, id: String) -> float:
	return D.DISH_REPEAT[mini(p.buffs.count(id), D.DISH_REPEAT.size() - 1)]

## What the stove and the toast add when a dish was cooked before ("" the first time).
func dish_note(p: Player, id: String) -> String:
	var n: int = p.buffs.count(id)
	if n == 0: return ""
	var heart = "  No extra heart." if id in ["tomato_soup", "pudding"] else ""
	return ("   Cooked before: half as strong." if n == 1 else "   Cooked %d times: a quarter as strong." % n) + heart

func _eat(p: Player, id: String, stew: int) -> void:
	var k: float = dish_strength(p, id)
	var first: bool = p.buffs.count(id) == 0
	match id:
		"tomato_soup": p.max_hp += 1 if first else 0; p.hp = mini(p.max_hp, p.hp + 2)
		"green_salad": p.speed *= 1.0 + 0.06 * k
		"mixed_grill": p.dmg_mul *= 1.0 + 0.08 * k
		"layer_cake": p.max_energy += 40.0 * k; p.energy = p.max_energy
		"inferno_chili": p.dmg_mul *= 1.0 + 0.12 * k; p.max_hp = maxi(2, p.max_hp - 1); p.hp = mini(p.hp, p.max_hp)
		"salsa": p.rate_mul *= 1.0 + 0.06 * k
		"ramen": p.hp = mini(p.max_hp, p.hp + 2); p.speed *= 1.0 + 0.03 * k; p.dmg_mul *= 1.0 + 0.03 * k
		"stir_fry": p.rate_mul *= 1.0 + 0.08 * k
		"bbq": p.dmg_mul *= 1.0 + 0.1 * k
		"kimchi": p.dash_cd_max *= 1.0 - 0.12 * k
		"taco": p.bullet_scale *= 1.0 + 0.1 * k
		"pudding":
			if first: p.max_hp += 1; p.hp += 1
			else: p.hp = mini(p.max_hp, p.hp + 1)
		"matcha": p.max_energy += 30.0 * k; p.rate_mul *= 1.0 + 0.03 * k
		_:   # Mystery Stew
			match stew:
				0: p.dmg_mul *= 1.0 + 0.04 * k
				1: p.rate_mul *= 1.0 + 0.04 * k
				2: p.speed *= 1.0 + 0.03 * k
				_: p.hp = mini(p.max_hp, p.hp + 2)

func open_recipes() -> void:
	var ids = []
	for r in D.RECIPES: ids.append(r.id)
	ids.shuffle()
	recipe_opts = ids.slice(0, 3)
	state = "recipe"
	for p in players: p.inp.fire = false
	recipes_offered.emit(recipe_opts)

## In co-op the whole team eats the same dish (the host picks).
func choose_recipe(id: String) -> void:
	if state != "recipe": return
	var rc: Dictionary = D.RECIPES[0]
	for r in D.RECIPES:
		if r.id == id: rc = r
	for p in players:
		match id:
			"chili": p.dmg_mul *= 1.3
			"espresso": p.speed *= 1.18; p.dash_cd_max *= 0.7
			"soup": p.max_hp += 2; p.hp = p.max_hp
			"garlic": p.pierce += 1
			"pancakes": p.multishot += 1
			"sushi": p.rate_mul *= 1.25
			"casserole": p.bullet_scale *= 1.35; p.dmg_mul *= 1.1
		p.buffs.append(id)
		float_text(p.pos + Vector2(0, -86), rc.name.to_upper() + "!", Color("#ffdf5a"), 1.6, 22)
		for i in 14: add_part({"pos": p.pos + Vector2(rng.randf_range(-30, 30), -30 + rng.randf_range(-30, 20)), "vel": Vector2(rng.randf_range(-80, 80), rng.randf_range(-120, -20)), "type": "star", "size": rng.randf_range(4, 7), "life": 0.8, "col": Color("#ffdf5a")})
		if p != me: toast_for(p, rc.name.to_upper() + "!", rc.desc, Color("#ffdf5a"), 2.6)
	sfx("buff")
	state = "play"
	var cl = room.cloche
	room.cloche = null
	room.hatch = {"x": cl.x if cl else (D.CX + 0.5) * T, "y": cl.y if cl else (D.CY + 0.5) * T, "t": 0.0, "used": false}
	save_run()

# ================================================================ Fusion Cuisine Wok and Protein Shaker (the user picked these two mythics)
const FUSE_EL = ["fire", "ice", "zap"]
const FUSE_COL = {"fire": "#ff7a2a", "ice": "#9ff0ff", "zap": "#ffe84a"}

## Fusion Cuisine Wok: the shots take fire, ice and lightning in turn (evolved: two at once).
func _fuse_shot(p: Player, b: Bullet) -> void:
	var els: Array = [FUSE_EL[p.fuse_i % 3]]
	if evolved(p, "fusion"): els.append(FUSE_EL[(p.fuse_i + 1) % 3])
	p.fuse_i += 1
	b.w = b.w.merged({"elems": els}, true); b.key = "fusion_" + els[0]; b.col = Color(FUSE_COL[els[0]])

## It lands: a different element waiting in a pool there reacts with it (the pool is used up); else it leaves its own
## pool. Evolved, its own two elements react as it lands, it leaves a pool of the first, and the third on a pool is a FUSION.
func _fuse_land(b: Bullet) -> void:
	var f: Dictionary = D.WEAPONS.fusion.fusion
	var p = b.owner
	var c: Vector2 = b.pos + Vector2(0, 14)   # from shot height down to the floor
	var els: Array = b.w.elems
	var best = null
	var bd: float = f.pool.r * 1.6
	for q in pbul:
		if q.key != "fusion_pool" or q.life <= 0 or els.has(q.w.pool_el): continue
		if q.pos.distance_to(c) < bd: bd = q.pos.distance_to(c); best = q
	var react = ""
	if best != null:
		best.life = 0.0
		react = "FUSION" if els.size() == 2 else _fuse_pair(els[0], best.w.pool_el)
	elif els.size() == 2: react = _fuse_pair(els[0], els[1])
	if react != "": _fuse_react(p, react, c, b.dmg_mul)
	if react == "" or (els.size() == 2 and react != "FUSION"): _fuse_pool(b, els[0], c)

func _fuse_pair(a: String, b: String) -> String:
	if (a == "fire" or b == "fire") and (a == "ice" or b == "ice"): return "STEAM BLAST"
	if (a == "ice" or b == "ice") and (a == "zap" or b == "zap"): return "SHATTER"
	return "OVERLOAD"

func _fuse_pool(b: Bullet, el: String, c: Vector2) -> void:
	var pd: Dictionary = D.WEAPONS.fusion.fusion.pool
	var nb = Bullet.new()
	nb.pos = c; nb.vel = Vector2.ZERO; nb.r = pd.r; nb.r0 = pd.r
	nb.dmg = pd.dps * pd.repeat * b.dmg_mul; nb.dmg_mul = b.dmg_mul; nb.life = pd.t; nb.kind = "puddle"; nb.key = "fusion_pool"
	nb.col = Color(FUSE_COL[el]); nb.pierce = 999; nb.owner = b.owner
	nb.w = {"col": FUSE_COL[el], "repeat": pd.repeat, "pool_el": el}
	if el == "ice": nb.w.slow = pd.slow
	if el == "fire": nb.w.burn = {"t": 2.0, "dps": pd.burn}
	pbul.append(nb)
	juice(c, nb.col, 8, 0.9)

func _fuse_react(p, react: String, c: Vector2, dmul: float) -> void:
	var f: Dictionary = D.WEAPONS.fusion.fusion
	evo_add(p, "fusion", 1.0)
	var col = Color("#ffffff")
	match react:
		"FUSION":
			explode_at(c, f.fuse.r, f.fuse.dmg * dmul, col, p); add_shake(8); white_flash = maxf(white_flash, 0.25)
		"STEAM BLAST":
			col = Color("#e8f4ff"); explode_at(c, f.steam.r, f.steam.dmg * dmul, col, p)
			for i in 10: puff(c + Vector2(rng.randf_range(-f.steam.r, f.steam.r) * 0.6, rng.randf_range(-40, 10)), col, 1.6)
		"SHATTER":
			col = Color(FUSE_COL.ice); explode_at(c, f.shatter.r, f.shatter.dmg * dmul, col, p, f.shatter.stun); sfx("glass")
			for i in 14: add_part({"pos": c + Vector2(0, -20), "vel": Vector2.from_angle(i * TAU / 14) * rng.randf_range(180, 320), "type": "star", "size": 5.0, "life": 0.45, "col": col, "drag": 2.0})
		"OVERLOAD":
			col = Color(FUSE_COL.zap); explode_at(c, 70.0, f.overload.dmg * dmul, col, p, 0.0, false); sfx("zap")
			var near = enemies.filter(func(e): return not e.dead and e.state != "spawn" and e.pos.distance_to(c) < f.pool.r * 1.5)
			for e in near.slice(0, 3): _chain_zap(e, false, f.overload.dmg * dmul, f.overload.n, f.overload.r, p)
			if boss_hittable() and boss.pos.distance_to(c) < f.pool.r * 1.5 + boss.r: _chain_zap(boss, true, f.overload.dmg * dmul, f.overload.n, f.overload.r, p)
	float_text(c + Vector2(0, -70), react + "!", col.lightened(0.2) if react != "FUSION" else col, 1.1, 26 if react == "FUSION" else 22)

## FUSION OVERDRIVE: the boss frozen solid for 4 s while fire, ice and lightning rain on it.
func _fin_fusion(p) -> void:
	_fin_hold(4.0)
	boss.fuse_t = 4.0
	fin_fx.append({"type": "fusion", "t": 0.0, "dur": 4.0})
	float_text(boss.pos + Vector2(0, -boss.r * 2.8), "FUSION OVERDRIVE", Color("#9ff0ff"), 2.0, 28)
	sfx("glass"); white_flash = 0.4
	_fin_hit(p, 0.25, Color("#9ff0ff"))
	for i in 9: _fin_drop(p, "pb_fusion_" + FUSE_EL[i % 3], 0.75 / 9.0, 0.5 + i * 0.3, 2.5)

## Protein Shaker: every hit is +1 GAINS; at the top the chef goes SWOLE (bigger, untouchable, punching).
func _gain(p: Player, g: Dictionary) -> void:
	if p.swole_t > 0: return
	p.gains += g.per
	if p.gains < g.max: return
	p.gains = 0.0; p.swole_t = g.evo_t if evolved(p, "protein") else g.t
	evo_add(p, "protein", 1.0)
	float_text(p.pos + Vector2(0, -112), "SWOLE!", Color("#ffb27a"), 1.6, 30); sfx("ult"); add_shake(8); buzz_for(p, 120)
	for i in 16: add_part({"pos": p.pos + Vector2(0, -30), "vel": Vector2.from_angle(i * TAU / 16) * 260.0, "type": "star", "size": 5.0, "life": 0.5, "col": Color("#ffb27a"), "drag": 2.0})

## SWOLE: the shots are punches that send veggies flying (evolved: each one sends a shockwave too).
func _swole_punch(p: Player, w: Dictionary, dmul: float, rmul: float) -> void:
	var g: Dictionary = w.gains
	_swing(p, {"dmg": g.punch.dmg, "col": w.col, "swing": {"r": g.punch.r, "arc": g.punch.arc}, "fling": {"speed": 760.0, "t": 0.55, "mul": 2.0}, "knock": 2.5}, dmul, rmul)
	p.fire_cd = 1.0 / g.punch.rate; p.recoil = 9.0
	sfx("bonk"); add_shake(4)
	if evolved(p, "protein"): explode_at(p.pos + Vector2(0, -18) + Vector2.from_angle(p.aim) * g.punch.r, g.wave.r, g.wave.dmg * dmul, Color("#ffb27a"), p)

## FLEX: the chef flexes, the boss freezes in awe for 5 s, and a giant fist comes down on it.
func _fin_protein(p) -> void:
	_fin_hold(5.0)
	fin_fx.append({"type": "flex", "t": 0.0, "dur": 2.2, "c": p.pos + Vector2(0, -30)})
	float_text(p.pos + Vector2(0, -124), "FLEX", Color("#ffb27a"), 2.0, 34)
	float_text(boss.pos + Vector2(0, -boss.r * 2.6), "!!!", Color.WHITE, 1.5, 30)
	sfx("ult"); p.swole_t = maxf(p.swole_t, 2.5)
	_fin_hit(p, 0.1, Color("#ffb27a"))
	_fin_drop(p, "pb_protein_fist", 0.9, 2.0, 4.0)

# ================================================================ Snowball Dough and Portal Waffles (the user picked these two legendaries)
## Snowball Dough: every veggie the ball chops sticks to it; it grows and hits harder.
func _snow_eat(b: Bullet, e: Enemy) -> void:
	var s: Dictionary = b.w.snow
	if b.stuck.size() >= s.max: return
	b.stuck.append(Color(D.ENEMY.get(e.type, {}).get("body", "#c84a3a")))
	b.r = b.r0 * (1.0 + s.grow * b.stuck.size()); b.dmg *= 1.0 + s.dmg
	float_text(b.pos + Vector2(0, -b.r - 26), "+1", Color("#f2dcaa"), 0.6, 14); sfx("pop")

## ...and where it stops it bursts: a blast as big as what it rolled up, the stuck veggies flying out as seeds.
func _snow_burst(b: Bullet) -> void:
	var s: Dictionary = b.w.snow
	var n: int = b.stuck.size()
	explode_at(b.pos, s.burst_r + s.per_r * n, (s.burst_dmg + s.per * n) * b.dmg_mul, Color("#f2dcaa"), b.owner)
	if n == 0: return
	float_text(b.pos + Vector2(0, -60), "DOUGH BOMB x%d!" % n, Color("#f2dcaa"), 1.1, 20 + n)
	for k in n * s.seeds:
		var nb = Bullet.new()
		var a: float = k * TAU / (n * s.seeds) + rng.randf() * 0.3
		nb.pos = b.pos; nb.vel = Vector2.from_angle(a) * 460.0; nb.r = 5.0; nb.r0 = 5.0; nb.dmg = s.seed_dmg * b.dmg_mul; nb.dmg_mul = b.dmg_mul
		nb.life = 0.6; nb.kind = "pea"; nb.key = "doughball"; nb.w = {"col": b.w.col}; nb.col = b.stuck[k % n]; nb.owner = b.owner; nb.ported = true
		pbul.append(nb)

func _gates(p) -> Array:
	return portals.filter(func(q): return q.owner == p)

## Portal Waffles: a placing shot opens a portal where it stops (blue first, then orange).
func _gate_open(b: Bullet) -> void:
	var mine: Array = _gates(b.owner)
	if mine.size() >= 2: return
	var i: int = 1 if mine.size() == 1 and mine[0].i == 0 else 0
	var at: Vector2 = b.pos - b.vel.normalized() * 22.0
	portals.append({"pos": at, "owner": b.owner, "i": i, "t": b.w.portal.t})
	sfx("zap"); float_text(at + Vector2(0, -46), "PORTAL!", Color("#4fc3ff") if i == 0 else Color("#ff9a3c"), 0.8, 16)

func _clone_shot(b: Bullet) -> Bullet:
	var nb = Bullet.new()
	for f in ["pos", "vel", "r", "r0", "dmg", "dmg_mul", "life", "kind", "key", "col", "w", "pierce", "bounce", "rot", "spin", "age", "owner", "split", "pup", "ported", "lag_until"]: nb.set(f, b.get(f))
	nb.hits = b.hits.duplicate()
	return nb

## A chef's shot (any weapon) flying into one of its portals comes out of the other, twice.
func _portal_pass(b: Bullet) -> void:
	if not b.owner is Player or b.vel == Vector2.ZERO or b.ret or b.kind in ["puddle", "stink", "whip", "thrust"] or b.w.has("orbit") or b.w.has("lob"): return
	var mine: Array = _gates(b.owner)
	if mine.size() < 2: return
	var pr: float = D.WEAPONS.portal.portal.r
	for k in 2:
		if b.pos.distance_to(mine[k].pos) < pr:
			var out: Dictionary = mine[1 - k]
			b.ported = true
			b.pos = out.pos + b.vel.normalized() * (pr + 6.0)
			var nb: Bullet = _clone_shot(b)
			var sp: float = D.WEAPONS.portal.portal.spread
			b.vel = b.vel.rotated(-sp); nb.vel = nb.vel.rotated(sp)
			pbul.append(nb)
			add_part({"pos": out.pos, "type": "ring", "size": pr * 1.4, "life": 0.25, "col": Color("#4fc3ff") if out.i == 0 else Color("#ff9a3c")})
			return

## Each frame: portals wear off, and a veggie that walks into one comes out of the other.
func _portals_tick(dt: float) -> void:
	for i in range(portals.size() - 1, -1, -1):
		portals[i].t -= dt
		if portals[i].t <= 0: portals.remove_at(i)
	if portals.size() < 2: return
	var pr: float = D.WEAPONS.portal.portal.r
	for e in enemies:
		e.port_cd -= dt
		if e.dead or e.tame or e.state == "spawn" or e.kind == "cone" or e.port_cd > 0: continue
		for gt in portals:
			if e.pos.distance_to(gt.pos) >= pr: continue
			var other: Array = portals.filter(func(q): return q.owner == gt.owner and q != gt)
			if other.is_empty(): break
			puff(e.pos + Vector2(0, -e.r), Color("#4fc3ff") if gt.i == 0 else Color("#ff9a3c"), 1.0)
			e.pos = other[0].pos; e.port_cd = 1.2; e.kb = Vector2.ZERO
			puff(e.pos + Vector2(0, -e.r), Color("#4fc3ff") if other[0].i == 0 else Color("#ff9a3c"), 1.0)
			break

# ================================================================ cursed weapons (user: "a new rarity, Cursed: you pay something for something", and "the curse never goes away")
func is_cursed(k: String) -> bool:
	return D.WEAPONS.get(k, {}).get("tier", 0) == D.CURSED

func carries(p, k: String) -> bool:
	return p is Player and not p.dead and p.weapons.has(k)

## The slot a new weapon takes when the chef's hands are full: the one in hand, unless that one is cursed (a cursed
## weapon never lets go). -1: every slot is cursed and nothing new fits.
func swap_slot(p: Player) -> int:
	if p.wi < p.weapons.size() and not is_cursed(p.weapons[p.wi]): return p.wi
	for i in p.weapons.size():
		if not is_cursed(p.weapons[i]): return i
	return -1

func hands_full_of_curses(p: Player, id: String) -> bool:
	return not p.weapons.has(id) and p.weapons.size() >= max_weapons(p) and swap_slot(p) < 0

func _cursed_hands(p: Player) -> void:
	sfx("deny"); float_text(p.pos + Vector2(0, -88), "CURSED: IT WON'T LET GO", D.RARITY[D.CURSED].col, 1.2, 16)

## Out past the Blackout Lantern's light: every hit from the lantern's carrier counts double there.
func in_dark(p, at: Vector2) -> bool:
	return carries(p, "lantern") and at.distance_to(p.pos) > D.WEAPONS.lantern.dark.r

func feed_hook(p, s: float) -> void:
	if carries(p, "hook"): p.hunger = minf(D.WEAPONS.hook.hunger.t, p.hunger + s)

func _curse_say(p: Player, tx: String) -> void:
	if t - p.curse_said < 1.5: return
	p.curse_said = t
	float_text(p.pos + Vector2(0, -96), tx, D.RARITY[D.CURSED].col, 1.0, 16)

## Each frame, for each chef: the price of every cursed weapon it carries (in hand or not: a curse doesn't wait).
func _curses(p: Player, dt: float) -> void:
	var fight: bool = (boss != null and not boss.dead) or enemies.any(func(e): return not e.dead and not e.tame and e.state != "spawn")
	if carries(p, "hook"):   # Ravenous Meat Hook: a kill feeds it; starved, it bites
		var h: Dictionary = D.WEAPONS.hook.hunger
		if fight: p.hunger -= dt
		if p.hunger <= 0:
			if hurt_player(p, h.bite, p.pos):
				p.hunger = h.t; float_text(p.pos + Vector2(0, -96), "CHOMP! IT'S HUNGRY", Color("#ff5a4a"), 1.2, 18)
			else: p.hunger = 0.3   # dashing or shielded: it tries again in a moment
	else: p.hunger = D.WEAPONS.hook.hunger.t
	if carries(p, "spoil") and p.hp > p.spoil_hp and p.spoil_hp > 0:   # Spoiled Milk Sprayer: nothing heals the chef
		p.hp = p.spoil_hp; _curse_say(p, "SPOILED: NO HEALING")
	p.spoil_hp = p.hp
	var pc: Dictionary = D.WEAPONS.peeler.possessed
	if carries(p, "peeler"):   # Possessed Peeler: a TANTRUM every 15 s, peels flying in at the chef from all round
		if p.tantrum_t > 0:
			p.tantrum_t -= dt
			if p.tantrum_t <= pc.t and not p.tantrum_hit:
				p.tantrum_hit = true
				for i in pc.n:
					var a: float = i * TAU / pc.n
					eshoot(p.pos + Vector2(0, -18) + Vector2.from_angle(a) * pc.ring, a + PI, pc.speed, "leaf")
		elif fight:
			p.tantrum_cd -= dt
			if p.tantrum_cd <= 0:
				p.tantrum_cd = pc.every; p.tantrum_t = pc.t + pc.warn; p.tantrum_hit = false
				float_text(p.pos + Vector2(0, -100), "TANTRUM!", Color("#9be86a"), 1.2, 22); sfx("deny"); add_shake(4)
				for i in pc.n: add_part({"pos": p.pos + Vector2(0, -18) + Vector2.from_angle(i * TAU / pc.n) * pc.ring, "type": "dot", "size": 6.0, "life": pc.warn, "col": Color("#9be86a")})
	else:
		p.tantrum_t = 0.0; p.tantrum_cd = pc.every
	if p.wi < p.weapons.size() and p.weapons[p.wi] == "peeler":   # ...and in hand it aims and fires by itself
		var tg = nearest_target(p, pc.r)
		var raging: bool = p.tantrum_t > 0 and p.tantrum_t <= pc.t
		if raging: p.aim = t * 14.0   # spinning, spraying everywhere
		elif tg != null: p.aim = (tg - (p.pos + Vector2(0, -18))).angle()
		p.facing = 1 if cos(p.aim) >= 0 else -1
		p.inp.fire = raging or tg != null; p.fire_forced = true
	elif p.fire_forced:
		p.fire_forced = false; p.inp.fire = false

## Spoiled Milk: the rot jumps from a spoiled veggie to the nearest fresh one.
func _spoil_spread(e: Enemy) -> void:
	var sp: Dictionary = D.WEAPONS.spoil.spoil
	var best = null
	for q in enemies:
		if q != e and not q.dead and q.spoil_t <= 0 and q.state != "spawn" and q.pos.distance_to(e.pos) < sp.jump and (best == null or q.pos.distance_to(e.pos) < best.pos.distance_to(e.pos)): best = q
	if best == null: return
	best.spoil_t = sp.t; best.spoil_dps = e.spoil_dps; best.spoil_owner = e.spoil_owner; best.spoil_jump = sp.every
	for i in 6: add_part({"pos": e.pos.lerp(best.pos, i / 5.0) + Vector2(0, -e.r), "vel": Vector2(0, -30), "type": "dot", "size": 3.0, "life": 0.4, "col": Color("#b8e86a")})

# ================================================================ meme weapons (user: "meme weapons")
## A veggie chopped while a meme weapon was in hand: Stonks climbs, Aura farms, Ohio charges its evolution.
var portals = []   # Portal Waffles: {pos, owner, i (0 blue, 1 orange), t}
var aura_busy = false   # the MAX AURA blast's own kills farm nothing (no blast chains)
func _meme_kill(e: Enemy, p: Player) -> void:
	var at: Vector2 = e.pos + Vector2(0, -e.r * 2 - 34)
	match e.hit_w:
		"stonks":
			var s: Dictionary = D.WEAPONS.stonks.stonks
			p.stonks = minf(s.max, p.stonks + s.per)
			float_text(at, "STONKS +%d%%" % roundi(p.stonks * 100), Color("#5ae06a"), 0.8, 16)
			add_part({"pos": at + Vector2(0, 10), "vel": Vector2(30, -120), "type": "star", "size": 4.0, "life": 0.5, "col": Color("#5ae06a")})
		"aura":
			if aura_busy: return
			var a: Dictionary = D.WEAPONS.aura.aura
			p.aura += a.per
			float_text(at, "+%d AURA" % a.per, Color("#ffd23d"), 0.8, 16)
			if p.aura >= a.max: p.aura = 0; _aura_blast(p, a)
		"ohio": evo_add(p, "ohio", 1.0)

## MAX AURA: a golden wave from the chef hits every veggie in the room (and the boss).
func _aura_blast(p: Player, a: Dictionary) -> void:
	aura_busy = true
	for e in enemies.duplicate():
		if not e.dead and e.state != "spawn": damage_enemy(e, a.dmg * p.dmg_mul, e.pos - p.pos, true, p)
	if boss_hittable(): Bosses.damage(self, a.boss * p.dmg_mul, true, false, p)
	aura_busy = false
	white_flash = 0.45; add_shake(12); sfx("legendary"); buzz_for(p, 120)
	float_text(p.pos + Vector2(0, -110), "MAX AURA!", Color("#ffd23d"), 1.6, 28)
	for i in 3: add_part({"pos": p.pos + Vector2(0, -20), "type": "wave", "size": 500.0 + i * 260.0, "life": 0.5 + i * 0.15, "col": Color("#ffd23d")})
	for i in 24: add_part({"pos": p.pos + Vector2(0, -24), "vel": Vector2.from_angle(i * TAU / 24) * 420.0, "type": "star", "size": 5.0, "life": 0.6, "col": Color("#fff4b0"), "drag": 1.5})

## Rizz Ricotta's heartbreak: the crush blows up in hearts, hitting everyone who crowded round it.
func _rizz_pop(e: Enemy) -> void:
	var c: Vector2 = e.pos + Vector2(0, -e.r)
	var w: Dictionary = D.WEAPONS.rizz.rizz
	float_text(c + Vector2(0, -e.r - 40), "REJECTED", Color("#ff5aa0"), 1.1, 22); sfx("pop"); add_shake(5)
	for i in 14: add_part({"pos": c, "vel": Vector2.from_angle(i * TAU / 14) * rng.randf_range(160, 300), "type": "star", "size": 5.0, "life": 0.5, "col": Color("#ff7ac0"), "drag": 2.0})
	explode_at(c, w.boom, e.rizz_dmg, Color("#ff5aa0"), e.rizz_owner)

## Skill Issue Skillet: whatever just bit the chef takes it back, hard.
func _skill_issue(p: Player, src: Vector2) -> void:
	var dmg: float = D.WEAPONS.skillissue.issue.thorns * p.dmg_mul
	var bit = null
	for e in enemies:
		if not e.dead and e.state != "spawn" and e.pos.distance_to(src) < e.r + 30 and (bit == null or e.pos.distance_to(src) < bit.pos.distance_to(src)): bit = e
	if bit != null:
		damage_enemy(bit, dmg, bit.pos - p.pos, true, p)
		float_text(bit.pos + Vector2(0, -bit.r * 2 - 30), "SKILL ISSUE", Color("#ff8a7a"), 1.0, 18)
	elif boss_hittable() and boss.pos.distance_to(src) < boss.r * 1.6:
		Bosses.damage(self, dmg, true, false, p)
		float_text(boss.pos + Vector2(0, -boss.r * 2.6), "SKILL ISSUE", Color("#ff8a7a"), 1.0, 20)

const OHIO_LAWS = {"giant": ["GIANT", "Huge okra that pierce."], "tiny": ["TINY", "Small, very fast okra."], "bounce": ["BOUNCY", "Okra bounce off the walls."], "boomerang": ["BOOMERANG", "Okra come back to you."], "homing": ["HUNTING", "Okra chase the veggies."], "boom": ["EXPLODING", "Okra blow up."], "split": ["SPLITTING", "Okra burst into darts."], "flip": ["FLIPPING", "Hit veggies flip like pancakes."], "warp": ["WARPING", "Hit veggies vanish and turn up elsewhere."], "seeds": ["SEEDING", "Hits drop three little hunting okra."]}

## Only In Ohio Okra: every room makes a new law for the okra (evolved: two, from three more kinds), never last room's.
func _ohio_roll(p: Player) -> void:
	var w: Dictionary = D.WEAPONS.ohio
	var evo_on: bool = evolved(p, "ohio")
	var pool: Array = (w.ohio.odd + (w.ohio.evo_odd if evo_on else [])).filter(func(o): return not p.ohio_rule.has(o))
	pool.shuffle()
	var pick: Array = pool.slice(0, 2 if evo_on else 1)
	if "giant" in pick and "tiny" in pick: pick[pick.find("tiny")] = pool[2]   # the two sizes would cancel out
	p.ohio_rule = pick; p.ohio_room = room
	toast_for(p, "OHIO LAW: " + " + ".join(PackedStringArray(pick.map(func(o): return OHIO_LAWS[o][0] + " OKRA"))), " ".join(PackedStringArray(pick.map(func(o): return OHIO_LAWS[o][1]))), Color("#7affe0"), 2.6)

func _ohio_shot(p: Player, b: Bullet, w: Dictionary) -> void:
	if p.ohio_room != room or p.ohio_rule.is_empty(): _ohio_roll(p)   # picked up mid-room
	var pick: Array = p.ohio_rule
	for odd in pick:
		match odd:
			"giant": b.r *= 2.2; b.r0 = b.r; b.dmg *= 1.6; b.pierce += 2
			"tiny": b.r *= 0.55; b.r0 = b.r; b.vel *= 1.8; b.pierce += 1
			"bounce": b.bounce += 3
			"boomerang": b.w = b.w.merged({"boomerang": true}, true)
			"homing": b.w = b.w.merged({"homing": 7.0}, true)
			"boom": b.w = b.w.merged({"explode": {"r": 75.0, "dmg": 2.5}}, true)
			"split": b.w = b.w.merged({"split": {"n": 6, "dmg": 0.8, "speed": 420.0, "life": 0.4, "r": 4.0, "kind": "dart", "col": w.col}}, true)
			_: b.w = b.w.merged({"odd": b.w.get("odd", []) + [odd]}, true)   # flip, warp, seeds: done when it hits (_ohio_hit)

func _ohio_hit(b: Bullet, e: Enemy) -> void:
	for odd in b.w.odd: _ohio_odd(b, e, odd)

func _ohio_odd(b: Bullet, e: Enemy, odd: String) -> void:
	match odd:
		"flip":   # flipped like a pancake
			if e.air_t <= 0: e.air_t = D.WEAPONS.flipper.flip.t; e.stun_t = maxf(e.stun_t, e.air_t); e.kb = Vector2.ZERO
		"warp":   # gone, and somewhere else in the room
			if e.kind != "cone" and not e.tame:
				puff(e.pos + Vector2(0, -e.r), Color("#7affe0"), 1.2)
				e.pos = World.random_floor_spot(room, e.pos, 140.0, rng)
				puff(e.pos + Vector2(0, -e.r), Color("#7affe0"), 1.2)
		"seeds":   # three little okra that hunt
			for k in 3:
				var nb = Bullet.new()
				nb.pos = b.pos; nb.vel = Vector2.from_angle(rng.randf() * TAU) * 380.0; nb.r = 4.5; nb.r0 = 4.5; nb.dmg = b.dmg * 0.5; nb.dmg_mul = b.dmg_mul
				nb.life = 1.2; nb.kind = "blob"; nb.key = "ohio"; nb.w = {"col": b.w.col, "homing": 8.0}; nb.col = b.col; nb.owner = b.owner; nb.hits = {e: true}
				pbul.append(nb)

## OHIO FINAL BOSS: the world turns upside down, the boss shrinks for 5 s (held, double damage) and giant okra rain on it.
func _fin_ohio(p) -> void:
	_fin_hold(5.0)
	boss.ohio_t = 5.0
	fin_fx.append({"type": "ohio", "t": 0.0, "dur": 1.6})
	float_text(boss.pos + Vector2(0, -boss.r * 2.8), "ONLY IN OHIO", Color("#7affe0"), 2.0, 28)
	sfx("glass")
	_fin_hit(p, 0.3, Color("#7affe0"))
	for i in 8: _fin_drop(p, "pb_ohio", 0.7 / 8.0, 0.6 + i * 0.22, 3.0)

# ================================================================ bullets
# A plain shot flies on until a wall, a prop or a veggie stops it (user: shots vanished mid-air); these keep their
# written life because their range is how they work (flames, lobs, boomerangs, orbiters, mines, splitters...).
const SHOT_KEEP_LIFE = ["portal", "lob", "orbit", "vortex", "drag", "mine", "boomerang", "split", "hop", "melee", "beam", "bola", "vac", "flail", "guard"]
const SHOT_SHORT_KINDS = ["flame", "steam", "lasso", "puddle", "stink", "whip", "thrust"]
const SHOT_MAX_AGE = 6.0   # a shot that never finds a wall (homing round and round) still ends

func _flies_on(b: Bullet, w: Dictionary) -> bool:
	if b.vel == Vector2.ZERO or b.kind in SHOT_SHORT_KINDS: return false
	for k in SHOT_KEEP_LIFE:
		if w.has(k): return false
	return true

func update_pbullets(dt: float) -> void:
	_portals_tick(dt)
	for i in range(pbul.size() - 1, -1, -1):
		if i >= pbul.size(): continue
		var b: Bullet = pbul[i]
		var w: Dictionary = b.w
		b.age += dt
		if w.get("tier", 0) >= 4 and rng.randf() < dt * 20:   # legendary and mythic shots leave a sparkle trail
			add_part({"pos": b.pos, "vel": -b.vel * 0.1, "type": "star", "size": rng.randf_range(2, 4), "life": 0.35, "col": D.RARITY[w.tier].col.lightened(0.3)})
		if b.kind == "whip" or b.kind == "thrust":   # only the noodle's (or breadstick's) look: its crack already hit
			b.life -= dt
			if b.life <= 0: pbul.remove_at(i)
			continue
		var lob = w.has("lob")   # in the air: over walls and veggies until it lands
		if w.has("homing"):
			var tg = nearest_foe(b.pos, 380, b.hits)
			if tg != null:
				var cur = b.vel.angle()
				var s = b.vel.length()
				var da = wrapf((tg - b.pos).angle() - cur, -PI, PI)
				var turn: float = maxf(w.homing, 1.5 * s / maxf(b.pos.distance_to(tg), 1.0))   # close in, turn tighter than the circle round it (user: they orbited the veggie)
				b.vel = Vector2.from_angle(cur + clampf(da, -turn * dt, turn * dt)) * s
		if w.get("boomerang", false):
			if not b.ret and b.age > w.life * 0.5:
				b.ret = true; b.hits.clear()
			if b.ret and b.owner:
				var home: Vector2 = b.owner.pos + Vector2(0, -18)
				var s = minf(950, b.vel.length() + 1400 * dt)
				b.vel = (home - b.pos).normalized() * s
				if b.pos.distance_to(home) < 28 or b.age > 3:
					if w.has("crepe") and not w.has("giant"):   # caught (a crepe lost for 3 s breaks the streak)
						if b.age > 3: b.owner.crepe_n = 0
						elif t - b.owner.crepe_last > 0.3: b.owner.crepe_n += 1; b.owner.crepe_last = t   # one count per throw
						else: b.owner.crepe_last = t
					pbul.remove_at(i); continue
		if w.has("vortex"):
			b.vel *= exp(-2.2 * dt); _vortex_tick(b, dt)
		if w.has("drag"): b.vel *= exp(-w.drag * dt)
		var orbit = w.has("orbit") and b.owner != null
		if orbit:
			b.ang += w.orbit.spd * dt
			var spot: Vector2 = b.owner.pos + Vector2(0, -18) + Vector2.from_angle(b.ang) * w.orbit.r * minf(1.0, b.age * 4.0)
			b.vel = (spot - b.pos) / dt
			if fmod(b.age, 0.4) < dt: b.hits.clear()   # orbiters bonk the same veggie again every 0.4 s
			if w.has("reflect"): reflect_near(b.pos, b.r + 6.0, b.owner, w.reflect * b.dmg_mul, b.owner.pos + Vector2(0, -18))
		if w.has("repeat") and fmod(b.age, w.repeat) < dt: b.hits.clear()   # ink puddles sting again
		if b.kind == "flame": b.r = b.r0 * (1 + b.age * 3)
		if w.has("grow"):   # ice cube: bigger and harder-hitting the farther it slides
			var gk: float = 1.0 + w.grow * minf(1.0, b.age / w.life)
			b.r = b.r0 * gk; b.dmg = w.dmg * b.dmg_mul * gk
		if b.lag_until > 0:
			if b.lag_until > t and b.age > w.lag.at: continue   # frozen mid-air (its life waits too)
			if b.lag_until <= t: b.lag_until = 0.0; b.vel *= w.lag.mul   # ...and off it goes, faster
		var o = b.pos
		b.pos += b.vel * dt; b.rot += dt * (14.0 if b.kind == "wheel" else 10.0)
		if b.skin != "" and rng.randf() < dt * 12: skin_burst(b.skin, b.pos, 1, 30.0, false, true)
		if not b.ported and portals.size() >= 2: _portal_pass(b)
		if w.has("wave"): b.pos += b.vel.orthogonal().normalized() * cos(b.age * w.wave.f) * w.wave.a * w.wave.f * dt
		if b.mate != null:   # String Cheese Bolas: once far enough apart the balls fly on side by side; the string cuts what it crosses
			if b.pos.distance_to(b.mate.pos) >= w.bola.w: b.vel = (b.vel + b.mate.vel) / 2; b.mate.vel = b.vel
			if b.cut != null: _bola_cut(b)
		if not b.ret and (not _flies_on(b, w) or b.age > SHOT_MAX_AGE): b.life -= dt
		var dead = b.life <= 0
		var tx = int(floor(b.pos.x / T))
		var ty = int(floor(b.pos.y / T))
		if not dead and not b.ret and not orbit and not lob and room.solid(tx, ty):
			var pr = null
			for q in room.props:
				if q.tx == tx and q.ty == ty: pr = q
			if pr: hit_prop(pr, maxf(1, b.dmg))
			elif room.secret != "" and World.door_tiles(room.secret).has(ty * D.RW + tx): hit_secret(b.dmg)
			if w.has("vortex"):
				b.pos = o; b.vel = Vector2.ZERO
			elif b.bounce > 0 and pr == null:
				b.bounce -= 1; b.banked = true
				if room.solid(int(floor(b.pos.x / T)), int(floor(o.y / T))): b.vel.x = -b.vel.x
				if room.solid(int(floor(o.x / T)), int(floor(b.pos.y / T))): b.vel.y = -b.vel.y
				b.pos = o; sfx("bonk")
			elif w.get("boomerang", false):
				b.ret = true; b.hits.clear(); b.pos = o
			else:
				dead = true
				if b.kind != "flame":
					juice(o, b.col if b.kind == "blob" else Color("#dddddd"), 3, 0.4)
		var mine = w.get("mine")
		var hr: float = b.r if mine == null else mine.r   # mines go off when a veggie comes near
		if mine != null and b.age < mine.arm: hr = -999.0
		if not dead and not lob:
			for e in enemies:
				if e.state == "spawn" or e.dead or b.hits.has(e): continue
				if b.pos.distance_to(e.pos + Vector2(0, -e.r)) < e.r + hr:
					if e.type == "lobster" and lobster_blocks(e, b):
						dead = true; break
					b.hits[e] = true; _bullet_hit(b, e, false)
					b.pierce -= 1
					if b.pierce < 0:
						dead = true; break
					if w.has("ricochet"):
						_ricochet(b); break
		if not dead and not lob and boss_hittable() and not b.hits.has("boss") and b.pos.distance_to(Vector2(boss.pos.x, boss.pos.y - boss.r)) < boss.r * 0.9 + hr:
			b.hits["boss"] = true; _bullet_hit(b, boss, true); juice(b.pos, Color(boss.color), 3, 0.5)
			b.pierce -= 1
			if b.pierce < 0: dead = true
		if dead:
			var j = pbul.find(b)
			if j >= 0: pbul.remove_at(j)
			if b.mate != null: b.mate.mate = null; b.mate = null   # one ball down: the string is gone
			_bullet_end(b)

## Double Boiler: the ghost copy goes out, unless the chef left the room meanwhile.
func _echo_shot(c: Bullet, rm) -> void:
	if rm != room or state != "play": return
	pbul.append(c)
	add_part({"pos": c.pos, "type": "ring", "size": 16.0, "life": 0.2, "col": Color("#cfefff")})

## Spill-Over Saucepan: damage past a chop pours onto the nearest veggie within r, and on from there, n times at most.
func _spill(from: Enemy, over: float, n: int, r: float, owner) -> void:
	var at: Enemy = from
	while n > 0 and over > 0.05:
		var best: Enemy = null
		var bd: float = r * r
		for e in enemies:
			if e.dead or e.state == "spawn": continue
			var dd = at.pos.distance_squared_to(e.pos)
			if dd < bd: bd = dd; best = e
		if best == null: return
		for k in 6: add_part({"pos": at.pos.lerp(best.pos, k / 5.0) + Vector2(0, -best.r - sin(k / 5.0 * PI) * 30), "type": "dot", "size": 4.0, "life": 0.35, "col": Color("#d8442a")})
		damage_enemy(best, over, best.pos - at.pos, false, owner)
		float_text(best.pos + Vector2(0, -best.r * 2 - 30), "SPILL!", Color("#ff7a5a"), 0.6, 14)
		if not best.dead: return
		over = -best.hp; at = best; n -= 1

## Blood Orange Juicer: each veggie it chops fills the glass; a full glass is half a heart, kept till the chef is hurt.
## Caviar Cannon: a crit cracks into pearls that fly off after other veggies (never the one just hit).
func _pearls(b: Bullet, hit_key) -> void:
	var pw: Dictionary = b.w.duplicate(); pw.erase("pearls"); pw.crit = 0.0
	for i in b.w.pearls:
		var a: float = i * TAU / b.w.pearls + rng.randf_range(-0.4, 0.4)
		var nb = Bullet.new()
		nb.pos = b.pos; nb.vel = Vector2.from_angle(a) * 420.0; nb.r = 4.5; nb.r0 = 4.5; nb.dmg = b.dmg * 0.5; nb.dmg_mul = b.dmg_mul
		nb.life = 0.7; nb.kind = "pea"; nb.key = "cloves"; nb.w = pw; nb.col = Color("#f3ead0"); nb.owner = b.owner; nb.rot = a; nb.ang = a
		nb.hits[hit_key] = true
		pbul.append(nb)

## A legendary weapon's helper (a Pip-style "helper" turret with its own look and shot): Ghost Pepper spirits, the
## Golden Goose's gosling, Gingerbread houses (which stay put). At cfg.max the oldest one makes way.
func ally(p: Player, at: Vector2, look: String, cfg: Dictionary) -> void:
	var mine = turrets.filter(func(q): return q.get("look", "") == look and q.owner == p)
	if mine.size() >= cfg.max:
		var old = mine[0]
		for q in mine:
			if q.t < old.t: old = q
		turrets.erase(old)
	var at0 = at
	for k in 8:   # two blasts on one veggie would stack two helpers in one spot: step this one aside
		if not mine.any(func(q): return q in turrets and q.pos.distance_to(at) < 30): break
		at = at0 + Vector2.from_angle(rng.randf() * TAU) * (36 + 10 * k)
	var spot: Vector2 = p.pos if room.solid(int(at.x / T), int(at.y / T)) else at   # never inside a wall
	turrets.append({"kind": "helper", "look": look, "pos": spot, "t": cfg.life, "max": cfg.life, "cd": 0.4, "recoil": 0.0, "owner": p, "ang": rng.randf() * TAU,
		"still": cfg.get("still", false), "rate": cfg.rate, "shot": cfg.shot, "skin": ""})
	for i in 8: puff(spot + Vector2(rng.randf_range(-14, 14), -14 + rng.randf_range(-10, 10)), Color(cfg.shot.col), 0.8)

## Sauce Circle Brush (user: walking a whole circle wasn't practical): each stroke paints a ring of sauce round the
## veggie it's aimed at (fin_fx "sring"); a moment later the ring closes and everything inside takes cfg.dmg (the
## boss x cfg.boss), and a stinging, slowing pool is left behind. Evolved: bigger rings that set what's inside on
## fire, and the pool lasts twice as long.
func _brush(p: Player, w: Dictionary, dmul: float) -> void:
	var cfg: Dictionary = w.brush
	var eye: Vector2 = p.pos + Vector2(0, -18)
	var tg = nearest_foe(eye + Vector2.from_angle(p.aim) * 120.0, cfg.reach)
	var c: Vector2 = (tg + Vector2(0, 16)) if tg != null else p.pos + Vector2.from_angle(p.aim) * 150.0
	if c.distance_to(p.pos) > cfg.reach: c = p.pos + (c - p.pos).limit_length(cfg.reach)
	var r: float = cfg.r * (1.4 if evolved(p, "brush") else 1.0)
	fin_fx.append({"type": "sring", "c": c, "r": r, "t": 0.0, "dur": cfg.paint + 0.35, "paint": cfg.paint})
	sfx("squirt")
	later(cfg.paint, _brush_close.bind(p, w, c, r, dmul, room))

func _brush_close(p: Player, w: Dictionary, c: Vector2, r: float, dmul: float, rr) -> void:
	if rr != room: return
	var cfg: Dictionary = w.brush
	var fire: bool = evolved(p, "brush")
	var inside = func(at: Vector2, pad: float): return ((at - c) / Vector2(r + pad, (r + pad) * 0.55)).length() <= 1.0
	var n = 0
	for e in enemies.duplicate():
		if e.dead or e.state == "spawn" or not inside.call(e.pos, e.r * 0.5): continue
		n += 1
		if fire: e.burn_t = maxf(e.burn_t, 3.0); e.burn_dps = maxf(e.burn_dps, cfg.dmg * dmul * 0.3)
		damage_enemy(e, cfg.dmg * dmul, Vector2.ZERO, true, p)
	if boss_hittable() and inside.call(boss.pos, boss.r):
		n += 1; Bosses.damage(self, cfg.dmg * dmul * cfg.boss, true, false, p)
		if fire: boss.burn_t = maxf(boss.get("burn_t", 0.0), 3.0)
	evo_add(p, "brush", n)
	var b = Bullet.new()   # the pool it leaves
	b.pos = c; b.vel = Vector2.ZERO; b.r = r * 0.75; b.r0 = b.r; b.dmg = w.dmg * dmul; b.dmg_mul = dmul; b.life = cfg.pool * (2.0 if fire else 1.0); b.kind = "puddle"; b.key = "brush"
	b.col = Color(w.col); b.pierce = 999; b.owner = p; b.w = {"col": w.col, "slow": cfg.slow, "repeat": cfg.repeat}
	pbul.append(b)
	for i in 14:
		var a: float = i * TAU / 14
		add_part({"pos": c + Vector2(cos(a) * r, sin(a) * r * 0.55 - 6), "vel": Vector2(rng.randf_range(-30, 30), rng.randf_range(-160, -60)), "type": "ember", "size": rng.randf_range(2.5, 4.5), "life": 0.5, "col": [Color("#e8442a"), Color("#ff8a3a"), Color("#ffd24a")].pick_random(), "drag": 1.5})
	add_part({"pos": c, "type": "wave", "size": r * 2.2, "life": 0.35, "col": Color("#ff3045" if fire else "#e8442a")})
	if n > 0:
		float_text(c + Vector2(0, -95), ("ABLAZE! x%d" if fire else "SAUCED! x%d") % n, Color("#ff3045" if fire else "#ff8a3a"), 1.0, 20)
		sfx("splat"); add_shake(3 if fire else 2)

## Puppet Master Ladle: each hit ties a string; at cfg.n the veggie is cut loose (a kill: drops, combo). Any veggie the ladle kills (user) dangles behind the chef as a "puppet" turret
## (kill_enemy -> _puppet_join). At the cap the oldest one pops.
func _string(e: Enemy, p: Player, cfg: Dictionary) -> void:
	e.pup_n += 1
	add_part({"pos": e.pos + Vector2(0, -e.r * 2.2), "vel": Vector2(0, -40), "type": "star", "size": 4.0, "life": 0.4, "col": Color("#c890ff")})
	if e.pup_n < cfg.n: return
	e.hit_w = "puppet"; e.hit_by = p
	kill_enemy(e)

func _puppet_join(e: Enemy, p: Player) -> void:
	var cfg: Dictionary = D.WEAPONS.puppet.puppet
	var mine = turrets.filter(func(q): return q.get("kind", "") == "puppet" and q.owner == p and q.t > 0)
	var evo_on: bool = p.evolved.has("puppet")   # Marionette King: more of them, and they stay for the whole floor
	if mine.size() >= (cfg.evo_max if evo_on else cfg.max):
		mine[0].t = 0.0   # update_turrets pops it next frame
	var life: float = 9999.0 if evo_on else cfg.life
	turrets.append({"kind": "puppet", "look": e.type, "pos": e.pos, "t": life, "max": life, "cd": 0.0, "recoil": 0.0, "owner": p, "ang": rng.randf() * TAU, "skin": ""})
	float_text(e.pos + Vector2(0, -e.r * 2 - 30), "PUPPET!", Color("#c890ff"), 0.8, 18); sfx("tink")

## ...and every ladle shot is fired again by each of the chef's puppets, at what the chef aims at.
func _puppet_shots(p: Player, b: Bullet, hand: Vector2) -> void:
	var tg = nearest_foe(hand + Vector2.from_angle(p.aim) * 220, 200)
	var at: Vector2 = tg if tg != null else hand + Vector2.from_angle(p.aim) * 320
	for tt in turrets:
		if tt.get("kind", "") != "puppet" or tt.owner != p or tt.t <= 0: continue
		var from: Vector2 = tt.pos + Vector2(0, -22)
		var a: float = (at - from).angle()
		var c = Bullet.new()
		c.pos = from; c.vel = Vector2.from_angle(a) * b.vel.length(); c.r = b.r; c.r0 = b.r; c.dmg = b.dmg; c.dmg_mul = b.dmg_mul; c.life = b.life
		c.kind = b.kind; c.key = b.key; c.w = b.w; c.col = b.col; c.pierce = b.pierce; c.bounce = b.bounce; c.rot = a; c.ang = a; c.owner = p; c.pup = true
		pbul.append(c); tt.recoil = 1.0

## A puppet's time is up: it pops in a blast.
func puppet_pop(tt: Dictionary) -> void:
	var cfg: Dictionary = D.WEAPONS.puppet.puppet
	explode_at(tt.pos + Vector2(0, -18), cfg.r, cfg.pop * tt.owner.dmg_mul, Color("#c890ff"), tt.owner, 0.0, false)
	sfx("pop")

# ================================================================ mythic evolution (D.EVOLVE)
## True when the chef holds mythic `k` (any mythic, if empty) and it has evolved this run.
func evolved(p, k := "") -> bool:
	if p.wi >= p.weapons.size(): return false
	var held: String = p.weapons[p.wi]
	return (k == "" or held == k) and p.evolved.has(held)

## The evolution bar of mythic `k`, 0..1: a mythic evolved in an earlier run starts at D.EVO_MASTERY.
func evo_charge(p, k: String) -> float:
	if not p.evo.has(k): p.evo[k] = D.EVO_MASTERY if Meta.evolved.has(k) else 0.0
	return p.evo[k]

## Fills mythic `k`'s bar by `n` of its D.EVOLVE goal (less of it in later kitchens, x D.EVO_BOSS while a boss is
## up), or by `n` of the whole bar when `frac`. Full, the chef can evolve it (user: the player presses EVOLVE).
func evo_add(p, k: String, n: float, frac = false) -> void:
	if guest or p.dead or p.evolved.has(k) or not D.EVOLVE.has(k) or p.pid >= 1000 or not p.weapons.has(k): return   # only a mythic the chef carries (user: EVOLVED came up for a pantry it didn't have)
	var was: float = evo_charge(p, k)
	if was >= 1.0: return
	var bar: float = was
	if frac: bar += n
	else: bar += n / (D.EVOLVE[k].goal * D.EVO_KITCHEN[mini(fi, 4)]) * (D.EVO_BOSS if boss != null and not boss.dying else 1.0)
	p.evo[k] = minf(1.0, bar)
	if bar >= 1.0:
		float_text(p.pos + Vector2(0, -100), "READY TO EVOLVE!", Color("#ff3045"), 1.8, 20); sfx("ready"); buzz_for(p, 90)

## The EVOLVE button lights up: the held mythic's bar is full and it hasn't evolved yet.
func evo_ready(p) -> bool:
	if p.dead or p.wi >= p.weapons.size() or cine != null or state != "play": return false
	var k: String = p.weapons[p.wi]
	return D.EVOLVE.has(k) and not p.evolved.has(k) and float(p.evo.get(k, 0.0)) >= 1.0

func player_of(pid: int):
	for q in players:
		if q.pid == pid: return q
	return null

## The evolution cutscene (D.EVO_SHOW s, the world stands still): the weapon rises over the chef gathering light,
## bursts into shards, and comes back together as its evolved self (entity_view._draw_evolving, hud._evolve_card).
func start_evolve(p) -> void:
	cine = {"kind": "evolve", "t": 0.0, "dur": D.EVO_SHOW, "pid": p.pid, "k": p.weapons[p.wi]}
	sfx("whir"); buzz_for(p, 60)

func evolve_step(c: Dictionary, dt: float) -> void:
	var p = player_of(c.pid)
	if p == null: return
	var at: Vector2 = p.pos + Vector2(0, -40 - 90 * minf(1.0, c.t / 0.8))
	if c.t < 1.45:
		shake = maxf(shake, c.t * 2.5)
		if rng.randf() < 0.7:   # light gathers into it
			var a: float = rng.randf() * TAU
			var d: float = rng.randf_range(90, 170)
			add_part({"pos": at + Vector2.from_angle(a) * d, "vel": -Vector2.from_angle(a) * d / 0.45, "type": "star", "size": rng.randf_range(2, 4.5), "life": 0.45, "col": Color("#ff3045") if rng.randf() < 0.5 else Color("#ffd23d")})
	if c.t >= 1.45 and not c.get("burst", false):   # it shatters
		c.burst = true
		white_flash = 0.8; add_shake(16); sfx("boom"); sfx("mythic"); buzz_for(p, 180)
		flash_light(at, Color("#ff3045"), 2.8, 3.0)
		for i in 40: add_part({"pos": at, "vel": Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(160, 460), "type": "star", "size": rng.randf_range(3, 7), "life": rng.randf_range(0.5, 1.0), "col": [Color("#ff3045"), Color("#ffd23d"), Color.WHITE].pick_random(), "drag": 2.0})
	if c.t >= 1.9 and not c.get("forged", false):   # ...and comes back evolved
		c.forged = true
		sfx("legendary"); add_shake(8)
		for i in 3: add_part({"pos": at, "type": "wave", "size": 180.0 + i * 120, "life": 0.5 + i * 0.15, "col": Color("#ffd23d") if i != 1 else Color("#ff3045")})

func evolve_done(c: Dictionary) -> void:
	var p = player_of(c.pid)
	if p != null: _evolve(p, c.k)

## Evolved for good this run (Meta.evolved keeps it for the Codex and the next runs' head start).
func _evolve(p, k: String) -> void:
	p.evolved[k] = true; p.evo[k] = 1.0
	if p == me and arena.is_empty() and not Meta.evolved.has(k): Meta.evolved[k] = true; Meta.save()
	if k == "puppet":
		for q in turrets:
			if q.get("kind", "") == "puppet" and q.owner == p: q.t = 9999.0; q.max = 9999.0

## The finisher button lights up: the held mythic has evolved, a boss is in its second half (it opened the fight and skipped
## the first half) and can be hit, and this fight's is still unused.
func fin_ready(p) -> bool:
	return not p.dead and not p.fin_spent and evolved(p) and boss_hittable() and boss.phase2 and cine == null

## Unleashes the held evolved mythic's finisher (D.EVOLVE fin): about D.FIN_PCT of the boss's health, once a boss fight.
func finisher(p) -> void:
	var k: String = p.weapons[p.wi]
	p.fin_spent = true
	sfx("mythic"); add_shake(10); buzz_for(p, 140)
	flash_light(p.pos + Vector2(0, -30), Color("#ff3045"), 2.4, 2.6)
	banner = {"title": D.EVOLVE[k].fin, "sub": D.EVOLVE[k].name, "t": 0.3, "dur": 2.2, "col": Color("#ff3045")}
	call("_fin_" + k, p)

## One blow of a finisher: `share` of its D.FIN_PCT, through leaves and the damage cap.
func _fin_hit(p, share: float, col := Color("#ff3045")) -> void:
	if boss == null or boss.dying or boss.dead: return
	var c: Vector2 = boss.pos + Vector2(rng.randf_range(-boss.r, boss.r) * 0.6, -boss.r - rng.randf_range(0, boss.r))
	Bosses.damage(self, boss.max_hp * D.FIN_PCT * share, true, false, p, true)
	add_part({"pos": c, "type": "ring", "size": 60.0, "life": 0.25, "col": col})
	for i in 5: add_part({"pos": c, "vel": Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(120, 300), "type": "star", "size": rng.randf_range(2.5, 5), "life": 0.4, "col": col.lightened(0.3), "drag": 2.0})

## The boss can't act for `s` seconds and takes double damage (King Cabbage loses his leaves for it).
func _fin_hold(s: float) -> void:
	if boss == null or boss.dying: return
	if boss.kind == "cabbage": boss.leaves = 0
	boss.bare_t = maxf(boss.bare_t, s)

## A THOUSAND CUTS: time stands still (a "fin" cutscene) while cut after cut piles up on the boss, then they all land at once.
func _fin_katana(p) -> void:
	cine = {"kind": "fin", "k": "katana", "t": 0.0, "dur": 1.8, "pid": p.pid}

func fin_step(c: Dictionary, dt: float) -> void:
	var p = player_of(c.pid)
	if p == null or boss == null or c.k != "katana": return
	var bc: Vector2 = boss.pos + Vector2(0, -boss.r)
	c.cd = c.get("cd", 0.0) - dt
	if c.t < 1.1 and c.cd <= 0:
		c.cd = 0.085
		var off := Vector2(rng.randf_range(-boss.r, boss.r), rng.randf_range(-boss.r, boss.r)) * 0.7
		add_part({"pos": bc + off, "type": "slash", "size": boss.r * rng.randf_range(2.6, 3.8), "life": 1.9 - c.t, "rot": rng.randf() * TAU, "col": Color.WHITE if rng.randf() < 0.7 else Color("#ffdf5a")})
		sfx("slice")
	if c.t >= 1.2 and not c.get("cut", false):
		c.cut = true
		for i in 12: _fin_hit(p, 1.0 / 12.0, Color("#ff5a3a"))
		white_flash = 0.8; add_shake(18); sfx("boom"); buzz_for(p, 160)
		add_part({"pos": bc, "type": "wave", "size": 320.0, "life": 0.5, "col": Color("#ff3045")})

## HALL OF MIRRORS: seven mirrors ring the boss and the beam zigzags between them (fin_fx "mirrors").
func _fin_mirror(p) -> void:
	fin_fx.append({"type": "mirrors", "c": boss.pos + Vector2(0, -boss.r), "r": boss.r * 2.4, "n": 7, "t": 0.0, "dur": 1.9})
	for i in 20: later(0.2 + i * 0.06, _fin_beam.bind(p, i))

func _fin_beam(p, i: int) -> void:
	if boss == null or boss.dying: return
	if i % 3 == 0: sfx("zap")
	_fin_hit(p, 1.0 / 20.0, Color("#ff9ad8"))

## Things falling on the boss (BANQUET RAIN, CHEESE METEOR, THE CRITIC'S VERDICT): entity_view draws them, update_fin_drops lands them.
func _fin_drop(p, key: String, share: float, delay: float, s := 1.0, hold := 0.0) -> void:
	var at: Vector2 = boss.pos + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0, boss.r * 0.9) * (0.0 if s > 2 else 1.0)
	fin_drops.append({"pos": at, "t": delay, "dur": delay, "key": key, "share": share, "owner": p, "s": s, "hold": hold})

func update_fin_drops(dt: float) -> void:
	if boss != null and boss.get("ohio_t", 0.0) > 0: boss.ohio_t -= dt
	if boss != null and boss.get("fuse_t", 0.0) > 0: boss.fuse_t -= dt
	for i in range(fin_fx.size() - 1, -1, -1):
		fin_fx[i].t += dt
		if fin_fx[i].t >= fin_fx[i].dur: fin_fx.remove_at(i)
	for i in range(fin_drops.size() - 1, -1, -1):
		var fd: Dictionary = fin_drops[i]
		fd.t -= dt
		if fd.t > 0: continue
		fin_drops.remove_at(i)
		var col := Color("#ffd23d")
		if fd.key.begins_with("ing_"): col = Color(D.INGREDIENTS[fd.key.substr(4)].col)
		puff(fd.pos, Color.WHITE, 0.8 * fd.s); add_shake(2.0 * fd.s); juice(fd.pos + Vector2(0, -10), col, 6, 0.8)
		if fd.s > 2:
			sfx("bigslam"); add_part({"pos": fd.pos, "type": "wave", "size": 260.0, "life": 0.5, "col": Color("#ffc23d")})
			fin_fx.append({"type": "goo", "c": fd.pos, "t": 0.0, "dur": 4.0})   # the cheese pools round the boss's feet
		else: sfx("pop")
		if fd.hold > 0: _fin_hold(fd.hold)
		_fin_hit(fd.owner, fd.share, col)

## BANQUET RAIN: two dozen ingredients pour down on the boss.
func _fin_pantry(p) -> void:
	var kinds: Array = D.INGREDIENTS.keys()
	for i in 24: _fin_drop(p, "ing_" + kinds[i % kinds.size()], 1.0 / 24.0, 0.4 + i * 0.06, 1.8)

func _fin_page(p, i: int) -> void:
	if boss == null or boss.dying: return
	var pool = D.WEAPONS.keys().filter(func(k): return D.WEAPONS[k].tier >= 4 and not is_cursed(k) and CHAOS_SKIP.all(func(s): return not D.WEAPONS[k].has(s)))
	var aim: float = p.aim; var en: float = p.energy
	p.aim = (boss.pos + Vector2(0, -boss.r) - p.pos).angle()
	for j in 3: fire_weapon(p, pool.pick_random())
	p.aim = aim; p.energy = en
	sfx("whoosh")
	_fin_hit(p, 1.0 / 6.0, Color("#c890ff"))

## THE LAST RECIPE: a giant book opens over the chef and fires its legendary and mythic pages (fin_fx "book").
func _fin_cookbook(p) -> void:
	fin_fx.append({"type": "book", "pid": p.pid, "t": 0.0, "dur": 1.9})
	for i in 6: later(0.25 + i * 0.25, _fin_page.bind(p, i))

## STRINGS OF FATE: strings drop from above and hold the boss up like a puppet for 5 s (fin_fx "strings").
func _fin_puppet(p) -> void:
	_fin_hold(5.0)
	fin_fx.append({"type": "strings", "t": 0.0, "dur": 5.0})
	float_text(boss.pos + Vector2(0, -boss.r * 2.8), "STRUNG UP!", Color("#c890ff"), 1.6, 26)
	sfx("tink")
	_fin_hit(p, 0.5, Color("#c890ff"))

## CHEESE METEOR: one giant grilled cheese, glued in place by what spills out of it.
func _fin_grilled(p) -> void:
	_fin_drop(p, "pb_grilled", 1.0, 0.9, 5.0, 4.0)

func _fin_ring(p, i: int, n: int) -> void:
	if boss == null or boss.dying: return
	var c: Vector2 = boss.pos + Vector2(cos(i * TAU / n - PI / 2), sin(i * TAU / n - PI / 2) * 0.5) * boss.r * 1.9
	for j in 3: puff(c + Vector2(rng.randf_range(-8, 8), rng.randf_range(-6, 6)), Color("#e8442a"), 1.0)
	if i % 4 == 0: sfx("squirt")
	if i == n - 1: later(0.25, _fin_ablaze.bind(p))

func _fin_ablaze(p) -> void:
	if boss == null or boss.dying: return
	var c: Vector2 = boss.pos + Vector2(0, -boss.r)
	add_part({"pos": c, "type": "wave", "size": 260.0, "life": 0.6, "col": Color("#ff3045")})
	for i in 40:
		var a: float = rng.randf() * TAU
		add_part({"pos": boss.pos + Vector2(cos(a), sin(a) * 0.5) * boss.r * 1.9, "vel": Vector2(rng.randf_range(-40, 40), rng.randf_range(-340, -140)), "type": "ember", "size": rng.randf_range(3, 6), "life": rng.randf_range(0.6, 1.1), "col": Color("#ff6a2a") if i % 2 else Color("#ffd24a"), "drag": 1.0})
	boss.burn_t = maxf(boss.burn_t, 4.0)
	sfx("boom"); add_shake(10); white_flash = maxf(white_flash, 0.3)
	_fin_hit(p, 1.0, Color("#ff6a2a"))

## THE MASTERPIECE: the brush paints a ring of sauce round the boss by itself (fin_fx "ring"), then it all goes up.
func _fin_brush(p) -> void:
	fin_fx.append({"type": "ring", "c": boss.pos, "r": boss.r * 1.9, "t": 0.0, "dur": 1.6})
	for i in 16: later(0.1 + i * 0.05, _fin_ring.bind(p, i, 16))

## THE CRITIC'S VERDICT: golden stars rain down, then a giant star stamps the boss (fin_fx "stamp").
func _fin_michelin(p) -> void:
	for i in 10: _fin_drop(p, "pb_michelin", 0.1, 0.5 + i * 0.12, 2.0)
	later(1.75, _fin_stamp)

func _fin_stamp() -> void:
	if boss == null or boss.dying: return
	fin_fx.append({"type": "stamp", "c": boss.pos + Vector2(0, -boss.r * 2.2), "t": 0.0, "dur": 1.4})
	float_text(boss.pos + Vector2(0, -boss.r * 3.4), "ZERO STARS!", Color("#ffd23d"), 1.4, 26)
	sfx("legendary"); add_shake(8)

## REWIND: the screen runs backwards (fin_fx "rewind", hud), lost hearts come back and the last shots stream at the boss
## from where the chef stood.
func _fin_yesterday(p) -> void:
	fin_fx.append({"type": "rewind", "t": 0.0, "dur": 1.8})
	var back = 0
	for h in p.hurt_log:
		if h[0] >= t - 10.0: back += h[1]
	if back > 0:
		p.hp = mini(p.max_hp, p.hp + back)
		float_text(p.pos + Vector2(0, -90), "+%d HP" % back, Color("#7dff8a"), 1.4, 22)
	p.hurt_log.clear()
	var pts: Array = []
	for i in range(0, p.hist.size(), maxi(1, p.hist.size() / 12)): pts.append(p.hist[i][1] + Vector2(0, -20))
	if pts.is_empty(): pts.append(p.pos + Vector2(0, -20))
	var n: int = clampi(p.shot_log.filter(func(s): return s >= t - 5.0).size(), 8, 30)
	for i in n: later(0.15 + i * 0.05, _fin_ghost.bind(p, pts[i % pts.size()], 1.0 / n))
	sfx("whir")

func _fin_ghost(p, from: Vector2, share: float) -> void:
	if boss == null or boss.dying: return
	var to: Vector2 = boss.pos + Vector2(0, -boss.r)
	for j in 4: add_part({"pos": from.lerp(to, j / 4.0), "vel": (to - from) / 0.25, "type": "star", "size": 5.0 - j, "life": 0.25, "col": Color("#b8a0ff")})
	later(0.22, _fin_hit.bind(p, share, Color("#b8a0ff")))

func _fin_beat(p, i: int) -> void:
	if boss == null or boss.dying: return
	sfx("clang"); sfx("bigslam"); add_shake(10)
	add_part({"pos": p.pos + Vector2(0, -16), "type": "wave", "size": 900.0, "life": 0.45, "col": Color("#ffe28a") if i % 2 else Color("#ff3045")})
	_fin_hold(0.6)
	for e in enemies.duplicate():
		if not e.dead and e.state != "spawn": e.stun_t = maxf(e.stun_t, 0.6)
	_fin_hit(p, 1.0 / 8.0, Color("#ffe28a"))

## THE GRAND FINALE: a giant drum over the chef beats eight times (fin_fx "drum").
func _fin_drum(p) -> void:
	fin_fx.append({"type": "drum", "pid": p.pid, "t": 0.0, "dur": 4.3})
	for i in 8: later(0.2 + i * 0.5, _fin_beat.bind(p, i))

## A weapon's sprite key: an evolved mythic has its own look.
func wkey(p, k: String) -> String:
	return "weapon_" + k + ("_evo" if p.evolved.has(k) else "")

## Pots & Pans Drum Kit: on-beat hits to a CRASH (fewer once it's the Thunder Drum).
func drum_n(p) -> int:
	return 5 if evolved(p, "drum") else D.WEAPONS.drum.beat.n

## Flaming Wok Orbit and the Bottomless Blender: enemy shots that touch it fly back, away from `from`, as the chef's own.
func reflect_near(c: Vector2, r: float, p: Player, dmg: float, from: Vector2) -> int:
	var n = 0
	for i in range(ebul.size() - 1, -1, -1):
		var eb: Bullet = ebul[i]
		if c.distance_to(eb.pos) > r + eb.r: continue
		ebul.remove_at(i); n += 1
		var b = Bullet.new()
		b.pos = eb.pos; b.vel = (eb.pos - from).normalized() * maxf(520.0, eb.vel.length() * 1.4); b.r = maxf(eb.r, 6.0); b.r0 = b.r
		b.dmg = dmg; b.dmg_mul = p.dmg_mul; b.life = 1.2; b.kind = "bat"; b.key = "eb_" + eb.kind; b.w = {"col": "#ffb03a"}; b.col = eb.col; b.rot = b.vel.angle(); b.owner = p
		pbul.append(b)
	if n > 0: sfx("clang"); add_part({"pos": c, "type": "wave", "size": 40.0, "life": 0.25, "col": Color("#ffb03a")})
	return n

## Michelin Star Wand: every stars.hits landed shots (no hit taken meanwhile) earn a star, up to stars.max.
func _star_hit(p: Player, w: Dictionary) -> void:
	if p.stars >= w.stars.max + (1 if evolved(p, "michelin") else 0): return
	p.star_hits += 1
	if p.star_hits < w.stars.hits: return
	p.star_hits = 0; p.stars += 1
	sfx("legendary")
	float_text(p.pos + Vector2(0, -100), ["", "ONE STAR!", "TWO STARS!", "THREE STARS!", "FOUR STARS!"][p.stars], Color("#ffd23d"), 1.3, 22)
	for i in 10: add_part({"pos": p.pos + Vector2(0, -60), "vel": Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(60, 160), "type": "star", "size": rng.randf_range(4, 7), "life": 0.6, "col": Color("#ffd23d")})

## ...three stars: a veggie it finishes bursts into golden stars that hit the veggies round it.
func _star_burst(p: Player, at: Vector2, w: Dictionary, dmul: float) -> void:
	explode_at(at, w.stars.burst.r, w.stars.burst.dmg * dmul, Color("#ffd23d"), p, 0.0, false)
	for i in 8: add_part({"pos": at, "vel": Vector2.from_angle(i * TAU / 8) * 220.0, "type": "star", "size": 6.0, "life": 0.4, "col": Color("#ffe28a"), "drag": 3.0})

## Pots & Pans Drum Kit: beat.n taps on the beat in a row bring the cymbal down on the whole room.
func _drum_crash(p: Player, w: Dictionary, dmul: float) -> void:
	var stun: float = w.beat.stun * (2.0 if evolved(p, "drum") else 1.0)
	evo_add(p, "drum", 1.0)
	for e in enemies.duplicate():
		if not e.dead and e.state != "spawn": damage_enemy(e, w.beat.crash * dmul, e.pos - p.pos, true, p); e.stun_t = maxf(e.stun_t, stun)
	if boss_hittable(): Bosses.damage(self, w.beat.crash * dmul, true, false, p)
	sfx("bigslam"); add_shake(10); white_flash = 0.25; buzz_all(120)
	add_part({"pos": p.pos, "type": "wave", "size": 900.0, "life": 0.6, "col": Color("#ffe28a")})
	float_text(p.pos + Vector2(0, -110), "CRASH!", Color("#ffe28a"), 1.4, 30)

## Yesterday's Special: keeps the last few seconds of the chef, and moves each ghost to where the chef was `delay` ago.
## On the host a ghost bonks the veggies it walks through (harder on a replayed dash). The guest only draws them.
func _replay_tick(p: Player) -> void:
	var w: Dictionary = D.WEAPONS.yesterday
	if not carries(p, "yesterday"):   # the ghosts stay while it's in either slot (user: worth its price and rarity)
		if not p.hist.is_empty() or not p.ghosts.is_empty(): p.hist.clear(); p.ghosts.clear(); p.ghost_hit.clear()
		return
	p.hist.append([t, p.pos, p.aim, p.facing, p.moving, p.dash_t > 0, p.walk_t])
	while p.hist.size() > 2 and p.hist[1][0] < t - 3.3: p.hist.pop_front()
	var ds: Array = w.replay.evo if evolved(p, "yesterday") else w.replay.delay
	while p.ghosts.size() < ds.size():
		var gp = Player.new()
		gp.pid = 1000 + p.pid * 10 + p.ghosts.size(); gp.ch = p.ch; gp.skin = p.skin; gp.outfit = p.outfit
		p.ghosts.append(gp)
	while p.ghosts.size() > ds.size(): p.ghosts.pop_back()
	for i in ds.size():
		var gp = p.ghosts[i]
		var h = null
		for k in range(p.hist.size() - 1, -1, -1):
			if p.hist[k][0] <= t - ds[i]: h = p.hist[k]; break
		gp.dead = h == null
		if h == null: continue
		gp.weapons = p.weapons; gp.wi = p.wi
		gp.pos = h[1]; gp.aim = h[2]; gp.facing = h[3]; gp.moving = h[4]; gp.dash_t = 0.1 if h[5] else 0.0; gp.walk_t = h[6]
		if guest: continue
		for e in enemies:
			if e.dead or e.state == "spawn" or t - p.ghost_hit.get(e, -9.0) < w.replay.every: continue
			if (gp.pos + Vector2(0, -16)).distance_to(e.pos + Vector2(0, -e.r)) < e.r + 18:
				p.ghost_hit[e] = t
				damage_enemy(e, (w.replay.dash if h[5] else w.replay.touch) * p.dmg_mul * D.MYTHIC_DMG, e.pos - gp.pos, h[5], p)
				evo_add(p, "yesterday", 1.0)
				add_part({"pos": e.pos + Vector2(0, -e.r), "type": "ring", "size": 22.0, "life": 0.2, "col": Color("#b8a0ff")})

## Grilled Cheese Obama Sandwich: the splash coats veggies (and the boss) in melted cheese, slowing them; once cfg.n
## are coated they all pop at once for cfg.pop each (the boss x cfg.boss). Evolved, two are enough and each pop
## coats the veggies round it, so a meltdown can set off the next one.
func _melt(b: Bullet) -> void:
	var cfg: Dictionary = b.w.melt
	var n = 0   # veggies freshly coated charge its evolution (user: meltdowns were hard to read and to pull off)
	for e in enemies:
		if not e.dead and e.state != "spawn" and b.pos.distance_to(e.pos + Vector2(0, -e.r)) < cfg.r + e.r:
			if e.melt_t <= 0: n += 1
			e.melt_t = cfg.t
	if boss_hittable() and b.pos.distance_to(boss.pos + Vector2(0, -boss.r)) < cfg.r + boss.r:
		if boss_melt_t <= 0: n += 1
		boss_melt_t = cfg.t
	if b.owner is Player: evo_add(b.owner, "grilled", n)
	_meltdown(b.owner, cfg, b.dmg_mul, b.pos, 0)

func _meltdown(p: Player, cfg: Dictionary, dmul: float, at: Vector2, depth: int) -> void:
	var evo_on: bool = evolved(p, "grilled")
	var coated = enemies.filter(func(e): return e.melt_t > 0 and not e.dead)
	var on_boss: bool = boss_melt_t > 0 and boss_hittable()
	if coated.size() + (1 if on_boss else 0) < (2 if evo_on else cfg.n): return
	for e in coated:
		e.melt_t = 0.0
		for i in 6: puff(e.pos + Vector2(rng.randf_range(-12, 12), -e.r + rng.randf_range(-10, 10)), Color("#ffc23d"), 1.1)
		damage_enemy(e, cfg.pop * dmul, Vector2.ZERO, true, p)
	if on_boss:
		boss_melt_t = 0.0
		Bosses.damage(self, cfg.pop * cfg.boss * dmul, true, false, p)
	sfx("boom" if depth == 0 else "splat"); add_shake(5)
	float_text(at + Vector2(0, -50), "MELTDOWN!" if depth == 0 else "CHAIN x%d!" % (depth + 1), Color("#ffc23d"), 1.2, 24)
	if not evo_on or depth >= 4: return
	var spread = false
	for c in coated:   # each pop coats the veggies round it...
		for e in enemies:
			if not e.dead and e.state != "spawn" and e.melt_t <= 0 and c.pos.distance_to(e.pos) < cfg.r * 1.3: e.melt_t = cfg.t; spread = true
	if spread: later(0.25, _meltdown.bind(p, cfg, dmul, at, depth + 1))   # ...and they may go next

## Rainbow Sprinkle Storm: once all six colours have landed, a rainbow burst (the shots go round the colours in order).
func _rainbow_hit(b: Bullet) -> void:
	var p: Player = b.owner
	var c: String = b.col.to_html(false)
	if not p.rainbow.has(c): p.rainbow.append(c)
	if p.rainbow.size() < D.SPRINKLES.size(): return
	p.rainbow = []
	explode_at(b.pos, b.w.rainbow.r, b.w.rainbow.dmg * b.dmg_mul, Color("#ff8ad8"), p)
	sfx("legendary"); add_shake(5)
	float_text(b.pos + Vector2(0, -50), "RAINBOW!", Color("#ffe14a"), 1.2, 24)
	for i in 36: add_part({"pos": b.pos, "vel": Vector2.from_angle(i * TAU / 36) * rng.randf_range(180, 320), "type": "star", "size": rng.randf_range(3, 6), "life": 0.7, "col": Color(D.SPRINKLES[i % D.SPRINKLES.size()]), "drag": 2.5})

## Golden Ladle Cannon: half a heart back for every D.SOUP_HEAL seconds stood in its golden soup.
func soup_heal(p: Player, dt: float) -> void:
	p.soup_t += dt
	if p.soup_t < D.SOUP_HEAL: return
	p.soup_t = 0.0
	if p.hp >= p.max_hp: return
	p.hp += 1; sfx("drink")
	float_text(p.pos + Vector2(0, -84), "+HALF A HEART", Color("#ffd23d"), 1.0, 16)
	for i in 8: add_part({"pos": p.pos + Vector2(rng.randf_range(-16, 16), -rng.randf_range(10, 40)), "vel": Vector2(0, rng.randf_range(-90, -40)), "type": "star", "size": 3.0, "life": 0.6, "col": Color("#ffd23d")})

func _juice_kill(p: Player, n: int) -> void:
	p.juice = mini(n, p.juice + 1)
	if p.juice < n or p.dead: return
	p.juice = 0; sfx("drink")
	p.pw["rapid"] = maxf(p.pw.get("rapid", 0.0), D.JUICE_RUSH)   # a full glass also brings a fire-rate rush
	var heal: bool = p.hp < p.max_hp
	if heal: p.hp += 1
	float_text(p.pos + Vector2(0, -84), "JUICED UP!" + ("  +HALF A HEART" if heal else ""), Color("#ff7a4a"), 1.2, 18)
	for i in 8: add_part({"pos": p.pos + Vector2(rng.randf_range(-16, 16), -rng.randf_range(10, 40)), "vel": Vector2(0, rng.randf_range(-90, -40)), "type": "dot", "size": 3.0, "life": 0.6, "col": Color("#ff7a4a")})

## Cardboard Chef Cutout: a veggie shot or bite chips it (with a short grace between); out of hits, it bursts.
func _decoy_hit(tt: Dictionary) -> void:
	if tt.inv > 0: return
	tt.hp -= 1; tt.inv = 0.5 if tt.get("pot", false) else 0.25; tt.recoil = 1.0; sfx("bonk")
	if tt.hp <= 0: tt.t = 0.0

## String Cheese Bolas: the string between the two balls cuts (and slows) each veggie it crosses, once.
func _bola_cut(b: Bullet) -> void:
	var w: Dictionary = b.w
	for e in enemies.duplicate():
		if e.dead or e.state == "spawn" or b.cut.has(e): continue
		var c: Vector2 = e.pos + Vector2(0, -e.r)
		if c.distance_to(Geometry2D.get_closest_point_to_segment(c, b.pos, b.mate.pos)) > e.r + 4: continue
		b.cut[e] = true
		damage_enemy(e, w.bola.cut * b.dmg_mul, b.vel, false, b.owner)
		if not e.dead: e.slow_t = maxf(e.slow_t, w.bola.slow)
	if boss_hittable() and not b.cut.has("boss"):
		var bc = Vector2(boss.pos.x, boss.pos.y - boss.r)
		if bc.distance_to(Geometry2D.get_closest_point_to_segment(bc, b.pos, b.mate.pos)) < boss.r * 0.9:
			b.cut["boss"] = true; Bosses.damage(self, w.bola.cut * b.dmg_mul, false, false, b.owner)

## Crumb Vacuum held: veggie shots in the cone ahead are sucked in, up to vac.max (kept in p.held_shots).
func _vac_catch(p: Player, w: Dictionary) -> void:
	var c: Vector2 = p.pos + Vector2(0, -16)
	for i in range(ebul.size() - 1, -1, -1):
		var eb: Bullet = ebul[i]
		var d: Vector2 = eb.pos - c
		if p.held_shots >= w.vac.max or d.length() > w.vac.r or absf(wrapf(d.angle() - p.aim, -PI, PI)) > w.vac.arc / 2: continue
		ebul.remove_at(i); p.held_shots += 1
		add_part({"pos": eb.pos, "vel": -d.normalized() * 300, "type": "dot", "size": 3.0, "life": 0.25, "col": eb.col})
	if rng.randf() < 0.5:   # crumbs streaming into the nozzle
		var a = p.aim + rng.randf_range(-w.vac.arc / 2, w.vac.arc / 2)
		add_part({"pos": c + Vector2.from_angle(a) * w.vac.r * 0.9, "vel": -Vector2.from_angle(a) * 420, "type": "dot", "size": 2.0, "life": 0.35, "col": Color("#e8dcc8")})

## Crumb Vacuum shot: while held, a nibble on everything in the cone; let go, every caught shot blows back out in a fan.
func _vac(p: Player, w: Dictionary, dmul: float, rmul: float, hand: Vector2) -> void:
	if p.inp.fire:
		var c: Vector2 = p.pos + Vector2(0, -16)
		for e in enemies.duplicate():
			if e.dead or e.state == "spawn": continue
			var d: Vector2 = e.pos + Vector2(0, -e.r) - c
			if d.length() < w.vac.r + e.r and absf(wrapf(d.angle() - p.aim, -PI, PI)) < w.vac.arc / 2: damage_enemy(e, w.dmg * dmul, Vector2.ZERO, false, p, true)
		if boss_hittable():
			var bd: Vector2 = Vector2(boss.pos.x, boss.pos.y - boss.r) - c
			if bd.length() < w.vac.r + boss.r * 0.9 and absf(wrapf(bd.angle() - p.aim, -PI, PI)) < w.vac.arc / 2: Bosses.damage(self, w.dmg * dmul, false, true, p)
		return
	var n: int = p.held_shots
	p.held_shots = 0
	for i in n:
		var a: float = p.aim + (w.fan * (float(i) / (n - 1) - 0.5) if n > 1 else 0.0)
		var b = Bullet.new()
		b.pos = hand; b.vel = Vector2.from_angle(a) * w.speed * rng.randf_range(0.9, 1.1); b.r = w.r * rmul; b.r0 = b.r
		b.dmg = w.vac.ret * dmul; b.dmg_mul = dmul; b.life = w.life; b.kind = w.kind; b.key = "vacuum"; b.w = w; b.col = Color(w.col); b.rot = a; b.owner = p
		pbul.append(b)
	sfx("cork"); add_shake(2)
	if n >= 5: float_text(p.pos + Vector2(0, -84), "RETURN TO SENDER x%d!" % n, Color("#cfe8ff"), 0.9, 16)

## Slow Cooker: inside a cooker's steam veggies and their shots move at cooker.slow of their speed.
func _stew_k(p: Vector2) -> float:
	for tt in turrets:
		if tt.get("kind", "") == "cooker" and p.distance_to(tt.pos) < D.WEAPONS.cooker.cooker.r: return D.WEAPONS.cooker.cooker.slow
	return 1.0

## Kitchen Timer rings: the veggie (or boss) takes again every hit it took since the timer went on.
func timer_ring(tg, is_boss: bool) -> void:
	var d: float = tg.timer_dmg
	tg.timer_t = 0.0; tg.timer_dmg = 0.0
	var c: Vector2 = tg.pos + Vector2(0, -tg.r * (2.4 if is_boss else 2.0) - 26)
	float_text(c, "DING!", Color("#ffdf5a"), 0.8, 20); sfx("ready")
	add_part({"pos": c, "type": "ring", "size": 40.0, "life": 0.3, "col": Color("#ffdf5a")})
	if d <= 0: return
	if is_boss: Bosses.damage(self, d, false, false, tg.timer_owner)
	else: damage_enemy(tg, d, Vector2.ZERO, false, tg.timer_owner)

func nearest_foe(p: Vector2, max_d: float, skip: Dictionary = {}):   # skip: a shot's hits, so it hunts the next one
	var best = null
	var bd = max_d * max_d
	for e in enemies:
		if e.dead or e.state == "spawn" or skip.has(e): continue
		var ep: Vector2 = e.pos + Vector2(0, -e.r)
		var d = p.distance_squared_to(ep)
		if d < bd: bd = d; best = ep
	if boss_hittable() and not skip.has("boss"):
		var bp = Vector2(boss.pos.x, boss.pos.y - boss.r)
		if p.distance_squared_to(bp) < bd: best = bp
	return best

func boss_hittable() -> bool:
	return boss != null and not boss.dead and not boss.dying and boss.z < 30 and not boss.state in ["drop", "intro", "melt", "dive"]

func _bullet_hit(b: Bullet, tg, is_boss: bool) -> void:
	var w = b.w
	var dmg = b.dmg
	var crit = false
	if (w.has("crit") and rng.randf() < w.crit * b.luck) or rng.randf() < 0.1 * perk("strike") * b.luck:
		dmg *= 2; crit = true
		if w.has("pearls"): _pearls(b, "boss" if is_boss else tg)
	if w.has("rainbow") and b.owner != null: _rainbow_hit(b)
	if w.has("gains") and b.owner is Player: _gain(b.owner, w.gains)
	if w.has("ramp"):   # the stack fades if the target goes a second without a hit
		var key = "boss" if is_boss else tg
		var rr: Array = ramp.get(key, [0.0, -9.0])
		var n: float = rr[0] if t - rr[1] < 1.0 else 0.0
		dmg *= 1.0 + n
		ramp[key] = [minf(w.ramp.max, n + w.ramp.step), t]
	var shatter = false
	if w.has("duo"):   # Salt & Pepper Duo: salt piles up on the target; pepper on a full load makes it sneeze
		if is_boss and not tg.has("salt"): tg.salt = 0
		if b.key == "duo": tg.salt = mini(w.duo.max, tg.salt + 1)
		elif tg.salt >= w.duo.max:
			tg.salt = 0; dmg += w.duo.max * w.duo.pop * b.dmg_mul; crit = true
			float_text(b.pos + Vector2(0, -40), "ACHOO!", Color("#fff4e0"), 0.8, 20); sfx("pop")
			if not is_boss: tg.stun_t = maxf(tg.stun_t, w.duo.stun)
	if w.has("freeze"):   # Freezer Burn: hits chill a veggie until it freezes solid; the next one shatters it. A boss can't freeze: every n+1-th hit shatters
		if is_boss and not tg.has("chill_n"): tg.chill_n = 0
		tg.chill_n += 1
		if (is_boss and tg.chill_n > w.freeze.n) or (not is_boss and tg.frost_t > 0):
			tg.chill_n = 0; dmg *= w.freeze.shatter; crit = true; shatter = true
		elif not is_boss:
			tg.slow_t = maxf(tg.slow_t, 1.0)
			if tg.chill_n >= w.freeze.n: tg.chill_n = 0; tg.frost_t = w.freeze.t; tg.stun_t = maxf(tg.stun_t, w.freeze.t); sfx("freeze")
	if w.has("timer"):
		if is_boss and not tg.has("timer_t"): tg.timer_t = 0.0; tg.timer_dmg = 0.0; tg.timer_owner = null
		if tg.timer_t <= 0: tg.timer_t = w.timer.t; tg.timer_dmg = 0.0; tg.timer_owner = b.owner; sfx("tink")
	if w.has("cutter"):   # Cookie Cutter Shuriken: a share of its full health too (capped by the floor, so pinned test dummies stay fair)
		dmg += minf(tg.max_hp * (w.cutter.boss if is_boss else w.cutter.pct), w.cutter.cap * hp_scale()) * b.luck
	if dmg > 0:
		story_src = "bank" if b.banked else b.key
		if is_boss: Bosses.damage(self, dmg, crit, false, b.owner)
		else: damage_enemy(tg, dmg, b.vel, crit, b.owner)
		story_src = ""
		if w.has("stars") and b.owner != null: _star_hit(b.owner, w)
		if b.owner is Player:
			if b.key == "yesterday_ghost": evo_add(b.owner, "yesterday", 1.0)
			elif b.pup and not is_boss and tg.dead: evo_add(b.owner, "puppet", 1.0)
		if w.has("starburst") and not is_boss and tg.dead and b.owner != null: _star_burst(b.owner, tg.pos + Vector2(0, -tg.r), w, b.dmg_mul)
		if w.has("dung"): explode_at(b.pos, w.beat.r, b.dmg * 0.35, Color("#ffe28a"), b.owner, w.beat.stun, false)   # the pan's ring knocks the veggies round it dizzy
		if w.has("feed") and not is_boss and tg.dead and b.owner != null:   # Sourdough Starter: one more kill to feed on
			b.owner.dough += 1
			if b.owner.dough * w.feed.per <= w.feed.max: float_text(tg.pos + Vector2(0, -tg.r * 2 - 30), "+DOUGH", Color("#f0e0b8"), 0.7, 14)
		if w.has("juice") and not is_boss and tg.dead and b.owner != null: _juice_kill(b.owner, w.juice.n)
		if w.has("clip") and not is_boss and tg.dead and b.owner is Player: b.owner.energy = minf(b.owner.max_energy, b.owner.energy + w.clip)   # Battery Clip
		if w.has("haunt") and not is_boss and tg.dead and b.owner != null:   # Ghost Pepper Spirits: the veggie comes back as a friendly ghost
			ally(b.owner, tg.pos, "skin_ghost", w.haunt)
		if w.has("spill") and not is_boss and tg.dead and tg.hp < 0: _spill(tg, -tg.hp, w.spill.n, w.spill.r, b.owner)
	if shatter:   # the ice bursts (after the hit, so a veggie chopped while frozen counts as frozen): veggies by it take half
		if not is_boss: tg.frost_t = 0.0; tg.stun_t = 0.0
		for e in enemies.duplicate():
			if e != tg and not e.dead and e.state != "spawn" and b.pos.distance_to(e.pos + Vector2(0, -e.r)) < e.r + 60: damage_enemy(e, dmg * 0.5, e.pos - b.pos, false, b.owner)
		for i in 8: add_part({"pos": b.pos, "vel": Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(90, 220), "type": "chunk", "size": 4.0, "life": 0.4, "col": Color("#cff4ff"), "drag": 2.5})
		sfx("glass")
	if w.has("knock") and not is_boss and tg.kind != "cone": tg.kb += b.vel.normalized() * 170.0 * (w.knock - 1.0)
	if w.has("burn"):
		tg.burn_t = w.burn.t
		tg.burn_dps = maxf(tg.burn_dps, w.burn.dps * b.dmg_mul)
	if w.has("slow") and not is_boss: tg.slow_t = maxf(tg.slow_t, w.slow)
	if w.has("link") and not is_boss: tg.link_t = w.link.t
	if w.has("bite"):   # Dragon Roll: each bite makes the dragon longer and hungrier
		b.r *= w.bite.grow; b.dmg *= w.bite.mul; b.life += w.bite.life
	if b.owner != null and b.owner.ch == "fizz" and not is_boss: tg.slow_t = maxf(tg.slow_t, 0.8)   # Cold Hands
	if b.owner != null and b.owner.ch == "tex" and rng.randf() < 0.2 * b.luck:   # Smokehouse
		tg.burn_t = maxf(tg.burn_t, 2.0); tg.burn_dps = maxf(tg.burn_dps, 1.2 * b.dmg_mul)
	if perk("chili") > 0 and rng.randf() < 0.15 * perk("chili") * b.luck:   # Chili Glaze
		tg.burn_t = maxf(tg.burn_t, 2.0); tg.burn_dps = maxf(tg.burn_dps, 1.5 * b.dmg_mul)
	if w.has("chain") and rng.randf() < b.luck: _chain_zap(tg, is_boss, b.dmg * w.chain.mul, w.chain.n, w.chain.r, b.owner)
	if w.has("stick"): _stick_bean(tg, is_boss, b)
	if w.has("coin") and not is_boss and rng.randf() < b.luck:
		drop_coins(tg.pos, 1); float_text(tg.pos + Vector2(0, -tg.r * 2 - 24), "LUCKY!", Color("#ffd23d"), 0.8, 16)
	if w.has("shred"):
		if is_boss and not tg.has("shred"): tg.shred = 0.0; tg.shred_t = 0.0
		tg.shred = minf(w.shred.max, (tg.shred if tg.shred_t > 0 else 0.0) + w.shred.step); tg.shred_t = w.shred.t
	if w.has("reduce"):   # Reduction Sauce: n hits boil a veggie down; a boss only slows
		if is_boss: tg.chill_t = maxf(tg.get("chill_t", 0.0), w.reduce.boss)
		elif not tg.dead and tg.shrink_t <= 0:
			tg.boil_n += 1
			if tg.boil_n >= w.reduce.n:
				tg.boil_n = 0; tg.shrink_t = w.reduce.t; tg.r *= w.reduce.k; sfx("pop")
				float_text(tg.pos + Vector2(0, -tg.r * 2 - 30), "REDUCED!", Color("#d86a8a"), 0.8, 16)
	if is_boss:
		if w.has("gum"): explode_at(b.pos, w.gum.r, w.gum.dmg * b.dmg_mul, b.col, b.owner)
		return
	if w.has("stun"): tg.stun_t = maxf(tg.stun_t, w.stun)
	if w.has("spore"): _infect(tg, w.spore.t, w.spore.dps * b.dmg_mul, b.owner)
	if w.has("charm"): tg.charm_t = w.charm
	if w.has("puppet") and not tg.dead and not tg.tame and b.owner != null: _string(tg, b.owner, w.puppet)   # tame: tutorial and test dummies stay put
	if w.has("fear"): tg.fear_t = maxf(tg.fear_t, w.fear); tg.fear_from = b.pos
	if w.has("gum"):
		tg.gum_t = w.gum.t; tg.gum_dmg = w.gum.dmg * b.dmg_mul; tg.gum_owner = b.owner; tg.stun_t = maxf(tg.stun_t, w.gum.t)
	if w.has("pull") and b.owner != null and tg.kind != "cone":
		var dv: Vector2 = b.owner.pos - tg.pos
		tg.kb = dv.normalized() * clampf(dv.length() - 56, 0, 300) * 10   # knockback decays at 10/s, so this lands ~56 px from the chef
	if w.has("snow") and tg.dead: _snow_eat(b, tg)
	if tg.dead: return
	if w.has("cry"):   # Emotional Damage Onion: it bursts into stinging tears, and slows down
		if tg.cry_t <= 0: float_text(tg.pos + Vector2(0, -tg.r * 2 - 30), "EMOTIONAL DAMAGE!", Color("#9fd8ff"), 0.9, 16)
		tg.cry_t = w.cry.t; tg.cry_dps = maxf(tg.cry_dps, w.cry.dps * b.dmg_mul); tg.cry_owner = b.owner; tg.slow_t = maxf(tg.slow_t, w.cry.t)
	if w.has("rizz") and not tg.tame and tg.rizz_t <= 0:   # Rizz Ricotta: enough hearts and it's the room's crush
		tg.rizz_n += 1
		if tg.rizz_n >= w.rizz.n:
			tg.rizz_n = 0; tg.rizz_t = w.rizz.t; tg.rizz_dmg = w.rizz.dmg * b.dmg_mul; tg.rizz_owner = b.owner
			float_text(tg.pos + Vector2(0, -tg.r * 2 - 30), "RIZZED", Color("#ff7ac0"), 1.0, 20); sfx("tink")
	if w.has("odd"): _ohio_hit(b, tg)
	if w.has("spoil"):   # Spoiled Milk Sprayer: it goes off, and the rot will spread
		if tg.spoil_t <= 0:
			tg.spoil_jump = w.spoil.every; float_text(tg.pos + Vector2(0, -tg.r * 2 - 30), "SPOILED", Color("#b8e86a"), 0.8, 15)
		tg.spoil_t = w.spoil.t; tg.spoil_dps = maxf(tg.spoil_dps, w.spoil.dps * b.dmg_mul); tg.spoil_owner = b.owner

## Noodle Whip: one crack along the aim, out to a wall or its reach. Every veggie on the line is hit; the far third
## (the tip) hits w.whip.tip times harder. A short-lived "whip" shot only draws the noodle.
func _crack_whip(p: Player, w: Dictionary, dmul: float, rmul: float, hand: Vector2) -> void:
	var dir = Vector2.from_angle(p.aim)
	var l = ray_len(hand, p.aim, w.whip.len)
	var hw: float = w.whip.w * rmul
	var tip_hit = false
	for e in enemies.duplicate():
		if e.dead or e.state == "spawn": continue
		var c: Vector2 = e.pos + Vector2(0, -e.r)
		var along = (c - hand).dot(dir)
		if along < -e.r or along > l + e.r or c.distance_to(hand + dir * clampf(along, 0, l)) > e.r + hw: continue
		var tip = along > l * 0.66
		tip_hit = tip_hit or tip
		damage_enemy(e, w.dmg * dmul * (w.whip.tip if tip else 1.0), dir, tip, p)
	if boss_hittable():
		var bc = Vector2(boss.pos.x, boss.pos.y - boss.r)
		var along = (bc - hand).dot(dir)
		if along > -boss.r and along < l + boss.r and bc.distance_to(hand + dir * clampf(along, 0, l)) < boss.r * 0.9 + hw:
			Bosses.damage(self, w.dmg * dmul * (w.whip.tip if along > l * 0.66 else 1.0), along > l * 0.66, false, p)
			tip_hit = tip_hit or along > l * 0.66
	var b = Bullet.new()
	b.pos = hand; b.vel = dir; b.rot = p.aim; b.r = l; b.r0 = l; b.life = w.life; b.kind = "thrust" if w.has("thrust") else "whip"; b.key = "noodle"; b.w = w; b.col = Color(w.col); b.owner = p
	pbul.append(b)
	add_part({"pos": hand + dir * l, "type": "star", "size": 9.0 if tip_hit else 5.0, "life": 0.25, "col": Color.WHITE})
	if tip_hit: sfx("crack"); add_shake(2)

## Melee swings (Spatula, Santoku, Bone Chopper, Pizza Peel, a Katana with nothing marked): one wide sweep in front of
## the chef. Veggies in the arc are hit (and knocked away by w.knock); veggie shots in it are cut out of the air, or with
## w.bat fly back as the chef's own and hit as hard as the slap. w.combo: every n-th slash in a string is a heavy
## finisher. w.execute: finishes off a veggie under that share of its health. w.fling: hit veggies fly off (_fling_tick).
func _swing(p: Player, w: Dictionary, dmul: float, rmul: float) -> void:
	var c: Vector2 = p.pos + Vector2(0, -18)
	var rr: float = w.swing.r * rmul
	var half: float = w.swing.arc / 2
	var fin = false
	if w.has("combo"):   # a string breaks after 0.8 s without a slash
		if t - p.swing_last > 0.8: p.swing_n = 0
		p.swing_n += 1; p.swing_last = t
		fin = p.swing_n % w.combo.n == 0
		if fin: dmul *= w.combo.mul; rr *= 1.25; half *= 1.3
	var in_arc = func(q: Vector2, extra: float) -> bool:
		var d: Vector2 = q - c
		return d.length() < rr + extra and absf(wrapf(d.angle() - p.aim, -PI, PI)) < half + extra / maxf(d.length(), 1.0)
	var bonked = false
	for e in enemies.duplicate():
		if e.dead or e.state == "spawn": continue
		var ep: Vector2 = e.pos + Vector2(0, -e.r)
		if not in_arc.call(ep, e.r): continue
		var dir = (ep - c).normalized()
		var chop: bool = w.has("execute") and e.hp <= e.max_hp * w.execute
		damage_enemy(e, maxf(w.dmg * dmul, e.hp + 0.01) if chop else w.dmg * dmul, dir, chop or fin, p)
		if chop: float_text(ep + Vector2(0, -34), "CHOP!", Color("#ff6a5e"), 0.8, 20)
		if w.has("bonk"): bonked = true   # Bonk Baguette: flattened and seeing stars
		if e.dead or e.kind == "cone": continue
		if w.has("bonk"): e.stun_t = maxf(e.stun_t, w.bonk.stun); e.bonk_t = 0.4
		e.kb += dir * 170.0 * (w.get("knock", 1.0) - 1.0)
		if w.has("flip") and e.air_t <= 0:   # Pancake Flipper: up in the air, helpless, till it lands
			e.air_t = w.flip.t; e.stun_t = maxf(e.stun_t, w.flip.t); e.kb = Vector2.ZERO
		if w.has("fling"):
			e.fling_t = w.fling.t; e.fling_v = dir * w.fling.speed; e.fling_dmg = w.dmg * dmul * w.fling.mul; e.fling_owner = p; e.fling_hit = {}
			e.stun_t = maxf(e.stun_t, w.fling.t)
	if boss_hittable() and in_arc.call(Vector2(boss.pos.x, boss.pos.y - boss.r), boss.r * 0.9):
		Bosses.damage(self, w.dmg * dmul, fin, false, p)
		if w.has("bonk"): bonked = true
	if bonked:
		float_text(c + Vector2.from_angle(p.aim) * rr * 0.6 + Vector2(0, -40), "BONK!", Color("#ffd23d"), 0.7, 26); sfx("bonk"); add_shake(3)
	var batted = 0
	for i in range(ebul.size() - 1, -1, -1):
		var eb: Bullet = ebul[i]
		if not in_arc.call(eb.pos, eb.r): continue
		ebul.remove_at(i)
		if not w.get("bat", false):
			puff(eb.pos, eb.col, 0.6)
			continue
		batted += 1
		var b = Bullet.new()
		b.pos = eb.pos; b.vel = (eb.pos - c).normalized() * maxf(520.0, eb.vel.length() * 1.4); b.r = maxf(eb.r, 6.0); b.r0 = b.r
		b.dmg = w.dmg * dmul; b.dmg_mul = dmul; b.life = 1.2; b.kind = "bat"; b.key = "eb_" + eb.kind; b.w = {"col": w.col}; b.col = eb.col; b.rot = b.vel.angle(); b.owner = p
		if w.has("issue"): b.dmg *= w.issue.mul; b.w = {"col": w.col, "homing": 6.0}   # Skill Issue Skillet: sent back harder, and it hunts
		pbul.append(b)
	add_part({"pos": c + Vector2.from_angle(p.aim) * rr * 0.55, "type": "slash", "size": rr * 1.3, "life": 0.2, "rot": p.aim, "col": Color("#ffdf5a") if fin else Color.WHITE})
	if fin: sfx("crack"); add_shake(3)
	if batted > 0:
		sfx("clang"); float_text(c + Vector2(0, -62), "SKILL ISSUE" if w.has("issue") else ("RETURN TO SENDER!" if batted > 2 else "BATTED!"), Color("#ff8a7a") if w.has("issue") else Color("#cfe8ff"), 0.8, 18 if w.has("issue") else 16)

## Meat Tenderizer: pound the floor. Every veggie within slam.r is hit, shoved out and left dizzy.
func _slam(p: Player, w: Dictionary, dmul: float, rmul: float) -> void:
	var c: Vector2 = p.pos + Vector2(0, -6)
	var r: float = w.slam.r * rmul
	for e in enemies.duplicate():
		if e.dead or e.state == "spawn": continue
		var d: Vector2 = e.pos - c
		if d.length() > r + e.r: continue
		damage_enemy(e, w.dmg * dmul, d, false, p)
		if not e.dead: e.stun_t = maxf(e.stun_t, w.slam.stun)
	if boss_hittable() and boss.pos.distance_to(c) < r + boss.r * 0.9: Bosses.damage(self, w.dmg * dmul, false, false, p)
	add_part({"pos": c, "type": "wave", "size": r * 1.1, "life": 0.35, "col": Color("#e8dcc8")})
	for i in 8: puff(c + Vector2.from_angle(i * TAU / 8) * r * 0.6, Color(theme.dust), 1.1)

## Rolling Pin Rush: the chef charges rush.dist ahead (stopping at walls) and flattens every veggie on the way. It is a
## jump, not a dash, so a guest's phone takes the new spot like any other the host places (warp).
func _rush(p: Player, w: Dictionary, dmul: float, rmul: float) -> void:
	var dir = Vector2.from_angle(p.aim)
	var a: Vector2 = p.pos
	var b: Vector2 = a
	for i in 14: b = World.move_box(room, b, dir * w.rush.dist / 14.0, p.r, D.FOOT_RY)[0]   # short steps: no slipping through a wall
	var hw: float = w.rush.w * rmul
	for e in enemies.duplicate():
		if e.dead or e.state == "spawn": continue
		if e.pos.distance_to(Geometry2D.get_closest_point_to_segment(e.pos, a, b)) > e.r + hw: continue
		damage_enemy(e, w.dmg * dmul, dir, false, p)
		if not e.dead: e.stun_t = maxf(e.stun_t, 0.35)
	if boss_hittable() and boss.pos.distance_to(Geometry2D.get_closest_point_to_segment(boss.pos, a, b)) < boss.r * 0.9 + hw:
		Bosses.damage(self, w.dmg * dmul, false, false, p)
	var l = a.distance_to(b)
	for i in int(l / 26.0): add_part({"pos": a.lerp(b, i * 26.0 / l), "type": "ghost", "life": 0.3, "size": 1.0, "col": Color("#ffe2b0")})
	p.pos = b; p.vel = dir * 160.0; p.iframes = maxf(p.iframes, 0.25); p.warp += 1; p.remote_t = 0.0

## Sausage Link Flail: held fire whirls the links round the chef, hitting every veggie they reach and swatting veggie
## shots away; the chef walks slower while it spins (_steer reads p.recoil).
func _flail(p: Player, w: Dictionary, dmul: float, rmul: float) -> void:
	var c: Vector2 = p.pos + Vector2(0, -16)
	var r: float = w.flail.r * rmul
	var hit = false
	for e in enemies.duplicate():
		if e.dead or e.state == "spawn": continue
		var ep: Vector2 = e.pos + Vector2(0, -e.r)
		if c.distance_to(ep) > r + e.r: continue
		damage_enemy(e, w.dmg * dmul, ep - c, false, p); hit = true
	if boss_hittable() and c.distance_to(Vector2(boss.pos.x, boss.pos.y - boss.r)) < r + boss.r * 0.9:
		Bosses.damage(self, w.dmg * dmul, false, false, p); hit = true
	for i in range(ebul.size() - 1, -1, -1):
		if c.distance_to(ebul[i].pos) < r + ebul[i].r: puff(ebul[i].pos, ebul[i].col, 0.6); ebul.remove_at(i)
	if hit: sfx("bonk")

## Kitchen Katana held: every katana.every s, mark the nearest unmarked veggie (or the boss) in reach; with all of them
## marked, the nearest takes another cut.
func _katana_mark(p: Player, w: Dictionary, dt: float) -> void:
	p.mark_t -= dt
	var evo_on: bool = evolved(p, "katana")   # Head Chef's Masamune: more marks, from farther
	if p.mark_t > 0 or p.marks.size() >= (8 if evo_on else w.katana.marks): return
	var c: Vector2 = p.pos + Vector2(0, -16)
	var cands = []   # [distance to its edge, uid]
	for e in enemies:
		if not e.dead and e.state != "spawn" and e.charm_t <= 0: cands.append([c.distance_to(e.pos + Vector2(0, -e.r)) - e.r, e.uid])
	if boss_hittable(): cands.append([c.distance_to(Vector2(boss.pos.x, boss.pos.y - boss.r)) - boss.r, -1])
	cands = cands.filter(func(q): return q[0] < w.katana.range * (1.5 if evo_on else 1.0))
	if cands.is_empty(): return
	cands.sort_custom(func(x, y): return x[0] < y[0])
	var fresh = cands.filter(func(q): return not p.marks.has(q[1]))
	p.marks.append((fresh if fresh.size() else cands)[0][1]); p.mark_t = w.katana.every; sfx("tink")

## Kitchen Katana let go: one stroke through every mark in order - each a crit, and whatever the stroke passes through
## or stands by a cut takes half - and the chef lands by the last one. Nothing marked: a plain slash.
func _katana(p: Player, w: Dictionary, dmul: float, rmul: float) -> void:
	var pts = []
	for uid in p.marks:
		if uid == -1:
			if boss_hittable(): pts.append(Vector2(boss.pos.x, boss.pos.y - boss.r))
			continue
		for e in enemies:
			if e.uid == uid and not e.dead: pts.append(e)
	p.marks.clear()
	if pts.is_empty():
		_swing(p, w, dmul, rmul)
		return
	if pts.size() >= w.katana.marks: evo_add(p, "katana", 1.0)   # a full stroke
	var burn: bool = evolved(p, "katana")
	var from: Vector2 = p.pos + Vector2(0, -16)
	var dmg: float = w.dmg * dmul
	var hit = {}
	for q in pts:
		var at: Vector2 = q if q is Vector2 else q.pos + Vector2(0, -q.r)
		for e in enemies.duplicate():
			if e.dead or e.state == "spawn" or hit.has(e) or (not q is Vector2 and e == q): continue
			var ep: Vector2 = e.pos + Vector2(0, -e.r)
			if ep.distance_to(Geometry2D.get_closest_point_to_segment(ep, from, at)) < e.r + 18 or ep.distance_to(at) < e.r + 50:
				hit[e] = true; damage_enemy(e, dmg * 0.5, ep - at, false, p)
		if q is Vector2: Bosses.damage(self, dmg, true, false, p)
		elif not q.dead:
			if burn: q.burn_t = maxf(q.burn_t, 3.0); q.burn_dps = maxf(q.burn_dps, dmg * 0.2)
			damage_enemy(q, dmg, at - from, true, p)
		add_part({"pos": at, "type": "slash", "size": 70.0, "life": 0.3, "rot": (at - from).angle(), "col": Color("#ff8a96")})
		for i in 4: add_part({"pos": from.lerp(at, (i + 0.5) / 4.0) + Vector2(0, 16), "type": "ghost", "life": 0.3, "size": 1.0, "col": Color("#ff3045")})
		from = at
	var land: Vector2 = from + Vector2(0, 16) - (from - p.pos).normalized() * 26.0
	var b: Vector2 = p.pos
	for i in 16: b = World.move_box(room, b, (land - p.pos) / 16.0, p.r, D.FOOT_RY)[0]
	p.pos = b; p.vel = Vector2.ZERO; p.iframes = maxf(p.iframes, 0.45); p.warp += 1; p.remote_t = 0.0
	if pts.size() >= 3: float_text(b + Vector2(0, -90), "%d CUTS!" % pts.size(), Color("#ff3045"), 1.0, 22)

## Pot Lid held up: veggie shots reaching the lid (guard.r in front of the chef, guard.arc wide) are caught, up to guard.max.
func _guard_block(p: Player, w: Dictionary) -> void:
	var c: Vector2 = p.pos + Vector2(0, -16)
	for i in range(ebul.size() - 1, -1, -1):
		var eb: Bullet = ebul[i]
		var d: Vector2 = eb.pos - c
		if d.length() > w.guard.r + eb.r or absf(wrapf(d.angle() - p.aim, -PI, PI)) > w.guard.arc / 2: continue
		ebul.remove_at(i); p.held_shots = mini(w.guard.max, p.held_shots + 1); sfx("tink")
		add_part({"pos": eb.pos, "type": "star", "size": 5.0, "life": 0.2, "col": Color.WHITE})

## Pot Lid bash: a swing, and every shot the lid caught flies back in a fan along the aim (guard.ret damage each).
func _lid_release(p: Player, w: Dictionary, dmul: float, rmul: float) -> void:
	_swing(p, w, dmul, rmul)
	var n: int = p.held_shots
	p.held_shots = 0
	if n == 0: return
	var c: Vector2 = p.pos + Vector2(0, -18)
	for i in n:
		var a: float = p.aim + (0.6 * (float(i) / (n - 1) - 0.5) if n > 1 else 0.0)
		var b = Bullet.new()
		b.pos = c + Vector2.from_angle(a) * 28; b.vel = Vector2.from_angle(a) * 640; b.r = 7.0; b.r0 = b.r
		b.dmg = w.guard.ret * dmul; b.dmg_mul = dmul; b.life = 0.9; b.kind = "pea"; b.key = "potlid"; b.w = {"col": w.col}
		b.col = Color(w.col); b.rot = a; b.owner = p
		pbul.append(b)
	if n >= 3: float_text(c + Vector2(0, -62), "RETURN TO SENDER x%d!" % n, Color("#cfe8ff"), 0.9, 16)

## Spice Rack Revolver reloading: one tap per reload. In the gold zone it reloads at once and the next shot is a sure
## crit; anywhere else it adds 0.4 s.
func _reload_tap(p: Player, w: Dictionary) -> void:
	if p.reload_try: return
	p.reload_try = true
	var k: float = 1.0 - p.reload_t / w.mag.reload
	if k >= w.mag.sweet[0] and k <= w.mag.sweet[1]:
		p.reload_t = 0.0; p.ammo = w.mag.n; p.hot = true; sfx("clang")
		float_text(p.pos + Vector2(0, -84), "PERFECT RELOAD!", Color("#ffd23d"), 0.9, 16)
	else:
		p.reload_t += 0.4; sfx("deny")

## Spore Puffer: spores on a veggie bite spore_dps every 0.5 s; every second bite they jump to the nearest clean veggie
## close by, and a veggie that falls with spores bursts (_spore_burst).
func _infect(e: Enemy, t: float, dps: float, owner) -> void:
	if e.dead: return
	if e.spore_t <= 0: e.spore_tick = 0.5; e.spore_n = 0
	e.spore_t = maxf(e.spore_t, t); e.spore_dps = maxf(e.spore_dps, dps); e.spore_owner = owner

func _spore_tick(dt: float) -> void:
	for e in enemies.duplicate():
		if e.spore_t <= 0 or e.dead: continue
		e.spore_t -= dt; e.spore_tick -= dt
		if rng.randf() < dt * 5: add_part({"pos": e.pos + Vector2(rng.randf_range(-e.r, e.r), -rng.randf_range(0, e.r * 2)), "vel": Vector2(0, -40), "type": "dot", "size": rng.randf_range(2, 3.5), "life": 0.6, "col": Color("#b8e86a"), "drag": 0.5})
		if e.spore_tick > 0: continue
		e.spore_tick = 0.5; e.spore_n += 1
		damage_enemy(e, e.spore_dps * 0.5, Vector2.ZERO, false, e.spore_owner, true)
		if e.dead or e.spore_n % 2 != 0: continue
		var best = null
		var bd = 80.0
		for o in enemies:
			if o == e or o.dead or o.state == "spawn" or o.spore_t > 0: continue
			var d: float = e.pos.distance_to(o.pos) - o.r - e.r
			if d < bd: bd = d; best = o
		if best != null:
			_infect(best, D.WEAPONS.spore.spore.t, e.spore_dps, e.spore_owner)
			add_part({"pos": best.pos + Vector2(0, -best.r), "type": "ring", "size": best.r * 2.5, "life": 0.3, "col": Color("#9ad04a")})

## A veggie that falls with spores bursts: every veggie within 100 px catches them.
func _spore_burst(e: Enemy) -> void:
	var c: Vector2 = e.pos + Vector2(0, -e.r)
	for o in enemies:
		if o != e and not o.dead and o.state != "spawn" and c.distance_to(o.pos + Vector2(0, -o.r)) < 100 + o.r: _infect(o, D.WEAPONS.spore.spore.t, e.spore_dps, e.spore_owner)
	for i in 10: add_part({"pos": c, "vel": Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(60, 180), "type": "dot", "size": rng.randf_range(2.5, 4.5), "life": 0.6, "col": Color("#9ad04a"), "drag": 2.0})
	add_part({"pos": c, "type": "ring", "size": 100.0, "life": 0.35, "col": Color("#9ad04a")})

## Pizza Peel: a flung veggie flies on and hits every other veggie (and the boss) it crashes into, once each.
func _fling_tick(dt: float) -> void:
	for e in enemies.duplicate():
		if e.fling_t <= 0 or e.dead: continue
		e.fling_t -= dt
		move_e(e, e.fling_v * dt)
		e.fling_v *= exp(-3.0 * dt)
		for o in enemies.duplicate():
			if o == e or o.dead or o.state == "spawn" or e.fling_hit.has(o) or e.pos.distance_to(o.pos) > e.r + o.r: continue
			e.fling_hit[o] = true
			damage_enemy(o, e.fling_dmg, e.fling_v, false, e.fling_owner); sfx("bonk"); add_shake(2)
		if boss_hittable() and not e.fling_hit.has("boss") and e.pos.distance_to(boss.pos) < e.r + boss.r * 0.9:
			e.fling_hit["boss"] = true; Bosses.damage(self, e.fling_dmg, false, false, e.fling_owner)

## A lobbed shot lands: it thumps the veggies right under it (the burst that follows skips them).
func _lob_land(b: Bullet) -> void:
	for e in enemies.duplicate():
		if e.dead or e.state == "spawn": continue
		if b.pos.distance_to(e.pos + Vector2(0, -e.r)) < b.w.lob.r + e.r:
			b.hits[e] = true; damage_enemy(e, b.dmg, Vector2.ZERO, false, b.owner)
	if boss_hittable() and b.pos.distance_to(Vector2(boss.pos.x, boss.pos.y - boss.r)) < b.w.lob.r + boss.r * 0.9:
		b.hits["boss"] = true; Bosses.damage(self, b.dmg, false, false, b.owner)
	juice(b.pos, b.col, 6, 0.8)

## Jelly Bean Blaster: a bean sticks to what it hit; at w.stick.max beans they all pop.
func _stick_bean(tg, is_boss: bool, b: Bullet) -> void:
	var s: Dictionary = b.w.stick
	var o = boss if is_boss else tg
	if not is_boss and tg.dead: return
	if is_boss and not boss.has("jelly"): boss.jelly = 0
	if o.jelly == 0: o.jelly_t = 0.0; o.jelly_dmg = 0.0
	o.jelly += 1; o.jelly_dmg += s.pop * b.dmg_mul; o.jelly_owner = b.owner
	if o.jelly >= s.max: _pop_jelly(o, is_boss)

## Every bean stuck on a veggie (or the boss) pops at once; a fuller load pops harder per bean.
func _pop_jelly(o, is_boss: bool) -> void:
	var n: int = o.jelly
	if n <= 0: return
	var full: bool = n >= D.WEAPONS.jelly.stick.max
	var dmg: float = o.jelly_dmg * (1.0 + 0.05 * n)
	var owner = o.jelly_owner
	o.jelly = 0; o.jelly_dmg = 0.0
	var at: Vector2
	if is_boss:
		at = Vector2(boss.pos.x, boss.pos.y - boss.r)
		if boss_hittable(): Bosses.damage(self, dmg, full, false, owner)
	else:
		at = o.pos + Vector2(0, -o.r)
		if not o.dead: damage_enemy(o, dmg, Vector2.ZERO, full, owner)
	for i in mini(n * 2, 16): add_part({"pos": at, "vel": Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(90, 220), "type": "chunk", "size": 4.0, "life": 0.45, "col": Color(D.SPRINKLES.pick_random()), "drag": 2.5})
	float_text(at + Vector2(0, -34), "POP x%d" % n, Color("#ff8ad8"), 0.7, 14 + mini(n, 8))
	sfx("pop")

## Letting go of fire pops every bean this chef stuck.
func _pop_all_jelly(p: Player) -> void:
	for e in enemies.duplicate():
		if e.jelly > 0 and e.jelly_owner == p: _pop_jelly(e, false)
	if boss != null and boss.get("jelly", 0) > 0 and boss.get("jelly_owner") == p: _pop_jelly(boss, true)

## Beans pop by themselves D.WEAPONS.jelly.stick.wait s after the first one stuck (so holding fire still pops them).
func _jelly_tick(dt: float) -> void:
	var wait: float = D.WEAPONS.jelly.stick.wait
	for e in enemies.duplicate():
		if e.jelly > 0:
			e.jelly_t += dt
			if e.jelly_t >= wait: _pop_jelly(e, false)
	if boss != null and boss.get("jelly", 0) > 0:
		boss.jelly_t += dt
		if boss.jelly_t >= wait: _pop_jelly(boss, true)

## Rubber chicken: bounce off toward the nearest veggie it has not hit yet.
func _ricochet(b: Bullet) -> void:
	var best = null
	var bd: float = b.w.ricochet * b.w.ricochet
	for e in enemies:
		if e.dead or e.state == "spawn" or b.hits.has(e): continue
		var d = b.pos.distance_squared_to(e.pos + Vector2(0, -e.r))
		if d < bd: bd = d; best = e
	if best == null: return
	b.vel = (best.pos + Vector2(0, -best.r) - b.pos).normalized() * b.vel.length()
	b.life = maxf(b.life, 0.8)
	sfx("squeak")

func _bullet_end(b: Bullet) -> void:
	var w = b.w
	if w.has("snow"): _snow_burst(b)
	if b.gate and b.owner != null: _gate_open(b)
	if w.has("lob"): _lob_land(b)
	if w.has("elems") and b.owner != null: _fuse_land(b)
	if w.has("hop"): _toast_hop(b)
	if w.has("puddle"):   # Squid Ink Pistol: a puddle that slows and stings veggies standing in it (drawn on the floor)
		var pd: Dictionary = w.puddle
		var nb = Bullet.new()
		nb.pos = b.pos - b.vel.normalized() * 10.0 + Vector2(0, 14); nb.vel = Vector2.ZERO; nb.r = pd.r; nb.r0 = pd.r   # +14: from shot height down to the floor
		nb.dmg = pd.dps * pd.repeat * b.dmg_mul; nb.dmg_mul = b.dmg_mul; nb.life = pd.t; nb.kind = "puddle"; nb.key = b.key + "_puddle"
		nb.col = Color(w.col); nb.pierce = 999; nb.owner = b.owner; nb.w = {"col": w.col, "slow": pd.slow, "repeat": pd.repeat}
		pbul.append(nb)
	if w.has("stink"):   # Stinky Cheese Bomb: a stink cloud where it lands (drawn on the floor); veggies in it flee
		var sk: Dictionary = w.stink
		var nb = Bullet.new()
		nb.pos = b.pos + Vector2(0, 14); nb.vel = Vector2.ZERO; nb.r = sk.r; nb.r0 = sk.r
		nb.dmg = sk.dps * sk.repeat * b.dmg_mul; nb.dmg_mul = b.dmg_mul; nb.life = sk.t; nb.kind = "stink"; nb.key = b.key + "_cloud"
		nb.col = Color(w.col); nb.pierce = 999; nb.owner = b.owner; nb.w = {"col": w.col, "fear": sk.fear, "repeat": sk.repeat}
		pbul.append(nb); sfx("splat")
	if w.has("explode"): explode_at(b.pos, w.explode.r, w.explode.dmg * b.dmg_mul, b.col, b.owner, w.explode.get("stun", 0.0), w.explode.get("big", true))
	if w.has("hatch") and b.owner != null: ally(b.owner, b.pos, "gosling", w.hatch)   # Golden Goose Egg: a gosling hatches from the blast
	if w.has("melt") and b.owner != null: _melt(b)
	if w.has("house") and b.owner != null: ally(b.owner, b.pos, "house", w.house)   # Gingerbread Squad: a little house goes up where it blew
	if w.has("link"):   # Fondue Fountain: every veggie in the cheese splash is tied in
		for e in enemies:
			if not e.dead and e.state != "spawn" and b.pos.distance_to(e.pos + Vector2(0, -e.r)) < w.explode.r + e.r: e.link_t = w.link.t
	if b.eaten > 0 and b.owner != null:   # Bottomless Blender: everything it swallowed sprays back out
		var n: int = mini(b.eaten, 24)
		for k in n:
			var a: float = k * TAU / n
			var nb = Bullet.new()
			nb.pos = b.pos; nb.vel = Vector2.from_angle(a) * 480.0; nb.r = 7.0; nb.r0 = 7.0; nb.dmg = w.vortex.eat * b.dmg_mul; nb.dmg_mul = b.dmg_mul
			nb.life = 0.9; nb.kind = "pea"; nb.key = "blender"; nb.w = {"col": w.col}; nb.col = Color(w.col); nb.owner = b.owner; nb.rot = a
			pbul.append(nb)
		float_text(b.pos + Vector2(0, -60), "BLENDED x%d!" % b.eaten, Color("#b48cff"), 1.0, 20)
	var reeled = b.hits.keys().filter(func(k): return k is Enemy and not k.dead) if w.has("quake") else []
	if reeled.size() >= 2 and b.owner != null:   # Bluefin Harpoon: the veggies it reeled in crash together
		var c = Vector2.ZERO
		for e in reeled: c += e.pos
		c /= reeled.size()
		explode_at(c, w.quake.r, w.quake.dmg * reeled.size() * b.dmg_mul, Color("#8ad8ff"), b.owner, w.quake.stun)
		add_shake(6); float_text(c + Vector2(0, -50), "CRASH x%d!" % reeled.size(), Color("#8ad8ff"), 1.0, 22)
	if w.has("soup"): hazards.append({"pos": b.pos + Vector2(0, 14), "r": w.soup.r, "life": w.soup.t, "max": w.soup.t, "gold": true})   # Golden Ladle: a healing puddle
	if w.has("tip"):   # Tip Flipper: the coin lands where the shot stopped (backed off a wall), to pick back up
		room.pickups.append(_pickup("coin", "back", b.pos - b.vel.normalized() * 20.0, 180.0, Vector2.ZERO, 6.0))
	if w.has("split"):
		var s: Dictionary = w.split
		for k in s.n:
			var a = float(k) / s.n * TAU + rng.randf_range(-0.2, 0.2)
			var nb = Bullet.new()
			nb.pos = b.pos; nb.vel = Vector2.from_angle(a) * s.speed * rng.randf_range(0.85, 1.1); nb.r = s.r; nb.r0 = s.r; nb.dmg = s.dmg * b.dmg_mul; nb.dmg_mul = b.dmg_mul
			nb.life = s.life * rng.randf_range(0.8, 1.1); nb.kind = s.kind; nb.key = b.key + "_split" if Art.has("pb_" + b.key + "_split") else b.key; nb.w = {"col": s.col}; nb.col = Color(s.col)
			nb.hits = b.hits.duplicate(); nb.rot = a; nb.owner = b.owner
			pbul.append(nb)
		if not w.has("explode"): sfx("pop")

## big = false: a light pop (no flash, light or splat) for a weapon that goes off every second.
func explode_at(p: Vector2, r: float, dmg: float, col: Color, owner = null, stun = 0.0, big = true) -> void:
	for e in enemies:
		if not e.dead and e.state != "spawn" and p.distance_to(e.pos + Vector2(0, -e.r)) < r + e.r:
			damage_enemy(e, dmg, e.pos - p, false, owner)
			if stun > 0: e.stun_t = maxf(e.stun_t, stun)
	if boss_hittable() and p.distance_to(Vector2(boss.pos.x, boss.pos.y - boss.r)) < r + boss.r: Bosses.damage(self, dmg, false, false, owner)
	for pr in room.props.duplicate():
		if p.distance_to(Vector2((pr.tx + 0.5) * T, (pr.ty + 0.5) * T)) < r: hit_prop(pr, dmg)
	if room.secret != "" and p.distance_to(secret_center()) < r + 40: hit_secret(dmg * 2)
	add_part({"pos": p + Vector2(0, 12), "type": "wave", "size": r * 1.5, "life": 0.35, "col": col})
	if not big:
		for i in 3: puff(p + Vector2(rng.randf_range(-r, r) * 0.4, rng.randf_range(-r, r) * 0.3), Color.WHITE, 0.9)
		sfx("pop"); add_shake(2)
		return
	add_part({"pos": p, "type": "flare", "size": r * 1.3, "life": 0.3, "col": Color("#fff1b0")})
	for i in 8: puff(p + Vector2(rng.randf_range(-r, r) * 0.5, rng.randf_range(-r, r) * 0.4), Color.WHITE, 1.3)
	juice(p, col, 10, 1.1); splat(p + Vector2(0, 12), r * 0.35, col)
	flash_light(p, Color(1, 0.8, 0.45), 1.6, 1.6)
	sfx("boom"); add_shake(5)

func _chain_zap(from, from_boss: bool, dmg: float, n: int, r: float, owner) -> void:
	var cur_p: Vector2 = Vector2(from.pos.x, from.pos.y - from.r)
	var done = {}
	if not from_boss: done[from] = true
	var boss_done = from_boss
	var zapped = 0
	for k in n:
		var best = null
		var bd = r * r
		for e in enemies:
			if e.dead or e.state == "spawn" or done.has(e): continue
			var d = cur_p.distance_squared_to(e.pos + Vector2(0, -e.r))
			if d < bd: bd = d; best = e
		var hit_boss = false
		if boss_hittable() and not boss_done:
			if cur_p.distance_squared_to(Vector2(boss.pos.x, boss.pos.y - boss.r)) < bd: hit_boss = true
		if best == null and not hit_boss: break
		var bp: Vector2
		if hit_boss:
			bp = Vector2(boss.pos.x, boss.pos.y - boss.r); boss_done = true
			Bosses.damage(self, dmg, false, false, owner)
		else:
			bp = best.pos + Vector2(0, -best.r); done[best] = true
			damage_enemy(best, dmg, bp - cur_p, false, owner)
		add_part({"pos": cur_p, "p2": bp, "type": "bolt", "life": 0.18, "col": Color("#9ff0ff")})
		zapped += 1
		cur_p = bp
	if zapped > 0: sfx("zap")

func _vortex_tick(b: Bullet, dt: float) -> void:
	var v: Dictionary = b.w.vortex
	for e in enemies:
		if e.dead or e.state == "spawn": continue
		var dv: Vector2 = b.pos - (e.pos + Vector2(0, -e.r))
		var d = dv.length()
		if d < v.r and d > 6: e.pos = World.move_box(room, e.pos, dv / d * v.pull * dt, e.r)[0]
	b.tick_t -= dt
	if b.tick_t <= 0:
		b.tick_t = v.tick
		var rr = v.r * 0.55
		for e in enemies:
			if not e.dead and e.state != "spawn" and b.pos.distance_to(e.pos + Vector2(0, -e.r)) < rr: damage_enemy(e, v.dmg * b.dmg_mul, Vector2.ZERO, false, b.owner, true)
		if boss_hittable() and b.pos.distance_to(Vector2(boss.pos.x, boss.pos.y - boss.r)) < rr + boss.r * 0.5: Bosses.damage(self, v.dmg * b.dmg_mul, false, true, b.owner)
	if v.has("eat"):   # Bottomless Blender: veggie shots in the swirl are swallowed
		for i in range(ebul.size() - 1, -1, -1):
			if b.pos.distance_to(ebul[i].pos) < v.r * 0.6: puff(ebul[i].pos, ebul[i].col, 0.4); ebul.remove_at(i); b.eaten += 1
	if rng.randf() < dt * 40:
		var a = rng.randf() * TAU
		var rd = rng.randf_range(40, v.r)
		add_part({"pos": b.pos + Vector2(cos(a) * rd, sin(a) * rd * 0.6), "vel": Vector2(-cos(a) * 120 - sin(a) * 90, -sin(a) * 80 + cos(a) * 60), "type": "dot", "size": rng.randf_range(2, 3.5), "life": 0.4, "col": [Color("#b48cff"), Color("#e0c8ff"), Color.WHITE].pick_random(), "drag": 0.0})

## Shots and blasts chip a cracked wall; at 0 it crumbles into the door to the floor's secret room.
func hit_secret(dmg: float) -> void:
	room.secret_hp -= dmg; sfx("tink"); room_view.queue_redraw()
	var c = secret_center()
	puff(c + Vector2(rng.randf_range(-30, 30), rng.randf_range(-20, 20)), Color(theme.dust), 1.0)
	if room.secret_hp > 0: return
	for i in World.door_tiles(room.secret): room.tiles[i] = D.T_DOOR
	room.doors[room.secret].seen = true; room.secret = ""; stats.secrets = int(stats.get("secrets", 0)) + 1
	sfx("breakit"); add_shake(8); buzz_all(60)
	float_text(c + Vector2(0, -40), "SECRET ROOM!", Color("#ffdf5a"), 1.6, 24)
	for i in 14: puff(c + Vector2(rng.randf_range(-50, 50), rng.randf_range(-40, 40)), Color.WHITE, 1.4)
	World.compute_flow(room, me.pos); _build_occluders()
	if Lan.role == "host": _send_room()
	save_run()

func secret_center() -> Vector2:
	var c = Vector2.ZERO
	for i in World.door_tiles(room.secret): c += Vector2((i % D.RW + 0.5) * T, (i / D.RW + 0.5) * T)
	return c / 3.0

func hit_prop(pr: Dictionary, dmg: float) -> void:
	if not room.props.has(pr): return
	pr.hp -= dmg; pr.flash = 0.1; sfx("hit")
	if pr.hp <= 0:
		room.tiles[pr.ty * D.RW + pr.tx] = D.T_FLOOR
		room.props.erase(pr)
		var p = Vector2((pr.tx + 0.5) * T, (pr.ty + 0.7) * T)
		sfx("breakit")
		if pr.kind == "gas":   # it blows up: the veggies around it, and the next canister along
			explode_at(p + Vector2(0, -16), D.GAS_BLAST.r, D.GAS_BLAST.dmg * hp_scale(), Color("#ff7a2a"))
		elif pr.kind == "sack":
			for i in 12: puff(p + Vector2(rng.randf_range(-16, 16), -16 + rng.randf_range(-10, 10)), Color.WHITE, 1.5)
			splat(p, 18, Color(1, 1, 1, 0.8))
		else:
			juice(p + Vector2(0, -16), Color("#a86d36"), 10, 1.0); juice(p + Vector2(0, -16), Color("#ef4b3f"), 4, 0.8); splat(p, 14, Color(0.47, 0.27, 0.12, 0.45))
		if rng.randf() < D.COIN_CRATE: drop_coins(p, 1)
		if pr.kind != "gas" and opened >= D.OPEN_AT.cook and rng.randf() < D.CRATE_INGREDIENT: drop_ingredients(p, _crate_ingredient(), 1)
		drop_power(p, 0.03)
		World.compute_flow(room, me.pos)
		_build_occluders(); room_view.queue_redraw()

const EB_SIZE = {"tear": 6.0, "floret": 8.0, "dart": 5.0, "leaf": 7.0, "sprinkle": 5.0, "scoop": 9.0, "fire": 8.0, "bomb": 12.0, "drip": 5.0, "sesame": 5.0, "wedge": 9.0, "crumb": 5.0, "bubble": 7.0, "cork": 6.0, "rice": 5.0, "ink": 7.0, "spine": 5.0, "salsa": 6.0, "disc": 8.0, "spice": 5.0, "noodle": 6.0, "steam": 7.0, "frosting": 6.0, "potion": 7.0}
const EB_COLS = ["#ef4b3f", "#ffc23d", "#7fd0ff", "#8fdcc8", "#ffffff", "#ff8ad8"]

func eshoot(p: Vector2, a: float, sp: float, kind: String, life = 6.0, split = 0) -> void:
	var b = Bullet.new()
	b.pos = p; b.vel = Vector2.from_angle(a) * sp; b.r = EB_SIZE.get(kind, 6.0); b.kind = kind; b.life = life
	b.rot = a; b.split = split
	b.spin = 8.0 if (kind == "leaf" or kind == "sprinkle" or kind == "crumb") else (6.0 if kind == "wedge" else 0.0)
	b.col = Color(EB_COLS[rng.randi_range(0, EB_COLS.size() - 1)])
	ebul.append(b)

func update_ebullets(dt: float) -> void:
	var walls = pbul.filter(func(q): return q.w.has("wall"))   # Nori Wall sheets
	var stew = turrets.any(func(q): return q.get("kind", "") == "cooker")
	var decoys = turrets.filter(func(q): return q.get("kind", "") == "decoy" and q.t > 0)
	for i in range(ebul.size() - 1, -1, -1):
		if i >= ebul.size(): continue
		var b: Bullet = ebul[i]
		b.pos += b.vel * dt * (_stew_k(b.pos) if stew else 1.0); b.life -= dt; b.rot += dt * b.spin
		var dead = b.life <= 0
		if not dead and room.solid(int(floor(b.pos.x / T)), int(floor(b.pos.y / T))):
			dead = true; puff(b.pos, Color.WHITE, 0.5)
		if not dead:
			for q in walls:
				if b.pos.distance_to(q.pos) < q.w.wall.r: dead = true; puff(b.pos, Color("#3d5a48"), 0.5); break
		if not dead:
			for q in decoys:
				if b.pos.distance_to(q.pos + Vector2(0, -26)) < b.r + 18: dead = true; _decoy_hit(q); puff(b.pos, Color("#c89a60"), 0.5); break
		if not dead:
			for pl in players:   # Tomorrow's Special: a ghost steps in front of a shot every 5 s
				if pl.block_t <= 0 and not pl.dead and evolved(pl, "yesterday") and b.pos.distance_to(pl.pos + Vector2(0, -14)) < b.r + 40:
					pl.block_t = 5.0; dead = true
					add_part({"pos": b.pos, "type": "ring", "size": 40.0, "life": 0.3, "col": Color("#b8a0ff")})
					float_text(pl.pos + Vector2(0, -80), "CAUGHT!", Color("#b8a0ff"), 0.8, 16); sfx("clang")
					break
		if not dead:
			for pl in players:
				if not pl.dead and b.pos.distance_to(pl.pos + Vector2(0, -14)) < b.r + 8 and hurt_player(pl, 1, b.pos):
					dead = true; break
		if dead:
			if b.kind == "ink": hazards.append({"pos": b.pos - b.vel * dt, "r": 28.0, "life": 3.0, "max": 3.0, "ink": true})   # a slowing puddle
			var j = ebul.find(b)
			if j >= 0: ebul.remove_at(j)
			if b.split > 0:
				for k in b.split: eshoot(b.pos, k / float(b.split) * TAU, 170, "fire")
				sfx("pop"); add_part({"pos": b.pos, "type": "ring", "size": 60.0, "life": 0.3, "col": Color("#ffb04a")})

# ================================================================ veggies
func spawn_enemy(type: String, p: Vector2, elite = false) -> Enemy:
	var d: Dictionary = D.ENEMY[type]
	var e = Enemy.new()
	e.uid = _next_uid(); e.type = type; e.pos = p; e.r = d.r; e.base_r = d.r
	e.hp = d.hp * hp_scale() * (D.VEG_HP_MUL if hard_veg and D.DODGE.has(D.kind(type)) else 1.0); e.speed = d.speed * D.VEG_SPEED * (1 + 0.08 * fi)
	e.t = rng.randf() * 10; e.cd = rng.randf_range(1, 2.2); e.wob = rng.randf() * TAU; e.dir = rng.randf() * TAU; e.elite = elite
	if elite:
		e.r = d.r * 1.2; e.hp *= 2.2
		e.etrait = D.ELITE_TRAITS.keys()[rng.randi_range(0, D.ELITE_TRAITS.size() - 1)]
		if e.etrait == "shield": e.shield = D.ELITE_SHIELD
		e.trait_t = rng.randf_range(1.0, D.ELITE_DASH.every)
	if mod == "fast": e.speed *= 1.3
	if spice >= 4: e.speed *= 1.15
	if stats.get("wind", false): e.speed *= 1.15   # Altar of the Wind
	if stats.get("curses", []).has("tough"): e.hp *= 1.1   # Altar of Fate's curse
	e.max_hp = e.hp
	enemies.append(e)
	return e

## How much tougher veggies are here (and in a Brawl daily, or with Spice) than on floor 1-1.
func hp_scale() -> float:
	return D.VEG_HP * (1 + 0.5 * fi + 0.05 * floor_n) * (1.5 if mod == "brawl" else 1.0) * (1.25 if spice >= 1 else 1.0) * (1.15 if perk("greedy") > 0 else 1.0) * ot_mul()

func move_e(e, d: Vector2) -> bool:
	var res = World.move_box(room, e.pos, d, e.r)
	e.pos = res[0]
	return res[1]

func update_enemies(dt: float) -> void:
	var decoys = turrets.filter(func(q): return q.get("kind", "") == "decoy" and q.t > 0)
	var crushes = enemies.filter(func(q): return q.rizz_t > 0)
	for e in enemies:
		if e.etrait == "boom" and e.state == "fuse":   # Volatile: counting down to its blast
			e.st -= dt
			if e.st <= 0: _elite_boom(e)
			continue
		var tg = nearest_player(e.pos)
		for q in decoys:   # Cardboard Chef Cutout: every veggie goes for the nearest cutout instead
			if tg is Player or e.pos.distance_squared_to(q.pos) < e.pos.distance_squared_to(tg.pos): tg = q
		e.t += dt; e.flash -= dt; e.hit_t -= dt; e.pop_t -= dt; e.cleave_cd -= dt; e.shred_t -= dt; e.link_t -= dt; e.melt_t -= dt; e.air_t -= dt; e.bonk_t -= dt
		if e.kb.length() > 0:
			move_e(e, e.kb * dt); e.kb *= exp(-10 * dt)
			if e.kb.length() < 5: e.kb = Vector2.ZERO
		if e.state == "spawn":
			e.st -= dt
			if e.st <= 0:
				e.state = "idle"; e.st = rng.randf_range(0.3, 0.9); e.pop_t = 0.3
				for i in 6: puff(e.pos + Vector2(0, -e.r), Color.WHITE)
			continue
		var dv: Vector2 = tg.pos - e.pos
		var d = maxf(dv.length(), 1.0)
		e.look = dv / d
		if e.burn_t > 0:
			e.burn_t -= dt; e.burn_tick -= dt
			if rng.randf() < dt * 14: add_part({"pos": e.pos + Vector2(rng.randf_range(-e.r, e.r), -rng.randf_range(0, e.r * 2)), "vel": Vector2(0, rng.randf_range(-90, -40)), "type": "ember", "size": rng.randf_range(2, 3.5), "life": 0.45, "col": Color("#ff8a2a"), "drag": 0.5})
			if e.burn_tick <= 0:
				e.burn_tick = 0.4; damage_enemy(e, e.burn_dps * 0.4, Vector2.ZERO, false, null, true)
				if e.dead: continue
		if e.spoil_t > 0:   # Spoiled Milk Sprayer: the rot stings, and jumps to the next veggie
			e.spoil_t -= dt; e.spoil_tick -= dt; e.spoil_jump -= dt
			if rng.randf() < dt * 10: add_part({"pos": e.pos + Vector2(rng.randf_range(-e.r, e.r), -rng.randf_range(0, e.r * 2)), "vel": Vector2(0, -50), "type": "dot", "size": 2.5, "life": 0.5, "col": Color("#b8e86a")})
			if e.spoil_jump <= 0: e.spoil_jump = D.WEAPONS.spoil.spoil.every; _spoil_spread(e)
			if e.spoil_tick <= 0:
				e.spoil_tick = 0.5; damage_enemy(e, e.spoil_dps * 0.5, Vector2.ZERO, false, e.spoil_owner, true)
				if e.dead: continue
		if e.cry_t > 0:   # Emotional Damage Onion: tears that sting
			e.cry_t -= dt; e.cry_tick -= dt
			if rng.randf() < dt * 12: add_part({"pos": e.pos + Vector2(e.r * 0.45 * (1 if rng.randf() < 0.5 else -1), -e.r * 1.3), "vel": Vector2(rng.randf_range(-30, 30), -40), "type": "dot", "size": 2.5, "life": 0.5, "col": Color("#7fd0ff")})
			if e.cry_tick <= 0:
				e.cry_tick = 0.5; damage_enemy(e, e.cry_dps * 0.5, Vector2.ZERO, false, e.cry_owner, true)
				if e.dead: continue
		if e.timer_t > 0:
			e.timer_t -= dt
			if e.timer_t <= 0:
				timer_ring(e, false)
				if e.dead: continue
		if e.shrink_t > 0:   # Reduction Sauce: boiled down; a chef stepping on it squashes it
			e.shrink_t -= dt
			if e.shrink_t <= 0: e.r = e.base_r * (1.2 if e.elite else 1.0)
			else:
				for pl in players:
					if not pl.dead and pl.pos.distance_to(e.pos) < e.r + 12:
						damage_enemy(e, e.hp + 0.01, Vector2.ZERO, false, pl)
						float_text(e.pos + Vector2(0, -36), "SQUASH!", Color("#d86a8a"), 0.8, 18); sfx("splat")
						break
				if e.dead: continue
		if e.tame: continue
		e.heat = maxf(0.0, e.heat - dt * 4)
		if e.gum_t > 0:
			e.gum_t -= dt
			if e.gum_t <= 0:
				explode_at(e.pos + Vector2(0, -e.r), D.WEAPONS.gum.gum.r, e.gum_dmg, Color("#ff7ac8"), e.gum_owner); sfx("pop")
				if e.dead: continue
		e.glaze_t -= dt; e.frost_t -= dt
		if e.rizz_t > 0:   # Rizz Ricotta: the crush stands there glowing; when it's over, REJECTED
			e.rizz_t -= dt
			if rng.randf() < dt * 8: add_part({"pos": e.pos + Vector2(rng.randf_range(-e.r, e.r), -e.r * 2), "vel": Vector2(0, -50), "type": "star", "size": 3.5, "life": 0.6, "col": Color("#ff7ac0")})
			if e.rizz_t <= 0: _rizz_pop(e)
			continue
		if e.stun_t > 0:
			e.stun_t -= dt
			continue
		if e.charm_t > 0:
			e.charm_t -= dt; _charmed(e, dt)
			continue
		e.slow_t -= dt
		var crush = null   # Rizz Ricotta: every veggie near the crush forgets the chef and crowds round it
		for q in crushes:
			if q != e and not q.dead and q.rizz_t > 0 and e.pos.distance_to(q.pos) < D.WEAPONS.rizz.rizz.r and (crush == null or e.pos.distance_to(q.pos) < e.pos.distance_to(crush.pos)): crush = q
		if crush != null and not e.tame:
			var cv: Vector2 = crush.pos - e.pos
			if cv.length() > e.r + crush.r + 4: move_e(e, cv.normalized() * e.speed * (0.5 if e.slow_t > 0 else 1.1) * dt)
			continue
		if e.gold: e.fear_t = 1.0; e.fear_from = nearest_player(e.pos).pos   # Golden Veggie: always running from the chef
		if e.fear_t > 0:   # Stinky Cheese Bomb: running from the stink, no shooting, no biting
			e.fear_t -= dt
			var away: Vector2 = e.pos - e.fear_from
			move_e(e, (away.normalized() if away.length() > 1 else Vector2.from_angle(e.wob)) * e.speed * 1.3 * dt)
			continue
		if e.dodge_t > 0:   # sidestepping a shot (or a Swift elite's lunge, which bites)
			e.dodge_t -= dt; move_e(e, e.dodge_v * dt)
			if e.etrait == "fast" and e.calm_t <= 0: hurt_near(e.pos + Vector2(0, -e.r), e.r * 0.8 + 9, 1, 14)
			if rng.randf() < dt * 40: puff(e.pos, Color(theme.dust), 0.45)
			continue
		e.dodge_cd -= dt
		if hard_veg and e.dodge_cd <= 0 and e.state == "idle" and D.DODGE.has(e.kind) and e.slow_t <= 0: _try_dodge(e)
		EnemyAI.run(self, e, dt * minf(0.5 if e.slow_t > 0 or e.shrink_t > 0 or e.melt_t > 0 else 1.0, _stew_k(e.pos)), tg, dv, d)
		if e.dead: continue
		if e.etrait != "": _elite_trait(e, dt, tg)
		e.calm_t -= dt
		if e.calm_t <= 0: hurt_near(e.pos + Vector2(0, -e.r), e.r * 0.8 + 9, 1, 14)
		if tg is Dictionary and e.pos.distance_to(tg.pos) < e.r + 22: _decoy_hit(tg)   # biting the cutout
		if e.kind == "onion" and rng.randf() < dt * 4: add_part({"pos": e.pos + Vector2(rng.randf_range(-6, 6), -12), "vel": Vector2(0, 20), "type": "dot", "size": 2.0, "life": 0.4, "col": Color("#7fd0ff")})
	for i in enemies.size():
		for j in range(i + 1, enemies.size()):
			var a: Enemy = enemies[i]
			var b: Enemy = enemies[j]
			var dv: Vector2 = b.pos - a.pos
			var d = dv.length()
			var m = a.r + b.r
			if d > 0 and d < m:
				var push = (m - d) / 2
				var u = dv / d
				move_e(a, -u * push); move_e(b, u * push)
	enemies = enemies.filter(_alive)

## Swift elites lunge at the chef every few seconds; Enraged ones, under half health, speed up and attack twice as often.
func _elite_trait(e: Enemy, dt: float, tg) -> void:
	match e.etrait:
		"fast":
			e.trait_t -= dt
			if e.trait_t <= 0 and e.state == "idle" and e.pos.distance_to(tg.pos) < D.ELITE_DASH.range:
				e.trait_t = D.ELITE_DASH.every; e.dodge_t = D.ELITE_DASH.t; e.dodge_v = (tg.pos - e.pos).normalized() * D.ELITE_DASH.speed
				sfx("whoosh"); puff(e.pos, Color(D.ELITE_TRAITS.fast.col), 1.0)
		"rage":
			if not e.rage and e.hp < e.max_hp * D.ELITE_RAGE.at:
				e.rage = true; e.speed *= D.ELITE_RAGE.speed; sfx("roar")
				float_text(e.pos + Vector2(0, -e.r * 2 - 30), "ENRAGED!", Color(D.ELITE_TRAITS.rage.col), 1.0, 19)
			if e.rage:
				if e.state == "idle": e.cd -= dt * EnemyAI.tempo(self)   # its attacks come round twice as fast
				if rng.randf() < dt * 8: puff(e.pos + Vector2(rng.randf_range(-e.r, e.r), -e.r * 1.5), Color(D.ELITE_TRAITS.rage.col), 0.5)

## A Volatile elite's blast: hurts chefs in the ring (not other veggies), then it's gone.
func _elite_boom(e: Enemy) -> void:
	var c: Vector2 = e.pos + Vector2(0, -e.r)
	var R: float = D.ELITE_BOOM.r
	if not guest: hurt_near(e.pos, R, 1)
	add_part({"pos": c, "type": "flare", "size": R * 1.4, "life": 0.3, "col": Color("#fff1b0")})
	add_part({"pos": e.pos, "type": "wave", "size": R * 2.0, "life": 0.35, "col": Color(D.ELITE_TRAITS.boom.col)})
	juice(c, Color(D.ELITE_TRAITS.boom.col), 14, 1.2); flash_light(c, Color(1, 0.6, 0.3), 1.8, 1.8)
	sfx("boom"); add_shake(6)
	kill_enemy(e)

## A lobster's claws stop shots coming at its front (about 130 degrees), unless they're open after a snap.
func lobster_blocks(e, b) -> bool:
	if e.state == "open" or e.state == "snap" or b.kind == "puddle" or b.kind == "flame" or b.vel.length_squared() < 900.0: return false
	if Vector2.from_angle(e.dir).dot(-b.vel.normalized()) < 0.42: return false
	juice(b.pos, Color("#e8e8e8"), 4, 0.5); sfx("clang")
	if t - e.num_t > 0.6:
		e.num_t = t; float_text(e.pos + Vector2(0, -e.r * 2 - 10), "BLOCKED", Color("#e8e8e8"), 0.6, 16)
	return true

## A shot heading straight at this veggie: it may hop aside (D.DODGE chance, better in later kitchens and for elites).
func _try_dodge(e) -> void:
	e.dodge_cd = 0.3
	var c: Vector2 = e.pos + Vector2(0, -e.r)
	for b in pbul:
		if b.kind == "puddle" or b.w.has("lob") or b.vel.length_squared() < 22500.0: continue
		var to: Vector2 = c - b.pos
		var dist = to.length()
		if dist < 45.0 or dist > 190.0: continue
		var v: Vector2 = b.vel.normalized()
		if v.dot(to / dist) < 0.94: continue
		if rng.randf() > D.DODGE_CHANCE[mini(fi, D.DODGE_CHANCE.size() - 1)] + (0.2 if e.elite else 0.0):
			e.dodge_cd = rng.randf_range(0.9, 1.5); return
		var side = Vector2(-v.y, v.x)
		if side.dot(to) < 0: side = -side   # away from the shot's line
		if World.move_box(room, e.pos, side * 34.0, e.r)[1]: side = -side   # a wall there: the other way
		e.dodge_v = side * D.DODGE[e.kind]; e.dodge_t = 0.18
		e.dodge_cd = rng.randf_range(1.2, 2.2) * (0.7 if e.elite else 1.0)
		sfx("whoosh")
		return

func _alive(e) -> bool:
	return not e.dead

## Ghost pepper: a charmed veggie chases the nearest other veggie and bites it instead of the chefs.
func _charmed(e: Enemy, dt: float) -> void:
	if rng.randf() < dt * 5: add_part({"pos": e.pos + Vector2(rng.randf_range(-8, 8), -e.r * 2.2), "vel": Vector2(0, -50), "type": "star", "size": 3.5, "life": 0.5, "col": Color("#e0a8ff")})
	var best = null
	var bd = INF
	for o in enemies:
		if o == e or o.dead or o.state == "spawn" or o.charm_t > 0: continue
		var dd = e.pos.distance_squared_to(o.pos)
		if dd < bd: bd = dd; best = o
	if best == null: return
	var dv: Vector2 = best.pos - e.pos
	var d = maxf(dv.length(), 1.0)
	e.look = dv / d
	if d > e.r + best.r + 2: move_e(e, e.look * maxf(e.speed, 60.0) * 1.3 * dt)
	e.cd -= dt
	if d < e.r + best.r + 8 and e.cd <= 0:
		e.cd = 0.5; e.hit_t = 0.12
		damage_enemy(best, 1.5 * (1 + 0.3 * fi), e.look, false, null)

func damage_enemy(e: Enemy, dmg: float, push: Vector2, crit: bool, owner = null, dot = false) -> void:
	if e.dead: return
	if e.shield > 0 and not dot:   # Shielded elite: its bubble soaks a whole hit
		e.shield -= 1; e.hit_t = 0.12; sfx("clang")
		add_part({"pos": e.pos + Vector2(0, -e.r), "type": "ring", "size": e.r * 3.0, "life": 0.2, "col": Color(D.ELITE_TRAITS.shield.col)})
		if e.shield == 0: float_text(e.pos + Vector2(0, -e.r * 2 - 30), "SHIELD BROKEN!", Color(D.ELITE_TRAITS.shield.col), 0.9, 17)
		return
	if owner != null and not dot and in_dark(owner, e.pos): dmg *= D.WEAPONS.lantern.dark.mul; crit = true   # Blackout Lantern
	if e.glaze_t > 0: dmg *= D.GLAZE_DMG
	if tex_team and e.burn_t > 0: dmg *= 1.25
	if e.shred_t > 0: dmg *= 1.0 + e.shred   # Cheese Grater
	if e.air_t > 0: dmg *= D.WEAPONS.flipper.flip.mul   # flipped by the Pancake Flipper
	if e.timer_t > 0: e.timer_dmg += dmg   # Kitchen Timer: it all rings again
	e.hp -= dmg
	if e.link_t > 0 and not _linking:   # Fondue Fountain: the cheese carries part of every hit to each linked veggie
		_linking = true
		for o in enemies:
			if o != e and not o.dead and o.link_t > 0: damage_enemy(o, dmg * D.WEAPONS.fondue.link.share, Vector2.ZERO, false, owner, true)
		_linking = false
	if e.flash < -0.2: e.flash = 0.04 if dot else 0.09   # flash counts down past 0: at most one flash every ~0.3 s
	if owner is Player and owner.wi < owner.weapons.size(): e.hit_w = owner.weapons[owner.wi]; e.hit_by = owner   # beams hit as dot too: their kills still count (Mirror Glaze Beam never woke)
	if not dot:
		e.hit_t = 0.12
		if push.length() > 0:
			e.cut = push
			var kb = 0.0 if e.kind == "cone" else (90.0 if (e.kind == "broccoli" or e.kind == "burger" or e.elite) else 170.0)
			e.kb += push.normalized() * kb
		sfx("hit"); juice(e.pos + Vector2(0, -e.r), Color(D.ENEMY[e.type].juice), 3, 0.6)
		var hp: Vector2 = e.pos + Vector2(0, -e.r) - (push.normalized() * e.r * 0.7 if push.length() > 0 else Vector2.ZERO)   # a white spark where the blow lands
		add_part({"pos": hp, "type": "star", "size": 7.0 if crit else 5.0, "life": 0.1, "col": Color.WHITE})
	if crit: float_text(e.pos + Vector2(rng.randf_range(-8, 8), -e.r * 2 - 12), "CRIT " + fmt(dmg), Color("#ffdf5a"), 0.7, 19)
	else:
		e.num_acc += dmg
		if t - e.num_t >= NUM_GAP and e.num_acc >= 0.5:
			float_text(e.pos + Vector2(rng.randf_range(-8, 8), -e.r * 2 - 10), fmt(e.num_acc), Color("#ffa04a") if dot else Color.WHITE, 0.5, 12.0 if dot else 14.0)
			e.num_acc = 0.0; e.num_t = t
	if e.hp <= 0: kill_enemy(e)

## A combo reaching a tier (or every 25 past the last) rains tips and energy at my chef's feet.
func _combo_payout() -> void:
	var hit = []
	for tier in D.COMBO_TIERS:
		if combo == tier[0]: hit = tier
	var top: Array = D.COMBO_TIERS[-1]
	if hit.is_empty() and combo > top[0] and (combo - top[0]) % 25 == 0: hit = top
	if hit.is_empty(): return
	drop_coins(me.pos + Vector2(0, -10), hit[3]); drop_energy(me.pos, hit[4])
	float_text(me.pos + Vector2(0, -124), "x%d %s" % [combo, hit[1]], Color(hit[2]), 1.4, 26)
	sfx("ready"); buzz_all(30)

func _combo_end() -> void:
	if combo >= D.COMBO_TIERS[0][0]: float_text(me.pos + Vector2(0, -100), "COMBO x%d" % combo, Color("#fff4e0"), 1.2, 20)
	combo = 0; combo_t = 0.0

## A damage number as the player sees it: x10 and whole (D.NUM_X), never 0.
func fmt(v: float) -> String:
	return str(maxi(1, roundi(v * D.NUM_X)))

## A weapon's damage a second as the stat screens show it (shots x count x damage, x10).
## The DMG a weapon's card shows ("-" where the shot itself does none: the Ramen Tornado, the Soda Geyser Mines).
func dmg_text(d: Dictionary) -> String:
	return "-" if d.dmg <= 0 else str(roundi(d.dmg * D.NUM_X)) + (" x%d" % d.count if d.count > 1 else "")

## The DPS a weapon's card shows, on one veggie: its own shots, or D.DPS where most of its damage comes from something else.
func dps(id: String) -> int:
	var d: Dictionary = D.WEAPONS[id]
	return D.DPS.get(id, roundi(d.dmg * d.count * d.rate * D.NUM_X))

## Story run: the chef's mission, counted by story_add; reaching the goal wins it (and ends the run).
func start_story(ch: String, lv: int) -> void:
	var s: Dictionary = D.STORIES[ch]
	story = {"ch": ch, "lv": lv, "key": s.key, "need": int(s.goal[lv]), "n": 0}
	toast_for(me, "MISSION: " + D.STORY_LV[lv].name.to_upper(), s.text % story.need, Color(D.CHARS[ch].col), 3.5)

func story_add(key: String) -> void:
	if story.is_empty() or story.key != key or story.n >= story.need or state != "play": return
	story.n += 1
	if story.n < story.need: return
	toast_for(me, "MISSION COMPLETE!", D.STORIES[story.ch].text % story.need, Color("#ffdf5a"), 2.0)
	victory(false)

## Missions that count a veggie chopped in some state, or by some shot.
func _story_kill(e: Enemy) -> void:
	if story.is_empty(): return
	var ok = {"rush": me.ult_t > 0 and me.ult_kind == "sugar", "glaze": e.glaze_t > 0, "burn": e.burn_t > 0, "frost": e.frost_t > 0,
		"bank": story_src == "bank", "pot": story_src == "meatball"}
	if ok.get(story.key, false): story_add(story.key)

## Chopped in two: the veggie's picture splits along the last blow (fx_view._half draws each "half" part) and the
## halves fly apart, tumble and fade. size = the veggie's index in D.ENEMY, p2 = (cut angle, side * draw scale).
func _halves(e: Enemy) -> void:
	if e.strung: return
	var d: Vector2 = e.cut.normalized() if e.cut.length() > 0.01 else Vector2.from_angle(rng.randf() * TAU)
	var k: float = e.r / e.base_r
	for s in [-1.0, 1.0]:
		add_part({"pos": e.pos, "vel": d.orthogonal() * s * rng.randf_range(110, 160) + d * 60, "vz": rng.randf_range(120, 200), "g": 900.0,
			"type": "half", "size": float(D.ENEMY.keys().find(e.type)), "life": 0.75, "drag": 2.2, "spin": s * rng.randf_range(4, 7), "rot": 0.0, "p2": Vector2(d.angle(), s * k)})

func kill_enemy(e: Enemy, quiet = false) -> void:
	if e.dead: return
	if e.etrait == "boom" and not quiet:   # Volatile elite: a red ring on the floor, then it blows (update_enemies)
		if e.state != "fuse": e.state = "fuse"; e.st = D.ELITE_BOOM.warn; e.hp = 0.0; sfx("hiss")
		if e.st > 0: return
	if room.challenge and room.challenge.state == "running": room.challenge.n += 1
	e.dead = true; stats.kills += 1; stats.by[e.type] = stats.by.get(e.type, 0) + 1
	if e.hit_w == "puppet" and e.hit_by is Player and not e.tame:
		e.strung = true; _puppet_join(e, e.hit_by)
	if e.hit_by is Player: _meme_kill(e, e.hit_by); feed_hook(e.hit_by, 99.0)
	var d: Dictionary = D.ENEMY[e.type]
	var c: Vector2 = e.pos + Vector2(0, -e.r)
	splat(e.pos + Vector2(0, -4), e.r * 1.2, Color(d.juice))
	juice(c, Color(d.juice), 14, 1.1); chunks(c, Color(d.body), 6); chunks(e.pos + Vector2(0, -e.r * 1.6), Color(d.bit), 3, 0.8)
	glow_burst(c)
	_halves(e)
	for i in 5: puff(c, Color.WHITE, 0.8)
	add_part({"pos": c, "type": "ring", "size": e.r * 3, "life": 0.3, "col": Color.WHITE})
	flash_light(c, Color(d.juice).lightened(0.3), 0.9, 1.0)
	if e.hit_by is Player and e.hit_by.skin != "": skin_burst(e.hit_by.skin, c, 6, 170.0)
	if quiet: return
	if e.spore_t > 0: _spore_burst(e)
	if e.rizz_t > 0: e.rizz_t = 0.0; _rizz_pop(e)   # chopped while it was the crush: the heartbreak goes off now
	if e.timer_t > 0:   # Kitchen Timer: chopped before it rang, it goes off early in a small blast
		var td: float = e.timer_dmg * D.WEAPONS.timer.timer.die
		e.timer_t = 0.0
		if td > 0: explode_at(c, D.WEAPONS.timer.timer.r, td, Color("#ff6a5e"), e.timer_owner, 0.0, false)
	_story_kill(e)
	var ing: String = D.INGREDIENT_OF.get(e.type, "")
	if ing != "" and opened >= D.OPEN_AT.cook and (e.elite or rng.randf() < D.INGREDIENT_DROP):
		drop_ingredients(e.pos, ing, 2 if e.elite else 1)
	combo += 1; combo_t = D.COMBO_TIME + perk("combo"); stats.combo = maxi(int(stats.get("combo", 0)), combo)
	_combo_payout()
	match e.kind:
		"egg": EnemyAI.egg_boom(self, e)
		"puffer": EnemyAI.puffer_burst(self, e)
		"pea":
			for i in 3:
				var a = i / 3.0 * TAU + rng.randf() * 0.3
				var m = spawn_enemy("peaMini", e.pos + Vector2(cos(a) * 14, sin(a) * 10))
				m.state = "idle"; m.pop_t = 0.3; m.kb = Vector2(cos(a) * 220, sin(a) * 160)
		"bubbly":
			for i in 12: add_part({"pos": e.pos + Vector2(rng.randf_range(-10, 10), -e.r * 2), "vel": Vector2(rng.randf_range(-120, 120), rng.randf_range(-220, -40)), "type": "dot", "size": rng.randf_range(2, 4), "life": rng.randf_range(0.4, 0.8), "col": Color("#e8fbff"), "drag": 1.0})
			sfx("cork")
		"mouse": sfx("squeak")
		"wheel":   # Le Grand Fromage's decoy: it bursts into crumbs
			for i in 10: eshoot(e.pos + Vector2(0, -e.r), i * TAU / 10 + rng.randf() * 0.3, 160, "crumb")
			float_text(e.pos + Vector2(0, -e.r * 2.2), "FAKE!", Color("#ffcf5a"), 0.9, 22); sfx("pop")
		"mimic":   # its belly was full of loot
			room.pickups.append(_pickup("weapon", roll_weapon(2, 0.3 + _luck()), e.pos, 260.0, Vector2.ZERO, 30.0))
			drop_coins(e.pos, 3); drop_energy(e.pos, 3)
			float_text(e.pos + Vector2(0, -70), "TREASURE!", Color("#ffdf5a"), 1.3, 22)
	if e.elite:
		if rng.randf() < D.COIN_ELITE * (1 + perk("hunter")): drop_coins(e.pos, 1)
		drop_power(e.pos, 1.0 if perk("hunter") > 0 else 0.35); drop_energy(e.pos, 3)
		float_text(e.pos + Vector2(0, -e.r * 2.6), "ELITE DOWN!", Color("#ffdf5a"), 1.1, 20)
	sfx("splat"); add_shake(2)
	if e.elite: float_text(e.pos + Vector2(0, -e.r * 2 - 14), D.QUIPS_KILL.pick_random(), Color("#ffdf5a"), 0.7, 18)   # only elites earn a quip
	if rng.randf() < D.COIN_KILL: drop_coins(e.pos, 1)
	if rng.randf() < 0.6: drop_energy(e.pos, 1)
	drop_power(e.pos, D.POWER_KILL * (1.5 if e.type == "broccoli" else 1.0))
	if rng.randf() < D.HEART_DROP_KILL * (1 + perk("garden")): room.pickups.append(_pickup("heart", "", e.pos, 220.0, Vector2.ZERO, 0.0))

# ================================================================ co-op: host side
var _net_fx: Array = []
var _net_sfx: Array = []
var _net_shake = 0.0
var _snap_t = 0.0
var _snap_n = 0

func host_tick(dt: float) -> void:
	_snap_t -= dt
	if _snap_t > 0: return
	_snap_t = 0.05
	Lan.send(["s", _snapshot()], false)

func _shop_sold() -> Array:
	var out = []
	if room.shop:
		for it in room.shop: out.append(it.sold)
	return out

func _snapshot() -> Array:
	_snap_n += 1
	var pl = []
	for p in players:
		pl.append([p.pid, p.ch, p.pos, p.vel, p.hp, p.max_hp, p.aim, p.facing, p.moving, p.walk_t, p.dash_t, p.iframes, p.recoil, p.muzzle_t, p.dead, p.ko_t, p.revive_t,
			p.weapons, p.wi, p.dash_cd, p.dash_cd_max, p.act, p.pw, p.shield_hits, p.belt, p.ult, p.ult_t, p.ult_dur, p.ult_kind, p.ult_seq != null, p.buffs, p.beam_t, p.beam_len, p.charge, p.energy, p.max_energy, p.wlv, p.speed, p.warp, p.enter_t, p.enter_dir, p.spin, p.heat, p.jam_t, p.marks, p.held_shots, p.ammo, p.reload_t, p.dough, _q(p.wind), p.juice, p.evo, p.evolved, p.fin_spent, p.stars, p.mods])
	var en = []
	for e in enemies: en.append([e.uid, e.type, e.pos, _q(e.r), e.state, _q(e.st), _q(e.flash), e.look, e.elite, _q(e.hit_t), _q(e.pop_t), _q(e.dir), _q(e.aim_a), e.burn_t > 0, e.slow_t > 0, e.stun_t > 0, e.charm_t > 0, _q(e.gum_t), snappedf(e.heat, 1), e.glaze_t > 0, e.frost_t > 0, e.jelly, e.salt, e.spore_t > 0,
		_q(e.air_t), roundi(e.shred / D.WEAPONS.grater.shred.step) if e.shred_t > 0 else 0, _q(e.timer_t), e.fear_t > 0, e.etrait, e.shield, e.rage])
	var pb = []
	for b in pbul: pb.append([b.pos, b.vel, b.key, b.kind, b.rot, b.life, b.col.to_html(), b.r, b.age, pbul.find(b.mate) if b.cut != null and b.mate != null else -1])
	var eb = []
	for b in ebul: eb.append([b.pos, b.vel, b.kind, b.rot, b.spin, b.col.to_html()])
	var bo = null
	if boss:
		bo = [boss.kind, boss.pos, boss.z, boss.r, boss.hp, boss.max_hp, boss.state, boss.atk, boss.sub, boss.phase2, boss.flash, boss.land_t, boss.roar_t, boss.dead, boss.dying, boss.name, boss.title, boss.color,
			boss.tx, boss.ty, boss.at, boss.resist_t, boss.aim_a, boss.roll_spin, boss.burn_t > 0, boss.glaze_t > 0, boss.get("chill_t", 0.0) > 0,
			boss.leaves, boss.bare_t, boss.tile_pat, boss.tile_t]
	var pk = []
	for k in room.pickups: pk.append([k.uid, k.type, k.id, k.pos, k.z, k.t, k.seed])
	var rm = [room.locked, room.lock_t, room.chest, room.hatch, room.props, room.cloche, room.vendor, _shop_sold(), room.altar, null, room.challenge, room.stove]   # 9 was the slot machine: kept empty so old guests still line up
	var flags = ""
	for r in rooms: flags += str(int(r.seen) | (int(r.visited) << 1) | (int(r.cleared) << 2))
	var tu = []
	for tt in turrets: tu.append([tt.pos, tt.t, tt.max, tt.recoil, tt.get("kind", ""), tt.get("skin", ""), tt.get("look", "")])
	var mo = []
	for m in mortars: mo.append([m.s, m.e, m.t, m.dur, m.col.to_html()])
	var hz = []
	for h in hazards: hz.append([h.pos, h.r, h.life, h.max, "ink" if h.get("ink", false) else ("gold" if h.get("gold", false) else "")])
	var ic = []
	for c in icicles: ic.append([c.pos, c.t, c.dur, c.big])
	var ve = []
	for v in vents: ve.append([v.pos, v.t, v.warn])
	var st = []
	for k in strikes: st.append([k.pos, k.t, k.dur, k.r])
	var pe = []
	for k in pets: pe.append([k.pid, k.kind, k.pos, k.face, k.state, k.act])
	var s = [_snap_n, state, room.idx, pl, en, pb, eb, bo, pk, rm, flags, stats.coins, banner, cine, (trans.t if trans != null else -1.0), white_flash,
		_net_fx, _net_sfx, _net_shake, tu, mo, hz, ic, ve, abs_floor(), stats if _snap_n % 5 == 0 else null, st, pe, [combo, combo_t]]   # stats 4x a second is plenty
	_net_fx = []; _net_sfx = []; _net_shake = 0.0
	return s

func _send_floor() -> void:
	var rs = []
	for r in rooms:
		var doors = {}
		for k in r.doors: doors[k] = r.doors[k].idx
		rs.append([r.gx, r.gy, r.type, doors, r.secret, r.tiles])
	Lan.send(["floor", fi, rs, floor_n, area()])

func _send_room() -> void:
	Lan.send(["room", [room.idx, room.tiles, room.props, room.decals, room.type, room.vendor, room.shop]])

func host_input(pid: int, m: Array) -> void:
	# m = ["in", move, aim, auto, fire, pos, vel, warp]: the guest's phone moves its own chef and says where it is
	for p in players:
		if p.pid != pid: continue
		p.inp.move = m[1]; p.inp.aim = m[2]; p.inp.auto = m[3]; p.inp.fire = m[4]
		if m.size() < 8 or int(m[7]) != p.warp or p.dead or p.ult_seq != null or state != "play" or cine != null or trans != null: continue
		var np: Vector2 = m[5]
		if np.distance_to(p.pos) > 320 or not World.box_free(room, np, p.r, D.FOOT_RY):
			p.warp += 1; p.remote_t = 0.0   # out of step (a wall moved, a lost burst of packets): the guest takes the host's spot
			continue
		p.pos = np; p.vel = m[6]; p.remote_t = 0.3

func host_action(pid: int, a: String) -> void:
	for p in players:
		if p.pid != pid: continue
		if a == "dash": p.inp.dash = true
		elif a == "swap": p.inp.swap = true
		elif a == "use": p.inp.use = true
		elif a == "ult": p.inp.ult = true
		elif a == "fin": p.inp.fin = true
		elif a.begins_with("wi"): p.inp.wi = int(a.substr(2))
		elif a.begins_with("item"): p.inp.item = int(a.substr(4))

# ================================================================ co-op: guest side
var _last_snap = 0
var got_snap = false
var _last_room = -1

func guest_floor(m: Array) -> void:
	fi = m[1]; floor_n = m[3] if m.size() > 3 else 0
	if m.size() > 4: areas[fi] = int(m[4])
	theme = D.THEMES[area()]
	rooms = []
	for i in m[2].size():
		var r = World.Room.new(); r.idx = i
		r.gx = m[2][i][0]; r.gy = m[2][i][1]; r.type = m[2][i][2]; r.secret = m[2][i][4] if m[2][i].size() > 4 else ""
		var tiles = PackedByteArray(); tiles.resize(D.RW * D.RH); r.tiles = m[2][i][5] if m[2][i].size() > 5 else tiles
		rooms.append(r)
	for i in m[2].size():
		for k in m[2][i][3]: rooms[i].doors[k] = rooms[m[2][i][3][k]]
	room = rooms[0]
	_last_room = -1
	Snd.play(theme.song)

func guest_room(m: Array) -> void:
	var d: Array = m[1]
	if rooms.is_empty() or d[0] >= rooms.size(): return
	var r: World.Room = rooms[d[0]]
	r.tiles = d[1]; r.props = d[2]; r.decals = d[3]; r.type = d[4]; r.vendor = d[5]; r.shop = d[6]
	var old = room
	room = r
	if _last_room != r.idx: _guest_moved(old, true)
	_find_grates(r)
	enemies.clear(); pbul.clear(); ebul.clear()
	_build_occluders(); room_view.queue_redraw()

func apply_snapshot(s: Array) -> void:
	if s[0] <= _last_snap or room == null: return
	if s[24] != abs_floor(): return   # still waiting for the new floor's layout
	_last_snap = s[0]; got_snap = true
	state = s[1]
	if s[25] != null: stats = s[25]
	var pl: Array = s[3]
	while players.size() < pl.size(): players.append(Player.new())
	for i in pl.size():
		var a: Array = pl[i]
		var p: Player = players[i]
		p.pid = a[0]; p.ch = a[1]
		var np: Vector2 = a[2]
		var mine = p.pid == Lan.my_pid() and a.size() > 40
		var warped = mine and int(a[38]) != p.warp
		if warped:   # the host placed my chef (new room, pulled in, out of step): take its spot and its walk-in
			p.pos = np; p.warp = a[38]; p.enter_t = a[39]; p.enter_dir = a[40]
		var local = mine and not warped and not a[14] and not a[29]   # my own chef keeps moving on this phone
		if not local:
			if p.pos == Vector2.ZERO or p.pos.distance_to(np) > 160: p.pos = np
			p.vel = a[3]; p.aim = a[6]; p.facing = a[7]; p.moving = a[8]; p.walk_t = a[9]; p.dash_t = a[10]; p.dash_cd = a[19]
		p.target = np
		p.hp = a[4]; p.max_hp = a[5]
		p.iframes = a[11]; p.recoil = a[12]; p.muzzle_t = a[13]; p.dead = a[14]; p.ko_t = a[15]; p.revive_t = a[16]
		p.weapons = a[17]; p.wi = a[18]; p.dash_cd_max = a[20]; p.act = a[21]; p.pw = a[22]; p.shield_hits = a[23]; p.belt = a[24]
		p.ult = a[25]; p.ult_t = a[26]; p.ult_dur = a[27]; p.ult_kind = a[28]; p.ult_seq = {} if a[29] else null; p.buffs = a[30]
		if p.pid == Lan.my_pid():   # the guest's own codex: a weapon it hasn't met yet just showed up in its hands
			for k in p.weapons:
				if arena.is_empty() and not Meta.codex.has(k) and Meta.discover(k): float_text(p.pos + Vector2(0, -108), "NEW IN CODEX!  +%d ★" % Meta.CODEX_STARS, Color("#ffc23d"), 1.6, 18)
		p.beam_t = a[31]; p.beam_len = a[32]; p.charge = a[33]; p.energy = a[34]; p.max_energy = a[35]; p.wlv = a[36]
		if a.size() > 40: p.speed = a[37]
		if a.size() > 43: p.spin = a[41]; p.heat = a[42]; p.jam_t = a[43]
		if a.size() > 44: p.marks = a[44]
		if a.size() > 47: p.held_shots = a[45]; p.ammo = a[46]; p.reload_t = a[47]
		if a.size() > 48: p.dough = a[48]
		if a.size() > 50: p.wind = a[49]; p.juice = a[50]
		if a.size() > 54:   # mythic evolution: the guest keeps its own evolved mythics (Codex, mastery)
			if p.pid == Lan.my_pid():
				for k in a[52]:
					if not Meta.evolved.has(k): Meta.evolved[k] = true; Meta.save()
			p.evo = a[51]; p.evolved = a[52]; p.fin_spent = a[53]; p.stars = a[54]
		if a.size() > 55: p.mods = a[55]
		if p.pid == Lan.my_pid(): me = p
	var by_id = {}
	for e in enemies: by_id[e.uid] = e
	var en = []
	for a in s[4]:
		var e: Enemy = by_id.get(a[0])
		if e == null:
			e = Enemy.new(); e.uid = a[0]; e.pos = a[2]; e.t = rng.randf() * 10
		e.type = a[1]; e.target = a[2]; e.r = a[3]; e.base_r = D.ENEMY[e.type].r; e.state = a[4]; e.st = a[5]; e.flash = a[6]; e.look = a[7]; e.elite = a[8]
		e.hit_t = a[9]; e.pop_t = a[10]; e.dir = a[11]; e.aim_a = a[12]; e.burn_t = 1.0 if a[13] else 0.0; e.slow_t = 1.0 if a[14] else 0.0
		e.stun_t = 1.0 if a[15] else 0.0; e.charm_t = 1.0 if a[16] else 0.0; e.gum_t = a[17]; e.heat = a[18]; e.glaze_t = 1.0 if a.size() > 19 and a[19] else 0.0; e.frost_t = 1.0 if a.size() > 20 and a[20] else 0.0
		e.jelly = a[21] if a.size() > 21 else 0
		e.salt = a[22] if a.size() > 22 else 0; e.spore_t = 1.0 if a.size() > 23 and a[23] else 0.0
		if a.size() > 26: e.air_t = a[24]; e.shred = a[25] * D.WEAPONS.grater.shred.step; e.shred_t = 1.0 if a[25] > 0 else 0.0; e.timer_t = a[26]
		if a.size() > 27: e.fear_t = 1.0 if a[27] else 0.0
		if a.size() > 30: e.etrait = a[28]; e.shield = a[29]; e.rage = a[30]
		if e.pos.distance_to(e.target) > 140: e.pos = e.target
		en.append(e)
	enemies = en
	pbul = []
	for a in s[5]:
		var b = Bullet.new()
		b.pos = a[0]; b.vel = a[1]; b.key = a[2]; b.kind = a[3]; b.rot = a[4]; b.life = a[5]; b.col = Color(a[6]); b.r = a[7]; b.r0 = a[7]; b.age = a[8]
		pbul.append(b)
	for i in s[5].size():   # String Cheese Bolas: tie the balls back together, for the string
		var mi: int = s[5][i][9] if s[5][i].size() > 9 else -1
		if mi >= 0 and mi < pbul.size(): pbul[i].mate = pbul[mi]; pbul[i].cut = {}
	ebul = []
	for a in s[6]:
		var b = Bullet.new()
		b.pos = a[0]; b.vel = a[1]; b.kind = a[2]; b.rot = a[3]; b.spin = a[4]; b.col = Color(a[5])
		ebul.append(b)
	if s[7] == null: boss = null
	else:
		var a: Array = s[7]
		if boss == null: boss = {"pos": a[1], "target": a[1], "t": 0.0, "bar_k": 1.0}
		boss.kind = a[0]; boss.target = a[1]; boss.z = a[2]; boss.r = a[3]; boss.hp = a[4]; boss.max_hp = a[5]; boss.state = a[6]; boss.atk = a[7]; boss.sub = a[8]
		boss.phase2 = a[9]; boss.flash = a[10]; boss.land_t = a[11]; boss.roar_t = a[12]; boss.dead = a[13]; boss.dying = a[14]; boss.name = a[15]; boss.title = a[16]; boss.color = a[17]
		boss.tx = a[18]; boss.ty = a[19]; boss.at = a[20]; boss.resist_t = a[21]; boss.aim_a = a[22]; boss.roll_spin = a[23]; boss.burn_t = 1.0 if a[24] else 0.0; boss.glaze_t = 1.0 if a.size() > 25 and a[25] else 0.0; boss.chill_t = 1.0 if a.size() > 26 and a[26] else 0.0
		if a.size() > 28: boss.leaves = a[27]; boss.bare_t = a[28]
		if a.size() > 30: boss.tile_pat = a[29]; boss.tile_t = a[30]
	var pk = []
	for a in s[8]: pk.append({"uid": a[0], "type": a[1], "id": a[2], "pos": a[3], "z": a[4], "t": a[5], "seed": a[6], "vel": Vector2.ZERO, "vz": 0.0})
	room.pickups = pk
	var rm: Array = s[9]
	room.locked = rm[0]; room.lock_t = rm[1]; room.chest = rm[2]; room.hatch = rm[3]; room.cloche = rm[5]; room.vendor = rm[6]
	if rm.size() > 11: room.stove = rm[11]
	room.altar = rm[8]
	if rm.size() > 10: room.challenge = rm[10]
	if room.shop:
		for i in mini(room.shop.size(), rm[7].size()): room.shop[i].sold = rm[7][i]
	if room.props.size() != rm[4].size():
		room.props = rm[4]
		for pr in room.props: room.tiles[pr.ty * D.RW + pr.tx] = D.T_PROP
		_sync_prop_tiles()
		_build_occluders(); room_view.queue_redraw()
	else: room.props = rm[4]
	var flags: String = s[10]
	for i in mini(flags.length(), rooms.size()):
		var v = int(flags[i])
		rooms[i].seen = v & 1 != 0; rooms[i].visited = v & 2 != 0; rooms[i].cleared = v & 4 != 0
	banner = s[12]; cine = s[13]
	var tr: float = s[14]
	trans = {"t": tr, "dur": 0.4, "did": true} if tr >= 0 else null
	white_flash = maxf(white_flash, s[15])
	for f in s[16]:
		match f[0]:
			0: parts.append({"pos": f[2], "vel": f[3], "z": f[4], "vz": f[5], "g": f[6], "life": f[7], "max": f[7], "size": f[8], "col": Color(f[9]), "type": f[1], "drag": f[10], "spin": f[11], "p2": f[12], "rot": f[13]})
			1: texts.append({"pos": f[1], "txt": f[2], "col": Color(f[3]), "life": f[4], "max": f[4], "size": f[5], "vy": -50.0})
			2:
				room.decals.append({"x": f[1].x, "y": f[1].y, "r": f[2], "col": Color(f[3]), "seed": f[4]}); room_view.queue_redraw()
	for n in s[17]: Snd.sfx(n)
	if s[18] > 0: shake = maxf(shake, s[18])
	turrets = []
	for a in s[19]: turrets.append({"pos": a[0], "t": a[1], "max": a[2], "recoil": a[3], "kind": a[4], "skin": a[5], "look": a[6] if a.size() > 6 else ""})
	strikes = []
	for a in s[26]: strikes.append({"pos": a[0], "t": a[1], "dur": a[2], "r": a[3]})
	combo = s[28][0]; combo_t = s[28][1]
	pets = []
	for a in s[27]: pets.append({"pid": a[0], "kind": a[1], "pos": a[2], "face": a[3], "state": a[4], "act": a[5]})
	mortars = []
	for a in s[20]: mortars.append({"s": a[0], "e": a[1], "t": a[2], "dur": a[3], "col": Color(a[4])})
	hazards = []
	for a in s[21]: hazards.append({"pos": a[0], "r": a[1], "life": a[2], "max": a[3], "ink": a.size() > 4 and a[4] == "ink", "gold": a.size() > 4 and a[4] == "gold"})
	icicles = []
	for a in s[22]: icicles.append({"pos": a[0], "t": a[1], "dur": a[2], "big": a[3]})
	vents = []
	for a in s[23]: vents.append({"pos": a[0], "t": a[1], "warn": a[2]})
	if room.idx != s[2] and s[2] < rooms.size():
		var old = room
		room = rooms[s[2]]
		_guest_moved(old, false)   # this snapshot's warp already put my chef in the new room
	if _last_room != room.idx: _guest_moved(null, false)

## Guest: the room changed. Down a corridor everything slides one room over (the host's warp then places my chef
## exactly); any other change is a cut.
func _guest_moved(old, move_me: bool) -> void:
	_last_room = room.idx
	var shift = Vector2.ZERO
	if old:
		for d in old.doors:
			if old.doors[d] == room: shift = Vector2(World.DIRS[d]) * World.stride()
	if shift == Vector2.ZERO or me == null:
		snap_camera(); return
	if move_me: me.pos -= shift; me.target -= shift
	cam.position -= shift
	for pt in parts: pt.pos -= shift
	for tx in texts: tx.pos -= shift

## A broken crate turns back into floor on the guest's map too.
func _sync_prop_tiles() -> void:
	var live = {}
	for pr in room.props: live[pr.ty * D.RW + pr.tx] = true
	for i in room.tiles.size():
		if room.tiles[i] == D.T_PROP and not live.has(i): room.tiles[i] = D.T_FLOOR

## Guest: this phone moves its own chef unless the host is placing it (down, mid-ult, a cutscene, a room change).
func _steer_mine() -> bool:
	return got_snap and room != null and state == "play" and cine == null and trans == null and not me.dead and me.ult_seq == null

func guest_step(dt: float) -> void:
	t += dt
	var k = 1 - exp(-dt * 16)
	for p in players:
		if p == me and _steer_mine():
			_steer(p, dt)
		else:
			if p == me: p.inp.dash = false
			if p.moving and not p.dead: p.target += p.vel * dt
			p.pos = p.pos.lerp(p.target, k)
			if p.moving: p.walk_t += dt
		p.muzzle_t -= dt; p.blink_t -= dt
		if p.blink_t < -0.12: p.blink_t = rng.randf_range(2, 4.5)
		_replay_tick(p)
	for e in enemies:
		e.t += dt; e.pos = e.pos.lerp(e.target, k)
	if boss:
		boss.t += dt; boss.pos = boss.pos.lerp(boss.target, k)
	for b in pbul:
		b.pos += b.vel * dt; b.rot += dt * (14.0 if b.kind == "wheel" else 10.0); b.life -= dt; b.age += dt
	for b in ebul:
		b.pos += b.vel * dt; b.rot += dt * b.spin
	if room:
		for kk in room.pickups: kk.t += dt
		if room.locked: room.lock_t += dt
		if room.chest: room.chest.t += dt
		if room.cloche: room.cloche.t += dt
		if room.hatch: room.hatch.t += dt
	for m in mortars: m.t = minf(m.dur, m.t + dt)
	for c in icicles: c.t += dt
	if banner: banner.t += dt
	if cine: cine.t += dt
	if me: _fx_step(dt)

# ================================================================ attachments (D.MODS)
var mod_queue = []   # [pid, weapon key]: levels waiting for their chef to pick an attachment
var mod_for = []     # the [pid, weapon key] being picked for now (state "mod")
var mod_opts = []    # the three on offer
const NO_SHOTS = ["strike", "beam", "whip", "guard", "katana", "swing", "slam", "rush", "flail", "drone", "turret", "cooker", "decoy", "vac", "brush", "chaos"]

func has_mod(p, wk: String, id: String) -> bool:
	return p is Player and p.mods.has(wk) and p.mods[wk].has(id)

## A weapon that fires plain shots (the projectile loop in fire_weapon): the "shots" attachments work on it.
func shoots(wk: String) -> bool:
	var w: Dictionary = D.WEAPONS[wk]
	return NO_SHOTS.all(func(k): return not w.has(k))

## Damage and fire-rate multipliers from a weapon's level: its attachments, and the old flat bonus for a level with none.
func lv_dmg(p, wk: String) -> float:
	var bare: int = maxi(0, int(p.wlv.get(wk, 0)) - p.mods.get(wk, []).size())
	return (1.0 + D.LV_DMG * bare) * (1.0 + D.MODS.whetstone.v if has_mod(p, wk, "whetstone") else 1.0) * (1.0 + pair_v(p, wk, "dmg"))

func lv_rate(p, wk: String) -> float:
	var bare: int = maxi(0, int(p.wlv.get(wk, 0)) - p.mods.get(wk, []).size())
	return (1.0 + D.LV_RATE * bare) * (1.0 + D.MODS.gears.v if has_mod(p, wk, "gears") else 1.0) * (1.0 + pair_v(p, wk, "rate"))

## Weapon pairings (D.PAIRS) chef p holds now, worked out again when its weapons or attachments change; a new one is announced.
func pairs(p) -> Array:
	if not p is Player: return []
	var key = str(p.weapons) + str(p.mods)
	if p.pair_key == key: return p.pairs
	var had: Array = p.pairs.map(func(x): return x[0])
	p.pair_key = key
	p.pairs = D.pairs_for(p.weapons, p.weapons.map(func(wk): return D.pair_tags(wk, p.mods.get(wk, []))))
	for x in p.pairs:
		if had.has(x[0]) or p.pos == Vector2.ZERO: continue
		var pr: Dictionary = D.PAIRS[x[0]]
		sfx("powerup"); buzz_for(p, 30)
		float_text(p.pos + Vector2(0, -110), pr.name.to_upper() + " PAIRING!", Color(pr.col), 1.8, 22)
		float_text(p.pos + Vector2(0, -84), pr.desc, Color(pr.col).lightened(0.3), 1.8, 14)
		add_part({"pos": p.pos, "type": "wave", "size": 140.0, "life": 0.5, "col": Color(pr.col)})
	return p.pairs

## What weapon wk gets from the pairings it's in: the sum of their fx[k].
func pair_v(p, wk: String, k: String) -> float:
	var v = 0.0
	for x in pairs(p):
		if x[1] == wk or x[2] == wk: v += float(D.PAIRS[x[0]].fx.get(k, 0.0))
	return v

## The level a weapon will have once the picks waiting for it are made.
func pending_lv(p, wk: String) -> int:
	return int(p.wlv.get(wk, 0)) + mod_queue.filter(func(q): return q[0] == p.pid and q[1] == wk).size()

## A level for weapon wk: an attachment to pick next frame. False if it's already at the top.
func queue_mod(p, wk: String) -> bool:
	if pending_lv(p, wk) >= D.WEAPON_MAX_LV: return false
	mod_queue.append([p.pid, wk])
	return true

func _mod_player(pid: int):
	for x in players:
		if x.pid == pid: return x
	return null

## Three attachments that fit the weapon and aren't on it yet.
func roll_mods(p, wk: String) -> Array:
	var on: Array = p.mods.get(wk, [])
	var pool = D.MODS.keys().filter(func(id): return not on.has(id) and (shoots(wk) or not D.MODS[id].get("shots", false)) and (id != "eco" or D.shot_cost(wk) > 0))
	var out = []
	while out.size() < 3 and pool.size() > 0: out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out

func _offer_mod() -> void:
	var q: Array = mod_queue.pop_front()
	var p = _mod_player(q[0])
	if p == null or not p.weapons.has(q[1]) or int(p.wlv.get(q[1], 0)) >= D.WEAPON_MAX_LV: return   # dropped before its turn
	mod_opts = roll_mods(p, q[1])
	if mod_opts.is_empty():
		p.wlv[q[1]] = int(p.wlv.get(q[1], 0)) + 1; return   # nothing left that fits: a plain level, as before
	mod_for = q; state = "mod"
	for x in players: x.inp.fire = false
	mods_offered.emit(q[0], q[1], mod_opts)

func choose_mod(id: String) -> void:
	if state != "mod" or not mod_opts.has(id): return
	state = "play"
	var p = _mod_player(mod_for[0])
	if p == null: return
	var wk: String = mod_for[1]
	if not p.mods.has(wk): p.mods[wk] = []
	p.mods[wk].append(id); p.wlv[wk] = int(p.wlv.get(wk, 0)) + 1
	if p.wlv[wk] >= D.WEAPON_MAX_LV: stats.maxed = 1
	var col = Color(D.MODS[id].col)
	sfx("powerup"); buzz_for(p, 40)
	float_text(p.pos + Vector2(0, -88), D.MODS[id].name.to_upper() + "!", col, 1.6, 22)
	add_part({"pos": p.pos, "type": "wave", "size": 120.0, "life": 0.45, "col": col})

## Test helper: every waiting pick made, the first option each time.
func auto_mods() -> void:
	while mod_queue.size() or state == "mod":
		if state != "mod": _offer_mod()
		if state == "mod": choose_mod(mod_opts[0])

## A shot from a weapon in a pairing: what the pairing adds to it.
func _pair_shot(p, wk: String, b) -> void:
	var add = {}
	var crit = 0.0
	for x in pairs(p):
		if x[1] != wk and x[2] != wk: continue
		var fx: Dictionary = D.PAIRS[x[0]].fx
		b.pierce += int(fx.get("pierce", 0)); b.bounce += int(fx.get("bounce", 0)); crit += float(fx.get("crit", 0.0))
		if fx.has("burn") and not b.w.has("burn"): add.burn = {"t": 2.5, "dps": fx.burn}
		if fx.has("slow") and not b.w.has("slow"): add.slow = fx.slow
		if fx.has("clip"): add.clip = fx.clip
	if crit > 0: add.crit = b.w.get("crit", 0.0) + crit
	if not add.is_empty(): b.w = b.w.merged(add, true)

## A shot from a weapon with attachments: what they add to it.
func _mod_shot(p, wk: String, b) -> void:
	var add = {}
	for id in p.mods[wk]:
		var v = D.MODS[id].v
		match id:
			"skewer": b.pierce += v
			"rubber": b.bounce += v
			"barrel": b.life *= 1.0 + v
			"hot": add.burn = {"t": 2.5, "dps": v}
			"frost": add.slow = v
			"lucky": add.crit = b.w.get("crit", 0.0) + v
			"clip": add.clip = v
	if not add.is_empty(): b.w = b.w.merged(add, true)
