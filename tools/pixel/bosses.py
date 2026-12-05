"""Pixel-art bosses. Big round shapes are drawn as pixel shapes at the real art size (no smoothing: every pixel
is a palette colour), faces, crowns and hats are hand-written text patches on top. Each boss exports
<kind>_idle, <kind>_attack (mouth open), <kind>_p2idle / _p2attack (phase-two colours); Chili Con Carnage adds
fire_a/fire_b (a ring of flames drawn behind him), Le Grand Fromage a separate hat (the wheel rolls, the hat stays up).
Run `python -I tools/pixel/bosses.py [preview.png]` -> godot/assets/pixel/bosses/."""
import os, sys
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

BOSSES = {"cabbage": (cabbage, {"#86cf6a": "#a4e27a", "#b8ec98": "#d4f8b8"}),
          "sundae": (sundae, {"#ffa6c4": "#ff6f9a", "#e07a9c": "#d04870", "#ffd0e0": "#ffa0bc"}),
          "chili": (chili, {"#e8322a": "#ff3b2a", "#c8281f": "#e83020"}),
          "kraken": (kraken, {"#e0607a": "#ff3b5a", "#b8405a": "#c82040", "#ff9aac": "#ff7a90"}),
          "fromage": (fromage, {"#ffe07a": "#ffd65a", "#e8a92a": "#e08a1a", "#c88a1a": "#b86a10"})}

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
