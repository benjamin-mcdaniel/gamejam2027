extends Node3D
## Engine test: hills, a lake to swim in and World of Warcraft style movement.

## Where you are: land, number, danger from 0 to 2, and for a cave the place it opens in.
static var place := {"kind": "hideout", "seed": 1, "danger": 0}
static var emptied := {}        ## Chests already opened, by place.
static var _trip := 0
static var _first := true
var land := _open_land()
var table := PanelContainer.new()
var _leaving := 0.0
var _said_done := false
var _name := ""

static func _open_land() -> Land:
	if _first:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("shots="): place = {"kind": "forest", "seed": 7, "danger": 0}
		for a in OS.get_cmdline_user_args():
			if a.begins_with("land="): place.kind = a.substr(5)
			if a.begins_with("seed="): place.seed = int(a.substr(5))
	return Land.new(place.seed, place.kind)
var aim := Vector3.ZERO
var dot := Label.new()
var cover := ColorRect.new()
var walker: Walker
var hero := Hero.new()
var crowd := Crowd.new()
var nova := Nova.new()
var bolts := Bolts.new()
var spells := Spells.new()
var breaks := Breaks.new()
var dust := Dust.new()
var counter := Counter.new()
var shot := Vector3.ZERO     ## Where a missile goes: also into the sky or under water.
var waves := Waves.new()
var spoils := Spoils.new()
var _swings := 0
var me := Fighter.new()
var bars := Bars.new()
var _told := ""       ## A short message above the spells.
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
var _scratch := 0.0
var _foes := 0            ## Raiders after you and close.
var yaw := 0.0
var pitch := 0.24
var distance := 7.0
var mouse_speed := 1.0
var lock_camera := true
var auto_run := false
var mount_pressed := false
var panel := PanelContainer.new()
static var bag := Bag.new()   ## Comes along from map to map.
var bag_view := BagView.new()
var prompt := Label.new()
var camp: Camp

func _ready() -> void:
	set_process(false); _interface(); await _tell_load(0.05)
	var scenery := Scenery.new(); add_child(scenery); move_child(scenery, 0); scenery.at_step.connect(func(k: float) -> void: _bar.value = k * 0.7); await scenery.build(land); camp = scenery.camp; _name = Recipe.of(land.kind).name
	walker = Walker.new(land); walker.facing = -0.5
	if place.has("at"): walker.pos = place.at; walker.facing = place.turn
	crowd.danger = place.danger; bars.who = Crowd.NAMES.get(land.kind, "enemies"); add_child(crowd); crowd.setup(land); add_child(nova); add_child(bolts); bolts.setup(land, crowd); add_child(spells); spells.setup(land, crowd, bolts); add_child(dust); add_child(breaks); breaks.setup(land, crowd, dust, spoils); breaks.heard.connect(func(n: String, p: Vector3, loud: float) -> void: sounds.at(n, p, loud, 0.07)); spells.breaks = breaks; bolts.hit_thing = breaks.shot
	if land.kind == "cave": var lamp := OmniLight3D.new(); lamp.light_color = Color(1.0, 0.82, 0.58); lamp.light_energy = 1.5; lamp.omni_range = 19.0; lamp.omni_attenuation = 1.2; lamp.position = Vector3(0, 2.6, 0); hero.add_child(lamp)
	add_child(hero); camera.fov = 62; camera.far = 900; add_child(camera); camera.make_current(); add_child(sounds)
	bag.changed.connect(_wear); if _first and (OS.get_cmdline_user_args().size() > 0 or not bag.restore()): bag.add("staff"); bag.use(0)
	_first = false; _wear(); add_child(spoils); spoils.setup(land); spoils.gold.connect(func(n: int) -> void: bag.gold += n; sounds.play("coin", 0.4, 0.05)); add_child(waves); waves.setup(land, crowd)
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
	# Everything that can first appear in a fight: all loot, its light, puffs, the black hole, logs.
	for i in 7: spoils.drop(ahead + Vector3(i - 3, 0, 1), "%s|%d|1" % [Loot.KINDS.keys()[i], i % 5])
	spoils.scatter(ahead, 9.0); dust.puff(ahead, 4, 1.0, Color.WHITE); dust.leaves(ahead, 4, 1.0, Color.WHITE); dust.step(0.01); breaks.wood(ahead, 2); spells._dark.position = ahead; spells._dark.show(); waves.cast(ahead, 0.0, 0.0, 0.0, 0.0, Color.WHITE)
	for i in 10: nova.show_all(ahead); hero._halo.set_shader_parameter("strength", 1.0); hero.halo.show(); hero.hold(["staff", "sword", "ember"][i % 3], ["", "shield", "frost"][i % 3]); crowd.show_some(); spells._dome(ahead, 2.0, 1.0, Color.WHITE); spells.step(0.01); bolts.burst(ahead, Color.WHITE); crowd.step(walker.pos, 0.001); bolts.step(0.001); await _tell_load(0.72 + i * 0.008)
	show.queue_free(); var spots := []
	for g in scenery.layout.groves: spots.append(Vector3(g.x, land.surface(g.x, g.y) + 4.0, g.y))
	for o in land.rooms: spots.append(Vector3(o.x, land.surface(o.x, o.y) + 4.0, o.y))
	if spots.is_empty(): spots.append(walker.pos + Vector3.UP * 4.0)
	for i in 1 if testing else spots.size():
		for k in 2: camera.position = spots[i]; camera.rotation = Vector3(-0.1, k * PI, 0); await get_tree().process_frame
		_bar.value = 0.8 + 0.19 * i / spots.size()
	for d in spoils.items.duplicate(): spoils.take(d)
	spoils._coins.clear(); dust.step(9.0); for l in breaks.logs: l.node.queue_free()
	breaks.logs.clear(); spells._dark.hide(); waves.list.clear(); waves.step(0.0)
	crowd.clear(); nova.rest(); bolts.step(9.0); spells.step(9.0); crowd.settle(scenery.layout); for t in scenery.breakable: breaks.add(t)
	for k: Camp in [camp] + scenery.dens: for t in k.props: breaks.add(t)
	_mark_chests(scenery); bolts.prey = scenery.sky; scenery.sky.dropped.connect(func(what: String, p: Vector3) -> void: bag.pick(what); _say("%s, you have %d" % [what.capitalize(), bag.food[what]]); sounds.play("take", 0.6))
	_raiders = crowd.count; hero.pose.lift = 0.0; hero.hold(Loot.kind(bag.main), Loot.kind(bag.off)); _back = distance; advance(0, 0, 0, false, 0.016); cover.hide(); set_process(true)

func _interface() -> void:
	var ui := CanvasLayer.new(); add_child(ui)
	counter.crowd = crowd; ui.add_child(counter)
	dot.text = "·"; dot.add_theme_font_size_override("font_size", 44); dot.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7)); dot.add_theme_constant_override("outline_size", 6); dot.modulate.a = 0.75; dot.set_anchors_preset(Control.PRESET_CENTER_TOP); dot.anchor_top = 0.40; dot.anchor_bottom = 0.40; dot.grow_horizontal = Control.GROW_DIRECTION_BOTH; dot.grow_vertical = Control.GROW_DIRECTION_BOTH; ui.add_child(dot)
	for a in OS.get_cmdline_user_args(): if a == "clean": ui.hide()
	var help := Label.new(); help.text = "Esc   controls and settings"
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); help.position += Vector2(20, -20); ui.add_child(help)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); prompt.position.y -= 190; prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH; ui.add_child(prompt)
	ui.add_child(bars); bars.setup(me)
	bag_view.setup(bag, me); bag_view.used.connect(func() -> void: sounds.play("click", 0.5)); ui.add_child(bag_view)
	for l: Label in [help, prompt]: l.add_theme_font_size_override("font_size", 18); l.add_theme_constant_override("outline_size", 6); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	Style.window(panel, 24); var box := VBoxContainer.new(); box.custom_minimum_size.x = 560; box.add_theme_constant_override("separation", 9); panel.add_child(box); box.add_child(Style.title("Scryer")); box.add_child(Style.rule())
	var home := VBoxContainer.new(); home.add_theme_constant_override("separation", 9); var keys := GridContainer.new(); keys.columns = 4; keys.add_theme_constant_override("h_separation", 14); keys.add_theme_constant_override("v_separation", 5); var book := VBoxContainer.new(); book.add_theme_constant_override("separation", 7)
	for p: Control in [home, keys, book]: box.add_child(p); p.visible = p == home
	for k: Array in KEYS: keys.add_child(Style.text(k[0], 17, Color(0.92, 0.76, 0.46), "alegreya-bold")); keys.add_child(Style.text(k[1], 17))
	book.add_child(Style.text("Choose the spell for each number key.", 17, Style.SOFT))
	for i in 5:
		var line := HBoxContainer.new(); line.add_theme_constant_override("separation", 8); book.add_child(line); var l := Style.text(str(i + 1), 20, Color(0.92, 0.76, 0.46), "alegreya-bold"); l.custom_minimum_size.x = 30; line.add_child(l); var n := Style.button(""); n.custom_minimum_size.x = 250; line.add_child(n); var does := Style.text("", 16, Style.SOFT); line.add_child(does); _book.append([n, does])
		n.pressed.connect(func() -> void: _next_spell(i, 1)); n.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT: _next_spell(i, -1))
	_fill_book(); box.add_child(Style.rule()); var all := box; box = home
	var here := Style.text("%s%s" % [Recipe.of(land.kind).name, "" if land.kind == "hideout" else " number %d. The same number always makes the same place." % place.seed], 16, Style.SOFT); box.add_child(here)
	var slide := func(t: String, low: float, high: float, now: float, put: Callable) -> void:
		var line := HBoxContainer.new(); box.add_child(line); var l := Style.text(t, 17); l.custom_minimum_size.x = 150; line.add_child(l); var s := HSlider.new(); s.min_value = low; s.max_value = high; s.step = 0.05; s.value = now; s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; s.value_changed.connect(put); line.add_child(s)
	slide.call("Mouse speed", 0.2, 3.0, 1.0, func(v: float) -> void: mouse_speed = v); slide.call("Music", 0.0, 1.0, Sounds.music, func(v: float) -> void: Sounds.music = v); slide.call("Sounds", 0.0, 1.0, Sounds.effects, func(v: float) -> void: Sounds.effects = v)
	var follow := CheckBox.new(); follow.text = "Lock camera behind you when you move"; follow.focus_mode = Control.FOCUS_NONE; follow.add_theme_font_override("font", Style.font("alegreya")); follow.add_theme_font_size_override("font_size", 17); follow.add_theme_color_override("font_color", Style.TEXT); follow.button_pressed = true; follow.toggled.connect(func(v: bool) -> void: lock_camera = v); box.add_child(follow); box.add_child(Style.rule())
	var end := HBoxContainer.new(); end.add_theme_constant_override("separation", 8); all.add_child(end); var page := func(p: Control) -> void: for q: Control in [home, keys, book]: q.visible = q == (home if p.visible else p); panel.reset_size()
	for k: Array in [["Back", func() -> void: panel.hide(); _mouse()], ["Keys", page.bind(keys)], ["Spells", page.bind(book)], ["Quit", func() -> void: get_tree().quit()]]: var b := Style.button(k[0]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.pressed.connect(k[1]); end.add_child(b)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER); panel.grow_horizontal = Control.GROW_DIRECTION_BOTH; panel.grow_vertical = Control.GROW_DIRECTION_BOTH; panel.hide(); ui.add_child(panel); _build_table(ui)
	cover.color = Color(0.05, 0.07, 0.09); cover.set_anchors_preset(Control.PRESET_FULL_RECT); ui.add_child(cover); var wait := Label.new(); wait.text = Recipe.of(land.kind).name; wait.add_theme_font_size_override("font_size", 34); wait.set_anchors_and_offsets_preset(Control.PRESET_CENTER); wait.grow_horizontal = Control.GROW_DIRECTION_BOTH; cover.add_child(wait); _bar.show_percentage = false; _bar.max_value = 1.0; _bar.custom_minimum_size = Vector2(420, 10); _bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER); _bar.grow_horizontal = Control.GROW_DIRECTION_BOTH; _bar.offset_top = 46; _bar.offset_bottom = 56; cover.add_child(_bar)

const KEYS := [["W S", "Run, step back"], ["A D", "Sidestep"], ["Mouse", "Turn and aim"], ["Left button", "Attack. Hold to build up"], ["Right button", "Hold to block"], ["1 to 5", "Cast a spell"], ["G", "Hold for Starfall"], ["Space", "Jump"], ["F", "Levitate, costs mana"], ["E", "Use, pick, open"], ["H", "Hold to go home"], ["Q", "Eat"], ["B or I", "Bag"], ["R or middle", "Keep running"], ["Alt", "Only look around"], ["Wheel", "Zoom"], ["F3", "Numbers on or off"], ["T", "Test: 500 more enemies"], ["V", "Test: two ways to strafe"]]
const DOES := ["Seven motes that find their target", "Bursts and breaks things", "Slows everyone around you", "A jump through space", "Hold it. Flattens everything", "Pulls enemies and trees into the sky", "Leaps to seven enemies"]
var _book := []

## Goes to the next spell for a key. A spell that already lies on another key trades places.
func _next_spell(key: int, way: int) -> void:
	var now := Fighter.slots[key]; var want := posmod(now + way, Fighter.SPELLS.size()); var other := Fighter.slots.find(want)
	if other >= 0: Fighter.slots[other] = now
	Fighter.slots[key] = want; sounds.play("click", 0.5); _fill_book()

func _fill_book() -> void: for i in 5: _book[i][0].text = Fighter.SPELLS[Fighter.slots[i]][0]; _book[i][1].text = DOES[Fighter.slots[i]]

func _travel(to: Dictionary) -> void:
	set_process(false); cover.show(); place = to
	if OS.get_cmdline_user_args().is_empty(): bag.save()
	await get_tree().process_frame; await get_tree().process_frame; get_tree().reload_current_scene()

func _notification(what: int) -> void: if what == NOTIFICATION_WM_CLOSE_REQUEST and OS.get_cmdline_user_args().is_empty(): bag.save()

func _key_of(i: int) -> String: return "%s|%d|%d" % [place.kind, place.seed, i]
func _mark_chests(s: Scenery) -> void:
	for i in s.dens.size(): var u: Dictionary = s.dens[i].uses[0]; u.key = _key_of(i); if emptied.has(u.key): u.taken = true; for n: Node3D in u.shine: n.hide()
	for i in camp.uses.size(): var u: Dictionary = camp.uses[i]; if not u.has("go"): u.key = _key_of(100 + i); if emptied.has(u.key): u.taken = true; for n: Node3D in u.get("shine", []): n.hide()

## The scrying table: pick a land, how dangerous, and a number (D-116).
func _build_table(ui: CanvasLayer) -> void:
	Style.window(table, 18); var box := VBoxContainer.new(); box.add_theme_constant_override("separation", 7); table.add_child(box); box.add_child(Style.title("Scrying table")); var pick := {"kind": "forest", "danger": 0}; var number := SpinBox.new(); number.min_value = 1; number.max_value = 999999; number.value = randi_range(1, 999); var hint := Style.text("", 16, Style.SOFT)
	var lands := HBoxContainer.new(); lands.add_theme_constant_override("separation", 6); box.add_child(lands); box.add_child(hint); var harm := HBoxContainer.new(); harm.add_theme_constant_override("separation", 6); box.add_child(harm); var show_ := func() -> void:
		hint.text = Recipe.of(pick.kind).hint; for i in Recipe.PICK.size(): lands.get_child(i).modulate = Color.WHITE if Recipe.PICK[i] == pick.kind else Color(0.6, 0.6, 0.6)
		for i in 3: harm.get_child(i).modulate = Color.WHITE if i == pick.danger else Color(0.6, 0.6, 0.6)
	for k: String in Recipe.PICK: var b := Style.button(Recipe.of(k).name); b.custom_minimum_size.x = 130; b.pressed.connect(func() -> void: pick.kind = k; show_.call(); sounds.play("click", 0.5)); lands.add_child(b)
	for i in 3: var b := Style.button(["Calm", "Dangerous, more loot", "Deadly, most loot"][i]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.pressed.connect(func() -> void: pick.danger = i; show_.call(); sounds.play("click", 0.5)); harm.add_child(b)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 6); box.add_child(row); row.add_child(Style.text("Number", 17)); row.add_child(number); var any := Style.button("Another"); any.pressed.connect(func() -> void: number.value = randi_range(1, 999999)); row.add_child(any)
	var go := Style.button("Open the portal"); go.size_flags_horizontal = Control.SIZE_EXPAND_FILL; row.add_child(go); go.pressed.connect(func() -> void:
		_gate = {"kind": pick.kind, "seed": int(number.value), "danger": pick.danger}; (camp as Keep).portal.show(); table.hide(); _mouse(); sounds.play("rise", 0.8); _say("The portal is open. Walk into it", 4.0))
	show_.call(); table.set_anchors_and_offsets_preset(Control.PRESET_CENTER); table.grow_horizontal = Control.GROW_DIRECTION_BOTH; table.grow_vertical = Control.GROW_DIRECTION_BOTH; table.hide(); ui.add_child(table)
var _gate := {}

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_F: mount_pressed = true
			KEY_T: var had := crowd.count; crowd.add(500, walker.pos); _raiders += crowd.count - had
			KEY_R: auto_run = not auto_run
			KEY_V: Hero.turn_to_side = not Hero.turn_to_side; _told = "Strafe: %s" % ("B, turn the body" if Hero.turn_to_side else "A, sidestep"); _tell = 4.0
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5: if not _busy() and Fighter.slots[e.physical_keycode - KEY_1] != Fighter.STAR: _cast(Fighter.slots[e.physical_keycode - KEY_1])
			KEY_F3: counter.visible = not counter.visible
			KEY_Q: if not _busy(): _eat()
			KEY_W, KEY_S, KEY_UP, KEY_DOWN: auto_run = false
			KEY_E:
				if me.dead(): _stand_up()
				else: _use()
			KEY_B, KEY_I: if not panel.visible: bag_view.visible = not bag_view.visible; _mouse()
			KEY_ESCAPE:
				if table.visible: table.hide()
				elif bag_view.visible: bag_view.hide()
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
		if Input.is_physical_key_pressed(KEY_ALT) or me.dead(): yaw -= e.screen_relative.x * k
		else: walker.facing += yaw - e.screen_relative.x * k; yaw = 0.0
		pitch = clampf(pitch + e.screen_relative.y * k, -1.15, 1.3)

func _busy() -> bool: return panel.visible or bag_view.visible or table.visible

## The pointer shows only while a menu is open.
func _mouse() -> void: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _busy() else Input.MOUSE_MODE_CAPTURED

func _near() -> Dictionary:
	for d in spoils.items: if walker.pos.distance_to(d.at) < 2.4: return {"text": "Take the %s" % Loot.title(d.item), "spoil": d, "color": Loot.COLOR[Loot.rarity(d.item)]}
	for n in (get_child(0) as Scenery).dens: if n.uses[0].at.distance_to(walker.pos) < n.uses[0].reach and not n.uses[0].taken: return n.uses[0]
	for u: Dictionary in camp.uses: if not u.taken and walker.pos.distance_to(u.at) < u.get("reach", 2.9): return u
	for f: Dictionary in (get_child(0) as Scenery).layout.forage: if not f.taken and absf(f.at.x - walker.pos.x) < 2.3 and absf(f.at.z - walker.pos.z) < 2.3 and not walker.mounted: return {"text": "Pick the " + Layout.PICK[f.kind], "plant": f}
	return {}

func _luck() -> float: return me.mods.get("luck", 0) + Recipe.DANGER[place.danger][2]

func _say(t: String, time := 2.0) -> void: _told = t; _tell = time

func _eat() -> void:
	if me.dead(): return
	var what := bag.eat(me.health < me.most_health() - 1.0, me.mana < me.most_mana() * 0.7)
	if what == "": _say("Nothing to eat. Pick berries, roots and herbs with E" if bag.food.values().max() in [null, 0] else "You are not hungry", 3.0); return
	me.eat(what); _say("You eat %s" % Layout.PICK[what]); sounds.play("munch", 0.7)

func _cast(i: int) -> void:
	var no := me.ready_for(i)
	if no == "mana": bars.no_mana(); _say("Not enough mana"); return
	if no != "" or _charging or me.blocking: return
	var hand := walker.pos + Vector3.UP * 1.75 + Vector3(-sin(walker.facing), 0, -cos(walker.facing)) * 0.7
	match i:
		0: bolts.cast(7)
		1: spells.fireball(hand, shot if shot.y > aim.y + 3.0 else aim, me.damage(Fighter.FIRE))
		2: spells.frost(walker.pos + Vector3.UP * 0.3, me.damage(Fighter.FROST))
		3: var way := walker.vel.normalized() if walker.vel.length() > 1.0 else Vector2(-sin(walker.facing), -cos(walker.facing)); if spells.blink(walker, way) == 0.0: _say("No room to blink"); return
		5: spells.black_hole(aim)
		6: spells.lightning(hand, shot if shot.distance_to(walker.pos) < 60.0 else aim, me.damage(Fighter.CHAIN))
	me.cast(i); if i != 3: hero.cast()

func _use() -> void:
	var u := _near()
	if u.is_empty() or _busy(): return
	if u.has("plant"): u.plant.taken = true; u.plant.node.hide(); bag.pick(u.plant.kind); _say("%s, you have %d" % [(Layout.PICK[u.plant.kind] as String).capitalize(), bag.food[u.plant.kind]]); sounds.play("pluck", 0.7); return
	if u.has("spoil"):
		if not bag.add(u.spoil.item): _told = "Your bag is full"; _tell = 2.5; return
		_told = Loot.title(u.spoil.item); _tell = 2.0; spoils.take(u.spoil); sounds.play("take", 0.7); return
	match u.get("go", ""):
		"table": table.show(); _mouse(); return
		"store": var n := bag.put_home(); (camp as Keep).show_wealth(); _say("%d things put away" % n if n > 0 else "You brought nothing", 3.0); sounds.play("coin", 0.8); return
		"in": _travel({"kind": "cave", "seed": place.seed, "danger": place.danger, "back": {"kind": place.kind, "seed": place.seed, "danger": place.danger, "at": walker.pos, "turn": walker.facing + PI}}); return
		"out": _travel(place.get("back", {"kind": "hideout", "seed": 1, "danger": 0})); return
	emptied[u.get("key", "")] = true; u.taken = true; sounds.play("take", 0.7); for s: Node3D in u.get("shine", []): s.hide()
	for g: String in u.gives: bag.add(g)
	if u.has("show"): u.show.hide()
	if u.has("chest"):
		var many := 6 if u.has("rich") else 3; spoils.scatter(u.at, (120.0 if u.has("rich") else 40.0) * (1.0 + _luck() / 100.0)); for k in many: spoils.drop(u.at + Vector3(sin(k * TAU / many), 0, cos(k * TAU / many)) * 2.3, Loot.roll(spoils.rng, 1.0))
		return
	bag_view.show(); _mouse()

## Hold H to go home. In the hideout, step into the portal to leave.
func _ways(dt: float) -> void:
	if land.kind == "hideout":
		var p := (camp as Keep).portal; if p.visible and Vector2(walker.pos.x - p.position.x, walker.pos.z - p.position.z).length() < 1.5: sounds.play("blink", 0.9); _travel(_gate)
		return
	_leaving = _leaving + dt if Input.is_physical_key_pressed(KEY_H) and not _busy() else 0.0; if _leaving > 0.0: bars.big = minf(1.0, _leaving / 1.3)
	if _leaving > 1.3: _leaving = -99.0; sounds.play("blink", 0.9); _travel({"kind": "hideout", "seed": 1, "danger": 0})
	if crowd.boss_down and not _said_done: _said_done = true; sounds.play("win", 0.8); _say("The lord has fallen. Hold H to go home", 8.0)

func _process(dt: float) -> void:
	var on := func(k: Key) -> float: return 1.0 if Input.is_physical_key_pressed(k) and not _busy() and not me.dead() else 0.0
	var u := _near(); _tell -= dt; prompt.modulate = u.get("color", Color.WHITE); prompt.text = _told if _tell > 0.0 else "" if u.is_empty() or _busy() else "E   " + u.text
	var fwd: float = clampf(on.call(KEY_W) + on.call(KEY_UP) + float(auto_run), 0, 1) - maxf(on.call(KEY_S), on.call(KEY_DOWN))
	var side: float = on.call(KEY_D) - on.call(KEY_A)
	var star := Fighter.slots.find(Fighter.STAR); me.blocking = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not me.dead() and not walker.swimming; hero.block = me.blocking; walker.guard = (0.55 if me.blocking else 1.0) * (0.6 if me.slow > 0.0 else 1.0)
	_fight(on.call(KEY_G) + (on.call((KEY_1 + star) as Key) if star >= 0 else 0.0) > 0, Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not me.blocking, dt)
	var sky: SkyLife = (get_child(0) as Scenery).sky; sky.you = walker.pos
	if sky.splash != Vector3.INF: sounds.at("splash", sky.splash, 1.3); sky.splash = Vector3.INF
	_ways(dt); _foes = crowd.after(walker.pos); sounds.step(walker, _foes, nova.power if _charging else 0.0, me.dead(), dt)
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
	breaks.area(walker.pos + Vector3.UP + ahead * 1.7, 1.1, me.damage(30.0))
	# The blade's magic flies on. Every third swing sends three.
	if me.mana < 3.0: bars.no_mana(); return
	me.mana -= 3.0; var c := Color(0.45, 0.85, 1.0); var from := walker.pos + Vector3.UP * 1.2 + ahead * 1.2; var tilt := 0.45 if _swings % 2 else -0.45
	if _swings % 3: waves.cast(from, walker.facing, 0.0, tilt, me.damage(22.0), c, 0.10)
	else: for k in 3: waves.cast(from, walker.facing, (k - 1) * 0.30, [0.9, 0.0, -0.9][k], me.damage(22.0), c, 0.10 + absf(k - 1) * 0.06)

func _color() -> Color: return {"ember": Color(1.0, 0.45, 0.12), "frost": Color(0.55, 0.85, 1.0)}.get(Loot.kind(bag.main), Color(0.25, 1.0, 0.75))

func _fight(channel: bool, missile: bool, dt: float) -> void:
	# The spell lands where you look: the first ground along the line through the dot.
	var size_ := get_viewport().get_visible_rect().size; var from := camera.project_ray_origin(Vector2(size_.x * 0.5, size_.y * 0.40)); var ray := camera.project_ray_normal(Vector2(size_.x * 0.5, size_.y * 0.40)); aim = Vector3.INF; shot = from + ray * 95.0
	for i in range(1, 90):
		var p := from + ray * i * 1.4; var flat := Vector2(p.x - walker.pos.x, p.z - walker.pos.z).length()
		if flat > 80.0 or p.y < maxf(land.rough(p.x, p.z), Land.WATER): aim = Vector3(p.x, maxf(land.rough(p.x, p.z), Land.WATER), p.z); break
	if aim == Vector3.INF: aim = walker.pos
	for i in range(1, 160): var p := from + ray * i * 0.6; if p.y < land.rough(p.x, p.z): shot = p; break
	# Right on a raider? Then the missile goes there, not to the ground behind him.
	var mark := shot
	if missile: for i in range(4, 50): var who := crowd.nearest(from + ray * i * 1.6, 1.8); if who >= 0: mark = crowd.at[who] + Vector3.UP * 1.1; break
	if missile and mark == shot and bolts.prey: for i in range(3, 50): var k := bolts.prey.near(from + ray * i * 1.9, 1.2 + i * 0.05); if k.x >= 0: mark = bolts.prey.at_(k); break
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
	if r > 0.0: crowd.blast(nova.position, r); breaks.area(nova.position + Vector3.UP, r * 0.8, 400.0); dust.puff(nova.position, 26, r * 0.5, Color(0.5, 0.45, 0.38), 2.4); sounds.at("boom", nova.position + Vector3.UP * 2.0, 2.2)
	spells.step(dt); for h: Array in spells.heard: sounds.at(h[0], h[1], h[2])
	spells.heard.clear(); bolts.step(dt); crowd.hunting = not me.dead(); crowd.step(walker.pos, minf(dt, 0.1))
	if crowd.blows > 0:
		me.hit(crowd.pain * Recipe.DANGER[place.danger][1]); for g in crowd.gifts: me.suffer(g)
		if not me.blocking: _pain += crowd.pain * Recipe.DANGER[place.danger][1]
		if me.blocking: sounds.play("strike", 0.6, 0.12); bolts.burst(walker.pos + Vector3.UP * 1.3 + Vector3(-sin(walker.facing), 0, -cos(walker.facing)) * 0.6, _color(), 5)
		sounds.play("hurt", 0.55, 0.35)
		if walker.mounted and _pain > me.most_health() * 0.25: walker.mounted = false; _pain = 0.0
		if me.dead(): bars.say("You have fallen\nE   stand up again"); auto_run = false; sounds.play("fall", 0.8, 2.0)
	_pain = maxf(0.0, _pain - me.most_health() * 0.05 * dt)
	waves.step(dt); spoils.step(walker.pos, dt); dust.step(dt)
	for w in waves.list: if w.t > 0.0 and w.get("cut", 9.0) > 1.2: w.cut = 0.0; breaks.area(w.at, 1.5, w.damage)
	for w in waves.list: w.cut = w.get("cut", 9.0) + Waves.SPEED * dt
	var wood := breaks.step(walker.pos, dt)
	if wood > 0: bag.store("wood", wood); _say("%d wood, you have %d" % [wood, bag.stuff.wood]); sounds.play("pluck", 0.6)
	if walker.grounded and not walker.mounted and walker.vel.length() > 1.0 and land.thorns(walker.pos.x, walker.pos.z): me.hit(3.0 * dt); _scratch += dt; if _scratch > 0.9: _scratch = 0.0; sounds.play("rustle", 0.5)
	for d: Dictionary in spoils.under(walker.pos):
		if bag.add(d.item): _say(Loot.title(d.item)); spoils.take(d); sounds.play("take", 0.7)
		else: d.full = true; _say("Your bag is full")
	for p: Vector3 in waves.landed: sounds.at("hit", p, 0.7, 0.05)
	waves.landed.clear()
	for c: Array in crowd.cries:
		if c[0] == "die": spoils.fall(c[1], _luck())
	for c: Array in crowd.cries: sounds.at(c[0], c[1], {"die": 0.7, "yell": 1.5, "strike": 0.5, "shoot": 0.9}[c[0]], {"die": 0.07, "yell": 0.4, "strike": 0.11, "shoot": 0.06}[c[0]])
	for p: Vector3 in bolts.landed: sounds.at("hit", p, 0.8, 0.045)
	crowd.cries.clear(); bolts.landed.clear()
	me.defeated(crowd.beaten - _seen); _seen = crowd.beaten; bars.beaten = crowd.beaten; bars.total = _raiders
	if _raiders > 0 and crowd.count == 0 and not me.dead():
		bars.say("This place is yours\nHold H to go home"); if not _won: _won = true; sounds.play("win", 0.8)
	elif not me.dead(): bars.say("")

func advance(fwd: float, side: float, turn: float, jump: bool, dt: float) -> void:
	var parts := maxi(1, ceili(dt * 60)); var from := walker.pos; var hard := 0.0
	if mount_pressed and not walker.mounted and me.mana < Fighter.FLOAT_LEAST: mount_pressed = false; bars.no_mana()
	for i in parts: walker.step(fwd, side, turn, jump, mount_pressed and i == 0, minf(dt, 0.25) / parts); hard = maxf(hard, walker.landed)
	hero.land(hard); hero.fight = _foes > 0
	mount_pressed = false
	hero.show_as(walker, fwd, side, dt, _charging, me.dead(), Vector2(yaw, pitch - 0.2))
	if (fwd != 0 or side != 0) and lock_camera and not Input.is_physical_key_pressed(KEY_ALT): yaw *= exp(-16.0 * dt)
	_touch = lerpf(_touch, hero.sink(), 1.0 - exp(-22.0 * dt)); var head := walker.pos + Vector3.UP * (1.7 - _touch * 0.75); var a := walker.facing + yaw
	var tip := maxf(pitch, -0.10); var out := Vector3(sin(a) * cos(tip), sin(tip), cos(a) * cos(tip)); var room := _room(head, out)
	# The camera slides in and out. Only the ground and huge rocks stop it. Trees, bushes and small rocks in the way melt instead.
	_back = lerpf(_back, room, 1.0 - exp(-(9.0 if room < _back else 2.5) * dt)); var eye := head + out * _back
	var floor_ := maxf(land.surface(eye.x, eye.z), Land.WATER) + 0.3; _raise = lerpf(_raise, maxf(0.0, floor_ - eye.y), 1.0 - exp(-16.0 * dt)); eye.y = maxf(eye.y + _raise, floor_ - 0.12)
	camera.position = eye; RenderingServer.global_shader_parameter_set("hero_at", head)
	camera.look_at(head); camera.rotate_object_local(Vector3.RIGHT, tip - pitch)

## How far back there is room for the camera, exact to a few inches, so it never moves in steps.
func _room(head: Vector3, out: Vector3) -> float:
	var clear := func(d: float) -> bool:
		var p := head + out * d
		if p.y < maxf(land.surface(p.x, p.z), Land.WATER) + 0.3: return false
		if land.kind == "cave" and p.y > land.ceiling(p.x, p.z) - 0.4: return false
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
	set_process(false)
	for a in OS.get_cmdline_user_args(): if a == "only=place": await _views(folder); get_tree().quit(); return
	# A round trip through every kind of place, as a player would make it.
	for a in OS.get_cmdline_user_args(): if a == "only=trip":
		_trip += 1; var t := 0; var slow := 0; await _still(); await _save(folder, "trip%d_%s" % [_trip, land.kind]); RenderingServer.render_loop_enabled = false
		for i in 240: var u := Time.get_ticks_usec(); _fight(i % 60 > 50, i % 3 > 0, 1.0 / 60); _ways(1.0 / 60); advance(1, 0, 0.1, false, 1.0 / 60); var took := Time.get_ticks_usec() - u; t += took; slow = maxi(slow, took); await get_tree().process_frame
		print("trip %d %s seed %d: %d enemies, %.1f ms a step, slowest %.1f, at %s, %d gold at home, bag %s" % [_trip, land.kind, place.seed, crowd.count, t / 240000.0, slow / 1000.0, walker.pos.round(), Bag.hoard.gold, bag.main]); bag.gold += 10
		match _trip:
			1, 5: _gate = {"kind": "plains" if _trip == 1 else "cursed", "seed": 9, "danger": 1}; (camp as Keep).portal.show(); var p := (camp as Keep).portal.position; walker.pos = Vector3(p.x, 7, p.z); _ways(0.016)
			2: for u: Dictionary in camp.uses: if u.get("go", "") == "in": walker.pos = u.at; _use(); break
			3: for u: Dictionary in camp.uses: if u.get("go", "") == "out": walker.pos = u.at; _use(); break
			4: _travel({"kind": "hideout", "seed": 1, "danger": 0})
			6: get_tree().quit()
		return
	var plan := (get_child(0) as Scenery).layout; var c := camp.position; var near := func(kind: String) -> Vector3:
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
	if "feel" in only.split(","): await _feel(folder)
	if "lineup" in only.split(","):
		crowd.clear(); crowd.bands.clear(); walker.pos = Vector3(0, land.surface(0, 4), 4); walker.facing = -0.6; lock_camera = false; var old := land.kind
		for w: String in ["forest", "plains", "cursed"]:
			land.kind = w; var mob := Crowd.new(); add_child(mob); mob.setup(land); mob.hunting = false; var ahead := Vector3(-sin(-0.6), 0, -cos(-0.6)); var across := ahead.cross(Vector3.UP)
			for k in 7: var p := walker.pos + ahead * 6.0 + across * (k * 1.7 - 5.0); p.y = land.rough(p.x, p.z); mob.put(p, -1, 0, [0, 1, 2, 3, 0, 1, 2][k]); mob.eye[k] = Vector2(walker.pos.x, walker.pos.z); mob.seen[k] = 1.0
			for i in 50:
				for k in 7: mob.doing[k] = Crowd.IDLE if k < 4 else Crowd.STRIKE; mob._hold[k] = 9.0; mob.cold[k] = 0.0; mob.at[k].y = land.rough(mob.at[k].x, mob.at[k].z); mob.cycle[k] = 0.55 if k >= 4 else mob.cycle[k]; mob.seen[k] = 1.0 if k != 3 or i < 0 else 0.45
				mob.step(walker.pos, 1.0 / 60)
			yaw = 0.0; pitch = 0.12; distance = 2.5; _back = 2.5; hero.hide(); await _still(); await _save(folder, "line_" + w); mob.queue_free(); hero.show()
		land.kind = old
	if only == "" or "nature" in only.split(","): await _nature(folder)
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

## A few views of whatever land this is.
func _views(folder: String) -> void:
	lock_camera = false; walker.mounted = false; var plan: Layout = (get_child(0) as Scenery).layout; var n := land.kind
	var go := func(name_: String, p: Vector2, to: Vector2, tilt: float, far: float) -> void: walker.pos = Vector3(p.x, land.surface(p.x, p.y), p.y); walker.vel = Vector2.ZERO; walker.rise = 0.0; walker.grounded = true; walker.facing = atan2(p.x - to.x, p.y - to.y); hero.heading = walker.facing; yaw = 0.0; pitch = tilt; distance = far; _back = far; _raise = 0.0; await _still(); await _save(folder, n + "_" + name_)
	await go.call("start", Vector2(0, 4), Vector2(3, -12), 0.22, 7.0)
	if n == "hideout":
		await go.call("hut", Vector2(-3, 3), Vector2(-10, -6), 0.22, 6.0); Bag.hoard = {"gold": 900, "wood": 140, "gem": 40, "dust": 160}; (camp as Keep).show_wealth(); (camp as Keep).portal.show(); await go.call("piles", Vector2(1, 7), Vector2(6.5, 3), 0.3, 6.0); await go.call("portal", Vector2(4, 2), Vector2(9.5, -6.5), 0.18, 6.0)
		await go.call("view", Vector2(-16, 14), Vector2(-90, 60), 0.10, 7.0); table.show(); await _still(); await _save(folder, n + "_table"); table.hide()
	for i in plan.dens.size():
		var d: Dictionary = plan.dens[i]; var a := Vector2.from_angle(d.turn)
		if d.has("keep"): await go.call("tower", d.gate + a * 26.0, d.at, 0.06, 8.0); await go.call("yard", d.gate + a * 1.0, d.at, 0.25, 6.0)
		elif i == 2: await go.call("camp", d.at + a * 15.0, d.at, 0.25, 7.0)
	if plan.mouth != Vector2.INF: var out := Vector2(sin(plan.mouth_turn), cos(plan.mouth_turn)); await go.call("mouth", plan.mouth + out * 13.0, plan.mouth, 0.15, 6.0)
	if plan.crystals.size() > 4: var c: Vector3 = plan.crystals[4].at; var r := land.rooms[1]; await go.call("crystal", Vector2(c.x, c.z).lerp(Vector2(r.x, r.y), 0.25) if false else Vector2(r.x, r.y) + (Vector2(c.x, c.z) - Vector2(r.x, r.y)).limit_length(r.z * 0.4), Vector2(c.x, c.z), 0.15, 6.0)
	for g in plan.groves.slice(0, 1): await go.call("woods", Vector2(g.x, g.y) * (1.0 - (g.z + 8.0) / Vector2(g.x, g.y).length()), Vector2(g.x, g.y), 0.12, 7.0)

## Breaking things, blocking, the new spells and the menus.
func _feel(folder: String) -> void:
	var s: Scenery = get_child(0); var plan := s.layout; walker.mounted = false; lock_camera = false; crowd.clear(); crowd.bands.clear()
	var go := func(p: Vector2, to: Vector2, tilt: float, far: float) -> void: walker.pos = Vector3(p.x, land.surface(p.x, p.y), p.y); walker.vel = Vector2.ZERO; walker.rise = 0.0; walker.grounded = true; walker.facing = atan2(p.x - to.x, p.y - to.y); hero.heading = walker.facing; yaw = 0.0; pitch = tilt; distance = far; _back = far; await _still()
	var den: Dictionary = plan.dens[1]; var f: Vector2 = den.fires[0]; await go.call(f + Vector2(2, 4), f, 0.25, 4.0); await _save(folder, "fire")
	var c: Vector2 = den.chest; await go.call(c + (den.at - c).normalized() * 9.0, c, 0.25, 6.0); await _save(folder, "chest")
	breaks.area(Vector3(c.x, land.height(c.x, c.y) + 0.5, c.y), 1.5, 90.0); await _frames(14, 0, 0, false); await _save(folder, "smash"); await _frames(90, 0, 0, false); await _save(folder, "rubble")
	var tree := {}; var least := 99; var side := Vector2.ZERO
	for t: Dictionary in s.breakable:
		if t.kind != "tree" or t.hp < 75.0 or t.trunk > 1.3 or t.trunk < 0.3 or Vector2(t.at.x, t.at.z).length() > 120.0: continue
		for k in 8: var o := Vector2(t.at.x, t.at.z) + Vector2.from_angle(k * TAU / 8) * 15.0; var n := 0; for q in 9: var e := o.lerp(Vector2(t.at.x, t.at.z), q / 11.0 - 0.3); n += land.solids_near(e.x, e.y).filter(func(z: Vector3) -> bool: return Vector2(z.x, z.y).distance_to(e) < 4.0).size() + int(absf(land.height(e.x, e.y) - t.at.y) > 2.5); if n < least: least = n; tree = t; side = o
	var at := Vector2(tree.at.x, tree.at.z); var cross := (side - at).orthogonal().normalized(); await go.call(side, at, 0.30, 12.0); print("tree ", tree.at, " at ", walker.pos, " ", tree.mesh, tree.size if tree.has("size") else tree.high, " refs ", tree.refs.size()); breaks.harm(tree, 500.0, Vector3(cross.x, 0, cross.y)); await _frames(85, 0, 0, false); await _save(folder, "fell1"); await _frames(50, 0, 0, false); await _save(folder, "fell2"); await _frames(110, 0, 0, false); await _save(folder, "stump")
	await go.call(side, at, 0.0, 8.0); for k in 30: crowd.put(Vector3(at.x + sin(k) * 7.0, land.height(at.x, at.y), at.y + cos(k) * 7.0))
	spells.black_hole(Vector3(at.x, land.height(at.x, at.y), at.y)); pitch = -0.25; await _frames(100, 0, 0, false); await _save(folder, "hole"); await _frames(190, 0, 0, false); crowd.clear()
	await go.call(Vector2(0, 4), Vector2(3, 0), 0.22, 7.0); for k in 12: crowd.put(walker.pos + Vector3(-sin(walker.facing), 0, -cos(walker.facing)).rotated(Vector3.UP, k * 0.11 - 0.6) * (12.0 + k % 5))
	crowd.step(walker.pos, 0.01); spells.lightning(walker.pos + Vector3.UP * 1.7, crowd.at[3], 10.0); await _frames(6, 0, 0, false); await _save(folder, "zap"); crowd.clear()
	for k in 5: spoils.drop(walker.pos + Vector3(-sin(walker.facing), 0, -cos(walker.facing)).rotated(Vector3.UP, k * 0.3 - 0.6) * 5.5, ["ring|1|5", "sword|2|7", "ember|3|4", "shield|4|9", "charm|2|2"][k])
	await _frames(8, 0, 0, false); await _save(folder, "drops"); for d in spoils.items.duplicate(): spoils.take(d)
	pitch = -0.7; await _frames(6, 0, 0, false); await _save(folder, "sky")
	bag.main = "sword|2|7"; bag.off = "shield|2|9"; bag.ring = "ring|2|16"; bag.changed.emit(); me.hit(20)
	for v: Array in [["guard0", 0, 0.0, false], ["guard1", 30, 0.0, true], ["guard2", 22, 0.0, false], ["guard3", 30, 1.3, true], ["guard4", 22, -1.2, false]]:
		walker.facing = -0.6; hero.heading = -0.6; yaw = PI + v[2]; pitch = 0.1; distance = 3.0; _back = 3.0; hero.block = v[3]; for i in 34: RenderingServer.render_loop_enabled = i > 29; advance(0, 0, 0, v[1] == 22 and i == 12, 1.0 / 60); await get_tree().process_frame
		await _save(folder, v[0])
	hero.block = false; bag.stuff = {"dust": 14, "gem": 2, "wood": 31}; bag.pick("fish"); bag.add("ring|1|9"); bag.changed.emit(); panel.show()
	for p in 3: await _still(); await _save(folder, "page%d" % p); if p < 2: (panel.get_child(0).get_child(-1).get_child(p + 1) as Button).pressed.emit()
	panel.hide(); bag_view.show(); await _still(); await _save(folder, "bag2"); bag_view.hide()

## The river, its crossings, the snow, the plants and the number keys.
func _nature(folder: String) -> void:
	var s: Scenery = get_child(0); var plan := s.layout; walker.mounted = false; lock_camera = false
	var look := func(name_: String, p: Vector2, to: Vector2, tilt: float, far: float) -> void:
		walker.pos = Vector3(p.x, land.surface(p.x, p.y), p.y); walker.vel = Vector2.ZERO; walker.rise = 0.0; walker.facing = atan2(p.x - to.x, p.y - to.y); hero.heading = walker.facing; yaw = 0.0; pitch = tilt; distance = far; _back = far; await _still(); await _save(folder, name_)
	var n := land.river.size(); var f: Vector3 = land.fords[land.fords.size() / 2]; var over := Vector2.from_angle(f.z).orthogonal(); await look.call("ford", Vector2(f.x, f.y) + over * 11, Vector2(f.x, f.y), 0.30, 7.0)
	await look.call("river", land.river[n / 2] + (land.river[n / 2 + 2] - land.river[n / 2]).normalized().orthogonal() * 10.0, land.river[n / 2 - 14], 0.30, 8.0); await look.call("fall", land.river[9], land.river[0], 0.12, 9.0)
	var high := Vector2.ZERO; var best := -99.0
	for i in 4000: var q := Vector2(sin(i * 1.7), cos(i * 2.3)) * 165.0; var h := land.height(q.x, q.y); var v := h - absf(h - land.snow - 8.0) * 3.0 + land.normal(q.x, q.y).y * 20.0; if v > best and land.edge_at(q.x, q.y) < Land.SOFT: best = v; high = q
	await look.call("snow", high, high * 2.0, 0.16, 8.0); await look.call("snowdown", high, Vector2.ZERO, 0.30, 8.0)
	for k in 6:
		var at := Vector2.INF; var most := 0
		for i in range(0, plan.flowers.size(), 13): if plan.flowers[i].sort == k: var c := 0; for o: Dictionary in plan.flowers: c += int(o.sort == k and (o.at as Vector3).distance_to(plan.flowers[i].at) < 2.5); if c > most: most = c; at = Vector2(plan.flowers[i].at.x, plan.flowers[i].at.z)
		if at != Vector2.INF: await look.call("flower%d" % k, at + Vector2(1.1, 1.8), at, 0.42, 3.2)
	for k: String in Layout.PICK: for g: Dictionary in plan.forage: if g.kind == k: await look.call("pick_" + k, Vector2(g.at.x + 1.1, g.at.z + 2.0), Vector2(g.at.x, g.at.z), 0.42, 3.4); break
	await look.call("crop", Vector2(plan.crops[0].x, plan.crops[0].y) * 0.86 + Vector2(4, 4), Vector2(plan.crops[0].x, plan.crops[0].y), 0.2, 8.0)
	for i in 4:
		me.stand_up(); walker.pos = Vector3(0, land.surface(0, 4), 4); walker.facing = -0.6; hero.heading = -0.6; pitch = 0.22; distance = 7.0; await _frames(20, 0, 0, false); if i < 3: for k in 14: crowd.put(walker.pos + Vector3(-sin(-0.6), 0, -cos(-0.6)).rotated(Vector3.UP, k * 0.4 - 2.6 if i == 2 else k * 0.05 - 0.3) * (5.0 if i == 2 else 15.0 + k % 4))
		_cast(i); await _frames([34, 30, 14, 6][i], 0, 0, false); await _save(folder, "spell%d" % (i + 1)); if i == 1: await _frames(8, 0, 0, false); await _save(folder, "spell2b")
		crowd.clear()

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
