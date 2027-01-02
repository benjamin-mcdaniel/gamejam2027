"""Prototype of the five map shapes (P-18). One number in, one layout out. Not used by the game yet.
A map is a few places joined by paths. Everything is measured as distance to that skeleton:
negative is inside, 0 is the border. The border type decides what stands outside.
Run: python3 tools/map_shapes.py [first seed] : draws docs/maps/five-maps.png, exits 1 if too many seeds fail. A seed that fails is skipped for the next one."""
import sys, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from collections import deque
N, HALF = 360, 450.0                       # 360 cells of 2.5 yards, 50% wider than the valley today
ax = np.linspace(-HALF, HALF, N); X, Z = np.meshgrid(ax, ax)

def noise(r, cell):
    g = np.array([[r.uniform(-1, 1) for _ in range(N // cell + 3)] for _ in range(N // cell + 3)], np.float32)
    im = Image.fromarray(g).resize((g.shape[1] * cell, g.shape[0] * cell), Image.BICUBIC); return np.array(im)[:N, :N]
def blob(p, rad): return np.hypot(X - p[0], Z - p[1]) - rad
def path(a, b, w):
    dx, dz = b[0] - a[0], b[1] - a[1]; t = np.clip(((X - a[0]) * dx + (Z - a[1]) * dz) / (dx * dx + dz * dz + 1e-6), 0, 1)
    return np.hypot(X - a[0] - t * dx, Z - a[1] - t * dz) - w
def polar(a, d): return (math.cos(a) * d, math.sin(a) * d)
def join(parts): return np.minimum.reduce(parts)

def bowl(r):        # beads: glades on a winding trail, one loop
    n = 7; p = [(-300 + i * 88 + r.uniform(-18, 18), r.choice([-1, 1]) * r.uniform(30, 150) if 0 < i < 6 else 0) for i in range(n)]
    d = [blob(q, r.uniform(52, 82)) for q in p] + [path(p[i], p[i + 1], 27) for i in range(n - 1)] + [path(p[1], p[4], 20)]
    boss = (p[-1][0] + 120, p[-1][1] + r.uniform(-50, 50)); return d + [path(p[-1], boss, 13), blob(boss, 42)], [], p[0], boss, p[1:-1]
def harbor(r):      # horseshoe: quays around black water, piers reaching in
    R = 235; a0 = r.uniform(.45, .7); k = [a0 + i * (2 * math.pi - 2 * a0) / 8 for i in range(9)]; p = [polar(a, R * r.uniform(.92, 1.08)) for a in k]
    d = [path(p[i], p[i + 1], 44) for i in range(8)] + [blob(q, r.uniform(50, 66)) for q in p]; camps = p[1:-1]
    for i in (2, 4, 6): d.append(path(p[i], (p[i][0] * .42, p[i][1] * .42), 12)); camps = camps + [(p[i][0] * .42, p[i][1] * .42)]
    boss = (p[-1][0] * .36, p[-1][1] * .36); return d + [path(p[-1], boss, 12), blob(boss, 40)], [], p[0], boss, camps
def volcano(r):     # ring and spokes: outer rim, causeways, the boss in the crater
    k = [i * math.tau / 8 + r.uniform(-.12, .12) for i in range(8)]; p = [polar(a, 285 * r.uniform(.93, 1.07)) for a in k]
    d = [path(p[i], p[(i + 1) % 8], 30) for i in range(8) if i != 5] + [blob(q, r.uniform(42, 62)) for q in p]
    for i in r.sample(range(1, 8), 3): d.append(path(p[i], (0, 0), 14))
    return d + [blob((0, 0), 78)], [], p[0], (0, 0), p[1:]
def city(r):        # blocks and alleys: streets on a bent grid, a few blocks missing
    g = {(i, j): ((i - 2) * 135 + r.uniform(-20, 20), (j - 1.5) * 135 + r.uniform(-20, 20)) for i in range(5) for j in range(4)}; d = []; seen = {(0, 0)}; todo = list(g); todo.remove((0, 0))
    def edge(a, b): d.append(path(g[a], g[b], r.choice([12, 16, 24])))
    while todo:         # a spanning tree first, so every square is reachable
        a, b = r.choice([(a, b) for a in seen for b in todo if abs(a[0] - b[0]) + abs(a[1] - b[1]) == 1]); edge(a, b); seen.add(b); todo.remove(b)
    for a in g:         # then some loops
        for b in ((a[0] + 1, a[1]), (a[0], a[1] + 1)):
            if b in g and r.random() < .38: edge(a, b)
    sq = r.sample(sorted(g), 6); d += [blob(g[s], r.uniform(38, 56)) for s in sq]; boss = (g[(4, 3)][0] + 100, g[(4, 3)][1] + 20)
    return d + [path(g[(4, 3)], boss, 12), blob(boss, 44), blob(g[(0, 0)], 32)], [], g[(0, 0)], boss, [g[s] for s in sq if s != (0, 0)]
def waste(r):       # field with holes: wide open, rocks and sinkholes break the sight lines
    d = [blob((0, 0), 250)] + [blob(polar(r.uniform(0, 6.28), 190), r.uniform(70, 120)) for _ in range(6)]
    holes = [blob(polar(r.uniform(0, 6.28), r.uniform(70, 250)), r.uniform(13, 38)) for _ in range(17)]; a = r.uniform(0, 6.28); boss = polar(a, 385); s = polar(a + math.pi + r.uniform(-.5, .5), 215)
    holes = [np.maximum(h, -blob(s, 30)) for h in holes]
    return d + [path(polar(a, 200), boss, 16), blob(boss, 42)], holes, s, boss, [polar(a + 1 + i * .95, r.uniform(110, 235)) for i in range(6)]

MAPS = [("Stagwood Vale", "glades on a trail", "mountains", bowl, (104, 122, 62), (108, 106, 104)), ("The Drowned Yard", "horseshoe", "open sea", harbor, (112, 104, 88), (34, 62, 78)),
        ("Cinder Crown", "ring and spokes", "lava, then a long drop", volcano, (82, 74, 74), (150, 52, 20)), ("Lantern Row", "streets and squares", "walls, city beyond", city, (128, 112, 90), (52, 48, 60)), ("The Pale Waste", "open field with holes", "sandstorm", waste, (196, 166, 112), (150, 122, 84))]

def make(i, seed):
    r = random.Random(seed * 10 + i); name, shape, border, f, *_ = MAPS[i]; d, holes, start, boss, camps = f(r); s = join(d) + noise(r, 9) * 5 + noise(r, 24) * 7
    for h in holes: s = np.maximum(s, -h)
    return s, start, boss, camps
def cell(p): return int(np.clip((p[1] + HALF) / (2 * HALF) * (N - 1), 0, N - 1)), int(np.clip((p[0] + HALF) / (2 * HALF) * (N - 1), 0, N - 1))
def steps(s, start):
    ok = s < -2; far = np.full(s.shape, -1); c = cell(start)
    if not ok[c]: return far, ok
    far[c] = 0; q = deque([c])
    while q:
        y, x = q.popleft()
        for a, b in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= a < N and 0 <= b < N and ok[a, b] and far[a, b] < 0: far[a, b] = far[y, x] + 1; q.append((a, b))
    return far, ok
def check(i, seed):
    s, start, boss, camps = make(i, seed); far, ok = steps(s, start); edge = min(ok[0].sum() + ok[-1].sum() + ok[:, 0].sum() + ok[:, -1].sum(), 1)
    return far[cell(boss)] > 0 and edge == 0 and (far >= 0).sum() / ok.sum() > .97, far[cell(boss)] * 2.5, ok.sum() * 6.25, sum(far[cell(c)] >= 0 for c in camps)

if __name__ == "__main__":
    first = int(sys.argv[1]) if len(sys.argv) > 1 else 7; bad = 0
    for i, m in enumerate(MAPS):
        res = [check(i, k) for k in range(1, 201)]; good = [q for q in res if q[0]]; bad += len(good) < 180
        print(f"{m[0]:17} {len(good)}/200 can be finished, start to boss {np.median([q[1] for q in good]):.0f} yards, ground {np.median([q[2] for q in good]):.0f} sq yards")
    font = lambda z, b=False: ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf" % ("-Bold" if b else ""), z)
    W = 540; sheet = Image.new("RGB", (W * 2 + 60, 3 * (W + 96) + 20), (22, 18, 15)); dr = ImageDraw.Draw(sheet)
    for i, (name, shape, border, f, land, out) in enumerate(MAPS):
        seed = first
        while not check(i, seed)[0]: seed += 1
        s, start, boss, camps = make(i, seed); r = random.Random(seed); g = noise(r, 12) * 10 + noise(r, 5) * 5; img = np.zeros((N, N, 3)); inside = s < 0
        for c in range(3): img[..., c] = np.where(inside, land[c] + g + np.clip(s, -30, 0) * -.5, (out[c] + g * .6) * np.clip(1.06 - s / 420, .35, 1))
        rim = (s >= 0) & (s < 9); img[rim] = img[rim] * .45 + (np.array((255, 130, 40)) * .6 if i == 2 else np.array((230, 220, 190)) * .25)
        im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).resize((W, W), Image.LANCZOS); q = ImageDraw.Draw(im); at = lambda p: ((p[0] + HALF) / (2 * HALF) * W, (p[1] + HALF) / (2 * HALF) * W)
        for c in camps:
            x, y = at(c); q.ellipse((x - 6, y - 6, x + 6, y + 6), fill=(214, 66, 48), outline=(20, 10, 8), width=2)
        x, y = at(start); q.ellipse((x - 11, y - 11, x + 11, y + 11), fill=(90, 220, 230), outline=(10, 30, 40), width=3); x, y = at(boss); q.polygon([(x, y - 15), (x + 15, y), (x, y + 15), (x - 15, y)], fill=(255, 205, 90), outline=(50, 30, 5))
        ox, oy = 20 + (i % 2) * (W + 20), 20 + (i // 2) * (W + 96); sheet.paste(im, (ox, oy)); dr.text((ox + 4, oy + W + 8), name, font=font(28, True), fill=(235, 194, 117)); dr.text((ox + 4, oy + W + 46), f"{shape}. Border: {border}", font=font(20), fill=(225, 214, 196))
    ox, oy = 50 + W, 2 * (W + 96) + 60
    for k, (c, t) in enumerate([((90, 220, 230), "You arrive here"), ((214, 66, 48), "Enemy camp"), ((255, 205, 90), "Boss")]): dr.ellipse((ox, oy + k * 52, ox + 26, oy + 26 + k * 52), fill=c); dr.text((ox + 42, oy - 1 + k * 52), t, font=font(24), fill=(235, 224, 205))
    sheet.save("docs/maps/five-maps.png"); sys.exit(1 if bad else 0)
