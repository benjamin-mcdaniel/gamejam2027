class_name Gear
extends RefCounted
## The models for what you hold. Free stand-ins until the look is picked.

static var _files := {}
static func _file(n: String) -> PackedScene:
	if not _files.has(n): _files[n] = load("res://gear/%s.gltf" % n)
	return _files[n]

static func make(item: String) -> Node3D:
	var root := Node3D.new()
	if item in ["ember", "frost"]:
		var hot := item == "ember"; var a := Color(1.0, 0.42, 0.10) if hot else Color(0.35, 0.80, 1.0); var b := Color(1.0, 0.85, 0.45) if hot else Color(0.88, 0.97, 1.0)
		for i in 7:
			var mi := MeshInstance3D.new(); var p := PrismMesh.new(); var k := 0.15 if i == 0 else 0.055; p.size = Vector3(k, k * 1.6, k); mi.mesh = p; mi.name = "core" if i == 0 else "bit%d" % i
			var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = b if i == 0 else a; m.emission_enabled = true; m.emission = a; m.emission_energy_multiplier = 1.6; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = Vector3.ZERO if i == 0 else Vector3(cos(i * 1.047), 0, sin(i * 1.047)) * 0.15; root.add_child(mi)
		return root
	if item in ["ring", "charm"]:
		var gold := StandardMaterial3D.new(); gold.albedo_color = Color(0.86, 0.64, 0.28); gold.metallic = 0.4; gold.roughness = 0.35; var loop := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 0.085 if item == "ring" else 0.115; t.outer_radius = 0.115 if item == "ring" else 0.13; t.rings = 18; t.ring_segments = 6; loop.mesh = t; loop.material_override = gold; loop.rotation.x = PI / 2; root.add_child(loop)
		var gem := MeshInstance3D.new(); var p := SphereMesh.new(); p.radius = 0.042 if item == "ring" else 0.065; p.height = p.radius * 2.4; p.radial_segments = 6; p.rings = 2; gem.mesh = p; gem.position.y = 0.115 if item == "ring" else -0.15; var g := StandardMaterial3D.new(); g.albedo_color = Color(0.75, 0.16, 0.22) if item == "ring" else Color(0.20, 0.72, 0.68); g.emission_enabled = true; g.emission = g.albedo_color; g.emission_energy_multiplier = 0.5; gem.material_override = g; root.add_child(gem); return root
	var file: Array = {"staff": ["staff", Vector3(0.62, 0.86, 0.62)], "sword": ["sword_1handed", Vector3(0.44, 0.60, 0.55)], "shield": ["shield_round_color", Vector3(0.74, 0.74, 0.6)]}[item]
	var n: Node3D = _file(file[0]).instantiate(); n.scale = file[1]; root.add_child(n); return root

static func spin(n: Node3D, t: float) -> void:
	for i in n.get_child_count():
		var c: Node3D = n.get_child(i)
		if not str(c.name).begins_with("bit") and c.name != "core": return
		if i == 0: c.rotation.y = t * 2.0; c.position.y = sin(t * 3.0) * 0.02
		else: var a := i * 1.047 + t * 2.6; c.position = Vector3(cos(a) * 0.15, sin(t * 4.0 + i) * 0.07, sin(a) * 0.15); c.rotation = Vector3(t + i, t * 2.0, 0)
