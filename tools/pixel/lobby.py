"""The cursed fridge that stands where the lobby's hatch was: frame 0 shut and humming, frame 1 its door ajar on a
green-violet glow. Keys go into assets/pixel/sprites/extra.json. Run `python -I tools/pixel/lobby.py`."""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from weapons import Px, OUT

def fridge(open_):
    p = Px(30, 44)
    p.rect(2, 2, 27, 42, "#cfd8dc").rect(2, 2, 4, 42, "#eef3f5").rect(25, 2, 27, 42, "#9aa6ad")   # body, lit and shaded edges
    p.rect(2, 15, 27, 16, "#7c868c")                                                          # the freezer seam
    p.rect(22, 5, 23, 12, "#5a6268").rect(22, 19, 23, 30, "#5a6268")                           # handles
    p.rect(4, 39, 8, 43, "#3a3240").rect(21, 39, 25, 43, "#3a3240")                            # feet
    for x, y in ((6, 8), (18, 24), (9, 33), (14, 6)): p.rect(x, y, x + 2, y + 1, "#8bd16a")   # slime drips
    p.rect(7, 9, 7, 13, "#8bd16a").rect(19, 25, 19, 29, "#8bd16a")
    p.rect(10, 20, 17, 27, "#3d2a4a").rect(11, 21, 16, 26, "#7b3fa0").rect(12, 23, 12, 23, "#ffe14d").rect(15, 23, 15, 23, "#ffe14d")  # a cursed sigil eye
    if open_:
        p.rect(4, 17, 24, 38, "#2a0f3a").rect(6, 19, 22, 36, "#5b1f86").rect(9, 22, 19, 33, "#8a4fe0").rect(12, 25, 16, 30, "#b8ff7a")
        p.rect(24, 17, 28, 38, "#cfd8dc").rect(28, 18, 29, 37, "#9aa6ad")                     # the door swung out
    p.outline()
    return p.im

if __name__ == "__main__":
    path = os.path.join(OUT, "extra.json")
    extra = json.load(open(path))
    from PIL import Image
    a, b = fridge(False), fridge(True)
    sheet = Image.new("RGBA", (a.width * 2, a.height)); sheet.alpha_composite(a, (0, 0)); sheet.alpha_composite(b, (a.width, 0))
    sheet.save(os.path.join(OUT, "fridge.png"))
    extra["fridge"] = {"w": a.width * 2, "h": a.height * 2, "ox": a.width, "oy": a.height * 2 - 2, "frames": 2, "fps": 6}
    json.dump(extra, open(path, "w"), indent=1)
    if len(sys.argv) > 1: sheet.resize((sheet.width * 6, sheet.height * 6), Image.NEAREST).save(sys.argv[1])
