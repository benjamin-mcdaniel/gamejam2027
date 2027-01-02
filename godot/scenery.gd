class_name Scenery
extends Node3D
## Draws the valley. Ground, water and sky are made by code, trees are free Quaternius models.
## Some things have two or three looks to compare. Keys 1 to 7 swap them while you play.

const LOOKS := [["grass", "Grass", ["ours", "free pack", "free pack, wild"]], ["flower", "Flowers", ["ours", "free pack"]], ["bush", "Bushes", ["ours", "free pack"]], ["rock", "Rocks", ["ours", "free pack"]], ["floor", "Forest floor", ["bare", "ferns and mushrooms"]], ["ground", "Ground", ["flat color", "with grain"]], ["camp", "Camp", ["ours", "free pack"]]]
static var look := {"grass": 1, "flower": 1, "bush": 1, "rock": 1, "floor": 1, "ground": 1}                  ## Which look is showing, kept when you change valleys.
var _sets := {}                        ## Name and number: the node that holds that look.
var sky: SkyLife
var dens: Array[Camp] = []
var _into: Node3D = self

var land: Land
var layout: Layout
var camp: Camp
var rng := RandomNumberGenerator.new()

signal at_step(part: float)         ## How much is built, from 0 to 1.
var _models: Array[Array] = []      ## Every model with its material, for the loading screen.

func build(l: Land) -> void:
	land = l; land.corners(); layout = Layout.new(l); rng.seed = 11
	sky = SkyLife.new(land); sky.trees(layout); add_child(sky)
	_sky(); await _pause(0.15); _ground(); await _pause(0.35); _water(); _stuff(); await _pause(0.65); _grass(); await _pause(0.9); camp = Camp.new(land, layout); add_child(camp); _floor()
	for d in layout.dens: var n := Camp.new(land, layout, d); add_child(n); dens.append(n); await _pause(1.0)
	_sets["camp0"] = camp.plain; _sets["camp1"] = camp.kit

func _pause(k: float) -> void: at_step.emit(k); if is_inside_tree(): await get_tree().process_frame

## One of everything, small and side by side.
func parade() -> Node3D:
	var root := Node3D.new(); var n := ceili(sqrt(_models.size()))
	for i in _models.size():
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = _models[i][0]; mm.instance_count = 1; var big: float = mm.mesh.get_aabb().get_longest_axis_size(); mm.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE / big), Vector3.ZERO)); mm.set_instance_custom_data(0, Color.WHITE)
		var m := MultiMeshInstance3D.new(); m.multimesh = mm; m.material_override = _models[i][1]; m.position = Vector3(i % n - n / 2.0, i / n - n / 2.0, 0) * 1.5; root.add_child(m)
	return root

func _hold(name_: String, which: int) -> void:
	var k := name_ + str(which)
	if not _sets.has(k): _sets[k] = Node3D.new(); add_child(_sets[k])
	_into = _sets[k]

func show_look() -> void: for l: Array in LOOKS: for i in l[2].size(): if _sets.has(l[0] + str(i)): _sets[l[0] + str(i)].visible = i == look.get(l[0], 0)
func swap(i: int) -> String: var l: Array = LOOKS[i]; look[l[0]] = (look.get(l[0], 0) + 1) % l[2].size(); show_look(); return "%s: %s, %s" % [l[1], "ABC"[look[l[0]]], l[2][look[l[0]]]]

func _sky() -> void:
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.26, 0.45, 0.66); mat.sky_horizon_color = Color(0.93, 0.74, 0.55); mat.sky_curve = 0.13
	mat.ground_horizon_color = Color(0.86, 0.68, 0.52); mat.ground_bottom_color = Color(0.35, 0.3, 0.27); mat.sun_angle_max = 24.0
	var sky := Sky.new(); sky.sky_material = mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.56, 0.62, 0.76); env.ambient_light_energy = 0.88
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_exposure = 0.92
	env.fog_enabled = true; env.fog_light_color = Color(0.62, 0.60, 0.62); env.fog_density = 0.0030; env.fog_sky_affect = 0.12; env.fog_sun_scatter = 0.12
	env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.06
	env.adjustment_enabled = true; env.adjustment_saturation = 1.0; env.adjustment_contrast = 1.05
	var world := WorldEnvironment.new(); world.environment = env; add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-26, 212, 0); sun.light_color = Color(1.0, 0.79, 0.54); sun.light_energy = 1.12
	sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_max_distance = 120; sun.shadow_blur = 1.3
	add_child(sun)
	# A soft second light from the other side, so shaded bark and armor keep their color.
	var fill := DirectionalLight3D.new(); fill.rotation_degrees = Vector3(-38, 20, 0); fill.light_color = Color(0.62, 0.72, 0.95); fill.light_energy = 0.34; fill.light_specular = 0.0; fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add_child(fill)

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
	var grain := ShaderMaterial.new(); grain.shader = load("res://ground.gdshader"); for t: String in ["turf", "dirt", "stone"]: grain.set_shader_parameter(t, load("res://nature/%s.webp" % t))
	var size := 2.5; var per := 24; var chunks := int(Land.HALF * 2 / (size * per))
	for cx in chunks:
		for cz in chunks:
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var ox := -Land.HALF + cx * size * per; var oz := -Land.HALF + cz * size * per
			var p := []
			for i in per + 1:
				var row := []
				for j in per + 1: row.append(land.corners()[(cx * per + i) * (Land.N + 1) + cz * per + j])
				p.append(row)
			for i in per:
				for j in per:
					var a: Vector3 = p[i][j]; var b: Vector3 = p[i + 1][j]; var c: Vector3 = p[i + 1][j + 1]; var d: Vector3 = p[i][j + 1]
					for t in ([[a, b, c], [a, c, d]] if (i + j) % 2 else [[a, b, d], [b, c, d]]):
						var nrm: Vector3 = (t[2] - t[0]).cross(t[1] - t[0]).normalized(); var m: Vector3 = (t[0] + t[1] + t[2]) / 3.0
						var col := ground_color(m.x, m.z, m.y, nrm.y); var k := 0.94 + rng.randf() * 0.12
						for v: Vector3 in t:
							var c2 := Color(col.r * k, col.g * k, col.b * k).lerp(Color(0.42, 0.32, 0.215) * k, layout.worn(v.x, v.z) * 0.92); st.set_normal(nrm); st.set_color(Color(c2.r, c2.g, c2.b)); st.add_vertex(v)
			var piece := st.commit(); _hold("ground", 0); _show(piece, mat); _hold("ground", 1); _show(piece, grain)
	_into = self

func _show(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat; _into.add_child(mi); return mi

func _water() -> void:
	var pm := PlaneMesh.new(); pm.size = Vector2(Land.HALF * 2, Land.HALF * 2); pm.subdivide_width = 200; pm.subdivide_depth = 200
	var m := ShaderMaterial.new(); m.shader = load("res://water.gdshader")
	var w := _show(pm, m); w.position.y = Land.WATER; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Groups things by area, so the engine can skip what you cannot see.
func _many(mesh: Mesh, places: Array, mat: Material, near := 0.0, far := 0.0, shadow := true, tints := [], cell := 50.0) -> void:
	_models.append([mesh, mat]); var groups := {}
	for i in places.size():
		var t: Transform3D = places[i]; var k := Vector2i(floori(t.origin.x / cell), floori(t.origin.z / cell))
		if not groups.has(k): groups[k] = []
		groups[k].append(i)
	for k: Vector2i in groups:
		var g: Array = groups[k]; var mid := Vector3.ZERO
		for i: int in g: mid += places[i].origin / g.size()
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = not tints.is_empty(); mm.mesh = mesh; mm.instance_count = g.size()
		for i in g.size():
			var t: Transform3D = places[g[i]]; mm.set_instance_transform(i, Transform3D(t.basis, t.origin - mid))
			if not tints.is_empty(): mm.set_instance_custom_data(i, tints[g[i]])
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = mat; n.position = mid
		n.visibility_range_begin = near; n.visibility_range_end = far; n.visibility_range_begin_margin = 2.0 if near > 0.0 else 0.0; n.visibility_range_end_margin = 2.0 if far > 0.0 else 0.0
		if not shadow: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_into.add_child(n)

func _stuff() -> void:
	var mat := ShaderMaterial.new(); mat.shader = load("res://plant.gdshader"); var stone := ShaderMaterial.new(); stone.shader = load("res://rock.gdshader"); var shape := Shape.new(); var groups := {}
	for t: Dictionary in layout.things:
		var k: String = t.kind + str(t.shape)
		if not groups.has(k): groups[k] = [[], [], t.kind, t.shape]
		groups[k][0].append(Transform3D(Basis.from_euler(t.turn) * Basis.from_scale(t.size), t.at)); groups[k][1].append(Shape.tint(t.kind, t.tint, rng))
	for k: String in groups:
		var g: Array = groups[k]; var kind: String = g[2]
		if Layout.KINDS.has(kind):
			var n := kind + str(g[3]); var sunk := []
			for t: Transform3D in g[0]: sunk.append(t.translated(Vector3.DOWN * 0.35 * t.basis.y.length()))
			_many(Kit.mesh(n, 0), sunk, null, 0.0, 48.0, true, g[1], 30.0); _many(Kit.mesh(n, 1), sunk, null, 48.0, 115.0, true, g[1], 30.0); _many(Kit.mesh(n, 2), sunk, null, 115.0, 0.0, false, g[1], 30.0)
		elif kind == "rock":
			_hold("rock", 0); _many(shape.make(kind, g[3]), g[0], stone, 0.0, 0.0, true, g[1]); _hold("rock", 1); var two := [[], []]
			for t: Transform3D in g[0]: var r := t.basis.x.length(); two[1 if r > 2.4 else 0].append(Transform3D(Basis.from_euler(Vector3(sin(r * 50.0) * 0.18, r * 90.0, sin(r * 70.0) * 0.18)).scaled(Vector3.ONE * r * 1.05), t.origin + Vector3.DOWN * r * 0.15))
			for b in 2: if not two[b].is_empty(): var n := "rock%d" % (g[3] % 4 if b == 0 else 4 + g[3] % 2); _many(Kit.mesh(n, 0), two[b], null, 0.0, 70.0 if b == 0 else 130.0); _many(Kit.mesh(n, 1), two[b], null, 70.0 if b == 0 else 130.0, 0.0, false)
		elif kind == "bush":
			_hold("bush", 0); _many(shape.make(kind, g[3], 1), g[0], mat, 0.0, 45.0, true, g[1], 28.0); _many(shape.make(kind, g[3], 0), g[0], mat, 45.0, 210.0, false, g[1], 28.0)
			_hold("bush", 1); var big := []; for t: Transform3D in g[0]: big.append(Transform3D(t.basis * 1.3, t.origin))
			_many(Kit.mesh("bush%d" % g[3], 0), big, null, 0.0, 42.0, true, g[1], 28.0); _many(Kit.mesh("bush%d" % g[3], 1), big, null, 42.0, 210.0, false, g[1], 28.0)
		else: _many(shape.make(kind, g[3]), g[0], mat, 0.0, 140.0, true, g[1])
		_into = self
	var spots := []; var tints := []; var kinds := [[], [], [], [], []]
	for f: Dictionary in layout.flowers: spots.append(Transform3D(Basis(Vector3.UP, f.turn).scaled(Vector3.ONE * f.size), f.at)); tints.append(Shape.tint("flower", f.tint, rng)); kinds[f.tint].append(spots[-1])
	var fm := ShaderMaterial.new(); fm.shader = load("res://flower.gdshader")
	_hold("flower", 0); _many(shape.make("flower", 0), spots, fm, 0.0, 80.0, false, tints, 24.0); _hold("flower", 1)
	for i in 5: if not kinds[i].is_empty(): _many(Kit.mesh("flower%d" % i, 0), kinds[i], null, 0.0, 36.0, false, [], 24.0); _many(Kit.mesh("flower%d" % i, 1), kinds[i], null, 36.0, 80.0, false, [], 24.0)
	_into = self

## Ferns, leafy plants, clover and mushrooms in the shade of the woods.
func _floor() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 23; var spots := [[], [], [], [], [], [], [], []]
	for g in layout.groves:
		for k in int(g.z * 4.5):
			var mid := Vector2(g.x, g.y) + Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * g.z * 1.1; var what: int = [0, 1, 2, 3, 4, 5, 6, 7][r.randi() % 8]
			for n in r.randi_range(2, 6):
				var p := mid + Vector2(r.randfn(), r.randfn()) * 1.6; var h := land.height(p.x, p.y); var free := h > 1.6 and land.normal(p.x, p.y).y > 0.78
				for s: Vector3 in land.solids_near(p.x, p.y): if Vector2(s.x, s.y).distance_to(p) < s.z + 0.2: free = false
				if free: spots[what].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.7, 1.35)), Vector3(p.x, h - 0.03, p.y)))
	_hold("floor", 1)
	for i in 8: if not spots[i].is_empty(): _many(Kit.mesh("floor%d" % i), spots[i], null, 0.0, 62.0, i < 3, [], 24.0)
	_into = self

func _grass() -> void:
	var mat := ShaderMaterial.new(); mat.shader = load("res://grass.gdshader")
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var a := rng.randf() * TAU; var o := Vector3(cos(a), 0, sin(a)) * rng.randf() * 0.34; var side := Vector3(cos(a * 2.0), 0, sin(a * 2.0)) * 0.055; var tip := o + Vector3(rng.randf() - 0.5, 0, rng.randf() - 0.5) * 0.35 + Vector3.UP * rng.randf_range(0.35, 0.7)
		for v: Array in [[o - side, 0.0], [o + side, 0.0], [tip, 1.0]]: st.set_normal(Vector3.UP); st.set_uv(Vector2(0, v[1])); st.add_vertex(v[0])
	var tuft := st.commit(); var places := []
	for i in 330000:
		var x := rng.randf_range(-195, 195); var z := rng.randf_range(-195, 195)
		# Deep meadows in some places, a few blades in others.
		var lush := land._small.get_noise_2d(x * 0.45 + 40, z * 0.45) + land._big.get_noise_2d(z * 2.0, x * 2.0) * 0.5
		if rng.randf() > 0.035 + 0.9 * smoothstep(0.06, 0.34, lush): continue
		var h := land.height(x, z)
		if h < 1.5 or h > 40.0 or layout.worn(x, z) > 0.25 + rng.randf() * 0.3 or land.normal(x, z).y < 0.8: continue
		var k := rng.randf_range(0.6, 1.1) + 0.5 * smoothstep(0.1, 0.4, lush)
		places.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(k, k, k)), Vector3(x, h - 0.04, z)))
	_hold("grass", 0); _many(tuft, places, mat, 0.0, 78.0, false, [], 24.0)
	for which in 2:
		var sorts := [[], [], []]; _hold("grass", which + 1)
		for i in places.size(): sorts[[0, 0, 1, 1, 2][i % 5]].append(places[i])
		for i in 3: var n: String = [["grass0", "grass1", "grass2"], ["grass1", "wild0", "wild2"]][which][i]; var far: float = [30.0, 22.0][which]; _many(Kit.mesh(n, 0), sorts[i], null, 0.0, far, false, [], 24.0); _many(Kit.mesh(n, 1), sorts[i], null, far, 78.0, false, [], 24.0)
	_into = self
