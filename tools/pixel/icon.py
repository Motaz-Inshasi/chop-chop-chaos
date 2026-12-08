"""The game icon, in the game's own pixel art: Gusto blasting ketchup at a carrot on a sunburst.
icon.png (512, every art pixel 12 px) and icon_fg.png (Android adaptive foreground: the same art smaller,
inside the launcher's safe circle). Usage: python tools/pixel/icon.py godot/assets/pixel godot"""
import math, sys, json
from PIL import Image, ImageDraw

A, OUT = sys.argv[1], sys.argv[2]
def img(p): return Image.open(f"{A}/{p}").convert("RGBA")

def sunburst(n):
    bg = Image.new("RGBA", (n, n))
    px = bg.load()
    c = (n - 1) / 2
    for y in range(n):
        for x in range(n):
            dx, dy = x - c, y - c * 0.9
            d = math.hypot(dx, dy) / (n * 0.72)
            ray = int((math.atan2(dy, dx) + math.pi) / (2 * math.pi) * 16) % 2
            inner = (255, 176, 64); outer = (150, 30, 60)
            t = min(1.0, d)
            col = [int(inner[i] * (1 - t) + outer[i] * t) for i in range(3)]
            if ray: col = [int(v * 0.86) for v in col]
            px[x, y] = (*col, 255)
    return bg

def paste(dst, im, x, y, flip=False):
    if flip: im = im.transpose(Image.FLIP_LEFT_RIGHT)
    dst.alpha_composite(im, (int(x), int(y)))

def scene(n, ox, oy):
    """The characters on a transparent n x n canvas; (ox, oy) is the chef's feet."""
    s = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    rig = json.load(open(f"{A}/chefs/gusto/rig.json"))["layout"]
    leg, body, head, arm = (img(f"chefs/gusto/{k}.png") for k in ("leg", "body", "head", "arm"))
    gun, carrot = img("sprites/weapon_ketchup.png"), img("veggies/carrot_idle.png")
    d = ImageDraw.Draw(s)
    d.ellipse([ox - 10, oy - 2, ox + 10, oy + 1], fill=(40, 10, 30, 110))
    red, dark = (239, 75, 63, 255), (184, 48, 42, 255)
    def blob(x, y, r):   # a ketchup splat, like the old icon's red dots
        d.ellipse([x - r, y - r, x + r, y + r], fill=dark); d.ellipse([x - r, y - r, x + r - 1, y + r - 1], fill=red)
    for x, y, r in [(ox - 8, oy - 25, 2), (ox + 13, oy - 27, 1.5), (ox + 21, oy - 20, 1), (ox + 36, oy - 22, 1.5)]: blob(x, y, r)
    # a carrot, scared stiff of the chef
    d.ellipse([ox + 24, oy - 2, ox + 36, oy + 1], fill=(40, 10, 30, 110))
    paste(s, scared(carrot), ox + 24, oy - 19)
    paste(s, leg, ox + rig["leg_back"][0], oy + rig["leg_back"][1])
    paste(s, arm, ox + rig["arm_back"][0], oy + rig["arm_back"][1])
    paste(s, body, ox + rig["body"][0], oy + rig["body"][1])
    paste(s, leg, ox + rig["leg_front"][0], oy + rig["leg_front"][1])
    paste(s, head, ox + rig["head"][0], oy + rig["head"][1])
    paste(s, bottle(), ox + 1, oy - 13)   # a big ketchup bottle (the game's Ketchup Blaster is too small and dark at icon size)
    paste(s, arm, ox + rig["arm_front"][0], oy + rig["arm_front"][1])
    return s

BOTTLE = [
    ".OOOOOOOOOOOO.....",
    "OhhhhhhhhhhhhO....",
    "OrrrrrrrrYYYrOWO..",
    "OrrrrrrrrYrYrOWWWO",
    "OrrrrrrrrYYYrOWWWO",
    "OrrrrrrrrYYYrOWO..",
    "OssssssssssssO....",
    ".OOOOOOOOOOOO.....",
]
PAL = {"O": (27, 20, 32), "h": (255, 122, 106), "r": (232, 57, 47), "s": (137, 42, 46), "Y": (255, 210, 61), "W": (248, 243, 252)}

def bottle():
    b = Image.new("RGBA", (len(BOTTLE[0]), len(BOTTLE)))
    for y, row in enumerate(BOTTLE):
        for x, ch in enumerate(row):
            if ch in PAL: b.putpixel((x, y), (*PAL[ch], 255))
    return b

def scared(c):
    """The carrot, wide-eyed at the chef: pupils on him, brows raised, mouth open, a bead of sweat."""
    c = c.copy()
    D, W, M, S = (27, 20, 32, 255), (255, 255, 255, 255), (120, 30, 40, 255), (150, 215, 255, 255)
    for x in (3, 4, 7, 8):
        for y in (5, 6, 7): c.putpixel((x, y), W)   # tall, wide-open eyes
    c.putpixel((3, 7), D); c.putpixel((7, 7), D)          # pupils, looking at the chef
    c.putpixel((2, 4), D); c.putpixel((9, 4), D)          # brows raised high
    for x in (6, 7, 8): c.putpixel((x, 9), D); c.putpixel((x, 11), D)
    c.putpixel((6, 10), D); c.putpixel((7, 10), M); c.putpixel((8, 10), D)   # an open "O" mouth
    c.putpixel((11, 4), S); c.putpixel((11, 5), S); c.putpixel((12, 5), S)  # sweat
    return c

def outline(im, col=(30, 14, 30, 255)):
    """A 1 px dark rim round the characters so they read on the bright rays."""
    o = Image.new("RGBA", im.size, (0, 0, 0, 0))
    a = im.split()[3]
    for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
        sh = Image.new("RGBA", im.size, col); m = Image.new("L", im.size, 0); m.paste(a, (dx, dy))
        o.paste(sh, (0, 0), m)
    o.alpha_composite(im)
    return o

def build(n, scale, ox, oy, size=512):
    art = sunburst(n)
    art.alpha_composite(outline(scene(n, ox, oy)))
    big = art.resize((n * scale, n * scale), Image.NEAREST)
    out = Image.new("RGBA", (size, size))
    off = (size - n * scale) // 2
    out.paste(sunburst(n).resize((size, size), Image.NEAREST), (0, 0))   # edge fill when n*scale < size
    out.paste(big, (off, off))
    return out

build(50, 10, 12, 43).save(f"{OUT}/icon.png")
build(73, 7, 24, 55).save(f"{OUT}/icon_fg.png")
