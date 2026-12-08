"""Pixel-art guns and shots for weapons that have no baked sprite (the Sushi Bar set). Each gun is built from
pixel shapes on the 38x20 frame the baked guns use (the grip at pixel 7,10; the muzzle about 18 pixels ahead of
it, level with it, as Puppet.MUZZLE expects), then outlined in ink. Shots are drawn centred, pointing right (the
game turns them along their flight). Keys go into assets/pixel/sprites/extra.json beside the room extras.
Run `python -I tools/pixel/weapons.py [preview.png]`."""
import json, os, sys
from PIL import Image, ImageDraw, ImageColor

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "godot", "assets", "pixel", "sprites")
O = "#1b1420"
WOOD, DARKWOOD, BAMBOO, RICE, NORI, NORI_HI = "#8a5a36", "#5a3a24", "#c8a050", "#f8f4ea", "#22302a", "#3d5a48"

def rgb(c): return ImageColor.getrgb(c) + (255,)

class Px:
    def __init__(self, w, h): self.im = Image.new("RGBA", (w, h)); self.d = ImageDraw.Draw(self.im)
    def rect(self, x0, y0, x1, y1, c): self.d.rectangle((x0, y0, x1, y1), fill=rgb(c)); return self
    def ell(self, x0, y0, x1, y1, c): self.d.ellipse((x0, y0, x1, y1), fill=rgb(c)); return self
    def poly(self, pts, c): self.d.polygon(pts, fill=rgb(c)); return self
    def dot(self, x, y, c): self.im.putpixel((x, y), rgb(c)); return self
    def line(self, pts, c): self.d.line(pts, fill=rgb(c)); return self
    def outline(self):
        """1px ink ring around every opaque pixel."""
        px = self.im.load(); w, h = self.im.size
        edge = [(x, y) for y in range(h) for x in range(w) if px[x, y][3] == 0 and
                any(0 <= x + dx < w and 0 <= y + dy < h and px[x + dx, y + dy][3] > 0 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
        for p in edge: px[p] = rgb(O)
        return self

def grip(p, x0=6, c=DARKWOOD): return p.rect(x0, 12, x0 + 3, 17, c)

# ---------------------------------------------------------------- guns (38x20, grip at 7,10)
def soy():
    p = Px(38, 20); grip(p)
    p.rect(5, 6, 20, 13, "#3a2418").rect(21, 8, 23, 11, "#3a2418").rect(24, 8, 26, 11, "#d8382a")
    p.outline()
    p.rect(10, 8, 15, 11, "#f4e8d0").rect(11, 9, 14, 9, "#d8382a").line([(6, 7), (18, 7)], "#8a5a3a").rect(25, 8, 26, 8, "#ff7a6a")
    return p.im

def edamame():
    p = Px(38, 20); grip(p, 8)
    p.rect(2, 9, 5, 10, "#4a8a3a").ell(5, 6, 25, 13, "#5aa84a")
    p.outline()
    for x in (7, 12, 17): p.ell(x, 7, x + 4, 11, "#8fd86a").dot(x + 1, 8, "#c8f0a8")
    return p.im

def ginger():
    p = Px(38, 20); grip(p, 8)
    p.rect(5, 6, 14, 14, "#e8f4ff").rect(5, 5, 14, 6, "#d8382a").rect(15, 8, 25, 11, BAMBOO)
    p.outline()
    p.rect(6, 9, 13, 13, "#ffb0c0").line([(7, 10), (11, 12)], "#ff8aa0").line([(19, 8), (19, 11)], "#9a7a30").line([(23, 8), (23, 11)], "#9a7a30")
    p.dot(6, 7, "#ffffff")
    return p.im

def squidink():
    p = Px(38, 20); grip(p, 7, "#2a2036")
    for x in (13, 16, 19): p.rect(x, 12, x, 15, "#4a3a6a")
    p.poly([(4, 5), (9, 8), (4, 12)], "#4a3a6a").ell(7, 5, 23, 12, "#4a3a6a").rect(22, 8, 26, 10, "#2a2036")
    p.outline()
    p.line([(9, 6), (18, 6)], "#6a5a8a").dot(18, 8, "#ffffff").dot(19, 8, O)
    return p.im

def onigiri():
    p = Px(38, 20); grip(p, 7)
    p.poly([(5, 14), (13, 4), (21, 14)], RICE).rect(20, 8, 26, 11, BAMBOO)
    p.outline()
    p.rect(9, 11, 17, 14, NORI).dot(12, 6, "#ffffff").dot(13, 7, "#e0dccc").line([(24, 8), (24, 11)], "#9a7a30")
    return p.im

def takoyaki():
    p = Px(38, 20)
    p.rect(1, 10, 6, 11, WOOD).rect(6, 9, 26, 13, "#2a2a30")
    for x in (8, 14, 20): p.ell(x, 4, x + 5, 9, "#d8904a")
    p.outline()
    for x in (8, 14, 20): p.line([(x + 1, 5), (x + 4, 5)], "#6a3a1a").dot(x + 2, 6, "#ffffff")
    p.line([(7, 12), (25, 12)], "#44444c")
    return p.im

def nori():
    p = Px(38, 20); grip(p, 8)
    p.rect(5, 6, 17, 14, NORI).rect(18, 5, 19, 14, "#9aa0aa").rect(20, 6, 26, 13, "#2e4236")
    p.outline()
    p.line([(6, 8), (16, 8)], NORI_HI).line([(21, 8), (25, 8)], NORI_HI).line([(21, 11), (25, 11)], NORI_HI)
    return p.im

def eel():
    p = Px(38, 20); grip(p, 7, "#2a2a36")
    p.rect(5, 9, 23, 10, "#8a8a98")
    for x in range(6, 22):
        y = 9 + round(2.5 * __import__("math").sin(x * 0.8))
        p.rect(x, y - 1, x, y + 1, "#4fb8e8")
    p.ell(21, 6, 27, 11, "#4fb8e8")
    p.outline()
    p.dot(24, 7, "#ffffff").dot(25, 7, O).line([(23, 10), (26, 10)], "#2a7ab0")
    return p.im

def sashimi():
    p = Px(38, 20)
    p.rect(6, 11, 9, 16, DARKWOOD).rect(3, 8, 10, 11, WOOD).poly([(11, 8), (25, 8), (28, 9), (11, 11)], "#e8eef4")
    p.outline()
    p.line([(11, 11), (25, 9)], "#aab4c0").line([(12, 8), (24, 8)], "#ffffff").rect(10, 8, 10, 11, "#c8a050")
    return p.im

def fugu():
    p = Px(38, 20); grip(p, 7)
    p.rect(14, 8, 26, 12, "#5a5a66").ell(4, 4, 16, 15, "#f2d070")
    for (x, y) in [(3, 9), (9, 3), (16, 6), (5, 5), (14, 13), (5, 14)]: p.dot(x, y, "#8a6a30")
    p.outline()
    p.ell(6, 6, 9, 9, "#fff0b0").dot(12, 8, "#ffffff").dot(13, 8, O).line([(15, 9), (25, 9)], "#7a7a86").dot(15, 11, "#c84a3a")
    return p.im

def dragonroll():
    p = Px(38, 20); grip(p, 7)
    p.rect(4, 7, 21, 13, "#6cc456").poly([(20, 6), (27, 8), (27, 11), (20, 12)], "#6cc456")
    p.outline()
    p.rect(5, 12, 20, 13, RICE)
    for x in range(6, 20, 3): p.dot(x, 8, "#4a9a3a").dot(x + 1, 10, "#4a9a3a")
    p.dot(23, 8, "#ef4b3f").line([(22, 11), (27, 11)], "#ffffff").dot(25, 6, "#ffcf5a")
    return p.im

def harpoon():
    p = Px(38, 20)
    p.rect(6, 12, 9, 17, DARKWOOD).rect(1, 9, 10, 13, WOOD).rect(10, 8, 21, 11, "#8a94a0").rect(21, 9, 25, 10, "#c8d4e0")
    p.poly([(25, 7), (29, 9), (29, 10), (25, 12)], "#c8d4e0")
    p.outline()
    p.line([(11, 9), (20, 9)], "#b8c2cc").dot(26, 9, "#ffffff").line([(2, 10), (9, 10)], "#a8784a")
    return p.im

# ---------------------------------------------------------------- melee tools (same frame: held at the grip, pointing right)
STEEL, STEEL_HI, STEEL_LO = "#d8dee6", "#ffffff", "#9aa4b0"

def santoku():
    p = Px(38, 20)
    p.rect(2, 9, 10, 11, DARKWOOD).poly([(11, 7), (27, 7), (31, 9), (29, 11), (11, 11)], STEEL)
    p.outline()
    p.line([(11, 7), (27, 7)], STEEL_LO).line([(12, 11), (28, 10)], STEEL_HI).dot(5, 10, "#c8a050").dot(8, 10, "#c8a050")
    for x in (14, 18, 22): p.dot(x, 9, STEEL_LO)
    return p.im

def tenderizer():
    p = Px(38, 20)
    p.rect(2, 9, 17, 10, WOOD).rect(18, 4, 27, 15, "#b8bec8")
    p.outline()
    p.line([(3, 9), (16, 9)], "#b8845a").line([(18, 4), (18, 15)], "#8a929e")
    for y in (5, 8, 11, 14):
        for x in (20, 23, 26): p.dot(x, y, "#ffffff").dot(x + 1, y, "#7a828e")
    return p.im

def rollingpin():
    p = Px(38, 20)
    p.rect(1, 9, 6, 11, DARKWOOD).rect(7, 6, 28, 14, "#e0b878").rect(29, 9, 33, 11, DARKWOOD)
    p.outline()
    p.line([(8, 7), (27, 7)], "#f4d8a0").line([(8, 13), (27, 13)], "#b88a50")
    for x in (12, 18, 24): p.dot(x, 10, "#c89a60")
    return p.im

def chopper():
    p = Px(38, 20)
    p.rect(2, 9, 10, 11, "#3a2a22").rect(11, 3, 27, 13, "#c8d0d8")
    p.outline()
    p.line([(11, 3), (27, 3)], "#8a94a0").line([(11, 13), (27, 13)], STEEL_HI).ell(22, 5, 25, 8, O)
    p.dot(4, 10, "#c8c8c8").dot(8, 10, "#c8c8c8").line([(13, 5), (13, 11)], "#e8eef4")
    return p.im

def rapier():
    p = Px(38, 20)
    p.rect(3, 9, 8, 11, "#6a3a22").ell(8, 5, 12, 15, "#e8b040").rect(13, 8, 34, 11, "#e0b070")
    p.outline()
    p.line([(9, 6), (9, 14)], "#fff0a0").line([(14, 8), (33, 8)], "#f8d8a0").line([(14, 11), (33, 11)], "#b8844a")
    for x in range(16, 33, 4): p.dot(x, 9, "#fff6e0").dot(x + 2, 10, "#8a5a30")
    return p.im

def pizzapeel():
    p = Px(38, 20)
    p.rect(1, 9, 18, 10, WOOD).ell(18, 2, 35, 17, "#d8a868")
    p.outline()
    p.line([(2, 9), (17, 9)], "#b8845a").ell(21, 5, 32, 14, "#e8c088")
    for (x, y) in [(24, 8), (28, 11), (26, 13), (30, 7)]: p.dot(x, y, "#c89050")
    return p.im

def flail():
    p = Px(38, 20)
    p.rect(2, 9, 10, 11, DARKWOOD)
    for x in (11, 14): p.ell(x, 8, x + 3, 12, "#d8705a")
    p.ell(18, 5, 30, 15, "#c8584a")
    p.outline()
    p.line([(20, 7), (27, 7)], "#ff9a88").dot(29, 10, "#f4e0c0").dot(18, 10, "#f4e0c0").dot(12, 9, "#ffb0a0").dot(15, 9, "#ffb0a0")
    return p.im

def katana():
    p = Px(38, 20)
    p.rect(1, 9, 9, 11, "#3a1a20").rect(10, 6, 11, 14, "#e8b040").poly([(12, 8), (33, 8), (36, 7), (35, 10), (12, 11)], STEEL)
    p.outline()
    for x in range(2, 9, 2): p.dot(x, 10, "#ff3045")
    p.line([(12, 8), (33, 8)], STEEL_HI).line([(13, 10), (33, 10)], "#ff3045").dot(35, 8, STEEL_HI).line([(10, 7), (10, 13)], "#fff0a0")
    return p.im

# ---------------------------------------------------------------- batch 2 guns
def duo():
    p = Px(38, 20)
    grip(p)
    p.rect(4, 9, 12, 11, DARKWOOD)
    p.rect(12, 3, 26, 8, "#f4f0e8").rect(27, 4, 29, 7, "#c8ccd4")       # salt on top
    p.rect(12, 12, 26, 17, "#4a3a40").rect(27, 13, 29, 16, "#c8ccd4")   # pepper below
    p.outline()
    p.line([(13, 4), (25, 4)], "#ffffff").line([(13, 13), (25, 13)], "#6a5a60")
    for y in (5, 6): p.dot(28, y, O)
    for y in (14, 15): p.dot(28, y, O)
    p.dot(18, 6, "#d8d0c8").dot(21, 15, "#2a2026")
    return p.im

def potlid():
    p = Px(38, 20)
    p.rect(2, 9, 12, 11, DARKWOOD).ell(13, 1, 19, 18, "#b8c4d0").rect(20, 8, 22, 11, "#6a5040")
    p.outline()
    p.line([(17, 3), (17, 16)], "#e8f0f8").line([(14, 4), (14, 15)], "#8a96a4").dot(21, 9, "#9a7a60")
    return p.im

def freezer():
    p = Px(38, 20)
    grip(p, 7, "#5a6a7a")
    p.rect(4, 5, 22, 12, "#e8f6ff").rect(23, 7, 29, 10, "#9fe6ff")
    p.outline()
    p.line([(5, 6), (21, 6)], "#ffffff").line([(5, 11), (21, 11)], "#b8d8ea").line([(13, 6), (13, 11)], "#b8d8ea")
    p.dot(16, 8, "#5a7a9a").dot(17, 8, "#5a7a9a")
    for x in (24, 27): p.dot(x, 8, "#ffffff")
    for x in (6, 10, 19): p.dot(x, 4, "#ffffff")
    return p.im

def revolver():
    p = Px(38, 20)
    p.poly([(4, 17), (7, 10), (11, 10), (9, 17)], WOOD)
    p.rect(7, 7, 13, 11, "#6a5a50").rect(13, 5, 20, 12, "#c8a050").rect(21, 7, 32, 9, "#8a929e")
    p.outline()
    for i, c in enumerate(["#ef4b3f", "#ffcf2e", "#5aa84a"]): p.dot(15 + i * 2, 7, c).dot(15 + i * 2, 10, c)
    p.line([(21, 7), (32, 7)], "#c8d0d8").line([(5, 15), (8, 12)], "#b8845a")
    return p.im

def spore():
    p = Px(38, 20)
    grip(p)
    p.rect(5, 9, 14, 11, "#e8dcc0").ell(13, 2, 27, 17, "#9a5ab0").rect(27, 8, 30, 11, "#e8dcc0")
    p.outline()
    for (x, y) in [(16, 5), (21, 4), (24, 9), (17, 12), (21, 14)]: p.dot(x, y, "#c8f07a").dot(x + 1, y, "#c8f07a")
    p.line([(15, 4), (19, 3)], "#c890d8")
    return p.im

def skillet():
    p = Px(38, 20)
    p.rect(1, 9, 15, 11, "#3a2a2a").ell(15, 3, 33, 16, "#2e2a30")
    p.outline()
    p.ell(17, 5, 31, 14, "#4a4450").line([(19, 4), (29, 4)], "#6a6470")
    for (x, y) in [(21, 9), (25, 11), (28, 8)]: p.dot(x, y, "#ff8a3a").dot(x, y - 1, "#ffd24a")
    p.dot(3, 10, "#8a7a7a")
    return p.im

# ---------------------------------------------------------------- batch 3 guns
def toaster():
    p = Px(38, 20)
    grip(p, 7, "#5a5a66")
    p.rect(5, 6, 25, 13, "#c8ccd4").rect(10, 2, 19, 5, "#e8b060").rect(26, 8, 27, 10, "#3a3440")
    p.outline()
    p.line([(6, 7), (24, 7)], "#f0f4f8").line([(6, 12), (24, 12)], "#9aa0aa").line([(11, 2), (18, 2)], "#f4d090").dot(14, 4, "#c88a40")
    p.dot(21, 10, "#ef4b3f").dot(22, 10, "#ef4b3f")
    return p.im

def sourdough():
    p = Px(38, 20)
    grip(p)
    p.rect(6, 3, 20, 15, "#d8eef4").rect(5, 1, 21, 2, "#8a5a36").rect(21, 8, 27, 10, "#8a929e")
    p.outline()
    p.rect(7, 7, 19, 14, "#f0e0b8").line([(7, 7), (19, 7)], "#fff4d8").line([(7, 4), (7, 6)], "#ffffff")
    for x, y in ((10, 10), (15, 12), (17, 9)): p.dot(x, y, "#c8a870")
    return p.im

def mirror():
    p = Px(38, 20)
    grip(p, 7, "#3a2a3a")
    p.rect(5, 6, 22, 12, "#ff9ad8").rect(9, 5, 12, 13, "#ff3045").ell(22, 4, 30, 14, "#e8f8ff")
    p.outline()
    p.line([(6, 7), (21, 7)], "#ffd8f0").line([(6, 11), (21, 11)], "#d86aa8").line([(24, 6), (26, 5)], "#ffffff").dot(27, 9, "#ffb8e0")
    return p.im

def pantry_cannon():
    p = Px(38, 20)
    grip(p)
    p.rect(4, 5, 26, 13, "#8a5a36").rect(26, 4, 30, 14, "#5a5a66")
    p.outline()
    for x in (8, 16, 24): p.line([(x, 5), (x, 13)], "#8a929e")
    p.line([(5, 6), (25, 6)], "#a8744a").dot(28, 7, "#ef4b3f").dot(29, 9, "#6cc456").dot(28, 11, "#ffdf5a")
    return p.im

def cookbook():
    """Chaos Cookbook: a thick red book held open, pages flapping out the front."""
    p = Px(38, 20)
    grip(p, 7, "#5a1a24")
    p.rect(4, 4, 18, 14, "#ff3045").rect(18, 5, 21, 13, "#f8f0dc").poly([(21, 5), (28, 2), (29, 8), (21, 9)], "#f8f0dc").poly([(21, 10), (29, 11), (27, 16), (21, 13)], "#efe4c8")
    p.outline()
    p.line([(5, 5), (17, 5)], "#ff7a8a").rect(9, 7, 13, 11, "#ffd23d").dot(11, 9, "#ff3045").line([(5, 13), (17, 13)], "#b81a30")
    for y in (6, 8, 10, 12): p.dot(19, y, "#c8b898")
    p.line([(23, 5), (27, 4)], "#c8b898").line([(23, 11), (27, 12)], "#c8b898")
    return p.im

def puppet_ladle():
    """Puppet Master Ladle: a deep purple ladle with a marionette cross on top and strings hanging into the bowl."""
    p = Px(38, 20)
    grip(p, 7, "#3a2a4a")
    p.rect(4, 9, 20, 11, "#8a6aaa").ell(19, 7, 30, 16, "#c890ff").rect(9, 1, 19, 2, "#a8744a").rect(13, 0, 14, 4, "#a8744a")
    p.outline()
    p.line([(5, 9), (19, 9)], "#b89ad8").ell(21, 9, 28, 14, "#6a4a8a").dot(22, 10, "#e8d0ff").line([(20, 8), (24, 8)], "#e8d0ff")
    for x0, x1 in ((10, 22), (14, 25), (18, 27)): p.line([(x0, 3), (x1, 9)], "#f4ecff")
    return p.im

def sauce_brush():
    """Sauce Circle Brush: a fat pastry brush, its bristles soaked in hot sauce and dripping."""
    p = Px(38, 20)
    grip(p, 7, "#5a3a24")
    p.rect(3, 9, 17, 11, "#c8945a").rect(17, 7, 20, 13, "#b8c0c8").poly([(21, 6), (29, 7), (31, 10), (29, 13), (21, 14)], "#f0d8a8").poly([(25, 6), (29, 7), (31, 10), (29, 13), (25, 14)], "#e8442a").rect(27, 14, 28, 16, "#e8442a")
    p.outline()
    p.line([(4, 9), (16, 9)], "#e8b880").line([(18, 8), (18, 12)], "#e8eef4")
    for y in (8, 10, 12): p.line([(22, y), (24, y)], "#d8b880")
    p.dot(27, 8, "#ff9a7a").dot(28, 9, "#ff9a7a").dot(27, 15, "#ff9a7a")
    return p.im

def grilled_cheese():
    """Grilled Cheese Obama Sandwich: a big toasted sandwich held at the crust, melted cheese oozing out the side."""
    p = Px(38, 20)
    grip(p, 7, "#8a5a24")
    p.rect(4, 4, 27, 8, "#d8913a").rect(4, 11, 27, 15, "#c8802e").rect(5, 8, 28, 11, "#ffc23d").poly([(20, 11), (24, 11), (23, 16), (21, 16)], "#ffc23d").poly([(27, 8), (31, 9), (30, 11), (27, 11)], "#ffc23d")
    p.outline()
    p.line([(5, 5), (26, 5)], "#f0b860").line([(5, 12), (26, 12)], "#e0a050").line([(6, 9), (26, 9)], "#ffe28a")
    for x in (9, 15, 21): p.line([(x, 6), (x + 2, 6)], "#a8642a").line([(x + 1, 14), (x + 3, 14)], "#a8642a")
    p.dot(22, 15, "#ffe28a").dot(29, 9, "#ffe28a")
    return p.im

def michelin_wand():
    """Michelin Star Wand: a black-and-gold baton with a big gold star on the end."""
    p = Px(38, 20)
    grip(p, 7, "#2a2030")
    p.rect(4, 9, 22, 11, "#2a2030").rect(4, 9, 7, 11, "#d8a830").rect(19, 9, 21, 11, "#d8a830").poly(star(28, 10, 8, 3.4), "#ffd23d")
    p.outline()
    p.line([(8, 9), (18, 9)], "#5a4a64").poly(star(28, 10, 4, 1.8), "#fff4b0").dot(27, 6, "#ffffff").dot(34, 5, "#fff4b0").dot(33, 16, "#fff4b0")
    return p.im

def yesterday():
    """Yesterday's Special: a violet takeout box of leftovers with a little clock stuck on, ghost steam curling off."""
    p = Px(38, 20)
    grip(p, 7, "#3a2a4a")
    p.poly([(6, 6), (26, 6), (24, 15), (8, 15)], "#9a7ad8").rect(5, 4, 27, 6, "#b8a0ff").ell(21, 7, 30, 16, "#f4ecff")
    p.outline()
    p.line([(7, 7), (24, 7)], "#c8b8ff").line([(9, 10), (19, 10)], "#7a5ab8").line([(25, 11), (25, 9)], O).line([(25, 11), (27, 11)], O).dot(23, 8, "#ffffff")
    p.dot(10, 2, "#d8ccff").dot(11, 1, "#d8ccff").dot(15, 2, "#d8ccff").dot(16, 0, "#d8ccff")
    return p.im

def drum_kit():
    """Pots & Pans Drum Kit: a steel pot drum with a red band, two wooden spoon drumsticks crossed on top."""
    p = Px(38, 20)
    grip(p, 7, "#5a3a24")
    p.rect(8, 8, 28, 16, "#b8c0c8").ell(8, 5, 28, 11, "#d8dee6").rect(8, 13, 28, 14, "#d8442a")
    p.outline()
    p.ell(10, 6, 26, 10, "#eef2f6").line([(9, 15), (27, 15)], "#8a929e")
    for a, b in (((11, 1), (21, 7)), ((27, 1), (17, 7))):
        p.line([(a[0], a[1] + 1), (b[0], b[1] + 1)], O).line([a, b], "#c8945a")
        p.rect(a[0] - 1, a[1] - 1, a[0], a[1], "#e8b880")
    return p.im

# ---------------------------------------------------------------- batch 4 guns (kitchen gadgets)
def grater():
    p = Px(38, 20)
    grip(p, 7, "#5a5a66")
    p.rect(5, 3, 25, 13, "#c8ccd4").rect(25, 7, 28, 10, "#8a929e")
    p.outline()
    p.line([(6, 4), (24, 4)], "#eef2f6").line([(6, 12), (24, 12)], "#9aa0aa")
    for x in range(8, 24, 3): p.dot(x, 7, "#5a5a66").dot(x + 1, 10, "#5a5a66")
    p.dot(27, 6, "#ffd34d").dot(28, 11, "#ffd34d")
    return p.im

def kitchen_timer():
    p = Px(38, 20)
    grip(p, 7, "#5a3a24")
    p.ell(5, 2, 20, 16, "#ef4b3f").rect(19, 7, 27, 10, "#c8ccd4").rect(11, 0, 14, 2, "#6cc456")
    p.outline()
    p.ell(8, 5, 17, 13, "#fff4e0").line([(12, 9), (12, 6)], O).line([(12, 9), (15, 9)], O).dot(7, 4, "#ff9a8a").line([(20, 8), (26, 8)], "#eef2f6")
    return p.im

def bolas():
    p = Px(38, 20)
    grip(p)
    p.rect(4, 8, 18, 11, WOOD).ell(18, 1, 25, 8, "#f4d070").ell(18, 11, 25, 18, "#f4d070")
    p.outline()
    p.line([(21, 7), (21, 12)], "#fff0b0").dot(20, 3, "#fff8d8").dot(20, 13, "#fff8d8").line([(5, 9), (17, 9)], "#a8744a")
    return p.im

def vacuum():
    p = Px(38, 20)
    grip(p, 7, "#3a3440")
    p.rect(4, 5, 20, 13, "#6a8ac8").rect(20, 7, 26, 11, "#5a5a66").rect(26, 4, 29, 14, "#3a3440")
    p.outline()
    p.line([(5, 6), (19, 6)], "#a8c0f0").rect(9, 8, 13, 11, "#d8b890").dot(10, 9, "#f0e0c8").line([(27, 5), (27, 13)], "#6a6070")
    return p.im

def flipper():
    p = Px(38, 20)
    grip(p, 7, "#5a3a24")
    p.rect(5, 9, 20, 10, "#8a929e").rect(20, 3, 32, 16, "#c8ccd4")
    p.outline()
    for x in (23, 26, 29): p.line([(x, 5), (x, 14)], "#6a7280")
    p.line([(21, 4), (31, 4)], "#eef2f6").line([(6, 9), (19, 9)], "#c8ccd4")
    return p.im

def cooker():
    p = Px(38, 20)
    grip(p, 7, "#3a3440")
    p.rect(5, 6, 24, 15, "#c8643a").rect(4, 4, 25, 6, "#8a3a24").rect(12, 2, 17, 3, "#3a3440").rect(24, 8, 28, 11, "#5a5a66")
    p.outline()
    p.line([(6, 8), (23, 8)], "#e89060").rect(9, 10, 12, 12, "#fff4e0").dot(20, 12, "#6cc456").dot(21, 12, "#ef4b3f")
    return p.im

def gingerbread():
    p = Px(38, 20)
    grip(p)
    p.rect(4, 7, 24, 14, "#c87a3a").poly([(4, 7), (14, 1), (24, 7)], "#c87a3a").rect(24, 8, 28, 12, "#8a4a20")
    p.outline()
    p.line([(5, 7), (23, 7)], "#ffffff").dot(9, 10, "#ef4b3f").dot(14, 11, "#6cc456").dot(19, 10, "#ffffff").rect(13, 4, 15, 5, "#ffffff")
    return p.im

def tipflip():
    p = Px(38, 20)
    grip(p, 7, "#5a3a24")
    p.rect(5, 3, 20, 15, "#d8eef4").rect(4, 1, 21, 3, "#c8a050").rect(20, 7, 27, 10, "#c8a050")
    p.outline()
    for x, y in ((8, 12), (11, 13), (14, 12), (10, 10), (17, 13), (13, 9), (16, 10)): p.dot(x, y, "#ffd23d")
    p.line([(7, 5), (7, 8)], "#ffffff").line([(21, 8), (26, 8)], "#ffe8a0")
    return p.im

# ---------------------------------------------------------------- batch 5 guns (kitchen tricks)
def stinkbomb():
    p = Px(38, 20)
    grip(p, 7, "#5a3a24")
    p.poly([(4, 14), (23, 14), (23, 5), (4, 11)], "#e8d050").rect(23, 8, 28, 11, "#8a929e")
    p.outline()
    p.line([(5, 11), (22, 6)], "#fff4b0").ell(8, 11, 10, 13, "#c8a830").ell(14, 9, 16, 11, "#c8a830").dot(19, 11, "#c8a830").dot(20, 8, "#c8a830")
    p.dot(13, 3, "#8ab040").dot(14, 2, "#8ab040").dot(13, 1, "#8ab040").dot(18, 2, "#8ab040").dot(19, 1, "#8ab040")
    return p.im

def cutter():
    p = Px(38, 20)
    grip(p, 7, "#3a3440")
    p.rect(4, 5, 19, 14, "#4a7ac8").rect(19, 8, 23, 11, "#c8ccd4").poly(star(28, 9.5, 5.5, 2.4), "#d8dee6")
    p.outline()
    p.line([(5, 6), (18, 6)], "#8ab0f0").ell(8, 8, 14, 12, "#e8b070").dot(10, 9, "#8a5a36").dot(12, 11, "#8a5a36").poly(star(28, 9.5, 3, 1.3), "#e8b070")
    return p.im

def saucepan():
    p = Px(38, 20)
    p.rect(1, 9, 9, 11, "#3a3440").rect(9, 5, 24, 14, "#c8ccd4").poly([(24, 6), (30, 8), (24, 10)], "#c8ccd4")
    p.outline()
    p.rect(10, 5, 23, 7, "#d8442a").line([(10, 12), (23, 12)], "#9aa0aa").dot(12, 9, "#ffffff").dot(13, 9, "#ffffff").dot(27, 8, "#d8442a").dot(28, 8, "#d8442a")
    return p.im

def dynamo():
    p = Px(38, 20)
    grip(p, 7, "#5a3a24")
    p.rect(4, 8, 15, 11, "#c8ccd4").ell(8, 1, 15, 8, "#e8c040")
    p.line([(15, 9), (20, 5), (27, 6), (30, 9), (27, 13), (20, 14), (15, 10)], "#d8dee6").line([(15, 9), (30, 9)], "#d8dee6")
    p.outline()
    p.dot(11, 4, "#8a6a20").dot(9, 2, "#fff0a0").dot(14, 6, "#fff0a0").line([(5, 9), (14, 9)], "#ffffff")
    return p.im

def boiler():
    p = Px(38, 20)
    grip(p, 7, "#3a3440")
    p.rect(4, 9, 22, 15, "#5a7ab0").rect(6, 3, 20, 9, "#c8ccd4").rect(22, 7, 27, 10, "#5a5a66")
    p.outline()
    p.line([(5, 10), (21, 10)], "#8ab0e0").line([(7, 4), (19, 4)], "#ffffff").dot(12, 6, "#9fd8ff").dot(15, 7, "#9fd8ff")
    p.dot(10, 1, "#ffffff").dot(11, 0, "#ffffff").dot(15, 1, "#ffffff")
    return p.im

def reduction():
    p = Px(38, 20)
    grip(p, 7, "#3a3440")
    p.rect(4, 5, 18, 14, "#5a1a34").rect(18, 7, 22, 12, "#5a1a34").poly([(22, 8), (29, 9), (29, 10), (22, 11)], "#e8e0d0")
    p.outline()
    p.rect(7, 8, 14, 12, "#f4e8d0").line([(8, 10), (13, 10)], "#8a3a5a").line([(5, 6), (17, 6)], "#8a3a5a").dot(28, 9, "#ffffff")
    return p.im

def cutout_box():
    p = Px(38, 20)
    grip(p, 7, "#5a3a24")
    p.rect(4, 3, 24, 15, "#c89a60")
    p.outline()
    p.ell(10, 4, 13, 7, "#ffffff").ell(13, 3, 16, 6, "#ffffff").ell(16, 4, 19, 7, "#ffffff").rect(11, 6, 18, 9, "#ffffff")
    p.rect(4, 12, 24, 13, "#e8d8a0").line([(5, 4), (23, 4)], "#e0b880")
    return p.im

def juicer():
    p = Px(38, 20)
    grip(p, 7, "#3a3440")
    p.rect(4, 8, 22, 14, "#e8eef4").ell(6, 1, 18, 9, "#e8502a").rect(22, 8, 28, 11, "#c8ccd4")
    p.outline()
    p.rect(5, 10, 21, 13, "#c8283a").ell(8, 3, 16, 8, "#a8182a").line([(12, 3), (12, 8)], "#ff9a7a").line([(9, 5), (15, 5)], "#ff9a7a")
    p.dot(27, 8, "#ffffff").dot(27, 11, "#ffffff").line([(5, 9), (21, 9)], "#ffffff")
    return p.im

# ---------------------------------------------------------------- meme weapons (user: "meme weapons")
def stonks():
    """Stonks Soup Ladle: a green ladle, a rising chart arrow on the bowl."""
    p = Px(38, 20)
    grip(p, 7, "#2a4a2a")
    p.rect(4, 9, 19, 11, "#6a8a6a").ell(18, 5, 30, 16, "#3ec85a")
    p.outline()
    p.line([(5, 9), (18, 9)], "#9ab89a").ell(20, 8, 28, 14, "#1f7a34")
    p.line([(21, 13), (23, 11), (25, 12), (27, 8)], "#e8ffe8").dot(26, 8, "#e8ffe8").dot(27, 9, "#e8ffe8")
    return p.im

def bonk():
    """Bonk Baguette: a long, crusty baguette held at one end."""
    p = Px(38, 20)
    grip(p, 7, "#8a5a24")
    p.ell(3, 6, 35, 13, "#d89a48")
    p.outline()
    p.line([(6, 7), (31, 7)], "#f0c070").line([(6, 12), (32, 12)], "#a86a2a")
    for x in (12, 18, 24, 30): p.line([(x, 8), (x - 2, 11)], "#fff0c8")
    return p.im

def aura():
    """Aura Farmer Grinder: a golden pepper mill turned on its side, glinting."""
    p = Px(38, 20)
    grip(p, 7, "#5a3a24")
    p.rect(4, 6, 22, 13, "#ffd23d").rect(22, 7, 26, 12, "#c89a20").rect(26, 8, 28, 11, "#3a3036").ell(1, 8, 5, 11, "#c89a20")
    p.outline()
    p.line([(5, 7), (21, 7)], "#fff4b0").line([(5, 12), (21, 12)], "#c89a20")
    for x in (9, 14, 19): p.line([(x, 8), (x, 11)], "#e8b020")
    p.dot(11, 9, "#ffffff").dot(30, 5, "#fff4b0").dot(31, 4, "#ffffff").dot(32, 5, "#fff4b0").dot(31, 6, "#fff4b0")
    return p.im

def sadonion():
    """Emotional Damage Onion: a sad purple onion on a stick, one tear rolling."""
    p = Px(38, 20)
    grip(p, 7, "#5a3a4a")
    p.rect(4, 9, 15, 11, "#a8a0b0").ell(14, 3, 29, 17, "#c88ad8").poly([(27, 7), (32, 10), (27, 13)], "#c88ad8").rect(30, 9, 33, 10, "#6cc456")
    p.outline()
    p.line([(16, 6), (19, 4)], "#f0d0ff").line([(18, 6), (18, 15)], "#a86ab8").line([(23, 5), (23, 16)], "#a86ab8")
    p.dot(20, 9, O).dot(25, 9, O).line([(20, 13), (21, 12), (24, 12), (25, 13)], O).dot(20, 10, "#7fd0ff").dot(20, 11, "#7fd0ff")
    return p.im

def skillissue():
    """Skill Issue Skillet: a red enamel pan with a white rim, held by its long handle."""
    p = Px(38, 20)
    p.rect(1, 9, 15, 11, "#3a2a2a").ell(15, 2, 35, 17, "#e8392f")
    p.outline()
    p.ell(17, 4, 33, 15, "#f8f0e8").ell(19, 6, 31, 13, "#2e2a30").line([(21, 7), (27, 6)], "#6a6470")
    p.dot(3, 10, "#8a7a7a").dot(24, 10, "#ff8a7a").dot(25, 10, "#ff8a7a")
    return p.im

def rizz():
    """Rizz Ricotta: a tub of ricotta with a heart nozzle."""
    p = Px(38, 20)
    grip(p, 7, "#8a3a5a")
    p.rect(4, 5, 21, 14, "#fff4f0").rect(21, 7, 24, 12, "#ff8ac0").poly([(24, 6), (27, 5), (29, 7), (31, 5), (34, 6), (34, 9), (29, 14), (24, 9)], "#ff5aa0")
    p.outline()
    p.line([(5, 6), (20, 6)], "#ffffff").line([(5, 13), (20, 13)], "#e8d8d8").rect(8, 8, 16, 11, "#ff8ac0").dot(12, 9, "#ffffff").dot(27, 7, "#ffc8e0")
    return p.im

def lag():
    """Lag Spike Bagel: a bagel on a launcher, a little loading wheel above it."""
    p = Px(38, 20)
    grip(p, 7, "#4a4a5a")
    p.rect(4, 8, 18, 12, "#8a96a4").ell(18, 3, 33, 17, "#d8944a")
    p.outline()
    p.line([(5, 8), (17, 8)], "#c8d0da").ell(23, 8, 28, 12, O).line([(20, 6), (24, 4)], "#f0c080")
    for (x, y) in [(21, 13), (29, 6), (30, 13), (25, 15)]: p.dot(x, y, "#fff4d8")
    p.dot(9, 3, "#ffffff").dot(11, 2, "#c8d0da").dot(13, 3, "#8a96a4").dot(11, 5, "#5a6470")
    return p.im

def ohio():
    """Only In Ohio Okra: a fat okra pod pointing forward, its ridges glowing an odd teal."""
    p = Px(38, 20)
    grip(p, 7, "#2a4a2a")
    p.poly([(4, 6), (24, 5), (35, 10), (24, 15), (4, 14)], "#5aa83a").rect(1, 8, 4, 12, "#3a7a2a")
    p.outline()
    p.line([(6, 7), (24, 7)], "#8ad86a").line([(6, 10), (30, 10)], "#8ad86a").line([(6, 13), (24, 13)], "#8ad86a")
    p.line([(6, 8), (22, 8)], "#3a8a2a").line([(6, 12), (22, 12)], "#3a8a2a").dot(30, 10, "#7affe0").dot(27, 9, "#7affe0").dot(16, 6, "#c8ffb0")
    return p.im

def hook():
    """Ravenous Meat Hook: a rusty butcher's hook on a chain, drooling green."""
    p = Px(38, 20)
    grip(p, 7, "#2a1e1e")
    p.rect(4, 7, 14, 13, "#4a3a3a").rect(14, 9, 24, 11, "#7a7a84")
    p.poly([(24, 4), (30, 2), (35, 6), (35, 12), (31, 17), (26, 17), (24, 14), (28, 14), (31, 11), (31, 7), (27, 6)], "#9a9aa6")
    p.outline()
    p.line([(5, 8), (13, 8)], "#6a5656").dot(16, 10, "#4a4a54").dot(20, 10, "#4a4a54").line([(27, 4), (31, 4)], "#d0d0d8")
    for (x, y) in [(33, 8), (29, 15), (8, 11)]: p.dot(x, y, "#9a4a2a")
    p.dot(25, 15, "#8cff3a").dot(25, 17, "#5ac02a")
    return p.im

def coinop():
    """Coin-Op Cannon: a red arcade cabinet of a gun, a coin slot on top and a gold barrel."""
    p = Px(38, 20)
    grip(p, 7, "#2a1a1a")
    p.rect(3, 4, 20, 15, "#b02a2a").rect(20, 6, 35, 13, "#ffcf3a")
    p.outline()
    p.rect(9, 5, 14, 6, "#1a1010").line([(4, 5), (8, 5)], "#e05050").rect(6, 9, 17, 12, "#2a1a3a")
    p.dot(8, 10, "#8cff3a").dot(11, 10, "#ff5aa0").dot(14, 10, "#4fc3ff")
    p.line([(21, 7), (34, 7)], "#fff0a0").line([(21, 12), (34, 12)], "#c8942a").rect(33, 8, 35, 11, "#8a6a1a")
    return p.im

def spoil():
    """Spoiled Milk Sprayer: a bulging milk carton with a spray nozzle, gone green at the seams."""
    p = Px(38, 20)
    grip(p, 7, "#3a3a2a")
    p.poly([(4, 6), (10, 2), (16, 6), (17, 16), (4, 16)], "#eef0e0").rect(17, 9, 30, 12, "#b8c8a0").rect(30, 8, 34, 13, "#8ab05a")
    p.outline()
    p.line([(5, 7), (15, 7)], "#c8e0a0").rect(6, 10, 14, 13, "#4f8fd0").dot(9, 11, "#ffffff")
    for (x, y) in [(5, 15), (15, 12), (12, 4), (31, 9)]: p.dot(x, y, "#8cff3a")
    p.dot(36, 7, "#c8ff8a").dot(37, 13, "#c8ff8a")
    return p.im

def lantern():
    """Blackout Lantern: a black iron lantern, a violet flame that eats the light."""
    p = Px(38, 20)
    grip(p, 7, "#1a1a22")
    p.rect(4, 8, 16, 12, "#2a2a34").rect(16, 3, 33, 17, "#1e1e28")
    p.outline()
    p.rect(19, 6, 30, 14, "#3a1a6a").ell(21, 7, 28, 14, "#7a5cff").ell(23, 9, 26, 13, "#e0d0ff")
    p.line([(16, 3), (33, 3)], "#4a4a58").line([(16, 17), (33, 17)], "#4a4a58").line([(24, 3), (24, 6)], "#4a4a58")
    p.dot(5, 9, "#4a4a58").dot(31, 5, "#8cff3a")
    return p.im

def peeler():
    """Possessed Peeler: a veggie peeler with one wide green eye on its blade."""
    p = Px(38, 20)
    grip(p, 7, "#2a3a22")
    p.rect(4, 8, 18, 12, "#4a5a3a").poly([(18, 5), (34, 5), (36, 10), (34, 15), (18, 15)], "#b8c0c8")
    p.outline()
    p.rect(21, 9, 33, 11, "#1a1a1a").ell(23, 6, 29, 13, "#f0fff0").ell(25, 8, 28, 12, "#8cff3a").dot(26, 10, "#0a0a0a")
    p.line([(5, 9), (17, 9)], "#6a8a4a").dot(19, 6, "#ffffff").dot(33, 14, "#8cff3a")
    return p.im

def doughball():
    """Snowball Dough: a rolling pin on a stock, a fat ball of dough loaded on its end."""
    p = Px(38, 20)
    grip(p, 7, "#5a3a22")
    p.rect(3, 8, 20, 12, "#c8945a").rect(1, 9, 3, 11, "#8a5a32").ell(19, 2, 36, 18, "#f2dcaa")
    p.outline()
    p.line([(4, 9), (19, 9)], "#e8b87a").line([(22, 5), (27, 3)], "#fff4d8").dot(30, 12, "#d8b880").dot(25, 14, "#d8b880").dot(31, 7, "#e0c890")
    return p.im

def portal():
    """Portal Waffles: a waffle iron gun, one blue and one orange waffle glowing in its jaws."""
    p = Px(38, 20)
    grip(p, 7, "#2a2a32")
    p.rect(4, 6, 18, 14, "#5a5a66").rect(18, 3, 35, 9, "#4fc3ff").rect(18, 11, 35, 17, "#ff9a3c")
    p.outline()
    for x in (21, 25, 29, 33): p.line([(x, 4), (x, 8)], "#2a8ac8").line([(x, 12), (x, 16)], "#c86a1a")
    p.line([(5, 7), (17, 7)], "#8a8a96").dot(8, 10, "#4fc3ff").dot(12, 10, "#ff9a3c")
    return p.im

def fusion():
    """Fusion Cuisine Wok: a black wok on a handle, fire, ice and lightning dancing over it."""
    p = Px(38, 20)
    grip(p, 7, "#2a2a2a")
    p.rect(2, 10, 14, 13, "#5a4a3a").ell(13, 8, 36, 18, "#2a2a32")
    p.outline()
    p.line([(15, 11), (34, 11)], "#5a5a6a").dot(18, 9, "#ff7a2a").dot(19, 7, "#ffd23d").dot(24, 8, "#9ff0ff").dot(25, 6, "#e8ffff").dot(30, 9, "#ffe84a").dot(31, 6, "#ffffff")
    p.dot(21, 5, "#ff7a2a").dot(28, 4, "#9ff0ff").dot(33, 5, "#ffe84a")
    return p.im

def protein():
    """Protein Shaker: a big shaker bottle, a scoop of powder on the lid."""
    p = Px(38, 20)
    grip(p, 7, "#3a2a2a")
    p.rect(3, 8, 14, 12, "#5a5a66").rect(14, 4, 32, 16, "#ff8a4a").rect(32, 7, 35, 13, "#3a3a44")
    p.outline()
    p.line([(15, 5), (31, 5)], "#ffc89a").rect(18, 8, 28, 12, "#fff4e0").dot(20, 10, "#ff8a4a").dot(23, 10, "#ff8a4a").dot(26, 10, "#ff8a4a").line([(15, 15), (31, 15)], "#c85a2a")
    return p.im

def star(cx, cy, ro, ri, n=5):
    import math
    return [(cx + (ro if i % 2 == 0 else ri) * math.cos(-math.pi / 2 + i * math.pi / n), cy + (ro if i % 2 == 0 else ri) * math.sin(-math.pi / 2 + i * math.pi / n)) for i in range(2 * n)]

def ghosted(im):
    """A pale, see-through copy (the Double Boiler's second shot)."""
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a: px[x, y] = ((r + 255) // 2, (g + 255) // 2, (b + 255) // 2, 150)
    return im

def cardboard_chef():
    p = Px(18, 30)
    p.ell(4, 0, 13, 6, "#c89a60").rect(5, 4, 12, 8, "#c89a60").ell(4, 7, 13, 15, "#c89a60").rect(2, 15, 15, 26, "#c89a60").rect(6, 26, 11, 28, "#a87a40")
    p.outline()
    p.ell(5, 1, 12, 5, "#ffffff").rect(6, 5, 11, 7, "#ffffff").ell(5, 8, 12, 14, "#f4c8a0")
    p.dot(7, 10, O).dot(10, 10, O).line([(7, 12), (10, 12)], O).dot(6, 11, "#ff9a8a").dot(11, 11, "#ff9a8a")
    p.rect(3, 16, 14, 25, "#ffffff").rect(6, 15, 11, 16, "#ef4b3f").dot(8, 19, "#9aa4b0").dot(8, 22, "#9aa4b0")
    p.line([(3, 20), (5, 21)], "#d8d0c0").line([(14, 20), (12, 21)], "#d8d0c0").line([(2, 15), (2, 26)], "#a87a40")
    return p.im

# ---------------------------------------------------------------- shots (centred, pointing right)
def shot(w, h, build):
    p = Px(w, h); build(p); return p.im

SHOTS = {
    "soy": lambda: shot(8, 7, lambda p: (p.ell(1, 1, 6, 5, "#4a2c1c"), p.outline(), p.dot(2, 2, "#a07050"))),
    "edamame": lambda: shot(11, 7, lambda p: (p.ell(1, 1, 9, 5, "#5aa84a"), p.outline(), p.dot(3, 2, "#c8f0a8"), p.dot(6, 2, "#c8f0a8"))),
    "edamame_split": lambda: shot(6, 6, lambda p: (p.ell(1, 1, 4, 4, "#a8e080"), p.outline(), p.dot(2, 2, "#e8ffd8"))),
    "ginger": lambda: shot(9, 6, lambda p: (p.ell(1, 1, 7, 4, "#ffb0c0"), p.outline(), p.line([(2, 2), (5, 2)], "#ffe0e8"))),
    "squidink": lambda: shot(10, 10, lambda p: (p.ell(1, 1, 8, 8, "#2a2036"), p.outline(), p.dot(3, 3, "#8a7aaa"))),
    "onigiri": lambda: shot(11, 10, lambda p: (p.poly([(1, 8), (5, 1), (9, 8)], RICE), p.outline(), p.rect(3, 6, 7, 8, NORI))),
    "takoyaki": lambda: shot(9, 9, lambda p: (p.ell(1, 1, 7, 7, "#d8904a"), p.outline(), p.line([(2, 3), (6, 3)], "#6a3a1a"), p.dot(3, 4, "#ffffff"))),
    "nori": lambda: shot(8, 22, lambda p: (p.rect(1, 1, 6, 20, NORI), p.outline(), p.line([(3, 2), (3, 19)], NORI_HI), p.dot(5, 6, NORI_HI), p.dot(5, 14, NORI_HI))),
    "eel": lambda: shot(14, 7, lambda p: ([p.rect(x, 3 + round(1.5 * __import__("math").sin(x)), x, 4 + round(1.5 * __import__("math").sin(x)), "#4fb8e8") for x in range(1, 9)],
                                         p.ell(8, 1, 12, 5, "#4fb8e8"), p.outline(), p.dot(10, 2, "#ffffff"))),
    "sashimi": lambda: shot(14, 5, lambda p: (p.poly([(1, 1), (10, 1), (12, 2), (1, 3)], "#e8eef4"), p.outline(), p.line([(2, 1), (9, 1)], "#ffffff"))),
    "fugu": lambda: shot(13, 13, lambda p: (p.ell(2, 2, 10, 10, "#f2d070"), [p.dot(x, y, "#8a6a30") for (x, y) in [(6, 0), (0, 6), (12, 6), (6, 12), (1, 1), (11, 11), (1, 11), (11, 1)]],
                                             p.outline(), p.dot(8, 5, "#ffffff"), p.dot(4, 4, "#fff0b0"))),
    "fugu_split": lambda: shot(8, 3, lambda p: (p.rect(1, 1, 6, 1, "#e8c070"), p.outline())),
    "dragonroll": lambda: shot(16, 11, lambda p: (p.rect(1, 3, 9, 8, "#6cc456"), p.poly([(9, 2), (14, 4), (14, 7), (9, 9)], "#6cc456"), p.outline(),
                                                   p.rect(2, 7, 8, 8, RICE), p.dot(11, 4, "#ef4b3f"), p.line([(10, 7), (14, 7)], "#ffffff"))),
    "toaster": lambda: shot(11, 11, lambda p: (p.rect(1, 3, 9, 9, "#c88a40"), p.ell(1, 1, 9, 6, "#c88a40"), p.outline(), p.rect(2, 4, 8, 8, "#f4d090"), p.ell(2, 2, 8, 6, "#f4d090"), p.dot(4, 4, "#fff4c8"))),
    "sourdough": lambda: shot(10, 9, lambda p: (p.ell(1, 1, 8, 7, "#f0e0b8"), p.outline(), p.dot(3, 2, "#ffffff"), p.dot(4, 2, "#ffffff"), p.dot(6, 5, "#c8a870"), p.dot(3, 5, "#d8c090"))),
    "mirror": lambda: shot(9, 9, lambda p: (p.poly([(4, 0), (8, 4), (4, 8), (0, 4)], "#ff9ad8"), p.outline(), p.dot(4, 4, "#ffffff"), p.dot(3, 3, "#ffd8f0"))),
    "pantry": lambda: shot(7, 6, lambda p: (p.ell(1, 1, 5, 4, "#e8c890"), p.outline(), p.dot(2, 2, "#fff0c8"))),
    **{"pantry_" + k: (lambda k=k: Image.open(os.path.join(OUT, "ing_%s.png" % k)).convert("RGBA")) for k in ("veg", "greens", "protein", "sweet", "spice")},
    "cookbook": lambda: shot(10, 9, lambda p: (p.poly([(1, 2), (8, 1), (9, 7), (2, 8)], "#f8f0dc"), p.outline(), p.line([(3, 3), (7, 3)], "#c8b898"), p.line([(3, 5), (7, 5)], "#c8b898"), p.dot(6, 6, "#ff3045"))),
    "puppet": lambda: shot(11, 9, lambda p: (p.ell(2, 1, 9, 7, "#c890ff"), p.line([(0, 2), (2, 4)], "#f4ecff"), p.outline(), p.dot(4, 3, "#f4e8ff"), p.dot(5, 2, "#f4e8ff"), p.dot(7, 5, "#8a5ab8"))),
    "brush": lambda: shot(9, 11, lambda p: (p.poly([(4, 1), (7, 6), (6, 9), (2, 9), (1, 6)], "#e8442a"), p.outline(), p.dot(3, 6, "#ff9a7a"), p.dot(3, 5, "#ffc8b0"))),
    "grilled": lambda: shot(12, 11, lambda p: (p.poly([(1, 1), (10, 1), (1, 9)], "#d8913a"), p.line([(2, 4), (6, 4)], "#ffc23d"), p.line([(2, 5), (5, 5)], "#ffc23d"), p.rect(2, 6, 2, 8, "#ffc23d"), p.outline(),
                                               p.line([(2, 2), (8, 2)], "#f0b860"), p.dot(4, 3, "#a8642a"), p.dot(7, 3, "#a8642a"))),
    "michelin": lambda: shot(13, 13, lambda p: (p.poly(star(6, 6.5, 5.5, 2.4), "#ffd23d"), p.outline(), p.poly(star(6, 6.5, 2.6, 1.1), "#fff4b0"), p.dot(6, 2, "#ffffff"))),
    "yesterday": lambda: shot(11, 11, lambda p: (p.ell(1, 1, 9, 9, "#b8a0ff"), p.outline(), p.ell(3, 3, 6, 6, "#e0d4ff"), p.dot(3, 3, "#ffffff"))),
    "yesterday_ghost": lambda: ghosted(shot(11, 11, lambda p: (p.ell(1, 1, 9, 9, "#b8a0ff"), p.outline(), p.ell(3, 3, 6, 6, "#e0d4ff"), p.dot(3, 3, "#ffffff")))),
    "drum": lambda: shot(11, 9, lambda p: (p.ell(1, 1, 9, 7, "#c8ccd4"), p.outline(), p.ell(3, 2, 7, 5, "#eef2f6"), p.dot(5, 4, "#8a929e"), p.dot(3, 3, "#ffffff"))),
    "duo": lambda: shot(7, 7, lambda p: (p.rect(1, 1, 5, 5, "#f8f6f0"), p.outline(), p.dot(2, 2, "#ffffff"), p.dot(4, 4, "#d8d0c8"))),
    "duo_pepper": lambda: shot(7, 7, lambda p: (p.ell(1, 1, 5, 5, "#3a3036"), p.outline(), p.dot(2, 2, "#7a6a70"))),
    "potlid": lambda: shot(9, 9, lambda p: (p.ell(1, 1, 7, 7, "#cfe8ff"), p.outline(), p.dot(3, 3, "#ffffff"), p.dot(5, 5, "#8a96a4"))),
    "freezer": lambda: shot(12, 7, lambda p: (p.poly([(1, 3), (5, 1), (10, 3), (5, 5)], "#bff0ff"), p.outline(), p.line([(3, 3), (8, 3)], "#ffffff"))),
    "revolver": lambda: shot(11, 5, lambda p: (p.rect(1, 1, 6, 3, "#c8a050"), p.poly([(7, 1), (9, 2), (7, 3)], "#e0883a"), p.outline(), p.line([(2, 1), (6, 1)], "#ffe0a0"))),
    "spore": lambda: shot(11, 11, lambda p: (p.ell(1, 3, 7, 9, "#9ad04a"), p.ell(4, 1, 9, 6, "#9ad04a"), p.ell(3, 4, 9, 9, "#9ad04a"), p.outline(),
                                             p.dot(5, 3, "#d8f8a0"), p.dot(3, 5, "#d8f8a0"), p.dot(7, 7, "#6a9a3a"))),
    "skillet": lambda: shot(10, 9, lambda p: (p.ell(1, 1, 8, 7, "#ff8a3a"), p.outline(), p.ell(3, 2, 6, 5, "#ffd24a"), p.dot(4, 3, "#ffffff"))),
    "harpoon": lambda: shot(20, 7, lambda p: (p.rect(1, 3, 14, 3, "#c8d4e0"), p.poly([(14, 1), (18, 3), (14, 5)], "#c8d4e0"), p.outline(), p.dot(15, 3, "#ffffff"))),
    "grater": lambda: shot(9, 6, lambda p: (p.rect(1, 2, 7, 3, "#ffd34d"), p.outline(), p.line([(2, 2), (6, 2)], "#fff0a0"))),
    "timer": lambda: shot(11, 12, lambda p: (p.ell(1, 2, 9, 10, "#ef4b3f"), p.rect(4, 1, 6, 1, "#6cc456"), p.outline(), p.ell(3, 4, 7, 8, "#fff4e0"), p.dot(5, 5, O), p.dot(5, 6, O), p.dot(6, 6, O), p.dot(2, 3, "#ff9a8a"))),
    "bolas": lambda: shot(9, 9, lambda p: (p.ell(1, 1, 7, 7, "#f4d070"), p.outline(), p.dot(3, 3, "#fff8d8"), p.dot(5, 5, "#d8a840"))),
    "vacuum": lambda: shot(7, 6, lambda p: (p.poly([(1, 2), (3, 1), (5, 2), (4, 4), (2, 4)], "#d8b890"), p.outline(), p.dot(3, 2, "#f0e0c8"))),
    "cooker": lambda: shot(18, 15, lambda p: (p.rect(3, 6, 14, 13, "#c8643a"), p.rect(2, 4, 15, 6, "#8a3a24"), p.rect(7, 2, 10, 3, "#3a3440"), p.rect(1, 8, 2, 9, "#8a3a24"), p.rect(15, 8, 16, 9, "#8a3a24"),
                                              p.outline(), p.line([(4, 7), (13, 7)], "#e89060"), p.rect(6, 9, 8, 11, "#fff4e0"), p.dot(12, 11, "#6cc456"))),
    "gingerbread": lambda: shot(11, 13, lambda p: (p.ell(3, 1, 7, 5, "#c87a3a"), p.rect(3, 5, 7, 9, "#c87a3a"), p.rect(1, 5, 9, 6, "#c87a3a"), p.rect(3, 9, 4, 11, "#c87a3a"), p.rect(6, 9, 7, 11, "#c87a3a"),
                                                   p.outline(), p.dot(4, 3, "#ffffff"), p.dot(6, 3, "#ffffff"), p.dot(5, 6, "#ef4b3f"), p.dot(5, 8, "#6cc456"), p.dot(1, 5, "#ffffff"), p.dot(9, 5, "#ffffff"))),
    "tipflip": lambda: shot(9, 9, lambda p: (p.ell(1, 1, 7, 7, "#ffd23d"), p.outline(), p.line([(3, 3), (3, 5)], "#fff4b0"), p.dot(5, 4, "#c89a20"), p.dot(5, 5, "#c89a20"))),
    "stinkbomb": lambda: shot(12, 10, lambda p: (p.poly([(1, 8), (10, 8), (10, 2), (1, 6)], "#e8d050"), p.outline(), p.line([(2, 6), (9, 3)], "#fff4b0"), p.dot(4, 7, "#c8a830"), p.dot(7, 5, "#c8a830"), p.dot(8, 7, "#c8a830"))),
    "cutter": lambda: shot(13, 13, lambda p: (p.poly(star(6, 6.5, 5.5, 2.4), "#d8dee6"), p.outline(), p.poly(star(6, 6.5, 3, 1.3), "#e8b070"), p.dot(6, 2, "#ffffff"))),
    "saucepan": lambda: shot(11, 8, lambda p: (p.ell(2, 1, 9, 6, "#d8442a"), p.poly([(0, 4), (3, 2), (3, 5)], "#d8442a"), p.outline(), p.dot(6, 2, "#ff9a7a"), p.dot(7, 2, "#ff9a7a"))),
    "dynamo": lambda: shot(9, 9, lambda p: (p.ell(1, 1, 7, 7, "#ffe8a0"), p.outline(), p.ell(3, 3, 5, 5, "#c8a030"), p.dot(2, 4, "#ffffff"), p.dot(6, 4, "#ffffff"), p.dot(4, 1, "#ffffff"))),
    "boiler": lambda: shot(10, 7, lambda p: (p.ell(1, 1, 6, 5, "#9fd8ff"), p.poly([(5, 1), (8, 3), (5, 5)], "#9fd8ff"), p.outline(), p.dot(3, 2, "#ffffff"))),
    "boiler_ghost": lambda: ghosted(shot(10, 7, lambda p: (p.ell(1, 1, 6, 5, "#9fd8ff"), p.poly([(5, 1), (8, 3), (5, 5)], "#9fd8ff"), p.outline(), p.dot(3, 2, "#ffffff")))),
    "reduction": lambda: shot(10, 7, lambda p: (p.ell(1, 1, 6, 5, "#8a3a5a"), p.poly([(5, 1), (8, 3), (5, 5)], "#8a3a5a"), p.outline(), p.dot(3, 2, "#c86a8a"))),
    "cutout": cardboard_chef,
    "juicer": lambda: shot(11, 6, lambda p: (p.ell(1, 1, 6, 4, "#e8502a"), p.poly([(5, 1), (9, 2), (9, 3), (5, 4)], "#e8502a"), p.outline(), p.dot(3, 2, "#ff9a6a"))),
    "stonks": lambda: shot(9, 9, lambda p: (p.ell(1, 1, 7, 7, "#3ec85a"), p.outline(), p.line([(2, 5), (4, 3), (6, 2)], "#e8ffe8"), p.dot(6, 3, "#e8ffe8"))),
    "aura": lambda: shot(9, 9, lambda p: (p.poly(star(4, 4.5, 4, 1.8, 4), "#ffd23d"), p.outline(), p.dot(4, 4, "#ffffff"))),
    "sadonion": lambda: shot(11, 9, lambda p: (p.ell(1, 1, 9, 7, "#e8c8f0"), p.outline(), p.ell(3, 3, 7, 5, "#a86ab8"), p.dot(4, 4, "#e8c8f0"), p.dot(6, 4, "#e8c8f0"))),
    "rizz": lambda: shot(11, 10, lambda p: (p.poly([(5, 8), (1, 4), (1, 2), (3, 1), (5, 3), (7, 1), (9, 2), (9, 4)], "#ff5aa0"), p.outline(), p.dot(3, 2, "#ffc8e0"))),
    "lag": lambda: shot(11, 11, lambda p: (p.ell(1, 1, 9, 9, "#d8944a"), p.ell(4, 4, 6, 6, O), p.outline(), p.line([(2, 3), (4, 2)], "#f0c080"), p.dot(7, 7, "#fff4d8"), p.dot(3, 7, "#fff4d8"))),
    "ohio": lambda: shot(11, 11, lambda p: (p.poly(star(5, 5, 5, 3, 5), "#5aa83a"), p.outline(), p.poly(star(5, 5, 2.6, 1.4, 5), "#c8f0a0"), p.dot(5, 5, "#7affe0"))),
    "hook": lambda: shot(13, 11, lambda p: (p.poly([(1, 1), (8, 1), (12, 4), (12, 8), (9, 10), (6, 8), (9, 7), (9, 4), (6, 3), (1, 3)], "#a8a8b4"), p.outline(), p.dot(10, 5, "#e0e0e8"), p.dot(6, 9, "#8cff3a"))),
    "coinop": lambda: shot(16, 16, lambda p: (p.ell(1, 1, 14, 14, "#ffcf3a"), p.outline(), p.ell(4, 4, 11, 11, "#e8a82a"), p.line([(7, 5), (8, 5)], "#fff4b0"), p.line([(6, 7), (9, 7)], "#fff4b0"), p.line([(7, 10), (9, 10)], "#fff4b0"), p.dot(3, 4, "#ffffff"))),
    "spoil": lambda: shot(9, 9, lambda p: (p.ell(1, 1, 7, 7, "#e8f0d0"), p.outline(), p.dot(5, 5, "#8cff3a"), p.dot(3, 2, "#ffffff"))),
    "lantern": lambda: shot(13, 13, lambda p: (p.ell(1, 1, 11, 11, "#7a5cff"), p.outline(), p.ell(4, 4, 8, 8, "#1a0a3a"), p.dot(3, 3, "#e0d0ff"))),
    "doughball": lambda: shot(14, 14, lambda p: (p.ell(1, 1, 12, 12, "#f2dcaa"), p.outline(), p.ell(3, 3, 6, 6, "#fff4d8"), p.dot(9, 9, "#d8b880"), p.dot(5, 10, "#d8b880"), p.dot(10, 4, "#e0c890"))),
    "portal": lambda: shot(11, 11, lambda p: (p.rect(1, 1, 9, 9, "#f0b050"), p.outline(), p.line([(3, 1), (3, 9)], "#c8842a"), p.line([(6, 1), (6, 9)], "#c8842a"), p.line([(1, 3), (9, 3)], "#c8842a"), p.line([(1, 6), (9, 6)], "#c8842a"), p.dot(2, 2, "#fff0c0"))),
    "fusion": lambda: shot(11, 11, lambda p: (p.ell(1, 1, 9, 9, "#9ff0ff"), p.outline(), p.dot(4, 4, "#ffffff"), p.dot(6, 6, "#ff7a2a"))),
    "fusion_fire": lambda: shot(11, 11, lambda p: (p.poly([(5, 0), (9, 5), (8, 9), (2, 9), (1, 5)], "#ff7a2a"), p.outline(), p.poly([(5, 3), (7, 6), (6, 8), (4, 8), (3, 6)], "#ffd23d"))),
    "fusion_ice": lambda: shot(11, 11, lambda p: (p.poly([(5, 0), (9, 5), (5, 10), (1, 5)], "#9ff0ff"), p.outline(), p.line([(5, 2), (5, 8)], "#ffffff"), p.dot(3, 5, "#e8ffff"))),
    "fusion_zap": lambda: shot(11, 11, lambda p: (p.poly([(6, 0), (2, 6), (5, 6), (3, 10), (9, 4), (6, 4), (8, 0)], "#ffe84a"), p.outline(), p.dot(5, 3, "#ffffff"))),
    "protein": lambda: shot(10, 10, lambda p: (p.ell(1, 1, 8, 8, "#fff4e0"), p.outline(), p.dot(3, 3, "#ffffff"), p.dot(6, 6, "#ffc89a"))),
    "protein_fist": lambda: shot(16, 16, lambda p: (p.rect(2, 3, 13, 13, "#ffb27a"), p.rect(0, 6, 3, 11, "#ffb27a"), p.outline(), p.line([(5, 3), (5, 8)], "#c8784a"), p.line([(8, 3), (8, 8)], "#c8784a"), p.line([(11, 3), (11, 8)], "#c8784a"), p.dot(4, 11, "#ffd8b8"))),
    "peeler": lambda: shot(11, 8, lambda p: (p.poly([(1, 5), (4, 2), (8, 1), (10, 3), (7, 3), (4, 6)], "#9be86a"), p.outline(), p.dot(6, 2, "#e0ffc8"))),
}
GUNS = {"soy": soy, "edamame": edamame, "ginger": ginger, "squidink": squidink, "onigiri": onigiri, "takoyaki": takoyaki,
        "nori": nori, "eel": eel, "sashimi": sashimi, "fugu": fugu, "dragonroll": dragonroll, "harpoon": harpoon,
        "santoku": santoku, "tenderizer": tenderizer, "rollingpin": rollingpin, "chopper": chopper, "rapier": rapier,
        "pizzapeel": pizzapeel, "flail": flail, "katana": katana,
        "duo": duo, "potlid": potlid, "freezer": freezer, "revolver": revolver, "spore": spore, "skillet": skillet,
        "toaster": toaster, "sourdough": sourdough, "mirror": mirror, "pantry": pantry_cannon, "cookbook": cookbook, "puppet": puppet_ladle, "brush": sauce_brush, "grilled": grilled_cheese, "michelin": michelin_wand, "yesterday": yesterday, "drum": drum_kit,
        "grater": grater, "timer": kitchen_timer, "bolas": bolas, "vacuum": vacuum, "flipper": flipper, "cooker": cooker,
        "gingerbread": gingerbread, "tipflip": tipflip,
        "stinkbomb": stinkbomb, "cutter": cutter, "saucepan": saucepan, "dynamo": dynamo, "boiler": boiler, "reduction": reduction,
        "cutout": cutout_box, "juicer": juicer,
        "stonks": stonks, "bonk": bonk, "aura": aura, "sadonion": sadonion, "skillissue": skillissue, "rizz": rizz, "lag": lag, "ohio": ohio,
        "hook": hook, "coinop": coinop, "spoil": spoil, "lantern": lantern, "peeler": peeler, "doughball": doughball, "portal": portal, "fusion": fusion, "protein": protein}

if __name__ == "__main__":
    path = os.path.join(OUT, "extra.json")
    extra = json.load(open(path)) if os.path.exists(path) else {}
    shown = []
    for k, fn in GUNS.items():
        im = fn(); im.save(os.path.join(OUT, "weapon_%s.png" % k)); shown.append(im)
        extra["weapon_" + k] = {"w": 76, "h": 40, "ox": 14, "oy": 20, "frames": 1, "fps": 6}
    for k, fn in SHOTS.items():
        im = fn(); im.save(os.path.join(OUT, "pb_%s.png" % k)); shown.append(im)
        extra["pb_" + k] = {"w": im.width * 2, "h": im.height * 2, "ox": im.width, "oy": im.height, "frames": 1, "fps": 6}
    json.dump(extra, open(path, "w"), indent=1)
    if len(sys.argv) > 1:
        S = 6
        W = sum(t.width * S + 12 for t in shown) // 2 + 40; H = 2 * (20 * S + 24)
        sheet = Image.new("RGBA", (W, H), (200, 196, 186, 255)); x = 12; y = 12
        for i, t in enumerate(shown):
            if i == len(GUNS): x = 12; y += 20 * S + 24
            sheet.alpha_composite(t.resize((t.width * S, t.height * S), Image.NEAREST), (x, y)); x += t.width * S + 12
        sheet.save(sys.argv[1])
    print("exported", len(shown))
