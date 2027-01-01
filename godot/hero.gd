class_name Hero
extends Node3D
## A stand-in traveler: a free animated body dressed with a few simple shapes. The real look is still to be picked.

var player: AnimationPlayer
var body: Node3D
var sway := 0.0
var _now := ""
var _cape: ShaderMaterial

func _ready() -> void:
	body = load("res://model/AnimationLibrary_Godot_Standard.gltf").instantiate(); add_child(body); body.rotation.y = PI
	player = body.find_children("*", "AnimationPlayer", true, false)[0]
	for n in player.get_animation_list():
		if not (n.contains("Start") or n.contains("Land")): player.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var skin: MeshInstance3D = body.find_children("*", "MeshInstance3D", true, false)[0]
	skin.set_surface_override_material(0, _mat(Color(0.20, 0.16, 0.14))); skin.set_surface_override_material(1, _mat(Color(0.13, 0.10, 0.09)))
	var bones: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	var red := _mat(Color(0.42, 0.11, 0.10)); var dark := _mat(Color(0.33, 0.08, 0.08)); var gold := _mat(Color(0.80, 0.58, 0.24), 0.4); var wood := _mat(Color(0.34, 0.23, 0.14))
	# Places are measured on the body standing straight, then tied to a bone.
	_put(bones, "spine.003", _lathe([[0.20, 1.04], [0.215, 1.2], [0.235, 1.36], [0.17, 1.47], [0.09, 1.52]], 12, 0.78), red)
	_put(bones, "hips", _lathe([[0.315, 0.56], [0.265, 0.80], [0.205, 1.06]], 12, 0.82), red)
	_put(bones, "hips", _lathe([[0.222, 1.0], [0.222, 1.07]], 12, 0.82), gold)
	_put(bones, "head", _lathe([[0.16, 1.44], [0.19, 1.60], [0.19, 1.76], [0.15, 1.91], [0.03, 2.01]], 10, 1.1, Vector3(0, 0, -0.03), true), dark)
	for s: float in [-1.0, 1.0]:
		var l := ".L" if s > 0 else ".R"
		_put(bones, "upper_arm" + l, _pad(Vector3(s * 0.235, 1.455, -0.06)), gold)
		_put(bones, "forearm" + l, _cuff(s), dark)
	_cape = ShaderMaterial.new(); _cape.shader = load("res://cape.gdshader")
	_put(bones, "spine.003", _cape_mesh(), _cape)
	var staff := CylinderMesh.new(); staff.top_radius = 0.018; staff.bottom_radius = 0.024; staff.height = 1.75; staff.radial_segments = 6
	var hold := _bone(bones, "hand.R"); var stick := MeshInstance3D.new(); stick.mesh = staff; stick.material_override = wood; stick.position = Vector3(0.02, 0.09, 0.03); stick.rotation = Vector3(0, 0, PI / 2); hold.add_child(stick)
	var gem := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(0.11, 0.17, 0.11); gem.mesh = pm; gem.position.y = 0.95; stick.add_child(gem)
	var shine := StandardMaterial3D.new(); shine.albedo_color = Color(0.4, 1, 0.9); shine.emission_enabled = true; shine.emission = Color(0.35, 1, 0.88); shine.emission_energy_multiplier = 2.5; gem.material_override = shine

func _mat(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m

func _bone(sk: Skeleton3D, n: String) -> BoneAttachment3D:
	var at := BoneAttachment3D.new(); sk.add_child(at)
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).replace("_", ".").to_lower() == ("DEF-" + n).replace("_", ".").to_lower(): at.bone_idx = i; at.bone_name = sk.get_bone_name(i)
	if at.bone_idx < 0: push_error("no bone " + n)
	return at

func _put(sk: Skeleton3D, n: String, mesh: Mesh, mat: Material) -> void:
	var at := _bone(sk, n); var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat
	mi.transform = sk.get_bone_global_rest(at.bone_idx).affine_inverse(); at.add_child(mi)

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for v: Vector3 in [a, b, c]: st.add_vertex(v)

func _lathe(rows: Array, sides: int, squash: float, off := Vector3.ZERO, open_face := false) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1)
	for r in rows.size() - 1:
		for i in sides:
			var a := TAU * i / sides; var b := TAU * (i + 1) / sides
			# The front of the hood stays open.
			if open_face and r in [1] and sin((a + b) / 2) > 0.62: continue
			var p := func(q: float, row: Array) -> Vector3: return Vector3(cos(q) * row[0], row[1], sin(q) * row[0] * squash) + off
			var v := [p.call(a, rows[r]), p.call(b, rows[r]), p.call(a, rows[r + 1]), p.call(b, rows[r + 1])]
			_tri(st, v[0], v[1], v[2]); _tri(st, v[1], v[3], v[2])
	st.generate_normals(); return st.commit()

func _pad(at: Vector3) -> ArrayMesh:
	return _lathe([[0.125, -0.06], [0.11, 0.03], [0.05, 0.085], [0.0, 0.095]], 8, 1.0, at)

func _cuff(s: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1)
	for i in 8:
		var a := TAU * i / 8; var b := TAU * (i + 1) / 8
		var p := func(q: float, x: float, r: float) -> Vector3: return Vector3(s * x, 1.441 + cos(q) * r, -0.067 + sin(q) * r)
		_tri(st, p.call(a, 0.50, 0.058), p.call(b, 0.50, 0.058), p.call(a, 0.70, 0.085)); _tri(st, p.call(b, 0.50, 0.058), p.call(b, 0.70, 0.085), p.call(a, 0.70, 0.085))
	st.generate_normals(); return st.commit()

func _cape_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rows := 9; var cols := 8
	var p := func(i: int, j: int) -> Vector3:
		var t := float(j) / rows; var u := float(i) / cols * 2 - 1; var wide := lerpf(0.19, 0.36, t)
		return Vector3(u * wide, lerpf(1.47, 0.36, t), -0.15 - t * 0.14 + u * u * 0.10 + sin(u * 9.0) * 0.018 * t)
	for i in cols:
		for j in rows:
			for v: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				st.set_uv(Vector2(float(v.x) / cols, float(v.y) / rows)); st.add_vertex(p.call(v.x, v.y))
	st.generate_normals(); return st.commit()

func play(n: String, speed := 1.0) -> void:
	for a: String in [n, n + "_Loop"]:
		if player.has_animation(a):
			if _now != a: player.play(a, 0.16); _now = a
			player.speed_scale = speed; return
	push_warning("no animation " + n)

## fwd and side are the keys being held.
func show_as(w: Walker, fwd: float, side: float, dt: float) -> void:
	position = w.pos; rotation.y = w.facing
	var moving := fwd != 0.0 or side != 0.0
	# Like WoW, the body turns toward a diagonal or a strafe while you keep facing forward.
	var want := 0.0
	if moving: want = atan2(-side, absf(fwd)) * (1.0 if fwd >= 0.0 else -1.0)
	sway = lerp_angle(sway, clampf(want, -1.45, 1.45), 1.0 - exp(-14.0 * dt)); body.rotation.y = PI + sway
	body.rotation.x = 0.0
	if w.mounted:
		play("Idle", 0.7); body.rotation.x = lerpf(body.rotation.x, 0.32 if moving else 0.0, 1.0); body.position.y = sin(Time.get_ticks_msec() * 0.002) * 0.07
	elif w.swimming: play("Swim_Fwd" if moving else "Swim_Idle", 1.1); body.position.y = 0.0
	elif not w.grounded: play("Jump"); body.position.y = 0.0
	elif moving: play("Walk" if fwd < 0.0 else "Jog_Fwd", -1.7 if fwd < 0.0 else 1.25); body.position.y = 0.0
	else: play("Idle"); body.position.y = 0.0
	_cape.set_shader_parameter("wind", lerpf(_cape.get_shader_parameter("wind") if _cape.get_shader_parameter("wind") != null else 0.0, 1.0 if moving else 0.12, 1.0 - exp(-6.0 * dt)))
