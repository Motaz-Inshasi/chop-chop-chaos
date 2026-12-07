"""Cartoon chef voices: gibberish syllables from a little formant synth (no samples, no internet).

python -I tools/voice/voice.py [outdir]   -> sfx_voice_<chef>_<kind>.wav  (kinds: ult, hurt1, hurt2, down)
Each chef has a pitch, a size (formant scale), a pace and a grain; each line is a list of syllables.
"""
import sys, os
import numpy as np
from scipy.io import wavfile
from scipy.signal import lfilter, fftconvolve

SR = 44100
rng = np.random.default_rng(7)

# vowel formants (F1, F2, F3), adult-ish; a chef's size scales them
VOW = {"a": (760, 1250, 2500), "e": (550, 1800, 2550), "i": (320, 2250, 2950), "o": (560, 880, 2450),
       "u": (340, 850, 2300), "@": (520, 1350, 2450), "ai": None, "ow": None}

# chef: f0 Hz, size (formant x), pace (duration x), grain 0..1 (gruff), vib (vibrato depth), breath
CHEFS = {
    "gusto":  dict(f0=135, size=0.95, pace=1.0, grain=0.15, vib=0.02, breath=0.05),
    "rosa":   dict(f0=290, size=1.17, pace=0.9, grain=0.0, vib=0.03, breath=0.08, tilt=1.3),
    "brutus": dict(f0=88, size=0.84, pace=1.15, grain=0.55, vib=0.01, breath=0.06, tilt=1.0),
    "yuki":   dict(f0=270, size=1.13, pace=0.8, grain=0.0, vib=0.015, breath=0.05, tilt=1.3),
    "nonna":  dict(f0=225, size=1.08, pace=1.1, grain=0.12, vib=0.07, breath=0.12, tilt=1.25),
    "coco":   dict(f0=310, size=1.18, pace=0.95, grain=0.0, vib=0.04, breath=0.1, tilt=1.35),
    "mei":    dict(f0=265, size=1.14, pace=0.78, grain=0.0, vib=0.02, breath=0.05, tilt=1.3),
    "fizz":   dict(f0=165, size=1.02, pace=0.85, grain=0.05, vib=0.03, breath=0.04, nasal=True),
    "pip":    dict(f0=380, size=1.25, pace=0.75, grain=0.0, vib=0.03, breath=0.05, tilt=1.25),
    "tex":    dict(f0=110, size=0.9, pace=1.2, grain=0.35, vib=0.02, breath=0.07, tilt=1.05),
}

# a syllable: (consonant, vowel or (from, to), seconds, pitch from, pitch to, loudness)
ULT = {
    "gusto":  [("h", "a", 0.09, 1.0, 1.1, 0.8), ("h", ("a", "o"), 0.38, 1.25, 1.45, 1.0)],          # "ha-HAAA!"
    "rosa":   [("t", "a", 0.1, 1.0, 1.05, 0.8), ("d", "a", 0.34, 1.3, 1.5, 1.0)],                     # "ta-DAA!"
    "brutus": [("r", ("a", "o"), 0.55, 1.0, 1.3, 1.0)],                                              # "RAAAWR!"
    "yuki":   [("h", ("a", "i"), 0.13, 1.0, 1.1, 0.85), ("y", "a", 0.28, 1.35, 1.2, 1.0)],          # "HAI-YAA!"
    "nonna":  [("m", "a", 0.1, 1.0, 1.05, 0.8), ("m", "a", 0.12, 1.1, 1.1, 0.85), ("m", "i", 0.13, 1.35, 1.3, 1.0), ("", "a", 0.24, 1.2, 0.95, 0.9)],   # "mam-ma MI-a!"
    "coco":   [("", "u", 0.1, 1.0, 1.0, 0.75), ("l", "a", 0.16, 1.3, 1.35, 1.0), ("l", "a", 0.24, 1.15, 0.95, 0.9)],   # "oo-LA-la!"
    "mei":    [("h", "i", 0.08, 1.0, 1.05, 0.8), ("y", "a", 0.3, 1.4, 1.25, 1.0)],                  # "hi-YAH!"
    "fizz":   [("", "e", 0.08, 1.0, 1.05, 0.8), ("r", "e", 0.12, 1.3, 1.35, 0.95), ("k", "a", 0.26, 1.55, 1.7, 1.0)],   # "eu-RE-KA!"
    "pip":    [("w", "a", 0.12, 1.0, 1.1, 0.85), ("h", "u", 0.32, 1.25, 1.6, 1.0)],                 # "wa-HOO!"
    "tex":    [("y", "i", 0.26, 1.1, 1.35, 1.0), ("h", ("a", "o"), 0.3, 1.05, 0.85, 0.9)],          # "YEE-haw!"
}
HURT1 = [("", ("a", "u"), 0.17, 1.15, 0.8, 1.0)]                         # "ow"
HURT2 = [("", "@", 0.08, 1.0, 0.92, 0.9), ("f", "u", 0.1, 0.95, 0.75, 0.7)]   # "uh-oof"
DOWN = [("", "o", 0.14, 1.25, 1.15, 1.0), ("", ("o", "u"), 0.5, 1.1, 0.55, 0.9)]   # "wo-ooooh"


def formants(v, size):
    return np.array(VOW[v]) * size


def resonate(x, f, bw, blk=32):
    """A Klatt resonator (unity gain at 0 Hz, so a cascade keeps a voice's natural tilt) whose centre follows f."""
    out = np.zeros_like(x)
    zi = np.zeros(2)
    for s in range(0, len(x), blk):
        fc = f[s]; b = bw[s] if np.ndim(bw) else bw
        r = np.exp(-np.pi * b / SR)
        a = [1.0, -2 * r * np.cos(2 * np.pi * fc / SR), r * r]
        out[s:s + blk], zi = lfilter([sum(a)], a, x[s:s + blk], zi=zi)
    return out


def smooth(x, sec):
    k = max(1, int(sec * SR))
    return np.convolve(np.pad(x, k, mode="edge"), np.ones(k) / k, "same")[k:-k]


def line(chef, sylls, shout=1.0):
    c = CHEFS[chef]
    segs = []
    for cons, vow, dur, p0, p1, amp in sylls:
        segs.append((cons, vow, dur * c["pace"], p0, p1, amp))
    total = sum(s[2] for s in segs) + 0.08
    n = int(total * SR)
    f0 = np.zeros(n); amp = np.zeros(n); noise = np.zeros(n); hiss = np.zeros(n)
    F = np.zeros((3, n))
    t = 0
    for cons, vow, dur, p0, p1, a in segs:
        m = int(dur * SR)
        k = np.linspace(0, 1, m)
        v0, v1 = (vow, vow) if isinstance(vow, str) else vow
        fa, fb = formants(v0, c["size"]), formants(v1, c["size"])
        for j in range(3): F[j, t:t + m] = fa[j] + (fb[j] - fa[j]) * np.clip(k * 1.4 - 0.2, 0, 1)
        f0[t:t + m] = c["f0"] * (p0 + (p1 - p0) * k)
        env = np.minimum(1, k * dur / 0.025) * np.minimum(1, (1 - k) * dur / 0.06) * a
        cl = int(min(0.06, dur * 0.35) * SR)   # the consonant at the head of the syllable
        if cons in ("t", "d", "k", "p", "b"):
            env[:int(0.022 * SR)] = 0
            b0 = int(0.022 * SR); hiss[t + b0:t + b0 + int(0.012 * SR)] += 0.5 * a
        elif cons in ("h", "f"):
            noise[t:t + cl] += np.linspace(0.9, 0, cl) * a * (0.6 if cons == "h" else 0.3)
            env[:cl] *= np.linspace(0.15, 1, cl)
            if cons == "f": hiss[t:t + cl] += np.linspace(0.4, 0, cl) * a
        elif cons in ("m", "n"):
            env[:cl] *= 0.4; F[0, t:t + cl] = 260 * c["size"]
        elif cons in ("w", "y", "l", "r"):
            g = formants({"w": "u", "y": "i", "l": "e", "r": "@"}[cons], c["size"])
            for j in range(3): F[j, t:t + cl] = g[j] + (F[j, t + cl] - g[j]) * np.linspace(0, 1, cl)
            if cons == "r": F[2, t:t + cl] *= 0.75
        amp[t:t + m] = np.maximum(amp[t:t + m], env)
        t += m
    for j in range(3): F[j, t:] = F[j, t - 1]   # the tail rings out on the last vowel (0 Hz would pile up a thump)
    f0[t:] = f0[t - 1]
    for j in range(3): F[j] = smooth(F[j], 0.018)   # mouths glide, they don't jump
    f0 = smooth(f0, 0.03)
    # vibrato that grows in, and a slow wander (jitter)
    tt = np.arange(n) / SR
    f0 = f0 * (1 + c["vib"] * np.sin(2 * np.pi * 5.6 * tt) * np.clip(tt * 2.5, 0, 1))
    f0 *= 1 + (0.006 + 0.02 * c["grain"]) * smooth(rng.standard_normal(n), 0.012) * 9
    ph = np.cumsum(2 * np.pi * f0 / SR)
    # the voice source: band-limited harmonics with a glottal tilt (soft voices fall off faster; a shout is brighter)
    tilt = c.get("tilt", 1.15) - 0.35 * (shout - 1.0)
    src = np.zeros(n)
    for h in range(1, 60):
        src += np.where(h * f0 < SR / 2.3, np.sin(h * ph) / h ** tilt, 0)
    src /= np.max(np.abs(src))
    if c["grain"] > 0:   # gruff: every other pulse a bit weaker (a growl), plus rasp
        src *= 1 + c["grain"] * 0.45 * np.sin(ph * 0.5)
    pulse = 0.5 + 0.5 * np.cos(ph)   # breath noise puffs with each glottal pulse, like a real throat
    asp = smooth(rng.standard_normal(n), 0.00005) * pulse * (c["breath"] + 0.25 * c["grain"])
    src = (src + asp * 2.0) * amp + rng.standard_normal(n) * noise
    # five formants in series; high voices get wider ones so single harmonics don't whistle
    size = c["size"]
    wide = 1 + max(0.0, c["f0"] - 180) / 300
    out = src
    for j, (fj, bj) in enumerate(zip([F[0], F[1], F[2], np.full(n, 3400.0 * size), np.full(n, 3900.0 * size)],
                                     [65, 95, 140, 220, 300])):
        out = resonate(out, fj, bj * wide)
    if c.get("nasal"): out += resonate(src, np.full(n, 1000.0 * size), 90) * 0.15
    h = lfilter([1, -1], [1, -0.6], rng.standard_normal(n)) * hiss   # s / burst noise, bright
    out = out / np.max(np.abs(out)) + h * 0.2
    out = lfilter([1, -1], [1, -0.995], out)   # no DC
    out = out / np.max(np.abs(out))
    drive = 1.0 + c["grain"] * 1.4 + 0.5 * (shout - 1.0)
    out = np.tanh(out * drive) / np.tanh(drive)   # a touch of grit, more for gruff chefs and shouts
    # a small kitchen around the voice, so it isn't a dry buzz
    ir_n = int(0.28 * SR)
    ir = lfilter([0.3], [1, -0.7], rng.standard_normal(ir_n)) * np.exp(-np.arange(ir_n) / (0.07 * SR))
    ir[:int(0.012 * SR)] = 0
    wet = np.pad(fftconvolve(out, ir), (0, 1))[:n + ir_n]
    out = np.concatenate([out, np.zeros(ir_n)]) + wet / np.max(np.abs(wet)) * 0.13
    fade = int(0.006 * SR)
    out[:fade] *= np.linspace(0, 1, fade); out[-int(0.05 * SR):] *= np.linspace(1, 0, int(0.05 * SR))
    # even loudness: the voiced part at one level, peaks rounded off by a soft limiter
    env = smooth(np.abs(out), 0.02)
    live = env > 0.15 * env.max()
    out = out * (0.28 / np.sqrt(np.mean(out[live] ** 2)))
    a = np.abs(out)
    out = np.where(a > 0.7, np.sign(out) * (0.7 + 0.25 * np.tanh((a - 0.7) / 0.25)), out)
    return out


def main():
    outdir = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..", "godot", "assets", "audio")
    for ch in CHEFS:
        lines = {"ult": (ULT[ch], 1.2), "hurt1": (HURT1, 1.0), "hurt2": (HURT2, 1.0), "down": (DOWN, 1.0)}
        for kind, (sy, shout) in lines.items():
            x = line(ch, sy, shout)
            st = np.stack([x, x], 1)
            wavfile.write(os.path.join(outdir, "sfx_voice_%s_%s.wav" % (ch, kind)), SR, (st * 32767).astype(np.int16))
    print("voices:", len(CHEFS) * 4)


main()
