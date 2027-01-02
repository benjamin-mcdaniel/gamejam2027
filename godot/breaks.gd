class_name Breaks
extends Node3D
## What you can knock down (D-97, D-98): trees, brambles and the things that stand in camps.

signal heard(sound: String, at: Vector3, loud: float)
const TREE := 90.0            ## Three times what a raider takes, for a full-grown tree.
const WOOD := Color(0.42, 0.29, 0.20)
var land: Land
var crowd: Crowd
var dust: Dust
var spoils: Spoils
var all := {}                  ## By area of 8 yards: things that can break.
var falling: Array[Dictionary] = []
var logs: Array[Dictionary] = []   ## Wood lying about.
var rng := RandomNumberGenerator.new()
var _mat := ShaderMaterial.new()
var _log: ArrayMesh
var _stumps := {}

func setup(l: Land, c: Crowd, d: Dust, s: Spoils) -> void:
	land = l; crowd = c; dust = d; spoils = s; rng.seed = 4; _mat.shader = load("res://plant.gdshader")
	var k := Shape.new(); k.st = SurfaceTool.new(); k.st.begin(Mesh.PRIMITIVE_TRIANGLES); k._limb(Vector3(-0.55, 0.16, 0), Vector3(0.55, 0.16, 0), 0.17, 0.15, WOOD, 7)
	for e: float in [-1.0, 1.0]: k._limb(Vector3(e * 0.55, 0.16, 0), Vector3(e * 0.56, 0.16, 0), 0.155, 0.0, Color(0.72, 0.56, 0.38), 7)
	_log = k.st.commit()

func add(t: Dictionary) -> void:
	var c := Vector2i(floori(t.at.x / 8.0), floori(t.at.z / 8.0))
	if not all.has(c): all[c] = []
	all[c].append(t); t.cell = c

## Things whose edge lies within reach of a place.
func near(p: Vector3, reach: float) -> Array:
	var out := []; var n := ceili((reach + 3.0) / 8.0); var c := Vector2i(floori(p.x / 8.0), floori(p.z / 8.0))
	for a in range(-n, n + 1): for b in range(-n, n + 1): for t: Dictionary in all.get(c + Vector2i(a, b), []): if Vector2(t.at.x - p.x, t.at.z - p.z).length() < reach + t.r and p.y > t.at.y - 2.0 - reach and p.y < t.at.y + t.high + reach: out.append(t)
	return out

## A missile at a spot. touching: it already ran into a trunk. True if it stops here.
func shot(p: Vector3, damage: float, touching: bool) -> bool:
	var out := false
	for t in near(p, 0.35): if t.kind != "tree" or touching: harm(t, damage, Vector3(t.at.x - p.x, 0, t.at.z - p.z).normalized()); out = true
	return out

func area(p: Vector3, reach: float, damage: float) -> void: for t in near(p, reach): harm(t, damage, Vector3(t.at.x - p.x, 0, t.at.z - p.z).normalized())

func harm(t: Dictionary, damage: float, way: Vector3) -> void:
	if t.hp <= 0.0: return
	t.hp -= damage; var mid: Vector3 = t.at + Vector3.UP * minf(1.4, t.high * 0.5)
	if t.hp > 0.0: dust.puff(mid, 2, 0.6, WOOD.lightened(0.2), 0.35); heard.emit("crack", mid, 0.6); return
	_gone(t)
	match t.kind:
		"tree": _fell(t, way)
		"bramble": dust.leaves(mid, 22, t.r * 0.6, Color(0.30, 0.17, 0.14)); heard.emit("crack", mid, 0.7)
		_: _rubble(t)

func _gone(t: Dictionary) -> void:
	t.hp = 0.0; all[t.cell].erase(t)
	for w: Array in t.get("refs", []): (w[0] as MultiMesh).set_instance_transform(w[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -60, 0)))
	if t.has("node"): t.node.hide()
	land.remove_at(t.at.x, t.at.z)

func _stump(t: Dictionary) -> void:
	var k := clampi(roundi(t.trunk * 4.0), 1, 14)
	if not _stumps.has(k):
		var s := Shape.new(); s.st = SurfaceTool.new(); s.st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := k / 4.0; s._limb(Vector3(0, -0.8, 0), Vector3(0, 0.35, 0), r * 1.35, r * 1.02, WOOD, 9); s._limb(Vector3(0, 0.35, 0), Vector3(0.05 * r, 0.62, 0), r * 1.02, r * 0.92, WOOD, 9); s._limb(Vector3(0.05 * r, 0.62, 0), Vector3(0.1 * r, 0.70, 0), r * 0.92, r * 0.5, Color(0.74, 0.58, 0.38), 9); s._limb(Vector3(0.1 * r, 0.70, 0), Vector3(0.1 * r, 0.66, 0), r * 0.5, 0.0, Color(0.64, 0.47, 0.30), 9); _stumps[k] = s.st.commit()
	var n := MeshInstance3D.new(); n.mesh = _stumps[k]; n.material_override = _mat; n.position = t.at; n.rotation.y = rng.randf() * TAU; n.visibility_range_end = 110.0; add_child(n)

func _copy(t: Dictionary) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = Kit.mesh(t.mesh, 1); mm.instance_count = 1; mm.set_instance_transform(0, Transform3D(t.basis, Vector3.DOWN * t.sink)); mm.set_instance_custom_data(0, Color(t.tint.r, t.tint.g, t.tint.b, 0.0))
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.position = t.at; add_child(n); return n

func _fell(t: Dictionary, way: Vector3) -> void:
	if way.length() < 0.1: way = Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
	_stump(t); falling.append({"node": _copy(t), "tree": t, "axis": Vector3.UP.cross(way).normalized(), "way": way.normalized(), "a": 0.03, "v": 0.25, "to": Vector3.INF}); heard.emit("timber", t.at + Vector3.UP * 2.0, 1.0)

## Torn out of the ground and pulled up to a place.
func uproot(p: Vector3, reach: float, to: Vector3) -> int:
	var n := 0
	for t in near(Vector3(p.x, land.rough(p.x, p.z) + 1.0, p.z), reach):
		if n >= 2: break
		_gone(t); n += 1
		if t.kind == "tree": falling.append({"node": _copy(t), "tree": t, "axis": Vector3(rng.randfn(), 0.2, rng.randfn()).normalized(), "way": Vector3.ZERO, "a": 0.0, "v": 0.0, "to": to}); dust.puff(t.at, 7, 2.0, Color(0.42, 0.33, 0.24), 1.1); heard.emit("timber", t.at, 0.8)
		else: dust.puff(t.at + Vector3.UP, 8, 1.2, Color(0.50, 0.42, 0.33), 0.8, 5.0)
	return n

func _rubble(t: Dictionary) -> void:
	var mid: Vector3 = t.at + Vector3.UP * 0.5; dust.puff(mid, 12, t.r * 1.1, Color(0.56, 0.49, 0.40), 0.9); heard.emit("crash", mid, 0.9)
	var s := Shape.new(); s.st = SurfaceTool.new(); s.st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := MeshInstance3D.new()
	for i in clampi(roundi(t.r * 9.0), 6, 18): var a := rng.randf() * TAU; var d: float = sqrt(rng.randf()) * t.r * 0.9; var c := Vector3(cos(a) * d, 0.05 + 0.16 * (1.0 - d / maxf(t.r, 0.1)), sin(a) * d); var way := Vector3(rng.randfn(), rng.randfn() * 0.25, rng.randfn()).normalized() * rng.randf_range(0.15, 0.5); s._limb(c - way, c + way, rng.randf_range(0.03, 0.08), 0.03, WOOD.darkened(rng.randf() * 0.4), 4)
	n.mesh = s.st.commit(); n.material_override = _mat; n.position = Vector3(t.at.x, land.surface(t.at.x, t.at.z), t.at.z); add_child(n)
	if rng.randf() < 0.5: spoils.scatter(mid, rng.randi_range(2, 8))
	if rng.randf() < 0.14: spoils.drop(t.at, Loot.roll(rng))
	wood(t.at, 1)

func wood(at: Vector3, n: int, way := Vector3.ZERO, far := 0.0) -> void:
	for i in n:
		if logs.size() > 160: return
		var p := at + way * far * (i + 0.5) / n + Vector3(rng.randfn(), 0, rng.randfn()) * 0.5; var m := MeshInstance3D.new(); m.mesh = _log; m.material_override = _mat; m.position = Vector3(p.x, maxf(land.surface(p.x, p.z), Land.WATER - 0.1), p.z); m.rotation.y = rng.randf() * TAU; m.scale = Vector3.ONE * rng.randf_range(0.85, 1.25); add_child(m); logs.append({"node": m, "t": 0.0})

## Returns how much wood you picked up by walking over it.
func step(you: Vector3, dt: float) -> int:
	var got := 0
	for i in range(falling.size() - 1, -1, -1):
		var f := falling[i]; var n: Node3D = f.node; var t: Dictionary = f.tree
		if f.to != Vector3.INF:
			f.v += dt; var gap: Vector3 = f.to - n.position; n.position += gap.normalized() * minf(gap.length(), (3.0 + f.v * 22.0) * dt); n.rotate(f.axis, dt * 2.2); n.scale = Vector3.ONE * clampf(gap.length() / 9.0, 0.02, 1.0)
			if gap.length() < 1.2: n.queue_free(); falling.remove_at(i)
			continue
		f.v += sin(f.a) * 2.3 * dt + 0.10 * dt; f.a += f.v * dt; n.basis = Basis(f.axis, f.a); var tip: Vector3 = t.at + Vector3.UP.rotated(f.axis, f.a) * t.high * 0.6
		if tip.y > land.rough(tip.x, tip.z) + 0.7 and f.a < 1.75: continue
		# It lands, bursts into logs and leaves, and flattens whoever stood there.
		for k in 5: var p: Vector3 = (t.at as Vector3).lerp(tip, 0.3 + k * 0.2); dust.puff(p, 3, 1.8, Color(0.50, 0.44, 0.34), 1.3); dust.leaves(p + Vector3.UP, 9, 2.0, (t.tint as Color).darkened(0.1))
		for w in crowd.count: if crowd.doing[w] != Crowd.FLUNG: var q := crowd.at[w]; if Geometry3D.get_closest_point_to_segment(q, t.at, tip).distance_to(q) < 1.8 + t.trunk: crowd.hurt(w, 60.0, f.way)
		wood(t.at, clampi(roundi(t.trunk * 5.0), 1, 9), f.way, t.high * 0.55); heard.emit("crash", tip, 1.5); n.queue_free(); falling.remove_at(i)
	for i in range(logs.size() - 1, -1, -1): logs[i].t += dt; if logs[i].t > 0.5 and logs[i].node.position.distance_to(you) < 1.9: logs[i].node.queue_free(); logs.remove_at(i); got += 1
	return got
