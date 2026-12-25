class_name D
extends RefCounted
## Game tables, ported from the web version (src/game.js and src/world.js).

const TILE = 48.0
const RW = 19
const RH = 13
const CX = 9
const CY = 6
const T_FLOOR = 0
const T_WALL = 1
const T_COUNTER = 2
const T_PROP = 3
const T_DOOR = 4
const T_BLOCK = 5

const RARITY = [
	{"name": "Common", "col": Color("#c9c2cc"), "price": 12},
	{"name": "Uncommon", "col": Color("#6fdc6a"), "price": 25},
	{"name": "Rare", "col": Color("#4fb3ff"), "price": 40},
	{"name": "Epic", "col": Color("#c06bff"), "price": 62},
	{"name": "Legendary", "col": Color("#ffb52e"), "price": 95},
	{"name": "Mythic", "col": Color("#ff3045"), "price": 150},   # only from boss and golden chests, or the workbench
	{"name": "Cursed", "col": Color("#ff36c8"), "price": 0},   # only from the Altar of the Damned and the Cursed Chest; never sold, never built
]
const CURSED = 6   # the Cursed rarity: you pay for its power, and it never lets go of you (user)
const CURSED_CURSE = 0.3   # the Cursed Chest's odds of a cursed weapon beside its prize
const SPRINKLES = ["#ef4b3f", "#ffc23d", "#7fd0ff", "#8fdcc8", "#ff8ad8", "#b48cff"]

const WEAPONS = {
	# Common
	"ketchup": {"name": "Ketchup Blaster", "tier": 0, "rate": 7.0, "dmg": 1.0, "speed": 560.0, "spread": 0.07, "count": 1, "life": 0.9, "kind": "blob", "col": "#e8392f", "r": 6.0, "sfx": "squirt", "kick": 3.0, "trait": "Fast, steady squirts.", "chip": "RAPID FIRE"},
	"mustard": {"name": "Mustard Squirter", "tier": 0, "rate": 4.0, "dmg": 1.8, "speed": 520.0, "spread": 0.05, "count": 1, "life": 0.9, "kind": "blob", "col": "#ffcf2e", "r": 7.5, "sfx": "squirt", "kick": 4.0, "trait": "Slower, but every blob hits harder.", "chip": "HEAVY BLOBS"},
	"fork": {"name": "Fork Flinger", "tier": 0, "rate": 2.6, "dmg": 1.7, "speed": 640.0, "spread": 0.03, "count": 3, "fan": 0.24, "life": 0.85, "kind": "fork", "col": "#dfe5ec", "r": 6.0, "sfx": "tink", "kick": 5.0, "trait": "Three forks in a fan.", "chip": "3 FORKS"},
	"pepper": {"name": "Pepper Mill Shotgun", "tier": 0, "rate": 1.5, "dmg": 1.0, "speed": 660.0, "spread": 0.06, "count": 7, "fan": 0.6, "life": 0.34, "kind": "pellet", "col": "#3a2a2a", "r": 4.0, "sfx": "crack", "kick": 9.0, "shake": 3.0, "trait": "A spice blast. Best up close.", "chip": "SHOTGUN"},
	"cream": {"name": "Cream Piper", "tier": 0, "rate": 8.0, "dmg": 0.8, "speed": 560.0, "spread": 0.1, "count": 1, "life": 0.85, "kind": "blob", "col": "#fff3e6", "r": 6.0, "sfx": "squirt", "kick": 2.0, "trait": "Fast puffs of whipped cream.", "chip": "QUICK PUFFS"},
	"cleaver": {"name": "Cleaver Toss", "tier": 0, "rate": 1.8, "dmg": 2.6, "speed": 520.0, "spread": 0.03, "count": 1, "life": 0.8, "kind": "cleaver", "col": "#cfd8e3", "r": 10.0, "pierce": 1, "sfx": "whir", "kick": 6.0, "trait": "Heavy spinning cleavers.", "chip": "PIERCES 1"},
	# Uncommon
	"cheese": {"name": "Cheese Wheel", "tier": 1, "rate": 1.15, "dmg": 3.5, "speed": 400.0, "spread": 0.0, "count": 1, "life": 2.4, "kind": "wheel", "skin": "cheese", "col": "#ffd23d", "r": 13.0, "pierce": 99, "bounce": 2, "sfx": "bonk", "kick": 7.0, "trait": "Bounces off walls and rolls through crowds.", "chip": "BOUNCES"},
	"egg": {"name": "Egg Grenade", "tier": 1, "rate": 1.3, "dmg": 2.0, "speed": 380.0, "spread": 0.03, "count": 1, "life": 0.9, "kind": "egg", "col": "#ffd23d", "r": 8.0, "explode": {"r": 72.0, "dmg": 3.0}, "sfx": "pop", "kick": 6.0, "trait": "Cracks into an explosive splash.", "chip": "EXPLODES"},
	"chopstick": {"name": "Chopstick Darts", "tier": 1, "rate": 2.5, "dmg": 1.2, "speed": 900.0, "spread": 0.02, "count": 2, "fan": 0.07, "life": 0.7, "kind": "dart", "col": "#d9a066", "r": 4.0, "pierce": 2, "sfx": "tink", "kick": 3.0, "trait": "Lightning-fast darts.", "chip": "PIERCES 2|FAST"},
	"peas": {"name": "Frozen Pea Gatling", "tier": 1, "rate": 12.0, "dmg": 0.55, "speed": 600.0, "spread": 0.14, "count": 1, "life": 0.8, "kind": "pea", "col": "#8fe06a", "r": 4.0, "slow": 1.5, "sfx": "pip", "kick": 2.0, "trait": "Every pea chills its target.", "chip": "SLOWS"},
	# Rare
	"flamer": {"name": "Hot Sauce Flamer", "tier": 2, "rate": 16.0, "dmg": 0.45, "speed": 380.0, "spread": 0.22, "count": 1, "life": 0.38, "kind": "flame", "col": "#ff6a2a", "r": 8.0, "pierce": 99, "burn": {"dps": 1.6, "t": 2.5}, "sfx": "fwoosh", "kick": 1.0, "trait": "Sets veggies on fire.", "chip": "BURNS|SHORT RANGE"},
	"pizza": {"name": "Pizza Cutter Boomerang", "tier": 2, "rate": 1.4, "dmg": 2.6, "speed": 560.0, "spread": 0.0, "count": 1, "life": 1.1, "kind": "wheel", "skin": "pizza", "col": "#ffb04a", "r": 12.0, "pierce": 99, "boomerang": true, "sfx": "whir", "kick": 4.0, "trait": "Slices out and comes back.", "chip": "BOOMERANG"},
	"corn": {"name": "Corn Cob Minigun", "tier": 2, "rate": 15.0, "dmg": 0.75, "speed": 700.0, "spread": 0.18, "count": 1, "life": 0.75, "kind": "kernel", "col": "#ffe27a", "r": 4.5, "crit": 0.1, "spin": {"t": 1.0, "min": 0.25}, "sfx": "pip", "kick": 2.0, "trait": "Fires faster the longer you hold it.", "chip": "SPINS UP", "more": "Spins up the longer you hold it, to blistering speed. 10% crits."},
	"honey": {"name": "Honey Dipper", "tier": 2, "rate": 3.0, "dmg": 1.6, "speed": 420.0, "spread": 0.05, "count": 2, "fan": 0.3, "life": 1.4, "kind": "honey", "col": "#ffb52e", "r": 7.0, "homing": 4.5, "slow": 1.0, "sfx": "squirt", "kick": 3.0, "trait": "Sticky drops that chase veggies.", "chip": "HOMING|SLOWS"},
	# Epic
	"melon": {"name": "Watermelon Seed Storm", "tier": 3, "rate": 2.2, "dmg": 1.3, "speed": 650.0, "spread": 0.04, "count": 9, "fan": 0.9, "life": 0.7, "kind": "seed", "col": "#2a1a1a", "r": 4.0, "crit": 0.2, "sfx": "tink", "kick": 6.0, "trait": "A wide spray of seeds.", "chip": "WIDE FAN|20% CRITS"},
	"whisk": {"name": "Electric Whisk", "tier": 3, "rate": 2.5, "dmg": 2.2, "speed": 620.0, "spread": 0.03, "count": 1, "life": 0.9, "kind": "spark", "col": "#7fe8ff", "r": 7.0, "chain": {"n": 3, "r": 170.0, "mul": 0.75}, "sfx": "zap", "kick": 4.0, "trait": "Zaps jump to 3 more veggies.", "chip": "CHAIN ZAP 3"},
	"popper": {"name": "Popcorn Popper", "tier": 3, "rate": 2.0, "dmg": 2.0, "speed": 480.0, "spread": 0.05, "count": 1, "life": 0.6, "kind": "kernel", "col": "#fff3c4", "r": 8.0, "split": {"n": 6, "dmg": 1.0, "speed": 420.0, "life": 0.4, "r": 4.5, "kind": "kernel", "col": "#fff3c4"}, "sfx": "pop", "kick": 5.0, "trait": "Pops into a burst of popcorn.", "chip": "BURSTS"},
	"baguette": {"name": "Baguette Railgun", "tier": 3, "rate": 0.9, "dmg": 8.0, "speed": 1500.0, "spread": 0.0, "count": 1, "life": 0.7, "kind": "baguette", "col": "#e9b46a", "r": 9.0, "pierce": 99, "sfx": "rail", "kick": 14.0, "shake": 6.0, "trait": "One crusty shot through everything.", "chip": "PIERCES ALL"},
	# Legendary
	"ladle": {"name": "Golden Ladle Cannon", "tier": 4, "rate": 1.6, "dmg": 4.0, "speed": 520.0, "spread": 0.03, "count": 1, "life": 0.8, "kind": "orb", "col": "#ffd23d", "r": 11.0, "explode": {"r": 92.0, "dmg": 4.0}, "split": {"n": 6, "dmg": 1.2, "speed": 380.0, "life": 0.45, "r": 5.0, "kind": "blob", "col": "#ffd23d"}, "soup": {"r": 52.0, "t": 2.5}, "sfx": "bonk", "kick": 8.0, "shake": 3.0, "trait": "Soup bombs. LEGEND: their puddles heal you.", "chip": "SPLASH|HEALS", "more": "Golden soup bombs that burst and splash. LEGEND: the soup leaves golden puddles, and standing in one heals you."},
	"dragon": {"name": "Dragon Chili Breath", "tier": 4, "rate": 18.0, "dmg": 0.8, "speed": 470.0, "spread": 0.3, "count": 1, "life": 0.5, "kind": "flame", "col": "#ff3d6e", "r": 11.0, "pierce": 99, "burn": {"dps": 3.0, "t": 3.0}, "fury": {"n": 54, "giant": 3.0, "dmg": 14.0, "r": 140.0}, "sfx": "fwoosh", "kick": 1.0, "trait": "A stream of fire. LEGEND: keep firing for a dragon fireball.", "chip": "BURNS|FIREBALL", "more": "A roaring torrent of spice. Burns hard. LEGEND: keep the fire going and it builds up until a dragon's fireball roars out."},
	"blender": {"name": "Bottomless Blender", "tier": 4, "rate": 0.7, "dmg": 0.0, "speed": 170.0, "spread": 0.0, "count": 1, "life": 2.8, "kind": "vortex", "col": "#b48cff", "r": 16.0, "pierce": 99, "vortex": {"r": 150.0, "pull": 230.0, "tick": 0.2, "dmg": 1.4, "eat": 2.5}, "explode": {"r": 110.0, "dmg": 6.0}, "sfx": "whir", "kick": 6.0, "trait": "A vortex that drags veggies in. LEGEND: it throws their shots back.", "chip": "PULLS IN", "more": "A vortex that drags veggies in, then bursts. LEGEND: it swallows veggie shots and sprays them all back out when it bursts."},
	"sprinkle": {"name": "Rainbow Sprinkle Storm", "tier": 4, "rate": 9.0, "dmg": 1.1, "speed": 560.0, "spread": 0.1, "count": 2, "fan": 0.25, "life": 1.3, "kind": "sprinkle", "col": "#ff8ad8", "r": 5.0, "homing": 6.0, "crit": 0.15, "rainbow": {"r": 130.0, "dmg": 6.0}, "sfx": "pip", "kick": 2.0, "trait": "Rainbow sprinkles. LEGEND: hit all 6 colours for a rainbow burst.", "chip": "HOMING|15% CRITS", "more": "Homing rainbow sprinkles. 15% crits. LEGEND: the sprinkles go round six colours; land all six for a rainbow burst."},
	# ---- second menu (2026-11-29). New traits: "wave" (weave sideways), "orbit" (circle the chef),
	# "drag" (slow down; negative speeds up) and "knock" (extra knockback).
	# Common
	"cocoa": {"name": "Cocoa Cannon", "tier": 0, "rate": 4.5, "dmg": 1.3, "speed": 520.0, "spread": 0.05, "count": 1, "life": 0.85, "kind": "blob", "col": "#6b3a22", "r": 7.0, "slow": 0.8, "sfx": "squirt", "kick": 3.0, "trait": "Warm globs that slow veggies down.", "chip": "SLOWS"},
	"stirfry": {"name": "Stir-Fry Flinger", "tier": 0, "rate": 3.2, "dmg": 0.9, "speed": 540.0, "spread": 0.05, "count": 2, "fan": 0.18, "life": 0.95, "kind": "blob", "col": "#e8a23a", "r": 6.0, "sfx": "squirt", "kick": 3.0, "trait": "Two sizzling bites per toss.", "chip": "2 PER SHOT"},
	"foam": {"name": "Foam Blaster", "tier": 0, "rate": 6.0, "dmg": 1.1, "speed": 500.0, "spread": 0.06, "count": 1, "life": 0.9, "kind": "blob", "col": "#bfefff", "r": 6.5, "slow": 0.6, "sfx": "squirt", "kick": 2.0, "trait": "Fizzy foam that slows veggies down.", "chip": "SLOWS"},
	"bbq": {"name": "BBQ Sauce Splasher", "tier": 0, "rate": 5.0, "dmg": 1.4, "speed": 540.0, "spread": 0.06, "count": 1, "life": 0.85, "kind": "blob", "col": "#7a3a1e", "r": 7.0, "knock": 1.8, "sfx": "squirt", "kick": 4.0, "trait": "Smoky globs that push veggies back.", "chip": "KNOCKBACK"},
	"olive": {"name": "Olive Pitter", "tier": 0, "rate": 9.0, "dmg": 0.75, "speed": 680.0, "spread": 0.08, "count": 1, "life": 0.8, "kind": "pea", "col": "#4b5d23", "r": 4.5, "sfx": "pip", "kick": 2.0, "trait": "Fast olive pits.", "chip": "RAPID FIRE"},
	"spatula": {"name": "Spatula Slapper", "tier": 0, "rate": 1.8, "dmg": 1.8, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.2, "kind": "swing", "col": "#b9c2cc", "r": 10.0, "knock": 3.0, "melee": true, "bat": true, "swing": {"r": 100.0, "arc": 2.2}, "sfx": "whir", "kick": 5.0, "trait": "Slap veggies away and bat their shots back.", "chip": "MELEE|REFLECTS"},
	"salt": {"name": "Salt Shaker", "tier": 0, "rate": 0.8, "dmg": 0.7, "speed": 620.0, "spread": 0.05, "count": 3, "fan": 0.2, "life": 0.6, "kind": "pellet", "col": "#f4f4f4", "r": 3.5, "turret": {"life": 6.0, "max": 2, "rate": 1.8, "range": 340.0}, "sfx": "crack", "kick": 3.0, "trait": "Plant up to 2 shakers that shoot by themselves.", "chip": "TURRET"},
	"sprout": {"name": "Sprout Bouncer", "tier": 0, "rate": 3.0, "dmg": 1.6, "speed": 460.0, "spread": 0.05, "count": 1, "life": 1.2, "kind": "pea", "col": "#7fbf4d", "r": 6.5, "bounce": 2, "sfx": "bonk", "kick": 3.0, "trait": "Little sprouts that bounce off walls.", "chip": "BOUNCES"},
	"noodle": {"name": "Noodle Whip", "tier": 0, "rate": 1.6, "dmg": 1.5, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.2, "kind": "whip", "col": "#ffe3a0", "r": 5.0, "whip": {"len": 190.0, "w": 16.0, "tip": 2.0}, "sfx": "whir", "kick": 3.0, "trait": "Whips every veggie in a line. The tip hits hardest.", "chip": "HITS A LINE"},
	# Uncommon
	"garlic": {"name": "Garlic Knot Halo", "tier": 1, "rate": 1.2, "dmg": 1.3, "speed": 0.0, "spread": 0.0, "count": 3, "fan": 4.19, "life": 2.2, "kind": "blob", "col": "#f3dfa8", "r": 8.0, "pierce": 99, "orbit": {"r": 70.0, "spd": 4.5}, "sfx": "whir", "kick": 1.0, "trait": "Knots spin around you and hit anything close.", "chip": "CIRCLES YOU"},
	"jelly": {"name": "Jelly Bean Blaster", "tier": 1, "rate": 8.0, "dmg": 0.15, "speed": 600.0, "spread": 0.12, "count": 1, "life": 0.8, "kind": "sprinkle", "col": "#ff8ad8", "r": 5.0, "stick": {"pop": 0.4, "max": 10, "wait": 2.0}, "sfx": "pip", "kick": 2.0, "trait": "Beans stick to veggies. Stop firing to pop them all.", "chip": "STICK & POP"},
	"lemon": {"name": "Lemon Squeezer", "tier": 1, "rate": 4.0, "dmg": 1.1, "speed": 560.0, "spread": 0.06, "count": 1, "life": 0.85, "kind": "blob", "col": "#ffe23a", "r": 6.5, "burn": {"dps": 0.8, "t": 2.0}, "sfx": "squirt", "kick": 3.0, "trait": "Sour juice that keeps on hurting.", "chip": "STINGS"},
	"kebab": {"name": "Kebab Skewer", "tier": 1, "rate": 2.5, "dmg": 6.0, "speed": 900.0, "spread": 0.0, "count": 1, "life": 0.8, "kind": "dart", "col": "#c98a4a", "r": 5.0, "pierce": 99, "charge": 0.6, "sfx": "tink", "kick": 6.0, "shake": 2.0, "trait": "Hold to charge. A full charge skewers a whole row.", "chip": "CHARGE|PIERCES"},
	"dumpling": {"name": "Dumpling Lobber", "tier": 1, "rate": 1.6, "dmg": 1.5, "speed": 380.0, "spread": 0.04, "count": 1, "life": 0.9, "kind": "egg", "col": "#f6e7cc", "r": 8.0, "drag": 1.5, "explode": {"r": 60.0, "dmg": 2.2}, "sfx": "pop", "kick": 5.0, "trait": "Dumplings that burst where they land.", "chip": "LOBBED|SPLASH"},
	"rocket": {"name": "Carrot Rocket", "tier": 1, "rate": 1.5, "dmg": 2.5, "speed": 200.0, "spread": 0.02, "count": 1, "life": 0.9, "kind": "dart", "col": "#ff8a2a", "r": 7.0, "drag": -2.5, "explode": {"r": 56.0, "dmg": 2.0}, "sfx": "whir", "kick": 5.0, "trait": "Starts slow, then speeds in and blows up.", "chip": "EXPLODES"},
	"ice": {"name": "Ice Cube Tray", "tier": 1, "rate": 1.3, "dmg": 2.4, "speed": 340.0, "spread": 0.02, "count": 1, "life": 1.5, "kind": "snowball", "col": "#bfefff", "r": 7.0, "pierce": 99, "grow": 2.0, "slow": 1.5, "sfx": "crack", "kick": 5.0, "trait": "A sliding cube. The farther it goes, the harder it hits.", "chip": "GROWS"},
	"spoon": {"name": "Spoon Boomerang", "tier": 1, "rate": 2.0, "dmg": 1.8, "speed": 520.0, "spread": 0.0, "count": 1, "life": 0.9, "kind": "cleaver", "col": "#dfe5ec", "r": 8.0, "pierce": 99, "boomerang": true, "sfx": "whir", "kick": 3.0, "trait": "A spinning spoon that comes back.", "chip": "BOOMERANG"},
	"nacho": {"name": "Nacho Chip Fan", "tier": 1, "rate": 1.8, "dmg": 1.2, "speed": 600.0, "spread": 0.04, "count": 5, "fan": 0.7, "life": 0.55, "kind": "pellet", "col": "#ffc23d", "r": 6.0, "crit": 0.1, "sfx": "crack", "kick": 6.0, "trait": "A crunchy spread of chips.", "chip": "SPREAD|10% CRITS"},
	# Rare
	"sushi": {"name": "Sushi Roll Bowler", "tier": 2, "rate": 1.3, "dmg": 3.0, "speed": 430.0, "spread": 0.0, "count": 1, "life": 2.4, "kind": "orb", "col": "#f5f5f0", "r": 11.0, "pierce": 99, "bounce": 3, "sfx": "bonk", "kick": 6.0, "trait": "Rolls through crowds.", "chip": "BOUNCES 3"},
	"wasabi": {"name": "Wasabi Blast", "tier": 2, "rate": 2.4, "dmg": 2.0, "speed": 600.0, "spread": 0.03, "count": 1, "life": 0.8, "kind": "spark", "col": "#8fd14f", "r": 7.0, "chain": {"n": 2, "r": 150.0, "mul": 0.7}, "burn": {"dps": 1.2, "t": 2.0}, "sfx": "zap", "kick": 4.0, "trait": "Burning zaps that jump to 2 more.", "chip": "BURNS|CHAIN 2"},
	"coffee": {"name": "Espresso Shot", "tier": 2, "rate": 11.0, "dmg": 0.65, "speed": 760.0, "spread": 0.06, "count": 1, "life": 0.7, "kind": "blob", "col": "#5a3420", "r": 4.5, "crit": 0.08, "heat": {"per": 0.06, "cool": 0.35, "jam": 1.8}, "sfx": "pip", "kick": 2.0, "trait": "Hot shots hit harder. Too hot and it jams.", "chip": "NO ENERGY|OVERHEATS", "more": "Costs no energy but heats up. Hot shots hit harder; too hot and it jams."},
	"pretzel": {"name": "Pretzel Twister", "tier": 2, "rate": 3.2, "dmg": 1.5, "speed": 520.0, "spread": 0.02, "count": 2, "fan": 0.2, "life": 1.0, "kind": "blob", "col": "#b8732e", "r": 6.0, "pierce": 2, "wave": {"a": 30.0, "f": 10.0}, "sfx": "squirt", "kick": 3.0, "trait": "Twisting dough that weaves through crowds.", "chip": "WEAVES"},
	"flakes": {"name": "Chili Flake Shotgun", "tier": 2, "rate": 1.4, "dmg": 0.9, "speed": 640.0, "spread": 0.06, "count": 8, "fan": 0.7, "life": 0.38, "kind": "pellet", "col": "#d43a1e", "r": 4.0, "burn": {"dps": 1.0, "t": 1.5}, "sfx": "crack", "kick": 9.0, "shake": 3.0, "trait": "A fiery spread that sets veggies burning.", "chip": "SHOTGUN|BURNS"},
	"mortar": {"name": "Mortar and Pestle", "tier": 2, "rate": 0.9, "dmg": 1.0, "speed": 320.0, "spread": 0.02, "count": 1, "life": 0.9, "kind": "orb", "col": "#9a8c7a", "r": 12.0, "drag": 2.0, "explode": {"r": 90.0, "dmg": 4.5}, "sfx": "bonk", "kick": 8.0, "shake": 4.0, "trait": "A heavy shell that cracks into a big blast.", "chip": "BIG BLAST"},
	"tea": {"name": "Tea Kettle Steamer", "tier": 2, "rate": 14.0, "dmg": 0.4, "speed": 360.0, "spread": 0.25, "count": 1, "life": 0.45, "kind": "flame", "col": "#e6f2ff", "r": 9.0, "pierce": 99, "slow": 0.8, "sfx": "fwoosh", "kick": 1.0, "trait": "A scalding cloud of steam.", "chip": "SLOWS"},
	"cherry": {"name": "Cherry Bomb Bag", "tier": 2, "rate": 1.2, "dmg": 1.0, "speed": 420.0, "spread": 0.04, "count": 3, "fan": 0.5, "life": 0.85, "kind": "egg", "col": "#d81e3b", "r": 7.0, "drag": 1.0, "explode": {"r": 50.0, "dmg": 2.0}, "sfx": "pop", "kick": 6.0, "trait": "Three little cherry bombs at once.", "chip": "3 BOMBS"},
	"skewer": {"name": "Skewer Volley", "tier": 2, "rate": 2.0, "dmg": 1.2, "speed": 880.0, "spread": 0.02, "count": 3, "fan": 0.12, "life": 0.7, "kind": "dart", "col": "#e9b46a", "r": 4.0, "pierce": 2, "sfx": "tink", "kick": 4.0, "trait": "A tight volley of skewers.", "chip": "PIERCES"},
	# Epic
	"cane": {"name": "Candy Cane Lance", "tier": 3, "rate": 1.2, "dmg": 7.0, "speed": 1300.0, "spread": 0.0, "count": 1, "life": 0.7, "kind": "dart", "col": "#ff4a6a", "r": 8.0, "pierce": 99, "sfx": "rail", "kick": 10.0, "shake": 4.0, "trait": "A striped lance through everything.", "chip": "PIERCES ALL"},
	"pomegranate": {"name": "Pomegranate Burst", "tier": 3, "rate": 1.4, "dmg": 4.0, "speed": 460.0, "spread": 0.03, "count": 1, "life": 0.55, "kind": "orb", "col": "#b3123a", "r": 10.0, "split": {"n": 10, "dmg": 0.9, "speed": 460.0, "life": 0.45, "r": 4.5, "kind": "seed", "col": "#e8304a"}, "lob": {"t": 0.55, "h": 70.0, "min": 110.0, "max": 300.0, "r": 26.0}, "sfx": "pop", "kick": 5.0, "trait": "Flies over walls and bursts into seeds.", "chip": "LOBBED|BURSTS", "more": "Lobbed over walls and veggies. Bursts into ruby seeds where it lands."},
	"ramen": {"name": "Ramen Tornado", "tier": 3, "rate": 0.9, "dmg": 0.0, "speed": 220.0, "spread": 0.0, "count": 1, "life": 2.2, "kind": "vortex", "col": "#ffd890", "r": 13.0, "pierce": 99, "vortex": {"r": 120.0, "pull": 180.0, "tick": 0.2, "dmg": 0.6}, "sfx": "whir", "kick": 5.0, "trait": "A noodle swirl that drags veggies in.", "chip": "PULLS IN"},
	"cloves": {"name": "Garlic Clove Storm", "tier": 3, "rate": 0.8, "dmg": 1.4, "speed": 0.0, "spread": 0.0, "count": 5, "fan": 5.03, "life": 3.0, "kind": "pea", "col": "#f3ead0", "r": 7.0, "pierce": 99, "orbit": {"r": 90.0, "spd": 5.5}, "sfx": "whir", "kick": 1.0, "trait": "Five cloves spin around you for 3 seconds.", "chip": "CIRCLES YOU"},
	"tesla": {"name": "Toaster Tesla", "tier": 3, "rate": 4.0, "dmg": 1.4, "speed": 700.0, "spread": 0.04, "count": 1, "life": 0.8, "kind": "spark", "col": "#ffb84a", "r": 6.0, "chain": {"n": 5, "r": 190.0, "mul": 0.8}, "sfx": "zap", "kick": 3.0, "trait": "Arcs to 5 more veggies.", "chip": "CHAIN ZAP 5"},
	"grinder": {"name": "Meat Grinder Gatling", "tier": 3, "rate": 14.0, "dmg": 0.8, "speed": 640.0, "spread": 0.15, "count": 1, "life": 0.75, "kind": "blob", "col": "#9a5530", "r": 5.5, "knock": 1.5, "spin": {"t": 1.5, "min": 0.2}, "sfx": "pip", "kick": 2.0, "trait": "Starts slow, then roars. Let go and it winds down.", "chip": "SPINS UP"},
	"boba": {"name": "Boba Bouncer", "tier": 3, "rate": 2.0, "dmg": 1.6, "speed": 520.0, "spread": 0.03, "count": 3, "fan": 0.4, "life": 2.0, "kind": "orb", "col": "#3a2418", "r": 7.0, "pierce": 2, "bounce": 4, "sfx": "bonk", "kick": 4.0, "trait": "Chewy pearls that bounce around.", "chip": "BOUNCES 4"},
	"hive": {"name": "Hive Launcher", "tier": 3, "rate": 1.1, "dmg": 1.4, "speed": 380.0, "spread": 0.05, "count": 6, "fan": 1.2, "life": 1.6, "kind": "honey", "col": "#ffb52e", "r": 6.0, "homing": 5.0, "slow": 0.8, "sfx": "squirt", "kick": 4.0, "trait": "Six honey drops that chase veggies.", "chip": "6 HOMING"},
	# Legendary
	"phoenix": {"name": "Phoenix Pepper", "tier": 4, "rate": 16.0, "dmg": 0.9, "speed": 520.0, "spread": 0.25, "count": 1, "life": 0.55, "kind": "flame", "col": "#ffcf3a", "r": 10.0, "pierce": 99, "burn": {"dps": 4.0, "t": 3.0}, "wave": {"a": 16.0, "f": 18.0}, "sfx": "fwoosh", "kick": 1.0, "trait": "Golden fire. LEGEND: fall once and rise again with 2 hearts.", "chip": "BURNS|EXTRA LIFE", "more": "Dancing golden fire that burns hardest. LEGEND: once a run, if you fall while carrying it, you rise from the ashes with 2 hearts."},
	"caviar": {"name": "Caviar Cannon", "tier": 4, "rate": 20.0, "dmg": 0.6, "speed": 820.0, "spread": 0.12, "count": 1, "life": 0.9, "kind": "pea", "col": "#1a1a2a", "r": 4.0, "homing": 3.0, "crit": 0.3, "pearls": 3, "sfx": "pip", "kick": 2.0, "trait": "A hail of caviar. LEGEND: crits split into 3 pearls.", "chip": "HOMING|30% CRITS", "more": "A hail of homing caviar. 30% crits. LEGEND: every crit cracks into 3 pearls that fly at other veggies."},
	"wok": {"name": "Flaming Wok Orbit", "tier": 4, "rate": 0.6, "dmg": 2.6, "speed": 0.0, "spread": 0.0, "count": 2, "fan": 3.14, "life": 4.0, "kind": "cleaver", "col": "#3a3a3a", "r": 14.0, "pierce": 99, "orbit": {"r": 80.0, "spd": 6.0}, "burn": {"dps": 2.0, "t": 2.0}, "reflect": 2.0, "sfx": "whir", "kick": 2.0, "trait": "Two woks spin around you. LEGEND: they bounce shots back.", "chip": "CIRCLES YOU|REFLECTS", "more": "Two blazing woks spin around you for 4 seconds. LEGEND: veggie shots that hit a wok fly straight back at them."},
	"fondue": {"name": "Fondue Fountain", "tier": 4, "rate": 2.4, "dmg": 2.0, "speed": 500.0, "spread": 0.03, "count": 1, "life": 0.6, "kind": "orb", "col": "#ffd23d", "r": 9.0, "slow": 1.2, "link": {"t": 4.0, "share": 0.4}, "explode": {"r": 60.0, "dmg": 2.0}, "split": {"n": 5, "dmg": 1.0, "speed": 360.0, "life": 0.4, "r": 5.0, "kind": "blob", "col": "#ffd23d"}, "sfx": "bonk", "kick": 5.0, "trait": "Cheese bombs. LEGEND: linked veggies share every hit.", "chip": "STICKY|LINKS", "more": "Molten cheese bombs that splash and stick. LEGEND: veggies it hits are tied together by cheese strings, and every hit on one also hurts the rest."},
	"crepe": {"name": "Crepe Shuriken", "tier": 4, "rate": 1.6, "dmg": 2.4, "speed": 600.0, "spread": 0.0, "count": 3, "fan": 0.35, "life": 1.0, "kind": "cleaver", "col": "#f2d29a", "r": 9.0, "pierce": 99, "boomerang": true, "crit": 0.15, "crepe": {"n": 3, "rate": 0.2, "giant": 2.6, "mul": 5.0}, "sfx": "whir", "kick": 4.0, "trait": "Three crepes out and back. LEGEND: catch them for a giant crepe.", "chip": "BOOMERANG", "more": "Three spinning crepes that slice out and back. LEGEND: each throw caught in a row throws faster, and the 3rd brings one giant crepe."},
	"goldegg": {"name": "Golden Goose Egg", "tier": 4, "rate": 1.0, "dmg": 3.0, "speed": 400.0, "spread": 0.02, "count": 1, "life": 1.0, "kind": "egg", "col": "#ffd23d", "r": 10.0, "drag": 1.2, "explode": {"r": 120.0, "dmg": 7.0}, "hatch": {"life": 10.0, "max": 2, "rate": 0.45, "shot": {"key": "goldegg", "kind": "blob", "col": "#ffd23d", "dmg": 1.6}}, "sfx": "pop", "kick": 8.0, "shake": 5.0, "trait": "One egg, one huge blast. LEGEND: a gosling fights for you.", "chip": "HUGE BLAST", "more": "One golden egg. One enormous blast. LEGEND: a golden gosling hatches from the blast and fights by your side for 10 seconds."},
	# weird ones: each brings its own mechanic (strike, mine, beam, gum, ricochet, pull, charge, charm, fortune, drone)
	"meteor": {"name": "Chili Meteor Shower", "tier": 4, "rate": 0.8, "dmg": 4.0, "speed": 0.0, "spread": 0.0, "count": 3, "life": 1.0, "kind": "meteor", "col": "#ff4a2a", "r": 12.0, "strike": {"r": 70.0, "delay": 0.6, "giant": {"every": 4, "r": 2.2, "mul": 6.0}}, "burn": {"t": 2.5, "dps": 1.5}, "lava": {"r": 34.0, "t": 2.5, "dps": 1.5, "repeat": 0.5}, "sfx": "whoosh", "kick": 4.0, "shake": 5.0, "trait": "Calls 3 chilies down. LEGEND: lava pools and a giant meteor.", "chip": "FROM THE SKY|BURNS", "more": "Calls three flaming chilies down from the sky. LEGEND: they leave burning lava pools, and every 4th call drops one giant meteor."},
	"soda": {"name": "Soda Geyser Mines", "tier": 1, "rate": 1.2, "dmg": 0.0, "speed": 700.0, "spread": 0.1, "count": 1, "life": 6.0, "kind": "can", "col": "#e8402a", "r": 9.0, "drag": 5.0, "bounce": 2, "mine": {"r": 46.0, "arm": 0.35}, "explode": {"r": 80.0, "dmg": 3.0, "stun": 0.8}, "sfx": "cork", "kick": 3.0, "trait": "Cans that erupt when veggies get close.", "chip": "MINES"},
	"banana": {"name": "Banana Peel Launcher", "tier": 0, "rate": 1.6, "dmg": 2.0, "speed": 650.0, "spread": 0.12, "count": 1, "life": 8.0, "kind": "peel", "col": "#ffe14a", "r": 9.0, "drag": 4.5, "bounce": 2, "mine": {"r": 20.0, "arm": 0.25}, "stun": 1.4, "knock": 3.0, "sfx": "boing", "kick": 3.0, "trait": "Veggies slip on the peels and see stars.", "chip": "STUNS"},
	"gravy": {"name": "Gravy Tsunami", "tier": 1, "rate": 0.9, "dmg": 1.4, "speed": 330.0, "spread": 0.0, "count": 1, "life": 1.1, "kind": "gravy", "col": "#8a4a22", "r": 30.0, "pierce": 99, "knock": 2.4, "slow": 1.5, "sfx": "squirt", "kick": 7.0, "shake": 2.0, "trait": "A wave of gravy that sweeps veggies back.", "chip": "KNOCKBACK"},
	"microwave": {"name": "Microwave Ray", "tier": 3, "rate": 10.0, "dmg": 0.3, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.1, "kind": "ray", "col": "#ffd84a", "r": 8.0, "beam": {"len": 520.0, "w": 14.0}, "sfx": "", "kick": 1.0, "trait": "The longer it cooks a veggie, the harder it hits.", "chip": "BEAM"},
	"gum": {"name": "Bubble Gum Bazooka", "tier": 2, "rate": 0.9, "dmg": 2.0, "speed": 420.0, "spread": 0.02, "count": 1, "life": 1.2, "kind": "gum", "col": "#ff7ac8", "r": 11.0, "gum": {"t": 2.0, "r": 70.0, "dmg": 3.0}, "sfx": "pop", "kick": 7.0, "shake": 2.0, "trait": "Traps a veggie in a bubble that pops.", "chip": "TRAPS"},
	"chicken": {"name": "Rubber Chicken", "tier": 2, "rate": 1.4, "dmg": 1.8, "speed": 560.0, "spread": 0.04, "count": 1, "life": 2.2, "kind": "chicken", "col": "#ffd23d", "r": 9.0, "pierce": 5, "bounce": 2, "ricochet": 320.0, "sfx": "squeak", "kick": 4.0, "trait": "Squeaks from veggie to veggie.", "chip": "BOUNCES 6"},
	"lasso": {"name": "Spaghetti Lasso", "tier": 1, "rate": 1.5, "dmg": 1.2, "speed": 640.0, "spread": 0.0, "count": 1, "life": 0.55, "kind": "lasso", "col": "#ffd27a", "r": 9.0, "pull": true, "stun": 0.5, "sfx": "whir", "kick": 3.0, "trait": "Lassos a veggie and yanks it to you.", "chip": "PULLS IN"},
	"pressure": {"name": "Pressure Cooker", "tier": 3, "rate": 4.0, "dmg": 5.0, "speed": 520.0, "spread": 0.0, "count": 1, "life": 0.8, "kind": "steam", "col": "#e8f0f4", "r": 13.0, "pierce": 99, "charge": 1.2, "explode": {"r": 90.0, "dmg": 4.0}, "sfx": "hiss", "kick": 12.0, "shake": 5.0, "trait": "Hold to build pressure, let go for a blast.", "chip": "CHARGE|BLAST"},
	"ghost": {"name": "Ghost Pepper Spirits", "tier": 4, "rate": 1.3, "dmg": 1.6, "speed": 330.0, "spread": 0.1, "count": 3, "fan": 0.9, "life": 2.4, "kind": "ghost", "col": "#c9a8ff", "r": 9.0, "homing": 5.0, "charm": 4.0, "haunt": {"life": 6.0, "max": 4, "rate": 0.6, "shot": {"key": "ghost", "kind": "ghost", "col": "#c9a8ff", "dmg": 1.2, "homing": 5.0}}, "sfx": "whoosh", "kick": 3.0, "trait": "Veggies fight each other. LEGEND: its kills fight for you.", "chip": "CONFUSES", "more": "Spirits that turn veggies against their friends. LEGEND: veggies it finishes off come back as ghosts that fight for you."},
	"fortune": {"name": "Fortune Cookie Gun", "tier": 2, "rate": 2.6, "dmg": 1.5, "speed": 560.0, "spread": 0.05, "count": 1, "life": 1.0, "kind": "cookie", "col": "#e8b25a", "r": 8.0, "fortune": true, "sfx": "pop", "kick": 3.0, "trait": "Every cookie hides a different effect.", "chip": "RANDOM"},
	"drone": {"name": "Pizza Delivery Drone", "tier": 3, "rate": 0.6, "dmg": 1.3, "speed": 560.0, "spread": 0.06, "count": 1, "life": 1.0, "kind": "slice", "col": "#ffb84a", "r": 8.0, "drone": {"max": 2, "life": 10.0, "rate": 3.0}, "sfx": "whir", "kick": 2.0, "trait": "Pizza drones follow you and shoot.", "chip": "DRONES"},
	# The Sushi Bar set (one of each rarity at least; three bring new tricks: puddle, wall, ramp)
	"soy": {"name": "Soy Sauce Squirter", "tier": 0, "rate": 5.0, "dmg": 0.9, "speed": 560.0, "spread": 0.06, "count": 2, "fan": 0.12, "life": 0.85, "kind": "blob", "col": "#4a2c1c", "r": 5.5, "sfx": "squirt", "kick": 3.0, "trait": "Two salty squirts at once.", "chip": "2 PER SHOT"},
	"edamame": {"name": "Edamame Popper", "tier": 0, "rate": 1.8, "dmg": 2.6, "speed": 520.0, "spread": 0.04, "count": 1, "life": 0.8, "kind": "pea", "col": "#7ac85a", "r": 6.5, "split": {"n": 3, "dmg": 0.8, "speed": 380.0, "life": 0.35, "r": 4.0, "kind": "pea", "col": "#a8e080"}, "lob": {"t": 0.5, "h": 55.0, "min": 100.0, "max": 280.0, "r": 22.0}, "sfx": "pip", "kick": 3.0, "trait": "Flies over cover and pops into 3 beans.", "chip": "LOBBED|3 BEANS"},
	"ginger": {"name": "Pickled Ginger Flinger", "tier": 0, "rate": 3.2, "dmg": 1.4, "speed": 600.0, "spread": 0.04, "count": 1, "life": 0.85, "kind": "dart", "col": "#ffb0c0", "r": 5.0, "pierce": 2, "wave": {"a": 14.0, "f": 14.0}, "sfx": "tink", "kick": 3.0, "trait": "Wavy ginger slices.", "chip": "PIERCES 2"},
	"squidink": {"name": "Squid Ink Pistol", "tier": 1, "rate": 2.4, "dmg": 1.6, "speed": 500.0, "spread": 0.03, "count": 1, "life": 0.8, "kind": "blob", "col": "#2a2036", "r": 7.0, "puddle": {"r": 22.0, "t": 2.5, "dps": 1.2, "slow": 1.0, "repeat": 0.5}, "sfx": "squirt", "kick": 4.0, "trait": "Leaves an ink puddle on the floor.", "chip": "SLOWS|STINGS"},
	"onigiri": {"name": "Onigiri Lobber", "tier": 1, "rate": 1.4, "dmg": 1.6, "speed": 380.0, "spread": 0.04, "count": 1, "life": 0.9, "kind": "egg", "col": "#f8f4ea", "r": 9.0, "drag": 1.5, "explode": {"r": 64.0, "dmg": 2.0, "stun": 0.4}, "sfx": "pop", "kick": 5.0, "trait": "Sticky rice that holds veggies in place.", "chip": "ROOTS"},
	"takoyaki": {"name": "Takoyaki Trio", "tier": 1, "rate": 1.6, "dmg": 1.4, "speed": 460.0, "spread": 0.05, "count": 3, "fan": 0.3, "life": 1.2, "kind": "orb", "col": "#d8904a", "r": 7.0, "bounce": 2, "burn": {"dps": 1.0, "t": 2.0}, "sfx": "bonk", "kick": 5.0, "trait": "Three hot balls.", "chip": "BOUNCES|BURNS"},
	"nori": {"name": "Nori Wall", "tier": 2, "rate": 0.9, "dmg": 1.5, "speed": 520.0, "spread": 0.0, "count": 1, "life": 3.0, "kind": "nori", "col": "#22302a", "r": 14.0, "pierce": 99, "drag": 5.0, "wall": {"r": 34.0}, "sfx": "whir", "kick": 4.0, "trait": "Becomes a wall that blocks veggie shots.", "chip": "WALL"},
	"eel": {"name": "Electric Eel", "tier": 2, "rate": 2.0, "dmg": 1.8, "speed": 620.0, "spread": 0.03, "count": 1, "life": 0.8, "kind": "dart", "col": "#4fb8e8", "r": 6.0, "wave": {"a": 10.0, "f": 18.0}, "chain": {"n": 3, "r": 150.0, "mul": 0.6}, "sfx": "zap", "kick": 4.0, "trait": "Wriggles and zaps 3 more veggies.", "chip": "CHAIN ZAP 3"},
	"sashimi": {"name": "Sashimi Knife Volley", "tier": 3, "rate": 2.5, "dmg": 0.9, "speed": 820.0, "spread": 0.03, "count": 2, "fan": 0.06, "life": 0.6, "kind": "dart", "col": "#e8eef4", "r": 5.0, "ramp": {"step": 0.15, "max": 1.0}, "sfx": "slice", "kick": 3.0, "trait": "Each hit on the same veggie cuts deeper, up to x2.", "chip": "STACKS UP"},
	"fugu": {"name": "Fugu Cannon", "tier": 3, "rate": 0.9, "dmg": 3.0, "speed": 360.0, "spread": 0.02, "count": 1, "life": 0.9, "kind": "orb", "col": "#f2d070", "r": 10.0, "drag": 0.8, "split": {"n": 12, "dmg": 1.2, "speed": 420.0, "life": 0.45, "r": 4.0, "kind": "dart", "col": "#e8c070"}, "sfx": "pop", "kick": 7.0, "shake": 2.0, "trait": "Bursts into a ring of spines.", "chip": "SPINE RING"},
	"dragonroll": {"name": "Dragon Roll", "tier": 4, "rate": 1.6, "dmg": 3.0, "speed": 420.0, "spread": 0.05, "count": 1, "life": 2.2, "kind": "dart", "col": "#6cc456", "r": 10.0, "homing": 4.5, "pierce": 4, "wave": {"a": 8.0, "f": 10.0}, "bite": {"grow": 1.18, "mul": 1.3, "life": 0.4}, "sfx": "whir", "kick": 5.0, "trait": "A sushi dragon that hunts. LEGEND: it grows with every bite.", "chip": "HOMING|PIERCES 4", "more": "A sushi dragon that hunts veggies and bites through 4. LEGEND: every bite makes it bigger, hungrier and longer-lived."},
	"harpoon": {"name": "Bluefin Harpoon", "tier": 4, "rate": 0.8, "dmg": 6.0, "speed": 900.0, "spread": 0.0, "count": 1, "life": 0.8, "kind": "dart", "col": "#c8d4e0", "r": 9.0, "pierce": 99, "pull": true, "quake": {"r": 110.0, "dmg": 3.0, "stun": 1.0}, "sfx": "rail", "kick": 9.0, "shake": 4.0, "trait": "Skewers a line and reels it in. LEGEND: they crash and stun.", "chip": "PIERCES|PULLS IN", "more": "Skewers every veggie in a line and reels them in. LEGEND: two or more reeled veggies crash together in a stunning shockwave."},
	# melee: free to use ("melee"), up close
	"santoku": {"name": "Santoku Slicer", "tier": 0, "rate": 3.2, "dmg": 1.2, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.2, "kind": "swing", "col": "#e8eef4", "r": 8.0, "melee": true, "swing": {"r": 82.0, "arc": 1.5}, "combo": {"n": 3, "mul": 2.5}, "sfx": "slice", "kick": 8.0, "trait": "Fast slashes. Every third cut is heavy.", "chip": "MELEE|CUTS SHOTS", "more": "Quick slashes; every third is a heavy finishing cut. Cuts veggie shots out of the air."},
	"tenderizer": {"name": "Meat Tenderizer", "tier": 0, "rate": 1.1, "dmg": 3.2, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.2, "kind": "slam", "col": "#c8ccd4", "r": 8.0, "melee": true, "slam": {"r": 95.0, "stun": 0.8}, "sfx": "bonk", "kick": 10.0, "shake": 4.0, "trait": "Pound the floor and stun veggies around you.", "chip": "MELEE|STUNS", "more": "Pound the floor: the shockwave around you leaves veggies seeing stars."},
	"rollingpin": {"name": "Rolling Pin Rush", "tier": 1, "rate": 1.1, "dmg": 3.0, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.2, "kind": "rush", "col": "#e0b878", "r": 8.0, "melee": true, "rush": {"dist": 170.0, "w": 24.0}, "sfx": "whir", "kick": 8.0, "shake": 3.0, "trait": "Charge ahead and flatten veggies in your path.", "chip": "MELEE|CHARGE"},
	"chopper": {"name": "Bone Chopper", "tier": 1, "rate": 0.9, "dmg": 5.0, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.2, "kind": "swing", "col": "#b8c0c8", "r": 8.0, "melee": true, "swing": {"r": 92.0, "arc": 1.6}, "knock": 2.0, "execute": 0.25, "sfx": "slice", "kick": 10.0, "shake": 3.0, "trait": "Slow, heavy chops. Kills veggies under 25% health.", "chip": "MELEE|EXECUTE"},
	"rapier": {"name": "Breadstick Rapier", "tier": 2, "rate": 3.4, "dmg": 1.7, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.14, "kind": "thrust", "col": "#e0b070", "r": 8.0, "melee": true, "thrust": true, "whip": {"len": 135.0, "w": 12.0, "tip": 2.0}, "sfx": "tink", "kick": 6.0, "trait": "Fast, long thrusts. The tip always crits.", "chip": "MELEE|TIP CRITS"},
	"pizzapeel": {"name": "Pizza Peel", "tier": 2, "rate": 1.3, "dmg": 2.4, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.2, "kind": "swing", "col": "#c89858", "r": 8.0, "melee": true, "swing": {"r": 96.0, "arc": 2.0}, "fling": {"speed": 620.0, "t": 0.5, "mul": 2.0}, "sfx": "whir", "kick": 9.0, "trait": "Scoop veggies up and throw them at others.", "chip": "MELEE|FLINGS"},
	"flail": {"name": "Sausage Link Flail", "tier": 3, "rate": 5.0, "dmg": 1.3, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.2, "kind": "flail", "col": "#c8584a", "r": 8.0, "melee": true, "flail": {"r": 78.0, "slow": 0.65}, "sfx": "", "kick": 12.0, "trait": "Hold to whirl it around you. You walk slower.", "chip": "MELEE|SPINS", "more": "Hold to whirl it round you: it hits everything close and swats shots away, but you walk slower."},
	"katana": {"name": "Kitchen Katana", "tier": 5, "rate": 1.2, "dmg": 6.0, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.2, "kind": "swing", "col": "#ff3045", "r": 8.0, "melee": true, "charge": 0.8, "swing": {"r": 90.0, "arc": 2.0}, "katana": {"marks": 5, "range": 340.0, "every": 0.16}, "sfx": "slice", "kick": 10.0, "shake": 5.0, "trait": "Hold to mark 5 veggies, let go to dash through them all.", "chip": "MELEE|DASH CUT", "more": "Hold to mark up to 5 cuts on veggies in reach, let go to dash through them all in one stroke."},
	"duo": {"name": "Salt & Pepper Duo", "tier": 0, "rate": 4.0, "dmg": 0.9, "speed": 560.0, "spread": 0.05, "count": 1, "life": 0.85, "kind": "pea", "col": "#f4f0e8", "r": 5.0, "duo": {"pop": 1.2, "max": 3, "stun": 0.6}, "sfx": "pip", "kick": 3.0, "trait": "Salt a veggie, then pepper it: ACHOO!", "chip": "SALT+PEPPER", "more": "Salt and pepper by turns. Pepper on a fully salted veggie makes it sneeze: ACHOO!"},
	"potlid": {"name": "Pot Lid Shield", "tier": 1, "rate": 1.5, "dmg": 2.6, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.2, "kind": "swing", "col": "#b8c4d0", "r": 8.0, "melee": true, "swing": {"r": 70.0, "arc": 1.8}, "knock": 2.5, "guard": {"r": 80.0, "arc": 2.2, "max": 12, "ret": 2.5, "slow": 0.7}, "sfx": "clang", "kick": 9.0, "trait": "Hold to block shots in front. Bash to throw them back.", "chip": "MELEE|BLOCKS", "more": "Hold to raise the lid and catch shots from the front; every bash throws them back."},
	"freezer": {"name": "Freezer Burn", "tier": 1, "rate": 3.0, "dmg": 1.0, "speed": 600.0, "spread": 0.04, "count": 1, "life": 0.8, "kind": "pea", "col": "#9fe6ff", "r": 5.5, "freeze": {"n": 3, "t": 1.6, "shatter": 3.0}, "sfx": "pip", "kick": 3.0, "trait": "3 hits freeze a veggie. The next one shatters it.", "chip": "FREEZES"},
	"revolver": {"name": "Spice Rack Revolver", "tier": 2, "rate": 4.0, "dmg": 2.4, "speed": 760.0, "spread": 0.03, "count": 1, "life": 0.8, "kind": "pea", "col": "#e0883a", "r": 5.0, "mag": {"n": 6, "reload": 1.2, "sweet": [0.5, 0.7]}, "sfx": "pew", "kick": 5.0, "trait": "Tap in the gold zone for a perfect reload and a crit.", "chip": "6 SHOTS|RELOAD", "more": "Six hard shots, then reload. Tap fire in the gold zone for a perfect reload and a crit."},
	"spore": {"name": "Spore Puffer", "tier": 2, "rate": 2.4, "dmg": 1.4, "speed": 380.0, "spread": 0.06, "count": 1, "life": 1.1, "kind": "blob", "col": "#9ad04a", "r": 7.0, "spore": {"t": 4.0, "dps": 1.5}, "sfx": "pop", "kick": 3.0, "trait": "Spores eat at veggies and spread to their neighbours.", "chip": "SPREADS"},
	"skillet": {"name": "Hot Streak Skillet", "tier": 2, "rate": 3.5, "dmg": 1.3, "speed": 540.0, "spread": 0.06, "count": 1, "life": 0.9, "kind": "blob", "col": "#ff8a3a", "r": 6.5, "streak": {"max": 30, "mul": 1.2, "burn": 10}, "sfx": "fwoosh", "kick": 4.0, "trait": "The longer your combo, the harder it hits.", "chip": "COMBO POWER", "more": "Feeds on your combo: the longer the streak, the harder it hits. Burns from x10."},
	"toaster": {"name": "Pop-Up Toaster", "tier": 3, "rate": 1.1, "dmg": 3.0, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.5, "kind": "toast", "col": "#e8b060", "r": 9.0, "lob": {"t": 0.5, "h": 80.0, "min": 120.0, "max": 280.0, "r": 30.0}, "hop": {"r": 70.0, "dmg": 2.5}, "sfx": "pop", "kick": 4.0, "trait": "You jump to where the toast lands, with a blast.", "chip": "LOBBED|TELEPORT", "more": "Pops a slice of toast in an arc. Where it lands, you land, with a buttery blast."},
	"sourdough": {"name": "Sourdough Starter", "tier": 3, "rate": 3.0, "dmg": 1.8, "speed": 520.0, "spread": 0.05, "count": 1, "life": 0.9, "kind": "blob", "col": "#f0e0b8", "r": 7.0, "feed": {"per": 0.04, "max": 1.5}, "sfx": "pop", "kick": 3.0, "trait": "+4% damage per kill, up to +150%, this floor.", "chip": "GROWS", "more": "Every veggie it finishes feeds the starter: +4% damage a kill, up to +150%, until the floor ends."},
	"mirror": {"name": "Mirror Glaze Beam", "tier": 5, "rate": 8.0, "dmg": 1.7, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.1, "kind": "ray", "col": "#ff9ad8", "r": 8.0, "beam": {"len": 900.0, "w": 10.0, "bounce": 3, "step": 0.25}, "sfx": "", "kick": 1.0, "trait": "Hits 25% harder after every wall bounce.", "chip": "BEAM|BOUNCES 3", "more": "A glossy beam that bounces off walls 3 times, 25% harder after each bounce."},
	"pantry": {"name": "Pantry Cannon", "tier": 5, "rate": 5.0, "dmg": 3.0, "speed": 600.0, "spread": 0.05, "count": 1, "life": 0.9, "kind": "cookie", "col": "#e8c890", "r": 7.0, "pantry": {"veg": {"bounce": 2}, "greens": {"pierce": 2}, "protein": {"knock": 2.5, "mul": 1.4}, "sweet": {"slow": 1.5}, "spice": {"burn": {"t": 2.5, "dps": 2.0}}}, "sfx": "pop", "kick": 3.0, "trait": "Fires what's in your pantry, each with its own effect.", "chip": "RANDOM AMMO", "more": "Fires what's in your pantry without using it up: veggies bounce, greens pierce, protein knocks back, sweets slow, spice burns."},
	"cookbook": {"name": "Chaos Cookbook", "tier": 5, "rate": 3.0, "dmg": 2.0, "speed": 520.0, "spread": 0.05, "count": 1, "life": 0.9, "kind": "cookie", "col": "#ff3045", "r": 7.0, "chaos": {"mul": 2.2, "evo": 2}, "sfx": "pop", "kick": 3.0, "trait": "Every shot is a random gun, twice as hard.", "chip": "RANDOM GUN", "more": "Every shot comes off a random page: any gun in the game, more than twice as hard, at that gun's own speed."},
	"puppet": {"name": "Puppet Master Ladle", "tier": 5, "rate": 3.0, "dmg": 2.2, "speed": 560.0, "spread": 0.04, "count": 1, "life": 0.9, "kind": "blob", "col": "#c890ff", "r": 7.0, "puppet": {"n": 3, "max": 3, "evo_max": 5, "life": 10.0, "r": 75.0, "pop": 5.0}, "sfx": "pop", "kick": 3.0, "trait": "Veggies it kills fight for you as puppets.", "chip": "MINIONS", "more": "Every veggie the ladle kills joins you as a puppet (up to 3), and three hits tie a tough one on the spot: it follows you and fires a copy of every ladle shot where you aim. After 10 seconds it pops in a blast."},
	"grilled": {"name": "Grilled Cheese Obama Sandwich", "tier": 5, "rate": 1.5, "dmg": 5.0, "speed": 470.0, "spread": 0.03, "count": 1, "life": 0.9, "kind": "cookie", "col": "#ffc23d", "r": 11.0, "explode": {"r": 90.0, "dmg": 3.0, "big": false}, "melt": {"r": 90.0, "t": 5.0, "n": 3, "pop": 14.0, "boss": 0.6}, "sfx": "bonk", "kick": 6.0, "shake": 3.0, "trait": "Coats veggies in cheese. 3 coated veggies pop at once.", "chip": "SLOWS|POP 3", "more": "A whole grilled cheese, thrown hard. Its splash coats veggies in melted cheese and slows them; once 3 are coated, they all pop at once."},
	"brush": {"name": "Sauce Circle Brush", "tier": 5, "rate": 1.6, "dmg": 0.35, "speed": 0.0, "spread": 0.0, "count": 1, "life": 3.0, "kind": "puddle", "col": "#e8442a", "r": 11.0, "brush": {"r": 70.0, "reach": 300.0, "paint": 0.3, "dmg": 7.5, "boss": 2.0, "pool": 2.0, "slow": 0.5, "repeat": 0.5}, "sfx": "", "kick": 0.0, "trait": "Paints a sauce ring round veggies, then it snaps shut.", "chip": "RING ATTACK", "more": "Each stroke paints a ring of hot sauce round the veggies you aim at. It closes a moment later: everything inside takes a big hit, and a stinging, slowing pool is left behind."},
	"michelin": {"name": "Michelin Star Wand", "tier": 5, "rate": 5.0, "dmg": 1.8, "speed": 680.0, "spread": 0.03, "count": 1, "life": 0.8, "kind": "orb", "col": "#ffd23d", "r": 7.0, "stars": {"hits": 10, "max": 3, "pierce": 2, "fork": 2, "fan": 0.32, "burst": {"r": 75.0, "dmg": 2.5}}, "sfx": "tink", "kick": 2.0, "trait": "10 hits without getting hurt earn a star and more power.", "chip": "EARN STARS", "more": "Every 10 hits without getting hurt earn a star (up to 3); a hit costs you one. 1 star: shots pierce. 2: each shot splits in three. 3: veggies it finishes burst into golden stars."},
	"yesterday": {"name": "Yesterday's Special", "tier": 5, "rate": 4.0, "dmg": 2.2, "speed": 600.0, "spread": 0.03, "count": 1, "life": 0.85, "kind": "orb", "col": "#b8a0ff", "r": 8.0, "replay": {"delay": [2.0], "evo": [1.0, 2.0], "touch": 1.5, "every": 0.5, "dash": 3.0}, "sfx": "pop", "kick": 3.0, "trait": "A ghost of you repeats what you did 2 seconds ago.", "chip": "CLONE", "more": "A ghost of you does everything you did 2 seconds ago: it walks your path, fires your shots and cuts through veggies on your dashes."},
	"drum": {"name": "Pots & Pans Drum Kit", "tier": 5, "rate": 4.0, "dmg": 4.5, "speed": 620.0, "spread": 0.04, "count": 1, "life": 0.8, "kind": "orb", "col": "#c8ccd4", "r": 8.0, "beat": {"bpm": 120.0, "win": 0.09, "mul": 3.0, "r": 70.0, "stun": 0.6, "n": 8, "crash": 8.0, "gap": 0.12}, "sfx": "clang", "kick": 3.0, "trait": "Tap on the beat for triple damage.", "chip": "RHYTHM", "more": "One tap, one hit: holding fire doesn't drum. A ring pulses to a beat. Tap right on the beat for a triple-damage DUNG that stuns veggies around the hit; 8 on the beat in a row, a cymbal CRASH hits the whole room."},
	# batch 4: kitchen gadgets
	"grater": {"name": "Cheese Grater", "tier": 1, "rate": 7.0, "dmg": 0.45, "speed": 620.0, "spread": 0.1, "count": 1, "life": 0.55, "kind": "shred", "col": "#ffd34d", "r": 4.0, "shred": {"step": 0.08, "max": 0.4, "t": 4.0}, "sfx": "pip", "kick": 2.0, "trait": "Each hit makes a veggie take 8% more damage, up to 40%.", "chip": "WEAKENS"},
	"timer": {"name": "Kitchen Timer", "tier": 2, "rate": 2.0, "dmg": 1.4, "speed": 560.0, "spread": 0.04, "count": 1, "life": 0.9, "kind": "timer", "col": "#ff6a5e", "r": 6.0, "timer": {"t": 3.0, "die": 0.5, "r": 80.0}, "sfx": "pip", "kick": 3.0, "trait": "DING! After 3 seconds the veggie takes all those hits again.", "chip": "REPEATS HITS", "more": "Sets a 3-second timer on a veggie. DING: it takes every hit it took meanwhile all over again."},
	"bolas": {"name": "String Cheese Bolas", "tier": 2, "rate": 1.6, "dmg": 1.5, "speed": 480.0, "spread": 0.02, "count": 1, "life": 0.9, "kind": "bola", "col": "#f4d070", "r": 6.0, "pierce": 1, "bola": {"w": 110.0, "cut": 2.4, "slow": 1.5}, "sfx": "whir", "kick": 4.0, "trait": "Two cheese balls on a string cut through veggies.", "chip": "SLOWS|CUTS", "more": "Two cheese balls on a string fly apart. The string cuts and slows every veggie it sweeps through."},
	"vacuum": {"name": "Crumb Vacuum", "tier": 3, "rate": 5.0, "dmg": 0.7, "speed": 640.0, "spread": 0.0, "count": 1, "fan": 0.7, "life": 0.9, "kind": "crumb", "col": "#d8b890", "r": 5.0, "vac": {"r": 170.0, "arc": 1.3, "max": 20, "ret": 2.5}, "sfx": "", "kick": 1.0, "trait": "Hold to suck up shots, let go to blow them back.", "chip": "SUCKS SHOTS", "more": "Hold to suck up veggie shots (and nibble veggies) in front. Let go to blow them all back."},
	"flipper": {"name": "Pancake Flipper", "tier": 2, "rate": 1.4, "dmg": 2.6, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.2, "kind": "swing", "col": "#e8c070", "r": 9.0, "melee": true, "swing": {"r": 90.0, "arc": 1.9}, "flip": {"t": 0.9, "mul": 1.5}, "sfx": "whir", "kick": 7.0, "trait": "Flipped veggies can't fight and take 50% more damage.", "chip": "FLIPS UP", "more": "Flips veggies into the air: they can't move or fight, and take 50% more damage till they land."},
	"cooker": {"name": "Slow Cooker", "tier": 3, "rate": 0.3, "dmg": 1.7, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.2, "kind": "pot", "col": "#c8643a", "r": 8.0, "cooker": {"r": 130.0, "life": 6.0, "max": 1, "slow": 0.35, "tick": 0.5, "dist": 150.0}, "sfx": "clang", "kick": 4.0, "trait": "A pot whose steam slows and cooks veggies.", "chip": "SLOWS|ZONE", "more": "Sets down a slow cooker. Veggies and their shots crawl through its steam, and simmer in it."},
	"gingerbread": {"name": "Gingerbread Squad", "tier": 4, "rate": 1.0, "dmg": 2.0, "speed": 230.0, "spread": 0.1, "count": 2, "fan": 0.6, "life": 3.0, "kind": "gingerman", "col": "#c87a3a", "r": 8.0, "homing": 5.0, "explode": {"r": 80.0, "dmg": 3.5, "big": false}, "house": {"life": 7.0, "max": 4, "rate": 0.5, "still": true, "shot": {"key": "gingerbread", "kind": "blob", "col": "#c87a3a", "dmg": 1.3}}, "sfx": "pop", "kick": 3.0, "trait": "Gingerbread men run at veggies and blow up. LEGEND: they leave turrets.", "chip": "MINIONS|EXPLODE", "more": "Two gingerbread men run at the nearest veggies and blow up in a crumbly blast. LEGEND: each blast leaves a little gingerbread house that shoots crumbs."},
	# batch 5: kitchen tricks
	"stinkbomb": {"name": "Stinky Cheese Bomb", "tier": 1, "rate": 0.8, "dmg": 2.0, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.6, "kind": "stinkbomb", "col": "#e8d050", "r": 9.0, "lob": {"t": 0.6, "h": 75.0, "min": 110.0, "max": 300.0, "r": 30.0}, "stink": {"r": 85.0, "t": 3.0, "dps": 0.8, "fear": 2.0, "repeat": 0.5}, "sfx": "pop", "kick": 3.0, "trait": "Veggies in the stink run away and can't fight.", "chip": "SCARES", "more": "Lob a ripe cheese. Veggies in its stink cloud run away for 2 seconds and can't fight back."},
	"cutter": {"name": "Cookie Cutter Shuriken", "tier": 2, "rate": 3.0, "dmg": 1.0, "speed": 620.0, "spread": 0.05, "count": 1, "life": 0.8, "kind": "cutter", "col": "#e8b070", "r": 7.0, "cutter": {"pct": 0.05, "boss": 0.004, "cap": 1.2}, "sfx": "pip", "kick": 2.0, "trait": "Every hit takes 5% of a veggie's health. Great on big ones.", "chip": "% HEALTH", "more": "Spinning cookie cutters. Every hit also takes 5% of a veggie's full health: great against big ones."},
	"saucepan": {"name": "Spill-Over Saucepan", "tier": 2, "rate": 1.2, "dmg": 4.5, "speed": 500.0, "spread": 0.03, "count": 1, "life": 0.8, "kind": "sauce", "col": "#d8442a", "r": 8.0, "spill": {"r": 220.0, "n": 4}, "sfx": "squirt", "kick": 5.0, "trait": "Extra damage from a kill spills onto the next veggie.", "chip": "OVERFLOW", "more": "Heavy sauce shots. Damage left over from a chop spills onto the next veggie, and the next."},
	"dynamo": {"name": "Egg Beater Dynamo", "tier": 2, "rate": 2.0, "dmg": 1.6, "speed": 560.0, "spread": 0.03, "count": 1, "life": 0.8, "kind": "dynamo", "col": "#ffe8a0", "r": 6.0, "dynamo": {"dist": 300.0, "mul": 2.5}, "sfx": "whir", "kick": 3.0, "trait": "The more you move between shots, the harder it hits.", "chip": "MOVE = POWER", "more": "Walking and dashing wind it up for free. The farther you moved since the last shot, the harder it hits."},
	"boiler": {"name": "Double Boiler", "tier": 3, "rate": 2.5, "dmg": 1.7, "speed": 540.0, "spread": 0.03, "count": 1, "life": 0.85, "kind": "boil", "col": "#9fd8ff", "r": 7.0, "echo": {"delay": 0.4, "mul": 0.7}, "sfx": "pip", "kick": 3.0, "trait": "Every shot fires again a split second later.", "chip": "DOUBLE SHOT", "more": "Every shot boils over: a ghost copy fires again from the same spot a split second later."},
	"reduction": {"name": "Reduction Sauce", "tier": 3, "rate": 3.0, "dmg": 2.2, "speed": 540.0, "spread": 0.04, "count": 1, "life": 0.8, "kind": "reduce", "col": "#8a3a5a", "r": 7.0, "reduce": {"n": 3, "t": 6.0, "k": 0.55, "boss": 1.5}, "sfx": "squirt", "kick": 3.0, "trait": "3 hits shrink a veggie to half size and speed.", "chip": "SHRINKS", "more": "3 hits boil a veggie down to half size and half speed. Then just step on it. Bosses only slow down."},
	"cutout": {"name": "Cardboard Chef Cutout", "tier": 3, "rate": 0.25, "dmg": 22.0, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.2, "kind": "pot", "col": "#c89a60", "r": 8.0, "decoy": {"life": 5.0, "hp": 6, "max": 1, "dist": 110.0, "r": 120.0, "stun": 1.5}, "sfx": "clang", "kick": 3.0, "trait": "A cardboard chef veggies attack instead of you.", "chip": "DECOY", "more": "Puts up a cardboard chef. Veggies chase and shoot it instead of you, then it bursts into dazing confetti."},
	"juicer": {"name": "Blood Orange Juicer", "tier": 4, "rate": 4.0, "dmg": 1.5, "speed": 600.0, "spread": 0.04, "count": 2, "fan": 0.15, "life": 0.75, "kind": "juice", "col": "#e8502a", "r": 6.0, "pierce": 1, "juice": {"n": 25}, "sfx": "squirt", "kick": 3.0, "trait": "Twin squirts. LEGEND: every 25 kills heal half a heart.", "chip": "2 PER SHOT|HEALS", "more": "Twin squirts of blood orange. LEGEND: every 25 veggies it chops fill the glass: half a heart back and a 4-second fire-rate rush."},
	# meme weapons (user: "meme weapons")
	"stonks": {"name": "Stonks Soup Ladle", "tier": 3, "rate": 3.2, "dmg": 1.9, "speed": 560.0, "spread": 0.05, "count": 1, "life": 0.9, "kind": "blob", "col": "#3ec85a", "r": 7.0, "stonks": {"per": 0.05, "max": 1.0}, "sfx": "squirt", "kick": 3.0, "trait": "+5% damage per kill. Getting hit loses half of it.", "chip": "GROWS|RISKY", "more": "STONKS: every veggie it chops adds 5% damage, up to double. Getting hit crashes the market: NOT STONKS, half of it gone."},
	"bonk": {"name": "Bonk Baguette", "tier": 2, "rate": 1.4, "dmg": 3.4, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.2, "kind": "swing", "col": "#d89a48", "r": 8.0, "melee": true, "swing": {"r": 80.0, "arc": 1.6}, "knock": 1.5, "bonk": {"stun": 2.0}, "sfx": "bonk", "kick": 9.0, "shake": 3.0, "trait": "BONK! Stuns veggies for 2 seconds.", "chip": "MELEE|STUNS", "more": "BONK! A crusty baguette to the head flattens veggies and leaves them seeing stars for 2 seconds."},
	"aura": {"name": "Aura Farmer Grinder", "tier": 4, "rate": 4.5, "dmg": 1.4, "speed": 640.0, "spread": 0.05, "count": 1, "life": 0.85, "kind": "blob", "col": "#ffd23d", "r": 6.0, "aura": {"per": 100, "max": 1000, "dmg": 14.0, "boss": 25.0}, "sfx": "pip", "kick": 2.0, "trait": "Every kill is +100 aura. LEGEND: at 1000, the whole room is hit.", "chip": "+AURA", "more": "Golden pepper. Every veggie it chops is +100 AURA. LEGEND: at 1000 aura a golden blast hits every veggie in the room."},
	"sadonion": {"name": "Emotional Damage Onion", "tier": 2, "rate": 3.0, "dmg": 1.3, "speed": 520.0, "spread": 0.05, "count": 1, "life": 0.9, "kind": "blob", "col": "#e8c8f0", "r": 7.0, "cry": {"t": 4.0, "dps": 1.6}, "sfx": "squirt", "kick": 3.0, "trait": "Slices make veggies cry: they sting and slow down.", "chip": "SLOWS|STINGS", "more": "EMOTIONAL DAMAGE: onion slices make veggies cry. The tears sting for 4 seconds and slow them down."},
	"skillissue": {"name": "Skill Issue Skillet", "tier": 3, "rate": 1.6, "dmg": 3.2, "speed": 0.0, "spread": 0.0, "count": 1, "life": 0.2, "kind": "swing", "col": "#e8392f", "r": 8.0, "melee": true, "swing": {"r": 78.0, "arc": 2.0}, "bat": true, "issue": {"mul": 3.0, "thorns": 12.0}, "knock": 2.0, "sfx": "clang", "kick": 9.0, "trait": "Sends shots back 3x harder. Whatever bites you gets hit.", "chip": "MELEE|REFLECTS", "more": "SKILL ISSUE: swing to send veggie shots back three times harder, hunting. While you hold it, whatever bites you takes a big hit back."},
	"rizz": {"name": "Rizz Ricotta", "tier": 4, "rate": 3.5, "dmg": 1.6, "speed": 560.0, "spread": 0.05, "count": 1, "life": 0.9, "kind": "blob", "col": "#ff5aa0", "r": 7.0, "rizz": {"n": 3, "t": 4.0, "r": 260.0, "boom": 120.0, "dmg": 9.0}, "sfx": "pop", "kick": 3.0, "trait": "Hearts. LEGEND: a rizzed veggie pulls others in, then blows up.", "chip": "CHARMS", "more": "Cheesy hearts. LEGEND: 3 hearts and a veggie is RIZZED: every veggie near it forgets you and crowds round it, then after 4 seconds it's REJECTED and blows up in hearts."},
	"lag": {"name": "Lag Spike Bagel", "tier": 3, "rate": 5.0, "dmg": 1.7, "speed": 600.0, "spread": 0.06, "count": 1, "life": 0.9, "kind": "blob", "col": "#d8944a", "r": 6.5, "lag": {"t": 1.0, "at": 0.12, "mul": 1.5}, "sfx": "pop", "kick": 2.0, "trait": "Bagels freeze in mid-air, then all fly at once.", "chip": "DELAYED", "more": "LAG! Bagels freeze in mid-air for up to a second, then the whole lot flies at once, faster."},
	"ohio": {"name": "Only In Ohio Okra", "tier": 5, "rate": 3.0, "dmg": 2.3, "speed": 540.0, "spread": 0.05, "count": 1, "life": 0.9, "kind": "blob", "col": "#5aa83a", "r": 7.0, "ohio": {"odd": ["giant", "tiny", "bounce", "boomerang", "homing", "boom", "split"], "evo_odd": ["flip", "warp", "seeds"]}, "sfx": "pop", "kick": 3.0, "trait": "Every room gives the okra a new random rule.", "chip": "RANDOM RULE", "more": "ONLY IN OHIO: every room makes a new law for the okra, shown as you walk in: giant, tiny, bouncing, coming back, hunting, exploding or splitting."},
	"hook": {"name": "Ravenous Meat Hook", "tier": 6, "rate": 1.8, "dmg": 6.0, "speed": 820.0, "spread": 0.0, "count": 1, "life": 0.7, "kind": "dart", "col": "#c8323c", "r": 7.0, "pierce": 2, "pull": true, "hunger": {"t": 8.0, "bite": 2, "boss": 0.6}, "sfx": "crack", "kick": 4.0, "trait": "Drags veggies in and rips through them.", "chip": "PULLS IN|KILL OR BLEED", "curse": "Chop a veggie every 8 seconds, or lose a heart."},
	"coinop": {"name": "Coin-Op Cannon", "tier": 6, "rate": 1.4, "dmg": 9.0, "speed": 620.0, "spread": 0.0, "count": 1, "life": 1.0, "kind": "blob", "col": "#ffcf3a", "r": 11.0, "explode": {"r": 90.0, "dmg": 4.0}, "coin": {"broke": 0.2}, "sfx": "boom", "kick": 6.0, "trait": "The hardest single shot in the game.", "chip": "HUGE DAMAGE|COSTS TIPS", "more": "The hardest single shot in the kitchen: a golden coin that blows up.", "curse": "Every shot costs a tip."},
	"spoil": {"name": "Spoiled Milk Sprayer", "tier": 6, "rate": 7.0, "dmg": 0.6, "speed": 520.0, "spread": 0.14, "count": 1, "life": 0.6, "kind": "blob", "col": "#d8e8b0", "r": 5.0, "spoil": {"t": 5.0, "dps": 2.0, "jump": 150.0, "every": 1.0}, "sfx": "squirt", "kick": 1.0, "trait": "Rot jumps from veggie to veggie.", "chip": "ROT SPREADS|NO HEALING", "more": "Sour milk. Veggies it hits go off, and the rot jumps from veggie to veggie.", "curse": "Nothing heals you while you carry it."},
	"lantern": {"name": "Blackout Lantern", "tier": 6, "rate": 2.6, "dmg": 2.6, "speed": 560.0, "spread": 0.04, "count": 1, "life": 0.9, "kind": "blob", "col": "#7a5cff", "r": 8.0, "pierce": 1, "dark": {"r": 200.0, "mul": 2.0}, "sfx": "pop", "kick": 2.0, "trait": "Veggies in the dark take double damage.", "chip": "x2 IN THE DARK|DARK ROOM", "more": "A violet flame that eats the light. Every veggie in the dark takes double damage from you.", "curse": "The room goes dark around you."},
	"peeler": {"name": "Possessed Peeler", "tier": 6, "rate": 9.0, "dmg": 0.9, "speed": 760.0, "spread": 0.05, "count": 1, "life": 0.8, "kind": "dart", "col": "#9be86a", "r": 4.5, "possessed": {"r": 640.0, "every": 15.0, "warn": 0.8, "t": 2.0, "n": 12, "ring": 260.0, "speed": 230.0}, "sfx": "pip", "kick": 1.0, "trait": "It aims and fires by itself, fast.", "chip": "AUTO FIRE|ATTACKS YOU", "curse": "You can't aim it, and every 15 seconds it attacks you."},
	"doughball": {"name": "Snowball Dough", "tier": 4, "rate": 0.9, "dmg": 3.0, "speed": 360.0, "spread": 0.0, "count": 1, "life": 2.5, "kind": "wheel", "col": "#f2dcaa", "r": 10.0, "pierce": 99, "snow": {"grow": 0.2, "dmg": 0.15, "max": 12, "burst_r": 70.0, "per_r": 12.0, "burst_dmg": 3.0, "per": 1.2, "seeds": 2, "seed_dmg": 1.5}, "sfx": "bonk", "kick": 5.0, "trait": "A rolling dough ball. LEGEND: it grows with every veggie it grabs.", "chip": "PIERCES|GROWS", "more": "A ball of dough that rolls through everything. LEGEND: every veggie it chops sticks to it and it grows; at a wall it bursts, and the stuck veggies fly out."},
	"portal": {"name": "Portal Waffles", "tier": 4, "rate": 2.4, "dmg": 1.8, "speed": 620.0, "spread": 0.04, "count": 1, "life": 0.9, "kind": "blob", "col": "#f0b050", "r": 7.0, "portal": {"r": 32.0, "t": 12.0, "place": 0.45, "spread": 0.12}, "sfx": "pop", "kick": 2.0, "trait": "LEGEND: shots into one portal come out the other, twice.", "chip": "PORTALS", "more": "Waffles. LEGEND: the first two open a blue and an orange portal. Every shot of yours that flies into one comes out of the other, twice, and veggies that walk in come out the other side."},
	"fusion": {"name": "Fusion Cuisine Wok", "tier": 5, "rate": 1.1, "dmg": 4.0, "speed": 520.0, "spread": 0.03, "count": 1, "life": 0.6, "kind": "blob", "col": "#9ff0ff", "r": 9.0, "lob": {"t": 0.55, "h": 85.0, "min": 110.0, "max": 300.0, "r": 40.0}, "fusion": {"pool": {"r": 80.0, "t": 6.0, "dps": 1.2, "repeat": 0.5, "slow": 0.6, "burn": 1.5}, "steam": {"r": 140.0, "dmg": 9.0}, "shatter": {"r": 120.0, "dmg": 8.0, "stun": 1.2}, "overload": {"n": 4, "r": 260.0, "dmg": 5.0}, "fuse": {"r": 180.0, "dmg": 18.0}}, "sfx": "zap", "kick": 5.0, "trait": "Fire, ice, then lightning. Mix them for combos.", "chip": "3 ELEMENTS", "more": "Toss a wok of fire, ice, then lightning, in turn. Each leaves a pool on the floor; land a different element on a pool and they react: fire+ice STEAM BLAST, ice+lightning SHATTER (freezes), fire+lightning OVERLOAD (chain lightning)."},
	"protein": {"name": "Protein Shaker", "tier": 5, "rate": 4.0, "dmg": 1.5, "speed": 600.0, "spread": 0.05, "count": 1, "life": 0.85, "kind": "blob", "col": "#ffb27a", "r": 6.5, "gains": {"per": 1.0, "max": 100.0, "t": 6.0, "evo_t": 10.0, "punch": {"r": 96.0, "arc": 1.9, "dmg": 9.0, "rate": 3.0}, "wave": {"r": 110.0, "dmg": 5.0}}, "sfx": "pop", "kick": 2.0, "trait": "Every hit is +1. At 100 you get huge and untouchable.", "chip": "GET SWOLE", "more": "Scoops of protein. Every hit is +1 GAINS; at 100 you go SWOLE for 6 seconds: bigger, untouchable, and your shots become punches that send veggies flying."},
	"tipflip": {"name": "Tip Flipper", "tier": 2, "rate": 2.0, "dmg": 3.4, "speed": 760.0, "spread": 0.02, "count": 1, "life": 0.8, "kind": "coin", "col": "#ffd23d", "r": 6.0, "tip": true, "sfx": "coin", "kick": 4.0, "trait": "Hits hard. Pick the coin back up where it lands.", "chip": "USES TIPS", "more": "Flips a tip instead of using energy. Hits hard, and the coin lands where it stops: go get it back."},
}

## What a fortune cookie can hide; each shot merges one of these into its weapon.
const FORTUNES = [
	{"crit": 1.0, "col": "#ffdf5a"},
	{"explode": {"r": 70.0, "dmg": 2.5}, "col": "#ff7a2f"},
	{"slow": 2.0, "col": "#7fd0ff"},
	{"burn": {"t": 2.5, "dps": 1.2}, "col": "#ff5a3c"},
	{"chain": {"n": 3, "r": 170.0, "mul": 0.7}, "col": "#9ff0ff"},
	{"homing": 7.0, "col": "#c9a8ff"},
	{"stun": 1.0, "col": "#f4f4f4"},
	{"coin": true, "col": "#ffd23d"},
]
const MEATBALL = {"kind": "blob", "col": "#9a5530", "r": 7.0, "life": 1.3, "homing": 3.5}

const EXTRA_SHOT_DMG = 0.2    # (was 0.35, user: too strong) each extra projectile adds this share of a shot; its crits, fire, zaps and coins roll at a share too (Bullet.luck), so they are not doubled each extra projectile (Extra Portion, Pancake Stack, Popcorn Party) adds this share of a shot, not a whole one (user: too strong)
const MOVE_MUL = 1.25   # every chef walks this much faster than the speed on their card (user: walking felt slow)
const CHARS = {
	"gusto": {"name": "Gusto", "title": "The Head Chef", "col": "#ef4b3f", "hp": 6, "speed": 230.0, "weapon": "ketchup", "ult_cost": 75.0,
		"passive": "Head Chef: carries 3 weapons instead of 2.", "ult": "Order Up!", "ult_desc": "Slams a giant frying pan. Huge damage all around him and nearby bullets are wiped away."},
	"rosa": {"name": "Rosa", "title": "The Pastry Ace", "col": "#ff6fa8", "hp": 6, "speed": 245.0, "weapon": "cream", "ult_cost": 155.0,
		"passive": "Sweet Tooth: power-ups last 50% longer.", "ult": "Sugar Rush", "ult_desc": "6 seconds of triple fire rate, extra speed, and nothing can hurt her."},
	"brutus": {"name": "Brutus", "title": "The Butcher", "col": "#b8363a", "hp": 8, "speed": 205.0, "dmg_mul": 1.2, "weapon": "cleaver", "ult_cost": 125.0,
		"passive": "Thick Skin: +1 heart and +20% damage, but a little slower.", "ult": "Cleaver Storm", "ult_desc": "Four giant cleavers spin around him for 7 seconds, shredding veggies and blocking bullets."},
	"yuki": {"name": "Yuki", "title": "The Sushi Master", "col": "#3a6ad6", "hp": 4, "speed": 255.0, "dash_cd": 0.45, "weapon": "chopstick", "ult_cost": 80.0,
		"passive": "Shadow Step: a quicker dash that slices veggies you pass through.", "ult": "Omakase", "ult_desc": "Blinks between up to 8 enemies, slicing each one, then reappears where she started."},
	"nonna": {"name": "Nonna Pepa", "title": "The Grandma", "col": "#9b7fd1", "hp": 6, "speed": 220.0, "weapon": "pepper", "ult_cost": 115.0, "belt": ["heal"],
		"passive": "Grandma's Remedy: health potions heal twice as much. Starts with one.", "ult": "Sunday Feast", "ult_desc": "Heals 1 heart and sets down a pot that fires meatballs at veggies for 9 seconds."},
	"coco": {"name": "Coco", "title": "The Chocolatier", "col": "#d9894a", "hp": 6, "speed": 235.0, "weapon": "cocoa", "ult_cost": 120.0,
		"passive": "Comfort Food: the whole team heals half a heart after every cleared room.", "ult": "Caramel Glaze", "ult_desc": "Glazes every veggie in the room: stuck for 3.5 seconds and taking 50% more damage."},
	"mei": {"name": "Mei", "title": "The Wok Master", "col": "#2fb38a", "hp": 6, "speed": 240.0, "weapon": "stirfry", "ult_cost": 110.0,
		"passive": "Wok Toss: her shots bounce off walls one extra time.", "ult": "Wok Tornado", "ult_desc": "A blazing tornado spins for 6 seconds, pulling veggies in and scorching them."},
	"fizz": {"name": "Dr. Fizz", "short": "Fizz", "title": "The Mad Scientist", "col": "#4fb8e8", "hp": 6, "speed": 230.0, "weapon": "foam", "ult_cost": 120.0,
		"passive": "Cold Hands: every shot he lands slows the veggie down.", "ult": "Liquid Nitrogen", "ult_desc": "Freezes every veggie in the room solid for 4 seconds, shatters their shots, and slows a boss to half speed."},
	"pip": {"name": "Pip", "title": "The Apprentice", "col": "#ffb020", "hp": 4, "speed": 260.0, "r": 10.0, "weapon": "olive", "ult_cost": 110.0,
		"passive": "Tip Magnet: small, quick and hard to hit, and coins and orbs fly to him from far away.", "ult": "Food Fight", "ult_desc": "Three little helpers join in for 8 seconds, chasing veggies and pelting them with meatballs."},
	"tex": {"name": "Tex", "title": "The Pitmaster", "col": "#b8742e", "hp": 6, "speed": 225.0, "weapon": "bbq", "ult_cost": 115.0,
		"passive": "Smokehouse: his shots can set veggies on fire, and burning veggies take 25% more damage.", "ult": "Smoke Out", "ult_desc": "Hickory smoke follows him for 6 seconds: veggies inside turn on each other and smolder, and their shots fizzle out."},
}
# Melee: every chef swings a kitchen tool at any veggie in reach, by itself and for free. Each hit gives back
# MELEE_ENERGY, so a chef who dropped the free starter and ran dry can fight its way back.
const MELEE = {"gusto": {"name": "Frying Pan", "sfx": "bonk"}, "rosa": {"name": "Rolling Pin", "sfx": "bonk"},
	"brutus": {"name": "Meat Cleaver", "sfx": "slice"}, "yuki": {"name": "Chef's Knife", "sfx": "slice"}, "nonna": {"name": "Wooden Spoon", "sfx": "bonk"},
	"coco": {"name": "Whisk", "sfx": "bonk"}, "mei": {"name": "Wok Spatula", "sfx": "bonk"},
	"tex": {"name": "Grill Tongs", "sfx": "bonk"}, "fizz": {"name": "Stirring Rod", "sfx": "bonk"}, "pip": {"name": "Ladle", "sfx": "bonk"}}
const NITRO_T = 4.0       # Dr. Fizz's Liquid Nitrogen

## The name on a chef card or a co-op tag ("Nonna", "Fizz").
static func short_name(id: String) -> String:
	var c: Dictionary = CHARS[id]
	return c.get("short", c.name.split(" ")[0])
const SMOKE_R = 190.0     # Tex's Smoke Out cloud
const TORNADO_R = 230.0   # Mei's Wok Tornado pulls veggies from this far
const GLAZE_T = 3.5     # Coco's Caramel Glaze: veggies stuck this long, taking GLAZE_DMG x damage (a boss only takes the extra damage)
const GLAZE_DMG = 1.5
const MELEE_DMG = 3.0       # x the chef's damage, +25% per kitchen
const MELEE_CD = 0.45
const MELEE_REACH = 34.0    # px between the chef's chest and the veggie's edge
const MELEE_ENERGY = 4.0
## The Back Kitchen, the lobby before a run: [id, tile x, tile y, tiles wide] of each station (all solid). The hatch
## down to floor 1 is top centre; the workbench stands in the middle.
## Where each chef in D.CHAR_ORDER idles in the lobby (tile units, feet); the one being played leaves its spot empty.
const LOBBY_SPOTS = [[6.4, 3.2], [12.3, 6.5], [5.6, 5.0], [13.4, 5.0], [5.6, 7.4], [13.4, 7.4], [1.6, 6.6], [17.4, 6.6], [2.0, 11.5], [17.0, 11.5]]
const STATIONS = [["chefs", 3, 3, 1], ["wardrobe", 3, 6, 1], ["pets", 3, 9, 1], ["kitchen", 15, 3, 1], ["codex", 15, 6, 1],
	["trophies", 15, 9, 1], ["bench", 9, 6, 3], ["resto", 9, 10, 1], ["cloche", 11, 3, 1]]
const STATION_INFO = {
	"chefs": {"name": "Chef Board", "col": "#8fdcc8", "tag": "PICK YOUR CHEF", "desc": "Swap chefs, set the Spice, read their stories."},
	"wardrobe": {"name": "Wardrobe", "col": "#ff8ad8", "tag": "OUTFITS", "desc": "Buy an outfit once, wear it on any chef."},
	"pets": {"name": "Pet Basket", "col": "#ffd23d", "tag": "PETS", "desc": "Pick the pet that comes along, or adopt a new one."},
	"kitchen": {"name": "Upgrades", "col": "#4fb3ff", "tag": "KITCHEN UPGRADES", "desc": "Spend stars on bonuses for every run."},
	"codex": {"name": "Codex", "col": "#ef4b3f", "tag": "WEAPONS, VEGGIES, DISHES", "desc": "Everything you've found so far."},
	"trophies": {"name": "Trophies", "col": "#ffcf4a", "tag": "TROPHY SHELF", "desc": "Goals that pay stars."},
	"resto": {"name": "Tip Jar", "col": "#ffd23d", "tag": "YOUR RESTAURANT", "desc": "Every dish you've cooked is on the menu. Ghosts eat here while you're away and leave stars."},
	"cloche": {"name": "Golden Cloche", "col": "#ffd23d", "tag": "LIFT THE LID", "desc": "Spend stars on a pull: legendary skins, pets, golden decor and snacks."},
	"bench": {"name": "Workbench", "col": "#ffc23d", "tag": "BUILD A WEAPON  ·  ONE RUN", "desc": "Build a weapon you've found for stars. Your next run starts with it."},
}
## The restaurant (the lobby's dining room): every dish in the Cookbook is on the menu; ghost customers eat while
## you're away and fill the tip jar with stars (Meta.resto_waiting), up to RESTO_CAP hours' worth. Decor adds to it.
const RESTO_RATE = 0.3     # stars an hour for each dish on the menu
const RESTO_CAP = 8.0      # hours of tips the jar holds
const DECOR_BONUS = 0.15   # each piece of decor: +15% tips
const DECOR = {
	"cloths": {"name": "Checkered Tablecloths", "cost": 60},
	"plants": {"name": "Potted Plants", "cost": 80},
	"lights": {"name": "String Lights", "cost": 120},
	"sign": {"name": "Neon OPEN Sign", "cost": 200},
}
const RESTO_TABLES = [[6.5, 8.7], [12.5, 8.7], [6.5, 11.0], [12.5, 11.0], [9.5, 8.4]]   # tile centres, filled as the menu grows (a table per 3 dishes)
const CRAFT_STARS = [10, 20, 35, 55, 80, 120, 999]   # the workbench, by rarity
const CRAFT_FINDS = [1, 2, 3, 4, 5, 6, 99]   # runs a weapon must be found in before the workbench can build it, by rarity (user)
## The Store: real money through Google Play (scripts/billing.gd). The ids are the Play Console product ids. "give" is
## what one buys; "once" items are kept for good (Play restores them on a new phone), the rest are used up and can be
## bought again. Prices follow mobile norms (user: tune them to what players buy): a cheap starter offer once, for 48
## hours after the first run; star packs that give more per dollar the bigger they are, the middle one marked popular;
## cosmetics at $2.99; the Phoenix Heart down from $9.99 (too much for one thing).
const STORE = {
	"starter_pack": {"short": "500 ★ + Skin Ticket + Design Card", "name": "Starter Pack", "price": "$1.99", "desc": "500 stars, a Legendary Skin Ticket and a Design Card. Once only, for 48 hours.", "icon": "chest_treasure", "give": {"stars": 500, "tickets": 1, "cards": 1}, "once": true, "tag": "WORTH $6", "offer": true},
	"monthly_card": {"short": "100 ★ a day + a free pull", "name": "Monthly Card", "price": "$4.99", "desc": "For 30 days: 100 stars each day you open the lobby, and an extra free pull at the Golden Cloche each day. Buying again adds 30 days.", "icon": "cloche", "give": {"card_days": 30}, "tag": "3,000 ★ + 30 PULLS"},
	"stars_s": {"short": "300 ★", "name": "Pocket of Stars", "price": "$0.99", "desc": "300 stars for chefs, upgrades and skins.", "icon": "slot_star", "give": {"stars": 300}},
	"stars_m": {"short": "1,800 ★", "name": "Bag of Stars", "price": "$4.99", "desc": "1,800 stars: 20% more per dollar.", "icon": "chest_room", "give": {"stars": 1800}, "tag": "MOST POPULAR"},
	"stars_l": {"short": "4,200 ★", "name": "Chest of Stars", "price": "$9.99", "desc": "4,200 stars: 40% more per dollar.", "icon": "chest_boss", "give": {"stars": 4200}, "tag": "BEST VALUE"},
	"skin_ticket": {"short": "Any legendary skin, free", "name": "Legendary Skin Ticket", "price": "$2.99", "desc": "Take any legendary skin in the Wardrobe for free.", "icon": "station_wardrobe", "give": {"tickets": 1}},
	"design_card": {"short": "Unlock any weapon for good", "name": "Design Card", "price": "$0.99", "desc": "Unlocks one weapon at the Workbench for good, even one you've never found. Then build it for stars whenever you like.", "icon": "station_bench", "give": {"cards": 1}},
	"chef_pass": {"short": "This season's gold track", "name": "Chef's Pass", "price": "$4.99", "desc": "This season's gold track: a legendary skin at tier 30, 14 Golden Cloche pulls, 2 Design Cards and 1,920 stars as you play. Gifts on tiers already reached come at once.", "icon": "station_wardrobe", "give": {"pass": true}, "tag": "WORTH $15"},
	"phoenix_heart": {"short": "Revive once every run, forever", "name": "Phoenix Heart", "price": "$4.99", "desc": "Forever: once every run, when you fall you rise again with full hearts.", "icon": "perk_second", "give": {"phoenix": true}, "once": true},
}
const STARTER_HOURS = 48
## The 7-day login calendar (menu.show_login, on the first lobby of a day): day i's gift; a missed day doesn't reset it.
const LOGIN = [{"stars": 100}, {"snack": 1}, {"stars": 150}, {"snack": 2}, {"stars": 200}, {"stars": 250}, {"pull": 1}]
## The Chef's Pass (menu.show_pass): a PASS_DAYS season (UTC days) of PASS_TIERS tiers. Every star a run earns (before an
## ad doubles it) is Pass XP, PASS_XP a tier. Each tier gives a free gift and, with the season's "chef_pass" bought, a
## gold one, paid the moment it's reached (Meta.pass_add). The last gold gift is the season's legendary skin (pass_skin,
## an existing one in turn: user, no new art), or a Skin Ticket when that skin is owned.
const PASS_DAYS = 30
const PASS_TIERS = 30
const PASS_XP = 100
static func pass_gift(gold: bool, t: int) -> Dictionary:   # t: 1..PASS_TIERS
	if not gold: return {"snack": 1} if t % 5 == 0 else {"stars": 40 + 10 * (t / 10)}
	if t == PASS_TIERS: return {"skin": true}
	if t % 10 == 0: return {"card": 1}
	if t % 5 == 0: return {"pull": 2}
	if t % 3 == 0: return {"pull": 1}
	return {"stars": 120}

static func pass_skin(season: int) -> String:
	var ks: Array = SKINS.keys(); ks.sort()
	return ks[season % ks.size()]

const CARD_STARS = 100   # the Monthly Card: stars each day it runs (claimed in the lobby, main.open_lobby)
## Star packs (a STORE item giving stars, not "once") give double the first time each is bought (Meta.doubled).

## The Golden Cloche (lobby station, menu.show_cloche): spend stars to lift the lid on a prize. It's a paid loot box
## (stars are sold), so every chance is shown on its Odds screen before a pull, a 10-pull holds an Epic or better, and a
## legendary skin comes by pull CLOCHE_PITY at the latest. Legendary skins come only from here or a Skin Ticket (user).
## "tier" indexes RARITY (its colour is the reveal's glow). A prize you already own all of pays "dup" stars instead.
const CLOCHE_COST = 150
const CLOCHE_TEN = 1350
const CLOCHE_PITY = 40       # pulls since the last legendary skin: this one is a skin for sure
const CLOCHE_AD_HOURS = 6.0  # a free pull for a rewarded ad, this often (and one free pull a day)
const CLOCHE = [   # weights are percent: they sum to 100
	{"id": "skin", "w": 2.0, "tier": 4, "name": "Legendary Skin", "dup": 1500},
	{"id": "card", "w": 3.0, "tier": 3, "name": "Design Card"},
	{"id": "decor", "w": 5.0, "tier": 3, "name": "Golden Decor", "dup": 300},
	{"id": "pet", "w": 6.0, "tier": 2, "name": "Pet", "dup": 150},
	{"id": "snack3", "w": 24.0, "tier": 2, "name": "3 Snacks"},
	{"id": "snack", "w": 60.0, "tier": 0, "name": "1 Snack"},
]
## Snacks (from the Golden Cloche): one is eaten at the start of a run (not daily or story runs), the one packed in the
## Cloche screen, while any are left.
const SNACKS = {
	"stew": {"name": "Hearty Stew", "desc": "+1 max heart this run.", "icon": "dish_stew", "col": "#ff8a9a"},
	"head": {"name": "Head Start", "desc": "Start the run with a Rare weapon or better.", "icon": "dish_mixed_grill", "col": "#4fb3ff"},
	"tip": {"name": "Golden Tip", "desc": "Double the stars at the end of this run.", "icon": "dish_layer_cake", "col": "#ffd23d"},
	"fork": {"name": "Lucky Fork", "desc": "The first chest you open gives an Epic weapon or better.", "icon": "dish_ramen", "col": "#c06bff"},
}
## Golden decor for the restaurant: only from the Golden Cloche. Each adds DECOR_BONUS tips like the bought decor
## (both live in Meta.resto.decor) and shows in the lobby (entity_view._draw_gold_decor).
const GOLD_DECOR = {
	"chandelier": {"name": "Golden Chandelier"},
	"fountain": {"name": "Coin Fountain"},
	"statue": {"name": "Golden Chef Statue"},
	"carpet": {"name": "Royal Carpet"},
	"piano": {"name": "Golden Piano"},
	"trophy": {"name": "Giant Golden Cloche"},
}
const OVERTIME_HP = 0.12      # Overtime: veggie and boss health +x for each wave cleared
const OVERTIME_REST = 3.5     # Overtime from the title: seconds to loot after each wave
const OVERTIME_BOSS = [0.35, 0.55, 0.8]   # ...and its first bosses' health, x a run's: they come after 3 waves, not 3 floors
const OVERTIME_STARS = 3      # Overtime: stars for each wave cleared
const RUN_STARS = 0.75   # end-of-run stars, x this (user: stars should be worth more now they buy pulls)


const CHAR_ORDER = ["gusto", "rosa", "brutus", "yuki", "nonna", "coco", "mei", "tex", "fizz", "pip"]
const UNLOCKS = {
	"rosa": {"cost": 40},
	"brutus": {"cost": 60},
	"yuki": {"cost": 80},
	"nonna": {"cost": 100},
	"coco": {"cost": 150},
	"mei": {"cost": 130},
	"tex": {"cost": 160},
	"fizz": {"cost": 180},
	"pip": {"cost": 140},
}
# Chef stories: one mission per chef, beaten at the 3 STORY_LV levels in order. Each win opens the next
# chapter of the chef's past (a locked chef is still bought with stars). Story runs are solo, played as that chef
# (even a locked one). "key" = what the mission counts (game.story_add / game._story_kill).
const STORY_LV = [{"name": "Apprentice", "spice": 0}, {"name": "Sous Chef", "spice": 2}, {"name": "Head Chef", "spice": 4}]
const STORIES = {
	"gusto": {"key": "pan", "goal": [10, 16, 24], "text": "Flatten %d veggies with Order Up!", "hud": "FLATTENED", "chapters": [
		{"title": "Three Pans, Two Hands", "text": "Gusto grew up in the back of The Greasy Spoon, between the deep fryer and the dish pit. Too short to reach the stove, he cooked standing on a tower of frying pans. One day the tower fell, and he caught all three pans at once. He has cooked with three of everything ever since. Nobody knows how, since he only has two hands. Nobody asks."},
		{"title": "Order Up!", "text": "At sixteen, Gusto ran the dinner rush alone after the whole staff got sick from a very suspicious salad. Two hundred orders. One cook. He yelled \"ORDER UP!\" so loud that the plates leapt off the counter and landed in front of the right customers. The Greasy Spoon got its first five-star review. The salad bar went very, very quiet."},
		{"title": "The Salad Bar Remembers", "text": "The night King Cabbage crowned himself, his first royal order was to lock Gusto out of his own kitchen. Gusto went home, took his grandma's biggest frying pan down from the wall, and walked back in through the front door. Now every veggie in town knows what \"Order up!\" means. It means duck."}]},
	"rosa": {"key": "rush", "goal": [10, 16, 24], "text": "Chop %d veggies during a Sugar Rush", "hud": "SUGAR RUSH CHOPS", "chapters": [
		{"title": "Licking the Spoon", "text": "Little Rosa was never allowed to lick the spoon. So she licked the whole mixing bowl. Then the frosting bag. Then the sprinkle jar. Her parents found her zooming laps around the bakery ceiling, buzzing like a hummingbird. The doctor called it a sugar rush. Rosa called it Tuesday."},
		{"title": "The Wedding Cake Incident", "text": "For her first real job, Rosa baked a twelve-tier wedding cake in eleven minutes flat. The bride cried. The groom cried. The oven, honestly, also cried. Every bakery in the city begged her to join them. Rosa only wanted one thing: the keys to the Frozen Pantry, where the best butter in the world is kept."},
		{"title": "Brain Freeze", "text": "Then Sundae Supreme froze the Pantry solid, took every stick of butter hostage and banned every dessert except ice cream. No cakes. No pies. No cookies. Rosa ate a whole box of donuts in the parking lot, counted to three and kicked the door down. Nothing can hurt you when you're moving that fast. She checked."}]},
	"brutus": {"key": "swat", "goal": [15, 25, 40], "text": "Swat %d veggie shots with Cleaver Storm", "hud": "SHOTS SWATTED", "chapters": [
		{"title": "The Big Baby", "text": "Brutus was the biggest baby the town hospital had ever seen, and he was born holding a spoon. By ten he could carry a side of beef on each shoulder. By twelve he was the butcher's apprentice. By thirteen he was the butcher. Nobody argued. Nobody wanted to."},
		{"title": "The Ceiling Fan", "text": "His shop had one rule: nobody touches the cleavers. Brutus practiced spinning four of them at once, round and round like a ceiling fan. It kept the shop cool in summer, kept the flies very respectful, and once sliced a falling pickle jar into a perfectly good salad."},
		{"title": "Thick Skin", "text": "When the veggies rose up, they pelted Brutus with peas, seeds and sprinkles for a whole week. He didn't notice. \"Thought it was raining,\" he said. When he finally did notice, he got out the four cleavers. Now he spins them just to keep the noise down."}]},
	"yuki": {"key": "slice", "goal": [25, 40, 60], "text": "Slice %d veggies by dashing through them", "hud": "DASH SLICES", "chapters": [
		{"title": "The Silent Kitchen", "text": "Yuki trained in a sushi bar so quiet you could hear the rice settle. Her master made her slice cucumbers blindfolded, on one foot, during a thunderstorm. \"Faster,\" he said. So she got faster. In the end she was so fast the cucumbers didn't notice they were sliced until lunchtime."},
		{"title": "Omakase", "text": "Omakase means \"I leave it to you.\" Customers would sit down, say nothing at all, and Yuki would vanish. A heartbeat later she was back, with eight perfect plates on the counter. Nobody ever saw her move. One regular swore she was secretly twins. She is not twins. Probably."},
		{"title": "Shadow Step", "text": "When the veggies took the kitchens, Yuki's knives were locked inside. She walked in anyway. The veggies say she moves like a shadow and leaves nothing behind but neat little slices. The veggies are correct."}]},
	"nonna": {"key": "pot", "goal": [8, 14, 20], "text": "Finish off %d veggies with the Sunday Feast pot", "hud": "FED TO THE POT", "chapters": [
		{"title": "Nine Grandchildren", "text": "Nonna Pepa raised nine grandchildren, four dogs and a goat named Linguine. Nobody in her house ever went to bed hungry, and nobody ever left her table without a second plate. Or a third. Saying \"I'm full\" in Nonna's kitchen was the only crime, and the punishment was more meatballs."},
		{"title": "Grandma's Remedy", "text": "Nonna's secret soup can cure anything: colds, heartbreak, bad grades and once, somehow, a flat tire. The recipe is on a card in her apron pocket. Many have tried to steal it. Every one of them got a wooden spoon across the knuckles, and then a bowl of soup."},
		{"title": "Sunday Feast", "text": "When Chili Con Carnage set the Inferno Grill ablaze, he made one terrible mistake: he burned Nonna's Sunday sauce. Forty years that pot had been simmering. Forty years! She rolled up her sleeves, filled the pot with meatballs and said the scariest words in any language: \"Sit down. Eat.\""}]},
	"coco": {"key": "glaze", "goal": [10, 16, 24], "text": "Chop %d veggies while they're glazed", "hud": "GLAZED CHOPS", "chapters": [
		{"title": "Warm Hands", "text": "Coco grew up above a tiny chocolate shop with a broken heater and the warmest hands in town. Chocolate melted the second she touched it, so she learned to work fast: temper, swirl, glaze, done, before a single drop could fall. Her truffles made grumpy grown-ups smile and grumpy kids hug their sisters."},
		{"title": "Comfort Food", "text": "On the worst day of anyone's life, Coco shows up with a little box of chocolates. Lost your job? Truffle. Lost your dog? Two truffles. Lost a fistfight to a broccoli? She'll patch up the whole team after every room, no questions asked. Nobody hired her to do it. She just does."},
		{"title": "A Sticky Situation", "text": "The veggies made the mistake of storming her shop. Coco tipped over a vat of hot caramel and they were stuck there for good. Well, for three and a half seconds, which turned out to be plenty. Now she glazes every veggie she meets. \"It's not mean,\" she insists. \"It's dessert.\""}]},
	"mei": {"key": "bank", "goal": [12, 20, 30], "text": "Chop %d veggies with shots that bounced off a wall", "hud": "BANK SHOTS", "chapters": [
		{"title": "The Night Market", "text": "Mei learned to cook at a night-market stall with one wok, one burner and a line of hungry people around the block. The secret, her uncle said, is the toss: up, flip, catch. Mei got so good that her noodles bounced off the awning, the lamppost and a passing bicycle, and still landed in the bowl."},
		{"title": "Breath of the Wok", "text": "Real wok cooks chase wok hei, the smoky breath of the wok. Mei chased it so hard she spun her wok fast enough to whip up a tiny fire tornado. It cooked forty orders at once. It also cooked the awning. Her uncle made her practice in the parking lot after that."},
		{"title": "Bounce Back", "text": "When the veggies took the kitchens, they hid behind the walls and thought they were safe. Mei laughed. To her, a wall is just a second chance to hit something. Every shot she fires comes back for seconds."}]},
	"tex": {"key": "burn", "goal": [15, 25, 40], "text": "Chop %d veggies while they're on fire", "hud": "WELL DONE", "chapters": [
		{"title": "Low and Slow", "text": "Tex grew up on a ranch where barbecue was a religion and his granddaddy was the preacher. \"Low and slow, boy,\" Granddaddy said every single day for eighteen years. Tex was nineteen before he found out that wasn't actually his name."},
		{"title": "Hickory Secrets", "text": "His smokehouse made the best brisket in three counties. The secret was hickory smoke so thick you could lean on it. Folks said one whiff could make two cowboys quit a fistfight and share a plate. Tex said that's just good manners and good meat."},
		{"title": "Fight Fire with Fire", "text": "Chili Con Carnage thought he owned fire. Then a man in a cowboy hat strolled into the Inferno Grill, tipped his hat and lit the chili's whole crew up like the Fourth of July. \"Son,\" Tex said, \"you don't bring a pepper to a barbecue.\""}]},
	"fizz": {"key": "frost", "goal": [8, 14, 20], "text": "Shatter %d frozen veggies", "hud": "SHATTERED", "chapters": [
		{"title": "Three Doctorates", "text": "Dr. Fizz has three doctorates: chemistry, physics and Advanced Snacking, which he printed himself. He believes every dish can be improved with science. So far that includes popcorn that explodes twice, soup that glows and a sandwich that is technically a gas."},
		{"title": "Cold Hands", "text": "An accident with a tank of liquid nitrogen left Dr. Fizz with hands that never warm up. Handshakes are awkward. Gloves don't help. But everything he touches slows right down, which is very handy when your ingredients keep trying to run away."},
		{"title": "Snap Freeze", "text": "Le Grand Fromage offered him a deal: join the veggie revolution and get the lab of his dreams. Dr. Fizz thought it over, then flash-froze the cheese's entire welcome committee. \"Fascinating,\" he said, tapping one. \"They shatter at minus 196.\" He wrote that down. Then he did it again. For science."}]},
	"pip": {"key": "tips", "goal": [15, 25, 40], "text": "Scoop up %d tips", "hud": "TIPS SCOOPED", "chapters": [
		{"title": "The Smallest Apron", "text": "Pip showed up at The Greasy Spoon at age eleven, in an apron that dragged on the floor and a chef's hat taller than he was. \"I'm here for the job,\" he said. There was no job. So he swept, scrubbed, peeled and fetched until there was one."},
		{"title": "Tip Magnet", "text": "Customers adored him. Coins flew into Pip's tip jar from across the room, some say from across the street. Gusto swears he once saw a quarter change direction in mid-air to land in Pip's pocket. Pip saves every cent for culinary school."},
		{"title": "Food Fight", "text": "The veggies figured the little one would be easy. Pip whistled, and three kids from the dish pit came running with ladles and a bucket of meatballs. It was the biggest food fight the kitchen had ever seen. Afterwards Gusto gave Pip a real title, Apprentice, and an apron that finally fit."}]},
}
const UPGRADES = [
	{"id": "heart", "name": "Hearty Breakfast", "desc": "Start every run with +1 max heart.", "costs": [120]},
	{"id": "tips", "name": "Tip Jar Savings", "desc": "Start every run with +15 tips per level.", "costs": [30, 60, 100]},
	{"id": "luck", "name": "Lucky Apron", "desc": "Chests roll rarer weapons.", "costs": [60, 120]},
	{"id": "ult", "name": "Warm Up", "desc": "Start every run with your ultimate 70% charged.", "costs": [70]},
	{"id": "potion", "name": "Packed Lunch", "desc": "Start every run with a Health Potion.", "costs": [50]},
]

## The new areas' veggies borrow an old veggie's moves (ai.gd, attack frames, warnings): Game.Enemy.kind.
const VEG_AS = {"croissant": "tomato", "bagel": "sausage", "muffin": "cone", "donut": "onion", "nacho": "broccoli", "bean": "peaMini", "grape": "peaMini", "banana": "carrot", "strawberry": "tomato", "watermelon": "egg", "gummy": "burger", "lollipop": "garlic", "mushroom": "puffer", "anchovy": "carrot", "lentil": "peaMini", "naan": "sausage", "samosa": "egg", "pakora": "broccoli", "tofu": "tomato", "fishcake": "garlic", "dumpling": "egg", "bao": "burger", "springroll": "tomato", "fortune": "onion", "cupcake": "cone", "macaron": "onion", "jelly": "bubbly", "cauli": "broccoli"}
static func kind(t: String) -> String:
	return VEG_AS.get(t, t)

const ENEMY = {
	"tomato": {"hp": 3.0, "r": 15.0, "speed": 75.0, "juice": "#d8342a", "body": "#ef4b3f", "bit": "#3fae4a"},
	"onion": {"hp": 4.0, "r": 14.0, "speed": 60.0, "juice": "#e6c6ef", "body": "#c98ad6", "bit": "#f3e3f7"},
	"broccoli": {"hp": 7.0, "r": 19.0, "speed": 48.0, "juice": "#74c463", "body": "#4fa34a", "bit": "#b4dc84"},
	"carrot": {"hp": 3.0, "r": 13.0, "speed": 90.0, "juice": "#ffb15a", "body": "#ff8a2a", "bit": "#3fae4a"},
	"egg": {"hp": 2.0, "r": 13.0, "speed": 85.0, "juice": "#ffd23d", "body": "#fff8e8", "bit": "#ffd23d"},
	"sausage": {"hp": 4.0, "r": 14.0, "speed": 260.0, "juice": "#d8644a", "body": "#c8553a", "bit": "#e9b46a"},
	"cone": {"hp": 6.0, "r": 15.0, "speed": 0.0, "juice": "#ffa6c4", "body": "#ffa6c4", "bit": "#e9b46a"},
	"pea": {"hp": 5.0, "r": 16.0, "speed": 45.0, "juice": "#8fe06a", "body": "#6cc456", "bit": "#8fe06a"},
	"peaMini": {"hp": 1.2, "r": 8.0, "speed": 120.0, "juice": "#8fe06a", "body": "#7ddc5a", "bit": "#b4e88a"},
	"jalapeno": {"hp": 4.0, "r": 13.0, "speed": 108.0, "juice": "#7cc96b", "body": "#3fae4a", "bit": "#ef4b3f"},
	"burger": {"hp": 12.0, "r": 21.0, "speed": 40.0, "juice": "#9a5530", "body": "#d39a5a", "bit": "#7cc96b"},
	"mouse": {"hp": 2.0, "r": 11.0, "speed": 150.0, "juice": "#d9c7cf", "body": "#a39aa6", "bit": "#ffb3c7"},
	"bubbly": {"hp": 6.0, "r": 15.0, "speed": 55.0, "juice": "#fff3b0", "body": "#2f6b3a", "bit": "#ffcf5a"},
	"maki": {"hp": 5.0, "r": 14.0, "speed": 150.0, "juice": "#f4f0e8", "body": "#22302a", "bit": "#ff8a6a"},
	"shrimp": {"hp": 4.0, "r": 13.0, "speed": 95.0, "juice": "#ffcf8a", "body": "#f2b45a", "bit": "#ff7a5a"},
	"octopus": {"hp": 6.0, "r": 16.0, "speed": 60.0, "juice": "#3a2a4a", "body": "#e0607a", "bit": "#ffd0d8"},
	"puffer": {"hp": 5.0, "r": 14.0, "speed": 55.0, "juice": "#ffe9a0", "body": "#f2d070", "bit": "#ffffff"},
	"garlic": {"hp": 6.0, "r": 15.0, "speed": 55.0, "juice": "#f2ebdd", "body": "#f2ebdd", "bit": "#b48ad0"},
	"cob": {"hp": 6.0, "r": 15.0, "speed": 60.0, "juice": "#ffd23d", "body": "#ffd23d", "bit": "#7cc96b"},
	"lobster": {"hp": 16.0, "r": 20.0, "speed": 70.0, "juice": "#ff8a6a", "body": "#e8452e", "bit": "#a8281a"},
	"mimic": {"hp": 30.0, "r": 20.0, "speed": 95.0, "juice": "#ffb52e", "body": "#a86d36", "bit": "#ffdf5a"},   # a room chest with teeth (game._mimic_reveal)
	# boss helpers (bosses.gd): Sundae's runaway scoops, Kraken's tentacles, Fromage's decoy wheels (one hit pops them)
	"scoop": {"hp": 7.0, "r": 13.0, "speed": 120.0, "juice": "#ffa6c4", "body": "#ffa6c4", "bit": "#ffd0e0"},
	"tentacle": {"hp": 8.0, "r": 15.0, "speed": 0.0, "juice": "#3a2a4a", "body": "#e0607a", "bit": "#ffd0d8"},
	"wheel": {"hp": 0.5, "r": 40.0, "speed": 400.0, "juice": "#ffe07a", "body": "#ffe07a", "bit": "#e8a92a"},
	# the 10 new areas' veggies (after the old ones: co-op and fx_view count on the old order)
	"croissant": {"hp": 3.5, "r": 16.0, "speed": 80.0, "juice": "#ffd98a", "body": "#e8a64a", "bit": "#b86a2a"},
	"bagel": {"hp": 4.0, "r": 15.0, "speed": 250.0, "juice": "#f2c98a", "body": "#d99a4a", "bit": "#fff3d8"},
	"muffin": {"hp": 6.0, "r": 15.0, "speed": 0.0, "juice": "#7fb8ff", "body": "#e8b45a", "bit": "#6a4ab8"},
	"donut": {"hp": 4.0, "r": 15.0, "speed": 60.0, "juice": "#ff8ac0", "body": "#ffa6c4", "bit": "#d99a4a"},
	"nacho": {"hp": 6.0, "r": 16.0, "speed": 52.0, "juice": "#ffd23d", "body": "#f2b43a", "bit": "#ef4b3f"},
	"bean": {"hp": 2.0, "r": 9.0, "speed": 125.0, "juice": "#8a5030", "body": "#a86a40", "bit": "#6a3a20"},
	"grape": {"hp": 2.0, "r": 9.0, "speed": 120.0, "juice": "#b48ad0", "body": "#8a5ab8", "bit": "#5aa84a"},
	"banana": {"hp": 3.0, "r": 11.0, "speed": 92.0, "juice": "#fff3a0", "body": "#ffd23d", "bit": "#6a4a2a"},
	"strawberry": {"hp": 3.0, "r": 14.0, "speed": 85.0, "juice": "#ff6a7a", "body": "#e8343f", "bit": "#5aa84a"},
	"watermelon": {"hp": 4.0, "r": 18.0, "speed": 70.0, "juice": "#ff5a6a", "body": "#3fae4a", "bit": "#2a7a3a"},
	"gummy": {"hp": 10.0, "r": 16.0, "speed": 42.0, "juice": "#ff6a7a", "body": "#ff5060", "bit": "#ffb0b8"},
	"lollipop": {"hp": 6.0, "r": 13.0, "speed": 55.0, "juice": "#ff8ad8", "body": "#ff8ac0", "bit": "#ffffff"},
	"mushroom": {"hp": 5.0, "r": 15.0, "speed": 55.0, "juice": "#e8d8c8", "body": "#e8343f", "bit": "#fff3e8"},
	"anchovy": {"hp": 3.0, "r": 10.0, "speed": 95.0, "juice": "#c8d8f0", "body": "#8ab0d8", "bit": "#5a7aa8"},
	"lentil": {"hp": 1.8, "r": 8.0, "speed": 130.0, "juice": "#ff8a3a", "body": "#e8742a", "bit": "#b8501a"},
	"naan": {"hp": 4.0, "r": 15.0, "speed": 250.0, "juice": "#f2dcae", "body": "#e8c890", "bit": "#b88a5a"},
	"samosa": {"hp": 2.5, "r": 14.0, "speed": 85.0, "juice": "#ffb040", "body": "#e8a040", "bit": "#5aa84a"},
	"pakora": {"hp": 7.0, "r": 15.0, "speed": 48.0, "juice": "#f2a040", "body": "#d88a2a", "bit": "#5aa84a"},
	"tofu": {"hp": 6.0, "r": 15.0, "speed": 65.0, "juice": "#fffbe8", "body": "#f4efe0", "bit": "#c8c0a8"},
	"fishcake": {"hp": 6.0, "r": 14.0, "speed": 55.0, "juice": "#ffd0e0", "body": "#f4efe8", "bit": "#ff8ac0"},
	"dumpling": {"hp": 2.5, "r": 15.0, "speed": 85.0, "juice": "#fff3e0", "body": "#f4efe0", "bit": "#c8b8a0"},
	"bao": {"hp": 11.0, "r": 16.0, "speed": 40.0, "juice": "#fff8f0", "body": "#f8f4ec", "bit": "#ef4b3f"},
	"springroll": {"hp": 3.5, "r": 15.0, "speed": 85.0, "juice": "#e8a040", "body": "#d8902a", "bit": "#8a5020"},
	"fortune": {"hp": 4.0, "r": 15.0, "speed": 60.0, "juice": "#ffe0a0", "body": "#e8b860", "bit": "#ffffff"},
	"cupcake": {"hp": 6.0, "r": 15.0, "speed": 0.0, "juice": "#ff8ac0", "body": "#ffa6c4", "bit": "#e8b45a"},
	"macaron": {"hp": 4.0, "r": 14.0, "speed": 60.0, "juice": "#a8e8c8", "body": "#8fdcb8", "bit": "#fff3e8"},
	"jelly": {"hp": 6.0, "r": 15.0, "speed": 55.0, "juice": "#7dff8a", "body": "#3fc84a", "bit": "#b8ffb8"},
	"cauli": {"hp": 7.0, "r": 17.0, "speed": 48.0, "juice": "#f4efe0", "body": "#f4efdc", "bit": "#5aa84a"},
}
# "Cook what you chop": chopped veggies drop ingredients of five kinds into the team's pantry (game.stats.pantry),
# to be cooked into dishes at stoves.
const INGREDIENTS = {
	"veg": {"name": "Veggies", "col": "#ef4b3f"},
	"greens": {"name": "Greens", "col": "#6cc456"},
	"protein": {"name": "Protein", "col": "#c8784a"},
	"sweet": {"name": "Sweets", "col": "#ff9ac0"},
	"spice": {"name": "Spice", "col": "#ff5a2a"},
}
const INGREDIENT_OF = {"tomato": "veg", "onion": "veg", "carrot": "veg", "broccoli": "greens", "pea": "greens", "maki": "greens",
	"jalapeno": "spice", "puffer": "spice", "egg": "protein", "sausage": "protein", "burger": "protein", "shrimp": "protein", "octopus": "protein",
	"cone": "sweet", "bubbly": "sweet", "garlic": "spice", "cob": "veg", "lobster": "protein",
	"croissant": "sweet", "bagel": "veg", "muffin": "sweet", "donut": "sweet", "nacho": "spice", "bean": "protein", "grape": "sweet", "banana": "veg", "strawberry": "sweet", "watermelon": "greens", "gummy": "sweet", "lollipop": "sweet", "mushroom": "greens", "anchovy": "protein", "lentil": "protein", "naan": "veg", "samosa": "spice", "pakora": "spice", "tofu": "protein", "fishcake": "protein", "dumpling": "protein", "bao": "sweet", "springroll": "greens", "fortune": "sweet", "cupcake": "sweet", "macaron": "sweet", "jelly": "sweet", "cauli": "greens", 
	"boss:baguette": "sweet", "boss:taco": "spice", "boss:pineapple": "sweet", "boss:goliath": "sweet", "boss:pepperoni": "spice", "boss:masala": "spice", "boss:ronin": "protein", "boss:steamer": "protein", "boss:cake": "sweet", "boss:frank": "protein", 
	"boss:cabbage": "greens", "boss:sundae": "sweet", "boss:chili": "spice", "boss:kraken": "protein", "boss:fromage": "sweet"}
const ORDER_TIPS = 10   # a ghost customer's order cooked on its floor (game.stats.order): tips, and a heart for everyone
const INGREDIENT_DROP = 0.35   # chance a chopped veggie drops one; elites always drop two, bosses three
const CRATE_INGREDIENT = 0.4   # chance a broken crate or sack drops one, mostly of a kind this kitchen's veggies don't drop
const DISH_REPEAT = [1.0, 0.5, 0.25]   # a dish's bonus the 1st, 2nd, 3rd+ time the same chef eats it in a run
const PANTRY_MAX = 9           # of each kind
# What 3 ingredients cook into at a stove (the order in the pot doesn't matter). Every dish is a small bonus for the rest
# of the run: there is a stove on every normal floor, so they add up. Any other mix is Mystery Stew (the last entry).
const DISHES = [
	{"id": "tomato_soup", "name": "Tomato Soup", "combo": ["veg", "veg", "veg"], "chip": "+1.5 HEARTS", "desc": "Heals a heart and adds half a heart."},
	{"id": "green_salad", "name": "Green Salad", "combo": ["greens", "greens", "greens"], "chip": "+6% SPEED", "desc": "+6% move speed."},
	{"id": "mixed_grill", "name": "Mixed Grill", "combo": ["protein", "protein", "protein"], "chip": "+8% DAMAGE", "desc": "+8% damage."},
	{"id": "layer_cake", "name": "Layer Cake", "combo": ["sweet", "sweet", "sweet"], "chip": "+40 ENERGY", "desc": "+40 max energy, and a refill."},
	{"id": "inferno_chili", "name": "Inferno Chili", "combo": ["spice", "spice", "spice"], "chip": "+12% DAMAGE|-HALF HEART", "desc": "+12% damage, but half a heart less."},
	{"id": "salsa", "name": "Salsa", "combo": ["spice", "veg", "veg"], "chip": "+6% FIRE RATE", "desc": "+6% fire rate."},
	{"id": "ramen", "name": "Ramen Bowl", "combo": ["greens", "protein", "veg"], "chip": "HEAL + 3% ALL", "desc": "Heals a heart, +3% speed and damage."},
	{"id": "stir_fry", "name": "Stir-Fry", "combo": ["greens", "greens", "protein"], "chip": "+8% FIRE RATE", "desc": "+8% fire rate."},
	{"id": "bbq", "name": "BBQ Ribs", "combo": ["protein", "protein", "spice"], "chip": "+10% DAMAGE", "desc": "+10% damage."},
	{"id": "kimchi", "name": "Kimchi", "combo": ["greens", "greens", "spice"], "chip": "FASTER DASH", "desc": "Your dash recharges 12% faster."},
	{"id": "taco", "name": "Taco", "combo": ["protein", "spice", "veg"], "chip": "+10% SHOT SIZE", "desc": "Shots 10% bigger."},
	{"id": "pudding", "name": "Custard Pudding", "combo": ["protein", "sweet", "sweet"], "chip": "+HALF HEART", "desc": "Adds half a heart, already full."},
	{"id": "matcha", "name": "Matcha Mochi", "combo": ["greens", "sweet", "sweet"], "chip": "+30 ENERGY", "desc": "+30 max energy and +3% fire rate."},
	{"id": "stew", "name": "Mystery Stew", "combo": [], "chip": "SURPRISE!", "desc": "Any other mix. A small surprise."},
]

static func dish_for(pot: Array) -> Dictionary:
	var k = pot.duplicate(); k.sort()
	for d in DISHES:
		var c: Array = d.combo.duplicate(); c.sort()
		if c == k: return d
	return DISHES[-1]

# Veggie Guide entries in screen order (bosses take their names from BOSS_DEF). does / beat = a few big words on
# the first-time card (menu.show_info): what it does to you and how to beat it.
const GUIDE = {
	"tomato": {"name": "Tomato", "does": "HEADBUTTS", "beat": "SIDESTEP ON !", "desc": "Hops your way, then winds up a headbutt. Dodge when it shows the \"!\"."},
	"onion": {"name": "Onion", "does": "RINGS OF TEARS", "beat": "SLIP THROUGH GAPS", "desc": "Keeps its distance and cries rings of tears at you."},
	"egg": {"name": "Egg", "does": "BLOWS UP", "beat": "BACK OFF", "desc": "Runs right up and lights its own fuse. Back off before it blows!"},
	"sausage": {"name": "Sausage", "does": "ZOOMS ACROSS", "beat": "STEP OUT OF LINE", "desc": "Winds up, then zooms across the room in a straight line."},
	"broccoli": {"name": "Broccoli", "does": "FAN OF FLORETS", "beat": "STRAFE SIDEWAYS", "desc": "Flexes and throws a fan of florets. Tough to chop."},
	"cone": {"name": "Ice Cream Cone", "does": "LOBS SCOOPS", "beat": "GET CLOSE", "desc": "Never moves. Lobs a spread of scoops instead."},
	"pea": {"name": "Pea Pod", "does": "SPLITS IN 3", "beat": "KEEP SHOOTING", "desc": "A slow pod. Pop it and three little peas burst out."},
	"peaMini": {"name": "Little Pea", "does": "FAST + TINY", "beat": "ONE HIT EACH", "desc": "Tiny, quick and fragile. Comes in threes."},
	"carrot": {"name": "Carrot", "does": "SNIPER DART", "beat": "MOVE OFF THE LINE", "desc": "Takes careful aim, then fires one very fast dart."},
	"jalapeno": {"name": "Jalapeno", "does": "FIRE TRAIL", "beat": "DON'T FOLLOW IT", "desc": "Chases you hot on your heels, leaving puddles of fire."},
	"burger": {"name": "Burger", "does": "SEED SLAM", "beat": "STAY FAR", "desc": "Hops high and slams down, spraying sesame seeds all around."},
	"maki": {"name": "Maki Roll", "does": "BOUNCES + RICE", "beat": "WATCH THE WALLS", "desc": "Rolls around the room. Every wall it bounces off, it spits rice at you."},
	"shrimp": {"name": "Tempura Shrimp", "does": "LONG LEAP", "beat": "STEP ASIDE", "desc": "Curls up, then springs at you in one long leap. Step aside!"},
	"octopus": {"name": "Octopus", "does": "SLOWING INK", "beat": "AVOID PUDDLES", "desc": "Hangs back and squirts ink. The puddles slow you down."},
	"puffer": {"name": "Pufferfish", "does": "SPINE BURST", "beat": "POP IT FROM AFAR", "desc": "Drifts closer, puffs up and bursts into spines. Pop it from afar."},
	"mouse": {"name": "Kitchen Mouse", "does": "PACK POUNCE", "beat": "SPRAY THEM", "desc": "Scurries fast and pounces. Never comes alone."},
	"bubbly": {"name": "Bubbly", "does": "CORK + BUBBLES", "beat": "DODGE THE CORK", "desc": "Shakes itself up, pops its cork at you, then a ring of bubbles."},
	"garlic": {"name": "Garlic", "does": "CLOVE SPIRAL", "beat": "FIND THE GAP", "desc": "Spins on the spot and sprays a spiral of cloves. Find the gap and slip through."},
	"cob": {"name": "Corn Cob", "does": "POPCORN GUN", "beat": "TAKE COVER", "desc": "Heats up, then machine-guns popcorn at you. Get behind a counter when it starts to steam."},
	"lobster": {"name": "Lobster", "does": "SHIELD CLAWS", "beat": "HIT ITS BACK", "desc": "Its claws block your shots from the front. Circle round it, or hit it while its claws are open after a snap."},
	"mimic": {"name": "Mimic", "does": "FAKE CHEST", "beat": "BIG LOOT", "desc": "Looks just like a chest until you get close. Then it bites. Great loot inside."},
	"croissant": {"name": "Croissant", "does": "HEADBUTTS", "beat": "SIDESTEP ON !", "desc": "A flaky bruiser. Hops close, winds up and headbutts. Sidestep on the \"!\"."},
	"bagel": {"name": "Bagel", "does": "ZOOMS ACROSS", "beat": "STEP OUT OF LINE", "desc": "Rolls up speed, then zooms across the room like a wheel. Step out of its lane."},
	"muffin": {"name": "Muffin", "does": "LOBS A SPREAD", "beat": "GET CLOSE", "desc": "Sits tight and lobs over the counters. Get close and chop it."},
	"donut": {"name": "Donut", "does": "RINGS OF TEARS", "beat": "SLIP THROUGH GAPS", "desc": "Keeps its distance and cries rings of sugary tears at you."},
	"nacho": {"name": "Nacho", "does": "FAN OF CHIPS", "beat": "STRAFE SIDEWAYS", "desc": "Flexes and flings a fan of chips. Crunchy, and tough to chop."},
	"bean": {"name": "Jumping Bean", "does": "FAST + TINY", "beat": "ONE HIT EACH", "desc": "Tiny, fast and always in a crowd. One good hit each."},
	"grape": {"name": "Grape", "does": "FAST + TINY", "beat": "SPRAY THEM", "desc": "Rolls in by the bunch. Tiny, quick and squishy."},
	"banana": {"name": "Banana", "does": "SNIPER SHOT", "beat": "MOVE OFF THE LINE", "desc": "Takes careful aim along its curve, then fires one very fast shot."},
	"strawberry": {"name": "Strawberry", "does": "HEADBUTTS", "beat": "SIDESTEP ON !", "desc": "Small, sweet and quick to charge. Dodge when it shows the \"!\"."},
	"watermelon": {"name": "Watermelon", "does": "BLOWS UP", "beat": "BACK OFF", "desc": "Rolls right up and lights its fuse. A big melon makes a big splash: back off!"},
	"gummy": {"name": "Gummy Bear", "does": "BOUNCE SLAM", "beat": "STAY FAR", "desc": "Bounces high and slams down, spraying sticky bits all around."},
	"lollipop": {"name": "Lollipop", "does": "SWIRL SPIRAL", "beat": "FIND THE GAP", "desc": "Spins on its stick and sprays a spiral. Find the gap and slip through."},
	"mushroom": {"name": "Mushroom", "does": "SPORE BURST", "beat": "POP IT FROM AFAR", "desc": "Creeps closer, puffs up its cap and bursts. Pop it from afar."},
	"anchovy": {"name": "Anchovy", "does": "SNIPER DART", "beat": "MOVE OFF THE LINE", "desc": "A salty sharpshooter. Aims, then fires one very fast dart."},
	"lentil": {"name": "Lentil", "does": "FAST + TINY", "beat": "ONE HIT EACH", "desc": "A swarm of tiny orange lentils. Quick, fragile, and never alone."},
	"naan": {"name": "Naan", "does": "ZOOMS ACROSS", "beat": "STEP OUT OF LINE", "desc": "Winds up, then slides across the room like a frisbee. Step out of its lane."},
	"samosa": {"name": "Samosa", "does": "BLOWS UP", "beat": "BACK OFF", "desc": "Runs up and lights its own fuse. Very spicy inside. Back off!"},
	"pakora": {"name": "Pakora", "does": "FAN OF CRUMBS", "beat": "STRAFE SIDEWAYS", "desc": "Crunchy and tough. Flexes and throws a fan of crumbs."},
	"tofu": {"name": "Tofu", "does": "HEADBUTTS", "beat": "SIDESTEP ON !", "desc": "Solid, square and stubborn. Takes a lot of chopping, and headbutts hard."},
	"fishcake": {"name": "Fishcake", "does": "SWIRL SPIRAL", "beat": "FIND THE GAP", "desc": "Spins like its pink swirl and sprays a spiral. Find the gap."},
	"dumpling": {"name": "Dumpling", "does": "BLOWS UP", "beat": "BACK OFF", "desc": "Waddles up and lights a fuse in its pleats. Back off before it pops!"},
	"bao": {"name": "Bao Bun", "does": "BOUNCE SLAM", "beat": "STAY FAR", "desc": "Soft but heavy. Hops high and slams down, spraying bits all around."},
	"springroll": {"name": "Spring Roll", "does": "HEADBUTTS", "beat": "SIDESTEP ON !", "desc": "Crispy and quick. Winds up and rams you. Sidestep on the \"!\"."},
	"fortune": {"name": "Fortune Cookie", "does": "RINGS OF TEARS", "beat": "SLIP THROUGH GAPS", "desc": "Keeps its distance and cries rings of crumbs. Its fortune: you'll dodge."},
	"cupcake": {"name": "Cupcake", "does": "LOBS A SPREAD", "beat": "GET CLOSE", "desc": "Never moves. Lobs frosting over the tables. Get close and chop it."},
	"macaron": {"name": "Macaron", "does": "RINGS OF TEARS", "beat": "SLIP THROUGH GAPS", "desc": "Fancy and fragile. Keeps away and cries rings of tears."},
	"jelly": {"name": "Jelly", "does": "WOBBLE + BUBBLES", "beat": "DODGE THE BLOB", "desc": "Wobbles itself up, pops a blob at you, then a ring of bubbles."},
	"cauli": {"name": "Cauliflower", "does": "FAN OF FLORETS", "beat": "STRAFE SIDEWAYS", "desc": "Broccoli's pale cousin. Flexes and throws a fan of florets."},
	"boss:baguette": {"name": "", "does": "DASH + SLASH", "beat": "SIDESTEP HIS CHARGE", "desc": "A crusty swordsman. Lunges across the room in straight dashes, then rains crumbs. Sidestep and punish."},
	"boss:taco": {"name": "", "does": "SALSA SPIRALS", "beat": "CIRCLE AROUND", "desc": "Spins like a top, spraying salsa in spirals and rings. Keep circling and find the gaps."},
	"boss:pineapple": {"name": "", "does": "SPIKE RINGS", "beat": "KEEP MOVING", "desc": "Fires rings and aimed volleys of spines and calls in fruit. Keep moving and clear the fruit fast."},
	"boss:goliath": {"name": "", "does": "BIG SLAMS", "beat": "RUN WHEN HE JUMPS", "desc": "A giant gummy bear. Leaps and slams down, sending sprinkles everywhere. Run when he jumps."},
	"boss:pepperoni": {"name": "", "does": "SAUCE DISCS", "beat": "SLIP THROUGH GAPS", "desc": "Throws rings of pepperoni with holes in them. Find the gap and slip through."},
	"boss:masala": {"name": "", "does": "SPICE STORM", "beat": "AVOID THE PUDDLES", "desc": "Swirls spice in spirals and splashes curry that slows you down. Stay on clean floor."},
	"boss:ronin": {"name": "", "does": "NOODLE DASH", "beat": "SIDESTEP + SHOOT", "desc": "Dashes across the room blade first, then whips noodles in rings. Sidestep and punish."},
	"boss:steamer": {"name": "", "does": "STEAM VOLLEYS", "beat": "CHOP THE BUNS", "desc": "A tower of steamers that lobs steam and calls dumplings to help. Thin out the crowd first."},
	"boss:cake": {"name": "", "does": "FROSTING RINGS", "beat": "SLIP THROUGH GAPS", "desc": "Three tiers of terror. Slams, lobs frosting and fires rings with gaps in them."},
	"boss:frank": {"name": "", "does": "MAD POTIONS", "beat": "AVOID THE PUDDLES", "desc": "A mad hot dog with a lab full of potions. Splashes, splits and spirals."},
	"boss:cabbage": {"name": "", "does": "LEAF ARMOUR", "beat": "PEEL THE LEAVES", "desc": "Wrapped in four leaves that soak up hits. Peel them all and he takes double damage until they grow back."},
	"boss:sundae": {"name": "", "does": "MELTS + HEALS", "beat": "CHOP THE SCOOPS", "desc": "Melts into runaway scoops at 75% and 25%. Chop them before they crawl home and heal her."},
	"boss:chili": {"name": "", "does": "BURNING FLOOR", "beat": "FIND COOL TILES", "desc": "Dashes in flames and sets the floor tiles alight in patterns. Watch the glow and step to a cool tile."},
	"boss:kraken": {"name": "", "does": "TENTACLES", "beat": "CUT THEM ALL", "desc": "Dives under his ink and sends up tentacles that slam and pull. Cut them all and he surfaces dizzy."},
	"boss:fromage": {"name": "", "does": "3 WHEELS", "beat": "FIND THE MUSTACHE", "desc": "Splits into three rolling wheels. Only the one with the mustache is real; fakes burst into crumbs."},
}
# First-time cards (game._new_thing): what a new kitchen or room thing is, the first time a player meets it.
# Veggies and bosses use their GUIDE page; a kitchen takes its name from THEMES; "pic" is a sprite key.
const INFO = {
	"kitchen:diner": {"tag": "NEW KITCHEN", "does": "CHARGES + BLASTS", "beat": "LEARN THE !", "desc": "Where it all began. Tomatoes, onions, eggs and sausages took over the diner. Every kitchen is 3 floors: two to clear, then its boss."},
	"kitchen:pantry": {"tag": "NEW KITCHEN", "does": "SLIPPERY ICE", "beat": "WATCH FOR ICICLES", "desc": "Everything is frozen, the floor too: you slide on the ice. Watch the ceiling, icicles drop where you stand."},
	"kitchen:grill": {"tag": "NEW KITCHEN", "does": "FIRE GRATES", "beat": "STEP OFF ON SMOKE", "desc": "Hot! Flames burst out of the glowing grates in the floor. Step off a grate when it starts to smoke."},
	"kitchen:sushi": {"tag": "NEW KITCHEN", "does": "SLOWING INK", "beat": "POP PUFFERS FAR", "desc": "Rolls bounce off the walls, shrimp leap and octopus ink slows you down. Pop pufferfish from far away."},
	"kitchen:banquet": {"tag": "NEW KITCHEN", "does": "FALLING CRYSTALS", "beat": "WIN THE RUN", "desc": "The last kitchen and the toughest crowd. Chandelier crystals fall from above. Beat its boss to win the run!"},
	"kitchen:bakery": {"tag": "NEW KITCHEN", "does": "FLAKY CHARGERS", "beat": "LEARN THE !", "desc": "Fresh from the oven: croissants charge, bagels zoom and donuts cry sugar. Every kitchen is 3 floors: two to clear, then its boss."},
	"kitchen:taco": {"tag": "NEW KITCHEN", "does": "CHIPS + BEANS", "beat": "STRAFE THE FANS", "desc": "A food truck gone wild. Nachos fling chips and jumping beans swarm you. Every kitchen is 3 floors: two to clear, then its boss."},
	"kitchen:market": {"tag": "NEW KITCHEN", "does": "SWARMS + SNIPERS", "beat": "KEEP MOVING", "desc": "Grapes roll in by the bunch, bananas take aim and watermelons blow up. Keep moving."},
	"kitchen:candy": {"tag": "NEW KITCHEN", "does": "BOUNCES + SPIRALS", "beat": "FIND THE GAPS", "desc": "Sugar everywhere. Gummy bears slam, lollipops spin and cones lob from afar."},
	"kitchen:pizza": {"tag": "NEW KITCHEN", "does": "SPORES + SNIPERS", "beat": "POP THEM FAR", "desc": "Mushrooms burst, anchovies snipe and burgers slam. Keep your distance."},
	"kitchen:curry": {"tag": "NEW KITCHEN", "does": "SPICY BLASTS", "beat": "BACK OFF", "desc": "Lentils swarm, naan zooms and samosas blow up. Hot, hot, hot."},
	"kitchen:noodle": {"tag": "NEW KITCHEN", "does": "TOUGH CROWDS", "beat": "SIDESTEP ON !", "desc": "Tofu takes a beating, fishcakes spin and shrimp leap. Chop fast."},
	"kitchen:dimsum": {"tag": "NEW KITCHEN", "does": "BOOMS + BOUNCES", "beat": "STAY FAR", "desc": "Dumplings blow up, bao buns slam and spring rolls charge. Mind your space."},
	"kitchen:wedding": {"tag": "NEW KITCHEN", "does": "RINGS + CLAWS", "beat": "WIN THE RUN", "desc": "The last kitchen. Macarons cry, cupcakes lob and lobsters guard. Beat its boss to win the run!"},
	"kitchen:lab": {"tag": "NEW KITCHEN", "does": "MAD MIX", "beat": "WIN THE RUN", "desc": "The last kitchen, and the strangest crowd. Jellies wobble, cauliflowers flex, puffers burst. Beat its boss to win the run!"},
	"elite": {"tag": "ELITE VEGGIE", "name": "Elite veggies", "pic": "crown", "desc": "Crowned, twice as tough, and each has a trait written over it: SHIELDED, SWIFT, VOLATILE (step out of its ring!) or ENRAGED. Chop them for extra energy and a shot at a power-up."},
	"shop": {"tag": "NEW ROOM", "name": "The Shop", "pic": "vendor", "desc": "Spend your tips on weapons, potions and power-ups. Walk up to a stand to see what's on it."},
	"altar": {"tag": "NEW ROOM", "name": "Altar", "pic": "altar", "desc": "Each altar offers one pact: a price for a gift that lasts the whole run. Read it before you take it!"},
	"challenge": {"tag": "NEW ROOM", "name": "Challenge Room", "pic": "bell_stand", "desc": "Ring the bell to start a timed challenge. Win it for a treasure chest. You only get one try."},
	"gas": {"tag": "NEW", "name": "Gas canister", "pic": "prop_gas", "desc": "Shoot it and it blows up every veggie around it, and the canisters next to it go off too. Lure them close first!"},
	"order": {"tag": "NEW", "name": "A customer!", "pic": "stove", "desc": "A hungry ghost waits by the stove with an order. Cook that dish before you go down: 10 tips and a heart back for everyone."},
	"stove": {"tag": "NEW", "name": "The Stove", "pic": "stove", "desc": "Chopped veggies drop ingredients. Cook 3 here into a dish that helps you for the rest of the run."},
	"secret": {"tag": "SECRET!", "name": "Secret Room", "pic": "chest_boss", "desc": "Cracked walls hide rooms like this. Shoot a crack until the wall breaks: a golden chest waits inside."},
}

const FLOOR_POOL = [
	["tomato", "tomato", "onion", "egg", "sausage"],
	["peaMini", "peaMini", "peaMini", "peaMini", "pea", "pea", "broccoli", "cone", "garlic"],   # mostly peas: it was twice as hard as the other first kitchens
	["carrot", "carrot", "jalapeno", "jalapeno", "burger", "cob", "cob"],
	["maki", "maki", "shrimp", "shrimp", "octopus", "puffer"],
	["mouse", "mouse", "bubbly", "bubbly", "lobster", "lobster"],
	# the 10 new areas (5-14)
	["croissant", "croissant", "bagel", "muffin", "donut"],
	["nacho", "nacho", "bean", "bean", "tomato", "onion"],
	["grape", "grape", "banana", "strawberry", "watermelon"],
	["gummy", "gummy", "lollipop", "cone", "bubbly"],
	["mushroom", "mushroom", "anchovy", "anchovy", "burger", "cob"],
	["lentil", "lentil", "naan", "samosa", "pakora"],
	["tofu", "tofu", "fishcake", "shrimp", "octopus"],
	["dumpling", "dumpling", "bao", "springroll", "fortune"],
	["macaron", "macaron", "cupcake", "cupcake", "lobster", "mouse"],
	["jelly", "jelly", "cauli", "garlic", "puffer", "carrot"],
]
## Each run picks one area for each kitchen slot (user: so no two runs feel the same). An area is an index into THEMES,
## BOSS_DEF and FLOOR_POOL; Game.fi stays the slot (how hard it is), Game.area() the area.
## A run is 3 kitchens (user: 5 made a run over an hour), 5 areas each, from the easier crowds to the toughest.
const SLOT_AREAS = [[0, 5, 6, 1, 7], [8, 2, 9, 10, 3], [11, 12, 4, 13, 14]]
const FIRST_AREAS = [0, 2, 4]   # a first run (the tutorial): the Greasy Spoon, the Inferno Grill, the Grand Banquet
const BOSS_HP = [420.0, 820.0, 1100.0]   # by kitchen, whichever boss it is
static func slot_of(a: int) -> int:
	for i in SLOT_AREAS.size():
		if SLOT_AREAS[i].has(a): return i
	return 0
## Elite traits (user picked these four): one at random on each elite, its name over the crown and an aura in its colour.
const ELITE_TRAITS = {"shield": {"name": "SHIELDED", "col": "#7fd0ff"}, "fast": {"name": "SWIFT", "col": "#7dffa0"},
	"boom": {"name": "VOLATILE", "col": "#ff8a2a"}, "rage": {"name": "ENRAGED", "col": "#ff3045"}}
const ELITE_SHIELD = 3   # hits the bubble soaks
const ELITE_DASH = {"every": 2.6, "speed": 640.0, "t": 0.3, "range": 420.0}   # Swift: a lunge at the chef
const ELITE_BOOM = {"r": 96.0, "warn": 0.9}   # Volatile: the ring, then the blast
const ELITE_RAGE = {"at": 0.5, "speed": 1.35}   # Enraged: under half health, faster and attacking twice as often
const ELITE_CHANCE = [0.09, 0.13, 0.17, 0.2, 0.22]   # (was 0.06-0.18; user: too easy)
## Veggies that hop aside from a shot coming straight at them -> sidestep speed (game._try_dodge), the chance
## per kitchen (+0.2 for elites), and how much tougher every dodging veggie is (game.spawn_enemy).
const DODGE = {"tomato": 330.0, "onion": 300.0, "egg": 300.0, "broccoli": 260.0, "carrot": 360.0, "pea": 300.0, "jalapeno": 360.0,
	"mouse": 420.0, "bubbly": 300.0, "shrimp": 380.0, "octopus": 320.0, "mimic": 300.0, "garlic": 300.0, "cob": 280.0}
const DODGE_CHANCE = [0.3, 0.38, 0.45, 0.5, 0.55]
const VEG_HP_MUL = 1.4
## Veggies made tougher across the board (user, 2026-12: "the enemies are still easy"): health, speed and how
## often they attack (ai.gd counts its cooldowns down this much faster).
const VEG_HP = 1.25
const VEG_SPEED = 1.12
const VEG_TEMPO = 1.2
const BOSS_DEF = [
	{"name": "King Cabbage", "title": "Ruler of the Salad Bar", "kind": "cabbage", "hp": 400.0, "r": 44.0, "speed": 95.0, "attacks": ["spiral", "summon", "slam", "aimed", "slam"], "color": "#86cf6a", "bullet": "leaf"},
	{"name": "Sundae Supreme", "title": "The Brain Freeze", "kind": "sundae", "hp": 620.0, "r": 44.0, "speed": 105.0, "attacks": ["ring", "mortar", "spiral2", "summon", "aimed"], "color": "#ffa6c4", "bullet": "sprinkle"},
	{"name": "Chili Con Carnage", "title": "Too Hot To Handle", "kind": "chili", "hp": 850.0, "r": 42.0, "speed": 120.0, "attacks": ["dash", "floor", "ring", "split", "floor", "spiral", "dash"], "color": "#ff5a3c", "bullet": "fire"},
	{"name": "Kraken Maki", "title": "The Eight-Armed Roll", "kind": "kraken", "hp": 950.0, "r": 44.0, "speed": 100.0, "attacks": ["ink", "tentacles", "dive", "summon", "ring", "aimed", "tentacles"], "color": "#e0607a", "bullet": "rice"},
	{"name": "Le Grand Fromage", "title": "The Big Cheese", "kind": "fromage", "hp": 1100.0, "r": 46.0, "speed": 100.0, "attacks": ["roll", "shell", "aimed", "mice", "swiss", "mortar", "shell"], "color": "#ffcf4a", "bullet": "wedge"},
	{"name": "Baron Baguette", "title": "The Crusty Swordsman", "kind": "baguette", "hp": 400.0, "r": 44.0, "speed": 100.0, "attacks": ["dash", "aimed", "spiral", "slam", "dash", "split"], "color": "#e8a64a", "bullet": "crumb", "song": "sundae"},
	{"name": "El Taco Loco", "title": "The Spicy Spinner", "kind": "taco", "hp": 400.0, "r": 44.0, "speed": 100.0, "attacks": ["spiral2", "ring", "split", "aimed", "spiral"], "color": "#ffd23d", "bullet": "salsa", "song": "chili"},
	{"name": "Prince Pineapple", "title": "The Spiky Sovereign", "kind": "pineapple", "hp": 620.0, "r": 44.0, "speed": 105.0, "attacks": ["ring", "aimed", "summon", "spiral", "slam"], "color": "#ffcf3a", "bullet": "spine", "song": "cabbage"},
	{"name": "Gummy Goliath", "title": "The Wobbling Giant", "kind": "goliath", "hp": 620.0, "r": 44.0, "speed": 105.0, "attacks": ["slam", "mortar", "summon", "slam", "ring"], "color": "#ff5060", "bullet": "sprinkle", "song": "fromage"},
	{"name": "Don Pepperoni", "title": "The Saucy Boss", "kind": "pepperoni", "hp": 850.0, "r": 44.0, "speed": 110.0, "attacks": ["swiss", "aimed", "spiral2", "summon", "mortar"], "color": "#e8343f", "bullet": "disc", "song": "kraken"},
	{"name": "Maharaja Masala", "title": "The Spice Lord", "kind": "masala", "hp": 850.0, "r": 44.0, "speed": 110.0, "attacks": ["spiral2", "ink", "mortar", "ring", "split"], "color": "#c8402a", "bullet": "spice", "song": "fromage"},
	{"name": "Ramen Ronin", "title": "The Broth Blade", "kind": "ronin", "hp": 950.0, "r": 44.0, "speed": 115.0, "attacks": ["dash", "spiral", "aimed", "dash", "swiss", "summon"], "color": "#3a5ab8", "bullet": "noodle", "song": "chili"},
	{"name": "Steamer Stack", "title": "The Tower of Buns", "kind": "steamer", "hp": 950.0, "r": 44.0, "speed": 115.0, "attacks": ["mortar", "ring", "summon", "spiral2", "split", "slam"], "color": "#d8b880", "bullet": "steam", "song": "sundae"},
	{"name": "The Cake Colossus", "title": "Three Tiers of Terror", "kind": "cake", "hp": 1100.0, "r": 44.0, "speed": 120.0, "attacks": ["slam", "swiss", "mortar", "summon", "spiral2", "ring"], "color": "#ffc0d8", "bullet": "frosting", "song": "kraken"},
	{"name": "Dr. Frankenfurter", "title": "The Mad Hot Dog", "kind": "frank", "hp": 1100.0, "r": 44.0, "speed": 120.0, "attacks": ["split", "ink", "spiral2", "summon", "dash", "mortar", "aimed"], "color": "#c8402a", "bullet": "potion", "song": "cabbage"},
]
const RECIPES = [
	{"id": "chili", "name": "Ghost Pepper Chili", "chip": "+30% DAMAGE", "desc": "+30% damage. Your eyes will water."},
	{"id": "espresso", "name": "Triple Espresso", "chip": "+18% SPEED", "desc": "+18% move speed and a faster dash."},
	{"id": "soup", "name": "Grandma's Soup", "chip": "+1 HEART", "desc": "+1 heart and a full heal."},
	{"id": "garlic", "name": "Garlic Bread", "chip": "+1 PIERCE", "desc": "Shots pierce through one more veggie."},
	{"id": "pancakes", "name": "Pancake Stack", "chip": "+1 SHOT", "desc": "+1 projectile on every shot (they share the damage, +20% in all)."},
	{"id": "sushi", "name": "Sushi Platter", "chip": "+25% FIRE RATE", "desc": "+25% fire rate."},
	{"id": "casserole", "name": "Mystery Casserole", "chip": "BIGGER SHOTS", "desc": "Bigger, juicier shots. Probably safe."},
]
const POWERUPS = {
	"rapid": {"name": "Hot Sauce", "desc": "Fire rate x2", "dur": 10.0, "col": "#ff4a3a", "w": 3.0},
	"power": {"name": "Spicy Meatball", "desc": "Double damage", "dur": 8.0, "col": "#ff9a2a", "w": 2.0},
	"spread": {"name": "Popcorn Party", "desc": "+2 shots per trigger", "dur": 10.0, "col": "#ffe27a", "w": 2.0},
	"speed": {"name": "Green Smoothie", "desc": "Faster feet, quicker dash", "dur": 10.0, "col": "#7dff6a", "w": 2.0},
	"shield": {"name": "Pot Lid Shield", "desc": "Blocks the next 3 hits", "dur": 15.0, "col": "#cfd8e3", "w": 2.0},
	"freeze": {"name": "Ice Cube Tray", "desc": "Enemies slowed to a crawl", "dur": 7.0, "col": "#7fd8ff", "w": 1.5},
	"magnet": {"name": "Tip Jar", "desc": "Coins fly to you and count double", "dur": 15.0, "col": "#ffd23d", "w": 1.5},
}
const ITEMS = {
	"heal": {"name": "Health Potion", "desc": "Restores 1 heart. Use any time.", "price": 15, "col": "#ff4a5a"},
	"bigheal": {"name": "Grand Health Potion", "desc": "Restores all hearts. Use any time.", "price": 35, "col": "#ff2a6a"},
	"energy": {"name": "Energy Drink", "desc": "Refills half your energy. Use any time.", "price": 18, "col": "#4fc3ff"},
	"heart": {"name": "Heart Pie", "desc": "+1 max heart, right away. Pricier each time (3 a run).", "price": 80, "col": "#ff8a9a", "instant": true},
}
# Heart Pie was too strong (half of all shops, same price every time): now 30% of shops, +60% price for each pie
# the team already bought this run, and no more than 3 a run.
# Hearts on the floor took the danger out of a run (5% per veggie + 18% per room, a whole heart each): now rarer
# and worth half a heart.
# Perks: after the 2nd and 4th floor of each kitchen the team picks one of three (game.open_perks). Counts live in
# stats.perks (saved, and seen by the co-op guest); "max" caps how often one can be taken: 1 for every buff (stacks
# made runs too strong), only the Lunch Box potion can come again.
## chip = the effect in a few words, big on the card ("good|bad" for cursed ones; menu.show_perks)
const PERKS = {
	"holster": {"name": "Extra Holster", "desc": "Carry one more weapon.", "chip": "+1 WEAPON", "tier": "epic", "max": 1, "icon": "perk_holster"},
	"sharpen": {"name": "Sharpening Stone", "desc": "Every weapon you carry goes up a level.", "chip": "ALL WEAPONS +1", "tier": "rare", "max": 1, "icon": "perk_sharpen"},
	"ladle": {"name": "Lucky Ladle", "desc": "Chests and shops hold rarer weapons.", "chip": "RARER LOOT", "tier": "common", "max": 1, "icon": "perk_ladle"},
	"saver": {"name": "Energy Saver", "desc": "Shots cost 20% less energy.", "chip": "-20% ENERGY", "tier": "common", "max": 1, "icon": "perk_saver"},
	"battery": {"name": "Big Battery", "desc": "+50 max energy, and a full refill.", "chip": "+50 ENERGY", "tier": "common", "max": 1, "icon": "perk_battery"},
	"orbs": {"name": "Orb Collector", "desc": "Energy orbs give 50% more.", "chip": "ORBS +50%", "tier": "common", "max": 1, "icon": "perk_orbs"},
	"apron": {"name": "Thick Apron", "desc": "+1 max heart.", "chip": "+1 HEART", "tier": "rare", "max": 1, "icon": "perk_apron"},
	"garden": {"name": "Heart Garden", "desc": "Hearts drop twice as often.", "chip": "HEARTS x2", "tier": "common", "max": 1, "icon": "perk_garden"},
	"recipe": {"name": "Grandma's Recipe", "desc": "Health potions heal 1 more heart.", "chip": "POTIONS +1 HEART", "tier": "common", "max": 1, "icon": "perk_recipe"},
	"lunch": {"name": "Lunch Box", "desc": "A health potion, right now.", "chip": "+1 POTION", "tier": "common", "max": 9, "icon": "perk_lunch"},
	"mitts": {"name": "Oven Mitts", "desc": "The first hit in every fight is blocked.", "chip": "BLOCK 1ST HIT", "tier": "rare", "max": 1, "icon": "perk_mitts"},
	"second": {"name": "Second Chance", "desc": "Once this run, getting knocked out leaves you on 1 heart instead.", "chip": "1 REVIVE", "tier": "epic", "max": 1, "icon": "perk_second"},
	"feet": {"name": "Quick Feet", "desc": "Dash comes back 30% sooner.", "chip": "DASH -30% WAIT", "tier": "common", "max": 1, "icon": "perk_feet"},
	"coupon": {"name": "Coupon Book", "desc": "Shop prices 25% lower.", "chip": "SHOP -25%", "tier": "rare", "max": 1, "icon": "perk_coupon"},
	"tipjar": {"name": "Tip Jar", "desc": "Every coin has a 40% chance to count twice.", "chip": "COINS x2 (40%)", "tier": "common", "max": 1, "icon": "perk_tipjar"},
	"savings": {"name": "Savings Account", "desc": "Each new floor pays 10% of your tips (up to 20).", "chip": "+10% TIPS A FLOOR", "tier": "rare", "max": 1, "icon": "perk_savings"},
	"vip": {"name": "VIP Card", "desc": "The cheapest thing in every shop is free.", "chip": "1 FREE ITEM", "tier": "epic", "max": 1, "icon": "perk_vip"},
	"hunter": {"name": "Elite Hunter", "desc": "Elites always drop a power-up and twice the coins.", "chip": "ELITE LOOT x2", "tier": "rare", "max": 1, "icon": "perk_hunter"},
	"knives": {"name": "Sharp Knives", "desc": "+15% damage.", "chip": "+15% DAMAGE", "tier": "common", "max": 1, "icon": "perk_knives"},
	"hands": {"name": "Fast Hands", "desc": "+12% fire rate.", "chip": "+12% FIRE RATE", "tier": "common", "max": 1, "icon": "perk_hands"},
	"chili": {"name": "Chili Glaze", "desc": "Shots have a 15% chance to set veggies on fire.", "chip": "15% FIRE", "tier": "rare", "max": 1, "icon": "perk_chili"},
	"portion": {"name": "Extra Portion", "desc": "One more projectile on every shot (they share the damage, +20% in all).", "chip": "+1 SHOT", "tier": "epic", "max": 1, "icon": "perk_portion"},
	"splash": {"name": "Big Splash", "desc": "Shots are 20% bigger.", "chip": "+20% SHOT SIZE", "tier": "common", "max": 1, "icon": "perk_splash"},
	"strike": {"name": "Lucky Strike", "desc": "10% chance to hit for double damage.", "chip": "10% DOUBLE HIT", "tier": "rare", "max": 1, "icon": "perk_strike"},
	"heavy": {"name": "Heavy Hand", "desc": "Melee hits twice as hard and gives twice the energy.", "chip": "MELEE x2", "tier": "common", "max": 1, "icon": "perk_heavy"},
	"combo": {"name": "Long Combo", "desc": "Combos wait 1 more second before they break.", "chip": "COMBO +1s", "tier": "common", "max": 1, "icon": "perk_combo"},
	"charge": {"name": "Quick Charge", "desc": "Ultimate charges 25% faster.", "chip": "ULT +25% FASTER", "tier": "rare", "max": 1, "icon": "perk_charge"},
	"warm": {"name": "Warm Start", "desc": "Start every floor with 30% ultimate.", "chip": "START WITH 30% ULT", "tier": "common", "max": 1, "icon": "perk_warm"},
	"shoes": {"name": "Light Shoes", "desc": "+10% move speed.", "chip": "+10% SPEED", "tier": "common", "max": 1, "icon": "perk_shoes"},
	"lasting": {"name": "Long Lasting", "desc": "Power-ups last 50% longer.", "chip": "POWER-UPS +50%", "tier": "common", "max": 1, "icon": "perk_lasting"},
	"treats": {"name": "Pet Treats", "desc": "Your pet works twice as fast.", "chip": "PET x2 SPEED", "tier": "common", "max": 1, "icon": "perk_treats"},
	"glass": {"name": "Glass Cannon", "desc": "+40% damage, but 1 max heart less.", "chip": "+40% DAMAGE|-1 HEART", "tier": "cursed", "max": 1, "icon": "perk_glass"},
	"greedy": {"name": "Greedy Chef", "desc": "60% more coins, but veggies have 15% more health.", "chip": "+60% COINS|+15% VEGGIE HP", "tier": "cursed", "max": 1, "icon": "perk_greedy"},
	"reckless": {"name": "Reckless", "desc": "+30% fire rate, but dash comes back 50% slower.", "chip": "+30% FIRE RATE|SLOW DASH", "tier": "cursed", "max": 1, "icon": "perk_reckless"},
}
const PERK_TIERS = {"common": {"w": 60.0, "col": "#8a7f8c", "name": "COMMON"}, "rare": {"w": 25.0, "col": "#3a8ee8", "name": "RARE"},
	"epic": {"w": 8.0, "col": "#a35ee8", "name": "EPIC"}, "cursed": {"w": 7.0, "col": "#e0402f", "name": "CURSED"}}
# Challenge rooms: ring the service bell for one timed try; win it for a treasure chest (game.start_challenge).
const CHALLENGE_CHANCE = 0.4
const CHALLENGES = {   # goal 0: hold out till the clock runs down. Each has its own prize (D.PRIZES).
	"survive": {"name": "Untouchable", "t": 25.0, "goal": 0, "col": "#8fdcc8", "prize": "chest"},   # all harder (user, 2026-12: "the challenges are very easy")
	"speed": {"name": "Rush Order", "t": 20.0, "goal": 18, "col": "#ffc23d", "prize": "coins"},
	"knife": {"name": "Knife Fight", "t": 25.0, "goal": 10, "col": "#ef4b3f", "prize": "level"},
	"hot": {"name": "Hot Floor", "t": 25.0, "goal": 0, "col": "#ff7a2a", "prize": "chest"},
	"pot": {"name": "Guard the Pot", "t": 30.0, "goal": 0, "col": "#c8945a", "prize": "perk", "hp": 14, "crowd": 16},   # a crowd goes for it (user)
	"golden": {"name": "Golden Veggie", "t": 10.0, "goal": 1, "col": "#ffd23d", "prize": "coins"},
	"combo": {"name": "Combo King", "t": 20.0, "goal": 20, "col": "#ff8ad8", "prize": "heart"},
	"ammo": {"name": "Short on Ammo", "t": 30.0, "goal": 10, "col": "#9fe0ff", "prize": "level", "energy": 50.0},   # a 50-energy tank, every shot paid from it, a free one 1 (user)
	"elite": {"name": "Elite Duel", "t": 45.0, "goal": 10, "col": "#b48cff", "prize": "perk"},
}
const PRIZES = {"coins": "25 tips", "heart": "Full health", "perk": "Pick a perk", "level": "Your weapon +1 level", "chest": "A treasure chest"}
const PRIZE_COINS = 25
## Double or nothing: ring the bell again after a win; goals x1.5 in 85% of the time (hold-outs last 30% longer).
## Win: the prize twice (a golden chest for a chest, +1 max heart with the heal). Lose: nothing.
const DOUBLE = {"goal": 1.5, "t": 0.85, "hold": 1.3}

static func challenge_text(kind: String, goal := -1, t := -1.0) -> String:
	var d: Dictionary = CHALLENGES[kind]
	var g: int = d.goal if goal < 0 else goal
	var s: int = int(d.t if t < 0 else t)
	match kind:
		"survive": return "Survive %d seconds without getting hit." % s
		"speed": return "Chop %d veggies in %d seconds." % [g, s]
		"hot": return "The floor bursts into flames. Don't get burnt for %d seconds." % s
		"pot": return "The veggies go for the soup pot. Keep it standing for %d seconds." % s
		"golden": return "A golden veggie runs from you. Catch it within %d seconds!" % s
		"combo": return "Reach a x%d combo within %d seconds." % [g, s]
		"ammo": return "Only %d energy, every shot costs! Chop %d veggies with it." % [int(d.energy), g]
		"elite": return "%d elite veggies. Chop them all within %d seconds." % [g, s]
	return "Guns are off! Chop %d veggies with your kitchen tool in %d seconds." % [g, s]

const HEART_DROP_KILL = 0.02
# Power-ups were everywhere (13% per veggie, 20% per broccoli): now 4% (6%), elites 35%, props 3%, chests 25%.
const POWER_KILL = 0.04
const HEART_DROP_ROOM = 0.1
const HEART_PICKUP_HP = 1
const HEART_PIE_SHOP = 0.3
const HEART_PIE_STEP = 0.6
const HEART_PIE_MAX = 3
const PW_PRICE = {"rapid": 20, "power": 22, "spread": 22, "speed": 18, "shield": 25, "freeze": 28, "magnet": 18}
const BELT_MAX = 4

const THEMES = [
	{"key": "diner", "name": "The Greasy Spoon", "song": "diner", "void": "#26151d", "accent": "#ffc23d", "dust": "#ffffff", "ice": false, "ambient": Color(0.84, 0.81, 0.88), "boss_ambient": Color(0.77, 0.73, 0.81)},
	{"key": "pantry", "name": "The Frozen Pantry", "song": "pantry", "void": "#121a2b", "accent": "#9be7ff", "dust": "#ffffff", "ice": true, "ambient": Color(0.74, 0.8, 0.92), "boss_ambient": Color(0.67, 0.72, 0.84)},
	{"key": "grill", "name": "The Inferno Grill", "song": "grill", "void": "#120909", "accent": "#ff7a2f", "dust": "#9b8a88", "ice": false, "ambient": Color(0.72, 0.6, 0.58), "boss_ambient": Color(0.7, 0.58, 0.56)},
	{"key": "sushi", "name": "The Sushi Bar", "song": "sushi", "void": "#0d1820", "accent": "#ff8a6a", "dust": "#e8f4ff", "ice": false, "ambient": Color(0.8, 0.83, 0.9), "boss_ambient": Color(0.72, 0.75, 0.82)},
	{"key": "banquet", "name": "The Grand Banquet", "song": "banquet", "void": "#170a12", "accent": "#ffcf5a", "dust": "#fff4e0", "ice": false, "ambient": Color(0.72, 0.62, 0.7), "boss_ambient": Color(0.66, 0.57, 0.64)},
	{"key": "bakery", "name": "The Bakery", "song": "diner", "void": "#1f140c", "accent": "#ffb85a", "dust": "#fff3d8", "ice": false, "ambient": Color(0.86, 0.8, 0.76), "boss_ambient": Color(0.78, 0.72, 0.68)},
	{"key": "taco", "name": "The Taco Truck", "song": "grill", "void": "#0c1a18", "accent": "#ff7a3a", "dust": "#ffe8b0", "ice": false, "ambient": Color(0.84, 0.8, 0.78), "boss_ambient": Color(0.76, 0.72, 0.7)},
	{"key": "market", "name": "The Fruit Market", "song": "sushi", "void": "#1a1208", "accent": "#ff5a5a", "dust": "#fff3d8", "ice": false, "ambient": Color(0.82, 0.84, 0.78), "boss_ambient": Color(0.74, 0.76, 0.7)},
	{"key": "candy", "name": "The Candy Factory", "song": "pantry", "void": "#2a1020", "accent": "#ff8ad8", "dust": "#ffffff", "ice": false, "ambient": Color(0.9, 0.82, 0.88), "boss_ambient": Color(0.8, 0.72, 0.8)},
	{"key": "pizza", "name": "The Pizza Oven", "song": "diner", "void": "#160c08", "accent": "#ff5a3c", "dust": "#fff0d0", "ice": false, "ambient": Color(0.8, 0.72, 0.68), "boss_ambient": Color(0.72, 0.64, 0.6)},
	{"key": "curry", "name": "The Curry House", "song": "grill", "void": "#1a0c10", "accent": "#ffb83a", "dust": "#ffe0a0", "ice": false, "ambient": Color(0.82, 0.72, 0.66), "boss_ambient": Color(0.74, 0.64, 0.6)},
	{"key": "noodle", "name": "The Noodle Shop", "song": "pantry", "void": "#120c0a", "accent": "#ff4a3a", "dust": "#fff3e0", "ice": false, "ambient": Color(0.74, 0.7, 0.72), "boss_ambient": Color(0.68, 0.64, 0.66)},
	{"key": "dimsum", "name": "The Dim Sum Palace", "song": "sushi", "void": "#1a0808", "accent": "#ffcf3a", "dust": "#fff3e0", "ice": false, "ambient": Color(0.84, 0.74, 0.72), "boss_ambient": Color(0.76, 0.66, 0.64)},
	{"key": "wedding", "name": "The Wedding Hall", "song": "banquet", "void": "#1e1418", "accent": "#ffb8d0", "dust": "#ffffff", "ice": false, "ambient": Color(0.9, 0.86, 0.88), "boss_ambient": Color(0.8, 0.76, 0.8)},
	{"key": "lab", "name": "The Midnight Lab", "song": "banquet", "void": "#080c10", "accent": "#7dff8a", "dust": "#c8ffd8", "ice": false, "ambient": Color(0.62, 0.74, 0.7), "boss_ambient": Color(0.56, 0.68, 0.64)},
]
# Legendary halved (0.6/2/7/10/13 before) when each legendary got its own power: finding one should be rare.
const TIER_W = [[55.0, 30.0, 12.0, 3.0, 0.3, 0.0], [35.0, 34.0, 20.0, 9.0, 1.0, 0.15], [18.0, 30.0, 28.0, 17.0, 3.5, 0.4], [14.0, 27.0, 29.0, 20.0, 5.0, 0.6], [10.0, 24.0, 30.0, 23.0, 6.5, 0.9]]
const QUIPS_CLEAR = ["CLEAN PLATE!", "ORDER UP!", "CHEF'S KISS!", "NICE CHOP!"]
const QUIPS_HURT = ["OUCH!", "YIKES!", "HOT HOT!", "OOF!"]
const QUIPS_KILL = ["SPLAT!", "SQUISH!", "DICED!", "MASHED!"]
## The game's story (user): why the chefs fight the veggies. Its pages open the first PLAY (and the Codex's Story
## button), each boss says its line under its name, and the win screen tells the end.
const LORE = [
	{"title": "The Storm", "text": "One stormy night, lightning struck the big fridge behind the town's kitchens. By morning, every veggie inside was awake. They could walk. They could talk. They could throw things."},
	{"title": "Long Live the King", "text": "The first to wake was a big, bossy cabbage. He put a pot lid on his head, called himself King Cabbage and told the others: \"For years the chefs have chopped us. Now it's our turn!\" That night the veggies took every kitchen in town and locked the chefs out."},
	{"title": "Order Up!", "text": "The chefs want their kitchens back. Fight your way down, floor by floor, kitchen by kitchen. Somewhere at the very bottom, someone is giving the orders. Grab a weapon, chef. Dinner won't cook itself."},
]
const BOSS_LINES = {
	"King Cabbage": "\"These kitchens belong to the veggies now!\"",
	"Sundae Supreme": "\"You beat the King? Brrr. Chill out, chef.\"",
	"Chili Con Carnage": "\"Lucky so far. Now things get spicy.\"",
	"Kraken Maki": "\"Eight arms, and not one chef allowed.\"",
	"Le Grand Fromage": "\"The storm? That was me. Every veggie works for the Big Cheese.\"",
	"Baron Baguette": "\"En garde, chef! This bakery rises with the veggies.\"",
	"El Taco Loco": "\"Hot salsa, hotter temper. Let's dance!\"",
	"Prince Pineapple": "\"Kneel before the crown of the fruit market!\"",
	"Gummy Goliath": "\"Me big. Me bouncy. You small.\"",
	"Don Pepperoni": "\"This oven's my turf. Nobody slices my pie.\"",
	"Maharaja Masala": "\"Taste the heat of a thousand spices!\"",
	"Ramen Ronin": "\"My broth is hot, my blade is hotter.\"",
	"Steamer Stack": "\"More buns than you have bullets, chef!\"",
	"The Cake Colossus": "\"The Big Cheese sent me. Three tiers, and every one wants you gone.\"",
	"Dr. Frankenfurter": "\"A fresh test subject! Hold still, this won't hurt... much.\"",
}
const LORE_END = "The last kitchen is won, and with its boss gone the spell fades. The veggies are just veggies again: a little confused, a little sorry. The kitchens are open, the stoves are hot, and tonight, dinner is served."
const QUIPS_LOSE = ["The broccoli sends its regards.", "Back to dish duty.", "Even the onion is crying for you.", "Tough crowd tonight."]
const BOSS_DPS_CAP = [0.045, 0.035, 0.02]   # share of its health a boss can lose in a second, by kitchen: an evolved mythic ended the last boss in half a minute, faster than the first one
# Each kitchen is 3 floors: 2 normal floors that end at an exit hatch, then a 3rd floor with the boss.
const FLOORS_PER_KITCHEN = 3

# Combo: veggies chopped in a chain, each within COMBO_TIME of the last. Reaching a tier pays out once per chain
# (past the last tier, every 25 more pays it again).
const COMBO_TIME = 2.2
# Weapon upgrades: a copy of a weapon you carry levels it up (+1..+3): more damage and fire rate per level,
# same energy per shot. Chests and shops sometimes offer such a copy on purpose; a maxed copy turns into tips.
const WEAPON_MAX_LV = 3
const LV_DMG = 0.25
const LV_RATE = 0.10
## Attachments: each level a weapon gains (a copy picked up, Sharpening Stone, a level prize, the Silence pact) lets its
## chef fit one of three on it (game._offer_mod), up to WEAPON_MAX_LV, never the same twice. "shots": only on weapons
## that fire shots (game.shoots). v: how much. Levels fitted before attachments existed keep LV_DMG / LV_RATE (game.lv_dmg).
const MODS = {
	"whetstone": {"name": "Whetstone", "chip": "+35% DAMAGE", "desc": "This weapon hits 35% harder.", "icon": "perk_sharpen", "col": "#ff6a4a", "v": 0.35},
	"gears": {"name": "Greased Gears", "chip": "+30% FIRE RATE", "desc": "This weapon fires 30% faster.", "icon": "perk_hands", "col": "#ffb43d", "v": 0.3},
	"eco": {"name": "Eco Burner", "chip": "-40% ENERGY", "desc": "Shots from this weapon cost 40% less energy.", "icon": "perk_saver", "col": "#4fc3ff", "v": 0.4},
	"twin": {"name": "Twin Nozzle", "chip": "+1 SHOT", "desc": "One more full-power shot every time it fires.", "icon": "perk_portion", "col": "#ffdf5a", "v": 1, "shots": true},
	"hot": {"name": "Hot Sauce Tip", "chip": "SETS ON FIRE", "desc": "Its shots set veggies on fire.", "icon": "perk_chili", "col": "#ff3d2e", "v": 1.5, "shots": true},
	"frost": {"name": "Frost Coil", "chip": "SLOWS", "desc": "Its shots slow veggies down.", "icon": "power_freeze", "col": "#9fe8ff", "v": 1.2, "shots": true},
	"skewer": {"name": "Skewer Tip", "chip": "+1 PIERCE", "desc": "Its shots go through one more veggie.", "icon": "weapon_skewer", "col": "#e8c48a", "v": 1, "shots": true},
	"rubber": {"name": "Rubber Rim", "chip": "+2 BOUNCES", "desc": "Its shots bounce off walls twice.", "icon": "weapon_chicken", "col": "#ff8ad8", "v": 2, "shots": true},
	"lucky": {"name": "Lucky Charm", "chip": "+20% DOUBLE HIT", "desc": "Its shots have 20% more chance to hit for double.", "icon": "perk_strike", "col": "#5ee07a", "v": 0.2, "shots": true},
	"barrel": {"name": "Long Barrel", "chip": "+30% SIZE & RANGE", "desc": "Bigger shots that fly further.", "icon": "perk_splash", "col": "#c06bff", "v": 0.3},
	"clip": {"name": "Battery Clip", "chip": "KILLS GIVE ENERGY", "desc": "Each veggie its shots chop gives 4 energy back.", "icon": "perk_battery", "col": "#4fe0c0", "v": 4.0, "shots": true},
	"spice": {"name": "Spice Rack", "chip": "ULT +30% FASTER", "desc": "Your ultimate charges 30% faster while you hold it.", "icon": "perk_charge", "col": "#ff9a3d", "v": 0.3},
}
## Mythic EVOLUTION (user: the old awakening came every few rooms and did nothing that lasted). Each mythic fills
## its own bar its own way (game.evo_add, "how"); full, it evolves once a run, for good: a new name and look
## (weapon_<id>_evo), a lasting power ("power") and a finisher the chef can unleash once in every boss fight ("fin").
const EVOLVE = {
	"katana": {"name": "Head Chef's Masamune", "goal": 8.0, "how": "Full 5-mark strokes", "power": "Up to 8 marks from farther away, and every cut keeps burning", "fin": "A THOUSAND CUTS", "fin_desc": "Time stops and the boss is cut twelve times"},
	"mirror": {"name": "Grand Patissier's Prism", "goal": 40.0, "how": "Seconds your beam is on veggies", "power": "Always three beams, and 2 more bounces each", "fin": "HALL OF MIRRORS", "fin_desc": "Mirrors ring the boss and the beam bounces between them twenty times"},
	"pantry": {"name": "Bottomless Pantry", "goal": 15.0, "how": "Ingredients picked up", "power": "Every shot carries two ingredients at once", "fin": "BANQUET RAIN", "fin_desc": "Every kind of ingredient rains down on the boss"},
	"cookbook": {"name": "Forbidden Cookbook", "goal": 25.0, "how": "Different pages fired", "power": "Two pages a shot, rare or better, for the price of one", "fin": "THE LAST RECIPE", "fin_desc": "The book opens and fires its legendary and mythic pages all at once"},
	"puppet": {"name": "Marionette King's Ladle", "goal": 15.0, "how": "Kills by your puppets", "power": "Up to 5 puppets, and they follow you room to room for the whole floor", "fin": "STRINGS OF FATE", "fin_desc": "The boss is strung up for 5 seconds: it can't act and takes double damage"},
	"grilled": {"name": "Presidential Grilled Cheese", "goal": 40.0, "how": "Veggies coated in cheese", "power": "Two coated veggies are enough, and every pop coats the ones around it", "fin": "CHEESE METEOR", "fin_desc": "A giant grilled cheese drops on the boss and glues it in place"},
	"brush": {"name": "Grand Master's Brush", "goal": 30.0, "how": "Veggies caught in your sauce rings", "power": "Bigger rings that set everything inside on fire, and pools that last twice as long", "fin": "THE MASTERPIECE", "fin_desc": "The brush paints a ring round the boss by itself, then it all goes up"},
	"michelin": {"name": "Golden Star Wand", "goal": 45.0, "how": "Seconds at 3 stars", "power": "A hit costs a star only half the time, and a 4th star makes every shot home in", "fin": "THE CRITIC'S VERDICT", "fin_desc": "Golden stars rain down on the boss"},
	"yesterday": {"name": "Tomorrow's Special", "goal": 40.0, "how": "Hits by your ghost", "power": "Two ghosts, and a ghost catches a shot for you every 5 seconds", "fin": "REWIND", "fin_desc": "Hearts lost in the last 10 seconds come back, and your last 5 seconds of shots fly at the boss again"},
	"ohio": {"name": "Ohio Final Boss Okra", "goal": 50.0, "how": "Veggies chopped by weird shots", "power": "Two laws a room, and three new ones: flipping, warping and seeding okra", "fin": "OHIO FINAL BOSS", "fin_desc": "The world turns upside down, the boss shrinks and is held for 5 seconds at double damage, and giant okra rain on it"},
	"fusion": {"name": "Fusion Master Wok", "goal": 40.0, "how": "Reactions set off (two elements meeting)", "power": "Every wok carries two elements and reacts as it lands, then leaves a pool of the first; land the third element on that pool for a FUSION blast", "fin": "FUSION OVERDRIVE", "fin_desc": "The boss is frozen solid for 4 seconds while fire, ice and lightning rain down on it."},
	"protein": {"name": "Mr. Universe Shaker", "goal": 5.0, "how": "Times you went SWOLE", "power": "SWOLE lasts 10 seconds, and every punch sends out a shockwave", "fin": "FLEX", "fin_desc": "You flex. The boss freezes in awe for 5 seconds, then a giant fist comes down on it."},
	"drum": {"name": "Thunder Drum", "goal": 5.0, "how": "CRASHes", "power": "A wider beat, a CRASH every 5, and longer stuns", "fin": "THE GRAND FINALE", "fin_desc": "Eight giant beats shake the whole room, the boss stunned all the while"},
}
const EVO_KITCHEN = [1.0, 1.0, 0.6, 0.35, 0.15]   # share of the goal needed, by kitchen (user: a mythic found late must still evolve)
const EVO_BOSS = 3.0      # charge counts x3 while a boss is up...
const EVO_BOSS_DMG = 0.5  # ...and dealing this share of a boss's health with the mythic fills the bar by itself
const EVO_MASTERY = 0.3   # a mythic evolved in any earlier run starts every run with this much (Meta.evolved)
const EVO_SHOW = 1.6      # seconds of the evolution moment
const FIN_PCT = 0.25      # a finisher deals this share of the boss's health (through leaf armour and the damage cap)
const EVO_BOUNCE = 2      # Grand Patissier's Prism: extra bounces on each of its three beams
const MYTHIC_DMG = 1.15   # a mythic in hand hits this much harder...
const MYTHIC_SIZE = 1.2   # ...and its shots are this much bigger (user: it should feel mythic)
const SOUP_HEAL = 2.5   # Golden Ladle: seconds in its soup per half heart
const JUICE_RUSH = 4.0   # Blood Orange Juicer: seconds of double fire rate from a full glass
const PITY_FREE = 20     # mythic pity: chests opened in a row (across runs) with no mythic before it starts...
const PITY_STEP = 0.02   # ...then each one adds 2% that the next chest is a mythic (user: mythics were 1 run in 18)
const UPGRADE_DROP = 0.08   # was 0.25: copies of a carried weapon came up far too often
# Tips: about 20 a floor on average (~16 in kitchen 1, ~25 in kitchen 5), so the vendor stays a real choice.
const COIN_KILL = 0.03     # chance a chopped veggie drops a coin (fewer veggies a room since the playtest: same tips)
const COIN_ELITE = 0.15    # chance an elite drops one (x2 with Big Game Hunter)
const COIN_CRATE = 0.05    # chance a broken crate or sack drops one
const KILLS_PER_STAR = 15  # end-of-run stars for veggies chopped (10 before fights had 20+ veggies)
const CLEAR_TIPS = 2      # tips a cleared fight room drops
const ROOM_VEGGIES = 16    # (was 20: a floor took 3-5 minutes, a run over an hour) veggies in a fight room on the first floor of kitchen 1, over 2+ waves (game.lock_room)
const FOOT_RY = 6.0        # half-height of a chef's footprint against walls and obstacles (its half-width stays p.r)
const MAX_FIGHTS = 4       # fight rooms on a floor at most (user); attached altar/secret/challenge rooms are extra
const EXIT_DIST = 5        # the exit or boss room is at least this many rooms from the start (World.make_floor)
const MAXED_TIPS = 6
# Altars: some floors have an extra room with one pact: a price and a gift, taken once (game.take_pact).
const ALTAR_CHANCE = 0.6   # user: more altars (was 0.35)
## chip = "price|gift" in a few big words (red and green pills on the altar's sign, hud._tooltip_box)
const PACTS = {
	"fire": {"name": "Pact of Fire", "chip": "-1 HEART|+30% DAMAGE", "cost": "Lose 1 max heart", "gain": "+30% damage for the rest of the run", "col": "#ff5a3c"},
	"haste": {"name": "Pact of Haste", "chip": "-1 HEART|+25% FIRE RATE", "cost": "Lose 1 max heart", "gain": "+25% fire rate for the rest of the run", "col": "#ffdf5a"},
	"greed": {"name": "Pact of Greed", "chip": "ALL TIPS|LEGENDARY WEAPON", "cost": "All your tips (at least 30)", "gain": "A legendary weapon", "col": "#ffc23d"},
	"storm": {"name": "Pact of Storms", "chip": "-60 ENERGY|+1 HEART", "cost": "60 max energy, for good", "gain": "+1 max heart and full health", "col": "#4fc3ff"},
	"gamble": {"name": "Gambler's Altar", "chip": "50%: -1 HEART|50%: +2 HEARTS", "cost": "Flip a coin", "gain": "Heads: +2 max hearts. Tails: lose 1 max heart", "col": "#b48cff"},
	"kind": {"name": "Kind Altar", "chip": "FREE|FULL HEALTH", "cost": "Nothing at all", "gain": "Full health and +20% ult charge", "col": "#8fdcc8"},
	"trade": {"name": "Altar of Trade", "chip": "YOUR WEAPON|RARER WEAPON", "cost": "The weapon in your hand", "gain": "A random weapon one rarity higher", "col": "#ff9a3c"},
	"echo": {"name": "Altar of Echoes", "chip": "-1 HEART|COPY A PERK", "cost": "Lose 1 max heart", "gain": "Another copy of a perk you have", "col": "#c890ff"},
	"horde": {"name": "Altar of the Horde", "chip": "MORE VEGGIES|TIPS x2", "cost": "More veggies in every fight, this floor and the next 2", "gain": "Double tips and ingredients on those floors", "col": "#6cc456"},
	"wind": {"name": "Altar of the Wind", "chip": "VEGGIES FASTER|YOU FASTER", "cost": "Veggies 15% faster for the rest of the run", "gain": "You run 25% faster and dash twice as often", "col": "#9fe0ff"},
	"silence": {"name": "Altar of Silence", "chip": "NO ULT, 3 FLOORS|WEAPONS +1", "cost": "Your ultimate stops charging, this floor and the next 2", "gain": "Every weapon you carry +1 level", "col": "#a89aaa"},
	"cursed": {"name": "Cursed Chest", "chip": "TOUGH WAVE|LEGENDARY CHEST", "cost": "A wave of tough veggies comes for you", "gain": "Beat it: a legendary chest, now and then a mythic", "col": "#ff3045"},
	"damned": {"name": "Altar of the Damned", "chip": "CURSED FOREVER|CURSED WEAPON", "cost": "Its curse stays with you for good", "gain": "A cursed weapon", "col": "#ff36c8"},
	"fate": {"name": "Altar of Fate", "chip": "RANDOM CURSE|RANDOM PERK", "cost": "A random curse for the rest of the run", "gain": "A random perk", "col": "#ffd23d"},
}
const CURSED_WAVE = 10     # Cursed Chest: veggies in its wave (was 6) ...
const CURSED_ELITES = 4    # ...how many of them elite (was 2)
const CURSED_MYTHIC = 0.15 # ...and the chest's mythic chance (was 0.4; user: too easy)
const PACT_FLOORS = 3   # Horde and Silence: the floor they're taken on and the next 2
const CURSES = {"pricey": "Shops cost 20% more", "tough": "Veggies have 10% more health", "weak": "25 less max energy"}   # Altar of Fate
const MIMIC_CHANCE = 0.15   # a cleared room's chest has teeth (from floor 1-2 on)
## A new player's first runs open the extras one at a time (game.opened = runs started before this one):
## run 1 is fights, chests, the shop and perks; cooking joins on run 2, altars and challenges on 3, the rest on 4.
const OPEN_AT = {"gas": 1, "cook": 1, "order": 2, "altar": 2, "challenge": 2, "secret": 3, "mimic": 3}
const GAS_CHANCE = 0.15   # a fight room's crate or sack is a gas canister instead: shot, it blows up the veggies around it
const GAS_BLAST = {"r": 95.0, "dmg": 7.0}   # damage x the floor's veggie toughness (game.hp_scale)
const SECRET_CHANCE = 0.5   # a floor hides a treasure room behind a cracked wall
const SECRET_HP = 10.0      # damage that wall takes before it crumbles
const COMBO_TIERS = [   # [kills, name, colour, tips, energy orbs]
	[5, "NICE!", "#ffdf5a", 0, 0], [10, "GREAT!", "#ff9a2a", 1, 1], [20, "SIZZLING!", "#ff5a3c", 1, 2],
	[35, "CHAOS!", "#b48cff", 2, 3], [50, "MASTER CHEF!", "#ff5ad8", 3, 4],
]

## The highest tier a combo of n has reached, or [] below the first.
static func combo_tier(n: int) -> Array:
	var best = []
	for t in COMBO_TIERS:
		if n >= t[0]: best = t
	return best

# Pets follow their chef and help (pets.gd); bought with stars on the Pets screen, one per run.
const PETS = {
	"peep": {"name": "Peep", "what": "Chick", "cost": 0, "col": "#ffd23d", "desc": "Fetches coins, orbs and hearts for you."},
	"whisk": {"name": "Whisk", "what": "Cat", "cost": 80, "col": "#f2a65a", "desc": "Pounces on nearby veggies every few seconds."},
	"buzz": {"name": "Buzz", "what": "Bee", "cost": 120, "col": "#ffc23d", "desc": "Fires little stingers at the nearest veggie."},
	"shelly": {"name": "Shelly", "what": "Turtle", "cost": 150, "col": "#6cc456", "desc": "Blocks an enemy bullet every few seconds."},
}

# Ultimate charge, in points: only time charges it, ULT_FIGHT a second, fight or no fight (user: not per kill),
# so the average chef (ULT_BASE) is ready every 25 s. CHARS[*].ult_cost comes from --ultbench.
const ULT_FIGHT = 4.4
const ULT_BASE = 110.0   # the average chef's ult_cost. Each cost = ULT_BASE x that ult's value / the average value, where value =
# extra damage over 10 s + 10 per hit avoided vs. not using it (--ultbench, starter gun and Honey Dipper averaged, 12 seeds)

## "fast", "steady" or "slow": how a chef's ult cost compares with the average, for the chef screen.
static func ult_speed(c: Dictionary) -> String:
	return "fast" if c.ult_cost < ULT_BASE * 0.93 else ("slow" if c.ult_cost > ULT_BASE * 1.07 else "steady")

# Energy: every weapon except a chef's starter spends it per shot; veggies drop orbs, each new floor refills half.
const ENERGY_MAX = 200.0
const ENERGY_PER_SEC = [2.0, 3.0, 4.0, 5.0, 7.0, 8.0, 7.0]   # what holding fire drains per second, by rarity (whole: the stat screens show it; was 5.5 and 8.5)
## The DPS on a weapon's card (Game.dps) where shots x rate is far off: bursts, pools, orbits, helpers, charged shots. What it really does
## to one veggie from its best distance, measured by --powercheck, which lists any card more than a third off.
const DPS = {
	"egg": 65, "pizza": 75, "ladle": 135, "blender": 150, "sprinkle": 330, "salt": 65, "noodle": 50, "garlic": 75, "jelly": 50, "kebab": 60,
	"dumpling": 60, "rocket": 70, "ice": 45, "spoon": 70, "mortar": 55, "cherry": 120, "ramen": 45, "cloves": 130, "wok": 150, "fondue": 95,
	"crepe": 365, "goldegg": 160, "meteor": 190, "soda": 35, "microwave": 60, "pressure": 35, "fortune": 65, "drone": 60, "squidink": 95, "onigiri": 55,
	"sashimi": 85, "santoku": 60, "katana": 230, "revolver": 65, "toaster": 55, "cookbook": 220, "grilled": 140, "brush": 170, "michelin": 290, "yesterday": 195,
	"bolas": 90, "cooker": 35, "gingerbread": 200, "stinkbomb": 30, "cutter": 75, "boiler": 70, "cutout": 35, "coinop": 195, "portal": 85,
	"fusion": 105,
}
const NUM_X = 10   # every damage number the player sees is x10, so all are whole (a tomato takes 30, Ketchup hits 10); the data underneath stays small
const ENERGY_ORB = 6.0

## Energy one shot of weapon k costs: priced so weapons of a rarity drain alike per second of fire. Starters are free.
## A weapon's effects, as Px.FX_ICON keys in a fixed order (the little icons on its slot, its info box and the Codex).
## Weapon pairings: two held weapons whose traits match (pair_tags: their effect icons, plus melee, rapid fire and heavy
## hits) give both of them "fx" while held. fx keys: dmg, rate (+x), energy (-x cost), size (+x), burn (dps), slow,
## pierce, bounce (+n), crit (+x double hit), clip (energy a kill). Attachments count: Hot Sauce Tip makes a weapon "burn".
const PAIRS = {
	"steam": {"name": "Steam", "a": "burn", "b": "ice", "col": "#bfeaff", "desc": "Both burn and slow. +15% damage", "fx": {"dmg": 0.15, "burn": 1.5, "slow": 1.2}},
	"flambe": {"name": "Flambe", "a": "burn", "b": "explode", "col": "#ff7a3d", "desc": "+30% damage", "fx": {"dmg": 0.3}},
	"hot_pot": {"name": "Hot Pot", "a": "burn", "b": "rapid", "col": "#ff4a3a", "desc": "Both burn. +15% fire rate", "fx": {"burn": 1.5, "rate": 0.15}},
	"flash_freeze": {"name": "Flash Freeze", "a": "ice", "b": "chain", "col": "#7fe8ff", "desc": "Both slow. +25% fire rate", "fx": {"slow": 1.2, "rate": 0.25}},
	"surf_turf": {"name": "Surf & Turf", "a": "melee", "b": "heavy", "col": "#ff8a6a", "desc": "+25% damage", "fx": {"dmg": 0.25}},
	"knife_fork": {"name": "Knife & Fork", "a": "melee", "b": "pierce", "col": "#dfe5ec", "desc": "+15% damage. Kills give energy", "fx": {"dmg": 0.15, "clip": 4.0}},
	"dual_blades": {"name": "Dual Blades", "a": "melee", "b": "melee", "col": "#e8eef4", "desc": "+25% swing rate", "fx": {"rate": 0.25}},
	"fast_food": {"name": "Fast Food", "a": "rapid", "b": "rapid", "col": "#ffdf5a", "desc": "-35% energy cost", "fx": {"energy": 0.35}},
	"skewers": {"name": "Skewers", "a": "pierce", "b": "heavy", "col": "#e8c48a", "desc": "+1 pierce. +15% damage", "fx": {"pierce": 1, "dmg": 0.15}},
	"popcorn": {"name": "Popcorn", "a": "explode", "b": "split", "col": "#fff3c4", "desc": "+25% damage. Bigger shots", "fx": {"dmg": 0.25, "size": 0.2}},
	"meatballs": {"name": "Meatballs", "a": "bounce", "b": "pierce", "col": "#ff8ad8", "desc": "+2 bounces", "fx": {"bounce": 2}},
	"sweet_sour": {"name": "Sweet & Sour", "a": "homing", "b": "split", "col": "#ffb52e", "desc": "+20% double hit", "fx": {"crit": 0.2}},
	"tenderizer": {"name": "Tenderizer", "a": "knock", "b": "heavy", "col": "#c06bff", "desc": "+20% damage. Bigger shots", "fx": {"dmg": 0.2, "size": 0.2}},
}

## A weapon's traits for pairings (D.PAIRS); `mods` are the attachments fitted on it.
static func pair_tags(wk: String, mods: Array = []) -> Array:
	var w: Dictionary = WEAPONS[wk]
	var t = effects(w)
	if w.has("melee"): t.append("melee")
	if float(w.rate) >= 7.0: t.append("rapid")
	if float(w.dmg) >= 3.0: t.append("heavy")
	for m in mods:
		var add = {"hot": "burn", "frost": "ice", "skewer": "pierce", "rubber": "bounce"}.get(m, "")
		if add != "" and not t.has(add): t.append(add)
	return t

## The pairings among weapons wks (tags[i] their pair_tags): [[pair id, weapon a, weapon b], ...].
static func pairs_for(wks: Array, tags: Array) -> Array:
	var out = []
	for i in wks.size():
		for j in range(i + 1, wks.size()):
			for id in PAIRS:
				var pr: Dictionary = PAIRS[id]
				if (tags[i].has(pr.a) and tags[j].has(pr.b)) or (tags[i].has(pr.b) and tags[j].has(pr.a)): out.append([id, wks[i], wks[j]])
	return out

static func effects(w: Dictionary) -> Array:
	var out = []
	if w.has("burn"): out.append("burn")
	if w.has("chain"): out.append("chain")
	if w.has("slow") or w.has("frost") or w.has("freeze"): out.append("ice")
	if w.has("explode"): out.append("explode")
	if w.has("stun"): out.append("stun")
	if w.has("homing"): out.append("homing")
	if w.get("pierce", 0) > 0 and not w.has("melee"): out.append("pierce")
	if w.get("bounce", 0) > 0: out.append("bounce")
	if w.has("pull"): out.append("pull")
	if w.has("knock"): out.append("knock")
	if w.has("split"): out.append("split")
	return out

static func shot_cost(k: String) -> float:
	for c in CHARS.values():
		if c.weapon == k: return 0.0
	var w: Dictionary = WEAPONS[k]
	if w.has("heat") or w.has("melee") or w.has("tip") or w.has("coin") or w.has("possessed"): return 0.0   # the Coin-Op pays in tips, the Peeler feeds itself   # it overheats instead; melee never needs energy; the Tip Flipper costs a tip
	return ENERGY_PER_SEC[w.tier] * (1.0 / w.rate + w.get("charge", 0.0))

## "2-3" for the 8th floor of a run (kitchen 2, floor 3); n counts from 1.
static func floor_name(n: int) -> String:
	n = maxi(n, 1)
	return "%d-%d" % [(n - 1) / FLOORS_PER_KITCHEN + 1, (n - 1) % FLOORS_PER_KITCHEN + 1]

# Missions: 3 daily and 2 weekly are drawn from these (same for everyone, by date). Progress adds up over runs
# from the run stats; "floor_max" keeps the best floor instead, "by:<veggie>" counts kills of that veggie.
const MISSIONS_DAILY = [
	{"id": "kills60", "text": "Chop 250 veggies", "stat": "kills", "goal": 250, "stars": 8},
	{"id": "tomato25", "text": "Chop 100 tomatoes", "stat": "by:tomato", "goal": 100, "stars": 8},
	{"id": "onion12", "text": "Make 50 onions cry for the last time", "stat": "by:onion", "goal": 50, "stars": 8},
	{"id": "boss1", "text": "Defeat a boss", "stat": "bosses", "goal": 1, "stars": 10},
	{"id": "tips80", "text": "Earn 50 tips", "stat": "tips_earned", "goal": 50, "stars": 8},
	{"id": "ult3", "text": "Use your ultimate 3 times", "stat": "ults", "goal": 3, "stars": 8},
	{"id": "dash40", "text": "Dash 40 times", "stat": "dashes", "goal": 40, "stars": 6},
	{"id": "floor2", "text": "Reach kitchen 2 (floor 2-1)", "stat": "floor_max", "goal": 4, "stars": 10},
	{"id": "buy2", "text": "Buy 2 things from the vendor", "stat": "buys", "goal": 2, "stars": 8},
	{"id": "potion2", "text": "Drink 2 potions", "stat": "potions", "goal": 2, "stars": 6},
	{"id": "combo15", "text": "Chain a x15 combo", "stat": "combo:15", "goal": 1, "stars": 8},
	{"id": "daily1", "text": "Play the daily challenge", "stat": "daily", "goal": 1, "stars": 8},
]
const MISSIONS_WEEKLY = [
	{"id": "kills600", "text": "Chop 2,400 veggies", "stat": "kills", "goal": 2400, "stars": 30},
	{"id": "boss6", "text": "Defeat 6 bosses", "stat": "bosses", "goal": 6, "stars": 35},
	{"id": "win1", "text": "Win a run", "stat": "wins", "goal": 1, "stars": 40},
	{"id": "combo35", "text": "Chain a x35 combo", "stat": "combo:35", "goal": 1, "stars": 30},
	{"id": "daily3", "text": "Play 3 daily challenges", "stat": "daily", "goal": 3, "stars": 30},
	{"id": "tips800", "text": "Earn 400 tips", "stat": "tips_earned", "goal": 400, "stars": 30},
	{"id": "floor4", "text": "Reach the last kitchen (floor 3-1)", "stat": "floor_max", "goal": 7, "stars": 35},
	{"id": "mice40", "text": "Chop 150 kitchen mice", "stat": "by:mouse", "goal": 150, "stars": 30},
]
# The daily challenge: everyone gets the same floors that day, plus one twist.
const DAILY_MODS = [
	{"id": "glass", "name": "Glass Chef", "desc": "Just one heart. Don't get hit."},
	{"id": "horde", "name": "Double Trouble", "desc": "50% more veggies in every wave."},
	{"id": "sale", "name": "Clearance Sale", "desc": "Half-price vendor, and you start with 60 tips."},
	{"id": "fast", "name": "Caffeinated Veggies", "desc": "Veggies move 30% faster."},
	{"id": "lucky", "name": "Lucky Day", "desc": "Chests and the vendor hold much rarer weapons."},
	{"id": "brawl", "name": "Heavy Hitters", "desc": "You hit 50% harder. So do they: veggies get 50% more health."},
	{"id": "armory", "name": "Armory", "desc": "Start with a random epic weapon."},
]

# Spice levels: harder runs that open one at a time (win at the top level you have to open the next).
# Level n keeps every rule below it; each level adds SPICE_STARS to the stars a run pays.
const SPICE = [
	{"name": "Mild", "desc": "Veggies have 25% more health"},
	{"name": "Medium", "desc": "Twice as many elite veggies"},
	{"name": "Hot", "desc": "The vendor charges 25% more"},
	{"name": "Fiery", "desc": "Bosses get 30% more health, veggies 15% more speed"},
	{"name": "Inferno", "desc": "You start with one heart less"},
]
const SPICE_STARS = 0.25
const SPICE_COL = "#ff7a2e"

# Trophies: earned once each, paying stars. "stat" is read by Meta.ach_value: most are one run's stats,
# ACH_LIFETIME ones add up across runs (and show progress on the Trophies screen).
const ACHIEVEMENTS = [
	{"id": "first_chop", "name": "First Chop", "desc": "Chop your first veggie", "stat": "kills", "goal": 1, "stars": 10},
	{"id": "boss1", "name": "Sous Chef", "desc": "Beat a boss", "stat": "bosses", "goal": 1, "stars": 15},
	{"id": "win", "name": "Dinner Is Served", "desc": "Win a run", "stat": "wins", "goal": 1, "stars": 50},
	{"id": "rush", "name": "Rush Hour", "desc": "Win a run in under 15 minutes", "stat": "fast_win", "goal": 1, "stars": 60},
	{"id": "combo20", "name": "On a Roll", "desc": "Reach a x20 combo", "stat": "combo", "goal": 20, "stars": 20},
	{"id": "combo50", "name": "Chop Frenzy", "desc": "Reach a x50 combo", "stat": "combo", "goal": 50, "stars": 50},
	{"id": "tips300", "name": "Big Tipper", "desc": "Earn 150 tips in one run", "stat": "tips_earned", "goal": 150, "stars": 25},
	{"id": "maxed", "name": "Fully Seasoned", "desc": "Level a weapon up to +3", "stat": "maxed", "goal": 1, "stars": 25},
	{"id": "pact", "name": "Sealed the Deal", "desc": "Accept an altar's pact", "stat": "pacts", "goal": 1, "stars": 15},
	{"id": "secret", "name": "Behind the Wall", "desc": "Break into a secret room", "stat": "secrets", "goal": 1, "stars": 20},
	{"id": "mimic", "name": "Not My Lunch", "desc": "Chop a mimic chest", "stat": "by:mimic", "goal": 1, "stars": 20},
	{"id": "clean", "name": "Clean Plate", "desc": "Clear a floor without a scratch", "stat": "clean", "goal": 1, "stars": 30},
	{"id": "coop", "name": "Kitchen Crew", "desc": "Play a run in co-op", "stat": "coop", "goal": 1, "stars": 20},
	{"id": "kills1000", "name": "Veggie Slayer", "desc": "Chop 4,000 veggies in all", "stat": "total_kills", "goal": 4000, "stars": 40},
	{"id": "codex30", "name": "Collector", "desc": "Find 30 different weapons", "stat": "codex", "goal": 30, "stars": 30},
	{"id": "codex60", "name": "Armory Master", "desc": "Find 60 different weapons", "stat": "codex", "goal": 60, "stars": 80},
	{"id": "pets", "name": "Petting Zoo", "desc": "Own every pet", "stat": "pets", "goal": 4, "stars": 30},
	{"id": "spice3", "name": "Turn Up the Heat", "desc": "Win on Spice 3 or hotter", "stat": "spice_win", "goal": 3, "stars": 60},
	{"id": "spice5", "name": "Inferno Chef", "desc": "Win on Spice 5", "stat": "spice_win", "goal": 5, "stars": 150},
	{"id": "streak7", "name": "Regular", "desc": "Play the daily 7 days in a row", "stat": "streak", "goal": 7, "stars": 50},
]
const ACH_LIFETIME = ["total_kills", "codex", "pets", "streak"]

# Outfits: recolour any chef's coat and accent (scarf, apron, belt, hat band). Bought once with stars, just for looks.
# "classic" keeps each chef's own colours.
const OUTFITS = {
	"classic": {"name": "House Colours", "cost": 0, "coat": "", "accent": ""},
	"gold": {"name": "Golden Spatula", "cost": 300, "coat": "#ffd65a", "accent": "#c0392b"},
}
## Outfits taken out of the Wardrobe: what each cost, paid back in stars to whoever bought it (Meta.load).
const OLD_OUTFITS = {"mint": 60, "ketchup": 80, "midnight": 100, "bubblegum": 120}

## Legendary skins: the chef drawn anew (tools/pixel/chefs.py SKINS -> assets/pixel/chefs/<id>/) and its ultimate
## restyled: "art" swaps a sprite the ult draws, "col" tints its effects, "ult" renames it. Looks only; bought with
## stars in the Wardrobe and worn by that one chef.
const SKINS = {
	"gusto_knight": {"chef": "gusto", "name": "Sir Gusto", "title": "Knight of the Round Tablecloth", "cost": 1200, "col": "#7ec8ff",
		"ult": "Excalibur!", "art": {"pan": "skin_excalibur"},
		"ult_desc": "Raises the legendary blade and drives it into the floor. Huge damage all around him and nearby bullets are wiped away."},
	"brutus_viking": {"chef": "brutus", "name": "Brutus the Red", "title": "Raider of the Cold Room", "cost": 1100, "col": "#ff9a2e",
		"ult": "Valhalla Storm", "art": {"cleaver": "skin_axe"},
		"ult_desc": "Four giant axes spin around him for 7 seconds, shredding veggies and blocking bullets."},
	"nonna_witch": {"chef": "nonna", "name": "Witch Nonna", "title": "Brewer of Midnight Soup", "cost": 1000, "col": "#7cf05a",
		"ult": "Witch's Brew", "art": {"pot": "skin_cauldron"},
		"ult_desc": "Heals 1 heart and sets down a bubbling cauldron that fires meatballs at veggies for 9 seconds."},
	"rosa_fairy": {"chef": "rosa", "name": "Fairy Rosa", "title": "The Sugarplum Sprite", "cost": 900, "col": "#8ad8f0",
		"ult": "Fairy Dust", "art": {"sugar": "skin_pixie"}, "dust": ["#c8f4ff", "#fff6b0", "#ffc8f0", "#b8ffd8"],
		"ult_desc": "6 seconds of triple fire rate and extra speed with pixies at her side, and nothing can hurt her."},
	"yuki_kitsune": {"chef": "yuki", "name": "Kitsune Yuki", "title": "Fox Spirit of the Night Market", "cost": 1000, "col": "#7ad8ff",
		"ult": "Foxfire Dance", "ult_desc": "Blinks between up to 8 enemies in blue foxfire, slicing each one, then reappears where she started."},
	"coco_pirate": {"chef": "coco", "name": "Captain Coco", "title": "Queen of the Seven Sweets", "cost": 1100, "col": "#ffc23d",
		"ult": "Cursed Gold", "tint": {"glaze": [1.2, 1.0, 0.5]}, "coat": {"glaze": "#ffc23da0"},
		"ult_desc": "Turns every veggie in the room to cursed gold: stuck for 3.5 seconds and taking 50% more damage."},
	"mei_storm": {"chef": "mei", "name": "Storm Mei", "title": "Caller of the Thunder Wok", "cost": 1000, "col": "#5a8aff",
		"ult": "Thunder Twister", "funnel": ["#3a6aff", "#c8f0ff"], "bolts": true,
		"ult_desc": "A crackling storm spins for 6 seconds, pulling veggies in and zapping them."},
	"pip_robot": {"chef": "pip", "name": "Robo Pip", "title": "Model P1-P, Apprentice Unit", "cost": 900, "col": "#7af0ff",
		"ult": "Robo Rally", "art": {"helper": "skin_robot"},
		"ult_desc": "Three mini robots join in for 8 seconds, chasing veggies and pelting them with meatballs."},
	"tex_phantom": {"chef": "tex", "name": "Phantom Tex", "title": "The Ghost of the Old Grill", "cost": 1100, "col": "#5cffb0",
		"ult": "Haunted Smoke", "art": {"smoke": "skin_ghost"}, "smoke": [0.55, 0.95, 0.8],
		"ult_desc": "Ghostly smoke follows him for 6 seconds: veggies inside turn on each other and smolder, and their shots fizzle out."},
	"fizz_cosmo": {"chef": "fizz", "name": "Cosmo Fizz", "title": "The Scientist from Orbit", "cost": 1200, "col": "#b48aff",
		"ult": "Deep Space Freeze", "tint": {"frost": [0.9, 0.72, 1.5]},
		"ult_desc": "Freezes every veggie in the room in the cold of space for 4 seconds, shatters their shots, and slows a boss to half speed."},
	# second skin per chef
	"gusto_samurai": {"chef": "gusto", "name": "Shogun Gusto", "title": "Lord of the Rising Rice", "cost": 1200, "col": "#ff6a7a",
		"ult": "Blossom Strike", "art": {"pan": "skin_katana"},
		"ult_desc": "Lifts his katana high and drives it into the floor. Huge damage all around him and nearby bullets are cut away."},
	"brutus_gladiator": {"chef": "brutus", "name": "Brutus Maximus", "title": "Champion of the Kitchen Arena", "cost": 1100, "col": "#ffb03a",
		"ult": "Arena of Blades", "art": {"cleaver": "skin_gladius"},
		"ult_desc": "Four bronze swords spin around him for 7 seconds, shredding veggies and blocking bullets."},
	"nonna_queen": {"chef": "nonna", "name": "Queen Nonna", "title": "Her Majesty of Sunday Lunch", "cost": 1000, "col": "#ff8ad8",
		"ult": "Royal Tea Time", "art": {"pot": "skin_teapot"},
		"ult_desc": "Heals 1 heart and sets down the royal teapot, which fires meatballs at veggies for 9 seconds."},
	"rosa_mermaid": {"chef": "rosa", "name": "Mermaid Rosa", "title": "Princess of the Fish Market", "cost": 900, "col": "#4ae0d0",
		"ult": "Tidal Rush", "art": {"sugar": "skin_fish"}, "dust": ["#9af0ff", "#e0fff8", "#7ab8ff", "#c8a8ff"],
		"ult_desc": "6 seconds of triple fire rate and extra speed with goldfish swimming round her, and nothing can hurt her."},
	"yuki_ninja": {"chef": "yuki", "name": "Shadow Yuki", "title": "The Blade Nobody Sees", "cost": 1000, "col": "#b06aff",
		"ult": "Shadow Step", "ult_desc": "Blinks between up to 8 enemies in violet shadow, slicing each one, then reappears where she started."},
	"coco_medusa": {"chef": "coco", "name": "Medusa Coco", "title": "The Stare That Sets Like Fudge", "cost": 1100, "col": "#b8c0b0",
		"ult": "Stone Gaze", "tint": {"glaze": [0.85, 0.88, 0.8]}, "coat": {"glaze": "#a8b0a0b0"},
		"ult_desc": "Turns every veggie in the room to stone: stuck for 3.5 seconds and taking 50% more damage."},
	"mei_sakura": {"chef": "mei", "name": "Blossom Mei", "title": "Spirit of the Spring Garden", "cost": 1000, "col": "#ff8ac8",
		"ult": "Petal Storm", "funnel": ["#ff5a9a", "#ffe0f0"],
		"ult_desc": "A whirl of cherry petals spins for 6 seconds, pulling veggies in and cutting them."},
	"pip_dino": {"chef": "pip", "name": "Dino Pip", "title": "The Littlest Rex", "cost": 900, "col": "#7ae05a",
		"ult": "Dino Stampede", "art": {"helper": "skin_dino"},
		"ult_desc": "Three baby dinos join in for 8 seconds, chasing veggies and pelting them with meatballs."},
	"tex_inferno": {"chef": "tex", "name": "Inferno Tex", "title": "The Rider of the Red Coals", "cost": 1100, "col": "#ff7a2a",
		"ult": "Wildfire Smoke", "art": {"smoke": "skin_ember"}, "smoke": [1.0, 0.5, 0.22],
		"ult_desc": "Burning smoke follows him for 6 seconds: veggies inside turn on each other and smolder, and their shots fizzle out."},
	"fizz_magma": {"chef": "fizz", "name": "Magma Fizz", "title": "The Volcano Scientist", "cost": 1200, "col": "#ff6a2a",
		"ult": "Lava Lock", "tint": {"frost": [1.6, 0.7, 0.4]},
		"ult_desc": "Locks every veggie in the room in cooling lava for 4 seconds, melts their shots, and slows a boss to half speed."},
	# third skin per chef
	"gusto_pharaoh": {"chef": "gusto", "name": "Pharaoh Gusto", "title": "Ruler of the Golden Pantry", "cost": 1200, "col": "#ffd65a",
		"ult": "Sun Scepter", "art": {"pan": "skin_scepter"},
		"ult_desc": "Raises the scepter of the sun and drives it into the floor. Huge damage all around him and nearby bullets burn away."},
	"brutus_caveman": {"chef": "brutus", "name": "Brutus the Mighty", "title": "First Cook of the Stone Age", "cost": 1100, "col": "#f4ecd8",
		"ult": "Bone Tornado", "art": {"cleaver": "skin_bone"},
		"ult_desc": "Four huge bone clubs spin around him for 7 seconds, bashing veggies and blocking bullets."},
	"nonna_claus": {"chef": "nonna", "name": "Nonna Claus", "title": "Keeper of the Christmas Feast", "cost": 1000, "col": "#ff5a5a",
		"ult": "Gift Barrage", "art": {"pot": "skin_present"},
		"ult_desc": "Heals 1 heart and sets down a hopping gift box that fires meatballs at veggies for 9 seconds."},
	"rosa_angel": {"chef": "rosa", "name": "Angel Rosa", "title": "The Halo Baker", "cost": 900, "col": "#ffe88a",
		"ult": "Heaven's Sugar", "art": {"sugar": "skin_star"}, "dust": ["#ffffff", "#fff6b0", "#ffe14a", "#fff0d8"],
		"ult_desc": "6 seconds of triple fire rate and extra speed with stars circling her, and nothing can hurt her."},
	"yuki_snow": {"chef": "yuki", "name": "Snow Queen Yuki", "title": "Spirit of the Snowy Pass", "cost": 1000, "col": "#d8f4ff",
		"ult": "Blizzard Step", "ult_desc": "Blinks between up to 8 enemies in a flurry of snow, slicing each one, then reappears where she started."},
	"coco_candy": {"chef": "coco", "name": "Sugar Queen Coco", "title": "Ruler of the Sweet Shop", "cost": 1100, "col": "#ff8ad8",
		"ult": "Candy Curse", "tint": {"glaze": [1.3, 0.75, 1.1]}, "coat": {"glaze": "#ff8ad8a0"},
		"ult_desc": "Turns every veggie in the room to hard candy: stuck for 3.5 seconds and taking 50% more damage."},
	"mei_sand": {"chef": "mei", "name": "Desert Mei", "title": "Wind of the Spice Road", "cost": 1000, "col": "#e8b060",
		"ult": "Sandstorm", "funnel": ["#c8904a", "#fff0c0"],
		"ult_desc": "A roaring sandstorm spins for 6 seconds, pulling veggies in and scouring them."},
	"pip_penguin": {"chef": "pip", "name": "Penguin Pip", "title": "Little Cook of the Ice Shelf", "cost": 900, "col": "#8ad8ff",
		"ult": "Penguin Parade", "art": {"helper": "skin_penguin"},
		"ult_desc": "Three baby penguins waddle in for 8 seconds, chasing veggies and pelting them with meatballs."},
	"tex_space": {"chef": "tex", "name": "Space Ranger Tex", "title": "Sheriff of the Milky Way", "cost": 1100, "col": "#b06aff",
		"ult": "Nebula Smoke", "art": {"smoke": "skin_ufo"}, "smoke": [0.62, 0.42, 0.95],
		"ult_desc": "A cloud of starry smoke follows him for 6 seconds: veggies inside turn on each other and smolder, and their shots fizzle out."},
	"fizz_toxic": {"chef": "fizz", "name": "Toxic Fizz", "title": "The Goo Genius", "cost": 1200, "col": "#8aff5a",
		"ult": "Goo Lock", "tint": {"frost": [0.6, 1.5, 0.5]},
		"ult_desc": "Glues every veggie in the room in green goo for 4 seconds, dissolves their shots, and slows a boss to half speed."},
	# fourth skin per chef
	"gusto_wizard": {"chef": "gusto", "name": "Archmage Gusto", "title": "Grand Wizard of the Spice Rack", "cost": 1200, "col": "#b06aff",
		"ult": "Arcane Staff", "art": {"pan": "skin_staff"},
		"ult_desc": "Lifts his staff and drives it into the floor in a burst of magic. Huge damage all around him and nearby bullets vanish."},
	"brutus_mecha": {"chef": "brutus", "name": "Mecha Brutus", "title": "Unit B-RU7, Heavy Kitchen Model", "cost": 1100, "col": "#7af0ff",
		"ult": "Saw Storm", "art": {"cleaver": "skin_saw"},
		"ult_desc": "Four steel saw blades whirl around him for 7 seconds, shredding veggies and blocking bullets."},
	"nonna_harvest": {"chef": "nonna", "name": "Harvest Nonna", "title": "Queen of the Pumpkin Patch", "cost": 1000, "col": "#ff9a2e",
		"ult": "Pumpkin Patch", "art": {"pot": "skin_pumpkin"},
		"ult_desc": "Heals 1 heart and sets down a glowing jack-o'-lantern that fires meatballs at veggies for 9 seconds."},
	"rosa_popstar": {"chef": "rosa", "name": "Pop Star Rosa", "title": "Idol of the Dessert Stage", "cost": 900, "col": "#ff5ad8",
		"ult": "Encore!", "art": {"sugar": "skin_note"}, "dust": ["#ff5ad8", "#7af0ff", "#ffe14a", "#b06aff"],
		"ult_desc": "6 seconds of triple fire rate and extra speed with music notes dancing round her, and nothing can hurt her."},
	"yuki_dragon": {"chef": "yuki", "name": "Dragon Yuki", "title": "Heir of the Red Dragon", "cost": 1000, "col": "#ff6a3a",
		"ult": "Dragon Dash", "ult_desc": "Blinks between up to 8 enemies in dragon fire, slicing each one, then reappears where she started."},
	"coco_jelly": {"chef": "coco", "name": "Jelly Queen Coco", "title": "Ruler of the Wobbly Kingdom", "cost": 1100, "col": "#c86aff",
		"ult": "Jelly Jail", "tint": {"glaze": [1.15, 0.65, 1.5]}, "coat": {"glaze": "#b06affa0"},
		"ult_desc": "Sets every veggie in the room in grape jelly: stuck for 3.5 seconds and taking 50% more damage."},
	"mei_cosmic": {"chef": "mei", "name": "Cosmic Mei", "title": "Keeper of the Night Sky", "cost": 1000, "col": "#8a5aff",
		"ult": "Galaxy Spiral", "funnel": ["#3a1a8a", "#c8a0ff"], "bolts": true,
		"ult_desc": "A spinning galaxy crackling with starlight turns for 6 seconds, pulling veggies in and zapping them."},
	"pip_wizard": {"chef": "pip", "name": "Wizard Pip", "title": "The Spell-Book Apprentice", "cost": 900, "col": "#5ad88a",
		"ult": "Frog Friends", "art": {"helper": "skin_frog"},
		"ult_desc": "Three magic frogs hop in for 8 seconds, chasing veggies and pelting them with meatballs."},
	"tex_frost": {"chef": "tex", "name": "Blizzard Tex", "title": "Sheriff of the Frozen North", "cost": 1100, "col": "#c8f0ff",
		"ult": "Whiteout", "art": {"smoke": "skin_snowman"}, "smoke": [0.88, 0.94, 1.0],
		"ult_desc": "A snowy whiteout follows him for 6 seconds: veggies inside turn on each other and smolder, and their shots fizzle out."},
	"fizz_clock": {"chef": "fizz", "name": "Time Lord Fizz", "title": "The Scientist Who Stopped the Clock", "cost": 1200, "col": "#ffd65a",
		"ult": "Time Stop", "tint": {"frost": [1.35, 1.15, 0.65]},
		"ult_desc": "Stops time for every veggie in the room for 4 seconds, wipes out their shots, and slows a boss to half speed."},
}

const TRY_T = 20.0   # seconds a legendary skin can be tried on from the Wardrobe (main.try_skin)

## Each legendary skin's signature (user: a legendary skin must look legendary, not just recoloured): a particle shape
## (fx_view.ICONS) and its colours, thrown by its ult, its dashes, its kills and its entrance (game.skin_burst).
const SKIN_FX = {
	"gusto_knight": ["spark", ["#7ec8ff", "#ffffff", "#ffd23d"]],
	"brutus_viking": ["flame", ["#ff9a2e", "#ffd23d", "#c8f4ff"]],
	"nonna_witch": ["bubble", ["#7cf05a", "#c86aff", "#e8ffd0"]],
	"rosa_fairy": ["spark", ["#8ad8f0", "#fff6b0", "#ffc8f0"]],
	"yuki_kitsune": ["flame", ["#7ad8ff", "#c8f4ff", "#3a6aff"]],
	"coco_pirate": ["coin", ["#ffc23d", "#fff3a0", "#c89a2a"]],
	"mei_storm": ["bolt", ["#5a8aff", "#c8f0ff", "#ffffff"]],
	"pip_robot": ["gear", ["#7af0ff", "#c8d0d8", "#ffd23d"]],
	"tex_phantom": ["ghost", ["#5cffb0", "#e8fff4", "#2a8a6a"]],
	"fizz_cosmo": ["star", ["#b48aff", "#ffffff", "#7ad8ff"]],
	"gusto_samurai": ["petal", ["#ff6a7a", "#ffc0d0", "#ffffff"]],
	"brutus_gladiator": ["leaf", ["#ffb03a", "#ffe27a", "#c8862a"]],
	"nonna_queen": ["crown", ["#ffd23d", "#ff8ad8", "#ffffff"]],
	"rosa_mermaid": ["bubble", ["#4ae0d0", "#9af0ff", "#ffffff"]],
	"yuki_ninja": ["shuriken", ["#b06aff", "#e0c8ff", "#3a2058"]],
	"coco_medusa": ["diamond", ["#b8c0b0", "#e8f0e0", "#7f8a7a"]],
	"mei_sakura": ["petal", ["#ff8ac8", "#ffe0f0", "#ff5a9a"]],
	"pip_dino": ["leaf", ["#7ae05a", "#c8f08a", "#3f8a3a"]],
	"tex_inferno": ["flame", ["#ff7a2a", "#ffd23d", "#ff3a2a"]],
	"fizz_magma": ["drop", ["#ff6a2a", "#ffb03a", "#8a2a1a"]],
	"gusto_pharaoh": ["sun", ["#ffd65a", "#fff3a0", "#3a8ad8"]],
	"brutus_caveman": ["bone", ["#f4ecd8", "#c8b890", "#ffffff"]],
	"nonna_claus": ["snow", ["#ffffff", "#ff5a5a", "#3fa34d"]],
	"rosa_angel": ["feather", ["#ffffff", "#ffe88a", "#fff6b0"]],
	"yuki_snow": ["snow", ["#d8f4ff", "#ffffff", "#7ad8ff"]],
	"coco_candy": ["candy", ["#ff8ad8", "#ffffff", "#7ad8ff"]],
	"mei_sand": ["sand", ["#e8b060", "#fff0c0", "#c8904a"]],
	"pip_penguin": ["snow", ["#8ad8ff", "#ffffff", "#ffd23d"]],
	"tex_space": ["star", ["#b06aff", "#ffd23d", "#ffffff"]],
	"fizz_toxic": ["drop", ["#8aff5a", "#d8ffa0", "#3a8a2a"]],
	"gusto_wizard": ["moon", ["#b06aff", "#ffd23d", "#7ad8ff"]],
	"brutus_mecha": ["gear", ["#7af0ff", "#ff5a5a", "#c8d0d8"]],
	"nonna_harvest": ["leaf", ["#ff9a2e", "#ffd23d", "#c85a2a"]],
	"rosa_popstar": ["note", ["#ff5ad8", "#ffd23d", "#7ad8ff"]],
	"yuki_dragon": ["flame", ["#ff6a3a", "#ffd23d", "#ff3a2a"]],
	"coco_jelly": ["bubble", ["#c86aff", "#ff8ad8", "#ffffff"]],
	"mei_cosmic": ["star", ["#8a5aff", "#ffffff", "#ff8ad8"]],
	"pip_wizard": ["spark", ["#5ad88a", "#ffd23d", "#ffffff"]],
	"tex_frost": ["snow", ["#c8f0ff", "#ffffff", "#5a8aff"]],
	"fizz_clock": ["gear", ["#ffd65a", "#fff3a0", "#8a6a20"]],
}

static func skin_art(p, key: String) -> String:
	return skin_key(p.skin, key)

## The sprite a skin draws for `key` (an ult turret keeps its owner's skin id, so co-op guests draw it too).
static func skin_key(skin: String, key: String) -> String:
	return SKINS.get(skin, {}).get("art", {}).get(key, key)

static func skin_col(p, def: Color) -> Color:
	return Color(SKINS[p.skin].col) if SKINS.has(p.skin) else def

static func ult_name(p) -> String:
	return SKINS.get(p.skin, {}).get("ult", CHARS[p.ch].ult)

static func item_info(id: String) -> Dictionary:
	if id.begins_with("pw:"):
		var k = id.substr(3)
		var p: Dictionary = POWERUPS[k]
		return {"name": "Bottled " + p.name, "desc": "%s for %ds. Use any time." % [p.desc, int(p.dur)], "price": PW_PRICE[k], "col": p.col}
	return ITEMS[id]
