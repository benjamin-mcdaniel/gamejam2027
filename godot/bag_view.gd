class_name BagView
extends PanelContainer
## The bag: what you wear on the left, 24 slots on the right, gold below. Point at something to read about it, click to use it.

signal used
var bag: Bag
var me: Fighter
var _icons := {}
var _worn := {}
var _slots: Array[Button] = []
var _count := Style.text("", 17, Style.SOFT)
var _gold := Style.text("", 20, Color(0.98, 0.80, 0.36), "alegreya-bold")
var _food := Style.text("", 17, Style.SOFT)
var _sums := Style.text("", 16, Style.SOFT)
var _find := LineEdit.new()
var _tip := PanelContainer.new()
var _tips := VBoxContainer.new()
const PLACES := {"main": "Main hand", "off": "Off hand", "ring": "Finger", "charm": "Neck"}

func setup(b: Bag, f: Fighter) -> void:
	bag = b; me = f; hide(); Style.window(self, 22); set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT); grow_horizontal = Control.GROW_DIRECTION_BEGIN; grow_vertical = Control.GROW_DIRECTION_BOTH; position.x -= 60
	for k: String in Loot.KINDS: _icons[k] = _icon(k)
	var col := VBoxContainer.new(); col.add_theme_constant_override("separation", 10); add_child(col)
	var top := HBoxContainer.new(); top.add_theme_constant_override("separation", 14); col.add_child(top); top.add_child(Style.title("Bag")); _count.size_flags_vertical = Control.SIZE_SHRINK_CENTER; top.add_child(_count)
	var gap := Control.new(); gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(gap)
	_find.placeholder_text = "Search"; _find.custom_minimum_size = Vector2(150, 0); _find.add_theme_font_override("font", Style.font("alegreya")); _find.add_theme_font_size_override("font_size", 17); _find.add_theme_stylebox_override("normal", Style.box(Style.SLOT, 7, Style.DIM, 1)); _find.add_theme_stylebox_override("focus", Style.box(Style.SLOT, 7, Style.GOLD, 1)); _find.text_changed.connect(func(_t: String) -> void: _fill()); top.add_child(_find)
	var tidy := Style.button("Sort"); tidy.pressed.connect(func() -> void: bag.sort(); used.emit()); top.add_child(tidy); col.add_child(Style.rule())
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 22); col.add_child(row); var left := VBoxContainer.new(); left.add_theme_constant_override("separation", 8); row.add_child(left)
	for w: String in PLACES:
		var line := HBoxContainer.new(); line.add_theme_constant_override("separation", 10); left.add_child(line); var s := _slot(66); line.add_child(s); var l := Style.text(PLACES[w], 16, Style.SOFT); l.custom_minimum_size = Vector2(150, 0); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_vertical = Control.SIZE_SHRINK_CENTER; line.add_child(l); _worn[w] = [s, l]
		s.pressed.connect(func() -> void: if bag.put_away(w): used.emit(); _hide_tip()); s.mouse_entered.connect(func() -> void: _show_tip(bag.get(w), s, "Click to put it away")); s.mouse_exited.connect(_hide_tip)
	var grid := GridContainer.new(); grid.columns = 6; grid.add_theme_constant_override("h_separation", 5); grid.add_theme_constant_override("v_separation", 5); row.add_child(grid)
	for i in Bag.SIZE: var s := _slot(66); grid.add_child(s); _slots.append(s); s.pressed.connect(func() -> void: if bag.use(i): used.emit(); _hide_tip()); s.mouse_entered.connect(func() -> void: _show_tip(bag.slots[i], s, "Click to use it, right click to refine")); s.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and not bag.refine(i).is_empty(): used.emit(); _hide_tip()); s.mouse_exited.connect(_hide_tip)
	col.add_child(Style.rule()); var low := HBoxContainer.new(); low.add_theme_constant_override("separation", 14); col.add_child(low); low.add_child(_gold); _sums.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _sums.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _sums.size_flags_vertical = Control.SIZE_SHRINK_CENTER; low.add_child(_sums)
	_food.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; col.add_child(_food)
	var melt := Style.button("Refine worn and fine things"); melt.pressed.connect(func() -> void: bag.refine_all(1); used.emit()); low.add_child(melt)
	Style.window(_tip, 14); _tip.top_level = true; _tip.mouse_filter = Control.MOUSE_FILTER_IGNORE; _tip.hide(); _tips.add_theme_constant_override("separation", 2); _tip.add_child(_tips); add_child(_tip); bag.changed.connect(_fill); visibility_changed.connect(_hide_tip); _fill()

func _hide_tip() -> void: _tip.hide()

## Name, what it does, its numbers, and the difference to what you wear now.
func _show_tip(item: String, by: Control, hint: String) -> void:
	for c in _tips.get_children(): _tips.remove_child(c); c.queue_free()
	if item == "": _tip.hide(); return
	var add := func(t: String, size_: int, c: Color, f := "alegreya") -> void:
		var l := Style.text(t, size_, c, f); l.custom_minimum_size.x = 290; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _tips.add_child(l)
	var k := Loot.kind(item); var rare := Loot.rarity(item); add.call(Loot.title(item), 22, Loot.COLOR[rare], "grenze"); add.call("%s   %s" % [Loot.RARITY[rare], Loot.KINDS[k].slot], 15, Style.SOFT)
	if Loot.KINDS[k].does != "": add.call(Loot.KINDS[k].does, 17, Style.TEXT)
	for t in Loot.lines(item): add.call(t, 17, Color(0.55, 0.88, 0.50))
	if not item in bag.worn():
		var place := "ring" if k == "ring" else "charm" if k == "charm" else "off" if k == "shield" else "main"; var now: String = bag.get(place)
		if now != "":
			_tips.add_child(Style.rule()); add.call("Instead of " + Loot.title(now), 15, Style.SOFT); var a := Loot.stats(item); var b := Loot.stats(now); var all := a.duplicate(); all.merge(b)
			for s: String in all: var d: int = a.get(s, 0) - b.get(s, 0); if d != 0: add.call((Loot.STATS[s][0] as String).replace("+%d", "%+d") % d, 16, Color(0.55, 0.88, 0.50) if d > 0 else Color(0.95, 0.45, 0.38))
	var into := Bag.yields(item) if "|" in item else {}; add.call("%s%s" % ["Refines into %s.  " % " and ".join(into.keys().map(func(q: String) -> String: return "%d %s" % [into[q], q])) if into else "", hint], 15, Style.SOFT); _tip.reset_size(); _tip.show()
	await get_tree().process_frame
	_tip.reset_size(); var r := by.get_global_rect(); _tip.global_position = Vector2(get_global_rect().position.x - _tip.size.x - 10, clampf(r.position.y - 20, 8, get_viewport_rect().size.y - _tip.size.y - 8))

func _paint(b: Button, item: String, dim := false) -> void:
	var c: Color = Style.DIM if item == "" else Loot.COLOR[Loot.rarity(item)]; b.icon = null if item == "" else _icons[Loot.kind(item)]; b.modulate.a = 0.25 if dim else 1.0
	b.add_theme_stylebox_override("normal", Style.box(Style.SLOT.lerp(c, 0.0 if item == "" else 0.10), 5, c.darkened(0.15), 1 if item == "" else 2)); b.add_theme_stylebox_override("hover", Style.box(Style.SLOT.lerp(c, 0.25), 5, c.lightened(0.25), 2))

func _fill() -> void:
	var t := _find.text.to_lower().strip_edges()
	for i in Bag.SIZE: var it := bag.slots[i]; _paint(_slots[i], it, t != "" and not (it != "" and (Loot.title(it) + " " + Loot.RARITY[Loot.rarity(it)] + " " + " ".join(Loot.lines(it))).to_lower().contains(t)))
	for w: String in PLACES:
		var it: String = bag.get(w); _paint(_worn[w][0], it, w == "off" and bag.main != "" and Bag.hands_for(bag.main) == "both"); _worn[w][1].text = PLACES[w] if it == "" else Loot.title(it); _worn[w][1].add_theme_color_override("font_color", Style.SOFT if it == "" else Loot.COLOR[Loot.rarity(it)])
	_count.text = "%d of %d free" % [bag.room(), Bag.SIZE]; _gold.text = "%d gold" % bag.gold; var s := Loot.sum(bag.worn()); var parts := []
	for k: String in s: parts.append((Loot.STATS[k][0] as String) % s[k])
	var have := []; for k: String in bag.food: if bag.food[k] > 0: have.append("%d %s" % [bag.food[k], Layout.PICK[k]])
	_food.text = "%d magic dust   %d gems   %d wood\nFood: " % [bag.stuff.dust, bag.stuff.gem, bag.stuff.wood] + ""  + (", ".join(have) + ".  Q to eat" if have else "none yet. Pick berries, roots and herbs with E")
	_sums.text = "" if parts.is_empty() else "%d bonuses worn" % parts.size(); _sums.tooltip_text = "\n".join(parts)

func _slot(k: int) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(k, k); b.expand_icon = true; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.focus_mode = Control.FOCUS_NONE; b.add_theme_stylebox_override("pressed", Style.box(Style.DARK, 5, Style.GOLD, 2)); return b

func _icon(item: String) -> Texture2D:
	var v := SubViewport.new(); v.size = Vector2i(128, 128); v.transparent_bg = true; v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(v)
	var n := Gear.make(item); v.add_child(n); var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; v.add_child(cam); cam.position = Vector3(0, 0, 3); cam.size = {"staff": 1.7, "sword": 1.05, "shield": 0.8, "ring": 0.34, "charm": 0.42}.get(item, 0.45)
	if item in ["staff", "sword"]: n.rotation.z = -0.75; n.position = Vector3(-0.12, -0.12, 0) if item == "staff" else Vector3(-0.2, -0.2, 0)
	elif item == "shield": n.rotation.y = 0.3
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-35, 30, 0); sun.light_energy = 1.5; v.add_child(sun); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.7, 0.7, 0.8); e.environment.ambient_light_energy = 0.7; v.add_child(e); return v.get_texture()
