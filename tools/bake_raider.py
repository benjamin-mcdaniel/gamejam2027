"""Bakes one kind of enemy, such as forest0. The land gives the look, the number the role: 0 melee, 1 archer, 2 heavy.
python3 tools/bake_raider.py . forest0
It simplifies the free animated body, adds armor, and records its motions frame by frame.
Needs the bpy package. Writes godot/raider/forest0.json and .bin, which tools/pack_raider.gd turns into game files."""
import bpy, json, math, struct, sys
from mathutils import Vector, Matrix
root = sys.argv[1]; kind = sys.argv[2]; LAND, ROLE = kind[:-1], int(kind[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=root + '/godot/model/AnimationLibrary_Godot_Standard.gltf')
rig = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); body = bpy.data.objects['Mannequin']
bpy.data.objects.remove(bpy.data.objects['Icosphere'])
bpy.context.view_layer.objects.active = body
for m in list(body.modifiers):
    if m.type != 'ARMATURE': body.modifiers.remove(m)
# Heavier build: push the surface outward, more at the shoulders and arms.
names = {g.index: g.name for g in body.vertex_groups}
def main_bone(v): return names[max(v.groups, key=lambda g: g.weight).group] if v.groups else 'DEF-hips'
body.data.calc_loop_triangles()
for v in body.data.vertices:
    b = main_bone(v); k = 0.045 if 'arm' in b else 0.035 if 'spine' in b or 'shoulder' in b else 0.025 if 'thigh' in b or 'shin' in b else 0.0
    k *= (0.5 if LAND == 'cursed' else 0.8 if LAND == 'plains' else 1.0) * (0.6 if ROLE == 1 else 2.5 if ROLE == 2 else 1.0)
    v.co += v.normal * k
d = body.modifiers.new('less', 'DECIMATE'); d.ratio = 430 / len(body.data.polygons)
d.use_collapse_triangulate = True
bpy.ops.object.modifier_move_to_index(modifier='less', index=0); bpy.ops.object.modifier_apply(modifier='less')
print('body triangles', len(body.data.polygons))
SKIN, IRON, LEATHER, CLOTH, BONE, EYE = {
    'forest': ((.47,.52,.33), (.40,.39,.42), (.36,.24,.16), (.45,.17,.14), (.80,.74,.60), (1.0,.55,.15)),
    'plains': ((.66,.47,.27), (.58,.44,.24), (.44,.31,.19), (.16,.42,.44), (.88,.82,.68), (1.0,.85,.20)),
    'cursed': ((.66,.68,.62), (.26,.28,.33), (.20,.17,.22), (.25,.16,.36), (.78,.76,.66), (1.0,.40,.95))}[LAND]
faces = []  # (three vertex refs, color). A ref is ('b', index) or ('g', bone, rest position).
def body_color(p):
    b = [main_bone(body.data.vertices[i]) for i in p.vertices]; b = max(set(b), key=b.count); c = p.center
    if 'head' in b or 'neck' in b: return SKIN
    if 'hand' in b or 'f_' in b or 'thumb' in b or 'forearm' in b: return LEATHER if abs(c.x) < .68 and 'forearm' in b else SKIN
    if 'upper_arm' in b: return SKIN
    if 'foot' in b or 'toe' in b or 'shin' in b: return LEATHER
    if 'thigh' in b: return (.30,.24,.21)
    return (IRON if ROLE != 1 else CLOTH) if c.z > 1.12 else LEATHER
for p in body.data.polygons: faces.append(([('b', i) for i in p.vertices], body_color(p)))
# Blender is z up and the body looks toward -y.
def ring(c, r, n, axis='z', sq=(1, 1), turn=0):
    o = []
    for i in range(n):
        a = math.tau * i / n + turn; u, v = math.cos(a) * r * sq[0], math.sin(a) * r * sq[1]
        o.append(Vector(c) + (Vector((u, v, 0)) if axis == 'z' else Vector((0, u, v)) if axis == 'x' else Vector((u, 0, v))))
    return o
def tri(bone, a, b, c, col, mid):
    n = (b - a).cross(c - a)
    if n.dot((a + b + c) / 3 - mid) < 0: b, c = c, b
    faces.append(([('g', bone, a), ('g', bone, b), ('g', bone, c)], col))
def tube(bone, lo, hi, col, mid):
    for i in range(len(lo)):
        j = (i + 1) % len(lo); tri(bone, lo[i], lo[j], hi[i], col, mid); tri(bone, lo[j], hi[j], hi[i], col, mid)
def cone(bone, lo, tip, col, mid):
    for i in range(len(lo)): tri(bone, lo[i], lo[(i + 1) % len(lo)], tip, col, mid)
H = 'DEF-head'
def eyes():
    for s in (-1, 1): tri(H, Vector((s * .035, -.172, 1.645)), Vector((s * .085, -.160, 1.655)), Vector((s * .055, -.172, 1.625)), EYE, Vector((0, 0, 1.64)))
def pads(col, tip):
    for s in (-1, 1):
        U = 'DEF-upper_arm.' + ('L' if s > 0 else 'R'); c = Vector((s * .25, .07, 1.42)); w = .17 if ROLE != 2 else .25; cone(U, ring((s * .25, .07, 1.44), w, 6), Vector((s * .25, .07, 1.60)), col, c)
        if tip: cone(U, ring((s * .30, .07, 1.53), .035, 4), Vector((s * .36, .07, 1.70 if ROLE != 2 else 1.86)), BONE, Vector((s * .30, .07, 1.55)))
def hood(col):
    m = Vector((0, .02, 1.66)); a = ring((0, .03, 1.47), .19, 8, sq=(1, 1.0)); b = ring((0, .035, 1.66), .165, 8, sq=(1, 1.1)); c = ring((0, .05, 1.79), .12, 8); tube(H, a, b, col, m); tube(H, b, c, col, m); cone(H, c, Vector((0, .13, 1.88)), col, m)
    p = [Vector((-.10, -.155, 1.56)), Vector((.10, -.155, 1.56)), Vector((.085, -.150, 1.74)), Vector((-.085, -.150, 1.74))]; dark = (.07, .05, .07); tri(H, p[0], p[1], p[2], dark, Vector((0, .3, 1.65))); tri(H, p[0], p[2], p[3], dark, Vector((0, .3, 1.65)))
    for s in (-1, 1): tri(H, Vector((s * .025, -.162, 1.655)), Vector((s * .075, -.160, 1.675)), Vector((s * .050, -.162, 1.635)), EYE, Vector((0, .3, 1.65)))
if LAND == 'forest' and ROLE != 1:
    m = Vector((0, .0, 1.72)); a = ring((0, .0, 1.66), .155, 7, sq=(1, 1.12)); b = ring((0, .01, 1.79), .14, 7, sq=(1, 1.12)); tube(H, a, b, IRON, m); cone(H, b, Vector((0, .02, 1.90)), IRON, m); eyes(); big = 1.0 if ROLE == 0 else 1.5
    for s in (-1, 1):
        q = Vector((s * .17, 0, 1.78)); r0 = ring((s * .12, 0, 1.76), .045 * big, 4, 'x'); r1 = ring((s * .25 * big, -.01, 1.82), .034 * big, 4, 'x'); tube(H, r0, r1, BONE, Vector((s * .18, 0, 1.79))); cone(H, r1, Vector((s * .31 * big, -.05, 1.99 * (1 if ROLE == 0 else 1.04))), BONE, Vector((s * .26, -.02, 1.86)))
        cone(H, ring((s * .05, -.135, 1.555), .018, 3), Vector((s * .055, -.165, 1.625)), BONE, Vector((s * .05, -.14, 1.57)))
    pads(IRON, True)
elif LAND == 'forest': hood((.27, .32, .18)); pads(LEATHER, False)
elif LAND == 'plains':
    # A jackal: long snout, tall ears, a mane down the neck.
    eyes(); m = Vector((0, -.15, 1.60)); a = ring((0, -.10, 1.61), .085, 6, 'y'); b = ring((0, -.25, 1.585), .045, 6, 'y'); tube(H, a, b, SKIN, m); cone(H, b, Vector((0, -.31, 1.59)), (.14, .10, .09), m)
    for s in (-1, 1): c = Vector((s * .09, .03, 1.80)); cone(H, ring((s * .085, .02, 1.74), .055, 4, sq=(1, .6)), Vector((s * .125, .05, 2.03)), SKIN, c)
    for k in range(5): z = 1.84 - k * .10; y = .10 + k * .012; cone(H if k < 3 else 'DEF-spine.003', ring((0, y, z), .05 + .01 * k, 4, sq=(.5, 1)), Vector((0, y + .17, z + .07)), (.25, .15, .10), Vector((0, y, z)))
    if ROLE == 2: m = Vector((0, 0, 1.72)); a = ring((0, .02, 1.70), .165, 7, sq=(1, 1.1)); b = ring((0, .02, 1.77), .15, 7, sq=(1, 1.1)); tube(H, a, b, IRON, m)
    pads(IRON if ROLE != 1 else CLOTH, ROLE == 2)
else:
    hood(CLOTH); pads(CLOTH if ROLE != 2 else IRON, ROLE == 2)
    for k in range(4): a = k * 1.2 - 1.8; p = Vector((math.sin(a) * .19, math.cos(a) * .15 + .04, 1.02)); q = p + Vector((math.sin(a) * .10, math.cos(a) * .12, -.55)); w = Vector((math.cos(a), -math.sin(a), 0)) * .09; [tri('DEF-hips', p - w, p + w, q, CLOTH, Vector((math.sin(a) * o, math.cos(a) * o, .7))) for o in (9, -9)]
    if ROLE == 2:
        for s in (-1, 1): # Antlers.
            r0 = ring((s * .08, .03, 1.80), .03, 4); r1 = ring((s * .27, .05, 2.02), .022, 4); tube(H, r0, r1, BONE, Vector((s * .17, .04, 1.9))); cone(H, r1, Vector((s * .22, .02, 2.32)), BONE, Vector((s * .25, .04, 2.1))); cone(H, r1, Vector((s * .48, 0, 2.16)), BONE, Vector((s * .33, .03, 2.07))); cone(H, ring((s * .18, .04, 1.92), .02, 3), Vector((s * .16, -.10, 2.12)), BONE, Vector((s * .17, 0, 1.97)))
h = Vector((0, .03, .9)); tube('DEF-hips', ring((0, .03, 1.02), .20, 8, sq=(1, .8)), ring((0, .03, .94), .215, 8, sq=(1, .8)), LEATHER, h)
for y, col in ((-.155, CLOTH), (.215, CLOTH)):
    p = [Vector((-.11, y, .97)), Vector((.11, y, .97)), Vector((.09, y * 1.25, .58)), Vector((-.09, y * 1.25, .62))]
    for o in (Vector((0, 9, .8)), Vector((0, -9, .8))): tri('DEF-hips', p[0], p[1], p[2], col, o); tri('DEF-hips', p[0], p[2], p[3], col, o)
# Axe in the right fist. In the rest pose the fist's grip points forward (-y).
R = 'DEF-hand.R'; x, z = -.845, 1.40; c = Vector((x, -.2, z))
if ROLE == 0 and LAND == 'forest':
    lo = ring((x, .28, z), .018, 4, 'y'); hi = ring((x, -.62, z), .018, 4, 'y'); tube(R, lo, hi, LEATHER, c)
    bl = [Vector((x, -.44, z - .03)), Vector((x, -.60, z - .03)), Vector((x, -.68, z - .24)), Vector((x, -.36, z - .24))]; g = Vector((x, -.52, z - .12))
    for dx in (-.02, .02):
        e = Vector((x + dx, -.52, z - .10)); o = Vector((x - dx * 9, -.52, z - .12))
        for i in range(4): tri(R, bl[i], bl[(i + 1) % 4], e, IRON, o)
elif ROLE == 0 and LAND == 'plains': # Spear.
    lo = ring((x, .75, z), .016, 4, 'y'); hi = ring((x, -1.05, z), .016, 4, 'y'); tube(R, lo, hi, LEATHER, c); t = ring((x, -1.05, z), .055, 4, 'y', sq=(.35, 1)); cone(R, t, Vector((x, -1.42, z)), BONE, Vector((x, -1.1, z))); cone(R, t, Vector((x, -.98, z)), BONE, Vector((x, -1.1, z))); cone(R, ring((x, -.95, z), .05, 5, 'y'), Vector((x, -.80, z - .05)), CLOTH, Vector((x, -.9, z)))
elif ROLE == 0: # A crooked blade.
    lo = ring((x, .10, z), .018, 4, 'y'); hi = ring((x, -.12, z), .018, 4, 'y'); tube(R, lo, hi, LEATHER, c); p = [Vector((x, -.12, z + .02)), Vector((x, -.45, z + .03)), Vector((x, -.72, z - .02)), Vector((x, -.95, z - .16)), Vector((x, -.70, z - .12)), Vector((x, -.42, z - .07)), Vector((x, -.12, z - .05))]
    for o in (9, -9):
        for k in range(1, 6): tri(R, p[0] if k > 4 else p[k - 1] if k < 3 else p[k], p[k] if k < 3 else p[k + 1], p[6 - k] if k < 3 else p[2], (.58, .60, .68), Vector((x + o, -.5, z)))
elif ROLE == 1: # Bow in the left fist, arrows on the back.
    L = 'DEF-hand.L'; pts = [Vector((-x + .02, -.72, z)), Vector((-x - .05 + .15, -.42, z)), Vector((-x + .13, 0, z)), Vector((-x + .10, .42, z)), Vector((-x + .02, .72, z))]
    for a, b in zip(pts, pts[1:]): q = (a + b) / 2; tube(L, ring(a, .022, 4, 'y'), ring(b, .022, 4, 'y'), LEATHER if LAND != 'cursed' else BONE, q)
    tube(L, ring(pts[0], .005, 3, 'y'), ring(pts[-1], .005, 3, 'y'), BONE, (pts[0] + pts[-1]) / 2)
    S = 'DEF-spine.003'; m = Vector((-.05, .24, 1.28)); tube(S, ring((.06, .22, 1.08), .05, 6), ring((-.12, .24, 1.50), .06, 6), LEATHER, m)
    for k in range(3): p = Vector((-.12 + (k - 1) * .03, .24, 1.50)); cone(S, ring(p, .018, 3), p + Vector((-.05, .01, .16)), CLOTH, p)
else: # Two hands full: a club, a hammer, a slab of iron.
    lo = ring((x, .45, z), .026, 5, 'y'); hi = ring((x, -.78, z), .034, 5, 'y'); tube(R, lo, hi, LEATHER, c); g = Vector((x, -.85, z)); w = .17
    if LAND == 'forest':
        a = ring((x, -.45, z), .05, 7, 'y'); b = ring((x, -.95, z), .13, 7, 'y'); tube(R, a, b, (.33, .23, .15), g); cone(R, b, Vector((x, -1.03, z)), (.40, .29, .19), g)
        for k in range(6): a = k * 1.05; o = Vector((math.cos(a), 0, math.sin(a))); p = Vector((x, -.62 - .05 * k, z)) + o * .09; cone(R, ring(p, .022, 3, 'y'), p + o * .12, BONE, p)
    else:
        v = [Vector((x + dx * (.10 if LAND == 'plains' else .035), -.85 + dy * (.13 if LAND == 'plains' else .30), z + dz * (.24 if LAND == 'plains' else .17))) for dx in (-1, 1) for dy in (-1, 1) for dz in (-1, 1)]
        for f in ((0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)): tri(R, v[f[0]], v[f[1]], v[f[2]], IRON, g); tri(R, v[f[0]], v[f[2]], v[f[3]], IRON, g)
print('triangles', len(faces))
# Record.
clips = [('run', 'Sprint_Loop', 16), ('idle', 'Sword_Idle', 16), ('strike', 'Sword_Idle' if ROLE == 1 else 'Sword_Attack', 22), ('flung', 'Jump_Loop', 8), ('walk', 'Walk_Loop', 20), ('sit', 'Sitting_Idle_Loop', 14), ('work', 'Fixing_Kneeling', 26), ('talk', 'Idle_Talking_Loop', 22), ('dance', 'Dance_Loop', 16), ('side', 'Jog_Fwd_Loop', 14)]
def aim(bone, child, way):
    p = rig.pose.bones[bone]; c = rig.pose.bones[child]; now = (c.matrix.translation - p.matrix.translation).normalized(); m = p.matrix.copy(); t = m.translation.copy(); m = now.rotation_difference(way.normalized()).to_matrix().to_4x4() @ m; m.translation = t; p.matrix = m; bpy.context.view_layer.update()
def sidestep():
    '''The forward swing of each leg turned to the side, the body still facing ahead. Blender: x side, -y ahead, z up.'''
    for s, k in (('L', 1), ('R', -1)):
        th, sh, ft = (rig.pose.bones[f'DEF-{n}.{s}'] for n in ('thigh', 'shin', 'foot')); a, kn, f = (x.matrix.translation.copy() for x in (th, sh, ft)); keep = ft.matrix.to_3x3().copy()
        goal = Vector((k * .10 + (-(f.y - a.y) - .10) * .62, a.y + .02 - k * .07, f.z)); l1, l2 = (kn - a).length, (f - kn).length; to = goal - a; d = min(to.length, l1 + l2 - .005); to.normalize(); al = (l1 * l1 - l2 * l2 + d * d) / (2 * d); o = math.sqrt(max(0, l1 * l1 - al * al)); pole = Vector((k * .15, -1, 0)); pole = (pole - to * pole.dot(to)).normalized(); mid = a + to * al + pole * o
        aim(th.name, sh.name, mid - a); aim(sh.name, ft.name, goal - rig.pose.bones[sh.name].matrix.translation)

def draw_bow(t):
    '''Left arm straight ahead, right hand pulled back to the chin, then let go.'''
    pull = min(1, t / .6) if t < .66 else max(0, 1 - (t - .66) / .08); aim('DEF-upper_arm.L', 'DEF-forearm.L', Vector((.10, -1, .06))); aim('DEF-forearm.L', 'DEF-hand.L', Vector((-.06, -1, .06)))
    h = rig.pose.bones['DEF-hand.L']; at = h.matrix.translation.copy(); m = (Matrix(((0, 0, -1), (-1, 0, 0), (0, 1, 0))).transposed() if False else Matrix(((0, 0, 1), (-1, 0, 0), (0, -1, 0)))).to_4x4() @ rest[h.name]; m.translation = at; h.matrix = m; bpy.context.view_layer.update()
    sh = rig.pose.bones['DEF-upper_arm.R'].matrix.translation.copy(); goal = Vector((.02, -.55, 1.44)).lerp(Vector((-.10, -.14, 1.52)), pull); l1 = (rig.pose.bones['DEF-forearm.R'].matrix.translation - sh).length; l2 = (rig.pose.bones['DEF-hand.R'].matrix.translation - rig.pose.bones['DEF-forearm.R'].matrix.translation).length
    to = goal - sh; d = min(to.length, l1 + l2 - .005); to.normalize(); al = (l1 * l1 - l2 * l2 + d * d) / (2 * d); o = math.sqrt(max(0, l1 * l1 - al * al)); pole = Vector((-1, .3, .2)); pole = (pole - to * pole.dot(to)).normalized(); mid = sh + to * al + pole * o
    aim('DEF-upper_arm.R', 'DEF-forearm.R', mid - sh); aim('DEF-forearm.R', 'DEF-hand.R', goal - mid)

scene = bpy.context.scene; rest = {b.name: b.bone.matrix_local.copy() for b in rig.pose.bones}; out = bytearray(); info = []; row = 0
if not rig.animation_data: rig.animation_data_create()
for t in rig.animation_data.nla_tracks: t.mute = True
for name, act, n in clips:
    a = bpy.data.actions.get(act) or bpy.data.actions.get(act.replace('_Loop', '')) or bpy.data.actions[act + '_Loop']; rig.animation_data.action = a
    try: rig.animation_data.action_slot = a.slots[0]
    except Exception as e: print('slot', e)
    f0, f1 = a.frame_range
    for f in range(n):
        t = f0 + (f1 - f0) * f / n; scene.frame_set(int(t), subframe=t - int(t))
        if name == 'side': sidestep()
        if name == 'strike' and ROLE == 1: draw_bow(f / n)
        dg = bpy.context.evaluated_depsgraph_get(); ev = body.evaluated_get(dg); me = ev.to_mesh(); mw = body.matrix_world
        move = {b: rig.pose.bones[b].matrix @ rest[b].inverted() for b in {r[1] for fc in faces for r in fc[0] if r[0] == 'g'}}
        for fc in faces:
            for r in fc[0]:
                p = mw @ me.vertices[r[1]].co if r[0] == 'b' else rig.matrix_world @ (move[r[1]] @ r[2])
                out += struct.pack('<4e', p.x, p.z, -p.y, 1.0)   # To y up.
        ev.to_mesh_clear()
    info.append([name, row, n, (f1 - f0) / scene.render.fps]); row += n
json.dump({'vertices': len(faces) * 3, 'frames': row, 'clips': info, 'colors': [list(c) for _, c in faces]}, open(root + f'/godot/raider/{kind}.json', 'w'))
open(root + f'/godot/raider/{kind}.bin', 'wb').write(out); print(info, len(out))
