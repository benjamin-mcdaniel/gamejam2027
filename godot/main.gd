extends Node3D
## Engine test: hills, a lake to swim in and World of Warcraft style movement.

var land := Land.new(7)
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
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="): _shots(a.substr(6))

func _interface() -> void:
	var ui := CanvasLayer.new(); add_child(ui)
	info.position = Vector2(20, 14); ui.add_child(info)
	for a in OS.get_cmdline_user_args(): if a == "clean": ui.hide()
	var help := Label.new(); help.text = "Esc   controls and settings"
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); help.position += Vector2(20, -20); ui.add_child(help)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); prompt.position.y -= 190; prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH; ui.add_child(prompt)
	bag_view.setup(bag); ui.add_child(bag_view)
	for l: Label in [info, help, prompt]: l.add_theme_font_size_override("font_size", 18); l.add_theme_constant_override("outline_size", 6); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	var box := VBoxContainer.new(); box.custom_minimum_size.x = 360; box.add_theme_constant_override("separation", 10); panel.add_child(box)
	var title := Label.new(); title.text = "Settings"; title.add_theme_font_size_override("font_size", 28); box.add_child(title)
	var keys := Label.new(); keys.text = "W S   run and step back\nA D   strafe\nMouse   turn. Hold the left button to only look\nWheel   zoom\nSpace   jump, also while levitating\nF   levitate        R   keep running\nE   use        B or I   bag\nT   bring 500 raiders\nG   hold to charge the big spell, let go to cast"; box.add_child(keys)
	var name_ := Label.new(); name_.text = "Mouse speed"; box.add_child(name_)
	var slide := HSlider.new(); slide.min_value = 0.2; slide.max_value = 3; slide.step = 0.1; slide.value = 1; slide.value_changed.connect(func(v: float) -> void: mouse_speed = v); box.add_child(slide)
	var follow := CheckBox.new(); follow.text = "Lock camera behind you when you move"; follow.button_pressed = true; follow.toggled.connect(func(v: bool) -> void: lock_camera = v); box.add_child(follow)
	var back := Button.new(); back.text = "Back to the valley"; back.pressed.connect(func() -> void: panel.hide(); _mouse()); box.add_child(back)
	var quit := Button.new(); quit.text = "Quit"; quit.pressed.connect(func() -> void: get_tree().quit()); box.add_child(quit)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER); panel.grow_horizontal = Control.GROW_DIRECTION_BOTH; panel.grow_vertical = Control.GROW_DIRECTION_BOTH; panel.hide(); ui.add_child(panel)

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
	var side: float = maxf(on.call(KEY_D), on.call(KEY_E)) - maxf(on.call(KEY_A), on.call(KEY_Q))
	_fight(on.call(KEY_G) > 0, dt)
	advance(fwd, side, on.call(KEY_RIGHT) - on.call(KEY_LEFT), on.call(KEY_SPACE) > 0, dt)

func _fight(channel: bool, dt: float) -> void:
	var r := nova.step(channel, walker.pos, dt)
	if r > 0.0: crowd.blast(walker.pos, r)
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
		if p.y < maxf(land.height(p.x, p.z), Land.WATER) + 0.35: far = maxf(1.0, distance * (i - 1) / 24.0); break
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
	var list := [["meadow", Vector3(0, 0, 4), -0.6, 1, 0, 0.16, 6.0, 0, "staff", ""], ["close", Vector3(0, 0, 4), 2.3, 0, 0, 0.08, 2.9, 2.75, "staff", ""], ["sword", Vector3(0, 0, 4), 2.3, 0, 0, 0.08, 2.9, 2.75, "sword", "shield"], ["spells", Vector3(0, 0, 4), 2.3, 0, 0, 0.08, 2.9, 2.75, "ember", "frost"], ["levitate", Vector3(4, 0, 10), -0.8, 1, 0, 0.1, 4.2, 1.1, "staff", ""], ["hover", Vector3(0, 0, 4), 2.3, 0, 0, 0.12, 3.6, 2.5, "", ""], ["run", Vector3(0, 0, 4), -0.6, 1, 0, 0.08, 3.2, 1.6, "staff", ""], ["runsword", Vector3(0, 0, 4), -0.6, 1, 0, 0.08, 3.2, 2.5, "sword", "shield"],
		["camp", c + Vector3(0, 0, 11).rotated(Vector3.UP, camp.rotation.y), camp.rotation.y, 0, 0, 0.3, 9.0, 0, "staff", ""], ["stable", c + Vector3(1, 0, 4).rotated(Vector3.UP, camp.rotation.y), camp.rotation.y - 0.8, 0, 0, 0.16, 5.0, 0, "staff", ""], ["bramble", b + Vector3(0, 0, 5), 0.0, 0, 0, 0.3, 6.0, 0, "staff", ""], ["beach", d + Vector3(3, 0, 3), face.call(d + Vector3(3, 0, 3), d), 0, 0, 0.35, 6.0, 0, "staff", ""], ["swim", Vector3(36, 0, -58), -0.5, 1, 0, 0.3, 5.0, 0, "staff", ""], ["hills", Vector3(-70, 0, 60), 2.4, 1, 0, 0.10, 8.0, 0, "staff", ""], ["sun", Vector3(20, 0, 30), 2.6, 1, 0, -0.12, 7.0, 0, "staff", ""], ["woods", Vector3(60, 0, 50), -2.2, 1, 0, 0.14, 7.0, 0, "staff", ""]]
	var only := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("only="): only = a.substr(5)
	for s: Array in list:
		if only != "" and not (s[0] in only.split(",")): continue
		var p: Vector3 = s[1]; walker.pos = Vector3(p.x, maxf(land.height(p.x, p.z), -1.35), p.z); walker.facing = s[2]; hero.heading = s[2]; walker.mounted = s[0] in ["levitate", "hover", "hills"]; walker.grounded = true; walker.rise = 0.0; pitch = s[5]; distance = s[6]; bag.main = s[8]; bag.off = s[9]; bag.changed.emit(); lock_camera = false; yaw = s[7]
		await _frames(50, s[3], s[4], false); await _save(folder, s[0])
	if only == "" or "bag" in only.split(","):
		for i in ["sword", "shield", "ember", "frost"]: bag.add(i)
		bag_view.show(); await _frames(4, 0, 0, false); await _save(folder, "bag"); bag_view.hide(); panel.show(); await _frames(4, 0, 0, false); await _save(folder, "menu"); panel.hide()
	if only == "" or "army" in only.split(","):
		walker.mounted = false; walker.pos = Vector3(0, land.height(0, 4), 4); walker.facing = -0.6; yaw = 0; pitch = 0.34; distance = 11; crowd.add(2000, walker.pos); await _frames(560, 0, 0, false); await _save(folder, "army"); await _frames(90, 0, 0, true); await _frames(20, 0, 0, false); await _save(folder, "blast")
	get_tree().quit()

func _frames(n: int, fwd: float, side: float, channel: bool) -> void:
	for i in n:
		RenderingServer.render_loop_enabled = i > n - 5; _fight(channel, 1.0 / 60); advance(fwd, side, 0, false, 1.0 / 60); await get_tree().process_frame

func _save(folder: String, file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, file])
	print("%s: %d thousand triangles, %d draws" % [file, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
