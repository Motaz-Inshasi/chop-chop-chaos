"""Pixel props for the legendary skins' ultimates (data.gd SKINS "art"): drawn pointing right, outlined in ink,
keys skin_<name> go into assets/pixel/sprites/extra.json. The skins' chef bodies live in chefs.py SKINS.
Run `python -I tools/pixel/skins.py [preview.png]`."""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from weapons import Px, O, OUT
from PIL import Image

GOLD, GOLD_HI, GOLD_LO = "#ffc23d", "#fff0a0", "#c8901e"
BLADE, BLADE_HI, BLADE_LO, RUNE = "#dfe8f4", "#ffffff", "#9aa8bc", "#7ec8ff"

def excalibur():   # Sir Gusto's ult: grip at pixel (7, 8), blade to the right
    p = Px(50, 17)
    p.ell(1, 6, 4, 10, GOLD).rect(4, 7, 9, 9, "#2a4a9a")                        # pommel, wrapped grip
    p.poly([(10, 2), (13, 5), (13, 11), (10, 14), (11, 8)], GOLD)              # winged crossguard
    p.poly([(14, 5), (44, 5), (48, 8), (44, 11), (14, 11)], BLADE)             # blade and point
    p.outline()
    p.dot(2, 7, GOLD_HI).dot(3, 8, "#4fc3ff").line([(5, 8), (8, 8)], "#4a6ad0").dot(5, 7, "#1a2a5a").dot(7, 7, "#1a2a5a")
    p.line([(11, 4), (11, 12)], GOLD_HI).line([(12, 6), (12, 10)], GOLD_LO).dot(12, 8, "#ff4a5a")
    p.line([(14, 6), (44, 6)], BLADE_HI).line([(14, 10), (44, 10)], BLADE_LO).line([(16, 8), (42, 8)], "#b8c8dc")
    for x in range(18, 40, 5): p.dot(x, 8, RUNE).dot(x + 1, 8, RUNE)      # glowing runes down the fuller
    p.dot(46, 7, BLADE_HI)
    return p.im

IRON, IRON_HI, IRON_LO = "#3a3448", "#5a5270", "#241f30"
BREW, BREW_HI, BREW_LO = "#7cf05a", "#c8ff9a", "#3aa83a"

def cauldron(f):   # Witch Nonna's ult: the Sunday pot's frame size (35x40, feet at the bottom), green brew bubbling
    p = Px(35, 40)
    p.rect(6, 34, 9, 39, IRON_LO).rect(25, 34, 28, 39, IRON_LO).ell(2, 13, 32, 38, IRON).rect(1, 9, 33, 14, IRON_HI)
    p.ell(4, 8, 30, 13, BREW)
    for x, y, r in ([(11, 5, 2), (23, 2, 1)], [(11, 2, 1), (20, 5, 2)], [(14, 1, 1), (24, 5, 2)])[f]: p.ell(x - r, y - r, x + r, y + r, BREW_HI)
    p.outline()
    p.line([(2, 10), (32, 10)], "#7a7090").line([(6, 11), (28, 11)], BREW_LO).rect(9, 14, 10, 18, BREW).rect(24, 14, 25, 16, BREW)
    p.line([(7, 9), (12, 9)], BREW_HI).dot(18, 10, BREW_HI).dot(16 + f * 3, 11, BREW_HI)
    p.line([(6, 20), (6, 28)], IRON_HI).line([(7, 18), (8, 17)], IRON_HI).line([(10, 36), (24, 36)], IRON_LO)
    return p.im

def axe():   # Viking Brutus's ult: a bearded axe in the cleaver's frame (30x30, spun about its middle)
    p = Px(30, 30)
    p.rect(2, 14, 22, 16, "#8a5a36").rect(1, 13, 3, 17, "#c8ccd4")
    p.poly([(19, 12), (22, 9), (24, 4), (25, 3), (25, 27), (24, 26), (22, 21), (19, 18)], "#b8c2d0").ell(21, 3, 28, 27, "#b8c2d0")
    p.rect(17, 11, 20, 19, "#5a6270")
    p.outline()
    p.line([(27, 8), (27, 22)], "#ffffff").line([(26, 5), (26, 7)], "#ffffff").line([(26, 23), (26, 25)], "#ffffff").line([(23, 10), (23, 20)], "#8a94a6").dot(18, 13, GOLD).dot(18, 17, GOLD)
    for x in (6, 9, 12): p.line([(x, 14), (x, 16)], "#3a2418")
    return p.im

def pixie(f):   # Fairy Rosa's ult: a tiny glowing pixie, wings up then down
    p = Px(12, 10)
    if f == 0: p.ell(1, 0, 5, 4, "#c8f4ff").ell(6, 0, 10, 4, "#c8f4ff")
    else: p.ell(0, 3, 4, 6, "#c8f4ff").ell(7, 3, 11, 6, "#c8f4ff")
    p.ell(4, 4, 7, 8, "#fff6b0")
    p.outline()
    p.dot(5, 5, "#ffffff").dot(6, 6, "#ffd23d")
    return p.im

def robot(f):   # Robo Pip's ult: a mini robot helper, stepping
    p = Px(12, 17)
    p.line([(6, 1), (6, 2)], "#8a94a6").rect(2, 3, 9, 8, "#c8d0dc").rect(3, 9, 8, 13, "#c8d0dc")
    p.rect(1, 10, 2, 12, "#8a94a6").rect(9, 10, 10, 12, "#8a94a6")
    for x in ((3, 7) if f == 0 else (4, 6)): p.rect(x, 14, x + 1, 15, "#6e7888")
    p.outline()
    p.dot(6, 1, "#ff4a5a").rect(3, 5, 8, 6, "#2a3a5a").dot(4, 5, "#7af0ff").dot(7, 5, "#7af0ff")
    p.line([(3, 4), (8, 4)], "#eef2f8").dot(5, 11, "#ffc23d").dot(6, 11, "#5cf07a").line([(3, 13), (8, 13)], "#8a94a6")
    return p.im

def ghost(f):   # Phantom Tex's ult: a little ghost drifting in the smoke, tail waving
    p = Px(12, 14)
    p.ell(1, 1, 10, 10, "#e8fff8").rect(1, 6, 10, 11, "#e8fff8")
    for x in ((1, 5, 9) if f == 0 else (3, 7)): p.rect(x, 12, x + 1, 12, "#e8fff8")
    p.outline()
    p.rect(4, 5, 4, 6, O).rect(7, 5, 7, 6, O).dot(3, 8, "#9affd8").dot(8, 8, "#9affd8").line([(2, 3), (3, 2)], "#ffffff")
    p.line([(2, 10), (9, 10)], "#b8f0e0")
    return p.im

def katana():   # Shogun Gusto's ult: a long slim blade curving up to its tip, a round gold guard, a red-laced grip at (6, 7)
    p = Px(54, 15)
    p.rect(1, 5, 10, 9, "#2a1d2e").ell(11, 2, 14, 12, GOLD)
    p.poly([(15, 5), (44, 5), (50, 2), (52, 3), (46, 9), (15, 9)], BLADE)
    p.outline()
    for x in range(2, 10, 3): p.dot(x, 6, "#d8343a").dot(x + 1, 8, "#d8343a")
    p.line([(12, 4), (12, 10)], GOLD_HI).line([(15, 6), (44, 6)], BLADE_HI).line([(15, 8), (45, 8)], BLADE_LO).line([(45, 5), (49, 3)], BLADE_HI)
    p.line([(18, 7), (40, 7)], "#ffb0c0")   # a pink sheen down the blade
    return p.im

BRONZE, BRONZE_HI, BRONZE_LO = "#e8b050", "#ffe0a0", "#a8702a"

def gladius():   # Brutus Maximus's ult: a broad short sword in the cleaver's frame (30x30, spun about its middle)
    p = Px(30, 30)
    p.ell(0, 12, 4, 17, BRONZE).rect(4, 13, 9, 16, "#8a5a36").rect(10, 10, 12, 19, BRONZE)
    p.poly([(13, 11), (24, 11), (28, 14), (28, 15), (24, 18), (13, 18)], "#dfe8f4")
    p.outline()
    p.dot(1, 14, BRONZE_HI).line([(11, 11), (11, 18)], BRONZE_HI).dot(11, 14, "#d8343a").dot(11, 15, "#d8343a")
    for x in (5, 7): p.line([(x, 13), (x, 16)], "#5e3a22")
    p.line([(13, 12), (24, 12)], BLADE_HI).line([(13, 17), (24, 17)], BLADE_LO).line([(14, 14), (25, 14)], "#b8c8dc")
    return p.im

CHINA, CHINA_LO = "#fffaf2", "#d8cce0"

def teapot(f):   # Queen Nonna's ult: a royal teapot in the Sunday pot's frame (35x40, feet at the bottom), steam puffing
    p = Px(35, 40)
    p.rect(10, 35, 24, 38, GOLD).ell(4, 15, 29, 37, CHINA).poly([(27, 24), (32, 13), (34, 14), (31, 28)], CHINA)
    p.ell(0, 19, 7, 31, CHINA).ell(9, 10, 24, 17, CHINA).ell(15, 6, 19, 10, GOLD)
    for x, y, r in ([(32, 8, 2), (29, 3, 1)], [(31, 6, 2), (33, 2, 1)], [(33, 7, 1), (30, 3, 2)])[f]: p.ell(x - r, y - r, x + r, y + r, "#f4f0ff")
    p.outline()
    p.ell(2, 22, 4, 28, O).line([(5, 22), (28, 22)], GOLD).line([(6, 33), (27, 33)], GOLD).line([(10, 15), (23, 15)], GOLD)
    for x, y in ((11, 27), (17, 26), (23, 27)): p.dot(x, y, "#e8325a").dot(x + 1, y, "#e8325a").dot(x, y + 1, "#ff8ab0").dot(x - 1, y + 1, "#5cc85a")
    p.line([(8, 19), (10, 18)], "#ffffff").line([(6, 25), (6, 30)], CHINA_LO).line([(17, 7), (17, 7)], GOLD_HI)
    return p.im

def fish(f):   # Mermaid Rosa's ult: a little goldfish swimming round her, tail flicking
    p = Px(13, 10)
    p.ell(3, 2, 11, 8, "#ffa03a")
    if f == 0: p.poly([(0, 1), (4, 5), (0, 9)], "#ffd23d")
    else: p.poly([(1, 3), (4, 5), (1, 7)], "#ffd23d")
    p.outline()
    p.dot(9, 4, O).dot(7, 3, "#fff0b0").line([(5, 7), (8, 7)], "#e07020").dot(6, 1, "#ffd23d")
    return p.im

def dino(f):   # Dino Pip's ult: a baby dinosaur helper, stepping
    p = Px(15, 17)
    p.ell(6, 1, 13, 7, "#6cd85a").rect(4, 6, 10, 12, "#6cd85a").poly([(0, 12), (4, 8), (5, 12)], "#6cd85a")
    for x in ((5, 8) if f == 0 else (6, 7)): p.rect(x, 13, x + 1, 15, "#4aa83a")
    p.outline()
    p.dot(11, 3, O).line([(10, 6), (12, 6)], "#ffffff").rect(6, 8, 8, 11, "#fff0b8").dot(6, 0, "#ff9a2e").dot(4, 5, "#ff9a2e").dot(3, 7, "#ff9a2e")
    return p.im

def ember(f):   # Inferno Tex's ult: a little fire spirit drifting in the burning smoke, its tips flickering
    p = Px(12, 15)
    p.ell(1, 5, 10, 14, "#ff6a2a")
    p.poly([(2, 8), (3, 1 if f == 0 else 3), (6, 6)], "#ff6a2a").poly([(5, 6), (8, 0 if f else 2), (10, 8)], "#ff6a2a")
    p.outline()
    p.ell(3, 8, 8, 13, "#ffd23d").rect(4, 9, 4, 10, O).rect(7, 9, 7, 10, O).dot(5, 12, "#fff6c0").dot(6, 12, "#fff6c0")
    return p.im

def scepter():   # Pharaoh Gusto's ult: a gold staff with blue bands, crowned by a winged sun disk; grip at (7, 8)
    p = Px(52, 17)
    p.rect(1, 7, 40, 9, GOLD).poly([(38, 8), (42, 2), (44, 8), (42, 14)], GOLD).ell(42, 2, 51, 14, "#ffd23d")
    p.outline()
    for x in range(4, 38, 6): p.line([(x, 7), (x, 9)], "#2a5ab0").line([(x + 1, 7), (x + 1, 9)], "#2a5ab0")
    p.line([(1, 7), (39, 7)], GOLD_HI).ell(44, 4, 49, 12, "#e8325a").dot(45, 6, "#ff9ab0").line([(40, 4), (41, 3)], GOLD_HI).line([(40, 12), (41, 13)], GOLD_LO)
    return p.im

BONE, BONE_LO = "#f4ecd8", "#c8b898"

def bone():   # Brutus the Mighty's ult: a big knobbly bone club in the cleaver's frame (30x30, spun about its middle)
    p = Px(30, 30)
    p.ell(1, 10, 7, 16, BONE).ell(1, 14, 7, 20, BONE).rect(5, 12, 22, 18, BONE).ell(19, 6, 28, 16, BONE).ell(19, 14, 28, 24, BONE)
    p.outline()
    p.line([(6, 13), (21, 13)], "#ffffff").line([(6, 17), (21, 17)], BONE_LO).dot(23, 9, "#ffffff").dot(3, 12, "#ffffff")
    return p.im

def present(f):   # Nonna Claus's ult: a big wrapped gift in the Sunday pot's frame (35x40, feet at the bottom), its lid hopping
    p = Px(35, 40)
    lid = (0, 2, 1)[f]
    p.rect(4, 17, 30, 38, "#e83a3a").rect(2, 12 - lid, 32, 18 - lid, "#e83a3a")
    p.ell(9, 3 - lid, 17, 11 - lid, GOLD).ell(17, 3 - lid, 25, 11 - lid, GOLD)
    p.outline()
    p.rect(15, 18, 19, 38, GOLD).rect(15, 12 - lid, 19, 18 - lid, GOLD).line([(4, 18), (30, 18)], "#b82424")
    p.ell(15, 6 - lid, 19, 10 - lid, "#ffd23d").line([(15, 19), (15, 38)], GOLD_HI).line([(3, 13 - lid), (31, 13 - lid)], "#ff8a8a")
    for x, y in ((8, 24), (25, 30), (9, 33), (24, 22)): p.dot(x, y, "#ffffff")
    return p.im

def star(f):   # Angel Rosa's ult: a little star with a halo of light, twinkling
    p = Px(13, 13)
    pts = [(6, 0), (8, 4), (12, 5), (9, 8), (10, 12), (6, 10), (2, 12), (3, 8), (0, 5), (4, 4)]
    p.poly(pts if f == 0 else [(x + (1 if x < 6 else -1 if x > 6 else 0), y + (1 if y < 6 else -1 if y > 6 else 0)) for x, y in pts], "#ffe14a")
    p.outline()
    p.dot(5, 5, "#ffffff").dot(6, 6, "#fff6c0").dot(5, 7, O).dot(7, 7, O)
    return p.im

def penguin(f):   # Penguin Pip's ult: a waddling baby penguin helper
    p = Px(12, 17)
    p.ell(2, 1, 9, 8, "#2a2a3a").ell(1, 6, 10, 15, "#2a2a3a").poly([(9, 4), (12, 5), (9, 6)], "#ff9a2e")
    for x in ((2, 7) if f == 0 else (3, 6)): p.rect(x, 15, x + 2, 16, "#ff9a2e")
    p.outline()
    p.ell(3, 8, 8, 14, "#ffffff").ell(4, 2, 8, 6, "#ffffff").dot(6, 4, O).dot(5, 3, O)
    return p.im

def ufo(f):   # Space Ranger Tex's ult: a tiny flying saucer drifting in the space smoke, its lights blinking
    p = Px(16, 10)
    p.ell(4, 0, 11, 6, "#a8e8ff").ell(0, 4, 15, 9, "#c8d0dc")
    p.outline()
    p.line([(2, 7), (13, 7)], "#8a94a6").dot(5, 2, "#ffffff")
    for i, x in enumerate((3, 7, 11)): p.dot(x, 6, "#ffe14a" if (i + f) % 2 else "#b06aff")
    return p.im

def staff():   # Archmage Gusto's ult: a gnarled wooden staff with a glowing violet orb held in its crook; grip at (7, 8)
    p = Px(52, 17)
    p.rect(1, 7, 40, 9, "#8a5a36").poly([(38, 6), (43, 1), (45, 3), (41, 8), (45, 13), (43, 15), (38, 10)], "#8a5a36").ell(42, 3, 51, 13, "#b06aff")
    p.outline()
    p.line([(1, 7), (39, 7)], "#b88a5a").line([(1, 9), (39, 9)], "#5e3a22")
    for x in (12, 24, 33): p.dot(x, 8, "#5e3a22")
    p.ell(44, 5, 48, 9, "#e0c0ff").dot(45, 6, "#ffffff").rect(4, 7, 8, 9, "#ffd23d")
    return p.im

def saw():   # Mecha Brutus's ult: a spinning steel saw blade in the cleaver's frame (30x30, spun about its middle)
    p = Px(30, 30)
    import math
    pts = []
    for i in range(24):
        a = i * math.pi / 12
        r = 14 if i % 2 == 0 else 11
        pts.append((15 + math.cos(a) * r, 15 + math.sin(a) * r))
    p.poly(pts, "#c8d0dc")
    p.outline()
    p.ell(8, 8, 22, 22, "#eef2f8").ell(11, 11, 19, 19, "#8a94a6").ell(13, 13, 17, 17, "#7af0ff").dot(14, 14, "#ffffff")
    p.line([(9, 12), (11, 9)], "#ffffff")
    return p.im

def pumpkin(f):   # Harvest Nonna's ult: a jack-o'-lantern in the Sunday pot's frame (35x40, feet at the bottom), its face flickering
    p = Px(35, 40)
    p.ell(2, 13, 18, 39, "#e8742a").ell(16, 13, 32, 39, "#e8742a").ell(8, 12, 26, 39, "#ff8a3a").rect(15, 6, 19, 14, "#5a8a2a")
    p.outline()
    glow = ("#ffd23d", "#ffe88a", "#ffb03a")[f]
    d = "#6a2a10"   # the carved rim round each cut
    p.poly([(8, 22), (14, 22), (11, 16)], d).poly([(20, 22), (26, 22), (23, 16)], d).poly([(15, 26), (19, 26), (17, 22)], d).poly([(7, 28), (27, 28), (25, 35), (9, 35)], d)
    p.poly([(9, 21), (13, 21), (11, 17)], glow).poly([(21, 21), (25, 21), (23, 17)], glow).poly([(16, 25), (18, 25), (17, 23)], glow)
    p.poly([(8, 29), (26, 29), (24, 34), (10, 34)], glow).rect(12, 29, 13, 30, "#e8742a").rect(20, 33, 21, 34, "#e8742a")
    p.line([(9, 15), (9, 36)], "#c8541a").line([(25, 15), (25, 36)], "#c8541a").line([(16, 7), (16, 12)], "#8ab84a")
    return p.im

def note(f):   # Pop Star Rosa's ult: a bouncing music note
    p = Px(11, 14)
    y = 1 - f
    p.ell(0, 8 + y, 5, 12 + y, "#ff5ad8").rect(4, 1 + y, 5, 10 + y, "#ff5ad8").poly([(5, 1 + y), (10, 3 + y), (10, 6 + y), (5, 4 + y)], "#ff5ad8")
    p.outline()
    p.dot(1, 9 + y, "#ffc0f0").dot(6, 2 + y, "#ffc0f0")
    return p.im

def frog(f):   # Wizard Pip's ult: a little green frog helper, hopping
    p = Px(14, 13)
    p.ell(1, 4 - f, 12, 11 - f, "#5ac85a").ell(1, 1 - f, 5, 5 - f, "#5ac85a").ell(8, 1 - f, 12, 5 - f, "#5ac85a")
    p.rect(1, 10, 3, 11, "#3a9a3a").rect(10, 10, 12, 11, "#3a9a3a")
    p.outline()
    p.dot(3, 3 - f, O).dot(10, 3 - f, O).line([(4, 7 - f), (9, 7 - f)], "#2a6a2a").ell(4, 8 - f, 9, 10 - f, "#c8f0a0")
    return p.im

def snowman(f):   # Blizzard Tex's ult: a little snowman bobbing in the snowy smoke, its scarf flapping
    p = Px(13, 16)
    p.ell(1, 7, 11, 15, "#ffffff").ell(3, 1, 9, 8, "#ffffff")
    p.outline()
    p.dot(5, 3, O).dot(7, 3, O).poly([(6, 4), (10, 5), (6, 5)], "#ff9a2e").line([(3, 7), (9, 7)], "#3a6ab0")
    p.line([(9, 7), (11, 9 - f)], "#3a6ab0").dot(6, 10, O).dot(6, 12, O).line([(2, 13), (10, 13)], "#d8e8f8")
    return p.im

# name: (draw, frames, anchor x, anchor y): the blade turns about its grip, the cauldron stands on its feet
PROPS = {"excalibur": (excalibur, 1, 7, 8), "cauldron": (cauldron, 3, 17, 35), "axe": (axe, 1, 15, 15), "pixie": (pixie, 2, 6, 5),
         "robot": (robot, 2, 6, 16), "ghost": (ghost, 2, 6, 7),
         "katana": (katana, 1, 6, 7), "gladius": (gladius, 1, 15, 15), "teapot": (teapot, 3, 17, 35), "fish": (fish, 2, 6, 5),
         "dino": (dino, 2, 7, 16), "ember": (ember, 2, 6, 8),
         "scepter": (scepter, 1, 7, 8), "bone": (bone, 1, 15, 15), "present": (present, 3, 17, 35), "star": (star, 2, 6, 6),
         "penguin": (penguin, 2, 6, 16), "ufo": (ufo, 2, 8, 5),
         "staff": (staff, 1, 7, 8), "saw": (saw, 1, 15, 15), "pumpkin": (pumpkin, 3, 17, 35), "note": (note, 2, 5, 7),
         "frog": (frog, 2, 7, 12), "snowman": (snowman, 2, 6, 8)}

if __name__ == "__main__":
    path = os.path.join(OUT, "extra.json")
    extra = json.load(open(path)) if os.path.exists(path) else {}
    shown = []
    for k, (fn, n, gx, gy) in PROPS.items():
        fr = [fn(i) for i in range(n)] if n > 1 else [fn()]
        w, h = fr[0].size
        im = Image.new("RGBA", (w * n, h))
        for i, f in enumerate(fr): im.alpha_composite(f, (i * w, 0))
        im.save(os.path.join(OUT, "skin_%s.png" % k)); shown.append(im)
        extra["skin_" + k] = {"w": w * 2, "h": h * 2, "ox": gx * 2 + 1, "oy": gy * 2 + 1, "frames": n, "fps": 6}
    json.dump(extra, open(path, "w"), indent=1)
    if len(sys.argv) > 1:
        S = 8; W = sum(t.width * S + 12 for t in shown) + 12; H = max(t.height for t in shown) * S + 24
        sheet = Image.new("RGBA", (W, H), (255, 248, 234, 255)); x = 12
        for t in shown: sheet.alpha_composite(t.resize((t.width * S, t.height * S), Image.NEAREST), (x, 12)); x += t.width * S + 12
        sheet.save(sys.argv[1])
    print("exported", list(PROPS))
