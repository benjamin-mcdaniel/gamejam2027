class_name Bars
extends Control
## Health and mana at the bottom of the screen, a red edge when you are hit, and the words when you fall or win.

var me: Fighter
var total := 0
var beaten := 0
var big := 0.0        ## How far the big spell is charged.
var _red := 0.0
var _last := 100.0
var _show_health := 100.0
var _words := Label.new()
var _count := Label.new()
var _dry := 0.0

func setup(f: Fighter) -> void:
	me = f; set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	for l: Label in [_words, _count]: l.add_theme_constant_override("outline_size", 8); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8)); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.grow_horizontal = Control.GROW_DIRECTION_BOTH; add_child(l)
	_words.add_theme_font_size_override("font_size", 40); _words.set_anchors_and_offsets_preset(Control.PRESET_CENTER); _words.anchor_top = 0.24; _words.anchor_bottom = 0.24; _count.add_theme_font_size_override("font_size", 18); _count.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); _count.offset_top = -100; _count.offset_bottom = -76

func say(t: String) -> void: _words.text = t
func no_mana() -> void: _dry = 1.0

func _process(dt: float) -> void:
	if me == null: return
	if me.health < _last - 0.01: _red = minf(1.0, _red + (_last - me.health) * 0.06)
	_last = me.health; _red = maxf(0.0, _red - dt * 1.6); _dry = maxf(0.0, _dry - dt * 2.5); _show_health = move_toward(_show_health, me.health, dt * 60.0)
	_count.text = "%d of %d raiders beaten" % [beaten, total] if total > 0 and beaten > 0 else ""; queue_redraw()

func _bar(y: float, part: float, ghost: float, c: Color, wide: float, high: float) -> void:
	var x := size.x / 2 - wide / 2; var r := Rect2(x, y, wide, high); draw_rect(r.grow(3), Color(0.10, 0.07, 0.05, 0.85)); draw_rect(r, Color(0.17, 0.14, 0.13, 0.9))
	if ghost > part: draw_rect(Rect2(x, y, wide * ghost, high), Color(0.95, 0.85, 0.7, 0.8))
	draw_rect(Rect2(x, y, wide * part, high), c); draw_rect(Rect2(x, y, wide * part, high * 0.35), Color(1, 1, 1, 0.14)); draw_rect(r.grow(3), Color(0.62, 0.48, 0.28), false, 2.0)

func _draw() -> void:
	if me == null: return
	var wide := minf(420.0, size.x * 0.4)
	_bar(size.y - 66, me.health / me.most_health(), _show_health / me.most_health(), Color(0.72, 0.16, 0.13), wide, 20)
	_bar(size.y - 36, me.mana / me.most_mana(), 0.0, Color(0.20, 0.48, 0.82).lerp(Color(0.9, 0.9, 1.0), _dry), wide, 13)
	if big > 0.0: draw_arc(Vector2(size.x / 2, size.y * 0.40), 26, -PI / 2, -PI / 2 + TAU * big, 40, Color(1.0, 0.85, 0.5) if big >= 1.0 else Color(0.5, 0.95, 1.0), 4.0, true)
	var edge := maxf(_red, 0.45 * clampf(1.0 - me.health / (me.most_health() * 0.35), 0, 1)) * 0.6
	if edge > 0.01:
		for k in 14: var d := k * 9.0; draw_rect(Rect2(d, d, size.x - d * 2, size.y - d * 2), Color(0.65, 0.05, 0.03, edge * (1.0 - k / 14.0)), false, 9.0)
