"""Redrawn, bigger and more detailed sprites for the 15 weapons seen most: the ten chefs' starters and five legendaries
(user: weapon art needed detail). Same 38x20 frame and grip (7,10) as weapons.py, so the hand and muzzle stay put,
but each fills more of the frame, with highlights, bands and parts. Overwrites assets/pixel/sprites/weapon_<id>.png;
run tools/pixel/detail.py after it to shade them. Run `python -I tools/pixel/weapons_hd.py [preview.png]`."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from weapons import Px, OUT
from PIL import Image

GLOVE, GLOVE_SH = "#fbf6ee", "#d9cfc2"

def glove(p):
    p.ell(4, 7, 10, 13, GLOVE).rect(5, 12, 9, 12, GLOVE_SH)

def ketchup():
    p = Px(38, 20)
    p.ell(9, 5, 15, 15, "#e8392f").rect(12, 5, 24, 15, "#e8392f").poly([(24, 5), (28, 8), (28, 12), (24, 15)], "#e8392f")
    p.rect(28, 8, 31, 12, "#fbf6ee").rect(32, 9, 34, 11, "#fbf6ee")
    glove(p); p.outline()
    p.rect(13, 6, 23, 6, "#ff7a6a").rect(14, 8, 21, 12, "#f8e7c8").ell(15, 9, 19, 12, "#e8392f").dot(16, 8, "#3fa34d").dot(18, 8, "#3fa34d").dot(16, 10, "#ff9a8a")
    p.rect(29, 9, 30, 9, "#ffffff").rect(33, 10, 34, 10, "#d8382a")
    return p.im

def cream():
    p = Px(38, 20)
    p.rect(9, 5, 22, 15, "#9fb6c8").rect(23, 7, 24, 13, "#7f95a8").poly([(25, 7), (32, 9), (32, 11), (25, 13)], "#fbf6ee")
    p.rect(33, 9, 34, 11, "#ffd0e0")
    glove(p); p.outline()
    p.rect(10, 6, 21, 6, "#d6e6f2").rect(9, 9, 22, 11, "#ff8ab8").rect(10, 10, 21, 10, "#ffc0da")
    p.rect(26, 9, 30, 9, "#ffffff").dot(33, 9, "#ffffff")
    return p.im

def cleaver():
    p = Px(38, 20)
    p.rect(3, 9, 12, 12, "#7a4a2a").rect(12, 8, 14, 13, "#5a6268")
    p.poly([(14, 3), (33, 3), (34, 4), (34, 13), (14, 15)], "#cfd8e3")
    glove(p); p.outline()
    p.rect(15, 4, 33, 5, "#eef3f5").rect(15, 13, 33, 13, "#ffffff").line([(15, 14), (33, 12)], "#ffffff")
    p.ell(29, 5, 31, 7, "#1b1420").rect(4, 10, 11, 10, "#a06a42").dot(6, 11, "#e0c080").dot(10, 11, "#e0c080")
    p.rect(17, 8, 26, 8, "#aeb9c4")
    return p.im

def chopstick():
    p = Px(38, 20)
    p.poly([(6, 6), (35, 8), (35, 9), (6, 9)], "#d9a066").poly([(6, 11), (35, 11), (35, 12), (6, 14)], "#c88a50")
    p.rect(8, 5, 12, 15, "#c8382a")
    glove(p); p.outline()
    p.line([(13, 7), (34, 8)], "#f0c890").line([(13, 12), (34, 11)], "#e0b070")
    p.rect(9, 6, 11, 6, "#ff7a6a").rect(9, 9, 11, 11, "#ffd23d")
    return p.im

def pepper():
    p = Px(38, 20)
    p.rect(9, 4, 22, 16, "#5a3a24").rect(23, 6, 26, 14, "#8a5a36").rect(27, 7, 33, 13, "#5a6268")
    p.ell(30, 8, 35, 12, "#3a3240")
    glove(p); p.outline()
    for x in (11, 14, 17, 20): p.rect(x, 5, x, 15, "#7a4e30")
    p.rect(10, 5, 21, 5, "#9a6a46").rect(24, 7, 25, 7, "#b88458").rect(28, 8, 32, 8, "#8a949a").dot(33, 10, "#1b1420")
    return p.im

def cocoa():
    p = Px(38, 20)
    p.rect(9, 5, 24, 15, "#6b3a22").rect(25, 6, 28, 14, "#4a2616").rect(29, 7, 33, 13, "#c0a080")
    p.ell(30, 2, 34, 6, "#fbf6ee")
    glove(p); p.outline()
    p.rect(10, 6, 23, 6, "#9a5a36").rect(12, 9, 20, 12, "#f4e8d0").ell(14, 9, 18, 12, "#8a4a2a").dot(16, 9, "#ffffff")
    p.rect(30, 8, 32, 8, "#e8d0b0").dot(31, 3, "#ffffff")
    return p.im

def stirfry():
    p = Px(38, 20)
    p.rect(3, 9, 12, 12, "#2a2228").ell(12, 6, 32, 16, "#3a3240")
    p.ell(14, 3, 30, 11, "#e8a23a")
    glove(p); p.outline()
    p.rect(14, 12, 30, 12, "#5a5260").ell(16, 4, 20, 7, "#ff6a3a").ell(22, 5, 25, 8, "#4caf50").ell(26, 4, 29, 7, "#ffd23d")
    p.rect(19, 8, 22, 8, "#fff3d0").dot(24, 9, "#c8382a")
    return p.im

def foam():
    p = Px(38, 20)
    p.rect(9, 6, 23, 14, "#5ad1ff").rect(24, 8, 30, 12, "#3a8ab0").rect(31, 7, 33, 13, "#2a6a8a")
    p.ell(13, 1, 21, 7, "#bfefff")
    glove(p); p.outline()
    p.rect(10, 7, 22, 7, "#a8e8ff").rect(12, 10, 20, 11, "#ffffff").dot(15, 3, "#ffffff").dot(18, 4, "#ffffff")
    p.rect(25, 9, 29, 9, "#6ab8d8")
    return p.im

def olive():
    p = Px(38, 20)
    p.rect(9, 6, 20, 14, "#4b5d23").rect(21, 8, 32, 12, "#3a4a1a").rect(33, 9, 34, 11, "#2a3412")
    p.rect(11, 14, 15, 17, "#4b5d23")
    glove(p); p.outline()
    p.rect(10, 7, 19, 7, "#7a9040").ell(13, 8, 17, 12, "#8aa84a").rect(15, 9, 16, 10, "#c8382a")
    p.rect(22, 9, 31, 9, "#5a6e2a")
    return p.im

def bbq():
    p = Px(38, 20)
    p.rect(9, 5, 22, 15, "#7a3a1e").poly([(22, 5), (27, 8), (27, 12), (22, 15)], "#7a3a1e").rect(28, 8, 32, 12, "#2a2228")
    glove(p); p.outline()
    p.rect(10, 6, 21, 6, "#a85a32").rect(12, 8, 20, 12, "#ffcf3a").rect(13, 9, 19, 11, "#ff8a2a")
    p.rect(14, 10, 17, 10, "#ffd23d").rect(29, 9, 31, 9, "#5a5260")
    return p.im

def ladle():
    p = Px(38, 20)
    p.rect(4, 9, 22, 11, "#c89a2a").ell(21, 3, 35, 17, "#ffd23d")
    glove(p); p.outline()
    p.rect(9, 9, 21, 9, "#ffe88a").ell(23, 5, 33, 15, "#e0a820").ell(24, 6, 29, 10, "#fff3a8").dot(31, 14, "#c08a10")
    p.dot(27, 4, "#ffffff")
    return p.im

def dragon():
    p = Px(38, 20)
    p.poly([(9, 7), (28, 6), (35, 10), (28, 14), (9, 13)], "#c81e3a").rect(6, 6, 10, 14, "#3a8a3a")
    p.poly([(12, 6), (15, 2), (18, 6)], "#ff3d6e").poly([(19, 6), (22, 2), (25, 6)], "#ff3d6e")
    glove(p); p.outline()
    p.rect(12, 7, 27, 7, "#ff6a8a").dot(30, 9, "#ffd23d").dot(30, 8, "#1b1420").rect(26, 11, 33, 11, "#8a1428")
    p.rect(7, 7, 9, 7, "#6acd5a")
    return p.im

def blender():
    p = Px(38, 20)
    p.rect(8, 9, 14, 15, "#5a5260").poly([(14, 4), (32, 6), (32, 14), (14, 16)], "#d8e8f8")
    p.rect(33, 7, 34, 13, "#5a5260")
    glove(p); p.outline()
    p.poly([(16, 7), (30, 8), (30, 13), (16, 14)], "#b48cff").ell(20, 8, 26, 13, "#d8b8ff").dot(23, 10, "#ffffff")
    p.rect(15, 5, 31, 5, "#ffffff").dot(10, 11, "#ff5a5a").dot(12, 11, "#5ad15a")
    return p.im

def sprinkle():
    p = Px(38, 20)
    p.rect(9, 6, 18, 14, "#5a5260").ell(17, 3, 33, 17, "#ff8ad8")
    glove(p); p.outline()
    p.ell(21, 7, 29, 13, "#f4d0a0").ell(23, 8, 27, 12, "#fbf6ee")
    for x, y, c in ((19, 6, "#5ad1ff"), (28, 5, "#ffd23d"), (31, 10, "#7cf05a"), (20, 13, "#ff5a5a"), (27, 15, "#b48cff"), (24, 4, "#ffffff")):
        p.rect(x, y, x + 1, y, c)
    p.rect(10, 7, 17, 7, "#7a7280")
    return p.im

def phoenix():
    p = Px(38, 20)
    p.poly([(9, 7), (27, 6), (34, 10), (27, 14), (9, 13)], "#ffb020")
    p.poly([(12, 7), (8, 1), (17, 6)], "#ff6a20").poly([(12, 13), (8, 19), (17, 14)], "#ff6a20").rect(6, 8, 9, 12, "#3a8a3a")
    glove(p); p.outline()
    p.rect(12, 7, 26, 7, "#ffe88a").rect(14, 9, 25, 10, "#ffcf3a").dot(29, 9, "#c81e3a").rect(26, 12, 32, 12, "#e07a10")
    p.dot(10, 3, "#ffd23d").dot(10, 17, "#ffd23d")
    return p.im

HD = {"ketchup": ketchup, "cream": cream, "cleaver": cleaver, "chopstick": chopstick, "pepper": pepper, "cocoa": cocoa,
      "stirfry": stirfry, "foam": foam, "olive": olive, "bbq": bbq, "ladle": ladle, "dragon": dragon, "blender": blender,
      "sprinkle": sprinkle, "phoenix": phoenix}

if __name__ == "__main__":
    shown = []
    for k, fn in HD.items():
        im = fn(); im.save(os.path.join(OUT, "weapon_%s.png" % k)); shown.append(im)
    if len(sys.argv) > 1:
        S = 5
        sheet = Image.new("RGBA", (5 * (38 * S + 10), 3 * (20 * S + 24)), (200, 196, 186, 255))
        for i, t in enumerate(shown): sheet.alpha_composite(t.resize((t.width * S, t.height * S), Image.NEAREST), ((i % 5) * (38 * S + 10), (i // 5) * (20 * S + 24)))
        sheet.save(sys.argv[1])
