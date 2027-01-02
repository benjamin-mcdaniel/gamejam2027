"""Bakes the raider: simplifies the free animated body, adds armor, and records its motions frame by frame.
Needs the bpy package. Writes godot/raider/raider.json and moves.bin, which tools/pack_raider.gd turns into game files."""
import bpy, json, math, struct, sys
from mathutils import Vector, Matrix
root = sys.argv[1]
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
    v.co += v.normal * k
d = body.modifiers.new('less', 'DECIMATE'); d.ratio = 430 / len(body.data.polygons)
d.use_collapse_triangulate = True
bpy.ops.object.modifier_move_to_index(modifier='less', index=0); bpy.ops.object.modifier_apply(modifier='less')
print('body triangles', len(body.data.polygons))
SKIN, IRON, LEATHER, CLOTH, BONE, EYE = (.47,.52,.33), (.40,.39,.42), (.36,.24,.16), (.45,.17,.14), (.80,.74,.60), (1.0,.55,.15)
faces = []  # (three vertex refs, color). A ref is ('b', index) or ('g', bone, rest position).
def body_color(p):
    b = [main_bone(body.data.vertices[i]) for i in p.vertices]; b = max(set(b), key=b.count); c = p.center
    if 'head' in b or 'neck' in b: return SKIN
    if 'hand' in b or 'f_' in b or 'thumb' in b or 'forearm' in b: return LEATHER if abs(c.x) < .68 and 'forearm' in b else SKIN
    if 'upper_arm' in b: return SKIN
    if 'foot' in b or 'toe' in b or 'shin' in b: return LEATHER
    if 'thigh' in b: return (.30,.24,.21)
    return IRON if c.z > 1.12 else LEATHER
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
m = Vector((0, .0, 1.72)); a = ring((0, .0, 1.66), .155, 7, sq=(1, 1.12)); b = ring((0, .01, 1.79), .14, 7, sq=(1, 1.12)); tube(H, a, b, IRON, m); cone(H, b, Vector((0, .02, 1.90)), IRON, m)
for s in (-1, 1):
    q = Vector((s * .17, 0, 1.78)); r0 = ring((s * .12, 0, 1.76), .045, 4, 'x'); r1 = ring((s * .25, -.01, 1.82), .034, 4, 'x'); tube(H, r0, r1, BONE, Vector((s * .18, 0, 1.79))); cone(H, r1, Vector((s * .31, -.05, 1.99)), BONE, Vector((s * .26, -.02, 1.86)))
    tri(H, Vector((s * .035, -.172, 1.645)), Vector((s * .085, -.160, 1.655)), Vector((s * .055, -.172, 1.625)), EYE, Vector((0, 0, 1.64)))
    cone(H, ring((s * .05, -.135, 1.555), .018, 3), Vector((s * .055, -.165, 1.625)), BONE, Vector((s * .05, -.14, 1.57)))
    U = 'DEF-upper_arm.' + ('L' if s > 0 else 'R'); c = Vector((s * .25, .07, 1.42)); lo = ring((s * .25, .07, 1.44), .17, 6); cone(U, lo, Vector((s * .25, .07, 1.60)), IRON, c); cone(U, ring((s * .30, .07, 1.53), .035, 4), Vector((s * .36, .07, 1.70)), BONE, Vector((s * .30, .07, 1.55)))
h = Vector((0, .03, .9)); tube('DEF-hips', ring((0, .03, 1.02), .20, 8, sq=(1, .8)), ring((0, .03, .94), .215, 8, sq=(1, .8)), LEATHER, h)
for y, col in ((-.155, CLOTH), (.215, CLOTH)):
    p = [Vector((-.11, y, .97)), Vector((.11, y, .97)), Vector((.09, y * 1.25, .58)), Vector((-.09, y * 1.25, .62))]
    for o in (Vector((0, 9, .8)), Vector((0, -9, .8))): tri('DEF-hips', p[0], p[1], p[2], col, o); tri('DEF-hips', p[0], p[2], p[3], col, o)
# Axe in the right fist. In the rest pose the fist's grip points forward (-y).
R = 'DEF-hand.R'; x, z = -.845, 1.40; c = Vector((x, -.2, z)); lo = ring((x, .28, z), .018, 4, 'y'); hi = ring((x, -.62, z), .018, 4, 'y'); tube(R, lo, hi, LEATHER, c)
bl = [Vector((x, -.44, z - .03)), Vector((x, -.60, z - .03)), Vector((x, -.68, z - .24)), Vector((x, -.36, z - .24))]; g = Vector((x, -.52, z - .12))
for dx in (-.02, .02):
    e = Vector((x + dx, -.52, z - .10)); o = Vector((x - dx * 9, -.52, z - .12))
    for i in range(4): tri(R, bl[i], bl[(i + 1) % 4], e, IRON, o)
print('triangles', len(faces))
# Record.
clips = [('run', 'Sprint_Loop', 16), ('idle', 'Sword_Idle', 16), ('strike', 'Sword_Attack', 22), ('flung', 'Jump_Loop', 8), ('walk', 'Walk_Loop', 20), ('sit', 'Sitting_Idle_Loop', 14), ('work', 'Fixing_Kneeling', 26), ('talk', 'Idle_Talking_Loop', 22), ('dance', 'Dance_Loop', 16), ('side', 'Jog_Fwd_Loop', 14)]
def aim(bone, child, way):
    p = rig.pose.bones[bone]; c = rig.pose.bones[child]; now = (c.matrix.translation - p.matrix.translation).normalized(); m = p.matrix.copy(); t = m.translation.copy(); m = now.rotation_difference(way.normalized()).to_matrix().to_4x4() @ m; m.translation = t; p.matrix = m; bpy.context.view_layer.update()
def sidestep():
    '''The forward swing of each leg turned to the side, the body still facing ahead. Blender: x side, -y ahead, z up.'''
    for s, k in (('L', 1), ('R', -1)):
        th, sh, ft = (rig.pose.bones[f'DEF-{n}.{s}'] for n in ('thigh', 'shin', 'foot')); a, kn, f = (x.matrix.translation.copy() for x in (th, sh, ft)); keep = ft.matrix.to_3x3().copy()
        goal = Vector((k * .10 + (-(f.y - a.y) - .10) * .62, a.y + .02 - k * .07, f.z)); l1, l2 = (kn - a).length, (f - kn).length; to = goal - a; d = min(to.length, l1 + l2 - .005); to.normalize(); al = (l1 * l1 - l2 * l2 + d * d) / (2 * d); o = math.sqrt(max(0, l1 * l1 - al * al)); pole = Vector((k * .15, -1, 0)); pole = (pole - to * pole.dot(to)).normalized(); mid = a + to * al + pole * o
        aim(th.name, sh.name, mid - a); aim(sh.name, ft.name, goal - rig.pose.bones[sh.name].matrix.translation)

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
        dg = bpy.context.evaluated_depsgraph_get(); ev = body.evaluated_get(dg); me = ev.to_mesh(); mw = body.matrix_world
        move = {b: rig.pose.bones[b].matrix @ rest[b].inverted() for b in {r[1] for fc in faces for r in fc[0] if r[0] == 'g'}}
        for fc in faces:
            for r in fc[0]:
                p = mw @ me.vertices[r[1]].co if r[0] == 'b' else rig.matrix_world @ (move[r[1]] @ r[2])
                out += struct.pack('<4e', p.x, p.z, -p.y, 1.0)   # To y up.
        ev.to_mesh_clear()
    info.append([name, row, n, (f1 - f0) / scene.render.fps]); row += n
json.dump({'vertices': len(faces) * 3, 'frames': row, 'clips': info, 'colors': [list(c) for _, c in faces]}, open(root + '/godot/raider/raider.json', 'w'))
open(root + '/godot/raider/moves.bin', 'wb').write(out); print(info, len(out))
