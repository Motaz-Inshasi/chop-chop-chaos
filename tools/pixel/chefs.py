"""Pixel-art chefs, drawn by hand as text: each letter is a colour from the chef's palette, '.' is empty.
Run `python -I tools/pixel/chefs.py [preview.png]` to export godot/assets/pixel/chefs/<id>/<part>.png + rig.json.
A chef is six parts (head, body, two arms, two legs) that the game moves by whole pixels to animate it.
Layout numbers are art pixels from the point between the feet, facing right."""
import json, os, sys
from PIL import Image, ImageColor

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "godot", "assets", "pixel", "chefs")

BASE = {"O": "#1b1420", "W": "#ffffff", "S": "#f5c49c", "s": "#d89a72", "n": "#ff8f88", "N": "#e8a07c",
        "L": "#e8325a", "P": "#3b3550", "p": "#2a2540", "K": "#4a3040", "k": "#33202c", "Y": "#ffc23d", "y": "#c8901e",
        "Z": "#c98a4a", "R": "#ef4b3f", "r": "#b8302a", "U": "#3a8ee8", "G": "#45b54e", "g": "#2c7d35"}

ARM = [".OOO.", "OCCCO", "OCCcO", "OCCcO", "OCccO", "OOOOO", "OSSSO", "OSSsO", ".OOO."]
LEG = [".OPPO.", ".OPpO.", ".OKKKO", "OkKKKO", ".OOOO."]
FEET = ["OKKKO", ".OOO."]

CHEFS = {
    "gusto": {
        "outfit": ["Cc", "Rr"],
        "pal": {"W": "#fbf7ff", "w": "#d4cce0", "Q": "#e4dcf0", "C": "#f8f3fc", "c": "#d0c8dc", "S": "#ffd2b0", "s": "#e2a684", "H": "#6b3b23", "P": "#3b2a3f", "K": "#2b1d2e"},
        "head": ["....OOO.OOO....", "...OWWWOWWWO...", "..OWWWWWWWWWO..", ".OWWWWWWWWWWWO.", ".OwWWWWWWWWWwO.", "..OwwWWWWWwwO..",
                 "..OOOOOOOOOOO..", "..OQQQQQQQQQO..", ".OOOOOOOOOOOOO.", ".OHSSSSSSSSSHO.", ".OHSHHSSSHHSSO.", ".OSSSOSSSSOSSO.",
                 ".OsSSOSSSSOSsO.", ".OnSSSSNNSSSnO.", ".OSHHHHHHHHHSO.", "OHHOSSSSSSSOHHO", ".OOSSSOOOSSSOO.", "...OOSSSSSOO...", ".....OOOOO....."],
        "body": ["...OOOOOOOOOO...", "..OCCCORRROCCCO.", ".OCCCCCOROCCCCCO", "OCCCOCCCCCCOCCCO", "OCCCCCCCCCCCCCCO", "OCCCOCCCCCCOCCCO",
                 "OCCCCCCCCCCCCCCO", "OcCCCCCCCCCCCCcO", ".OccCCCCCCCCccO.", "..OOccccccccOO..", "....OOOOOOOO...."],
    },
    "rosa": {
        "outfit": ["Dd", "Bb"],
        "pal": {"B": "#ff6fa8", "b": "#d04880", "H": "#8a4a2b", "J": "#b06a3e", "S": "#f5c7a0", "s": "#d9a07a", "D": "#ffb6d0", "d": "#e88aae",
                "A": "#fffaf6", "a": "#e8dcd8", "C": "#ffb6d0", "c": "#e88aae", "P": "#fff0f6", "p": "#ff8ab0", "K": "#d8325a", "k": "#a8203f"},
        "head": ["......OO..OO......", ".....OBBOOBBO.....", ".....OBbBBbBO.....", "....OOOOBBOOOO....", "...OHJJHHHHHHHHO..", "..OHJHHHHHHHHJHO..",
                 "OBBOHHSSSSSSHHOBBO", "OJHOSOOSSSSOOSOHJO", "OHJOSSOSSSSOSSOJHO", "OJHOnSSSSSSSSnOHJO", "OHJOSSSSLLSSSSOJHO", "OJHOOSSSSSSSSOOHJO",
                 "OHJO.OOOOOOOO.OJHO", ".OJHO........OHJO.", ".OHJO........OJHO.", "..OO..........OO.."],
        "body": [".....OOOOOO.....", "....ODDAAADDO...", "...ODDDAAADDDO..", "...ODBBBBBBBdO..", "..ODDDAAAAADDDO.", "..ODDAAAAAAADDO.",
                 ".ODDDAAAAAAADDDO", ".ODDAaAAAAAaADDO", "ODDDDaaaaaaaDDDO", "OdDdDdDdDdDdDdDO", ".OOOOOOOOOOOOOO."],
        "leg": [".OPO.", ".OpO.", ".OPO.", "OKKKO", ".OOO."],
        "layout": {"head_y": 2},
    },
    "brutus": {
        "outfit": ["Tt", "Aa"],
        "pal": {"S": "#f2a46e", "s": "#c97a4e", "h": "#ffc89c", "B": "#2b1d1d", "b": "#4c3636", "T": "#3a4766", "t": "#2a3350",
                "A": "#f6eedc", "a": "#d6c8ac", "R": "#c8352e", "r": "#8f2420", "P": "#433d5c", "p": "#2f2a44", "K": "#6a3e24", "k": "#45261a", "X": "#e64a4a"},
        "head": [".....OOOOOO.....", "...OOhhhSSSOO...", "..OhhhSSSSSSSO..", ".OhhSXSSSSSSSSO.", ".OhSSSXSSSSSSSO.", "OSSSSSSXSSSSSSSO",
                 "OSSOOOSSXSOOOSSO", "OSSSSOOSSSOOSSsO", "OsSSSOOSSSOOSSsO", "OsSSSSSShSSSSSsO", "OsBBSSSSSSSSSBsO", ".OBBBBBBBBBBBBO.",
                 ".OBBbBWWWWBbBBO.", "..OBBBBBBBBBBO..", "...OBBbBBBBBO...", "....OOOOOOOO...."],
        "body": ["..OOOOOOOOOOOOOOOO..", ".OTTTOAAAAAAAAOTTTO.", "OTTTTOAAAAAAAAOTTTTO", "OTTTTOAAAAAAAAOTTTTO", "OTTTTOAAAARAAAOTTTTO",
                 "OTTTOAAARRRAAAAOTTTO", "OtTTOAAAARAAARAOTTtO", "OtTTOAAAAAAAARrAOTtO", "OtTTOAARAAAAAAAAOTtO", "OtTTOAAAAAAAAAAAOTtO",
                 ".OtOaAAAAAAAAAAaOtO.", ".OOOaaaaaaaaaaaaOOO.", "...OOOOOOOOOOOOOO..."],
        "arm": ["..OOO..", ".OhSSO.", "OhSSSSO", "OhSSSsO", "OSSSSsO", "OSSSssO", ".OSSsO.", ".OSSsO.", "OSSSSSO", "OShSSsO", "OSSSssO", ".OOOOO."],
        "leg": [".OPPPO.", ".OPpPO.", "OKKKKKO", "OkKKKKO", ".OOOOO."],
        "layout": {"leg_back": [-8, -5], "leg_front": [1, -5], "body": [-10, -17], "head": [-7, -31], "arm_back": [-13, -18], "arm_front": [6, -18], "hand": [3, 9]},
    },
    "yuki": {
        "outfit": ["Cc", "R"],
        "pal": {"H": "#262033", "S": "#f2d2b6", "s": "#d4ae90", "C": "#2b3a67", "c": "#1f2a4c", "M": "#1c2440", "m": "#121830", "K": "#f4f4f4", "k": "#c8c8d0"},
        "head": ["......O...O...O...", ".....OHO.OHO.OHO..", "....OHHHOHHHOHHHO.", "..OOHHHHHHHHHHHHO.", ".OHHWWWWWWWRWWWWO.", "OHHOHHHSSSSSSHHO..",
                 "OHHOHSSSSSSSSSSO..", "OHHOSSOOSSSSOOSO..", "OHHOSSSSSSSSSSSO..", "OHHOnSSSSSSSSnSO..", ".OHHOSSSSOOSSSO...", ".OHHOOSSSSSSSOO...",
                 "..OHH.OOOOOOO.....", "..OHHO............", "...OHO............", "....O............."],
        "body": ["...OOOOOOOO...", "..OCCWCCWCCO..", ".OCCCCWWCCCCO.", ".OCCCCCWCCCCO.", ".ORRRRRRRRRRO.", ".OMMMMMMMMMMO.",
                 "OMMMMMmMMMMMMO", "OMMMMMmMMMMMMO", "OMMMMmOmMMMMMO", "OOOOOO.OOOOOOO"],
        "leg": FEET,
        "layout": {"hx": 1},
    },
    "nonna": {
        "outfit": ["Dd", "Aa"],
        "pal": {"G": "#e4e0e8", "g": "#b8b0c4", "Q": "#b08850", "S": "#f0c8a8", "s": "#d0a080", "V": "#7d5ba6", "v": "#5e4282", "D": "#b7a2d9", "d": "#9580bd",
                "A": "#fff8ee", "a": "#e6dccc", "C": "#b7a2d9", "c": "#9580bd", "K": "#3b2a3f"},
        "head": ["......OOOO.....O", ".....OGGGGO..OZO", ".....OGgGGO.OZO.", "...OOOOOOOOOZO..", "..OGGGGGGGGGOO..", ".OGgGGGGGGGGGgO.",
                 ".OGSSSSSSSSSSGO.", ".OSQQQSSSQQQSSO.", ".OSQOQSSSQOQSSO.", ".OSQQQSSSQQQSSO.", ".OnSSSSNNSSSSnO.", ".OSSSSOOOOSSSSO.",
                 "..OSSSSSSSSSSO..", "...OOOOOOOOOO..."],
        "body": ["....OOOOOOOO....", "..OOVVVVVVVVOO..", ".OVVVvVVVVvVVVO.", "OVVVVVVYVVVVVVVO", "OvVVVVVVVVVVVVvO", "ODOvVVVVVVVVvODO",
                 "ODDOOAAAAAAOODDO", "ODDOAAnAAAnAODDO", "ODDOAAAAnAAAODDO", "ODdOaAAAAAAaOdDO", ".OOOOOOOOOOOOOO."],
        "leg": FEET,
        "layout": {"hx": 3, "head_y": 1},
    },
    "coco": {
        "outfit": ["Cc", "Aa"],
        "pal": {"H": "#3b2418", "J": "#5a3a24", "B": "#ff8fb8", "S": "#d39a72", "s": "#b07a56", "n": "#e8706a", "N": "#b8805c", "C": "#fff1e2", "c": "#e6d4c0",
                "A": "#7a4428", "a": "#5a2e1a", "P": "#5a3a2a", "K": "#3b2418"},
        "head": ["..........OGO.......", ".......OOOORRO......", ".....OOHHHORRROO....", "...OOHHJHHHOOOHHOO..", "..OHHJHHHHHHHHHJHHO.", ".OHJHHHHHHHHHHHHHJHO",
                 "OHHHHBBBBBBBBBBHHHHO", "OHHHOSSSSSSSSSSOHHHO", "OHJHOSSOSSSSOSSOHJHO", "OHHHOSSOSSSSOSSOHHHO", ".OHHOnSSSSSSSSnOHHO.", "..OHOSSSSLLSSSSOHO..",
                 "...OYOSSSSSSSSOO....", "...OYO.OOOOOOO......", "....O..............."],
        "body": ["...OOOOOOOO...", "..OCCCCCCCCO..", ".OCCAAAAAACCO.", ".OCCAaAAaACCO.", ".OCAAAAAAAACO.", "OCCAAAnAnAAACO",
                 "OCCAAAnnnAAACO", "OCCAAAAnAAAACO", ".OCaAAAAAAAaCO", "..OOOOOOOOOOO."],
        "layout": {"head_y": 2},
    },
    "mei": {
        "outfit": ["Cc", "Y"],
        "pal": {"H": "#1e1a22", "J": "#3a3442", "S": "#f2d0b0", "s": "#d0a888", "C": "#d8342a", "c": "#a82420", "P": "#1e1a22", "K": "#1e1a22", "k": "#f4f4f4"},
        "head": ["...OOO.....OOO....", "..OHHHO...OHHHO...", "ZZOHJHO...OHJHOZZ.", "..OHHHOOOOOHHHO...", "..OHHHHHHHHHHHHO..", ".OHHHHHHHHHHHHHHO.",
                 ".OHHHHHHHHHHHHHHO.", ".OHSSSSSSSSSSSSHO.", ".OHSOOSSSSSOOSSHO.", ".OHSSOSSSSSSOSSHO.", ".OHnSSSSSSSSSSnHO.", "..OSSSSSLLSSSSSO..",
                 "...OOSSSSSSSSOO...", ".....OOOOOOOO....."],
        "body": ["....OYYYYO....", "..OOCYYYYCOO..", ".OCCCCCYCCCCO.", ".OCCCYYYYCCCO.", ".OCCCCCYCCCCO.", ".OCCCYYYYCCCO.",
                 ".OCCCCCYCCCCO.", ".OcCCCCYCCCcO.", ".OccccccccccO.", "..OOOOOOOOOO.."],
    },
    "tex": {
        "outfit": ["Cc", "R"],
        "pal": {"H": "#8a5632", "h": "#a06a40", "J": "#3b2418", "D": "#6b3b23", "S": "#e8b48c", "s": "#c8946c", "R": "#c8362a", "V": "#7a4a2a", "v": "#5a3420",
                "C": "#4a6fa5", "c": "#3a5888", "P": "#3d5a8a", "p": "#2e4570", "K": "#7a4a2a", "k": "#5a321a", "Z": "#e0b070"},
        "head": ["......OOOOOOO.......", ".....OHHHOHHHO......", ".....OHHHHHHHO......", ".....OJJJJJJJO......", "OOOOOOHHHHHHHOOOOOO.",
                 "OhhhhhhhhhhhhhhhhhO.", ".OOOOOOOOOOOOOOOOO..", "...ODSSSSSSSSSDO....", "...ODOOOSSSOOODO....", "...ODSOSSSSSOSDO....",
                 "...ODSSSSNSSSSDO....", "....OsSsSsSsSsO.....", "....OSSOOOSSSSZZZ...", ".....OOOOOOOOO......"],
        "body": ["...OOOOOOOO...", "..ORRRRRRRRO..", ".OVVORRRROVVO.", ".OVVCORROCVVO.", ".OVVCCOOCCVVO.", ".OVVCCCCCCVVO.",
                 ".OVVCcCCcCVVO.", ".OVVCCCCCCVVO.", ".OvVCCCCCCVvO.", ".OOOOOYYOOOOO.", ".OPPPPPPPPPPO.", "..OOOOOOOOOO.."],
        "leg": [".OPPO.", ".OPpO.", ".OPPO.", ".OPpO.", ".OKKO.", ".OKKKO", "OKKKKO", ".OOOOO"],
        "layout": {"head_y": 2},
    },
    "fizz": {
        "outfit": ["Cc", "U"],
        "pal": {"W": "#eceaf2", "w": "#bcb8c8", "U": "#7fd8ff", "S": "#f0c8a8", "s": "#d0a080", "N": "#e89a80", "C": "#f4f8fb", "c": "#c8d0da", "R": "#ef4b3f", "G": "#8fe06a",
                "P": "#3a3440", "K": "#2a1d22"},
        "head": ["..O....O..O....O....", ".OWO..OWOOWO..OWO...", "OWWWOOWWWWWWOOWWWO..", "OWWWWWWWWWWWWWWWWWO.", "OWWOOOOWOOOOWWWWWO..",
                 "OWOUUUOOUUUOWWWWO...", "OWWOOOOSOOOOSSWWO...", ".OWSSSSSSSSSSSWO....", ".OWWWWSSSSWWWWSO....", ".OSSOOSSSSOOOSSO....",
                 ".OSSOOSSSSOOOSSO....", ".OnSSSSNNNSSSSnO....", "..OSSSSNNNSSSSO.....", "..OSSSOOOOSSSO......", "...OOOOOOOOOO......."],
        "body": ["....OOOOOOOO....", "...OCCOUUOCCO...", "..OCCCOUUOCCCO..", "..OCCCCOOCCCCCO.", ".OCCCCCOOCCRGUCO", ".OCCCCCCOCCOOOCO",
                 ".OCCCCCCOCCCCCCO", ".OCCCCCCOCCCCCCO", "OCCCCCCCOCCCCCCO", "OcCCCCCCOCCCCCcO", "OccCCCCCOCCCCccO", "OOOOOOOOOOOOOOOO"],
        "leg": [".OPO.", ".OPO.", "OKKKO", ".OOO."],
        "layout": {"hx": 2},
    },
    "pip": {
        "outfit": ["Cc", "Gg"],
        "pal": {"W": "#ffffff", "w": "#d8d8e4", "H": "#e8742a", "S": "#f7d2b5", "s": "#d8aa88", "n": "#c8743a", "C": "#fafaff", "c": "#d2d2e0",
                "G": "#6cc456", "g": "#4a9a3a", "P": "#5a4a6a", "K": "#7a4a2a"},
        "head": ["....OOO..OOO....", "...OWWWOOWWWO...", "..OWWWWWWWWWWO..", "..OWWWWWWWWWWWO.", "...OWWWWWWWWWWO.", "...OwWWWWWWWWwO.",
                 "....OWWWWWWWWO..", "....OwwWWWWwwO..", "...OOOOOOOOOOO..", "..OHHHHHHHHHHHO.", ".OHHSSSSSSSSSHHO", ".OHSSOOSSSOOSSHO",
                 "..OSSOWSSSOWSSO.", "..OnSnSSSSnSnSO.", "..OSSSSOOSSSSO..", "...OOOOOOOOOO..."],
        "body": ["...OOOOOO...", "..OCCGGCCO..", ".OCCGGGGCCO.", ".OCGGGGGGCO.", ".OCGGgGGGCO.", ".OCGGGGGGCO.", "OCGGGGGGGGCO", "OCGgGGGGgGCO",
                 "OOGGGGGGGGOO", "..OOOOOOOO.."],
        "leg": [".OPO.", "OKKKO", ".OOO."],
    },
}

def stack(W, H, *layers):
    """W x H rows from text layers (rows, x, y), later layers on top; '.' is see-through."""
    g = [["."] * W for _ in range(H)]
    for rows, x0, y0 in layers:
        for y, r in enumerate(rows):
            for x, ch in enumerate(r):
                if ch != ".": g[y0 + y][x0 + x] = ch
    return ["".join(r) for r in g]

def bubble(head, W, H, at, r):
    """A glass bubble helmet: the head pasted at `at` inside a ring of radius r (W x H, centred); outside is cut away,
    the empty glass is 'i' with an 'I' shine at the upper left."""
    cx, cy = (W - 1) / 2, (H - 1) / 2
    g = stack(W, H, (head, at[0], at[1]))
    out = []
    for y in range(H):
        row = ""
        for x in range(W):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            ch = g[y][x]
            if d > r + 0.5: ch = "."
            elif d > r - 0.5: ch = "O"
            elif ch == ".": ch = "I" if d > r - 2.2 and x < cx - 2 and y < cy - 2 else "i"
            row += ch
        out.append(row)
    return out

def wings_behind(wing, body):
    """A body with a left wing and its mirror rising behind it: the body sits 5 columns in and 6 rows down."""
    W, H = len(body[0]) + 10, len(body) + 6
    g = [["."] * W for _ in range(H)]
    for y, r in enumerate(wing):
        for x, ch in enumerate(r):
            if ch != ".": g[y][x] = ch; g[y][W - 1 - x] = ch
    for y, r in enumerate(body):
        for x, ch in enumerate(r):
            if ch != ".": g[y + 6][x + 5] = ch
    return ["".join(r) for r in g]

# Legendary skins (data.gd SKINS): a chef drawn anew, exported to chefs/<skin id>/ beside the chefs. No "outfit"
# key: Wardrobe recolours don't touch a skin.
SKINS = {
    "gusto_knight": {   # Sir Gusto: plumed helmet with the visor up (the moustache stays), plate and a gold-cross tabard
        "pal": {"M": "#c8d0dc", "m": "#8a94a6", "A": "#eef2f8", "R": "#d8343a", "r": "#a8242a", "S": "#ffd2b0", "s": "#e2a684",
                "H": "#6b3b23", "G": "#9aa4b4", "g": "#6e7888", "P": "#8a94a6", "p": "#6e7888", "K": "#5a6270", "k": "#3e4450"},
        "head": ["....OOOO.......", "..OORRRRO......", ".ORRrRRRRO.....", "..OOOrRRRRO....", ".....ORRrRO....",
                 "...OOOOOOOOO...", "..OAAMMMMMMMO..", ".OAMMMMMMMMMmO.", ".OMMMMMMMMMMmO.", ".OMMMMYYYMMMmO.", ".OOOOOOOOOOOOO.",
                 ".OMSSSSSSSSSmO.", ".OMSHHSSSHHSmO.", ".OMSSOSSSSOSmO.", ".OMsSOSSSSOSmO.", ".OnSSSSNNSSSnO.", ".OSHHHHHHHHHSO.",
                 "OHHOSSSSSSSOHHO", ".OOSSSOOOSSSOO.", "...OOSSSSSOO...", ".....OOOOO....."],
        "body": ["...OOOOOOOOOO...", "..OAMMOOOOOMMmO.", ".OAMMMORRROMMMmO", "OAMMMORRRRROMMmO", "OMMMMORRYRROMMmO", "OMMMMORYYYROMMmO",
                 "OMMMMORRYRROMMmO", "OmMMMORRRRROMMmO", ".OmmMOrRRRrOMmO.", "..OOYYYYYYYYOO..", "....OOOOOOOO...."],
        "arm": [".OOO.", "OAMMO", "OMMmO", "OMMmO", "OMmmO", "OOOOO", "OGGGO", "OGGgO", ".OOO."],
    },
    "nonna_witch": {   # Witch Nonna: a crooked pointy hat over the grey hair and glasses, a midnight robe with potions on the belt
        "pal": {"V": "#6b3fa0", "v": "#4e2a7a", "E": "#7cf05a", "J": "#2e2440", "j": "#201830", "G": "#e4e0e8", "g": "#b8b0c4",
                "Q": "#b08850", "S": "#f0c8a8", "s": "#d0a080", "C": "#2e2440", "c": "#201830", "K": "#2b1d2e"},
        "head": ["OOO.............", "OVVOO...........", ".OVVVOO.........", "..OVVVVO........", "....OVVVVO......", "....OVVVVVO.....",
                 "...OVVVVVVVO....", "...OEEEYEEEO....", ".OOVVVVVVVVVVOO.", "OVVVVVVVVVVVVVVO", ".OOOOOOOOOOOOOO.",
                 ".OGSSSSSSSSSSGO.", ".OGQQQSSSQQQSGO.", ".OGQOQSSSQOQSGO.", ".OGQQQSSSQQQSGO.", ".OnSSSSNNSSSSnO.", ".OSSSSOOOOSSSSO.",
                 "..OSSSSSSSSSSO..", "...OOOOOOOOOO..."],
        "body": ["....OOOOOOOO....", "..OOVVVVVVVVOO..", ".OVVVvVVVVvVVVO.", "OVVVVVVYVVVVVVVO", "OvVVVVVVVVVVVVvO", "OJOvVVVVVVVVvOJO",
                 "OJJOOJJJJJJOOJJO", "OJJOJJJJJJJJOJJO", "OJJOJEJEJJJJOJJO", "OJjOjJJJJJJjOjJO", ".OOOOOOOOOOOOOO."],
        "leg": ["OKKKO", ".OOO."],
        "layout": {"hx": 3, "head_y": 1},
    },
    "brutus_viking": {   # Viking Brutus: horned iron helm, a braided ginger beard with gold beads, a fur mantle and bracers
        "pal": {"S": "#f2a46e", "s": "#c97a4e", "h": "#ffc89c", "M": "#8a94a6", "m": "#5a6270", "A": "#c8d0dc", "W": "#f6eedc", "w": "#d6c8ac",
                "F": "#d0702a", "f": "#9a4a1a", "U": "#b89870", "u": "#8a6a4a", "L": "#8a5a36", "l": "#5e3a22",
                "P": "#5a4a3a", "p": "#3e3228", "K": "#6a3e24", "k": "#45261a"},
        "head": ["OO................OO", "OWO..............OWO", "OWWO....OOOO....OWWO", "OWWwO.OOAAMMOO.OwWWO", ".OWWwOAMMMMMMmOwWWO.",
                 "..OOAMMMMMMMMMMmOO..", "..OYYYYYYYYYYYYYYO..", "..OSSOOOSSSSOOOSSO..", "..OSSSSOOSSSOOSSsO..", "..OsSSSOOSSSOOSSsO..",
                 "..OsSSSSSShSSSSSsO..", "..OsFFSSSSSSSSSFsO..", "..OFFFFfFFFFfFFFFO..", "..OFFfFFWWWWFFfFFO..", "...OFFFFFFFFFFFFO...",
                 "...OFfOFFFFFFOfFO...", "...OYO.OFfFFO.OYO...", "....O..OYYYYO..O....", ".......OOOOOO......."],
        "body": ["..OOOOOOOOOOOOOOOO..", ".OUUUuUUUUUUUUuUUUO.", "OUUuUUUUuUUUUUuUUuUO", "OuUUOLLLLLLLLLLOUUuO", "OUUUOLlLLLLLLlLOUUUO",
                 "OuUUOLLLLLLLLLLOUUuO", "OuUOlllllYYlllllOUuO", "OuUOLLLLLLLLLLLLOUuO", "OuUOLlLLLLLLLLlLOUuO", "OuUOLLLLLLLLLLLLOUuO",
                 ".OuOlLLLLLLLLLLlOuO.", ".OOOllllllllllllOOO.", "...OOOOOOOOOOOOOO..."],
        "arm": ["..OOO..", ".OhSSO.", "OhSSSSO", "OhSSSsO", "OSSSSsO", "OSSSssO", ".OSSsO.", ".OLLlO.", "OYYYYYO", "OLLLllO", "OSSSssO", ".OOOOO."],
        "leg": [".OPPPO.", ".OPpPO.", "OUUUUUO", "OkKKKKO", ".OOOOO."],
        "layout": {"leg_back": [-8, -5], "leg_front": [1, -5], "body": [-10, -17], "head": [-9, -32], "arm_back": [-13, -18], "arm_front": [6, -18], "hand": [3, 9]},
    },
    "rosa_fairy": {   # Fairy Rosa: a flower crown on golden pigtails, a mint petal dress and see-through wings
        "pal": {"H": "#f7c86a", "J": "#e0a040", "S": "#f5c7a0", "s": "#d9a07a", "D": "#a8f0dc", "d": "#6cc8b0", "A": "#f4fff8", "a": "#c8eede",
                "B": "#c89aff", "b": "#9a6ad8", "C": "#a8f0dc", "c": "#6cc8b0", "P": "#f4fff8", "p": "#c8eede", "K": "#9a6ad8", "k": "#6a4aa8",
                "F": "#ff8ac8", "y": "#ffd23d", "G": "#5cc85a", "I": "#c8f4ff", "i": "#8ad8f0"},
        "head": ["....O....O....O...", "...OFO..OWO..OFO..", "..OFyFOOWyWOOFyFO.", "...OFOGGOWOGGOFO..",
                 "...OHJJHHHHHHHHO..", "..OHJHHHHHHHHJHO..", "OBBOHHSSSSSSHHOBBO", "OJHOSOOSSSSOOSOHJO", "OHJOSSOSSSSOSSOJHO",
                 "OJHOnSSSSSSSSnOHJO", "OHJOSSSSLLSSSSOJHO", "OJHOOSSSSSSSSOOHJO", "OHJO.OOOOOOOO.OJHO", ".OJHO........OHJO.",
                 ".OHJO........OJHO.", "..OO..........OO.."],
        # the dress under a pair of wings that rise behind the shoulders (arms stay where Rosa's are)
        "body": wings_behind(["OOO.....", "OIIOO...", "OIWIIO..", ".OIWIIO.", ".OIIWIIO", "..OIIIIO", "...OIIIO", "....OIIO",
                              "...OIIO.", "..OIiIO.", "..OIiO..", "...OO..."],
                             [".....OOOOOO.....", "....ODDAAADDO...", "...ODDDAAADDDO..", "...ODBBBBBBBdO..", "..ODDDAAAAADDDO.",
                              "..ODDAAAAAAADDO.", ".ODDDAAAAAAADDDO", ".ODDAaAAAAAaADDO", "ODDDDaaaaaaaDDDO", "OdDdDdDdDdDdDdDO", ".OOOOOOOOOOOOOO."]),
        "leg": [".OPO.", ".OpO.", ".OPO.", "OKKKO", ".OOO."],
        "layout": {"head_y": 8, "arm_back": [-11, -13], "arm_front": [6, -13]},
    },
    "yuki_kitsune": {   # Kitsune Yuki: fox ears in silver hair, red marks, a shrine robe and a fox tail tipped with blue fire
        "pal": {"H": "#dcdcec", "F": "#ffffff", "f": "#ff9ac8", "R": "#d8343a", "Y": "#ffc23d", "S": "#f2d2b6", "s": "#d4ae90",
                "T": "#f4f4fa", "t": "#c8c8dc", "U": "#7ad8ff", "C": "#fafaff", "c": "#d8d8e8", "M": "#d8343a", "m": "#a8242a",
                "K": "#f4f4f4", "k": "#c8c8d0"},
        "head": ["....OO......OO....", "...OFFO....OFFO...", "...OFfFO..OFfFO...", "..OOHHHHHHHHHHHHO.", ".OHHRRRRRRRWRRRRO.",
                 "OHHOHHHSSSSSSHHO..", "OHHOHSSSSSSSSSSO..", "OHHOSSOOSSSSOOSO..", "OHHOSSSSSSSSSSSO..", "OHHORSSSSSSSSRSO..",
                 ".OHHOSSSSOOSSSO...", ".OHHOOSSSSSSSOO...", "..OHH.OOOOOOO.....", "..OHHO............", "...OHO............", "....O............."],
        "body": stack(20, 13, (["..OO...", ".OUUO..", "OUUTTO.", "OTTTTO.", "OTTTtO.", ".OTTtTO", ".OTTTtO", "..OTTTO", "...OTTO", "....OTO"], 0, 0),
                      (["...OOOOOOOO...", "..OCCRCCRCCO..", ".OCCCCRRCCCCO.", ".OCCCCCRCCCCO.", ".OYYYYYYYYYYO.", ".OMMMMMMMMMMO.",
                        "OMMMMMmMMMMMMO", "OMMMMMmMMMMMMO", "OMMMMmOmMMMMMO", "OOOOOO.OOOOOOO"], 6, 3)),
        "leg": ["OKKKO", ".OOO."],
        "layout": {"body": [-13, -13], "head_y": 3, "arm_back": [-10, -9], "arm_front": [5, -9]},
    },
    "coco_pirate": {   # Captain Coco: a tricorn with a little skull, an eye patch, a red coat with gold buttons and a buckled belt
        "pal": {"H": "#3b2418", "J": "#5a3a24", "Q": "#2a2230", "W": "#f4eedc", "Y": "#ffc23d", "S": "#d39a72", "s": "#b07a56", "n": "#e8706a",
                "N": "#b8805c", "C": "#b8282e", "c": "#88181e", "A": "#fff1e2", "a": "#e6d4c0", "P": "#3a2a3a", "p": "#2a1d2a", "K": "#2a1d22", "k": "#1a1018"},
        "head": ["........OOOO........", "......OOQQQQOO......", "..OO.OQQQWWQQQO.OO..", ".OQQOQQQWOOWQQQOQQO.", ".OQQQQQQQWWQQQQQQQO.",
                 "OYQQQQQQQQQQQQQQQQYO", ".OOYYYYYYYYYYYYYYOO.", "OHHHOSSSSSSSSOSOHHHO", "OHJHOSSOSSSOOOSOHJHO", "OHHHOSSOSSSOOOSOHHHO",
                 ".OHHOnSSSSSSSSnOHHO.", "..OHOSSSSLLSSSSOHO..", "...OYOSSSSSSSSOO....", "...OYO.OOOOOOO......", "....O..............."],
        "body": ["...OOOOOOOO...", "..OCCAAAACCO..", ".OCCCAaaACCCO.", ".OCCCAAAACCCO.", ".OCYCAaaACYCO.", "OCCCCAAAACCCCO",
                 "OCCQQQYYQQQCCO", "OCYCCAAAACCYCO", ".OCcCAaaACcCO.", "..OOOOOOOOOOO."],
        "layout": {"head_y": 2},
    },
    "mei_storm": {   # Storm Mei: cloud buns with lightning pins, midnight hair, a storm-blue robe with a gold bolt
        "pal": {"H": "#2a2f5a", "J": "#363c6a", "W": "#b8c4e0", "w": "#7a84a8", "Y": "#ffe14a", "Z": "#ffe14a", "S": "#f2d0b0", "s": "#d0a888",
                "C": "#2a4ab0", "c": "#1a2f80", "P": "#1e1a22", "K": "#1e1a22", "k": "#f4f4f4"},
        "head": ["......OOO.OOO.....", ".....OWWWOWWWO....", "....OWwWWWWWwWO...", "...OwwwwwwwwwwwO..", "....OwwOOwwwOOO...",
                 ".....OO..OYO......", ".........Y........", "........Y........."] + CHEFS["mei"]["head"],   # a little storm cloud rides above the buns
        "body": ["....OYYYYO....", "..OOCYYYYCOO..", ".OCCCCCCYCCCO.", ".OCCCCCYYCCCO.", ".OCCCCYYYYCCO.", ".OCCCCCCYYCCO.",
                 ".OCCCCCYYCCCO.", ".OcCCCCYCCCcO.", ".OccccccccccO.", "..OOOOOOOOOO.."],
    },
    "pip_robot": {   # Robo Pip: a tin helmet with an antenna and blinking lights, a robot suit with a chest panel
        "pal": {"M": "#c8d0dc", "m": "#8a94a6", "A": "#eef2f8", "R": "#ff4a5a", "G": "#5cf07a", "U": "#7af0ff", "Y": "#ffc23d", "g": "#6e7888",
                "H": "#e8742a", "S": "#f7d2b5", "s": "#d8aa88", "n": "#c8743a", "W": "#ffffff", "P": "#8a94a6", "K": "#5a6270"},
        "head": ["......OOO.......", ".....ORRRO......", "......OMO.......", "...OOOOOOOOOO...", "..OAMMMMMMMMmO..", "..OMGMMMMMMRmO..",
                 "..OMMMMMMMMMmO..", ".OOOOOOOOOOOOOO.", "OMOHHHHHHHHHHOMO", ".OMHSSSSSSSSSHMO", ".OMSSOOSSSOOSSMO", "..OSSOWSSSOWSSO.",
                 "..OnSnSSSSnSnSO.", "..OSSSSOOSSSSO..", "...OOOOOOOOOO..."],
        "body": ["...OOOOOO...", "..OAMMMMmO..", ".OAMMMMMMmO.", ".OMOOOOOOMO.", ".OMOURGUOMO.", ".OMOOOOOOMO.", "OMMMMMMMMMMO",
                 "OMmMMYYMMmMO", "OOMMMMMMMMOO", "..OOOOOOOO.."],
        "arm": [".OOO.", "OAMMO", "OMMmO", "OOOOO", "OMMmO", "OMmmO", "OOOOO", "OgggO", ".OOO."],
        "leg": [".OPO.", "OKKKO", ".OOO."],
    },
    "tex_phantom": {   # Phantom Tex: a ghost of a cowboy, pale and glowing green-eyed, a spectral bandana
        "pal": {"H": "#3a4058", "h": "#5a6480", "J": "#5cffb0", "D": "#9ae0d0", "S": "#d8fff4", "s": "#9ae0d0", "E": "#5cffb0", "N": "#b8f0e4",
                "R": "#5cffb0", "V": "#3a4058", "v": "#2a3044", "C": "#8ab8c8", "c": "#6a98a8", "P": "#4a5a70", "p": "#3a4a60",
                "K": "#3a4058", "k": "#2a3044", "Z": "#e8f0e8", "Y": "#c8d0dc"},
        "head": [r if i != 9 else "...ODSESSSSSESDO...." for i, r in enumerate(CHEFS["tex"]["head"])],
        "body": CHEFS["tex"]["body"],
        "leg": CHEFS["tex"]["leg"],
        "layout": {"head_y": 2},
    },
    "fizz_cosmo": {   # Cosmo Fizz: the wild hair and goggles inside a glass bubble helmet, a white space suit with a control panel
        "pal": {"W": "#eceaf2", "w": "#bcb8c8", "U": "#7fd8ff", "S": "#f0c8a8", "s": "#d0a080", "N": "#e89a80", "I": "#ffffff", "i": "#a8dcff",
                "C": "#f4f8fb", "c": "#c8d0da", "R": "#ef4b3f", "G": "#8fe06a", "Y": "#ffc23d", "X": "#ff9a2e", "P": "#f4f8fb", "K": "#8a94a6"},
        "head": bubble(CHEFS["fizz"]["head"], 22, 21, (2, 4), 10),
        "body": ["....OOOOOOOO....", "...OCCCCCCCCO...", "..OCCCCCCCCCCO..", ".OCCCOOOOOOCCCO.", ".OCCCORGUYOCCCO.", ".OCCCOOOOOOCCCO.",
                 ".OCUCCCCCCCCCCO.", ".OCCCCCCCCCCCCO.", "OXXXXXXXXXXXXXXO", "OcCCCCCCCCCCCCcO", "OccCCCCCCCCCCccO", "OOOOOOOOOOOOOOOO"],
        "arm": [".OOO.", "OCCCO", "OCCcO", "OCCcO", "OXXXO", "OOOOO", "OcccO", "OcccO", ".OOO."],
        "leg": [".OPO.", ".OPO.", "OKKKO", ".OOO."],
        "layout": {"hx": 1, "head_y": 2},
    },
    # ---- batch 2: a second legendary skin for every chef ----
    "gusto_samurai": {   # Shogun Gusto: a red lacquer helmet with a gold crescent crest and neck flaps, laced armour plates
        "pal": {"M": "#c8282e", "m": "#8a1a20", "Y": "#ffc23d", "R": "#7ec8ff", "W": "#fbf7ff", "k": "#2a1d2e", "S": "#ffd2b0", "s": "#e2a684",
                "H": "#6b3b23", "C": "#c8282e", "c": "#8a1a20", "P": "#2a1d2e", "p": "#1a1018", "K": "#6b3b23"},
        "head": ["...OO.....OO...", "..OYYO...OYYO..", "...OYYOOOYYO...", "....OYYRYYO....", "...OOOOOOOOO...", "..OMMMMMMMMMO..",
                 ".OMMMMMMMMMMmO.", "OMMMMMMMMMMMMmO", "OmYmYmYmYmYmYmO", "OOOOOOOOOOOOOOO", "OMOSSSSSSSSSOmO", "OMOSHHSSSHHSOmO",
                 "OMOSSOSSSSOSOmO", "OmOsSOSSSSOSOmO", ".OnSSSSNNSSSnO.", ".OSHHHHHHHHHSO.", "OHHOSSSSSSSOHHO", ".OOSSSOOOSSSOO.",
                 "...OOSSSSSOO...", ".....OOOOO....."],
        "body": ["...OOOOOOOOOO...", "..OMMMOOOOOMMmO.", ".OMMMMOWWWOMMMmO", "OMMMMMOWWWOMMMmO", "OYmYmYOkkkOYmYmO", "OMMMMMOkkkOMMMmO",
                 "OYmYmYOkkkOYmYmO", "OMMMMMOkkkOMMMmO", ".OmmMOYYYYYOMmO.", "..OOkkkkkkkkOO..", "....OOOOOOOO...."],
        "arm": [".OOO.", "OMMMO", "OYmYO", "OMMmO", "OYmYO", "OOOOO", "OSSSO", "OSSsO", ".OOO."],
    },
    "brutus_gladiator": {   # Brutus Maximus: a bronze helmet with a red brush crest and cheek guards, a bronze chest plate and red cape
        "pal": {"S": "#f2a46e", "s": "#c97a4e", "h": "#ffc89c", "B": "#2b1d1d", "b": "#4c3636", "M": "#d89a3a", "m": "#9a6420", "A": "#ffe0a0",
                "R": "#d8343a", "r": "#a8242a", "L": "#8a5a36", "l": "#5e3a22", "P": "#f2a46e", "p": "#c97a4e", "K": "#8a5a36", "k": "#5e3a22"},
        "head": ["...OOOOOOOOOO...", "..ORRRRRRRRRRO..", ".ORrRrRrRrRrRRO.", "..OOOOOOOOOOOO..", "..OAMMMMMMMMmO..", ".OAMMMMMMMMMMmO.",
                 "OMMMMMMMMMMMMMmO", "OMMOOOSSSSOOOMmO", "OMSSSOOSSSOOSSmO", "OMSSSOOSSSOOSSmO", "OMSSSSSShSSSSSmO", "OMBBSSSSSSSSSBmO",
                 ".OBBBBBBBBBBBBO.", ".OBBbBWWWWBbBBO.", "..OBBBBBBBBBBO..", "...OBBbBBBBBO...", "....OOOOOOOO...."],
        "body": ["..OOOOOOOOOOOOOOOO..", ".ORRROMMMMMMMMORRRO.", "ORRRROMAMMMMMmORRRRO", "ORRRROMMMMMMMmORRRRO", "ORRRROMMMOOMMmORRRRO",
                 "ORRROMMMMMMMMMmORRRO", "OrRROMMMMMMMMMmORRrO", "OrRROLLLLLLLLLLORRrO", "OrRROLlLlLlLlLlORRrO", "OrRROLlLlLlLlLlORRrO",
                 ".OrOlLlLlLlLlLlLOrO.", ".OOOllllllllllllOOO.", "...OOOOOOOOOOOOOO..."],
        "arm": ["..OOO..", ".OhSSO.", "OhSSSSO", "OhSSSsO", "OSSSSsO", "OSSSssO", ".OSSsO.", ".OMMmO.", "OMAMmmO", "OMMMmmO", "OSSSssO", ".OOOOO."],
        "leg": [".OPPPO.", ".OPpPO.", "OKKKKKO", "OkKKKKO", ".OOOOO."],
        "layout": {"leg_back": [-8, -5], "leg_front": [1, -5], "body": [-10, -17], "head": [-7, -32], "arm_back": [-13, -18], "arm_front": [6, -18], "hand": [3, 9]},
    },
    "nonna_queen": {   # Queen Nonna: a gold crown with rubies on the grey hair, an ermine collar over a purple cape and a rose gown
        "pal": {"G": "#e4e0e8", "g": "#b8b0c4", "Q": "#b08850", "S": "#f0c8a8", "s": "#d0a080", "Y": "#ffc23d", "R": "#e8325a",
                "W": "#fffaf2", "k": "#2a1d2e", "V": "#6a2a8a", "v": "#4e1a6a", "A": "#f0b8e0", "a": "#d090c0",
                "C": "#6a2a8a", "c": "#4e1a6a", "K": "#6a2a8a"},
        "head": [".....O..O..O....", "....OYOOROOYO...", "....OYYYYYYYO...", "....OYRYYYRYO...", "...OOOOOOOOOOO..", "..OGGGGGGGGGOO..",
                 ".OGgGGGGGGGGGgO.", ".OGSSSSSSSSSSGO.", ".OSQQQSSSQQQSSO.", ".OSQOQSSSQOQSSO.", ".OSQQQSSSQQQSSO.", ".OnSSSSNNSSSSnO.",
                 ".OSSSSOOOOSSSSO.", "..OSSSSSSSSSSO..", "...OOOOOOOOOO..."],
        "body": ["....OOOOOOOO....", "..OOWWWWWWWWOO..", ".OWWkWWWWWWkWWO.", "OVWWWWWWWWWWWWVO", "OVVOOOOYYOOOOVVO", "OVVOAAAYYAAAOVVO",
                 "OVVOAAAAAAAAOVVO", "OVVOAaAYYAaAOVVO", "OVVOAAAAAAAAOVVO", "OvVOaAAAAAAaOVvO", ".OOOOOOOOOOOOOO."],
        "leg": FEET,
        "layout": {"hx": 3, "head_y": 1},
    },
    "rosa_mermaid": {   # Mermaid Rosa: long sea-green hair under a pearl tiara, shell top, a scaled tail skirt and fin feet
        "pal": {"H": "#4ae0d0", "J": "#2ab0a8", "B": "#ff9ac0", "b": "#d06890", "W": "#fff0c8", "y": "#ff9ac0", "S": "#f5c7a0", "s": "#d9a07a",
                "F": "#ff9ac0", "f": "#d06890", "D": "#3ad0c0", "d": "#1a9a9a", "C": "#f5c7a0", "c": "#d9a07a", "P": "#3ad0c0", "p": "#1a9a9a"},
        "head": ["......O..O..O.....", ".....OWOOWOOWO....", "....OWyWWyWWyWO...", "...OOOOOOOOOOOOO..",
                 "...OHJJHHHHHHHHO..", "..OHJHHHHHHHHJHO..", "OBBOHHSSSSSSHHOBBO", "OJHOSOOSSSSOOSOHJO", "OHJOSSOSSSSOSSOJHO",
                 "OJHOnSSSSSSSSnOHJO", "OHJOSSSSLLSSSSOJHO", "OJHOOSSSSSSSSOOHJO", "OHJO.OOOOOOOO.OJHO", ".OJHO........OHJO.",
                 ".OHJO........OJHO.", ".OJHO........OHJO.", "..OO..........OO.."],
        "body": [".....OOOOOO.....", "....OSSSSSSO....", "...OFFOSSOFFO...", "...OFfOSSOFfO...", "..OSSSSSSSSSSO..", "..ODDDDDDDDDDO..",
                 ".ODdDDdDDdDDdDO.", ".ODDdDDdDDdDDDO.", "ODdDDdDDdDDdDDdO", "OdDdDdDdDdDdDdDO", ".OOOOOOOOOOOOOO."],
        "leg": ["OPPPO", "OPpPO", "OO.OO"],
        "layout": {"head_y": 2},
    },
    "yuki_ninja": {   # Shadow Yuki: a night-black hood and mask with only the eyes showing, a violet band and scarf tails
        "pal": {"M": "#2a2440", "m": "#1a1630", "R": "#b06aff", "S": "#f2d2b6", "s": "#d4ae90", "C": "#2a2440", "c": "#1a1630", "K": "#2a2440", "k": "#1a1630"},
        "head": ["....OOOOOOOOO.....", "...OMMMMMMMMMO....", "..OMMMMMMMMMMMO...", ".OMMMMMMMMMMMMMO..", "OMMMRRRRRRRRRRRO..",
                 "OMMOMMMSSSSSSMMO..", "OMMOMSSSSSSSSSSO..", "OMMOSSOOSSSSOOSO..", "OMMOMMMMMMMMMMMO..", "OMMOMMMMMMMMMMMO..",
                 ".OMMOMMMMMMMMMO...", ".OMMOOMMMMMMMOO...", "..ORR.OOOOOOO.....", "..ORRO............", "...ORRO...........", "....OO............"],
        "body": ["...OOOOOOOO...", "..OMMMMMMMMO..", ".OMMMMRMMMMMO.", ".OMMMMMRMMMMO.", ".ORRRRRRRRRRO.", ".OMMMMMMMMMMO.",
                 "OMMMMMmMMMMMMO", "OMMMMMmMMMMMMO", "OMMMMmOmMMMMMO", "OOOOOO.OOOOOOO"],
        "leg": FEET,
        "layout": {"hx": 1},
    },
    "coco_medusa": {   # Medusa Coco: snakes for hair with red eyes, a gold band, and a white toga with a gold trim and a green sash
        "pal": {"H": "#5cc85a", "J": "#3a9a3a", "E": "#ff3a3a", "Y": "#ffc23d", "S": "#e8d0b0", "s": "#c8ac88", "n": "#e8908a", "N": "#c8a080",
                "C": "#fff8ea", "c": "#e0d4c0", "G": "#5cc85a", "P": "#e8d0b0", "p": "#c8ac88", "K": "#c8901e"},
        "head": ["..OO...OO...OO...OO.", ".OHEO.OHEO.OHEO.OHEO", ".OHHO.OHHO.OHHO.OHHO", "..OHHOOHHOOOHHOOHHO.", "..OHJHHHJHHHHJHHHJO.",
                 ".OHJHHHHHHHHHHHHHJHO", "OHHHHYYYYYYYYYYHHHHO", "OHHHOSSSSSSSSSSOHHHO", "OHJHOSSOSSSSOSSOHJHO", "OHHHOSSOSSSSOSSOHHHO",
                 ".OHHOnSSSSSSSSnOHHO.", "..OHOSSSSLLSSSSOHO..", "...OHOSSSSSSSSOO....", "...OHO.OOOOOOO......", "....O..............."],
        "body": ["...OOOOOOOO...", "..OCCCCCCYYO..", ".OCCCCCCYYCCO.", ".OCCCCCYYCCCO.", ".OCCCCYYCCCCO.", "OCCCCYYCCCCCCO",
                 "OCCCYYCCCCCCCO", "OCCGGGGGGGGCCO", ".OCcCCCCCCcCO.", "..OOOOOOOOOOO."],
        "layout": {"head_y": 2},
    },
    "mei_sakura": {   # Blossom Mei: plum hair with cherry blossoms in the buns and pink pins, a pink kimono with a deep pink obi
        "pal": {"H": "#3a2440", "J": "#5a3a60", "F": "#fff0f6", "Z": "#ff6aa8", "S": "#f2d0b0", "s": "#d0a888",
                "C": "#ffc0dc", "c": "#ff8ab8", "D": "#d8346a", "P": "#3a2440", "K": "#3a2440", "k": "#fff0f6"},
        "head": ["...OOO.....OOO....", "..OHFHO...OHFHO...", "ZZOFJFO...OFJFOZZ.", "..OHFHOOOOOHFHO...", "..OHHHHHHHHHHHHO..", ".OHHHHHHHHHHHHHHO.",
                 ".OHHHHHHHHHHHHHHO.", ".OHSSSSSSSSSSSSHO.", ".OHSOOSSSSSOOSSHO.", ".OHSSOSSSSSSOSSHO.", ".OHnSSSSSSSSSSnHO.", "..OSSSSSLLSSSSSO..",
                 "...OOSSSSSSSSOO...", ".....OOOOOOOO....."],
        "body": ["....OFFFFO....", "..OOCFFFFCOO..", ".OCCCCFFCCCCO.", ".OCCcCCFCCcCO.", ".ODDDDDDDDDDO.", ".OCCCCCCCCCCO.",
                 ".OCcCCCCCCcCO.", ".OCCCCCcCCCCO.", ".OccccccccccO.", "..OOOOOOOOOO.."],
    },
    "pip_dino": {   # Dino Pip: a green dinosaur hood with orange spikes, a hood eye and a row of teeth, a onesie with a cream belly
        "pal": {"G": "#6cd85a", "g": "#4aa83a", "Y": "#ff9a2e", "W": "#ffffff", "A": "#fff0b8", "a": "#e0c890", "H": "#e8742a",
                "S": "#f7d2b5", "s": "#d8aa88", "n": "#c8743a", "C": "#6cd85a", "c": "#4aa83a", "P": "#6cd85a", "K": "#4aa83a"},
        "head": ["......O.O.O.....", ".....OYOYOYO....", "...OOOGGGGGGOO..", "..OGGGGGGGGGGGO.", "..OGGGGGGGGOGGO.", "..OGGgGGGGGGGGO.",
                 "..OGGGGGGGGGGGGO", "..OWOWOWOWOWOWO.", "...OOOOOOOOOOO..", "..OHHHHHHHHHHHO.", ".OHHSSSSSSSSSHHO", ".OHSSOOSSSOOSSHO",
                 "..OSSOWSSSOWSSO.", "..OnSnSSSSnSnSO.", "..OSSSSOOSSSSO..", "...OOOOOOOOOO..."],
        "body": ["...OOOOOO...", "..OGGGGGGO..", ".OGGAAAAGGO.", ".OGAAAAAAGO.", ".OGAaAAaAGO.", ".OGAAAAAAGO.", "OGGAAAAAAGGO", "OGgAaAAaAgGO",
                 "OOGGGGGGGGOO", "..OOOOOOOO.."],
        "leg": [".OPO.", "OKKKO", ".OOO."],
    },
    "tex_inferno": {   # Inferno Tex: flames dancing on a black hat with a fire band, fire sideburns, a charcoal vest burning at the hem
        "pal": {"H": "#2a2030", "h": "#3a2e40", "J": "#ff6a2a", "D": "#ff5a2a", "S": "#e8b48c", "s": "#c8946c", "N": "#d89a70", "R": "#ff6a2a",
                "V": "#2a2030", "v": "#1a1420", "C": "#8a2a20", "c": "#6a1a14", "X": "#ff6a2a", "Y": "#ffd23d", "Z": "#ffd23d",
                "P": "#2a2030", "p": "#1a1420", "K": "#2a2030", "k": "#1a1420"},
        "head": [".......O..O.........", "......OYOOYO........", "......OXXXXO........"] + CHEFS["tex"]["head"],
        "body": ["...OOOOOOOO...", "..ORRRRRRRRO..", ".OVVORRRROVVO.", ".OVVCORROCVVO.", ".OVVCCOOCCVVO.", ".OVVCCCCCCVVO.",
                 ".OYVCcCCcCVYO.", ".OXYCCCCCCYXO.", ".OXXCCCCCCXXO.", ".OOOOOYYOOOOO.", ".OPPPPPPPPPPO.", "..OOOOOOOOOO.."],
        "leg": CHEFS["tex"]["leg"],
        "layout": {"head_y": 2},
    },
    "fizz_magma": {   # Magma Fizz: hair of living flame, gold goggles, a charcoal lab coat split by glowing lava cracks
        "pal": {"W": "#ff8a2a", "w": "#d84a1a", "U": "#ffd23d", "S": "#f0c8a8", "s": "#d0a080", "N": "#e89a80", "C": "#3a3038", "c": "#2a2028",
                "X": "#ff6a2a", "R": "#ef4b3f", "G": "#ffd23d", "P": "#3a3038", "K": "#2a1d22"},
        "head": CHEFS["fizz"]["head"],
        "body": ["....OOOOOOOO....", "...OCCOUUOCCO...", "..OCCCOUUOCCCO..", "..OCCXCOOCCCCCO.", ".OCCCXXOOCCRGUCO", ".OCCCCXCOCCOOOCO",
                 ".OCCCCCCOCXCCCCO", ".OCXCCCCOCXXCCCO", "OCCXXCCCOCCXCCCO", "OcCCXCCCOCCCCCcO", "OccCCCCCOCCCCccO", "OOOOOOOOOOOOOOOO"],
        "leg": [".OPO.", ".OPO.", "OKKKO", ".OOO."],
        "layout": {"hx": 2},
    },
    # ---- batch 3: a third legendary skin for every chef ----
    "gusto_pharaoh": {   # Pharaoh Gusto: a blue-and-gold striped headcloth with a green cobra, a broad collar, a white linen kilt
        "pal": {"Y": "#ffc23d", "U": "#2a5ab0", "R": "#45b54e", "W": "#fffaf0", "w": "#e0d8c8", "S": "#ffd2b0", "s": "#e2a684", "H": "#6b3b23",
                "P": "#ffd2b0", "p": "#e2a684", "K": "#c8901e", "k": "#9a6a10"},
        "head": ["....OOOOOOO....", "...OYUYUYUYO...", "..OYUYUYUYUYO..", ".OUYUYUYUYUYUO.", ".OYYYYYRYYYYYO.", "OOOOOOOOOOOOOOO",
                 "OUOSSSSSSSSSOUO", "OYOSHHSSSHHSOYO", "OUOSSOSSSSOSOUO", "OYOsSOSSSSOSOYO", "OOnSSSSNNSSSnOO", ".OSHHHHHHHHHSO.",
                 "OHHOSSSSSSSOHHO", ".OOSSSOOOSSSOO.", "...OOSSSSSOO...", ".....OOOOO....."],
        "body": ["...OOOOOOOOOO...", "..OYUYUYUYUYUO..", ".OWYUYUYUYUYUWO.", "OWWWOYYYYYYOWWWO", "OWWWWOOOOOOWWWWO", "OWWWWWWWWWWWWWWO",
                 "OWWWWYYYYYYWWWWO", "OwWWWWUYYUWWWWwO", ".OwwWWUYYUWWwwO.", "..OOwwUYYUwwOO..", "....OOOOOOOO...."],
        "arm": [".OOO.", "OSSSO", "OYYYO", "OSSsO", "OSSsO", "OYYYO", "OSSSO", "OSSsO", ".OOO."],
    },
    "brutus_caveman": {   # Brutus the Mighty: a wild orange mane with a bone in it, a scruffy beard, a spotted leopard pelt and fur boots
        "pal": {"S": "#f2a46e", "s": "#c97a4e", "h": "#ffc89c", "H": "#c86a2a", "J": "#ffa050", "B": "#c86a2a", "b": "#9a4a1a", "W": "#f6eedc",
                "X": "#e64a4a", "Y": "#e8a040", "y": "#b8782a", "k": "#5a3a1a", "L": "#8a5a36", "P": "#f2a46e", "p": "#c97a4e", "K": "#b8782a"},
        "head": ["..OO.OOOO.OO....", ".OHHOHWWHOHHO...", "OHHHHHHHHHHHHOO.", "OHHJHHHHHHHJHHHO", "OHHHHHHHHHHHHHHO", "OHSSSSSXSSSSSSHO",
                 "OSSOOOSSXSOOOSSO", "OSSSSOOSSSOOSSsO", "OsSSSOOSSSOOSSsO", "OsSSSSSShSSSSSsO", "OsBBSSSSSSSSSBsO", ".OBBBBBBBBBBBBO.",
                 ".OBBbBWWWWBbBBO.", "..OBBBBBBBBBBO..", "...OBBbBBBBBO...", "....OOOOOOOO...."],
        "body": ["..OOOOOOOOOOOOOOOO..", ".OSSSOYYYYYYYYOSSSO.", "OSSSSOYkYYkYYYOSSSSO", "OSSSSOYYYkYYkYOSSSSO", "OSSSSOYkYYYYYYOSSSSO",
                 "OSSSOYYYYkYYkYYOSSSO", "OsSSOYkYYYYYYYYOSSsO", "OsSSOYYYkYYYkYYOSSsO", "OsSSOLLLLLLLLLLOSSsO", "OsSSOYYkYYYkYYYOSSsO",
                 ".OsOyYYYYYYYYYYyOsO.", ".OOOyyyyyyyyyyyyOOO.", "...OOOOOOOOOOOOOO..."],
        "arm": CHEFS["brutus"]["arm"],
        "leg": [".OPPPO.", ".OPpPO.", "OKKKKKO", "OyKKKyO", ".OOOOO."],
        "layout": {"leg_back": [-8, -5], "leg_front": [1, -5], "body": [-10, -17], "head": [-7, -31], "arm_back": [-13, -18], "arm_front": [6, -18], "hand": [3, 9]},
    },
    "nonna_claus": {   # Nonna Claus: a red stocking cap with a white trim and bobble, a red coat with fur trim and a black belt
        "pal": {"G": "#e4e0e8", "g": "#b8b0c4", "Q": "#b08850", "S": "#f0c8a8", "s": "#d0a080", "W": "#ffffff", "R": "#e83a3a", "r": "#b82424",
                "k": "#2a1d2e", "Y": "#ffc23d", "C": "#e83a3a", "c": "#b82424", "K": "#2a1d2e"},
        "head": ["...........OOO..", "..........OWWWO.", ".....OOOOOOWWWO.", "....ORRRRRrOOO..", "...ORRRRRRRrO...", "..OWWWWWWWWWWO..",
                 ".OWWWWWWWWWWWWO.", ".OGSSSSSSSSSSGO.", ".OSQQQSSSQQQSSO.", ".OSQOQSSSQOQSSO.", ".OSQQQSSSQQQSSO.", ".OnSSSSNNSSSSnO.",
                 ".OSSSSOOOOSSSSO.", "..OSSSSSSSSSSO..", "...OOOOOOOOOO..."],
        "body": ["....OOOOOOOO....", "..OOWWWWWWWWOO..", ".ORRRRRWWRRRRRO.", "ORRRRRRWWRRRRRRO", "ORRRRRRWWRRRRRRO", "OkkkkkkYYkkkkkkO",
                 "ORRRRRRWWRRRRRRO", "ORRRRRRWWRRRRRRO", "OrRRRRRWWRRRRRrO", "OWWWWWWWWWWWWWWO", ".OOOOOOOOOOOOOO."],
        "leg": FEET,
        "layout": {"hx": 3, "head_y": 1},
    },
    "rosa_angel": {   # Angel Rosa: a golden halo over golden pigtails with white bows, a white robe with a gold sash, feathered wings
        "pal": {"H": "#ffe08a", "J": "#e0b050", "B": "#ffffff", "b": "#d8d8f0", "Y": "#ffd23d", "S": "#f5c7a0", "s": "#d9a07a",
                "A": "#fffaf2", "a": "#e0d8e8", "W": "#ffffff", "w": "#d8d8f0", "C": "#fffaf2", "c": "#e0d8e8", "P": "#fffaf2", "p": "#e0d8e8", "K": "#ffd23d", "k": "#c8a020"},
        "head": ["......OOOOOO......", ".....OYYYYYYO.....", "......OOOOOO......", "....OOOOOOOOOO....",
                 "...OHJJHHHHHHHHO..", "..OHJHHHHHHHHJHO..", "OBBOHHSSSSSSHHOBBO", "OJHOSOOSSSSOOSOHJO", "OHJOSSOSSSSOSSOJHO",
                 "OJHOnSSSSSSSSnOHJO", "OHJOSSSSLLSSSSOJHO", "OJHOOSSSSSSSSOOHJO", "OHJO.OOOOOOOO.OJHO", ".OJHO........OHJO.",
                 ".OHJO........OJHO.", "..OO..........OO.."],
        "body": wings_behind(["OOO.....", "OWWOO...", "OWWWWO..", ".OWWWWO.", ".OWWWWWO", "..OWWWWO", "...OWWWO", "....OWWO",
                              "...OWWO.", "..OWwWO.", "..OWwO..", "...OO..."],
                             [".....OOOOOO.....", "....OAAAAAAO....", "...OAAAYYAAAO...", "...OAAAAAAAAO...", "..OAAAAAAAAAAO..",
                              "..OYYYYYYYYYYO..", ".OAAAAAAAAAAAAO.", ".OAAaAAAAAAaAAO.", "OAAAAaaaaaaAAAAO", "OaAaAaAaAaAaAaAO", ".OOOOOOOOOOOOOO."]),
        "leg": [".OPO.", ".OpO.", ".OPO.", "OKKKO", ".OOO."],
        "layout": {"head_y": 8, "arm_back": [-11, -13], "arm_front": [6, -13]},
    },
    "yuki_snow": {   # Snow Queen Yuki: white hair under an ice crown, frost-pale skin, a snow-white robe with an ice-blue sash
        "pal": {"H": "#dce8ff", "U": "#8ae8ff", "u": "#4ab8e8", "W": "#ffffff", "S": "#fbe8e0", "s": "#e0c8c0", "n": "#f8b8c8",
                "C": "#e8f6ff", "c": "#c8d8e8", "R": "#8ae8ff", "M": "#b8d8f0", "m": "#88b0d8", "K": "#f4f4f4", "k": "#c8c8d0"},
        "head": ["......O...O...O...", ".....OUO.OUO.OUO..", "....OUuUOUuUOUuUO.", "..OOHHHHHHHHHHHHO.", ".OHHUUUUUUUWUUUUO."] + CHEFS["yuki"]["head"][5:],
        "body": ["...OOOOOOOO...", "..OCCUCCUCCO..", ".OCCCCUUCCCCO.", ".OCCCCCUCCCCO.", ".ORRRRRRRRRRO.", ".OMMMMMMMMMMO.",
                 "OMMMMMmMMMMMMO", "OMMMUMmMMUMMMO", "OMMMMmOmMMMMMO", "OOOOOO.OOOOOOO"],
        "leg": FEET,
        "layout": {"hx": 1},
    },
    "coco_candy": {   # Sugar Queen Coco: a pink candy-floss hairdo with sprinkles and a cherry, a pink-and-white striped candy dress
        "pal": {"H": "#ff9ad0", "J": "#ffd0ec", "B": "#7ad8ff", "U": "#7ad8ff", "Y": "#ffe14a", "S": "#d39a72", "s": "#b07a56", "n": "#e8706a",
                "N": "#b8805c", "C": "#fff1f8", "c": "#ecd0e0", "A": "#ff6ab0", "a": "#d04890", "W": "#ffffff", "P": "#ff6ab0", "K": "#ff6ab0"},
        "head": [r.replace("...OOHHJHHHOOOHHOO..", "...OOHHUHHHOOOHYOO..").replace("..OHHJHHHHHHHHHJHHO.", "..OHHJHHYHHHUHHJHHO.")
                  .replace(".OHJHHHHHHHHHHHHHJHO", ".OHJHHUHHHHHYHHHHJHO") for r in CHEFS["coco"]["head"]],
        "body": ["...OOOOOOOO...", "..OCCCCCCCCO..", ".OCCAAAAAACCO.", ".OCCAWAAWACCO.", ".OCAAAAAAAACO.", "OCCAWAAWAAWCCO",
                 "OCCAAAAAAAACCO", "OCCWAAWAAWAACO", ".OCaAAAAAAAaCO", "..OOOOOOOOOOO."],
        "layout": {"head_y": 2},
    },
    "mei_sand": {   # Desert Mei: a sand-coloured head wrap with a gold coin, a sand robe with a gold pattern and a sash
        "pal": {"T": "#3a6ab0", "t": "#2a4a88", "Y": "#ffd23d", "H": "#2a2030", "S": "#e0b890", "s": "#c09870",
                "C": "#d8a060", "c": "#a87038", "P": "#5a3a2a", "K": "#5a3a2a", "k": "#3a6ab0"},
        "head": ["....OOOOOOOO......", "...OTTTTTTTTOO....", "..OTTtTTTTTTTTO...", "..OTTTTTtTTTTTTO..", "..OTTTTTTTTTTTTO..", ".OTTTTTYTTTTTTTTO.",
                 ".OHTTTTTTTTTTTTHO.", ".OHSSSSSSSSSSSSHO.", ".OHSOOSSSSSOOSSHO.", ".OHSSOSSSSSSOSSHO.", ".OHnSSSSSSSSSSnHO.", "..OSSSSSLLSSSSSO..",
                 "...OOSSSSSSSSOO...", ".....OOOOOOOO....."],
        "body": ["....OTTTTO....", "..OOCTTTTCOO..", ".OCCCCCYCCCCO.", ".OCCCYYYYCCCO.", ".OTTTTTTTTTTO.", ".OCCCYYYYCCCO.",
                 ".OCCCCCYCCCCO.", ".OcCCCCYCCCcO.", ".OccccccccccO.", "..OOOOOOOOOO.."],
    },
    "pip_penguin": {   # Penguin Pip: a penguin hood with round eyes and an orange beak, a black tuxedo suit with a white belly
        "pal": {"k": "#2a2a3a", "W": "#ffffff", "Y": "#ff9a2e", "H": "#e8742a", "S": "#f7d2b5", "s": "#d8aa88", "n": "#c8743a",
                "C": "#2a2a3a", "c": "#1a1a28", "P": "#2a2a3a", "K": "#ff9a2e"},
        "head": ["....OOOOOOO.....", "...OkkkkkkkOO...", "..OkkkkkkkkkkO..", "..OkkkkkkOWkkO..", "..OkkkkkkOOkkOOO", "..OkkkkkkkkkOYYO",
                 "..OkkkkkkkkkkOO.", "..OkkkkkkkkkkO..", "...OOOOOOOOOOO.."] + CHEFS["pip"]["head"][9:],
        "body": ["...OOOOOO...", "..OkkkkkkO..", ".OkkWWWWkkO.", ".OkWWWWWWkO.", ".OkWWWWWWkO.", ".OkWWWWWWkO.", "OkkWWWWWWkkO", "OkkWWWWWWkkO",
                 "OOkkkkkkkkOO", "..OOOOOOOO.."],
        "leg": [".OPO.", "OKKKO", ".OOO."],
    },
    "tex_space": {   # Space Ranger Tex: a silver hat with a glowing band and an antenna, a silver vest over a star-navy shirt
        "pal": {"H": "#c8d0dc", "h": "#eef2f8", "J": "#b06aff", "U": "#7af0ff", "D": "#6b3b23", "S": "#e8b48c", "s": "#c8946c", "R": "#b06aff",
                "V": "#c8d0dc", "v": "#8a94a6", "C": "#2a3a6a", "c": "#1a2a50", "Y": "#7af0ff", "Z": "#7af0ff",
                "P": "#3a3a5a", "p": "#2a2a44", "K": "#c8d0dc", "k": "#8a94a6"},
        "head": ["........OUO.........", ".........O.........."] + CHEFS["tex"]["head"],
        "body": CHEFS["tex"]["body"],
        "leg": CHEFS["tex"]["leg"],
        "layout": {"head_y": 2},
    },
    "fizz_toxic": {   # Toxic Fizz: hair of bubbling green goo, pink goggles, a yellow hazmat suit with a black-and-yellow stripe
        "pal": {"W": "#8aff5a", "w": "#4ac83a", "U": "#ff6ad8", "S": "#f0c8a8", "s": "#d0a080", "N": "#e89a80", "C": "#ffd23d", "c": "#c8a020",
                "k": "#2a2a2a", "R": "#ef4b3f", "G": "#8aff5a", "P": "#ffd23d", "K": "#2a2a2a"},
        "head": CHEFS["fizz"]["head"],
        "body": [r if i != 8 else "OkCkCkCkOkCkCkCO" for i, r in enumerate(CHEFS["fizz"]["body"])],
        "leg": [".OPO.", ".OPO.", "OKKKO", ".OOO."],
        "layout": {"hx": 2},
    },
    # ---- batch 4: a fourth legendary skin for every chef ----
    "gusto_wizard": {   # Archmage Gusto: a tall starry blue hat, white brows and a long white beard, a blue robe with gold stars
        "pal": {"U": "#3a4ab0", "u": "#2a3488", "Y": "#ffd23d", "W": "#f4f4fa", "H": "#e8e8f0", "S": "#ffd2b0", "s": "#e2a684",
                "C": "#3a4ab0", "c": "#2a3488", "P": "#2a3488", "p": "#1a2468", "K": "#6b3b23"},
        "head": ["........OO.....", ".......OUUO....", "......OUUUO....", ".....OUUYUO....", "....OUUUUUUO...", "...OUUUUUYUUO..",
                 "..OUYUUUUUUUO..", "OOOOOOOOOOOOOOO", "OuuuuuuuuuuuuuO", ".OOOOOOOOOOOOO.", ".OHSSSSSSSSSHO.", ".OHSHHSSSHHSSO.",
                 ".OSSSOSSSSOSSO.", ".OsSSOSSSSOSsO.", ".OnSSSSNNSSSnO.", ".OSWWWWWWWWWSO.", "OWWOWWWWWWWOWWO", ".OOWWWWWWWWWOO.",
                 "...OWWWWWWWO...", "....OWWWWWO....", ".....OWWWO.....", "......OOO......"],
        "body": ["...OOOOOOOOOO...", "..OUUUUWWUUUUO..", ".OUUUUUUUUUUUUO.", "OUUUYUUUUUUUUUUO", "OUUUUUUUUUUYUUUO", "OUUUUUUUUUUUUUUO",
                 "OYYYYYYYYYYYYYYO", "OUUUUUUUUUYUUUUO", "OuUUYUUUUUUUUUuO", ".OuuUUUUUUUUuuO.", "..OOOOOOOOOOOO.."],
    },
    "brutus_mecha": {   # Mecha Brutus: a steel skull cap with a glowing light, a black visor with red eyes, steel armour round a blue core
        "pal": {"S": "#f2a46e", "s": "#c97a4e", "h": "#ffc89c", "B": "#2b1d1d", "b": "#4c3636", "W": "#f6eedc", "M": "#c8d0dc", "m": "#8a94a6",
                "A": "#eef2f8", "k": "#2a2a3a", "R": "#ff4a5a", "U": "#7af0ff", "X": "#e64a4a", "P": "#8a94a6", "K": "#5a6270"},
        "head": [".....OOOOOO.....", "...OOMMMMMMOO...", "..OAMMMMMMMMmO..", ".OAMMMOUOMMMMmO.", ".OMMMMMOMMMMMmO.", "OMMMMMMMMMMMMMmO",
                 "OMkkkkkkkkkkkkmO", "OMkkRRkkkkRRkkmO", "OsSSSSSSSSSSSSsO"] + CHEFS["brutus"]["head"][9:],
        "body": ["..OOOOOOOOOOOOOOOO..", ".OMMMOAAAAAAAAOMMMO.", "OMMMMOAMMMMMMmOMMMMO", "OMMMMOMMOOOOMmOMMMMO", "OMMMMOMOUUUUOmOMMMMO",
                 "OMMMOMMOUWWUOMmOMMMO", "OmMMOMMOUUUUOMmOMMmO", "OmMMOMMMOOOOMMmOMMmO", "OmMMOkkkkkkkkkkOMMmO", "OmMMOMMMMMMMMMmOMMmO",
                 ".OmOmMMMMMMMMMMmOmO.", ".OOOmmmmmmmmmmmmOOO.", "...OOOOOOOOOOOOOO..."],
        "arm": ["..OOO..", ".OAMMO.", "OAMMMmO", "OMMMMmO", "OkkkkkO", "OMMMmmO", ".OMMmO.", ".OMMmO.", "OMUMmmO", "OMMMmmO", "OMMMmmO", ".OOOOO."],
        "leg": [".OPPPO.", ".OPmPO.", "OKKKKKO", "OkKKKKO", ".OOOOO."],
        "layout": {"leg_back": [-8, -5], "leg_front": [1, -5], "body": [-10, -17], "head": [-7, -31], "arm_back": [-13, -18], "arm_front": [6, -18], "hand": [3, 9]},
    },
    "nonna_harvest": {   # Harvest Nonna: a straw hat with a red band and a sunflower, a cream blouse under orange overalls with a patch
        "pal": {"G": "#e4e0e8", "g": "#b8b0c4", "Q": "#b08850", "S": "#f0c8a8", "s": "#d0a080", "Y": "#e8c070", "y": "#c8a050", "R": "#d8343a",
                "F": "#ffe14a", "k": "#6b3b23", "A": "#fff0d8", "a": "#e0d0b8", "D": "#e8742a", "d": "#b8541a", "X": "#ffd23d",
                "C": "#fff0d8", "c": "#e0d0b8", "K": "#6b3b23"},
        "head": [".....OOOOOO..OO.", "....OYYYYYYOOFFO", "....ORRRRRROFkFO", "...OYYYYYYYYOFFO", "OYYYYYYYYYYYYYYO", ".OOOOOOOOOOOOOO."]
                + CHEFS["nonna"]["head"][5:],
        "body": ["....OOOOOOOO....", "..OOAAAAAAAAOO..", ".OAADAAAAAADAAO.", "OAAADAAAAAADAAAO", "OAAODDDDDDDDOAAO", "OAAODDDDDDDDOAAO",
                 "OAAODDDXDDDDOAAO", "OAAODDDDDDDDOAAO", "OAAODDDDDDDDOAAO", "OaAOdDDDDDDdOAaO", ".OOOOOOOOOOOOOO."],
        "leg": FEET,
        "layout": {"hx": 3, "head_y": 1},
    },
    "rosa_popstar": {   # Pop Star Rosa: hot-pink pigtails with cyan bows and a star clip, a sparkly violet dress, white tights, pink boots
        "pal": {"H": "#ff6ad8", "J": "#d84ab0", "B": "#7af0ff", "b": "#3ab8d8", "Y": "#ffe14a", "S": "#f5c7a0", "s": "#d9a07a",
                "V": "#8a4ad8", "v": "#6a2ab8", "U": "#7af0ff", "C": "#8a4ad8", "c": "#6a2ab8", "P": "#ffffff", "p": "#e0e0f0", "K": "#ff6ad8", "k": "#d84ab0"},
        "head": ["........O.........", ".......OYO........", "......OYYYO.......", "....OOOOYOOOOO...."] + CHEFS["rosa"]["head"][4:],
        "body": [".....OOOOOO.....", "....OVVVVVVO....", "...OVVUVVUVVO...", "...OVVVVVVVVO...", "..OVVUVVVVUVVO..", "..OYYYYYYYYYYO..",
                 ".OVVVVUVVVVVVVO.", ".OVUVVVVVUVVVVO.", "OVVVVVVVVVVVUVVO", "OvVvVvVvVvVvVvVO", ".OOOOOOOOOOOOOO."],
        "leg": [".OPO.", ".OpO.", ".OPO.", "OKKKO", ".OOO."],
        "layout": {"head_y": 2},
    },
    "yuki_dragon": {   # Dragon Yuki: gold horns in fiery red hair, a gold band with a red gem, a red robe with gold trim
        "pal": {"H": "#d8342a", "Y": "#ffc23d", "R": "#ff4a2a", "S": "#f2d2b6", "s": "#d4ae90", "C": "#d8342a", "c": "#a82420",
                "W": "#ffc23d", "M": "#8a1a20", "m": "#5a0a10", "K": "#2a2030", "k": "#1a1420"},
        "head": ["..O............O..", ".OYO..........OYO.", ".OYO..O...O...OYO.", "..OYOOHO.OHO.OYO..", "..OYYOHHOHHHOYYO..",
                 "..OOHHHHHHHHHHHHO.", ".OHHYYYYYYYRYYYYO."] + CHEFS["yuki"]["head"][5:],
        "body": [r.replace("R", "k") if i == 4 else r for i, r in enumerate(CHEFS["yuki"]["body"])],
        "leg": FEET,
        "layout": {"hx": 1},
    },
    "coco_jelly": {   # Jelly Queen Coco: a wobbly grape-jelly crown, grape-purple hair with a pale band, a purple apron
        "pal": {"H": "#6a3a9a", "J": "#8a5ac8", "B": "#ffd0ff", "R": "#b06aff", "G": "#f0d8ff", "S": "#d39a72", "s": "#b07a56", "n": "#e8706a",
                "N": "#b8805c", "C": "#fff1e2", "c": "#e6d4c0", "A": "#9a4ad8", "a": "#7a2ab8", "P": "#6a3a9a", "K": "#6a3a9a"},
        "head": ["......OOOOOOO.......", ".....ORRRRRRRO......", ".....ORGRRRRRO......", ".....ORRRRRRRO......", ".....OOOOOOOOOOO...."]
                + CHEFS["coco"]["head"][3:],
        "body": CHEFS["coco"]["body"],
        "layout": {"head_y": 2},
    },
    "mei_cosmic": {   # Cosmic Mei: a crescent moon and a star floating over midnight-blue buns with star pins, a deep violet robe
        "pal": {"H": "#1a1a3a", "J": "#3a3a6a", "Y": "#ffe14a", "Z": "#ffe14a", "S": "#f2d0b0", "s": "#d0a888",
                "C": "#3a2a7a", "c": "#2a1a5a", "P": "#1a1a3a", "K": "#1a1a3a", "k": "#ffe14a"},
        "head": [".....OO...........", "....OYYO.....O....", "....OYO.....OYO...", "....OYYO.....O....", ".....OO..........."] + CHEFS["mei"]["head"],
        "body": CHEFS["mei"]["body"],
    },
    "pip_wizard": {   # Wizard Pip: a tall purple hat with a gold star, a purple robe with a deep violet front
        "pal": {"U": "#7a4ad8", "Y": "#ffe14a", "H": "#e8742a", "S": "#f7d2b5", "s": "#d8aa88", "n": "#c8743a", "W": "#ffffff",
                "C": "#7a4ad8", "c": "#5a2ab8", "G": "#4a2a98", "g": "#3a1a78", "P": "#4a2a98", "K": "#6b3b23"},
        "head": [".........O......", "........OUO.....", ".......OUUO.....", "......OUUYUO....", ".....OUUUUUO....", "....OUUUUUUUO...",
                 "...OUYUUUUUUUO..", "..OUUUUUUUUUUUO.", ".OOOOOOOOOOOOOOO"] + CHEFS["pip"]["head"][9:],
        "body": CHEFS["pip"]["body"],
        "leg": [".OPO.", "OKKKO", ".OOO."],
    },
    "tex_frost": {   # Blizzard Tex: a frosted white hat with an ice band, white hair and an icicle, a fur vest over an ice-blue shirt
        "pal": {"H": "#eef2f8", "h": "#ffffff", "J": "#8ae8ff", "D": "#e8e8f0", "S": "#f0c8b0", "s": "#d0a890", "N": "#d8a890", "R": "#8ae8ff",
                "V": "#f4f4f4", "v": "#c8d0dc", "C": "#3a6ab0", "c": "#2a4a88", "Y": "#8ae8ff", "Z": "#c8f4ff",
                "P": "#3a4a6a", "p": "#2a3a58", "K": "#eef2f8", "k": "#c8d0dc"},
        "head": CHEFS["tex"]["head"],
        "body": CHEFS["tex"]["body"],
        "leg": CHEFS["tex"]["leg"],
        "layout": {"head_y": 2},
    },
    "fizz_clock": {   # Time Lord Fizz: a black top hat with a gold band on grey hair, brass goggles, a brown tailcoat with brass fittings
        "pal": {"k": "#2a2030", "Y": "#ffd65a", "W": "#c8c8d0", "w": "#9898a8", "U": "#ffd65a", "S": "#f0c8a8", "s": "#d0a080", "N": "#e89a80",
                "C": "#6b3b23", "c": "#4a2a18", "R": "#ef4b3f", "G": "#ffd65a", "P": "#3a2a2a", "K": "#2a1d22"},
        "head": [".....OOOOOOOO.......", ".....OkkkkkkO.......", ".....OkkkkkkO.......", ".....OYYYYYYO.......", "...OOOOOOOOOOOO....."]
                + CHEFS["fizz"]["head"],
        "body": CHEFS["fizz"]["body"],
        "leg": [".OPO.", ".OPO.", "OKKKO", ".OOO."],
        "layout": {"hx": 2},
    },
}

def sprite(rows, pal):
    w = len(rows[0])
    bad = [i for i, r in enumerate(rows) if len(r) != w]
    if bad: raise SystemExit("row widths differ at rows %s (want %d): %s" % (bad, w, [rows[i] for i in bad]))
    im = Image.new("RGBA", (w, len(rows)))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch != ".": im.putpixel((x, y), ImageColor.getrgb(pal[ch]) + (255,))
    return im

def build(cid, c):
    pal = {**BASE, **c["pal"]}
    sp = {"head": sprite(c["head"], pal), "body": sprite(c["body"], pal), "arm": sprite(c.get("arm", ARM), pal), "leg": sprite(c.get("leg", LEG), pal)}
    L = dict(c.get("layout", {}))
    lw, lh = sp["leg"].size; bw, bh = sp["body"].size; hw, hh = sp["head"].size; aw, ah = sp["arm"].size
    by = -lh - bh + 2
    lay = {"leg_back": [-lw, -lh], "leg_front": [1 if lw > 4 else 0, -lh], "body": [-(bw // 2), by],
           "head": [-(hw // 2) + L.get("hx", 1), by - hh + 3 + L.get("head_y", 0)],
           "arm_back": [-(bw // 2) - aw + 2, by + 1], "arm_front": [-(bw // 2) + bw - 2, by + 1], "hand": [aw // 2, ah - 2]}
    if lw <= 5 and lh <= 3:   # just feet under a long skirt or hakama
        lay["leg_back"] = [-lw - 0, -lh]; lay["leg_front"] = [1, -lh]
    lay.update({k: v for k, v in L.items() if k in lay})
    return sp, lay

ORDER = ("leg_back", "leg_front", "arm_back", "body", "arm_front", "head")   # the head goes last so arms never cover a face

def compose(sp, lay, scale=1):
    xs = [lay[k][0] for k in ("leg_back", "leg_front", "body", "head", "arm_back", "arm_front")]
    ys = [lay[k][1] for k in ("leg_back", "leg_front", "body", "head", "arm_back", "arm_front")]
    ox, oy = -min(xs) + 1, -min(ys) + 1
    W = max(lay[k][0] + sp[k.split("_")[0] if "_" in k else k].width for k in ("leg_back", "leg_front", "body", "head", "arm_back", "arm_front")) + ox + 1
    H = oy + 1
    im = Image.new("RGBA", (W, H))
    for k in ORDER:
        s = sp[k.split("_")[0] if k.startswith(("leg", "arm")) else k]
        im.alpha_composite(s, (lay[k][0] + ox, lay[k][1] + oy))
    return im.resize((W * scale, H * scale), Image.NEAREST)

if __name__ == "__main__":
    sheets = []
    for cid, c in {**CHEFS, **SKINS}.items():
        sp, lay = build(cid, c)
        d = os.path.join(OUT, cid); os.makedirs(d, exist_ok=True)
        for k, im in sp.items(): im.save(os.path.join(d, k + ".png"))
        pal = {**BASE, **c["pal"]}
        recolor = {}
        if "outfit" in c:
            coat, acc = c["outfit"]   # colours a Wardrobe outfit swaps: [main, shade] for the coat and the accent
            recolor = {"coat": [pal[ch] for ch in coat], "accent": [pal[ch] for ch in acc]}
            if coat == "Ww" or "C" not in pal: recolor["coat"] += [pal[ch] for ch in "Cc" if ch in c["pal"]]   # sleeves
        json.dump({"layout": lay, "recolor": recolor}, open(os.path.join(d, "rig.json"), "w"), indent=1)
        sheets.append(compose(sp, lay, 6))
    if len(sys.argv) > 1:
        W = sum(s.width for s in sheets) + 20 * len(sheets); H = max(s.height for s in sheets) + 40
        out = Image.new("RGBA", (W, H), (217, 207, 192, 255)); x = 10
        for s in sheets: out.alpha_composite(s, (x, H - 20 - s.height)); x += s.width + 20
        out.save(sys.argv[1])
    print("exported", list(CHEFS) + list(SKINS))
