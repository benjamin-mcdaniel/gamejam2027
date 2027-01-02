class_name SkyLife
extends Node3D
## Thin streaks of cloud, three kinds of birds that travel from place to place, and fish in the lake.

var land: Land
var bare := false                     ## Underground: no clouds, birds or fish.
var rng := RandomNumberGenerator.new()
var _dome := MeshInstance3D.new()
var _flocks: Array[Dictionary] = []
var _mm: Array[MultiMesh] = []
var _schools: Array[Dictionary] = []
var _fish := MultiMesh.new()
var _leap := {"t": -1.0, "wait": 3.0, "from": Vector3.ZERO, "dir": Vector3.RIGHT}
var _jumper: MeshInstance3D
var _ring := MeshInstance3D.new()
## wing length, low, high, speed, birds in a flock, flocks, beats, glide, color
const BIRDS := [[0.45, 9.0, 26.0, 13.0, 11, 3, 15.0, 0.1, Color(0.34, 0.24, 0.17)], [0.95, 34.0, 62.0, 10.0, 6, 3, 6.0, 0.35, Color(0.06, 0.06, 0.08)], [2.3, 85.0, 150.0, 12.0, 1, 4, 2.4, 0.85, Color(0.30, 0.20, 0.13)]]

signal dropped(what: String, at: Vector3)
var spots := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]   ## Where every bird (by kind) and fish is. Fish come last.
var _gone := {}                       ## Shot ones: Vector2i(kind, number) and seconds until another takes its place.
var _falls: Array[Dictionary] = []
var _small_things := {}
var you := Vector3.ZERO               ## Fish like to jump where you can see them.
var splash := Vector3.INF             ## Where one just fell back in, for the sound.
var _tops := {}                       ## How high the woods are, by area.

func _init(l: Land) -> void: land = l

func trees(plan: Layout) -> void:
	for t: Dictionary in plan.things:
		if not Layout.KINDS.has(t.kind): continue
		var top: float = t.at.y + t.size.y * {"oak": 24.0, "maple": 19.0, "birch": 17.0, "pine": 34.0, "sequoia": 74.0}[t.kind]; var c := Vector2i(floori(t.at.x / 10.0), floori(t.at.z / 10.0))
		for a in range(-1, 2): for b in range(-1, 2): _tops[c + Vector2i(a, b)] = maxf(_tops.get(c + Vector2i(a, b), 0.0), top)

func _clear(p: Vector3) -> float: return _tops.get(Vector2i(floori(p.x / 10.0), floori(p.z / 10.0)), 0.0)

func _ready() -> void:
	if bare: return
	rng.seed = 3; var ball := SphereMesh.new(); ball.radius = 800; ball.height = 1600; ball.radial_segments = 32; ball.rings = 16; _dome.mesh = ball; _dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var noise := FastNoiseLite.new(); noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; noise.frequency = 0.012; noise.fractal_octaves = 5; noise.seed = 4; var pic := NoiseTexture2D.new(); pic.seamless = true; pic.width = 512; pic.height = 512; pic.noise = noise
	var m := ShaderMaterial.new(); m.shader = load("res://cloud.gdshader"); m.set_shader_parameter("noise", pic); m.render_priority = -10; _dome.material_override = m; add_child(_dome)
	for kind in 3: _bird_kind(kind)
	_make_fish()

func _bird_kind(kind: int) -> void:
	var b: Array = BIRDS[kind]; var w: float = b[0]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var add := func(list: Array) -> void: for v: Vector3 in list: st.set_normal(Vector3.UP); st.add_vertex(v * w)
	for s: float in [-1.0, 1.0]:
		add.call([Vector3(s * 0.08, 0, 0.22), Vector3(s * 0.5, 0.02, 0.16), Vector3(s * 0.08, 0, -0.20)]); add.call([Vector3(s * 0.08, 0, -0.20), Vector3(s * 0.5, 0.02, 0.16), Vector3(s * 0.52, 0, -0.16)])
		add.call([Vector3(s * 0.5, 0.02, 0.16), Vector3(s * 1.0, 0, [-0.22, -0.05, 0.02][kind]), Vector3(s * 0.52, 0, -0.16)]); if kind == 2: for k in 3: add.call([Vector3(s * 0.8, 0, 0.05 - k * 0.07), Vector3(s * 1.12, 0, 0.02 - k * 0.10), Vector3(s * 0.8, 0, -0.01 - k * 0.07)])
		add.call([Vector3(0, 0.09, 0.05), Vector3(s * 0.10, 0, 0.1), Vector3(0, 0.02, 0.48)]); add.call([Vector3(0, 0.09, 0.05), Vector3(0, 0.02, -0.5), Vector3(s * 0.10, 0, 0.1)]); add.call([Vector3(0, -0.08, 0.05), Vector3(0, 0.02, 0.48), Vector3(s * 0.10, 0, 0.1)]); add.call([Vector3(0, -0.08, 0.05), Vector3(s * 0.10, 0, 0.1), Vector3(0, 0.02, -0.5)])
		add.call([Vector3(0, 0.02, -0.36), Vector3(s * [0.16, 0.14, 0.2][kind], 0.02, -0.72 if kind else -0.8), Vector3(0, 0.02, -0.62)])
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = st.commit(); mm.instance_count = b[4] * b[5]; _mm.append(mm)
	for i in mm.instance_count: mm.set_instance_custom_data(i, Color(b[6] * rng.randf_range(0.9, 1.1), rng.randf(), b[7], w))
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 400, 800)); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := ShaderMaterial.new(); m.shader = load("res://bird.gdshader"); m.set_shader_parameter("color", b[8]); n.material_override = m; add_child(n)
	for f in b[5]:
		var flock := {"kind": kind, "first": f * b[4], "at": _perch(kind), "goal": _perch(kind), "dir": Vector3.FORWARD, "off": []}
		for i in b[4]: flock.off.append(Vector3(rng.randfn() * 2.2, rng.randfn() * 1.1, -i * 0.7 + rng.randfn()) * w * 3.0)
		_flocks.append(flock)

func _perch(kind: int) -> Vector3:
	var b: Array = BIRDS[kind]; var a := rng.randf() * TAU; var d := rng.randf_range(170, 270) if kind == 2 else rng.randf_range(20, 185); return Vector3(cos(a) * d, rng.randf_range(b[1], b[2]), sin(a) * d)

func _make_fish() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rows := [[0.0, 0.40, 0.0], [0.05, 0.28, 0.03], [0.11, 0.08, 0.05], [0.08, -0.16, 0.035], [0.025, -0.32, 0.01]]
	for i in 4:
		var a: Array = rows[i]; var b: Array = rows[i + 1]
		for s: float in [-1.0, 1.0]:
			for u: float in [-1.0, 1.0]: for v: Vector3 in [Vector3(0, u * a[0], a[1]), Vector3(s * a[2], 0, a[1]), Vector3(0, u * b[0], b[1]), Vector3(s * a[2], 0, a[1]), Vector3(s * b[2], 0, b[1]), Vector3(0, u * b[0], b[1])]: st.add_vertex(v)
	for v: Vector3 in [Vector3(0, 0, -0.30), Vector3(0, 0.13, -0.50), Vector3(0, -0.12, -0.50), Vector3(0, 0.10, 0.1), Vector3(0, 0.18, -0.06), Vector3(0, 0.07, -0.14)]: st.add_vertex(v)
	_fish.transform_format = MultiMesh.TRANSFORM_3D; _fish.use_custom_data = true; _fish.mesh = st.commit(); _fish.instance_count = 42
	var m := ShaderMaterial.new(); m.shader = load("res://fish.gdshader"); var n := MultiMeshInstance3D.new(); n.multimesh = _fish; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 40, 800)); add_child(n)
	for i in 42: _fish.set_instance_custom_data(i, Color(rng.randf(), 1.0 if i >= 30 else 0.0, 0, 1))
	for k in 6:
		var s := {"at": _pool(), "goal": _pool(), "dir": Vector3.RIGHT, "off": []}; _schools.append(s)
		for i in 7: s.off.append(Vector3(rng.randfn() * 0.8, rng.randf_range(-0.2, 0.12), rng.randfn() * 1.0))
	_jumper = MeshInstance3D.new(); _jumper.mesh = _fish.mesh; _jumper.material_override = m; _jumper.scale = Vector3.ONE * 1.5; _jumper.hide(); add_child(_jumper)
	var disc := TorusMesh.new(); disc.inner_radius = 0.82; disc.outer_radius = 1.0; disc.rings = 24; disc.ring_segments = 4; _ring.mesh = disc; var foam := StandardMaterial3D.new(); foam.albedo_color = Color(0.92, 0.96, 0.95, 0.7); foam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _ring.material_override = foam; _ring.hide(); add_child(_ring)

## A spot with enough water, near the shore where you can see it.
func _pool() -> Vector3:
	var best := Vector3(land.lake.x, -0.4, land.lake.y)
	for i in 60:
		var p := land.lake + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(8, 48); var h := land.height(p.x, p.y)
		if h < -1.1 and h > -3.6: return Vector3(p.x, -0.42, p.y)
	return best

func _toward(f: Dictionary, speed: float, turn: float, dt: float) -> void:
	var want: Vector3 = (f.goal - f.at).normalized(); f.dir = (f.dir as Vector3).lerp(want, 1.0 - exp(-turn * dt)).normalized(); f.at += f.dir * speed * dt

func _process(dt: float) -> void:
	if bare: return
	var cam := get_viewport().get_camera_3d(); if cam: _dome.position = Vector3(cam.global_position.x, 0, cam.global_position.z)
	var t := Time.get_ticks_msec() * 0.001
	for f in _flocks:
		var b: Array = BIRDS[f.kind]; if (f.at as Vector3).distance_to(f.goal) < 14.0: f.goal = _perch(f.kind)
		_toward(f, b[3], 0.5 if f.kind == 2 else 0.9, dt); var low := land.rough(f.at.x, f.at.z) + (5.0 if f.kind == 0 else 16.0); for s in 4: low = maxf(low, _clear(f.at + f.dir * s * 11.0) + 5.0)
		if f.at.y < low: f.at.y = lerpf(f.at.y, low, minf(1.0, dt * 1.6))
		var flat := Vector3(f.dir.x, f.dir.y * 0.4, f.dir.z).normalized(); var basis_ := Basis.looking_at(-flat); var bank: float = clampf(flat.cross((f.goal - f.at).normalized()).y * 1.2, -0.7, 0.7)
		for i in b[4]: var o: Vector3 = f.off[i]; var q: Vector3 = f.at + basis_ * (o + Vector3(sin(t * 0.7 + i) * b[0], sin(t * 0.9 + i * 2.0) * b[0], 0)); var up := _put(f.kind, f.first + i, q); _mm[f.kind].set_instance_transform(f.first + i, Transform3D((basis_ * Basis(Vector3.BACK, -bank)).scaled(Vector3.ONE * up), q))
	for k in _schools.size():
		var s := _schools[k]; if (s.at as Vector3).distance_to(s.goal) < 2.0: s.goal = _pool()
		_toward(s, 1.5, 1.2, dt); if land.rough(s.at.x + s.dir.x * 2.0, s.at.z + s.dir.z * 2.0) > -0.9: s.goal = Vector3(land.lake.x, -0.42, land.lake.y)
		var b := Basis.looking_at(-(s.dir as Vector3))
		for i in 7: var p: Vector3 = s.at + b * (s.off[i] + Vector3(sin(t * 0.8 + i * 2.0) * 0.35, 0, sin(t * 0.6 + i) * 0.5)); var up := _put(3, k * 7 + i, p); _fish.set_instance_transform(k * 7 + i, Transform3D(b * Basis(Vector3.UP, sin(t + i) * 0.25) * Basis.from_scale(Vector3.ONE * (1.7 + 0.15 * (i % 4)) * up), p))
	_jump(dt); _fall(dt)

func _put(kind: int, i: int, p: Vector3) -> float:
	if spots[kind].size() <= i: spots[kind].resize(i + 1)
	var k := Vector2i(kind, i); var up := 0.001 if _gone.has(k) else 1.0; spots[kind][i] = p if up == 1.0 else Vector3(0, -999, 0); return up

## The closest bird or fish to a point, as Vector2i(kind, number). x is -1 if there is none.
func near(p: Vector3, reach: float) -> Vector2i:
	var best := Vector2i(-1, 0); var least := reach
	for kind in 4: for i in spots[kind].size(): var d: float = spots[kind][i].distance_to(p); if d < least: least = d; best = Vector2i(kind, i)
	return best

func at_(k: Vector2i) -> Vector3: return spots[k.x][k.y]

## It tumbles down, or floats up, and lies there to be taken.
func shoot(k: Vector2i) -> void:
	var p := at_(k); _gone[k] = 45.0; var n := MeshInstance3D.new(); n.mesh = _fish.mesh if k.x == 3 else _mm[k.x].mesh
	if not _small_things.has(k.x): var m := StandardMaterial3D.new(); m.albedo_color = Color(0.62, 0.66, 0.66) if k.x == 3 else BIRDS[k.x][8]; m.cull_mode = BaseMaterial3D.CULL_DISABLED; _small_things[k.x] = m
	n.material_override = _small_things[k.x]; n.position = p; n.scale = Vector3.ONE * (2.4 if k.x == 3 else 1.3); add_child(n); _falls.append({"node": n, "v": Vector3(rng.randfn() * 2.0, 2.0, rng.randfn() * 2.0), "fish": k.x == 3, "t": 0.0, "down": false})

func _fall(dt: float) -> void:
	for k: Vector2i in _gone.keys(): _gone[k] -= dt; if _gone[k] < 0.0: _gone.erase(k)
	for i in range(_falls.size() - 1, -1, -1):
		var f := _falls[i]; var n: Node3D = f.node; f.t += dt; var low := maxf(land.rough(n.position.x, n.position.z), Land.WATER) + 0.12
		if f.fish: n.position.y = move_toward(n.position.y, low, dt * 1.6); n.rotation.z = lerp_angle(n.rotation.z, PI / 2, dt * 3.0); f.down = n.position.y > low - 0.05
		elif not f.down: f.v.y -= 19.0 * dt; n.position += f.v * dt; n.rotation += Vector3(7, 3, 5) * dt; if n.position.y < low: n.position.y = low; n.rotation = Vector3(0, n.rotation.y, PI * 0.9); f.down = true
		if f.down and n.position.distance_to(you) < 3.2: dropped.emit("fish" if f.fish else "fowl", n.position); n.queue_free(); _falls.remove_at(i)
		elif f.t > 120.0: n.queue_free(); _falls.remove_at(i)

## Now and then a fish jumps.
func _jump(dt: float) -> void:
	if _leap.t < 0.0:
		_leap.wait -= dt
		if _leap.wait < 0.0:
			var s: Dictionary = _schools[rng.randi() % 6]; var spot: Vector3 = s.at; var way: Vector3 = s.dir
			for i in 40: # Near you, if there is water.
				var p := Vector2(you.x, you.z) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(7, 34)
				if land.height(p.x, p.y) < -0.9: spot = Vector3(p.x, 0, p.y); way = Vector3(rng.randfn(), 0, rng.randfn()).normalized(); break
			_leap = {"t": 0.0, "wait": rng.randf_range(2.5, 6.0), "from": spot, "dir": way}; _ring.position = Vector3(spot.x, 0.06, spot.z); _ring.show()
		else: _ring.hide()
		return
	_leap.t += dt; var t: float = _leap.t; var up := 4.6 * t - 4.9 * t * t; _jumper.visible = up > -0.3; _jumper.position = (_leap.from as Vector3) * Vector3(1, 0, 1) + _leap.dir * 1.8 * t + Vector3.UP * up; _jumper.basis = Basis.looking_at(-((_leap.dir as Vector3) * 1.8 + Vector3.UP * (4.6 - 9.8 * t))).scaled(Vector3.ONE * 2.6)
	if t > 0.95 and t - dt <= 0.95: _ring.position = Vector3(_jumper.position.x, 0.06, _jumper.position.z); splash = _ring.position
	var k := fmod(t, 0.95); _ring.scale = Vector3(0.2 + k * 1.6, 0.3, 0.2 + k * 1.6); (_ring.material_override as StandardMaterial3D).albedo_color.a = maxf(0.0, 0.7 - k * 0.75)
	if t > 1.85: _leap.t = -1.0; _jumper.hide()
