class_name BagView
extends PanelContainer
## The bag window: two hands and 24 slots. Click something to hold it or put it away.

var bag: Bag
var _icons := {}
var _hands: Array[Button] = []
var _slots: Array[Button] = []
var _text := Label.new()
const INK := Color(0.16, 0.12, 0.09)

func setup(b: Bag) -> void:
	bag = b; hide(); add_theme_stylebox_override("panel", _box(Color(0.90, 0.84, 0.70), 22, Color(0.36, 0.25, 0.16), 4)); set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT); grow_horizontal = Control.GROW_DIRECTION_BEGIN; grow_vertical = Control.GROW_DIRECTION_BOTH; position.x -= 60
	for item: String in Bag.ITEMS: _icons[item] = _icon(item)
	var col := VBoxContainer.new(); col.add_theme_constant_override("separation", 12); add_child(col); var title := _label("Bag", 30); col.add_child(title); var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 12); col.add_child(row)
	for i in 2:
		var box := VBoxContainer.new(); var s := _slot(104); box.add_child(s); var l := _label(["Main hand", "Off hand"][i], 17); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; box.add_child(l); row.add_child(box); _hands.append(s); s.pressed.connect(func() -> void: bag.put_away(i == 0)); s.mouse_entered.connect(func() -> void: _tell(bag.main if i == 0 else bag.off, "Click to put it away"))
	_text = _label("Click something to hold it", 18); _text.custom_minimum_size = Vector2(200, 0); _text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; row.add_child(_text)
	var grid := GridContainer.new(); grid.columns = 6; grid.add_theme_constant_override("h_separation", 6); grid.add_theme_constant_override("v_separation", 6); col.add_child(grid)
	for i in Bag.SIZE: var s := _slot(70); grid.add_child(s); _slots.append(s); s.pressed.connect(func() -> void: bag.use(i)); s.mouse_entered.connect(func() -> void: _tell(bag.slots[i], "Click to hold it"))
	bag.changed.connect(_fill); _fill()

func _tell(item: String, what: String) -> void: _text.text = "" if item == "" else "%s\n%s\n%s" % [Bag.ITEMS[item].name, Bag.ITEMS[item].note, what]

func _fill() -> void:
	for i in Bag.SIZE: _slots[i].icon = _icons.get(bag.slots[i])
	_hands[0].icon = _icons.get(bag.main); _hands[1].icon = _icons.get(bag.off); _hands[1].modulate = Color(1, 1, 1, 0.4) if bag.main != "" and Bag.ITEMS[bag.main].hands == "both" else Color.WHITE

func _label(t: String, size_: int) -> Label: var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", size_); l.add_theme_color_override("font_color", INK); return l

func _box(c: Color, pad: int, edge: Color, wide: int) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_content_margin_all(pad); s.border_color = edge; s.set_border_width_all(wide); return s

func _slot(k: int) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(k, k); b.expand_icon = true; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", _box(Color(0.78, 0.69, 0.53), 5, Color(0.55, 0.43, 0.29), 2)); b.add_theme_stylebox_override("hover", _box(Color(0.86, 0.77, 0.58), 5, Color(0.55, 0.18, 0.14), 3)); b.add_theme_stylebox_override("pressed", _box(Color(0.70, 0.60, 0.44), 5, Color(0.55, 0.18, 0.14), 3)); return b

func _icon(item: String) -> Texture2D:
	var v := SubViewport.new(); v.size = Vector2i(128, 128); v.transparent_bg = true; v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(v)
	var n := Gear.make(item); v.add_child(n); var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; v.add_child(cam); cam.position = Vector3(0, 0, 3); cam.size = {"staff": 1.7, "sword": 1.05, "shield": 0.8}.get(item, 0.45)
	if item in ["staff", "sword"]: n.rotation.z = -0.75; n.position = Vector3(-0.12, -0.12, 0) if item == "staff" else Vector3(-0.2, -0.2, 0)
	elif item == "shield": n.rotation.y = 0.3
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-35, 30, 0); sun.light_energy = 1.5; v.add_child(sun); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.7, 0.7, 0.8); e.environment.ambient_light_energy = 0.7; v.add_child(e); return v.get_texture()
