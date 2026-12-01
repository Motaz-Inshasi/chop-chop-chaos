"""Pixel-art pets, hand-drawn as text (one letter per colour, '.' empty), facing right. Each pet has an "idle"
frame and a "move" frame (flapping chick, stepping cat, wings down for the bee, stepping turtle); Shelly also has
"block" (her shell flashing). Run `python -I tools/pixel/pets.py [preview.png]` -> godot/assets/pixel/pets/."""
import os, sys
from PIL import Image, ImageColor

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "godot", "assets", "pixel", "pets")
BASE = {"O": "#1b1420", "W": "#dff3ff"}

P = {
    "peep": {
        "pal": {"Y": "#ffe25a", "y": "#f5bf28", "B": "#ff9a2a", "n": "#ff8fa0"},
        "idle": [".....O.O.......", "......O........", "...OOOOOO......", "..OYYYYYYO.....", ".OYYYYYOYYO....", ".OYyyYYYYYYOOO.",
                 ".OyyyyYYnYYOBBO", ".OyyyYYYYYYOOO.", ".OYYYYYYYYYO...", "..OYYYYYYYO....", "...OOOOOOO.....", "....B..B.......", "...BB.BB......."],
        "move": [".....O.O.......", "......O........", "...OOOOOO......", "..OYYYYYYO.....", ".OyyYYYOYYO....", "OyyyYYYYYYYOOO.",
                 ".OyYYYYYnYYOBBO", ".OYYYYYYYYYOOO.", ".OYYYYYYYYYO...", "..OYYYYYYYO....", "...OOOOOOO.....", ".....B..B......", "....BB.BB......"],
    },
    "whisk": {
        "pal": {"C": "#f2a65a", "c": "#c9773a", "n": "#ff7a9a"},
        "idle": [".............O...O.", "............OCO.OCO", ".O..........OCCOCCO", "OCO........OCCCCCCO", "OCO........OCOCCOCO", ".OCO.......OCCCCnCO",
                 "..OCOOOOOOOOCCCCCO.", "...OCCcCCcCCcCCCO..", "...OCCcCCcCCcCCCO..", "...OCCCCCCCCCCCCO..", "....OCOOOOOOOCO....", "....OCO.....OCO....",
                 "....OOO.....OOO...."],
        "move": [".............O...O.", "............OCO.OCO", ".O..........OCCOCCO", "OCO........OCCCCCCO", "OCO........OCOCCOCO", ".OCO.......OCCCCnCO",
                 "..OCOOOOOOOOCCCCCO.", "...OCCcCCcCCcCCCO..", "...OCCcCCcCCcCCCO..", "...OCCCCCCCCCCCCO..", "...OCOOOOOOOOOCO...", "...OCO.......OCO...",
                 "...OOO.......OOO..."],
    },
    "buzz": {
        "pal": {"Y": "#ffcf4a", "y": "#e0a820"},
        "idle": ["...OOO..OOO...", "..OWWWOOWWWO..", "..OWWWWOWWWO..", "...OOOOOOOO...", "..OYYOYYOYYYO.", "OOYYYOYYOYOYYO",
                 ".OYYYOYYOYYYYO", "..OyYOyYOYYYO.", "...OOOOOOOOO.."],
        "move": ["..............", "..............", "..OWWWOOWWWO..", "...OOOOOOOO...", "..OYYOYYOYYYO.", "OOYYYOYYOYOYYO",
                 ".OYYYOYYOYYYYO", "..OyYOyYOYYYO.", "...OOOOOOOOO.."],
    },
    "shelly": {
        "pal": {"G": "#6cc456", "g": "#4e9a3a", "R": "#3f8a32", "S": "#b5d67a"},
        "idle": ["....OOOOOOO........", "...OGGgGGGGO.......", "..OGgggGGgGGO......", ".OGGgGGGgggGGO.OOO.", ".OGGGGGgGGGGGOOSSSO",
                 "ORRRRRRRRRRRROOSOSO", ".OSSOOOOOOOSSOOSSSO", ".OSSO......OSSO.OOO", "..OO........OO....."],
        "move": ["....OOOOOOO........", "...OGGgGGGGO.......", "..OGgggGGgGGO......", ".OGGgGGGgggGGO.OOO.", ".OGGGGGgGGGGGOOSSSO",
                 "ORRRRRRRRRRRROOSOSO", ".OSSOOOOOOOSSOOSSSO", "..OSSO....OSSO..OOO", "...OO......OO......"],
    },
}
P["shelly"]["block"] = [r.replace("G", "L").replace("g", "l") for r in P["shelly"]["idle"]]
P["shelly"]["pal"].update({"L": "#e8fff0", "l": "#b8f0c8"})

def sprite(rows, pal, name):
    w = len(rows[0])
    bad = [i for i, r in enumerate(rows) if len(r) != w]
    if bad: raise SystemExit("%s: row widths differ at %s (want %d)" % (name, bad, w))
    miss = sorted({ch for r in rows for ch in r if ch != "." and ch not in pal})
    if miss: raise SystemExit("%s: no colour for %s" % (name, miss))
    im = Image.new("RGBA", (w, len(rows)))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch != ".": im.putpixel((x, y), ImageColor.getrgb(pal[ch]) + (255,))
    return im

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    shown = []
    for pid, v in P.items():
        pal = {**BASE, **v["pal"]}
        for fr in ("idle", "move", "block"):
            if fr in v:
                im = sprite(v[fr], pal, pid + " " + fr); im.save(os.path.join(OUT, "%s_%s.png" % (pid, fr))); shown.append(im)
    if len(sys.argv) > 1:
        S = 8
        W = sum(t.width * S + 16 for t in shown) + 16; H = max(t.height for t in shown) * S + 32
        sheet = Image.new("RGBA", (W, H), (217, 207, 192, 255)); x = 16
        for t in shown: sheet.alpha_composite(t.resize((t.width * S, t.height * S), Image.NEAREST), (x, H - 16 - t.height * S)); x += t.width * S + 16
        sheet.save(sys.argv[1])
    print("exported", len(shown))
