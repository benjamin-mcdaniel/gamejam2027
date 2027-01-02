extends SceneTree
## Turns the Quaternius nature pack and a few KayKit props into small meshes the game can draw by the hundred.
## godot --headless --path godot -s pack_nature.gd -- NATURE_FOLDER HEX_FOLDER DUNGEON_FOLDER

const TREES := {"oak": [["CommonTree_1", 21, 1.0], ["CommonTree_2", 20, 1.0], ["CommonTree_3", 24, 1.0], ["CommonTree_4", 23, 1.0]], "maple": [["TwistedTree_1", 16, 1.0], ["TwistedTree_2", 19, 1.0], ["TwistedTree_3", 16, 1.0], ["TwistedTree_4", 18, 1.0]],
	"birch": [["Birch_1", 17, 0.9], ["Birch_2", 16, 0.9], ["Birch_3", 15, 0.9], ["Birch_4", 17, 0.9]], "pine": [["Pine_1", 29, 0.58], ["Pine_2", 34, 0.5], ["Pine_4", 31, 0.72], ["Pine_5", 25, 0.72]], "sequoia": [["TallThick_1", 66, 0.66], ["TallThick_2", 74, 0.66], ["TallThick_3", 58, 0.7], ["TallThick_5", 70, 0.72]]}
const SMALL := {"bush": [["Bush_Common", 1.5], ["Bush_Large", 1.7], ["Bush_Long_1", 1.9]], "grass": [["Grass_Common_Short", 0.55], ["Grass_Common_Tall", 0.8], ["Grass_Wide_Short", 0.6]], "wild": [["Grass_Wispy_Tall", 0.8], ["Grass_Wheat", 0.95], ["Grass_Wispy_Short", 0.6]], "flower": [["Flower_1_Single", 0.5], ["Flower_2_Single", 0.5], ["Flower_3_Single", 0.62], ["Flower_4_Single", 0.62], ["Flower_7_Single", 0.5]],
	"floor": [["Fern_1", 0.95], ["Fern_2", 0.9], ["Plant_1", 0.5], ["Plant_3", 0.4], ["Plant_2", 0.7], ["Clover_1", 0.3], ["Mushroom_Common", 0.28], ["Mushroom_RedCap", 0.34]], "rock": [["Rock_Medium_1", 1.5], ["Rock_Medium_2", 1.4], ["Rock_Medium_3", 1.45], ["Rock_Medium_4", 1.5], ["Rock_Big_1", 1.9], ["Rock_Big_2", 1.5]]}
const CAMP := {"tent": ["h", "tent", 2.2], "cart": ["h", "wheelbarrow", 1.1], "rack": ["h", "weaponrack", 1.4], "logs": ["h", "resource_lumber", 0.9], "sack": ["h", "sack", 0.7], "barrels": ["d", "barrel_small_stack", 1.5], "crates": ["d", "crates_stacked", 1.9], "chest": ["d", "trunk_medium_A", 0.9], "barrel": ["d", "barrel_large", 1.1]}
var from := PackedStringArray()

func _init() -> void:
	from = OS.get_cmdline_user_args()
	for k: String in TREES: for i in 4: var t: Array = TREES[k][i]; _pack(from[0] + "/%s.gltf" % t[0], "%s%d" % [k, i], t[1], t[2], [[1.0, 1.0], [0.30, 0.30], [0.10, 0.10]])
	for k: String in SMALL:
		for i in SMALL[k].size():
			var t: Array = SMALL[k][i]; var steps := [[1.0, 1.0]] if k in ["floor"] else [[1.0, 1.0], [0.30, 0.30]]
			_pack(from[0] + "/%s.gltf" % t[0], "%s%d" % [k, i], t[1], 1.0, steps)
	for k: String in CAMP: var t: Array = CAMP[k]; _pack(from[1] + "/%s.gltf" % t[1] if t[0] == "h" else from[2] + "/%s.gltf.glb" % t[1], k, t[2], 1.0, [[1.0, 1.0]])
	quit()

## Every step is [share of leaves, share of bark]. Fewer leaves are made bigger, so the crown stays full.
func _pack(file: String, name_: String, tall: float, wide: float, steps: Array) -> void:
	var doc := GLTFDocument.new(); var state := GLTFState.new()
	if doc.append_from_file(file, state) != OK: push_error(file); return
	var root := doc.generate_scene(state); var parts := []; var low := Vector3.INF; var high := -Vector3.INF
	for mi: Node in root.find_children("*", "", true, false) + [root]:
		if not (mi is MeshInstance3D): continue
		var at := Transform3D.IDENTITY; var up: Node = mi
		while up is Node3D: at = (up as Node3D).transform * at; up = up.get_parent()
		var m: Mesh = mi.mesh
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			for i in v.size(): v[i] = at * v[i]; n[i] = (at.basis * n[i]).normalized(); low = low.min(v[i]); high = high.max(v[i])
			parts.append([m.surface_get_material(s).resource_name, v, n, a[Mesh.ARRAY_TEX_UV], a[Mesh.ARRAY_INDEX]])
	var k := tall / (high.y - minf(low.y, 0.0) if not name_.begins_with("rock") else high.y - low.y); var size := Vector3(k * wide, k, k * wide); var middle := (low + high) / 2
	for q in steps.size():
		var out := ArrayMesh.new()
		for p: Array in parts:
			var v: PackedVector3Array = (p[1] as PackedVector3Array).duplicate(); var n: PackedVector3Array = (p[2] as PackedVector3Array).duplicate(); var deep := PackedVector2Array()
			for i in v.size():
				# How far out in the crown each leaf sits: the inside is darker.
				var far := Vector2(v[i].x - middle.x, v[i].z - middle.z).length() / maxf(0.1, (high.x - low.x) * 0.5); deep.append(Vector2(clampf(far, 0, 1), clampf((v[i].y - low.y) / (high.y - low.y), 0, 1)))
				v[i] *= size; n[i] = (n[i] / size).normalized()
			var ix: PackedInt32Array = p[4]; var leafy: bool = "ea" in p[0] or "Grass" in p[0] or "Flower" in p[0]; var share: float = steps[q][0 if leafy else 1]
			if share < 1.0: ix = _fewer(v, ix, share, name_) if leafy else _simple(v, n, p[3], ix, share)
			var a := _tidy(v, n, p[3], deep, ix); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); out.surface_set_name(out.get_surface_count() - 1, p[0])
		ResourceSaver.save(out, "res://nature/%s_%d.res" % [name_, q], ResourceSaver.FLAG_COMPRESS)
		var t := 0; for s in out.get_surface_count(): t += out.surface_get_array_index_len(s) / 3
		if q == 0: var b := out.get_aabb(); printraw("%s %s " % [name_, b.size.snapped(Vector3.ONE * 0.1)])
		printraw("%d " % t)
	print(""); root.free()

## Keeps some of the loose leaf cards and grows them around their middle.
func _fewer(v: PackedVector3Array, ix: PackedInt32Array, share: float, name_: String) -> PackedInt32Array:
	var boss := PackedInt32Array(); boss.resize(v.size()); for i in v.size(): boss[i] = i
	# Cards share places, not always corners, so look at the corners by place.
	var seen := {}
	for i in v.size():
		var key := v[i].snapped(Vector3.ONE * 0.002)
		if seen.has(key): boss[i] = seen[key]
		else: seen[key] = i
	var find := func(i: int) -> int:
		while boss[i] != i: boss[i] = boss[boss[i]]; i = boss[i]
		return i
	for t in range(0, ix.size(), 3): var a: int = find.call(ix[t]); boss[find.call(ix[t + 1])] = a; boss[find.call(ix[t + 2])] = a
	var groups := {}
	for t in range(0, ix.size(), 3):
		var g: int = find.call(ix[t])
		if not groups.has(g): groups[g] = []
		groups[g].append(t)
	var all := groups.keys(); var rng := RandomNumberGenerator.new(); rng.seed = 5; var out := PackedInt32Array(); var grow := pow(1.0 / share, 0.42)
	for i in range(all.size() - 1, 0, -1): var j := rng.randi() % (i + 1); var h: int = all[i]; all[i] = all[j]; all[j] = h
	for i in maxi(1, ceili(all.size() * share)):
		var done := {}; var mid := Vector3.ZERO
		for t: int in groups[all[i]]: for o in 3: done[ix[t + o]] = true; out.append(ix[t + o])
		for c: int in done: mid += v[c] / done.size()
		for c: int in done: v[c] = Vector3(mid.x + (v[c].x - mid.x) * grow * 1.25, v[c].y, mid.z + (v[c].z - mid.z) * grow * 1.25) if name_.begins_with("grass") or name_.begins_with("wild") else mid + (v[c] - mid) * grow
	return out

func _simple(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, ix: PackedInt32Array, share: float) -> PackedInt32Array:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = ix
	var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); im.generate_lods(25, 60, [])
	for l in im.get_surface_lod_count(0): var got := im.get_surface_lod_indices(0, l); if got.size() <= ix.size() * share * 1.15 or l == im.get_surface_lod_count(0) - 1: return got
	return ix

func _tidy(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, deep: PackedVector2Array, ix: PackedInt32Array) -> Array:
	var new := {}; var a := []; a.resize(Mesh.ARRAY_MAX); var vv := PackedVector3Array(); var nn := PackedVector3Array(); var uu := PackedVector2Array(); var dd := PackedVector2Array(); var ii := PackedInt32Array()
	for i in ix:
		if not new.has(i): new[i] = vv.size(); vv.append(v[i]); nn.append(n[i]); uu.append(uv[i]); dd.append(deep[i])
		ii.append(new[i])
	a[Mesh.ARRAY_VERTEX] = vv; a[Mesh.ARRAY_NORMAL] = nn; a[Mesh.ARRAY_TEX_UV] = uu; a[Mesh.ARRAY_TEX_UV2] = dd; a[Mesh.ARRAY_INDEX] = ii; return a
