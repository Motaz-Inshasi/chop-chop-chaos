class_name D
extends RefCounted
## Game tables, ported from the web version (src/game.js).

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

const RARITY = [
	{"name": "Common", "col": Color("#c9c2cc"), "price": 12},
	{"name": "Uncommon", "col": Color("#6fdc6a"), "price": 25},
	{"name": "Rare", "col": Color("#4fb3ff"), "price": 40},
	{"name": "Epic", "col": Color("#c06bff"), "price": 62},
	{"name": "Legendary", "col": Color("#ffb52e"), "price": 95},
]

# Weapons in the trial build (the ones whose behaviours are ported so far).
const WEAPONS = {
	"ketchup": {"name": "Ketchup Blaster", "tier": 0, "rate": 7.0, "dmg": 1.0, "speed": 560.0, "spread": 0.07, "count": 1, "life": 0.9, "kind": "blob", "col": "#e8392f", "r": 6.0, "sfx": "squirt", "kick": 3.0, "trait": "Reliable rapid squirts."},
	"mustard": {"name": "Mustard Squirter", "tier": 0, "rate": 4.0, "dmg": 1.8, "speed": 520.0, "spread": 0.05, "count": 1, "life": 0.9, "kind": "blob", "col": "#ffcf2e", "r": 7.5, "sfx": "squirt", "kick": 4.0, "trait": "Thicker, slower, punchier."},
	"fork": {"name": "Fork Flinger", "tier": 0, "rate": 2.6, "dmg": 1.7, "speed": 640.0, "spread": 0.03, "count": 3, "fan": 0.24, "life": 0.85, "kind": "fork", "col": "#dfe5ec", "r": 6.0, "sfx": "tink", "kick": 5.0, "trait": "Three forks in a fan."},
	"pepper": {"name": "Pepper Mill Shotgun", "tier": 0, "rate": 1.5, "dmg": 1.0, "speed": 660.0, "spread": 0.06, "count": 7, "fan": 0.6, "life": 0.34, "kind": "pellet", "col": "#3a2a2a", "r": 4.0, "sfx": "crack", "kick": 9.0, "shake": 3.0, "trait": "Close-range spice blast."},
	"cream": {"name": "Cream Piper", "tier": 0, "rate": 8.0, "dmg": 0.8, "speed": 560.0, "spread": 0.1, "count": 1, "life": 0.85, "kind": "blob", "col": "#fff3e6", "r": 6.0, "sfx": "squirt", "kick": 2.0, "trait": "Quick puffs of whipped cream."},
	"cleaver": {"name": "Cleaver Toss", "tier": 0, "rate": 1.8, "dmg": 2.6, "speed": 520.0, "spread": 0.03, "count": 1, "life": 0.8, "kind": "cleaver", "col": "#cfd8e3", "r": 10.0, "pierce": 1, "sfx": "whir", "kick": 6.0, "trait": "Heavy spinning cleavers. Pierces 1 veggie."},
	"cheese": {"name": "Cheese Wheel", "tier": 1, "rate": 1.15, "dmg": 3.5, "speed": 400.0, "spread": 0.0, "count": 1, "life": 2.4, "kind": "wheel", "col": "#ffd23d", "r": 13.0, "pierce": 99, "bounce": 2, "sfx": "bonk", "kick": 7.0, "trait": "Bounces off walls and rolls through crowds."},
	"egg": {"name": "Egg Grenade", "tier": 1, "rate": 1.3, "dmg": 2.0, "speed": 380.0, "spread": 0.03, "count": 1, "life": 0.9, "kind": "egg", "col": "#ffd23d", "r": 8.0, "explode": {"r": 72.0, "dmg": 3.0}, "sfx": "pop", "kick": 6.0, "trait": "Cracks into an explosive yolk splash."},
	"chopstick": {"name": "Chopstick Darts", "tier": 1, "rate": 3.5, "dmg": 1.6, "speed": 900.0, "spread": 0.02, "count": 2, "fan": 0.07, "life": 0.7, "kind": "dart", "col": "#d9a066", "r": 4.0, "pierce": 2, "sfx": "tink", "kick": 3.0, "trait": "Lightning fast. Pierces 2 veggies."},
	"peas": {"name": "Frozen Pea Gatling", "tier": 1, "rate": 12.0, "dmg": 0.55, "speed": 600.0, "spread": 0.14, "count": 1, "life": 0.8, "kind": "pea", "col": "#8fe06a", "r": 4.0, "slow": 1.5, "sfx": "pip", "kick": 2.0, "trait": "Every pea chills its target."},
	"corn": {"name": "Corn Cob Minigun", "tier": 2, "rate": 15.0, "dmg": 0.75, "speed": 700.0, "spread": 0.18, "count": 1, "life": 0.75, "kind": "kernel", "col": "#ffe27a", "r": 4.5, "crit": 0.1, "sfx": "pip", "kick": 2.0, "trait": "Kernels at blistering speed. 10% crits."},
	"honey": {"name": "Honey Dipper", "tier": 2, "rate": 3.0, "dmg": 1.6, "speed": 420.0, "spread": 0.05, "count": 2, "fan": 0.3, "life": 1.4, "kind": "honey", "col": "#ffb52e", "r": 7.0, "homing": 4.5, "slow": 1.0, "sfx": "squirt", "kick": 3.0, "trait": "Sticky homing drops that slow."},
	"melon": {"name": "Watermelon Seed Storm", "tier": 3, "rate": 2.2, "dmg": 1.3, "speed": 650.0, "spread": 0.04, "count": 9, "fan": 0.9, "life": 0.7, "kind": "seed", "col": "#2a1a1a", "r": 4.0, "crit": 0.2, "sfx": "tink", "kick": 6.0, "trait": "A wide fan of seeds. 20% crits."},
	"popper": {"name": "Popcorn Popper", "tier": 3, "rate": 2.0, "dmg": 2.0, "speed": 480.0, "spread": 0.05, "count": 1, "life": 0.6, "kind": "kernel", "col": "#fff3c4", "r": 8.0, "split": {"n": 6, "dmg": 1.0, "speed": 420.0, "life": 0.4, "r": 4.5, "kind": "kernel", "col": "#fff3c4"}, "sfx": "pop", "kick": 5.0, "trait": "Pops into a burst of popcorn."},
	"ladle": {"name": "Golden Ladle Cannon", "tier": 4, "rate": 1.6, "dmg": 4.0, "speed": 520.0, "spread": 0.03, "count": 1, "life": 0.8, "kind": "orb", "col": "#ffd23d", "r": 11.0, "explode": {"r": 92.0, "dmg": 4.0}, "split": {"n": 6, "dmg": 1.2, "speed": 380.0, "life": 0.45, "r": 5.0, "kind": "blob", "col": "#ffd23d"}, "sfx": "bonk", "kick": 8.0, "shake": 3.0, "trait": "Golden soup bombs that burst and splash."},
}

const CHARS = {
	"gusto": {"name": "Gusto", "title": "The Head Chef", "col": "#ef4b3f", "hp": 6, "speed": 230.0, "weapon": "ketchup", "passive": "Head Chef: carries 4 weapons instead of 3."},
	"rosa": {"name": "Rosa", "title": "The Pastry Ace", "col": "#ff6fa8", "hp": 6, "speed": 245.0, "weapon": "cream", "passive": "Light on her feet: the fastest runner in the kitchen."},
	"brutus": {"name": "Brutus", "title": "The Butcher", "col": "#b8363a", "hp": 8, "speed": 205.0, "dmg_mul": 1.2, "weapon": "cleaver", "passive": "Thick Skin: +1 heart and +20% damage, but a little slower."},
	"yuki": {"name": "Yuki", "title": "The Sushi Master", "col": "#3a6ad6", "hp": 4, "speed": 255.0, "dash_cd": 0.45, "weapon": "chopstick", "passive": "Shadow Step: a much quicker dash."},
	"nonna": {"name": "Nonna Pepa", "title": "The Grandma", "col": "#9b7fd1", "hp": 6, "speed": 220.0, "weapon": "pepper", "passive": "Grandma's Remedy: starts every run with a full extra heart."},
}
const CHAR_ORDER = ["gusto", "rosa", "brutus", "yuki", "nonna"]

const ENEMY = {
	"tomato": {"hp": 3.0, "r": 15.0, "speed": 75.0, "juice": "#d8342a", "body": "#ef4b3f", "bit": "#3fae4a"},
	"onion": {"hp": 4.0, "r": 14.0, "speed": 60.0, "juice": "#e6c6ef", "body": "#c98ad6", "bit": "#f3e3f7"},
	"egg": {"hp": 2.0, "r": 13.0, "speed": 85.0, "juice": "#ffd23d", "body": "#fff8e8", "bit": "#ffd23d"},
	"sausage": {"hp": 4.0, "r": 14.0, "speed": 260.0, "juice": "#d8644a", "body": "#c8553a", "bit": "#e9b46a"},
}
const FLOOR_POOL = [["tomato", "tomato", "onion", "egg", "sausage"]]
const ELITE_CHANCE = [0.06]
const BOSS_DEF = [
	{"name": "King Cabbage", "title": "Ruler of the Salad Bar", "kind": "cabbage", "hp": 260.0, "r": 44.0, "speed": 70.0, "attacks": ["spiral", "summon", "slam", "aimed", "slam"], "color": "#86cf6a", "bullet": "leaf"},
]
const THEME_KEYS = ["diner"]
const THEME = {
	"diner": {"name": "The Greasy Spoon", "song": "diner", "void": "#26151d", "accent": "#ffc23d", "dust": "#ffffff", "ambient": Color(0.84, 0.81, 0.88)},
}
const TIER_W = [55.0, 30.0, 12.0, 3.0, 0.6]
const QUIPS_CLEAR = ["CLEAN PLATE!", "ORDER UP!", "CHEF'S KISS!", "NICE CHOP!"]
const QUIPS_HURT = ["OUCH!", "YIKES!", "HOT HOT!", "OOF!"]
const QUIPS_KILL = ["SPLAT!", "SQUISH!", "DICED!", "MASHED!"]
const BOSS_DPS_CAP = 0.055
