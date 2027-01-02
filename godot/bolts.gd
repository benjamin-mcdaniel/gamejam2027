class_name Bolts
extends MultiMeshInstance3D
## Magic missiles and the sparks they leave. They bend toward the nearest raider on their way.

const MOST := 900
const SPEED := 46.0
var crowd: Crowd
var land: Land
var at := PackedVector3Array()
var dir := PackedVector3Array()
var goal := PackedVector3Array()
var left := PackedFloat32Array()    ## Seconds it still has.
var spark := PackedByteArray()
var tint := PackedColorArray()
var damage := Fighter.BOLT_DAMAGE
var kind := "staff"                 ## Ember bursts, frost slows.
var landed := PackedVector3Array()  ## Where they hit, for the sound.
var rng := RandomNumberGenerator.new()

func setup(l: Land, c: Crowd) -> void:
	land = l; crowd = c; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: st.set_uv(v); st.add_vertex(Vector3(v.x - 0.5, v.y - 0.5, 0))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = st.commit(); mm.instance_count = MOST; mm.visible_instance_count = 0; multimesh = mm
	var m := ShaderMaterial.new(); m.shader = load("res://bolt.gdshader"); material_override = m; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 300, 800))

func _add(p: Vector3, d: Vector3, g: Vector3, time: float, sparkle: bool, c: Color) -> void:
	if at.size() >= MOST: return
	at.append(p); dir.append(d); goal.append(g); left.append(time); spark.append(1 if sparkle else 0); tint.append(c)

var _due: Array[Array] = []          ## Missiles still to leave: [seconds, place in the round, size of the round].

## A round leaves one after another, quickly, each a little off, instead of all at once in a fan.
func cast(n: int) -> void: for i in n: _due.append([i * Fighter.BOLT_EVERY * 0.9 / n, n])

## from and to are where your hand and your aim are right now, so a long round follows your eye.
func leave(from: Vector3, to: Vector3, c: Color, dt: float) -> int:
	var out := 0; var ahead := (to - from).normalized(); var side := ahead.cross(Vector3.UP).normalized(); var up := side.cross(ahead)
	for k in range(_due.size() - 1, -1, -1):
		_due[k][0] -= dt
		if _due[k][0] > 0.0: continue
		var wide: float = 0.25 + 0.16 * (_due[k][1] - Fighter.BOLTS); _due.remove_at(k); out += 1; var off := side * rng.randf_range(-1, 1) + up * rng.randf_range(-0.55, 1.0)
		# Each one picks somebody near your aim, so a long round covers a whole group instead of one man.
		var goal_ := to + (side * rng.randfn() + up * rng.randfn() * 0.4) * wide; var who := crowd.nearest(to + Vector3(rng.randfn(), 0, rng.randfn()) * (0.9 + wide * 1.6), 3.5)
		_add(from + off * 0.12, (ahead + off * 0.13).normalized(), crowd.at[who] + Vector3.UP * 1.1 if who >= 0 else goal_, 2.2, false, c)
	return out

func burst(p: Vector3, c: Color) -> void: for i in 7: _add(p, Vector3(rng.randfn(), rng.randfn() + 0.5, rng.randfn()).normalized(), p, rng.randf_range(0.16, 0.34), true, c)

func step(dt: float) -> void:
	var i := 0
	while i < at.size():
		left[i] -= dt; var p := at[i]; var gone := left[i] <= 0.0
		if spark[i] == 1: p += dir[i] * 7.0 * dt; dir[i] += Vector3.DOWN * 2.5 * dt
		elif not gone:
			var who := crowd.nearest(p, 3.2); var want := goal[i]
			if who >= 0: want = crowd.at[who] + Vector3.UP * 1.1
			elif p.distance_to(want) < 2.0: goal[i] = p + dir[i] * 30.0; want = goal[i]
			dir[i] = dir[i].lerp((want - p).normalized(), minf(1.0, dt * (15.0 if who >= 0 else 5.0))).normalized(); p += dir[i] * SPEED * dt
			who = crowd.nearest(p, 1.5)
			if who >= 0: _strike(who, p, dir[i]); landed.append(p); burst(p, tint[i]); gone = true
			elif p.y < maxf(land.rough(p.x, p.z), Land.WATER) + 0.05: burst(p, tint[i]); gone = true
			else:
				for s: Vector3 in land.solids_near(p.x, p.z): if Vector2(p.x - s.x, p.z - s.y).length() < s.z * 0.8 and p.y < land.rough(s.x, s.y) + maxf(s.z, 6.0): gone = true
		at[i] = p
		if gone: _drop(i); continue
		i += 1
	multimesh.visible_instance_count = at.size()
	for k in at.size():
		var z := dir[k]; var x := z.cross(Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT).normalized(); var size := 0.35 if spark[k] == 1 else 1.0
		multimesh.set_instance_transform(k, Transform3D(Basis(x, z.cross(x), z).scaled_local(Vector3.ONE * size), at[k])); multimesh.set_instance_custom_data(k, tint[k])

func _strike(who: int, p: Vector3, d: Vector3) -> void:
	if kind == "ember":
		for i in crowd.count: if i != who and crowd.doing[i] != Crowd.FLUNG and crowd.at[i].distance_squared_to(crowd.at[who]) < 4.4: crowd.hurt(i, damage * 0.35, d)
	if kind == "frost": crowd.cold[who] = 3.5
	crowd.hurt(who, damage, d)

func _drop(i: int) -> void:
	var z := at.size() - 1; at[i] = at[z]; dir[i] = dir[z]; goal[i] = goal[z]; left[i] = left[z]; spark[i] = spark[z]; tint[i] = tint[z]
	at.resize(z); dir.resize(z); goal.resize(z); left.resize(z); spark.resize(z); tint.resize(z)
