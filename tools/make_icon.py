"""Genera l'icona dell'app (pixel art 64x64 ingrandita a 1024x1024)."""
import math, sys
from PIL import Image

S = 64
img = Image.new("RGB", (S, S))
px = img.load()
bg_top, bg_bot = (22, 20, 34), (38, 30, 52)
for y in range(S):
    t = y / (S - 1)
    c = tuple(int(bg_top[i] * (1 - t) + bg_bot[i] * t) for i in range(3))
    for x in range(S):
        px[x, y] = c
# nebbia
import random
random.seed(7)
for _ in range(220):
    x, y = random.randrange(S), random.randrange(S)
    r, g, b = px[x, y]
    px[x, y] = (min(255, r + 18), min(255, g + 18), min(255, b + 26))
# pergamena (mappa) ruotata leggermente
parch, parchD, ink = (216, 199, 156), (176, 155, 112), (58, 44, 60)
for y in range(14, 52):
    for x in range(10, 54):
        wob = int(1.5 * math.sin(y / 3.0))
        if 12 + wob <= x <= 52 + wob:
            px[x, y] = parch if (x + y) % 9 else parchD
# bordi arrotolati
for y in range(12, 54):
    for x in (9, 10, 53, 54):
        px[x, y] = parchD
# percorso tratteggiato
pts = [(16, 44), (22, 38), (28, 40), (34, 32), (40, 30), (46, 22)]
for (a, b) in zip(pts, pts[1:]):
    steps = 24
    for i in range(steps):
        if i % 4 < 2:
            x = int(a[0] + (b[0] - a[0]) * i / steps)
            y = int(a[1] + (b[1] - a[1]) * i / steps)
            px[x, y] = ink
            px[x + 1, y] = ink
# alberi stilizzati
for (cx, cy) in [(18, 22), (22, 26), (15, 28)]:
    for y in range(cy - 2, cy + 3):
        for x in range(cx - 2, cx + 3):
            if abs(x - cx) + abs(y - cy) <= 2:
                px[x, y] = (60, 92, 66)
# X del tesoro / meta
for d in range(-3, 4):
    px[46 + d, 22 + d] = (196, 65, 63)
    px[46 + d, 22 - d] = (196, 65, 63)
# bussola
cx, cy, R = 44, 44, 8
for y in range(cy - R - 1, cy + R + 2):
    for x in range(cx - R - 1, cx + R + 2):
        d = math.hypot(x - cx, y - cy)
        if d <= R + 0.5:
            px[x, y] = (201, 164, 92) if d > R - 1.5 else (34, 30, 44)
for i in range(1, R - 1):
    px[cx, cy - i] = (242, 165, 65)
    px[cx, cy + i] = (200, 200, 210)
px[cx, cy] = (255, 230, 160)
img = img.resize((1024, 1024), Image.NEAREST)
img.save(sys.argv[1])
