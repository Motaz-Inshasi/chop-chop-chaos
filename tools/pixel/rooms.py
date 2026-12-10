"""Pixel-art room tiles and props. Every image here replaces the baked sprite of the same key (same size and
anchor at 1 art pixel per 2 game units), so Art.draw picks it up wherever the game draws that key.
Tiles are built from per-kitchen palettes with small hand-written patches (signs, jars, ovens, candles, pots).
Run `python -I tools/pixel/rooms.py [preview.png]` -> godot/assets/pixel/sprites/<key>.png."""
import json, math, os, random, sys, zlib
from PIL import Image, ImageColor

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "godot", "assets", "pixel", "sprites")
MAN = json.load(open(os.path.join(ROOT, "godot", "assets", "sprites", "manifest.json")))
O = "#1b1420"

def c(h): return ImageColor.getrgb(h) + (255,)

class Px:
    def __init__(self, w, h): self.im = Image.new("RGBA", (w, h)); self.w, self.h = w, h
    def put(self, x, y, col):
        if 0 <= x < self.w and 0 <= y < self.h: self.im.putpixel((x, y), c(col) if isinstance(col, str) else col)
    def rect(self, x0, y0, x1, y1, col):   # inclusive
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1): self.put(x, y, col)
    def box(self, x0, y0, x1, y1, fill, edge=O):
        self.rect(x0, y0, x1, y1, edge); self.rect(x0 + 1, y0 + 1, x1 - 1, y1 - 1, fill)
    def hline(self, x0, x1, y, col): self.rect(x0, y, x1, y, col)
    def vline(self, x, y0, y1, col): self.rect(x, y0, x, y1, col)
    def patch(self, x, y, rows, pal):
        for j, r in enumerate(rows):
            for i, ch in enumerate(r):
                if ch != ".": self.put(x + i, y + j, pal[ch])
    def speck(self, n, col, seed, x0=1, y0=1, x1=None, y1=None):
        g = random.Random(seed)
        for _ in range(n): self.put(g.randint(x0, (x1 or self.w - 2)), g.randint(y0, (y1 or self.h - 2)), col)

FONT = {"E": ["###", "#..", "##.", "#..", "###"], "A": [".#.", "#.#", "###", "#.#", "#.#"], "T": ["###", ".#.", ".#.", ".#.", ".#."],
        "C": ["###", "#..", "#..", "#..", "###"], "O": ["###", "#.#", "#.#", "#.#", "###"]}
def word(p, x, y, text, col):
    for ch in text:
        for j, r in enumerate(FONT[ch]):
            for i, b in enumerate(r):
                if b == "#": p.put(x + i, y + j, col)
        x += 4

# kitchen palettes: floor A/B (base, shade, light, mark), wall (top, face, dark, trim)
TH = {
    "diner": {"fa": ("#f6ead2", "#e2d2b4", "#fff8ea", "#d8c49c"), "fb": ("#a8dcc8", "#8cc4b0", "#c4ece0", "#7ab09c"),
              "wall": ("#d84848", "#c83c3c", "#8a2430", "#ffffff"), "ctop": "#f4f0f6", "cfront": "#b8b4c8", "cdark": "#8c88a0"},
    "pantry": {"fa": ("#dff0fa", "#c4e0f0", "#f4fbff", "#9ccbe4"), "fb": ("#cfe7f6", "#b6d6ec", "#e8f6ff", "#90c0dc"),
               "wall": ("#5878a8", "#4a6896", "#2e4468", "#c8a070"), "ctop": "#eef8ff", "cfront": "#9cc4e4", "cdark": "#6e98c0"},
    "grill": {"fa": ("#4a3a38", "#3c2e2c", "#5a4846", "#2e2422"), "fb": ("#423432", "#352927", "#524240", "#2a201e"),
              "wall": ("#6a2a1c", "#5a2418", "#3a160e", "#8a4a2a"), "ctop": "#6a6470", "cfront": "#3e3a44", "cdark": "#2a2630"},
    "sushi": {"fa": ("#8a5c3a", "#744c30", "#a06c46", "#5e3c24"), "fb": ("#7e5434", "#6a462c", "#946440", "#563620"),
              "wall": ("#2c4664", "#26405c", "#16283c", "#efe6d4"), "ctop": "#ecd6a8", "cfront": "#8a5a36", "cdark": "#5e3a22"},
    "banquet": {"fa": ("#f4e8d0", "#e0d0b0", "#fff6e4", "#d4b880"), "fb": ("#7a2a3a", "#64202e", "#8e3a4a", "#561a26"),
                "wall": ("#5a1a2e", "#4c1626", "#300c18", "#ffcf5a"), "ctop": "#fff8ee", "cfront": "#e8d8b8", "cdark": "#c8a860"},
    "bakery": {"fa": ("#f6e6c6", "#e6d0aa", "#fff6e0", "#c8784a"), "fb": ("#d08860", "#b87048", "#e4a07a", "#9a5634"),
               "wall": ("#a8583a", "#b8603c", "#6a2e1a", "#ffb04a"), "ctop": "#d8a868", "cfront": "#a86d36", "cdark": "#7a4a20"},
    "taco": {"fa": ("#2ab0a4", "#1e968a", "#5ad0c4", "#146a62"), "fb": ("#ff8a4a", "#e8703a", "#ffb07a", "#c85a2a"),
             "wall": ("#1e8a80", "#2ab0a4", "#146058", "#ffd24a"), "ctop": "#dfe5ec", "cfront": "#a8b2c0", "cdark": "#7a8494"},
    "market": {"fa": ("#a89c8c", "#8c8070", "#c4b8a8", "#5e564a"), "fb": ("#b8a48a", "#9c8870", "#d0bea4", "#64563e"),
               "wall": ("#8a5a32", "#c8a070", "#5a3a20", "#e83a3a"), "ctop": "#d29a62", "cfront": "#b37a46", "cdark": "#8a5a32"},
    "candy": {"fa": ("#ffc4dc", "#f4a8c8", "#ffe4f0", "#ff6a9a"), "fb": ("#b8f0d8", "#98dcc0", "#e0fff2", "#4ac890"),
              "wall": ("#ff8ab8", "#ffd0e4", "#c84a80", "#ffffff"), "ctop": "#ffe8f4", "cfront": "#ff7ab0", "cdark": "#c84a80"},
    "pizza": {"fa": ("#f4ece0", "#e0d4c0", "#fffaf0", "#c8b8a0"), "fb": ("#c83a2e", "#a82e24", "#e05a48", "#8a2018"),
              "wall": ("#7a6a5a", "#a08c78", "#4a3c30", "#e8c890"), "ctop": "#f2eeec", "cfront": "#d8d0cc", "cdark": "#a8a09c"},
    "curry": {"fa": ("#f0a830", "#d8901e", "#ffc860", "#8a2a34"), "fb": ("#8a2a34", "#721e28", "#a43c48", "#f0a830"),
              "wall": ("#1e5a60", "#24707a", "#123c40", "#e8b84a"), "ctop": "#e8c060", "cfront": "#c8963a", "cdark": "#8a6020"},
    "noodle": {"fa": ("#5a3a28", "#4a2e20", "#6e4a34", "#2a1a12"), "fb": ("#523424", "#442a1c", "#664430", "#2a1a12"),
               "wall": ("#2a1c18", "#e8dcc0", "#1a100c", "#c83a2a"), "ctop": "#3a2622", "cfront": "#2a1a18", "cdark": "#140c0a"},
    "dimsum": {"fa": ("#3aa878", "#2e9064", "#6ac89c", "#1e6a48"), "fb": ("#c8302e", "#a82424", "#e0504a", "#ffcf5a"),
               "wall": ("#b02a2a", "#c83a34", "#6a1414", "#ffcf5a"), "ctop": "#e8cc8a", "cfront": "#c8a060", "cdark": "#8a6a30"},
    "wedding": {"fa": ("#faf6f4", "#ece4e4", "#ffffff", "#d8ccd0"), "fb": ("#f8d8dc", "#ecc4ca", "#ffeaee", "#e0a8b4"),
                "wall": ("#ece4e0", "#fffaf6", "#d8ccc8", "#e8b84a"), "ctop": "#ffffff", "cfront": "#f6f2f2", "cdark": "#ddd4d8"},
    "lab": {"fa": ("#2a3038", "#22282e", "#3a424c", "#2ad870"), "fb": ("#262c34", "#1e242a", "#343c46", "#2ad870"),
            "wall": ("#3a424c", "#4a5460", "#22282e", "#5aff9a"), "ctop": "#b8c0c8", "cfront": "#6a7480", "cdark": "#4a525c"},
}

def floor(th, ab, var):
    base, shade, light, mark = TH[th]["fa" if ab == 0 else "fb"]
    p = Px(24, 24); p.rect(0, 0, 23, 23, base)
    if th in ("diner", "pantry", "grill", "banquet", "candy"):   # tile edges (the newer kitchens draw their own)
        p.hline(0, 23, 0, light); p.vline(0, 0, 23, light); p.hline(0, 23, 23, shade); p.vline(23, 0, 23, shade)
    seed = zlib.crc32(repr((th, ab, var)).encode()) & 0xffff   # crc32, not hash(): hash() changes every run
    p.speck(5, shade, seed, 2, 2, 21, 21)
    if th == "grill" and ab == 1 and var == 1:   # a glowing floor grate
        p.box(4, 4, 19, 19, "#1a1010")
        for x in range(6, 19, 3): p.vline(x, 5, 18, "#ff8a2a"); p.vline(x + 1, 5, 18, "#c84a10")
    elif th == "pantry" and var == 1 and ab == 0:   # a faint frost sparkle
        p.put(10, 9, "#ffffff"); p.put(9, 10, light); p.put(11, 10, light); p.put(10, 11, light)
    elif th == "pantry" and var == 2 and ab == 1:   # a short crack in the ice
        for (x, y) in [(8, 7), (9, 8), (9, 9), (10, 10), (10, 11)]: p.put(x, y, shade)
    elif th == "sushi":   # long wooden boards with grain, an end joint on some, a knot now and then
        for y in (5, 11, 17, 23): p.hline(0, 23, y, mark)
        g = random.Random(seed)
        for b in range(4):
            for _ in range(2):   # grain streaks
                x = g.randint(2, 15); y = b * 6 + g.randint(1, 4)
                if y not in (5, 11, 17): p.hline(x, x + g.randint(3, 6), y, light if g.random() < 0.5 else shade)
        p.speck(3, shade, seed + 3, 1, 1, 22, 22)
        if var != 1: p.vline(6 + var * 7 + ab * 3, 12, 16, mark)
        else: p.patch(14 - ab * 6, 7, [".mm.", "m..m", ".mm."], {"m": mark})
    elif th == "banquet" and ab == 0 and var == 0:   # gold corner inlay
        p.patch(1, 1, ["YYY", "Y..", "Y.."], {"Y": "#e8b84a"})
    elif th == "bakery":   # cream tiles framed in terracotta with terracotta corner dots, terracotta tiles between; flour dust
        if ab == 0:
            p.rect(0, 0, 23, 23, mark); p.rect(1, 1, 22, 22, base); p.hline(1, 22, 1, light); p.vline(1, 1, 22, light)
            for (x, y) in ((1, 1), (20, 1), (1, 20), (20, 20)): p.rect(x, y, x + 2, y + 2, mark)
            p.speck(4, shade, seed, 4, 4, 19, 19)
        else:
            p.hline(0, 23, 0, light); p.vline(0, 0, 23, light); p.hline(0, 23, 23, mark); p.vline(23, 0, 23, mark)
            p.speck(4, light, seed + 1, 3, 3, 20, 20)
        if var == 1: p.speck(12, "#ffffff", seed + 2, 2, 2, 21, 21); p.speck(5, "#fff8ec", seed + 4, 4, 4, 19, 19)   # spilt flour
        elif var == 2: p.speck(4, "#8a5a30", seed + 5, 4, 4, 19, 19)   # crumbs
    elif th == "taco":   # tiles with a big diamond (yellow / orange), teal diamonds where four tiles meet
        dia = "#ffd24a" if ab == 0 else TH[th]["fb"][0]
        for y in range(24):
            for x in range(24):
                d = abs(2 * x - 23) // 2 + abs(2 * y - 23) // 2
                if d <= 9: p.put(x, y, dia)
                elif d == 10: p.put(x, y, mark)
        p.patch(10, 10, ["W..W", ".PP.", ".PP.", "W..W"] if var == 1 else [".WW.", "WPPW", "WPPW", ".WW."], {"W": "#ffffff", "P": "#ff5a8a" if ab == 0 else "#2ab0a4"})
        if var == 2: p.speck(5, "#ffffff", seed, 5, 5, 18, 18)
        p.put(0, 0, shade); p.put(23, 23, shade)
    elif th == "market":   # cobblestones in offset rows, rounded, each a little different
        g = random.Random(seed); p.rect(0, 0, 23, 23, mark)
        for r in range(4):
            off = 4 if r % 2 else 0
            for k in range(-1, 3):
                x0, y0 = k * 8 + off, r * 6
                col = g.choice((base, base, light, shade))
                p.rect(x0 + 1, y0 + 1, x0 + 7, y0 + 5, col)
                p.hline(x0 + 2, x0 + 6, y0 + 1, light if col != light else "#ddd2c2"); p.hline(x0 + 2, x0 + 6, y0 + 5, shade if col != shade else mark)
                for (cx, cy) in ((x0 + 1, y0 + 1), (x0 + 7, y0 + 1), (x0 + 1, y0 + 5), (x0 + 7, y0 + 5)): p.put(cx, cy, mark)
        if var == 1: p.speck(6, "#6a8a4a", seed + 1, 0, 0, 23, 23)   # moss
        elif var == 2: p.patch(9, 9, [".R..R", "RRRR.", ".RrRR", "RR.R."], {"R": "#d8302a", "r": "#ff8a6a"})   # a squashed tomato
    elif th == "candy":   # pink tiles crossed by a candy-cane ribbon; mint tiles with sprinkles or a peppermint
        if ab == 0:
            for y in range(24):
                for x in range(24):
                    if 30 <= x + y <= 36: p.put(x, y, "#ff3a5a" if ((x - y) // 3) % 2 else "#ffffff")
                    elif x + y in (29, 37): p.put(x, y, mark)
        elif var == 1:
            p.patch(7, 7, ["..OOOOOO..", ".OWRWWRWO.", "OWRRWWRRWO", "ORWWRRWWRO", "OWWRRRRWWO", "OWWRRRRWWO", "ORWWRRWWRO", "OWRRWWRRWO", ".OWRWWRWO.", "..OOOOOO.."],
                    {"O": "#c83a5a", "W": "#ffffff", "R": "#ff3a5a"})
        if ab == 1 and var != 1:
            g = random.Random(seed)
            for _ in range(7):
                x, y = g.randint(3, 19), g.randint(3, 20)
                col = g.choice(("#ffd24a", "#ff6a9a", "#6ab8ff", "#ffffff", "#b88aff"))
                if g.random() < 0.5: p.hline(x, x + 1, y, col)
                else: p.vline(x, y, y + 1, col)
    elif th == "pizza":   # rustic tiles: dark grout, chipped corners, mottled glaze; flour on some, a crack on others
        p.speck(8, light, seed + 1, 2, 2, 21, 21); p.speck(4, shade, seed + 2, 2, 2, 21, 21)
        p.hline(0, 23, 0, "#5a3a28"); p.vline(0, 0, 23, "#5a3a28"); p.hline(1, 23, 1, light); p.vline(1, 1, 23, light)
        p.hline(1, 23, 23, shade); p.vline(23, 1, 23, shade)
        p.put(1, 1, "#5a3a28"); p.put(22, 22, mark); p.put(2, 1, shade); p.put(23, 12 + ab * 4, "#5a3a28")
        if var == 1: p.speck(10, "#ffffff", seed + 3, 3, 3, 20, 20); p.speck(4, "#fff4e0", seed + 6, 3, 3, 20, 20)
        elif var == 2:
            for (x, y) in [(13, 5), (12, 6), (12, 7), (11, 8), (11, 9), (12, 10), (10, 9)]: p.put(x, y, mark)
    elif th == "curry":   # a mosaic: diamond medallion in a dotted square, gold-cored diamonds where the tiles meet
        gold = "#ffe080" if var != 1 else "#3ac8c0"
        for y in range(24):
            for x in range(24):
                dx, dy = abs(2 * x - 23) // 2, abs(2 * y - 23) // 2
                d = dx + dy
                if d <= 1: p.put(x, y, gold)
                elif d <= 3: p.put(x, y, mark)
                elif d == 6: p.put(x, y, mark)
                elif max(dx, dy) == 9 and d % 2 == 0: p.put(x, y, light)
                elif d >= 21: p.put(x, y, "#ffe080")
                elif d >= 18: p.put(x, y, mark)
        if var == 2: p.speck(4, shade, seed, 2, 2, 21, 21)
    elif th == "noodle":   # narrow dark planks running up the room, nailed end joints, long grain
        g = random.Random(seed)
        for k in range(4):
            x0 = k * 6
            for _ in range(2):
                x, y = x0 + g.randint(1, 4), g.randint(0, 17)
                p.vline(x, y, y + g.randint(3, 6), light if g.random() < 0.5 else shade)
            jy = g.randint(2, 20)
            p.hline(x0, x0 + 4, jy, mark); p.put(x0 + 1, jy + 1, "#8a6a50"); p.put(x0 + 3, jy + 1, "#8a6a50")
            p.vline(x0 + 5, 0, 23, mark)
        if var == 1: p.speck(3, "#7a5a44", seed + 1, 1, 1, 22, 22)
    elif th == "dimsum":   # jade tiles with a gold-lined frame and a cloud; red tiles with a gold lattice
        if ab == 0:
            p.hline(0, 23, 0, light); p.vline(0, 0, 23, light); p.hline(0, 23, 23, mark); p.vline(23, 0, 23, mark)
            p.rect(3, 3, 20, 3, mark); p.rect(3, 20, 20, 20, mark); p.vline(3, 3, 20, mark); p.vline(20, 3, 20, mark)
            for (x, y) in ((3, 3), (20, 3), (3, 20), (20, 20)): p.put(x, y, "#ffcf5a")
            if var != 2: p.patch(7, 9, ["...LLL....", "..L...L.L.", ".LL.L.LL.L", "L..L.L...L", "L........L", ".LLLLLLLL."], {"L": light})
        else:
            G = mark
            p.hline(0, 23, 0, light); p.vline(0, 0, 23, light); p.hline(0, 23, 23, shade); p.vline(23, 0, 23, shade)
            for y in range(24):
                for x in range(24):
                    dx, dy = abs(2 * x - 23) // 2, abs(2 * y - 23) // 2
                    if (max(dx, dy) == 8) or dx + dy == 6 or (dx == 0 and dy <= 8) or (dy == 0 and dx <= 8): p.put(x, y, G)
            p.rect(11, 11, 12, 12, "#ffffff" if var == 1 else base)
    elif th == "wedding":   # polished marble with soft veins; a gold fleck or a rose petal now and then
        p.hline(0, 23, 0, light); p.vline(0, 0, 23, light); p.hline(0, 23, 23, shade); p.vline(23, 0, 23, shade)
        g = random.Random(seed)
        for col in (mark, shade):
            x, y = g.randint(0, 23), 0
            while y < 24:
                p.put(x, y, col); y += 1; x += g.choice((-1, 0, 1, 1))
        if var == 1: p.patch(g.randint(5, 15), g.randint(5, 15), ["Y.", ".Y", "Y."], {"Y": "#e8b84a"})
        elif var == 2: p.patch(9, 10, [".PP.", "PPpP", ".PP."], {"P": "#ff8aa8", "p": "#ffc0d0"})
    elif th == "lab":   # dark steel plates, green-glowing seams, rivets; tread plates; a glowing vent
        p.hline(0, 23, 0, "#14181c"); p.vline(0, 0, 23, "#14181c"); p.hline(1, 23, 1, "#1a5a34"); p.vline(1, 1, 23, "#1a5a34")
        if var == 0: p.hline(6, 17, 1, mark)
        for (x, y) in ((4, 4), (20, 4), (4, 20), (20, 20)): p.put(x, y, light); p.put(x, y + 1, "#14181c")
        if var == 2:
            p.box(6, 6, 18, 18, "#0a100c", "#14181c")
            for x in range(8, 17, 3): p.vline(x, 7, 17, mark); p.vline(x + 1, 7, 17, "#1a8a4a")
        elif ab == 1:
            for y in range(4, 21, 4):
                for x in range(4 + (y // 4) % 2 * 2, 21, 4): p.put(x, y, light); p.put(x + 1, y + 1, light)
    elif var == 2:
        p.speck(6, mark, seed + 9, 3, 3, 20, 20)
    return p.im

def wall(th):
    top, face, dark, trim = TH[th]["wall"]
    p = Px(24, 24); p.rect(0, 0, 23, 23, top)
    p.speck(4, dark if th == "noodle" else face, zlib.crc32(th.encode()) & 0xfff)   # the noodle face is pale plaster: specks of it read as stars
    return p.im

def wallfront(th, var):   # var -1: the plain face at the end of a wall run (no sign, jar or window)
    top, face, dark, trim = TH[th]["wall"]
    p = Px(24, 24); p.rect(0, 0, 23, 23, face)
    if th == "diner":
        p.rect(0, 0, 23, 6, top); p.hline(0, 23, 13, trim); p.hline(0, 23, 14, trim); p.rect(0, 17, 23, 23, dark)
        if var in (1, 3):
            p.box(5, 8, 18, 16, "#ffc23d"); word(p, 7, 10, "EAT", O)
    elif th == "pantry":
        p.rect(0, 0, 23, 8, top); p.rect(0, 15, 23, 16, trim); p.rect(0, 17, 23, 17, "#8a6a40")   # a shelf
        jars = [] if var < 0 else [("#ffb0c0", 3), ("#ffe08a", 10), ("#a8e080", 16)] if var % 2 == 0 else [("#ffe08a", 5), ("#ffb0c0", 13)]
        for col, x in jars:
            p.box(x, 9, x + 4, 14, col); p.hline(x + 1, x + 3, 9, "#ffffff"); p.put(x + 1, 11, "#ffffff")
    elif th == "grill":
        for y in range(0, 24, 5):   # bricks
            p.hline(0, 23, y, dark)
            off = 0 if (y // 5) % 2 == 0 else 6
            for x in range(off, 24, 12): p.vline(x, y, min(23, y + 4), dark)
        if var in (1, 3):   # an oven window glowing
            p.box(5, 9, 18, 17, "#2a1010")
            for x in (7, 11, 15): p.rect(x, 11, x + 1, 15, "#ff8a2a")
    elif th == "sushi":   # a wooden beam on top; noren curtains and fish tanks
        p.rect(0, 0, 23, 4, "#5e3c24"); p.hline(0, 23, 5, O); p.hline(0, 23, 17, trim); p.rect(0, 18, 23, 23, dark)
        if var == 1:   # a red noren curtain in three strips, a white wave on it
            p.rect(2, 6, 21, 16, "#d0503c"); p.vline(8, 9, 16, "#8a2a22"); p.vline(15, 9, 16, "#8a2a22"); p.hline(2, 21, 6, "#8a2a22")
            p.patch(7, 10, ["..WW..WW..", ".W..WW..W.", "W........W"], {"W": "#ffffff"})
        elif var == 3:   # a fish tank
            p.box(3, 6, 20, 16, "#3a9ad0"); p.hline(4, 19, 7, "#8ad8ff")
            p.patch(6, 10, ["..OO..", ".OYYOY", "OYWYYO", ".OYYOY", "..OO.."], {"O": O, "Y": "#ff8a3a", "W": "#ffffff"})
            p.put(15, 9, "#c8f0ff"); p.put(16, 12, "#c8f0ff"); p.put(15, 14, "#c8f0ff")
    elif th == "bakery":   # warm bricks in cream mortar under a beam; a bread oven glowing, a shelf of loaves
        g = random.Random(41 + var)
        for y in range(3, 24, 5):
            off = 0 if (y // 5) % 2 == 0 else 6
            for x in range(off - 12, 24, 12):
                if g.random() < 0.3: p.rect(max(0, x + 1), y + 1, min(23, x + 11), min(23, y + 4), top)
            p.hline(0, 23, y, "#e8c8a0")
            for x in range(off, 24, 12): p.vline(x, y, min(23, y + 4), "#e8c8a0")
        p.rect(0, 0, 23, 2, "#7a4a20"); p.hline(0, 23, 0, "#a86d36"); p.hline(0, 23, 3, O); p.rect(0, 22, 23, 23, dark)
        if var in (1, 3):
            p.patch(5, 7, ["....OOOOOO....", "..OOggggggOO..", ".OggYYYYYYggO.", ".OgYYyyyyYYgO.", "OgYYyyyyyyYYgO", "OgYyyyyyyyyYgO",
                           "OgYYBBBBBBYYgO", "OgYBbBBbBBBYgO", "OgYBBBBBBBBYgO", "OOOOOOOOOOOOOO", "ssssssssssssss"],
                    {"O": "#2a1010", "g": "#d8905a", "Y": "#ff8a2a", "y": "#ffd27a", "B": "#c8783a", "b": "#ffd08a", "s": "#e8c8a0"})
        elif var == 2:
            p.patch(3, 10, [".OOOO.........OOOOOOOOO..", "OBbBbO.......OBbBbBbBBO..", "OBBBBO......OBBBBBBBBO...", "OOOOOO......OOOOOOOOOO...."],
                    {"O": O, "B": "#c8783a", "b": "#ffd08a"})
            p.rect(1, 14, 22, 15, "#a86d36"); p.hline(1, 22, 16, O)
    elif th == "taco":   # papel-picado bunting, a yellow and pink stripe, ribbed truck panels; a menu board or a chili string
        p.hline(0, 23, 1, "#ffffff")
        for i, x in enumerate(range(0, 24, 6)):
            col = ("#ff5a8a", "#ffd24a", "#ff8a3a", "#9a6aff")[(i + max(var, 0)) % 4]
            p.rect(x + 1, 2, x + 5, 6, col); p.put(x + 3, 4, face); p.put(x + 2, 3, face); p.put(x + 4, 5, face)
            for k in (1, 3, 5): p.put(x + k, 7, col)
        p.rect(0, 14, 23, 15, trim); p.hline(0, 23, 16, "#ff5a8a"); p.rect(0, 17, 23, 23, dark)
        for x in (3, 9, 15, 21): p.vline(x, 18, 22, top)
        p.hline(0, 23, 23, O)
        if var == 1:
            p.box(2, 8, 20, 16, "#ffd24a"); word(p, 4, 10, "TACO", O)
        elif var == 3:
            p.vline(12, 8, 9, "#3f8a32")
            p.patch(9, 9, [".RrR.", "RRrRR", ".RrR.", "RRrRR", ".RrR.", "..R.."], {"R": "#e8392f", "r": "#a82418"})
    elif th == "market":   # a red and white striped awning with a scalloped hem over plank walls; a chalk sign or bananas
        for x in range(24):
            col = "#e83a3a" if (x // 3) % 2 == 0 else "#ffffff"
            p.vline(x, 0, 7, col); p.put(x, 0, "#a82424" if col != "#ffffff" else "#d8d0d0")
            if x % 6 in (1, 2, 3, 4): p.put(x, 8, col)
            if x % 6 in (2, 3): p.put(x, 9, col)
        for x in range(24):
            y = 10 if x % 6 in (2, 3) else 9 if x % 6 in (1, 4) else 8
            p.put(x, y, dark)
        for y in (13, 17): p.hline(0, 23, y, "#a8804a")
        p.rect(0, 21, 23, 23, dark)
        if var == 1:
            p.box(6, 11, 17, 19, "#2f4a3a", WOOD_D); p.hline(8, 12, 13, "#e8f0e8"); p.hline(8, 11, 16, "#e8f0e8")
            p.patch(13, 14, [".g", "RR", "RR"], {"g": "#6cc456", "R": "#ef4b3f"})
        elif var == 3:
            p.vline(12, 10, 11, "#5a3a20")
            p.patch(8, 12, ["...OO....", "..OYYO...", ".OYYOYO..", "OYYO.OYO.", "OYO..OYYO", ".O....OO."], {"O": "#6a5a10", "Y": "#ffdf5a"})
    elif th == "candy":   # polka dots over a candy-cane band, frosting dripping below; a lollipop or a wrapped sweet
        for y in range(1, 11, 4):
            for x in range(1 + (y // 4) % 2 * 3, 24, 6): p.put(x, y, "#ffffff"); p.put(x + 1, y, "#b8f0d8")
        p.hline(0, 23, 11, dark); p.hline(0, 23, 17, dark)
        for y in range(12, 17):
            for x in range(24): p.put(x, y, "#ff3a5a" if ((x + y) // 2) % 2 else "#ffffff")
        p.rect(0, 18, 23, 23, top)
        for x, n in zip(range(24), (2, 3, 3, 2, 1, 1, 2, 4, 4, 3, 1, 1, 2, 2, 1, 3, 4, 4, 2, 1, 1, 2, 3, 2)): p.vline(x, 18, 17 + n, "#fff4f8")
        p.hline(0, 23, 23, dark)
        if var in (1, 3):
            p.patch(7, 1, ["..OOOOO..", ".OWWPPPO.", "OWPPWWPPO", "OPWPPPWPO", "OPWPWPWPO", "OPWWPPWPO", "OPPPWWPWO", ".OPPPPPO.", "..OOOOO.."],
                    {"O": dark, "W": "#ffffff", "P": "#ff5a9a" if var == 1 else "#5ac8a0"})
            p.vline(11, 10, 10, "#ffffff")
        elif var == 2:
            p.patch(6, 3, ["O..OOOOO..O", "OOOPPWPPOOO", "OYOPWPPPOYO", "OOOPPPPPOOO", "O..OOOOO..O"], {"O": dark, "P": "#9a6aff", "W": "#ffffff", "Y": "#ffd24a"})
    elif th == "pizza":   # rough stone blocks; the pizza oven's fire, a wooden peel hanging up
        g = random.Random(77 + var)
        p.rect(0, 0, 23, 23, dark)
        for r, y0 in enumerate((0, 6, 12, 18)):
            x = -g.randint(0, 6)
            while x < 24:
                w = g.randint(5, 9)
                col = g.choice((face, face, "#b4a08a", "#8a7866"))
                p.rect(max(0, x + 1), y0 + 1, min(23, x + w - 1), y0 + 5, col); p.hline(max(0, x + 2), min(23, x + w - 2), y0 + 1, "#c8b8a0")
                x += w
        p.rect(0, 21, 23, 23, dark); p.hline(0, 23, 20, trim)
        if var in (1, 3):
            p.patch(4, 6, [".....OOOOOO.....", "...OOssssssOO...", "..OsskkkkkkssO..", ".OsskkkkkkkkssO.", ".OskkkYYYYkkksO.", "OsskkYyyyyYkkssO",
                           "OskkYyWWWyyYkksO", "OskYyyWWWWyyYksO", "OskYyWWWWWWyYksO", "OskbbbBbbBbbbksO", "OOOOOOOOOOOOOOOO"],
                    {"O": O, "s": "#d8c8b0", "k": "#2a1a18", "Y": "#ff5a1a", "y": "#ff9a2a", "W": "#ffe08a", "b": "#6a3a1e", "B": "#8a5a32"})
        elif var == 2:
            p.patch(7, 3, ["...OOO...", "...OWO...", "...OWO...", "...OWO...", "...OWO...", "..OOWOO..", ".OWWWWWO.", "OWWWWWWWO", "OWWWwWWWO",
                           "OWWWWWWwO", "OWwWWWWWO", ".OWWWWWO.", "..OOOOO.."], {"O": O, "W": "#d29a62", "w": "#b37a46"})
    elif th == "curry":   # a gold-dotted frieze and a pointed arch in gold; a brass lamp or a lattice screen in it
        p.rect(0, 0, 23, 2, dark)
        for x in range(1, 24, 3): p.put(x, 1, trim)
        p.hline(0, 23, 3, trim)
        if var >= 0:
            for y in range(5, 20):
                hw = min(y - 5, 8)
                p.hline(11 - hw, 12 + hw, y, trim)
                if y >= 6: p.hline(12 - hw, 11 + hw, y, dark)
            if var in (1, 3):
                p.vline(11, 6, 8, trim)
                p.patch(9, 9, ["..YY..", ".YYYY.", "YyOOyY", "YOyyOY", ".YYYY.", "..YY..", "..Y..."], {"Y": trim, "y": "#fff0a0", "O": "#ff8a2a"})
            elif var == 2:
                for y in range(9, 19, 3):
                    for x in range(6 + (y // 3) % 2, 18, 3): p.put(x, y, "#3a8a90")
        else:
            for x in range(5, 24, 12): p.patch(x - 1, 10, [".Y.", "YYY", ".Y."], {"Y": trim})
        p.hline(0, 23, 20, trim); p.rect(0, 21, 23, 23, dark)
    elif th == "noodle":   # a dark beam, red lanterns on cream plaster, an indigo noren below; a white crest on some
        p.rect(0, 0, 23, 2, "#3a2418"); p.hline(0, 23, 3, O)
        if var >= 0:
            for x in (3, 15):
                p.patch(x, 4, ["..K..", ".KKK.", "ORRRO", "RRYRR", "RRYRR", "ORRRO", ".KKK."], {"K": "#2a1c18", "R": "#e8392f", "O": "#a82418", "Y": "#ffcf5a"})
        for x in range(24):
            if x % 6 != 5: p.vline(x, 12, 20, "#2a3a6a")
        p.hline(0, 23, 12, "#1a2448"); p.hline(0, 23, 14, "#e8dcc0"); p.hline(0, 23, 20, "#1a2448")
        for x in range(5, 24, 6): p.put(x, 14, face)
        if var in (1, 3):
            p.patch(8, 15, [".WWWW.", "WW..WW", "WW..WW", ".WWWW."], {"W": "#ffffff"})
        p.rect(0, 21, 23, 23, "#3a2418"); p.hline(0, 23, 21, O)
    elif th == "dimsum":   # red walls under a gold fret band; a round moon window or a lucky diamond with a tassel
        p.rect(0, 0, 23, 4, dark); p.hline(0, 23, 0, trim); p.hline(0, 23, 4, trim)
        for x in range(0, 24, 4): p.patch(x, 1, ["GG.", "G..", "GGG"][:3], {"G": trim})
        p.hline(0, 23, 19, trim); p.rect(0, 20, 23, 23, dark)
        if var in (1, 3):
            for y in range(5, 19):
                for x in range(4, 20):
                    r = ((x - 11.5) ** 2 + (y - 11.5) ** 2) ** 0.5
                    if r <= 6: p.put(x, y, trim if x in (11, 12) or y in (11, 12) or abs(x - y) == 0 or x + y == 23 else "#3a0c0c")
                    elif r <= 7.2: p.put(x, y, trim)
        elif var == 2:
            for y in range(6, 17):
                for x in range(6, 18):
                    d = abs(2 * x - 23) // 2 + abs(2 * y - 21) // 2
                    if d <= 4: p.put(x, y, "#e8392f")
                    elif d == 5: p.put(x, y, trim)
            p.rect(11, 10, 12, 11, trim); p.vline(11, 17, 18, trim); p.vline(12, 17, 18, "#e8392f")
    elif th == "wedding":   # a gold rail with blush swags pinned by rosettes, panelled wainscot; a flower heart or a gold mirror
        p.hline(0, 23, 1, trim)
        for x in range(24):
            s = math.sin(math.pi * (x % 12) / 12)
            u, l = 2 + round(1.5 * s), 3 + round(4 * s)
            p.vline(x, u, l, "#f8c4cc"); p.put(x, l + 1, "#e090a0")
            if x % 3 == 1: p.put(x, u + 1, "#ffdce2")
        for x in (0, 12):
            p.patch(x - 1, 0, ["YYY", "YPY", "YYY"], {"Y": trim, "P": "#ff8aa8"})
        p.hline(0, 23, 15, trim); p.rect(0, 23, 23, 23, dark)
        for x0 in (1, 13): p.rect(x0, 17, x0 + 9, 21, "#f4ecea"); p.hline(x0, x0 + 9, 17, dark); p.vline(x0, 17, 21, dark)
        if var in (1, 3):
            p.patch(7, 6, [".PP...PP.", "PwPP.PPwP", "PPPPPPPPP", "PPPpPPPPP", ".PPPPPpP.", "..PPPPP..", "...PPP...", "....P...."],
                    {"P": "#ff8aa8", "p": "#e05a80", "w": "#ffffff"})
        elif var == 2:
            p.patch(8, 6, ["..YYYY..", ".YccccY.", "YcCccccY", "YcCccccY", "YccccccY", ".YccccY.", "..YYYY.."], {"Y": trim, "c": "#d8e4ec", "C": "#ffffff"})
    elif th == "lab":   # steel panels with pipes and green status lights; a monitor or a bubbling vat
        p.vline(0, 0, 23, dark); p.vline(12, 9, 16, dark)
        for y, h in ((2, 3), (6, 2)):
            p.rect(0, y, 23, y + h - 1, "#8a94a0"); p.hline(0, 23, y, "#c8d0d8"); p.hline(0, 23, y + h - 1, "#5a6470")
        p.rect(7, 1, 8, 5, "#5a6470"); p.rect(18, 5, 19, 8, "#5a6470")
        for i, x in enumerate((3, 9, 15, 21)):
            on = (i + max(var, 0)) % 3 != 0
            p.put(x, 10, trim if on else "#1a5a34"); p.put(x, 11, "#1a8a4a" if on else "#14181c")
        p.hline(0, 23, 17, "#2ad870"); p.rect(0, 18, 23, 23, dark)
        for x in (6, 18): p.put(x, 20, "#5a6470"); p.put(x, 21, "#14181c")
        if var in (1, 3):
            p.box(4, 9, 19, 16, "#0a1a10", "#14181c")
            p.patch(5, 10, ["......G.......", "..G..G.G...G..", ".G.GG...G.G.G.", "G.........G...G"], {"G": trim})
        elif var == 2:
            p.box(8, 8, 15, 19, "#c8e8f0", "#14181c"); p.rect(9, 12, 14, 18, "#2ad870"); p.hline(9, 14, 12, trim)
            for (x, y) in ((10, 16), (12, 14), (13, 17), (11, 10)): p.put(x, y, "#e0ffe8")
    else:   # banquet: gold rail, candle sconce
        p.rect(0, 0, 23, 10, top); p.hline(0, 23, 11, trim); p.hline(0, 23, 12, "#c8901e"); p.rect(0, 19, 23, 23, dark)
        if var in (1, 3):
            p.patch(10, 2, ["..Y..", ".YOY.", "..W..", "..W..", "..W..", "YYYYY", ".YYY."], {"Y": "#ffcf5a", "O": "#ff8a2a", "W": "#fff4e0"})
    return p.im

def counter(th, var):
    t = TH[th]
    p = Px(24, 28)
    p.box(0, 2, 23, 27, t["cfront"]); p.rect(1, 3, 22, 13, t["ctop"]); p.hline(1, 22, 14, t["cdark"]); p.rect(1, 24, 22, 26, t["cdark"])
    seed = zlib.crc32(repr((th, var)).encode()) & 0xffff
    if th == "bakery":   # wooden planks, flour dusted over the top
        p.hline(1, 22, 3, "#e8c088")
        for x in (6, 12, 18): p.vline(x, 15, 23, t["cdark"])
        p.speck(3, "#c8935a", seed, 2, 16, 21, 22)
        p.speck(12, "#fff8ec", seed + 1, 1, 3, 22, 13); p.speck(4, "#ffffff", seed + 2, 1, 3, 22, 13)
    elif th == "taco":   # food-truck steel: a yellow and pink stripe, ribbed panel, rivets
        p.hline(1, 22, 3, "#ffffff"); p.hline(1, 22, 15, "#ffd24a"); p.hline(1, 22, 16, "#ff5a8a")
        for y in (18, 21): p.hline(1, 22, y, "#dfe5ec"); p.hline(1, 22, y + 1, t["cdark"])
        for x in (2, 21): p.put(x, 17, "#5a6470"); p.put(x, 23, "#5a6470")
    elif th == "market":   # an open fruit crate: slats, corner posts, fruit heaped in it
        p.rect(1, 3, 22, 13, "#5a3a20"); p.hline(1, 22, 3, "#d29a62")
        for y in (18, 21): p.hline(1, 22, y, t["cdark"])
        p.rect(1, 15, 2, 23, "#d29a62"); p.rect(21, 15, 22, 23, "#d29a62")
        fruit = [("#e8392f", "#ff9a8a"), ("#ff9a2a", "#ffd08a"), ("#6cc456", "#c8f0a0"), ("#8a3a9a", "#c88ad8")][var]
        g = random.Random(seed)
        for y in (4, 8):
            for x in range(1 + (y // 4) % 2 * 2, 20, 5):
                a, b = fruit if var < 3 else g.choice((("#e8392f", "#ff9a8a"), ("#ffdf5a", "#fff4c0"), ("#8a3a9a", "#c88ad8")))
                p.patch(x, y, [".OO.", "OAbO", "OAAO", ".OO."], {"O": O, "A": a, "b": b})
    elif th == "candy":   # glossy candy: a shine streak, peppermint stripes round the base
        p.hline(2, 21, 4, "#ffffff"); p.vline(3, 16, 22, "#ffd0e4"); p.vline(4, 17, 21, "#ffb0d0")
        for y in range(24, 27):
            for x in range(1, 23): p.put(x, y, "#ffffff" if ((x + y) // 2) % 2 else "#ff3a5a")
    elif th == "pizza":   # marble with grey veins, a dusting of flour
        g = random.Random(seed)
        for (y0, y1) in ((3, 13), (15, 23)):
            x, y = g.randint(2, 20), y0
            while y <= y1:
                p.put(x, y, "#b8b0ac"); y += 1; x = max(1, min(22, x + g.choice((-1, 1, 1, 0))))
        p.speck(10, "#ffffff", seed + 1, 1, 3, 22, 13)
    elif th == "curry":   # polished brass: shine, an engraved band of diamonds
        p.hline(1, 22, 4, "#fff0a0"); p.vline(4, 16, 23, "#e8c060")
        for x in range(3, 21, 4): p.patch(x, 18, [".D.", "DdD", ".D."], {"D": t["cdark"], "d": "#ffe080"})
    elif th == "noodle":   # black lacquer with a red band and gold corner fittings
        p.hline(2, 12, 4, "#6a4a44"); p.hline(14, 16, 4, "#6a4a44")
        p.rect(1, 17, 22, 18, "#a82418")
        for x in (1, 21): p.rect(x, 22, x + 1, 23, "#e8b84a")
    elif th == "dimsum":   # bamboo-steamer weave, rounded ends
        for y in (17, 21): p.hline(1, 22, y - 1, "#f0dca0"); p.hline(1, 22, y, t["cdark"])
        for x in range(2, 22, 3): p.put(x, 19, "#a8884a")
        for (x, y) in ((0, 2), (23, 2), (0, 27), (23, 27)): p.put(x, y, CLEAR)
        p.put(1, 3, O); p.put(22, 3, O); p.put(1, 26, O); p.put(22, 26, O)
    elif th == "wedding":   # a white cloth with soft folds, a blush ribbon and a lace hem
        p.hline(1, 22, 16, "#f8c4cc")
        for x in (6, 12, 18): p.vline(x, 17, 23, "#ebe4e6")
        p.rect(1, 24, 22, 26, "#ffffff")
        for x in range(1, 23): p.put(x, 25, "#e8d8e0" if x % 3 == 0 else "#ffffff"); p.put(x, 24, "#f0e8ec" if x % 2 else "#ffffff")
        for x in range(0, 24, 4): p.put(x, 27, CLEAR)
    elif th == "lab":   # a steel bench: a faint grid on top, two drawers, a green LED
        for x in range(4, 22, 5): p.vline(x, 4, 13, "#a8b0b8")
        p.hline(1, 22, 8, "#a8b0b8"); p.hline(1, 22, 3, "#e0e6ec")
        p.box(2, 16, 11, 23, t["cfront"], t["cdark"]); p.box(12, 16, 21, 23, t["cfront"], t["cdark"])
        p.hline(5, 8, 19, "#b8c0c8"); p.hline(15, 18, 19, "#b8c0c8"); p.put(20, 17, "#5aff9a")
    if (th == "sushi" and var < 2) or th == "market": pass   # the sushi bar has its own things on these two (below), the market its fruit
    elif var == 0:   # a pot
        p.patch(6, 3, ["...OOOOOO...", "..OccccccO..", "OOOccccccOOO", "..OccccccO..", "..OccccccO..", "...OOOOOO..."], {"O": O, "c": "#7a7a8c"})
    elif var == 1:   # a stack of plates
        p.patch(7, 4, ["..OOOOOO..", ".OWWWWWWO.", "OWWWWWWWWO", ".OOOOOOOO.", ".OWWWWWWO.", "..OOOOOO.."], {"O": O, "W": "#ffffff"})
    elif var == 2:   # a cutting board
        p.patch(5, 5, ["OOOOOOOOOOOO..", "OZZZZZZZZZZOOO", "OZZZZZZZZZZZZO", "OOOOOOOOOOOOOO"], {"O": O, "Z": "#d8a868"})
    if th == "sushi" and var == 0:   # the conveyor: two plates of nigiri
        p.hline(1, 22, 12, t["cdark"])
        for x in (2, 13):
            p.patch(x, 5, ["..OOOO...", ".ORRRRO..", "OWWWWWWO.", "OOOOOOOOO", ".OBBBBBO."], {"O": O, "R": "#ff8a6a", "W": "#ffffff", "B": "#7fb0e0"})
    elif th == "sushi" and var == 1:   # a wooden rice tub, painted over the pot
        p.patch(5, 3, ["..OOOOOOOOOO..", ".OWWWWWWWWWWO.", "OHWWWWWWWWWWHO", "OHHHHHHHHHHHHO", ".OHhHHhHHhHHO.", "..OOOOOOOOOO.."],
                {"O": O, "W": "#ffffff", "H": "#c8935a", "h": "#8a5a2a"})
    elif var == 3 and th in COUNTER_TOPS:   # each newer kitchen's own thing on its fourth counter
        x, y, rows, pal = COUNTER_TOPS[th]; p.patch(x, y, rows, dict(pal, O=O))
        if th == "noodle": p.hline(4, 19, 5, "#c8935a"); p.hline(5, 20, 6, "#8a5a2a")   # chopsticks across the bowl
    return p.im

COUNTER_TOPS = {   # (x, y, rows, palette): bread, a taco, sweets, a pizza, a brass pot, ramen, steamers, a cake, flasks
    "bakery": (5, 5, ["..OOOOOOOO..", ".OBbBBbBBbO.", "OBBBBBBBBBBO", "OBBBBBBBBBsO", ".OOOOOOOOOO."], {"B": "#d8904a", "b": "#ffd08a", "s": "#a8602a"}),
    "taco": (6, 5, ["...OOOOOO...", ".OOGRGGRGOO.", "OYGGRGGRGGYO", "OYYYYYYYYYYO", ".OYYYYYYYYO.", "..OOOOOOOO.."], {"Y": "#ffcf5a", "G": "#6cc456", "R": "#e8392f"}),
    "candy": (2, 4, ["O..OOOOO..O.........", "OOOPPWPPOOO..O.OOO.O", "OYOPWPPPOYO..OOMMMOO", "OOOPPPPPOOO..OOMWMOO", "O..OOOOO..O..O.OOO.O"],
              {"P": "#9a6aff", "W": "#ffffff", "Y": "#ffd24a", "M": "#5ac8a0"}),
    "pizza": (6, 4, ["...OOOOOO...", ".OOCCCCCCOO.", "OCCYYYYYYCCO", "OCYYRYYYRYCO", "OCYYYYRYYYCO", "OCYRYYYYRYCO", ".OCYYYYYYCO.", "..OOOOOOOO.."],
              {"C": "#d8904a", "Y": "#ffdf7a", "R": "#c8302a"}),
    "curry": (6, 5, ["..OOOOOOOO..", ".OccCcccCcO.", "OOOOOOOOOOOO", "OBBbBBBBBBBO", ".OBbBBBBBBO.", "..OOOOOOOO.."], {"c": "#d8701e", "C": "#ffdf5a", "B": "#e8b84a", "b": "#fff0a0"}),
    "noodle": (5, 6, [".OOOOOOOOOOOO.", "OYyYYyYGYyYYyO", "OOOOOOOOOOOOOO", "ORRRRRRRRRRRRO", ".ORRWRRRRWRRO.", "..OOOOOOOOOO.."],
               {"Y": "#ffe080", "y": "#e8b84a", "G": "#6cc456", "R": "#c83a2a", "W": "#ffffff"}),
    "dimsum": (6, 3, ["....OOOO....", "..OOSSSSOO..", ".OSSSSSSSSO.", "OOOOOOOOOOOO", "OsSsSsSsSsSO", "OOOOOOOOOOOO", "OSSSSSSSSSSO", "OsSsSsSsSsSO", ".OOOOOOOOOO."],
               {"S": "#f0d8a0", "s": "#b8944a"}),
    "wedding": (6, 2, [".....PP.....", "....OOOO....", "....OWWO....", "..OOOOOOOO..", "..OWWPWWWO..", "..OWWWWWWO..", "OOOOOOOOOOOO", "OWWWPWWWWPWO",
                       "OWWWWWWWWWWO", "OOOOOOOOOOOO"], {"W": "#ffffff", "P": "#ff9ac0"}),
    "lab": (4, 5, ["..OOO.......O.O.O", "..OwO.......OwOwO", "..OwO.......OwOwO", ".OwwwO......OGOMO", "OGGGGGO.....OGOMO", "OGgGGGO...OOOOOOOOO",
                   "OOOOOOO...OSSSSSSSO", "..........OOOOOOOOO"], {"w": "#c8e8f0", "G": "#3aff8a", "g": "#e0ffe8", "M": "#ff5a9a", "S": "#6a7480"}),
}

# ---------------------------------------------------------------- props
def crate():
    p = Px(28, 30)
    p.box(3, 8, 24, 28, "#b37a46"); p.rect(4, 9, 23, 11, "#d29a62"); p.rect(4, 25, 23, 27, "#8a5a32")
    p.hline(4, 23, 12, O); p.hline(4, 23, 24, O)
    for i in range(12): p.put(5 + int(i * 1.5), 23 - i, "#8a5a32"); p.put(6 + int(i * 1.5), 23 - i, "#8a5a32")
    p.patch(6, 2, ["..OOO..OOO...", ".ORRRO.OGGO..", ".ORRRROOGGGO.", "..OOO..OOO..."], {"O": O, "R": "#ef4b3f", "G": "#6cc456"})   # veggies on top
    return p.im

def sack():
    p = Px(28, 30)
    p.patch(4, 4, ["......OOOO..........", ".....OSSSSO.........", "......OSSO..........", ".....OOSSOO.........", "...OOSSSSSSOO.......",
                   "..OSSSSSSSSSSO......", ".OSSSSSSSSSSSSO.....", ".OSSSSSSSSSSSSO.....", "OSSSSSSSYSSSSSsO....", "OSSSSSYSYSYSSSsO....",
                   "OSSSSSSYYYSSSSsO....", "OSSSSSYSYSYSSSsO....", "OSSSSSSYYYSSSSsO....", "OSSSSSSSYSSSSSsO....", "OSSSSSSSYSSSSSsO....",
                   "OsSSSSSSSSSSSssO....", ".OssSSSSSSSSssO.....", "..OOOOOOOOOOOO......"],
            {"O": O, "S": "#f4ead6", "s": "#d8c8a8", "Y": "#d8a040"})
    return p.im

def chest(kind, opened):
    """Picnic baskets (room / treasure) and the golden boss basket; `opened` 0..5 lifts the lid."""
    body, shade, lid, trim = {"room": ("#c08850", "#8a5a30", "#a86d36", "#ef4b3f"), "treasure": ("#d0985c", "#9a6a3a", "#b87a40", "#ffcf5a"),
                              "boss": ("#ffcf5a", "#c8901e", "#ffe08a", "#ef4b3f")}[kind]
    p = Px(45, 40)
    p.box(7, 20, 37, 35, body)
    for y in range(22, 35, 3):
        for x in range(9, 36, 4): p.put(x + (y // 3) % 2 * 2, y, shade)   # weave
    p.hline(8, 36, 34, shade)
    lift = [0, 2, 4, 6, 8, 9][opened]
    if opened: p.rect(8, 19, 36, 21, "#2b1d2e")   # dark inside
    p.box(6, 14 - lift, 38, 20 - lift, lid); p.hline(7, 37, 15 - lift, "#ffffff" if kind == "boss" else "#d8a868")
    p.box(19, 17 - lift, 25, 22 - lift, trim)   # clasp
    if not opened:   # handle
        p.patch(14, 6, ["..OOOOOOOOOOOOO..", ".O.............O.", "O...............O", "O...............O", "O...............O"], {"O": O})
    if opened >= 3: p.patch(18, 12 - lift, ["Y.Y.Y", ".YYY.", "YYYYY"], {"Y": "#ffdf5a"})   # treasure glint
    return p.im

def hatch():
    p = Px(50, 35)
    p.box(4, 4, 45, 30, "#2b2236")
    for x in range(5, 45):
        for y in range(5, 30):
            if 5 < x < 44 and 5 < y < 29 and not (8 <= x <= 41 and 8 <= y <= 26): p.put(x, y, "#ffc23d" if ((x + y) // 3) % 2 == 0 else "#1b1420")
    p.rect(8, 8, 41, 26, "#1a1420")
    p.patch(19, 11, ["OOOOOOOOOOOO", ".OYYYYYYYYO.", "..OYYYYYYO..", "...OYYYYO...", "....OYYO....", ".....OO....."], {"O": O, "Y": "#ffc23d"})
    return p.im

def cloche(opened):
    p = Px(45, 45)
    p.patch(5, 34, ["...OOOOOOOOOOOOOOOOOOOOOOOOOO...", "OOOWWWWWWWWWWWWWWWWWWWWWWWWWWOOO", ".OOOOOOOOOOOOOOOOOOOOOOOOOOOOOO."], {"O": O, "W": "#ffffff"})
    dy = -10 if opened else 0
    dome = ["..........OOOOOO..........", "..........OSSSSO..........", "........OOOOOOOOOO........", "......OOSSSSSSSSSSOO......", "....OOSWWSSSSSSSSSSSOO....",
            "...OSSWWSSSSSSSSSSSSSSO...", "..OSSWWSSSSSSSSSSSSSSSSO..", "..OSWWSSSSSSSSSSSSSSSSSO..", ".OSSWSSSSSSSSSSSSSSSSSSSO.", ".OSSSSSSSSSSSSSSSSSSSSSsO.",
            "OSSSSSSSSSSSSSSSSSSSSSSssO", "OSSSSSSSSSSSSSSSSSSSSSsssO", "OsSSSSSSSSSSSSSSSSSSSsssO.", "OOOOOOOOOOOOOOOOOOOOOOOOOO"]
    if not opened or True: p.patch(9, 20 + dy, dome, {"O": O, "S": "#d8dee8", "s": "#9aa3b3", "W": "#ffffff"})
    if opened: p.patch(16, 29, ["..OOOOOOOOOO..", ".OYYYYYYYYYYO.", "OYYYYRRYYYYYYO", ".OOOOOOOOOOOO."], {"O": O, "Y": "#ffcf5a", "R": "#ef4b3f"})
    return p.im

def shop_stand():
    p = Px(32, 26)
    p.patch(1, 9, ["....OOOOOOOOOOOOOOOOOOOOO....", "..OOWWWWWWWWWWWWWWWWWWWWWOO..", ".OWWRWWWRWWWRWWWRWWWRWWWRWWO.", "OWWWWWWWWWWWWWWWWWWWWWWWWWWWO",
                   ".OwwwwwwwwwwwwwwwwwwwwwwwwwO.", "..OOOOOOOOOOOOOOOOOOOOOOOOO.."], {"O": O, "W": "#ffffff", "w": "#d8d0e0", "R": "#ef4b3f"})
    return p.im

def vendor(frame):
    p = Px(80, 90)
    p.box(10, 10, 69, 86, "#3aa890"); p.rect(11, 11, 68, 13, "#5ac8b0"); p.rect(11, 82, 68, 85, "#2a7a68")
    p.box(14, 4, 65, 12, "#ef4b3f"); p.hline(16, 63, 7, "#ffffff")   # the sign
    p.box(14, 16, 50, 66, "#bde4f0")
    cols = ["#ffb0c0", "#ffe08a", "#a8e080", "#ffb0c0", "#8ad0ff", "#ffe08a"]
    for row in range(4):
        for k in range(3):
            x = 17 + k * 11; y = 19 + row * 12
            p.box(x, y, x + 8, y + 8, cols[(row * 3 + k + frame) % 6])
            p.hline(x + 1, x + 7, y + 9, "#6a8a98")
    p.box(53, 16, 66, 30, "#2b2236")   # screen with a face
    p.patch(55, 19, ["O.....O..", "O.....O..", ".........", ".OOOOO..."] if frame != 1 else ["OO...OO..", ".........", ".........", ".OOOOO..."], {"O": "#7affd8"})
    for i, y in enumerate((34, 40, 46)): p.box(56, y, 62, y + 4, ["#ef4b3f", "#ffc23d", "#6cc456"][(i + frame) % 3])
    p.box(20, 70, 59, 79, "#1b2a2a")
    return p.im

# ---------------------------------------------------------------- props the game used to draw with code
# These have no baked sprite: they are listed in extra.json (size and anchor in game units) for Art to load.
def bell_stand():
    p = Px(28, 20)
    p.box(0, 0, 27, 5, "#c8935a"); p.hline(1, 26, 1, "#e0b07a")
    p.box(4, 5, 23, 19, "#a86d36"); p.hline(5, 22, 18, "#7a4a20")
    for x in (8, 13, 18): p.vline(x, 7, 17, "#8a5a2a")
    return p.im

def bell(col, shade, light):
    p = Px(22, 15)
    p.patch(0, 0, [".........OO..........", "........OccO.........", ".........OO..........", "......OOOOOOOO.......", "....OOccccccccOO.....",
                   "...OccWWccccccccO....", "..OccWWccccccccccO...", "..OccWcccccccccccO...", ".OccccccccccccccccO..", ".OcccccccccccccccsO..",
                   ".OccccccccccccccssO..", "OOOOOOOOOOOOOOOOOOOOO", "OsssssssssssssssssssO", ".OOOOOOOOOOOOOOOOOOO."],
            {"O": O, "c": col, "s": shade, "W": light})
    return p.im

def altar():
    p = Px(36, 26)
    p.box(6, 4, 29, 8, "#5b5866"); p.hline(8, 27, 5, "#3e3c48")   # the bowl
    p.box(0, 8, 35, 13, "#a3a0b0"); p.hline(1, 34, 9, "#bcb9c8")   # top slab
    p.box(4, 13, 31, 25, "#8d8a99"); p.hline(5, 30, 24, "#6e6b7a")
    return p.im

def altar_runes():
    p = Px(36, 26)
    for i in range(3):
        x = 9 + i * 8
        for k in range(7): p.put(x + k // 3, 15 + k, "#ffffff")
    return p.im

def pact_flame(f):
    p = Px(12, 16)
    rows = ["....WW......", "...WWWW.....", "...WWWWW....", "..WWWWWW....", "..WWYYWWW...", ".WWWYYYWWW..", ".WWYYYYYWW..", "WWWYYYYYWWW.",
            "WWYYYYYYYWW.", "WWYYYYYYYWW.", "WWYYYYYYYWW.", ".WWYYYYYWW..", "..WWWWWWW...", "...WWWWW...."]
    if f: rows = [".....WW.....", "....WWWW....", "...WWWWW....", "...WWWWWW...", "..WWWYYWW...", "..WWYYYWWW..", ".WWYYYYYWW..", ".WWYYYYYWWW.",
                  "WWYYYYYYYWW.", "WWYYYYYYYWW.", "WWYYYYYYYWW.", ".WWYYYYYWW..", "..WWWWWWW...", "...WWWWW...."]
    p.patch(0, 1, rows, {"W": "#ffffff", "Y": "#fff4c0"})
    return p.im

# Sushi Bar enemy shots (eb_<kind>, drawn turned along their flight): rice grains, ink blobs, pufferfish spines.
def eb_rice():
    p = Px(6, 4); p.patch(0, 0, [".OOOO.", "OWWWWO", "OwWWWO", ".OOOO."], {"O": O, "W": "#ffffff", "w": "#e0dccc"}); return p.im

def eb_ink():
    p = Px(8, 8)
    p.patch(0, 0, ["..OOOO..", ".OKKKKO.", "OKhKKKKO", "OKKKKKKO", "OKKKKKKO", "OKKKKKKO", ".OKKKKO.", "..OOOO.."], {"O": O, "K": "#3a2a4a", "h": "#8a7aaa"})
    return p.im

def eb_spine():
    p = Px(8, 3); p.patch(0, 0, [".OOOOO..", "OSSSSSOO", ".OOOOO.."], {"O": O, "S": "#e8c070"}); return p.im

# The newer kitchens' enemy shots: (rows, palette); every one is outlined like the sushi shots.
EB_SHOTS = {
    "salsa": ([".OOOO..", "ORRWRO.", "ORGRRRO", "ORRRrRO", ".OrRRO.", "..OOO.."], {"R": "#ff4a2a", "r": "#c8281a", "G": "#6cc456", "W": "#fff4e0"}),
    "disc": (["..OOO..", ".OhRRO.", "ORdRRRO", "ORRRdRO", "ORRRRRO", ".ORdRO.", "..OOO.."], {"R": "#d8402a", "d": "#8a1e14", "h": "#ff8a6a"}),
    "spice": (["..OO.O.", ".OHHOHO", "OHYHHHO", "OHHHhHO", ".OHhHHO", "OHHHHO.", ".OOOO.."], {"H": "#ff7a2a", "h": "#c83a18", "Y": "#ffd24a"}),
    "noodle": ([".OOO...OOO.", "OYYYO.OYYYO", "OYOYYOYYOYO", "OO.OYYYO.OO", "....OOO...."], {"Y": "#ffe070"}),
    "steam": (["...OO...", ".OOWWOO.", "OWWWWwWO", "OWwWWWWO", ".OWWWWO.", "..OOOO.."], {"O": "#7a8494", "W": "#ffffff", "w": "#d8e0ea"}),
    "frosting": (["..OOOO.", ".OPPWPO", "OPpppPO", "OPpPpPO", "OPPpPPO", ".OPPPO.", "..OOO.."], {"P": "#ff9ac0", "p": "#e06a90", "W": "#ffffff"}),
    "potion": (["..OOO..", "..OkO..", "..OwO..", ".OGGGO.", "OGgGGGO", "OGGGGGO", "OGGGGGO", ".OOOOO."], {"k": "#a86d36", "w": "#c8e8f0", "G": "#3aff8a", "g": "#e0ffe8"}),
}

def eb_shot(kind):
    rows, pal = EB_SHOTS[kind]
    p = Px(len(rows[0]), len(rows)); p.patch(0, 0, rows, dict({"O": O}, **pal)); return p.im

# Ingredients (pickups and the HUD pantry): veggies, greens, protein, sweets, spice.
def ingredient(kind):
    pal = {"O": O, "R": "#ef4b3f", "r": "#b8302a", "G": "#6cc456", "g": "#3f8a32", "B": "#c8784a", "b": "#8a4a2a", "W": "#fff4e0",
           "P": "#ff9ac0", "p": "#e06a90", "Y": "#ffdf5a", "H": "#ff5a2a", "h": "#c83a18", "w": "#ffffff"}
    rows = {"veg": ["....OGO....", "..OOGgGOO..", ".OwRRRRRRO.", "ORwRRRRRRrO", "ORRRRRRRRrO", "ORRRRRRRRrO", "ORRRRRRRrrO", ".OrRRRRRrO.", "..OOOOOOO.."],
            "greens": ["...OOOOO...", "..OGGgGGO..", ".OGGGgGGGO.", "OGGgGgGgGGO", "OGgGGgGGgGO", ".OGGGgGGGO.", "..OGgggGO..", "...OOgOO...", ".....O....."],
            "protein": ["...OOOOO...", "..OBBBBBO..", ".OBwBBBBBO.", ".OBBBBBBbO.", ".OBBBBBbbO.", "..OBBbbbO..", "...OOOWO...", ".....OWWO..", "......OOO.."],
            "sweet": ["....OOO....", "...OYwYO...", "..OPPPPPO..", ".OPwPPPPPO.", ".OPPPPPPpO.", "OWWWWWWWWWO", ".ObWbWbWbO.", ".ObWbWbWbO.", "..OOOOOOO.."],
            "spice": [".......OO..", "......OGO..", ".....OOgO..", "...OOHHOO..", "..OHwHHHO..", ".OHHHHHhO..", ".OHHHHhO...", "OHHHhhO....", ".OOOOO....."]}[kind]
    p = Px(11, 9); p.patch(0, 0, rows, pal)
    return p.im

# The exit-room stove (two frames: the pot lid rattles) and the dishes it cooks.
def stove(f):
    p = Px(28, 26)
    p.box(2, 10, 25, 25, "#5a5a66"); p.rect(3, 11, 24, 12, "#7a7a86"); p.box(6, 15, 21, 23, "#2a2a36")   # body, top edge, oven door
    p.rect(8, 17, 19, 21, "#ff8a2a" if f else "#e0601a"); p.hline(8, 19, 17, "#ffc23d")   # the oven glows
    for x in (5, 22): p.put(x, 13, "#ffdf5a")   # knobs
    lid = 1 if f else 0
    p.box(7, 3, 20, 10, "#b8c2cc"); p.hline(8, 19, 4, "#e8eef4")   # the pot
    p.box(9, 1 - lid, 18, 3 - lid, "#9aa0aa"); p.box(12, 0 - lid, 15, 1 - lid, O) if lid == 0 else p.rect(12, 0, 15, 0, O)
    p.rect(5, 6, 6, 7, O); p.rect(21, 6, 22, 7, O)   # handles
    return p.im

def dish(style, food, top, dots):
    """A served dish: a bowl, a plate or a cake slice, the food in two tones with garnish dots."""
    p = Px(24, 16)
    if style == "bowl":
        p.patch(0, 0, ["......OOOOOOOOOOOO......", "....OOFFTFFFFFFTFFOO....", "..OOFFFFFFDFFFFFFFFFOO..", ".OFFTFFFFFFFFFTFFFDFFFO.",
                       "OOOOOOOOOOOOOOOOOOOOOOOO", "OWWWWWWWWWWWWWWWWWWWWWWO", ".OWwWWWWWWWWWWWWWWWWwWO.", "..OWwwWWWWWWWWWWWWwwWO..", "...OOWwwwwwwwwwwwwwOO...",
                       ".....OOOOOOOOOOOOOO.....", "......OWWWWWWWWWWO......", ".......OOOOOOOOOO......."],
                {"O": O, "F": food, "T": top, "D": dots, "W": "#ffffff", "w": "#c8d4e0"})
    elif style == "cake":
        p.patch(2, 0, ["....OOOOOOOOOOO.....", "..OODTTTDTTTDTTOO...", ".OTTTTTTTTTTTTTTTO..", "OFFFFFFFFFFFFFFFFFO.", "OTTTTTTTTTTTTTTTTTO.",
                       "OFFFFFFFFFFFFFFFFFO.", "OFFFFFFFFFFFFFFFFFO.", "OOOOOOOOOOOOOOOOOOO.", "OWWWWWWWWWWWWWWWWWWO", ".OOOOOOOOOOOOOOOOOO."],
                {"O": O, "F": food, "T": top, "D": dots, "W": "#ffffff"})
    else:   # a plate with a heap on it
        p.patch(0, 2, [".......OOOOOOOOOO.......", ".....OOFFFTFFFTFFOO.....", "....OFFTFFDFFFTFFDFO....", "...OFFFFTFFFFDFFFTFFO...",
                       "OOOOFFFFFFFFFFFFFFFFOOOO", "OWWWOOOOOOOOOOOOOOOOWWWO", "OWwWWWWWWWWWWWWWWWWWWwWO", ".OOwwwwwwwwwwwwwwwwwwOO.", "...OOOOOOOOOOOOOOOOOO..."],
                {"O": O, "F": food, "T": top, "D": dots, "W": "#ffffff", "w": "#c8d4e0"})
    return p.im

DISH_LOOKS = {"tomato_soup": ("bowl", "#e8392f", "#ff7a6a", "#ffffff"), "green_salad": ("plate", "#6cc456", "#a8e080", "#ef4b3f"),
              "mixed_grill": ("plate", "#a05a32", "#c8784a", "#3a2418"), "layer_cake": ("cake", "#ffe0b0", "#ff9ac0", "#ef4b3f"),
              "inferno_chili": ("bowl", "#b8281f", "#ff5a2a", "#ffdf5a"), "salsa": ("bowl", "#e8392f", "#6cc456", "#fff4e0"),
              "ramen": ("bowl", "#f2d070", "#fff4c0", "#6cc456"), "stir_fry": ("plate", "#c8784a", "#6cc456", "#ffdf5a"),
              "bbq": ("plate", "#7a3a1e", "#a05a32", "#ffdf5a"), "kimchi": ("bowl", "#ff7a4a", "#ffb080", "#6cc456"),
              "taco": ("plate", "#ffcf5a", "#a05a32", "#6cc456"), "pudding": ("cake", "#ffe07a", "#a0602a", "#fff4e0"),
              "matcha": ("cake", "#a8e080", "#e8f8d0", "#ff9ac0"), "stew": ("bowl", "#8a6a4a", "#b8946a", "#6cc456")}

# ---------------------------------------------------------------- the lobby's stations (anchor: bottom centre)
WOOD, WOOD_D, WOOD_L = "#b37a46", "#8a5a32", "#d29a62"
CLEAR = (0, 0, 0, 0)

def st_chefs():   # a chalkboard on an easel with three chef hats drawn on it
    p = Px(30, 36)
    p.box(5, 20, 8, 35, WOOD_D); p.box(21, 20, 24, 35, WOOD_D); p.box(8, 29, 21, 31, WOOD)
    p.box(0, 0, 29, 23, WOOD); p.hline(1, 28, 1, WOOD_L); p.box(2, 2, 27, 21, "#2f4a3a", WOOD_D)
    hat = [".WWW.", "WWWWW", "WWWWW", ".WWW.", ".W.W."]
    for x in (5, 12, 19): p.patch(x, 5, hat, {"W": "#e8f0e8"})
    p.hline(5, 24, 14, "#b8d0b8"); p.hline(5, 17, 17, "#b8d0b8")
    p.patch(21, 16, ["Y.Y", ".Y.", "Y.Y"], {"Y": "#ffcf4a"})
    return p.im

def st_wardrobe():   # a coat stand with an apron and a chef's hat on its hooks
    p = Px(26, 40)
    p.box(11, 3, 14, 37, WOOD); p.vline(12, 4, 36, WOOD_L)
    p.box(5, 35, 20, 39, WOOD_D); p.box(9, 0, 16, 4, WOOD_L)
    p.hline(6, 19, 7, O); p.put(5, 6, O); p.put(20, 6, O)
    p.box(2, 8, 11, 27, "#ef4b3f"); p.rect(3, 9, 10, 10, "#ff8a7a"); p.box(4, 16, 9, 21, "#ffcf4a", "#c8901e")   # apron with a pocket
    p.vline(4, 6, 8, O); p.vline(9, 6, 8, O)
    p.patch(14, 7, ["..OOOO..", ".OWWWWO.", "OWWWWWWO", "OWWWWWWO", ".OWWWWO.", ".OwwwwO.", ".OOOOOO."], {"O": O, "W": "#ffffff", "w": "#d8d0e0"})
    return p.im

def st_pets():   # a woven pet bed with a cushion and a toy bone
    p = Px(32, 22)
    p.box(1, 9, 30, 21, "#c08850")
    for y in range(11, 21, 3):
        for x in range(3, 29, 4): p.put(x + (y // 3) % 2 * 2, y, "#8a5a30")
    p.box(3, 5, 28, 11, "#ff8ad8"); p.hline(5, 26, 6, "#ffc0e8")
    for (x, y) in ((1, 9), (30, 9), (1, 21), (30, 21), (3, 5), (28, 5)): p.put(x, y, CLEAR)
    p.patch(18, 0, ["OO...OO", "OWOOOWO", ".OWWWO.", "OWOOOWO", "OO...OO"], {"O": O, "W": "#fff4e0"})
    return p.im

def st_kitchen():   # a tool chest with a hammer and a star on top
    p = Px(28, 32)
    p.box(2, 9, 25, 31, "#4f8fbf"); p.hline(3, 24, 10, "#7fb8e0")
    for y in (13, 19, 25):
        p.box(4, y, 23, y + 4, "#3a6f9a"); p.hline(11, 16, y + 2, "#dfe5ec")
    p.box(3, 4, 16, 6, WOOD); p.box(14, 0, 19, 9, "#9aa0aa"); p.hline(15, 18, 1, "#d0d4da")
    p.patch(20, 2, ["..Y..", ".YYY.", "YYYYY", ".Y.Y."], {"Y": "#ffcf4a"})
    return p.im

def st_codex():   # a reading stand with a big open book
    p = Px(28, 34)
    p.box(11, 15, 16, 31, WOOD_D); p.box(5, 30, 22, 33, WOOD_D)
    p.box(1, 11, 26, 16, WOOD); p.hline(2, 25, 12, WOOD_L)
    p.box(2, 2, 13, 12, "#fff4e0"); p.box(13, 2, 25, 12, "#fff4e0"); p.hline(2, 25, 13, "#ef4b3f")
    for y in (5, 7, 9): p.hline(4, 11, y, "#b8a8a0")
    p.patch(16, 4, ["..OO..", ".ORRO.", "ORRRRO", "ORWWRO", "ORRRRO", ".OOOO."], {"O": O, "R": "#ef4b3f", "W": "#fff4e0"})   # a ketchup page
    return p.im

def st_trophies():   # a shelf of gold cups and medals
    p = Px(28, 36)
    p.box(0, 2, 27, 35, WOOD_D); p.rect(2, 4, 25, 33, "#5a3a22")
    p.box(1, 17, 26, 19, WOOD); p.box(1, 32, 26, 35, WOOD)
    cup = [".OOOOO.", "OYYYYYO", "OYyYYYO", ".OYYYO.", "..OYO..", ".OYYYO.", "OOOOOOO"]
    p.patch(4, 10, cup, {"O": O, "Y": "#ffcf4a", "y": "#fff4c0"}); p.patch(15, 9, [".OOOOO.", "OYYYYYO"] + cup[1:], {"O": O, "Y": "#d8dce8", "y": "#ffffff"})
    for x, col in ((5, "#ef4b3f"), (12, "#4fb3ff"), (19, "#6cc456")):
        p.vline(x + 2, 21, 24, col); p.patch(x, 25, [".OOO.", "OYYYO", "OYYYO", ".OOO."], {"O": O, "Y": "#ffcf4a"})
    return p.im

def st_bench():   # a sturdy workbench: a vice, gears, a screwdriver and a blaster half built
    p = Px(46, 30)
    p.box(3, 14, 7, 29, WOOD_D); p.box(38, 14, 42, 29, WOOD_D); p.box(7, 22, 38, 25, WOOD_D)
    p.box(16, 17, 28, 22, "#ef4b3f"); p.hline(17, 27, 18, "#ff8a7a"); p.hline(20, 24, 17, O)   # a toolbox below
    p.box(0, 9, 45, 15, WOOD); p.hline(1, 44, 10, WOOD_L); p.hline(1, 44, 14, WOOD_D)
    p.box(2, 3, 10, 9, "#7a7a86"); p.rect(4, 1, 5, 3, "#9aa0aa"); p.rect(7, 1, 8, 3, "#9aa0aa")   # the vice
    p.patch(14, 2, [".OOOOOOOO..", "ORRRRRRRROO", "ORWWRRRRRRO", "ORRRRRRRROO", ".OOOOOOOO.."], {"O": O, "R": "#e8392f", "W": "#ffc0b0"})
    gear = [".O.O.", "OGGGO", ".GOG.", "OGGGO", ".O.O."]
    p.patch(29, 3, gear, {"O": O, "G": "#9aa0aa"}); p.patch(34, 5, gear, {"O": O, "G": "#ffcf4a"})
    p.hline(38, 41, 7, "#ffc23d"); p.hline(42, 44, 7, "#9aa0aa")
    return p.im

def slot():
    p = Px(30, 42)
    p.box(1, 0, 28, 5, "#ffc23d")
    p.box(1, 4, 28, 41, "#c0392b"); p.rect(2, 5, 3, 40, "#d8503e"); p.rect(26, 5, 27, 40, "#9a2a1e")
    p.box(3, 10, 26, 22, "#fff4e0")   # the reel window
    for x in (10, 18): p.vline(x, 11, 21, "#d8ccb8")
    p.box(6, 27, 23, 33, "#7a2a1e"); p.hline(9, 20, 30, "#1b1420")   # coin tray
    return p.im

def slot_sym(kind):
    pal = {"R": "#ef4b3f", "G": "#3a7a2a", "Y": "#ffc23d", "y": "#e3a91c", "B": "#4fc3ff", "O": O}
    rows = {"cherry": ["...G..", "..G.G.", ".G...G", "RR..RR", "RR..RR", "......"],
            "coin": [".OOOO.", "OYYYYO", "OYyyYO", "OYyyYO", "OYYYYO", ".OOOO."],
            "heart": [".RR.RR", "RRRRRR", "RRRRRR", ".RRRR.", "..RR..", "......"],
            "bolt": ["...BB.", "..BB..", ".BBBB.", "..BB..", ".BB...", "BB...."],
            "star": ["..Y...", "..Y...", "YYYYY.", ".YYY..", ".Y.Y..", "......"]}[kind]
    p = Px(6, 6); p.patch(0, 0, rows, pal)
    return p.im

EXTRA = {   # key: (builder, anchor x px, anchor y px, frames)
    "bell_stand": (lambda: [bell_stand()], 14, 19), "bell_gold": (lambda: [bell("#ffcf4a", "#c8961e", "#fff4c0")], 11, 13),
    "bell_grey": (lambda: [bell("#9aa0aa", "#6e747e", "#d0d4da")], 11, 13), "altar": (lambda: [altar()], 18, 25),
    "altar_runes": (lambda: [altar_runes()], 18, 25), "pact_flame": (lambda: [pact_flame(0), pact_flame(1)], 6, 15),
    "slot": (lambda: [slot()], 15, 41),
    "station_chefs": (lambda: [st_chefs()], 15, 35), "station_wardrobe": (lambda: [st_wardrobe()], 13, 39),
    "station_pets": (lambda: [st_pets()], 16, 21), "station_kitchen": (lambda: [st_kitchen()], 14, 31),
    "station_codex": (lambda: [st_codex()], 14, 33), "station_trophies": (lambda: [st_trophies()], 14, 35),
    "station_bench": (lambda: [st_bench()], 23, 29),
    **{"ing_" + k: ((lambda k=k: [ingredient(k)]), 5, 4) for k in ("veg", "greens", "protein", "sweet", "spice")},
    "stove": (lambda: [stove(0), stove(1)], 14, 25),
    **{"dish_" + k: ((lambda k=k: [dish(*DISH_LOOKS[k])]), 12, 8) for k in DISH_LOOKS},
    "eb_rice": (lambda: [eb_rice()], 3, 2), "eb_ink": (lambda: [eb_ink()], 4, 4), "eb_spine": (lambda: [eb_spine()], 4, 1),
    **{"eb_" + k: ((lambda k=k: [eb_shot(k)]), len(EB_SHOTS[k][0][0]) // 2, len(EB_SHOTS[k][0]) // 2) for k in EB_SHOTS},
    **{"slot_" + k: ((lambda k=k: [slot_sym(k)]), 3, 3) for k in ("cherry", "coin", "heart", "bolt", "star")},
}

def strip(frames):
    w, h = frames[0].size
    s = Image.new("RGBA", (w * len(frames), h))
    for i, f in enumerate(frames): s.alpha_composite(f, (i * w, 0))
    return s

def build():
    out = {}
    for th in TH:
        for ab in (0, 1):
            for v in range(3): out["tile_%s_floor%d_%d" % (th, ab, v)] = floor(th, ab, v)
        out["tile_%s_wall" % th] = wall(th)
        out["tile_%s_wallface" % th] = wallfront(th, -1)
        for v in range(4):
            out["tile_%s_wallfront_%d" % (th, v)] = wallfront(th, v)
            out["tile_%s_counter_%d" % (th, v)] = counter(th, v)
    out["prop_crate"] = crate(); out["prop_sack"] = sack()
    for kind in ("room", "treasure", "boss"):
        out["chest_" + kind] = chest(kind, 0)
        out["chest_%s_open" % kind] = strip([chest(kind, i) for i in range(6)])
    out["hatch"] = hatch(); out["cloche"] = cloche(False); out["cloche_open"] = cloche(True)
    out["shop_stand"] = shop_stand(); out["vendor"] = strip([vendor(i) for i in range(3)])
    return out

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    out = build()
    xpath = os.path.join(OUT, "extra.json")
    extra = json.load(open(xpath)) if os.path.exists(xpath) else {}   # merge: weapons.py keeps its keys here too
    for k, im in out.items():
        if k not in MAN:   # a kitchen added after the baked art: no manifest entry, so Art finds it in extra.json
            extra[k] = {"w": im.width * 2, "h": im.height * 2, "ox": 0, "oy": 4 if "_counter_" in k else 0, "frames": 1, "fps": 6}
            MAN[k] = {"frames": 1, "w": im.width * 2}
            im.save(os.path.join(OUT, k + ".png")); continue
        m = MAN[k]; want = (int(float(m["w"]) / 2) * int(m["frames"]), int(float(m["h"]) / 2))
        if im.size != want: raise SystemExit("%s is %s, the game expects %s" % (k, im.size, want))
        im.save(os.path.join(OUT, k + ".png"))
    for k, (fn, ax, ay) in EXTRA.items():
        fr = fn()
        strip(fr).save(os.path.join(OUT, k + ".png"))
        extra[k] = {"w": fr[0].width * 2, "h": fr[0].height * 2, "ox": ax * 2, "oy": ay * 2, "frames": len(fr), "fps": 6}
        out[k] = fr[0]; MAN[k] = {"frames": 1, "w": fr[0].width * 2}
    json.dump(extra, open(xpath, "w"), indent=1)
    if len(sys.argv) > 1:
        S = 4; ks = list(out)
        W = 14 * (52 * S // 2 + 8); rows = (len(ks) + 13) // 14
        sheet = Image.new("RGBA", (W, rows * (50 * S // 2 + 12) + 20), (60, 50, 60, 255))
        for i, k in enumerate(ks):
            im = out[k]
            if MAN[k]["frames"] > 1: im = im.crop((0, 0, int(float(MAN[k]["w"]) / 2), im.height))
            sc = S if im.width <= 30 else 2
            im = im.resize((im.width * sc, im.height * sc), Image.NEAREST)
            sheet.alpha_composite(im, ((i % 14) * (52 * S // 2 + 8) + 4, (i // 14) * (50 * S // 2 + 12) + 8))
        sheet.save(sys.argv[1])
    print("exported", len(out))
