class_name Camp
extends Node3D
## An abandoned camp with a small stable. Everything is made by code. Also lists what you can use with E.

var land: Land
var uses: Array[Dictionary] = []   ## at, text, gives, taken.
var plain := Node3D.new()          ## Props made by code.
var _to: Node3D = self
var _s := Shape.new()
var props: Array[Dictionary] = []   ## Things you can smash.
var _keep := false                  ## While true, what is built cannot be smashed.
var _light := OmniLight3D.new()
var _mat := ShaderMaterial.new()
const WOOD := Color(0.40, 0.28, 0.19)
const PALE := Color(0.56, 0.43, 0.29)
const CLOTH := Color(0.70, 0.62, 0.47)
const RED := Color(0.50, 0.17, 0.14)
const STRAW := Color(0.74, 0.60, 0.30)
const IRON := Color(0.42, 0.42, 0.45)

func _init(l: Land, plan: Layout, den := {}) -> void:
	if den.has("empty"): land = l; return
	if not den.is_empty(): _den(l, den); return
	land = l; position = Vector3(plan.camp.x, 0, plan.camp.y); rotation.y = plan.camp_turn
	_mat.shader = load("res://plant.gdshader"); add_child(plain); _to = plain
	_tent(Vector3(-5.2, 0, -2.5), 0.9, RED); _tent(Vector3(-1.2, 0, -6.2), 0.1, CLOTH); _to = self; _stable(Vector3(6.6, 0, -3.2), -0.75)
	_fire(Vector3.ZERO); _to = plain
	_part(Vector3(0.3, 0, 2.5), 1.45, func() -> void: _s._limb(Vector3(-1.2, 0.28, 0), Vector3(1.2, 0.28, 0), 0.28, 0.25, WOOD, 7); _ends(1.2, 0.28, 0.26), 0.9)
	_part(Vector3(-2.5, 0, 0.8), 0.25, func() -> void: _s._limb(Vector3(-0.9, 0.26, 0), Vector3(0.9, 0.26, 0), 0.26, 0.23, WOOD, 7); _ends(0.9, 0.26, 0.24), 0.7)
	_part(Vector3(3.0, 0, 4.9), 0.5, _cart, 1.3)
	_part(Vector3(-3.2, 0, 3.6), 0.4, func() -> void: _crate(Vector3.ZERO, 0.9); _crate(Vector3(1.0, 0, 0.15), 0.7); _crate(Vector3(0.1, 0.9, 0), 0.6), 1.1)
	_part(Vector3(3.1, 0, -5.4), 0.0, func() -> void: _barrel(Vector3.ZERO); _barrel(Vector3(0.75, 0, 0.35)), 0.9)
	_part(Vector3(-5.0, 0, 1.6), -1.2, _rack, 0.7); _use(Vector3(-5.0, 0, 1.6), "Take the sword and shield", ["sword", "shield"]); _show_gear()
	_keep = true; _glow(_part(Vector3(1.8, 0, -2.6), -0.4, _chest, 0.6)); _keep = false; _use(Vector3(1.8, 0, -2.6), "Open the chest", ["ember", "frost"]); uses[-1].shine = _shine
	_to = self
	_part(Vector3(-7.6, 0, 5.2), 0.0, _banner, 0.3); _part(Vector3(7.8, 0, 5.4), 0.0, _banner, 0.3)
	_to = self; _lived_in(plan)
	_light.light_color = Color(1, 0.58, 0.25); _light.omni_range = 8.5; _light.omni_attenuation = 1.4; add_child(_light); _light.position = _floor(Vector3.ZERO) + Vector3.UP * 1.2

## Chips, stumps, firewood and ash where people worked, and a fishing place where the path meets the water.
func _lived_in(plan: Layout) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 9
	for i in 46:
		var a := r.randf() * TAU; var d := r.randf_range(1.5, 10.5); var p := Vector3(cos(a) * d, 0, sin(a) * d); var pale := PALE.lerp(WOOD, r.randf())
		_part(p, r.randf() * TAU, func() -> void: for k in 4: _box(Vector3(r.randfn() * 0.35, 0.02, r.randfn() * 0.35), Vector3(r.randf_range(0.03, 0.11), 0.015, 0.025), pale, Vector3(0, r.randf() * TAU, r.randfn() * 0.2)))
	_part(Vector3(4.6, 0, 1.2), 0.3, func() -> void:
		_s._limb(Vector3(0, -0.2, 0), Vector3(0, 0.55, 0), 0.38, 0.33, WOOD, 9); _s._limb(Vector3(0, 0.55, 0), Vector3(0, 0.56, 0), 0.33, 0.0, PALE, 9); _s._limb(Vector3(0.05, 0.50, 0), Vector3(0.50, 1.15, 0.1), 0.025, 0.025, PALE, 5); _box(Vector3(0.05, 0.60, 0), Vector3(0.05, 0.13, 0.03), IRON, Vector3(0, 0, -0.6))
		for k in 9: _s._limb(Vector3(-0.9 - (k % 3) * 0.24 - (k / 3) * 0.12, 0.13 + (k / 3) * 0.21, -0.45), Vector3(-0.9 - (k % 3) * 0.24 - (k / 3) * 0.12, 0.13 + (k / 3) * 0.21, 0.45), 0.115, 0.11, WOOD if k % 2 else PALE.darkened(0.15), 6), 0.9)
	for p: Vector3 in [Vector3(7.5, 0, 2.6), Vector3(-7.2, 0, -0.6)]: _part(p, 0.5, func() -> void: _s._limb(Vector3(0, -0.2, 0), Vector3(0, 0.35, 0), 0.34, 0.28, WOOD, 8); _s._limb(Vector3(0, 0.35, 0), Vector3(0, 0.36, 0), 0.28, 0.0, PALE, 8), 0.35)
	if plan.trail.is_empty(): return
	var end: Vector2 = plan.trail[-1]; var along: Vector2 = (end - plan.trail[-2]).normalized(); var home := Vector2(position.x, position.z)
	var here := func(fwd: float, aside: float) -> Vector3: var q: Vector2 = end + along * fwd + along.orthogonal() * aside - home; return Vector3(q.x, 0, q.y).rotated(Vector3.UP, -rotation.y)
	var turn := atan2(along.x, along.y) - rotation.y   # Turned this way, +z looks at the water.
	_part(here.call(-1.6, 0.4), turn, func() -> void: _s._limb(Vector3(-0.9, 0.24, 0), Vector3(0.9, 0.24, 0), 0.25, 0.22, WOOD, 7); _ends(0.9, 0.24, 0.23), 0.5)
	_part(here.call(-0.3, -0.6), turn, func() -> void: # Rod on a forked stick, line in the water.
		_s._limb(Vector3(0, -0.3, 0), Vector3(0, 0.62, 0), 0.035, 0.03, WOOD, 5); _s._limb(Vector3(0, 0.6, 0), Vector3(0.1, 0.78, 0), 0.025, 0.02, WOOD, 4); _s._limb(Vector3(0, 0.6, 0), Vector3(-0.1, 0.78, 0), 0.025, 0.02, WOOD, 4)
		_s._limb(Vector3(0, 0.05, -1.0), Vector3(0, 1.25, 1.1), 0.032, 0.02, PALE, 5); _s._limb(Vector3(0, 1.25, 1.1), Vector3(0, 1.75, 2.5), 0.02, 0.008, PALE, 5); _s._limb(Vector3(0, 1.75, 2.5), Vector3(0, -1.2, 3.6), 0.006, 0.006, Color(0.85, 0.85, 0.8), 3))
	_part(here.call(-1.5, -1.0), 0.0, func() -> void: _s._limb(Vector3.ZERO, Vector3(0, 0.36, 0), 0.17, 0.22, PALE, 8); _s._limb(Vector3(0, 0.30, 0), Vector3(0, 0.31, 0), 0.20, 0.0, Color(0.30, 0.45, 0.50), 8); _s._limb(Vector3(0, 0.16, 0), Vector3(0, 0.20, 0), 0.205, 0.21, IRON, 8))
	_part(here.call(-3.6, 2.6), turn + 0.5, func() -> void: # Fish drying on a rack.
		for s: float in [-1.0, 1.0]: _s._limb(Vector3(s * 0.95, -0.3, -0.3), Vector3(s * 0.95, 1.5, 0.05), 0.045, 0.035, WOOD, 5); _s._limb(Vector3(s * 0.95, -0.3, 0.3), Vector3(s * 0.95, 1.5, -0.05), 0.045, 0.035, WOOD, 5)
		_s._limb(Vector3(-1.15, 1.38, 0), Vector3(1.15, 1.38, 0), 0.035, 0.035, PALE, 5)
		for k in 6: var x := -0.75 + k * 0.3; var c := Color(0.62, 0.66, 0.66) if k % 2 else Color(0.66, 0.52, 0.42); _s._limb(Vector3(x, 1.36, 0), Vector3(x, 1.22, 0), 0.008, 0.008, PALE, 3); _s._limb(Vector3(x, 1.24, 0), Vector3(x, 1.05, 0), 0.02, 0.075, c, 5); _s._limb(Vector3(x, 1.05, 0), Vector3(x, 0.74, 0), 0.075, 0.015, c, 5); _s._limb(Vector3(x, 0.76, 0), Vector3(x, 0.66, 0), 0.01, 0.07, c.darkened(0.2), 4), 0.6)
	_part(here.call(-2.2, -3.6), turn + 1.9, func() -> void: # A rowing boat, upside down.
		var rows := []
		for i in 9:
			var x := -1.9 + i * 0.475; var w := 0.72 * sqrt(maxf(0.0, 1.0 - pow(absf(x) / 1.98, 2.6))) + 0.02; var ring := []
			for k in 6: var a := PI * k / 5; ring.append(Vector3(x, 0.03 + sin(a) * (0.30 + w * 0.42), cos(a) * w))
			rows.append(ring)
		for i in 8: for k in 5: _quad(rows[i][k], rows[i + 1][k], rows[i + 1][k + 1], rows[i][k + 1], Vector3(rows[i][k].x, 0, 0), PALE.darkened(0.12) if k % 2 else WOOD)
		_s._limb(Vector3(-1.95, 0.30, 0), Vector3(0, 0.64, 0), 0.035, 0.035, WOOD, 4); _s._limb(Vector3(0, 0.64, 0), Vector3(1.95, 0.30, 0), 0.035, 0.035, WOOD, 4), 1.1)

## A raider camp: fires with logs to sit on, tents, a pile of stolen things with a chest, a rack and a banner.
func _den(l: Land, d: Dictionary) -> void:
	land = l; position = Vector3(d.at.x, 0, d.at.y); _mat.shader = load("res://plant.gdshader"); var here := func(q: Vector2) -> Vector3: return Vector3(q.x - d.at.x, 0, q.y - d.at.y)
	for f: Vector2 in d.fires: _fire(here.call(f))
	for s: Array in d.seats: var way: Vector2 = s[1] - s[0]; _part(here.call(s[0]), atan2(way.x, way.y), func() -> void: _s._limb(Vector3(-0.55, 0.23, -0.05), Vector3(0.55, 0.23, -0.05), 0.24, 0.22, WOOD, 7); _ends(0.55, 0.23, 0.22))
	for k in d.tents.size(): var t: Array = d.tents[k]; var way: Vector2 = t[1] - t[0]; _tent(here.call(t[0]), atan2(way.x, way.y), [RED, CLOTH.darkened(0.25), Color(0.34, 0.28, 0.22)][k % 3])
	var pile: Vector3 = here.call(d.chest); _part(pile, d.turn, func() -> void:
		_crate(Vector3(-0.9, 0, 0.3), 0.85); _crate(Vector3(0.5, 0, 0.75), 0.7); _barrel(Vector3(0.95, 0, -0.35))
		for k in 5: var a := k * 1.3; _s._limb(Vector3(cos(a) * 1.35, 0.02, sin(a) * 1.35), Vector3(cos(a) * 1.35, 0.36, sin(a) * 1.35), 0.26, 0.10, CLOTH.darkened(0.1 * (k % 3)), 6, true)
		for k in 12: var a := k * 2.4; _box(Vector3(cos(a) * (0.5 + k * 0.1), 0.03, sin(a) * (0.5 + k * 0.1)), Vector3(0.05, 0.02, 0.05), Color(0.86, 0.66, 0.26), Vector3(0, a, 0.2)))
	_keep = true; _glow(_part(pile + Vector3(0, 0, -0.1), d.turn + 0.4, _chest)); _keep = false; uses.append({"at": Vector3(d.chest.x, l.height(d.chest.x, d.chest.y), d.chest.y), "shine": _shine, "text": "Open the chest", "gives": [], "chest": true, "taken": false, "reach": 3.6})
	var side := Vector2.from_angle(d.turn + 2.6); _part(here.call(d.at + side * 7.5), d.turn, _rack); _part(here.call(d.at + side * 10.5), d.turn, _banner); _part(here.call(d.at - side.orthogonal() * 10.5), d.turn + 0.6, _banner)

func _show_gear() -> void:
	var n := Node3D.new(); n.position = _floor(Vector3(-5.0, 0, 1.6)); n.rotation.y = -1.2; add_child(n); var a := Gear.make("sword"); a.position = Vector3(-0.35, 0.75, 0.10); a.rotation.z = PI; n.add_child(a); var b := Gear.make("shield"); b.position = Vector3(0.38, 0.85, 0.12); n.add_child(b); uses[-1].show = n

func _floor(p: Vector3) -> Vector3: var q := position + p.rotated(Vector3.UP, rotation.y); return Vector3(p.x, land.height(q.x, q.z), p.z)
func _use(p: Vector3, text: String, gives: Array) -> void:
	var q := position + p.rotated(Vector3.UP, rotation.y); uses.append({"at": Vector3(q.x, land.height(q.x, q.z), q.z), "text": text, "gives": gives, "taken": false})

func _part(p: Vector3, turn: float, build: Callable, solid := 0.0) -> MeshInstance3D:
	_s.st = SurfaceTool.new(); _s.st.begin(Mesh.PRIMITIVE_TRIANGLES); build.call()
	var mi := MeshInstance3D.new(); mi.mesh = _s.st.commit(); mi.material_override = _mat; mi.position = _floor(p); mi.rotation.y = turn; _to.add_child(mi)
	var box := mi.mesh.get_aabb()
	if not _keep and box.size.y > 0.15: var w := position + _floor(p).rotated(Vector3.UP, rotation.y); props.append({"kind": "prop", "node": mi, "at": Vector3(w.x, land.height(w.x, w.z), w.z), "r": clampf(maxf(box.size.x, box.size.z) * 0.42, 0.35, 2.2), "high": box.size.y, "hp": 40.0})
	if solid > 0.0: var q := position + p.rotated(Vector3.UP, rotation.y); land.add_solid(q.x, q.z, solid)
	return mi

func _box(c: Vector3, h: Vector3, col: Color, turn := Vector3.ZERO) -> void:
	var b := Basis.from_euler(turn); var v := []
	for y: float in [-1.0, 1.0]:
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: v.append(c + b * Vector3(q.x * h.x, y * h.y, q.y * h.z))
	for f: Array in [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 6, 7], [3, 2, 1, 0]]: _quad(v[f[0]], v[f[1]], v[f[2]], v[f[3]], c, col)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3, col: Color) -> void:
	if (c - a).cross(b - a).dot((a + c) / 2.0 - inside) > 0.0: _s._tri(a, b, c, col); _s._tri(a, c, d, col)
	else: _s._tri(a, c, b, col); _s._tri(a, d, c, col)

func _ends(x: float, y: float, r: float) -> void:
	for s: float in [-1.0, 1.0]: _s._limb(Vector3(s * x, y, 0), Vector3(s * (x + 0.015), y, 0), r, 0.0, PALE, 7)

func _tent(p: Vector3, turn: float, col: Color) -> void:
	_part(p, turn, func() -> void:
		var w := 1.5; var h := 2.1; var l := 1.9
		for s: float in [-1.0, 1.0]:
			for k in 3: # Cloth sags between the poles.
				var t0 := k / 3.0; var t1 := (k + 1) / 3.0; var p0 := Vector3(s * w * t0, h * (1 - t0) - sin(t0 * PI) * 0.16, 0); var p1 := Vector3(s * w * t1, h * (1 - t1) - sin(t1 * PI) * 0.16, 0); var z := Vector3(0, 0, l)
				_quad(p0 - z, p0 + z, p1 + z, p1 - z, Vector3(0, 0.2, 0), col); _quad(p0 - z, p0 + z, p1 + z, p1 - z, Vector3(s * 9, 9, 0), col.darkened(0.45))
		_s._tri(Vector3(-w, 0, -l), Vector3(w, 0, -l), Vector3(0, h, -l), col.darkened(0.1)); _s._tri(Vector3(w, 0, -l), Vector3(-w, 0, -l), Vector3(0, h, -l), col.darkened(0.45))
		_quad(Vector3(-w, 0, l), Vector3(-w * 0.55, 0, l + 0.35), Vector3(-0.04, h, l), Vector3(-0.05, h, l), Vector3(0, 0, -3), col.lightened(0.08)); _quad(Vector3(w, 0, l), Vector3(w * 0.55, 0, l + 0.35), Vector3(0.04, h, l), Vector3(0.05, h, l), Vector3(0, 0, -3), col.lightened(0.08))
		_s._limb(Vector3(0, -0.3, l), Vector3(0, h + 0.3, l), 0.05, 0.04, WOOD, 5); _s._limb(Vector3(0, -0.3, -l), Vector3(0, h + 0.3, -l), 0.05, 0.04, WOOD, 5); _s._limb(Vector3(0, h, -l - 0.2), Vector3(0, h, l + 0.3), 0.04, 0.04, WOOD, 5)
		_box(Vector3(0, 0.1, -0.2), Vector3(0.45, 0.09, 1.3), Color(0.36, 0.33, 0.28)), 1.5)

func _stable(p: Vector3, turn: float) -> void:
	_part(p, turn, func() -> void:
		for x: float in [-2.6, 0.0, 2.6]: _s._limb(Vector3(x, -0.5, 1.5), Vector3(x, 2.7, 1.5), 0.12, 0.1, WOOD); _s._limb(Vector3(x, -0.5, -1.5), Vector3(x, 2.1, -1.5), 0.12, 0.1, WOOD)
		for i in 9: _box(Vector3(-2.9 + i * 0.725, 2.52 + (i % 2) * 0.03, 0), Vector3(0.35, 0.045, 2.0), PALE if i % 3 else WOOD, Vector3(0.19, 0, 0).rotated(Vector3.UP, 0) * -1)
		for i in 4: _box(Vector3(0, 0.3 + i * 0.47, -1.58), Vector3(2.7, 0.2, 0.05), WOOD if i % 2 else PALE)
		_box(Vector3(0, 0.75, 0), Vector3(0.05, 0.12, 1.5), WOOD); _box(Vector3(0, 1.2, 0), Vector3(0.05, 0.12, 1.5), PALE)
		_box(Vector3(-1.3, 0.35, -1.0), Vector3(0.8, 0.07, 0.3), WOOD); _box(Vector3(-1.3, 0.5, -0.72), Vector3(0.8, 0.2, 0.05), PALE); _box(Vector3(-1.3, 0.5, -1.28), Vector3(0.8, 0.2, 0.05), PALE); _box(Vector3(-1.3, 0.5, -1.0), Vector3(0.75, 0.08, 0.25), STRAW)
		_box(Vector3(1.4, 0.35, -0.8), Vector3(0.65, 0.35, 0.42), STRAW); _box(Vector3(1.6, 1.0, -0.9), Vector3(0.6, 0.32, 0.4), STRAW.darkened(0.1), Vector3(0, 0.3, 0)); _box(Vector3(1.9, 0.33, 0.5), Vector3(0.6, 0.33, 0.4), STRAW.darkened(0.06), Vector3(0, 1.2, 0))
		for i in 3: var x := 3.6 + i * 1.6; _s._limb(Vector3(x, -0.4, 1.6), Vector3(x, 1.25, 1.6), 0.09, 0.07, WOOD, 5)
		for y: float in [0.5, 0.98]: _s._limb(Vector3(2.5, y, 1.62), Vector3(7.0, y - 0.05, 1.62), 0.06, 0.05, PALE, 5))
	for x: float in [-2.4, -0.8, 0.8, 2.4]: var q := position + (p + Vector3(x, 0, -1.3).rotated(Vector3.UP, turn)).rotated(Vector3.UP, rotation.y); land.add_solid(q.x, q.z, 0.7)

func _fire(p: Vector3) -> void:
	_keep = true
	_part(p, 0.0, func() -> void:
		for i in 9: var a := TAU * i / 9; var c := Vector3(cos(a), 0, sin(a)) * 0.78; _s._limb(c + Vector3.DOWN * 0.1, c + Vector3(0, 0.2, 0), 0.19, 0.12, Color(0.40, 0.39, 0.39), 5); _s._limb(c + Vector3(0, 0.2, 0), c + Vector3(0, 0.24, 0), 0.12, 0.0, Color(0.46, 0.45, 0.45), 5)
		for i in 5: var a := TAU * i / 5; _s._limb(Vector3(cos(a) * 0.55, 0.05, sin(a) * 0.55), Vector3(0, 0.62, 0), 0.07, 0.05, Color(0.20, 0.14, 0.11), 5), 0.85)
	_keep = false; var f := MeshInstance3D.new(); f.mesh = _flame_mesh(); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.position = _floor(p) + Vector3(0, 0.12, 0); f.custom_aabb = AABB(Vector3(-2, 0, -2), Vector3(4, 5, 4)); add_child(f)
	if _blaze == null: _blaze = ShaderMaterial.new(); _blaze.shader = load("res://fire.gdshader")
	f.material_override = _blaze

static var _blaze: ShaderMaterial
static var _flame: ArrayMesh
static func _flame_mesh() -> ArrayMesh:
	if _flame == null:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 18: for v: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: st.set_uv(v); st.set_uv2(Vector2(i, 0)); st.add_vertex(Vector3.ZERO)
		_flame = st.commit()
	return _flame

func _crate(at: Vector3, k: float) -> void:
	_box(at + Vector3(0, k * 0.5, 0), Vector3.ONE * k * 0.46, PALE)
	for s: float in [-1.0, 1.0]:
		for y: float in [0.06, 0.94]: _box(at + Vector3(0, k * y, s * k * 0.46), Vector3(k * 0.5, k * 0.06, k * 0.04), WOOD); _box(at + Vector3(s * k * 0.46, k * y, 0), Vector3(k * 0.04, k * 0.06, k * 0.5), WOOD)
		for z: float in [-1.0, 1.0]: _box(at + Vector3(s * k * 0.46, k * 0.5, z * k * 0.46), Vector3(k * 0.06, k * 0.5, k * 0.06), WOOD)

func _barrel(at: Vector3) -> void:
	_s._limb(at, at + Vector3(0, 0.45, 0), 0.3, 0.37, PALE, 9); _s._limb(at + Vector3(0, 0.45, 0), at + Vector3(0, 0.9, 0), 0.37, 0.3, PALE, 9); _s._limb(at + Vector3(0, 0.9, 0), at + Vector3(0, 0.91, 0), 0.3, 0.0, WOOD, 9)
	for y: float in [0.16, 0.68]: _s._limb(at + Vector3(0, y, 0), at + Vector3(0, y + 0.07, 0), 0.37, 0.37, IRON, 9)

func _cart() -> void:
	_box(Vector3(0, 0.75, 0), Vector3(1.0, 0.05, 0.65), PALE, Vector3(0, 0, 0.12))
	for s: float in [-1.0, 1.0]:
		_box(Vector3(0, 0.98, s * 0.65), Vector3(1.0, 0.2, 0.04), WOOD, Vector3(0, 0, 0.12)); _s._limb(Vector3(0.9, 0.85, s * 0.45), Vector3(2.5, 0.12, s * 0.35), 0.05, 0.04, WOOD, 5)
		for i in 10: var a := TAU * i / 10; var b := TAU * (i + 1) / 10; var c := Vector3(-0.1, 0.5, s * 0.78); _s._limb(c + Vector3(cos(a), sin(a), 0) * 0.5, c + Vector3(cos(b), sin(b), 0) * 0.5, 0.05, 0.05, WOOD, 4); if i % 2: _s._limb(c, c + Vector3(cos(a), sin(a), 0) * 0.5, 0.035, 0.03, PALE, 4)
	_box(Vector3(-0.3, 1.0, 0), Vector3(0.4, 0.2, 0.35), STRAW, Vector3(0, 0.3, 0.12))

func _rack() -> void:
	for s: float in [-1.0, 1.0]: _s._limb(Vector3(s * 0.8, -0.3, 0), Vector3(s * 0.8, 1.35, 0), 0.07, 0.06, WOOD, 5)
	for y: float in [0.45, 1.15]: _s._limb(Vector3(-0.95, y, 0), Vector3(0.95, y, 0), 0.05, 0.05, PALE, 5)

## Chests shine faintly, so you see from afar that something waits there. It goes out when they are opened.
func _glow(chest: MeshInstance3D) -> void:
	var g := Spoils.light(Color(1.0, 0.76, 0.34), 3.6, 1.3, 0.55); chest.add_child(g); var low := Spoils.light(Color(1.0, 0.80, 0.42), 1.1, 1.2, 0.9); chest.add_child(low); _shine = [g, low]

var _shine := []
func _chest() -> void:
	_box(Vector3(0, 0.25, 0), Vector3(0.48, 0.25, 0.3), WOOD); _box(Vector3(0, 0.56, 0), Vector3(0.5, 0.08, 0.32), PALE); _box(Vector3(0, 0.67, 0), Vector3(0.42, 0.05, 0.22), PALE)
	for x: float in [-0.32, 0.32]: _box(Vector3(x, 0.36, 0), Vector3(0.05, 0.37, 0.335), IRON)
	_box(Vector3(0, 0.45, 0.32), Vector3(0.07, 0.09, 0.03), Color(0.78, 0.60, 0.25))

func _banner() -> void:
	_s._limb(Vector3(0, -0.4, 0), Vector3(0, 3.6, 0), 0.07, 0.05, WOOD, 5); _s._limb(Vector3(-0.55, 3.3, 0), Vector3(0.55, 3.3, 0), 0.04, 0.04, WOOD, 5)
	for s: float in [-9.0, 9.0]: _quad(Vector3(-0.45, 3.28, 0), Vector3(0.45, 3.28, 0), Vector3(0.45, 1.8, 0.1), Vector3(-0.45, 1.8, 0.1), Vector3(0, 2, s), RED); _quad(Vector3(-0.45, 1.8, 0.1), Vector3(0, 1.8, 0.1), Vector3(-0.22, 1.4, 0.12), Vector3(-0.45, 1.5, 0.12), Vector3(0, 2, s), RED.darkened(0.1)); _quad(Vector3(0, 1.8, 0.1), Vector3(0.45, 1.8, 0.1), Vector3(0.45, 1.3, 0.12), Vector3(0.2, 1.5, 0.12), Vector3(0, 2, s), RED.darkened(0.1)); _quad(Vector3(0, 2.95, 0.02), Vector3(0.22, 2.6, 0.045), Vector3(0, 2.25, 0.07), Vector3(-0.22, 2.6, 0.045), Vector3(0, 2, s * 0.99), Color(0.80, 0.62, 0.28))

func _process(_dt: float) -> void:
	if _light.get_parent() == null: return
	var t := Time.get_ticks_msec() * 0.001
	_light.light_energy = 1.7 + sin(t * 13.0) * 0.25 + sin(t * 7.3) * 0.25
