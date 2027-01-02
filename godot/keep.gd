class_name Keep
extends Camp
## Bigger things made of stone by code: the tower to storm, the mouth of a cave, and your hideout.

const STONE := Color(0.50, 0.48, 0.47)
const DARK := Color(0.36, 0.35, 0.37)
const ROOF := Color(0.42, 0.17, 0.15)
var portal: MeshInstance3D
var piles := {}

static func tower(l: Land, d: Dictionary) -> Keep: var k := Keep.new(l, null, {"empty": true}); k._tower(d); return k
static func mouth(l: Land, at: Vector2, way: float, out: bool) -> Keep: var k := Keep.new(l, null, {"empty": true}); k._mouth(at, way, out); return k
static func hideout(l: Land) -> Keep: var k := Keep.new(l, null, {"empty": true}); k._hideout(); return k

func _stand(at: Vector2) -> void: position = Vector3(at.x, 0, at.y); _mat.shader = load("res://plant.gdshader"); _to = self; _keep = true
func _stone(r: RandomNumberGenerator) -> Color: return STONE.lerp(DARK, r.randf())

## A wall of rough blocks around a round tower. The gate is open.
func _tower(d: Dictionary) -> void:
	_stand(d.at); var r := RandomNumberGenerator.new(); r.seed = hash(d.at); var gate: float = d.turn
	for i in 26:
		var a := i * TAU / 26; if absf(angle_difference(a, gate)) < 0.26: continue
		var c := Vector3(cos(a), 0, sin(a)) * 16.0; var high := 5.2 if r.randf() < 0.62 else r.randf_range(2.2, 4.4); var low := 0.0
		for o: float in [-2.0, 2.0]: var q := _floor(c + Vector3(-sin(a), 0, cos(a)) * o); low = minf(low, q.y - _floor(c).y)
		_part(c, -a, func() -> void:
			var rows := ceili((high - low + 1.0) / 0.95)
			for y in rows: for k in 2: _box(Vector3(r.randf_range(-0.06, 0.06), low - 1.0 + y * 0.95 + 0.47, (k - 0.5) * 2.0 + (0.4 if y % 2 else -0.4)), Vector3(0.66, 0.46, 0.98), _stone(r))
			if high > 5.0: for k in 2: _box(Vector3(0.28, high + 0.3, (k - 0.5) * 2.0), Vector3(0.36, 0.5, 0.5), _stone(r)))
	for s: float in [-0.30, 0.30]: var a := gate + s; _part(Vector3(cos(a), 0, sin(a)) * 16.0, 0.0, func() -> void: _s._limb(Vector3(0, -2, 0), Vector3(0, 6.8, 0), 1.5, 1.3, STONE, 8); _s._limb(Vector3(0, 6.8, 0), Vector3(0, 7.5, 0), 1.6, 1.6, DARK, 8); _s._limb(Vector3(0, 7.5, 0), Vector3(0, 9.6, 0), 1.7, 0.0, ROOF, 8))
	_part(Vector3.ZERO, r.randf() * TAU, func() -> void:
		for y in 11: _s._limb(Vector3(0, -2.5 + y * 2.3, 0), Vector3(0, -0.2 + y * 2.3, 0), 5.0 - y * 0.10, 4.9 - y * 0.10, STONE if y % 2 else STONE.lerp(DARK, 0.45), 14)
		_s._limb(Vector3(0, 22.8, 0), Vector3(0, 24.2, 0), 4.0, 5.0, DARK, 14); _s._limb(Vector3(0, 24.2, 0), Vector3(0, 25.2, 0), 5.0, 5.0, STONE, 14); _s._limb(Vector3(0, 25.2, 0), Vector3(0, 25.3, 0), 5.0, 0.0, DARK, 14)
		for k in 10: var a := k * TAU / 10; _box(Vector3(cos(a) * 4.7, 25.9, sin(a) * 4.7), Vector3(0.35, 0.8, 0.7), _stone(r), Vector3(0, -a, 0))
		for k in 9: var a := k * 2.4; var y := 3.0 + k * 2.1; var q := 4.95 - y * 0.045; _box(Vector3(cos(a) * q, y, sin(a) * q), Vector3(0.14, 0.75, 0.32), Color(1.0, 0.72, 0.30) if k % 3 == 0 else Color(0.08, 0.07, 0.09), Vector3(0, -a, 0))
		_s._limb(Vector3(0, 25, 0), Vector3(0, 31, 0), 0.10, 0.06, WOOD, 5); _quad(Vector3(0, 30.8, 0), Vector3(0, 28.9, 0), Vector3(2.6, 29.4, 0.3), Vector3(2.6, 30.4, 0.3), Vector3(0, 30, 9), ROOF); _quad(Vector3(0, 30.8, 0), Vector3(0, 28.9, 0), Vector3(2.6, 29.4, 0.3), Vector3(2.6, 30.4, 0.3), Vector3(0, 30, -9), ROOF))
	# A door in the foot of the tower, and the lord's chest in front of it.
	var ahead := Vector3(cos(gate), 0, sin(gate)); _part(ahead * 4.85, -gate + PI / 2, func() -> void: _box(Vector3(0, 1.3, 0), Vector3(0.95, 1.6, 0.25), Color(0.16, 0.11, 0.09)); _box(Vector3(0, 3.0, 0), Vector3(1.3, 0.22, 0.35), DARK); for s: float in [-1.1, 1.1]: _box(Vector3(s, 1.4, 0), Vector3(0.2, 1.7, 0.35), DARK))
	for f: Vector2 in d.fires: _fire(Vector3(f.x - d.at.x, 0, f.y - d.at.y))
	var c := Vector3(d.chest.x - d.at.x, 0, d.chest.y - d.at.y); _keep = true; _glow(_part(c, -gate + PI / 2, _chest)); uses.append({"at": Vector3(d.chest.x, land.height(d.chest.x, d.chest.y), d.chest.y), "shine": _shine, "text": "Open the lord's chest", "gives": [], "chest": true, "rich": true, "taken": false, "reach": 3.2}); _keep = false
	for k in 4: var a := gate + 1.0 + k * 1.1; _part(Vector3(cos(a), 0, sin(a)) * 11.5, a, [_rack, _banner, func() -> void: _crate(Vector3.ZERO, 1.0); _crate(Vector3(1.0, 0, 0.3), 0.8); _barrel(Vector3(0.3, 0, 1.0)), _banner][k])

## A hole in the rock, framed by boulders. The dark inside is a flat black card.
func _mouth(at: Vector2, way: float, out: bool) -> void:
	_stand(at); rotation.y = way; var r := RandomNumberGenerator.new(); r.seed = hash(at)
	_part(Vector3.ZERO, 0.0, func() -> void:
		for s: float in [-1.0, 1.0]: for y in 4: _s._limb(Vector3(s * (2.5 - y * 0.16), -1.0 + y * 1.25, -0.6 + r.randf() * 0.3), Vector3(s * (2.4 - y * 0.2), 0.5 + y * 1.25, -0.6), 1.25 - y * 0.1, 1.05 - y * 0.06, _stone(r), 6)
		for k in 5: var x := -2.2 + k * 1.1; _s._limb(Vector3(x - 0.7, 4.4 + sin(k * 0.8) * 0.4, -0.5), Vector3(x + 0.7, 4.5 + sin(k * 0.8 + 0.5) * 0.4, -0.6), 1.1, 1.0, _stone(r), 6)
		for k in 7: var x := -4.5 + k * 1.5; _s._limb(Vector3(x, -1.0, -2.6), Vector3(x * 0.8, 4.0 + 2.0 * (1.0 - absf(x) / 5.0), -2.8), 1.9, 1.1, _stone(r), 6))
	var hole := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(3.9, 5.0); hole.mesh = q; hole.position = _floor(Vector3(0, 0, -0.9)) + Vector3.UP * 2.1; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.85, 0.80, 0.70) if out else Color(0.012, 0.012, 0.02); m.cull_mode = BaseMaterial3D.CULL_DISABLED; hole.material_override = m; add_child(hole)
	uses.append({"at": Vector3(at.x, land.height(at.x, at.y), at.y), "text": "Leave the cave" if out else "Enter the cave", "gives": [], "go": "out" if out else "in", "taken": false, "reach": 4.2})

## A small stone hut, the scrying table, a chest for what you bring home, and a stone ring for the portal (D-92).
func _hideout() -> void:
	_stand(Vector2.ZERO); var r := RandomNumberGenerator.new(); r.seed = 3
	_part(Vector3(-10.5, 0, -6.0), 0.9, func() -> void:
		for y in 4:
			for k in 5: _box(Vector3(-3.2 + k * 1.6 + (0.3 if y % 2 else -0.2), 0.1 + y * 0.85, -2.9), Vector3(0.78, 0.42, 0.42), _stone(r))
			for s: float in [-1.0, 1.0]: for k in 4: _box(Vector3(s * 3.9, 0.1 + y * 0.85, -2.3 + k * 1.5 + (0.25 if y % 2 else -0.15)), Vector3(0.42, 0.42, 0.74), _stone(r))
		for s: float in [-1.0, 1.0]: _s._limb(Vector3(s * 3.9, -0.5, 3.4), Vector3(s * 3.9, 3.4, 3.4), 0.17, 0.14, WOOD, 6); _s._limb(Vector3(s * 4.5, 3.2, 3.9), Vector3(s * 4.5, 3.2, -3.5), 0.12, 0.12, WOOD, 5)
		for s: float in [-1.0, 1.0]: for k in 9: var z := -3.6 + k * 0.92; _s._limb(Vector3(s * 4.9, 2.95, z), Vector3(s * 0.05, 5.6, z), 0.52, 0.46, Color(0.55, 0.44, 0.25).darkened(r.randf() * 0.25), 5)
		_s._limb(Vector3(0, 5.55, -4.0), Vector3(0, 5.55, 4.2), 0.34, 0.34, Color(0.46, 0.36, 0.21), 6)
		# Inside: a bed of furs, a chair, a shelf of scrolls.
		_box(Vector3(-2.5, 0.3, -1.2), Vector3(0.9, 0.25, 1.5), WOOD); _box(Vector3(-2.5, 0.6, -1.2), Vector3(0.85, 0.10, 1.4), RED); _box(Vector3(-2.5, 0.75, -2.3), Vector3(0.6, 0.12, 0.3), CLOTH)
		_box(Vector3(1.9, 0.5, -0.6), Vector3(0.45, 0.07, 0.45), WOOD); _box(Vector3(2.3, 1.1, -0.6), Vector3(0.06, 0.65, 0.45), WOOD); for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: _box(Vector3(1.9 + s.x * 0.38, 0.22, -0.6 + s.y * 0.38), Vector3(0.05, 0.25, 0.05), WOOD)
		for y in 3: _box(Vector3(0.6, 1.0 + y * 0.6, -2.35), Vector3(1.3, 0.04, 0.22), WOOD); for k in 6: _s._limb(Vector3(-0.5 + k * 0.42, 1.12 + y * 0.6, -2.5), Vector3(-0.5 + k * 0.42, 1.12 + y * 0.6, -2.2), 0.075, 0.075, Color(0.86, 0.78, 0.60) if (k + y) % 3 else RED, 6), 0.0)
	for q: Vector2 in [Vector2(-3.2, -2.9), Vector2(-1.1, -2.9), Vector2(1.1, -2.9), Vector2(3.2, -2.9), Vector2(-3.9, -1.2), Vector2(-3.9, 1.0), Vector2(-3.9, 2.8), Vector2(3.9, -1.2), Vector2(3.9, 1.0), Vector2(3.9, 2.8)]: var w := Vector3(-10.5, 0, -6.0) + Vector3(q.x, 0, q.y).rotated(Vector3.UP, 0.9); land.add_solid(w.x, w.z, 1.0)
	_fire(Vector3(-6.0, 0, 1.0)); _keep = true
	# The scrying table.
	var t := Vector3(0, 0, -8.0); _part(t, 0.0, func() -> void:
		for y in 3: _s._limb(Vector3(0, -0.4 + y * 0.45, 0), Vector3(0, 0.05 + y * 0.45, 0), 1.0 - y * 0.18, 0.9 - y * 0.18, _stone(r), 8)
		_s._limb(Vector3(0, 0.95, 0), Vector3(0, 1.18, 0), 1.0, 1.35, DARK, 12); _s._limb(Vector3(0, 1.18, 0), Vector3(0, 1.10, 0), 1.35, 1.1, STONE, 12)
		for k in 6: var a := k * TAU / 6; _box(Vector3(cos(a) * 1.26, 1.24, sin(a) * 1.26), Vector3(0.10, 0.07, 0.10), Color(0.80, 0.60, 0.26), Vector3(0, -a, 0)), 1.1)
	var bowl := _swirl(Vector2(2.25, 2.25), Color(0.30, 0.85, 1.0)); bowl.rotation.x = -PI / 2; bowl.position = _floor(t) + Vector3.UP * 1.14; add_child(bowl); add_child(_up(Spoils.light(Color(0.35, 0.85, 1.0), 3.0, 1.1, 0.5), _floor(t) + Vector3.UP * 2.6)); uses.append({"at": _floor(t), "text": "Look into the scrying table", "gives": [], "go": "table", "taken": false, "reach": 3.4})
	# The ring where the portal opens.
	var p := Vector3(9.5, 0, -6.5); _part(p, -0.75, func() -> void:
		for k in 15: var a := -0.35 + k * (PI + 0.7) / 14; _box(Vector3(cos(a) * 2.5, 2.3 + sin(a) * 2.5, 0), Vector3(0.32, 0.36, 0.42), _stone(r), Vector3(0, 0, a))
		_box(Vector3(0, -0.1, 0), Vector3(2.9, 0.35, 1.0), DARK))
	portal = _swirl(Vector2(4.5, 4.5), Color(0.55, 0.45, 1.0)); portal.position = _floor(p) + Vector3.UP * 2.35; portal.rotation.y = -0.75; portal.hide(); add_child(portal)
	# The chest and what piles up around it.
	var c := Vector3(5.0, 0, 3.0); _part(c, 2.2, _chest, 0.7); uses.append({"at": _floor(c), "text": "Put away what you brought", "gives": [], "go": "store", "taken": false, "reach": 3.0})
	for k: Array in [["gold", Vector3(7.2, 0, 2.2)], ["wood", Vector3(5.6, 0, 6.0)], ["gem", Vector3(3.4, 0, 5.0)], ["dust", Vector3(7.6, 0, 4.6)]]: piles[k[0]] = _part(k[1], 0.0, _heap.bind(k[0]))
	show_wealth()

func _up(n: Node3D, at: Vector3) -> Node3D: n.position = at; return n
func _swirl(size: Vector2, c: Color) -> MeshInstance3D: var n := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = size; n.mesh = q; var m := ShaderMaterial.new(); m.shader = load("res://portal.gdshader"); m.set_shader_parameter("tone", c); m.render_priority = 4; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return n

func _heap(what: String) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 5
	for i in 90 if what != "wood" else 28:
		var d := sqrt(r.randf()); var a := r.randf() * TAU; var at := Vector3(cos(a) * d, (1.0 - d) * 0.75 * r.randf_range(0.8, 1.0), sin(a) * d); var turn := Vector3(r.randf(), r.randf() * TAU, r.randf())
		match what:
			"gold": _box(at, Vector3(0.085, 0.022, 0.085), Color(0.95, 0.72, 0.26).lightened(r.randf() * 0.2), turn)
			"gem": var q := r.randf_range(0.05, 0.12); var col: Color = [Color(0.85, 0.2, 0.3), Color(0.25, 0.6, 0.95), Color(0.3, 0.85, 0.5), Color(0.75, 0.4, 0.95)][i % 4]; _s._limb(at, at + Vector3(0, q * 1.5, 0), q, 0.0, col, 5); _s._limb(at, at - Vector3(0, q, 0), q, 0.0, col.darkened(0.2), 5)
			"dust": _s._limb(at - Vector3(0, 0.1, 0), at + Vector3(0, 0.16, 0), 0.17, 0.0, Color(0.55, 0.62, 0.95).lightened(r.randf() * 0.3), 5)
			"wood": var row := i / 7; var x := -0.9 + (i % 7) * 0.3 + (row % 2) * 0.15; _s._limb(Vector3(x, 0.15 + row * 0.26, -0.9), Vector3(x, 0.15 + row * 0.26, 0.9), 0.145, 0.14, WOOD if i % 3 else PALE.darkened(0.2), 6)

## Each pile is as big as what lies in it.
func show_wealth() -> void:
	for k: String in piles: var n: int = Bag.hoard.get(k, 0); piles[k].visible = n > 0; piles[k].scale = Vector3.ONE * clampf(pow(n / {"gold": 1500.0, "wood": 250.0, "gem": 120.0, "dust": 400.0}[k], 0.4) * 2.0, 0.35, 1.5 if k == "wood" else 2.4)
