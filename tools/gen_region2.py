"""Genera la Regione II (Montagne di Cenere) in IlCartografo/Resources/Regions/region2.json.
Uso:  python3 tools/gen_region2.py
"""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from worldgen_region1 import hu, fbm, vn, RNG

W, H = 128, 112
TILES = ["grass","flowers","tallGrass","tree","path","water","shallow","sand","swamp","deadTree","rock",
         "cliff","ropeAnchor","caveFloor","caveWall","caveEntrance","ruinsFloor","ruinsWall","stoneFloor",
         "houseWall","roof","door","fence","bridge","mistWall","bossGate",
         "snow","snowTree","basalt","lava","chasm","grapplePost","mineFloor","mineWall","rail","ropeBridge","mineGate"]
CHARS = ".,\"T=~-:%Yo#H_XA+W*hRDfbMG" + "sPkLVImQrBg"
LEGEND = {c: t for c, t in zip(CHARS, TILES)}
TO = {t: c for c, t in LEGEND.items()}
SOLID = {"tree","deadTree","rock","cliff","caveWall","ruinsWall","houseWall","roof","door","fence","mistWall","bossGate",
         "snowTree","grapplePost","mineWall","chasm","rail","lava","mineGate"}

T = [["snow"] * W for _ in range(H)]
def get(x, y): return T[y][x] if 0 <= x < W and 0 <= y < H else "rock"
def put(x, y, t):
    if 0 <= x < W and 0 <= y < H: T[y][x] = t
def rect(x0, y0, x1, y1, t):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1): put(x, y, t)
def disc(cx, cy, r, t, r0=0):
    for y in range(int(cy - r - 1), int(cy + r + 2)):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            d = math.hypot(x - cx, y - cy)
            if r0 <= d < r: put(x, y, t)

# 1. base: neve, qualche pino, roccia, basalto
for y in range(H):
    for x in range(W):
        t = "snow"
        if hu(x, y, 201) < 0.03: t = "snowTree"
        elif hu(x, y, 202) < 0.012: t = "rock"
        elif fbm(x / 8, y / 8, 203) > 0.66: t = "basalt"
        put(x, y, t)

# 2. pineta (ovest)
for y in range(4, 37):
    for x in range(2, 48):
        n = fbm(x / 6, y / 6, 211)
        if n > 0.5: put(x, y, "snowTree")
        elif get(x, y) == "snowTree": put(x, y, "snow")

# 3. Vetta del Vento: rocce sparse
for y in range(37, 55):
    for x in range(4, 46):
        put(x, y, "rock" if hu(x, y, 221) < 0.09 else ("basalt" if hu(x, y, 222) < 0.15 else "snow"))

# 4. Campi di lava (est)
for y in range(4, 55):
    for x in range(82, 126):
        n = fbm(x / 9, y / 9, 231)
        t = "basalt"
        if abs(n - 0.5) < 0.03: t = "lava"
        elif hu(x, y, 232) < 0.04: t = "rock"
        elif hu(x, y, 233) < 0.012: t = "lava"
        put(x, y, t)

# 5. Altopiano di Cenere (nord)
for y in range(62, H):
    for x in range(2, W - 2):
        t = "snow"
        if fbm(x / 7, y / 7, 241) > 0.62: t = "basalt"
        if hu(x, y, 242) < 0.05: t = "rock"
        elif hu(x, y, 243) < 0.02: t = "snowTree"
        put(x, y, t)

# 6. Gola dei Crepacci
for x in range(W):
    for y in range(57, 62): put(x, y, "chasm")
for y in (56, 62):
    for x in range(W):
        if get(x, y) in SOLID: put(x, y, "snow")
# ponte crollato (decorativo)
for y in (57, 58, 61): put(64, y, "ropeBridge"); put(65, y, "ropeBridge")
# isola del cristallo nella gola
for x in (79, 80, 81): put(x, 59, "snow")
put(79, 60, "grapplePost"); put(81, 55, "grapplePost")
# pali degli attraversamenti
for (x, a, b) in ((36, (37, 63), (35, 55)), (100, (101, 63), (99, 55))):
    put(*a, "grapplePost"); put(*b, "grapplePost")

# 7. Miniera Spenta
rect(2, 76, 56, 109, "mineWall")
def room(x0, y0, x1, y1): rect(x0, y0, x1, y1, "mineFloor")
room(36, 77, 44, 83)          # R0 ingresso
room(24, 80, 36, 81)          # corridoio ovest
room(20, 78, 26, 84)          # R1
rect(9, 79, 19, 83, "chasm"); rect(9, 81, 19, 81, "rail")   # binario 1
room(3, 77, 8, 86)            # R2
put(40, 84, "mineGate")       # G1
room(39, 85, 41, 92)          # corridoio nord
room(34, 93, 46, 99)          # R3
rect(19, 94, 33, 98, "chasm"); rect(19, 96, 33, 96, "rail")  # binario 2
room(6, 92, 18, 106)          # R4
put(47, 96, "mineGate")       # G2
room(48, 92, 54, 100)         # R5
put(40, 76, "caveEntrance")
for (x, y) in ((22, 80), (44, 95), (10, 99)):   # pozze di lava (luce)
    put(x, y, "lava")

# 8. Bocca della Fornace
cx, cy = 96, 96
for y in range(84, H):
    for x in range(82, 112):
        d = math.hypot(x - cx, y - cy)
        if d < 7.5: put(x, y, "basalt")
        elif d < 10.2: put(x, y, "rock")
for y in range(104, H):
    for x in range(57, W):
        d = math.hypot(x - cx, y - cy)
        if d >= 7.5 and (y >= 108 or 82 <= x <= 112): put(x, y, "rock")
put(96, 87, "bossGate"); put(96, 88, "bossGate"); put(96, 86, "basalt"); put(96, 85, "basalt")
for y in (104, 105, 106): put(96, y, "mistWall")
for (x, y) in ((92, 96), (100, 96), (96, 100)):   # piccole bocche di lava nell'arena
    put(x, y, "lava")

# 9. Rifugio dei Minatori
for y in range(4, 30):
    for x in range(46, 84):
        dx, dy = (x - 64) / 16, (y - 16) / 11
        if dx * dx + dy * dy < 1: put(x, y, "snow")
rect(59, 12, 69, 19, "stoneFloor")
def house(x0, y0, w, h):
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w): put(x, y, "houseWall" if y == y0 else "roof")
    put(x0 + w // 2, y0, "door")
    for x in range(x0 - 1, x0 + w + 1):
        if get(x, y0 - 1) in SOLID: put(x, y0 - 1, "snow")
house(52, 20, 6, 4)   # Ferruccio
house(70, 20, 6, 4)   # Greta
house(72, 7, 5, 4)    # casa
house(30, 38, 4, 3)   # Anselmo

# 10. Sentieri
OW = {"snow", "snowTree", "rock", "basalt", "stoneFloor"}
def carve(pts, width=2):
    for i in range(len(pts) - 1):
        x, y = pts[i]; tx, ty = pts[i + 1]; st = 0
        while True:
            for oy in range(width):
                for ox in range(width):
                    t = get(x + ox, y + oy)
                    if t in OW: put(x + ox, y + oy, "path")
                    elif t == "lava": put(x + ox, y + oy, "ropeBridge")
            if (x, y) == (tx, ty) or st > 600: break
            st += 1
            dx, dy = tx - x, ty - y
            jit = hu(x, y, 299 + i) < 0.22
            if abs(dx) > abs(dy):
                if jit and dy: y += 1 if dy > 0 else -1
                else: x += 1 if dx > 0 else -1
            else:
                if jit and dx: x += 1 if dx > 0 else -1
                else: y += 1 if dy > 0 else -1
paths = [
    [(64, 0), (64, 12)],
    [(58, 16), (40, 20), (24, 26)], [(24, 26), (10, 20)], [(12, 20), (14, 7)],
    [(24, 26), (28, 34), (32, 36)], [(32, 36), (24, 49)], [(25, 49), (36, 55)],
    [(70, 16), (84, 16), (104, 24)], [(104, 24), (108, 43)], [(106, 30), (100, 55)], [(104, 22), (121, 10)],
    [(64, 24), (64, 55)], [(64, 50), (80, 55)],
    [(36, 63), (30, 66)], [(30, 66), (40, 74)], [(36, 64), (70, 64)], [(70, 64), (100, 63)],
    [(100, 63), (97, 81)], [(97, 81), (96, 85)], [(100, 64), (116, 71)], [(116, 72), (118, 95)],
    [(70, 64), (64, 88), (60, 99)], [(30, 66), (8, 70)],
]
for p in paths: carve(p)
put(64, 0, "path"); put(65, 0, "path"); put(64, 1, "path"); put(65, 1, "path")

# 11. Doline col rampino (cristalli di brina)
def sinkhole(cx, cy, post_in, post_out):
    disc(cx, cy, 3.6, "chasm", 2.2)
    disc(cx, cy, 2.2, "snow")
    put(*post_in, "grapplePost"); put(*post_out, "grapplePost")
sinkhole(14, 11, (13, 10), (15, 6))
sinkhole(118, 99, (117, 98), (119, 94))

# 12. Bordi e uscite
for y in range(H):
    for x in range(W):
        if x < 2 or y < 2 or x >= W - 2 or y >= H - 2:
            if (x in (64, 65) and y < 2) or (x == 96 and y >= 107): continue
            put(x, y, "rock")
for y in range(107, H): put(96, y, "path")

# 13. Punti d'interesse liberi
camps = [("camp_r2_refuge", 64, 16, "Falò del Rifugio", "Refuge Fire"), ("camp_r2_pines", 24, 26, "Falò della Pineta", "Pinewood Fire"),
         ("camp_r2_lava", 104, 24, "Falò delle Colate", "Lava Fields Fire"), ("camp_r2_ash", 30, 66, "Falò dell'Altopiano di Cenere", "Ash Plateau Fire"),
         ("camp_r2_furnace", 96, 82, "Falò della Fornace", "Furnace Fire")]
views = [("r2_survey_peak", 24, 50, "Vetta del Vento", "Windy Peak"), ("r2_survey_pines", 10, 20, "Pineta Innevata", "Snowy Pinewood"),
         ("r2_survey_lava", 108, 44, "Campi di Lava", "Lava Fields"), ("r2_survey_gorge", 70, 65, "Gola dei Crepacci", "Crevasse Gorge"),
         ("r2_survey_ash", 116, 72, "Altopiano di Cenere", "Ash Plateau")]
steles = [("r2_stele_1", 8, 30, "Prima della cenere qui c'erano frutteti. I minatori dicono che la montagna li ricorda ancora, e che a volte sogna mele.",
           "Before the ash there were orchards here. The miners say the mountain still remembers them, and sometimes dreams of apples."),
          ("r2_stele_2", 122, 10, "La lava non distrugge: riscrive. Ogni colata è una pagina nuova sulla stessa montagna.",
           "Lava does not destroy: it rewrites. Every flow is a new page on the same mountain."),
          ("r2_stele_3", 60, 100, "Il fuoco dorme dove nessuno lo nomina. Chi lo nomina, lo sveglia.",
           "Fire sleeps where no one names it. Whoever names it, wakes it.")]
chests = [
    {"id": "r2_ember", "x": 10, "y": 104, "loot": ["flag:item_ember"]},
    {"id": "r2_blade", "x": 52, "y": 94, "loot": ["sword:3"]},
    {"id": "r2_heart", "x": 52, "y": 98, "loot": ["heart", "coins:30"]},
    {"id": "r2_mine_coins", "x": 4, "y": 79, "loot": ["coins:35", "potion:heal:1"]},
    {"id": "r2_crystal_1", "x": 81, "y": 59, "loot": ["flag:crystal_1"]},
    {"id": "r2_crystal_2", "x": 14, "y": 12, "loot": ["flag:crystal_2"]},
    {"id": "r2_crystal_3", "x": 118, "y": 100, "loot": ["flag:crystal_3"]},
    {"id": "r2_lava_chest", "x": 120, "y": 40, "loot": ["coins:40", "potion:strength:1"]},
    {"id": "r2_peak_chest", "x": 8, "y": 52, "loot": ["arrows:15", "potion:speed:1"]},
]
npcs = [
    {"id": "ferruccio", "x": 55, "y": 19, "cloak": "5c4a3a", "shade": "3e3128", "skin": "c8956a", "hair": "8a8a8a", "small": False},
    {"id": "greta", "x": 73, "y": 19, "cloak": "8a3a3a", "shade": "602828", "skin": "e0b48c", "hair": "c09050", "small": False},
    {"id": "anselmo", "x": 32, "y": 37, "cloak": "3a5a6a", "shade": "283f4a", "skin": "c89a74", "hair": "e0e0e0", "small": False},
    {"id": "teo", "x": 66, "y": 11, "cloak": "4a7a4a", "shade": "355a35", "skin": "e8bf98", "hair": "3a2a1a", "small": True},
]
signs = [
    {"x": 61, "y": 24, "it": "Rifugio dei Minatori. Nord: la Gola (ponte crollato). Est: Campi di Lava. Ovest: Pineta e Vetta del Vento.",
     "en": "Miners' Refuge. North: the Gorge (bridge collapsed). East: Lava Fields. West: Pinewood and Windy Peak."},
    {"x": 62, "y": 54, "it": "Il ponte è crollato. Anselmo, sotto la Vetta del Vento, ha un rampino.",
     "en": "The bridge has collapsed. Anselmo, below the Windy Peak, has a grappling hook."},
    {"x": 43, "y": 73, "it": "Miniera Spenta. Chiusa per ordine del Capo Ferruccio.", "en": "Dead Mine. Closed by order of Chief Ferruccio."},
]
levers = [{"id": "r2_lever_1", "x": 4, "y": 84, "gates": [[40, 84]]}, {"id": "r2_lever_2", "x": 16, "y": 93, "gates": [[47, 96]]}]
carts = [{"id": "r2_cart_1", "a": [20, 81], "b": [8, 81]}, {"id": "r2_cart_2", "a": [34, 96], "b": [18, 96]}]
notes = [{"id": "item_page3", "x": 15, "y": 100}]
snowPiles = [[91, 91], [101, 91], [91, 101], [101, 101]]
spawns = [("golem", 60, 70), ("golem", 80, 92), ("golem", 110, 80), ("golem", 72, 102),
          ("salamander", 95, 20), ("salamander", 110, 30), ("salamander", 118, 14), ("salamander", 100, 46),
          ("crow", 20, 30), ("crow", 22, 33), ("crow", 34, 22), ("crow", 18, 45), ("crow", 21, 47), ("crow", 90, 70), ("crow", 92, 72),
          ("miner", 40, 80), ("miner", 22, 82), ("miner", 40, 96), ("miner", 12, 100), ("miner", 6, 82),
          ("wolf", 36, 26), ("wolf", 12, 32)]

pois = [(c[1], c[2]) for c in camps] + [(v[1], v[2]) for v in views] + [(s[1], s[2]) for s in steles] + \
       [(c["x"], c["y"]) for c in chests] + [(n["x"], n["y"]) for n in npcs] + [(s["x"], s["y"]) for s in signs] + \
       [(l["x"], l["y"]) for l in levers] + [tuple(c["a"]) for c in carts] + [tuple(c["b"]) for c in carts] + \
       [(n["x"], n["y"]) for n in notes] + [tuple(p) for p in snowPiles]
for (px, py) in pois:
    mine = 2 <= px <= 56 and 76 <= py <= 109
    for y in range(py - 1, py + 2):
        for x in range(px - 1, px + 2):
            t = get(x, y)
            if not mine and t in ("snowTree", "rock") and not (px, py) in [(c["x"], c["y"]) for c in chests if c["id"].startswith("r2_crystal")]:
                put(x, y, "snow")
    t = get(px, py)
    if t in SOLID and t not in ("chasm",) and not mine: put(px, py, "snow")

region = {
    "format": 1, "id": "region2", "name": {"it": "Montagne di Cenere", "en": "Ash Mountains"},
    "width": W, "height": H, "legend": LEGEND,
    "rows": ["".join(TO[get(x, y)] for x in range(W)) for y in range(H - 1, -1, -1)],
    "spawn": [64, 3],
    "points": {"bossCenter": [96, 96], "gate": [96, 87], "caveEntrance": [40, 74], "caveInside": [40, 78],
               "hookWest": [36, 56], "bridge": [64, 55]},
    "gateTiles": [[96, 87], [96, 88]], "mistTiles": [[96, 104], [96, 105], [96, 106]],
    "boss": {"kind": "furnace", "center": [96, 96], "flag": "r2_boss_defeated"},
    "gateItem": "item_ember", "gateFlag": "r2_gate_open",
    "exits": [{"x": 64, "y": 1, "to": "region1", "tx": 98, "ty": 108},
              {"x": 96, "y": 110, "to": "region3", "tx": 64, "ty": 3, "requires": "r2_boss_defeated"}],
    "notes": notes, "levers": levers, "carts": carts, "snowPiles": snowPiles,
    "npcs": npcs,
    "camps": [{"id": c[0], "x": c[1], "y": c[2], "it": c[3], "en": c[4]} for c in camps],
    "views": [{"id": v[0], "x": v[1], "y": v[2], "it": v[3], "en": v[4]} for v in views],
    "steles": [{"id": s[0], "x": s[1], "y": s[2], "it": s[3], "en": s[4]} for s in steles],
    "chests": chests, "signs": signs,
    "spawns": [{"kind": k, "x": x, "y": y} for (k, x, y) in spawns] + [
        {"kind": "golem", "x": 76, "y": 96, "id": "mb_ancient_golem", "it": "Golem Antico", "en": "Ancient Golem", "hp": 2.5, "drop": "item_axe"}],
    "areas": [
        {"tag": "mine", "it": "Miniera Spenta", "en": "Dead Mine", "shape": "rect", "x": 0, "y": 76, "w": 57, "h": 36, "warm": True},
        {"tag": "furnace", "it": "Bocca della Fornace", "en": "Furnace Mouth", "shape": "ellipse", "x": 96, "y": 96, "w": 11, "h": 11, "warm": True},
        {"tag": "furnace", "it": "Bocca della Fornace", "en": "Furnace Mouth", "shape": "rect", "x": 84, "y": 84, "w": 25, "h": 28, "warm": True},
        {"tag": "village", "it": "Rifugio dei Minatori", "en": "Miners' Refuge", "shape": "ellipse", "x": 64, "y": 16, "w": 16, "h": 12, "warm": True},
        {"tag": "gorge", "it": "Gola dei Crepacci", "en": "Crevasse Gorge", "shape": "rect", "x": 0, "y": 55, "w": 128, "h": 8, "cold": True, "wind": True},
        {"tag": "peak", "it": "Vetta del Vento", "en": "Windy Peak", "shape": "rect", "x": 4, "y": 37, "w": 42, "h": 18, "cold": True, "wind": True},
        {"tag": "lava", "it": "Campi di Lava", "en": "Lava Fields", "shape": "rect", "x": 82, "y": 4, "w": 44, "h": 51, "warm": True},
        {"tag": "pines", "it": "Pineta Innevata", "en": "Snowy Pinewood", "shape": "rect", "x": 0, "y": 0, "w": 48, "h": 37, "cold": True},
        {"tag": "ash", "it": "Altopiano di Cenere", "en": "Ash Plateau", "shape": "rect", "x": 0, "y": 62, "w": 128, "h": 50, "cold": True},
        {"tag": "slopes", "it": "Pendici di Cenere", "en": "Ash Slopes", "shape": "rect", "x": 0, "y": 0, "w": 128, "h": 112, "cold": True},
    ],
    "progression": [
        {"target": [40, 78], "without": "hook", "note": "miniera solo con il rampino"},
        {"target": [96, 96], "without": "gate", "note": "arena solo con il Cuore di Brace"},
        {"target": [81, 59], "without": "hook", "note": "cristallo della gola solo con il rampino"},
        {"target": [14, 12], "without": "hook", "note": "cristallo della pineta solo con il rampino"},
        {"target": [118, 100], "without": "hook", "note": "cristallo dell'altopiano solo con il rampino"},
        {"target": [10, 104], "without": "lever", "note": "Cuore di Brace solo usando le leve"},
    ],
}
out = os.path.join(os.path.dirname(__file__), "..", "IlCartografo", "Resources", "Regions", "region2.json")
json.dump(region, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("scritto", os.path.normpath(out))
