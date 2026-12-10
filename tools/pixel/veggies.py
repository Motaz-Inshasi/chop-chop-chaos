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
    # ---- the new crowd (28 more veggies)
    "croissant": {   # charges like the tomato
        "pal": {"C": "#f2b14c", "h": "#ffd98a", "c": "#d08a34", "g": "#b06a22"},
        "idle": [".......OOOO.......", "....OOOhhgcOOO....", "...OhhhCCgChhcO...", "..OhgCCCCgCCCCgO..", ".OhCgCWOCgWOCCgcO.",
                "OhCCCgWWCgWWCgCCcO", "OhCCCgCCCgCCCgCCcO", "OhCCCCgCOOOCgCCCcO", "OggCCCgCccCCCCCCcO", "OcCgCCccOOcgCCCggO",
                ".OcCCgOO..OOcggcO.", "..OccO......OhcO..", "...OcO......OcO...", "....O........O...."],
        "act": [".......OOOO.......", "....OOOhhgcOOO....", "...OhhOCCgCOhcO...", "..OhgCCOCgOCCCgO..", ".OhCgCWOCgWOCCgcO.",
               "OhCCCgWWCgWWCgCCcO", "OhCCCgCCOOOCCgCCcO", "OhCCCCgOrrrOgCCCcO", "OggCCCgCOOOCCCCCcO", "OcCgCCccOOcgCCCggO",
               ".OcCCgOO..OOcggcO.", "..OccO......OhcO..", "...OcO......OcO...", "....O........O...."],
    },
    "bagel": {   # zooms like the sausage
        "pal": {"B": "#dba25e", "h": "#f2c886", "b": "#b07838", "S": "#fff1cc"},
        "idle": [".......OOOOOO.......", "....OOOhbbbbbOOO....", "..OOhhhbOOOObhhbOO..", ".OhSBBbO....OhBBSbO.",
                "OhBBBBbOOOOOOhBBBBbO", "OhBBBBBhhhhhhBBBBBbO", "OhSBBBBWOBBWOBBBBBbO", "OhBBBBBWWBBWWBBBBSbO",
                "ObBBBBBBBBBBBBBBBBbO", ".ObbSBBBBOOOBBBBbbO.", "..OObbbBBBBBBbbbOO..", "....OOObbbbbbOOO....",
                ".......OOOOOO......."],
        "act": [".......OOOOOO.......", "....OOOhbbbbbOOO....", "..OOhhhbOOOObhhbOO..", ".OhSBBbO....OhBBSbO.",
               "OhBBBBbOOOOOOhBBBBbO", "OhBBBBBhOhhOhBBBBBbO", "OhSBBBBWOBBWOBBBBBbO", "OhBBBBBWWBBWWBBBBSbO",
               "ObBBBBBBBOOOBBBBBBbO", ".ObbSBBBOrrrOBBBbbO.", "..OObbbBBOOOBbbbOO..", "....OOObbbbbbOOO....",
               ".......OOOOOO......."],
    },
    "muffin": {   # lobs like the cone
        "pal": {"M": "#e8b870", "h": "#ffd8a0", "m": "#c08a48", "P": "#4a3a98", "C": "#9fd6f4", "c": "#5a9ad0"},
        "idle": [".....OOOOOOO.....", "...OOhhPhhhmOO...", "..OhPMMMMMMPhmO..", ".OhMMMMMMMMMMMmO.", ".OhMMWOMMWOMMMmO.",
                "OhMMMWWMMWWMMPMmO", "OmPMMMMMMMMMMMMmO", ".OhPMMMOOOMMPMmO.", ".OhMMMMMMMMMMMmO.", ".OOOOOOOOOOOOOOO.",
                ".OcCcCcCcCcCcCcO.", "..OCcCcCcCcCcCO..", "..OCcCcCcCcCcCO..", "..OCcCcCcCcCcCO..", "..OCcCcCcCcCcCO..",
                "...OcCcCcCcCcO...", "....OOOOOOOOO...."],
        "act": [".....OOOOOOO.....", "...OOhhPhhhmOO...", "..OhPMMMMMMPhmO..", ".OhMMMMMMMMMMMmO.", ".OhMMOOMMOOMMMmO.",
               "OhMMMWWMMWWMMPMmO", "OmPMMMMOOOMMMMMmO", ".OhPMMOrrrOMPMmO.", ".OhMMMMOOOMMMMmO.", ".OOOOOOOOOOOOOOO.",
               ".OcCcCcCcCcCcCcO.", "..OCcCcCcCcCcCO..", "..OCcCcCcCcCcCO..", "..OCcCcCcCcCcCO..", "..OCcCcCcCcCcCO..",
               "...OcCcCcCcCcO...", "....OOOOOOOOO...."],
    },
    "donut": {   # cries a ring like the onion
        "pal": {"D": "#d9a05a", "d": "#b07838", "P": "#ff8ab8", "h": "#ffc0da", "p": "#e0609a", "G": "#6cc456"},
        "idle": [".......OOO.......", "....OOOYhpOOO....", "...OhhhPPPhhpO...", "..OhWOPPUPWOPpO..", ".OhPWWPPPPWWPPpO.",
                ".OhPPPPPpPPPPYpO.", "OhWPPPPpOpPPPPPpO", "OhPPGPpO.OhPPPPpO", "OhPDDPpOOOhPGDDpO", "OpPDDDPDDDPPDDDpO",
                ".ODDDDDDDDDDDDdO.", ".OdDDDDOOODDDDdO.", "..OdDDDDDDDDDdO..", "...OdddDDDdddO...", "....OOOdddOOO....",
                ".......OOO......."],
        "act": [".......OOO.......", "....OOOYhpOOO....", "...OhhhPPPhhpO...", "..OhOOPPUPOOPpO..", ".OhPWWPPPPWWPPpO.",
               ".OhPTPPPpPPTPYpO.", "OhWPTPPpOpPTPPPpO", "OhPTGPpO.OhPTPPpO", "OhPDDPpOOOhPGDDpO", "OpPDDDPDDDPPDDDpO",
               ".ODDDDDOOODDDDdO.", ".OdDDDOrrrODDDdO.", "..OdDDDOOODDDdO..", "...OdddDDDdddO...", "....OOOdddOOO....",
               ".......OOO......."],
    },
    "nacho": {   # fires a fan like broccoli
        "pal": {"N": "#f6b13a", "h": "#ffd27a", "n": "#d0841c", "Q": "#ffe04a", "q": "#e8b020"},
        "idle": [".........O.........", "........OqO........", "........OqO........", ".......OQQqO.......",
                "......OQQQQqO......", "......OhQNQnO......", ".....OQNNNQNqO.....", ".....OhNNNQNnO.....",
                "....OhNNNNNNNnO....", "...OhNWONNWONNnO...", "...OhNWWNNWWNNnO...", "..OhNNNNNNNNNNNnO..",
                "..OhNNNNOOONNNNnO..", ".OhNNNNNNNNNNNNNnO.", "OnnnnnnnnnnnnnnnnnO", ".OOOOOOOOOOOOOOOOO."],
        "act": [".........O.........", "........OqO........", "........OqO........", ".......OQQqO.......",
               "......OQQQQqO......", "......OhQNQnO......", ".....OQNNNQNqO.....", ".....OONNNQOnO.....",
               "....OhNONNONNnO....", "...OhNOONNOONNnO...", "...OhNWONNWONNnO...", "..OhNNNNOOONNNNnO..",
               "..OhNNNOrrrONNNnO..", ".OhNNNNNOOONNNNNnO.", "OnnnnnnnnnnnnnnnnnO", ".OOOOOOOOOOOOOOOOO."],
    },
    "bean": {   # swarm runner like the pea
        "pal": {"B": "#c08458", "h": "#e0a878", "b": "#8a5a38"},
        "idle": ["..OOOOO..", ".OhhBBBO.", "OhBBbBBBO", "OBOBBBOBO", "OBOBBBObO", "ObBOOBBbO", ".ObbBBbO.", "..OOOOO.."],
        "act": ["..OOOOO..", ".OhhBBBO.", "OhBOBOBBO", "OBOBBBOBO", "OBOBBBObO", "ObBOrOBbO", ".ObbOBbO.", "..OOOOO.."],
    },
    "grape": {   # swarm runner like the pea
        "pal": {"P": "#9a5ac8", "h": "#caa0ee", "p": "#6a3a98", "G": "#4fa34a"},
        "idle": [".....O...", "....OGO..", "...OGO...", "..OhhpO..", ".OhPPPpO.", "OhPOPPOpO", "OhPOPPOpO", "OpPPPPPpO",
                ".OpPOOpO.", "..OpppO..", "...OOO..."],
        "act": [".....O...", "....OGO..", "...OGO...", "..OhhpO..", ".OhPPPpO.", "OhPPPPPpO", "OhPOOPOOO", "OpPPPOPpO",
               ".OpPOrOO.", "..OppOO..", "...OOO..."],
    },
    "banana": {   # sniper like the carrot
        "pal": {"B": "#ffe04a", "h": "#fff4a0", "b": "#e0b020", "k": "#7a4a20"},
        "idle": [".O........", "OkOO......", "OkkkOO....", "ObBBhbO...", ".OhBBBbO..", ".ObBBBbO..", "..OhBBBbO.", "..OWOBWOO.",
                "..OWWBWWbO", "..OhBBBBbO", "..OhBOOBbO", "..OhBBBBbO", "..OhBBBbO.", "..OhBBBbO.", ".OhBBBbO..", ".OhBBBbO..",
                "OhBBbbO...", "OhbbOO....", "OkOO......", ".O........"],
        "act": [".O........", "OkOO......", "OkkkOO....", "ObBBhbO...", ".OhBBBbO..", ".ObBBBbO..", "..OhBBBbO.", "..OOOBWOO.",
               "..OhBBWWbO", "..OhBBBBbO", "..OhBOOBbO", "..OhBBBBbO", "..OhBBBbO.", "..OhBBBbO.", ".OhBBBbO..", ".OhBBBbO..",
               "OhBBbbO...", "OhbbOO....", "OkOO......", ".O........"],
    },
    "strawberry": {   # charges like the tomato
        "pal": {"S": "#ef3b4a", "h": "#ff8a90", "s": "#b8202e", "G": "#45b54e", "g": "#2c7d35"},
        "idle": ["......OO......", "..OO.OGgO.OO..", ".OGgOGGGgOGgO.", ".OGGGGGGGGGgO.", ".OhGSSGGSSGsO.", "OhSSSSSSSSSSsO",
                "OhSSWOSSWOSSsO", "OYSSWWSSWWSYsO", "OhYSSSSSSSSSYO", "OsSSSSSSSSSSsO", ".OsSSSOOSSSsO.", "..OhSSSSSSsO..",
                "..OsSSYSSSsO..", "...OsSSYSsO...", "....OsSSYO....", ".....OssO.....", "......OO......"],
        "act": ["......OO......", "..OO.OGgO.OO..", ".OGgOGGGgOGgO.", ".OGGGGGGGGGgO.", ".OhGOSGGSOGsO.", "OhSSSOSSOSSSsO",
               "OhSSWOSSWOSSsO", "OYSSWWSSWWSYsO", "OhYSSSSSSSSSYO", "OsSSSSOOSSSSsO", ".OsSSOrrOSSsO.", "..OhSSOOSSsO..",
               "..OsSSYSSSsO..", "...OsSSYSsO...", "....OsSSYO....", ".....OssO.....", "......OO......"],
    },
    "watermelon": {   # fuse bomb like the egg
        "pal": {"G": "#5cbf54", "h": "#9ae08a", "g": "#2c7a32", "d": "#24602a"},
        "idle": [".........O.........", ".........O.........", ".......OOOOO.......", ".....OOghghgOO.....",
                "...OOghGggGGhgOO...", "..OhgGGGggGGGggdO..", ".OhgGGGGggGGGGggdO.", ".OhgGGGGggGGGGggdO.",
                "OhggGGWOggGWOGGgGdO", "OhggGGWWggGWWGGggdO", "OhgGGGGGggGGGGGggdO", "OhggGGGGggGGGGGggdO",
                "OdggGGGGgOOOGGGgGdO", ".OhgGGGGggGGGGggdO.", ".OdgGGGGggGGGGggdO.", "..OdgGGGggGGGggdO..",
                "...OOgdGggGGdgOO...", ".....OOgdgdgOO.....", ".......OOOOO......."],
        "act": ["........RYR........", ".........Y.........", ".......OOOOO.......", ".....OOghghgOO.....",
               "...OOghGggGGhgOO...", "..OhgGGGggGGGggdO..", ".OhgGGGOggGOGGggdO.", ".OhgGGOGggGGOGggdO.",
               "OhggGGWOggGWOGGgGdO", "OhggGGWWggGWWGGggdO", "OhgGGGGGggGGGGGggdO", "OhggGGGGggOGGGGggdO",
               "OdggGGGGgOrOGGGgGdO", ".OhgGGGGggOGGGggdO.", ".OdgGGGGggGGGGggdO.", "..OdgGGGggGGGggdO..",
               "...OOgdGggGGdgOO...", ".....OOgdgdgOO.....", ".......OOOOO......."],
    },
    "gummy": {   # hops like the burger
        "pal": {"M": "#ff4d63", "h": "#ffa4b0", "m": "#c42a44", "n": "#ff8090"},
        "idle": ["...OO.....OO...", "..OhmOOOOOhmO..", ".OhMMhhhhhMMmO.", ".OmMMMMMMMMMmO.", "..OhMMMMMMMmO..",
                ".OhMWOMMWOMMmO.", ".OmMWWMMWWMMmO.", "..OhMMMOOMMmO..", "..OmmMMMMMmmO..", "..OOOhMMMmOOO..",
                ".OhhhMnnnMhhmO.", ".OmMMnnnnnMMmO.", "..OmMnnnnnMmO..", "...OhMnnnMmO...", "...OhMMmMMmO...",
                "..OmMMmOmMMmO..", "...OmmO.OmmO...", "....OO...OO...."],
        "act": ["...............", "...............", "...............", "..OO.......OO..", ".OhmOOOOOOOhmO.",
               "OmMMOhhhhOhMMmO", ".OhMMOMMOMMMmO.", ".OhMWOMMWOMMmO.", ".OhMWWMMWWMMmO.", ".OmMMMMOOMMMmO.",
               ".OOhMMOrrOMmOO.", "OhhMMMMOOMMMhmO", "OmmMMnnnnnMMmmO", ".OOmMnnnnnMmOO.", "...OhMnnnMmO...",
               "..OmMMmmmMMmO..", "...OmmOOOmmO...", "....OO...OO...."],
    },
    "lollipop": {   # spins a spiral like garlic
        "pal": {"P": "#ff5aa0", "L": "#ffd6ea", "K": "#f6f2ee", "k": "#c8c0c0"},
        "idle": ["....OOOOO....", "...OLLLLLO...", "..OLPPPPLLO..", ".OLPPLLPPLLO.", "OLPLLLLLLPLPO", "OPPWOPPWOPLLO",
                "OPPWWLPWWPLLO", "OPPLPLLLLPLLO", "OLPLPOOPPPLPO", ".OPPLLPPLLPO.", "..OPPLLLLPO..", "...OPPPPPO...",
                "....OKkOO....", "....OKkO.....", "....OKkO.....", "....OKkO.....", "....OKkO.....", "....OKkO.....",
                "....OkkO.....", ".....OO......"],
        "act": ["....OOOOO....", "...OLLLLLO...", "..OLPPPPLLO..", ".OLPPLLPPLLO.", "OLPLLLLLLPLPO", "OPPOWPPWOPLLO",
               "OPPWOLPOWPLLO", "OPPLPLOLLPLLO", "OLPLPOrOPPLPO", ".OPPLLOPLLPO.", "..OPPLLLLPO..", "...OPPPPPO...",
               "....OKkOO....", "....OKkO.....", "....OKkO.....", "....OKkO.....", "....OKkO.....", "....OKkO.....",
               "....OkkO.....", ".....OO......"],
    },
    "mushroom": {   # puffs spores like the puffer
        "pal": {"C": "#e8403a", "h": "#ff8a80", "c": "#b02a24", "S": "#fff6ea", "g": "#c8a878", "K": "#f6e6c4", "k": "#d8c098"},
        "idle": [".................", "........O........", ".....OOOcOOO.....", "...OOhhhSShcOO...", "..OhhSCCCCCChcO..",
                "..OhSCCCCCCCScO..", ".OhCCCSCCCCCCCcO.", ".OcCCCCCCCCCCCcO.", "..OgggggggggggO..", "...OOKKKKKKkOO...",
                "....OWOKKWOkO....", "....OWWKKWWkO....", "....OKKKKKKkO....", "....OKKOOKKkO....", "....OkKKKKKkO....",
                ".....OkkkkkO.....", "......OOOOO......"],
        "act": ["........O........", "....OOOOcOOOO....", "...OhhhhSShhcO...", "..OhCCCCCCCCCcO..", ".OhCSCCCCCCCCCcO.",
               "OhCSCCCCCCCCSCCcO", "OhCCCCSCCCCCCSCcO", "OcCCCCCCCCCCCCCcO", ".OgggggggggggggO.", "..OOOKKKKKKkOOO..",
               "....OOOKKOOkO....", "....OWOKKWOkO....", "....OKKKOKKkO....", "....OKKOrOKkO....", "....OkKKOKKkO....",
               ".....OkkkkkO.....", "......OOOOO......"],
    },
    "anchovy": {   # sniper like the carrot
        "pal": {"S": "#b0cce6", "h": "#e4eef8", "s": "#7090b8", "F": "#7a9cc8"},
        "idle": ["...OOOO...", "..OhhhsO..", "..OhSSsO..", ".OWOSWOsO.", ".OWWSWWsO.", ".OhSSSSsO.", ".OhSOOSsO.", ".OhSSSSsO.",
                ".OhSSSSsO.", ".OhSSSSsO.", ".OsSSSSsO.", "..OhSSsO..", "..OsSSsO..", "...OFFO...", "..OFFFFO..", ".OFFOOFFO.",
                "OFFFOOFFFO", ".OOO..OOO."],
        "act": ["...OOOO...", "..OhhhsO..", "..OhSSsO..", ".OOOSWOsO.", ".OhSSWWsO.", ".OhSSSSsO.", ".OhSOOSsO.", ".OhSSSSsO.",
               ".OhSSSSsO.", ".OhSSSSsO.", ".OsSSSSsO.", "..OhSSsO..", "..OsSSsO..", "...OFFO...", "..OFFFFO..", ".OFFOOFFO.",
               "OFFFOOFFFO", ".OOO..OOO."],
    },
    "lentil": {   # swarm runner like the pea
        "pal": {"L": "#f39a3e", "h": "#ffc27a", "l": "#c86a1e"},
        "idle": ["..OOOO..", ".OhhLLO.", "OhLLLLLO", "OLOLLOLO", "OLOLLOlO", "OLLOOLlO", ".OllllO.", "..OOOO.."],
        "act": ["..OOOO..", ".OhhLLO.", "OhLOOLLO", "OLOLLOLO", "OLOLLOlO", "OLLrrLlO", ".OlOOlO.", "..OOOO.."],
    },
    "naan": {   # zooms like the sausage
        "pal": {"N": "#f6e0ae", "h": "#fff4d6", "n": "#d6b676", "k": "#9a6230", "K": "#c08a50"},
        "idle": [".....OOOOOOOO........", "...OOhhhkKhhnOOO.....", "..OhhNNNNNNNNhhkOO...", ".OhNNNNNWONNWONNhnOO.",
                "OhNkKNNNWWNNWWNNNNhnO", "OhNNkNNNNNNNNNNNKkNnO", "OnkNNNNNNNOOONNNNNnnO", ".OnNNkNNNNNNNNNNnnOO.",
                "..OnnNNNNNNNNnkKOO...", "...OOnnnnnnnnOOO.....", ".....OOOOOOOO........"],
        "act": [".....OOOOOOOO........", "...OOhhhOKhhnOOO.....", "..OhhNNNNONNOhhkOO...", ".OhNNNNNWONNWONNhnOO.",
               "OhNkKNNNWWNNWWNNNNhnO", "OhNNkNNNNNOOONNNKkNnO", "OnkNNNNNNOrrrONNNNnnO", ".OnNNkNNNNOOONNNnnOO.",
               "..OnnNNNNNNNNnkKOO...", "...OOnnnnnnnnOOO.....", ".....OOOOOOOO........"],
    },
    "samosa": {   # fuse bomb like the egg
        "pal": {"S": "#eab04a", "h": "#ffd58a", "s": "#c07a28", "k": "#a86420"},
        "idle": ["........O........", "........O........", "........O........", ".......OsO.......", "......OhSsO......",
                "......OhSsO......", ".....OhkSSsO.....", "....OhSSSSSsO....", "....OWOSSWOsO....", "...OhWWSSWWSsO...",
                "..OhSSSSSSSSksO..", "..OhkSSOOOSSSsO..", ".OhSSSSSSSSSSSsO.", "OkskskskskskskskO", ".OOOOOOOOOOOOOOO."],
        "act": [".......RYR.......", "........Y........", "........O........", ".......OsO.......", "......OhSsO......",
               "......OhSsO......", ".....OOkSOsO.....", "....OOSSSSOsO....", "....OWOSSWOsO....", "...OhWWSSWWSsO...",
               "..OhSSSSOSSSksO..", "..OhkSSOrOSSSsO..", ".OhSSSSSOSSSSSsO.", "OkskskskskskskskO", ".OOOOOOOOOOOOOOO."],
    },
    "pakora": {   # fires a fan like broccoli
        "pal": {"P": "#e8962e", "h": "#ffc068", "p": "#b0601a", "G": "#5a9a2a"},
        "idle": [".......OOO.......", "......OhhpOOO....", "...OOOhPPPhhpO...", "..OhhhPPPPPPGpO..", ".OhGPPPPPPPPPPpO.",
                "OpPPPPWOPPWOPPpO.", ".OhPPPWWPPWWPPpO.", ".OhPPPPPPPPPPPPpO", "OhPPPPPPOOOPPPPpO", "OhPGPPPPPPPPPGPpO",
                "OpPPPpPPPPPppppO.", ".OpppOGppppOOOO..", "..OOO.OOOOO......"],
        "act": [".......OOO.......", "......OhhpOOO....", "...OOOhPPPhhpO...", "..OhhhOPPPPOGpO..", ".OhGPPPOPPOPPPpO.",
               "OpPPPPOOPPOOPPpO.", ".OhPPPWOPPWOPPpO.", ".OhPPPPPOOOPPPPpO", "OhPPPPPOrrrOPPPpO", "OhPGPPPPOOOPPGPpO",
               "OpPPPpPPPPPppppO.", ".OpppOGppppOOOO..", "..OOO.OOOOO......"],
    },
    "tofu": {   # charges like the tomato, sturdy
        "pal": {"B": "#f6f1e4", "h": "#fffdf6", "b": "#d6cfbe", "c": "#e2dac8"},
        "idle": ["....OOOOOOOOOO.", "...OhhhhhhhhhbO", "..OhhhhhhhhhbbO", ".OhhhhhhhhhbbbO", "OBBBBBBBBBBbbbO",
                "OBBBBBBBBBBbbbO", "OBBBBBBBBBBbbbO", "OBBOBBBOBBBbbbO", "OBBOBBBOBBBbbbO", "OBBBBBBBBBBbbbO",
                "OBBBBOOBBBBbbbO", "OBBBBBBBBBBbbO.", "OBBBBBBBBBBbO..", "OccccccccccO...", ".OOOOOOOOOO...."],
        "act": ["....OOOOOOOOOO.", "...OhhhhhhhhhbO", "..OhhhhhhhhhbbO", ".OhhhhhhhhhbbbO", "OBOBBBBBOBBbbbO",
               "OBBOBBBOBBBbbbO", "OBBBBBBBBBBbbbO", "OBBOBBBOBBBbbbO", "OBBOBBBOBBBbbbO", "OBBBBOOBBBBbbbO",
               "OBBBOWWOBBBbbbO", "OBBBBOOBBBBbbO.", "OBBBBBBBBBBbO..", "OccccccccccO...", ".OOOOOOOOOO...."],
    },
    "fishcake": {   # spins a spiral like garlic
        "pal": {"B": "#fbf5ea", "b": "#d8ccb8", "P": "#ff7aa8"},
        "idle": ["....O.OOO.O....", "...ObOBBbObO...", "...OBBBBBBbO...", ".OOBOBBBBOBbOO.", "ObBBOBBBBOBBBbO",
                ".OBBBBBBBBBBbO.", "OBBBBBOOBBBBBbO", "OBBBBPPPPBBBBbO", "ObBBPBBBBPBBBbO", ".OBBPBPPBBPBbO.",
                "ObbBPBBPBBPBbbO", ".OObBPBBBPBbOO.", "...OBbPPPbbO...", "...ObObbbObO...", "....O.OOO.O...."],
        "act": ["....O.OOO.O....", "...OOOBBbObO...", "...OBBBBBBbO...", ".OOBOBBBBOBbOO.", "ObBBOBBBBOBBBbO",
               ".OBBBBOOBBBBbO.", "OBBBBOrrOBBBBbO", "OBBBBPOOPBBBBbO", "ObBBPBBBBPBBBbO", ".OBBPBPPBBPBbO.",
               "ObbBPBBPBBPBbbO", ".OObBPBBBPBbOO.", "...OBbPPPbbO...", "...ObObbbObO...", "....O.OOO.O...."],
    },
    "dumpling": {   # fuse bomb like the egg
        "pal": {"B": "#f8f2e4", "h": "#fffcf4", "b": "#d6c8b0"},
        "idle": [".......O.........", ".......O.........", ".......OO........", "......OhbOO......", ".....OhbbhbO.....",
                "....OhbbBbBbO....", "...OhbBbBBbBbO...", "..OhbBBBBBBbBbO..", ".OhBBBBBBBBBBBbO.", "OhBBBOBBBBOBBBBbO",
                "OhBBBOBBBBOBBBBbO", "OhBBBBBOOBBBBBBbO", "ObbBBBBBBBBBBBbbO", ".OObbbbbbbbbbbOO.", "...OOOOOOOOOOO..."],
        "act": ["......RYR........", ".......Y.........", ".......OO........", "......OhbOO......", ".....OhbbhbO.....",
               "....OhbbBbBbO....", "...OhOBbBBOBbO...", "..OhOBBBBBBOBbO..", ".OhBBBBBBBBBBBbO.", "OhBBBOBBBBOBBBBbO",
               "OhBBBOBBOBOBBBBbO", "OhBBBBBOrOBBBBBbO", "ObbBBBBBOBBBBBbbO", ".OObbbbbbbbbbbOO.", "...OOOOOOOOOOO..."],
    },
    "bao": {   # hops like the burger
        "pal": {"B": "#fbf6ec", "h": "#ffffff", "b": "#d8ccb8"},
        "idle": [".....OOOOOOO.....", "...OOBBBBBBbOO...", "..OBBBBRRBBBBbO..", ".OBBBBBBBBBBBBbO.", "OBBBBOBBBBOBBBBbO",
                "OBBBBOBBBBOBBBBbO", "OBBBBBBBBBBBBBBbO", "ObBBBBBOOBBBBBBbO", ".ObBBBBBBBBBBBbO.", "..ObbbbbbbbbbbO..",
                "...OOOOOOOOOOO..."],
        "act": [".....OOOOOOO.....", "...OOBBBBBBOOO...", "..OBBOBRRBOBBbO..", ".OBBBBBBBBBBBBbO.", "OBBBBOBBBBOBBBBbO",
               "OBBBBOBBBBOBBBBbO", "OBBBBBBOOBBBBBBbO", "ObBBBBOrrOBBBBBbO", ".ObBBBBOOBBBBBbO.", "..ObbbbbbbbbbbO..",
               "...OOOOOOOOOOO..."],
    },
    "springroll": {   # charges like the tomato
        "pal": {"S": "#eeb24e", "h": "#ffd88a", "s": "#c07a28", "f": "#d89a3c", "k": "#a8601c"},
        "idle": [".............OOO...", "............OkkkO..", "...........OkkkkkO.", "..........OhkkkkkkO",
                ".........OhSSkkkkkO", "........OhfSSSkkkkO", ".......OhSSfSSSkkO.", "......OWOSSWOSSsO..",
                ".....OhWWSSWWfsO...", "....OhSSSfSSSsO....", "...OhfSSSSfSsO.....", "..OhSSfSOOOfO......",
                ".OkkSSSfSSsO.......", "OkkkkSSSfsO........", "OkkkkkSSsO.........", "OkkkkkksO..........",
                ".OkkkkkO...........", "..OkkkO............", "...OOO............."],
        "act": [".............OOO...", "............OkkkO..", "...........OkkkkkO.", "..........OhkkkkkkO",
               ".........OhSSkkkkkO", "........OhfSOSkkkkO", ".......OOSSOSSSkkO.", "......OWOSSWOSSsO..",
               ".....OhWWSSWWfsO...", "....OhSSSfSSSsO....", "...OhfSSOOOSsO.....", "..OhSSfOrrrOO......",
               ".OkkSSSfOOOO.......", "OkkkkSSSfsO........", "OkkkkkSSsO.........", "OkkkkkksO..........",
               ".OkkkkkO...........", "..OkkkO............", "...OOO............."],
    },
    "fortune": {   # cries a ring like the onion
        "pal": {"F": "#f2c262", "h": "#ffe2a0", "f": "#c88e2e", "P": "#fffaf0"},
        "idle": [".....OOOOOOO........", "...OOhhhhhhfOO......", "..OhhWOFFWOFhfO.....", ".OhFFWWFFWWFFFfO....",
                "OhFFFFFFFFFFFFFfO...", "OhFFFFFOOOFFFFFfOOO.", "OhFFFFFFfFFFPPPRPRPO", "OfFFFFffOffFPPPPRPPO",
                ".OfFFfOO.OOfFFfOOOO.", "..OffO.....OffO.....", "...OO.......OO......"],
        "act": [".....OOOOOOO........", "...OOhhhhhhfOO......", "..OhhOOFFOOFhfO.....", ".OhFFWWFFWWFFFfO....",
               "OhFFFTFOOOTFFFFfO...", "OhFFFTOrrrOFFFFfOOO.", "OhFFTFFOOOFTPPPRPRPO", "OfFFFFffOffFPPPPRPPO",
               ".OfFFfOO.OOfFFfOOOO.", "..OffO.....OffO.....", "...OO.......OO......"],
    },
    "cupcake": {   # lobs like the cone
        "pal": {"P": "#ffa6c4", "h": "#ffd0e0", "p": "#e07a9c", "Q": "#e8203a", "C": "#ffe08a", "c": "#f0a840"},
        "idle": [".......O........", "......OWO.......", "......OQQO......", ".....OOQQOO.....", "....OhhPPhpO....",
                "...OhPPPPPPpO...", "..OpPPPPPPPPpO..", ".OhPppppppppPpO.", "OhPPWOPPPWOPPPpO", "OhPPWWPPPWWPPPpO",
                "OpPPPPPPPPPPPPpO", ".OppPPPOOPPPppO.", "..OOppppppppOO..", ".OOOOOOOOOOOOOO.", ".OcCcCcCcCcCcCO.",
                ".OcCcCcCcCcCcCO.", "..OCcCcCcCcCcO..", "..OCcCcCcCcCcO..", "...OOOOOOOOOO..."],
        "act": [".......O........", "......OWO.......", "......OQQO......", ".....OOQQOO.....", "....OhhPPhpO....",
               "...OhPPPPPPpO...", "..OpPPPPPPPPpO..", ".OhPppppppppPpO.", "OhPPOOPPPOOPPPpO", "OhPPWWPPPWWPPPpO",
               "OpPPPPPOOPPPPPpO", ".OppPPOrrOPPppO.", "..OOpppOOpppOO..", ".OOOOOOOOOOOOOO.", ".OcCcCcCcCcCcCO.",
               ".OcCcCcCcCcCcCO.", "..OCcCcCcCcCcO..", "..OCcCcCcCcCcO..", "...OOOOOOOOOO..."],
    },
    "macaron": {   # cries a ring like the onion
        "pal": {"G": "#a8e2b4", "h": "#d4f4dc", "g": "#78b888", "f": "#8acb98", "C": "#fff6e6"},
        "idle": ["......OOOOO......", "...OOOhhhhgOOO...", "..OhhhGGGGGhhgO..", ".OhGGWOGGWOGGGgO.", "OhGGGWWGGWWGGGGgO",
                "OgGGGGGGGGGGGGGgO", ".OfffffffffffffO.", ".OCCCCCOOOCCCCCO.", ".OfffffffffffffO.", "OgGGGGGGGGGGGGGgO",
                ".OggGGGGGGGGGggO.", "..OOgggggggggOO..", "....OOOOOOOOO...."],
        "act": ["......OOOOO......", "...OOOhhhhgOOO...", "..OhhhGGGGGhhgO..", ".OhGGOOGGOOGGGgO.", "OhGGGWWGGWWGGGGgO",
               "OgGGGTGGGGTGGGGgO", ".OfffTfOOOTffffO.", ".OCCTCOrrrOTCCCO.", ".OfffffOOOfffffO.", "OgGGGGGGGGGGGGGgO",
               ".OggGGGGGGGGGggO.", "..OOgggggggggOO..", "....OOOOOOOOO...."],
    },
    "jelly": {   # bounces like the bubbly soda
        "pal": {"J": "#5ed65e", "h": "#b8f8b0", "j": "#2fa040"},
        "idle": [".......OOOO......", ".....OOhhhjOO....", "....OhhJJJJhjO...", "...OWJjJJJJjJjO..", "...OWJjJJJJjJjO..",
                "...OhJWOJJWOJjO..", "...OhJWWJJWWJjO..", "..OhJJjJJJJjJJjO.", "..OhJJjJOOJjJJjO.", "..OhJJjJJJJjJJjO.",
                "..OhJJjJJJJjJJjO.", "..OhJJjJJJJjJJjO.", ".OhJJJjJJJJjJJJjO", ".OjjjjjjjjjjjjjjO", "..OOOOOOOOOOOOOO."],
        "act": ["........OOOO.....", "......OOhhhjOO...", ".....OhhJJJJhjO..", "....OWJOJJOJjJjO.", "....OWOjJJJOjJjO.",
               "...OhJWOJJWOJjO..", "...OhJWWJJWWJjO..", "..OhJJjJOOJjJJjO.", "..OhJJjOWWOjJJjO.", "..OhJJjJOOJjJJjO.",
               ".OhJJjJJJJjJJjO..", ".OhJJjJJJJjJJjO..", "OhJJJjJJJJjJJJjO.", "OjjjjjjjjjjjjjjO.", ".OOOOOOOOOOOOOO.."],
    },
    "cauli": {   # fires a fan like broccoli
        "pal": {"B": "#f6f0dc", "h": "#fffcf0", "b": "#d4c8a8", "G": "#6cc456", "g": "#3f8a3a"},
        "idle": ["........OOO........", ".......OhhbO.......", ".....OOhBBBbOO.....", "...OOhhBBBBBhbOO...",
                "..OhhBBBBBBBBBhbO..", "..OhBBBBBBBBBBBbO..", "..OhBBOBBBBOBBBbO..", "..ObBBOBBBBOBBBbO..",
                "..ObbBBBBBBBBBbbO..", "...OhBBBOOBBBBbO...", ".OOObBBBBBBBBBbOOO.", "OggggGGGGGGGGGggggO",
                ".OOOOgGGGGGGGgOOOO.", ".....OggGGGggO.....", "......OOgGgOO......", "........OgO........",
                ".........O........."],
        "act": ["........OOO........", ".......OhhbO.......", ".....OOhBBBbOO.....", "...OOOhBBBBBObOO...",
               "..OhhBOBBBBOBBhbO..", "..OhBBBBBBBBBBBbO..", "..OhBBBBBBBBBBBbO..", "..ObBBOOBBBOOBBbO..",
               "..ObbBBBOOBBBBbbO..", "...OhBBOrrOBBBbO...", ".OOObBBBOOBBBBbOOO.", "OggggGGGGGGGGGggggO",
               ".OOOOgGGGGGGGgOOOO.", ".....OggGGGggO.....", "......OOgGgOO......", "........OgO........",
               ".........O........."],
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
