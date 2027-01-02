"""Makes the mage's head: a free MakeHuman face (CC0), aged, made low-poly, with hair, beard and circlet by code.
python3 tools/make_head.py MAKEHUMAN_DATA_FOLDER OUT.json [picture.png]"""
import sys, json, math, random
import bpy, numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
D, OUT = sys.argv[1], sys.argv[2]; random.seed(4)
V, groups, g = [], {}, ''
for l in open(D + '/3dobjs/base.obj'):
    if l.startswith('v '): V.append([float(x) for x in l.split()[1:4]])
    elif l.startswith('g '): g = l.split()[1]; groups.setdefault(g, [])
    elif l.startswith('f '): groups[g].append([int(x.split('/')[0]) - 1 for x in l.split()[1:]])
V = np.array(V)
def target(name, k):
    for l in open(f'{D}/targets/{name}.target'):
        if l[0] != '#' and l.strip(): i, x, y, z = l.split(); V[int(i)] += k * np.array([float(x), float(y), float(z)])
for n, k in [('macrodetails/caucasian-male-old', 1), ('macrodetails/universal-male-old-averagemuscle-averageweight', 1), ('nose/nose-hump-incr', .5), ('nose/nose-scale-depth-incr', .35), ('eyebrows/eyebrows-angle-down', .6), ('eyebrows/eyebrows-trans-forward', .5), ('chin/chin-width-incr', .4)] + [(f'cheek/{s}-cheek-bones-incr', .7) for s in 'lr'] + [(f'cheek/{s}-cheek-volume-decr', .5) for s in 'lr']: target(n, k)
LOW = float(sys.argv[4]) if len(sys.argv) > 4 else 6.72
faces = [f for f in groups['body'] if min(V[i][1] for i in f) > LOW and max(abs(V[i][0]) for i in f) < .95]
# Skip the inside of the mouth and throat: only what light can reach stays.
full = BVHTree.FromPolygons([Vector(v) for v in V], [f for f in groups['body']])
def seen(p, n):
    got = 0
    for i in range(24):
        d = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized()
        if d.dot(n) < 0: d = -d
        if full.ray_cast(p + n * .012, d, 3.0)[0] is None: got += 1
    return got / 24
keep = []
for f in faces:
    p = [Vector(V[i]) for i in f]; n = (p[2] - p[0]).cross(p[1] - p[3]) * -1; n = (p[1] - p[0]).cross(p[2] - p[0]).normalized(); c = sum(p, Vector()) / len(p)
    if seen(c, n) > 0.04: keep.append(f)
used = sorted({i for f in keep for i in f}); new = {o: k for k, o in enumerate(used)}
me = bpy.data.meshes.new('head'); me.from_pydata([Vector(V[i]) for i in used], [], [[new[i] for i in f] for f in keep]); ob = bpy.data.objects.new('head', me); bpy.context.collection.objects.link(ob)
m = ob.modifiers.new('d', 'DECIMATE'); m.ratio = 2600 / (len(keep) * 2); dg = bpy.context.evaluated_depsgraph_get(); low = bpy.data.meshes.new_from_object(ob.evaluated_get(dg)); low.calc_loop_triangles()
skin = BVHTree.FromPolygons([v.co for v in low.vertices], [list(t.vertices) for t in low.loop_triangles])
parts = {'skin': [], 'hair': [], 'gold': [], 'gem': [], 'eye': []}   # Every triangle: three places, three colors, three normals.
def tri(kind, a, b, c, ca, cb=None, cc=None, na=None, nb=None, nc=None):
    n = (b - a).cross(c - a); n = n.normalized() if n.length > 1e-9 else Vector((0, 1, 0)); parts[kind].append([[*a, *(na or n), *ca], [*b, *(nb or n), *(cb or ca)], [*c, *(nc or n), *(cc or ca)]])
eyes = {}
for s in 'lr': e = V[sorted({i for f in groups[f'helper-{s}-eye'] for i in f})]; mid = (e.min(0) + e.max(0)) / 2; eyes[s] = (Vector(mid), (e[:, 0].max() - e[:, 0].min()) / 2)
ey = eyes['l'][0].y; top = max(v.co.y for v in low.vertices); print('eye', eyes, 'top', top)
MOUTH = ey - 0.72
def skin_color(p, n):
    c = np.array([.80, .56, .43]); ao = seen(p, n); c *= .42 + .68 * ao
    red = math.exp(-((abs(p.x) - .36) ** 2 + (p.y - ey + .36) ** 2) / .05) * .35 + math.exp(-(p.x ** 2 + (p.y - ey + .36) ** 2) / .02) * .4 * (p.z > 1.3) + math.exp(-(p.x / .22) ** 2 - ((p.y - MOUTH) / .07) ** 2) * .9 * (p.z > 1.0)
    return list(np.clip(c * np.array([1 + .08 * red, 1 - .24 * red, 1 - .18 * red]), 0, 1))
vn = [v.normal.copy() for v in low.vertices]; vc = [skin_color(v.co, v.normal) for v in low.vertices]
for t in low.loop_triangles: a, b, c = t.vertices; tri('skin', low.vertices[a].co, low.vertices[b].co, low.vertices[c].co, vc[a], vc[b], vc[c], (vn[a] + t.normal * .5).normalized(), (vn[b] + t.normal * .5).normalized(), (vn[c] + t.normal * .5).normalized())
for s in 'lr':
    c, r = eyes[s]; r *= 1.0; rows, n = 9, 12; look = Vector((0, -.05, 1)).normalized(); u = look.cross(Vector((0, 1, 0))).normalized(); w = u.cross(look)
    ring = lambda k: [c + (look * math.cos(k) + (u * math.cos(a) + w * math.sin(a)) * math.sin(k)) * r for a in [math.tau * i / n for i in range(n)]]
    steps = [0, .16, .44, .50, .9, 1.4, 1.9]; cols = [(.02, .03, .04), (.25, .95, .95), (.06, .30, .34), (.86, .84, .80), (.80, .76, .72), (.5, .45, .42)]
    for k in range(6):
        A, B = ring(steps[k]), ring(steps[k + 1])
        for i in range(n): j = (i + 1) % n; kind = 'gem' if k == 1 else 'eye'; tri(kind, A[i], A[j], B[j], cols[k]); tri(kind, A[i], B[j], B[i], cols[k])
def hit(a, y, mid=Vector((0, 0, .45))):
    d = Vector((math.sin(a), 0, math.cos(a))); p = skin.ray_cast(Vector((mid.x, y, mid.z)) + d * 3, -d, 4)[0]; return p
WHITE = [(.74, .73, .71), (.64, .63, .63), (.82, .81, .78), (.56, .55, .56)]
def lock(path, wide, thick, col=None, out=None):
    """A flat, tapering strand with a ridge, like carved wood."""
    col = col or random.choice(WHITE); rings = []
    for i, p in enumerate(path):
        d = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized(); o = (out(p) if out else Vector((p.x, 0, p.z - .45)).normalized()); side = d.cross(o).normalized(); o = side.cross(d).normalized(); t = i / (len(path) - 1)
        k = (.55 + .45 * min(1, t * 4)) * (1 - max(0, t - .45) / .55) ** .75 if i < len(path) - 1 else 0.02; rings.append([p - side * wide * k, p + o * thick * k, p + side * wide * k, p - o * thick * k * .6])
    for i in range(len(rings) - 1):
        t = i / len(rings); c = [x * (.78 + .3 * t) for x in col]
        for q in range(4): a, b, e, f = rings[i][q], rings[i][(q + 1) % 4], rings[i + 1][(q + 1) % 4], rings[i + 1][q]; s = .82 if q > 1 else 1; cc = [x * s * (1 if q else .93) for x in c]; tri('hair', a, e, b, cc); tri('hair', a, f, e, cc)
# Hair: starts high on the skull, follows it down, then falls to the shoulders.
HAIRLINE = ey + .62
for layer, (start, end, n, far) in enumerate([(top - .05, 4.9, 19, .06), (top - .32, 4.75, 21, .04), (ey + .55, 5.05, 19, .03)]):
    for k in range(n):
        a = math.pi + (k / (n - 1) * 2 - 1) * (2.02 if layer else 2.35) + random.uniform(-.05, .05); behind = abs(a - math.pi) < 1.5; y = start; path = []; r = 0; stop = end + random.uniform(-.25, .25) + (.35 if not behind else 0)
        while y > stop:
            p = hit(a, y) if y > ey - .75 else None; rr = math.hypot(p.x, p.z - .45) + far + .10 if p else r * .995
            if y < ey - .2: rr = max(rr, r * .985)
            r = max(rr, .2); sway = .07 * math.sin(y * 2.3 + k) * max(0, ey - y); path.append(Vector((math.sin(a) * r + sway, y, .45 + math.cos(a) * r))); y -= .17 if y > ey else .34
        path.insert(0, Vector((path[0].x * .25, top + .10 if layer == 0 else path[0].y + .1, .45 + (path[0].z - .45) * .25 if layer == 0 else path[0].z))) if layer == 0 else None
        lock(path, random.uniform(.17, .23), .09)
# A cap under it, so no skin shows through.
for t in low.loop_triangles:
    p = [low.vertices[i].co for i in t.vertices]; c = sum(p, Vector()) / 3; line = HAIRLINE if c.z > .75 else ey + .05 if c.z > .25 else ey - .7
    if c.y > line + .08: tri('hair', *[q + low.vertices[i].normal * .055 for q, i in zip(p, t.vertices)], (.50, .49, .50))
# Beard: rows from cheeks and chin, longest in the middle.
for row, (y0, span, n, length, lift) in enumerate([(MOUTH - .44, .95, 9, 1.75, .02), (MOUTH - .24, 1.25, 13, 1.45, .05), (MOUTH - .08, 1.42, 12, 1.02, .07)]):
    for k in range(n):
        u = k / (n - 1) * 2 - 1; a = u * span; y = y0 + .62 * abs(u) ** 2.2; p = hit(a, y)
        if p is None or (row == 2 and abs(u) < .22): continue
        o = Vector((math.sin(a), 0, math.cos(a))); long = length * (1 - .62 * abs(u) ** 1.4) * random.uniform(.88, 1.1); path = [p - o * .03 + Vector((0, .08, 0))]
        for i in range(1, 8): t = i / 7; q = p + o * (lift + .24 * math.sin(t * 2.5) * (1 - abs(u) * .6)) + Vector((-p.x * .55 * t, -long * t, -.05 * t + (0 if abs(u) < .5 else .28 * t))); q.x += .05 * math.sin(t * 5 + k); path.append(q)
        lock(path, random.uniform(.13, .18), .085)
for s in (-1, 1):
    for k in range(4): # Mustache.
        a0 = s * (.05 + .07 * k); p = hit(a0, MOUTH + .17); path = []
        for i in range(6): t = i / 5; path.append(Vector((p.x + s * (.42 - .07 * k) * t ** .9, p.y + .03 - (.62 - .05 * k) * t ** 1.7, p.z + .05 - .22 * t ** 1.5 + .02 * k)))
        lock(path, .075, .06, (.78, .77, .74), lambda q: Vector((q.x * .4, .25, 1)))
    for k in range(4): # Brows.
        x = s * (.13 + .115 * k); q = skin.ray_cast(Vector((x, ey + .20 + .03 * k, 4)), Vector((0, 0, -1)), 6)[0]
        if q: lock([q + Vector((0, -.02, .0)), q + Vector((s * .05, .05, .07)), q + Vector((s * .14, .075, .08)), q + Vector((s * .25, .03, .02))], .055, .045, (.66, .65, .64), lambda w: Vector((0, .1, 1)))
# Circlet: a gold band over the hair, higher in front, with a stone.
def band(a, y): p = hit(a, y); f = max(0, math.cos(a)); return math.hypot(p.x, p.z - .45) + .05 + .19 * (1 - f ** .8)
n = 28; rings = []
for i in range(n):
    a = math.tau * i / n; f = max(0, math.cos(a)); y = ey + .50 + .07 * f; h = .055 + .085 * max(0, math.cos(a)) ** 14; r = band(a, y); d = Vector((math.sin(a), 0, math.cos(a))); c = Vector((0, y, .45)); rings.append([c + d * r + Vector((0, -h, 0)), c + d * (r + .05), c + d * (r - .01) + Vector((0, h + .05 * f, 0)), c + d * (r - .05)])
for i in range(n):
    for q in range(4): a, b, e, f = rings[i][q], rings[i][(q + 1) % 4], rings[(i + 1) % n][(q + 1) % 4], rings[(i + 1) % n][q]; col = [(.86, .62, .25), (.95, .74, .34), (.6, .42, .16), (.5, .34, .12)][q]; tri('gold', a, e, b, col); tri('gold', a, f, e, col)
c = (rings[0][1] + rings[0][2]) / 2 + Vector((0, 0, .03)); ring = [c + Vector((math.cos(a) * .065, math.sin(a) * .10, 0)) for a in [math.tau * i / 6 for i in range(6)]]
for i in range(6): tri('gem', c + Vector((0, 0, .06)), ring[i], ring[(i + 1) % 6], (.25, .95, .85))
# To the game's size: yards, chin just above the robe.
S = .116; move = lambda p: [p[0] * S, 1.843 + (p[1] - top) * S, (p[2] - .45) * S + .012]
data = {}
for k, ts in parts.items(): data[k] = [[round(x, 4) for x in move(v[:3]) + v[3:6]] + [round(float(x), 3) for x in v[6:]] for t in ts for v in t]; print(k, len(ts))
json.dump(data, open(OUT, 'w'))
if len(sys.argv) > 3 and sys.argv[3] != '-':
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    for k, vs in data.items():
        me = bpy.data.meshes.new(k); me.from_pydata([(v[0], -v[2], v[1]) for v in vs], [], [(i, i + 1, i + 2) for i in range(0, len(vs), 3)]); ca = me.color_attributes.new('c', 'FLOAT_COLOR', 'POINT')
        for i, v in enumerate(vs): ca.data[i].color = [x ** 2.0 for x in v[6:]] + [1]
        mt = bpy.data.materials.new(k); mt.use_nodes = True; nt = mt.node_tree; at = nt.nodes.new('ShaderNodeVertexColor'); at.layer_name = 'c'; nt.links.new(at.outputs[0], nt.nodes['Principled BSDF'].inputs['Base Color']); nt.nodes['Principled BSDF'].inputs['Roughness'].default_value = .8; me.materials.append(mt); o = bpy.data.objects.new(k, me); bpy.context.collection.objects.link(o)
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 12; sc.cycles.use_denoising = False; sc.render.resolution_x = 420; sc.render.resolution_y = 560; w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.5, .6, .75, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .8; sc.view_settings.view_transform = 'Standard'
    sun = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); sun.data.energy = 3; sun.rotation_euler = (.9, 0, .6); bpy.context.collection.objects.link(sun); cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); cam.data.lens = 70; bpy.context.collection.objects.link(cam); sc.camera = cam
    for i, a in enumerate([0, .7, 1.57, 3.14]):
        cam.location = (math.sin(a) * 1.15, -math.cos(a) * 1.15, 1.72); cam.rotation_euler = (1.53, 0, a); sc.render.filepath = f'{sys.argv[3]}{i}.png'; bpy.ops.render.render(write_still=True)
