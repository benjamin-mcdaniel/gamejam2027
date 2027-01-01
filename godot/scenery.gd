class_name Scenery
extends Node3D
## Draws the valley: low-poly ground, water, trees, rocks and grass. All made by code.

var land: Land
var rng := RandomNumberGenerator.new()

func build(l: Land) -> void:
	land = l; rng.seed = 11
	_sky(); _ground(); _water(); _plants(); _grass()

func _sky() -> void:
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.26, 0.45, 0.66); mat.sky_horizon_color = Color(0.93, 0.74, 0.55); mat.sky_curve = 0.13
	mat.ground_horizon_color = Color(0.86, 0.68, 0.52); mat.ground_bottom_color = Color(0.35, 0.3, 0.27); mat.sun_angle_max = 24.0
	var sky := Sky.new(); sky.sky_material = mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.56, 0.62, 0.76); env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_exposure = 0.92
	env.fog_enabled = true; env.fog_light_color = Color(0.62, 0.60, 0.62); env.fog_density = 0.0030; env.fog_sky_affect = 0.12; env.fog_sun_scatter = 0.12
	env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.06
	env.adjustment_enabled = true; env.adjustment_saturation = 1.0; env.adjustment_contrast = 1.05
	var world := WorldEnvironment.new(); world.environment = env; add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-26, 212, 0); sun.light_color = Color(1.0, 0.79, 0.54); sun.light_energy = 1.12
	sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_max_distance = 85; sun.shadow_blur = 1.3
	add_child(sun)

func ground_color(x: float, z: float, h: float, up: float) -> Color:
	var n := land._small.get_noise_2d(x * 1.7, z * 1.7)
	var c := Color(0.27, 0.35, 0.17).lerp(Color(0.43, 0.41, 0.22), clampf(0.5 + land._big.get_noise_2d(x * 2.5, z * 2.5) * 1.3 + n * 0.5, 0, 1))
	c = c.lerp(Color(0.40, 0.31, 0.20), smoothstep(0.25, 0.5, n) * 0.6)
	c = c.lerp(Color(0.60, 0.51, 0.34), 1.0 - smoothstep(0.5, 1.7, h + n))
	c = c.lerp(Color(0.37, 0.36, 0.37), smoothstep(0.84, 0.70, up))
	c = c.lerp(Color(0.86, 0.88, 0.92), smoothstep(48, 62, h + n * 12.0) * smoothstep(0.45, 0.7, up))
	return c

func _ground() -> void:
	var mat := StandardMaterial3D.new(); mat.vertex_color_use_as_albedo = true; mat.vertex_color_is_srgb = true; mat.roughness = 1.0; mat.metallic_specular = 0.1
	var size := 2.5; var per := 24; var chunks := int(Land.HALF * 2 / (size * per))
	for cx in chunks:
		for cz in chunks:
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var ox := -Land.HALF + cx * size * per; var oz := -Land.HALF + cz * size * per
			var p := []
			for i in per + 1:
				var row := []
				for j in per + 1: row.append(Vector3(ox + i * size, land.height(ox + i * size, oz + j * size), oz + j * size))
				p.append(row)
			for i in per:
				for j in per:
					var a: Vector3 = p[i][j]; var b: Vector3 = p[i + 1][j]; var c: Vector3 = p[i + 1][j + 1]; var d: Vector3 = p[i][j + 1]
					for t in ([[a, b, c], [a, c, d]] if (i + j) % 2 else [[a, b, d], [b, c, d]]):
						var nrm: Vector3 = (t[2] - t[0]).cross(t[1] - t[0]).normalized(); var m: Vector3 = (t[0] + t[1] + t[2]) / 3.0
						var col := ground_color(m.x, m.z, m.y, nrm.y); var k := 0.94 + rng.randf() * 0.12
						for v: Vector3 in t: st.set_normal(nrm); st.set_color(Color(col.r * k, col.g * k, col.b * k)); st.add_vertex(v)
			_show(st.commit(), mat)

func _show(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat; add_child(mi); return mi

func _water() -> void:
	var pm := PlaneMesh.new(); pm.size = Vector2(Land.HALF * 2, Land.HALF * 2); pm.subdivide_width = 150; pm.subdivide_depth = 150
	var m := ShaderMaterial.new(); m.shader = load("res://water.gdshader")
	var w := _show(pm, m); w.position.y = Land.WATER; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n := (c - a).cross(b - a).normalized(); var k := 0.9 + rng.randf() * 0.2
	for v: Vector3 in [a, b, c]: st.set_normal(n); st.set_color(Color(col.r * k, col.g * k, col.b * k)); st.add_vertex(v)

func _ring(r: float, y: float, sides: int, rough: float, turn := 0.0) -> Array:
	var out := []
	for i in sides:
		var a := TAU * i / sides + turn; var q := r * (1.0 + (rng.randf() - 0.5) * rough)
		out.append(Vector3(cos(a) * q, y + (rng.randf() - 0.5) * rough * r * 0.5, sin(a) * q))
	return out

func _tube(st: SurfaceTool, lo: Array, hi: Array, col: Color) -> void:
	for i in lo.size():
		var j := (i + 1) % lo.size()
		_tri(st, lo[i], hi[i], lo[j], col); _tri(st, lo[j], hi[i], hi[j], col)

func _cone(st: SurfaceTool, lo: Array, tip: Vector3, col: Color) -> void:
	for i in lo.size(): _tri(st, lo[i], tip, lo[(i + 1) % lo.size()], col)

func _blob(st: SurfaceTool, at: Vector3, r: float, col: Color) -> void:
	var rings := [[at + Vector3.DOWN * r * 0.8]]
	for y: float in [-0.45, 0.1, 0.6]:
		var ring := _ring(r * sqrt(1.0 - y * y), y * r * 0.85, 7, 0.34, rng.randf()); rings.append(ring.map(func(v: Vector3) -> Vector3: return v + at))
	for i in 7: _tri(st, rings[0][0], rings[1][i], rings[1][(i + 1) % 7], col.darkened(0.25))
	_tube(st, rings[1], rings[2], col); _tube(st, rings[2], rings[3], col.lightened(0.05)); _cone(st, rings[3], at + Vector3.UP * r * 0.95, col.lightened(0.1))

func pine() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tube(st, _ring(0.32, -0.6, 6, 0.1), _ring(0.16, 5, 6, 0.1), Color(0.30, 0.21, 0.15))
	for i in 5:
		var r := 2.3 - i * 0.42; var y := 1.9 + i * 1.45
		var lo := _ring(r, y, 9, 0.3, i * 0.5); _cone(st, lo, Vector3(0, y + 2.7 - i * 0.15, 0), Color(0.13, 0.24, 0.17).lerp(Color(0.22, 0.33, 0.18), i / 5.0))
		for k in 9: _tri(st, lo[(k + 1) % 9], Vector3(0, y + 0.45, 0), lo[k], Color(0.07, 0.13, 0.10))
	return st.commit()

func leafy(col: Color) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var bark := Color(0.33, 0.25, 0.20)
	var mid := _ring(0.22, 3.6, 6, 0.1).map(func(v: Vector3) -> Vector3: return v + Vector3(0.25, 0, 0.1))
	_tube(st, _ring(0.42, -0.6, 6, 0.15), mid, bark); _cone(st, mid, Vector3(0.2, 6.2, 0.3), bark)
	for b: Array in [[0.2, 6.2, 0.2, 2.1], [1.6, 5.1, 0.5, 1.5], [-1.4, 5.3, -0.4, 1.6], [0.1, 5.0, -1.5, 1.4], [0.3, 7.5, 0.1, 1.3]]: _blob(st, Vector3(b[0], b[1], b[2]), b[3], col)
	return st.commit()

func rock() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var c := Color(0.42, 0.41, 0.41)
	var a := _ring(1.0, -0.4, 7, 0.3); var b := _ring(0.95, 0.5, 7, 0.35); var d := _ring(0.5, 1.1, 7, 0.35)
	_tube(st, a, b, c); _tube(st, b, d, c.lightened(0.06)); _cone(st, d, Vector3(0.1, 1.25, 0), Color(0.36, 0.42, 0.24))
	return st.commit()

func _many(mesh: Mesh, places: Array, mat: Material, reach: float, shadow := true) -> void:
	# Grouped by area, so the engine can skip what you cannot see.
	var groups := {}; var cell := 60.0 if shadow else 24.0
	for t: Transform3D in places:
		var k := Vector2i(floori(t.origin.x / cell), floori(t.origin.z / cell))
		if not groups.has(k): groups[k] = []
		groups[k].append(t)
	for k: Vector2i in groups:
		var mid := Vector3((k.x + 0.5) * cell, 0, (k.y + 0.5) * cell); var g: Array = groups[k]
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = g.size()
		for i in g.size(): mm.set_instance_transform(i, g[i].translated(-mid))
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = mat; n.position = mid
		if reach > 0.0: n.visibility_range_end = reach
		if not shadow: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)

func _plants() -> void:
	var mat := ShaderMaterial.new(); mat.shader = load("res://plant.gdshader")
	var kinds := [pine(), pine(), leafy(Color(0.38, 0.40, 0.15)), leafy(Color(0.62, 0.38, 0.13)), leafy(Color(0.60, 0.25, 0.12)), rock()]
	var places := [[], [], [], [], [], []]
	for i in 5200:
		var x := rng.randf_range(-250, 250); var z := rng.randf_range(-250, 250); var h := land.height(x, z); var up := land.normal(x, z).y
		if h < 1.4 or Vector2(x, z).length() < 15.0: continue
		var woods := land._big.get_noise_2d(x * 3.1 + 90, z * 3.1); var stone := rng.randf() < 0.13
		if stone:
			if rng.randf() < 0.5: continue
		elif up < 0.80 or h > 52.0 or rng.randf() > smoothstep(-0.12, 0.32, woods) * 0.62 + 0.03: continue
		var k := rng.randf_range(0.75, 1.35); var r := (0.95 if stone else 0.45) * k
		var clear := true
		for s: Vector3 in land.solids_near(x, z): if Vector2(s.x - x, s.y - z).length() < s.z + r + 1.5: clear = false
		if not clear: continue
		land.add_solid(x, z, r)
		var kind := 5 if stone else (rng.randi() % 2 if h > 17.0 or land._small.get_noise_2d(x * 0.4, z * 0.4) > 0.1 else 2 + rng.randi() % 3)
		places[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * k), Vector3(x, h, z)))
	for i in 6: _many(kinds[i], places[i], mat, 0.0)

func _grass() -> void:
	var mat := ShaderMaterial.new(); mat.shader = load("res://grass.gdshader")
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var a := rng.randf() * TAU; var o := Vector3(cos(a), 0, sin(a)) * rng.randf() * 0.34; var side := Vector3(cos(a * 2.0), 0, sin(a * 2.0)) * 0.055; var tip := o + Vector3(rng.randf() - 0.5, 0, rng.randf() - 0.5) * 0.35 + Vector3.UP * rng.randf_range(0.35, 0.7)
		for v: Array in [[o - side, 0.0], [o + side, 0.0], [tip, 1.0]]: st.set_normal(Vector3.UP); st.set_uv(Vector2(0, v[1])); st.add_vertex(v[0])
	var tuft := st.commit(); var places := []
	for i in 90000:
		var x := rng.randf_range(-190, 190); var z := rng.randf_range(-190, 190)
		# Thick in some places, bare in others.
		if rng.randf() > smoothstep(-0.18, 0.42, land._small.get_noise_2d(x * 0.55 + 40, z * 0.55)): continue
		var h := land.height(x, z)
		if h < 1.5 or h > 40.0 or land.normal(x, z).y < 0.8: continue
		var k := rng.randf_range(0.7, 1.4)
		places.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(k, k, k)), Vector3(x, h - 0.04, z)))
	_many(tuft, places, mat, 75.0, false)
