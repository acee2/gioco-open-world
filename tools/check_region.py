"""Controlla un file di regione: formato, id unici, luoghi raggiungibili, blocchi di progressione.

Uso:  python3 tools/check_region.py IlCartografo/Resources/Regions/*.json
Esce con codice 1 se trova errori (la GitHub Action si ferma prima della build).

Abilità considerate: boat (acqua), rope (ancoraggi), lantern (ingressi bui), gate (cancello del boss),
mist (nebbia dopo il boss), hook (rampino sui crepacci con pali), lever (cancelli della miniera).
I carrelli collegano le due stazioni di ogni binario. La lava non conta come percorribile.
"""
import json, sys
from collections import deque

SOLID = {"tree", "deadTree", "rock", "cliff", "caveWall", "ruinsWall", "houseWall", "roof", "door", "fence",
         "mistWall", "bossGate", "snowTree", "grapplePost", "mineWall", "chasm", "rail", "lava", "mineGate", "coral", "wreckWall"}
GATED = {"water": "boat", "ropeAnchor": "rope", "caveEntrance": "lantern", "bossGate": "gate", "mistWall": "mist", "mineGate": "lever",
         "sea": "sail", "tidal": "lowtide"}
ALL = {"boat", "rope", "lantern", "gate", "mist", "hook", "lever", "sail", "lowtide", "mask"}
ENEMIES = {"slime", "marshSlime", "wolf", "bat", "skeleton", "wisp", "golem", "salamander", "crow", "miner", "crab", "siren", "ghost"}
LOOT = {"coins", "heart", "flag", "potion", "arrows", "scrap", "sword"}

def load(path):
    return json.load(open(path, encoding="utf-8"))

def make_tile(r):
    W, H, legend, rows = r["width"], r["height"], r["legend"], r["rows"]
    def tile(x, y):
        if not (0 <= x < W and 0 <= y < H): return "rock"
        return legend[rows[H - 1 - y][x]]
    return tile

def reach(r, abilities, start=None):
    W, H = r["width"], r["height"]
    tile = make_tile(r)
    def ok(t):
        if t == "tidal": return "lowtide" in abilities or "boat" in abilities or "sail" in abilities
        if t == "water": return "boat" in abilities or "sail" in abilities
        if t in GATED: return GATED[t] in abilities
        return t not in SOLID
    stations = {}
    for c in r.get("carts", []):
        a, b = tuple(c["a"]), tuple(c["b"])
        stations.setdefault(a, []).append(b)
        stations.setdefault(b, []).append(a)
    if "mask" in abilities:
        for d in r.get("dives", []):
            a, b = tuple(d["surface"]), tuple(d["under"])
            stations.setdefault(a, []).append(b)
            stations.setdefault(b, []).append(a)
    s = tuple(start or r["spawn"])
    seen = {s}
    q = deque([s])
    def push(n):
        if n not in seen and 0 <= n[0] < W and 0 <= n[1] < H:
            seen.add(n); q.append(n)
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if ok(tile(*n)): push(n)
            if "hook" in abilities and tile(*n) == "chasm":
                i = 1
                while i <= 7 and tile(x + dx * i, y + dy * i) == "chasm": i += 1
                land = (x + dx * i, y + dy * i)
                if i <= 7 and ok(tile(*land)) and any(tile(land[0] + ax, land[1] + ay) == "grapplePost"
                                                       for ax in (-1, 0, 1) for ay in (-1, 0, 1)):
                    push(land)
        for other in stations.get((x, y), []): push(other)
    return seen

def check(path):
    errs = []
    r = load(path)
    W, H = r["width"], r["height"]
    legend, rows = r["legend"], r["rows"]
    if len(rows) != H: errs.append(f"righe: {len(rows)} invece di {H}")
    for i, row in enumerate(rows):
        if len(row) != W: errs.append(f"riga {i}: lunga {len(row)} invece di {W}")
        bad = set(row) - set(legend)
        if bad: errs.append(f"riga {i}: caratteri sconosciuti {bad}")
    if errs: return errs
    tile = make_tile(r)

    def near(p, R):
        return any((p[0] + dx, p[1] + dy) in R for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)))

    if tile(*r["spawn"]) in SOLID: errs.append(f"lo spawn {r['spawn']} è su un tile solido")
    full = reach(r, ALL)
    ids = set()
    for group in ("npcs", "camps", "views", "steles", "chests", "levers", "carts"):
        for o in r.get(group, []):
            oid = o.get("id")
            if oid in ids: errs.append(f"id duplicato: {oid}")
            ids.add(oid)
            pts = [o["a"], o["b"]] if group == "carts" else [(o["x"], o["y"])]
            for p in pts:
                if not near(tuple(p), full): errs.append(f"{group} '{oid}' {tuple(p)} non raggiungibile")
    for s in r.get("signs", []):
        if not near((s["x"], s["y"]), full): errs.append(f"cartello ({s['x']},{s['y']}) non raggiungibile")
    for p in r.get("airPockets", []):
        if not near(tuple(p), full): errs.append(f"sacca d'aria {p} non raggiungibile")
    for d in r.get("dives", []):
        for p in (d["surface"], d["under"]):
            if not near(tuple(p), full): errs.append(f"immersione '{d['id']}' {p} non raggiungibile")
    for p in r.get("snowPiles", []):
        if not near(tuple(p), full): errs.append(f"mucchio di neve {p} non raggiungibile")
    for e in r.get("exits", []):
        if not near((e["x"], e["y"]), full): errs.append(f"uscita ({e['x']},{e['y']}) non raggiungibile")
    for name, p in r.get("points", {}).items():
        if name in ("bossCenter",): continue
        if not near(tuple(p), full) and tile(*p) not in GATED: errs.append(f"punto '{name}' {p} non raggiungibile")
    for s in r.get("spawns", []):
        if s["kind"] not in ENEMIES: errs.append(f"nemico sconosciuto: {s['kind']}")
    for c in r.get("chests", []):
        for l in c["loot"]:
            if l.split(":")[0] not in LOOT: errs.append(f"bottino sconosciuto '{l}' in {c['id']}")
    for c in r.get("carts", []):
        for p in (c["a"], c["b"]):
            if not any(tile(p[0] + dx, p[1] + dy) == "rail" for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                errs.append(f"carrello '{c['id']}': la stazione {p} non tocca un binario")
    for chk in r.get("progression", []):
        without = set(chk["without"].split("+"))
        if "boat" in without: without.add("sail")
        R = reach(r, ALL - without)
        if near(tuple(chk["target"]), R): errs.append(f"progressione rotta: {chk['note']} (raggiungibile senza {chk['without']})")
    return errs

if __name__ == "__main__":
    bad = 0
    for path in sys.argv[1:]:
        e = check(path)
        print(("OK  " if not e else "ERR ") + path)
        for x in e: print("   -", x)
        bad += len(e)
    sys.exit(1 if bad else 0)
