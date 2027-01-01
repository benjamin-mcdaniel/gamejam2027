extends Node3D
## Engine test: hills, a lake to swim in and World of Warcraft style movement.

static var valley := 7          ## The seed. The same number always makes the same valley.
const FAVORITES := [7, 12, 23, 31, 48, 77]
var land := Land.new(valley)
var aim := Vector3.ZERO
var dot := Label.new()
var cover := ColorRect.new()
var walker: Walker
var hero := Hero.new()
var crowd := Crowd.new()
var nova := Nova.new()
var camera := Camera3D.new()
var yaw := 0.0
var pitch := 0.24
var distance := 7.0
var mouse_speed := 1.0
var lock_camera := true
var auto_run := false
var mount_pressed := false
var info := Label.new()
var panel := PanelContainer.new()
var bag := Bag.new()
var bag_view := BagView.new()
var prompt := Label.new()
var camp: Camp

func _ready() -> void:
	var scenery := Scenery.new(); add_child(scenery); scenery.build(land); camp = scenery.camp
	walker = Walker.new(land); walker.facing = -0.5
	add_child(crowd); crowd.setup(land); add_child(nova)
	add_child(hero); camera.fov = 62; camera.far = 900; add_child(camera); camera.make_current()
	_interface()
	bag.changed.connect(func() -> void: hero.hold(bag.main, bag.off)); bag.add("staff"); bag.use(0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _warm_up()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="): _shots(a.substr(6))

## Shows everything once behind a cover, so the first fight does not freeze while the graphics card learns it.
func _warm_up() -> void:
	set_process(false); advance(0, 0, 0, false, 0.016); var ahead := walker.pos + Vector3(-sin(walker.facing), 0, -cos(walker.facing)) * 9.0
	for i in 4: crowd.put(ahead + Vector3(i, 0, 0)); crowd.doing[i] = i
	hero.pose.lift = 1.0
	for i in 10: nova.show_all(ahead); hero._halo.set_shader_parameter("strength", 1.0); hero.halo.show(); hero.hold(["staff", "sword", "ember"][i % 3], ["", "shield", "frost"][i % 3]); crowd.multimesh.visible_instance_count = 4; crowd.step(walker.pos, 0.001); await get_tree().process_frame
	crowd.clear(); nova.rest(); hero.pose.lift = 0.0; hero.hold(bag.main, bag.off); cover.hide(); set_process(true)

func _interface() -> void:
	var ui := CanvasLayer.new(); add_child(ui)
	info.position = Vector2(20, 14); ui.add_child(info)
	dot.text = "·"; dot.add_theme_font_size_override("font_size", 44); dot.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7)); dot.add_theme_constant_override("outline_size", 6); dot.modulate.a = 0.75; dot.set_anchors_preset(Control.PRESET_CENTER_TOP); dot.anchor_top = 0.40; dot.anchor_bottom = 0.40; dot.grow_horizontal = Control.GROW_DIRECTION_BOTH; dot.grow_vertical = Control.GROW_DIRECTION_BOTH; ui.add_child(dot)
	for a in OS.get_cmdline_user_args(): if a == "clean": ui.hide()
	var help := Label.new(); help.text = "Esc   controls and settings"
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); help.position += Vector2(20, -20); ui.add_child(help)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); prompt.position.y -= 190; prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH; ui.add_child(prompt)
	bag_view.setup(bag); ui.add_child(bag_view)
	for l: Label in [info, help, prompt]: l.add_theme_font_size_override("font_size", 18); l.add_theme_constant_override("outline_size", 6); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	var box := VBoxContainer.new(); box.custom_minimum_size.x = 360; box.add_theme_constant_override("separation", 10); panel.add_child(box)
	var title := Label.new(); title.text = "Settings"; title.add_theme_font_size_override("font_size", 28); box.add_child(title)
	var keys := Label.new(); keys.text = "W S   run and step back\nA D   strafe\nMouse   turn. Hold the left button to only look\nWheel   zoom\nSpace   jump, also while levitating\nF   levitate        R or middle mouse   keep running\nE   use        B or I   bag\nT   bring 500 raiders\nG   hold to charge the big spell where you look, let go to cast"; box.add_child(keys)
	var here := Label.new(); here.text = "Valley %d. The same number always makes the same valley." % valley; box.add_child(here)
	var row := HBoxContainer.new(); box.add_child(row); var number := SpinBox.new(); number.min_value = 1; number.max_value = 999999; number.value = valley; row.add_child(number)
	var go := Button.new(); go.text = "Open this valley"; go.pressed.connect(func() -> void: _travel(int(number.value))); row.add_child(go); var any := Button.new(); any.text = "Random"; any.pressed.connect(func() -> void: _travel(randi_range(1, 999999))); row.add_child(any)
	var picks := HBoxContainer.new(); box.add_child(picks); for f: int in FAVORITES: var b := Button.new(); b.text = str(f); b.custom_minimum_size.x = 52; b.pressed.connect(func() -> void: _travel(f)); picks.add_child(b)
	var name_ := Label.new(); name_.text = "Mouse speed"; box.add_child(name_)
	var slide := HSlider.new(); slide.min_value = 0.2; slide.max_value = 3; slide.step = 0.1; slide.value = 1; slide.value_changed.connect(func(v: float) -> void: mouse_speed = v); box.add_child(slide)
	var follow := CheckBox.new(); follow.text = "Lock camera behind you when you move"; follow.button_pressed = true; follow.toggled.connect(func(v: bool) -> void: lock_camera = v); box.add_child(follow)
	var things := Button.new(); things.text = "Bag"; things.pressed.connect(func() -> void: panel.hide(); bag_view.show(); _mouse()); box.add_child(things)
	var back := Button.new(); back.text = "Back to the valley"; back.pressed.connect(func() -> void: panel.hide(); _mouse()); box.add_child(back)
	var quit := Button.new(); quit.text = "Quit"; quit.pressed.connect(func() -> void: get_tree().quit()); box.add_child(quit)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER); panel.grow_horizontal = Control.GROW_DIRECTION_BOTH; panel.grow_vertical = Control.GROW_DIRECTION_BOTH; panel.hide(); ui.add_child(panel)
	cover.color = Color(0.05, 0.07, 0.09); cover.set_anchors_preset(Control.PRESET_FULL_RECT); ui.add_child(cover); var wait := Label.new(); wait.text = "Opening valley %d" % valley; wait.add_theme_font_size_override("font_size", 34); wait.set_anchors_and_offsets_preset(Control.PRESET_CENTER); wait.grow_horizontal = Control.GROW_DIRECTION_BOTH; cover.add_child(wait)

func _travel(number: int) -> void:
	cover.show(); valley = number; await get_tree().process_frame; await get_tree().process_frame; get_tree().reload_current_scene()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_F: mount_pressed = true
			KEY_T: crowd.add(500, walker.pos)
			KEY_R: auto_run = not auto_run
			KEY_W, KEY_S, KEY_UP, KEY_DOWN: auto_run = false
			KEY_E: _use()
			KEY_B, KEY_I: if not panel.visible: bag_view.visible = not bag_view.visible; _mouse()
			KEY_ESCAPE:
				if bag_view.visible: bag_view.hide()
				else: panel.visible = not panel.visible
				_mouse()
	elif e is InputEventMouseButton and not _busy():
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: distance = maxf(2.5, distance * 0.9)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: distance = minf(20.0, distance * 1.1)
		elif e.button_index == MOUSE_BUTTON_MIDDLE and e.pressed: auto_run = not auto_run
		elif e.pressed: _mouse()
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# One to one: straight from the mouse, no smoothing.
		var k := 0.0042 * mouse_speed
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): yaw -= e.screen_relative.x * k
		else: walker.facing += yaw - e.screen_relative.x * k; yaw = 0.0
		pitch = clampf(pitch + e.screen_relative.y * k, -0.35, 1.3)

func _busy() -> bool: return panel.visible or bag_view.visible

## The pointer shows only while a menu is open.
func _mouse() -> void: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _busy() else Input.MOUSE_MODE_CAPTURED

func _near() -> Dictionary:
	for u: Dictionary in camp.uses: if not u.taken and walker.pos.distance_to(u.at) < 2.9: return u
	return {}

func _use() -> void:
	var u := _near()
	if u.is_empty() or _busy(): return
	u.taken = true
	for g: String in u.gives: bag.add(g)
	if u.has("show"): u.show.hide()
	bag_view.show(); _mouse()

func _process(dt: float) -> void:
	var on := func(k: Key) -> float: return 1.0 if Input.is_physical_key_pressed(k) and not _busy() else 0.0
	var both := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not _busy()
	var u := _near(); prompt.text = "" if u.is_empty() or _busy() else "E   " + u.text
	var fwd: float = clampf(on.call(KEY_W) + on.call(KEY_UP) + float(auto_run or both), 0, 1) - maxf(on.call(KEY_S), on.call(KEY_DOWN))
	var side: float = on.call(KEY_D) - on.call(KEY_A)
	_fight(on.call(KEY_G) > 0, dt)
	advance(fwd, side, on.call(KEY_RIGHT) - on.call(KEY_LEFT), on.call(KEY_SPACE) > 0, dt)

func _fight(channel: bool, dt: float) -> void:
	# The spell lands where you look: the first ground along the line through the dot.
	var size_ := get_viewport().get_visible_rect().size; var from := camera.project_ray_origin(Vector2(size_.x * 0.5, size_.y * 0.40)); var ray := camera.project_ray_normal(Vector2(size_.x * 0.5, size_.y * 0.40)); aim = Vector3.INF
	for i in range(1, 90):
		var p := from + ray * i * 1.4; var flat := Vector2(p.x - walker.pos.x, p.z - walker.pos.z).length()
		if flat > 80.0 or p.y < maxf(land.rough(p.x, p.z), Land.WATER): aim = Vector3(p.x, maxf(land.rough(p.x, p.z), Land.WATER), p.z); break
	if aim == Vector3.INF: aim = walker.pos
	var r := nova.step(channel, aim, dt)
	if r > 0.0: crowd.blast(nova.position, r)
	crowd.step(walker.pos, minf(dt, 0.1))

func advance(fwd: float, side: float, turn: float, jump: bool, dt: float) -> void:
	var parts := maxi(1, ceili(dt * 60)); var from := walker.pos
	for i in parts: walker.step(fwd, side, turn, jump, mount_pressed and i == 0, minf(dt, 0.25) / parts)
	mount_pressed = false
	hero.show_as(walker, fwd, side, dt)
	if (fwd != 0 or side != 0) and lock_camera and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): yaw *= exp(-16.0 * dt)
	var head := walker.pos + Vector3.UP * 1.7; var a := walker.facing + yaw
	var out := Vector3(sin(a) * cos(pitch), sin(pitch), cos(a) * cos(pitch)); var far := distance
	for i in range(1, 25):
		var p := head + out * distance * i / 24.0
		var hit := p.y < maxf(land.surface(p.x, p.z), Land.WATER) + 0.35
		for s: Vector3 in land.solids_near(p.x, p.z): if s.z > 0.6 and Vector2(p.x - s.x, p.z - s.y).length() < s.z * 0.9 and p.y < land.rough(s.x, s.y) + maxf(s.z * 1.1, 1.0) + (14.0 if s.z < 3.2 else 0.0): hit = true
		if hit: far = maxf(1.0, distance * (i - 1) / 24.0); break
	camera.position = head + out * far
	camera.look_at(head)
	var state := "Levitating" if walker.mounted else "Caught by your magic" if walker.gliding else "Swimming" if walker.swimming else "On foot" if walker.grounded else "In the air"
	info.text = "%s, %d yards a second\n%d frames a second on %s" % [state, roundi(Vector2(walker.pos.x - from.x, walker.pos.z - from.z).length() / maxf(dt, 0.001)), Engine.get_frames_per_second(), RenderingServer.get_video_adapter_name()]
	if crowd.count > 0 or crowd.beaten > 0: info.text += "\n%d raiders, %d defeated" % [crowd.count, crowd.beaten]

## Takes test pictures: nothing is drawn until the last few frames, because drawing is slow without a graphics card.
func _shots(folder: String) -> void:
	set_process(false); var plan := (get_child(0) as Scenery).layout; var c := camp.position; var near := func(kind: String) -> Vector3:
		var best := Vector3.INF
		for t: Dictionary in plan.things: if t.kind == kind and (t.at as Vector3).length() < best.length(): best = t.at
		return best
	var b: Vector3 = near.call("bramble"); var d: Vector3 = near.call("drift"); var face := func(from: Vector3, to: Vector3) -> float: return atan2(from.x - to.x, from.z - to.z)
	var pool: Vector3 = (get_child(0).get_children().filter(func(n: Node) -> bool: return n is SkyLife)[0] as SkyLife)._schools[0].at
	var grove := plan.groves; var w1 := Vector3(grove[0].x, 0, grove[0].y); var g1 := w1
	for t: Dictionary in plan.things: if t.kind == "sequoia": g1 = Vector3(t.at.x, 0, t.at.z); break
	var list := [["meadow", Vector3(0, 0, 4), -0.6, 1, 0, 0.16, 6.0, 0, "staff", ""], ["close", Vector3(0, 0, 4), 2.3, 0, 0, 0.08, 2.9, 2.75, "staff", ""], ["sword", Vector3(0, 0, 4), 2.3, 0, 0, 0.08, 2.9, 2.75, "sword", "shield"], ["spells", Vector3(0, 0, 4), 2.3, 0, 0, 0.08, 2.9, 2.75, "ember", "frost"], ["levitate", Vector3(4, 0, 10), -0.8, 1, 0, 0.1, 4.2, 1.1, "staff", ""], ["hover", Vector3(0, 0, 4), 2.3, 0, 0, 0.12, 3.6, 2.5, "", ""], ["run", Vector3(0, 0, 4), -0.6, 1, 0, 0.08, 3.2, 1.6, "staff", ""], ["runsword", Vector3(0, 0, 4), -0.6, 1, 0, 0.08, 3.2, 2.5, "sword", "shield"],
		["camp", c + Vector3(0, 0, 11).rotated(Vector3.UP, camp.rotation.y), camp.rotation.y, 0, 0, 0.3, 9.0, 0, "staff", ""], ["stable", c + Vector3(1, 0, 4).rotated(Vector3.UP, camp.rotation.y), camp.rotation.y - 0.8, 0, 0, 0.16, 5.0, 0, "staff", ""], ["bramble", b + Vector3(0, 0, 5), 0.0, 0, 0, 0.3, 6.0, 0, "staff", ""], ["beach", d + Vector3(3, 0, 3), face.call(d + Vector3(3, 0, 3), d), 0, 0, 0.35, 6.0, 0, "staff", ""], ["swim", Vector3(36, 0, -58), -0.5, 1, 0, 0.3, 5.0, 0, "staff", ""], ["hills", Vector3(-70, 0, 60), 2.4, 1, 0, 0.10, 8.0, 0, "staff", ""], ["sun", Vector3(20, 0, 30), 2.6, 1, 0, -0.12, 7.0, 0, "staff", ""], ["woods", w1 + Vector3(0, 0, grove[0].z * 0.6), 0.3, 1, 0, 0.0, 7.0, 0, "staff", ""], ["giants", g1 * 0.45, face.call(g1 * 0.45, g1), 0, 0, -0.12, 7.0, 0, "staff", ""], ["fish", pool + Vector3(0, 0, 2.5), 0.0, 0, 0, 1.0, 5.0, 0, "staff", ""], ["edge", Vector3(0, 0, -150), 0.0, 1, 0, 0.05, 8.0, 0, "staff", ""], ["over", Vector3(30, 0, 70), 0.3, 0, 0, 0.5, 20.0, 0, "staff", ""]]
	var only := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("only="): only = a.substr(5)
	for s: Array in list:
		if only != "" and not (s[0] in only.split(",")): continue
		var p: Vector3 = s[1]; walker.vel = Vector2.ZERO; walker.pos = Vector3(p.x, maxf(land.surface(p.x, p.z), -1.35), p.z); walker.facing = s[2]; hero.heading = s[2]; walker.mounted = s[0] in ["levitate", "hover", "hills"]; walker.grounded = true; walker.rise = 0.0; pitch = s[5]; distance = s[6]; bag.main = s[8]; bag.off = s[9]; bag.changed.emit(); lock_camera = false; yaw = s[7]
		await _frames(50, s[3], s[4], false); await _save(folder, s[0])
	if only == "" or "bag" in only.split(","):
		for i in ["sword", "shield", "ember", "frost"]: bag.add(i)
		bag_view.show(); await _frames(4, 0, 0, false); await _save(folder, "bag"); bag_view.hide(); panel.show(); await _frames(4, 0, 0, false); await _save(folder, "menu"); panel.hide()
	if only == "" or "army" in only.split(","):
		walker.mounted = false; walker.pos = Vector3(0, land.surface(0, 4), 4); walker.facing = -0.6; yaw = 0; pitch = 0.2; distance = 9; crowd.add(700, walker.pos)
		await _frames(260, 0, 0, false); await _save(folder, "charge"); await _frames(420, 0, 0, false); pitch = 0.42; distance = 13; await _save(folder, "army"); pitch = 0.3; await _frames(100, 0, 0, true); await _save(folder, "aim"); await _frames(14, 0, 0, false); await _save(folder, "blast")
	get_tree().quit()

func _frames(n: int, fwd: float, side: float, channel: bool) -> void:
	for i in n:
		RenderingServer.render_loop_enabled = i > n - 5; _fight(channel, 1.0 / 60); advance(fwd, side, 0, false, 1.0 / 60); await get_tree().process_frame

func _save(folder: String, file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, file])
	print("%s: %d thousand triangles, %d draws" % [file, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
