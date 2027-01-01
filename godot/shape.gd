class_name Shape
extends RefCounted
## Builds low-poly trees, rocks, bushes, brambles and flowers from code. Leaves take their color from each plant, bark and rock carry their own.

var st: SurfaceTool
var rng := RandomNumberGenerator.new()
const TINTS := {
	"pine": [Color(0.16, 0.29, 0.20), Color(0.20, 0.33, 0.17), Color(0.14, 0.27, 0.25), Color(0.27, 0.34, 0.16)],
	"oak": [Color(0.36, 0.44, 0.17), Color(0.28, 0.40, 0.18), Color(0.47, 0.46, 0.18), Color(0.33, 0.37, 0.14)],
	"maple": [Color(0.66, 0.24, 0.14), Color(0.75, 0.40, 0.14), Color(0.55, 0.16, 0.15), Color(0.80, 0.53, 0.18)],
	"birch": [Color(0.72, 0.62, 0.20), Color(0.56, 0.58, 0.22), Color(0.80, 0.52, 0.18), Color(0.45, 0.53, 0.22)],
	"bush": [Color(0.27, 0.38, 0.18), Color(0.36, 0.42, 0.17), Color(0.23, 0.33, 0.21), Color(0.50, 0.33, 0.17)],
	"flower": [Color(0.93, 0.90, 0.82), Color(0.86, 0.42, 0.20), Color(0.52, 0.42, 0.80), Color(0.93, 0.76, 0.24), Color(0.82, 0.32, 0.42)]}

static func tint(kind: String, which: int, r: RandomNumberGenerator) -> Color:
	if not TINTS.has(kind): return Color(1, 1, 1, r.randf())
	var c: Color = TINTS[kind][which]; var k := r.randf_range(0.93, 1.07)
	return Color(c.r * k, c.g * k, c.b * k, r.randf())

func make(kind: String, shape: int) -> ArrayMesh:
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); rng.seed = hash(kind) + shape * 7
	match kind:
		"pine": _pine(shape)
		"oak": _leafy(shape, Color(0.36, 0.27, 0.20), 1.0)
		"maple": _leafy((shape + 1) % 4, Color(0.31, 0.22, 0.19), 0.88)
		"birch": _birch(shape)
		"rock": _rock(shape)
		"bush": _bush(shape)
		"bramble": _bramble()
		"drift": _drift()
		"flower": _flower()
	return st.commit()

## Bark and rock pass a color. Leaves pass how light they are.
func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color, leaf := false) -> void:
	var n := (c - a).cross(b - a).normalized(); var k := rng.randf_range(0.91, 1.09)
	for v: Vector3 in [a, b, c]:
		st.set_normal(n)
		if leaf: st.set_uv(Vector2(1, col.r * k)); st.set_uv2(Vector2.ZERO)
		else: st.set_uv(Vector2(0, col.r * k)); st.set_uv2(Vector2(col.g, col.b) * k)
		st.add_vertex(v)

func _limb(from: Vector3, to: Vector3, r0: float, r1: float, col: Color, sides := 6) -> void:
	var d := (to - from).normalized(); var u := d.cross(Vector3.FORWARD if absf(d.z) < 0.8 else Vector3.RIGHT).normalized(); var v := u.cross(d)
	var lo := []; var hi := []
	for i in sides:
		var a := TAU * i / sides; var o := u * cos(a) + v * sin(a); lo.append(from + o * r0); hi.append(to + o * r1)
	for i in sides:
		var j := (i + 1) % sides; _tri(lo[i], lo[j], hi[i], col)
		if r1 > 0.005: _tri(lo[j], hi[j], hi[i], col)

func _roots(r: float, n: int, col: Color) -> void:
	var first := rng.randf() * TAU
	for i in n:
		var d := Vector3.RIGHT.rotated(Vector3.UP, first + TAU * i / n + rng.randf_range(-0.3, 0.3)); var far := r * rng.randf_range(2.6, 4.2)
		_limb(d * r * 0.25 + Vector3.UP * r * 1.9, d * far * 0.6 + Vector3.UP * 0.09, r * 0.62, r * 0.33, col, 5); _limb(d * far * 0.6 + Vector3.UP * 0.09, d * far + Vector3.DOWN * 0.35, r * 0.33, r * 0.08, col, 5)

func _trunk(path: Array, r: float, col: Color) -> void:
	_limb(Vector3(0, -0.6, 0), Vector3(0, 0.35, 0), r * 1.45, r * 1.05, col, 7); _limb(Vector3(0, 0.35, 0), path[0], r * 1.05, r * 0.78, col, 7)
	for i in path.size() - 1: _limb(path[i] - ((path[i + 1] - path[i]) as Vector3) * 0.06, path[i + 1], r * (0.78 - 0.2 * i), r * (0.58 - 0.2 * i), col)

func _blob(at: Vector3, r: float) -> void:
	var rows := []; var sides := 8
	for y: float in [-0.62, -0.12, 0.42, 0.80]:
		var ring := []; var turn := rng.randf()
		for i in sides:
			var a := TAU * i / sides + turn; var q := r * sqrt(1.0 - y * y) * rng.randf_range(0.84, 1.16); ring.append(at + Vector3(cos(a) * q, y * r * 0.85 + rng.randf_range(-0.1, 0.1) * r, sin(a) * q))
		rows.append(ring)
	var bottom := at + Vector3.DOWN * r * 0.72; var top := at + Vector3.UP * r * 0.92
	for i in sides:
		var j := (i + 1) % sides; _tri(rows[0][i], bottom, rows[0][j], Color(0.52, 0, 0), true); _tri(rows[3][i], rows[3][j], top, Color(1.16, 0, 0), true)
		for k in 3:
			var c := Color([0.72, 0.92, 1.08][k], 0, 0); _tri(rows[k][i], rows[k][j], rows[k + 1][i], c, true); _tri(rows[k][j], rows[k + 1][j], rows[k + 1][i], c, true)

func _leafy(shape: int, bark: Color, k: float) -> void:
	_roots(0.34, 6, bark); var at := []
	match shape:
		0: # One trunk, full crown.
			_trunk([Vector3(0.15, 2.2, 0), Vector3(0.05, 4.2, 0.2), Vector3(0.3, 6.0, 0.1)], 0.36, bark)
			for s: Array in [[Vector3(0.1, 3.4, 0.1), Vector3(1.5, 4.9, 0.4)], [Vector3(0.1, 3.8, 0.1), Vector3(-1.3, 5.2, -0.4)]]: _limb(s[0], s[1], 0.15, 0.07, bark, 5)
			at = [[0.3, 6.5, 0.1, 1.9], [1.6, 5.3, 0.5, 1.4], [-1.5, 5.6, -0.5, 1.5], [0.1, 5.4, -1.5, 1.3], [0.2, 5.2, 1.5, 1.2]]
		1: # Splits into a Y.
			_trunk([Vector3(-0.05, 1.9, 0)], 0.42, bark); _limb(Vector3(-0.05, 1.8, 0), Vector3(1.3, 4.3, 0.3), 0.27, 0.15, bark); _limb(Vector3(-0.05, 1.8, 0), Vector3(-1.4, 4.8, -0.3), 0.29, 0.15, bark); _limb(Vector3(1.3, 4.3, 0.3), Vector3(1.9, 5.8, 0.1), 0.15, 0.07, bark, 5); _limb(Vector3(-1.4, 4.8, -0.3), Vector3(-1.6, 6.4, -0.1), 0.15, 0.07, bark, 5)
			at = [[1.9, 5.7, 0.2, 1.6], [-1.7, 6.4, -0.2, 1.8], [0.9, 5.0, 1.1, 1.1], [-0.7, 5.5, -1.3, 1.2], [-2.5, 5.3, 0.6, 1.1]]
		2: # One extra branch low down.
			_trunk([Vector3(0.1, 2.0, 0.1), Vector3(-0.2, 4.0, 0), Vector3(0, 5.6, 0.1)], 0.37, bark); _limb(Vector3(0.1, 1.5, 0.1), Vector3(1.6, 2.5, 0.5), 0.19, 0.12, bark); _limb(Vector3(1.6, 2.5, 0.5), Vector3(2.5, 3.5, 0.4), 0.12, 0.05, bark, 5)
			at = [[2.5, 3.7, 0.4, 1.0], [0, 6.2, 0.1, 1.9], [-1.2, 5.2, 0.6, 1.3], [0.9, 5.2, -0.9, 1.3], [0.2, 7.4, 0, 1.1]]
		3: # Two branches high, bare below.
			_trunk([Vector3(-0.1, 2.6, 0), Vector3(0.1, 4.6, 0.1)], 0.33, bark); _limb(Vector3(0.1, 4.4, 0.1), Vector3(1.5, 6.2, -0.3), 0.18, 0.08, bark); _limb(Vector3(0.1, 4.4, 0.1), Vector3(-1.0, 6.6, 0.4), 0.18, 0.08, bark)
			at = [[1.7, 6.6, -0.3, 1.5], [-1.1, 7.1, 0.4, 1.7], [0.3, 6.2, 1.0, 1.1], [0.2, 7.9, -0.4, 1.1]]
	for b: Array in at: _blob(Vector3(b[0], b[1], b[2]), b[3] * k)

func _birch(shape: int) -> void:
	var bark := Color(0.80, 0.77, 0.70); var dark := Color(0.25, 0.22, 0.21); _roots(0.2, 4, Color(0.55, 0.52, 0.47)); var stems := [[Vector3(0.35, 7.2, 0.1)], [Vector3(0.9, 6.8, 0.2), Vector3(-0.9, 6.0, -0.3)], [Vector3(-0.6, 6.4, 0.3)], [Vector3(0.9, 6.9, 0.5), Vector3(-0.7, 7.4, 0.2), Vector3(0.1, 5.6, -1.1)]][shape] as Array
	for top: Vector3 in stems:
		var last := Vector3(top.x * 0.08, -0.5, top.z * 0.08); var n := 7
		for i in n:
			var t := (i + 1.0) / n; var next := Vector3(top.x * pow(t, 1.5), top.y * t, top.z * pow(t, 1.5)); var r := 0.21 * (1.0 - t * 0.65)
			_limb(last, next, r + 0.02, r, bark); _limb(next + (last - next) * 0.16, next, r + 0.006, r + 0.006, dark); last = next
		for k in 5: var a := k * 2.4 + top.x; var y := 0.55 + k * 0.11; _blob(Vector3(top.x * y + cos(a) * 0.55, top.y * y + 0.3, top.z * y + sin(a) * 0.55), 1.02 - k * 0.1)

func _pine(shape: int) -> void:
	var bark := Color(0.33, 0.23, 0.17); var tiers: int = [5, 7, 4, 6][shape]; var low: float = [1.7, 1.3, 3.2, 0.8][shape]; var wide: float = [2.3, 1.75, 2.1, 2.5][shape]; var high: float = low + tiers * 1.25 + 1.2
	_roots(0.3, 5, bark); _limb(Vector3(0, -0.6, 0), Vector3(0, 0.5, 0), 0.46, 0.33, bark, 7); _limb(Vector3(0, 0.5, 0), Vector3(0, high - 1.0, 0), 0.33, 0.1, bark)
	if shape == 2: # Bare lower trunk with broken branches.
		for a: float in [0.4, 2.3, 4.1]: _limb(Vector3(0, 1.0 + a * 0.4, 0), Vector3(cos(a) * 0.9, 1.3 + a * 0.4, sin(a) * 0.9), 0.08, 0.02, bark, 4)
	for i in tiers:
		var t := float(i) / tiers; var r := wide * (1.0 - t * 0.78); var y := low + i * 1.25; var off := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12)); var ring := []; var n := 10
		for k in n: var a := TAU * k / n + i * 0.5; var q := r * (rng.randf_range(0.98, 1.16) if k % 2 else rng.randf_range(0.70, 0.84)); ring.append(off + Vector3(cos(a) * q, y - (0.22 if k % 2 else 0.0) * r + rng.randf_range(-0.08, 0.08), sin(a) * q))
		var tip := off + Vector3(0, y + 2.3 - t * 0.4, 0); var under := Vector3(0, y + 0.5, 0)
		for k in n: _tri(ring[k], ring[(k + 1) % n], tip, Color(0.85 + t * 0.35, 0, 0), true); _tri(ring[k], under, ring[(k + 1) % n], Color(0.42, 0, 0), true)

## A ball cut by random flat planes, so every rock gets crisp faces.
func _rock(shape: int) -> void:
	var cuts := []
	for i in 15: cuts.append([Vector3(rng.randfn(), rng.randfn() * 0.8, rng.randfn()).normalized(), rng.randf_range(0.66, 0.90)])
	var squash: Vector3 = [Vector3(1.05, 0.85, 0.95), Vector3(1.25, 0.55, 1.0), Vector3(0.72, 1.35, 0.68), Vector3(1.0, 0.95, 1.2)][shape]; var lean: Vector3 = [Vector3.ZERO, Vector3(0.1, 0, 0), Vector3(0.28, 0, 0.1), Vector3(-0.15, 0, 0.1)][shape]; var p := []; var rows := 8; var sides := 12
	for i in rows + 1:
		var row := []
		for j in sides:
			var a := PI * i / rows; var b := TAU * j / sides + (i % 2) * PI / sides; var v := Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b))
			for c: Array in cuts: var over: float = v.dot(c[0]) - c[1]; if over > 0.0: v -= c[0] * over
			v *= squash; v += lean * (v.y + 0.5); row.append(v + Vector3.UP * 0.25)
		p.append(row)
	for i in rows:
		for j in sides:
			var k := (j + 1) % sides; var a: Vector3 = p[i][j]; var b: Vector3 = p[i][k]; var c: Vector3 = p[i + 1][j]; var d: Vector3 = p[i + 1][k]
			for t: Array in ([[a, c, b], [b, c, d]] if i % 2 == 0 else [[a, c, d], [a, d, b]]):
				var n := ((t[2] - t[0]) as Vector3).cross(t[1] - t[0]); if n.length() < 0.00001: continue
				var up := n.normalized().y; var col := Color(0.47, 0.48, 0.50).lerp(Color(0.34, 0.35, 0.39), clampf(-up + 0.2, 0, 1)); var mid: Vector3 = (t[0] + t[1] + t[2]) / 3.0
				if up > 0.80 and mid.y > 0.5: col = col.lerp(Color(0.38, 0.43, 0.23), 0.75)
				elif mid.y < 0.15: col = col.lerp(Color(0.33, 0.33, 0.24), 0.5)
				_tri(t[0], t[1], t[2], col)

func _bush(shape: int) -> void:
	for i in 3 + shape: var a := i * 2.3; _blob(Vector3(cos(a) * 0.55, 0.35 + rng.randf() * 0.3, sin(a) * 0.55) * (1.0 if i else 0.3), rng.randf_range(0.5, 0.78))

func _bramble() -> void:
	for i in 13:
		var a := rng.randf() * TAU; var b := a + rng.randf_range(1.5, 4.0); var from := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.5, 1.5); var to := Vector3(cos(b), 0, sin(b)) * rng.randf_range(0.5, 1.5); var high := rng.randf_range(0.7, 1.5); var last := from + Vector3.DOWN * 0.2; var col := Color(0.30, 0.17, 0.17).lerp(Color(0.38, 0.28, 0.20), rng.randf())
		for k in 6:
			var t := (k + 1) / 6.0; var next := from.lerp(to, t) + Vector3.UP * (sin(t * PI) * high - (0.2 if k == 5 else 0.0)) + Vector3(rng.randf() - 0.5, 0, rng.randf() - 0.5) * 0.18
			_limb(last, next, 0.055, 0.05, col, 4); var mid := (last + next) / 2; var out := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized(); _limb(mid, mid + out * 0.2, 0.03, 0.0, Color(0.55, 0.45, 0.36), 3)
			if rng.randf() < 0.55: var s := Vector3(rng.randfn(), 0.4, rng.randfn()).normalized() * 0.2; var w := s.cross(Vector3.UP) * 0.5; _tri(next, next + s + w, next + s * 1.7, Color(0.30, 0.27, 0.13)); _tri(next + s * 1.7, next + s + w, next, Color(0.24, 0.20, 0.12))
			last = next

func _drift() -> void:
	var col := Color(0.60, 0.55, 0.47); var mid := Vector3(0.1, 0.16, 0.12)
	_limb(Vector3(-1.2, 0.02, 0), mid, 0.10, 0.15, col); _limb(mid, Vector3(1.3, 0.24, -0.2), 0.15, 0.07, col); _limb(mid, Vector3(0.7, 0.75, 0.35), 0.08, 0.03, col, 5); _limb(Vector3(-0.6, 0.08, 0.04), Vector3(-0.9, 0.42, -0.4), 0.06, 0.02, col, 5)

func _flower() -> void:
	for i in 3:
		var a := i * 2.1; var o := Vector3(cos(a), 0, sin(a)) * 0.13; var h := rng.randf_range(0.26, 0.48); var top := o * 1.5 + Vector3.UP * h; var side := Vector3(0.015, 0, 0.01)
		_tri(o - side, o + side, top, Color(0.24, 0.34, 0.14)); var tilt := Vector3(cos(a), 0, sin(a)) * 0.35 + Vector3.UP
		for k in 5:
			var b := TAU * k / 5; var c := b + TAU / 5; var u := tilt.normalized().cross(Vector3.FORWARD).normalized(); var v := u.cross(tilt.normalized()); var mid := (b + c) / 2
			_tri(top, top + (u * cos(b) + v * sin(b)) * 0.055 + Vector3.UP * 0.015, top + (u * cos(mid) + v * sin(mid)) * 0.13 + Vector3.UP * 0.03, Color(1.1, 0, 0), true); _tri(top, top + (u * cos(mid) + v * sin(mid)) * 0.13 + Vector3.UP * 0.03, top + (u * cos(c) + v * sin(c)) * 0.055 + Vector3.UP * 0.015, Color(0.95, 0, 0), true)
