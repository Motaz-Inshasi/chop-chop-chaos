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

# name: (draw, frames, anchor x, anchor y): the blade turns about its grip, the cauldron stands on its feet
PROPS = {"excalibur": (excalibur, 1, 7, 8), "cauldron": (cauldron, 3, 17, 35), "axe": (axe, 1, 15, 15), "pixie": (pixie, 2, 6, 5),
         "robot": (robot, 2, 6, 16), "ghost": (ghost, 2, 6, 7)}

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
