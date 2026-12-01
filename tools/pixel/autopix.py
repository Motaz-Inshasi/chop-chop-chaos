"""Turn the baked flat-colour sprites (weapons, shots, pickups...) into pixel art on the game's pixel grid:
1 art pixel = 2 game units = 4 baked pixels. Each pixel takes the main colour of its 4x4 block (dark ink wins
when a block is mostly outline), then every sprite gets a 1px ink outline like the hand-drawn art.
Only the given prefixes are converted, so hand-drawn sprites (rooms.py) are left alone.
usage: python -I tools/pixel/autopix.py <prefix>[,<prefix>...] [preview.png]"""
import json, os, sys
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "godot", "assets", "sprites")
OUT = os.path.join(ROOT, "godot", "assets", "pixel", "sprites")
MAN = json.load(open(os.path.join(SRC, "manifest.json")))
INK = np.array([27, 20, 32])

def frame_px(fr):
    """fr: HxWx4 uint8 baked frame (4 baked px per art px) -> pixel frame."""
    H, W = fr.shape[0] // 4, fr.shape[1] // 4
    out = np.zeros((H, W, 4), np.uint8)
    for j in range(H):
        for i in range(W):
            b = fr[j * 4:(j + 1) * 4, i * 4:(i + 1) * 4].reshape(-1, 4).astype(int)
            op = b[b[:, 3] > 110]
            if len(op) < 6: continue
            dark = op[op[:, :3].sum(axis=1) < 130]
            if len(dark) >= 11: out[j, i, :3] = INK; out[j, i, 3] = 255; continue
            light = op[op[:, :3].sum(axis=1) >= 130]
            if len(light) == 0: light = op
            q = (light[:, :3] // 24)
            keys, inv, cnt = np.unique(q, axis=0, return_inverse=True, return_counts=True)
            top = cnt.argmax()
            out[j, i, :3] = light[inv.ravel() == top][:, :3].mean(axis=0).round()
            out[j, i, 3] = 255
    a = out[..., 3] > 0
    ring = np.zeros_like(a)
    ring[1:, :] |= a[:-1, :]; ring[:-1, :] |= a[1:, :]; ring[:, 1:] |= a[:, :-1]; ring[:, :-1] |= a[:, 1:]
    ring &= ~a
    out[ring, :3] = INK; out[ring, 3] = 255
    return out

def convert(key):
    m = MAN[key]; n = int(m["frames"]); fw = int(float(m["w"]) * 2); fh = int(float(m["h"]) * 2)
    src = np.asarray(Image.open(os.path.join(SRC, key + ".png")).convert("RGBA"))
    frames = [frame_px(src[:fh, f * fw:(f + 1) * fw]) for f in range(n)]
    return Image.fromarray(np.concatenate(frames, axis=1))

if __name__ == "__main__":
    prefixes = tuple(sys.argv[1].split(","))
    keys = [k for k in sorted(MAN) if k.startswith(prefixes)]
    os.makedirs(OUT, exist_ok=True)
    made = []
    for k in keys:
        im = convert(k); im.save(os.path.join(OUT, k + ".png")); made.append((k, im))
    if len(sys.argv) > 2:
        S = 4; cols = 12; cw = 30 * S
        rows = (len(made) + cols - 1) // cols
        sheet = Image.new("RGBA", (cols * cw, rows * cw), (60, 50, 60, 255))
        for i, (k, im) in enumerate(made):
            f = im.crop((0, 0, int(float(MAN[k]["w"]) / 2), im.height))
            sc = max(1, min(S, (cw - 8) // max(f.width, f.height)))
            f = f.resize((f.width * sc, f.height * sc), Image.NEAREST)
            sheet.alpha_composite(f, ((i % cols) * cw + (cw - f.width) // 2, (i // cols) * cw + (cw - f.height) // 2))
        sheet.save(sys.argv[2])
    print("converted", len(made))
