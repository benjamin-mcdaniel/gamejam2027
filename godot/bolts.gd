class_name Bolts
extends MultiMeshInstance3D
## Magic missiles: glowing motes that swirl as they fly, shed sparkles and bend toward the nearest raider.

const MOST := 1500
const SPEED := 27.0
const LIFE := 4.5
var crowd: Crowd
var prey: SkyLife                   ## Birds and fish can be hit too.
var hit_thing := Callable()         ## Called with the place and the damage when a missile meets a tree, a bramble or a crate.
var land: Land
var at := PackedVector3Array()
var dir := PackedVector3Array()
var goal := PackedVector3Array()
var left := PackedFloat32Array()    ## Seconds it still has.
var spark := PackedByteArray()
var tint := PackedColorArray()
var turn := PackedFloat32Array()    ## Where each one is in its swirl.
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
	at.append(p); dir.append(d); goal.append(g); left.append(time); spark.append(1 if sparkle else 0); tint.append(c); turn.append(rng.randf() * TAU)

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
		_add(from + off * 0.2, (ahead + off * 0.55 + up * 0.18).normalized(), crowd.at[who] + Vector3.UP * 1.1 if who >= 0 else goal_, LIFE, false, c.lerp([Color(0.55, 0.45, 1.0), Color(1.0, 0.85, 0.55), c][rng.randi() % 3], 0.45))
	return out

func burst(p: Vector3, c: Color, n := 9, fast := 1.0) -> void: for i in n: _add(p, Vector3(rng.randfn(), rng.randfn() + 0.5, rng.randfn()).normalized() * fast * rng.randf_range(0.4, 1.0), p, rng.randf_range(0.25, 0.6), true, c)

## Where a missile shows: it circles its path, wide in the middle and narrow at both ends.
func seen(i: int) -> Vector3:
	if spark[i] == 1: return at[i]
	var age := LIFE - left[i]; var x := dir[i].cross(Vector3.UP if absf(dir[i].y) < 0.95 else Vector3.RIGHT).normalized(); var a := turn[i] + age * 9.0
	return at[i] + (x * cos(a) + x.cross(dir[i]) * sin(a)) * 0.55 * smoothstep(0.0, 0.35, age) * clampf(at[i].distance_to(goal[i]) / 6.0, 0.15, 1.0)

func step(dt: float) -> void:
	var i := 0
	while i < at.size():
		left[i] -= dt; var p := at[i]; var gone := left[i] <= 0.0
		if spark[i] == 1: p += dir[i] * 6.0 * dt; dir[i] = dir[i] * (1.0 - 2.2 * dt) + Vector3.DOWN * 0.5 * dt
		elif not gone:
			var who := crowd.nearest(p, 3.2); var want := goal[i]
			var game := prey.near(p, 4.5) if prey and who < 0 and (p.y < 0.0 or p.y > land.rough(p.x, p.z) + 4.0) else Vector2i(-1, 0)
			if who >= 0: want = crowd.at[who] + Vector3.UP * 1.1
			elif game.x >= 0: want = prey.at_(game)
			elif i % 3 == Engine.get_process_frames() % 3 or p.distance_to(want) < 6.0:
				# It follows the one it was sent after, even if he runs.
				var him := crowd.nearest(want, 3.0)
				if him >= 0: goal[i] = crowd.at[him] + Vector3.UP * 1.1; want = goal[i]
			if who < 0 and game.x < 0 and p.distance_to(want) < 1.0: goal[i] = p + dir[i] * 30.0; want = goal[i]
			dir[i] = dir[i].lerp((want - p).normalized(), minf(1.0, dt * (12.0 if who >= 0 or game.x >= 0 else 7.0))).normalized(); p += dir[i] * SPEED * dt
			who = crowd.nearest(p, 1.5)
			if who >= 0: _strike(who, p, dir[i]); landed.append(p); burst(p, tint[i]); gone = true
			elif game.x >= 0 and prey.at_(game).distance_to(p) < 1.1: prey.shoot(game); landed.append(p); burst(p, tint[i]); gone = true
			elif p.y < land.rough(p.x, p.z) + 0.05 or land.kind == "cave" and p.y > land.ceiling(p.x, p.z): burst(p, tint[i]); gone = true
			else:
				for s: Vector3 in land.solids_near(p.x, p.z): if Vector2(p.x - s.x, p.z - s.y).length() < s.z * 0.8 and p.y < land.rough(s.x, s.y) + maxf(s.z, 6.0): gone = true
				if hit_thing.is_valid() and hit_thing.call(p, damage, gone): gone = true
				if gone: burst(p, tint[i])
		at[i] = p
		if spark[i] == 0 and not gone and rng.randf() < dt * 30.0: _add(seen(i), Vector3(rng.randfn(), rng.randfn() + 0.4, rng.randfn()) * 0.09, p, rng.randf_range(0.3, 0.75), true, tint[i])
		if gone: _drop(i); continue
		i += 1
	multimesh.visible_instance_count = at.size()
	for k in at.size():
		var s := (0.16 + 0.26 * minf(1.0, left[k] * 2.4)) * (0.7 + 0.5 * sin(turn[k])) if spark[k] == 1 else 1.0
		multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * s), seen(k))); multimesh.set_instance_custom_data(k, Color(tint[k], turn[k] if spark[k] == 0 else -1.0 - turn[k]))

func _strike(who: int, p: Vector3, d: Vector3) -> void:
	if kind == "ember":
		for i in crowd.count: if i != who and crowd.doing[i] != Crowd.FLUNG and crowd.at[i].distance_squared_to(crowd.at[who]) < 4.4: crowd.hurt(i, damage * 0.35, d)
	if kind == "frost": crowd.cold[who] = 3.5
	crowd.hurt(who, damage, d)

func _drop(i: int) -> void:
	var z := at.size() - 1; at[i] = at[z]; dir[i] = dir[z]; goal[i] = goal[z]; left[i] = left[z]; spark[i] = spark[z]; tint[i] = tint[z]; turn[i] = turn[z]
	at.resize(z); dir.resize(z); goal.resize(z); left.resize(z); spark.resize(z); tint.resize(z); turn.resize(z)
