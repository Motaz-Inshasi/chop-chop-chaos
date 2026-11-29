"""Turns the AI character art in art_src/ai/ into the game's sprite strips.

Each source is one 1024px image of a character on a flat light background. It is cut out (flood fill from the
border), then every strip the game already uses for that character (godot/assets/sprites/manifest.json) is
redrawn with that cutout: same cell size, same anchor, same height and feet position as the old frame 0, with the
motion made by squash, bob, tilt and tint (one drawing per character, so no hand-drawn frames).

    python -I tools/art/ai_sprites.py            # every source present in art_src/ai
    python -I tools/art/ai_sprites.py chef_rosa  # just these
"""
import json, math, sys
from collections import deque
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / 'art_src' / 'ai'
SPR = ROOT / 'godot' / 'assets' / 'sprites'
SC = 2  # strips are drawn at 2x


def cutout(path, tol=28):
    rgb = np.asarray(Image.open(path).convert('RGB')).astype(np.int16)
    h, w, _ = rgb.shape
    bg = np.median(np.concatenate([rgb[0], rgb[-1], rgb[:, 0], rgb[:, -1]]), axis=0)
    near = np.abs(rgb - bg).max(axis=2) <= tol
    seen = np.zeros((h, w), bool)
    q = deque()
    for y in range(h):
        for x in (0, w - 1):
            if near[y, x] and not seen[y, x]: seen[y, x] = True; q.append((y, x))
    for x in range(w):
        for y in (0, h - 1):
            if near[y, x] and not seen[y, x]: seen[y, x] = True; q.append((y, x))
    while q:
        y, x = q.popleft()
        for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= ny < h and 0 <= nx < w and not seen[ny, nx] and near[ny, nx]:
                seen[ny, nx] = True; q.append((ny, nx))
    alpha = Image.fromarray(np.where(seen, 0, 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3))
    im = Image.open(path).convert('RGBA'); im.putalpha(alpha)
    return im.crop(im.getbbox())


def tint(im, col, k):
    if k <= 0: return im
    a = np.asarray(im).astype(np.float32)
    a[..., :3] = a[..., :3] * (1 - k) + np.array(col, np.float32) * k
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def grey(im, k):
    if k <= 0: return im
    r, g, b, al = im.split()
    return Image.merge('RGBA', (*ImageEnhance.Color(Image.merge('RGB', (r, g, b))).enhance(1 - k).split(), al))


BOXES = Path(__file__).with_name('old_boxes.json')


def old_frame_box(name, m, boxes):
    """Height and feet (bottom centre) of the old hand-drawn frame 0, in 2x pixels inside its cell. Measured the
    first time a strip is replaced and kept in old_boxes.json, so re-running never measures its own output."""
    if name not in boxes:
        im = Image.open(SPR / f'{name}.png').convert('RGBA').crop((0, 0, m['w'] * SC, m['h'] * SC))
        bb = im.getbbox() or (0, 0, m['w'] * SC, m['h'] * SC)
        boxes[name] = [bb[3] - bb[1], (bb[0] + bb[2]) / 2, bb[3]]
    return boxes[name]


def motion(state, i, n, boss=False):
    """(scale x, scale y, degrees, dx, dy, tint colour, tint amount, grey) for frame i of n. dx/dy in 2x px."""
    t = i / n
    k = i / max(1, n - 1)
    s = math.sin(t * math.tau)
    if state in ('idle',) or (boss and state.startswith('boss')):
        amp = 0.02 if not boss else 0.025
        return 1 - amp * s * 0.6, 1 + amp * s, 0, 0, 0, None, 0, 0
    if state == 'walk':
        return 1, 1 + 0.03 * math.sin(t * 2 * math.tau), 4 * s, 0, -abs(math.sin(t * math.tau)) * 7, None, 0, 0
    if state in ('wind', 'flex', 'aim', 'cry', 'fuse', 'shake'):
        jit = (2.5 if state == 'shake' else 1.5) * k * (1 if i % 2 else -1)
        col, amt = ((255, 60, 40), 0.35 * k * (0.5 + 0.5 * math.cos(i * 2.2))) if state == 'fuse' else (None, 0)
        if state == 'cry': col, amt = (120, 170, 255), 0.12 * k
        return 1 + 0.08 * k, 1 - 0.1 * k, 0, jit, 0, col, amt, 0
    if state == 'charge':
        return 1.1, 0.95, 12, 0, 0, None, 0, 0
    if state == 'hop':
        return 1 - 0.06 * math.sin(math.pi * k), 1 + 0.08 * math.sin(math.pi * k), 0, 0, -math.sin(math.pi * k) * 16, None, 0, 0
    if state == 'pounce':
        return 1 + 0.15 * k, 1 - 0.08 * k, 8 * k, 0, 0, None, 0, 0
    if state == 'stun':
        return 1, 1, 12 * s, 0, 0, (200, 200, 255), 0.15, 0.3
    if state == 'blink':
        return 1, 1, 0, 0, 0, None, 0, 0
    if state == 'ko':
        return 1, 1, 90, 0, 0, (60, 40, 70), 0.2, 0.45
    if state == 'p2':
        return 1.04 - 0.02 * s, 1.04 + 0.03 * s, 0, (1.5 if i % 2 else -1.5), 0, (255, 40, 20), 0.28, 0
    if state == 'dash':
        return 1.12, 0.94, 15, 0, 0, (255, 120, 40), 0.15, 0
    return 1, 1, 0, 0, 0, None, 0, 0


def strip(name, m, src, state, boxes, boss=False):
    n, cw, ch = m['frames'], m['w'] * SC, m['h'] * SC
    height, fx, fy = old_frame_box(name, m, boxes)
    base_h = height * (1.04 if not boss else 1.0)
    base = src.resize((max(1, round(src.width * base_h / src.height)), max(1, round(base_h))), Image.LANCZOS)
    out = Image.new('RGBA', (cw * n, ch))
    for i in range(n):
        sx, sy, deg, dx, dy, col, amt, gk = motion(state, i, n, boss)
        f = base.resize((max(1, round(base.width * sx)), max(1, round(base.height * sy))), Image.LANCZOS)
        f = grey(tint(f, col, amt) if col else f, gk)
        cell = Image.new('RGBA', (cw, ch))
        if deg == 90:  # knocked out: lying on the floor
            f = f.rotate(90, expand=True, resample=Image.BICUBIC)
            cell.alpha_composite(f, (int(fx - f.width / 2 + dx), int(fy - f.height + dy)))
        else:
            # rotate about the feet: pad so the feet sit at the image centre, rotate, then place the centre on them
            pad = Image.new('RGBA', (f.width * 2, f.height * 2))
            pad.alpha_composite(f, (f.width // 2, 0))
            pad = pad.rotate(-deg, center=(f.width, f.height), resample=Image.BICUBIC)
            cell.alpha_composite(pad, (int(fx - f.width + dx), int(fy - f.height + dy)))
        out.alpha_composite(cell, (i * cw, 0))
    out.save(SPR / f'{name}.png')


def main():
    man = json.loads((SPR / 'manifest.json').read_text())
    only = set(sys.argv[1:])
    boxes = json.loads(BOXES.read_text()) if BOXES.exists() else {}
    done = []
    for src_path in sorted(SRC.glob('*.png')):
        sid = src_path.stem  # chef_gusto, enemy_tomato, boss_cabbage
        if only and sid not in only: continue
        src = cutout(src_path)
        kind, _, who = sid.partition('_')
        if kind == 'chef':
            names = [f'chef_{who}_{s}' for s in ('idle', 'walk', 'blink', 'ko')]
            jobs = [(nm, nm.rsplit('_', 1)[1], False) for nm in names if nm in man]
        elif kind == 'enemy':
            jobs = [(nm, nm[len(sid) + 1:], False) for nm in man if nm.startswith(sid + '_')]
        elif kind == 'boss':
            jobs = [(nm, 'p2' if nm.endswith('_p2') else 'dash' if nm.endswith('_dash') else 'idle', True)
                    for nm in man if nm == sid or nm.startswith(sid + '_')]
        else:
            continue
        for nm, state, boss in jobs:
            strip(nm, man[nm], src, state, boxes, boss); done.append(nm)
    BOXES.write_text(json.dumps(boxes, indent=1, sort_keys=True))
    print(len(done), 'strips:', ' '.join(done))


if __name__ == '__main__':
    main()
