"""Esporta la Regione I (Brumafonda) in IlCartografo/Resources/Regions/region1.json.

La mappa viene generata con lo stesso algoritmo usato nella v0.1/0.2 (worldgen_region1.py);
i luoghi (falò, NPC, scrigni...) vengono letti da questo file.
Uso:  python3 tools/gen_region1.py
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(__file__))
import worldgen_region1 as w

TILES = ["grass","flowers","tallGrass","tree","path","water","shallow","sand","swamp","deadTree","rock",
         "cliff","ropeAnchor","caveFloor","caveWall","caveEntrance","ruinsFloor","ruinsWall","stoneFloor",
         "houseWall","roof","door","fence","bridge","mistWall","bossGate",
         "snow","snowTree","basalt","lava","chasm","grapplePost","mineFloor","mineWall","rail","ropeBridge","mineGate"]
CHARS = ".,\"T=~-:%Yo#H_XA+W*hRDfbMG" + "sPkLVImQrBg"
LEGEND = {c: t for c, t in zip(CHARS, TILES)}
TO_CHAR = {t: c for c, t in LEGEND.items()}

def hexs(v): return "%06x" % v

# segreto col rampino sull'Altopiano di Sel (dolina con scrigno)
import math as _m
for y in range(94, 106):
    for x in range(110, 123):
        d = _m.hypot(x - 116, y - 100)
        if 2.2 <= d < 3.6: w.set_(x, y, "chasm")
        elif d < 2.2: w.set_(x, y, "grass")
w.set_(115, 99, "grapplePost"); w.set_(117, 95, "grapplePost")
for x in range(116, 122):
    if w.get(x, 95) not in ("chasm", "grapplePost"): w.set_(x, 95, "path")
    if w.get(x, 96) in ("rock", "deadTree", "tallGrass"): w.set_(x, 96, "grass")

region = {
    "format": 1,
    "id": "region1",
    "name": {"it": "Brumafonda", "en": "Mistvale"},
    "width": w.MW, "height": w.MH,
    "legend": LEGEND,
    "rows": ["".join(TO_CHAR[w.get(x, y)] for x in range(w.MW)) for y in range(w.MH - 1, -1, -1)],
    "spawn": [30, 14],
    "points": {"cat": [83, 31], "gate": [98, 89], "bossCenter": [98, 98],
               "exit": [98, 110], "ropeBase": [88, w.cliffY(88) - 1], "caveEntrance": [20, 82],
               "caveInside": [20, 84]},
    "boss": {"kind": "warden", "center": [98, 98], "flag": "boss_defeated"},
    "gateItem": "item_seal", "gateFlag": "gate_open",
    "exits": [{"x": 98, "y": 110, "to": "region2", "tx": 64, "ty": 3, "requires": "boss_defeated"}],
    "notes": [{"id": "item_page1", "x": 10, "y": 92}],
    "levers": [], "carts": [], "snowPiles": [],
    "gateTiles": [[98, 89], [98, 90]],
    "mistTiles": [[98, 106], [98, 107]],
    "npcs": [
        {"id": "mirta", "x": 22, "y": 19, "cloak": hexs(0x5a4a78), "shade": hexs(0x3f3456), "skin": hexs(0xd9a77c), "hair": hexs(0xd8d4cc), "small": False},
        {"id": "lia", "x": 37, "y": 19, "cloak": hexs(0x8a7630), "shade": hexs(0x5f5120), "skin": hexs(0xe0b48c), "hair": hexs(0x6a3a22), "small": False},
        {"id": "bruno", "x": 22, "y": 6, "cloak": hexs(0x6b3b2b), "shade": hexs(0x4d2a1f), "skin": hexs(0xa8754f), "hair": hexs(0x2a1d18), "small": False},
        {"id": "tobia", "x": 63, "y": 35, "cloak": hexs(0x34506e), "shade": hexs(0x253a52), "skin": hexs(0xd9a77c), "hair": hexs(0x8a8a8a), "small": False},
        {"id": "nina", "x": 31, "y": 11, "cloak": hexs(0xa0505a), "shade": hexs(0x7a3a44), "skin": hexs(0xe8bf98), "hair": hexs(0xb0662a), "small": True},
        {"id": "gualtiero", "x": 12, "y": 61, "cloak": hexs(0x6c6a5e), "shade": hexs(0x4f4d44), "skin": hexs(0xc89a74), "hair": hexs(0xcfcfcf), "small": False},
    ],
    "camps": [
        {"id": "camp_village", "x": 30, "y": 16, "it": "Falò del Borgo", "en": "Village Fire"},
        {"id": "camp_forest", "x": 22, "y": 52, "it": "Falò del Bosco", "en": "Forest Fire"},
        {"id": "camp_marsh", "x": 100, "y": 14, "it": "Falò delle Paludi", "en": "Marsh Fire"},
        {"id": "camp_high", "x": 90, "y": 62, "it": "Falò dell'Altopiano", "en": "Highland Fire"},
        {"id": "camp_pass", "x": 98, "y": 85, "it": "Falò del Passo", "en": "Pass Fire"},
    ],
    "views": [
        {"id": "survey_hill", "x": 44, "y": 22, "it": "Collina del Borgo", "en": "Village Hill"},
        {"id": "survey_forest", "x": 36, "y": 70, "it": "Rilievo del Bosco", "en": "Forest Outlook"},
        {"id": "survey_marsh", "x": 116, "y": 20, "it": "Paludi Grigie", "en": "Grey Marshes"},
        {"id": "survey_lake", "x": 103, "y": 44, "it": "Riva Est del Lago", "en": "East Lakeshore"},
        {"id": "survey_high", "x": 110, "y": 72, "it": "Altopiano di Sel", "en": "Sel Highlands"},
        {"id": "survey_pass", "x": 86, "y": 80, "it": "Sguardo sul Passo", "en": "Pass Lookout"},
    ],
    "steles": [
        {"id": "stele_1", "x": 8, "y": 40,
         "it": "Qui i re di Sel misuravano il mondo con le stelle. Ogni stella, un passo. Ogni passo, una legge.",
         "en": "Here the kings of Sel measured the world by the stars. Each star, a step. Each step, a law."},
        {"id": "stele_2", "x": 122, "y": 6,
         "it": "Le paludi erano un lago d'argento. Poi qualcuno chiese al lago di ricordare, e il lago pianse fino a diventare fango.",
         "en": "The marshes were a silver lake. Then someone asked the lake to remember, and it wept until it became mud."},
        {"id": "stele_3", "x": 54, "y": 100,
         "it": "Non fidarti delle mappe senza margini. Ciò che non ha margini non ha fine.",
         "en": "Do not trust maps without margins. What has no margin has no end."},
        {"id": "stele_4", "x": 122, "y": 96,
         "it": "Chi legge tutte le pietre ne porta il peso. E il peso, col tempo, diventa forza.",
         "en": "Whoever reads every stone carries its weight. And weight, in time, becomes strength."},
    ],
    "chests": [
        {"id": "meadow", "x": 60, "y": 8, "loot": ["coins:25"]},
        {"id": "forest_hidden", "x": 4, "y": 74, "loot": ["heart"]},
        {"id": "cave_heart", "x": 6, "y": 106, "loot": ["heart", "coins:20"]},
        {"id": "cave_seal", "x": 38, "y": 104, "loot": ["flag:item_seal"]},
        {"id": "island", "x": 86, "y": 33, "loot": ["potion:strength:1", "coins:40"]},
        {"id": "marsh_secret", "x": 112, "y": 4, "loot": ["potion:ward:1", "coins:30"]},
        {"id": "ruins_bow", "x": 68, "y": 77, "loot": ["flag:item_bow", "arrows:15"]},
        {"id": "ruins_scrap1", "x": 61, "y": 69, "loot": ["scrap"]},
        {"id": "ruins_scrap2", "x": 75, "y": 79, "loot": ["scrap"]},
        {"id": "ruins_scrap3", "x": 62, "y": 79, "loot": ["scrap", "coins:10"]},
        {"id": "high_hidden", "x": 124, "y": 64, "loot": ["coins:50", "arrows:10"]},
        {"id": "r1_hook_secret", "x": 116, "y": 100, "loot": ["flag:item_staff", "coins:40"]},
    ],
    "signs": [
        {"x": 28, "y": 25, "it": "Borgo Lanterna. Nord: Bosco Sussurrante. Est: Lago Specchio e Paludi Grigie.",
         "en": "Lantern Hamlet. North: Whispering Wood. East: Mirror Lake and Grey Marshes."},
        {"x": 86, "y": 53, "it": "Ancoraggi delle scogliere. Serve una corda per salire all'Altopiano di Sel.",
         "en": "Cliff anchors. You need a rope to climb to the Sel Highlands."},
    ],
    "spawns": [{"kind": k, "x": x, "y": y} for (k, x, y) in [
        ("slime", 50, 20), ("slime", 56, 40), ("slime", 48, 8), ("slime", 70, 10),
        ("wolf", 15, 45), ("wolf", 30, 60), ("wolf", 10, 70), ("wolf", 38, 50), ("slime", 25, 75), ("slime", 35, 40),
        ("marshSlime", 105, 8), ("marshSlime", 110, 18), ("marshSlime", 118, 12), ("marshSlime", 104, 22), ("marshSlime", 122, 22), ("bat", 114, 8),
        ("bat", 10, 90), ("bat", 25, 95), ("bat", 35, 100), ("bat", 15, 104), ("bat", 40, 92), ("skeleton", 30, 104),
        ("skeleton", 62, 72), ("skeleton", 72, 76), ("skeleton", 66, 80), ("skeleton", 76, 70), ("wolf", 100, 70), ("wolf", 115, 80),
        ("wolf", 80, 96), ("skeleton", 120, 90), ("wolf", 60, 92)]] + [
        {"kind": "wolf", "x": 26, "y": 66, "id": "mb_alpha_wolf", "it": "Lupo Alfa", "en": "Alpha Wolf", "hp": 4, "drop": "item_spear"}],
    # aree in ordine di priorità: vince la prima che contiene il tile
    "areas": [
        {"tag": "cave", "it": "Cripta delle Lucciole", "en": "Firefly Crypt", "shape": "rect", "x": 0, "y": 83, "w": 46, "h": 29},
        {"tag": "pass", "it": "Passo della Nebbia", "en": "Mist Pass", "shape": "ellipse", "x": 98, "y": 98, "w": 12, "h": 12},
        {"tag": "pass", "it": "Passo della Nebbia", "en": "Mist Pass", "shape": "rect", "x": 86, "y": 84, "w": 25, "h": 28},
        {"tag": "ruins", "it": "Rovine di Sel", "en": "Ruins of Sel", "shape": "rect", "x": 57, "y": 65, "w": 23, "h": 19},
        {"tag": "high", "it": "Altopiano di Sel", "en": "Sel Highlands", "shape": "above", "x": 46, "y": 0, "w": 82, "h": 112},
        {"tag": "forest", "it": "Bosco Sussurrante", "en": "Whispering Wood", "shape": "rect", "x": 0, "y": 28, "w": 46, "h": 84},
        {"tag": "marsh", "it": "Paludi Grigie", "en": "Grey Marshes", "shape": "rect", "x": 96, "y": 0, "w": 32, "h": 28},
        {"tag": "lake", "it": "Lago Specchio", "en": "Mirror Lake", "shape": "ellipse", "x": 82, "y": 32, "w": 18, "h": 13},
        {"tag": "village", "it": "Borgo Lanterna", "en": "Lantern Hamlet", "shape": "ellipse", "x": 30, "y": 16, "w": 17, "h": 13},
        {"tag": "meadow", "it": "Prati di Brumafonda", "en": "Mistvale Meadows", "shape": "rect", "x": 0, "y": 0, "w": 128, "h": 112},
    ],
}
# verifiche di progressione per tools/check_region.py
region["progression"] = [
    {"target": [86, 33], "without": "boat", "note": "isola solo con la barca"},
    {"target": [90, 62], "without": "rope", "note": "altopiano solo con la corda"},
    {"target": [38, 104], "without": "lantern", "note": "cripta solo con la lanterna"},
    {"target": [98, 98], "without": "gate", "note": "arena solo con il sigillo"},
    {"target": [116, 100], "without": "hook", "note": "dolina segreta solo con il rampino"},
]
# "above": dentro il rettangolo e sopra la linea delle scogliere (una quota per colonna)
region["cliffLine"] = [w.cliffY(x) for x in range(w.MW)]

out = os.path.join(os.path.dirname(__file__), "..", "IlCartografo", "Resources", "Regions", "region1.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(region, f, ensure_ascii=False, indent=1)
print("scritto", os.path.normpath(out), os.path.getsize(out), "byte")
