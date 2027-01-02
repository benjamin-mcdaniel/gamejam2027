class_name Scenery
extends Node3D
## Draws the valley. Ground, water and sky are made by code, trees are free Quaternius models.
## The owner's picks are in docs/decisions.md (D-101): our own grass, flowers and ground, free trees, rocks and bushes.

var breakable: Array[Dictionary] = []  ## Trees and brambles you can knock down.
var sky: SkyLife
var dens: Array[Camp] = []

var land: Land
var layout: Layout
var look := {}                      ## The recipe of this land.
var home: Keep                      ## Your hideout, if this is it.
var camp: Camp
var rng := RandomNumberGenerator.new()

signal at_step(part: float)         ## How much is built, from 0 to 1.
var _models: Array[Array] = []      ## Every model with its material, for the loading screen.

func build(l: Land) -> void:
	land = l; land.corners(); layout = Layout.new(l); rng.seed = 11; RenderingServer.global_shader_parameter_set("snow_at", land.snow)
	sky = SkyLife.new(land); sky.bare = l.kind == "cave"; sky.trees(layout); add_child(sky)
	look = Recipe.of(l.kind); _sky(); await _pause(0.15); _ground(); await _pause(0.35); _water(); _river(); _stuff(); _forage(); await _pause(0.65); _grass(); await _pause(0.9); _floor(); _wisps()
	if land.kind == "cave": _roof(); _glowing()
	if look.wild: camp = Camp.new(land, layout)
	elif land.kind == "hideout": home = Keep.hideout(land); camp = home
	else: camp = Camp.new(land, layout, {"empty": true})
	add_child(camp)
	if layout.mouth != Vector2.INF: var m := Keep.mouth(land, layout.mouth, layout.mouth_turn, land.kind == "cave"); add_child(m); camp.uses.append_array(m.uses)
	for d in layout.dens: var n: Camp = Keep.tower(land, d) if d.has("keep") else Camp.new(land, layout, d); add_child(n); dens.append(n); await _pause(1.0)

func _pause(k: float) -> void: at_step.emit(k); if is_inside_tree(): await get_tree().process_frame

## One of everything, small and side by side.
func parade() -> Node3D:
	var root := Node3D.new(); var n := ceili(sqrt(_models.size()))
	for i in _models.size():
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = _models[i][0]; mm.instance_count = 1; var big: float = mm.mesh.get_aabb().get_longest_axis_size(); mm.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE / big), Vector3.ZERO)); mm.set_instance_custom_data(0, Color.WHITE)
		var m := MultiMeshInstance3D.new(); m.multimesh = mm; m.material_override = _models[i][1]; m.position = Vector3(i % n - n / 2.0, i / n - n / 2.0, 0) * 1.5; root.add_child(m)
	return root

func _sky() -> void:
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = look.sky[0]; mat.sky_horizon_color = look.sky[1]; mat.sky_curve = 0.13
	mat.ground_horizon_color = (look.sky[1] as Color).darkened(0.08); mat.ground_bottom_color = Color(0.35, 0.3, 0.27); mat.sun_angle_max = 24.0
	var sky := Sky.new(); sky.sky_material = mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = look.shade; env.ambient_light_energy = 0.88
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_exposure = 0.92
	env.fog_enabled = true; env.fog_light_color = look.fog; env.fog_density = look.haze; env.fog_sky_affect = 0.12 if look.haze < 0.005 else 0.6; env.fog_sun_scatter = 0.12
	env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.06
	env.adjustment_enabled = true; env.adjustment_saturation = 1.0; env.adjustment_contrast = 1.05
	var world := WorldEnvironment.new(); world.environment = env; add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-26, 212, 0); sun.light_color = look.sun; sun.light_energy = look.bright; sun.visible = look.bright > 0.0
	sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_max_distance = 120; sun.shadow_blur = 1.3
	add_child(sun)
	# A soft second light from the other side, so shaded bark and armor keep their color.
	var fill := DirectionalLight3D.new(); fill.rotation_degrees = Vector3(-38, 20, 0); fill.light_color = Color(0.62, 0.72, 0.95); fill.light_energy = 0.34; fill.light_specular = 0.0; fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add_child(fill)

func ground_color(x: float, z: float, h: float, up: float) -> Color:
	var n := land._small.get_noise_2d(x * 1.7, z * 1.7)
	var c := (look.ground[0] as Color).lerp(look.ground[1], clampf(0.5 + land._big.get_noise_2d(x * 2.5, z * 2.5) * 1.3 + n * 0.5, 0, 1))
	c = c.lerp(look.ground[2], smoothstep(0.25, 0.5, n) * 0.6)
	c = c.lerp(Color(0.60, 0.51, 0.34), 1.0 - smoothstep(0.5, 1.7, h + n))
	c = c.lerp(Color(0.37, 0.36, 0.37), smoothstep(0.84, 0.70, up))
	if land.kind == "cave":
		# Crystals and fires paint the rock around them with their light.
		for k: Dictionary in _shine.get(Vector2i(floori(x / 16.0), floori(z / 16.0)), []): var d := Vector2(k.at.x - x, k.at.z - z).length(); c = c.lerp(k.color, 0.62 * k.size * pow(maxf(0.0, 1.0 - d / (7.0 + 5.0 * k.size)), 2.0))
		return c
	# Bands of darker stone, and shade in the gullies.
	if up < 0.75: c = c.darkened(0.16 * smoothstep(-0.2, 0.5, sin(h * 0.55 + land._small.get_noise_2d(x, z) * 5.0)) + 0.16 * smoothstep(0.1, -0.35, land._small.get_noise_2d(x * 0.55 + 700.0, z * 0.55)))
	return c.lerp(Color(0.80, 0.85, 0.93), snowy(x, z, h, up))

var _shine := {}
func _find_light() -> void:
	var all := layout.crystals.duplicate(); for d in layout.dens: for f: Vector2 in d.fires: all.append({"at": Vector3(f.x, 0, f.y), "size": 1.5, "color": Color(1.0, 0.55, 0.20)})
	for c: Dictionary in all: var k := Vector2i(floori(c.at.x / 16.0), floori(c.at.z / 16.0)); for a in range(-1, 2): for b in range(-1, 2): _shine.get_or_add(k + Vector2i(a, b), []).append(c)

## The rock over a cave, seen from below.
func _roof() -> void:
	var mat := ShaderMaterial.new(); mat.shader = load("res://ground.gdshader"); for t: String in ["turf", "dirt", "stone"]: mat.set_shader_parameter(t, load("res://nature/stone.webp"))
	var n := 110; var p := PackedVector3Array(); var inside := PackedFloat32Array()
	for i in n + 1: for j in n + 1: var x := -176.0 + i * 3.2 + sin(i * 12.9 + j * 78.2) * 0.9; var z := -176.0 + j * 3.2 + sin(i * 39.3 + j * 11.1) * 0.9; p.append(Vector3(x, land.ceiling(x, z), z)); inside.append(land.outside(x, z))
	for cx in 5: for cz in 5:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var any := false
		for i in range(cx * 22, cx * 22 + 22): for j in range(cz * 22, cz * 22 + 22):
			var k := i * (n + 1) + j; if minf(minf(inside[k], inside[k + 1]), minf(inside[k + n + 1], inside[k + n + 2])) > 7.0: continue
			any = true
			for t: Array in [[k, k + n + 2, k + n + 1], [k, k + 1, k + n + 2]]:
				var a := p[t[0]]; var b := p[t[1]]; var c := p[t[2]]; var nrm := (c - a).cross(b - a).normalized(); if nrm.y > 0.0: nrm = -nrm
				var m := (a + b + c) / 3.0; var col := ground_color(m.x, m.z, m.y, 0.5).darkened(0.30); for v: Vector3 in [a, b, c]: st.set_normal(nrm); st.set_color(Color(col.r, col.g, col.b, 1.0)); st.add_vertex(v)
		if any: var mi := _show(st.commit(), mat); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Crystals that glow by themselves.
func _glowing() -> void:
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for c in layout.crystals:
		var s := Shape.new(); s.st = SurfaceTool.new(); s.st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = hash(c.at)
		for k in 6: var a := k * 1.3; var way := Vector3(cos(a) * 0.45 * float(k > 0), 1, sin(a) * 0.45 * float(k > 0)).normalized(); var high: float = (1.7 if k == 0 else r.randf_range(0.6, 1.2)); var o := Vector3(cos(a), 0, sin(a)) * 0.28 * float(k > 0); var w := 0.20 if k == 0 else 0.13; s._limb(o - way * 0.3, o + way * high * 0.75, w * 0.8, w, (c.color as Color).darkened(0.68), 5); s._limb(o + way * high * 0.75, o + way * high, w, 0.0, (c.color as Color).darkened(0.30), 5)
		var n := _show(s.st.commit(), m); n.position = c.at; n.rotation.y = c.turn; n.scale = Vector3.ONE * c.size; n.visibility_range_end = 90.0; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b := Spoils.light(c.color, 3.2, 2.2, 0.35); n.add_child(b)

## Small lights that hang in the air of strange places.
func _wisps() -> void:
	if int(look.wisps) == 0: return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); for v: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: st.set_uv(v); st.add_vertex(Vector3(v.x - 0.5, v.y - 0.5, 0))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = st.commit(); mm.instance_count = look.wisps
	for i in mm.instance_count:
		var p := Vector2.ZERO; for t in 30: p = Vector2(rng.randf_range(-170, 170), rng.randf_range(-170, 170)); if land.kind != "cave" or land.outside(p.x, p.y) < -3.0: break
		var c: Color = [Color(0.45, 0.9, 1.0), Color(0.75, 0.5, 1.0), Color(0.5, 1.0, 0.7)][i % 3]; mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.5, 1.3)), Vector3(p.x, maxf(land.height(p.x, p.y), 0.0) + rng.randf_range(1.0, 3.6), p.y))); mm.set_instance_custom_data(i, Color(c.r * 0.6, c.g * 0.6, c.b * 0.6, rng.randf() * TAU))
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; var m := ShaderMaterial.new(); m.shader = load("res://bolt.gdshader"); n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)

func snowy(x: float, z: float, h: float, up: float) -> float: return smoothstep(land.snow - 2.0, land.snow + 3.5, h + land._small.get_noise_2d(x * 1.7, z * 1.7) * 8.0) * smoothstep(0.50, 0.70, up)
## Frozen ground in the snow: pale blue and shiny.
func icy(x: float, z: float, h: float, up: float) -> bool: return up > 0.80 and snowy(x, z, h, up) > 0.8 and land._small.get_noise_2d(x * 0.8 + 90.0, z * 0.8) > 0.20

func _ground() -> void:
	if land.kind == "cave": _find_light()
	var mat := ShaderMaterial.new(); mat.shader = load("res://ground.gdshader"); for t: String in ["turf", "dirt", "stone"]: mat.set_shader_parameter(t, load("res://nature/%s.webp" % t))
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
						var col := ground_color(m.x, m.z, m.y, nrm.y); var k := 0.94 + rng.randf() * 0.12; var ice := 1.0
						if icy(m.x, m.z, m.y, nrm.y): col = Color(0.56, 0.77, 0.90); ice = 0.0
						for v: Vector3 in t:
							var c2 := Color(col.r * k, col.g * k, col.b * k).lerp(Color(0.42, 0.32, 0.215) * k, layout.worn(v.x, v.z) * 0.92); st.set_normal(nrm); st.set_color(Color(c2.r, c2.g, c2.b, ice)); st.add_vertex(v)
			_show(st.commit(), mat)

func _show(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat; add_child(mi); return mi

func _water() -> void:
	var pm := PlaneMesh.new(); pm.size = Vector2(Land.HALF * 2, Land.HALF * 2); pm.subdivide_width = 200; pm.subdivide_depth = 200
	var m := ShaderMaterial.new(); m.shader = load("res://water.gdshader")
	var w := _show(pm, m); w.position.y = Land.WATER; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Groups things by area, so the engine can skip what you cannot see.
func _many(mesh: Mesh, places: Array, mat: Material, near := 0.0, far := 0.0, shadow := true, tints := [], cell := 50.0, who := []) -> void:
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
			if not who.is_empty(): who[g[i]].get_or_add("refs", []).append([mm, i])
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = mat; n.position = mid
		n.visibility_range_begin = near; n.visibility_range_end = far; n.visibility_range_begin_margin = 2.0 if near > 0.0 else 0.0; n.visibility_range_end_margin = 2.0 if far > 0.0 else 0.0
		if not shadow: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)

func _stuff() -> void:
	var mat := ShaderMaterial.new(); mat.shader = load("res://plant.gdshader"); var stone := ShaderMaterial.new(); stone.shader = load("res://rock.gdshader"); var shape := Shape.new(); var groups := {}
	for t: Dictionary in layout.things:
		var k: String = t.kind + str(t.shape)
		if not groups.has(k): groups[k] = [[], [], t.kind, t.shape, []]
		groups[k][0].append(Transform3D(Basis.from_euler(t.turn) * Basis.from_scale(t.size), t.at)); groups[k][1].append(Shape.tint(t.kind, t.tint, rng, look.tints)); groups[k][4].append(t)
	for k: String in groups:
		var g: Array = groups[k]; var kind: String = g[2]
		if Layout.KINDS.has(kind):
			var n := kind + str(g[3]); var sunk := []
			for t: Transform3D in g[0]: sunk.append(t.translated(Vector3.DOWN * 0.35 * t.basis.y.length()))
			_many(Kit.mesh(n, 0), sunk, null, 0.0, 48.0, true, g[1], 30.0, g[4]); _many(Kit.mesh(n, 1), sunk, null, 48.0, 115.0, true, g[1], 30.0, g[4]); _many(Kit.mesh(n, 2), sunk, null, 115.0, 0.0, false, g[1], 30.0, g[4])
			for i in g[4].size(): var t: Dictionary = g[4][i]; breakable.append({"kind": "tree", "at": t.at, "r": t.trunk * 1.25, "trunk": t.trunk, "high": t.size.y * {"oak": 21.0, "maple": 16.0, "birch": 14.0, "pine": 30.0, "sequoia": 64.0}[kind], "hp": Breaks.TREE * clampf(t.size.y, 0.25, 1.3) * (2.5 if kind == "sequoia" else 1.0), "mesh": n, "basis": g[0][i].basis, "sink": 0.35 * t.size.y, "tint": g[1][i], "refs": t.refs})
		elif kind == "rock":
			var two := [[], []]
			for t: Transform3D in g[0]: var r := t.basis.x.length(); two[1 if r > 2.4 else 0].append(Transform3D(Basis.from_euler(Vector3(sin(r * 50.0) * 0.18, r * 90.0, sin(r * 70.0) * 0.18)).scaled(Vector3.ONE * r * 1.05), t.origin + Vector3.DOWN * r * 0.15))
			for b in 2: if not two[b].is_empty(): var n := "rock%d" % (g[3] % 4 if b == 0 else 4 + g[3] % 2); _many(Kit.mesh(n, 0), two[b], null, 0.0, 70.0 if b == 0 else 130.0); _many(Kit.mesh(n, 1), two[b], null, 70.0 if b == 0 else 130.0, 0.0, false)
		elif kind == "bush":
			var big := []; for t: Transform3D in g[0]: big.append(Transform3D(t.basis * 1.3, t.origin))
			_many(Kit.mesh("bush%d" % g[3], 0), big, null, 0.0, 42.0, true, g[1], 28.0); _many(Kit.mesh("bush%d" % g[3], 1), big, null, 42.0, 210.0, false, g[1], 28.0)
		else:
			_many(shape.make(kind, g[3]), g[0], mat, 0.0, 140.0, true, g[1], 50.0, g[4])
			if kind == "bramble": for t: Dictionary in g[4]: breakable.append({"kind": "bramble", "at": t.at, "r": t.size.x * 1.3, "high": 1.8, "hp": 18.0, "refs": t.refs})
	var fm := ShaderMaterial.new(); fm.shader = load("res://flower.gdshader"); var sorts := [[], [], [], [], [], []]; var tints := [[], [], [], [], [], []]
	for f: Dictionary in layout.flowers: sorts[f.sort].append(Transform3D(Basis(Vector3.UP, f.turn).scaled(Vector3.ONE * f.size), f.at)); tints[f.sort].append(Shape.tint("flower", f.tint, rng))
	for i in 6: if not sorts[i].is_empty(): _many(shape.make("flower", i, 1), sorts[i], fm, 0.0, 34.0, false, tints[i], 24.0); _many(shape.make("flower", i, 0), sorts[i], fm, 34.0, 80.0, false, tints[i], 24.0)

## Streaks of foam running down the river, and the fall where it leaves the mountain.
func _river() -> void:
	if land.river.size() < 4: return
	var m := ShaderMaterial.new(); m.shader = load("res://river.gdshader"); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var line := []; var out := (land.river[0] - land.river[4]).normalized(); var p := land.river[0] + land.river[0].direction_to(land.river[3]) * 20.0
	# Up the mountain first: follow the steepest way for a while.
	var up := [land.river[0]]
	for k in 22: var at: Vector2 = up[-1]; var g := Vector2(land.height(at.x + 1, at.y) - land.height(at.x - 1, at.y), land.height(at.x, at.y + 1) - land.height(at.x, at.y - 1)).normalized(); up.append(at + (out * 0.55 + g).normalized() * 3.0)
	up.reverse(); for q: Vector2 in up: line.append([q, 2.1, 1.0])
	for i in range(1, land.river.size()): if land.river[i].distance_to(land.lake) > 30.0: line.append([land.river[i], 3.1, 0.0])
	var far := 0.0
	for i in line.size() - 1:
		var a: Vector2 = line[i][0]; var b: Vector2 = line[i + 1][0]; var next := far + a.distance_to(b); var sa: Vector2 = (b - (line[i - 1][0] if i else a)).normalized().orthogonal() * line[i][1]; var sb: Vector2 = ((line[i + 2][0] if i < line.size() - 2 else b) - a).normalized().orthogonal() * line[i + 1][1]
		var v := []
		for e: Array in [[a, sa, far, line[i][2]], [b, sb, next, line[i + 1][2]]]: for k in 5: var q: Vector2 = e[0] + e[1] * (k / 2.0 - 1.0); v.append([Vector3(q.x, maxf(land.rough(q.x, q.y) + 0.16, 0.27), q.y), Vector2(k / 4.0, e[2]), 1.0 if land.rough(q.x, q.y) > 0.9 else 0.0])
		for k in 4: for t: int in [k, k + 1, k + 6, k, k + 6, k + 5]: st.set_normal(Vector3.UP); st.set_uv(v[t][1]); st.set_uv2(Vector2(v[t][2], 0)); st.add_vertex(v[t][0])
		far = next
	_show(st.commit(), m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Reeds along the banks.
	var gm := ShaderMaterial.new(); gm.shader = load("res://grass.gdshader"); var spots := []; var tints := []
	for i in 26000:
		var q := Vector2(rng.randf_range(-190, 190), rng.randf_range(-190, 190)); var h := land.height(q.x, q.y)
		if h > -0.45 and h < 0.45 and land._small.get_noise_2d(q.x * 1.4, q.y * 1.4 + 70.0) > 0.05 and layout.worn(q.x, q.y) < 0.2: var k := rng.randf_range(0.8, 1.35); spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(k, k, k)), Vector3(q.x, h - 0.05, q.y))); tints.append(Color(0.38, 0.45, 0.22).lerp(Color(0.50, 0.48, 0.26), rng.randf()))
	if not spots.is_empty(): _many(Shape.new().make("reed", 0), spots, gm, 0.0, 95.0, false, tints, 30.0)

## Berries, roots and herbs to pick. Each is its own piece, so it can disappear.
func _forage() -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://plant.gdshader"); var shape := Shape.new(); var made := {}
	for k: String in ["red", "blue", "carrot", "beet", "herb"]: made[k] = shape.make(k, 0); _models.append([made[k], m])
	var bush := []; var tints := []
	for f: Dictionary in layout.forage:
		var n := MeshInstance3D.new(); n.mesh = made[f.kind]; n.material_override = m; n.position = f.at; n.rotation.y = f.turn; n.scale = Vector3.ONE * f.size; n.visibility_range_end = 75.0; add_child(n); f.node = n
		if f.kind in ["red", "blue"]: bush.append(Transform3D(Basis(Vector3.UP, f.turn).scaled(Vector3.ONE * f.size), f.at)); tints.append(Color(0.25, 0.38, 0.18))
	if not bush.is_empty(): _many(shape.make("bush", 1, 1), bush, m, 0.0, 130.0, true, tints, 40.0)

## Ferns, leafy plants, clover and mushrooms in the shade of the woods.
func _floor() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 23; var spots := [[], [], [], [], [], [], [], []]
	for g in layout.groves:
		for k in int(g.z * 4.5):
			var mid := Vector2(g.x, g.y) + Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * g.z * 1.1; var what: int = [0, 1, 2, 3, 4, 5, 6, 7][r.randi() % 8]
			for n in r.randi_range(2, 6):
				var p := mid + Vector2(r.randfn(), r.randfn()) * 1.6; var h := land.height(p.x, p.y); var free := h > 1.6 and h < land.snow - 1.0 and land.normal(p.x, p.y).y > 0.78
				for s: Vector3 in land.solids_near(p.x, p.y): if Vector2(s.x, s.y).distance_to(p) < s.z + 0.2: free = false
				if free: spots[what].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.7, 1.35)), Vector3(p.x, h - 0.03, p.y)))
	for i in 8: if not spots[i].is_empty(): _many(Kit.mesh("floor%d" % i), spots[i], null, 0.0, 62.0, i < 3, [], 24.0)

## Meadows of five sorts of grass in five colors. Patches favor one sort, so you see tall, short, pale and deep places.
func _grass() -> void:
	var mat := ShaderMaterial.new(); mat.shader = load("res://grass.gdshader"); var shape := Shape.new(); var places := [[], [], [], [], []]; var tints := [[], [], [], [], []]
	var COLORS: Array = look.grass
	if look.lush < -1.0: return
	for i in 460000:
		var x := rng.randf_range(-195, 195); var z := rng.randf_range(-195, 195)
		# Deep meadows in some places, a few blades in others.
		var lush := land._small.get_noise_2d(x * 0.45 + 40, z * 0.45) + land._big.get_noise_2d(z * 2.0, x * 2.0) * 0.5 + float(look.lush)
		if rng.randf() > 0.022 + 0.95 * smoothstep(0.08, 0.30, lush): continue
		var h := land.height(x, z)
		if h < 1.5 or h > land.snow - 1.5 + rng.randf() * 3.0 or layout.worn(x, z) > 0.25 + rng.randf() * 0.3 or land.normal(x, z).y < 0.8: continue
		var patch := land._small.get_noise_2d(x * 0.30 - 300.0, z * 0.30) * 2.6 + 2.5; var sort := clampi(int(patch), 0, 4) if rng.randf() < 0.62 else rng.randi() % 5; var hue := clampf(land._big.get_noise_2d(x * 3.0 + 200.0, z * 3.0) * 4.0 + 2.0 + rng.randfn() * 0.35, 0.0, 3.99)
		var k := rng.randf_range(0.65, 1.15) + 0.45 * smoothstep(0.1, 0.4, lush); if sort == 2: k *= 0.72
		if sort == 2 and rng.randf() < 0.45: sort = 0
		var c: Color = COLORS[int(hue)].lerp(COLORS[int(hue) + 1], hue - int(hue)) * rng.randf_range(0.90, 1.12)
		places[sort].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(k, k * rng.randf_range(0.8, 1.25), k)), Vector3(x, h - 0.04, z))); tints[sort].append(Color(c.r, c.g, c.b))
	for i in 5: if not places[i].is_empty(): _many(shape.make("grass", i, 1), places[i], mat, 0.0, 30.0, false, tints[i], 24.0); _many(shape.make("grass", i, 0), places[i], mat, 30.0, 78.0, false, tints[i], 24.0)
