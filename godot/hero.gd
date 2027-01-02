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
	var bones: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]; _behead(skin, bones)
	skin.set_surface_override_material(0, _mat(Color(0.20, 0.16, 0.14))); skin.set_surface_override_material(1, _mat(Color(0.13, 0.10, 0.09)))
	var red := _mat(Color(0.42, 0.11, 0.10)); var dark := _mat(Color(0.33, 0.08, 0.08)); var gold := _mat(Color(0.80, 0.58, 0.24), 0.4)
	# Places are measured on the body standing straight, then tied to a bone.
	_put(bones, "spine.003", _lathe([[0.20, 1.04], [0.215, 1.2], [0.235, 1.36], [0.17, 1.47], [0.09, 1.52]], 12, 0.78), red)
	_put(bones, "hips", _lathe([[0.345, 0.50], [0.285, 0.78], [0.212, 1.06]], 16, 0.84, Vector3.ZERO, 0.72), red)
	_put(bones, "hips", _lathe([[0.222, 1.0], [0.222, 1.07]], 12, 0.82), gold)
	for s: float in [-1.0, 1.0]:
		var l := ".L" if s > 0 else ".R"
		_put(bones, "upper_arm" + l, _pad(Vector3(s * 0.235, 1.455, -0.06)), gold)
		_put(bones, "forearm" + l, _cuff(s), dark)
	_cape = ShaderMaterial.new(); _cape.shader = load("res://cape.gdshader")
	_put(bones, "spine.003", _cape_mesh(), _cape)
	# The hood lies folded on the shoulders.
	_put(bones, "spine.003", _lathe([[0.245, 1.37], [0.262, 1.43], [0.235, 1.50], [0.175, 1.545], [0.135, 1.53], [0.12, 1.47]], 14, 0.80, Vector3(0, 0, -0.035)), dark); _put(bones, "spine.003", _lathe([[0.0, 1.22], [0.085, 1.27], [0.15, 1.36], [0.165, 1.46], [0.13, 1.54], [0.05, 1.55]], 9, 0.55, Vector3(0, 0, -0.175)), dark)
	_head_on(bones, 1.5687); bones.add_child(pose)
	var plane := PlaneMesh.new(); plane.size = Vector2(1.9, 1.9); halo.mesh = plane; _halo = ShaderMaterial.new(); _halo.shader = load("res://halo.gdshader"); halo.material_override = _halo; halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(halo)
	var spark := StandardMaterial3D.new(); spark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; spark.albedo_color = Color(1.0, 0.90, 0.6)
	for i in 9: var m := MeshInstance3D.new(); var p := PrismMesh.new(); p.size = Vector3(0.03, 0.06, 0.03); m.mesh = p; m.material_override = spark; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); motes.append(m)

## An old man's face (MakeHuman, CC0) with hair, beard and circlet. It follows the body more than the head, so it does not wobble.
func _head_on(bones: Skeleton3D, neck: float) -> void:
	var root := Node3D.new(); bones.add_child(root); pose.hood = root; var mi := MeshInstance3D.new(); mi.mesh = load("res://mage/head.res"); mi.position = -Vector3(0, neck, 0.005); root.add_child(mi)
	for s in mi.mesh.get_surface_count():
		var m := StandardMaterial3D.new(); var n: String = mi.mesh.surface_get_name(s); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 0.35 if n in ["gold", "eye"] else 0.9; m.metallic_specular = 0.5 if n in ["gold", "eye"] else 0.2
		if n == "hair": m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if n == "gem": m.emission_enabled = true; m.emission = Color(0.15, 0.9, 0.85); m.emission_energy_multiplier = 1.1
		mi.set_surface_override_material(s, m)

## The free body has a faceless head. Everything that follows its head bone goes.
func _behead(skin: MeshInstance3D, bones: Skeleton3D) -> void:
	var out := ArrayMesh.new(); var gone := -1
	for b in skin.skin.get_bind_count():
		var n: String = skin.skin.get_bind_name(b); var k := skin.skin.get_bind_bone(b); if n == "" and k >= 0: n = bones.get_bone_name(k)
		if n.to_lower().replace("_", "-") == "def-head": gone = b
	for s in skin.mesh.get_surface_count():
		var a: Array = skin.mesh.surface_get_arrays(s); var ids: PackedInt32Array = a[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var keep := PackedInt32Array(); var per := ids.size() / (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for t in range(0, ix.size(), 3):
			var sum := 0.0
			for o in 3: for q in per: if ids[ix[t + o] * per + q] == gone: sum += w[ix[t + o] * per + q]
			if sum < 1.5: keep.append_array([ix[t], ix[t + 1], ix[t + 2]])
		if keep.is_empty(): continue
		a[Mesh.ARRAY_INDEX] = keep; out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); out.surface_set_material(out.get_surface_count() - 1, skin.mesh.surface_get_material(s))
	skin.mesh = out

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

func _lathe(rows: Array, sides: int, squash: float, off := Vector3.ZERO, open_front := 2.0) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1)
	for r in rows.size() - 1:
		for i in sides:
			var a := TAU * i / sides; var b := TAU * (i + 1) / sides
			if sin((a + b) / 2.0) > open_front: continue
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
static var turn_to_side := false   ## Strafing: false is a sidestep, true turns the whole body, as in the video.
var fight := false
var block := false
var _cloth := Vector3(0.1, 0, 0)
var _dip := 0.0          ## Knees after a landing: a soft spring.
var _dip_speed := 0.0

## Touching down this hard, in yards a second.
func land(hard: float) -> void: if hard > 1.5: _dip_speed = minf(hard, 15.0) * 1.2
func sink() -> float: return pose.dip
func swing() -> void: pose.swing = 0.01; _aiming = 0.6
func cast() -> void: pose.cast = 1.0; _aiming = 0.5

func show_as(w: Walker, fwd: float, side: float, dt: float, channel := false, fallen := false, view := Vector2.ZERO) -> void:
	pose.cast = maxf(0.0, pose.cast - dt * 4.5); pose.block = move_toward(pose.block, 1.0 if block else 0.0, dt * 9.0); pose.channel = move_toward(pose.channel, 1.0 if channel else 0.0, dt * 5.0); pose.fallen = fallen; _aiming = 0.3 if channel or block else maxf(0.0, _aiming - dt)
	position = w.pos; var t := Time.get_ticks_msec() * 0.001
	_dip_speed += (-190.0 * _dip - 19.0 * _dip_speed) * minf(dt, 0.03); _dip = clampf(_dip + _dip_speed * minf(dt, 0.03), 0.0, 0.40); pose.dip = _dip + pose.braced * 0.085 * (1.0 - pose.speed)
	if pose.swing > 0.0: pose.swing += dt / 0.42; if pose.swing >= 1.0: pose.swing = 0.0
	# The head turns half way to where you look, as far as a neck goes. The eyes do the rest.
	var to := Vector2(clampf(angle_difference(heading, w.facing + view.x) * 0.55, -0.9, 0.9), clampf(view.y * 0.45, -0.3, 0.45)); pose.look = pose.look.lerp(to, 1.0 - exp(-9.0 * dt))
	pose.wide = lerpf(pose.wide, clampf((6.5 - w.rise) / 6.0, 0.0, 1.0) if pose.air > 0.0 or _dip > 0.06 else 0.0, 1.0 - exp(-14.0 * dt)); pose.braced = move_toward(pose.braced, 1.0 if fight else 0.0, dt * 3.0)
	var aside := side != 0.0 and fwd == 0.0 and not w.swimming and not turn_to_side; pose.side = lerpf(pose.side, signf(side) if aside and w.grounded and not w.mounted else 0.0, 1.0 - exp(-12.0 * dt)); pose.air = move_toward(pose.air, 0.0 if w.mounted or w.swimming or w.grounded and _dip < 0.10 else 1.0, dt * (7.0 if not w.grounded else 5.0))
	var moving := fwd != 0.0 or side != 0.0; var floating := w.mounted or w.gliding; var ease_ := 1.0 - exp(-(3.2 if floating else 11.0) * dt)
	if fallen: pass
	elif _aiming > 0.0: heading = lerp_angle(heading, w.facing, 1.0 - exp(-16.0 * dt)); _view = w.facing   # Casting turns you to your target.
	elif moving:
		# The body turns toward a diagonal or a strafe while you keep looking ahead.
		heading = lerp_angle(heading, w.facing - side * 0.16 if aside else w.facing + clampf(atan2(-side, absf(fwd)) * (1.0 if fwd >= 0.0 else -1.0), -1.45, 1.45), ease_); _view = w.facing
	elif absf(angle_difference(_view, w.facing)) > 0.12:
		# Standing still: you only face forward again once you turn the view.
		heading = lerp_angle(heading, w.facing, ease_)
		if absf(angle_difference(heading, w.facing)) < 0.02: _view = w.facing
	# Levitating you stay upright and lean a little toward where you drift, like something hanging in water.
	var drift := w.vel.rotated(heading) / (Walker.RUN * 2.0); _lean = _lean.lerp(drift if floating else Vector2.ZERO, 1.0 - exp(-2.6 * dt))
	pose.lift = move_toward(pose.lift, 1.0 if floating else 0.0, dt * 3.5); pose.speed = lerpf(pose.speed, 1.0 if moving else 0.0, 1.0 - exp(-(2.6 if floating else 7.0) * dt)); pose.stow = 1.0 if w.swimming else 0.0
	body.rotation = Vector3(pose.lift * (-_lean.y * 0.17 + sin(t * 1.3) * 0.025), PI + heading, pose.lift * (_lean.x * 0.17 + sin(t * 0.9) * 0.025))
	body.position.y = pose.lift * sin(t * 2.1) * 0.10 - (pose.dip if not fallen else 0.0)
	_halo.set_shader_parameter("strength", pose.lift); halo.visible = pose.lift > 0.01; halo.position.y = body.position.y * 0.6 - 0.16; halo.scale = Vector3.ONE * (0.5 + 0.5 * pose.lift)
	for i in motes.size():
		var k := fmod(t * (0.35 + i * 0.03) + i * 0.37, 1.0); var a := i * 2.4 + t * 0.8; motes[i].visible = pose.lift > 0.5; motes[i].position = Vector3(cos(a) * (0.75 - k * 0.25), -0.15 + k * 1.3, sin(a) * (0.75 - k * 0.25)); motes[i].scale = Vector3.ONE * maxf(0.01, sin(k * PI))
	if fallen: play("Death01")
	elif floating: play("Idle", 0.7)
	elif w.swimming: play("Swim_Fwd" if moving else "Swim_Idle", 1.1)
	elif not w.grounded: play("Jump")
	elif aside: play("Jog_Fwd", 1.35)
	elif moving: play("Walk" if fwd < 0.0 else "Sprint", -2.3 if fwd < 0.0 else 1.12 * (0.5 + 0.5 * w.land.pace(w.pos.x, w.pos.z)))
	else: play("Idle")
	# The cape: to the calves, out behind you when you run, swinging with every step, blown up when you fall.
	var step_ := player.current_animation_position / maxf(0.1, player.current_animation_length) * TAU; var run := pose.speed * (0.0 if fallen else 1.0); var falling := clampf(-w.rise / 8.0, 0.0, 1.0) * pose.air
	var to_ := Vector3(0.10 + run * (0.52 + 0.20 * sin(step_ * 2.0)) + pose.dip * 0.5, run * 0.34 * sin(step_ + 0.6) * (1.0 - pose.lift), falling * 0.85 + (0.3 if _dip_speed > 1.0 else 0.0))
	_cloth = _cloth.lerp(to_, 1.0 - exp(-9.0 * dt)); _cape.set_shader_parameter("lean", pose.lean); _cape.set_shader_parameter("trail", _cloth.x); _cape.set_shader_parameter("sway", _cloth.y); _cape.set_shader_parameter("lift", _cloth.z)
