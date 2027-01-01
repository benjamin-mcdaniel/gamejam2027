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
var _mouse_home := Vector2.ZERO

func _ready() -> void:
	var scenery := Scenery.new(); add_child(scenery); scenery.build(land)
	walker = Walker.new(land); walker.facing = -0.5
	add_child(crowd); crowd.setup(land); add_child(nova)
	add_child(hero); camera.fov = 62; camera.far = 900; add_child(camera); camera.make_current()
	_interface()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="): _shots(a.substr(6))

func _interface() -> void:
	var ui := CanvasLayer.new(); add_child(ui)
	info.position = Vector2(20, 14); ui.add_child(info)
	var help := Label.new(); help.text = "W S run   A D strafe   arrows turn   Space jump   F levitate   R run on   hold right mouse to steer, left mouse to look around   Esc settings\nT brings 500 raiders, press it again for more   hold G to charge the big spell, let go to cast"
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); help.position += Vector2(20, -34); ui.add_child(help)
	for l: Label in [info, help]: l.add_theme_font_size_override("font_size", 18); l.add_theme_constant_override("outline_size", 6); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	var box := VBoxContainer.new(); box.custom_minimum_size.x = 360; box.add_theme_constant_override("separation", 10); panel.add_child(box)
	var title := Label.new(); title.text = "Settings"; title.add_theme_font_size_override("font_size", 28); box.add_child(title)
	var name_ := Label.new(); name_.text = "Mouse speed"; box.add_child(name_)
	var slide := HSlider.new(); slide.min_value = 0.2; slide.max_value = 3; slide.step = 0.1; slide.value = 1; slide.value_changed.connect(func(v: float) -> void: mouse_speed = v); box.add_child(slide)
	var follow := CheckBox.new(); follow.text = "Lock camera behind you when you move"; follow.button_pressed = true; follow.toggled.connect(func(v: bool) -> void: lock_camera = v); box.add_child(follow)
	var back := Button.new(); back.text = "Back to the valley"; back.pressed.connect(func() -> void: panel.hide()); box.add_child(back)
	var quit := Button.new(); quit.text = "Quit"; quit.pressed.connect(func() -> void: get_tree().quit()); box.add_child(quit)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER); panel.grow_horizontal = Control.GROW_DIRECTION_BOTH; panel.grow_vertical = Control.GROW_DIRECTION_BOTH; panel.hide(); ui.add_child(panel)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_F: mount_pressed = true
			KEY_T: crowd.add(500, walker.pos)
			KEY_R: auto_run = not auto_run
			KEY_W, KEY_S, KEY_UP, KEY_DOWN: auto_run = false
			KEY_ESCAPE: panel.visible = not panel.visible; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif e is InputEventMouseButton and not panel.visible:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: distance = maxf(2.5, distance * 0.9)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: distance = minf(20.0, distance * 1.1)
		elif e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			var held := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
			if held and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE: _mouse_home = e.position; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			elif not held and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Input.warp_mouse(_mouse_home)
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# One to one: straight from the mouse, no smoothing.
		var k := 0.0042 * mouse_speed
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			walker.facing += yaw - e.screen_relative.x * k; yaw = 0.0
		else: yaw -= e.screen_relative.x * k
		pitch = clampf(pitch + e.screen_relative.y * k, -0.35, 1.3)

func _process(dt: float) -> void:
	var on := func(k: Key) -> float: return 1.0 if Input.is_physical_key_pressed(k) and not panel.visible else 0.0
	var both := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not panel.visible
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
	var state := "Levitating" if walker.mounted else "Swimming" if walker.swimming else "On foot" if walker.grounded else "In the air"
	info.text = "%s, %d yards a second\n%d frames a second on %s" % [state, roundi(Vector2(walker.pos.x - from.x, walker.pos.z - from.z).length() / maxf(dt, 0.001)), Engine.get_frames_per_second(), RenderingServer.get_video_adapter_name()]
	if crowd.count > 0 or crowd.beaten > 0: info.text += "\n%d raiders, %d defeated" % [crowd.count, crowd.beaten]

## Takes test pictures: nothing is drawn until the last few frames, because drawing is slow without a graphics card.
func _shots(folder: String) -> void:
	set_process(false)
	for s: Array in [["meadow", 0, 4, -0.6, 1, 0, 0.16, 6.0, false], ["lake", 14, -40, -0.85, 1, 0, 0.22, 7.5, false], ["swim", 36, -58, -0.5, 1, 0, 0.3, 6.0, false], ["hills", -70, 60, 2.4, 1, 1, 0.12, 8.0, true], ["close", 0, 4, 0.9, 0, 0, 0.1, 3.0, false]]:
		walker.pos = Vector3(s[1], maxf(land.height(s[1], s[2]), -1.35), s[2]); walker.facing = s[3]; walker.mounted = false; walker.grounded = true; pitch = s[6]; distance = s[7]; mount_pressed = s[8]
		yaw = 2.6 if s[0] == "close" else 0.0
		RenderingServer.render_loop_enabled = false
		for i in 50: advance(s[4], s[5], 0, false, 1.0 / 60); await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for i in 4: advance(s[4], s[5], 0, false, 1.0 / 60); await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, s[0]])
	walker.pos = Vector3(0, land.height(0, 4), 4); walker.facing = -0.6; yaw = 0; pitch = 0.34; distance = 11; crowd.add(2000, walker.pos)
	for s: Array in [["army", 560, false, 4], ["charge", 90, true, 4], ["blast", 0, false, 22]]:
		RenderingServer.render_loop_enabled = false
		for i in s[1]: _fight(s[2], 1.0 / 60); advance(0, 0, 0, false, 1.0 / 60); await get_tree().process_frame
		for i in s[3]:
			RenderingServer.render_loop_enabled = i > s[3] - 4; _fight(s[2], 1.0 / 60); advance(0, 0, 0, false, 1.0 / 60); await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, s[0]])
	var t := Time.get_ticks_usec(); crowd.count; crowd.add(3000, walker.pos)
	for i in 120: crowd.step(walker.pos, 1.0 / 60)
	print("%d raiders cost %.1f ms a frame" % [crowd.count, (Time.get_ticks_usec() - t) / 120000.0])
	get_tree().quit()
