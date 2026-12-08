"""Evolved mythic weapons: weapon_<id>_evo.png from each mythic's own sprite.

The shape stays; the metal turns gilded crimson (a luminance ramp: ink -> deep red -> red -> gold -> white),
a 1 px red aura rings it and a few gold sparkles sit on the rim. Same size and anchor as the base sprite, so
extra.json gets a copy of its entry. Run: python -I tools/pixel/evolve.py
"""
import json, os, sys
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot", "assets", "pixel", "sprites")
MYTHICS = ["katana", "mirror", "pantry", "cookbook", "puppet", "grilled", "brush", "michelin", "yesterday", "drum", "ohio", "fusion", "protein"]
RAMP = [(0.0, (34, 8, 16)), (0.22, (110, 14, 32)), (0.45, (214, 36, 58)), (0.7, (255, 178, 58)), (0.9, (255, 236, 150)), (1.0, (255, 255, 240))]
AURA = (255, 48, 69, 170)
SPARK = (255, 226, 120, 255)


def ramp(v):
    for (a, ca), (b, cb) in zip(RAMP, RAMP[1:]):
        if v <= b:
            k = (v - a) / (b - a) if b > a else 0
            return tuple(round(ca[i] + (cb[i] - ca[i]) * k) for i in range(3))
    return RAMP[-1][1]


def evolve(src):
    w, h = src.size
    px = src.load()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    po = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 40:
                continue
            lum = (0.3 * r + 0.59 * g + 0.11 * b) / 255.0
            po[x, y] = ramp(min(1.0, lum * 1.15)) + (a,)
    solid = {(x, y) for y in range(h) for x in range(w) if px[x, y][3] >= 40}
    rim = []
    for y in range(h):
        for x in range(w):
            if (x, y) in solid:
                continue
            if any((x + dx, y + dy) in solid for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                po[x, y] = AURA
                rim.append((x, y))
    rim.sort(key=lambda q: (q[1] * 31 + q[0] * 17) % 97)   # the same sparkles every export
    for x, y in rim[:: max(1, len(rim) // 5)][:5]:
        po[x, y] = SPARK
    return out


def main():
    meta_path = os.path.join(ROOT, "extra.json")
    meta = json.load(open(meta_path))
    for k in MYTHICS:
        src = Image.open(os.path.join(ROOT, "weapon_%s.png" % k)).convert("RGBA")
        evolve(src).save(os.path.join(ROOT, "weapon_%s_evo.png" % k))
        meta["weapon_%s_evo" % k] = dict(meta["weapon_%s" % k])
    json.dump(meta, open(meta_path, "w"), indent=1)
    if len(sys.argv) > 1:   # a preview sheet: base over evolved, 4x
        sheet = Image.new("RGBA", (38 * 4 * len(MYTHICS), 20 * 4 * 2), (40, 34, 44, 255))
        for i, k in enumerate(MYTHICS):
            for row, name in enumerate(["weapon_%s.png" % k, "weapon_%s_evo.png" % k]):
                im = Image.open(os.path.join(ROOT, name)).convert("RGBA").resize((38 * 4, 20 * 4), Image.NEAREST)
                sheet.alpha_composite(im, (i * 38 * 4, row * 80))
        sheet.save(sys.argv[1])


if __name__ == "__main__":
    main()
