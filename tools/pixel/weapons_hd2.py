"""The other 60 baked weapons redrawn the weapons_hd.py way (user: every weapon should show what it is): the same
38x20 frame and grip (7,10), a glove on the grip, each filling the frame with its own parts and highlights.
Overwrites assets/pixel/sprites/weapon_<id>.png; run tools/pixel/detail.py after it to shade them.
Run `python -I tools/pixel/weapons_hd2.py [preview.png]`."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from weapons import Px, OUT
from weapons_hd import glove
from PIL import Image

INK = "#1b1420"
STEEL, STEEL_HI, STEEL_DK = "#b9c2cc", "#eef3f5", "#7f8a94"
WOOD, WOOD_HI = "#8a5a36", "#b88458"

def new(): return Px(38, 20)
def done(p, det):
    glove(p); p.outline(); det(p); return p.im
def handle(p, x1=12, c=WOOD): p.rect(3, 9, x1, 11, c)
def tube(p, x0, x1, c, y0=7, y1=13): p.rect(x0, y0, x1, y1, c)

# ---------------------------------------------------------------- batch 1
def baguette():
    p = new(); p.ell(8, 6, 36, 14, "#d89a4a")
    return done(p, lambda p: [p.line([(x, 8), (x + 3, 11)], "#f6d79a") for x in (12, 17, 22, 27, 31)] and None or p.rect(10, 7, 33, 7, "#f0c070"))

def banana():
    p = new(); p.rect(8, 8, 18, 13, "#5a5260").poly([(18, 6), (30, 3), (35, 5), (30, 9), (18, 13)], "#ffe14a")
    return done(p, lambda p: p.line([(19, 7), (30, 4)], "#fff6a0").rect(33, 4, 34, 5, "#5a3a24").rect(9, 9, 17, 9, "#7a7280"))

def boba():
    p = new(); tube(p, 9, 18, "#5a5260", 8, 12); p.poly([(18, 6), (30, 4), (30, 16), (18, 14)], "#f0e0c8").rect(31, 3, 33, 9, "#ff6ab8")
    return done(p, lambda p: [p.ell(x, y, x + 2, y + 2, "#3a2418") for x, y in ((20, 11), (23, 12), (26, 11), (22, 9), (27, 13))] and None or p.rect(19, 7, 29, 7, "#fff8ec"))

def cane():
    p = new(); p.rect(6, 9, 34, 11, "#fbf6ee").rect(6, 5, 8, 11, "#fbf6ee").rect(6, 5, 12, 6, "#fbf6ee")
    return done(p, lambda p: [p.rect(x, 9, x + 1, 11, "#ff4a6a") for x in range(12, 34, 4)] and None or p.rect(9, 5, 10, 6, "#ff4a6a"))

def caviar():
    p = new(); tube(p, 9, 22, "#2a3a5a"); p.ell(20, 5, 32, 15, "#c8d8e8").rect(32, 8, 34, 12, "#2a3a5a")
    return done(p, lambda p: [p.dot(x, y, "#1a1a2a") for x, y in ((23, 8), (25, 10), (27, 8), (24, 12), (28, 11), (26, 13), (29, 9))] and None or p.rect(10, 8, 21, 8, "#4a5a7a").rect(22, 6, 29, 6, "#ffffff"))

def cheese():
    p = new(); handle(p, 14); p.ell(14, 2, 34, 18, "#ffd23d")
    return done(p, lambda p: p.ell(17, 5, 31, 15, "#ffe27a").ell(19, 7, 22, 10, "#e0a820").ell(25, 11, 28, 14, "#e0a820").ell(27, 5, 29, 7, "#e0a820").rect(4, 10, 11, 10, WOOD_HI))

def cherry():
    p = new(); p.poly([(9, 7), (22, 5), (24, 15), (9, 13)], "#c8a070").ell(22, 8, 30, 16, "#d81e3b").ell(28, 6, 35, 13, "#d81e3b")
    p.line([(26, 8), (30, 2), (31, 6)], "#3fa34d")
    return done(p, lambda p: p.dot(24, 10, "#ff8a9a").dot(30, 8, "#ff8a9a").rect(10, 8, 21, 8, "#e0c090").rect(14, 10, 17, 11, "#8a5a36"))

def chicken():
    p = new(); p.ell(10, 5, 26, 16, "#ffd23d").ell(24, 3, 31, 10, "#ffd23d").poly([(31, 6), (35, 7), (31, 8)], "#ff8a2a")
    p.rect(26, 1, 28, 3, "#ff4a3a")
    return done(p, lambda p: p.dot(28, 5, INK).ell(13, 8, 20, 12, "#ffe88a").rect(11, 15, 12, 17, "#ff8a2a"))

def cloves():
    p = new(); tube(p, 9, 20, "#7a6a5a"); p.ell(19, 4, 33, 16, "#f3ead0")
    return done(p, lambda p: p.line([(26, 4), (26, 16)], "#d8c8a0").line([(22, 6), (22, 14)], "#d8c8a0").line([(30, 6), (30, 14)], "#d8c8a0").rect(25, 2, 27, 4, "#c8b890").rect(10, 8, 19, 8, "#9a8a7a"))

def coffee():
    p = new(); p.rect(9, 6, 20, 15, "#3a3240").rect(21, 4, 26, 15, STEEL).rect(27, 8, 33, 11, "#3a3240")
    return done(p, lambda p: p.rect(22, 5, 25, 5, STEEL_HI).ell(10, 8, 15, 12, "#5a3420").dot(12, 9, "#c89060").rect(17, 7, 19, 7, "#ff5a5a").rect(28, 9, 32, 9, "#5a5260"))

def corn():
    p = new(); tube(p, 9, 16, "#5a5260"); p.ell(15, 5, 35, 15, "#ffe27a").poly([(15, 6), (11, 2), (20, 6)], "#7fbf4d").poly([(15, 14), (11, 18), (20, 14)], "#7fbf4d")
    return done(p, lambda p: [p.dot(x, y, "#e0b030") for x in range(18, 33, 2) for y in (8, 10, 12)] and None)

def crepe():
    p = new(); handle(p, 12, "#5a5260"); p.poly([(22, 1), (25, 7), (33, 10), (25, 13), (22, 19), (19, 13), (11, 10), (19, 7)], "#f2d29a")
    return done(p, lambda p: p.ell(19, 8, 25, 12, "#c88a4a").dot(22, 10, "#fff3d0").line([(22, 3), (22, 6)], "#fff3d0"))

def drone():
    p = new(); tube(p, 9, 18, "#5a5260", 9, 11); p.rect(14, 3, 34, 5, "#5a5260").poly([(18, 7), (34, 7), (26, 16)], "#ffb84a")
    return done(p, lambda p: p.rect(15, 2, 18, 2, STEEL_HI).rect(30, 2, 33, 2, STEEL_HI).line([(19, 8), (33, 8)], "#f0d080").ell(22, 9, 24, 11, "#d8382a").ell(27, 9, 29, 11, "#d8382a").dot(26, 13, "#4caf50"))

def dumpling():
    p = new(); tube(p, 9, 19, "#c89a5a"); p.ell(18, 4, 34, 16, "#f6e7cc").poly([(20, 6), (26, 2), (32, 6)], "#f6e7cc")
    return done(p, lambda p: [p.line([(x, 4), (x + 1, 7)], "#d8c0a0") for x in (21, 24, 27, 30)] and None or p.rect(10, 8, 18, 8, "#e0b880").ell(21, 9, 24, 12, "#ffffff"))

def egg():
    p = new(); handle(p, 14, "#5a5260"); p.ell(13, 3, 34, 17, "#fbf6ee")
    return done(p, lambda p: p.rect(17, 9, 30, 11, "#5a5260").rect(30, 6, 32, 8, STEEL).ell(16, 5, 20, 8, "#ffffff").dot(24, 10, "#ffd23d"))

def flakes():
    p = new(); p.rect(9, 6, 22, 14, "#d43a1e").rect(23, 7, 34, 13, STEEL_DK)
    return done(p, lambda p: [p.dot(x, y, "#ffd23d") for x, y in ((11, 8), (14, 11), (17, 8), (20, 12), (12, 12))] and None or p.rect(24, 8, 33, 8, STEEL_HI).rect(10, 7, 21, 7, "#ff6a4a").rect(33, 9, 34, 11, INK))

def flamer():
    p = new(); p.rect(9, 5, 19, 15, "#ff6a2a").poly([(19, 7), (24, 7), (24, 13), (19, 13)], "#c8382a").rect(25, 8, 33, 12, STEEL)
    return done(p, lambda p: p.rect(11, 8, 17, 12, "#fff3d0").poly([(12, 11), (14, 8), (16, 11)], "#ff3a2a").rect(26, 9, 32, 9, STEEL_HI).rect(32, 8, 34, 12, "#ffcf3a"))

def fondue():
    p = new(); handle(p, 14, "#5a5260"); p.ell(14, 6, 32, 18, "#8a3a2a").ell(15, 3, 31, 10, "#ffd23d")
    return done(p, lambda p: p.ell(18, 4, 24, 7, "#fff3a0").line([(27, 5), (34, 0)], STEEL).rect(33, 0, 35, 2, "#ffe27a").rect(17, 12, 29, 12, "#c85a3a"))

def fork():
    p = new(); handle(p, 16, STEEL); p.rect(16, 6, 20, 14, STEEL)
    for y in (6, 9, 12): p.rect(20, y, 34, y + 1, STEEL)
    return done(p, lambda p: p.rect(17, 7, 19, 7, STEEL_HI).rect(21, 6, 33, 6, STEEL_HI).rect(4, 10, 15, 10, STEEL_HI))

def fortune():
    p = new(); tube(p, 9, 18, "#c88a4a"); p.poly([(18, 4), (34, 8), (34, 12), (18, 16), (24, 10)], "#e8b25a")
    return done(p, lambda p: p.rect(26, 9, 36, 10, "#fbf6ee").dot(30, 9, "#d8382a").line([(20, 5), (32, 8)], "#ffd890").rect(10, 8, 17, 8, "#e0a860"))

HD2 = {"baguette": baguette, "banana": banana, "boba": boba, "cane": cane, "caviar": caviar, "cheese": cheese, "cherry": cherry,
       "chicken": chicken, "cloves": cloves, "coffee": coffee, "corn": corn, "crepe": crepe, "drone": drone, "dumpling": dumpling,
       "egg": egg, "flakes": flakes, "flamer": flamer, "fondue": fondue, "fork": fork, "fortune": fortune}

# ---------------------------------------------------------------- batch 2
def garlic():
    p = new(); handle(p, 14); p.ell(14, 2, 34, 18, "#f3dfa8")
    return done(p, lambda p: p.ell(19, 7, 29, 13, "#c88a4a").ell(21, 8, 27, 12, "#f3dfa8").dot(17, 5, "#ffffff").dot(31, 14, "#d8b070").rect(4, 10, 11, 10, WOOD_HI))

def ghost():
    p = new(); tube(p, 9, 19, "#5a3a7a"); p.ell(18, 3, 34, 15, "#c9a8ff").poly([(18, 10), (20, 17), (23, 13), (26, 17), (29, 13), (32, 17), (34, 10)], "#c9a8ff")
    return done(p, lambda p: p.ell(22, 7, 24, 9, INK).ell(28, 7, 30, 9, INK).rect(25, 11, 27, 11, INK).dot(20, 5, "#ffffff").rect(10, 8, 18, 8, "#7a5a9a"))

def goldegg():
    p = new(); handle(p, 14, "#c89a2a"); p.ell(14, 1, 32, 19, "#ffd23d")
    return done(p, lambda p: p.ell(17, 4, 21, 8, "#fff6c0").ell(25, 12, 30, 17, "#e0a820").dot(28, 5, "#ffffff").line([(19, 10), (27, 10)], "#fff0a0").rect(4, 10, 11, 10, "#ffe27a"))

def gravy():
    p = new(); handle(p, 12, "#5a5260"); p.poly([(12, 6), (30, 6), (35, 9), (30, 12), (28, 16), (14, 16)], "#fbf6ee")
    return done(p, lambda p: p.rect(14, 7, 28, 9, "#8a4a22").rect(15, 12, 27, 12, "#d8cfc2").rect(31, 9, 34, 10, "#8a4a22").dot(18, 8, "#c88a5a"))

def grinder():
    p = new(); p.rect(9, 6, 22, 15, "#9aa6ad").rect(14, 1, 19, 6, "#9aa6ad").rect(23, 5, 34, 15, "#5a6268")
    return done(p, lambda p: [p.ell(x, 7, x + 2, 9, INK) for x in (25, 28, 31)] and None or [p.ell(x, 11, x + 2, 13, INK) for x in (25, 28, 31)] and None or p.rect(10, 7, 21, 7, STEEL_HI).rect(15, 2, 18, 2, "#d8382a"))

def gum():
    p = new(); tube(p, 9, 30, "#ff7ac8", 5, 15); p.rect(31, 4, 34, 16, "#d8509a")
    return done(p, lambda p: p.rect(10, 6, 29, 6, "#ffb8e0").ell(14, 8, 21, 13, "#ffffff").ell(16, 9, 19, 12, "#ff7ac8").rect(24, 8, 28, 12, "#5ad1ff"))

def hive():
    p = new(); tube(p, 9, 16, WOOD); p.ell(15, 2, 33, 18, "#ffb52e")
    return done(p, lambda p: [p.line([(16, y), (32, y)], "#c87a10") for y in (6, 10, 14)] and None or p.ell(28, 9, 32, 13, INK).dot(20, 4, "#fff0a0").rect(10, 8, 15, 8, WOOD_HI))

def honey():
    p = new(); handle(p, 18); p.ell(17, 4, 33, 16, "#d89a3a")
    return done(p, lambda p: [p.line([(x, 5), (x, 15)], "#a8681a") for x in (21, 25, 29)] and None or p.rect(22, 15, 24, 18, "#ffb52e").rect(18, 6, 32, 6, "#ffd890").rect(4, 10, 17, 10, WOOD_HI))

def ice():
    p = new(); handle(p, 10, "#5a8ab0"); p.rect(10, 5, 34, 15, "#bfefff")
    return done(p, lambda p: [p.rect(x, 7, x + 4, 13, "#e8fbff") for x in (12, 18, 24, 30) if x + 4 <= 34] and None or [p.line([(x, 6), (x, 14)], "#8ac8e0") for x in (17, 23, 29)] and None)

def jelly():
    p = new(); tube(p, 9, 20, "#d8509a"); p.ell(19, 3, 34, 17, "#fbf6ee")
    return done(p, lambda p: [p.ell(x, y, x + 3, y + 2, c) for x, y, c in ((21, 6, "#ff5a5a"), (26, 5, "#ffd23d"), (22, 10, "#5ad15a"), (28, 9, "#5a8aff"), (24, 13, "#b48cff"))] and None or p.rect(10, 8, 18, 8, "#ff8ad8"))

def kebab():
    p = new(); p.rect(3, 9, 35, 10, STEEL)
    for x, c in ((11, "#8a4a22"), (16, "#ff5a3a"), (21, "#8a4a22"), (26, "#7fbf4d"), (31, "#8a4a22")): p.rect(x, 6, x + 3, 13, c)
    return done(p, lambda p: [p.rect(x, 7, x + 3, 7, "#ffd0a0") for x in (11, 21, 31)] and None or p.dot(35, 9, STEEL_HI))

def lasso():
    p = new(); handle(p, 14, "#c8382a"); p.ell(14, 3, 34, 17, "#ffd27a")
    return done(p, lambda p: p.ell(18, 6, 30, 14, "#c8382a").ell(20, 8, 28, 12, "#ffd27a").line([(15, 9), (33, 9)], "#ffe8b0").rect(23, 9, 25, 11, "#8a4a22"))

def lemon():
    p = new(); p.rect(8, 8, 18, 13, STEEL).ell(16, 4, 34, 16, "#ffe23a").poly([(34, 9), (36, 10), (34, 11)], "#ffe23a")
    return done(p, lambda p: p.ell(19, 6, 24, 9, "#fff6a0").rect(9, 9, 17, 9, STEEL_HI).dot(30, 13, "#e0c020").dot(27, 7, "#ffffff"))

def melon():
    p = new(); p.poly([(9, 4), (34, 10), (9, 16)], "#3fa34d").poly([(11, 6), (31, 10), (11, 14)], "#ff5a6a")
    return done(p, lambda p: [p.dot(x, y, INK) for x, y in ((15, 9), (19, 11), (23, 9), (17, 12), (27, 10))] and None or p.line([(11, 6), (31, 10)], "#ff9aa8"))

def meteor():
    p = new(); tube(p, 9, 20, "#5a3a3a"); p.ell(19, 2, 35, 18, "#ff4a2a")
    return done(p, lambda p: p.ell(22, 5, 32, 15, "#ffb020").ell(25, 8, 29, 12, "#fff3a0").rect(10, 8, 18, 8, "#8a5a5a").dot(33, 6, "#ffd23d"))

def microwave():
    p = new(); p.rect(9, 3, 32, 17, "#dfe5ec").rect(33, 6, 35, 14, "#ffd84a")
    return done(p, lambda p: p.rect(11, 5, 24, 15, "#3a3240").rect(12, 6, 23, 14, "#ffd84a").rect(13, 7, 18, 9, "#fff3a0").rect(26, 5, 30, 6, "#5ad15a").rect(26, 8, 30, 9, "#7f8a94").rect(26, 11, 30, 12, "#7f8a94"))

def mortar():
    p = new(); handle(p, 14, "#9a8c7a"); p.poly([(14, 4), (34, 4), (31, 16), (17, 16)], "#9a8c7a")
    return done(p, lambda p: p.rect(15, 5, 33, 6, "#c8bca8").rect(18, 8, 30, 8, "#7a6c5a").line([(24, 3), (31, 0)], "#c8bca8").rect(19, 12, 29, 12, "#b0a490"))

def mustard():
    p = new(); p.ell(9, 5, 15, 15, "#ffcf2e").rect(12, 5, 24, 15, "#ffcf2e").poly([(24, 5), (28, 8), (28, 12), (24, 15)], "#ffcf2e").rect(28, 8, 31, 12, "#ffcf2e").rect(32, 9, 34, 11, "#e0a810")
    return done(p, lambda p: p.rect(13, 6, 23, 6, "#ffe88a").rect(14, 8, 21, 12, "#3fa34d").ell(16, 9, 19, 11, "#ffcf2e").rect(29, 9, 30, 9, "#fff3a0"))

def nacho():
    p = new(); handle(p, 12, "#d8382a"); p.poly([(12, 10), (34, 1), (34, 19)], "#ffc23d")
    return done(p, lambda p: p.poly([(16, 10), (31, 4), (31, 16)], "#ffd86a") and None or [p.dot(x, y, "#d88a10") for x, y in ((22, 8), (26, 12), (29, 7), (24, 11))] and None or p.ell(25, 8, 28, 11, "#ff8a2a"))

def noodle():
    p = new(); handle(p, 12, "#c8382a")
    for i in range(5): p.ell(12 + i * 4, 6 + (i % 2) * 3, 18 + i * 4, 12 + (i % 2) * 3, "#ffe3a0")
    return done(p, lambda p: [p.dot(14 + i * 4, 8 + (i % 2) * 3, "#fff6d8") for i in range(5)] and None or p.rect(4, 10, 11, 10, "#ff6a5a"))

HD2.update({"garlic": garlic, "ghost": ghost, "goldegg": goldegg, "gravy": gravy, "grinder": grinder, "gum": gum, "hive": hive,
            "honey": honey, "ice": ice, "jelly": jelly, "kebab": kebab, "lasso": lasso, "lemon": lemon, "melon": melon, "meteor": meteor,
            "microwave": microwave, "mortar": mortar, "mustard": mustard, "nacho": nacho, "noodle": noodle})

# ---------------------------------------------------------------- batch 3
def peas():
    p = new(); p.rect(9, 5, 20, 15, "#5a8ab0").rect(21, 4, 34, 16, "#7fbf4d")
    return done(p, lambda p: [p.ell(x, y, x + 3, y + 3, "#b8f08a") for x in (22, 26, 30) for y in (5, 11)] and None or p.rect(10, 6, 19, 6, "#bfefff").rect(12, 9, 18, 11, "#ffffff"))

def pizza():
    p = new(); handle(p, 14, "#c8382a"); p.ell(14, 1, 34, 19, STEEL)
    return done(p, lambda p: p.ell(17, 4, 31, 16, STEEL_HI).ell(22, 8, 26, 12, "#c8382a").line([(15, 10), (33, 10)], STEEL_DK).rect(4, 10, 11, 10, "#ff6a5a"))

def pomegranate():
    p = new(); tube(p, 9, 18, "#8a2a3a"); p.ell(17, 3, 33, 17, "#e8304a").rect(32, 7, 35, 13, "#e8304a").poly([(33, 7), (36, 5), (36, 15), (33, 13)], "#b81e3a")
    return done(p, lambda p: [p.dot(x, y, "#ff9aa8") for x, y in ((21, 7), (24, 10), (27, 7), (22, 13), (28, 12))] and None or p.dot(20, 5, "#ffffff"))

def popper():
    p = new(); p.rect(9, 7, 22, 16, "#d8382a").rect(22, 5, 33, 16, "#fbf6ee")
    return done(p, lambda p: [p.rect(x, 8, x + 1, 15, "#d8382a") for x in (25, 29)] and None or [p.ell(x, y, x + 3, y + 3, "#fff3c4") for x, y in ((22, 1), (26, 0), (30, 2))] and None or p.rect(12, 10, 19, 12, "#ffd23d"))

def pressure():
    p = new(); handle(p, 12, "#3a3240"); p.rect(12, 6, 32, 17, STEEL).rect(14, 3, 30, 6, STEEL_DK).rect(21, 0, 23, 3, "#3a3240")
    return done(p, lambda p: p.rect(13, 7, 31, 7, STEEL_HI).ell(18, 9, 24, 15, "#fbf6ee").line([(21, 12), (23, 10)], "#d8382a").rect(26, 10, 30, 12, "#d8382a"))

def pretzel():
    p = new(); handle(p, 14, "#5a5260"); p.ell(14, 2, 34, 18, "#b8732e")
    return done(p, lambda p: p.ell(17, 5, 23, 11, "#5a3a24").ell(25, 5, 31, 11, "#5a3a24").ell(21, 11, 27, 16, "#5a3a24") and None or [p.dot(x, y, "#ffffff") for x, y in ((16, 9), (24, 4), (32, 10), (24, 17))] and None)

def ramen():
    p = new(); handle(p, 12, "#3a3240"); p.poly([(12, 6), (34, 6), (30, 17), (16, 17)], "#d8382a").ell(13, 3, 33, 9, "#ffd890")
    return done(p, lambda p: p.ell(16, 4, 20, 7, "#fbf6ee").dot(18, 5, "#ffd23d").ell(24, 4, 28, 7, "#e88a6a").rect(15, 12, 31, 12, "#fbf6ee").line([(29, 1), (35, 5)], WOOD))

def rocket():
    p = new(); p.rect(8, 8, 14, 13, "#5a5260").poly([(14, 6), (30, 8), (36, 10), (30, 12), (14, 14)], "#ff8a2a").poly([(14, 6), (10, 2), (17, 6)], "#3fa34d").poly([(14, 14), (10, 18), (17, 14)], "#3fa34d")
    return done(p, lambda p: [p.line([(x, 8), (x, 12)], "#d86a10") for x in (19, 24, 29)] and None or p.line([(15, 7), (30, 9)], "#ffb870"))

def salt():
    p = new(); p.rect(9, 5, 26, 15, "#f4f4f4").rect(27, 6, 32, 14, STEEL)
    return done(p, lambda p: p.rect(10, 6, 25, 6, "#ffffff").rect(14, 9, 21, 11, "#5ad1ff").dot(29, 8, INK).dot(29, 11, INK).dot(31, 9, INK).dot(31, 12, INK))

def skewer():
    p = new(); p.rect(3, 9, 35, 10, WOOD_HI)
    for x, c in ((12, "#e9b46a"), (17, "#ff5a3a"), (22, "#e9b46a"), (27, "#ffd23d")): p.rect(x, 6, x + 3, 13, c)
    return done(p, lambda p: p.rect(33, 8, 35, 11, "#f0c890") and None or [p.rect(x, 7, x + 3, 7, "#ffffff") for x in (12, 22)] and None)

def soda():
    p = new(); p.rect(9, 4, 30, 16, "#e8402a").rect(30, 6, 33, 14, STEEL)
    return done(p, lambda p: p.rect(10, 5, 29, 5, "#ff8a7a").rect(14, 8, 25, 12, "#fbf6ee").rect(16, 9, 23, 11, "#e8402a").rect(31, 7, 32, 8, STEEL_HI))

def spatula():
    p = new(); handle(p, 18, "#3a3240"); p.rect(18, 3, 34, 17, STEEL)
    return done(p, lambda p: [p.rect(x, 6, x + 1, 14, STEEL_DK) for x in (22, 26, 30)] and None or p.rect(19, 4, 33, 4, STEEL_HI).rect(4, 10, 17, 10, "#5a5260"))

def spoon():
    p = new(); handle(p, 20, STEEL); p.ell(19, 3, 35, 17, STEEL)
    return done(p, lambda p: p.ell(22, 6, 32, 14, STEEL_DK).ell(23, 6, 27, 9, STEEL_HI).rect(4, 10, 19, 10, STEEL_HI))

def sprout():
    p = new(); tube(p, 9, 18, "#5a8a3a"); p.ell(17, 3, 33, 17, "#7fbf4d")
    return done(p, lambda p: p.line([(20, 6), (30, 14)], "#5a9a3a").line([(20, 14), (30, 6)], "#5a9a3a").ell(23, 7, 27, 11, "#b8f08a").rect(10, 8, 17, 8, "#8aba6a"))

def sushi():
    p = new(); handle(p, 14); p.ell(14, 2, 34, 18, "#22302a")
    return done(p, lambda p: p.ell(16, 4, 32, 16, "#f5f5f0").ell(20, 7, 28, 13, "#ff8a5a").ell(22, 9, 25, 11, "#ffb08a").rect(4, 10, 11, 10, WOOD_HI))

def tea():
    p = new(); p.ell(10, 4, 28, 17, "#e6f2ff").poly([(26, 9), (35, 5), (35, 8), (27, 13)], "#e6f2ff").rect(16, 2, 22, 4, "#5a5260")
    return done(p, lambda p: p.rect(12, 9, 26, 11, "#5a8ab0").ell(13, 6, 17, 8, "#ffffff").dot(34, 6, "#ffffff").dot(18, 1, "#ffffff"))

def tesla():
    p = new(); p.rect(9, 6, 28, 17, "#d8a050").rect(29, 8, 31, 15, "#5a5260").line([(14, 6), (14, 1)], STEEL).line([(22, 6), (22, 1)], STEEL)
    return done(p, lambda p: p.rect(10, 7, 27, 7, "#f0c878").rect(12, 10, 25, 12, "#3a3240").line([(14, 0), (18, 3), (22, 0)], "#7fe8ff").rect(30, 10, 31, 11, "#ff5a5a"))

def wasabi():
    p = new(); p.rect(9, 5, 24, 15, "#fbf6ee").poly([(24, 7), (30, 9), (30, 11), (24, 13)], "#fbf6ee").rect(31, 9, 34, 11, "#8fd14f")
    return done(p, lambda p: p.rect(11, 7, 22, 13, "#8fd14f").rect(13, 9, 20, 11, "#d8f8a8").rect(10, 6, 23, 6, "#ffffff"))

def whisk():
    p = new(); handle(p, 14, "#3a3240")
    for dy in (-4, -1, 2, 5): p.line([(14, 10), (24, 10 + dy), (34, 10 + dy // 2)], STEEL)
    p.ell(30, 5, 35, 15, STEEL)
    return done(p, lambda p: p.rect(5, 10, 13, 10, "#7fe8ff").dot(34, 9, "#7fe8ff").dot(36, 12, "#7fe8ff"))

def wok():
    p = new(); handle(p, 14, "#5a3a24"); p.ell(13, 4, 35, 18, "#3a3a3a")
    return done(p, lambda p: p.ell(16, 5, 32, 11, "#5a5a5a").ell(18, 6, 30, 10, "#ff6a2a").rect(21, 7, 26, 8, "#ffd23d").rect(4, 10, 11, 10, WOOD_HI))

HD2.update({"peas": peas, "pizza": pizza, "pomegranate": pomegranate, "popper": popper, "pressure": pressure, "pretzel": pretzel,
            "ramen": ramen, "rocket": rocket, "salt": salt, "skewer": skewer, "soda": soda, "spatula": spatula, "spoon": spoon,
            "sprout": sprout, "sushi": sushi, "tea": tea, "tesla": tesla, "wasabi": wasabi, "whisk": whisk, "wok": wok})

if __name__ == "__main__":
    shown = []
    for k, fn in HD2.items():
        im = fn(); im.save(os.path.join(OUT, "weapon_%s.png" % k)); shown.append(im)
    if len(sys.argv) > 1:
        S, cols = 4, 10
        rows = (len(shown) + cols - 1) // cols
        sheet = Image.new("RGBA", (cols * (38 * S + 8), rows * (20 * S + 8)), (200, 196, 186, 255))
        for i, t in enumerate(shown): sheet.alpha_composite(t.resize((t.width * S, t.height * S), Image.NEAREST), ((i % cols) * (38 * S + 8), (i // cols) * (20 * S + 8)))
        sheet.save(sys.argv[1])
