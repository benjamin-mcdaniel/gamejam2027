class_name Crowd
extends MultiMeshInstance3D
## Engine test for big fights: thousands of simple raiders that run at you, and one huge spell to clear them.

const MOST := 3000
const SPEED := 4.6
var land: Land
var count := 0
var beaten := 0
var at := PackedVector3Array()
var fling := PackedVector3Array()   ## Zero while alive. Once hit, the speed it flies with.
var slot := PackedVector2Array()    ## Where each one wants to stand around you, so they spread out.
var ground := PackedFloat32Array()
var rng := RandomNumberGenerator.new()
var _data := PackedFloat32Array()
var _tick := 0

func setup(l: Land) -> void:
	land = l; rng.seed = 5
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = _raider(); mm.instance_count = MOST; mm.visible_instance_count = 0
	multimesh = mm; custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 300, 800))
	var m := ShaderMaterial.new(); m.shader = load("res://raider.gdshader"); material_override = m
	_data.resize(MOST * 16)

func add(n: int, around: Vector3) -> void:
	for i in mini(n, MOST - count):
		var a := rng.randf() * TAU; var d := rng.randf_range(35, 85); var p := Vector3(around.x + cos(a) * d, 0, around.z + sin(a) * d)
		p.x = clampf(p.x, -230, 230); p.z = clampf(p.z, -230, 230)
		var b := rng.randf() * TAU; var s := 3.0 + sqrt(rng.randf()) * 30.0
		at.append(p); fling.append(Vector3.ZERO); slot.append(Vector2(cos(b), sin(b)) * s); ground.append(land.height(p.x, p.z)); count += 1

func step(you: Vector3, dt: float) -> void:
	if count == 0: multimesh.visible_instance_count = 0; return
	_tick += 1
	var i := 0
	while i < count:
		var p := at[i]; var f := fling[i]; var face := 0.0; var go := 0.0
		if f != Vector3.ZERO:
			f.y -= 22.0 * dt; p += f * dt; fling[i] = f; face = atan2(f.x, f.z)
			if f.y < 0 and p.y < ground[i] - 1.5: _remove(i); beaten += 1; continue
		else:
			var to := Vector2(you.x + slot[i].x - p.x, you.z + slot[i].y - p.z); var far := to.length()
			if far > 0.6: to = to / far * SPEED * dt; p.x += to.x; p.z += to.y; go = 1.0
			face = atan2(you.x - p.x, you.z - p.z)
			# Ground height is the slow part, so each raider checks it every sixth frame.
			if (i + _tick) % 6 == 0: ground[i] = maxf(land.height(p.x, p.z), Land.WATER - 0.9)
			p.y = lerpf(p.y, ground[i], minf(1.0, 12.0 * dt)) if p.y != 0.0 else ground[i]
		at[i] = p
		var c := cos(face); var s := sin(face); var k := i * 16; var big := 0.92 + fmod(i * 0.37, 0.3)
		_data[k] = c * big; _data[k + 1] = 0; _data[k + 2] = s * big; _data[k + 3] = p.x
		_data[k + 4] = 0; _data[k + 5] = big; _data[k + 6] = 0; _data[k + 7] = p.y
		_data[k + 8] = -s * big; _data[k + 9] = 0; _data[k + 10] = c * big; _data[k + 11] = p.z
		_data[k + 12] = go; _data[k + 13] = fmod(i * 0.618, 1.0); _data[k + 14] = 1.0 if f != Vector3.ZERO else 0.0; _data[k + 15] = 0
		i += 1
	multimesh.buffer = _data; multimesh.visible_instance_count = count

func blast(center: Vector3, radius: float) -> void:
	for i in count:
		var away := Vector3(at[i].x - center.x, 0, at[i].z - center.z); var d := away.length()
		if d < radius and fling[i] == Vector3.ZERO:
			var k := 1.0 - d / radius
			fling[i] = away.normalized() * (8.0 + 20.0 * k) * rng.randf_range(0.7, 1.3) + Vector3.UP * (7.0 + 13.0 * k) * rng.randf_range(0.7, 1.3)

func _remove(i: int) -> void:
	count -= 1
	at[i] = at[count]; fling[i] = fling[count]; slot[i] = slot[count]; ground[i] = ground[count]
	at.resize(count); fling.resize(count); slot.resize(count); ground.resize(count)

func _raider() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1)
	var hide_ := Color(0.42, 0.52, 0.28); var cloth := Color(0.45, 0.30, 0.20); var iron := Color(0.50, 0.49, 0.52); var bone := Color(0.78, 0.72, 0.58)
	# Colors travel in the spare texture slots: the lighter renderer mixes vertex colors with per-raider data.
	# Part: 1 and 2 are legs, 3 and 4 are arms. The shader swings them.
	_box(st, Vector3(-0.17, 0.42, 0), Vector3(0.10, 0.42, 0.12), 0.8, cloth, 1); _box(st, Vector3(0.17, 0.42, 0), Vector3(0.10, 0.42, 0.12), 0.8, cloth, 2)
	_box(st, Vector3(0, 1.18, 0), Vector3(0.27, 0.38, 0.18), 1.35, iron, 0); _box(st, Vector3(0, 0.84, 0), Vector3(0.28, 0.08, 0.2), 1.0, cloth, 0)
	_box(st, Vector3(-0.46, 1.12, 0), Vector3(0.10, 0.36, 0.11), 1.2, hide_, 3); _box(st, Vector3(0.46, 1.12, 0), Vector3(0.10, 0.36, 0.11), 1.2, hide_, 4)
	_box(st, Vector3(0, 1.70, 0.06), Vector3(0.16, 0.17, 0.17), 0.85, hide_, 0); _box(st, Vector3(0, 1.84, 0.02), Vector3(0.19, 0.07, 0.19), 0.6, iron, 0)
	for s: float in [-1.0, 1.0]: _box(st, Vector3(s * 0.25, 1.96, 0.02), Vector3(0.045, 0.13, 0.045), 0.15, bone, 0)
	_box(st, Vector3(0.46, 0.80, 0.42), Vector3(0.03, 0.03, 0.48), 1.0, cloth, 4); _box(st, Vector3(0.46, 0.86, 0.80), Vector3(0.025, 0.20, 0.15), 1.3, iron, 4)
	return st.commit()

func _box(st: SurfaceTool, c: Vector3, h: Vector3, top: float, col: Color, part: int) -> void:
	var v := []
	for y: float in [-1.0, 1.0]:
		var k := top if y > 0 else 1.0
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: v.append(c + Vector3(q.x * h.x * k, y * h.y, q.y * h.z * k))
	for f: Array in [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 6, 7], [3, 2, 1, 0]]:
		var out: Vector3 = ((v[f[2]] - v[f[0]]) as Vector3).cross(v[f[1]] - v[f[0]]).normalized()
		var order := [0, 1, 2, 0, 2, 3]
		if out.dot((v[f[0]] + v[f[2]]) / 2.0 - c) < 0.0: out = -out; order = [0, 2, 1, 0, 3, 2]
		for t: int in order: st.set_normal(out); st.set_uv(Vector2(part, col.r)); st.set_uv2(Vector2(col.g, col.b)); st.add_vertex(v[f[t]])
