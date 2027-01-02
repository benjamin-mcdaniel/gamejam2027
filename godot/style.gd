class_name Style
extends RefCounted
## One look for every window: dark oak, a double gold line, clear text. Made by code, no pictures.

const DARK := Color(0.085, 0.070, 0.060, 0.965)
const SLOT := Color(0.135, 0.112, 0.095)
const GOLD := Color(0.72, 0.55, 0.28)
const DIM := Color(0.40, 0.31, 0.19)
const TEXT := Color(0.93, 0.88, 0.78)
const SOFT := Color(0.68, 0.62, 0.53)
static var _fonts := {}

static func font(n: String) -> Font:
	if not _fonts.has(n): _fonts[n] = load("res://font/%s.woff2" % n)
	return _fonts[n]

static func box(c: Color, pad: int, edge: Color, wide: int, round_ := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_content_margin_all(pad); s.border_color = edge; s.set_border_width_all(wide); s.set_corner_radius_all(round_); return s

## A window: outer dark edge, gold line, and a thin inner line drawn on top.
static func window(p: PanelContainer, pad := 20) -> void:
	var s := box(DARK, pad, GOLD, 2, 5); s.shadow_color = Color(0, 0, 0, 0.55); s.shadow_size = 14; p.add_theme_stylebox_override("panel", s)
	p.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, p.size).grow(-6); p.draw_rect(r, DIM, false, 1.0)
		for c: Vector2 in [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]: p.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 0), c + Vector2(0, 7), c + Vector2(-7, 0)]), GOLD); p.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -3), c + Vector2(3, 0), c + Vector2(0, 3), c + Vector2(-3, 0)]), DARK))

static func text(t: String, size_ := 18, c := TEXT, f := "alegreya") -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", font(f)); l.add_theme_font_size_override("font_size", size_); l.add_theme_color_override("font_color", c); return l

static func title(t: String) -> Label: return text(t, 30, Color(0.92, 0.76, 0.46), "grenze")

static func rule() -> Control:
	var c := Control.new(); c.custom_minimum_size.y = 9; c.draw.connect(func() -> void: c.draw_line(Vector2(0, 4), Vector2(c.size.x, 4), DIM, 1.0); var m := Vector2(c.size.x / 2, 4); c.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -4), m + Vector2(6, 0), m + Vector2(0, 4), m + Vector2(-6, 0)]), GOLD)); return c

static func button(t: String) -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_override("font", font("alegreya-bold")); b.add_theme_font_size_override("font_size", 18); b.add_theme_color_override("font_color", TEXT); b.add_theme_color_override("font_hover_color", Color(1, 0.86, 0.55))
	b.add_theme_stylebox_override("normal", box(Color(0.20, 0.155, 0.12), 8, DIM, 1)); b.add_theme_stylebox_override("hover", box(Color(0.28, 0.205, 0.14), 8, GOLD, 1)); b.add_theme_stylebox_override("pressed", box(Color(0.14, 0.11, 0.09), 8, GOLD, 1)); return b
