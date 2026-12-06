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

# ---- the rest (user: every perk its own picture, so the pause screen can show them apart)
def holster():   # extra holster: a leather holster with a "+"
    p = Px(16, 16)
    p.poly([(2, 3), (9, 3), (10, 9), (7, 14), (4, 14), (2, 9)], "#a8683a").rect(3, 1, 8, 3, "#8a5030")
    p.rect(11, 5, 13, 11, "#5cc85a").rect(9, 7, 15, 9, "#5cc85a")
    p.outline()
    p.line([(3, 5), (8, 5)], "#d89458").line([(5, 7), (5, 12)], "#7a4426").dot(4, 4, "#c88050")
    p.line([(12, 6), (12, 10)], "#b8f0a0")
    return p.im

def sharpen():   # sharpening stone with a spark
    p = Px(16, 16)
    p.poly([(1, 10), (11, 5), (14, 8), (4, 13)], "#8a93a3").poly([(4, 13), (14, 8), (14, 10), (4, 15)], "#5a6070")
    p.poly([(9, 1), (10, 3), (12, 4), (10, 5), (9, 7), (8, 5), (6, 4), (8, 3)], "#fff2a0")
    p.outline()
    p.line([(3, 10), (11, 6)], "#c8ccd4").dot(9, 4, "#ffffff")
    return p.im

def ladle():   # lucky ladle: a golden ladle with a sparkle
    p = Px(16, 16)
    p.line([(12, 1), (6, 8)], "#c89a2a").line([(13, 1), (7, 8)], "#ffcf3a").ell(1, 7, 9, 14, "#ffcf3a")
    p.outline()
    p.line([(2, 10), (8, 10)], "#c89a2a").dot(3, 11, "#fff2a0").dot(4, 12, "#fff2a0").dot(13, 9, "#ffffff").dot(12, 10, "#fff2a0").dot(14, 10, "#fff2a0").dot(13, 11, "#fff2a0")
    return p.im

def saver():   # energy saver: a bolt with a down arrow
    p = Px(16, 16)
    p.poly([(7, 0), (2, 8), (6, 8), (4, 15), (11, 6), (7, 6), (9, 0)], "#4fc3ff")
    p.rect(12, 2, 13, 9, "#5cc85a").poly([(10, 9), (15, 9), (12, 13)], "#5cc85a")
    p.outline()
    p.dot(7, 2, "#e8f8ff").dot(6, 4, "#e8f8ff")
    return p.im

def apron():   # thick apron with a heart pocket
    p = Px(16, 16)
    p.poly([(4, 2), (11, 2), (11, 5), (14, 7), (13, 15), (2, 15), (1, 7), (4, 5)], "#f4efe6").rect(6, 0, 9, 2, "#f4efe6")
    p.outline()
    p.line([(2, 7), (13, 7)], "#c8c0b0").ell(5, 9, 7, 11, "#ef4b5f").ell(8, 9, 10, 11, "#ef4b5f").poly([(5, 11), (10, 11), (8, 13), (7, 13)], "#ef4b5f")
    return p.im

def recipe():   # grandma's recipe: a recipe card with a heart
    p = Px(16, 16)
    p.rect(2, 1, 13, 14, "#fff2d8")
    p.outline()
    for y in (3, 5): p.line([(4, y), (11, y)], "#b8a888")
    p.ell(4, 7, 7, 10, "#ef4b5f").ell(8, 7, 11, 10, "#ef4b5f").poly([(4, 9), (11, 9), (8, 13), (7, 13)], "#ef4b5f").dot(5, 8, "#ffb0b8")
    return p.im

def lunch():   # lunch box with a potion sticker
    p = Px(16, 16)
    p.rect(1, 6, 14, 14, "#3a8ad8").rect(5, 2, 10, 3, "#2a5a98").rect(5, 3, 5, 6, "#2a5a98").rect(10, 3, 10, 6, "#2a5a98")
    p.outline()
    p.line([(2, 7), (13, 7)], "#7ab8f0").line([(1, 9), (14, 9)], "#1b4a80").ell(6, 10, 9, 13, "#ef4b5f").dot(7, 11, "#ffb0b8")
    return p.im

def mitts():   # oven mitt
    p = Px(16, 16)
    p.ell(3, 1, 12, 11, "#e0402f").ell(10, 4, 14, 9, "#e0402f").rect(3, 10, 11, 14, "#f4efe6")
    p.outline()
    p.line([(4, 11), (10, 11)], "#c8c0b0").dot(5, 3, "#ff8a70").dot(6, 4, "#ff8a70").line([(7, 5), (9, 7)], "#a82a20")
    return p.im

def second():   # second chance: a heart with a "1"
    p = Px(16, 16)
    p.ell(1, 2, 8, 8, "#ef4b5f").ell(7, 2, 14, 8, "#ef4b5f").poly([(1, 6), (14, 6), (8, 14), (7, 14)], "#ef4b5f")
    p.outline()
    p.line([(8, 4), (8, 10)], "#ffffff").dot(7, 5, "#ffffff").line([(7, 10), (9, 10)], "#ffffff").dot(3, 4, "#ffb0b8")
    return p.im

def knives():   # sharp knives: two crossed knives
    p = Px(16, 16)
    p.poly([(1, 1), (3, 1), (10, 9), (9, 10)], "#dfe5ec").poly([(14, 1), (12, 1), (5, 9), (6, 10)], "#dfe5ec")
    p.rect(9, 10, 11, 14, "#8a5030").rect(4, 10, 6, 14, "#8a5030")
    p.outline()
    p.line([(2, 2), (8, 8)], "#ffffff").line([(13, 2), (7, 8)], "#ffffff")
    return p.im

def hands():   # fast hands: a glove with speed lines
    p = Px(16, 16)
    p.ell(6, 3, 14, 12, "#f4efe6").rect(8, 1, 13, 6, "#f4efe6").rect(5, 6, 7, 9, "#f4efe6")
    p.line([(1, 4), (4, 4)], "#4fc3ff").line([(0, 8), (3, 8)], "#4fc3ff").line([(1, 12), (4, 12)], "#4fc3ff")
    p.outline()
    for x in (10, 12): p.line([(x, 2), (x, 5)], "#c8c0b0")
    return p.im

def chili():   # chili glaze: a pepper dripping glaze
    p = Px(16, 16)
    p.poly([(3, 4), (12, 3), (14, 6), (9, 12), (3, 14), (5, 9)], "#e0402f").rect(11, 0, 13, 3, "#5aa84a")
    p.poly([(5, 11), (7, 11), (6, 15)], "#ff8a3a")
    p.outline()
    p.line([(5, 5), (11, 4)], "#ff9a80").dot(9, 9, "#a82a20")
    return p.im

def portion():   # extra portion: three peas in a fan
    p = Px(16, 16)
    for b in ((1, 7, 5, 11), (6, 2, 10, 6), (10, 9, 14, 13)): p.ell(*b, "#ffcf3a")
    p.outline()
    for x, y in ((2, 8), (7, 3), (11, 10)): p.dot(x, y, "#fff2a0")
    p.line([(4, 13), (5, 14)], "#e0a83a").line([(6, 9), (8, 12)], "#e0a83a")
    return p.im

def splash():   # big splash: a big droplet with a small one
    p = Px(16, 16)
    p.poly([(7, 1), (12, 8), (7, 8), (3, 8)], "#e8392f").ell(2, 5, 12, 14, "#e8392f").ell(11, 1, 14, 4, "#e8392f")
    p.outline()
    p.dot(5, 8, "#ff9a80").dot(5, 9, "#ff9a80").dot(6, 7, "#ff9a80").line([(5, 13), (9, 13)], "#a82a20")
    return p.im

def heavy():   # heavy hand: a meat tenderizer
    p = Px(16, 16)
    p.rect(1, 1, 9, 7, "#8a93a3").line([(8, 7), (14, 14)], "#8a5030").line([(9, 7), (15, 13)], "#8a5030")
    p.outline()
    for x in (2, 4, 6, 8): p.dot(x, 6, "#5a6070")
    p.line([(2, 2), (8, 2)], "#c8ccd4")
    return p.im

def charge():   # quick charge: an ult ring filling fast
    p = Px(16, 16)
    p.ell(1, 1, 14, 14, "#3a3440"); p.d.pieslice((1, 1, 14, 14), -90, 180, fill=(255, 207, 58, 255)); clear_ell(p, (5, 5, 10, 10))
    p.outline()
    p.poly([(8, 5), (6, 8), (8, 8), (7, 11), (10, 7), (8, 7)], "#ffffff")
    return p.im

def warm():   # warm start: a steaming mug
    p = Px(16, 16)
    p.rect(2, 6, 11, 14, "#ef4b3f").rect(11, 8, 14, 11, "#ef4b3f"); p.d.rectangle((12, 9, 13, 10), fill=(0, 0, 0, 0))
    p.outline()
    p.line([(3, 7), (10, 7)], "#6a3a20")
    for x in (4, 7, 10): p.line([(x, 1), (x - 1, 3), (x, 4)], "#c8ccd4")
    p.dot(3, 9, "#ff9a80")
    return p.im

def shoes():   # light shoes: a sneaker with a wing
    p = Px(16, 16)
    p.poly([(2, 6), (7, 6), (9, 9), (14, 10), (14, 13), (2, 13)], "#ffffff").rect(2, 12, 14, 13, "#4fc3ff")
    p.poly([(4, 2), (8, 1), (6, 5), (3, 5)], "#9fe6ff")
    p.outline()
    p.line([(5, 7), (6, 9)], "#c8ccd4").line([(7, 8), (8, 10)], "#c8ccd4")
    return p.im

def lasting():   # long lasting: an hourglass
    p = Px(16, 16)
    p.rect(3, 1, 12, 2, "#8a5030").rect(3, 13, 12, 14, "#8a5030")
    p.poly([(4, 3), (11, 3), (8, 8), (7, 8)], "#d8f0f8").poly([(7, 8), (8, 8), (11, 12), (4, 12)], "#d8f0f8")
    p.outline()
    p.poly([(5, 4), (10, 4), (8, 7), (7, 7)], "#ffcf3a").rect(5, 11, 10, 12, "#ffcf3a").line([(7, 8), (7, 10)], "#ffcf3a")
    return p.im

def treats():   # pet treats: a bone biscuit
    p = Px(16, 16)
    p.rect(4, 6, 11, 9, "#e0b070")
    for b in ((1, 3, 5, 7), (1, 8, 5, 12), (10, 3, 14, 7), (10, 8, 14, 12)): p.ell(*b, "#e0b070")
    p.outline()
    p.line([(4, 6), (11, 6)], "#f4d8a0").dot(2, 4, "#f4d8a0").dot(11, 4, "#f4d8a0").line([(4, 9), (11, 9)], "#b08040")
    return p.im

def vip():   # VIP card
    p = Px(16, 16)
    p.rect(0, 3, 15, 12, "#3a3440")
    p.outline()
    p.line([(1, 4), (14, 4)], "#ffcf3a").rect(2, 6, 4, 8, "#ffcf3a")
    p.line([(6, 7), (7, 10)], "#ffcf3a").line([(8, 7), (7, 10)], "#ffcf3a").line([(10, 7), (10, 10)], "#ffcf3a").line([(12, 7), (12, 10)], "#ffcf3a").dot(13, 7, "#ffcf3a").dot(13, 8, "#ffcf3a")
    return p.im

def hunter():   # elite hunter: a crown in crosshairs
    p = Px(16, 16)
    p.ell(1, 1, 14, 14, "#e0402f"); clear_ell(p, (3, 3, 12, 12))
    p.poly([(4, 6), (6, 8), (8, 5), (10, 8), (12, 6), (11, 11), (5, 11)], "#ffcf3a")
    p.outline()
    p.line([(8, 0), (8, 2)], "#e0402f").line([(8, 13), (8, 15)], "#e0402f").line([(0, 8), (2, 8)], "#e0402f").line([(13, 8), (15, 8)], "#e0402f")
    p.line([(6, 10), (10, 10)], "#c89a2a")
    return p.im

def reckless():   # reckless: a lit bomb
    p = Px(16, 16)
    p.ell(1, 4, 12, 15, "#3a3440").rect(9, 3, 11, 5, "#5a6070")
    p.outline()
    p.line([(11, 3), (13, 1)], "#8a5030").dot(14, 0, "#ffcf3a").dot(13, 0, "#ff8a3a").dot(15, 1, "#ff8a3a")
    p.dot(4, 7, "#8a93a3").dot(3, 8, "#8a93a3")
    return p.im

ICONS = {"battery": battery, "orbs": orbs, "coupon": coupon, "savings": savings, "slotclub": slotclub, "tipjar": tipjar,
         "garden": garden, "feet": feet, "glass": glass, "greedy": greedy, "combo": combo, "strike": strike,
         "holster": holster, "sharpen": sharpen, "ladle": ladle, "saver": saver, "apron": apron, "recipe": recipe,
         "lunch": lunch, "mitts": mitts, "second": second, "knives": knives, "hands": hands, "chili": chili,
         "portion": portion, "splash": splash, "heavy": heavy, "charge": charge, "warm": warm, "shoes": shoes,
         "lasting": lasting, "treats": treats, "vip": vip, "hunter": hunter, "reckless": reckless}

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
