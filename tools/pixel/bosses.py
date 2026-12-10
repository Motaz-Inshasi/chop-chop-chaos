"""Pixel-art bosses. Big round shapes are drawn as pixel shapes at the real art size (no smoothing: every pixel
is a palette colour), faces, crowns and hats are hand-written text patches on top. Each boss exports
<kind>_idle, <kind>_attack (mouth open), <kind>_p2idle / _p2attack (phase-two colours); Chili Con Carnage adds
fire_a/fire_b (a ring of flames drawn behind him), Le Grand Fromage a separate hat (the wheel rolls, the hat stays up).
Run `python -I tools/pixel/bosses.py [preview.png]` -> godot/assets/pixel/bosses/."""
import math, os, sys
from PIL import Image, ImageDraw, ImageColor

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "godot", "assets", "pixel", "bosses")
O = "#1b1420"

def rgb(c): return ImageColor.getrgb(c) + (255,)

def blob(im, box, base, shade, light, outline=True):
    """A shaded pixel ellipse: shade crescent bottom-right, light spot top-left, 1px outline."""
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = box
    d.ellipse(box, fill=rgb(shade))
    w, h = x1 - x0, y1 - y0
    d.ellipse((x0, y0, x1 - max(2, w // 8), y1 - max(2, h // 8)), fill=rgb(base))
    d.ellipse((x0 + w // 5, y0 + h // 7, x0 + w // 5 + max(2, w // 5), y0 + h // 7 + max(2, h // 6)), fill=rgb(light))
    if outline: d.ellipse(box, outline=rgb(O), width=1)

def poly(im, pts, fill, outline=True):
    d = ImageDraw.Draw(im)
    d.polygon(pts, fill=rgb(fill), outline=rgb(O) if outline else None)

def patch(im, x, y, rows, pal):
    for j, r in enumerate(rows):
        for i, ch in enumerate(r):
            if ch != ".": im.putpixel((x + i, y + j), rgb(pal[ch]))

def ring(im):
    """1px outline around the whole silhouette."""
    px = im.load(); w, h = im.size
    edge = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0 and any(0 <= x + dx < w and 0 <= y + dy < h and px[x + dx, y + dy][3] > 0 and px[x + dx, y + dy][:3] != rgb(O)[:3]
                                        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                edge.append((x, y))
    for p in edge: px[p] = rgb(O)

def swap(im, mapping):
    out = im.copy(); px = out.load()
    m = {rgb(a)[:3]: rgb(b) for a, b in mapping.items()}
    for y in range(out.height):
        for x in range(out.width):
            c = px[x, y]
            if c[3] and c[:3] in m: px[x, y] = m[c[:3]]
    return out

PAL = {"O": O, "W": "#ffffff", "r": "#5a1424", "R": "#ef4b3f", "Y": "#ffd23d", "y": "#c8901e", "U": "#4fb8e8", "B": "#2b1d2e", "P": "#ff8fb8"}

# ---------------------------------------------------------------- King Cabbage
def cabbage(attack):
    im = Image.new("RGBA", (50, 52))
    for box in [(0, 20, 22, 44), (28, 20, 49, 44), (8, 32, 42, 51)]:   # outer leaves
        blob(im, box, "#5aa84a", "#3f8436", "#78c060")
    blob(im, (6, 9 + 4, 44, 45 + 4), "#86cf6a", "#5aa84a", "#b8ec98")   # the head
    d = ImageDraw.Draw(im)
    for a, b in [((25, 24), (14, 44)), ((25, 24), (36, 44)), ((25, 24), (25, 48))]: d.line([a, b], fill=rgb("#5aa84a"))
    ring(im)
    patch(im, 15, 7, ["..O....O....O...", ".OYO..OYO..OYO..", ".OYYOOYYYOOYYO..", ".OYRYYYUYYYRYO..", ".OYYYYYYYYYYYO..",
                      ".OyyyyyyyyyyyO..", "..OOOOOOOOOOO..."], PAL)   # crown
    face = ["OOOO.....OOOO", ".OWWO...OWWO.", ".OWBO...OBWO.", "..OO.....OO..", ".............",
            "....OOOOO....", "...O.....O..."] if not attack else \
           ["OOOO.....OOOO", ".OWWO...OWWO.", ".OWBO...OBWO.", "..OO.....OO..", "....OOOOO....",
            "...OrrrrrO...", "...OrrrrrO...", "....OOOOO...."]
    patch(im, 18, 26, face, PAL)
    return im

# ---------------------------------------------------------------- Sundae Supreme
def sundae(attack):
    im = Image.new("RGBA", (44, 56))
    poly(im, [(8, 40), (35, 40), (30, 52), (13, 52)], "#d8f0ff")   # glass
    poly(im, [(18, 52), (25, 52), (27, 55), (16, 55)], "#bde4f8")
    d = ImageDraw.Draw(im)
    d.line([(11, 43), (14, 50)], fill=rgb("#ffffff"))
    blob(im, (3, 24, 24, 43), "#8a5232", "#6a3a22", "#b07a54")    # chocolate scoop
    blob(im, (19, 24, 40, 43), "#fff1d6", "#e6d2b0", "#ffffff")   # vanilla scoop
    blob(im, (7, 7, 36, 32), "#ffa6c4", "#e07a9c", "#ffd0e0")     # strawberry scoop (the face)
    for (x, y, c) in [(12, 12, "#ffd23d"), (28, 11, "#4fb8e8"), (31, 20, "#8fe06a"), (10, 22, "#ffd23d"), (24, 9, "#ef4b3f"), (9, 33, "#ffd23d"), (33, 35, "#ef4b3f")]:
        d.rectangle((x, y, x + 1, y), fill=rgb(c))
    ring(im)
    patch(im, 18, 0, ["...OO..", "..OGO..", ".OOOO..", "OERRRO.", "ORRRRO.", "ORRRRO.", ".OOOO.."], {**PAL, "G": "#45b54e", "E": "#ffb0a0"})   # cherry
    face = [".OOO.....OOO.", "OWWBO...OBWWO", ".OOO.....OOO.", ".............", "....O...O....", ".....OOO....."] if not attack else \
           [".OOO.....OOO.", "OWWBO...OBWWO", ".OOO.....OOO.", "....OOOOO....", "...OrrrrrO...", "...OrrrrrO...", "....OOOOO...."]
    patch(im, 15, 15, face, PAL)
    return im

# ---------------------------------------------------------------- Chili Con Carnage
def chili(attack):
    im = Image.new("RGBA", (42, 52))
    blob(im, (7, 10, 35, 44), "#e8322a", "#b02020", "#ff7a6a")
    poly(im, [(12, 36), (30, 36), (24, 48), (18, 51), (15, 47)], "#e8322a", outline=False)   # the tip curls down (ring() outlines it)
    d = ImageDraw.Draw(im)
    d.polygon([(13, 39), (29, 39), (23, 47), (18, 50), (16, 47)], fill=rgb("#c8281f"))
    ring(im)
    patch(im, 11, 4, ["........OO.........", ".......OgO.........", "..OOOOOOgOOOOOO....", ".OGGGGGGgGGGGGGO...", "OGGgGGGGGGGGGgGGO..",
                      ".OOGGGOOOOOGGGOO...", "...OOO.....OOO....."], {**PAL, "G": "#45b54e", "g": "#2c7d35"})   # stem cap
    face = ["OOOO.......OOOO", ".OOOO.....OOOO.", "..OWWO...OWWO..", "..OWBO...OBWO..", "...OO.....OO...",
            ".OBBBBB.BBBBBO.", "OBBBBBBBBBBBBBO", ".OO..WWWWW..OO.", ".....OOOOO....."] if not attack else \
           ["OOOO.......OOOO", ".OOOO.....OOOO.", "..OWWO...OWWO..", "..OWBO...OBWO..", "...OO.....OO...",
            ".OBBBBB.BBBBBO.", "OBBBBBBBBBBBBBO", ".OO.OrrrrrO.OO.", "....OWWWWWO....", ".....OOOOO....."]
    patch(im, 13, 17, face, PAL)
    return im

def flames(frame):
    im = Image.new("RGBA", (70, 30))
    d = ImageDraw.Draw(im)
    for i in range(9):
        x = 3 + i * 8 + (2 if (i + frame) % 2 else 0)
        h = 14 + ((i * 7 + frame * 5) % 3) * 5
        d.polygon([(x, 29), (x + 4, 29 - h), (x + 8, 29)], fill=rgb("#ef4b3f"))
        d.polygon([(x + 2, 29), (x + 4, 29 - h * 0.6), (x + 6, 29)], fill=rgb("#ffd23d"))
    return im

# ---------------------------------------------------------------- Le Grand Fromage
def fromage(attack, fake=False):
    im = Image.new("RGBA", (52, 50))
    blob(im, (1, 2, 50, 49), "#ffe07a", "#e8a92a", "#fff3b8")
    d = ImageDraw.Draw(im)
    for box in [(8, 30, 14, 35), (36, 8, 41, 12), (38, 30, 45, 36), (20, 40, 26, 44), (6, 14, 10, 18)]:   # holes
        d.ellipse(box, fill=rgb("#e8a92a")); d.ellipse((box[0], box[1], box[2] - 1, box[3] - 1), fill=rgb("#c88a1a"))
    ring(im)
    face = ["..OOO.......OOOOO..", ".O...O.....O.....O.", "..OWWO.....OOWWBOO.", "..OWBO.....O.OOO.O.", "...OO.......O...O..",
            "............OOOOO..", ".OBBBO...OBBBO.....", "OBO.OBBBBBBO.OBO...", ".O....OBBO....O....", "......OOOO........."] if not attack else \
           ["..OOO.......OOOOO..", ".O...O.....O.....O.", "..OWWO.....OOWWBOO.", "..OWBO.....O.OOO.O.", "...OO.......O...O..",
            "............OOOOO..", ".OBBBO...OBBBO.....", "OBO.OBBBBBBO.OBO...", ".O...OrrrrO...O....", ".....OWWWWO........", "......OOOO........."]
    if fake:   # one of his decoy wheels: the same open-mouthed face, no mustache
        face = face[:6] + ["...................", "......OOOO.........", ".....OrrrrO........"] + face[9:]
    patch(im, 15, 16, face, PAL)
    return im

# ---------------------------------------------------------------- Kraken Maki
def kraken(attack):
    im = Image.new("RGBA", (52, 54))
    for i, x in enumerate((3, 11, 19, 27, 35, 42)):   # six tentacles curling out from under the roll
        y = 35 + (i % 2) * 3
        blob(im, (x, y, x + 8, y + 14), "#e0607a", "#b8405a", "#ff9aac")
    blob(im, (6, 2, 46, 42), "#e0607a", "#b8405a", "#ff9aac")   # the head
    d = ImageDraw.Draw(im)
    d.rectangle((5, 25, 47, 34), fill=rgb("#22302a"))   # a nori band wrapped round it, rice showing at the edges
    d.line([(5, 24), (47, 24)], fill=rgb("#f8f4ea")); d.line([(5, 35), (47, 35)], fill=rgb("#f8f4ea"))
    for x in (12, 26, 39): d.line([(x, 27), (x + 3, 27)], fill=rgb("#3d5a48"))
    ring(im)
    for i, x in enumerate((3, 11, 19, 27, 35, 42)):   # suckers on the tips
        y = 35 + (i % 2) * 3
        im.putpixel((x + 3, y + 10), rgb("#ffd0d8")); im.putpixel((x + 5, y + 8), rgb("#ffd0d8"))
    face = ["OO.........OO", ".OOO.....OOO.", ".OWWO...OWWO.", ".OWBO...OBWO.", "..OO.....OO..", ".............", ".....OOO....."] if not attack else \
           ["OO.........OO", ".OOO.....OOO.", ".OWWO...OWWO.", ".OWBO...OBWO.", "..OO.....OO..", ".....OOO.....", "....OrrrO....", ".....OOO....."]
    patch(im, 20, 9, face, PAL)
    return im

def cabbage_leaf():
    """One of King Cabbage's armour leaves: a broad curled leaf, pointing up, a pale vein down the middle."""
    im = Image.new("RGBA", (18, 22))
    blob(im, (1, 1, 16, 20), "#5aa84a", "#3f8436", "#78c060")
    d = ImageDraw.Draw(im)
    d.line([(9, 4), (9, 18)], fill=rgb("#b8ec98")); d.line([(9, 10), (5, 7)], fill=rgb("#b8ec98")); d.line([(9, 13), (13, 10)], fill=rgb("#b8ec98"))
    ring(im)
    return im

def top_hat():
    im = Image.new("RGBA", (22, 18))
    patch(im, 0, 0, ["....OOOOOOOOOOOO......", "....OBBBBBBBBBBO......", "....OBBBBBBBBBBO......", "....OBbBBBBBBBBO......",
                     "....OBbBBBBBBBBO......", "....OBbBBBBBBBBO......", "....OBbBBBBBBBBO......", "....ORRRRRRRRRRO......",
                     "....ORRRRRRRRRRO......", "OOOOOBBBBBBBBBBOOOOO..", "OBBBBBBBBBBBBBBBBBBO..", ".OOOOOOOOOOOOOOOOOO..."],
          {**PAL, "B": "#2b2236", "b": "#4a3e58", "R": "#b8363a"})
    return im

# ---------------------------------------------------------------- the ten later bosses
def slab(im, box, base, shade, light, r=4):
    """A shaded rounded block: shade crescent right and bottom, a light strip (down the left if tall, along the top if wide)."""
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = box
    d.rounded_rectangle(box, r, fill=rgb(shade))
    d.rounded_rectangle((x0, y0, x1 - 2, y1 - 2), r, fill=rgb(base))
    if y1 - y0 > x1 - x0: d.line([(x0 + 2, y0 + r), (x0 + 2, y1 - r)], fill=rgb(light))
    else: d.line([(x0 + r, y0 + 2), (x1 - r - 2, y0 + 2)], fill=rgb(light))
    d.rounded_rectangle(box, r, outline=rgb(O))

def puff(im, x, y):
    """A rising steam puff (three shrinking soft dots), drawn after ring() so it has no outline."""
    d = ImageDraw.Draw(im)
    for dx, dy, r in ((0, 8, 2), (1, 4, 2), (0, 1, 1)):
        d.ellipse((x + dx - r, y + dy - r, x + dx + r, y + dy + r), fill=(240, 236, 246, 190))

def baguette(attack):
    im = Image.new("RGBA", (46, 56))
    d = ImageDraw.Draw(im)
    poly(im, [(35, 37), (35, 15), (37, 11), (40, 12), (41, 15), (41, 37)], "#dfe6ee")   # the butter-knife sword
    d.line([(40, 15), (40, 36)], fill=rgb("#9aa8b8")); d.line([(36, 16), (36, 34)], fill=rgb("#ffffff"))
    poly(im, [(32, 37), (44, 37), (44, 40), (32, 40)], "#ffd23d")
    poly(im, [(36, 40), (40, 40), (40, 49), (36, 49)], "#8a5232")
    slab(im, (10, 5, 32, 54), "#e3a547", "#b8742a", "#f8d488", r=10)
    for y in (10, 16, 41, 47):   # the slashes scored across the crust
        d.line([(15, y + 3), (27, y)], fill=rgb("#fbe6b0")); d.line([(15, y + 4), (27, y + 1)], fill=rgb("#b8742a"))
    blob(im, (31, 37, 38, 44), "#e3a547", "#b8742a", "#f8d488")   # the hand on the hilt
    ring(im)
    patch(im, 7, 0, ["...........OO.......", "......OOOOOKKOOO....", "....OOKKKKKKKKKKOO..", "...OKKkkKKKKKKKKKKO.",
                     "..OKKKKKKKKKKKKKKKKO", "...OOOOOOOOOOOOOOOO."], {**PAL, "K": "#3a3266", "k": "#5e56a0"})   # beret
    stache = ["OO...........OO", "O.OOOOO.OOOOO.O", ".OMMMMMOMMMMMO."]
    face = ["..OOO.....OOO..", ".OWWWO...OWWWO.", ".OWBWO...OWBWO.", "..OOO.....OOO..", "..............."] + stache + \
           ["..OOOOO.OOOOO..", "......OOO......"] if not attack else \
           ["OOO.........OOO", ".OOOOO...OOOOO.", ".OWBWO...OWBWO.", "..OOO.....OOO..", "..............."] + stache + \
           ["..OOOOOOOOOOO..", "...OrrrrrrrO...", "....OWWWWWO....", ".....OOOOO....."]
    patch(im, 13, 19, face, {**PAL, "M": "#4a2a1a"})
    return im

def taco(attack):
    im = Image.new("RGBA", (50, 50))
    d = ImageDraw.Draw(im)
    for i, x in enumerate(range(2, 42, 6)):   # lettuce frills along the top
        blob(im, (x, 9 + (i % 2) * 3, x + 9, 23), "#6cc04a", "#3f8a36", "#a8e070")
    for x, y in ((8, 10), (20, 8), (31, 11), (39, 13), (14, 14)):   # diced tomato
        d.rectangle((x, y, x + 4, y + 4), fill=rgb("#e83a2a"), outline=rgb(O)); d.line([(x + 3, y + 3), (x + 1, y + 3)], fill=rgb("#b02420"))
        d.point((x + 1, y + 1), fill=rgb("#ff8a70"))
    poly(im, [(1, 21), (0, 12), (7, 20)], "#f2c14e"); poly(im, [(48, 21), (49, 12), (42, 20)], "#f2c14e")   # the shell's tips curl up
    d.chord((1, -10, 48, 49), 0, 180, fill=rgb("#d0952e"))   # the hard shell
    d.chord((1, -10, 46, 48), 0, 180, fill=rgb("#f2c14e"))
    d.arc((5, -6, 44, 45), 105, 160, fill=rgb("#ffe08a"), width=2)
    for x, y in ((10, 32), (37, 30), (16, 43), (31, 44), (41, 37), (24, 46)): d.rectangle((x, y, x + 1, y), fill=rgb("#d8a23a"))
    d.chord((1, -10, 48, 49), 0, 180, outline=rgb(O))
    for x in (7, 13, 26, 34, 41):   # cheese shreds hanging over the rim
        d.line([(x, 17), (x + 1, 21 + x % 3)], fill=rgb("#ffb428"), width=2)
    px = im.load()
    for y in range(23, 27):   # a red bandana tied round the shell
        for x in range(50):
            if px[x, y][3]: px[x, y] = rgb(O) if y in (23, 26) else rgb("#fff4e4") if (x + y) % 5 == 0 else rgb("#d83a3a")
    poly(im, [(4, 24), (0, 19), (2, 18), (6, 23)], "#d83a3a"); poly(im, [(4, 25), (0, 30), (2, 31), (6, 26)], "#d83a3a")
    ring(im)
    eyes = ["..OOO.....OOO..", ".OWWWO...OWWWO.", ".OWBWO...OWBWO.", "..OOO.....OOO..", "..............."] if not attack else \
           ["OOO.........OOO", ".OOOOO...OOOOO.", ".OWBWO...OWBWO.", "..OOO.....OOO..", "..............."]
    grin = ["O.............O", ".OOOOOOOOOOOOO.", ".OWWWWWWWWWWWO.", "..OWWWWWWWWWO..", "...OOOOOOOOO..."] if not attack else \
           ["O.............O", ".OOOOOOOOOOOOO.", ".OWWWWWWWWWWWO.", ".OrrrrrrrrrrrO.", ".OrrrRRRRRrrrO.", "..OWWWWWWWWWO..", "...OOOOOOOOO..."]
    patch(im, 17, 28, eyes + grin, PAL)
    return im

def pineapple(attack):
    im = Image.new("RGBA", (46, 56))
    for i, (tx, ty) in enumerate([(1, 13), (45, 13), (4, 5), (42, 5), (10, 0), (36, 0), (17, 0), (29, 0), (23, 0)]):   # the leafy crown, outer leaves first
        cx = 23 + (tx - 23) // 3
        poly(im, [(cx - 5, 25), (tx, ty), (cx + 5, 25)], "#2f7d3a" if i % 2 else "#4fae4a")
    base, shade, light = "#f2b833", "#c8861e", "#ffe27a"
    blob(im, (8, 19, 38, 55), base, shade, light)
    px = im.load()
    for y in range(20, 55):   # cross-hatched spiky skin, a spike in each diamond, the face left clear
        for x in range(9, 38):
            if px[x, y][:3] in (rgb(base)[:3], rgb(light)[:3]) and not (16 <= x <= 30 and 26 <= y <= 39):
                if (x + y) % 8 == 0 or (x - y) % 8 == 0: px[x, y] = rgb("#c47c1c")
                elif (x + y) % 8 == 4 and (x - y) % 8 == 4: px[x, y] = rgb("#8a5a14")
    ring(im)
    patch(im, 18, 15, [".O...O...O.", "OYO.OYO.OYO", "OYYOYRYOYYO", "OYYYYYYYYYO", "OyyyyyyyyyO", ".OOOOOOOOO."], PAL)   # gold crown
    face = ["OOOO.....OOOO", ".OWWO...OWWO.", ".OWBO...OBWO.", "..OO.....OO..", ".............", "...O.....O...", "....OOOOO...."] if not attack else \
           ["OOO.......OOO", ".OOOO...OOOO.", ".OWBO...OBWO.", "..OO.....OO..", "....OOOOO....", "...OrrrrrO...", "...OWWWWWO...", "....OOOOO...."]
    patch(im, 17, 28, face, PAL)
    return im

def goliath(attack):
    im = Image.new("RGBA", (50, 56))
    d = ImageDraw.Draw(im)
    G = ("#ff6464", "#d83a4a", "#ffb0b0")
    for box in [(7, 1, 18, 12), (32, 1, 43, 12), (8, 43, 22, 55), (28, 43, 42, 55), (1, 25, 13, 41), (37, 25, 49, 41)]:   # ears, feet, arms
        blob(im, box, *G)
    d.ellipse((10, 4, 15, 9), fill=rgb("#d83a4a")); d.ellipse((35, 4, 40, 9), fill=rgb("#d83a4a"))
    blob(im, (6, 20, 44, 52), *G)
    blob(im, (14, 31, 36, 49), "#ff8c8c", "#f07070", "#ffc8c8", outline=False)   # the see-through belly
    d.ellipse((27, 41, 29, 43), outline=rgb("#ffc8c8")); d.ellipse((19, 43, 20, 44), outline=rgb("#ffc8c8"))
    blob(im, (9, 3, 41, 31), *G)
    blob(im, (18, 17, 32, 29), "#ff8c8c", "#f07070", "#ffc8c8", outline=False)   # muzzle
    ring(im)
    for line in ([(13, 10), (16, 7)], [(9, 28), (9, 34)], [(4, 29), (4, 32)], [(11, 46), (12, 45)]):   # glossy highlights
        d.line(line, fill=rgb("#fff0f0"))
    patch(im, 23, 18, ["OOOOO", ".OBO.", "..O.."], PAL)   # nose
    eyes = ["..OO.....OO..", ".OWBO...OBWO.", ".OBBO...OBBO.", "..OO.....OO.."] if not attack else \
           ["OO.........OO", ".OOO.....OOO.", ".OWBO...OBWO.", "..OO.....OO.."]
    patch(im, 19, 10, eyes, PAL)
    patch(im, 22, 22, ["O..O..O", ".OO.OO."] if not attack else [".OOOOO.", "OrrrrrO", "OrrRrrO", ".OOOOO."], PAL)
    return im

def pepperoni(attack):
    im = Image.new("RGBA", (52, 56))
    d = ImageDraw.Draw(im)
    blob(im, (2, 8, 49, 55), "#e0a050", "#b87430", "#f8cc88")   # crust
    d.ellipse((6, 12, 45, 51), fill=rgb("#d8402a"))   # sauce
    blob(im, (7, 13, 44, 50), "#ffd45a", "#f0b030", "#fff0a0", outline=False)   # cheese
    for x, l in ((14, 3), (24, 4), (36, 2)):   # cheese dripping over the crust
        d.line([(x, 49), (x, 50 + l)], fill=rgb("#ffd45a"), width=2); d.point((x, 51 + l), fill=rgb("#f0b030"))
    for cx, cy in ((13, 21), (38, 20), (11, 35), (41, 36), (19, 45), (33, 45)):   # pepperoni slices
        d.ellipse((cx - 3, cy - 3, cx + 3, cy + 3), fill=rgb("#c8302a"), outline=rgb("#8a1a1a"))
        d.point((cx - 1, cy - 1), fill=rgb("#f07060")); d.point((cx + 1, cy + 1), fill=rgb("#8a1a1a"))
    ring(im)
    hat = [r.center(28, ".") for r in ("O" * 14, "O" + "G" * 6 + "g" + "G" * 5 + "O", "O" + "G" * 6 + "g" + "G" * 5 + "O", "O" + "G" * 16 + "O",
                                        "O" + "G" * 16 + "O", "O" + "b" * 16 + "O", "OOOOO" + "G" * 18 + "OOOOO", "O" + "G" * 26 + "O", "." + "O" * 26 + ".")]
    patch(im, 12, 0, hat, {**PAL, "G": "#4a4658", "g": "#2e2a38", "b": "#1b1420"})   # fedora
    face = ["OOOOOO.....OOOOOO", ".OOOOOO...OOOOOO.", ".OWWWBO...OWWWBO.", "..OOOO.....OOOO..", ".................", ".................",
            "...........OO....", "....OOOOOOOO....."] if not attack else \
           ["OOOO.........OOOO", ".OOOOOO...OOOOOO.", ".OWWBWO...OWBWWO.", "..OOOO.....OOOO..", ".................",
            "....OOOOOOOOO....", "...OrrrrrrrrrO...", "...OWWWWWWWWWO...", "....OOOOOOOOO...."]
    patch(im, 17, 21, face, PAL)
    d.line([(31, 28), (37, 25)], fill=rgb(O)); d.line([(31, 27), (37, 24)], fill=rgb("#f0d8a0"))   # toothpick
    return im

def masala(attack):
    im = Image.new("RGBA", (50, 56))
    d = ImageDraw.Draw(im)
    blob(im, (3, 22, 46, 55), "#c8643a", "#9a4628", "#e8905a")   # the clay pot
    for x in range(9, 40, 4): d.line([(x, 48), (x + 2, 46), (x + 4, 48)], fill=rgb("#f0c060"))   # painted band
    d.ellipse((6, 15, 43, 26), fill=rgb("#f0902a"), outline=rgb(O))   # the curry
    for x, y in ((9, 18), (38, 19), (33, 16)): d.ellipse((x, y, x + 2, y + 2), fill=rgb("#ffc060"))
    d.rounded_rectangle((4, 21, 45, 26), 2, fill=rgb("#a85030"), outline=rgb(O)); d.line([(6, 22), (43, 22)], fill=rgb("#d87a4a"))
    for x, l in ((9, 5), (17, 3), (31, 4), (39, 6)):   # curry spilling over the rim
        d.line([(x, 25), (x, 26 + l)], fill=rgb("#f0902a"), width=2); d.ellipse((x - 1, 25 + l, x + 2, 28 + l), fill=rgb("#f0902a"))
    blob(im, (11, 3, 38, 22), "#c83a7a", "#922858", "#ff7ab0")   # turban
    d.arc((10, 9, 39, 31), 200, 340, fill=rgb("#922858")); d.arc((10, 13, 39, 35), 210, 330, fill=rgb("#922858"))
    d.line([(12, 19), (37, 19)], fill=rgb("#ffd23d"))
    ring(im)
    patch(im, 22, 0, ["....OO", "...OWO", "..OWO.", "..OWO.", "...O..", ".......", ".......", "..O..", ".OYO.", "OYRYO", ".OYO.", "..O.."], PAL)   # plume and jewel
    for x, y in ((6, 6), (43, 4)): puff(im, x, y)
    face = [".OOOO.....OOOO.", ".OWWWO...OWWWO.", ".OWBWO...OWBWO.", "..OOO.....OOO..", "...............",
            "....O.....O....", ".....OOOOO....."] if not attack else \
           ["OOO.........OOO", ".OOOOO...OOOOO.", ".OWBWO...OWBWO.", "..OOO.....OOO..", "...............",
            "...OOOOOOOOO...", "..OWWWWWWWWWO..", "..OrrrrrrrrrO..", "...OOOOOOOOO..."]
    patch(im, 17, 30, face, PAL)
    return im

def ronin(attack):
    im = Image.new("RGBA", (52, 54))
    d = ImageDraw.Draw(im)
    for a, b, t in (((5, 1), (40, 34), (8, 4)), ((46, 1), (11, 34), (43, 4))):   # chopsticks crossed behind like swords
        d.line([a, b], fill=rgb("#c8884a"), width=3); d.line([a, t], fill=rgb("#b8363a"), width=3)
    poly(im, [(30, 26), (31, 6), (40, 8), (38, 26)], "#22302a")   # nori
    d.line([(33, 10), (37, 11)], fill=rgb("#3d5a48")); d.line([(33, 16), (37, 17)], fill=rgb("#3d5a48"))
    d.ellipse((3, 19, 48, 33), fill=rgb("#e0a060"), outline=rgb(O))   # broth
    blob(im, (9, 13, 33, 29), "#f8e08a", "#e0c060", "#fff4c0")   # the noodle heap, wavy strands across it
    px = im.load()
    for y in range(14, 29):
        for x in range(10, 33):
            if px[x, y][:3] in (rgb("#f8e08a")[:3], rgb("#fff4c0")[:3]) and (y + round(1.2 * math.sin(x / 1.6))) % 3 == 0: px[x, y] = rgb("#e0c060")
    for y in (24, 27): d.line([(6, y), (8, y - 1), (10, y + 1), (12, y)], fill=rgb("#f8e08a"))
    d.ellipse((34, 19, 45, 28), fill=rgb("#fffaf0"), outline=rgb(O)); d.ellipse((37, 21, 42, 26), fill=rgb("#ffa020"))   # egg half
    d.point((38, 22), fill=rgb("#ffd890"))
    d.chord((2, 5, 49, 53), 0, 180, fill=rgb("#26305e"))   # the bowl
    d.chord((2, 5, 47, 51), 0, 180, fill=rgb("#3a4a8a"))
    d.arc((5, 8, 45, 49), 110, 165, fill=rgb("#6a7ac0"), width=2)
    d.chord((2, 5, 49, 53), 0, 180, outline=rgb(O))
    for x in range(12, 40, 4): d.line([(x, 48), (x + 2, 46), (x + 4, 48)], fill=rgb("#f8f4ea"))
    d.rectangle((3, 31, 48, 34), fill=rgb("#d83a3a")); d.line([(3, 30), (48, 30)], fill=rgb(O)); d.line([(3, 35), (48, 35)], fill=rgb(O))   # headband
    d.line([(4, 32), (46, 32)], fill=rgb("#ff7a6a"))
    poly(im, [(47, 31), (51, 27), (51, 30), (48, 33)], "#d83a3a"); poly(im, [(47, 33), (51, 37), (49, 39), (46, 34)], "#d83a3a")
    ring(im)
    face = ["..OOO.....OOO..", ".OWWWO...OWWWO.", ".OWBBO...OBBWO.", "..OOO.....OOO..", "...............", ".....OOOOO....."] if not attack else \
           ["OOO.........OOO", ".OOOOO...OOOOO.", "..OWBO...OBWO..", "...OO.....OO...", ".....OOOOO.....", "....OrrrrrO....", "....OWWWWWO....", ".....OOOOO....."]
    patch(im, 18, 37, face, PAL)
    return im

def steamer(attack):
    im = Image.new("RGBA", (48, 56))
    d = ImageDraw.Draw(im)
    B = ("#d8b070", "#a8803e", "#f0d498")
    blob(im, (13, 4, 35, 25), "#fff4e4", "#e6d2b8", "#fffdf6")   # the bun inside the top basket
    for box in ((5, 42, 42, 55), (3, 27, 44, 43), (6, 16, 41, 28)):   # three baskets, bottom first
        slab(im, box, *B, r=3)
        x0, y0, x1, y1 = box
        d.line([(x0 + 1, y0 + 2), (x1 - 3, y0 + 2)], fill=rgb("#a07430")); d.line([(x0 + 1, y1 - 3), (x1 - 3, y1 - 3)], fill=rgb("#a07430"))
        for x in range(x0 + 4, x1 - 3, 4):
            if y0 != 27 or not 14 <= x <= 33: d.line([(x, y0 + 3), (x, y1 - 4)], fill=rgb("#c89e5a"))
    a, (px0, py0), rx, ry = math.radians(-20), (4, 18), 15, 8   # the lid, tipped up by the bun
    pts = []
    for i in range(17):
        t = math.pi * i / 16
        dx, dy = rx + rx * math.cos(t), -ry * math.sin(t)
        pts.append((px0 + dx * math.cos(a) - dy * math.sin(a), py0 + dx * math.sin(a) + dy * math.cos(a)))
    poly(im, pts, "#d8b070")
    d.line([pts[2], pts[14]], fill=rgb("#a07430")); d.line([pts[4], pts[12]], fill=rgb("#a07430"))
    kx, ky = pts[8]; d.ellipse((kx - 2, ky - 2, kx + 2, ky + 2), fill=rgb("#a07430"), outline=rgb(O))
    ring(im)
    patch(im, 27, 11, ["O.O", "..."], PAL)   # the bun peeking out
    for x, y in ((3, 4), (44, 12), (2, 31)): puff(im, x, y)
    face = ["..OOO.....OOO..", ".OWWWO...OWWWO.", ".OWBWO...OWBWO.", "..OOO.....OOO..", "...............", "....O.....O....", ".....OOOOO....."] if not attack else \
           ["OOO.........OOO", ".OOOOO...OOOOO.", ".OWBWO...OWBWO.", "..OOO.....OOO..", ".....OOOOO.....", "....OrrrrrO....", "....OWWWWWO....", ".....OOOOO....."]
    patch(im, 16, 31, face, PAL)
    return im

def cake(attack):
    im = Image.new("RGBA", (48, 56))
    d = ImageDraw.Draw(im)
    for box in ((2, 40, 45, 55), (7, 26, 40, 41), (13, 14, 34, 27)):   # three tiers, bottom first
        slab(im, box, "#fff4ea", "#e2d2c6", "#fffdf8", r=3)
        x0, y0, x1, y1 = box
        d.rectangle((x0 + 1, y0 + 1, x1 - 1, y0 + 2), fill=rgb("#ff9ac4"))   # pink frosting draped over the edge
        for x in range(x0 + 1, x1 - 2, 4):
            d.ellipse((x, y0 + 1, x + 3, y0 + 4), fill=rgb("#ff9ac4")); d.point((x + 1, y0 + 4), fill=rgb("#e06a9a"))
        for x in range(x0 + 3, x1 - 2, 3): d.point((x, y1 - 2), fill=rgb("#ff9ac4"))   # bead trim
    for line in ([(10, 44), (13, 48), (11, 52)], [(37, 45), (34, 49), (35, 52)], [(28, 19), (30, 23)], [(10, 32), (12, 36)], [(37, 31), (35, 35)]):
        d.line(line, fill=rgb("#fff4eb"))   # cracks: the base colour plus one, so they only show once phase two darkens them
    ring(im)
    patch(im, 20, 1, [".OO.OO.", "OPPOPPO", "OPWPPPO", ".OPPPO.", "..OPO..", "...O...", "..OYO..", "..OYO..", "..OYO..", "..OYO..", "..OYO..", "..OyO.."], PAL)   # topper
    face = ["..OOO.....OOO..", ".OWWWO...OWWWO.", ".OWBWO...OWBWO.", "..OOO.....OOO..", "....O.....O....", ".....OOOOO....."] if not attack else \
           ["OOO.........OOO", ".OOOOO...OOOOO.", ".OWBWO...OWBWO.", "..OOO.....OOO..", ".....OOOOO.....", "....OrrrrrO....", ".....OOOOO....."]
    patch(im, 16, 31, face, PAL)
    return im

def frank(attack):
    im = Image.new("RGBA", (46, 56))
    d = ImageDraw.Draw(im)
    for box in ((2, 6, 14, 18), (31, 6, 43, 18), (6, 1, 19, 12), (26, 1, 39, 12), (15, 0, 30, 9)):   # wild scientist hair
        blob(im, box, "#f4f4f8", "#c8ccd8", "#ffffff")
    slab(im, (13, 4, 33, 53), "#c8503a", "#983428", "#e8806a", r=9)   # the sausage
    for t in ([(14, 9), (16, 3), (19, 8)], [(18, 8), (21, 1), (24, 8)], [(23, 8), (26, 2), (28, 8)], [(27, 9), (30, 4), (32, 10)]):
        poly(im, t, "#f4f4f8")
    for box in ((9, 19, 13, 22), (33, 19, 37, 22)):   # neck bolts
        poly(im, [(box[0], box[1]), (box[2], box[1]), (box[2], box[3]), (box[0], box[3])], "#a8b0c0")
    slab(im, (2, 24, 16, 55), "#e8b462", "#c08840", "#f8d898", r=6); slab(im, (30, 24, 44, 55), "#e8b462", "#c08840", "#f8d898", r=6)   # the bun
    for y in range(34, 46):   # a wavy line of mustard
        x = 23 + round(2 * math.sin((y - 34) / 1.4)); d.rectangle((x - 1, y, x, y), fill=rgb("#ffd23d"))
    poly(im, [(1, 47), (45, 47), (45, 55), (1, 55)], "#f4f4f8")   # lab coat, its collar folded over the bun
    poly(im, [(13, 44), (22, 46), (21, 52)], "#f4f4f8"); poly(im, [(33, 44), (24, 46), (25, 52)], "#f4f4f8")
    d.line([(6, 49), (6, 55)], fill=rgb("#c8ccd8")); d.line([(40, 49), (40, 55)], fill=rgb("#c8ccd8"))
    ring(im)
    brows = ["..HHHH.......HHHH..."] if not attack else ["HHH.............HHH", "..HHHH.......HHHH.."]
    goggles = ["....OOOO.....OOOO....", "...OAAAAO...OAAAAO...", "OOOAWLLLAOOOAWLLLAOOO", "...ALBBLA...ALBBLA...",
               "...ALBBLA...ALBBLA...", "...OAAAAO...OAAAAO...", "....OOOO.....OOOO...."]
    pal = {**PAL, "H": "#f4f4f8", "A": "#d8a040", "L": "#9ae0f0"}
    patch(im, 13, 11, goggles, pal)
    patch(im, 13, 11 - len(brows), brows, pal)
    patch(im, 18, 25, ["O.........O", ".OOOOOOOOO.", ".OWWWWWWWO.", "..OOOOOOO.."] if not attack else
          ["O.........O", ".OOOOOOOOO.", ".OWWWWWWWO.", ".OrrrrrrrO.", ".OrrRRRrrO.", "..OWWWWWO..", "...OOOOO..."], PAL)
    return im

BOSSES = {"cabbage": (cabbage, {"#86cf6a": "#a4e27a", "#b8ec98": "#d4f8b8"}),
          "sundae": (sundae, {"#ffa6c4": "#ff6f9a", "#e07a9c": "#d04870", "#ffd0e0": "#ffa0bc"}),
          "chili": (chili, {"#e8322a": "#ff3b2a", "#c8281f": "#e83020"}),
          "kraken": (kraken, {"#e0607a": "#ff3b5a", "#b8405a": "#c82040", "#ff9aac": "#ff7a90"}),
          "fromage": (fromage, {"#ffe07a": "#ffd65a", "#e8a92a": "#e08a1a", "#c88a1a": "#b86a10"}),
          "baguette": (baguette, {"#e3a547": "#a85a24", "#b8742a": "#6e3416", "#f8d488": "#e86a3a", "#fbe6b0": "#ff8a3a"}),
          "taco": (taco, {"#f2c14e": "#f08a3a", "#d0952e": "#c05a20", "#ffe08a": "#ffb060", "#e83a2a": "#ff2a1a", "#b02420": "#c81a10"}),
          "pineapple": (pineapple, {"#f2b833": "#f07a30", "#c8861e": "#c04a20", "#ffe27a": "#ffb060", "#c47c1c": "#a83a18", "#8a5a14": "#7a2a10"}),
          "goliath": (goliath, {"#ff6464": "#a85ad8", "#d83a4a": "#6a2a9a", "#ffb0b0": "#d8a8f8", "#ff8c8c": "#c080f0", "#f07070": "#9a4ac8", "#ffc8c8": "#e8c8ff"}),
          "pepperoni": (pepperoni, {"#e0a050": "#8a4a20", "#b87430": "#5a2e14", "#f8cc88": "#b8703a", "#d8402a": "#ff2a1a", "#c8302a": "#ff3020"}),
          "masala": (masala, {"#f0902a": "#c82a1a", "#ffc060": "#ff6a3a", "#c8643a": "#9a3a24", "#9a4628": "#6a2418", "#e8905a": "#c85a3a"}),
          "ronin": (ronin, {"#e0a060": "#e0402a", "#f8e08a": "#ffc070", "#e0c060": "#e09040"}),
          "steamer": (steamer, {"#d8b070": "#8a5a30", "#a8803e": "#5a3a20", "#f0d498": "#c08040", "#a07430": "#ff5a2a", "#c89e5a": "#6a4424"}),
          "cake": (cake, {"#fff4ea": "#8a5232", "#e2d2c6": "#6a3a22", "#fffdf8": "#b07a54", "#fff4eb": "#2a140a", "#ff9ac4": "#4a2414", "#e06a9a": "#2a140a"}),
          "frank": (frank, {"#c8503a": "#7ac83a", "#983428": "#4a8a2a", "#e8806a": "#b0f070", "#9ae0f0": "#a0ff60"})}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    shown = []
    for kind, (fn, p2) in BOSSES.items():
        for att in (False, True):
            im = fn(att)
            name = "attack" if att else "idle"
            im.save(os.path.join(OUT, "%s_%s.png" % (kind, name)))
            swap(im, p2).save(os.path.join(OUT, "%s_p2%s.png" % (kind, name)))
            shown += [im, swap(im, p2)]
    for f in (0, 1):
        im = flames(f); im.save(os.path.join(OUT, "chili_fire_%s.png" % "ab"[f])); shown.append(im)
    h = top_hat(); h.save(os.path.join(OUT, "fromage_hat.png")); shown.append(h)
    fk = fromage(True, True); fk.save(os.path.join(OUT, "fromage_fake.png")); shown.append(fk)
    fk2 = swap(fk, BOSSES["fromage"][1]); fk2.save(os.path.join(OUT, "fromage_p2fake.png")); shown.append(fk2)
    lf = cabbage_leaf(); lf.save(os.path.join(OUT, "cabbage_leaf.png")); shown.append(lf)
    if len(sys.argv) > 1:
        S = 5
        W = sum(t.width * S + 12 for t in shown) + 12; H = max(t.height for t in shown) * S + 24
        sheet = Image.new("RGBA", (W, H), (217, 207, 192, 255)); x = 12
        for t in shown:
            sheet.alpha_composite(t.resize((t.width * S, t.height * S), Image.NEAREST), (x, H - 12 - t.height * S)); x += t.width * S + 12
        sheet.save(sys.argv[1])
    print("exported", len(shown))
