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
var bolts := Bolts.new()
var waves := Waves.new()
var spoils := Spoils.new()
var _swings := 0
var me := Fighter.new()
var bars := Bars.new()
var _told := ""       ## Which look you just swapped to.
var _tell := 0.0
var _charging := false
var _seen := 0
var _raiders := 0
var sounds := Sounds.new()
var camera := Camera3D.new()
var _back := 7.0          ## Where the camera is now, behind you.
var _raise := 0.0
var _pain := 0.0          ## Health lost in the last seconds. Too much ends levitation (C-05).
var _bar := ProgressBar.new()
var _won := false
var _slash := 0.0         ## Seconds until the next swing.
var _touch := 0.0
var _foes := 0            ## Raiders after you and close.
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
	set_process(false); _interface(); await _tell_load(0.05)
	var scenery := Scenery.new(); add_child(scenery); move_child(scenery, 0); scenery.at_step.connect(func(k: float) -> void: _bar.value = k * 0.7); await scenery.build(land); camp = scenery.camp
	walker = Walker.new(land); walker.facing = -0.5
	add_child(crowd); crowd.setup(land); add_child(nova); add_child(bolts); bolts.setup(land, crowd)
	add_child(hero); camera.fov = 62; camera.far = 900; add_child(camera); camera.make_current(); add_child(sounds)
	bag.changed.connect(_wear); bag.add("staff"); bag.use(0); add_child(spoils); spoils.setup(land); spoils.gold.connect(func(n: int) -> void: bag.gold += n; sounds.play("coin", 0.4, 0.05)); add_child(waves); waves.setup(land, crowd)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _warm_up()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="): _shots(a.substr(6))

func _tell_load(k: float) -> void: _bar.value = k; await get_tree().process_frame; await get_tree().process_frame

## Shows everything once behind the loading screen, so nothing has to be prepared by the graphics card while you play:
## first every model in every detail level, then a look around from many places in the valley.
func _warm_up() -> void:
	var testing := OS.get_cmdline_user_args().size() > 0; advance(0, 0, 0, false, 0.016); var ahead := walker.pos + Vector3(-sin(walker.facing), 0, -cos(walker.facing)) * 9.0
	for i in 5: crowd.put(ahead + Vector3(i, 0, 0)); crowd.doing[i] = i
	hero.pose.lift = 1.0; var scenery: Scenery = get_child(0); var show := scenery.parade(); camera.add_child(show); show.position = Vector3(0, 0, -30)
	for i in 10: nova.show_all(ahead); hero._halo.set_shader_parameter("strength", 1.0); hero.halo.show(); hero.hold(["staff", "sword", "ember"][i % 3], ["", "shield", "frost"][i % 3]); crowd.multimesh.visible_instance_count = 5; bolts.burst(ahead, Color.WHITE); crowd.step(walker.pos, 0.001); bolts.step(0.001); await _tell_load(0.72 + i * 0.008)
	show.queue_free(); scenery.show_look(); var spots := []
	for g in scenery.layout.groves: spots.append(Vector3(g.x, land.surface(g.x, g.y) + 4.0, g.y))
	for i in 1 if testing else spots.size():
		for k in 2: camera.position = spots[i]; camera.rotation = Vector3(-0.1, k * PI, 0); await get_tree().process_frame
		_bar.value = 0.8 + 0.19 * i / spots.size()
	crowd.clear(); nova.rest(); bolts.step(9.0); crowd.settle(scenery.layout); _raiders = crowd.count; hero.pose.lift = 0.0; hero.hold(Loot.kind(bag.main), Loot.kind(bag.off)); _back = distance; advance(0, 0, 0, false, 0.016); cover.hide(); set_process(true)

func _interface() -> void:
	var ui := CanvasLayer.new(); add_child(ui)
	info.position = Vector2(20, 14); ui.add_child(info)
	dot.text = "·"; dot.add_theme_font_size_override("font_size", 44); dot.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7)); dot.add_theme_constant_override("outline_size", 6); dot.modulate.a = 0.75; dot.set_anchors_preset(Control.PRESET_CENTER_TOP); dot.anchor_top = 0.40; dot.anchor_bottom = 0.40; dot.grow_horizontal = Control.GROW_DIRECTION_BOTH; dot.grow_vertical = Control.GROW_DIRECTION_BOTH; ui.add_child(dot)
	for a in OS.get_cmdline_user_args(): if a == "clean": ui.hide()
	var help := Label.new(); help.text = "Esc   controls and settings"
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); help.position += Vector2(20, -20); ui.add_child(help)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); prompt.position.y -= 190; prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH; ui.add_child(prompt)
	ui.add_child(bars); bars.setup(me)
	bag_view.setup(bag, me); bag_view.used.connect(func() -> void: sounds.play("click", 0.5)); ui.add_child(bag_view)
	for l: Label in [info, help, prompt]: l.add_theme_font_size_override("font_size", 18); l.add_theme_constant_override("outline_size", 6); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	Style.window(panel, 24); var box := VBoxContainer.new(); box.custom_minimum_size.x = 560; box.add_theme_constant_override("separation", 9); panel.add_child(box); box.add_child(Style.title("Scryer")); box.add_child(Style.rule())
	var keys := GridContainer.new(); keys.columns = 4; keys.add_theme_constant_override("h_separation", 14); keys.add_theme_constant_override("v_separation", 3); box.add_child(keys)
	for k: Array in [["W S", "Run, step back"], ["A D", "Sidestep"], ["Mouse", "Turn"], ["Right button", "Only look around"], ["Left button", "Attack. Hold to build up"], ["G", "Hold for the big spell"], ["Space", "Jump"], ["F", "Levitate, costs mana"], ["E", "Use, pick up"], ["B or I", "Bag"], ["R or middle", "Keep running"], ["Wheel", "Zoom"], ["T", "Test: 500 more raiders"], ["1 to 7", "Test: swap looks"], ["8", "Test: two ways to strafe"]]: keys.add_child(Style.text(k[0], 17, Color(0.92, 0.76, 0.46), "alegreya-bold")); keys.add_child(Style.text(k[1], 17))
	box.add_child(Style.rule()); var here := Style.text("Valley %d, %s. The same number always makes the same valley." % [valley, Layout.LANDS[posmod(hash(land._big.seed * 7 + 3), 3)].to_lower()], 16, Style.SOFT); box.add_child(here)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 8); box.add_child(row); var number := SpinBox.new(); number.min_value = 1; number.max_value = 999999; number.value = valley; row.add_child(number)
	var go := Style.button("Open"); go.pressed.connect(func() -> void: _travel(int(number.value))); row.add_child(go); var any := Style.button("Random"); any.pressed.connect(func() -> void: _travel(randi_range(1, 999999))); row.add_child(any)
	for f: int in FAVORITES: var b := Style.button(str(f)); b.pressed.connect(func() -> void: _travel(f)); row.add_child(b)
	box.add_child(Style.rule())
	var slide := func(t: String, low: float, high: float, now: float, put: Callable) -> void:
		var line := HBoxContainer.new(); box.add_child(line); var l := Style.text(t, 17); l.custom_minimum_size.x = 150; line.add_child(l); var s := HSlider.new(); s.min_value = low; s.max_value = high; s.step = 0.05; s.value = now; s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; s.value_changed.connect(put); line.add_child(s)
	slide.call("Mouse speed", 0.2, 3.0, 1.0, func(v: float) -> void: mouse_speed = v); slide.call("Music", 0.0, 1.0, Sounds.music, func(v: float) -> void: Sounds.music = v); slide.call("Sounds", 0.0, 1.0, Sounds.effects, func(v: float) -> void: Sounds.effects = v)
	var follow := CheckBox.new(); follow.text = "Lock camera behind you when you move"; follow.focus_mode = Control.FOCUS_NONE; follow.add_theme_font_override("font", Style.font("alegreya")); follow.add_theme_font_size_override("font_size", 17); follow.add_theme_color_override("font_color", Style.TEXT); follow.button_pressed = true; follow.toggled.connect(func(v: bool) -> void: lock_camera = v); box.add_child(follow); box.add_child(Style.rule())
	var end := HBoxContainer.new(); end.add_theme_constant_override("separation", 8); box.add_child(end)
	for k: Array in [["Back to the valley", func() -> void: panel.hide(); _mouse()], ["Bag", func() -> void: panel.hide(); bag_view.show(); _mouse()], ["Quit", func() -> void: get_tree().quit()]]: var b := Style.button(k[0]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.pressed.connect(k[1]); end.add_child(b)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER); panel.grow_horizontal = Control.GROW_DIRECTION_BOTH; panel.grow_vertical = Control.GROW_DIRECTION_BOTH; panel.hide(); ui.add_child(panel)
	cover.color = Color(0.05, 0.07, 0.09); cover.set_anchors_preset(Control.PRESET_FULL_RECT); ui.add_child(cover); var wait := Label.new(); wait.text = "Opening valley %d, %s" % [valley, Layout.LANDS[posmod(hash(land._big.seed * 7 + 3), 3)].to_lower()]; wait.add_theme_font_size_override("font_size", 34); wait.set_anchors_and_offsets_preset(Control.PRESET_CENTER); wait.grow_horizontal = Control.GROW_DIRECTION_BOTH; cover.add_child(wait); _bar.show_percentage = false; _bar.max_value = 1.0; _bar.custom_minimum_size = Vector2(420, 10); _bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER); _bar.grow_horizontal = Control.GROW_DIRECTION_BOTH; _bar.offset_top = 46; _bar.offset_bottom = 56; cover.add_child(_bar)

func _travel(number: int) -> void:
	cover.show(); valley = number; await get_tree().process_frame; await get_tree().process_frame; get_tree().reload_current_scene()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_F: mount_pressed = true
			KEY_T: var had := crowd.count; crowd.add(500, walker.pos); _raiders += crowd.count - had
			KEY_R: auto_run = not auto_run
			KEY_8: Hero.turn_to_side = not Hero.turn_to_side; _told = "Strafe: %s" % ("B, turn the body" if Hero.turn_to_side else "A, sidestep"); _tell = 4.0
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7: _told = (get_child(0) as Scenery).swap(e.physical_keycode - KEY_1); _tell = 4.0
			KEY_W, KEY_S, KEY_UP, KEY_DOWN: auto_run = false
			KEY_E:
				if me.dead(): _stand_up()
				else: _use()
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
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or me.dead(): yaw -= e.screen_relative.x * k
		else: walker.facing += yaw - e.screen_relative.x * k; yaw = 0.0
		pitch = clampf(pitch + e.screen_relative.y * k, -0.35, 1.3)

func _busy() -> bool: return panel.visible or bag_view.visible

## The pointer shows only while a menu is open.
func _mouse() -> void: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _busy() else Input.MOUSE_MODE_CAPTURED

func _near() -> Dictionary:
	for d in spoils.items: if walker.pos.distance_to(d.at) < 2.4: return {"text": "Take the %s" % Loot.title(d.item), "spoil": d, "color": Loot.COLOR[Loot.rarity(d.item)]}
	for n in (get_child(0) as Scenery).dens: if n.uses[0].at.distance_to(walker.pos) < n.uses[0].reach and not n.uses[0].taken: return n.uses[0]
	for u: Dictionary in camp.uses: if not u.taken and walker.pos.distance_to(u.at) < 2.9: return u
	return {}

func _use() -> void:
	var u := _near()
	if u.is_empty() or _busy(): return
	if u.has("spoil"):
		if not bag.add(u.spoil.item): _told = "Your bag is full"; _tell = 2.5; return
		_told = Loot.title(u.spoil.item); _tell = 2.0; spoils.take(u.spoil); sounds.play("take", 0.7); return
	u.taken = true; sounds.play("take", 0.7)
	for g: String in u.gives: bag.add(g)
	if u.has("show"): u.show.hide()
	if u.has("chest"):
		spoils.scatter(u.at, 40.0 * (1.0 + me.mods.get("luck", 0) / 100.0)); for k in 3: spoils.drop(u.at + Vector3(sin(k * 2.1), 0, cos(k * 2.1)) * 2.3, Loot.roll(spoils.rng, 1.0))
		return
	bag_view.show(); _mouse()

func _process(dt: float) -> void:
	var on := func(k: Key) -> float: return 1.0 if Input.is_physical_key_pressed(k) and not _busy() and not me.dead() else 0.0
	var u := _near(); _tell -= dt; prompt.modulate = u.get("color", Color.WHITE); prompt.text = _told if _tell > 0.0 else "" if u.is_empty() or _busy() else "E   " + u.text
	var fwd: float = clampf(on.call(KEY_W) + on.call(KEY_UP) + float(auto_run), 0, 1) - maxf(on.call(KEY_S), on.call(KEY_DOWN))
	var side: float = on.call(KEY_D) - on.call(KEY_A)
	_fight(on.call(KEY_G) > 0, Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, dt)
	var sky: SkyLife = (get_child(0) as Scenery).sky; sky.you = walker.pos
	if sky.splash != Vector3.INF: sounds.at("splash", sky.splash, 1.3); sky.splash = Vector3.INF
	_foes = crowd.after(walker.pos); sounds.step(walker, _foes, nova.power if _charging else 0.0, me.dead(), dt)
	advance(fwd, side, on.call(KEY_RIGHT) - on.call(KEY_LEFT), on.call(KEY_SPACE) > 0, dt)

func _wear() -> void:
	hero.hold(Loot.kind(bag.main), Loot.kind(bag.off)); me.wear(Loot.sum(bag.worn()), Loot.kind(bag.off) == "shield"); walker.quick = 1.0 + me.mods.get("pace", 0) / 100.0; bolts.kind = Loot.kind(bag.main); bolts.damage = me.damage(Fighter.BOLT_DAMAGE); nova.more = 1.0 + me.mods.get("wide", 0) / 100.0

func _stand_up() -> void:
	_slash = 0.0; sounds.play("rise", 0.7); _pain = 0.0; me.stand_up(); crowd.hunting = true; crowd.calm(); walker.pos = Vector3(0, land.surface(0, 0), 0); walker.vel = Vector2.ZERO; walker.rise = 0.0; walker.mounted = false; walker.grounded = true; bars.say("")

## With a sword in hand the left button swings it: no mana, close by, up to five at once.
func _sword() -> void:
	if _slash > 0.0: return
	_slash = 0.42 / (1.0 + me.mods.get("haste", 0) / 100.0); hero.swing(); sounds.play("swing", 0.7); _swings += 1
	var ahead := Vector3(-sin(walker.facing), 0, -cos(walker.facing)); if crowd.strike(walker.pos, ahead, 3.4, 5, me.damage(30.0)) > 0: sounds.play("strike", 0.7)
	# The blade's magic flies on. Every third swing sends three.
	if me.mana < 3.0: bars.no_mana(); return
	me.mana -= 3.0; var c := Color(0.45, 0.85, 1.0); var from := walker.pos + Vector3.UP * 1.2 + ahead * 1.2; var tilt := 0.45 if _swings % 2 else -0.45
	if _swings % 3: waves.cast(from, walker.facing, 0.0, tilt, me.damage(22.0), c, 0.10)
	else: for k in 3: waves.cast(from, walker.facing, (k - 1) * 0.30, [0.9, 0.0, -0.9][k], me.damage(22.0), c, 0.10 + absf(k - 1) * 0.06)

func _color() -> Color: return {"ember": Color(1.0, 0.45, 0.12), "frost": Color(0.55, 0.85, 1.0)}.get(Loot.kind(bag.main), Color(0.25, 1.0, 0.75))

func _fight(channel: bool, missile: bool, dt: float) -> void:
	# The spell lands where you look: the first ground along the line through the dot.
	var size_ := get_viewport().get_visible_rect().size; var from := camera.project_ray_origin(Vector2(size_.x * 0.5, size_.y * 0.40)); var ray := camera.project_ray_normal(Vector2(size_.x * 0.5, size_.y * 0.40)); aim = Vector3.INF
	for i in range(1, 90):
		var p := from + ray * i * 1.4; var flat := Vector2(p.x - walker.pos.x, p.z - walker.pos.z).length()
		if flat > 80.0 or p.y < maxf(land.rough(p.x, p.z), Land.WATER): aim = Vector3(p.x, maxf(land.rough(p.x, p.z), Land.WATER), p.z); break
	if aim == Vector3.INF: aim = walker.pos
	# Right on a raider? Then the missile goes there, not to the ground behind him.
	var mark := aim + Vector3.UP * 0.6
	if missile: for i in range(4, 50): var who := crowd.nearest(from + ray * i * 1.6, 1.8); if who >= 0: mark = crowd.at[who] + Vector3.UP * 1.1; break
	me.floating = walker.mounted; me.step(dt)
	if walker.mounted and me.mana <= 0.0: walker.mounted = false; bars.no_mana()
	if missile and not channel and not _charging:
		if Loot.kind(bag.main) == "sword": _sword()
		elif me.mana < Fighter.BOLT_COST: bars.no_mana()
	var n := me.bolt(missile and not channel and not _charging and Loot.kind(bag.main) != "sword", dt)
	if n > 0: bolts.cast(n)
	_slash = maxf(0.0, _slash - dt)
	if bolts.leave(walker.pos + Vector3.UP * 1.75 + Vector3(-sin(walker.facing), 0, -cos(walker.facing)) * 0.7, mark, _color(), dt) > 0: hero.cast(); sounds.play("cast", 0.42, 0.06)
	if channel and not _charging and nova.power == 0.0 and nova._age < 0.0:
		_charging = me.begin_big()
		if not _charging: bars.no_mana()
	elif not channel or me.dead(): _charging = false
	var fed := _charging and nova.power < 1.0 and me.feed_big(dt)
	var r := nova.step(_charging, aim, dt, fed); bars.big = nova.power
	if r > 0.0: crowd.blast(nova.position, r); sounds.at("boom", nova.position + Vector3.UP * 2.0, 2.2)
	bolts.step(dt); crowd.hunting = not me.dead(); crowd.step(walker.pos, minf(dt, 0.1))
	if crowd.blows > 0:
		me.hit(crowd.blows * Crowd.HIT); _pain += crowd.blows * Crowd.HIT; sounds.play("hurt", 0.55, 0.35)
		if walker.mounted and _pain > me.most_health() * 0.25: walker.mounted = false; _pain = 0.0
		if me.dead(): bars.say("You have fallen\nE   stand up again"); auto_run = false; sounds.play("fall", 0.8, 2.0)
	_pain = maxf(0.0, _pain - me.most_health() * 0.05 * dt)
	waves.step(dt); spoils.step(walker.pos, dt)
	for p: Vector3 in waves.landed: sounds.at("hit", p, 0.7, 0.05)
	waves.landed.clear()
	for c: Array in crowd.cries:
		if c[0] == "die": spoils.fall(c[1], me.mods.get("luck", 0))
	for c: Array in crowd.cries: sounds.at(c[0], c[1], {"die": 0.7, "yell": 1.5, "strike": 0.5}[c[0]], {"die": 0.07, "yell": 0.4, "strike": 0.11}[c[0]])
	for p: Vector3 in bolts.landed: sounds.at("hit", p, 0.8, 0.045)
	crowd.cries.clear(); bolts.landed.clear()
	me.defeated(crowd.beaten - _seen); _seen = crowd.beaten; bars.beaten = crowd.beaten; bars.total = _raiders
	if _raiders > 0 and crowd.count == 0 and not me.dead():
		bars.say("The valley is yours"); if not _won: _won = true; sounds.play("win", 0.8)
	elif not me.dead(): bars.say("")

func advance(fwd: float, side: float, turn: float, jump: bool, dt: float) -> void:
	var parts := maxi(1, ceili(dt * 60)); var from := walker.pos; var hard := 0.0
	if mount_pressed and not walker.mounted and me.mana < Fighter.FLOAT_LEAST: mount_pressed = false; bars.no_mana()
	for i in parts: walker.step(fwd, side, turn, jump, mount_pressed and i == 0, minf(dt, 0.25) / parts); hard = maxf(hard, walker.landed)
	hero.land(hard); hero.fight = _foes > 0
	mount_pressed = false
	hero.show_as(walker, fwd, side, dt, _charging, me.dead(), Vector2(yaw, pitch - 0.2))
	if (fwd != 0 or side != 0) and lock_camera and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): yaw *= exp(-16.0 * dt)
	_touch = lerpf(_touch, hero.sink(), 1.0 - exp(-22.0 * dt)); var head := walker.pos + Vector3.UP * (1.7 - _touch * 0.75); var a := walker.facing + yaw
	var out := Vector3(sin(a) * cos(pitch), sin(pitch), cos(a) * cos(pitch)); var room := _room(head, out)
	# The camera slides in and out. Only the ground and huge rocks stop it. Trees, bushes and small rocks in the way melt instead.
	_back = lerpf(_back, room, 1.0 - exp(-(9.0 if room < _back else 2.5) * dt)); var eye := head + out * _back
	var floor_ := maxf(land.surface(eye.x, eye.z), Land.WATER) + 0.3; _raise = lerpf(_raise, maxf(0.0, floor_ - eye.y), 1.0 - exp(-16.0 * dt)); eye.y = maxf(eye.y + _raise, floor_ - 0.12)
	camera.position = eye; RenderingServer.global_shader_parameter_set("hero_at", head)
	camera.look_at(head)
	var state := "Levitating" if walker.mounted else "Caught by your magic" if walker.gliding else "Swimming" if walker.swimming else "On foot" if walker.grounded else "In the air"
	info.text = "%s, %d yards a second\n%d frames a second on %s" % [state, roundi(Vector2(walker.pos.x - from.x, walker.pos.z - from.z).length() / maxf(dt, 0.001)), Engine.get_frames_per_second(), RenderingServer.get_video_adapter_name()]

## How far back there is room for the camera, exact to a few inches, so it never moves in steps.
func _room(head: Vector3, out: Vector3) -> float:
	var clear := func(d: float) -> bool:
		var p := head + out * d
		if p.y < maxf(land.surface(p.x, p.z), Land.WATER) + 0.3: return false
		for s: Vector3 in land.solids_near(p.x, p.z): if s.z > 3.3 and p.distance_to(Vector3(s.x, land.rough(s.x, s.y) + s.z * 0.15, s.y)) < s.z + 0.35: return false
		return true
	var good := 0.0; var n := maxi(8, ceili(distance / 0.6))
	for i in range(1, n + 1):
		var d := distance * i / n
		if clear.call(d): good = d; continue
		var bad := d
		for k in 5:
			var mid := (good + bad) / 2.0
			if clear.call(mid): good = mid
			else: bad = mid
		break
	return maxf(good, 1.2)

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
		["camp", c + Vector3(0, 0, 11).rotated(Vector3.UP, camp.rotation.y), camp.rotation.y, 0, 0, 0.3, 9.0, 0, "staff", ""], ["stable", c + Vector3(1, 0, 4).rotated(Vector3.UP, camp.rotation.y), camp.rotation.y - 0.8, 0, 0, 0.16, 5.0, 0, "staff", ""], ["bramble", b + Vector3(0, 0, 5), 0.0, 0, 0, 0.3, 6.0, 0, "staff", ""], ["beach", d + Vector3(3, 0, 3), face.call(d + Vector3(3, 0, 3), d), 0, 0, 0.35, 6.0, 0, "staff", ""], ["swim", Vector3(36, 0, -58), -0.5, 1, 0, 0.3, 5.0, 0, "staff", ""], ["hills", Vector3(-70, 0, 60), 2.4, 1, 0, 0.10, 8.0, 0, "staff", ""], ["sun", Vector3(20, 0, 30), 2.6, 1, 0, -0.12, 7.0, 0, "staff", ""], ["woods", w1 + Vector3(0, 0, grove[0].z * 0.6), 0.3, 1, 0, 0.0, 7.0, 0, "staff", ""], ["giants", g1 + Vector3(0, 0, 42), 0.0, 0, 0, -0.12, 7.0, 0, "staff", ""], ["fish", pool + Vector3(0, 0, 2.5), 0.0, 0, 0, 1.0, 5.0, 0, "staff", ""], ["edge", Vector3(0, 0, -150), 0.0, 1, 0, 0.05, 8.0, 0, "staff", ""], ["over", Vector3(30, 0, 70), 0.3, 0, 0, 0.5, 20.0, 0, "staff", ""]]
	var only := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("only="): only = a.substr(5)
	for s: Array in list:
		if only != "" and not (s[0] in only.split(",")): continue
		var p: Vector3 = s[1]; walker.vel = Vector2.ZERO; walker.pos = Vector3(p.x, maxf(land.surface(p.x, p.z), -1.35), p.z); walker.facing = s[2]; hero.heading = s[2]; walker.mounted = s[0] in ["levitate", "hover", "hills"]; walker.grounded = true; walker.rise = 0.0; pitch = s[5]; distance = s[6]; bag.main = s[8]; bag.off = s[9]; bag.changed.emit(); lock_camera = false; yaw = s[7]
		_back = distance; await _frames(50, s[3], s[4], false); await _save(folder, s[0])
	if "looks" in only.split(","): await _looks(folder)
	if "moves" in only.split(","): await _moves(folder)
	if only == "" or "bag" in only.split(","):
		var lr := RandomNumberGenerator.new(); lr.seed = 12; for i in 17: bag.add(Loot.roll(lr, 1.0))
		for i in ["ring|3|5", "charm|2|8", "sword|4|77"]: bag.add(i); bag.use(bag.find(i))
		bag.gold = 1284; bag.changed.emit(); bag_view._show_tip(bag.slots[2], bag_view._slots[2], "Click to use it")
		bag_view.show(); bag_view._show_tip(bag.slots[2], bag_view._slots[2], "Click to use it"); await _frames(6, 0, 0, false); await _save(folder, "bag"); bag_view.hide(); panel.show(); await _frames(4, 0, 0, false); await _save(folder, "menu"); panel.hide()
	if "den" in only.split(","):
		for k in 3:
			var lair: Dictionary = plan.dens[k]; var o := Vector2.from_angle(lair.turn + 0.3) * 17.0; walker.pos = Vector3(lair.at.x + o.x, 0, lair.at.y + o.y); walker.pos.y = land.surface(walker.pos.x, walker.pos.z); walker.facing = atan2(o.x, o.y); hero.heading = walker.facing; yaw = 0.0; pitch = 0.32; distance = 6.0; _back = 6.0; me.health = 100.0; crowd.hunting = false; me.mods = {}
			for i in 90: crowd.hunting = false; crowd.step(walker.pos, 1.0 / 60)
			await _still(); await _save(folder, "den%d" % k)
	if only == "" or "fight" in only.split(","):
		walker.mounted = false; bag.main = "staff"; bag.off = ""; bag.changed.emit(); var foe: Dictionary = crowd.bands[0]; var stand := Vector3.INF; var best := 1e9
		for group: Dictionary in crowd.bands:
			for k in 24:
				var o: Vector2 = group.at + Vector2.from_angle(k * TAU / 24) * 28.0; var rough := 0.0
				if not crowd.flow.is_open(o.x, o.y): continue
				for q in 15: var l: Vector2 = o.lerp(group.at, q / 10.0); rough += absf(land.surface(l.x, l.y) - land.surface(o.x, o.y)) + (0.0 if crowd.flow.is_open(l.x, l.y) else 8.0)
				for s: Vector3 in land.solids_near(o.x, o.y): if Vector2(s.x, s.y).distance_to(o) < 9.0: rough += 30.0
				if rough < best: best = rough; stand = Vector3(o.x, 0, o.y); foe = group
		walker.pos = Vector3(stand.x, land.surface(stand.x, stand.z), stand.z); walker.facing = atan2(stand.x - foe.at.x, stand.z - foe.at.y); yaw = 0.0; pitch = 0.2; distance = 7.0; await _frames(20, 0, 0, false); await _save(folder, "band")
		foe.angry = true; await _frames(60, 0, 0, false, true); await _save(folder, "missile"); await _frames(50, 0, 0, true); await _save(folder, "channel"); await _frames(8, 0, 0, false); await _save(folder, "nuke")
		me.hit(70); await _frames(6, 0, 0, false); await _save(folder, "hurt"); me.hit(70); bars.say("You have fallen\nE   stand up again"); await _frames(150, 0, 0, false); await _save(folder, "fallen"); _stand_up()
	if only == "" or "army" in only.split(","):
		walker.mounted = false; walker.pos = Vector3(0, land.surface(0, 4), 4); walker.facing = -0.6; yaw = 0; pitch = 0.2; distance = 9; crowd.add(700, walker.pos)
		await _frames(200, 0, 0, false); await _save(folder, "charge")
	get_tree().quit()

## Strafing, jumping, landing and swinging, seen from the front and side.
func _moves(folder: String) -> void:
	crowd.clear(); crowd.bands.clear(); lock_camera = false; bag.main = "staff"; bag.off = ""; bag.changed.emit()
	for v: Array in [["run1", 1, 0, 30, 1.57], ["run2", 1, 0, 35, 1.57], ["run3", 1, 0, 40, 1.57], ["run4", 1, 0, 45, 0.0], ["jump1", 0, 0, 6, 0.3], ["jump2", 0, 0, 22, 0.3], ["jump3", 0, 0, 40, 0.3], ["jump4", 0, 0, 53, 0.3], ["jump5", 0, 0, 57, 1.9], ["ready", 0, 0, 40, 1.9], ["strafe1", 0, 1, 24, 2.9], ["strafe2", 0, 1, 31, 2.9], ["swing2", 0, 0, 14, 2.4], ["slash", 0, 0, 22, 0.7]]:
		walker.pos = Vector3(0, land.surface(0, 4), 4); walker.vel = Vector2.ZERO; walker.rise = 0.0; walker.grounded = true; walker.facing = -0.6; hero.heading = -0.6; yaw = v[4]; pitch = 0.1; distance = 3.4; _back = 3.4
		if "swing" in v[0] and Loot.kind(bag.main) != "sword": bag.add("sword"); bag.main = "sword"; bag.changed.emit()
		_foes = 1 if v[0] == "ready" else 0
		for i in v[3] + 10:
			RenderingServer.render_loop_enabled = i > v[3] + 5; if i == 10 and "swing" in v[0]: hero.swing()
			if i == 10 and "slash" in v[0]: _swings = 2; _slash = 0.0; _sword()
			if "slash" in v[0]: waves.step(1.0 / 60)
			advance(v[1], v[2], 0, "jump" in v[0] and i == 10, 1.0 / 60); await get_tree().process_frame
		await _save(folder, v[0])

## The same view once for every look.
func _looks(folder: String) -> void:
	crowd.clear(); crowd.bands.clear(); var s: Scenery = get_child(0); var c := camp.position; var plan := s.layout; var woods := Vector3.INF; var rock := Vector3.INF; var bush := Vector3.INF; var bloom := Vector3.INF; var crowded := 0
	# Open, sunny places, so the light is the same for everything.
	var clear := func(p: Vector3, r: float) -> bool:
		for t: Dictionary in plan.things: if Layout.KINDS.has(t.kind) and t.size.y > 0.4 and Vector2(t.at.x - p.x, t.at.z - p.z).length() < r: return false
		return true
	for t: Dictionary in plan.things:
		if t.kind == "rock" and t.size.x > 2.6 and (t.at as Vector3).length() < rock.length() and clear.call(t.at, 15.0): rock = t.at
		if t.kind == "birch" and t.size.y > 0.7 and (t.at as Vector3).length() < woods.length() and not clear.call(t.at + Vector3(0, 0, -7), 5.0): woods = t.at
	for f: Array in [["bush", plan.things.filter(func(t: Dictionary) -> bool: return t.kind == "bush")], ["flower", plan.flowers]]:
		crowded = 0
		for i in range(0, f[1].size(), 9):
			var n := 0
			for o: Dictionary in f[1]: if (o.at as Vector3).distance_to(f[1][i].at) < 5.0: n += 1
			if n > crowded and land.edge_at(f[1][i].at.x, f[1][i].at.z) < 150.0 and clear.call(f[1][i].at, 13.0 if f[0] == "flower" else 9.0):
				crowded = n
				if f[0] == "bush": bush = f[1][i].at
				else: bloom = f[1][i].at
	for v: Array in [["grass", Vector3(0, 0, 4), -0.6, 0.14, 4.5], ["flower", bloom + Vector3(0, 0, 2), 0.0, 0.34, 4.0], ["bush", bush + Vector3(3, 0, 6), 0.0, 0.2, 5.0], ["rock", rock - rock.normalized() * 8.5, atan2(-rock.x, -rock.z), 0.15, 5.0], ["floor", woods + Vector3(2.5, 0, 5), 0.2, 0.25, 5.0], ["ground", Vector3(-70, 0, 60), 2.4, 0.3, 7.0], ["camp", c + Vector3(0, 0, 10).rotated(Vector3.UP, camp.rotation.y), camp.rotation.y, 0.3, 7.0]]:
		for l: Array in Scenery.LOOKS:
			if l[0] != v[0]: continue
			for i in l[2].size():
				Scenery.look = {v[0]: i}; s.show_look(); walker.pos = Vector3(v[1].x, land.surface(v[1].x, v[1].z), v[1].z); walker.vel = Vector2.ZERO; walker.facing = v[2]; hero.heading = v[2]; yaw = 0.0; pitch = v[3]; distance = v[4]; await _frames(8, 0, 0, false); await _save(folder, v[0] + "_" + "abc"[i])
	Scenery.look = {}; s.show_look()

func _still() -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5: advance(0, 0, 0, false, 1.0 / 60); await get_tree().process_frame

func _frames(n: int, fwd: float, side: float, channel: bool, missile := false) -> void:
	for i in n:
		RenderingServer.render_loop_enabled = i > n - 5; _fight(channel, missile, 1.0 / 60); advance(fwd, side, 0, false, 1.0 / 60); await get_tree().process_frame

func _save(folder: String, file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, file])
	print("%s: %d thousand triangles, %d draws" % [file, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
