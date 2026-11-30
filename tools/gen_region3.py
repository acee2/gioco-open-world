"""Genera la Regione III (Costa dei Naufragi) in IlCartografo/Resources/Regions/region3.json.
Uso:  python3 tools/gen_region3.py
"""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from worldgen_region1 import hu, fbm, vn

W, H = 128, 112
TILES = ["grass","flowers","tallGrass","tree","path","water","shallow","sand","swamp","deadTree","rock",
         "cliff","ropeAnchor","caveFloor","caveWall","caveEntrance","ruinsFloor","ruinsWall","stoneFloor",
         "houseWall","roof","door","fence","bridge","mistWall","bossGate",
         "snow","snowTree","basalt","lava","chasm","grapplePost","mineFloor","mineWall","rail","ropeBridge","mineGate",
         "sea","tidal","seabed","coral","kelp","wreckWall","wreckFloor"]
CHARS = ".,\"T=~-:%Yo#H_XA+W*hRDfbMG" + "sPkLVImQrBg" + "StucKZz"
LEGEND = {c: t for c, t in zip(CHARS, TILES)}
TO = {t: c for c, t in LEGEND.items()}
SOLID = {"tree","deadTree","rock","cliff","caveWall","ruinsWall","houseWall","roof","door","fence","mistWall","bossGate",
         "snowTree","grapplePost","mineWall","chasm","rail","lava","mineGate","coral","wreckWall"}

T = [["sea"] * W for _ in range(H)]
def get(x, y): return T[y][x] if 0 <= x < W and 0 <= y < H else "rock"
def put(x, y, t):
    if 0 <= x < W and 0 <= y < H: T[y][x] = t
def rect(x0, y0, x1, y1, t):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1): put(x, y, t)
def disc(cx, cy, r, t, r0=0.0):
    for y in range(int(cy - r - 1), int(cy + r + 2)):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            if r0 <= math.hypot(x - cx, y - cy) < r: put(x, y, t)

def coast(x): return 32 + int(round((vn(x / 9, 0.5, 301) - 0.5) * 6))

# 1. terra (dune) a sud, baia d'acqua calma, mare aperto a nord
for x in range(W):
    c = coast(x)
    for y in range(H):
        if y < c - 3:
            n = fbm(x / 7, y / 7, 302)
            t = "sand"
            if n > 0.6: t = "tallGrass"
            elif n > 0.55: t = "grass"
            if hu(x, y, 303) < 0.015: t = "rock"
            elif hu(x, y, 304) < 0.02: t = "deadTree"
            put(x, y, t)
        elif y < c: put(x, y, "sand")
        elif y < c + 2: put(x, y, "shallow")
        elif y < 66 + int(round((vn(x / 8, 3.5, 305) - 0.5) * 6)): put(x, y, "water")
        else: put(x, y, "sea")

# 2. scogliere a ovest e Grotta Marina (solo con la bassa marea)
for x in range(2, 24):
    for y in range(coast(x) - 4, coast(x)):
        put(x, y, "cliff")
rect(2, 33, 24, 37, "tidal")
rect(3, 38, 17, 48, "caveWall")
rect(5, 40, 15, 46, "caveFloor")
put(10, 39, "caveFloor"); put(10, 38, "caveEntrance")
for x in range(2, 24): put(x, coast(x) - 5, "sand") if get(x, coast(x) - 5) == "cliff" else None
rect(18, 26, 20, 32, "path")   # discesa sulla spiaggia ovest
for y in range(26, 33):
    for x in (18, 19, 20): put(x, y, "path")

# 3. Piane di marea a est e Scogliera dei Gabbiani
for y in range(28, 64):
    for x in range(84, 126):
        if y >= coast(x) - 1:
            put(x, y, "tidal")
disc(110, 56, 4.6, "sand")
disc(110, 56, 3.2, "grass")
for (x, y) in ((107, 59), (113, 53), (106, 54), (114, 58)): put(x, y, "rock")
rect(84, 64, 126, 66, "water")

# 4. Faro (isola collegata da un istmo di marea)
disc(24, 56, 4.2, "sand")
disc(24, 56, 2.8, "grass")
rect(21, 58, 23, 59, "roof"); rect(21, 57, 23, 57, "houseWall"); put(22, 57, "door")
for y in range(coast(24), 52): put(24, y, "tidal"); put(25, y, "tidal")

# 5. Porto Sghembo su palafitte
c0 = coast(64)
rect(62, c0 - 4, 65, c0 + 1, "bridge")
rect(50, c0 + 2, 78, c0 + 13, "bridge")
for x in range(50, 79, 4):
    put(x, c0 + 13, "water")
def house(x0, y0, w, h):
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w): put(x, y, "houseWall" if y == y0 else "roof")
    put(x0 + w // 2, y0, "door")
house(52, c0 + 7, 5, 3)    # Marisa
house(70, c0 + 7, 5, 3)    # Ugo
house(61, c0 + 10, 5, 3)   # Rina
rect(76, c0 + 2, 79, c0 + 4, "bridge")

# 6. isolotto del falò sullo scoglio (mare aperto)
disc(62, 82, 3.2, "sand"); disc(62, 82, 2, "grass")

# 7. Relitto: scogli in superficie
for (x, y) in ((66, 84), (74, 84), (68, 90), (73, 89), (65, 88), (76, 87)): put(x, y, "rock")

# 8. Arena del Leviatano
bc = (104, 96)
for y in range(80, H):
    for x in range(88, 121):
        d = math.hypot(x - bc[0], y - bc[1])
        if d < 9: put(x, y, "sea")
        elif d < 11.5: put(x, y, "rock")
for y in range(104, H):
    for x in range(54, W):
        if math.hypot(x - bc[0], y - bc[1]) >= 9 and (y >= 108 or 88 <= x <= 120): put(x, y, "rock")
for y in (85, 86, 87): put(104, y, "bossGate")
put(104, 84, "sea"); put(104, 83, "sea")
for y in (105, 106, 107): put(104, y, "mistWall")
for y in range(108, H): put(104, y, "sea")

# 9. Mondo sommerso (raggiungibile solo immergendosi)
rect(2, 70, 52, 109, "coral")
def sea_room(x0, y0, x1, y1):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(x, y, "kelp" if hu(x, y, 311) < 0.12 else "seabed")
sea_room(6, 75, 14, 80)        # arrivo dal relitto
sea_room(14, 77, 34, 79)       # corridoio est
sea_room(20, 80, 24, 85)       # discesa verso lo scafo
sea_room(4, 81, 8, 106)        # fossa ovest
sea_room(4, 102, 12, 106)      # fondo della fossa (conchiglia)
# scafo della Stella Polare
rect(14, 86, 44, 100, "wreckWall")
rect(15, 87, 26, 92, "wreckFloor")     # W1
rect(28, 87, 37, 92, "wreckFloor")     # W2
rect(15, 94, 43, 99, "wreckFloor")     # W3 ponte superiore
put(22, 86, "wreckFloor")              # falla d'ingresso
put(27, 90, "mineGate")                # G1
put(32, 93, "mineGate")                # G2
for (x, y) in ((40, 89), (41, 90)): put(x, y, "wreckWall")
# tasca sommersa della grotta (immersione dalla baia)
sea_room(40, 102, 49, 107)

# 10. Sentieri sulla terra
OW = {"sand", "tallGrass", "grass", "rock", "deadTree"}
def carve(pts, width=2, tile="path"):
    for i in range(len(pts) - 1):
        x, y = pts[i]; tx, ty = pts[i + 1]; st = 0
        while True:
            for oy in range(width):
                for ox in range(width):
                    if get(x + ox, y + oy) in OW: put(x + ox, y + oy, tile)
            if (x, y) == (tx, ty) or st > 600: break
            st += 1
            dx, dy = tx - x, ty - y
            if abs(dx) > abs(dy): x += 1 if dx > 0 else -1
            else: y += 1 if dy > 0 else -1
for p in [[(64, 0), (64, c0 - 4)], [(62, 20), (30, 16), (19, 26)], [(66, 20), (100, 20)], [(100, 20), (104, coast(104) - 2)], [(30, 16), (30, 13)]]:
    carve(p)

# 11. bordi e uscite
for y in range(H):
    for x in range(W):
        if x < 2 or y < 2 or x >= W - 2 or y >= H - 2:
            if (x in (64, 65) and y < 2) or (x == 104 and y >= 108): continue
            put(x, y, "rock")
put(64, 0, "path"); put(65, 0, "path"); put(64, 1, "path"); put(65, 1, "path")

camps = [("camp_r3_port", 64, c0 - 6, "Falò del Porto", "Harbour Fire"), ("camp_r3_dunes", 30, 18, "Falò delle Dune", "Dunes Fire"),
         ("camp_r3_east", 100, 18, "Falò della Spiaggia Est", "East Beach Fire"), ("camp_r3_gulls", 109, 55, "Falò dei Gabbiani", "Gull Fire"),
         ("camp_r3_reef", 62, 81, "Falò dello Scoglio", "Reef Fire")]
views = [("r3_survey_lighthouse", 25, 55, "Faro della Costa", "Coast Lighthouse"), ("r3_survey_gulls", 111, 57, "Scogliera dei Gabbiani", "Gull Cliffs"),
         ("r3_survey_dunes", 30, 12, "Dune del Sale", "Salt Dunes"), ("r3_survey_reef", 63, 83, "Scoglio del Relitto", "Wreck Reef")]
steles = [("r3_stele_1", 26, 54, "Il mare non cancella: copia. Ogni onda è una mappa della precedente, solo un po' sbagliata.",
           "The sea does not erase: it copies. Every wave is a map of the one before, only slightly wrong."),
          ("r3_stele_2", 112, 54, "I gabbiani conoscono tre venti. Il quarto lo tengono segreto.",
           "Gulls know three winds. They keep the fourth a secret."),
          ("r3_stele_3", 12, 44, "Qui gli esiliati di Sel scrissero i nomi delle isole che volevano. Alcune, dicono, sono comparse.",
           "Here the exiles of Sel wrote the names of the islands they wanted. Some, they say, appeared.")]
chests = [
    {"id": "r3_compass", "x": 41, "y": 97, "loot": ["flag:item_compass"]},
    {"id": "r3_wreck_gold", "x": 35, "y": 88, "loot": ["coins:60", "potion:heal:1"]},
    {"id": "r3_shell_1", "x": 6, "y": 104, "loot": ["flag:shell_1"]},
    {"id": "r3_shell_2", "x": 47, "y": 105, "loot": ["flag:shell_2", "coins:20"]},
    {"id": "r3_shell_3", "x": 8, "y": 42, "loot": ["flag:shell_3"]},
    {"id": "r3_lighthouse", "x": 22, "y": 54, "loot": ["arrows:20", "potion:speed:1"]},
    {"id": "r3_gulls", "x": 113, "y": 57, "loot": ["heart"]},
    {"id": "r3_dunes", "x": 46, "y": 8, "loot": ["coins:35"]},
]
npcs = [
    {"id": "marisa", "x": 54, "y": c0 + 6, "cloak": "2a4a6a", "shade": "1c3248", "skin": "c8956a", "hair": "3a2a1a", "small": False},
    {"id": "ugo", "x": 72, "y": c0 + 6, "cloak": "6a6a3a", "shade": "4a4a28", "skin": "d9a77c", "hair": "c0c0c0", "small": False},
    {"id": "rina", "x": 63, "y": c0 + 9, "cloak": "5a3a6a", "shade": "40284a", "skin": "e0b48c", "hair": "e8e8e8", "small": False},
    {"id": "pipo", "x": 66, "y": c0 - 3, "cloak": "c08a3a", "shade": "8a6228", "skin": "e8bf98", "hair": "6a3a1a", "small": True},
]
signs = [
    {"x": 61, "y": c0 - 6, "it": "Porto Sghembo. Le maree cambiano la costa due volte al giorno: guarda l'indicatore in alto.",
     "en": "Crooked Harbour. The tides change the coast twice a day: watch the indicator at the top."},
    {"x": 22, "y": coast(22) - 7, "it": "Grotta Marina: si entra solo con la bassa marea.", "en": "Sea Cave: only reachable at low tide."},
]
levers = [{"id": "r3_lever_1", "x": 16, "y": 88, "gates": [[27, 90]]}, {"id": "r3_lever_2", "x": 36, "y": 91, "gates": [[32, 93]]}]
notes = [{"id": "item_page5", "x": 17, "y": 98}]
dives = [{"id": "r3_dive_wreck", "surface": [70, 86], "under": [10, 77]},
         {"id": "r3_dive_cove", "surface": [40, 50], "under": [44, 104]}]
airPockets = [[30, 78], [6, 92], [32, 89], [28, 97], [46, 103]]
spawns = [("crab", 95, 40), ("crab", 104, 44), ("crab", 118, 38), ("crab", 98, 52), ("crab", 120, 50),
          ("siren", 34, 60), ("siren", 80, 58), ("siren", 90, 74), ("siren", 50, 76),
          ("ghost", 30, 90), ("ghost", 35, 96), ("ghost", 22, 97), ("ghost", 40, 22),
          ("crab", 6, 90), ("crab", 7, 98), ("crab", 22, 78), ("bat", 9, 44), ("bat", 13, 41),
          ("slime", 40, 12), ("slime", 80, 12), ("wolf", 20, 10)]

region = {
    "format": 1, "id": "region3", "name": {"it": "Costa dei Naufragi", "en": "Shipwreck Coast"},
    "width": W, "height": H, "legend": LEGEND,
    "rows": ["".join(TO[get(x, y)] for x in range(W)) for y in range(H - 1, -1, -1)],
    "spawn": [64, 3],
    "points": {"bossCenter": [104, 96], "gate": [104, 85], "caveEntrance": [10, 37], "caveInside": [10, 40],
               "pier": [64, c0 + 3], "wreckDive": [70, 86], "gulls": [110, 57], "lighthouse": [24, 54]},
    "gateTiles": [[104, 85], [104, 86], [104, 87]], "mistTiles": [[104, 105], [104, 106], [104, 107]],
    "boss": {"kind": "leviathan", "center": [104, 96], "flag": "r3_boss_defeated"},
    "gateItem": "item_compass", "gateFlag": "r3_gate_open",
    "exits": [{"x": 64, "y": 1, "to": "region2", "tx": 96, "ty": 108},
              {"x": 104, "y": 110, "to": "region4", "tx": 0, "ty": 0, "requires": "r3_boss_defeated"}],
    "notes": notes, "levers": levers, "carts": [], "snowPiles": [], "dives": dives, "airPockets": airPockets,
    "npcs": npcs,
    "camps": [{"id": c[0], "x": c[1], "y": c[2], "it": c[3], "en": c[4]} for c in camps],
    "views": [{"id": v[0], "x": v[1], "y": v[2], "it": v[3], "en": v[4]} for v in views],
    "steles": [{"id": s[0], "x": s[1], "y": s[2], "it": s[3], "en": s[4]} for s in steles],
    "chests": chests, "signs": signs,
    "spawns": [{"kind": k, "x": x, "y": y} for (k, x, y) in spawns] + [
        {"kind": "crab", "x": 112, "y": 46, "id": "mb_crab_king", "it": "Granchio Re", "en": "Crab King", "hp": 3, "drop": "item_shellguard"}],
    "areas": [
        {"tag": "underwater", "it": "Fondale dei Relitti", "en": "Wreck Seabed", "shape": "rect", "x": 0, "y": 70, "w": 53, "h": 42},
        {"tag": "cave", "it": "Grotta Marina", "en": "Sea Cave", "shape": "rect", "x": 3, "y": 38, "w": 15, "h": 11},
        {"tag": "abyss", "it": "Gola del Leviatano", "en": "Leviathan's Maw", "shape": "ellipse", "x": 104, "y": 96, "w": 12, "h": 12},
        {"tag": "abyss", "it": "Gola del Leviatano", "en": "Leviathan's Maw", "shape": "rect", "x": 88, "y": 84, "w": 33, "h": 28},
        {"tag": "gulls", "it": "Scogliera dei Gabbiani", "en": "Gull Cliffs", "shape": "ellipse", "x": 110, "y": 56, "w": 6, "h": 6},
        {"tag": "tidal", "it": "Piane di Marea", "en": "Tidal Flats", "shape": "rect", "x": 84, "y": 26, "w": 44, "h": 38},
        {"tag": "village", "it": "Porto Sghembo", "en": "Crooked Harbour", "shape": "ellipse", "x": 64, "y": c0 + 6, "w": 17, "h": 11},
        {"tag": "lighthouse", "it": "Faro della Costa", "en": "Coast Lighthouse", "shape": "ellipse", "x": 24, "y": 56, "w": 6, "h": 6},
        {"tag": "bay", "it": "Baia dei Relitti", "en": "Bay of Wrecks", "shape": "rect", "x": 0, "y": 30, "w": 128, "h": 38},
        {"tag": "sea", "it": "Mare Aperto", "en": "Open Sea", "shape": "rect", "x": 0, "y": 66, "w": 128, "h": 46},
        {"tag": "dunes", "it": "Dune del Sale", "en": "Salt Dunes", "shape": "rect", "x": 0, "y": 0, "w": 128, "h": 112},
    ],
    "progression": [
        {"target": [41, 97], "without": "mask", "note": "bussola solo immergendosi"},
        {"target": [104, 96], "without": "gate", "note": "arena solo con la bussola"},
        {"target": [111, 57], "without": "lowtide+boat", "note": "Scogliera dei Gabbiani solo con la bassa marea (o la barca)"},
        {"target": [62, 81], "without": "sail", "note": "scoglio del relitto solo con la vela"},
        {"target": [8, 42], "without": "lantern", "note": "Grotta Marina solo con la lanterna"},
    ],
}
out = os.path.join(os.path.dirname(__file__), "..", "IlCartografo", "Resources", "Regions", "region3.json")
json.dump(region, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("scritto", os.path.normpath(out), "costa al porto y =", c0)
