"""The 70 weapons tools/pixel/weapons.py draws, redrawn in the weapons_hd.py style so every weapon matches (user:
one style for all): no pistol grip, a glove on the grip (7,10), the item filling the 38x20 frame, with highlights.
Overwrites assets/pixel/sprites/weapon_<id>.png. Run it after weapons.py, then tools/pixel/evolve.py (the mythics'
_evo sprites come from these), then tools/pixel/detail.py. Run `python -I tools/pixel/weapons_hd3.py [preview.png]`."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from weapons import Px, OUT
from weapons_hd import glove
from weapons_hd2 import INK, STEEL, STEEL_HI, STEEL_DK, WOOD, WOOD_HI
from PIL import Image

W = "#fbf6ee"
GOLD, GOLD_HI = "#ffd23d", "#fff3a0"

def new(): return Px(38, 20)
def fin(p): glove(p); p.outline(); return p
def stick(p, x1, c=WOOD, hi=WOOD_HI): p.rect(3, 9, x1, 11, c); return p
def stick_hi(p, x1, hi=WOOD_HI): p.rect(4, 9, x1 - 1, 9, hi)

# ---------------------------------------------------------------- sushi bar
def soy():
    p = new(); p.ell(9, 4, 17, 16, "#3a2418").rect(13, 4, 24, 16, "#3a2418").poly([(24, 4), (28, 7), (28, 13), (24, 16)], "#3a2418").rect(28, 7, 33, 13, "#d8382a")
    fin(p); p.rect(13, 7, 22, 13, "#f4e8d0").rect(14, 9, 21, 9, "#d8382a").rect(15, 11, 20, 11, INK).rect(12, 5, 23, 5, "#6a4a32").rect(29, 8, 32, 8, "#ff7a6a")
    return p.im

def edamame():
    p = new(); p.rect(8, 9, 12, 11, "#4a8a3a").ell(10, 4, 36, 16, "#5aa84a")
    fin(p)
    for x in (13, 20, 27): p.ell(x, 6, x + 6, 13, "#8fd86a").ell(x + 1, 7, x + 3, 9, "#c8f0a8")
    p.line([(12, 15), (34, 13)], "#3f7a30")
    return p.im

def ginger():
    p = new(); p.rect(9, 3, 23, 17, "#e8f4ff").rect(9, 1, 23, 3, "#d8382a").rect(23, 8, 34, 12, "#c8a050")
    fin(p); p.rect(10, 7, 22, 16, "#ffb0c0").line([(11, 9), (20, 12)], "#ff8aa0").line([(12, 13), (21, 15)], "#ff8aa0").rect(10, 4, 11, 15, "#ffffff")
    p.rect(27, 8, 27, 12, "#9a7a30").rect(31, 8, 31, 12, "#9a7a30").rect(10, 2, 22, 2, "#ff6a5a")
    return p.im

def squidink():
    p = new()
    for x in (12, 15, 18, 21): p.line([(x, 12), (x - 1, 15), (x, 18)], "#4a3a6a")
    p.ell(9, 3, 30, 13, "#5a4a80").poly([(28, 3), (36, 8), (28, 13)], "#5a4a80")
    fin(p); p.line([(12, 5), (27, 5)], "#8a7ab0").ell(22, 6, 25, 9, W).rect(23, 7, 24, 8, INK).dot(16, 9, "#8a7ab0").dot(19, 10, "#8a7ab0").rect(34, 8, 35, 8, "#1a1a2a")
    return p.im

def onigiri():
    p = new(); p.rect(8, 9, 13, 11, "#c8a050").poly([(11, 18), (23, 1), (35, 18)], W)
    fin(p); p.rect(17, 11, 29, 18, "#22302a").rect(18, 12, 28, 12, "#3d5a48").dot(21, 5, "#ffffff").dot(22, 4, "#ffffff").dot(26, 8, "#e0dccc").dot(19, 9, "#e0dccc").dot(29, 9, "#e0dccc")
    return p.im

def takoyaki():
    p = new(); stick(p, 10); p.rect(9, 11, 35, 16, "#2a2a30")
    for x in (11, 19, 27): p.ell(x, 3, x + 7, 11, "#d8904a")
    fin(p); stick_hi(p, 9)
    for x in (11, 19, 27): p.line([(x + 1, 5), (x + 6, 5)], "#6a3a1a").line([(x + 2, 7), (x + 3, 6), (x + 4, 7), (x + 5, 6)], W).dot(x + 2, 9, "#3fa34d").dot(x + 5, 8, "#3fa34d")
    p.rect(10, 13, 34, 13, "#44444c")
    return p.im

def nori():
    p = new(); p.rect(12, 1, 35, 18, "#22302a").rect(10, 3, 12, 16, "#22302a")
    fin(p)
    for i in range(5): p.line([(14 + i * 5, 2), (13 + i * 5 - 3, 17)], "#3d5a48")
    p.rect(13, 2, 34, 2, "#4d7a5c").rect(20, 7, 28, 12, W).rect(21, 8, 27, 8, "#ffffff").rect(23, 9, 25, 11, "#ff8a5a")
    return p.im

def eel():
    p = new()
    for i, x in enumerate(range(10, 28, 3)): p.ell(x, 6 + (2 if i % 2 else -1), x + 6, 13 + (2 if i % 2 else -1), "#3a8ad8")
    p.ell(27, 4, 36, 13, "#3a8ad8")
    fin(p); p.ell(31, 6, 33, 8, W).dot(32, 7, INK).rect(33, 10, 35, 10, INK)
    for i, x in enumerate(range(11, 27, 3)): p.dot(x + 2, 7 + (2 if i % 2 else -1), "#9ad8ff")
    p.line([(14, 1), (16, 3), (15, 4), (18, 5)], "#ffe14a").line([(22, 16), (24, 18), (23, 19)], "#ffe14a")
    return p.im

def sashimi():
    p = new(); p.rect(14, 3, 30, 4, STEEL_DK).rect(14, 15, 30, 16, STEEL_DK)
    stick(p, 13); p.rect(13, 8, 14, 12, INK).poly([(15, 8), (33, 8), (36, 10), (33, 12), (15, 12)], STEEL)
    fin(p); stick_hi(p, 12); p.rect(16, 8, 33, 8, STEEL_HI).rect(16, 11, 32, 11, "#ffffff").ell(22, 9, 27, 11, "#ff8a7a").rect(15, 3, 29, 3, STEEL_HI).rect(15, 15, 29, 15, STEEL_HI)
    return p.im

def fugu():
    p = new(); p.rect(8, 8, 14, 12, "#5a5260"); p.ell(12, 2, 33, 18, "#f2d36a").poly([(32, 8), (36, 6), (36, 14), (32, 12)], "#e0b040")
    fin(p)
    for x, y in ((16, 4), (21, 3), (26, 4), (14, 9), (30, 9), (17, 15), (23, 16), (28, 15)): p.dot(x, y, "#8a6a20")
    p.ell(25, 6, 28, 9, W).rect(26, 7, 27, 8, INK).rect(28, 12, 31, 12, "#c85a3a").ell(15, 11, 23, 16, "#fff3c0")
    return p.im

def dragonroll():
    p = new(); p.ell(9, 4, 31, 16, "#7fbf4d").poly([(29, 4), (36, 7), (36, 13), (29, 16)], "#7fbf4d")
    fin(p); p.rect(11, 5, 30, 7, "#6a3a1a").rect(12, 6, 29, 6, "#a8683a")
    for x in range(12, 29, 3): p.dot(x, 9, W).dot(x + 1, 13, "#b8f08a")
    p.dot(33, 8, "#ff3a2a").dot(33, 12, "#ff3a2a").rect(35, 9, 36, 11, INK)
    return p.im

def harpoon():
    p = new(); stick(p, 27); p.poly([(26, 7), (31, 7), (36, 10), (31, 13), (26, 13), (29, 10)], STEEL)
    fin(p); stick_hi(p, 26); p.rect(14, 8, 18, 12, "#e8d8b0").line([(14, 8), (18, 12)], "#b8a070").line([(18, 8), (14, 12)], "#b8a070").rect(28, 8, 33, 8, STEEL_HI).rect(21, 8, 23, 12, "#3a8ad8")
    return p.im

# ---------------------------------------------------------------- blades
def santoku():
    p = new(); stick(p, 13, "#2a2a30"); p.rect(13, 7, 15, 13, STEEL_DK).poly([(15, 5), (31, 5), (36, 9), (34, 12), (15, 12)], "#cfd8e3")
    fin(p); p.rect(4, 9, 12, 9, "#4a4a54").dot(7, 10, STEEL).dot(10, 10, STEEL).rect(16, 6, 31, 6, STEEL_HI).line([(16, 12), (34, 12)], "#ffffff")
    for x in (18, 22, 26, 30): p.ell(x, 9, x + 1, 10, "#9aa6ad")
    return p.im

def tenderizer():
    p = new(); stick(p, 23); p.rect(22, 2, 34, 18, STEEL).rect(34, 3, 35, 17, STEEL_DK)
    fin(p); stick_hi(p, 22); p.rect(23, 3, 33, 3, STEEL_HI)
    for x in (24, 27, 30, 33):
        for y in (6, 9, 12, 15): p.dot(x, y, STEEL_DK)
    p.rect(20, 8, 22, 12, "#5a6268")
    return p.im

def rollingpin():
    p = new(); p.rect(3, 9, 12, 11, WOOD).rect(30, 9, 36, 11, WOOD).ell(34, 8, 37, 12, WOOD).rect(12, 4, 30, 16, "#e0b878")
    fin(p); stick_hi(p, 11); p.rect(13, 5, 29, 6, "#f8dca8").rect(13, 15, 29, 15, "#b8884a").line([(15, 9), (27, 9)], "#c89a5a").line([(14, 12), (25, 12)], "#c89a5a")
    p.dot(18, 7, W).dot(24, 13, W).dot(28, 10, W).dot(12, 4, "#ffffff")
    return p.im

def chopper():
    p = new(); p.ell(3, 7, 6, 13, W).rect(4, 9, 13, 11, W).ell(11, 7, 14, 13, W)
    p.rect(14, 8, 15, 12, "#5a6268").poly([(15, 2), (34, 2), (36, 4), (36, 14), (15, 15)], "#9aa6ad")
    fin(p); p.rect(16, 3, 34, 4, "#c8d0d8").line([(16, 14), (35, 13)], "#ffffff").ell(30, 5, 33, 8, INK).rect(18, 8, 28, 8, "#7f8a94")
    return p.im

def rapier():
    p = new(); stick(p, 13, "#5a3a24"); p.poly([(13, 10), (15, 3), (17, 10), (15, 17)], GOLD).rect(17, 8, 36, 12, "#e0b070")
    fin(p); p.rect(18, 8, 35, 8, "#f8d8a0"); p.dot(15, 6, GOLD_HI).dot(15, 10, "#d8382a")
    for x in range(19, 35, 3): p.dot(x, 10, W).dot(x + 1, 11, "#a8783a")
    return p.im

def pizzapeel():
    p = new(); stick(p, 19); p.ell(17, 0, 37, 19, "#d8a868")
    fin(p); stick_hi(p, 18); p.ell(20, 3, 34, 16, "#f0c060").ell(21, 4, 33, 15, "#d8382a").ell(22, 5, 32, 14, "#ffd86a")
    for x, y in ((24, 7), (29, 7), (26, 11), (30, 11)): p.ell(x, y, x + 2, y + 2, "#b8281a")
    p.dot(23, 10, "#3fa34d").dot(28, 13, "#3fa34d")
    return p.im

def flail():
    p = new(); stick(p, 12)
    for x in (12, 17): p.ell(x, 8, x + 5, 12, "#c8584a")
    p.ell(22, 3, 36, 17, "#c8584a")
    fin(p); stick_hi(p, 11); p.dot(17, 10, "#f0d0a0").dot(22, 10, "#f0d0a0").ell(25, 5, 30, 8, "#e8887a").rect(27, 13, 33, 13, "#a8382a")
    for x, y in ((27, 10), (31, 8), (32, 12)): p.dot(x, y, W)
    return p.im

def katana():
    p = new(); stick(p, 12, "#2a2a30"); p.rect(12, 5, 14, 15, GOLD).poly([(14, 8), (32, 8), (36, 7), (35, 10), (14, 11)], "#dfe5ec")
    fin(p)
    for x in (5, 8, 11): p.line([(x, 9), (x + 1, 11)], "#d8382a")
    p.rect(13, 6, 13, 14, GOLD_HI).rect(15, 8, 32, 8, "#ffffff").line([(16, 10), (33, 9)], "#9aa6ad").line([(18, 9), (20, 10), (22, 9), (24, 10), (26, 9), (28, 10)], "#d8e8f0")
    return p.im

def duo():
    p = new(); p.rect(10, 1, 28, 8, W).rect(28, 2, 33, 7, STEEL).rect(10, 11, 28, 18, "#3a3240").rect(28, 12, 33, 17, STEEL)
    p.rect(8, 8, 12, 11, STEEL_DK)
    fin(p); p.rect(11, 2, 27, 2, "#ffffff").rect(14, 4, 22, 6, "#5ad1ff").rect(11, 12, 27, 12, "#5a5260").rect(14, 14, 22, 16, "#d8382a")
    for y in (3, 6, 13, 16): p.dot(31, y, INK)
    p.dot(17, 5, W).dot(17, 15, W)
    return p.im

def potlid():
    p = new(); stick(p, 14, "#2a2a30"); p.ell(12, 0, 34, 19, STEEL)
    fin(p); p.ell(14, 2, 32, 17, "#cfd8e3").ell(20, 7, 26, 12, "#2a2a30").ell(21, 8, 23, 9, "#5a5260").ell(16, 3, 22, 6, STEEL_HI).dot(30, 14, STEEL_DK)
    return p.im

# ---------------------------------------------------------------- kitchen gadgets
def freezer():
    p = new(); p.rect(9, 2, 26, 17, "#cfeefa").poly([(26, 6), (33, 8), (33, 12), (26, 14)], "#9ad8f0").rect(33, 8, 35, 12, "#bfefff")
    fin(p); p.rect(10, 3, 25, 3, "#ffffff").rect(10, 8, 25, 8, "#8ac8e0").rect(22, 4, 23, 7, "#5a8ab0").rect(22, 10, 23, 13, "#5a8ab0")
    p.line([(14, 11), (18, 15)], "#ffffff").line([(18, 11), (14, 15)], "#ffffff").line([(16, 10), (16, 16)], "#ffffff").dot(34, 9, "#ffffff")
    return p.im

def revolver():
    p = new(); p.rect(9, 3, 24, 17, "#a06a3a").rect(24, 7, 36, 12, STEEL)
    fin(p); p.rect(10, 4, 23, 4, "#c88a5a").rect(10, 10, 23, 10, "#6a4220")
    for i, c in enumerate(("#d8382a", "#ffcf2e", "#3fa34d", "#8a4a22")): p.rect(11 + i * 3, 6, 12 + i * 3, 9, "#f4e8d0").rect(11 + i * 3, 5, 12 + i * 3, 5, c).rect(11 + i * 3, 12, 12 + i * 3, 15, "#f4e8d0").rect(11 + i * 3, 11, 12 + i * 3, 11, c)
    p.rect(25, 8, 35, 8, STEEL_HI).rect(35, 9, 36, 11, INK)
    return p.im

def spore():
    p = new(); p.rect(9, 7, 17, 13, "#f0e0c8"); p.ell(15, 1, 35, 18, "#9a5ad8")
    fin(p); p.rect(10, 8, 16, 8, "#ffffff")
    for x, y, r in ((19, 4, 2), (26, 3, 3), (30, 9, 2), (21, 11, 3), (27, 13, 2)): p.ell(x, y, x + r, y + r, "#b8f08a")
    p.ell(18, 3, 22, 5, "#c89aff")
    return p.im

def skillet():
    p = new(); stick(p, 16, "#2a2a30"); p.ell(15, 1, 36, 19, "#2a2a30")
    fin(p); p.ell(17, 3, 34, 17, "#44444c").ell(19, 4, 25, 7, "#6a6a74")
    for x, y in ((23, 10), (28, 7), (30, 13), (25, 14)): p.ell(x, y, x + 2, y + 2, "#ff6a2a").dot(x + 1, y + 1, GOLD)
    return p.im

def toaster():
    p = new(); p.rect(13, 1, 18, 7, "#d89a4a").rect(21, 1, 26, 7, "#d89a4a").ell(9, 6, 33, 18, "#cfd8e3").rect(9, 9, 33, 17, "#cfd8e3")
    fin(p); p.rect(14, 2, 17, 2, "#f8d8a0").rect(22, 2, 25, 2, "#f8d8a0").rect(10, 9, 32, 9, STEEL_HI).rect(10, 13, 32, 13, STEEL_DK).rect(30, 10, 31, 12, "#d8382a").ell(26, 14, 28, 16, INK)
    return p.im

def sourdough():
    p = new(); p.rect(9, 3, 26, 18, "#e8f4ff").rect(9, 1, 26, 3, "#c8a868").rect(26, 8, 34, 12, STEEL)
    fin(p); p.rect(10, 8, 25, 17, "#f0e0b0")
    for x, y in ((12, 10), (17, 12), (22, 9), (14, 15), (21, 15), (24, 12)): p.ell(x, y, x + 1, y + 1, "#fff8e0")
    p.rect(10, 4, 11, 16, "#ffffff").line([(10, 2), (25, 2)], "#e8d0a0").rect(27, 9, 33, 9, STEEL_HI)
    return p.im

def mirror():
    p = new(); p.rect(9, 5, 28, 15, "#ff8ab8").ell(26, 2, 37, 18, "#ffc0da")
    fin(p); p.rect(10, 6, 27, 6, "#ffffff").rect(10, 8, 27, 8, "#ffc0da").rect(14, 5, 16, 15, "#d8509a").ell(28, 4, 34, 10, "#ffffff").ell(30, 11, 35, 16, "#ff9ac8")
    return p.im

def pantry():
    p = new(); p.rect(9, 1, 34, 18, "#8a5a36").rect(34, 4, 36, 15, "#5a3a24")
    fin(p); p.rect(11, 3, 32, 16, "#3a2418").rect(11, 9, 32, 9, "#b88458")
    for x, c in ((13, "#d8382a"), (18, "#ffcf2e"), (23, "#3fa34d"), (28, "#5ad1ff")): p.rect(x, 4, x + 3, 8, c).rect(x, 4, x + 3, 4, "#ffffff")
    for x, c in ((13, "#f4e8d0"), (18, "#c88a4a"), (24, "#ff8a2a")): p.rect(x, 11, x + 4, 15, c)
    p.rect(10, 2, 33, 2, WOOD_HI).rect(35, 8, 36, 11, INK)
    return p.im

def cookbook():
    p = new(); p.poly([(24, 3), (35, 1), (36, 18), (24, 17)], W).rect(9, 2, 25, 18, "#c8282a")
    fin(p); p.rect(10, 3, 24, 3, "#ff5a5a").rect(11, 2, 12, 18, "#8a1a1a").ell(15, 7, 21, 13, GOLD).dot(18, 10, "#c8282a").dot(17, 9, GOLD_HI)
    for y in (5, 9, 13): p.line([(26, y), (34, y - 1)], "#a8a090")
    return p.im

def puppet():
    p = new(); stick(p, 21, "#6a3a9a"); p.ell(19, 5, 35, 18, "#8a5ac8")
    fin(p); stick_hi(p, 20, "#9a6ad8"); p.ell(21, 7, 33, 16, "#3a2058").ell(23, 9, 31, 14, "#c89aff").ell(25, 10, 28, 12, "#ffffff")
    p.rect(20, 0, 34, 0, WOOD).line([(22, 1), (24, 7)], "#e8e0f0").line([(27, 1), (27, 7)], "#e8e0f0").line([(32, 1), (30, 7)], "#e8e0f0")
    return p.im

def brush():
    p = new(); stick(p, 19); p.rect(19, 7, 23, 13, STEEL).poly([(23, 6), (31, 5), (36, 10), (31, 15), (23, 14)], "#f0d8a0")
    fin(p); stick_hi(p, 18); p.rect(20, 8, 22, 8, STEEL_HI).poly([(28, 6), (31, 5), (36, 10), (31, 15), (28, 14)], "#d8382a").line([(24, 8), (30, 8)], "#c8a870").line([(24, 12), (30, 12)], "#c8a870")
    p.rect(31, 15, 32, 18, "#d8382a").dot(32, 7, "#ff7a6a")
    return p.im

def grilled():
    p = new(); p.poly([(9, 4), (31, 2), (36, 4), (36, 16), (9, 17)], "#e0a050")
    fin(p); p.rect(10, 9, 35, 11, GOLD).rect(14, 11, 15, 14, GOLD).rect(24, 11, 25, 15, GOLD).rect(31, 11, 32, 13, GOLD)
    for x in (14, 21, 28): p.line([(x, 3), (x + 4, 8)], "#8a5020").line([(x - 1, 12), (x + 3, 16)], "#8a5020")
    p.rect(10, 4, 30, 4, "#f8c878")
    return p.im

def michelin():
    p = new(); stick(p, 21, "#2a2a30"); p.poly([(28, 0), (30, 6), (37, 7), (32, 11), (34, 19), (28, 14), (22, 19), (24, 11), (19, 7), (26, 6)], GOLD)
    fin(p); p.rect(10, 9, 11, 11, GOLD).rect(16, 9, 17, 11, GOLD).poly([(28, 4), (29, 8), (33, 8), (30, 11), (28, 13), (26, 11), (24, 8), (27, 8)], GOLD_HI).dot(27, 7, "#ffffff").dot(36, 2, "#ffffff").dot(20, 16, "#ffffff")
    return p.im

def yesterday():
    p = new(); p.rect(9, 5, 28, 17, "#8a5ac8").rect(8, 3, 29, 6, "#a87ae0").ell(25, 4, 37, 16, W)
    fin(p); p.rect(10, 7, 27, 7, "#6a3a9a").rect(11, 10, 20, 14, "#c89aff").dot(31, 6, INK).dot(31, 14, INK).dot(27, 10, INK).dot(35, 10, INK).line([(31, 10), (31, 7)], INK).line([(31, 10), (33, 11)], "#d8382a")
    p.dot(13, 1, "#e0e0f0").dot(17, 0, "#e0e0f0").dot(15, 2, "#e0e0f0")
    return p.im

def drum():
    p = new(); p.rect(9, 6, 34, 18, STEEL).ell(9, 3, 34, 9, "#cfd8e3")
    p.line([(12, 0), (24, 6)], "#e0b070").line([(31, 0), (19, 6)], "#e0b070")
    fin(p); p.ell(11, 4, 32, 8, "#eef3f5").rect(10, 12, 33, 14, "#d8382a").rect(10, 13, 33, 13, "#ff6a5a").rect(10, 10, 33, 10, STEEL_HI)
    p.ell(11, 0, 13, 1, "#fff0d0").ell(30, 0, 32, 1, "#fff0d0")
    return p.im

def grater():
    p = new(); p.rect(9, 2, 33, 18, STEEL).rect(33, 4, 35, 16, STEEL_DK)
    fin(p); p.rect(10, 3, 32, 3, STEEL_HI)
    for x in range(12, 32, 3):
        for y in range(6, 17, 3): p.rect(x, y, x + 1, y, INK).dot(x, y + 1, STEEL_HI)
    return p.im

def timer():
    p = new(); p.rect(8, 8, 13, 12, "#5a5260"); p.ell(12, 2, 32, 19, "#e8392f").rect(30, 8, 35, 12, STEEL)
    p.poly([(18, 3), (22, 0), (26, 3)], "#3fa34d")
    fin(p); p.ell(16, 6, 28, 17, W).line([(22, 11), (22, 8)], INK).line([(22, 11), (25, 12)], "#d8382a").ell(14, 4, 17, 7, "#ff7a6a").rect(31, 9, 34, 9, STEEL_HI)
    for x, y in ((22, 7), (27, 11), (22, 16), (17, 11)): p.dot(x, y, "#a8a090")
    return p.im

def bolas():
    p = new(); stick(p, 13); p.line([(13, 10), (24, 5)], "#f0e0b0").line([(13, 10), (24, 15)], "#f0e0b0")
    p.ell(22, 0, 32, 9, "#ffe27a").ell(22, 11, 32, 19, "#ffe27a")
    fin(p); stick_hi(p, 12); p.ell(24, 2, 27, 4, "#fff6c0").ell(24, 13, 27, 15, "#fff6c0").dot(29, 6, "#e0b030").dot(29, 17, "#e0b030").line([(23, 4), (31, 4)], "#f8ecb0")
    return p.im

def vacuum():
    p = new(); p.rect(9, 3, 24, 17, "#5a8ad8").poly([(24, 6), (34, 8), (34, 12), (24, 14)], "#3a3240").rect(34, 7, 36, 13, "#5a5260")
    fin(p); p.rect(10, 4, 23, 4, "#8ab8ff").rect(12, 8, 19, 14, "#d8c090").dot(14, 10, "#8a6a40").dot(17, 12, "#8a6a40").dot(15, 13, "#8a6a40").rect(21, 6, 22, 8, "#ff5a5a")
    p.rect(25, 8, 33, 8, "#5a5260")
    return p.im

def flipper():
    p = new(); stick(p, 18, "#2a2a30"); p.rect(18, 8, 20, 12, STEEL_DK).rect(20, 1, 36, 19, STEEL)
    fin(p); p.rect(21, 2, 35, 2, STEEL_HI)
    for x in (23, 27, 31): p.rect(x, 5, x + 1, 16, INK)
    p.rect(4, 9, 17, 9, "#4a4a54")
    return p.im

def cooker():
    p = new(); p.ell(9, 5, 33, 19, "#c8582a").rect(9, 7, 33, 16, "#c8582a").ell(11, 2, 31, 8, "#e8a070").rect(19, 0, 23, 2, INK).rect(33, 9, 36, 12, "#3a3240")
    fin(p); p.rect(10, 9, 32, 9, "#e8784a").rect(13, 11, 20, 15, W).rect(14, 12, 19, 12, "#d8382a").ell(25, 11, 28, 14, "#3a3240").dot(26, 12, "#5ad15a").ell(14, 3, 20, 5, "#f8c8a0")
    return p.im

def gingerbread():
    p = new(); p.rect(10, 9, 30, 18, "#b8682e").poly([(8, 10), (20, 1), (32, 10)], "#b8682e").rect(30, 12, 36, 15, "#8a4a22")
    fin(p); p.line([(9, 10), (20, 2), (31, 10)], W).line([(10, 11), (20, 3), (30, 11)], W).rect(18, 13, 22, 18, "#6a3a1a").rect(12, 12, 15, 14, GOLD).rect(25, 12, 28, 14, GOLD)
    for x, c in ((13, "#d8382a"), (20, "#3fa34d"), (27, "#d8382a")): p.dot(x, 9, c)
    p.rect(31, 13, 35, 13, "#b8682e")
    return p.im

def tipflip():
    p = new(); p.rect(9, 3, 27, 18, "#e8f4ff").rect(9, 1, 27, 3, "#a87a3a").rect(27, 8, 34, 12, STEEL)
    fin(p)
    for x, y in ((11, 12), (15, 14), (19, 11), (23, 14), (13, 16), (21, 16), (17, 9)): p.ell(x, y, x + 2, y + 2, GOLD).dot(x, y, GOLD_HI)
    p.rect(13, 5, 23, 8, "#d8382a").rect(15, 6, 21, 7, W).rect(10, 4, 11, 16, "#ffffff").rect(28, 9, 33, 9, STEEL_HI)
    return p.im

def stinkbomb():
    p = new(); p.rect(8, 9, 12, 12, "#5a5260"); p.poly([(11, 18), (11, 8), (35, 4), (35, 18)], "#ffe14a")
    fin(p); p.line([(11, 8), (35, 4)], "#fff6a0")
    for x, y, r in ((15, 11, 3), (22, 13, 2), (27, 8, 3), (30, 14, 2), (19, 15, 1)): p.ell(x, y, x + r, y + r, "#d8b020")
    for x in (16, 23, 30): p.line([(x, 3), (x + 1, 1), (x, 0)], "#7fbf4d")
    return p.im

def cutter():
    p = new(); p.rect(9, 5, 22, 15, "#3a7ad8").poly([(29, 0), (31, 6), (37, 7), (32, 11), (34, 19), (29, 15), (24, 19), (26, 11), (21, 7), (27, 6)], STEEL)
    fin(p); p.rect(10, 6, 21, 6, "#7ab0ff").rect(12, 9, 18, 12, "#e8b25a").dot(14, 10, "#8a4a22").dot(16, 11, "#8a4a22")
    p.poly([(29, 4), (30, 8), (34, 8), (31, 11), (32, 15), (29, 13), (26, 15), (27, 11), (24, 8), (28, 8)], "#e8b25a").dot(29, 9, "#ffd890")
    return p.im

def saucepan():
    p = new(); stick(p, 14, "#2a2a30"); p.rect(14, 5, 35, 17, STEEL).ell(14, 2, 35, 8, "#d8382a")
    fin(p); p.ell(16, 3, 33, 7, "#ff5a3a").dot(20, 4, "#ffb0a0").rect(15, 10, 34, 10, STEEL_HI).rect(18, 8, 19, 13, "#d8382a").rect(29, 8, 30, 11, "#d8382a").rect(24, 8, 25, 15, "#d8382a")
    return p.im

def dynamo():
    p = new(); stick(p, 14, "#2a2a30"); p.ell(12, 0, 21, 9, GOLD)
    p.ell(18, 3, 36, 11, STEEL).ell(18, 9, 36, 17, STEEL)
    fin(p)
    p.ell(21, 5, 33, 9, INK).ell(21, 11, 33, 15, INK).line([(19, 7), (35, 7)], STEEL_HI).line([(19, 13), (35, 13)], STEEL_HI)
    p.ell(15, 3, 18, 6, "#c89a2a").dot(16, 4, GOLD_HI).line([(16, 1), (16, 0)], "#c89a2a")
    return p.im

def boiler():
    p = new(); p.rect(9, 10, 32, 18, "#3a7ad8").rect(32, 12, 36, 14, "#2a2a30").ell(11, 3, 30, 12, STEEL)
    fin(p); p.rect(10, 11, 31, 11, "#7ab0ff").ell(13, 4, 28, 7, "#5ad1ff").ell(15, 4, 19, 5, "#bfefff").rect(14, 14, 27, 16, "#2a5ab0")
    for x in (15, 20, 25): p.line([(x, 2), (x + 1, 0)], "#e0e8f0")
    return p.im

def reduction():
    p = new(); p.ell(9, 4, 17, 16, "#6a1a2a").rect(13, 4, 25, 16, "#6a1a2a").poly([(25, 4), (29, 7), (29, 13), (25, 16)], "#6a1a2a").rect(29, 8, 34, 12, "#4a1020")
    fin(p); p.rect(13, 7, 23, 13, "#f4e8d0").rect(14, 9, 22, 9, "#8a1a2a").rect(15, 11, 21, 11, INK).rect(12, 5, 24, 5, "#a83a4a").rect(33, 8, 34, 12, GOLD)
    return p.im

def cutout():
    p = new(); p.rect(10, 1, 34, 19, "#c8a068")
    fin(p); p.rect(11, 2, 33, 2, "#e0c088").ell(17, 6, 27, 15, "#f6c8a0").rect(16, 2, 28, 7, W).ell(15, 1, 20, 5, W).ell(24, 1, 29, 5, W)
    p.dot(20, 10, INK).dot(24, 10, INK).line([(20, 13), (24, 13)], "#a83a2a").rect(15, 16, 29, 19, W).line([(10, 18), (34, 15)], "#a8803a")
    return p.im

def juicer():
    p = new(); p.rect(9, 9, 32, 18, W).rect(32, 11, 36, 14, W).ell(13, 1, 29, 12, "#e8582a")
    fin(p); p.ell(15, 2, 27, 10, "#c8182a")
    for x in (17, 21, 25): p.line([(21, 6), (x, 2)], "#ff8a5a")
    p.line([(16, 6), (26, 6)], "#ff8a5a").rect(10, 13, 31, 13, "#d8cfc2").rect(12, 15, 22, 17, "#c8182a")
    return p.im

def stonks():
    p = new(); stick(p, 20, "#2a5a3a"); p.ell(18, 1, 36, 19, "#3fa34d")
    fin(p); stick_hi(p, 19, "#4a8a5a"); p.ell(20, 3, 34, 17, "#2a8a3a").line([(22, 14), (26, 10), (28, 12), (33, 5)], W).poly([(30, 5), (33, 4), (33, 7)], W).ell(21, 3, 25, 5, "#8fe0a0")
    return p.im

def bonk():
    p = new(); p.poly([(8, 8), (24, 5), (24, 15), (8, 12)], "#d89a4a").ell(20, 1, 37, 19, "#d89a4a")
    fin(p)
    for x in (14, 21, 27, 32): p.line([(x, 5), (x + 3, 12)], "#f6d79a")
    p.rect(10, 9, 14, 11, W).line([(10, 9), (14, 11)], "#d8cfc2").ell(24, 3, 30, 5, "#f0c070").dot(33, 15, "#a8682a")
    return p.im

def aura():
    p = new(); p.rect(9, 6, 31, 15, GOLD).rect(31, 4, 35, 17, "#e0a820").poly([(32, 4), (33, 1), (34, 4)], GOLD)
    fin(p); p.rect(10, 7, 30, 7, GOLD_HI).rect(10, 11, 30, 11, "#e0a820")
    for x in (14, 19, 24): p.rect(x, 8, x + 1, 13, "#c89a2a")
    p.dot(37, 1, "#ffffff").dot(36, 0, GOLD_HI).dot(12, 3, "#ffffff").dot(26, 18, GOLD_HI)
    return p.im

def sadonion():
    p = new(); p.rect(8, 8, 15, 12, "#7a5a8a"); p.ell(13, 2, 33, 19, "#a87ad8").poly([(30, 5), (36, 0), (35, 5)], "#7fbf4d")
    fin(p); p.line([(18, 3), (16, 10)], "#c89aff").line([(23, 2), (23, 6)], "#c89aff")
    p.rect(19, 9, 20, 10, INK).rect(26, 9, 27, 10, INK).line([(20, 15), (22, 14), (24, 14), (26, 15)], INK).rect(19, 11, 19, 14, "#5ad1ff").dot(17, 8, INK).dot(28, 8, INK)
    return p.im

def skillissue():
    p = new(); stick(p, 16, "#2a2a30"); p.ell(14, 0, 36, 19, "#d8382a")
    fin(p); p.ell(16, 2, 34, 17, "#2a2a30").ell(19, 5, 31, 14, W).ell(23, 7, 28, 12, "#3a2a1a").dot(25, 8, "#6a4a2a").ell(17, 1, 23, 3, "#ff7a6a")
    p.line([(20, 13), (21, 12)], "#8a8a8a")
    return p.im

def rizz():
    p = new(); p.rect(9, 4, 26, 17, W).rect(8, 3, 27, 5, "#ff8ab8")
    p.ell(24, 3, 31, 10, "#ff4a8a").ell(29, 3, 36, 10, "#ff4a8a").poly([(24, 7), (36, 7), (30, 16)], "#ff4a8a")
    fin(p); p.rect(12, 8, 22, 13, "#ffc0da").rect(14, 10, 20, 11, "#ff4a8a").ell(26, 5, 28, 7, "#ffc0e0").rect(10, 6, 11, 16, "#ffffff")
    return p.im

def lag():
    p = new(); p.rect(8, 8, 15, 12, "#5a5260"); p.ell(13, 1, 34, 19, "#c88a4a")
    fin(p)
    p.ell(20, 7, 27, 13, INK).ell(16, 3, 22, 6, "#e0a860")
    for x, y in ((17, 9), (24, 4), (30, 9), (22, 16), (28, 15)): p.dot(x, y, W)
    p.rect(13, 12, 19, 13, "#5ad1ff").rect(29, 5, 35, 6, "#ff4ad8").rect(30, 14, 36, 14, "#5ad1ff")
    return p.im

def ohio():
    p = new(); p.rect(8, 8, 12, 12, "#7fbf4d").poly([(11, 4), (28, 5), (37, 10), (28, 15), (11, 16)], "#3fa34d")
    fin(p)
    for y in (7, 10, 13): p.line([(12, y), (30, 10 + (y - 10) // 2)], "#7fdf6d")
    p.rect(11, 5, 13, 15, "#2a7a3a").dot(16, 6, "#b8f08a").dot(24, 12, "#b8f08a")
    return p.im

def hook():
    p = new(); stick(p, 15, "#3a2418"); p.rect(15, 9, 30, 11, STEEL).ell(24, 4, 37, 19, STEEL)
    p.d.ellipse((27, 7, 34, 16), fill=(0, 0, 0, 0)); p.d.rectangle((24, 4, 30, 8), fill=(0, 0, 0, 0)); p.poly([(25, 8), (24, 4), (27, 7)], STEEL)
    p.ell(28, 10, 34, 17, "#e85a5a")
    fin(p); stick_hi(p, 14, "#6a4a32"); p.rect(16, 9, 29, 9, STEEL_HI).ell(29, 11, 32, 13, "#ff9a9a").dot(31, 15, W).dot(36, 12, STEEL_HI)
    return p.im

def coinop():
    p = new(); p.rect(9, 1, 25, 18, "#c8282a").rect(25, 5, 36, 14, GOLD)
    fin(p); p.rect(11, 3, 23, 9, "#1a1a2a").rect(12, 4, 22, 8, "#2a3a5a").dot(14, 6, "#5ad15a").dot(17, 6, "#ff4ad8").dot(20, 6, "#5ad1ff")
    p.rect(16, 12, 18, 15, INK).ell(12, 12, 14, 14, GOLD).rect(26, 6, 35, 6, GOLD_HI).rect(35, 7, 36, 13, "#c89a2a").rect(10, 2, 24, 2, "#ff5a5a")
    return p.im

def spoil():
    p = new(); p.rect(9, 4, 22, 18, W).poly([(9, 4), (15, 0), (22, 4)], "#e8e8f0").rect(22, 8, 34, 11, "#9ab86a").rect(34, 7, 36, 12, "#7fbf4d")
    fin(p); p.rect(10, 9, 21, 13, "#3a7ad8").rect(12, 10, 19, 12, W).ell(11, 14, 14, 16, "#7fbf4d").ell(17, 5, 20, 7, "#7fbf4d").dot(15, 16, "#9ad86a").rect(23, 9, 33, 9, "#c8e0a0").rect(35, 13, 35, 16, "#9ad86a")
    return p.im

def lantern():
    p = new(); stick(p, 13, "#2a2a30"); p.rect(13, 3, 32, 17, "#2a2a30").rect(15, 0, 30, 3, "#3a3240")
    fin(p); p.rect(15, 5, 30, 15, "#3a2058").ell(18, 6, 27, 15, "#8a5ad8").ell(20, 8, 25, 14, "#c89aff").ell(22, 10, 23, 12, "#ffffff")
    p.rect(22, 5, 23, 15, "#2a2a30").rect(14, 4, 31, 4, "#5a5260")
    return p.im

def peeler():
    p = new(); stick(p, 14, "#2a5a3a"); p.rect(14, 4, 36, 16, STEEL)
    fin(p); stick_hi(p, 13, "#4a8a5a"); p.rect(15, 5, 35, 5, STEEL_HI).rect(17, 9, 35, 11, INK).ell(22, 6, 30, 14, W).ell(24, 7, 28, 13, "#5ad15a").rect(26, 8, 26, 12, INK).dot(25, 8, "#ffffff")
    return p.im

def doughball():
    p = new(); stick(p, 18); p.ell(16, 0, 37, 19, "#f0dcb0")
    fin(p); stick_hi(p, 17); p.ell(19, 2, 27, 8, "#fff6e0")
    for x, y in ((24, 11), (30, 6), (32, 13), (21, 14), (27, 16)): p.dot(x, y, "#d8c090")
    p.dot(22, 4, "#ffffff")
    return p.im

def portal():
    p = new(); p.rect(8, 7, 14, 13, "#3a3240"); p.rect(13, 0, 36, 8, "#3a9ae8").rect(13, 11, 36, 19, "#ff8a2a")
    fin(p)
    for x in range(15, 36, 4): p.line([(x, 0), (x, 8)], "#2a6ab8").line([(x, 11), (x, 19)], "#c85a10")
    for y in (3, 6): p.line([(13, y), (36, y)], "#2a6ab8")
    for y in (14, 17): p.line([(13, y), (36, y)], "#c85a10")
    p.rect(14, 1, 34, 1, "#8ad0ff").rect(14, 12, 34, 12, "#ffc080")
    return p.im

def fusion():
    p = new(); stick(p, 14, "#5a3a24"); p.ell(12, 5, 37, 19, "#2a2a30")
    for x, y, c in ((17, 3, "#ff6a2a"), (21, 2, "#3fa34d"), (25, 4, GOLD), (29, 2, "#d8382a"), (32, 4, "#ffb0c0")): p.ell(x, y, x + 3, y + 3, c)
    fin(p); p.ell(14, 6, 35, 11, "#44444c").rect(15, 15, 33, 15, "#44444c").dot(19, 0, "#ff8ad8").dot(27, 0, "#5ad1ff").dot(35, 1, GOLD_HI).dot(16, 1, GOLD_HI)
    return p.im

def protein():
    p = new(); p.rect(9, 3, 30, 17, "#ff8a2a").rect(30, 5, 35, 15, "#2a2a30").rect(35, 8, 36, 12, "#2a2a30")
    fin(p); p.rect(10, 4, 29, 4, "#ffb870").rect(13, 7, 26, 13, W).rect(15, 9, 17, 11, "#ff8a2a").rect(19, 9, 21, 11, "#ff8a2a").rect(23, 9, 24, 11, "#ff8a2a")
    for y in (7, 10, 13): p.dot(31, y, "#5a5260")
    return p.im

HD3 = {k: globals()[k] for k in (
    "soy edamame ginger squidink onigiri takoyaki nori eel sashimi fugu dragonroll harpoon santoku tenderizer rollingpin "
    "chopper rapier pizzapeel flail katana duo potlid freezer revolver spore skillet toaster sourdough mirror pantry cookbook "
    "puppet brush grilled michelin yesterday drum grater timer bolas vacuum flipper cooker gingerbread tipflip stinkbomb cutter "
    "saucepan dynamo boiler reduction cutout juicer stonks bonk aura sadonion skillissue rizz lag ohio hook coinop spoil "
    "lantern peeler doughball portal fusion protein").split()}

if __name__ == "__main__":
    shown = []
    for k, fn in HD3.items():
        im = fn(); im.save(os.path.join(OUT, "weapon_%s.png" % k)); shown.append(im)
    if len(sys.argv) > 1:
        S, cols = 4, 10
        rows = (len(shown) + cols - 1) // cols
        sheet = Image.new("RGBA", (cols * (38 * S + 8), rows * (20 * S + 8)), (200, 196, 186, 255))
        for i, t in enumerate(shown): sheet.alpha_composite(t.resize((t.width * S, t.height * S), Image.NEAREST), ((i % cols) * (38 * S + 8), (i // cols) * (20 * S + 8)))
        sheet.save(sys.argv[1])
