"""Pixel icons for the perk cards that used to share one icon (bolt, coin, heart, star, skull, power_speed).
16x16, drawn with the weapons.py shapes and ink outline. Keys perk_<id> go into assets/pixel/sprites/extra.json.
Run `python -I tools/pixel/perks.py [preview.png]`."""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from weapons import Px, O, OUT
from PIL import Image

def clear_ell(p, box): p.d.ellipse(box, fill=(0, 0, 0, 0)); return p

def battery():
    p = Px(16, 16)
    p.rect(4, 3, 11, 14, "#3a3440").rect(6, 1, 9, 2, "#c8ccd4")
    p.outline()
    for y0, y1 in ((5, 6), (8, 9), (11, 13)):
        p.rect(5, y0, 10, y1, "#5ccf5a").line([(5, y0), (5, y1)], "#c8f5a0").line([(10, y0), (10, y1)], "#3a9a44")
    return p.im

def orbs():
    p = Px(16, 16)
    for b in ((4, 1, 10, 7), (1, 8, 7, 14), (8, 8, 14, 14)): p.ell(*b, "#4fc3ff")
    p.outline()
    for x, y in ((4, 1), (1, 8), (8, 8)):
        p.dot(x + 2, y + 2, "#e8f8ff").dot(x + 3, y + 2, "#e8f8ff").dot(x + 4, y + 5, "#2a7ec8").dot(x + 5, y + 4, "#2a7ec8")
    return p.im

def coupon():
    p = Px(16, 16)
    p.rect(1, 4, 14, 11, "#ffd45a")
    for x in (1, 14):
        for y in (7, 8): p.im.putpixel((x, y), (0, 0, 0, 0))
    p.outline()
    p.line([(2, 4), (13, 4)], "#fff2b8").line([(2, 11), (13, 11)], "#e0a83a")
    for y in (5, 7, 9): p.dot(10, y, "#c8902a")
    p.rect(3, 5, 4, 6, "#e0402f").rect(7, 9, 8, 10, "#e0402f").line([(8, 5), (3, 10)], "#e0402f")   # %
    return p.im

def savings():
    p = Px(16, 16)
    p.ell(1, 5, 13, 13, "#ff9fb8").rect(13, 8, 14, 10, "#ff8aa8").poly([(4, 6), (5, 3), (7, 5)], "#ff9fb8")
    p.rect(3, 12, 5, 14, "#e0708e").rect(9, 12, 11, 14, "#e0708e").rect(7, 0, 9, 2, "#ffcf3a")
    p.outline()
    p.line([(6, 6), (8, 6)], O).dot(10, 7, O).dot(14, 9, "#c85a78").dot(4, 8, "#ffd0dc").dot(5, 7, "#ffd0dc")
    p.line([(4, 12), (10, 12)], "#e0708e").dot(7, 0, "#fff2a0")
    return p.im

def slotclub():
    p = Px(16, 16)
    p.line([(4, 8), (9, 2)], "#5a8a3a").line([(11, 9), (9, 2)], "#5a8a3a").poly([(9, 2), (13, 1), (12, 4)], "#6cc456")
    p.ell(1, 8, 7, 14, "#e0402f").ell(8, 8, 14, 14, "#e0402f")
    p.outline()
    p.dot(3, 10, "#ffb0a0").dot(10, 10, "#ffb0a0").dot(6, 13, "#a82a20").dot(13, 13, "#a82a20")
    return p.im

def tipjar():
    p = Px(16, 16)
    p.rect(3, 5, 12, 14, "#d8f0f8").rect(4, 3, 11, 4, "#a8c8d8").ell(7, 0, 9, 2, "#ffcf3a")
    p.outline()
    p.rect(4, 10, 11, 14, "#ffcf3a").line([(5, 6), (5, 9)], "#ffffff")
    for x, y in ((5, 11), (8, 13), (10, 11)): p.dot(x, y, "#c8961e")
    for x, y in ((6, 10), (9, 12)): p.dot(x, y, "#fff2a0")
    return p.im

def garden():
    p = Px(16, 16)
    p.ell(2, 6, 8, 11, "#ef4b5f").ell(7, 6, 13, 11, "#ef4b5f").poly([(2, 9), (13, 9), (8, 14), (7, 14)], "#ef4b5f")
    p.line([(7, 2), (7, 6)], "#5aa84a").ell(2, 1, 6, 3, "#6cd46a").ell(8, 0, 12, 2, "#6cd46a")
    p.outline()
    p.dot(4, 8, "#ffb0b8").dot(5, 8, "#ffb0b8").dot(10, 12, "#b8303f")
    return p.im

def feet():   # dash comes back sooner: fast-forward chevrons
    p = Px(16, 16)
    p.poly([(1, 3), (4, 3), (8, 8), (4, 13), (1, 13), (5, 8)], "#9fe6ff").poly([(6, 3), (9, 3), (13, 8), (9, 13), (6, 13), (10, 8)], "#4fc3ff")
    p.outline()
    return p.im

def glass():   # glass cannon: a see-through cannon with a crack
    p = Px(16, 16)
    p.rect(1, 4, 11, 9, "#cfeef6").rect(11, 3, 14, 10, "#cfeef6").ell(4, 8, 10, 14, "#8a5a36")
    p.outline()
    p.line([(2, 5), (10, 5)], "#ffffff").line([(12, 4), (13, 4)], "#ffffff").line([(5, 6), (6, 7), (8, 6), (9, 8)], O)
    p.dot(7, 11, O).dot(6, 10, "#c89060")
    return p.im

def greedy():   # greedy chef: a fat money bag
    p = Px(16, 16)
    p.ell(2, 5, 13, 14, "#d8b070").rect(6, 3, 9, 5, "#d8b070").poly([(4, 1), (11, 1), (9, 3), (6, 3)], "#d8b070")
    p.outline()
    p.line([(6, 4), (9, 4)], "#8a5a36").line([(4, 13), (11, 13)], "#b08848").dot(4, 8, "#f4d8a0")
    p.line([(6, 7), (8, 7)], O).dot(6, 8, O).line([(6, 9), (8, 9)], O).dot(8, 10, O).line([(6, 11), (8, 11)], O).dot(7, 6, O).dot(7, 12, O)   # $
    return p.im

def combo():   # long combo: two chain links
    p = Px(16, 16)
    p.ell(1, 1, 9, 9, "#c8ccd4"); clear_ell(p, (3, 3, 7, 7))
    p.ell(6, 6, 14, 14, "#ffcf3a"); clear_ell(p, (8, 8, 12, 12))
    p.outline()
    p.dot(3, 2, "#ffffff").dot(8, 7, "#fff2a0")
    return p.im

def strike():   # lucky strike: a four-leaf clover
    p = Px(16, 16)
    p.line([(8, 9), (12, 14)], "#3a7a34")
    for b in ((2, 2, 7, 7), (8, 2, 13, 7), (2, 8, 7, 13), (8, 8, 13, 13)): p.ell(*b, "#5cc85a")
    p.outline()
    p.line([(7, 2), (7, 13)], "#3a9a44").line([(2, 7), (13, 7)], "#3a9a44")
    for x, y in ((4, 4), (10, 4), (4, 10), (10, 10)): p.dot(x, y, "#b8f0a0")
    return p.im

ICONS = {"battery": battery, "orbs": orbs, "coupon": coupon, "savings": savings, "slotclub": slotclub, "tipjar": tipjar,
         "garden": garden, "feet": feet, "glass": glass, "greedy": greedy, "combo": combo, "strike": strike}

if __name__ == "__main__":
    path = os.path.join(OUT, "extra.json")
    extra = json.load(open(path)) if os.path.exists(path) else {}
    shown = []
    for k, fn in ICONS.items():
        im = fn(); assert im.size == (16, 16), k
        im.save(os.path.join(OUT, "perk_%s.png" % k)); shown.append(im)
        extra["perk_" + k] = {"w": 32, "h": 32, "ox": 16, "oy": 16, "frames": 1, "fps": 6}
    json.dump(extra, open(path, "w"), indent=1)
    if len(sys.argv) > 1:
        S = 8
        sheet = Image.new("RGBA", (len(shown) * (16 * S + 12) + 12, 16 * S + 24), (255, 248, 234, 255))
        for i, t in enumerate(shown): sheet.alpha_composite(t.resize((16 * S, 16 * S), Image.NEAREST), (12 + i * (16 * S + 12), 12))
        sheet.save(sys.argv[1])
    print("exported", len(shown))
