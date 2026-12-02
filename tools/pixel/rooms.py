"""Pixel-art room tiles and props. Every image here replaces the baked sprite of the same key (same size and
anchor at 1 art pixel per 2 game units), so Art.draw picks it up wherever the game draws that key.
Tiles are built from per-kitchen palettes with small hand-written patches (signs, jars, ovens, candles, pots).
Run `python -I tools/pixel/rooms.py [preview.png]` -> godot/assets/pixel/sprites/<key>.png."""
import json, os, random, sys, zlib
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

FONT = {"E": ["###", "#..", "##.", "#..", "###"], "A": [".#.", "#.#", "###", "#.#", "#.#"], "T": ["###", ".#.", ".#.", ".#.", ".#."]}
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
}

def floor(th, ab, var):
    base, shade, light, mark = TH[th]["fa" if ab == 0 else "fb"]
    p = Px(24, 24); p.rect(0, 0, 23, 23, base)
    if th != "sushi":   # tile edges (the sushi boards run on from tile to tile)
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
    elif var == 2:
        p.speck(6, mark, seed + 9, 3, 3, 20, 20)
    return p.im

def wall(th):
    top, face, dark, trim = TH[th]["wall"]
    p = Px(24, 24); p.rect(0, 0, 23, 23, top)
    p.speck(4, face, zlib.crc32(th.encode()) & 0xfff)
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
    else:   # banquet: gold rail, candle sconce
        p.rect(0, 0, 23, 10, top); p.hline(0, 23, 11, trim); p.hline(0, 23, 12, "#c8901e"); p.rect(0, 19, 23, 23, dark)
        if var in (1, 3):
            p.patch(10, 2, ["..Y..", ".YOY.", "..W..", "..W..", "..W..", "YYYYY", ".YYY."], {"Y": "#ffcf5a", "O": "#ff8a2a", "W": "#fff4e0"})
    return p.im

def counter(th, var):
    t = TH[th]
    p = Px(24, 28)
    p.box(0, 2, 23, 27, t["cfront"]); p.rect(1, 3, 22, 13, t["ctop"]); p.hline(1, 22, 14, t["cdark"]); p.rect(1, 24, 22, 26, t["cdark"])
    if th == "sushi" and var < 2: pass   # the sushi bar has its own things on these two (below)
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
    return p.im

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
