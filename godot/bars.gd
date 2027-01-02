class_name Bars
extends Control
## Health and mana at the bottom of the screen, a red edge when you are hit, and the words when you fall or win.

var me: Fighter
var total := 0
var beaten := 0
var who := "orcs"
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
	_words.add_theme_font_size_override("font_size", 40); _words.set_anchors_and_offsets_preset(Control.PRESET_CENTER); _words.anchor_top = 0.24; _words.anchor_bottom = 0.24; _count.add_theme_font_size_override("font_size", 18); _count.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); _count.offset_top = -156; _count.offset_bottom = -132

func say(t: String) -> void: _words.text = t
func no_mana() -> void: _dry = 1.0

func _process(dt: float) -> void:
	if me == null: return
	if me.health < _last - 0.01: _red = minf(1.0, _red + (_last - me.health) * 0.06)
	_last = me.health; _red = maxf(0.0, _red - dt * 1.6); _dry = maxf(0.0, _dry - dt * 2.5); _show_health = move_toward(_show_health, me.health, dt * 60.0)
	_count.text = "%d of %d %s beaten" % [beaten, total, who] if total > 0 and beaten > 0 else ""; queue_redraw()

func _bar(y: float, part: float, ghost: float, c: Color, wide: float, high: float, gear: float, now: float, most: float, beside: String) -> void:
	var x := size.x / 2 - wide / 2; var r := Rect2(x, y, wide, high); draw_rect(r.grow(3), Color(0.10, 0.07, 0.05, 0.85)); draw_rect(r, Color(0.17, 0.14, 0.13, 0.9))
	if ghost > part: draw_rect(Rect2(x, y, wide * ghost, high), Color(0.95, 0.85, 0.7, 0.8))
	draw_rect(Rect2(x, y, wide * part, high), c); draw_rect(Rect2(x, y, wide * part, high * 0.35), Color(1, 1, 1, 0.14)); draw_rect(r.grow(3), Color(0.62, 0.48, 0.28), false, 2.0)
	# The end of the bar that you owe to what you wear is marked in gold.
	var f := Style.font("alegreya-bold")
	if gear > 0.0:
		var g := Rect2(x + wide * (1.0 - gear), y, wide * gear, high); draw_rect(g, Color(1.0, 0.78, 0.30, 0.30)); draw_line(g.position, g.position + Vector2(0, high), Color(1.0, 0.85, 0.5), 2.0); draw_rect(g.grow(1), Color(1.0, 0.82, 0.42), false, 1.0)
		draw_string_outline(f, Vector2(x + wide + 10, y + high - 3), "+%d worn" % roundi(gear * most), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0, 0, 0, 0.8)); draw_string(f, Vector2(x + wide + 10, y + high - 3), "+%d worn" % roundi(gear * most), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.85, 0.5))
	var t := "%d / %d" % [roundi(now), roundi(most)]; draw_string_outline(f, Vector2(x, y + high - 3), t, HORIZONTAL_ALIGNMENT_CENTER, wide, 14, 4, Color(0, 0, 0, 0.7)); draw_string(f, Vector2(x, y + high - 3), t, HORIZONTAL_ALIGNMENT_CENTER, wide, 14, Color(1, 0.96, 0.88))
	if beside != "": draw_string_outline(f, Vector2(x - 330, y + high - 2), beside, HORIZONTAL_ALIGNMENT_RIGHT, 320, 15, 5, Color(0, 0, 0, 0.8)); draw_string(f, Vector2(x - 330, y + high - 2), beside, HORIZONTAL_ALIGNMENT_RIGHT, 320, 15, Color(0.75, 0.88, 1.0))

## Five spells with their key, how long you wait, and red when mana is short.
func _spells() -> void:
	const COLORS: Array[Color] = [Color(0.35, 0.95, 0.80), Color(1.0, 0.50, 0.16), Color(0.60, 0.86, 1.0), Color(0.72, 0.56, 1.0), Color(1.0, 0.84, 0.48), Color(0.66, 0.40, 1.0), Color(0.66, 0.76, 1.0)]; var f := Style.font("alegreya-bold")
	for at_ in 5:
		var i := Fighter.slots[at_]; var r := Rect2(size.x / 2 - 142 + at_ * 58, size.y - 128, 52, 52); var c := COLORS[i]; var m := r.get_center(); var no := me.ready_for(i); draw_rect(r.grow(2), Color(0.10, 0.07, 0.05, 0.9)); draw_rect(r, Color(0.16, 0.13, 0.13, 0.92).lerp(c, 0.12))
		match i:
			0: for k in 3: var p := m + Vector2.from_angle(k * TAU / 3 - 0.5) * 10; draw_circle(p, 5.5, Color(c, 0.35)); draw_circle(p, 3, c); draw_arc(m, 15, k * TAU / 3, k * TAU / 3 + 1.1, 8, Color(c, 0.6), 2.0, true)
			1: for k in 4: draw_circle(m + Vector2(-9 + k * 5, 9 - k * 4), 3.5 + k * 2.2, c.lerp(Color(1, 0.9, 0.5), k / 3.5))
			2: for k in 6: var d := Vector2.from_angle(k * TAU / 6); draw_line(m, m + d * 17, c, 2.5, true); draw_line(m + d * 10, m + d.rotated(0.5) * 15, c, 2.0, true); draw_line(m + d * 10, m + d.rotated(-0.5) * 15, c, 2.0, true)
			3: for k in 3: draw_circle(m + Vector2(-13 + k * 12, 0), 3.0 + k * 2.5, Color(c, 0.35 + k * 0.3)); draw_line(m + Vector2(-17, 11), m + Vector2(13, 11), Color(c, 0.6), 2.0, true)
			4: draw_line(m + Vector2(0, -19), m + Vector2(0, 8), c, 4.0, true); draw_arc(m + Vector2(0, 9), 13, PI, TAU, 16, c, 3.0, true); draw_circle(m + Vector2(0, -12), 5, Color(1, 1, 0.9))
			5: draw_circle(m, 14, Color(c, 0.4)); draw_circle(m, 10, Color(0.03, 0.0, 0.06)); draw_arc(m, 17, 0.4, 2.6, 14, c, 2.5, true); draw_arc(m, 17, 3.6, 5.8, 14, c, 2.5, true)
			6: draw_polyline(PackedVector2Array([m + Vector2(7, -18), m + Vector2(-5, -2), m + Vector2(5, 1), m + Vector2(-7, 18)]), c, 4.0, true); draw_line(m + Vector2(5, 1), m + Vector2(16, 9), Color(c, 0.6), 2.0, true)
		if me.cool[i] > 0.0:
			var k: float = clampf(me.cool[i] / maxf(0.01, Fighter.SPELLS[i][2]), 0, 1); draw_rect(Rect2(r.position + Vector2(0, r.size.y * (1.0 - k)), Vector2(r.size.x, r.size.y * k)), Color(0, 0, 0, 0.68)); draw_string(f, m + Vector2(-20, 8), str(ceili(me.cool[i])), HORIZONTAL_ALIGNMENT_CENTER, 40, 24, Color.WHITE)
		elif no == "mana": draw_rect(r, Color(0.45, 0.05, 0.05, 0.5))
		draw_rect(r.grow(2), Color(0.62, 0.48, 0.28), false, 2.0); draw_string_outline(f, r.position + Vector2(4, 16), str(at_ + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(0, 0, 0, 0.8)); draw_string(f, r.position + Vector2(4, 16), str(at_ + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.95, 0.8))

func _draw() -> void:
	if me == null: return
	if me.poison > 0.0 or me.slow > 0.0: draw_string_outline(Style.font("alegreya-bold"), Vector2(size.x / 2 + 160, size.y - 96), "  ".join((["Poisoned"] if me.poison > 0.0 else []) + (["Slowed"] if me.slow > 0.0 else [])), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color(0, 0, 0, 0.8)); draw_string(Style.font("alegreya-bold"), Vector2(size.x / 2 + 160, size.y - 96), "  ".join((["Poisoned"] if me.poison > 0.0 else []) + (["Slowed"] if me.slow > 0.0 else [])), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.75, 0.95, 0.45) if me.poison > 0.0 else Color(0.65, 0.85, 1.0))
	_spells(); var wide := minf(420.0, size.x * 0.4)
	_bar(size.y - 66, me.health / me.most_health(), _show_health / me.most_health(), Color(0.72, 0.16, 0.13).lerp(Color(0.42, 0.62, 0.12), minf(1.0, me.poison)), wide, 20, me.mods.get("health", 0) / me.most_health(), me.health, me.most_health(), "")
	_bar(size.y - 38, me.mana / me.most_mana(), 0.0, Color(0.20, 0.48, 0.82).lerp(Color(0.9, 0.9, 1.0), _dry), wide, 15, me.mods.get("mana", 0) / me.most_mana(), me.mana, me.most_mana(), "+%.1f a second" % me.mana_back() + (", %.1f from what you wear" % (me.mana_back() - me.mana_back() / (1.0 + me.mods.flow / 100.0)) if me.mods.get("flow", 0) > 0 else ""))
	if big > 0.0: draw_arc(Vector2(size.x / 2, size.y * 0.40), 26, -PI / 2, -PI / 2 + TAU * big, 40, Color(1.0, 0.85, 0.5) if big >= 1.0 else Color(0.5, 0.95, 1.0), 4.0, true)
	var edge := maxf(_red, 0.45 * clampf(1.0 - me.health / (me.most_health() * 0.35), 0, 1)) * 0.6
	if edge > 0.01:
		for k in 14: var d := k * 9.0; draw_rect(Rect2(d, d, size.x - d * 2, size.y - d * 2), Color(0.65, 0.05, 0.03, edge * (1.0 - k / 14.0)), false, 9.0)
