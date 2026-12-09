"""Pixel-art veggies, drawn by hand as text (one letter per colour, '.' empty), all facing right.
Each veggie has an "idle" frame, optionally "idle2" (alternates while idle, e.g. a flickering flame) and "act"
(its attack state: wind-up, crying, lit fuse, aiming...). Run `python -I tools/pixel/veggies.py [preview.png]`
to export godot/assets/pixel/veggies/<type>_<frame>.png."""
import os, sys
from PIL import Image, ImageColor

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "godot", "assets", "pixel", "veggies")
BASE = {"O": "#1b1420", "W": "#ffffff", "r": "#6b1a22", "R": "#ef4b3f", "Y": "#ffd23d", "U": "#4fb8e8", "T": "#9fe0ff"}

V = {
    "tomato": {
        "pal": {"M": "#ef4b3f", "m": "#b8302a", "h": "#ff8a7a", "G": "#45b54e", "g": "#2c7d35"},
        "idle": ["....OO.O.OO....", "...OGGOGOGGO...", "..OOOGGgGGOOO..", ".OhMMMOgOMMMMO.", "OhhMMMMMMMMMMMO", "OhMOOMMMMMOOMMO", "OMMMWOMMMMWOMMO",
                 "OMMMWWMMMMWWMmO", "OMMMMMMMMMMMMmO", "OMMMMMOOOMMMMmO", ".OmMMMMMMMMMmO.", ".OmmMMMMMMMmmO.", "..OOmmmmmmmOO..", "....OOOOOOO...."],
        "act": ["....OO.O.OO....", "...OGGOGOGGO...", "..OOOGGgGGOOO..", ".OhMMMOgOMMMMO.", "OhhOOMMMMMOOMMO", "OhMMMOMMMOMMMMO", "OMMMWOMMMMWOMMO",
                "OMMMWWMMMMWWMmO", "OMMMMOOOOOMMMmO", "OMMMMOrrrOMMMmO", ".OmMMOOOOOMMmO.", ".OmmMMMMMMMmmO.", "..OOmmmmmmmOO..", "....OOOOOOO...."],
    },
    "onion": {
        "pal": {"P": "#c98ad6", "p": "#a45fb8", "G": "#6cc456"},
        "idle": ["......OO......", ".....OGGO.....", "......OGO.....", ".....OPPO.....", "....OPpPPO....", "...OPPpPPPO...", "..OPPPpPPPPO..",
                 ".OPPWOPpPWOPO.", ".OPPWWPpPWWPO.", "OPPPPPPpPPPPPO", "OPpPPPOOPPPpPO", "OPPpPPPPPPpPPO", ".OPPpPPPPpPPO.", "..OOPPPPPPOO..", "....OOOOOO...."],
        "act": ["......OO......", ".....OGGO.....", "......OGO.....", ".....OPPO.....", "....OPpPPO....", "...OPPpPPPO...", "..OPPPpPPPPO..",
                ".OPPOOPpPOOPO.", ".OPPWWPpPWWPO.", "OPPPTPPpPTPPPO", "OPpPTPOOPTPpPO", "OPPTPPPPPPTPPO", ".OPTpPPPPpTPO.", "..OOPPPPPPOO..", "....OOOOOO...."],
    },
    "egg": {
        "pal": {"W": "#fff8e8", "w": "#e0d4c0"},
        "idle": ["......O......", "......O......", "....OOOOO....", "...OWWWWWO...", "..OWWWWWWWO..", "..OWWWWWWWO..", ".OWWOWWWOWWO.",
                 ".OWWOWWWOWwO.", ".OWWWWWWWWwO.", ".OWWWOOOWWwO.", ".OWWWWWWWWwO.", ".OwWWWWWWWwO.", "..OwWWWWWwO..", "...OwwwwwO...", "....OOOOO...."],
        "act": [".....RYR.....", "......Y......", "....OOOOO....", "...OWWOWWO...", "..OWWWOWWWO..", "..OOWWWWWOO..", ".OWWOWWWOWWO.",
                ".OWWOWWWOWwO.", ".OWOWWWWWWwO.", ".OWWOOOOOWwO.", ".OWWOrrrOWwO.", ".OwWOOOOOWwO.", "..OwWWWWWwO..", "...OwwwwwO...", "....OOOOO...."],
    },
    "sausage": {
        "pal": {"S": "#c8553a", "B": "#e9b46a", "b": "#c48a44", "Y": "#ffd23d"},
        "idle": ["....OOOOOOOOOOOO....", "...OSSSSSSSSSSSSO...", "..OSSWOSSSSSSWOSSO..", "..OSSWWSYSYSSWWSSO..", ".OBBSSSYSYSYSSSSBBO.",
                 "OBBBBSSSSSSSSSSBBBBO", "OBBbBBBBBBBBBBBBbBBO", "OBBBBBBBBBBBBBBBBBBO", ".ObBBBBBBBBBBBBBBbO.", "..ObbbbbbbbbbbbbbO..", "...OOOOOOOOOOOOOO..."],
        "act": ["....OOOOOOOOOOOO....", "...OSSSSSSSSSSSSO...", "..OSOOOSSSSSOOOSSO..", "..OSSSSSYSYSSSSSSO..", ".OBBSSSYSOOOYSSSBBO.",
                "OBBBBSSSSSSSSSSBBBBO", "OBBbBBBBBBBBBBBBbBBO", "OBBBBBBBBBBBBBBBBBBO", ".ObBBBBBBBBBBBBBBbO.", "..ObbbbbbbbbbbbbbO..", "...OOOOOOOOOOOOOO..."],
    },
    "broccoli": {
        "pal": {"G": "#4fa34a", "g": "#3a7d36", "L": "#b4dc84", "l": "#8cba5e"},
        "idle": ["....OOO...OOO....", "..OOGGGOOOGGGOO..", ".OGGgGGGGGGGgGGO.", "OGgGGGgGGGgGGGgGO", "OGGGgGGGgGGGgGGGO", "OGgGGGGGGGGGGGgGO",
                 ".OGGGgGGGGGgGGGO.", "..OOGGGGGGGGGOO..", "....OLLLLLLLO....", "...OLWOLLLWOLO...", "...OLWWLLLWWLO...", "...OLLLOOOLLLO...",
                 "...OLLLLLLLLLO...", "....OlLLLLLlO....", "....OlLLLLLlO....", ".....OOOOOOO....."],
        "act": ["....OOO...OOO....", "..OOGGGOOOGGGOO..", ".OGGgGGGGGGGgGGO.", "OGgGGGgGGGgGGGgGO", "OGGGgGGGgGGGgGGGO", "OGgGGGGGGGGGGGgGO",
                ".OGGGgGGGGGgGGGO.", "..OOGGGGGGGGGOO..", "....OLLLLLLLO....", "...OLOOLLLOOLO...", "...OLWOLLLWOLO...", "...OLLOrrrOLLO...",
                "...OLLOOOOOLLO...", "....OlLLLLLlO....", "....OlLLLLLlO....", ".....OOOOOOO....."],
    },
    "carrot": {
        "pal": {"C": "#ff8a2a", "c": "#d86a1a", "G": "#45b54e"},
        "idle": ["...OO...OO...", "..OGGO.OGGO..", "...OGGOGGO...", "....OGGGO....", "...OOOOOOO...", "..OCCCCCCCO..", "..OCWOCCWOCO.",
                 "..OCWWCCWWCO.", "..OcCCCCCCCO.", "..OCCCOOOCCO.", "...OCcCCCCO..", "...OCCCCcCO..", "...OCCcCCCO..", "....OCCCCO...",
                 "....OCcCCO...", ".....OCCO....", ".....OCcO....", "......OO....."],
        "act": ["...OO...OO...", "..OGGO.OGGO..", "...OGGOGGO...", "....OGGGO....", "...OOOOOOO...", "..OCCCCCCCO..", "..OCOOCCWOCO.",
                "..OCCCCCWWCO.", "..OcCCCCCCCO.", "..OCCCOOOCCO.", "...OCcCCCCO..", "...OCCCCcCO..", "...OCCcCCCO..", "....OCCCCO...",
                "....OCcCCO...", ".....OCCO....", ".....OCcO....", "......OO....."],
    },
    "cone": {
        "pal": {"P": "#ffa6c4", "p": "#e07a9c", "h": "#ffd0e0", "C": "#e9b46a", "c": "#c48a44"},
        "idle": [".....OOOOO.....", "...OOPPPPPOO...", "..OPPhPPPPYPO..", ".OPPhPPRPPPPPO.", ".OPPWOPPPWOPPO.", "OPPPWWPPPWWPPPO", "OPPYPPPOOPPPUPO",
                 "OpPPPPPPPPPPPpO", ".OpppPPPPPpppO.", ".OOCCCCCCCCCOO.", "..OCcCCcCCcCO..", "..OCCcCCcCCcO..", "...OCCcCCcCO...", "...OcCCcCCcO...",
                 "....OCcCCcO....", "....OCCcCCO....", ".....OcCCO.....", ".....OCcCO.....", "......OCO......", ".......O......."],
        "act": [".....OOOOO.....", "...OOPPPPPOO...", "..OPPhPPPPYPO..", ".OPPhPPRPPPPPO.", ".OPPOOPPPOOPPO.", "OPPPWOPPPWOPPPO", "OPPYPPOrrOPPUPO",
                "OpPPPPOOOOPPPpO", ".OpppPPPPPpppO.", ".OOCCCCCCCCCOO.", "..OCcCCcCCcCO..", "..OCCcCCcCCcO..", "...OCCcCCcCO...", "...OcCCcCCcO...",
                "....OCcCCcO....", "....OCCcCCO....", ".....OcCCO.....", ".....OCcCO.....", "......OCO......", ".......O......."],
    },
    "pea": {
        "pal": {"L": "#8fe06a", "h": "#c8f0a8", "G": "#6cc456", "g": "#4a9a3a"},
        "idle": ["....OOO..OOO..OOO.....", "...OLLLOOLLLOOLLLO....", "..OLLhLLLLhLLLLhLLO...", ".OGGGGGGGGGGGGGGGGGGO.", "OGGGWOGGGGGGGWOGGGGGOO",
                 "OGGGWWGGGGGGGWWGGGGGGO", "OgGGGGGGOOOGGGGGGGGGgO", ".OgGGGGGGGGGGGGGGGGgO.", "..OggggggggggggggggO..", "...OOOOOOOOOOOOOOOO..."],
    },
    "peaMini": {
        "pal": {"L": "#8fe06a", "h": "#c8f0a8", "l": "#5cb040"},
        "idle": ["..OOOO..", ".OLLhLO.", "OLLhLLLO", "OLOLLOLO", "OLOLLOLO", "OLLLLLlO", ".OlllllO", "..OOOOO."],
    },
    "jalapeno": {
        "pal": {"G": "#3fae4a", "g": "#2a7d35"},
        "idle": [".....R.......", "....RYR..R...", "...RYYYRRYR..", "...RYOgOYR...", "....OOgOO....", "...OGGGGGO...", "..OGGGGGGGO..",
                 "..OGOOGOOGO..", "..OGWOGWOGO..", "..OGGGGGGGO..", "..OGGOOOGGO..", "..OGGGGGGgO..", "...OGGGGGgO..", "...OGGGGgO...",
                 "....OGGGgO...", "....OGGgO....", ".....OGgO....", "......OGO....", "......OO....."],
        "idle2": ["......R......", "...R.RYR.....", "...RRYYYR....", "...RYOgOYR...", "....OOgOO....", "...OGGGGGO...", "..OGGGGGGGO..",
                  "..OGOOGOOGO..", "..OGWOGWOGO..", "..OGGGGGGGO..", "..OGGOOOGGO..", "..OGGGGGGgO..", "...OGGGGGgO..", "...OGGGGgO...",
                  "....OGGGgO...", "....OGGgO....", ".....OGgO....", "......OGO....", "......OO....."],
    },
    "burger": {
        "pal": {"B": "#d39a5a", "b": "#b07838", "W": "#fff4d0", "G": "#7cc96b", "g": "#4fa34a", "P": "#7a3e22", "p": "#5a2a14"},
        "idle": [".....OOOOOOOOOOO.....", "...OOBBWBBBBBWBBOO...", "..OBBBBBBBWBBBBBBBO..", ".OBBBWOBBBBBWOBBBBO..", ".OBBBWWBBBBBWWBBBBBO.",
                 "OBBBBBBBBOOOBBBBBBBBO", "OGGGGGGGGGGGGGGGGGGGO", "OGgGgYYYYYYYYYYYgGgGO", "OPPPPPYPPPPPPPYPPPPPO", "OPpPPpPPPpPPPPpPPpPPO",
                 "OPPPPPPPPPPPPPPPPPPPO", "OBBBBBBBBBBBBBBBBBBBO", ".ObBBBBBBBBBBBBBBBbO.", "..OOOOOOOOOOOOOOOOO.."],
        "act": [".....OOOOOOOOOOO.....", "...OOBBWBBBBBWBBOO...", "..OBBBBBBBWBBBBBBBO..", ".OBBOOOBBBBBOOOBBBO..", ".OBBBWOBBBBBWOBBBBBO.",
                "OBBBBBBOrrrOBBBBBBBBO", "OGGGGGGGGGGGGGGGGGGGO", "OGgGgYYYYYYYYYYYgGgGO", "OPPPPPYPPPPPPPYPPPPPO", "OPpPPpPPPpPPPPpPPpPPO",
                "OPPPPPPPPPPPPPPPPPPPO", "OBBBBBBBBBBBBBBBBBBBO", ".ObBBBBBBBBBBBBBBBbO.", "..OOOOOOOOOOOOOOOOO.."],
    },
    "mouse": {
        "pal": {"G": "#a39aa6", "g": "#7e7684", "P": "#ffb3c7", "p": "#e88aa6", "n": "#ff7aa0"},
        "idle": ["..........OO.OO.", ".........OPPOPPO", "P........OPpOPpO", "P...OOOOOOGGGGO.", ".P.OGGGGGGGGWOGO", "..POGGGGGGGGGGnO",
                 "..OGgGGGGGGGGGO.", "...OgGGGGGGGGO..", "....OggggggggO..", ".....OO....OO..."],
        "act": ["..........OO.OO.", ".........OPPOPPO", "P........OPpOPpO", "P...OOOOOOGGGGO.", ".P.OGGGGGGGGOOGO", "..POGGGGGGGGWOnO",
                "..OGgGGGGGGGGrO.", "...OgGGGGGGGGO..", "....OggggggggO..", "....OO......OO.."],
    },
    "bubbly": {
        "pal": {"G": "#2f6b3a", "g": "#1f4a28", "h": "#5a9a64", "Y": "#ffcf5a", "y": "#c8961e", "K": "#d8a868", "W": "#fff3d0"},
        "idle": ["....OOO....", "....OKO....", "....OKO....", "...OYYYO...", "...OYyYO...", "...OGGGO...", "...OGhGO...", "..OGGGhGO..",
                 ".OGGGGGhGO.", "OGGGGGGGhGO", "OGWWWWWWWGO", "OGWOWWWOWGO", "OGWOWWWOWGO", "OGWWWOWWWGO", "OGWWWWWWWGO", "OGGGGGGGhGO",
                 "OGGGGGGGhGO", "OgGGGGGGGgO", ".OgggggggO.", "..OOOOOOO.."],
        "act": ["....OOO....", "....OKO....", "....OKO....", "...OYYYO...", "...OYyYO...", "...OGGGO...", "...OGhGO...", "..OGGGhGO..",
                ".OGGGGGhGO.", "OGGGGGGGhGO", "OGWWWWWWWGO", "OGWWWWWWWGO", "OGOOWWWOOGO", "OGWWOOOWWGO", "OGWWOrOWWGO", "OGGGGGGGhGO",
                "OGGGGGGGhGO", "OgGGGGGGGgO", ".OgggggggO.", "..OOOOOOO.."],
    },
    "mimic": {
        "pal": {"H": "#a86d36", "h": "#7a4a20", "W": "#fff8e8", "r": "#5a1a22", "R": "#e85a6a"},
        "idle": ["..OOOOOOOOOOOOOOOO..", ".OHhHhHhHhHhHhHhHHO.", ".OHHOOHHHHHHHHOOHHO.", ".OHHWOHHHHHHHHWOHHO.", "OOOOOOOOOOOOOOOOOOOO",
                 "OWOWOWOWOWOWOWOWOWOO", "OrrrrrrRRRRRRrrrrrrO", "OWOWOWOWOWOWOWOWOWOO", "OOOOOOOOOOOOOOOOOOOO", "OHhHHhHHhHHhHHhHHhHO",
                 "OHHhHHhHHhHHhHHhHHHO", "OhHHhHHhHHhHHhHHhHHO", "OHHhHHhHHhHHhHHhHHHO", ".OhhhhhhhhhhhhhhhhO.", "..OOOOOOOOOOOOOOOO.."],
        "act": ["..OOOOOOOOOOOOOOOO..", ".OHhHhHhHhHhHhHhHHO.", ".OHHOOHHHHHHHHOOHHO.", ".OHHWOHHHHHHHHWOHHO.", "OOOOOOOOOOOOOOOOOOOO",
                "OWOWOWOWOWOWOWOWOWOO", "OrrrrrrrrrrrrrrrrrrO", "OrrrrrrRRRRRRrrrrrrO", "OrrrrrRRRRRRRRrrrrrO", "OWOWOWOWOWOWOWOWOWOO",
                "OOOOOOOOOOOOOOOOOOOO", "OHhHHhHHhHHhHHhHHhHO", "OHHhHHhHHhHHhHHhHHHO", "OhHHhHHhHHhHHhHHhHHO", ".OhhhhhhhhhhhhhhhhO.", "..OOOOOOOOOOOOOOOO.."],
    },
    # ---- the Sushi Bar
    "maki": {
        "pal": {"n": "#22302a", "h": "#3d5a48", "W": "#f8f4ea", "w": "#d8d0c0", "R": "#ff8a6a", "G": "#6cc456"},
        "idle": ["....OOOOOOOO....", "..OOnnhnnnnnOO..", ".OnnWWWWWWWWnnO.", ".OnWWWWWWWWWWnO.", "OnWWWOWWWWOWWWnO", "OhWWWOWWWWOWWWnO",
                 "OnWWWWWWWWWWWWnO", "OnWWWWRRGGWWWWnO", "OnWWWWRRGGWWWWhO", "OnWWWWRRRRWWWWnO", ".OnwWWWWWWWWwnO.", ".OnnwwWWWWwwnnO.",
                 "..OOnnnnnnhnOO..", "....OOOOOOOO...."],
        "idle2": ["....OOOOOOOO....", "..OOnnnnnhnnOO..", ".OnnWWWWWWWWnnO.", ".OhWWWWWWWWWWnO.", "OnWWWOWWWWOWWWnO", "OnWWWOWWWWOWWWnO",
                  "OnWWWWWWWWWWWWhO", "OnWWWWGGRRWWWWnO", "OnWWWWGGRRWWWWnO", "OhWWWWRRRRWWWWnO", ".OnwWWWWWWWWwnO.", ".OnnwwWWWWwwnnO.",
                  "..OOnhnnnnnnOO..", "....OOOOOOOO...."],
    },
    "shrimp": {
        "pal": {"B": "#f2b45a", "b": "#d08a30", "h": "#ffe0a0", "T": "#ff6a4a", "t": "#c8402a"},
        "idle": ["OO..................", "OTO.................", "OTtO..OOOOOOOOO.....", ".OTtOOhBBhBBhBBOO...", "..OTOBBbBBbBBbBBBO..",
                 "..OOBbBBbBBbBBBWOBO.", "...OBBBbBBbBBBBWWBO.", "....OBbBBbBBbBBBBBO.", ".....OObBBbBBbBBOO..", ".......OOOOOOOOO...."],
        "act": [".....OOOOOOO....", "...OOhBBhBBhOO..", "..OhBbBBbBBbBBO.", ".OBbBBOOOOBBWOBO", ".OBBbO....OBWWBO", "OTtBBO....ObBBBO",
                "OTTtO.....OBbBBO", ".OTO.....ObBbBO.", "..O....OOBbBBO..", ".......OOOOOO..."],
    },
    "octopus": {
        "pal": {"P": "#e0607a", "p": "#b8405a", "h": "#ff9aac", "S": "#ffd0d8"},
        "idle": [".....OOOOOO.....", "...OOPPhhPPOO...", "..OPPhhPPPPPPO..", ".OPPhPPPPPPPPPO.", ".OPPPWOPPPWOPPO.", "OPPPPWWPPPWWPPPO",
                 "OPPPPPPPPPPPPPPO", "OpPPPPPOOPPPPPpO", ".OpPPPPPPPPPPpO.", "..OPPpPPPPpPPO..", ".OPOPOPPPPOPOPO.", "OPO.OPO..OPO.OPO",
                 "OSO.OSO..OSO.OSO", ".O...O....O...O."],
        "act": [".....OOOOOO.....", "...OOPPhhPPOO...", "..OPPhhPPPPPPO..", ".OPPhPPPPPPPPPO.", ".OPPOOPPPPOOPPO.", "OPPPPWOPPPWOPPPO",
                "OhhPPPPPPPPPPhhO", "OhPPPPPOOOOPPPPO", ".OpPPPPO..OPPPOO", "..OPPpPPOOPPPO..", "..OPOPPPPPPOPO..", ".OPO.OPPPPO.OPO.",
                ".OSO.OSOOSO.OSO.", "..O...O..O...O.."],
    },
    "puffer": {
        "pal": {"Y": "#f2d070", "y": "#c8a040", "h": "#fff0b0", "B": "#8ab8e0", "S": "#8a6a30"},
        "idle": ["......OOOO......", "....OOYYYYOO....", "...OYYhhYYYYO...", "..OYYhYYYYWOYO..", "OOOYYYYYYYWWYO..", "OBBOYYYYYYYYYYOO",
                 "OBBOYYyYYYyYOrO.", "OOOYyYYyYYYYOO..", "..OYYYyYYyYYO...", "...OYyyyyyyO....", "....OOOOOOO....."],
        "act": [".....S...S...S......", "...S.OOOOOOOOO.S....", "....OOYYYYYYYYOO....", "S..OYYhhYYYYYYYYO..S", "..OYYhYYYSYYYYWOYO..",
                ".OYYYYYYYYYYYYWWYO..", "SOYYYSYYYYYYSYYYYYOS", ".OYYYYYYYYYYYYYYOOrO", "SOYYYYYYSYYYYYYYYYO.", ".OYYYYYYYYYYYYYYYYOS",
                "..OYYYSYYYYYSYYYYO..", "S..OYYYYYYYYYYYYO..S", "....OOYYYYYYYYOO....", "...S.OOOOOOOOO.S....", ".....S...S...S......"],
    },
    # ---- new veggies so each kitchen has its own crowd
    "garlic": {   # the pantry: spins and sprays a spiral of cloves
        "pal": {"B": "#f2ebdd", "b": "#cfc3ad", "P": "#b48ad0", "G": "#8fd06a", "g": "#4fa34a"},
        "idle": ["......OGO......", ".....OGgO......", "......OGO......", "....OOBBBOO....", "...OBBPBBBBO...", "..OBBPBBBPBBO..",
                 ".OBBPBBBBBPBBO.", ".OBBWOBBBWOBBO.", "OBBPWWBBBWWPBBO", "OBBPBBBBBBBPBBO", "OBBPBBBOBBBPbBO", ".ObBPBBBBBPbbO.",
                 ".ObbBBBBBBBbbO.", "..OObbbbbbbOO..", "...O.O.O.O.O..."],
        "act": ["......OGO......", "......OgGO.....", "......OGO......", "....OOBBBOO....", "...OBBPBBBBO...", "..OBOOBBBOOBO..",
                ".OBBPWOBBWOPBBO", ".OBBWWBBBWWBBO.", "OBBPBBBBBBBPBBO", "OBBPBBOOOBBPBBO", "OBBPBBOrOBBPbBO", ".ObBPBBOOOPbbO.",
                ".ObbBBBBBBBbbO.", "..OObbbbbbbOO..", "...O.O.O.O.O..."],
    },
    "cob": {   # the grill: heats up and machine-guns popcorn kernels
        "pal": {"Y": "#ffd23d", "y": "#e0a820", "G": "#7cc96b", "g": "#4fa34a"},
        "idle": ["....OOOOO....", "...OYyYyYO...", "..OYyYyYyYO..", "..OyYyYyYyO..", "..OYWOYWOYO..", "..OyWWyWWyO..", "..OYyYyYyYO..",
                 "..OyYyOyYyO..", "..OYyYyYyYO..", "..OyYyYyYyO..", "OGOYyYyYyYOGO", "OGgOyYyYyOgGO", ".OGgOYyYOgGO.", ".OGGgOOOgGGO.",
                 "..OGGgggGGO..", "...OOOOOOO..."],
        "act": ["..W.OOOOO.W..", ".W.OYWYyWO.W.", "..OYyYyYyYO..", "..OWYyWyYWO..", "..OYOOYOOYO..", "..OyWOyWOyO..", "..OYyYyYyYO..",
                "..OyYOOOyYO..", "..OYyOrOyYO..", "..OyYOOOyYO..", "OGOYyYyYyYOGO", "OGgOyYyYyOgGO", ".OGgOYyYOgGO.", ".OGGgOOOgGGO.",
                "..OGGgggGGO..", "...OOOOOOO..."],
    },
    "lobster": {   # the banquet: its claws are a shield in front; circle round it, or hit it while its claws are open
        "pal": {"R": "#e8452e", "r": "#a8281a"},
        "idle": ["................OOOO....", "..............OORRRRO...", ".............ORRRRROO...", "..............ORRO......", "......OOOOOOOOOROO......", "OO..OORRrRRrRRRRRO.O....", "OROORrRRrRRrRRRWORROOOOO", "ORRRrRRrRRrRRRRWWRRRRO..", "OROORrRRrRRrRRRRRRRROOOO", "OO..OORRrRRrRRRRRO.O....", "......OOOOOOOOOROO......", "..............ORRO......", ".............ORRRRROO...", "..............OORRRRO...", "................OOOO...."],
        "act": ["................OO.OO...", "..............OORO.ORO..", ".............ORRRO.RO...", "..............ORRO......", "......OOOOOOOOOROO......", "OO..OORRrRRrRRRRRO.O....", "OROORrRRrRRrRRRWORROOOOO", "ORRRrRRrRRrRRRRWWRROOO..", "OROORrRRrRRrRRRRRROrrOOO", "OO..OORRrRRrRRRRROOO....", "......OOOOOOOOOROO......", "..............ORRO......", ".............ORRRO.RO...", "..............OORO.ORO..", "................OO.OO..."],
    },
    # ---- boss helpers (they never spawn on their own)
    "scoop": {   # Sundae Supreme melts into these; they run, then crawl home to heal her
        "pal": {"P": "#ffa6c4", "p": "#e07a9c", "h": "#ffd0e0"},
        "idle": ["....OOOOOO....", "..OOhhPPPPOO..", ".OhhPPPYPPPPO.", ".OhPUPPPPPPPO.", "OPPPWOPPPWOPPO", "OPPPWWPPPWWPpO",
                 "OPPPPPPPPPPPpO", "OPPPPPOOOPPPpO", ".OPPPPPPPPPpO.", ".OpPPpPPPpPpO.", "..OOpOpppOpO..", "....O.OOO.O..."],
        "act": ["....OOOOOO....", "..OOhhPPPPOO..", ".OhhPPPYPPPPO.", ".OhPUPPPPPPPO.", "OPPPWOPPPWOPPO", "OPPPWWPPPWWPpO",
                "OPPPPPPPPPPPpO", "OPPPPPOrrOPPpO", ".OPPPPOOPPPpO.", ".OpPPpPPPpPpO.", "..OOpOpppOpO..", "....O.OOO.O..."],
    },
    "tentacle": {   # Kraken Maki's arms, rising out of the ink while he hides (rows made by a curve, see git history)
        "pal": {"M": "#e0607a", "m": "#b8405a", "h": "#ff9aac", "s": "#ffd0d8", "K": "#2a2036"},
        "idle": [".......OOO......", "......OhmmO.....", ".......OhmO.....", ".......OhmO.....", ".......OhmmO....", ".......OhMmO....", ".......OhMmO....", ".......OhMsO....", "......OhhMmmO...", "......OhhMmmO...", "......OhMMmmO...", "......OhMMsmO...", "......OhMMmmO...", ".....OhhMMmmO...", ".....OhMMMmmO...", ".....OhMMsmmO...", "....OhhMMMmmO...", "....OhMMMMmmO...", "....OhMMMMmO....", "...OhhMMMsmO....", "...OhMMMMMmO....", "...OhMMMMMmO....", "..OhhMMMMMmO....", "..OhMMMMsMmO....", "..OhMMMMMMmO....", "..OhMMMMMMmO....", ".OhhMMMMMMmmO...", ".OhhMMMMsMmmOOO.", "OKKKKKKKKKKKKKKO", ".OKKKKKKKKKKKKO.", "..OOOOOOOOOOOO.."],
        "act": [".........OO.....", "........OmmO....", ".......OhmmO....", ".......OhmO.....", "......OhMmO.....", ".....OhhmmO.....", ".....OhMmO......", "....OhhsmO......", "....OhMMmO......", "...OhhMmmO......", "...OhMMmmO......", "...OhMsmO.......", "..OhMMMmO.......", "..OhMMMmO.......", "..OhMMMmO.......", ".OhhMMsmmO......", ".OhhMMMmmO......", ".OhhMMMmmO......", ".OhhMMMMmO......", ".OhMMMMsmO......", ".OhMMMMMmmO.....", ".OhhMMMMMmO.....", ".OhhMMMMMmO.....", ".OhhMMMsMmmO....", ".OhhMMMMMMmO....", ".OhhMMMMMMmO....", ".OhhMMMMMMmmO...", ".OOhMMMMsMMmOOO.", "OKKKKKKKKKKKKKKO", ".OKKKKKKKKKKKKO.", "..OOOOOOOOOOOO.."],
    },
}

def sprite(rows, pal, name):
    w = len(rows[0])
    bad = [i for i, r in enumerate(rows) if len(r) != w]
    if bad: raise SystemExit("%s: row widths differ at %s (want %d)" % (name, bad, w))
    miss = sorted({ch for r in rows for ch in r if ch != "." and ch not in pal})
    if miss: raise SystemExit("%s: no colour for %s" % (name, miss))
    im = Image.new("RGBA", (w, len(rows)))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch != ".": im.putpixel((x, y), ImageColor.getrgb(pal[ch]) + (255,))
    return im

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    tiles = []
    for vid, v in V.items():
        pal = {**BASE, **v["pal"]}
        for fr in ("idle", "idle2", "act"):
            if fr in v:
                im = sprite(v[fr], pal, vid + " " + fr)
                im.save(os.path.join(OUT, "%s_%s.png" % (vid, fr)))
                tiles.append(im)
    if len(sys.argv) > 1:
        S = 6
        W = sum(t.width * S + 16 for t in tiles) + 16; H = max(t.height for t in tiles) * S + 32
        sheet = Image.new("RGBA", (W, H), (217, 207, 192, 255)); x = 16
        for t in tiles:
            sheet.alpha_composite(t.resize((t.width * S, t.height * S), Image.NEAREST), (x, H - 16 - t.height * S)); x += t.width * S + 16
        sheet.save(sys.argv[1])
    print("exported", len(tiles), "frames")
