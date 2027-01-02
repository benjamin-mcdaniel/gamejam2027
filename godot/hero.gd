class_name Hero
extends Node3D
## A stand-in traveler: a free animated body dressed with a few simple shapes. The real look is still to be picked.

var player: AnimationPlayer
var body: Node3D
var heading := 0.0      ## Where the body looks. It stays put when you stop, until you turn the view.
var pose := HeroPose.new()
var halo := MeshInstance3D.new()
var motes: Array[MeshInstance3D] = []
var _view := 0.0
var _lean := Vector2.ZERO
var _halo: ShaderMaterial
var _now := ""
var _cape: ShaderMaterial

func _ready() -> void:
	body = load("res://model/AnimationLibrary_Godot_Standard.gltf").instantiate(); add_child(body); body.rotation.y = PI
	player = body.find_children("*", "AnimationPlayer", true, false)[0]
	for n in player.get_animation_list():
		if not (n.contains("Start") or n.contains("Land") or n.contains("Death")): player.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var skin: MeshInstance3D = body.find_children("*", "MeshInstance3D", true, false)[0]
	skin.set_surface_override_material(0, _mat(Color(0.20, 0.16, 0.14))); skin.set_surface_override_material(1, _mat(Color(0.13, 0.10, 0.09)))
	var bones: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	var red := _mat(Color(0.42, 0.11, 0.10)); var dark := _mat(Color(0.33, 0.08, 0.08)); var gold := _mat(Color(0.80, 0.58, 0.24), 0.4)
	# Places are measured on the body standing straight, then tied to a bone.
	_put(bones, "spine.003", _lathe([[0.20, 1.04], [0.215, 1.2], [0.235, 1.36], [0.17, 1.47], [0.09, 1.52]], 12, 0.78), red)
	_put(bones, "hips", _lathe([[0.315, 0.56], [0.265, 0.80], [0.205, 1.06]], 12, 0.82), red)
	_put(bones, "hips", _lathe([[0.222, 1.0], [0.222, 1.07]], 12, 0.82), gold)
	for s: float in [-1.0, 1.0]:
		var l := ".L" if s > 0 else ".R"
		_put(bones, "upper_arm" + l, _pad(Vector3(s * 0.235, 1.455, -0.06)), gold)
		_put(bones, "forearm" + l, _cuff(s), dark)
	_cape = ShaderMaterial.new(); _cape.shader = load("res://cape.gdshader")
	_put(bones, "spine.003", _cape_mesh(), _cape)
	_hood(bones, dark); bones.add_child(pose)
	var plane := PlaneMesh.new(); plane.size = Vector2(1.9, 1.9); halo.mesh = plane; _halo = ShaderMaterial.new(); _halo.shader = load("res://halo.gdshader"); halo.material_override = _halo; halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(halo)
	var spark := StandardMaterial3D.new(); spark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; spark.albedo_color = Color(1.0, 0.90, 0.6)
	for i in 9: var m := MeshInstance3D.new(); var p := PrismMesh.new(); p.size = Vector3(0.03, 0.06, 0.03); m.mesh = p; m.material_override = spark; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); motes.append(m)

## The hood follows the body more than the head, so it does not wobble. Inside is shadow and two eyes.
func _hood(bones: Skeleton3D, cloth: Material) -> void:
	var root := Node3D.new(); bones.add_child(root); pose.hood = root
	var add := func(mesh: Mesh, mat: Material, at := Vector3.ZERO) -> void: var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat; mi.position = at; root.add_child(mi)
	add.call(_lathe([[0.235, -0.17], [0.205, -0.06], [0.195, 0.08], [0.185, 0.20], [0.145, 0.31], [0.07, 0.39], [0.0, 0.42]], 12, 1.12, Vector3(0, 0, -0.01), true), cloth)
	var face := SphereMesh.new(); face.radius = 0.155; face.height = 0.36; face.radial_segments = 10; face.rings = 6; var black := StandardMaterial3D.new(); black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; black.albedo_color = Color(0.025, 0.02, 0.03); add.call(face, black, Vector3(0, 0.10, 0.02))
	var eye := SphereMesh.new(); eye.radius = 0.016; eye.height = 0.02; eye.radial_segments = 6; eye.rings = 3; var glow := StandardMaterial3D.new(); glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; glow.albedo_color = Color(0.65, 0.95, 1.0)
	for x: float in [-0.05, 0.05]: add.call(eye, glow, Vector3(x, 0.12, 0.168))

func hold(main: String, off: String) -> void:
	pose.main = main; pose.off = off
	for k: String in ["main", "off"]:
		if pose.held.has(k): pose.held[k].queue_free(); pose.held.erase(k)
		var item := main if k == "main" else off
		if item != "": var n := Gear.make(item); pose.get_parent().add_child(n); pose.held[k] = n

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
			if open_face and r in [1, 2, 3] and sin((a + b) / 2) > 0.66: continue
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
var _aiming := 0.0
func cast() -> void: pose.cast = 1.0; _aiming = 0.5

func show_as(w: Walker, fwd: float, side: float, dt: float, channel := false, fallen := false) -> void:
	pose.cast = maxf(0.0, pose.cast - dt * 4.5); pose.channel = move_toward(pose.channel, 1.0 if channel else 0.0, dt * 5.0); pose.fallen = fallen; _aiming = 0.3 if channel else maxf(0.0, _aiming - dt)
	position = w.pos; var t := Time.get_ticks_msec() * 0.001
	var moving := fwd != 0.0 or side != 0.0; var floating := w.mounted or w.gliding; var ease_ := 1.0 - exp(-(3.2 if floating else 11.0) * dt)
	if fallen: pass
	elif _aiming > 0.0: heading = lerp_angle(heading, w.facing, 1.0 - exp(-16.0 * dt)); _view = w.facing   # Casting turns you to your target.
	elif moving:
		# The body turns toward a diagonal or a strafe while you keep looking ahead.
		heading = lerp_angle(heading, w.facing + clampf(atan2(-side, absf(fwd)) * (1.0 if fwd >= 0.0 else -1.0), -1.45, 1.45), ease_); _view = w.facing
	elif absf(angle_difference(_view, w.facing)) > 0.12:
		# Standing still: you only face forward again once you turn the view.
		heading = lerp_angle(heading, w.facing, ease_)
		if absf(angle_difference(heading, w.facing)) < 0.02: _view = w.facing
	# Levitating you stay upright and lean a little toward where you drift, like something hanging in water.
	var drift := w.vel.rotated(heading) / (Walker.RUN * 2.0); _lean = _lean.lerp(drift if floating else Vector2.ZERO, 1.0 - exp(-2.6 * dt))
	pose.lift = move_toward(pose.lift, 1.0 if floating else 0.0, dt * 3.5); pose.speed = lerpf(pose.speed, 1.0 if moving else 0.0, 1.0 - exp(-(2.6 if floating else 7.0) * dt)); pose.stow = 1.0 if w.swimming else 0.0
	body.rotation = Vector3(pose.lift * (-_lean.y * 0.17 + sin(t * 1.3) * 0.025), PI + heading, pose.lift * (_lean.x * 0.17 + sin(t * 0.9) * 0.025))
	body.position.y = pose.lift * sin(t * 2.1) * 0.10
	_halo.set_shader_parameter("strength", pose.lift); halo.visible = pose.lift > 0.01; halo.position.y = body.position.y * 0.6 - 0.16; halo.scale = Vector3.ONE * (0.5 + 0.5 * pose.lift)
	for i in motes.size():
		var k := fmod(t * (0.35 + i * 0.03) + i * 0.37, 1.0); var a := i * 2.4 + t * 0.8; motes[i].visible = pose.lift > 0.5; motes[i].position = Vector3(cos(a) * (0.75 - k * 0.25), -0.15 + k * 1.3, sin(a) * (0.75 - k * 0.25)); motes[i].scale = Vector3.ONE * maxf(0.01, sin(k * PI))
	if fallen: play("Death01")
	elif floating: play("Idle", 0.7)
	elif w.swimming: play("Swim_Fwd" if moving else "Swim_Idle", 1.1)
	elif not w.grounded: play("Jump")
	elif moving: play("Walk" if fwd < 0.0 else "Sprint", -2.3 if fwd < 0.0 else 1.12 * (0.5 + 0.5 * w.land.pace(w.pos.x, w.pos.z)))
	else: play("Idle")
	_cape.set_shader_parameter("wind", lerpf(_cape.get_shader_parameter("wind") if _cape.get_shader_parameter("wind") != null else 0.0, 1.0 if moving else 0.35 * pose.lift + 0.12, 1.0 - exp(-6.0 * dt)))
