"""Controlla un file di regione: formato, id unici, luoghi raggiungibili, blocchi di progressione.

Uso:  python3 tools/check_region.py IlCartografo/Resources/Regions/*.json
Esce con codice 1 se trova errori (la GitHub Action si ferma prima della build).
"""
import json, sys
from collections import deque

SOLID = {"tree", "deadTree", "rock", "cliff", "caveWall", "ruinsWall", "houseWall", "roof", "door", "fence", "mistWall", "bossGate"}
GATED = {"water": "boat", "ropeAnchor": "rope", "caveEntrance": "lantern", "bossGate": "gate", "mistWall": "mist"}
ALL = {"boat", "rope", "lantern", "gate", "mist"}

def check(path):
    errs = []
    r = json.load(open(path, encoding="utf-8"))
    W, H = r["width"], r["height"]
    legend = r["legend"]
    rows = r["rows"]
    if len(rows) != H: errs.append(f"righe: {len(rows)} invece di {H}")
    for i, row in enumerate(rows):
        if len(row) != W: errs.append(f"riga {i}: lunga {len(row)} invece di {W}")
        bad = set(row) - set(legend)
        if bad: errs.append(f"riga {i}: caratteri sconosciuti {bad}")
    if errs: return errs

    def tile(x, y):
        if not (0 <= x < W and 0 <= y < H): return "rock"
        return legend[rows[H - 1 - y][x]]

    def reach(abilities):
        sx, sy = r["spawn"]
        seen = {(sx, sy)}
        q = deque([(sx, sy)])
        while q:
            x, y = q.popleft()
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                n = (x + dx, y + dy)
                if n in seen: continue
                t = tile(*n)
                ok = GATED[t] in abilities if t in GATED else t not in SOLID
                if ok and 0 <= n[0] < W and 0 <= n[1] < H:
                    seen.add(n); q.append(n)
        return seen

    def near(p, R):
        return any((p[0] + dx, p[1] + dy) in R for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)))

    if tile(*r["spawn"]) in SOLID: errs.append(f"lo spawn {r['spawn']} è su un tile solido")
    full = reach(ALL)
    ids = set()
    for group in ("npcs", "camps", "views", "steles", "chests"):
        for o in r.get(group, []):
            oid = o.get("id")
            if oid in ids: errs.append(f"id duplicato: {oid}")
            ids.add(oid)
            if not near((o["x"], o["y"]), full): errs.append(f"{group} '{oid}' ({o['x']},{o['y']}) non raggiungibile")
    for s in r.get("signs", []):
        if not near((s["x"], s["y"]), full): errs.append(f"cartello ({s['x']},{s['y']}) non raggiungibile")
    for name, p in r.get("points", {}).items():
        if name in ("bossCenter",): continue
        if not near(tuple(p), full) and tile(*p) not in GATED: errs.append(f"punto '{name}' {p} non raggiungibile")
    for s in r.get("spawns", []):
        if s["kind"] not in ("slime", "marshSlime", "wolf", "bat", "skeleton", "wisp"): errs.append(f"nemico sconosciuto: {s['kind']}")
    for c in r.get("chests", []):
        for l in c["loot"]:
            k = l.split(":")[0]
            if k not in ("coins", "heart", "flag", "potion", "arrows", "scrap"): errs.append(f"bottino sconosciuto '{l}' in {c['id']}")
    for chk in r.get("progression", []):
        R = reach(ALL - {chk["without"]})
        if near(tuple(chk["target"]), R): errs.append(f"progressione rotta: {chk['note']} (raggiungibile senza {chk['without']})")
    return errs

bad = 0
for path in sys.argv[1:]:
    e = check(path)
    print(("OK  " if not e else "ERR ") + path)
    for x in e: print("   -", x)
    bad += len(e)
sys.exit(1 if bad else 0)
