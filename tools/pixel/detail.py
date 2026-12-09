"""Shading pass for the weapon sprites: light falls from above, so each colour gets a lit top edge and a shaded
bottom edge where it meets the ink outline (thin 1px parts stay flat). Run it after weapons.py / autopix.py; a
sprite already shaded (its hash is in detail_done.json) is skipped, so running it twice changes nothing.
usage: python -I tools/pixel/detail.py [preview.png]"""
import glob, hashlib, json, os, sys
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "godot", "assets", "pixel", "sprites")
DONE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "detail_done.json")

def edge(px, w, h, x, y):
    if not (0 <= x < w and 0 <= y < h): return True
    r, g, b, a = px[x, y]
    return a == 0 or r + g + b < 130

def shade(im):
    im = im.convert("RGBA"); src = im.copy(); s = src.load(); px = im.load(); w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = s[x, y]
            if a == 0 or r + g + b < 130: continue
            up, down = edge(s, w, h, x, y - 1), edge(s, w, h, x, y + 1)
            if up and not down: px[x, y] = (r + (255 - r) * 35 // 100, g + (255 - g) * 35 // 100, b + (255 - b) * 35 // 100, a)
            elif down and not up: px[x, y] = (r * 72 // 100, g * 72 // 100, b * 72 // 100, a)
    return im

def digest(path): return hashlib.md5(open(path, "rb").read()).hexdigest()

if __name__ == "__main__":
    done = set(json.load(open(DONE))) if os.path.exists(DONE) else set()
    shown = []
    for f in sorted(glob.glob(os.path.join(OUT, "weapon_*.png"))):
        if digest(f) in done: continue
        im = shade(Image.open(f)); im.save(f); done.add(digest(f)); shown.append(im)
    json.dump(sorted(done), open(DONE, "w"), indent=0)
    print("shaded", len(shown))
    if len(sys.argv) > 1 and shown:
        S = 4; cols = 10; rows = (min(len(shown), 40) + cols - 1) // cols
        sheet = Image.new("RGBA", (cols * (38 * S + 8), rows * (20 * S + 8)), (200, 196, 186, 255))
        for i, t in enumerate(shown[:40]): sheet.alpha_composite(t.resize((t.width * S, t.height * S), Image.NEAREST), ((i % cols) * (38 * S + 8), (i // cols) * (20 * S + 8)))
        sheet.save(sys.argv[1])
