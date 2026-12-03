"""The gas canister prop (game: a fight room's prop with kind "gas" blows up when broken, hurting veggies near it).
28x30 like the crate, anchored the same (w 56, h 60, ox 28, oy 56). Key prop_gas goes into assets/pixel/sprites/extra.json.
Run `python -I tools/pixel/gas.py [preview.png]`."""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from weapons import Px, OUT
from PIL import Image

def gas():
    p = Px(28, 30)
    p.ell(8, 5, 19, 10, "#d83a32")                 # domed top
    p.rect(8, 8, 19, 27, "#d83a32")                # body
    p.ell(8, 25, 19, 29, "#a8262a")                # rounded foot
    p.rect(8, 15, 19, 19, "#ffc23d")               # hazard band
    for x in range(8, 20, 4): p.line([(x, 19), (x + 3, 15)], "#2b1d2e")
    p.rect(10, 9, 11, 26, "#ff7a6a")               # shine
    p.rect(12, 1, 15, 5, "#9aa3ad").rect(11, 2, 16, 3, "#c8ccd4")   # valve
    p.outline()
    return p.im

if __name__ == "__main__":
    path = os.path.join(OUT, "extra.json")
    extra = json.load(open(path)) if os.path.exists(path) else {}
    im = gas()
    im.save(os.path.join(OUT, "prop_gas.png"))
    extra["prop_gas"] = {"w": 56, "h": 60, "ox": 28, "oy": 56, "frames": 1, "fps": 6}
    json.dump(extra, open(path, "w"), indent=1)
    if len(sys.argv) > 1: im.resize((28 * 8, 30 * 8), Image.NEAREST).save(sys.argv[1])
